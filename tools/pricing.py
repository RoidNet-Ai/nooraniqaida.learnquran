#!/usr/bin/env python3
"""Competitor-based pricing for القاعدة النورانية (see docs/pricing-study.md).

Modes: inspect (read-only live prices: Play, Apple, RevenueCat) |
       apply   (set target USD prices on Play + Apple, re-read, verify)
Never submits for review. Secret values are never printed.

Targets (USD, best value vs competitors, welcome = 30% off):
  yearly 19.99 | yearly welcome 13.99 | lifetime 39.99 | lifetime welcome 27.99
Play regional prices are scaled by target/old-base so local purchasing-power
differences in docs/price-table.md are preserved; US is set exactly.
Apple uses the USA price point + equalizations; existing subscribers are
grandfathered (preserveCurrentPrice=true) on subscription price increases.
"""
import datetime
import json
import os
import sys

import jwt
import requests
from google.auth.transport.requests import AuthorizedSession
from google.oauth2 import service_account

MODE = sys.argv[1] if len(sys.argv) > 1 else "inspect"
PKG = "com.roidnet.nooraniqaida.learnquran"
TARGETS = {  # product key -> (target USD, old Play base USD for scaling)
    "yearly": (19.99, 34.99),
    "yrdisc": (13.99, 23.33),
    "lifetime": (39.99, 69.99),
    "lifedisc": (27.99, 46.66),
}
PLAY_SUBS = {"yearly": "nq.pro_yearly", "yrdisc": "nq.pro_yrdisc"}
PLAY_OTPS = {"lifetime": "nq.pro_lifetime",
             "lifedisc": "nq.pro_lifetime_discount"}
ASC_SUBS = {"yearly": PKG + ".pro_yearly", "yrdisc": PKG + ".pro_yrdisc"}
ASC_IAPS = {"lifetime": PKG + ".pro_lifetime",
            "lifedisc": PKG + ".pro_lifetime_discount"}
RC_PROJECT = "projc5d230a7"


def money(v, cur):
    if cur in ("USD", "EUR", "GBP"):
        v = round(v) - 0.01 if v >= 10 else round(v, 2)
    elif v >= 100:
        v = round(v)
    else:
        v = round(v, 2)
    u = int(v)
    n = int(round((v - u) * 1e9))
    q = {"currencyCode": cur, "units": str(u)}
    if n:
        q["nanos"] = n
    return q


def price_val(p):
    return int(p.get("units", "0")) + p.get("nanos", 0) / 1e9


def scale_price(p, factor, target_usd, region):
    if region == "US":
        return money(target_usd, "USD")
    return money(price_val(p) * factor, p["currencyCode"])


