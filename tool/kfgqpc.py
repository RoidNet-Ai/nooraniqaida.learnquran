#!/usr/bin/env python3
"""King Fahd Complex (KFGQPC) Hafs 3.0 text -> assets/data/quran_kfgqpc.txt,
and an independent check of that file against the source document.

Source: https://qurancomplex.gov.sa/files/fonts/hafs-3.0.zip (page
https://qurancomplex.gov.sa/fonts/hafs). The zip is checked against the SHA-256
published on that page. The text is NOT converted: every ayah is the document's
own character sequence. Only the document layout is removed (surah title lines
and the ayah-end number signs).

  python3 tool/kfgqpc.py extract [zip]   write the asset
  python3 tool/kfgqpc.py verify  [zip]   re-read the source a second way and compare
"""
import hashlib, io, os, re, sys, urllib.request, zipfile
import xml.etree.ElementTree as ET

URL = 'https://qurancomplex.gov.sa/files/fonts/hafs-3.0.zip'
ZIP_SHA = 'db6329e457b912e012160ec1eaa5cf15bd2116f47ea0f466a6c8951ea5f95c29'
OUT = 'assets/data/quran_kfgqpc.txt'
W = '{http://schemas.openxmlformats.org/wordprocessingml/2006/main}'
AYAH_COUNTS = [7,286,200,176,120,165,206,75,129,109,123,111,43,52,99,128,111,110,98,135,112,78,118,64,77,227,93,88,69,60,34,30,73,54,45,83,182,88,75,85,54,53,89,59,37,35,38,29,18,45,60,49,62,55,78,96,29,22,24,13,14,11,11,18,12,12,30,52,52,44,28,28,20,56,40,31,50,40,46,42,29,19,36,25,22,17,19,26,30,20,15,21,11,8,8,19,5,8,8,11,11,8,3,9,5,4,7,3,6,3,5,4,5,6]

def load(path=None):
    path = path or '/tmp/hafs-3.0.zip'
    if not os.path.exists(path):
        req = urllib.request.Request(URL, headers={'User-Agent': 'Mozilla/5.0'})
        open(path, 'wb').write(urllib.request.urlopen(req, timeout=60).read())
    data = open(path, 'rb').read()
    assert hashlib.sha256(data).hexdigest() == ZIP_SHA, 'zip differs from the SHA-256 published by KFGQPC'
    z = zipfile.ZipFile(path)
    name = [n for n in z.namelist() if n.endswith('.docx')][0]
    return zipfile.ZipFile(io.BytesIO(z.read(name))).read('word/document.xml')

def digits(s):
    return int(''.join(str(ord(c) - 0x660) for c in s))

def parse_et(xml):
    """Method 1: XML parser, paragraph by paragraph."""
    root = ET.fromstring(xml)
    lines = []
    for p in root.iter(W + 'p'):
        lines.append(''.join(t.text or '' for t in p.iter(W + 't')))
    return split(lines)

def parse_re(xml):
    """Method 2: regular expressions on the raw XML."""
    xml = xml.decode('utf8')
    lines = [''.join(re.findall(r'<w:t[^>]*>(.*?)</w:t>', p, flags=re.S))
             for p in re.findall(r'<w:p[ >].*?</w:p>', xml, flags=re.S)]
    return split(lines)

def split(lines):
    surahs, cur = [], None
    for l in lines:
        if l.startswith('\u0633\u064f\u0648\u0631\u064e\u0629\u064f') and len(l) < 40:  # surah title line
            cur = []; surahs.append(cur); continue
        if cur is not None and l.strip():
            cur.append(l)
    assert len(surahs) == 114, len(surahs)
    out = {}
    for si, s in enumerate(surahs, 1):
        parts = re.split(r'\xa0?\u06dd([\u0660-\u0669]+)', ' '.join(s))
        assert parts[-1].strip() == '', (si, parts[-1][:30])
        n = 0
        for i in range(0, len(parts) - 1, 2):
            n += 1
            assert digits(parts[i + 1]) == n, (si, n)
            out[(si, n)] = parts[i].replace('\xa0', ' ').strip()
        assert n == AYAH_COUNTS[si - 1], (si, n)
    assert len(out) == 6236
    return out

def write(ay):
    with open(OUT, 'w', encoding='utf8', newline='\n') as f:
        f.write('# King Fahd Glorious Quran Printing Complex (KFGQPC), Hafs 3.0, Madinah Mushaf text (Uthmani)\n')
        f.write('# Source: %s\n# Zip SHA-256: %s\n' % (URL, ZIP_SHA))
        f.write('# Characters as in the source document; only layout (titles, ayah-end signs) removed. Render with KFGQPC Hafs V30.ttf.\n')
        f.write('# Format: surah|ayah|text\n')
        for (s, n), t in sorted(ay.items()):
            f.write('%d|%d|%s\n' % (s, n, t))

def read_asset():
    out = {}
    for l in open(OUT, encoding='utf8'):
        if l.startswith('#') or '|' not in l: continue
        s, n, t = l.rstrip('\n').split('|', 2)
        out[(int(s), int(n))] = t
    return out

def main():
    cmd = sys.argv[1] if len(sys.argv) > 1 else 'verify'
    xml = load(sys.argv[2] if len(sys.argv) > 2 else None)
    a = parse_et(xml)
    if cmd == 'extract':
        write(a); print('wrote', OUT, len(a), 'ayahs')
    b = parse_re(xml)
    assert a == b, 'the two readers of the source disagree'
    c = read_asset()
    assert set(c) == set(a), 'ayah set differs'
    bad = [k for k in a if c[k] != a[k]]
    assert not bad, 'asset differs from source at %s' % bad[:10]
    # bismillah: ayah 1 of every surah except 1 and 9 starts with the same 4 words.
    # Known source anomaly: in surahs 95 and 97 the document writes an extra shadda
    # (U+0651) on the ba of the bismillah. The app never shows that copy (it strips
    # the 4 words and shows surah 1's bismillah as the header); the assert pins the set.
    bis = c[(1, 1)]
    assert len(bis.split(' ')) == 4
    odd = []
    for s in range(2, 115):
        if s == 9: continue
        if not c[(s, 1)].startswith(bis + ' '):
            assert c[(s, 1)].replace('\u0651', '', 1).startswith(bis + ' '), s
            odd.append(s)
    assert odd == [95, 97], odd
    print('OK: %d ayahs, asset equals the source document ayah by ayah; two parsers agree; counts per surah match; bismillah prefix checked (source anomaly in 95 and 97 only)' % len(c))
main()
