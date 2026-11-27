# -*- coding: utf-8 -*-
# Generates store/play/<lang>.md and store/ios/<lang>.md from tool/listings/<lang>.py.
# Working app name; confirm before publishing. Spanish is not part of the store set.
import importlib.util, os, glob
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
# Store set: Arabic and English always; others only with keyword evidence of Quran-learning demand
# (docs/market_evidence.md). de, fr, ur are written but kept in store/excluded/.
STORE_LANGS = ('en', 'ar', 'tr', 'id')
PLAY_CATS = ['Education', 'Books & Reference', 'Lifestyle']
PLAY_TAGS = ['Religious text', 'Language education', 'Education', 'Pronunciation', 'Study guide', 'Books & reference']
IAP = [('Pro monthly', 'com.roidnet.nooraniqaida.learnquran.monthly', 'auto-renewing subscription'),
       ('Pro yearly', 'com.roidnet.nooraniqaida.learnquran.yearly', 'auto-renewing subscription'),
       ('Pro lifetime', 'com.roidnet.nooraniqaida.learnquran.lifetime', 'one-time, non-consumable')]
def load(p):
    sp = importlib.util.spec_from_file_location('l', p); m = importlib.util.module_from_spec(sp); sp.loader.exec_module(m); return m
def iap_block():
    return '\n'.join('- %s: `%s` (%s), RevenueCat entitlement `pro` (lib/core/config/iap_config.dart)' % r for r in IAP)
for d in ('play', 'ios'):
    os.makedirs(os.path.join(ROOT, 'store', d), exist_ok=True)
for f in sorted(glob.glob(os.path.join(ROOT, 'tool', 'listings', '*.py'))):
    lang = os.path.basename(f)[:-3]
    m = load(f); P, I = m.PLAY, m.IOS
    play = '# Google Play listing (%s)\n\nPrimary keyword: %s\nSecondary keywords: %s\n\n## Title (%d/30)\n%s\n\n## Short description (%d/80)\n%s\n\n## Full description (%d/4000)\n%s\n\n## What\'s new (%d/500)\n%s\n\n## Categories (pick one primary in Play Console)\n%s\n\n## Tags (English, official list)\n%s\n\n## In-app products\n%s\n' % (
        lang, P['primary'], ', '.join(P['secondary']), len(P['title']), P['title'], len(P['short']), P['short'], len(P['body']), P['body'], len(P['whatsnew']), P['whatsnew'],
        '\n'.join('- ' + c for c in PLAY_CATS), '\n'.join('- ' + t for t in PLAY_TAGS), iap_block())
    ios = '# App Store listing (%s)\n\n## Name (%d/30)\n%s\n\n## Subtitle (%d/30)\n%s\n\n## Keyword field (%d/100, comma separated, no spaces)\n%s\n\n## Promotional text (%d/170)\n%s\n\n## Description (%d/4000)\n%s\n\n## What\'s new\n%s\n\n## Categories\n- Primary: Education\n- Secondary: Reference\n\n## In-app purchases (names only; no pricing in the description)\n%s\n' % (
        lang, len(I['name']), I['name'], len(I['subtitle']), I['subtitle'], len(I['keywords']), I['keywords'], len(I['promo']), I['promo'], len(I['desc']), I['desc'], I['whatsnew'], iap_block())
    if lang in STORE_LANGS:
        open(os.path.join(ROOT, 'store', 'play', lang + '.md'), 'w').write(play)
        open(os.path.join(ROOT, 'store', 'ios', lang + '.md'), 'w').write(ios)
    else:
        ex = os.path.join(ROOT, 'store', 'excluded')
        os.makedirs(ex, exist_ok=True)
        open(os.path.join(ex, 'play_' + lang + '.md'), 'w').write(play)
        open(os.path.join(ex, 'ios_' + lang + '.md'), 'w').write(ios)
    print(lang, 'ok')
