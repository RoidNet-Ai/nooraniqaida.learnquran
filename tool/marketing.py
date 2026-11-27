# -*- coding: utf-8 -*-
# Headlines for framed store screenshots and the feature graphic, 8 languages.
# Written to test/marketing.json for test/marketing_test.dart.
import json
L = ['en','ar','tr','ur','id','fr','de','es']
H = [
 ('shot_learn', ['Learn Arabic from the very first letter','تعلّم العربية من الحرف الأول','Arapçayı ilk harften öğrenin','عربی پہلے ہی حرف سے سیکھیں','Belajar Arab dari huruf pertama','Apprenez l\'arabe dès la première lettre','Arabisch ab dem ersten Buchstaben lernen','Aprende árabe desde la primera letra']),
 ('shot_alphabet', ['Every letter and all its shapes','كل حرف وكل أشكاله','Her harf ve tüm biçimleri','ہر حرف اور اس کی تمام شکلیں','Setiap huruf dengan semua bentuknya','Chaque lettre et toutes ses formes','Jeder Buchstabe in all seinen Formen','Cada letra y todas sus formas']),
 ('shot_lesson14', ['Short lessons with clear rules','دروس قصيرة وأحكام واضحة','Kısa dersler, net kurallar','مختصر اسباق، واضح احکام','Pelajaran singkat, kaidah jelas','Des leçons courtes, des règles claires','Kurze Lektionen, klare Regeln','Lecciones cortas, reglas claras']),
 ('shot_surah1', ['Read the Quran, ayah by ayah','اقرأ القرآن آية بآية','Kur\'an\'ı âyet âyet okuyun','قرآن آیت بہ آیت پڑھیں','Baca Quran ayat demi ayat','Lisez le Coran, verset par verset','Lies den Koran Vers für Vers','Lee el Corán, aleya por aleya']),
 ('shot_set0', ['Learn the words the Quran repeats most','تعلّم أكثر كلمات القرآن تكرارًا','Kur\'an\'ın en çok tekrar ettiği kelimeleri öğrenin','قرآن کے سب سے زیادہ آنے والے الفاظ سیکھیں','Pelajari kata yang paling sering muncul di Quran','Apprenez les mots les plus fréquents du Coran','Lerne die häufigsten Wörter des Korans','Aprende las palabras más frecuentes del Corán']),
]
FEATURE = ['From the first letter to reading the Quran','من الحرف الأول إلى قراءة القرآن','İlk harften Kur\'an okumaya','پہلے حرف سے قرآن پڑھنے تک','Dari huruf pertama sampai membaca Quran','De la première lettre à la lecture du Coran','Vom ersten Buchstaben zum Koranlesen','De la primera letra a leer el Corán']
out = {'langs': L, 'shots': [{'file': f, 'text': dict(zip(L, t))} for f, t in H], 'feature': dict(zip(L, FEATURE))}
json.dump(out, open('test/marketing.json', 'w'), ensure_ascii=False, indent=1)
