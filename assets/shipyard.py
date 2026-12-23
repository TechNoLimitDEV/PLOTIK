"""Original meshes in metres. Z up, Y north. Bake indexed tangent-ready triangle groups for Unity."""
from math import *
import struct,random
import numpy as np
from pathlib import Path
out=Path('game/Unity/Assets/Resources/Ships')
out.mkdir(exist_ok=True,parents=True)
rng=random.Random(434)
V=lambda *p:np.array(p,dtype=float)
Z=V(0,0,1)
X=V(1,0,0)
Y=V(0,1,0)
def unit(v): return v/max(1e-8,np.linalg.norm(v))
def frame(axis):
    n=unit(axis)
    s=unit(np.cross(n,Z if abs(n[2])<.9 else Y))
    return s,np.cross(n,s),n
groups={}
def surface(mat,p,uv,normal=None,both=False):
    a=np.array(p)
    h,w,_=a.shape
    if normal is None:
        normal=np.cross(np.gradient(a,axis=1),np.gradient(a,axis=0))
    n=normal/np.maximum(np.linalg.norm(normal,axis=-1)[:,:,None],1e-9)
    vertices=np.dstack((a,n,uv)).reshape(-1,8)
    i=np.arange(h*w).reshape(h,w)[:-1,:-1].reshape(-1,1)
    idx=i+np.array((0,1,w+1,0,w+1,w))
    groups.setdefault(mat,[]).append((vertices,idx.reshape(-1,3)))
    if both:
        back=vertices.copy()
        back[:,3:6]*=-1
        groups[mat].append((back,idx.reshape(-1,3)[:,::-1]))
def save(name):
    with open(out/(name+'.bytes'),'wb') as f:
        f.write(b'PLT1'+struct.pack('<i',len(groups)))
        for mat,fragments in groups.items():
            vs=[];ts=[];count=0
            for v,t in fragments:
                vs.append(v);ts.append(t+count);count+=len(v)
            v=np.vstack(vs).astype('<f4')
            t=np.vstack(ts).astype('<i4')
            assert np.isfinite(v).all() and t.max()<len(v)
            f.write(mat.encode().ljust(16,b'\0')+struct.pack('<ii',len(v),len(t)*3)+v.tobytes()+t.tobytes())
    groups.clear()
def beam(a,b,w,h,m='teak',r=.009):
    a=V(*a); b=V(*b); axis=b-a
    u,v,d=frame(axis)
    center=(a+b)*.5
    axes=[d,u,v]
    size=V(np.linalg.norm(axis),w,h)*.5
    r=min(r,min(size)*.88)
    q=size-r
    offset=(rng.random(),rng.random())
    for i in range(3):
        for sign in (-1,1):
            j,k=(i+1)%3,(i+2)%3
            def coords(i): return [-size[i],-q[i],q[i],size[i]]
            x,y=np.meshgrid(coords(j),coords(k))
            face=(size[i]*axes[i]*sign+x[:,:,None]*axes[j]*sign+y[:,:,None]*axes[k])
            core=(q[i]*axes[i]*sign+np.clip(x,-q[j],q[j])[:,:,None]*axes[j]*sign+np.clip(y,-q[k],q[k])[:,:,None]*axes[k])
            n=(face-core)
            uv=np.stack((y,x) if k==0 else (x,y),axis=2)+offset
            surface(m,center+core+r*n/np.linalg.norm(n,axis=2)[:,:,None],uv,n)
def lathe(base,direction,profile,m='iron',steps=16):
    s,t,n=frame(V(*direction))
    a=np.linspace(0,2*pi,steps+1)
    rad=np.cos(a)[:,None]*s+np.sin(a)[:,None]*t
    p=np.array([base+n*h+rad*r for h,r in profile])
    uu,vv=np.meshgrid(a*max(r for h,r in profile),np.cumsum([0]+[dist(x,y) for x,y in zip(profile,profile[1:])]))
    normals=np.cross(np.tile(np.cross(n,rad),(len(profile),1,1)),np.gradient(p,axis=0))
    surface(m,p,np.stack((vv,uu),axis=2),normals)
def rod(a,b,r,m='rope',n=10,end=None):
    v=V(*b)-a
    l=np.linalg.norm(v)
    e=end or r
    lip=min(r*.13,l*.17)
    lathe(V(*a),v,[(0,.0001),(0,r*.86),(lip,r),(l-lip,e),(l,e*.86),(l,.0001)],m,n)
