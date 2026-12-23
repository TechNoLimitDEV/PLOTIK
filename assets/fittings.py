from shipyard import *
for name in ['rail','wall','window','roof']:
    for x in (-.90,.90):
        for y in ((-.90,.9) if name=='roof' else (.9,)):
            rod((x,y,0),(x,y,.9 if name=='rail' else 2.19),.07,'dark')
            lash(x,y,.62,.08,4)
    if name=='roof':
        for i in range(10):plank(i*.2-.9,2.18,.198,2.05,'grey')
    if name=='rail':
        for z in (.37,.82):cord((-.9,.9,z),(.9,.9,z),.027,.1)
    if name in ['window','wall']:
        for i in range(11):
            if name=='window' and 4<=i<=8:
                for x in (-.756,.756):plank(.9,i*.196+.1,.098,.456,'teak',x,.188)
            else:plank(.9,i*.196+.1,.098,1.96,'teak',0,.188)
    save(name)
for x in (-.48,.48):
    beam((x,-.85,.1),(x,.85,.1),.115,.2,'dark')
    for y in (-.86,.86):plank(y,.11,.08,.95,'teak',h=.18)
plank(0,.134,1.61,.91,'reef',h=.07)
for j in range(6):
    for i in range(3):oval((.19*(-1)**j,.27*(j-2.5),.31),(.05,.074,.204),'frond',i-1,8)
save('crop')
for i in range(12):plank(i*.14-.77,.093,.132,.91,'navy',h=.143)
rod((-.45,.68,.23),(.45,.68,.23),.17,'sail')
save('bed')
for i in range(9):oval((cos(i*.698)*.41,sin(i*.698)*.41,.107),(.145,.138,.152),'reef',i,10)
for i in range(6):
    a=V(.25*cos(i*pi/3),.25*sin(i*pi/3),0)
    rod(a+.05*Z,-a+.41*Z,.063,'dark')
    oval(a*.44+.29*Z,(.073,.066,.26),'amber',sin(i)*.34,10)
save('fire')
for x in (-.76,.76):rod((x,0,0),(x,0,1.31),.058,'dark')
for i in range(14):
    x=i*.112-.73
    cord((x,0,.1),(x,0,1.27),.009,0)
    cord((-.76,0,.1+i*.09),(.76,0,.1+i*.09),.009,0)
save('net')
for x in [-.5,.5]:
    lathe(V(x,0,0),Z,[(0,.31),(.05,.38),(.71,.38),(.75,.35),(.93,.09),(.98,.09),(.99,.001)],'iron' if x>0 else 'brass',24)
    for z in (.13,.67):rod((x,0,z),(x,0,z+.04),.391,'dark',20)
    rod((x,0,.87),(x,0,1.22),.05,'brass')
rod((-.5,0,1.21),(.5,0,1.21),.05,'brass')
save('still')
for k in ['beacon','motor','wreck']:
    plank(0,.29,.71,.88,'ochre',h=.56)
    for y in (-.31,.31):plank(y,.61,.09,.92,'iron',h=.12)
    for x in (-.31,.31):
        for z in (.15,.38):rod((x,-.33,z),(x,-.393,z),.076,'iron',16)
    if k=='beacon':
        rod((0,0,.52),(0,0,3.54),.046,'iron',12,.025)
        for z in (.8,1.2,1.6):rod((0,0,z),(0,0,z+.19),.097,'ochre')
        oval((0,0,3.55),(.12,.12,.17),'amber')
    elif k=='motor':
        rod((0,.25,.23),(0,.6,-.61),.106,'iron')
        for i in range(3):
            a=i*pi*2/3
            oval((sin(a)*.166,.6,-.61+cos(a)*.166),(.071,.061,.18),'brass',a)
    save(k)
