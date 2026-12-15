#!/usr/bin/env python3
"""tools/i18n/ja.txt (줄마다 `한국어 글|日本語`, 줄바꿈은 \\n) → assets/i18n/ja.json (한국어 글 → 일본어).
새 글이 생기면 en 쪽(extra.txt)에 더한 뒤 ja.txt 에도 같은 한국어 글로 줄을 더하고 이 스크립트를 돌려요.
확인: 한국어 열쇠가 en.json 에는 있는데 ja.json 에 없으면 알려 줘요."""
import json, os
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
def unesc(s):
    return s.replace('\\n', '\n').replace('\\t', '\t').replace('\\\\', '\\')
out = {}
for l in open(ROOT + '/tools/i18n/ja.txt', encoding='utf8'):
    l = l.rstrip('\n')
    if l.startswith('#') or '|' not in l: continue
    k, ja = l.split('|', 1)
    out[unesc(k)] = unesc(ja)
json.dump(out, open(ROOT + '/assets/i18n/ja.json', 'w', encoding='utf8'), ensure_ascii=False, indent=0, sort_keys=True)
en = json.load(open(ROOT + '/assets/i18n/en.json', encoding='utf8'))
miss = [k for k in en if k not in out]
print(len(out), 'entries', '| en에만 있는 글', len(miss))
for k in miss[:20]: print('  -', k[:50])