def cord(a,b,r=.012,sag=.05,m='rope',cuts=10):
    a=V(*a);b=V(*b)
    s,t,n=frame(b-a)
    p=[]
    for i in range(cuts+1):
        f=i/cuts
        p.append([a+(b-a)*f-Z*sag*sin(pi*f)+r*(s*cos(j*pi/3)+t*sin(j*pi/3)) for j in range(7)])
    uv=np.stack(np.meshgrid(np.linspace(0,2*pi*r,7),np.linspace(0,dist(a,b),cuts+1)),axis=2)
    surface(m,p,uv)
def oval(c,d,m,rot=0,n=16):
    ax=np.linspace(0,2*pi,n+1)
    ay=np.linspace(-pi/2+.001,pi/2-.001,n//2+1)
    u,v=np.meshgrid(ax,ay)
    a=np.stack((np.cos(u)*np.cos(v),np.sin(u)*np.cos(v),np.sin(v)),axis=2)
    matrix=np.array([[cos(rot),0,sin(rot)],[0,1,0],[-sin(rot),0,cos(rot)]])
    surface(m,c+(a*d)@matrix.T,np.stack((u*d[0],v*d[2]),axis=2),(a/d)@matrix.T)
def plank(y,z,width,length=2,m='teak',x=0,h=.09):
    beam((x-length*.5,y,z),(x+length*.5,y,z),width,h,m)
def lash(x,y,z,r,turns):
    for i in range(turns):
        rod((x,y,z+i*.021),(x,y,z+i*.021+.02),r+sin(i)*.002,'rope',18)
def floor():
    for x in (-.79,.79):
        beam((x,-.99,-.151),(x,.99,-.151),.17,.155,'dark')
    for y in (-.63,.63):
        rod((-.99,y,-.365),(.99,y,-.365),.217,'bark',20)
        for x in [-.82,-.76,.76,.82]:
            rod((x,y,-.365),(x+.046,y,-.365),.224,'iron',18)
    for i in range(9):
        y=(i-4)*.222
        plank(y,-.045+rng.uniform(-.004,.003),.211,rng.uniform(1.954,1.996),rng.choice(['teak','teak','grey']))
        for x in (-.79,.79):
            rod((x,y,-.009),(x,y,.004),.015,'iron',8)
    save('deck')
    plank(0,-.06,1.98,1.98,'iron',h=.12)
    for i in range(-4,5): plank(i*.21,.001,.025,1.96,'brass',h=.008)
    save('steel')
def rig():
    rod((0,0,0),(0,0,5.23),.117,'dark',24,.067)
    for z in [0,.48,1.18,4.52,5.12]:
        rod((0,0,z),(0,0,z+.083),.135-z*.009,'iron',24)
    lash(0,0,.24,.125,8)
    lash(0,0,4.61,.086,7)
    for side in (-1,1):
        beam((side*.55,0,.04),(0,0,.79),.128,.128,'teak')
        for s in (-1,1):
            x,y=side*.87,s*.88
            rod((x,y,0),(x,y,.155),.069,'brass')
            cord((0,0,4.88),(x,y,.11),.014,.055)
            cord((side*1.72,.14,4.67),(x,y,.11),.01,.22)
    for h in [1.01,4.67]:
        rod((-1.85,.14,h),(1.85,.14,h),.058,'teak',16)
        for s in (-1,1):
            rod((s*1.77,.14,h),(s*1.86,.14,h),.063,'brass')
    def sheet(u,v):
        b=sin(pi*u)*sin(pi*v)
        return V((u-.5)*(3.36-.9*v-.22*sin(pi*v)),.14+b*.86+(.02*sin(24*u+v)+.03*sin(31*v-2*u))*sqrt(max(b,0)),1.10+v*3.47-.108*sin(pi*u))
    # Broadseamed ochre band and a narrow navy registration stripe
    for i in range(8):
        for bottom,top,m in [(0,.06,'navy'),(.06,.68,'sail'),(.68,.81,'ochre'),(.81,.845,'navy'),(.845,1,'sail')]:
            xx=np.linspace(i/8,(i+1)/8,6)
            yy=np.linspace(bottom,top,2+round(26*(top-bottom)))
            surface(m,[[sheet(u,v) for u in xx] for v in yy],np.stack(np.meshgrid(xx*3.4,yy*3.5),axis=2),both=True)
    for i in range(9):
        u=i/8
        for j in range(14):cord(sheet(u,j/14),sheet(u,(j+1)/14),.012 if i in (0,8) else .005,0,'rope',1)
        for j in [0,1]:
            a=sheet(u,j)
            cord(a,(a[0],.14,1.01+3.66*j),.014,0)
    # Wind pennant
    uu,vv=np.meshgrid(np.linspace(0,1,24),np.linspace(0,1,4))
    surface('ochre',np.stack((uu*.92,np.sin(uu*9)*uu*.075,5.12+vv*(.33-.325*uu)-.04*uu),axis=2),np.stack((uu,vv),axis=2),both=True)
    save('sail')
def lockers():
    for y in [-.35,.35]:
        for i in range(4):plank(y,.105+i*.132,.07,1.23,'dark' if i%2 else 'teak',h=.127)
    for x in [-.57,.57]:
        beam((x,-.325,.31),(x,.325,.31),.075,.53)
    plank(0,.633,.773,1.235,"dark",h=.085)
    for z in (.045,.57,.694):
        plank(0,z,.813,1.28,'iron' if z!=.694 else 'teak',h=.065)
    for x in [-.5,.5]:
        for y in [-.397,.397]:
            beam((x,y,.036),(x,y,.742),.092,.039,'iron')
            for z in (.11,.49,.68):rod((x,y,z),(x,y*1.061,z),.018,'brass')
        beam((x,-.42,.735),(x,.42,.735),.092,.037,'iron')
    for y in (-.411,.411):
        plank(y,.56,.05,.17,'brass',h=.198)
        rod((0,y,.477),(0,y*1.16,.477),.031,'dark')
    save('box')
    rod((0,0,0),(0,0,1.34),.064,'dark',18)
    lash(0,0,1.08,.073,6)
    lathe(V(0,0,1.28),Z,[(0,.01),(.05,.178),(.117,.18),(.135,.138),(.19,.132)],'brass',24)
    oval((0,0,1.61),(.123,.123,.19),'amber')
    for i in range(7):
        x,y=.146*cos(i*.898),.146*sin(i*.898)
        rod((x,y,1.39),(x,y,1.79),.012,'iron')
    lathe(V(0,0,1.77),Z,[(0,.19),(.03,.192),(.11,.068),(.16,.068),(.17,.001)],'iron',24)
    save('lamp')
def vegetation():
    def trunk(t):return V(t*t*.94+.32*sin(t*5),.23*t,t*7.6)
    for i in range(20):
        rod(trunk(i/20),trunk((i+1)/20),.245-i*.005,'bark',9,.235-i*.005)
    c=trunk(1)
    for i in range(15):
        a=i*2.399
        d=V(cos(a),sin(a),0)
        s=V(-sin(a),cos(a),0)
        height=4.4-i*.2
        l=2.1+i*.11
        def frond(t):return c+d*l*t+Z*(height*t-3.54*t*t)
        m=['frond','leaf','frond','moss'][i%4]
        for j in range(12):
            t=j/12
            cord(frond(t),frond(t+1/12),.036-.028*t,0,m,1)
        for side in [-1,1]:
            for j in range(17):
                t=.05+.052*j
                w=.15+.47*sin(t*pi)
                def point(f,u):
                    return frond(t+f*.049)+s*side*w*u+d*(.43+.4*t)*u-Z*w*(.12*u+.58*u*u)
                surface(m,[[point(f,u) for f in [0,1-.75*u]] for u in (0,.48,1)],np.stack(np.meshgrid([t,t+.12],[0,.3,.6]),axis=2),both=True)
    for i in range(5):oval(c+V(.24*cos(i*1.25),.24*sin(i*1.25),-.19),(.135,.13,.185),'bark',i,8)
    save('palm')
    for i in range(15):
        a=2.399*i; l=rng.uniform(.36,1.06)
        d=V(sin(a),cos(a),0)
        s=V(cos(a),-sin(a),0)
        surface(['leaf','moss','frond'][i%3],[[d*l*t+s*.117*u*sin(t*pi)+Z*l*(1.9*t-1.42*t*t-.046*abs(u)) for u in (-1,0,1)]for t in np.linspace(.001,.99,7)],np.stack(np.meshgrid([0,.1,.2],np.linspace(0,1,7)),axis=2),both=True)
    save('herb')
    oval((0,0,.18),(.42,.27,.25),'reef',.37,14)
    oval((.14,0,.14),(.24,.25,.24),'reef',-.15,10)
    save('stone')
if __name__=='__main__':
    floor();rig();lockers();vegetation()
