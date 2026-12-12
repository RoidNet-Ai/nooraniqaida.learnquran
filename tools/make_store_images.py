#!/usr/bin/env python3
"""Generate 10 localized, captioned store screenshots per locale/size.

Sources are the real localized captures in store/screenshots/<loc> (no fake
UI is drawn); each shot is framed on the app's green with a localized caption
reflecting the expanded 34-lesson content. Output is generated in CI and not
committed:

  Apple  store/ios/screenshots/<asc-locale>/APP_IPHONE_67/01..10.png (1290x2796)
         store/ios/screenshots/<asc-locale>/APP_IPAD_PRO_3GEN_129/01..10.png (2064x2752)
  Play   fastlane/metadata/android/<play-locale>/images/phoneScreenshots/01..10.png (1080x2160)
         .../sevenInchScreenshots/01..10.png (1200x1920)
         .../tenInchScreenshots/01..10.png (1600x2560)

Usage: make_store_images.py [apple|play|all]
"""
import os
import sys
from PIL import Image, ImageDraw, ImageFont

BG = (13, 92, 68)
FG = (255, 255, 255)
ACCENT = (240, 199, 94)

FONTS = {
    "ar": "assets/fonts/almarai/Almarai-ExtraBold.ttf",
    "ur": "assets/fonts/noto/NotoNastaliqUrdu.ttf",
    "bn": "assets/fonts/noto/NotoSansBengali-Bold.ttf",
}
DEFAULT_FONT = "assets/fonts/noto/NotoSans-Bold.ttf"

# (caption key order is fixed; screens cycle the five real captures, the
# second pass zooms into the relevant half so all ten shots differ)
SHOTS = [
    ("learn", "full"), ("alphabet", "full"), ("lesson14", "full"),
    ("lesson14", "top"), ("set0", "full"), ("surah1", "full"),
    ("learn", "bottom"), ("alphabet", "bottom"), ("set0", "bottom"),
    ("surah1", "top"),
]

CAPTIONS = {
    "en": ["34 lessons, step by step", "Letters and their sounds",
           "Vowels made easy", "Listen and repeat, offline",
           "Words and meanings", "Read short surahs",
           "Quizzes that teach", "No ads, ever",
           "In 9 languages", "From letters to Al-Fatiha"],
    "ar": ["٣٤ درسًا خطوة بخطوة", "الحروف وأصواتها", "الحركات بسهولة",
           "استمع وكرر دون إنترنت", "كلمات ومعانيها", "اقرأ السور القصيرة",
           "اختبارات تعلّمك", "بدون إعلانات أبدًا", "بتسع لغات",
           "من الحروف إلى الفاتحة"],
    "tr": ["34 ders, adım adım", "Harfler ve sesleri",
           "Harekeler kolayca", "Dinle ve tekrarla, çevrimdışı",
           "Kelimeler ve anlamları", "Kısa sureleri oku",
           "Öğreten testler", "Asla reklam yok", "9 dilde",
           "Harflerden Fatiha'ya"],
    "ur": ["۳۴ اسباق، قدم بہ قدم", "حروف اور ان کی آوازیں",
           "حرکات آسانی سے", "سنیں اور دہرائیں، آف لائن",
           "الفاظ اور معانی", "چھوٹی سورتیں پڑھیں",
           "سکھانے والے کوئز", "کبھی اشتہار نہیں", "۹ زبانوں میں",
           "حروف سے الفاتحہ تک"],
    "id": ["34 pelajaran, bertahap", "Huruf dan bunyinya",
           "Harakat jadi mudah", "Dengar dan ulangi, offline",
           "Kata dan artinya", "Baca surah pendek",
           "Kuis yang mengajar", "Tanpa iklan, selamanya",
           "Dalam 9 bahasa", "Dari huruf ke Al-Fatihah"],
    "fr": ["34 leçons, pas à pas", "Les lettres et leurs sons",
           "Les voyelles en douceur", "Écoutez et répétez, hors ligne",
           "Mots et significations", "Lisez les sourates courtes",
           "Des quiz qui enseignent", "Sans publicité, jamais",
           "En 9 langues", "Des lettres à Al-Fatiha"],
    "de": ["34 Lektionen, Schritt für Schritt", "Buchstaben und ihre Laute",
           "Vokalzeichen leicht gemacht", "Hören und wiederholen, offline",
           "Wörter und Bedeutungen", "Kurze Suren lesen",
           "Quizze, die lehren", "Niemals Werbung", "In 9 Sprachen",
           "Von Buchstaben zu Al-Fatiha"],
    "es": ["34 lecciones, paso a paso", "Las letras y sus sonidos",
           "Vocales sin esfuerzo", "Escucha y repite, sin conexión",
           "Palabras y significados", "Lee suras cortas",
           "Cuestionarios que enseñan", "Sin anuncios, nunca",
           "En 9 idiomas", "De las letras a Al-Fatiha"],
    "bn": ["৩৪টি পাঠ, ধাপে ধাপে", "অক্ষর ও তাদের ধ্বনি",
           "হরকত সহজে শিখুন", "শুনুন ও বলুন, অফলাইনে",
           "শব্দ ও অর্থ", "ছোট সূরা পড়ুন",
           "শেখানো কুইজ", "কখনো বিজ্ঞাপন নয়", "৯টি ভাষায়",
           "অক্ষর থেকে আল-ফাতিহা"],
}

