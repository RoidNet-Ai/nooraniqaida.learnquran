#!/usr/bin/env python3
"""Release gate: fails unless the user signed off docs/quran_verification.json
for the exact Quran text files in this commit.

The reader text is assets/data/quran_kfgqpc.txt (King Fahd Complex Hafs 3.0,
verified word-for-word identical to quran.ws Quran Text hafs.json - the
approved source). assets/data/quran_uthmani.txt (Tanzil, CC BY 3.0) is the
fallback and word-list text and stays hash-pinned too."""
import hashlib, json, sys
r = json.load(open('docs/quran_verification.json'))
s = r['signoff']
def sha(p):
    return hashlib.sha256(open(p, 'rb').read()).hexdigest()
kf = sha('assets/data/quran_kfgqpc.txt')
tz = sha('assets/data/quran_uthmani.txt')
if r.get('tanzil_file_sha256') != tz:
    sys.exit('GATE FAILED: the Tanzil text changed since the KFGQPC comparison. Re-run tool/compare_kfgqpc.py and get sign-off.')
if r.get('kfgqpc_file_sha256') != kf:
    sys.exit('GATE FAILED: the KFGQPC reader text changed. Re-run tool/kfgqpc.py verify and tool/quran_ws.py and get sign-off.')
qw = r.get('quran_ws') or {}
if qw.get('mismatched_word_positions') != 0 or not qw.get('hafs_json_sha256'):
    sys.exit('GATE FAILED: the quran.ws verification is missing or has mismatches. Run tool/quran_ws.py.')
sf = qw.get('shipped_file')
if not sf:
    sys.exit('GATE FAILED: the approved quran.ws file is not shipped in the app.')
try:
    shipped = sha(sf)
except FileNotFoundError:
    sys.exit('GATE FAILED: the approved quran.ws file %s is missing.' % sf)
if shipped != qw.get('hafs_json_sha256'):
    sys.exit('GATE FAILED: %s is not the approved quran.ws file (hash %s, expected %s).'
             % (sf, shipped, qw.get('hafs_json_sha256')))
rw = r.get('riwayat') or {}
for key, ent in rw.items():
    if key == 'note' or not isinstance(ent, dict):
        continue
    path = ent.get('shipped_file')
    try:
        h = sha(path)
    except FileNotFoundError:
        sys.exit('GATE FAILED: the %s text %s is missing.' % (key, path))
    if h != ent.get('sha256'):
        sys.exit('GATE FAILED: %s is not the recorded %s file (%s, expected %s).'
                 % (path, key, h, ent.get('sha256')))
    fnt = ent.get('font') or {}
    if fnt.get('file'):
        try:
            fh = sha(fnt['file'])
        except FileNotFoundError:
            sys.exit('GATE FAILED: the %s font %s is missing.' % (key, fnt['file']))
        if fh != fnt.get('sha256'):
            sys.exit('GATE FAILED: the %s font changed (%s, expected %s).'
                     % (key, fh, fnt.get('sha256')))
    if s.get('approved_for_%s_sha256' % key) != h:
        sys.exit('GATE FAILED: the %s text is shipped but not signed off by the user. '
                 'Record signoff.approved_for_%s_sha256 = %s after he reviews it.'
                 % (key, key, h))
if not (s.get('approved') and s.get('approved_for_kfgqpc_sha256') == kf and s.get('approved_for_quran_ws_sha256') == qw.get('hafs_json_sha256')):
    sys.exit('GATE FAILED: the Quran text is not signed off by the user for these exact files.')
print('Quran gate passed. quran.ws', shipped[:12], 'KFGQPC', kf[:12], 'Tanzil', tz[:12])
