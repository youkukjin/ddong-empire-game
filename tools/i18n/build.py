#!/usr/bin/env python3
"""tools/i18n/en_parts/*.txt (줄마다 `번호|영어`) + tools/i18n/ko_list.tsv(extract.py) → assets/i18n/en.json (한국어 글 → 영어)
번호는 ko_list.tsv 의 번호예요. 영어 글의 \\n 은 줄바꿈이에요. 새 글이 생기면 extract.py → en_parts에 줄 추가 → build.py.
번호가 바뀌어도 되도록, 한 번 만든 en.json 은 같이 보관(extra.txt: `한국어 글|영어` 줄을 직접 적는 곳)."""
import glob, json, os, sys
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
D = os.path.join(ROOT, 'tools/i18n')
def unesc(s):
    return s.replace('\\n', '\n').replace('\\t', '\t').replace('\\\\', '\\')
ko = {}
for l in open(D + '/ko_list.tsv', encoding='utf8'):
    i, k, w = l.rstrip('\n').split('\t')
    ko[int(i)] = unesc(k)
out = {}
for f in sorted(glob.glob(D + '/en_parts/*.txt')):
    for l in open(f, encoding='utf8'):
        l = l.rstrip('\n')
        if '|' not in l: continue
        i, en = l.split('|', 1)
        if not i.isdigit() or int(i) not in ko: print('skip', l[:40]); continue
        out[ko[int(i)]] = unesc(en)
extra = D + '/extra.txt'
if os.path.exists(extra):
    for l in open(extra, encoding='utf8'):
        l = l.rstrip('\n')
        if '|' in l and not l.startswith('#'):
            k, en = l.split('|', 1)
            out[unesc(k)] = unesc(en)
json.dump(out, open(ROOT + '/assets/i18n/en.json', 'w', encoding='utf8'), ensure_ascii=False, indent=0, sort_keys=True)
print(len(out), 'entries')
