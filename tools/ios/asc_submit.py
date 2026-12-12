#!/usr/bin/env python3
"""Submit the prepared App Store version (+ IAPs) for review via ASC API.

Modes: inspect (read-only state) | submit.
Auth from env only: ASC_KEY_P8, ASC_KEY_ID, ASC_ISSUER_ID, BUNDLE_ID.
"""
import datetime
import json
import os
import sys

import jwt
import requests

MODE = sys.argv[1] if len(sys.argv) > 1 else "inspect"
API = "https://api.appstoreconnect.apple.com"
BUNDLE = os.environ.get("BUNDLE_ID", "com.roidnet.nooraniqaida.learnquran")


class Client:
    def __init__(self):
        self.key = os.environ["ASC_KEY_P8"]
        self.kid = os.environ.get("ASC_KEY_ID") or "XNCL6YSP92"
        self.iss = (os.environ.get("ASC_ISSUER_ID")
                    or "b2ce6a35-e81a-49bf-8d70-71266b8ae739")

    def token(self):
        now = int(datetime.datetime.now(datetime.timezone.utc).timestamp())
        return jwt.encode({"iss": self.iss, "iat": now, "exp": now + 900,
                           "aud": "appstoreconnect-v1"}, self.key,
                          algorithm="ES256",
                          headers={"kid": self.kid, "typ": "JWT"})

    def call(self, method, path, body=None, **params):
        r = requests.request(
            method, API + path,
            headers={"Authorization": "Bearer " + self.token(),
                     "Content-Type": "application/json"},
            params=params, data=None if body is None else json.dumps(body),
            timeout=60)
        try:
            return r.status_code, r.json() if r.content else {}
        except Exception:
            return r.status_code, {"raw": r.text[:500]}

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
                print("GET", path, s, json.dumps(d)[:400])
                break
            out += d.get("data", [])
            url = (d.get("links") or {}).get("next")
        return out