# ---------------------------------------------------------------- Play
class Play:
    def __init__(self):
        creds = service_account.Credentials.from_service_account_file(
            "play-sa.json",
            scopes=["https://www.googleapis.com/auth/androidpublisher"])
        self.s = AuthorizedSession(creds)
        self.B = ("https://androidpublisher.googleapis.com/androidpublisher"
                  f"/v3/applications/{PKG}")

    def get_sub(self, pid):
        r = self.s.get(f"{self.B}/subscriptions/{pid}")
        print("PLAY GET sub", pid, r.status_code)
        return r.json() if r.ok else None

    def get_otp(self, pid):
        r = self.s.get(f"{self.B}/oneTimeProducts/{pid}")
        print("PLAY GET otp", pid, r.status_code)
        return r.json() if r.ok else None

    def show(self):
        for key, pid in PLAY_SUBS.items():
            sub = self.get_sub(pid)
            if not sub:
                continue
            for bp in sub.get("basePlans", []):
                regs = {rc["regionCode"]: rc["price"]
                        for rc in bp.get("regionalConfigs", [])}
                us = regs.get("US")
                sample = {r: price_val(regs[r]) for r in ("DE","TR","EG","SA","GB") if r in regs}
                print(f"PLAY {key} {pid} basePlan={bp.get('basePlanId')} "
                      f"state={bp.get('state')} regions={len(regs)} "
                      f"US={price_val(us) if us else None} sample={sample} "
                      f"otherUSD={price_val(bp['otherRegionsConfig']['usdPrice'])}")
        for key, pid in PLAY_OTPS.items():
            otp = self.get_otp(pid)
            if not otp:
                continue
            for po in otp.get("purchaseOptions", []):
                regs = {rc["regionCode"]: rc["price"] for rc in
                        po.get("regionalPricingAndAvailabilityConfigs", [])}
                us = regs.get("US")
                sample = {r: price_val(regs[r]) for r in ("DE","TR","EG","SA","GB") if r in regs}
                print(f"PLAY {key} {pid} option={po.get('purchaseOptionId')} "
                      f"state={po.get('state')} regions={len(regs)} "
                      f"US={price_val(us) if us else None} sample={sample} "
                      f"newUSD={price_val(po['newRegionsConfig']['usdPrice'])}")

    def apply(self):
        ok = True
        for key, pid in PLAY_SUBS.items():
            target, old_base = TARGETS[key]
            factor = target / old_base
            sub = self.get_sub(pid)
            if not sub:
                ok = False
                continue
            us = next((rc["price"] for bp in sub.get("basePlans", [])
                       for rc in bp.get("regionalConfigs", [])
                       if rc["regionCode"] == "US"), None)
            if us and abs(price_val(us) - target) < 0.005:
                print("PLAY", key, "already", target)
                continue
            for bp in sub.get("basePlans", []):
                for rc in bp.get("regionalConfigs", []):
                    rc["price"] = scale_price(rc["price"], factor, target,
                                              rc["regionCode"])
                o = bp.get("otherRegionsConfig")
                if o:
                    o["usdPrice"] = money(target, "USD")
                    o["eurPrice"] = money(target * 0.92, "EUR")
            r = self.s.patch(
                f"{self.B}/subscriptions/{pid}"
                "?updateMask=basePlans&regionsVersion.version=2026/01",
                json=sub)
            print("PLAY PATCH sub", pid, r.status_code,
                  "" if r.ok else r.text[:400])
            ok = ok and r.ok
        for key, pid in PLAY_OTPS.items():
            target, old_base = TARGETS[key]
            factor = target / old_base
            otp = self.get_otp(pid)
            if not otp:
                ok = False
                continue
            us = next((rc["price"] for po in otp.get("purchaseOptions", [])
                       for rc in po.get(
                           "regionalPricingAndAvailabilityConfigs", [])
                       if rc["regionCode"] == "US"), None)
            if us and abs(price_val(us) - target) < 0.005:
                print("PLAY", key, "already", target)
                continue
            for po in otp.get("purchaseOptions", []):
                for rc in po.get("regionalPricingAndAvailabilityConfigs", []):
                    rc["price"] = scale_price(rc["price"], factor, target,
                                              rc["regionCode"])
                n = po.get("newRegionsConfig")
                if n:
                    n["usdPrice"] = money(target, "USD")
                    n["eurPrice"] = money(target * 0.92, "EUR")
            rv = otp.get("regionsVersion", {}).get("version", "2026/01")
            r = self.s.post(f"{self.B}/oneTimeProducts:batchUpdate", json={
                "requests": [{
                    "oneTimeProduct": otp,
                    "updateMask": "purchaseOptions",
                    "regionsVersion": {"version": rv},
                    "allowMissing": False,
                    "latencyTolerance":
                        "PRODUCT_UPDATE_LATENCY_TOLERANCE_LATENCY_TOLERANT"}]})
            print("PLAY batchUpdate otp", pid, r.status_code,
                  "" if r.ok else r.text[:400])
            ok = ok and r.ok
        return ok