APPLE_LOCALES = {"ar": "ar-SA", "en": "en-US", "tr": "tr", "bn": "bn",
                 "de": "de", "es": "es-ES", "fr": "fr", "id": "id-ID",
                 "ur": "ur"}
PLAY_LOCALES = {"ar": "ar", "en": "en-US", "tr": "tr-TR", "bn": "bn-BD",
                "de": "de-DE", "es": "es-ES", "fr": "fr-FR", "id": "id",
                "ur": "ur"}


def font_for(loc, size):
    return ImageFont.truetype(FONTS.get(loc, DEFAULT_FONT), size)


def wrap(draw, text, font, max_w):
    words, lines, cur = text.split(), [], ""
    for w in words:
        trial = (cur + " " + w).strip()
        if draw.textlength(trial, font=font) <= max_w or not cur:
            cur = trial
        else:
            lines.append(cur)
            cur = w
    if cur:
        lines.append(cur)
    return lines


def render(loc, idx, W, H):
    screen, mode = SHOTS[idx]
    framed = Image.open(f"store/screenshots/{loc}/{screen}.png").convert("RGB")
    # The in-repo captures are already marketing-framed; extract the real
    # phone UI (gold-bordered rectangle) so we do not double-frame or keep
    # the stale pre-expansion caption. Gold top border row = phone top.
    px = framed.load()
    top_y = 702
    for yy in range(300, 1600):
        gold = sum(1 for xx in range(150, 1140, 4)
                   if px[xx, yy][0] > 190 and 140 < px[xx, yy][1] < 215
                   and px[xx, yy][2] < 130)
        if gold > 150:
            top_y = yy
            break
    src = framed.crop((150, top_y + 8, 1140, framed.height))
    if screen == "learn":
        # Skip the progress card, which still reads "0 of 17 lessons".
        src = src.crop((0, int(src.height * 0.30), src.width, src.height))
    if mode == "top":
        src = src.crop((0, 0, src.width, int(src.height * 0.62)))
    elif mode == "bottom":
        src = src.crop((0, int(src.height * 0.38), src.width, src.height))
    out = Image.new("RGB", (W, H), BG)
    draw = ImageDraw.Draw(out)
    caption = CAPTIONS[loc][idx]
    size = int(W * 0.072)
    font = font_for(loc, size)
    lines = wrap(draw, caption, font, int(W * 0.86))
    while len(lines) > 2 and size > 24:
        size = int(size * 0.9)
        font = font_for(loc, size)
        lines = wrap(draw, caption, font, int(W * 0.86))
    line_h = int(size * (1.75 if loc == "ur" else 1.35))
    y = int(H * 0.045)
    for line in lines:
        draw.text((W // 2, y), line, font=font, fill=FG, anchor="ma")
        y += line_h
    bar_y = y + int(H * 0.012)
    draw.rounded_rectangle([W // 2 - W // 12, bar_y, W // 2 + W // 12,
                            bar_y + max(6, H // 300)], radius=8, fill=ACCENT)
    top = bar_y + int(H * 0.035)
    avail_h = H - top - int(H * 0.03)
    avail_w = int(W * 0.88)
    scale = min(avail_w / src.width, avail_h / src.height)
    shot = src.resize((round(src.width * scale), round(src.height * scale)),
                      Image.LANCZOS)
    x = (W - shot.width) // 2
    # rounded corners on the framed capture
    mask = Image.new("L", shot.size, 0)
    ImageDraw.Draw(mask).rounded_rectangle(
        [0, 0, shot.width, shot.height], radius=int(W * 0.035), fill=255)
    out.paste(shot, (x, top + max(0, (avail_h - shot.height) // 2)), mask)
    return out


def emit(loc, dst_dir, W, H, count=10):
    os.makedirs(dst_dir, exist_ok=True)
    for i in range(count):
        render(loc, i, W, H).save(os.path.join(dst_dir, f"{i + 1:02d}.png"),
                                  optimize=True)
    print(dst_dir, count, "screenshots", f"{W}x{H}")


def main():
    which = sys.argv[1] if len(sys.argv) > 1 else "all"
    for loc in CAPTIONS:
        if which in ("apple", "all"):
            base = f"store/ios/screenshots/{APPLE_LOCALES[loc]}"
            emit(loc, f"{base}/APP_IPHONE_67", 1290, 2796)
            emit(loc, f"{base}/APP_IPAD_PRO_3GEN_129", 2064, 2752)
        if which in ("play", "all"):
            base = f"fastlane/metadata/android/{PLAY_LOCALES[loc]}/images"
            # Play caps screenshots at 8 per language/device type
            # ("more than 8 screenshots for language en-US"); Apple allows 10.
            emit(loc, f"{base}/phoneScreenshots", 1080, 2160, count=8)
            emit(loc, f"{base}/sevenInchScreenshots", 1200, 1920, count=8)
            emit(loc, f"{base}/tenInchScreenshots", 1600, 2560, count=8)


if __name__ == "__main__":
    main()
