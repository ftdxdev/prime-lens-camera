import os
_HERE = os.path.dirname(os.path.abspath(__file__))
FONT = os.path.join(_HERE, '..', 'fonts')
IMG = os.path.join(_HERE, 'img')
C = dict(bg='#0E0E0D', s1='#171716', s2='#22211F', line='#34322E', line2='#4A4843',
         dim='#6B6862', mute='#9A968E', ink='#EDEAE3', acc='#FF6A2B')
CSS = f"""
@font-face{{font-family:'PlexKR';src:url('file://{FONT}/IBMPlexSansKR-Regular.ttf');font-weight:400}}
@font-face{{font-family:'PlexKR';src:url('file://{FONT}/IBMPlexSansKR-Medium.ttf');font-weight:500}}
@font-face{{font-family:'PlexKR';src:url('file://{FONT}/IBMPlexSansKR-SemiBold.ttf');font-weight:600}}
@font-face{{font-family:'PlexMono';src:url('file://{FONT}/IBMPlexMono-Regular.ttf');font-weight:400}}
@font-face{{font-family:'PlexMono';src:url('file://{FONT}/IBMPlexMono-Medium.ttf');font-weight:500}}
@font-face{{font-family:'PlexMono';src:url('file://{FONT}/IBMPlexMono-SemiBold.ttf');font-weight:600}}
*{{box-sizing:border-box;margin:0;padding:0}}
html,body{{width:360px;height:800px;overflow:hidden;background:{C['bg']};color:{C['ink']};font-family:'PlexKR';-webkit-font-smoothing:antialiased}}
.a{{position:absolute}}
.mono{{font-family:'PlexMono'}}
.mute{{color:{C['mute']}}} .dim{{color:{C['dim']}}} .acc{{color:{C['acc']}}}
svg{{display:block}}
.ic{{stroke:{C['ink']};stroke-width:1.5;fill:none;stroke-linecap:square;stroke-linejoin:miter}}
"""
def svg(path, size=24, cls='ic', extra=''):
    return f'<svg width="{size}" height="{size}" viewBox="0 0 24 24" class="{cls}" {extra}>{path}</svg>'
ICON = {
 'flashoff': '<path d="M13 3 6 13h5l-1 8 7-10h-5l1-8z"/><path d="M4 4l16 16"/>',
 'grid': '<rect x="4" y="4" width="16" height="16"/><path d="M9.33 4v16M14.66 4v16M4 9.33h16M4 14.66h16"/>',
 'tune': '<path d="M4 7h9M17 7h3M4 17h3M11 17h9"/><rect x="13" y="5" width="4" height="4"/><rect x="7" y="15" width="4" height="4"/>',
 'gear': '<path d="M21.42 10.77 L21.42 13.23 L18.95 13.87 L18.24 15.59 L19.53 17.79 L17.79 19.53 L15.59 18.24 L13.87 18.95 L13.23 21.42 L10.77 21.42 L10.13 18.95 L8.41 18.24 L6.21 19.53 L4.47 17.79 L5.76 15.59 L5.05 13.87 L2.58 13.23 L2.58 10.77 L5.05 10.13 L5.76 8.41 L4.47 6.21 L6.21 4.47 L8.41 5.76 L10.13 5.05 L10.77 2.58 L13.23 2.58 L13.87 5.05 L15.59 5.76 L17.79 4.47 L19.53 6.21 L18.24 8.41 L18.95 10.13Z"/><circle cx="12" cy="12" r="3"/>',
 'flip': '<path d="M5 9a7 7 0 0 1 12.5-2.5M19 15a7 7 0 0 1-12.5 2.5"/><path d="M18 3v4h-4M6 21v-4h4"/>',
 'back': '<path d="M20 12H5M11 6l-6 6 6 6"/>',
 'close': '<path d="M6 6l12 12M18 6 6 18"/>',
 'chevup': '<path d="M7 14l5-5 5 5"/>',
 'chevdown': '<path d="M7 10l5 5 5-5"/>',
 'left': '<path d="M14 6l-6 6 6 6"/>',
 'right': '<path d="M10 6l6 6-6 6"/>',
 'image': '<rect x="4" y="5" width="16" height="14"/><path d="M4 16l5-5 4 4 2-2 5 5"/><circle cx="15.5" cy="9.5" r="1.2"/>',
 'pencil': '<path d="M5 19h3L19 8l-3-3L5 16v3z"/>',
 'plus': '<path d="M12 5v14M5 12h14"/>',
}
def statusbar():
    return f'''<div class="a" style="left:0;top:0;width:360px;height:24px">
 <div class="a" style="left:16px;top:3px;font-size:12px;font-weight:500">14:03</div>
 <div class="a" style="right:16px;top:8px;display:flex;gap:6px;align-items:center">
  <svg width="14" height="9"><path d="M0 9h2V7H0zM4 9h2V5H4zM8 9h2V3H8zM12 9h2V0h-2z" fill="{C['ink']}"/></svg>
  <svg width="20" height="10"><rect x=".5" y=".5" width="17" height="9" fill="none" stroke="{C['ink']}"/><rect x="2" y="2" width="11" height="6" fill="{C['ink']}"/><rect x="18" y="3" width="2" height="4" fill="{C['ink']}"/></svg>
 </div></div>'''
