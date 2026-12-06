#!/usr/bin/env python3
"""Verifies assets/data/quran_kfgqpc.txt against quran.ws Quran Text (hafs.json).

Source: https://github.com/quran-ws/quran-text (data/mushaf/hafs.json).
License: CC BY 4.0, attribution waived for use inside a product (see repo
LICENSE); the text itself is the King Fahd Complex's Mus'haf al-Madinah,
published by the Complex as a free digital copy for use in software.
The download's SHA-256 is pinned below.

quran.ws stores diacritic marks in a separate layer, so words are compared
after stripping marks: the two word streams must be identical word for word.
Approved by the user as the Quran text source for all RoidNet Quran apps
(6 Dec 2026). Nothing here edits the Quran text.

Run: python3 tool/quran_ws.py [path/to/hafs.json]
"""
import hashlib, json, os, re, sys, urllib.request
URL = 'https://raw.githubusercontent.com/quran-ws/quran-text/main/data/mushaf/hafs.json'
SHA = 'ceae055b6c9a46be1a5caaab0b2c365e5d4f78de771bd4718cb3f506b8d7a419'
ASSET = 'assets/data/quran_kfgqpc.txt'
MARKS = re.compile('[ـً-ٰٟۖ-ۭࡰ-ࡲـ]')
def load_hafs(path):
    if not os.path.exists(path):
        req = urllib.request.Request(URL, headers={'User-Agent': 'Mozilla/5.0'})
        open(path, 'wb').write(urllib.request.urlopen(req, timeout=90).read())
    data = open(path, 'rb').read()
    h = hashlib.sha256(data).hexdigest()
    assert h == SHA, 'hafs.json differs from the pinned SHA-256 (%s)' % h
    return json.loads(data)
def asset_words():
    ayahs = {}
    for line in open(ASSET, encoding='utf8'):
        if line.startswith('#') or line.count('|') < 2: continue
        s, n, t = line.rstrip('\n').split('|', 2)
        ayahs[(int(s), int(n))] = t
    bis4 = [MARKS.sub('', w) for w in ayahs[(1, 1)].split(' ')[:4]]
    words = []
    for k in sorted(ayahs):
        ws = ayahs[k].split(' ')
        if k[1] == 1 and k[0] not in (1, 9) and [MARKS.sub('', w) for w in ws[:4]] == bis4:
            ws = ws[4:]
        words += ws
    return [w for w in (MARKS.sub('', w) for w in words) if w]
def main():
    path = sys.argv[1] if len(sys.argv) > 1 else '/tmp/quranws_hafs.json'
    ws = [w for w in (MARKS.sub('', w) for w in load_hafs(path)['words']) if w]
    mine = asset_words()
    n = min(len(ws), len(mine))
    diffs = [i for i in range(n) if ws[i] != mine[i]]
    print('quran.ws words: %d, app asset words: %d, mismatched positions: %d' % (len(ws), len(mine), len(diffs) + abs(len(ws) - len(mine))))
    if diffs or len(ws) != len(mine):
        for i in diffs[:10]: print('  pos', i, 'asset', repr(mine[i]), 'quran.ws', repr(ws[i]))
        sys.exit('QURAN.WS CHECK FAILED')
    print('OK: the app asset is word-for-word identical to quran.ws Quran Text (hafs.json, pinned SHA-256).')
if __name__ == '__main__':
    main()