# ---------------------------------------------------------------- Apple
class Asc:
    API = "https://api.appstoreconnect.apple.com"

    def __init__(self):
        self.key = os.environ["ASC_KEY_P8"]
        self.kid = os.environ.get("ASC_KEY_ID") or "XNCL6YSP92"
        self.iss = (os.environ.get("ASC_ISSUER_ID")
                    or "b2ce6a35-e81a-49bf-8d70-71266b8ae739")

    def token(self):
        now = int(datetime.datetime.now(datetime.timezone.utc).timestamp())
        return jwt.encode({"iss": self.iss, "iat": now, "exp": now + 900,
                           "aud": "appstoreconnect-v1"}, self.key,
                          algorithm="ES256", headers={"kid": self.kid,
                                                      "typ": "JWT"})

    def call(self, method, path, body=None, **params):
        r = requests.request(
            method, self.API + path,
            headers={"Authorization": "Bearer " + self.token(),
                     "Content-Type": "application/json"},
            params=params, data=None if body is None else json.dumps(body),
            timeout=60)
        try:
            return r.status_code, r.json() if r.content else {}
        except Exception:
            return r.status_code, {"raw": r.text[:400]}

    def all(self, path, **params):
        out, url, first = [], path, True
        while url:
            if first:
                s, d = self.call("GET", url, **params)
                first = False
            else:
                r = requests.get(url, headers={
                    "Authorization": "Bearer " + self.token()}, timeout=60)
                s, d = r.status_code, r.json()
            if s >= 300:
                print("ASC GET", path, s, json.dumps(d)[:300])
                break
            out += d.get("data", [])
            url = (d.get("links") or {}).get("next")
        return out

    def catalog(self):
        apps = self.all("/v1/apps", **{"filter[bundleId]": PKG, "limit": 5})
        app = apps[0]
        print("ASC app", app["id"])
        subs = {}
        for g in self.all(f"/v1/apps/{app['id']}/subscriptionGroups"):
            for sub in self.all(f"/v1/subscriptionGroups/{g['id']}/subscriptions"):
                subs[sub["attributes"]["productId"]] = sub
        iaps = {i["attributes"]["productId"]: i
                for i in self.all(f"/v1/apps/{app['id']}/inAppPurchasesV2")}
        return subs, iaps

    def sub_usa_price(self, sub):
        s, d = self.call("GET", f"/v1/subscriptions/{sub['id']}/prices",
                         include="subscriptionPricePoint,territory", limit=200)
        inc = {i["id"]: i for i in d.get("included", [])}
        usa, count = None, 0
        for pr in d.get("data", []):
            count += 1
            rel = pr.get("relationships", {})
            ter = rel.get("territory", {}).get("data", {}).get("id")
            if ter == "USA":
                pp = inc.get(rel.get("subscriptionPricePoint", {})
                             .get("data", {}).get("id"), {})
                usa = pp.get("attributes", {}).get("customerPrice")
        return usa, count

    def iap_usa_price(self, iap):
        s, d = self.call(
            "GET", f"/v2/inAppPurchases/{iap['id']}/iapPriceSchedule",
            include="baseTerritory,manualPrices,"
                    "manualPrices.inAppPurchasePricePoint")
        if s >= 300 or not d.get("data"):
            return None
        for inc in d.get("included", []):
            if inc["type"] == "inAppPurchasePricePoints":
                return inc["attributes"].get("customerPrice")
        sched = d["data"]["id"]
        s2, d2 = self.call(
            "GET", f"/v1/inAppPurchasePriceSchedules/{sched}/manualPrices",
            include="inAppPurchasePricePoint", limit=50)
        for inc in d2.get("included", []):
            if inc["type"] == "inAppPurchasePricePoints":
                return inc["attributes"].get("customerPrice")
        print("ASC iap price schedule", sched, "manualPrices", s2,
              "rows", len(d2.get("data", [])))
        return None

    def show(self, subs, iaps):
        for key, pid in ASC_SUBS.items():
            sub = subs.get(pid)
            if not sub:
                print("ASC", key, pid, "MISSING")
                continue
            usa, count = self.sub_usa_price(sub)
            print(f"ASC {key} {pid} state={sub['attributes'].get('state')} "
                  f"USA={usa} priceRows={count}")
        for key, pid in ASC_IAPS.items():
            iap = iaps.get(pid)
            if not iap:
                print("ASC", key, pid, "MISSING")
                continue
            print(f"ASC {key} {pid} state={iap['attributes'].get('state')} "
                  f"USA={self.iap_usa_price(iap)}")

    @staticmethod
    def nearest(points, target):
        best = None
        for pp in points:
            price = float(pp["attributes"]["customerPrice"])
            if best is None or abs(price - target) < abs(best[1] - target):
                best = (pp, price)
        return best

    def apply(self, subs, iaps):
        ok = True
        # ASC requires a future startDate at least 2 days out.
        tomorrow = (datetime.date.today()
                    + datetime.timedelta(days=3)).isoformat()
        for key, pid in ASC_SUBS.items():
            target = TARGETS[key][0]
            sub = subs.get(pid)
            if not sub:
                ok = False
                continue
            usa, _ = self.sub_usa_price(sub)
            if usa is not None and abs(float(usa) - target) < 0.005:
                print("ASC", key, "already", usa)
                continue
            pts = self.all(f"/v1/subscriptions/{sub['id']}/pricePoints",
                           **{"filter[territory]": "USA", "limit": 200})
            print(f"ASC {key} USA pricePoints={len(pts)} sample="
                  f"{[x['attributes'] for x in pts[:2]]}")
            pp, price = self.nearest(pts, target)
            print(f"ASC {key} chosen point id={pp['id'][:40]} attrs={pp['attributes']}")
            eq = self.all(f"/v1/subscriptionPricePoints/{pp['id']}/equalizations")
            print(f"ASC {key} USA {usa} -> {price} equalizations={len(eq)} "
                  f"startDate={tomorrow} preserveCurrentPrice=true")

            def ter_of(e):
                t = (e["attributes"].get("territory") or e.get(
                    "relationships", {}).get("territory", {})
                    .get("data", {}).get("id"))
                if not t:
                    import base64
                    try:
                        pad = "=" * (-len(e["id"]) % 4)
                        t = json.loads(base64.urlsafe_b64decode(
                            e["id"] + pad)).get("t")
                    except Exception:
                        t = None
                return t

            targets = [(pp, "USA")] + [(e, ter_of(e)) for e in eq if ter_of(e)]
            created, failed = 0, []
            for epp, ter in targets:
                s, d = self.call("POST", "/v1/subscriptionPrices", {"data": {
                    "type": "subscriptionPrices",
                    "attributes": {"startDate": tomorrow,
                                   "preserveCurrentPrice": True},
                    "relationships": {
                        "subscription": {"data": {"type": "subscriptions",
                                                  "id": sub["id"]}},
                        "subscriptionPricePoint": {"data": {
                            "type": "subscriptionPricePoints",
                            "id": epp["id"]}},
                        "territory": {"data": {"type": "territories",
                                               "id": ter}}}}})
                if s < 300:
                    created += 1
                else:
                    failed.append((ter, s, json.dumps(d)[:800]))
            print(f"ASC {key} prices created {created}/{len(targets)}",
                  "failed sample", failed[:3])
            ok = ok and created > 0
        for key, pid in ASC_IAPS.items():
            target = TARGETS[key][0]
            iap = iaps.get(pid)
            if not iap:
                ok = False
                continue
            usa = self.iap_usa_price(iap)
            if usa is not None and abs(float(usa) - target) < 0.005:
                print("ASC", key, "already", usa)
                continue
            pts = self.all(f"/v2/inAppPurchases/{iap['id']}/pricePoints",
                           **{"filter[territory]": "USA"})
            pp, price = self.nearest(pts, target)
            s, d = self.call("POST", "/v1/inAppPurchasePriceSchedules", {
                "data": {"type": "inAppPurchasePriceSchedules",
                         "relationships": {
                             "inAppPurchase": {"data": {
                                 "type": "inAppPurchases", "id": iap["id"]}},
                             "baseTerritory": {"data": {
                                 "type": "territories", "id": "USA"}},
                             "manualPrices": {"data": [{
                                 "type": "inAppPurchasePrices",
                                 "id": "${price1}"}]}}},
                "included": [{"type": "inAppPurchasePrices", "id": "${price1}",
                              "attributes": {"startDate": None},
                              "relationships": {"inAppPurchasePricePoint": {
                                  "data": {"type": "inAppPurchasePricePoints",
                                           "id": pp["id"]}}}}]})
            print(f"ASC {key} USA {usa} -> {price} schedule POST {s}",
                  "" if s < 300 else json.dumps(d)[:300])
            ok = ok and s < 300
        return ok


