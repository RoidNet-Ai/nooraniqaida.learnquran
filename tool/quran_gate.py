#!/usr/bin/env python3
"""Release gate: fails unless the user signed off docs/quran_verification.json
for the exact Quran text file in this commit."""
import hashlib, json, sys
r = json.load(open('docs/quran_verification.json'))
h = hashlib.sha256(open('assets/data/quran_uthmani.txt', 'rb').read()).hexdigest()
s = r['signoff']
if r['tanzil_file_sha256'] != h:
    sys.exit('GATE FAILED: the Quran text changed since the KFGQPC comparison. Re-run tool/compare_kfgqpc.py and get sign-off.')
if not (s.get('approved') and s.get('approved_for_tanzil_sha256') == h):
    sys.exit('GATE FAILED: the Quran text comparison with the King Fahd Complex text is not signed off by the user.')
print('Quran gate passed for', h)
