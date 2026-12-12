#!/usr/bin/env python3
"""Inspect or align ASC IAP/subscription metadata with Play/RevenueCat.

Modes: inspect (read-only) | apply (idempotent writes). Never submits for review.
Auth from env only: ASC_KEY_P8, ASC_KEY_ID, ASC_ISSUER_ID, BUNDLE_ID.
"""
import json, os, sys, time
import jwt, requests

API = 'https://api.appstoreconnect.apple.com'
MODE = sys.argv[1] if len(sys.argv) > 1 else 'inspect'
BUNDLE = os.environ['BUNDLE_ID']
YEARLY_ID = BUNDLE + '.pro_yearly'
YRDISC_ID = BUNDLE + '.pro_yrdisc'
LIFETIME_ID = BUNDLE + '.pro_lifetime'
LIFEDISC_ID = BUNDLE + '.pro_lifetime_discount'
# Play base USD prices (docs/price-table.md); Apple price point nearest to these.
TARGET_USD = {YEARLY_ID: 34.99, YRDISC_ID: 23.33, LIFETIME_ID: 69.99, LIFEDISC_ID: 46.66}
NAMES = {
    YEARLY_ID: 'Pro Yearly', YRDISC_ID: 'Pro Yearly Discount',
    LIFETIME_ID: 'Pro Lifetime', LIFEDISC_ID: 'Pro Lifetime Discount',
}
# Display name (<=30) + description (<=45 for subs, <=55 IAP) per locale.
LOC = {
    'en-US': ('Pro Yearly', 'Unlock all lessons and words for a year',
              'Pro Yearly (Welcome)', 'Welcome price: all lessons for a year',
              'Pro Lifetime', 'Unlock all lessons and words forever',
              'Pro Lifetime (Welcome)', 'Welcome price: all lessons forever'),
    'ar-SA': ('Pro سنوي', 'افتح كل الدروس والكلمات لمدة سنة',
              'Pro سنوي (ترحيبي)', 'سعر ترحيبي: كل الدروس لمدة سنة',
              'Pro مدى الحياة', 'افتح كل الدروس والكلمات للأبد',
              'Pro مدى الحياة (ترحيبي)', 'سعر ترحيبي: كل الدروس للأبد'),
    'tr': ('Pro Yıllık', 'Tüm dersleri bir yıl boyunca açın',
           'Pro Yıllık (Hoş Geldin)', 'Hoş geldin fiyatı: bir yıl tüm dersler',
           'Pro Ömür Boyu', 'Tüm dersleri sonsuza dek açın',
           'Pro Ömür Boyu (Hoş Geldin)', 'Hoş geldin fiyatı: sonsuza dek tüm dersler'),
    'bn-BD': ('Pro বার্ষিক', 'এক বছরের জন্য সব পাঠ খুলুন',
              'Pro বার্ষিক (স্বাগত)', 'স্বাগত মূল্য: এক বছর সব পাঠ',
              'Pro আজীবন', 'সব পাঠ চিরদিনের জন্য খুলুন',
              'Pro আজীবন (স্বাগত)', 'স্বাগত মূল্য: চিরদিন সব পাঠ'),
    'de-DE': ('Pro Jährlich', 'Alle Lektionen für ein Jahr freischalten',
              'Pro Jährlich (Willkommen)', 'Willkommenspreis: alle Lektionen, 1 Jahr',
              'Pro Lebenslang', 'Alle Lektionen für immer freischalten',
              'Pro Lebenslang (Willkommen)', 'Willkommenspreis: alle Lektionen für immer'),
    'es-ES': ('Pro Anual', 'Desbloquea todas las lecciones un año',
              'Pro Anual (Bienvenida)', 'Precio de bienvenida: todo un año',
              'Pro de por Vida', 'Desbloquea todas las lecciones para siempre',
              'Pro de por Vida (Bienvenida)', 'Bienvenida: todas las lecciones siempre'),
    'fr-FR': ('Pro Annuel', 'Débloquez toutes les leçons un an',
              'Pro Annuel (Bienvenue)', 'Prix de bienvenue : tout pendant un an',
              'Pro à Vie', 'Débloquez toutes les leçons pour toujours',
              'Pro à Vie (Bienvenue)', 'Bienvenue : toutes les leçons pour toujours'),
    'id': ('Pro Tahunan', 'Buka semua pelajaran selama setahun',
           'Pro Tahunan (Selamat Datang)', 'Harga sambutan: semua pelajaran setahun',
           'Pro Seumur Hidup', 'Buka semua pelajaran selamanya',
           'Pro Seumur Hidup (Sambutan)', 'Harga sambutan: semua pelajaran selamanya'),
    'ur-PK': ('Pro سالانہ', 'ایک سال کے لیے تمام اسباق کھولیں',
              'Pro سالانہ (خوش آمدید)', 'خوش آمدید قیمت: ایک سال تمام اسباق',
              'Pro تاحیات', 'تمام اسباق ہمیشہ کے لیے کھولیں',
              'Pro تاحیات (خوش آمدید)', 'خوش آمدید قیمت: ہمیشہ تمام اسباق'),
}
ORDER = [YEARLY_ID, YRDISC_ID, LIFETIME_ID, LIFEDISC_ID]