def navpill():
    return f'<div class="a" style="left:126px;top:788px;width:108px;height:4px;border-radius:2px;background:{C["ink"]};opacity:.55"></div>'
def page(body, name):
    html = f'<!doctype html><html><head><meta charset="utf-8"><style>{CSS}</style></head><body>{body}</body></html>'
    open(f'build/{name}.html','w').write(html)

# ---------- main camera ----------
def viewfinder(img, focus=True, crop=None):
    W,H,T = 360,480,72
    g = []
    g.append(f'<img class="a" src="file://{IMG}/{img}.jpg" style="left:0;top:{T}px;width:{W}px;height:{H}px">')
    # thirds grid
    lines = ''.join([f'<line x1="{W*i/3}" y1="0" x2="{W*i/3}" y2="{H}"/>' for i in (1,2)] + [f'<line x1="0" y1="{H*i/3}" x2="{W}" y2="{H*i/3}"/>' for i in (1,2)])
    # frame-line corners inset 12, arms 18
    i,a = 12,18
    corners = (f'M{i} {i+a}V{i}H{i+a} M{W-i-a} {i}H{W-i}V{i+a} M{W-i} {H-i-a}V{H-i}H{W-i-a} M{i+a} {H-i}H{i}V{H-i-a}')
    cx,cy = W/2,H/2
    cross = f'M{cx-7} {cy}H{cx+7}M{cx} {cy-7}V{cy+7}'
    fx,fy,fs = 214,300,64
    fb = f'M{fx} {fy+12}V{fy}H{fx+12} M{fx+fs-12} {fy}H{fx+fs}V{fy+12} M{fx+fs} {fy+fs-12}V{fy+fs}H{fx+fs-12} M{fx+12} {fy+fs}H{fx}V{fy+fs-12}'
    g.append(f'''<svg class="a" style="left:0;top:{T}px" width="{W}" height="{H}">
      <g stroke="#FFFFFF" stroke-opacity=".38" stroke-width=".75">{lines}</g>
      <path d="{corners}" stroke="#FFFFFF" stroke-opacity=".9" stroke-width="1.5" fill="none" stroke-linecap="square"/>
      <path d="{cross}" stroke="#FFFFFF" stroke-opacity=".75" stroke-width="1" fill="none"/>
      {f'<path d="{fb}" stroke="{C["acc"]}" stroke-width="1.5" fill="none" stroke-linecap="square"/>' if focus else ''}
    </svg>''')
    if crop:
        cw,ch=W*crop,H*crop; cx0,cy0=(W-cw)/2,(H-ch)/2
        g.append(f'<div class="a" style="left:0;top:{T}px;width:{W}px;height:{H}px;box-sizing:border-box;border-style:solid;border-color:rgba(14,14,13,.55);border-width:{cy0}px {cx0}px"></div>')
        g.append(f'<div class="a" style="left:{cx0}px;top:{T+cy0}px;width:{cw}px;height:{ch}px;border:1.5px solid {C["acc"]}"></div>')
        g.append(f'<div class="a mono" style="left:{cx0}px;top:{T+cy0-18}px;font-size:10px;color:{C["acc"]};background:rgba(14,14,13,.72);padding:1px 4px">저장 영역 ×{1/crop:.2f}</div>')
    if focus:
        g.append(f'<div class="a mono" style="left:{fx}px;top:{T+fy+fs+6}px;font-size:10px;color:{C["acc"]};letter-spacing:.5px;background:rgba(14,14,13,.72);padding:1px 4px">AE·AF</div>')
    return ''.join(g)

