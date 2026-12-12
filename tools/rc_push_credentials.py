#!/usr/bin/env python3
"""Push store credentials from CI secrets into RevenueCat (API v2).

Reads the app's current credential flags, pushes only what is missing
(or everything, idempotently, if the flag shape is not recognised),
then re-reads and prints the flags again. Secret values are never
printed: logs show status codes, ids, names and booleans only.
"""
import json
import os
import sys
import urllib.error
import urllib.request

PROJECT = "projc5d230a7"  # القاعدة النورانية
BUNDLE = "com.roidnet.nooraniqaida.learnquran"
# App Store Connect API key id/issuer already configured in
# .github/workflows/ios-build.yml (identifiers, not secrets).
ASC_KEY_ID = os.environ.get("ASC_KEY_ID") or "XNCL6YSP92"
ASC_ISSUER_ID = (
    os.environ.get("ASC_ISSUER_ID") or "b2ce6a35-e81a-49bf-8d70-71266b8ae739"
)
BASE = "https://api.revenuecat.com/v2"
KEY = os.environ.get("REVENUECAT_DEV_KEY", "")


def call(method, path, body=None):
    data = json.dumps(body).encode() if body is not None else None
    req = urllib.request.Request(
        BASE + path,
        data=data,
        method=method,
        headers={
            "Authorization": f"Bearer {KEY}",
            "Content-Type": "application/json",
            "Accept": "application/json",
        },
    )
    try:
        with urllib.request.urlopen(req, timeout=60) as resp:
            return resp.status, json.loads(resp.read().decode() or "{}")
    except urllib.error.HTTPError as e:
        raw = e.read().decode("utf-8", "replace")
        try:
            parsed = json.loads(raw)
        except Exception:
            parsed = {"raw": raw[:300]}
        # Error bodies carry messages, not our secret values; still, only
        # surface the message/type fields.
        safe = {k: parsed.get(k) for k in ("message", "type") if k in parsed}
        return e.code, safe


SAFE_STRING_KEYS = {"id", "name", "type", "bundle_id", "package_name",
                    "project_id", "object"}


def sanitized(obj, prefix=""):
    """Key paths with boolean values / presence only; no secret values."""
    out = {}
    if isinstance(obj, dict):
        for k, v in obj.items():
            path = f"{prefix}{k}"
            if isinstance(v, bool):
                out[path] = v
            elif isinstance(v, dict):
                out.update(sanitized(v, path + "."))
            elif k in SAFE_STRING_KEYS and isinstance(v, str):
                out[path] = v
            elif any(t in k for t in ("configured", "vendor", "has_")):
                out[path] = bool(v)
    return out


def flags(app):
    """Best-effort credential flags from an app object; None = unknown."""
    flat = sanitized(app)
    def find(*needles):
        for path, value in flat.items():
            if isinstance(value, bool) and all(n in path for n in needles):
                return value
        return None
    return {
        "play_service_account": find("play", "configured"),
        "asc_api_key": find("app_store_connect", "configured"),
        "subscription_key": find("subscription", "configured"),
        "vendor_number": find("vendor"),
    }


def pem(name):
    v = os.environ.get(name, "").strip()
    if "\\n" in v and "\n" not in v:
        v = v.replace("\\n", "\n")
    return v


def main():
    if not KEY:
        print("REVENUECAT_DEV_KEY secret is empty; cannot call RevenueCat")
        return 1
    status, data = call("GET", f"/projects/{PROJECT}/apps?limit=50")
    print("list apps status", status)
    if status >= 300:
        print("error", data)
        return 1
    apps = data.get("items", [])
    for app in apps:
        print("app", json.dumps(sanitized(app), ensure_ascii=False))
    ios = next((a for a in apps if a.get("type") == "app_store"), None)
    play = next((a for a in apps if a.get("type") == "play_store"), None)
    if not ios or not play:
        print("missing app_store or play_store app in project")
        return 1

    before_ios, before_play = flags(ios), flags(play)
    print("BEFORE ios flags", before_ios)
    print("BEFORE play flags", before_play)

    # --- Apple: ASC API key + subscription (IAP) key ---
    app_store = {"bundle_id": BUNDLE}
    if before_ios["asc_api_key"] is not True:
        app_store.update({
            "app_store_connect_api_key": pem("ASC_KEY_P8"),
            "app_store_connect_api_key_id": ASC_KEY_ID,
            "app_store_connect_api_key_issuer": ASC_ISSUER_ID,
        })
    if before_ios["vendor_number"] is not True:
        # Vendor number provided by Muhammad (identifier, not a secret).
        app_store["app_store_connect_vendor_number"] = "91129713"
    if before_ios["subscription_key"] is not True:
        app_store.update({
            "subscription_private_key": pem("ASC_SUBSCRIPTION_KEY_P8"),
            "subscription_key_id": os.environ.get("ASC_SUBSCRIPTION_KEY_ID", ""),
            "subscription_key_issuer": os.environ.get(
                "ASC_SUBSCRIPTION_ISSUER_ID", ""),
        })
    if len(app_store) > 1:
        if not all(app_store.values()):
            print("a required Apple credential secret is empty; aborting push")
            return 1
        status, data = call(
            "POST", f"/projects/{PROJECT}/apps/{ios['id']}",
            {"app_store": app_store})
        print("update app_store app status", status)
        if status >= 300:
            print("error", data)
            return 1
    else:
        print("Apple credentials already configured; nothing to push")

    # --- Play: service account JSON ---
    if before_play["play_service_account"] is not True:
        sa = os.environ.get("FIREBASE_SA_JSON", "").strip()
        try:
            json.loads(sa)
        except Exception:
            print("FIREBASE_SA_JSON is not valid JSON; aborting Play push")
            return 1
        status, data = call(
            "POST", f"/projects/{PROJECT}/apps/{play['id']}",
            {"play_store": {
                "package_name": BUNDLE,
                "play_service_account_credentials_json": sa,
            }})
        print("update play_store app status", status)
        if status >= 300:
            print("error", data)
            return 1
    else:
        print("Play service account already configured; nothing to push")

    # --- Re-read and verify ---
    status, data = call("GET", f"/projects/{PROJECT}/apps?limit=50")
    print("re-list apps status", status)
    apps = data.get("items", [])
    ios = next((a for a in apps if a.get("type") == "app_store"), {})
    play = next((a for a in apps if a.get("type") == "play_store"), {})
    print("AFTER ios app", json.dumps(sanitized(ios), ensure_ascii=False))
    print("AFTER play app", json.dumps(sanitized(play), ensure_ascii=False))
    print("AFTER ios flags", flags(ios))
    print("AFTER play flags", flags(play))

    # --- Catalog sanity: products / entitlements / offerings (ids only) ---
    for kind in ("products", "entitlements", "offerings"):
        status, data = call("GET", f"/projects/{PROJECT}/{kind}?limit=100")
        items = data.get("items", []) if isinstance(data, dict) else []
        ids = [i.get("store_identifier") or i.get("lookup_key")
               or i.get("id") for i in items]
        print(kind, "status", status, "count", len(items), "ids", ids)
    return 0


if __name__ == "__main__":
    sys.exit(main())
