"""Generate tileable physical colour and tangent-space normal pairs, one metre per repeat."""
import numpy as np
from scipy.ndimage import map_coordinates
from PIL import Image
from pathlib import Path
path=Path('game/Unity/Assets/Resources/Materials')
path.mkdir(exist_ok=True,parents=True)
rng=np.random.default_rng(1527)
N=1024
y,x=np.mgrid[0:N,0:N].astype('f')/N
def field(a,b=None,u=x,v=y):
    b=b or a
    return map_coordinates(rng.normal(size=(b,a)).astype('f'),(v*b,u*a),order=3,mode='grid-wrap')
def fbm(a,b=None):
    return sum(field(a*2**i,(b or a)*2**i)*(.63**i) for i in range(5))
def save(name,c,h,k):
    du=(np.roll(h,1,1)-np.roll(h,-1,1))*k
    dv=(np.roll(h,-1,0)-np.roll(h,1,0))*k
    n=np.stack((du,dv,np.ones_like(h)),axis=2)
    n=n/np.linalg.norm(n,axis=2)[:,:,None]
    for suffix,rgb in [('',c),('_n',127.5*(1+n))]:
        Image.fromarray(np.clip(rgb,0,255).astype('uint8')).save(path/(name+suffix+'.png'))
def rgb(v): return v[:,:,None]
def tint(base,v):return np.array(base)+rgb(v)
s=field(8)
# Flow around knots. Circular distances preserve exact texture wrapping.
q=y+.009*field(3,8)+.002*field(8,28)
for i in range(8):
    a,b=rng.random(2)
    d=((x-a+.5)%1-.5)*.49
    e=(y-b+.5)%1-.5
    q+=e*.88*np.exp(-(d*d+e*e)*620)
grain=field(7,300,x,q)*.6+field(26,850,x,q)*.4
rings=np.cos(6.283*(q*70+field(5,35,x,q)*.25))
groove=np.maximum(0,field(6,225,x,q)-1.4)
bleach=np.clip(field(6,15)*.64+.18,0,1)
scrape=field(120,870)
value=grain*16+rings*6+field(4,40,x,q)*9-groove*51+s*5+scrape*6
save('teak',tint((154,101,61),value)+rgb(bleach)*[19,31,42],grain*.21+rings*.24-groove+scrape*.06,.79)
dust=field(928)
scale=fbm(12)
rust=np.clip(scale*1.45-1.6,0,1)
save('iron',tint((82,88,87),dust*9+scale*8+field(19,670)*4)+rgb(rust)*[52,-23,-51],scale*.55+dust*.07+rust,.86)
weave=np.sin(6.2831853*x*286)*np.sin(6.2831853*y*285)
h=fbm(5)
save('sail',tint((228,217,188),h*6+dust*5+weave*15),h+weave*.12+dust*.025,.58)
pits=np.maximum(0,field(630)-1.45)
ripples=np.sin(6.2831853*(y*9+field(3)*.65))
save('shoal',tint((215,188,144),ripples*4+h*7+dust*14-pits*38),ripples*2+h+dust*.09-pits*.35,.7)
v=fbm(15)
r=abs(v)
save('reef',tint((94,88,80),dust*7+v*9-r*16+h*11),v-r*.72+dust*.17,.73)
save('bark',tint((119,94,67),h*11+grain*14+np.sin(6.2831853*(q*17))*17),grain*.31+np.sin(6.2831853*q*17)*3,.67)
wave=fbm(24,56)+fbm(43,27)*.62
save('water',tint((19,104,121),wave*5),wave,.8)
(path/'water.png').unlink()
