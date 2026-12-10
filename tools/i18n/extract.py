#!/usr/bin/env python3
"""게임 코드의 한국어 글(문자열 리터럴)을 뽑아서 번역 대상 목록을 만들어요.
사용: python3 tools/i18n/extract.py  → tools/i18n/ko_list.tsv (번호, 글, 처음 나온 곳)
글은 \\n·\\t 를 글자 그대로 적어요(번역 파일 assets/i18n/en.json 의 열쇠와 같은 모양으로 푼 값)."""
import glob, os, re, sys, json
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
HAN = re.compile('[가-힣]')
ESC = {'n': '\n', 't': '\t', '"': '"', "'": "'", '\\': '\\', 'r': '\r'}

def unesc(s):
    out, i = [], 0
    while i < len(s):
        c = s[i]
        if c == '\\' and i + 1 < len(s):
            out.append(ESC.get(s[i + 1], '\\' + s[i + 1])); i += 2
        else:
            out.append(c); i += 1
    return ''.join(out)

def literals(path):
    """한 파일의 문자열 리터럴 (줄 번호, 값). 주석은 건너뛰어요."""
    src = open(path, encoding='utf8').read()
    i, n, line = 0, len(src), 1
    while i < n:
        c = src[i]
        if c == '\n':
            line += 1; i += 1
        elif c == '#':
            while i < n and src[i] != '\n': i += 1
        elif c in '"\'':
            q = c * 3 if src[i:i + 3] == c * 3 else c
            start = i + len(q); j = start; ln = line
            while j < n:
                if src[j] == '\\': j += 2; continue
                if src.startswith(q, j): break
                if src[j] == '\n':
                    line += 1
                    if len(q) == 1: break
                j += 1
            yield ln, unesc(src[start:j])
            i = j + len(q)
        else:
            i += 1

SKIP = ('addons', 'tests', 'tools')


def main():
    seen = {}
    files = sorted(glob.glob(ROOT + '/**/*.gd', recursive=True))
    for f in files:
        rel = os.path.relpath(f, ROOT)
        if rel.startswith(SKIP) or re.search(r'scenes/chapter\d/(stage|view3d_ch|world|dragon)', rel) or rel.endswith('name_filter.gd'): continue
        for ln, v in literals(f):
            if HAN.search(v) and v not in seen:
                seen[v] = f'{rel}:{ln}'
    with open(os.path.join(ROOT, 'tools/i18n/ko_list.tsv'), 'w', encoding='utf8') as o:
        for k, (v, w) in enumerate(seen.items()):
            o.write(f'{k}\t{v.replace(chr(92), chr(92)*2).replace(chr(10), chr(92)+"n").replace(chr(9), chr(92)+"t")}\t{w}\n')
    print(len(seen), 'strings')
main()