def topbar():
    return f'''
 <div class="a" style="left:4px;top:24px;width:72px;height:48px;display:flex;align-items:center;justify-content:center;gap:4px">{svg(ICON['flashoff'],20)}<span class="mono" style="font-size:11px;font-weight:500">OFF</span></div>
 <div class="a" style="left:76px;top:24px;width:48px;height:48px;display:flex;align-items:center;justify-content:center">{svg(ICON['grid'],20)}</div>
 <div class="a mono dim" style="left:130px;width:100px;top:40px;text-align:center;font-size:10px;letter-spacing:3px">FOCALCAM</div>
 <div class="a" style="left:260px;top:24px;width:48px;height:48px;display:flex;align-items:center;justify-content:center">{svg(ICON['tune'],20)}</div>
 <div class="a" style="left:308px;top:24px;width:48px;height:48px;display:flex;align-items:center;justify-content:center">{svg(ICON['gear'],20)}</div>'''

def infostrip(focal='35', lens='광각 ×1.5', counter='07', extra=''):
    return f'''
 <div class="a" style="left:16px;top:552px;height:32px;display:flex;align-items:baseline;gap:4px;padding-top:7px">
   <span class="mono" style="font-size:15px;font-weight:600">{focal}</span><span class="mono mute" style="font-size:11px">mm</span>
   <span class="mono mute" style="font-size:12px;margin-left:12px">{lens}</span>{extra}
 </div>
 <div class="a" style="right:16px;top:558px;display:flex;align-items:center;gap:6px">
   <span class="mono mute" style="font-size:10px;letter-spacing:.5px">No.</span>
   <span class="mono" style="font-size:13px;font-weight:500;border:1px solid {C['line2']};padding:0 5px;height:20px;line-height:18px">{counter}</span>
 </div>'''

def focaldial(sel=35):
    vals=[24,28,35,50,75]; sp=64; si=vals.index(sel)
    xs={v:180+(k-si)*sp for k,v in enumerate(vals)}
    T=584
    parts=[f'<svg class="a" style="left:0;top:{T}px" width="360" height="60">']
    parts.append(f'<path d="M175 3h10l-5 6z" fill="{C["acc"]}"/>')
    x0=xs[24]; x1=xs[75]
    k=0
    x=x0
    while x<=x1+0.1:
        major = abs((x-x0)/sp - round((x-x0)/sp))<1e-6
        h = 10 if major else 5
        col = C['ink'] if (major and abs(x-180)<0.5) else (C['mute'] if major else C['line2'])
        parts.append(f'<line x1="{x:.1f}" y1="12" x2="{x:.1f}" y2="{12+h}" stroke="{col}" stroke-width="1"/>')
        x+=sp/5
    parts.append('</svg>')
    for v in vals:
        s = v==sel
        parts.append(f'<div class="a mono" style="left:{xs[v]-30}px;width:60px;top:{T+26 if s else T+29}px;text-align:center;font-size:{20 if s else 15}px;font-weight:{600 if s else 400};color:{C["ink"] if s else C["mute"]}">{v}</div>')
    return ''.join(parts)