def token():
    now = int(time.time())
    return jwt.encode({'iss': os.environ['ASC_ISSUER_ID'], 'iat': now, 'exp': now + 900,
                       'aud': 'appstoreconnect-v1'}, os.environ['ASC_KEY_P8'],
                      algorithm='ES256', headers={'kid': os.environ['ASC_KEY_ID'], 'typ': 'JWT'})

def call(method, path, body=None, **params):
    r = requests.request(method, API + path, headers={'Authorization': 'Bearer ' + token()},
                         params=params or None, json=body, timeout=60)
    print(method, path, '->', r.status_code)
    if r.status_code >= 300:
        print('  ERROR', r.text[:800])
        return r.status_code, {}
    return r.status_code, (r.json() if r.text else {})

def getall(path, **params):
    out, url, p = [], path, dict(params, limit=200)
    while url:
        s, d = call('GET', url, **p)
        if s >= 300:
            break
        out += d.get('data', [])
        nxt = (d.get('links') or {}).get('next')
        url = nxt.replace(API, '') if nxt else None
        p = {}
    return out

def nearest_price_point(points, target):
    best = None
    for pp in points:
        price = float(pp['attributes']['customerPrice'])
        if best is None or abs(price - target) < abs(best[1] - target):
            best = (pp, price)
    return best

