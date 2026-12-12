#!/usr/bin/env python3
"""App Store product-page assets for Noorani Qaida (9 locales).

Modes:
  inspect  read-only: screenshots, placements (header/search), asset
           library, and Play listing image counts per locale/type.
  header   generate 3840x1646 product-page headers + 3840x2560
           search-result assets per locale, upload to the Asset Library
           and place them (PRODUCT_PAGE_HEADER_ASSET /
           SEARCH_RESULTS_ASSET) on the current version localizations.
           Never touches the review submission.

Credentials come from CI secrets via env only; values are never printed.
Placement API shape follows the proven yds implementation.
"""
import json
import os
import sys
import time

import jwt
import requests

API = "https://api.appstoreconnect.apple.com"
BUNDLE = os.environ.get("BUNDLE_ID", "com.roidnet.nooraniqaida.learnquran")
# ASC locale -> (source locale, title, subtitle)
LOCALES = {
    "ar-SA": ("ar", "القاعدة النورانية", "٣٤ درسًا لتعلم قراءة القرآن"),
    "en-US": ("en", "Noorani Qaida", "34 lessons to read the Quran"),
    "tr": ("tr", "Noorani Qaida", "Kur'an okumak için 34 ders"),
    "bn-BD": ("bn", "Noorani Qaida", "কুরআন পড়ার ৩৪টি পাঠ"),
    "de-DE": ("de", "Noorani Qaida", "34 Lektionen zum Quranlesen"),
    "es-ES": ("es", "Noorani Qaida", "34 lecciones para leer el Corán"),
    "fr-FR": ("fr", "Noorani Qaida", "34 leçons pour lire le Coran"),
    "id": ("id", "Noorani Qaida", "34 pelajaran membaca Al-Qur'an"),
    "ur-PK": ("ur", "القاعدة النورانية", "قرآن پڑھنے کے ۳۴ اسباق"),
}
RTL = {"ar-SA", "ur-PK"}


class Client:
    def __init__(self):
        self._token = None
        self._exp = 0

    def token(self):
        if time.time() > self._exp - 60:
            now = int(time.time())
            self._exp = now + 900
            self._token = jwt.encode(
                {"iss": os.environ["ASC_ISSUER_ID"], "iat": now,
                 "exp": self._exp, "aud": "appstoreconnect-v1"},
                os.environ["ASC_KEY_P8"], algorithm="ES256",
                headers={"kid": os.environ["ASC_KEY_ID"], "typ": "JWT"})
        return self._token

    def call(self, method, path, body=None, params=None):
        headers = {"Authorization": "Bearer " + self.token()}
        if body is not None:
            headers["Content-Type"] = "application/json"
        r = requests.request(method, API + path, headers=headers,
                             params=params, json=body, timeout=120)
        try:
            data = r.json()
        except ValueError:
            data = {"raw": r.text[:500]}
        return r.status_code, data

    def all(self, path, params=None):
        out, url = [], path
        while url:
            status, data = self.call("GET", url, params=params)
            if status >= 400:
                print("GET", url, status, json.dumps(data)[:400])
                return out
            out.extend(data.get("data", []))
            nxt = (data.get("links") or {}).get("next")
            url = nxt[len(API):] if nxt else None
            params = None
        return out


def find_app(client):
    status, data = client.call(
        "GET", "/v1/apps", params={"filter[bundleId]": BUNDLE, "limit": 5})
    apps = data.get("data", []) if status < 400 else []
    return apps[0] if apps else None