def filmrow(name='크롬'):
    T=646
    return f'''
 <div class="a" style="left:16px;top:{T-4}px;width:48px;height:48px;display:flex;align-items:center;justify-content:center">{svg(ICON['left'],20,extra=f'style="stroke:{C["mute"]}"')}</div>
 <div class="a" style="left:72px;top:{T}px;width:216px;height:40px;border:1px solid {C['line2']};border-radius:2px;display:flex;align-items:center;padding:0 8px 0 12px">
   <span class="mono mute" style="font-size:10px;letter-spacing:1.5px;width:44px">FILM</span>
   <span style="flex:1;text-align:center;font-size:15px;font-weight:600;margin-right:20px">{name}</span>
   {svg(ICON['chevup'],18,extra=f'style="stroke:{C["mute"]}"')}
 </div>
 <div class="a" style="left:296px;top:{T-4}px;width:48px;height:48px;display:flex;align-items:center;justify-content:center">{svg(ICON['right'],20,extra=f'style="stroke:{C["mute"]}"')}</div>'''

def deck(thumb='t_chrome'):
    cy=738
    return f'''
 <div class="a" style="left:40px;top:{cy-24}px;width:48px;height:48px;border:1px solid {C['line2']};border-radius:2px;overflow:hidden"><img src="file://{IMG}/{thumb}.jpg" style="width:48px;height:64px;margin-top:-8px"></div>
 <svg class="a" style="left:{180-40}px;top:{cy-40}px" width="80" height="80">
   <circle cx="40" cy="40" r="37" fill="none" stroke="{C['ink']}" stroke-opacity=".55" stroke-width="2"/>
   <circle cx="40" cy="40" r="31" fill="{C['ink']}"/>
   <circle cx="40" cy="40" r="24" fill="none" stroke="#CFCBC2" stroke-width="1"/>
 </svg>
 <div class="a" style="left:272px;top:{cy-24}px;width:48px;height:48px;display:flex;align-items:center;justify-content:center">{svg(ICON['flip'],24)}</div>'''

def main_screen():
    b = statusbar()+topbar()+viewfinder('chrome')+infostrip()+focaldial(35)+filmrow('크롬')+deck()+navpill()
    page(b,'01_capture_main')

