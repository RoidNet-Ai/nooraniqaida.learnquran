# -*- coding: utf-8 -*-
"""Copy lifted from tools/make_store_images.py so the gates can read it.

Extracted by AST, not retyped. No price, no free claim, no ranking claim.
"""

SHOTS = [('learn', 'full'),
 ('alphabet', 'full'),
 ('lesson14', 'full'),
 ('lesson14', 'top'),
 ('set0', 'full'),
 ('surah1', 'full'),
 ('learn', 'bottom'),
 ('alphabet', 'bottom'),
 ('set0', 'bottom'),
 ('surah1', 'top')]

CAPTIONS = {'en': ['34 lessons, step by step',
        'Letters and their sounds',
        'Vowels made easy',
        'Listen and repeat, offline',
        'Words and meanings',
        'Read short surahs',
        'Quizzes that teach',
        'No ads, ever',
        'In 9 languages',
        'From letters to Al-Fatiha'],
 'ar': ['٣٤ درسًا خطوة بخطوة',
        'الحروف وأصواتها',
        'الحركات بسهولة',
        'استمع وكرر دون إنترنت',
        'كلمات ومعانيها',
        'اقرأ السور القصيرة',
        'اختبارات تعلّمك',
        'بدون إعلانات أبدًا',
        'بتسع لغات',
        'من الحروف إلى الفاتحة'],
 'tr': ['34 ders, adım adım',
        'Harfler ve sesleri',
        'Harekeler kolayca',
        'Dinle ve tekrarla, çevrimdışı',
        'Kelimeler ve anlamları',
        'Kısa sureleri oku',
        'Öğreten testler',
        'Asla reklam yok',
        '9 dilde',
        "Harflerden Fatiha'ya"],
 'ur': ['۳۴ اسباق، قدم بہ قدم',
        'حروف اور ان کی آوازیں',
        'حرکات آسانی سے',
        'سنیں اور دہرائیں، آف لائن',
        'الفاظ اور معانی',
        'چھوٹی سورتیں پڑھیں',
        'سکھانے والے کوئز',
        'کبھی اشتہار نہیں',
        '۹ زبانوں میں',
        'حروف سے الفاتحہ تک'],
 'id': ['34 pelajaran, bertahap',
        'Huruf dan bunyinya',
        'Harakat jadi mudah',
        'Dengar dan ulangi, offline',
        'Kata dan artinya',
        'Baca surah pendek',
        'Kuis yang mengajar',
        'Tanpa iklan, selamanya',
        'Dalam 9 bahasa',
        'Dari huruf ke Al-Fatihah'],
 'fr': ['34 leçons, pas à pas',
        'Les lettres et leurs sons',
        'Les voyelles en douceur',
        'Écoutez et répétez, hors ligne',
        'Mots et significations',
        'Lisez les sourates courtes',
        'Des quiz qui enseignent',
        'Sans publicité, jamais',
        'En 9 langues',
        'Des lettres à Al-Fatiha'],
 'de': ['34 Lektionen, Schritt für Schritt',
        'Buchstaben und ihre Laute',
        'Vokalzeichen leicht gemacht',
        'Hören und wiederholen, offline',
        'Wörter und Bedeutungen',
        'Kurze Suren lesen',
        'Quizze, die lehren',
        'Niemals Werbung',
        'In 9 Sprachen',
        'Von Buchstaben zu Al-Fatiha'],
 'es': ['34 lecciones, paso a paso',
        'Las letras y sus sonidos',
        'Vocales sin esfuerzo',
        'Escucha y repite, sin conexión',
        'Palabras y significados',
        'Lee suras cortas',
        'Cuestionarios que enseñan',
        'Sin anuncios, nunca',
        'En 9 idiomas',
        'De las letras a Al-Fatiha'],
 'bn': ['৩৪টি পাঠ, ধাপে ধাপে',
        'অক্ষর ও তাদের ধ্বনি',
        'হরকত সহজে শিখুন',
        'শুনুন ও বলুন, অফলাইনে',
        'শব্দ ও অর্থ',
        'ছোট সূরা পড়ুন',
        'শেখানো কুইজ',
        'কখনো বিজ্ঞাপন নয়',
        '৯টি ভাষায়',
        'অক্ষর থেকে আল-ফাতিহা']}

def as_frames():
    frames = []
    for name, val in globals().items():
        if not isinstance(val, (dict, list)) or not val:
            continue
        entries = val.values() if isinstance(val, dict) else [val]
        for lang, caps in (val.items() if isinstance(val, dict) else [("", val)]):
            if not isinstance(caps, list):
                continue
            for e in caps:
                texts = [x for x in (e if isinstance(e, (list, tuple)) else [e]) if isinstance(x, str)]
                if not texts:
                    continue
                frames.append({"lang": str(lang), "pill": "", "sub": " ".join(texts[1:]),
                               "lines": [[(texts[0], True)]]})
    return frames


def as_brand():
    return {"brand": {}}
