import numpy as np, colorsys
from PIL import Image
src = Image.open('photo_b.jpg').convert('RGB')
w,h = src.size
# crop to exactly 3:4
th = int(w*4/3)
if th<=h:
    top=(h-th)//2; src=src.crop((0,top,w,top+th))
src = src.resize((1080,1440), Image.LANCZOS)
src.save('build/img/base.jpg', quality=90)
P = {
 'std':{},
 'chrome':dict(sat=-.32,con=.15,hi=-.2,sh=-.2,warm=-.04,shh=190,sha=.25,hih=45,hia=.1,fade=.04),
 'vivid':dict(sat=.45,con=.25,sh=-.2,hi=-.05,warm=.04,tint=.03),
 'neg':dict(sat=-.12,con=.22,hi=-.25,sh=-.25,warm=-.04,tint=.06,shh=175,sha=.4,hih=30,hia=.25,fade=.08,grain=.15),
 'cine':dict(sat=-.35,con=-.22,sh=.2,hi=-.25,shh=190,sha=.2,fade=.05),
 'mono':dict(mono='y',con=.2,sh=-.1,hi=-.05,grain=.3),
 'positive':dict(sat=.25,con=.15,warm=.1,tint=.05,hi=-.1,hih=35,hia=.2,shh=215,sha=.15,vig=.2),
 'negative':dict(sat=-.25,con=-.15,fade=.15,warm=.2,tint=-.06,sh=.15,hi=-.2,shh=160,sha=.25,hih=50,hia=.3,grain=.1),
 'hardmono':dict(mono='r',con=.8,sh=-.3,hi=.2,grain=.55,vig=.45),
 'mine':dict(sat=-.1,con=.1,warm=.15,fade=.1,shh=200,sha=.2,hih=40,hia=.2,grain=.2,vig=.15),
}
def hue_rgb(hdeg):
    return np.array(colorsys.hsv_to_rgb(hdeg/360,1,1))
def apply(img, p, seed=1):
    a = np.asarray(img).astype(np.float32)/255
    if p.get('mono'):
        wts = {'y':(0.4,0.5,0.1),'r':(0.7,0.25,0.05)}[p['mono']]
        y = a@np.array(wts,dtype=np.float32); a = np.stack([y,y,y],-1)
    lum = (a@np.array([.2126,.7152,.0722],dtype=np.float32))[...,None]
    s=p.get('sat',0); a = lum + (a-lum)*(1+s)
    wm=p.get('warm',0); a = a + np.array([wm*.12,0,-wm*.12]); 
    t=p.get('tint',0); a = a + np.array([t*.05,-t*.06,t*.05])
    c=p.get('con',0); a = (a-.5)*(1+c*.6)+.5
    lum = np.clip((a@np.array([.2126,.7152,.0722],dtype=np.float32))[...,None],0,1)
    shm = (1-lum)**2; him = lum**2
    a = a + p.get('sh',0)*.18*shm + p.get('hi',0)*.18*him
    if p.get('sha'): a = a + (hue_rgb(p['shh'])-.5)*p['sha']*.18*shm
    if p.get('hia'): a = a + (hue_rgb(p['hih'])-.5)*p['hia']*.18*him
    f=p.get('fade',0); a = a*(1-f*.5)+f*.5*0.35 + 0*a
    a = np.clip(a,0,1)
    H,W = a.shape[:2]
    if p.get('vig'):
        yy,xx = np.mgrid[0:H,0:W].astype(np.float32)
        d = np.sqrt(((xx-W/2)/(W/2))**2+((yy-H/2)/(H/2))**2)/1.41
        a = a*(1-p['vig']*.7*np.clip(d,0,1)[...,None]**2)
    if p.get('grain'):
        rng=np.random.default_rng(seed); n=rng.normal(0,1,(H,W,1)).astype(np.float32)
        a = a + n*p['grain']*.06
    return Image.fromarray((np.clip(a,0,1)*255).astype(np.uint8))
for k,p in P.items():
    apply(src,p).save(f'build/img/{k}.jpg', quality=88)
    t = apply(src.resize((360,480),Image.LANCZOS),p); t.save(f'build/img/t_{k}.jpg',quality=88)
print('done')