# ---------- film select sheet ----------
FILMS=[('std','스탠다드'),('chrome','크롬'),('vivid','비비드'),('neg','네거'),('cine','시네'),('mono','모노'),('positive','포지티브'),('negative','네거티브'),('hardmono','하드 모노'),('mine','내 네거')]
def sheet_screen():
    b = statusbar()+topbar()+viewfinder('chrome',focus=False)+infostrip()+focaldial(35)+filmrow('크롬')+deck()
    b += '<div class="a" style="left:0;top:0;width:360px;height:800px;background:rgba(0,0,0,.62)"></div>'
    T=268
    b += f'<div class="a" style="left:0;top:{T}px;width:360px;height:{800-T}px;background:{C["s1"]};border-top:1px solid {C["line"]}"></div>'
    b += f'<div class="a" style="left:168px;top:{T+8}px;width:24px;height:3px;background:{C["line2"]}"></div>'
    b += f'<div class="a" style="left:16px;top:{T+20}px;font-size:17px;font-weight:600">필름 선택</div>'
    b += f'<div class="a mono mute" style="left:108px;top:{T+25}px;font-size:11px">기본 9 · 내 필터 1</div>'
    b += f'<div class="a" style="left:256px;top:{T+12}px;width:48px;height:48px;display:flex;align-items:center;justify-content:center">{svg(ICON["tune"],20)}</div>'
    b += f'<div class="a" style="left:304px;top:{T+12}px;width:48px;height:48px;display:flex;align-items:center;justify-content:center">{svg(ICON["close"],20)}</div>'
    b += f'<div class="a" style="left:16px;top:{T+52}px;font-size:12px" ><span style="color:{C["acc"]};font-weight:600">크롬</span><span class="mute"> — 차분한 채도, 단단한 섀도의 다큐 톤</span></div>'
    b += f'<div class="a" style="left:0;top:{T+80}px;width:360px;height:1px;background:{C["line"]}"></div>'
    gx,gap,tw=16,6,77.5; th=103.3; top=T+92; pitch=th+34
    items = FILMS+[('new','새 필터')]
    for n,(k,name) in enumerate(items):
        r,c = divmod(n,4); x=gx+c*(tw+gap); y=top+r*pitch
        sel = k=='chrome'
        if k=='new':
            b += f'<div class="a" style="left:{x}px;top:{y}px;width:{tw}px;height:{th}px;border:1px dashed {C["line2"]};display:flex;align-items:center;justify-content:center">{svg(ICON["plus"],22,extra=f"style=\"stroke:{C['mute']}\"")}</div>'
        else:
            b += f'<img class="a" src="file://{IMG}/t_{k}.jpg" style="left:{x}px;top:{y}px;width:{tw}px;height:{th}px">'
            if sel:
                b += f'<div class="a" style="left:{x-3}px;top:{y-3}px;width:{tw+6}px;height:{th+6}px;border:2px solid {C["acc"]}"></div>'
        num = '+' if k=='new' else f'{n+1:02d}'
        col = C['acc'] if sel else C['ink']
        ncol = C['acc'] if sel else C['dim']
        tag = f'<span class="mono" style="font-size:9px;color:{C["mute"]};border:1px solid {C["line2"]};padding:0 2px;margin-left:3px">내</span>' if k=='mine' else ''
        b += f'<div class="a" style="left:{x}px;top:{y+th+7}px;width:{tw+4}px;white-space:nowrap;display:flex;align-items:baseline;gap:4px"><span class="mono" style="font-size:10px;color:{ncol}">{num}</span><span style="font-size:12px;font-weight:{600 if sel else 400};color:{col if k!="new" else C["mute"]}">{name}</span>{tag}</div>'
    b += navpill()
    page(b,'02_film_select')

# ---------- editor ----------
def ruler_row(y, label, val, lo, hi, changed=True):
    x0,x1=16,344; zero = x0+(0-lo)/(hi-lo)*(x1-x0); px = x0+(val-lo)/(hi-lo)*(x1-x0)
    s=[]
    s.append(f'<div class="a" style="left:16px;top:{y+8}px;font-size:14px">{label}</div>')
    vtxt = f'{val:+.2f}' if val!=0 else '0.00'
    s.append(f'<div class="a mono" style="right:16px;top:{y+9}px;font-size:13px;font-weight:500;color:{C["ink"] if val!=0 else C["mute"]}">{vtxt}</div>')
    g=[f'<svg class="a" style="left:0;top:{y+32}px" width="360" height="26">']
    n=20
    for i in range(n+1):
        x=x0+i*(x1-x0)/n
        if abs(x-zero)<0.1: h,col=14,C['ink']
        elif i%5==0: h,col=9,C['dim']
        else: h,col=5,C['line2']
        g.append(f'<line x1="{x:.2f}" y1="{20-h}" x2="{x:.2f}" y2="20" stroke="{col}" stroke-width="1"/>')
    g.append(f'<rect x="{x0}" y="20" width="{x1-x0}" height="1" fill="{C["line"]}"/>')
    if val!=0:
        g.append(f'<rect x="{min(zero,px)}" y="19" width="{abs(px-zero)}" height="2.5" fill="{C["acc"]}"/>')
    g.append(f'<rect x="{px-1}" y="3" width="2" height="18" fill="{C["acc"]}"/>')
    g.append(f'<path d="M{px-4.5} 0h9l-4.5 5.5z" fill="{C["acc"]}"/>')
    g.append('</svg>')
    return ''.join(s)+''.join(g)