def inspect_app(client):
    app = find_app(client)
    if not app:
        print("APP", BUNDLE, "NOT FOUND")
        return None
    print("APP", app["id"], BUNDLE, app["attributes"].get("name"))
    vers = client.all(f"/v1/apps/{app['id']}/appStoreVersions",
                      params={"limit": 10})
    for v in vers[:3]:
        a = v["attributes"]
        print("  VERSION", a.get("versionString"), a.get("appStoreState"))
    if not vers:
        return app
    ver = vers[0]
    locs = client.all(
        f"/v1/appStoreVersions/{ver['id']}/appStoreVersionLocalizations",
        params={"limit": 50})
    for loc in sorted(locs, key=lambda x: x["attributes"].get("locale", "")):
        locale = loc["attributes"].get("locale")
        parts = []
        for s in client.all(
                f"/v1/appStoreVersionLocalizations/{loc['id']}"
                "/appScreenshotSets", params={"limit": 50}):
            shots = client.all(
                f"/v1/appScreenshotSets/{s['id']}/appScreenshots",
                params={"limit": 50})
            states = {}
            for sh in shots:
                st = (sh["attributes"].get("assetDeliveryState")
                      or {}).get("state")
                states[st] = states.get(st, 0) + 1
            parts.append(f"{s['attributes'].get('screenshotDisplayType')}"
                         f"={len(shots)}{states}")
        previews = client.all(
            f"/v1/appStoreVersionLocalizations/{loc['id']}/appPreviewSets",
            params={"limit": 50})
        ptypes = {}
        for p in client.all(
                f"/v1/appStoreVersionLocalizations/{loc['id']}/placements",
                params={"limit": 200}):
            t = p["attributes"].get("placementType")
            ptypes[t] = ptypes.get(t, 0) + 1
        print(f"  LOC {locale} screenshots[{'; '.join(parts) or 'NONE'}]"
              f" previewSets={len(previews)} placements{ptypes}")
    status, lib = client.call("GET", f"/v1/apps/{app['id']}/assetLibrary")
    if status < 400 and lib.get("data"):
        lib_id = lib["data"]["id"]
        images = client.all(f"/v1/appAssetLibraries/{lib_id}/images",
                            params={"limit": 200})
        cats = {}
        for im in images:
            key = (im["attributes"].get("category"),
                   im["attributes"].get("state"))
            cats[key] = cats.get(key, 0) + 1
        print(f"  ASSETLIBRARY {lib_id} images={len(images)} {cats}")
        for im in images:
            if im["attributes"].get("category") == "CREATIVE_ASSETS":
                a = im["attributes"]
                print(f"    CREATIVE {a.get('referenceName')}"
                      f" file={a.get('fileName')} state={a.get('state')}"
                      f" spec={a.get('specId')}")
    else:
        print("  ASSETLIBRARY status", status, json.dumps(lib)[:300])
    return app


def play_images():
    raw = os.environ.get("PLAY_SA_JSON")
    if not raw:
        print("PLAY images skipped (no PLAY_SA_JSON)")
        return
    from google.auth.transport.requests import AuthorizedSession
    from google.oauth2 import service_account
    creds = service_account.Credentials.from_service_account_info(
        json.loads(raw),
        scopes=["https://www.googleapis.com/auth/androidpublisher"])
    s = AuthorizedSession(creds)
    base = ("https://androidpublisher.googleapis.com/androidpublisher/v3"
            f"/applications/{BUNDLE}")
    e = s.post(base + "/edits", json={})
    if not e.ok:
        print("PLAY edit", e.status_code, e.text[:300])
        return
    eid = e.json()["id"]
    try:
        r = s.get(f"{base}/edits/{eid}/listings")
        for listing in (r.json().get("listings", []) if r.ok else []):
            lang = listing.get("language")
            counts = {}
            for image_type in ("icon", "featureGraphic", "phoneScreenshots",
                               "sevenInchScreenshots", "tenInchScreenshots"):
                ir = s.get(f"{base}/edits/{eid}/listings/{lang}/{image_type}")
                counts[image_type] = (len(ir.json().get("images", []))
                                      if ir.ok else f"err{ir.status_code}")
            print("PLAY", lang, counts)
    finally:
        s.delete(f"{base}/edits/{eid}")


