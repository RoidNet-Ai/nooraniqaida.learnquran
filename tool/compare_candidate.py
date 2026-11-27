#!/usr/bin/env python3
"""Compare any candidate text (JSON {"s:a": text}) against the KFGQPC Word text
and the Tanzil file. Usage: compare_candidate.py cand.json [--key text_field]
Reports raw identical count and difference types (code point pairs)."""
import collections, difflib, json, re, sys
sys.argv_saved = sys.argv
exec(open('tool/compare_kfgqpc.py').read().split('def main')[0])
def run(cand, label):
    kf = kf_ayahs(load_zip('/tmp/kf/hafs-3.0.zip')); tz = tanzil()
    def clean(t): return re.sub(r'\s*[\u06DD]?[\u0660-\u0669\d]+\s*$', '', t.replace('\xa0', ' ')).strip()
    B = {k: strip_bis(kf[k], k) for k in kf}
    C = {k: clean(cand[k]) for k in cand}
    # candidate ayah 1 of surahs may or may not include the bismillah
    for k in C:
        if k[1] == 1 and k[0] not in (1, 9) and C[k].split(' ')[:4] == kf[(1,1)].split(' ')[:4]: C[k] = strip_bis(C[k], k)
    missing = [k for k in kf if k not in C]
    ident = sum(C.get(k) == B[k] for k in kf)
    ops = collections.Counter(); ex = {}
    for k in kf:
        if k not in C or C[k] == B[k]: continue
        for op, i1, i2, j1, j2 in difflib.SequenceMatcher(None, B[k], C[k], autojunk=False).get_opcodes():
            if op == 'equal': continue
            key = (' '.join('%04X' % ord(c) for c in B[k][i1:i2]), ' '.join('%04X' % ord(c) for c in C[k][j1:j2]))
            ops[key] += 1; ex.setdefault(key, '%d:%d' % k)
    print(label, 'ayahs', len(C), 'missing', len(missing), 'identical to KFGQPC doc', ident, 'differing ayahs', len(kf) - ident - len(missing), 'diff positions', sum(ops.values()), 'distinct types', len(ops))
    for (a, b), n in ops.most_common(12): print('  ', n, 'KF[', a, '] cand[', b, ']', ex[(a, b)])
if __name__ == '__main__':
    d = json.load(open(sys.argv_saved[1])); f = sys.argv_saved[2] if len(sys.argv_saved) > 2 else None
    if isinstance(d, dict) and 'verses' in d:
        k = f or [x for x in d['verses'][0] if x.startswith('text')][0]
        cand = {tuple(map(int, v['verse_key'].split(':'))): v[k] for v in d['verses']}
    else:
        cand = {tuple(map(int, k.split(':'))): v for k, v in d.items()}
    run(cand, sys.argv_saved[1])