def editor_screen():
    b = statusbar()
    b += f'<div class="a" style="left:4px;top:24px;width:48px;height:48px;display:flex;align-items:center;justify-content:center">{svg(ICON["back"],22)}</div>'
    b += f'<div class="a" style="left:56px;top:35px;font-size:17px;font-weight:600">필터 편집</div>'
    b += f'<div class="a mute" style="left:224px;top:24px;width:64px;height:48px;line-height:48px;text-align:center;font-size:14px">초기화</div>'
    b += f'<div class="a" style="left:288px;top:24px;width:64px;height:48px;line-height:48px;text-align:center;font-size:14px;font-weight:600;color:{C["acc"]}">저장</div>'
    # preview 72..360
    b += f'<div class="a" style="left:0;top:72px;width:360px;height:288px;overflow:hidden"><img src="file://{IMG}/positive.jpg" style="width:360px;height:480px;margin-top:-110px"></div>'
    b += f'<div class="a" style="left:12px;top:330px;font-size:11px;background:rgba(14,14,13,.75);padding:2px 6px">샘플 이미지 · 길게 눌러 원본 비교</div>'
    b += f'<div class="a" style="right:12px;top:84px;height:32px;display:flex;align-items:center;gap:6px;background:rgba(14,14,13,.75);padding:0 10px;font-size:12px">{svg(ICON["image"],16)}사진 바꾸기</div>'
    # name row 360..420
    b += f'<div class="a mute" style="left:16px;top:370px;font-size:11px">이름</div>'
    b += f'<div class="a" style="left:16px;top:386px;font-size:16px;font-weight:500;display:flex;align-items:center;gap:6px">내 포지티브{svg(ICON["pencil"],14,extra=f"style=\"stroke:{C['mute']}\"")}</div>'
    b += f'<div class="a" style="left:16px;top:413px;width:176px;height:1px;background:{C["line2"]}"></div>'
    b += f'<div class="a mute" style="left:204px;top:370px;font-size:11px">시작점</div>'
    b += f'<div class="a" style="left:204px;top:384px;width:140px;height:32px;border:1px solid {C["line2"]};border-radius:2px;display:flex;align-items:center;justify-content:space-between;padding:0 6px 0 10px;font-size:13px">포지티브{svg(ICON["chevdown"],16,extra=f"style=\"stroke:{C['mute']}\"")}</div>'
    # tabs 424..468
    tabs=['기본','톤','질감','흑백','컬러']
    for i,t in enumerate(tabs):
        sel=i==0
        b += f'<div class="a" style="left:{8+i*68.8}px;top:424px;width:68.8px;height:44px;line-height:44px;text-align:center;font-size:14px;font-weight:{600 if sel else 400};color:{C["ink"] if sel else C["mute"]}">{t}</div>'
    b += f'<div class="a" style="left:{8+68.8/2-14}px;top:464px;width:28px;height:2px;background:{C["acc"]}"></div>'
    b += f'<div class="a" style="left:0;top:467px;width:360px;height:1px;background:{C["line"]}"></div>'
    rows=[('노출',0.0,-2,2),('대비',.15,-1,1),('채도',.25,-1,1),('색온도',.10,-1,1),('틴트',.05,-1,1)]
    for i,(l,v,lo,hi) in enumerate(rows):
        b += ruler_row(474+i*62,l,v,lo,hi)
    b += navpill()
    page(b,'03_editor')

main_screen(); sheet_screen(); editor_screen()
def crop_screen():
    ex=f'<span class="mono" style="font-size:12px;margin-left:10px;color:{C["acc"]}">크롭 ×1.47</span>'
    b = statusbar()+topbar()+viewfinder('hardmono',focus=False,crop=0.68)+infostrip('75','광각 ×3.3','12',ex)+focaldial(75)+filmrow('하드 모노')+deck('t_hardmono')+navpill()
    page(b,'04_capture_75mm_crop')
crop_screen()
print('ok')
