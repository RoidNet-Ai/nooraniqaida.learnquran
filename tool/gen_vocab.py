"""Builds assets/data/vocab.json from tool/vocab_src.txt.

Every entry must be a word form that appears exactly in the verbatim Tanzil
frequency list. Glosses are plain dictionary meanings of single words, not
translations of verses. They are drafts that still need review by a native
speaker and a religious reviewer before release.
"""
import json
exec(open('tool/bn_gloss.py', encoding='utf8').read())

langs = ['en', 'ar', 'tr', 'ur', 'id', 'fr', 'de', 'es']
freq = json.load(open('assets/data/words.json', encoding='utf8'))['words']
import unicodedata


def canon(x):
    # Same letters and marks, with the marks of each letter in a fixed order.
    out, marks = [], []
    for c in x:
        if unicodedata.category(c) == 'Mn':
            marks.append(c)
        else:
            out.append(''.join(sorted(marks)))
            marks = []
            out.append(c)
    out.append(''.join(sorted(marks)))
    return ''.join(out)


rank = {canon(w[0]): (i + 1, w[1], w[2], w[3], w[0]) for i, w in enumerate(freq)}
out, seen = [], set()
for line in open('tool/vocab_src.txt', encoding='utf8'):
    line = line.strip()
    if not line:
        continue
    parts = line.split('|')
    assert len(parts) == 9, line
    key = canon(parts[0])
    assert key in rank, 'not in text: ' + parts[0]
    assert key not in seen, parts[0]
    seen.add(key)
    r, n, s, a, w = rank[key]
    out.append({'w': w, 'r': r, 'n': n, 's': s, 'a': a, 'g': {**dict(zip(langs, parts[1:])), 'bn': BNG[parts[1]]}})
out.sort(key=lambda e: e['r'])
json.dump(out, open('assets/data/vocab.json', 'w', encoding='utf8'), ensure_ascii=False, separators=(',', ':'))
print(len(out))
