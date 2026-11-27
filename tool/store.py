# -*- coding: utf-8 -*-
# Generates store/listing_<lang>.md. Working app name; confirm before publishing.
import os
D = {}
D['en'] = dict(
 title='Noorani Qaida & Quran Reading',
 short='Learn Arabic letters and read the Quran step by step, with audio for each ayah.',
 body='''Start from the first letter and work toward reading the Quran.

LEARN
- 17 short lessons that follow the Noorani Qaida: the 28 letters, their shapes, short and long vowels, tanween, sukoon, shaddah, noon and meem rules, sun and moon letters.
- A quiz after each lesson, a daily streak and a review quiz that brings back what you missed.
- A letter page with the four shapes of each letter and a note on the harder sounds.

WORDS
- The most frequent word forms in the Quran, counted from the Quran text itself, in sets of 50.
- A short list of very common words with one-word meanings, and quizzes on reading and meaning.

READ
- All 114 surahs in the Uthmani script, free, with a reciter for each ayah (streamed, internet needed).
- Mark the ayahs you have read and change the text size.

FREE AND PRO
Free: the full Quran reader, Qaida lessons 1 to 8, the first 30 core words and one frequent-word set. Pro unlocks the rest and removes ads. Choose monthly or yearly (both renew automatically until you cancel in your store account settings) or a one-time lifetime purchase.

GOOD TO KNOW
- This is a learning aid. Latin readings are simplified. A teacher is the best way to learn exact pronunciation and tajweed.
- Quran text: Tanzil Project (tanzil.net), unmodified. Audio: Islamic Network.
- No Quran translation is included.
- Languages: English, Urdu, Arabic, Turkish, Indonesian, French, German.''')
D['ar'] = dict(
 title='القاعدة النورانية والقرآن',
 short='تعلّم الحروف العربية واقرأ القرآن خطوة بخطوة، مع قارئ لكل آية.',
 body='''ابدأ من الحرف الأول وتدرّج نحو قراءة القرآن.

تعلّم
- ١٧ درسًا قصيرًا على منهج القاعدة النورانية: الحروف الثمانية والعشرون وأشكالها والحركات القصيرة والطويلة والتنوين والسكون والشدة وأحكام النون والميم والحروف الشمسية والقمرية.
- اختبار بعد كل درس وسلسلة أيام ومراجعة تعيد إليك ما أخطأت فيه.
- صفحة لكل حرف بأشكاله الأربعة وملاحظة عن الأصوات الأصعب.

الكلمات
- أكثر صيغ الكلمات تكرارًا في القرآن، محسوبة من نص القرآن نفسه، في مجموعات من ٥٠.
- قائمة قصيرة بكلمات شائعة جدًا بمعاني مفردة، واختبارات في القراءة والمعنى.

اقرأ
- كل السور الـ١١٤ بالرسم العثماني، مجانًا، مع قارئ لكل آية (بثّ مباشر ويلزم الإنترنت).
- علّم الآيات التي قرأتها وغيّر حجم الخط.

مجاني وبرو
مجانًا: قارئ القرآن كاملًا ودروس القاعدة من ١ إلى ٨ وأول ٣٠ كلمة أساسية ومجموعة واحدة من الكلمات الشائعة. برو يفتح الباقي ويزيل الإعلانات. اختر الاشتراك الشهري أو السنوي (يتجددان تلقائيًا حتى تلغيهما من إعدادات حساب المتجر) أو شراء مدى الحياة مرة واحدة.

جدير بالعلم
- هذا تطبيق للمساعدة على التعلّم. القراءة باللاتينية مبسّطة. وأفضل طريق لإتقان النطق والتجويد هو المعلّم.
- نص القرآن: مشروع تنزيل (tanzil.net) دون تعديل. الصوت: Islamic Network.
- لا تتضمن النسخة ترجمة للقرآن.
- اللغات: الإنجليزية والأردية والعربية والتركية والإندونيسية والفرنسية والألمانية.''')
D['tr'] = dict(
 title='Nuranî Kaide ve Kur\'an Okuma',
 short='Arap harflerini öğrenin, Kur\'an\'ı adım adım okuyun; her âyet için bir kâri.',
 body='''İlk harften başlayın, Kur\'an okumaya doğru ilerleyin.

ÖĞRENİN
- Nuranî Kaide\'yi izleyen 17 kısa ders: 28 harf, biçimleri, kısa ve uzun sesliler, tenvin, sükun, şedde, nun ve mim kuralları, güneş ve ay harfleri.
- Her dersten sonra sınav, günlük seri ve kaçırdıklarınızı geri getiren tekrar sınavı.
- Her harf için dört biçimi gösteren sayfa ve zor seslere dair not.

KELİMELER
- Kur\'an\'da en sık geçen kelime biçimleri, Kur\'an metninden sayılmış, 50\'şerli setler halinde.
- Çok yaygın kelimelerden oluşan kısa liste, tek kelimelik anlamlar ve okuma ile anlam sınavları.

OKUYUN
- 114 sûrenin tamamı Osmanî yazıyla, ücretsiz, her âyet için kâri (akış, internet gerekir).
- Okuduğunuz âyetleri işaretleyin, yazı boyutunu ayarlayın.

ÜCRETSİZ VE PRO
Ücretsiz: Kur\'an okuyucusunun tamamı, Kaide\'nin 1-8. dersleri, ilk 30 temel kelime ve bir sık kelime seti. Pro gerisini açar ve reklamları kaldırır. Aylık veya yıllık (ikisi de siz mağaza hesap ayarlarından iptal edene kadar otomatik yenilenir) ya da tek seferlik ömür boyu satın alma seçeneği vardır.

BİLMENİZDE FAYDA VAR
- Bu bir öğrenme yardımcısıdır. Latin harfli okunuşlar basitleştirilmiştir. Tam telaffuz ve tecvid için en iyisi bir hocadır.
- Kur\'an metni: Tanzil Projesi (tanzil.net), değiştirilmemiş. Ses: Islamic Network.
- Kur\'an meali dahil değildir.
- Diller: İngilizce, Urduca, Arapça, Türkçe, Endonezce, Fransızca, Almanca.''')
D['ur'] = dict(
 title='نورانی قاعدہ اور قرآن پڑھنا',
 short='عربی حروف سیکھیں اور قرآن قدم بہ قدم پڑھیں، ہر آیت کے لیے قاری کے ساتھ۔',
 body='''پہلے حرف سے شروع کریں اور قرآن پڑھنے کی طرف بڑھیں۔

سیکھیں
- نورانی قاعدے کے مطابق ۱۷ مختصر اسباق: ۲۸ حروف، ان کی شکلیں، چھوٹی اور لمبی حرکات، تنوین، سکون، شد، نون اور میم کے احکام، شمسی اور قمری حروف۔
- ہر سبق کے بعد کوئز، روزانہ سلسلہ اور دہرائی کا کوئز جو غلط جوابات دوبارہ لاتا ہے۔
- ہر حرف کی چاروں شکلوں کا صفحہ اور مشکل آوازوں پر نوٹ۔

الفاظ
- قرآن میں سب سے زیادہ آنے والی لفظی صورتیں، خود قرآنی متن سے گنی ہوئی، ۵۰ کے سیٹوں میں۔
- بہت عام الفاظ کی مختصر فہرست ایک لفظی مفہوم کے ساتھ، اور پڑھنے اور معنی کے کوئز۔

پڑھیں
- تمام ۱۱۴ سورتیں رسم عثمانی میں، مفت، ہر آیت کے لیے قاری کے ساتھ (انٹرنیٹ سے چلتا ہے)۔
- پڑھی ہوئی آیات پر نشان لگائیں اور متن کا سائز بدلیں۔

مفت اور پرو
مفت: مکمل قرآن ریڈر، قاعدے کے اسباق ۱ تا ۸، پہلے ۳۰ بنیادی الفاظ اور عام الفاظ کا ایک سیٹ۔ پرو باقی کھولتا ہے اور اشتہارات ہٹاتا ہے۔ ماہانہ یا سالانہ (دونوں اس وقت تک خودکار تجدید ہوتے ہیں جب تک آپ اسٹور اکاؤنٹ کی ترتیبات میں منسوخ نہ کریں) یا ایک بار کی عمر بھر کی خریداری چنیں۔

جاننے کی باتیں
- یہ سیکھنے کا ذریعہ ہے۔ لاطینی تلفظ آسان بنایا گیا ہے۔ درست تلفظ اور تجوید کے لیے استاد سب سے بہتر ہے۔
- قرآنی متن: تنزیل پروجیکٹ (tanzil.net)، بغیر تبدیلی۔ آڈیو: Islamic Network۔
- قرآن کا ترجمہ شامل نہیں۔
- زبانیں: انگریزی، اردو، عربی، ترکی، انڈونیشی، فرانسیسی، جرمن۔''')
D['id'] = dict(
 title='Qaida Nurani & Baca Quran',
 short='Belajar huruf Arab dan membaca Quran bertahap, dengan audio qari tiap ayat.',
 body='''Mulai dari huruf pertama dan lanjutkan sampai membaca Quran.

BELAJAR
- 17 pelajaran singkat mengikuti Qaida Nurani: 28 huruf, bentuknya, harakat pendek dan panjang, tanwin, sukun, syiddah, hukum nun dan mim, huruf syamsiyah dan qamariyah.
- Kuis setiap selesai pelajaran, rangkaian harian, dan kuis ulasan yang memunculkan lagi yang Anda lewatkan.
- Halaman tiap huruf dengan empat bentuknya dan catatan untuk bunyi yang lebih sulit.

KATA
- Bentuk kata yang paling sering muncul di Quran, dihitung dari teks Quran itu sendiri, dalam set berisi 50.
- Daftar singkat kata yang sangat umum dengan arti satu kata, serta kuis membaca dan arti.

BACA
- Semua 114 surah dalam tulisan Utsmani, gratis, dengan qari untuk setiap ayat (streaming, perlu internet).
- Tandai ayat yang sudah dibaca dan ubah ukuran teks.

GRATIS DAN PRO
Gratis: pembaca Quran lengkap, pelajaran Qaida 1 sampai 8, 30 kata inti pertama, dan satu set kata sering. Pro membuka sisanya dan menghapus iklan. Pilih bulanan atau tahunan (keduanya diperpanjang otomatis sampai Anda membatalkan di pengaturan akun toko) atau pembelian seumur hidup sekali bayar.

PERLU DIKETAHUI
- Ini alat bantu belajar. Bacaan Latin disederhanakan. Guru adalah cara terbaik untuk lafal dan tajwid yang tepat.
- Teks Quran: Proyek Tanzil (tanzil.net), tanpa perubahan. Audio: Islamic Network.
- Terjemahan Quran tidak disertakan.
- Bahasa: Inggris, Urdu, Arab, Turki, Indonesia, Prancis, Jerman.''')
D['fr'] = dict(
 title='Qaida Nourania & Coran',
 short='Apprenez les lettres arabes et lisez le Coran pas à pas, avec audio par verset.',
 body='''Partez de la première lettre et avancez vers la lecture du Coran.

APPRENDRE
- 17 courtes leçons selon la Qaida Nourania : les 28 lettres, leurs formes, voyelles brèves et longues, tanwin, soukoun, chadda, règles du noun et du mim, lettres solaires et lunaires.
- Un quiz après chaque leçon, une série quotidienne et un quiz de révision qui ramène ce que vous avez manqué.
- Une page par lettre avec ses quatre formes et une note sur les sons plus difficiles.

MOTS
- Les formes de mots les plus fréquentes du Coran, comptées sur le texte coranique lui-même, par lots de 50.
- Une courte liste de mots très courants avec un sens en un mot, et des quiz de lecture et de sens.

LIRE
- Les 114 sourates en écriture othmanienne, gratuites, avec un récitateur pour chaque verset (en streaming, internet requis).
- Marquez les versets lus et changez la taille du texte.

GRATUIT ET PRO
Gratuit : le lecteur de Coran complet, les leçons 1 à 8 de la Qaida, les 30 premiers mots de base et un lot de mots fréquents. Pro débloque le reste et supprime les pubs. Choisissez mensuel ou annuel (les deux se renouvellent automatiquement jusqu\'à résiliation dans les réglages de votre compte de la boutique) ou un achat à vie unique.

BON À SAVOIR
- Application d\'aide à l\'apprentissage. Les lectures en lettres latines sont simplifiées. Un enseignant reste le meilleur moyen d\'apprendre la prononciation et le tajwid exacts.
- Texte coranique : projet Tanzil (tanzil.net), non modifié. Audio : Islamic Network.
- Aucune traduction du Coran n\'est incluse.
- Langues : anglais, ourdou, arabe, turc, indonésien, français, allemand.''')
D['de'] = dict(
 title='Nuraniya-Kaida & Koranlesen',
 short='Arabische Buchstaben lernen, den Koran Schritt für Schritt lesen, mit Audio.',
 body='''Beginne beim ersten Buchstaben und arbeite dich zum Koranlesen vor.

LERNEN
- 17 kurze Lektionen nach der Nuraniya-Kaida: die 28 Buchstaben, ihre Formen, kurze und lange Vokale, Tanwin, Sukun, Schadda, Regeln für Nun und Mim, Sonnen- und Mondbuchstaben.
- Ein Quiz nach jeder Lektion, eine Tagesserie und ein Wiederholungsquiz, das Verpasstes zurückbringt.
- Eine Seite pro Buchstabe mit seinen vier Formen und Hinweisen zu schwierigen Lauten.

WÖRTER
- Die häufigsten Wortformen des Korans, im Korantext selbst gezählt, in Sets zu 50.
- Eine kurze Liste sehr häufiger Wörter mit Ein-Wort-Bedeutungen sowie Quiz zu Lesen und Bedeutung.

LESEN
- Alle 114 Suren in osmanischer Schrift, kostenlos, mit Rezitator für jeden Vers (Streaming, Internet nötig).
- Gelesene Verse markieren und die Textgröße ändern.

KOSTENLOS UND PRO
Kostenlos: der komplette Koranleser, Kaida-Lektionen 1 bis 8, die ersten 30 Grundwörter und ein Set häufiger Wörter. Pro schaltet den Rest frei und entfernt Werbung. Wähle monatlich oder jährlich (beide verlängern sich automatisch, bis du in den Einstellungen deines Store-Kontos kündigst) oder einen einmaligen Lebenslang-Kauf.

GUT ZU WISSEN
- Dies ist eine Lernhilfe. Lateinische Lesungen sind vereinfacht. Für genaue Aussprache und Tadschwid ist ein Lehrer am besten.
- Korantext: Tanzil-Projekt (tanzil.net), unverändert. Audio: Islamic Network.
- Keine Koranübersetzung enthalten.
- Sprachen: Englisch, Urdu, Arabisch, Türkisch, Indonesisch, Französisch, Deutsch.''')
D['es'] = dict(
 title='Qaida Nurania y Corán',
 short='Aprende las letras árabes y lee el Corán paso a paso, con audio por aleya.',
 body='''Empieza por la primera letra y avanza hacia la lectura del Corán.

APRENDE
- 17 lecciones cortas según la Qaida Nurania: las 28 letras, sus formas, vocales breves y largas, tanwin, sukun, shadda, reglas de la nun y la mim, letras solares y lunares.
- Un cuestionario tras cada lección, una racha diaria y un cuestionario de repaso que recupera lo que fallaste.
- Una página por letra con sus cuatro formas y una nota sobre los sonidos más difíciles.

PALABRAS
- Las formas de palabra más frecuentes del Corán, contadas en el propio texto coránico, en conjuntos de 50.
- Una lista corta de palabras muy comunes con significados de una palabra, y cuestionarios de lectura y significado.

LEE
- Las 114 suras en escritura otomana, gratis, con un recitador para cada aleya (por streaming, requiere internet).
- Marca las aleyas leídas y cambia el tamaño del texto.

GRATIS Y PRO
Gratis: el lector completo del Corán, las lecciones 1 a 8 de la Qaida, las primeras 30 palabras básicas y un conjunto de palabras frecuentes. Pro desbloquea el resto y quita los anuncios. Elige mensual o anual (ambos se renuevan automáticamente hasta que canceles en los ajustes de tu cuenta de la tienda) o una compra única de por vida.

CONVIENE SABER
- Es una ayuda de estudio. Las lecturas en letras latinas están simplificadas. Un maestro es lo mejor para la pronunciación y el tayuid exactos.
- Texto coránico: Proyecto Tanzil (tanzil.net), sin modificar. Audio: Islamic Network.
- No incluye traducción del Corán.
- Idiomas: inglés, urdu, árabe, turco, indonesio, francés, alemán.''')

out = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'store')
for l, d in D.items():
    if len(d['title'])>30 or len(d['short'])>80: print('TOO LONG', l, len(d['title']), len(d['short']))
    assert len(d['body']) <= 4000, l
    # Spanish has no demand evidence yet: kept, but outside the store set.
    sub = 'excluded' if l == 'es' else ''
    os.makedirs(os.path.join(out, sub), exist_ok=True)
    open(os.path.join(out, sub, 'listing_%s.md' % l), 'w').write(
        '# Store listing draft (%s). Working name; confirm before publishing.\n\n## Title\n%s\n\n## Short description\n%s\n\n## Full description\n%s\n' % (l, d['title'], d['short'], d['body']))
    print(l, len(d['title']), len(d['short']), len(d['body']))