def main():
    apps = getall('/v1/apps', **{'filter[bundleId]': BUNDLE})
    if not apps:
        print('APP NOT FOUND'); return 1
    app = apps[0]
    print('APP', app['id'], app['attributes'].get('bundleId'), app['attributes'].get('name'),
          'primaryLocale=', app['attributes'].get('primaryLocale'))

    groups = getall(f"/v1/apps/{app['id']}/subscriptionGroups")
    subs = {}
    for g in groups:
        print('SUBGROUP', g['id'], g['attributes'].get('referenceName'))
        for loc in getall(f"/v1/subscriptionGroups/{g['id']}/subscriptionGroupLocalizations"):
            a = loc['attributes']; print('  GROUPLOC', a.get('locale'), a.get('name'))
        for sub in getall(f"/v1/subscriptionGroups/{g['id']}/subscriptions"):
            a = sub['attributes']; subs[a['productId']] = (g, sub)
            print('SUB', a['productId'], a.get('state'), a.get('subscriptionPeriod'),
                  a.get('name'), 'level=', a.get('groupLevel'))
    iaps = {}
    for iap in getall(f"/v1/apps/{app['id']}/inAppPurchasesV2"):
        a = iap['attributes']; iaps[a['productId']] = iap
        print('IAP', a['productId'], a.get('state'), a.get('inAppPurchaseType'), a.get('name'))

    def inspect_sub(pid):
        if pid not in subs:
            print(pid, 'MISSING'); return
        _, sub = subs[pid]
        for loc in getall(f"/v1/subscriptions/{sub['id']}/subscriptionLocalizations"):
            a = loc['attributes']; print(' ', pid, 'LOC', a.get('locale'), a.get('name'), '|', a.get('description'))
        s, d = call('GET', f"/v1/subscriptions/{sub['id']}/prices", include='subscriptionPricePoint,territory', limit=200)
        inc = {i['id']: i for i in d.get('included', [])}
        for pr in d.get('data', []):
            rel = pr.get('relationships', {})
            pp = inc.get(rel.get('subscriptionPricePoint', {}).get('data', {}).get('id'), {})
            ter = rel.get('territory', {}).get('data', {}).get('id')
            print(' ', pid, 'PRICE', ter, pp.get('attributes', {}).get('customerPrice'),
                  'start=', pr['attributes'].get('startDate'), 'preserved=', pr['attributes'].get('preserveCurrentPrice'))
        s, d = call('GET', f"/v1/subscriptions/{sub['id']}/subscriptionAvailability",
                    include='availableTerritories')
        if s < 300 and d.get('data'):
            print(' ', pid, 'AVAIL newTerritories=', d['data']['attributes'].get('availableInNewTerritories'),
                  'territories=', len(d.get('included', [])))
        else:
            print(' ', pid, 'AVAIL none')
        pts = getall(f"/v1/subscriptions/{sub['id']}/pricePoints", **{'filter[territory]': 'USA'})
        best = nearest_price_point(pts, TARGET_USD[pid])
        print(' ', pid, 'USA pricePoints=', len(pts), 'nearest to', TARGET_USD[pid], '=',
              best[1] if best else None)

    def inspect_iap(pid):
        if pid not in iaps:
            print(pid, 'MISSING'); return
        iap = iaps[pid]
        for loc in getall(f"/v2/inAppPurchases/{iap['id']}/inAppPurchaseLocalizations"):
            a = loc['attributes']; print(' ', pid, 'LOC', a.get('locale'), a.get('name'), '|', a.get('description'))
        s, d = call('GET', f"/v2/inAppPurchases/{iap['id']}/iapPriceSchedule",
                    include='baseTerritory,manualPrices')
        print(' ', pid, 'PRICESCHEDULE', s, json.dumps(d)[:600] if s < 300 else '')
        s, d = call('GET', f"/v2/inAppPurchases/{iap['id']}/inAppPurchaseAvailability",
                    include='availableTerritories')
        if s < 300 and d.get('data'):
            print(' ', pid, 'AVAIL newTerritories=', d['data']['attributes'].get('availableInNewTerritories'),
                  'territories=', len(d.get('included', [])))
        else:
            print(' ', pid, 'AVAIL none')
        pts = getall(f"/v2/inAppPurchases/{iap['id']}/pricePoints", **{'filter[territory]': 'USA'})
        best = nearest_price_point(pts, TARGET_USD[pid])
        print(' ', pid, 'USA pricePoints=', len(pts), 'nearest to', TARGET_USD[pid], '=',
              best[1] if best else None)

    print('--- BEFORE ---')
    for pid in ORDER:
        (inspect_sub if pid in (YEARLY_ID, YRDISC_ID) else inspect_iap)(pid)
    if MODE != 'apply':
        return 0

    print('--- APPLY ---')
    territories = [t['id'] for t in getall('/v1/territories')]
    print('territories total', len(territories))
    group = groups[0] if groups else None
    if group is None:
        print('BLOCKER no subscription group'); return 1

    # Create discount subscription if missing.
    if YRDISC_ID not in subs:
        s, d = call('POST', '/v1/subscriptions', {'data': {
            'type': 'subscriptions',
            'attributes': {'name': NAMES[YRDISC_ID], 'productId': YRDISC_ID,
                           'subscriptionPeriod': 'ONE_YEAR', 'familySharable': False},
            'relationships': {'group': {'data': {'type': 'subscriptionGroups', 'id': group['id']}}}}})
        if s < 300:
            subs[YRDISC_ID] = (group, d['data']); print('created sub', YRDISC_ID, d['data']['id'])
    # Create lifetime discount IAP if missing.
    if LIFEDISC_ID not in iaps:
        s, d = call('POST', '/v2/inAppPurchases', {'data': {
            'type': 'inAppPurchases',
            'attributes': {'name': NAMES[LIFEDISC_ID], 'productId': LIFEDISC_ID,
                           'inAppPurchaseType': 'NON_CONSUMABLE', 'familySharable': False},
            'relationships': {'app': {'data': {'type': 'apps', 'id': app['id']}}}}})
        if s < 300:
            iaps[LIFEDISC_ID] = d['data']; print('created iap', LIFEDISC_ID, d['data']['id'])

    def ensure_sub(pid, idx):
        if pid not in subs:
            print(pid, 'still missing, skip'); return
        _, sub = subs[pid]
        have = {l['attributes']['locale'] for l in
                getall(f"/v1/subscriptions/{sub['id']}/subscriptionLocalizations")}
        for locale, vals in LOC.items():
            if locale in have:
                continue
            name, desc = vals[idx], vals[idx + 1][:45]
            s, d = call('POST', '/v1/subscriptionLocalizations', {'data': {
                'type': 'subscriptionLocalizations',
                'attributes': {'name': name[:30], 'description': desc, 'locale': locale},
                'relationships': {'subscription': {'data': {'type': 'subscriptions', 'id': sub['id']}}}}})
            print(' ', pid, 'addloc', locale, s)
        # Price: only if no USA price exists.
        s, d = call('GET', f"/v1/subscriptions/{sub['id']}/prices",
                    include='subscriptionPricePoint,territory', limit=200)
        usa = [p for p in d.get('data', [])
               if p.get('relationships', {}).get('territory', {}).get('data', {}).get('id') == 'USA']
        if not usa:
            pts = getall(f"/v1/subscriptions/{sub['id']}/pricePoints", **{'filter[territory]': 'USA'})
            best = nearest_price_point(pts, TARGET_USD[pid])
            if best:
                pp, price = best
                s, d = call('POST', '/v1/subscriptionPrices', {'data': {
                    'type': 'subscriptionPrices',
                    'attributes': {'preserveCurrentPrice': False},
                    'relationships': {
                        'subscription': {'data': {'type': 'subscriptions', 'id': sub['id']}},
                        'subscriptionPricePoint': {'data': {'type': 'subscriptionPricePoints', 'id': pp['id']}},
                        'territory': {'data': {'type': 'territories', 'id': 'USA'}}}}})
                print(' ', pid, 'set USA price', price, '->', s)
        # Availability: all territories.
        s, d = call('GET', f"/v1/subscriptions/{sub['id']}/subscriptionAvailability")
        if s >= 300 or not d.get('data'):
            s, d = call('POST', '/v1/subscriptionAvailabilities', {'data': {
                'type': 'subscriptionAvailabilities',
                'attributes': {'availableInNewTerritories': True},
                'relationships': {
                    'subscription': {'data': {'type': 'subscriptions', 'id': sub['id']}},
                    'availableTerritories': {'data': [{'type': 'territories', 'id': t} for t in territories]}}}})
            print(' ', pid, 'set availability', len(territories), '->', s)

    def ensure_iap(pid, idx):
        if pid not in iaps:
            print(pid, 'still missing, skip'); return
        iap = iaps[pid]
        have = {l['attributes']['locale'] for l in
                getall(f"/v2/inAppPurchases/{iap['id']}/inAppPurchaseLocalizations")}
        for locale, vals in LOC.items():
            if locale in have:
                continue
            name, desc = vals[idx], vals[idx + 1][:55]
            s, d = call('POST', '/v1/inAppPurchaseLocalizations', {'data': {
                'type': 'inAppPurchaseLocalizations',
                'attributes': {'name': name[:30], 'description': desc, 'locale': locale},
                'relationships': {'inAppPurchaseV2': {'data': {'type': 'inAppPurchases', 'id': iap['id']}}}}})
            print(' ', pid, 'addloc', locale, s)
        s, d = call('GET', f"/v2/inAppPurchases/{iap['id']}/iapPriceSchedule")
        if s >= 300 or not d.get('data'):
            pts = getall(f"/v2/inAppPurchases/{iap['id']}/pricePoints", **{'filter[territory]': 'USA'})
            best = nearest_price_point(pts, TARGET_USD[pid])
            if best:
                pp, price = best
                s, d = call('POST', '/v1/inAppPurchasePriceSchedules', {
                    'data': {'type': 'inAppPurchasePriceSchedules',
                             'relationships': {
                                 'inAppPurchase': {'data': {'type': 'inAppPurchases', 'id': iap['id']}},
                                 'baseTerritory': {'data': {'type': 'territories', 'id': 'USA'}},
                                 'manualPrices': {'data': [{'type': 'inAppPurchasePrices', 'id': '${price1}'}]}}},
                    'included': [{'type': 'inAppPurchasePrices', 'id': '${price1}',
                                  'attributes': {'startDate': None},
                                  'relationships': {'inAppPurchasePricePoint':
                                      {'data': {'type': 'inAppPurchasePricePoints', 'id': pp['id']}}}}]})
                print(' ', pid, 'set USA price', price, '->', s)
        s, d = call('GET', f"/v2/inAppPurchases/{iap['id']}/inAppPurchaseAvailability")
        if s >= 300 or not d.get('data'):
            s, d = call('POST', '/v1/inAppPurchaseAvailabilities', {'data': {
                'type': 'inAppPurchaseAvailabilities',
                'attributes': {'availableInNewTerritories': True},
                'relationships': {
                    'inAppPurchase': {'data': {'type': 'inAppPurchases', 'id': iap['id']}},
                    'availableTerritories': {'data': [{'type': 'territories', 'id': t} for t in territories]}}}})
            print(' ', pid, 'set availability', len(territories), '->', s)

    ensure_sub(YEARLY_ID, 0)
    ensure_sub(YRDISC_ID, 2)
    ensure_iap(LIFETIME_ID, 4)
    ensure_iap(LIFEDISC_ID, 6)

    print('--- AFTER ---')
    subs.clear(); iaps.clear()
    for g in getall(f"/v1/apps/{app['id']}/subscriptionGroups"):
        for sub in getall(f"/v1/subscriptionGroups/{g['id']}/subscriptions"):
            subs[sub['attributes']['productId']] = (g, sub)
            print('SUB', sub['attributes']['productId'], sub['attributes'].get('state'))
    for iap in getall(f"/v1/apps/{app['id']}/inAppPurchasesV2"):
        iaps[iap['attributes']['productId']] = iap
        print('IAP', iap['attributes']['productId'], iap['attributes'].get('state'))
    for pid in ORDER:
        (inspect_sub if pid in (YEARLY_ID, YRDISC_ID) else inspect_iap)(pid)
    return 0

if __name__ == '__main__':
    sys.exit(main())