plank(0,.03,.175,1.13,'grey',h=.088)
save('wood')
for i in range(4):rod((0,0,.08*i),(0,0,.08*i+.079),.232,'rope',18)
save('fiber')
for name,col in [('pearl','sail'),('fruit','ochre'),('seed','dark'),('ore','brass'),('iron','iron')]:
    oval((0,0,.077),(.15,.101,.12),col,.7,12)
    if name=='fruit':oval((.056,0,.2),(.09,.041,.013),'leaf',-.2,10)
    save(name)
def limb(chain,mat):
    for (a,r),(b,e) in zip(chain,chain[1:]):
        rod(a,b,r,mat,14,e)
        oval(a,(r,r,r),mat,0,12)
for k in ('trader','crew'):
    coat='ochre' if k=='trader' else 'navy'
    for s in (-1,1):
        x=.106*s
        limb([((x,0,.89),.099),((x,.023,.55),.087),((x,-.015,.42),.072),((x,-.016,.31),.084),((x,0,.107),.054)],'navy')
        oval((x,.048,.077),(.084,.153,.079),'dark')
        limb([((.203*s,0,1.41),.085),((.271*s,0,1.16),.067),((.277*s,.064,1.026),.061),((.25*s,.118,.938),.042)],coat)
        oval((.253*s,.138,.88),(.042,.046,.09),'skin')
    oval((0,0,1.14),(.206,.146,.364),coat)
    oval((0,0,1.372),(.259,.136,.152),coat)
    oval((0,0,.94),(.207,.151,.078),'dark')
    rod((0,0,1.42),(0,0,1.61),.079,'skin')
    oval((0,.012,1.654),(.105,.114,.146),'skin')
    oval((0,-.013,1.708),(.111,.124,.115),'dark')
    oval((0,.12,1.647),(.021,.028,.032),'skin')
    oval((0,.102,1.68),(.104,.03,.029),'iron')
    rod((0,0,1.739),(0,0,1.769),.161,coat,24)
    oval((0,-.142,1.232),(.171,.094,.234),'dark')
    for s in (-1,1):
        beam((s*.115,.13,1.01),(s*.117,.105,1.49),.042,.05,'dark')
    save(k)
for k in ('deer','boar'):
    deer=k=='deer'
    c=.91 if deer else .586
    mat='teak' if deer else 'dark'
    oval((0,0,c),(.214,.596,.267),mat)
    for i in (-1,1):
        for j in (-1,1):
            x,y=i*.139,j*.386
            limb([((x,y,c),.113),((x,y-.087,c*.53),.052),((x,y,.082),.036)],mat)
            oval((x,y,.054),(.048,.073,.065),'dark')
    h=c+(.524 if deer else .057)
    rod((0,.39,c),(0,.624,h),.19,mat,16,.113)
    oval((0,.696,h),(.147,.219,.149),mat)
    oval((0,.876,h-.055),(.091,.119,.074),'dark')
    for s in (-1,1):
        oval((.119*s,.76,h+.025),(.031,.029,.029),'iron')
        oval((.12*s,.618,h+.129),(.05,.068,.14),mat,s*.76)
        if deer:
            rod((s*.048,.647,h),(s*.24,.542,h+.465),.026,'rope',9,.008)
            for i in range(3):rod((s*(.116+.044*i),.611-.023*i,h+.17+.104*i),(s*(.17+.05*i),.823-.036*i,h+.298+.118*i),.018,'rope',8,.004)
    save(k)
lathe(V(0,-1.34,-.16),Y,[(0,.04),(.41,.085),(.97,.241),(1.54,.28),(1.96,.21),(2.3,.109),(2.49,.001)],'slate',24)
for s in (-1,1):
    rod((0,-1.12,-.16),(0,-1.49,-.16+s*.46),.107,'slate',12,.008)
    rod((0,.16,-.217),(.597*s,-.202,-.32),.127,'slate',12,.005)
    oval((.162*s,.805,-.14),(.031,.032,.031),'iron')
rod((0,0,-.009),(0,-.253,.392),.141,'slate',14,.008)
save('shark')
