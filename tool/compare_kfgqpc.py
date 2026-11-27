#!/usr/bin/env python3
"""Compares assets/data/quran_uthmani.txt (Tanzil) with the King Fahd Complex
(KFGQPC) Hafs text, ayah by ayah, and writes docs/quran_verification.json.

Source of the reference: the official Word document inside hafs-3.0.zip,
https://qurancomplex.gov.sa/files/fonts/hafs-3.0.zip (page:
https://qurancomplex.gov.sa/fonts/hafs). The script checks the zip against the
SHA-256 published on that page. The KFGQPC text is NOT stored in this repo
(its terms are not stated as open; the site says all rights reserved).
Nothing here edits the Quran text.

Run: python3 tool/compare_kfgqpc.py [path/to/hafs-3.0.zip]
"""
import collections, difflib, hashlib, json, os, re, sys, urllib.request, zipfile

URL = 'https://qurancomplex.gov.sa/files/fonts/hafs-3.0.zip'
ZIP_SHA = 'db6329e457b912e012160ec1eaa5cf15bd2116f47ea0f466a6c8951ea5f95c29'
TZ = 'assets/data/quran_uthmani.txt'

def load_zip(path):
    if not path:
        path = '/tmp/hafs-3.0.zip'
        if not os.path.exists(path):
            req = urllib.request.Request(URL, headers={'User-Agent': 'Mozilla/5.0'})
            open(path, 'wb').write(urllib.request.urlopen(req, timeout=60).read())
    data = open(path, 'rb').read()
    assert hashlib.sha256(data).hexdigest() == ZIP_SHA, 'zip differs from the SHA-256 published by KFGQPC'
    z = zipfile.ZipFile(path)
    docx = [n for n in z.namelist() if n.endswith('.docx')][0]
    import io
    xml = zipfile.ZipFile(io.BytesIO(z.read(docx))).read('word/document.xml').decode('utf8')
    return xml

def kf_ayahs(xml):
    paras = []
    for p in re.findall(r'<w:p[ >].*?</w:p>', xml, flags=re.S):
        paras.append(''.join(re.findall(r'<w:t[^>]*>(.*?)</w:t>', p, flags=re.S)))
    surahs, cur = [], None
    for l in paras:
        if l.startswith('سُورَةُ') and len(l) < 40:
            cur = []; surahs.append(cur); continue
        if cur is not None and l.strip():
            cur.append(l)
    assert len(surahs) == 114
    out = {}
    for si, s in enumerate(surahs, 1):
        parts = re.split(r'\xa0?\u06dd([\u0660-\u0669]+)', ' '.join(s))
        n = 0
        for i in range(0, len(parts) - 1, 2):
            n += 1
            assert int(''.join(str(ord(c) - 0x660) for c in parts[i + 1])) == n
            out[(si, n)] = parts[i].replace('\xa0', ' ').strip()
    return out

def tanzil():
    out = {}
    for l in open(TZ, encoding='utf8'):
        if l.startswith('#') or '|' not in l: continue
        s, n, x = l.rstrip('\n').split('|', 2)
        out[(int(s), int(n))] = x
    return out

def strip_bis(t, k):
    # both files carry the bismillah in front of ayah 1 (except 1 and 9)
    return ' '.join(t.split(' ')[4:]) if k[1] == 1 and k[0] not in (1, 9) else t

# Each rule: (name, kind, function on KFGQPC text -> Tanzil conventions).
# "encoding" = same text, different code points (KFGQPC documents font-specific encoding).
def r_sukun(t):  return t.replace('\u0652', '\u06DF').replace('\u06E1', '\u0652')
def r_tanw(t):   return t.replace('\u08F0', '\u064B').replace('\u08F1', '\u064C').replace('\u08F2', '\u064D')
def r_marks(t):  return re.sub(r'[\u06D6-\u06DB\u06DE\u06E9]', '', t)
def r_hamza(t):  return t.replace('\u0623\u0653', '\u0640\u0654\u064E\u0627')
def r_yeh(t):    return t
# classification of remaining differences by (tanzil, kfgqpc) code points
CLASSES = {
    ('0649', '064A'): 'yeh_vs_alef_maksura',
    ('064C', '064F'): 'iqlab_tanween_vs_vowel', ('064B', '064E'): 'iqlab_tanween_vs_vowel',
    ('064D', '0650'): 'iqlab_tanween_vs_vowel',
}

