#!/usr/bin/env python3
"""store/privacy-policy.md (원본) → legal-site/ 정적 사이트 (Vercel 'primelens-legal' 프로젝트).

  /            짧은 안내 + 링크
  /privacy     개인정보처리방침 (한국어)
  /privacy/en  Privacy Policy (English)

외부 라이브러리 없이 이 문서에 쓰는 마크다운만 변환한다 (### 제목, - 목록 2단, **굵게**, `코드`, URL, 이메일).
실행: python3 tool/build_legal_site.py  → 배포 절차는 store/RELEASE.md '개인정보처리방침 공개 URL'.
"""
import html
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SRC = ROOT / 'store' / 'privacy-policy.md'
OUT = ROOT / 'legal-site'

CSS = """
:root{color-scheme:light dark;--fg:#1a1a18;--bg:#f6f5f1;--mute:#6b6a66;--line:#d9d7d0;--accent:#c8502a}
@media (prefers-color-scheme:dark){:root{--fg:#ecebe6;--bg:#141413;--mute:#9a9893;--line:#2e2d2a}}
*{box-sizing:border-box}body{margin:0;background:var(--bg);color:var(--fg);
font:16px/1.7 -apple-system,BlinkMacSystemFont,"Apple SD Gothic Neo","Noto Sans KR","Segoe UI",Roboto,sans-serif}
main{max-width:720px;margin:0 auto;padding:40px 20px 64px}
h1{font-size:1.6rem;line-height:1.3;margin:0 0 8px}h2{font-size:1.1rem;margin:32px 0 8px;padding-top:16px;border-top:1px solid var(--line)}
.meta{color:var(--mute);margin:0 0 24px}.meta b{color:var(--fg)}a{color:var(--accent)}
nav{font-size:.9rem;margin-bottom:24px}nav a{margin-right:12px}ul{padding-left:1.2em}li{margin:4px 0}
code{font-family:ui-monospace,Menlo,monospace;font-size:.9em}footer{margin-top:48px;color:var(--mute);font-size:.85rem}
"""


def inline(t: str) -> str:
    t = html.escape(t, quote=False)
    t = re.sub(r'`([^`]+)`', r'<code>\1</code>', t)
    t = re.sub(r'\*\*([^*]+)\*\*', r'<b>\1</b>', t)
    t = re.sub(r'(https://[^\s<)]+)', r'<a href="\1">\1</a>', t)
    t = re.sub(r'(?<![\w.])([\w.+-]+@[\w-]+\.[\w.]+)', r'<a href="mailto:\1">\1</a>', t)
    return t


def section(md: str, start: str, end: str | None) -> str:
    a = md.index(start) + len(start)
    b = md.index(end, a) if end else len(md)
    return md[a:b]


def to_html(body: str) -> str:
    out, depth = [], 0

    def close_to(d):
        nonlocal depth
        while depth > d:
            out.append('</li></ul>')
            depth -= 1

    for raw in body.splitlines():
        line = raw.rstrip()
        if not line.strip() or line.strip() == '---':
            close_to(0)
            continue
        m = re.match(r'^(\s*)- (.*)$', line)
        if m:
            d = len(m.group(1)) // 2 + 1
            if d > depth:
                while depth < d:
                    out.append('<ul><li>')
                    depth += 1
            else:
                close_to(d)
                out.append('</li><li>')
            out.append(inline(m.group(2)))
            continue
        close_to(0)
        if line.startswith('### '):
            out.append(f'<h2>{inline(line[4:])}</h2>')
        else:
            out.append(f'<p>{inline(line)}</p>')
    close_to(0)
    s = '\n'.join(out)
    return s.replace('<ul><li>\n</li><li>', '<ul><li>')


def page(lang: str, title: str, nav: str, body: str) -> str:
    return f"""<!doctype html>
<html lang="{lang}"><head><meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1">
<title>{html.escape(title)}</title><meta name="robots" content="index,follow">
<style>{CSS}</style></head>
<body><main>
<nav>{nav}</nav>
{body}
<footer>Prime Lens Camera · AI App Company</footer>
</main></body></html>
"""


def policy(lang: str, md: str) -> str:
    # 메타(시행일·운영자·문의) 3줄은 제목 아래 회색 블록으로
    lines = md.strip().splitlines()
    meta = [l for l in lines[:4] if l.startswith('**')]
    rest = '\n'.join(l for l in lines if l not in meta)
    meta_html = '<br>'.join(inline(m) for m in meta)
    if lang == 'ko':
        title = 'Prime Lens Camera 개인정보처리방침'
        nav = '<a href="/">Prime Lens Camera</a><a href="/privacy/en" hreflang="en">English</a>'
    else:
        title = 'Prime Lens Camera Privacy Policy'
        nav = '<a href="/">Prime Lens Camera</a><a href="/privacy" hreflang="ko">한국어</a>'
    body = f'<h1>{title}</h1>\n<p class="meta">{meta_html}</p>\n{to_html(rest)}'
    return page(lang, title, nav, body)


def main():
    md = SRC.read_text(encoding='utf-8')
    ko = section(md, '## 한국어', '## English')
    en = section(md, '## English', None)
    email = re.search(r'\*\*문의:\*\*\s*(\S+@\S+)', ko).group(1)
    (OUT / 'privacy').mkdir(parents=True, exist_ok=True)
    (OUT / 'privacy.html').write_text(policy('ko', ko), encoding='utf-8')
    (OUT / 'privacy' / 'en.html').write_text(policy('en', en), encoding='utf-8')
    index = page(
        'ko',
        'Prime Lens Camera — AI App Company',
        '',
        f"""<h1>Prime Lens Camera</h1>
<p>줌 대신 렌즈를 고르는 필름 카메라 앱. AI App Company.<br>A film camera app where you pick a prime lens instead of zooming.</p>
<ul><li><a href="/privacy">개인정보처리방침</a></li><li><a href="/privacy/en">Privacy Policy (English)</a></li></ul>
<p class="meta">문의 / Contact: {inline(email)}</p>""",
    )
    (OUT / 'index.html').write_text(index, encoding='utf-8')
    (OUT / 'vercel.json').write_text(
        '{\n  "cleanUrls": true,\n  "trailingSlash": false\n}\n', encoding='utf-8')
    print('legal-site/: index.html, privacy.html, privacy/en.html, vercel.json')


if __name__ == '__main__':
    main()