def main():
    c = Client()
    apps = c.all("/v1/apps", **{"filter[bundleId]": BUNDLE, "limit": 5})
    app = apps[0]
    print("app", app["id"], app["attributes"].get("name"),
          "contentRights", app["attributes"].get("contentRightsDeclaration"))
    versions = c.all(f"/v1/apps/{app['id']}/appStoreVersions",
                     **{"filter[platform]": "IOS", "limit": 10})
    target = None
    for v in versions:
        a = v["attributes"]
        print("version", a.get("versionString"), a.get("appStoreState"),
              a.get("releaseType"), "id", v["id"])
        if a.get("appStoreState") in ("PREPARE_FOR_SUBMISSION",
                                      "DEVELOPER_REJECTED", "REJECTED",
                                      "METADATA_REJECTED", "INVALID_BINARY"):
            target = v
    subs = []
    for g in c.all(f"/v1/apps/{app['id']}/subscriptionGroups"):
        subs += c.all(f"/v1/subscriptionGroups/{g['id']}/subscriptions")
    iaps = c.all(f"/v1/apps/{app['id']}/inAppPurchasesV2")
    for sub in subs:
        print("sub", sub["attributes"]["productId"],
              sub["attributes"].get("state"))
    for iap in iaps:
        print("iap", iap["attributes"]["productId"],
              iap["attributes"].get("state"))
    # Existing review submissions
    for rs in c.all(f"/v1/apps/{app['id']}/reviewSubmissions",
                    **{"filter[platform]": "IOS", "limit": 10}):
        print("reviewSubmission", rs["id"], rs["attributes"])
    if target:
        # Screenshot inventory per locale/display size with delivery states.
        for loc in c.all(
                f"/v1/appStoreVersions/{target['id']}"
                "/appStoreVersionLocalizations", limit=50):
            locale = loc["attributes"].get("locale")
            sets = c.all(
                f"/v1/appStoreVersionLocalizations/{loc['id']}"
                "/appScreenshotSets", limit=50)
            if not sets:
                print("SHOTS", locale, "NO SETS")
            for st in sets:
                shots = c.all(
                    f"/v1/appScreenshotSets/{st['id']}/appScreenshots",
                    limit=50)
                states = []
                for sh in shots:
                    delivery = (sh["attributes"].get("assetDeliveryState")
                                or {})
                    states.append(delivery.get("state"))
                print("SHOTS", locale,
                      st["attributes"].get("screenshotDisplayType"),
                      "count", len(shots), "states", states)
            previews = c.all(
                f"/v1/appStoreVersionLocalizations/{loc['id']}"
                "/appPreviewSets", limit=50)
            print("PREVIEWS", locale, "sets", len(previews),
                  [p["attributes"].get("previewType") for p in previews])
        s, d = c.call("GET",
                      f"/v1/appStoreVersions/{target['id']}/build")
        b = (d.get("data") or {}).get("attributes") or {}
        print("attached build", s, b.get("version"),
              b.get("processingState"))
    if MODE != "submit":
        return 0
    if not target:
        print("BLOCKER no editable version")
        return 1
    # Content rights: we hold rights to our own app content.
    if not app["attributes"].get("contentRightsDeclaration"):
        s, d = c.call("PATCH", f"/v1/apps/{app['id']}", {"data": {
            "type": "apps", "id": app["id"],
            "attributes": {"contentRightsDeclaration":
                           "USES_THIRD_PARTY_CONTENT"}}})
        print("contentRightsDeclaration PATCH", s,
              "" if s < 300 else json.dumps(d)[:300])
    # Create (or reuse open) review submission.
    submission = None
    for rs in c.all(f"/v1/apps/{app['id']}/reviewSubmissions",
                    **{"filter[platform]": "IOS", "limit": 10}):
        if rs["attributes"].get("state") in ("READY_FOR_REVIEW",
                                             "UNRESOLVED_ISSUES"):
            submission = rs
    if not submission:
        s, d = c.call("POST", "/v1/reviewSubmissions", {"data": {
            "type": "reviewSubmissions",
            "attributes": {"platform": "IOS"},
            "relationships": {"app": {"data": {"type": "apps",
                                               "id": app["id"]}}}}})
        print("create reviewSubmission", s,
              "" if s < 300 else json.dumps(d)[:500])
        if s >= 300:
            return 1
        submission = d["data"]
    print("submission", submission["id"], submission["attributes"])

    def add_item(rel_type, rel_id, label):
        s, d = c.call("POST", "/v1/reviewSubmissionItems", {"data": {
            "type": "reviewSubmissionItems",
            "relationships": {
                "reviewSubmission": {"data": {
                    "type": "reviewSubmissions", "id": submission["id"]}},
                rel_type: {"data": {"type": {
                    "appStoreVersion": "appStoreVersions",
                    "inAppPurchaseV2": "inAppPurchases",
                    "subscription": "subscriptions"}[rel_type],
                    "id": rel_id}}}}})
        print("add", label, s, "" if s < 300 else json.dumps(d)[:400])
        return s

    add_item("appStoreVersion", target["id"],
             "version " + target["attributes"].get("versionString", ""))
    for sub in subs:
        if sub["attributes"].get("state") == "READY_TO_SUBMIT":
            add_item("subscription", sub["id"],
                     sub["attributes"]["productId"])
    for iap in iaps:
        if iap["attributes"].get("state") == "READY_TO_SUBMIT":
            add_item("inAppPurchaseV2", iap["id"],
                     iap["attributes"]["productId"])
    s, d = c.call("PATCH", f"/v1/reviewSubmissions/{submission['id']}",
                  {"data": {"type": "reviewSubmissions",
                            "id": submission["id"],
                            "attributes": {"submitted": True}}})
    print("submit PATCH", s, json.dumps(d)[:600])
    # Verify state.
    s, d = c.call("GET", f"/v1/reviewSubmissions/{submission['id']}")
    print("submission after", s, (d.get("data") or {}).get("attributes"))
    for v in c.all(f"/v1/apps/{app['id']}/appStoreVersions",
                   **{"filter[platform]": "IOS", "limit": 10}):
        a = v["attributes"]
        print("version after", a.get("versionString"),
              a.get("appStoreState"))
    return 0 if s < 300 else 1


if __name__ == "__main__":
    sys.exit(main())