def main():
    kf = kf_ayahs(load_zip(sys.argv[1] if len(sys.argv) > 1 else None))
    tz = tanzil()
    assert len(kf) == len(tz) == 6236 and set(kf) == set(tz)
    A = {k: strip_bis(tz[k], k) for k in tz}
    B = {k: strip_bis(kf[k], k) for k in kf}
    exact = sum(A[k] == B[k] for k in A)
    A1 = {k: re.sub(r' +', ' ', r_marks(A[k])).strip() for k in A}
    B1 = {k: re.sub(r' +', ' ', r_marks(r_tanw(r_sukun(B[k])))).strip() for k in B}
    l1 = sum(A1[k] == B1[k] for k in A)
    ops = collections.Counter(); ayahs = collections.defaultdict(set); samples = {}
    for k in A1:
        if A1[k] == B1[k]: continue
        for op, i1, i2, j1, j2 in difflib.SequenceMatcher(None, A1[k], B1[k], autojunk=False).get_opcodes():
            if op == 'equal': continue
            a = ' '.join('%04X' % ord(c) for c in A1[k][i1:i2]); b = ' '.join('%04X' % ord(c) for c in B1[k][j1:j2])
            name = CLASSES.get((a, b)) or ('hamza_on_alef_encoding' if (a, b) == ('0640 0654 064E 0627', '0623 0653') else 'other')
            key = (name, a, b)
            ops[key] += 1; ayahs[name].add('%d:%d' % k)
            samples.setdefault(key, {'ayah': '%d:%d' % k, 'tanzil': A1[k][max(0, i1 - 8):i2 + 8], 'kfgqpc': B1[k][max(0, j1 - 8):j2 + 8]})
    cats = collections.OrderedDict()
    for (name, a, b), n in sorted(ops.items(), key=lambda x: (x[0][0] == 'other', -x[1])):
        cats.setdefault(name, {'positions': 0, 'ayahs': 0, 'variants': []})
        cats[name]['positions'] += n
        cats[name]['variants'].append({'tanzil': a, 'kfgqpc': b, 'count': n, 'example': samples[(name, a, b)]})
    for name in cats: cats[name]['ayahs'] = len(ayahs[name])
    report = {
        'reference': {'url': URL, 'zip_sha256': ZIP_SHA, 'version': 'KFGQPC Hafs 3.0 (docx)'},
        'tanzil_file_sha256': hashlib.sha256(open(TZ, 'rb').read()).hexdigest(),
        'ayahs_compared': len(tz),
        'identical_raw': exact,
        'identical_after_encoding_map_and_dropping_waqf_hizb_sajda_marks': l1,
        'ayahs_with_remaining_differences': len(tz) - l1,
        'categories': cats,
        'normalisation': ['KFGQPC U+06E1 -> 0652 and 0652 -> 06DF (font-specific sukun/zero encoding)',
                          'KFGQPC U+08F0..08F2 -> 064B..064D (open tanween)',
                          'dropped from both: U+06D6-06DB waqf signs, 06DE rub el hizb, 06E9 sajdah sign (absent in the Tanzil file)'],
        'signoff': {'approved': False, 'approved_for_tanzil_sha256': None, 'by': None, 'note': 'Release is blocked until the user reviews this report and sets approved=true for this exact file hash.'},
    }
    old = json.load(open('docs/quran_verification.json')) if os.path.exists('docs/quran_verification.json') else None
    if old and old.get('tanzil_file_sha256') == report['tanzil_file_sha256']:
        report['signoff'] = old['signoff']
    json.dump(report, open('docs/quran_verification.json', 'w', encoding='utf8'), ensure_ascii=False, indent=1)
    print('ayahs', len(tz), 'identical raw', exact, 'identical after mapping', l1, 'remaining', len(tz) - l1)
    for n, c in cats.items(): print(n, c['positions'], 'positions in', c['ayahs'], 'ayahs')

main()