# ---------------------------------------------------------------- RevenueCat
def show_rc():
    key = os.environ.get("REVENUECAT_DEV_KEY", "")
    if not key:
        print("RC no key in env, skipped")
        return
    for kind in ("products", "entitlements", "offerings"):
        r = requests.get(
            f"https://api.revenuecat.com/v2/projects/{RC_PROJECT}/{kind}",
            headers={"Authorization": f"Bearer {key}"},
            params={"limit": 100}, timeout=60)
        items = r.json().get("items", []) if r.ok else []
        ids = [i.get("store_identifier") or i.get("lookup_key")
               or i.get("id") for i in items]
        print(f"RC {kind} status={r.status_code} count={len(items)} ids={ids}")


def main():
    print("MODE", MODE, "TARGETS", {k: v[0] for k, v in TARGETS.items()})
    play = Play()
    asc = Asc()
    subs, iaps = asc.catalog()
    print("--- BEFORE ---")
    play.show()
    asc.show(subs, iaps)
    show_rc()
    if MODE not in ("apply", "restore-regions"):
        return 0
    print("--- APPLY ---")
    if MODE == "restore-regions":
        # One apply run re-scaled already-scaled regional prices; scale
        # non-US regions back by old_base/target. US/otherUSD unchanged.
        ok = True
        for key, pid in PLAY_SUBS.items():
            target, old_base = TARGETS[key]
            sub = play.get_sub(pid)
            for bp in sub.get("basePlans", []):
                for rc in bp.get("regionalConfigs", []):
                    if rc["regionCode"] != "US":
                        rc["price"] = money(price_val(rc["price"])
                                            * old_base / target,
                                            rc["price"]["currencyCode"])
            r = play.s.patch(
                f"{play.B}/subscriptions/{pid}"
                "?updateMask=basePlans&regionsVersion.version=2026/01",
                json=sub)
            print("PLAY restore sub", pid, r.status_code,
                  "" if r.ok else r.text[:300])
            ok = ok and r.ok
        for key, pid in PLAY_OTPS.items():
            target, old_base = TARGETS[key]
            otp = play.get_otp(pid)
            for po in otp.get("purchaseOptions", []):
                for rc in po.get("regionalPricingAndAvailabilityConfigs", []):
                    if rc["regionCode"] != "US":
                        rc["price"] = money(price_val(rc["price"])
                                            * old_base / target,
                                            rc["price"]["currencyCode"])
            rv = otp.get("regionsVersion", {}).get("version", "2026/01")
            r = play.s.post(f"{play.B}/oneTimeProducts:batchUpdate", json={
                "requests": [{"oneTimeProduct": otp,
                              "updateMask": "purchaseOptions",
                              "regionsVersion": {"version": rv},
                              "allowMissing": False,
                              "latencyTolerance":
                              "PRODUCT_UPDATE_LATENCY_TOLERANCE_LATENCY_TOLERANT"}]})
            print("PLAY restore otp", pid, r.status_code,
                  "" if r.ok else r.text[:300])
            ok = ok and r.ok
        print("--- AFTER ---")
        play.show()
        return 0 if ok else 1
    ok_play = play.apply()
    ok_asc = asc.apply(subs, iaps)
    print("--- AFTER ---")
    play.show()
    subs, iaps = asc.catalog()
    asc.show(subs, iaps)
    show_rc()
    print("RESULT play_ok", ok_play, "asc_ok", ok_asc)
    return 0 if (ok_play and ok_asc) else 1


if __name__ == "__main__":
    sys.exit(main())