def make_creative(locale, W, H, out_path):
    """Header/search creative from real localized captures + app icon."""
    sys.path.insert(0, "tools")
    import make_store_images as msi
    from PIL import Image, ImageDraw, ImageFilter, ImageFont
    src_loc, title, subtitle = LOCALES[locale]
    rtl = locale in RTL
    top, bottom = (8, 64, 46), (15, 106, 78)
    bg = Image.new("RGB", (1, H))
    for y in range(H):
        t = y / H
        bg.putpixel((0, y), tuple(int(top[i] + (bottom[i] - top[i]) * t)
                                   for i in range(3)))
    img = bg.resize((W, H))
    draw = ImageDraw.Draw(img, "RGBA")
    cx = 260 if rtl else W - 260
    draw.ellipse([cx - 760, -760, cx + 760, 760], fill=(240, 199, 94, 255))
    draw.ellipse([cx - 1050, -1050, cx + 1050, 1050],
                 outline=(240, 199, 94, 70), width=90)
    # two framed real screenshots on the visual side
    phone_h = int(H * 0.94)
    for i, idx in enumerate((0, 5)):
        shot = msi.render(src_loc, idx, 1290, 2796)
        pw = int(shot.width * phone_h / shot.height)
        shot = shot.resize((pw, phone_h), Image.LANCZOS)
        mask = Image.new("L", shot.size, 0)
        ImageDraw.Draw(mask).rounded_rectangle(
            [0, 0, shot.width, shot.height], radius=90, fill=255)
        x = 180 + i * 620 if rtl else W - 180 - shot.width - i * 620
        y = int(H * 0.09) + i * int(H * 0.08)
        shadow = Image.new("RGBA", (shot.width + 80, shot.height + 80),
                           (0, 0, 0, 0))
        ImageDraw.Draw(shadow).rounded_rectangle(
            [40, 40, shot.width + 40, shot.height + 40], radius=100,
            fill=(0, 0, 0, 120))
        blurred = shadow.filter(ImageFilter.GaussianBlur(30))
        img.paste(blurred, (x - 40, y - 20), blurred)
        img.paste(shot, (x, y), mask)
    icon = Image.open("assets/icon/icon.png").convert("RGB")
    icon = icon.resize((430, 430), Image.LANCZOS)
    mask = Image.new("L", icon.size, 0)
    ImageDraw.Draw(mask).rounded_rectangle([0, 0, 430, 430], radius=96,
                                           fill=255)
    text_x = W - 420 if rtl else 420
    anchor = "ra" if rtl else "la"
    img.paste(icon, (text_x - 430 if rtl else text_x, int(H * 0.18)), mask)
    draw = ImageDraw.Draw(img)
    title_font = ImageFont.truetype(
        msi.FONTS.get(src_loc, msi.DEFAULT_FONT), 240)
    sub_font = ImageFont.truetype(
        msi.FONTS.get(src_loc, msi.DEFAULT_FONT), 104)
    # shrink title to fit the text half
    while draw.textlength(title, font=title_font) > W * 0.40:
        title_font = ImageFont.truetype(
            msi.FONTS.get(src_loc, msi.DEFAULT_FONT),
            title_font.size - 12)
    draw.text((text_x, int(H * 0.48)), title, font=title_font,
              fill=(255, 255, 255), anchor=anchor)
    draw.text((text_x, int(H * 0.48) + 330), subtitle, font=sub_font,
              fill=(220, 242, 230), anchor=anchor)
    os.makedirs(os.path.dirname(out_path), exist_ok=True)
    img.save(out_path, "PNG")
    print("CREATIVE generated", out_path, img.size,
          os.path.getsize(out_path))


def upload_image(client, lib_id, path, reference):
    data = open(path, "rb").read()
    status, body = client.call("POST", "/v1/appAssetLibraryImages", {
        "data": {"type": "appAssetLibraryImages",
                 "attributes": {"fileName": os.path.basename(path),
                                "fileSize": len(data),
                                "category": "CREATIVE_ASSETS",
                                "referenceName": reference},
                 "relationships": {"assetLibrary": {
                     "data": {"type": "appAssetLibraries", "id": lib_id}}}}})
    print("UPLOAD reserve", reference, "status", status)
    if status >= 400:
        print(json.dumps(body)[:800])
        return None
    image = body["data"]
    for op in image["attributes"].get("uploadOperations", []):
        headers = {h["name"]: h["value"] for h in op.get("requestHeaders", [])}
        part = data[op["offset"]:op["offset"] + op["length"]]
        r = requests.request(op["method"], op["url"], headers=headers,
                             data=part, timeout=300)
        print("UPLOAD part status", r.status_code, "len", len(part))
        if r.status_code >= 400:
            print(r.text[:400])
            return None
    status, body = client.call(
        "PATCH", f"/v1/appAssetLibraryImages/{image['id']}",
        {"data": {"type": "appAssetLibraryImages", "id": image["id"],
                  "attributes": {"uploaded": True}}})
    print("UPLOAD commit", reference, "status", status)
    if status >= 400:
        print(json.dumps(body)[:800])
        return None
    for _ in range(30):
        status, body = client.call(
            "GET", f"/v1/appAssetLibraryImages/{image['id']}")
        state = body.get("data", {}).get("attributes", {}).get("state")
        print("UPLOAD state", reference, state)
        if state in ("PREPARE_FOR_SUBMISSION", "FAILED", "APPROVED",
                     "ACTIVE"):
            a = body["data"]["attributes"]
            print("UPLOAD done", reference, "id", image["id"],
                  "spec", a.get("specId"), "details", a.get("stateDetails"))
            return image["id"] if state != "FAILED" else None
        time.sleep(10)
    return image["id"]


def header_mode(client, kinds=("header", "search")):
    app = inspect_app(client)
    if not app:
        return 1
    status, lib = client.call("GET", f"/v1/apps/{app['id']}/assetLibrary")
    lib_id = lib["data"]["id"]
    vers = client.all(f"/v1/apps/{app['id']}/appStoreVersions",
                      params={"limit": 10})
    ver = vers[0]
    print("HEADER target version", ver["attributes"].get("versionString"),
          ver["attributes"].get("appStoreState"))
    locs = {loc["attributes"].get("locale"): loc for loc in client.all(
        f"/v1/appStoreVersions/{ver['id']}/appStoreVersionLocalizations",
        params={"limit": 50})}
    existing = {im["attributes"].get("referenceName"): im["id"]
                for im in client.all(
                    f"/v1/appAssetLibraries/{lib_id}/images",
                    params={"limit": 200})}
    for locale in LOCALES:
        if locale not in locs:
            print("PLACE", locale, "no localization, skipped")
            continue
        for kind, placement, size in (
                ("header", "PRODUCT_PAGE_HEADER_ASSET", (3840, 1646)),
                ("search", "APP_STORE_SEARCH_RESULTS_ASSET", (3840, 2560))):
            if kind not in kinds:
                continue
            path = f"store/ios/{kind}/{locale}.png"
            make_creative(locale, size[0], size[1], path)
            reference = f"nooraniqaida {kind} {locale}"
            image_id = existing.get(reference)
            if image_id:
                print("UPLOAD reuse", reference, image_id)
            else:
                image_id = upload_image(client, lib_id, path, reference)
            if not image_id:
                continue
            status, body = client.call("POST", "/v1/appAssetLibraryPlacements", {
                "data": {"type": "appAssetLibraryPlacements",
                         "attributes": {"placementType": placement},
                         "relationships": {
                             "image": {"data": {
                                 "type": "appAssetLibraryImages",
                                 "id": image_id}},
                             "appStoreVersionLocalization": {
                                 "data": {
                                     "type": "appStoreVersionLocalizations",
                                     "id": locs[locale]["id"]}}}}})
            print("PLACE", kind, locale, "status", status)
            print(json.dumps(body)[:600])
    print("HEADER final state:")
    inspect_app(client)
    return 0


def main():
    mode = sys.argv[1] if len(sys.argv) > 1 else "inspect"
    client = Client()
    if mode == "header":
        return header_mode(client)
    if mode == "search":
        return header_mode(client, kinds=("search",))
    inspect_app(client)
    play_images()
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
