#!/usr/bin/env python3
# Baut src/shared/RaketenDaten.luau: Regeln und Zahlen der Spielart Raketenkrieg – wörtlich aus Blechduell.html
# (Raketen RKR, Bauwerke RKB, Ausbaustufen RKLV, Waffenständer RKW, Festwerte, Lage der Basen, Ständer und Schrotthaufen).
# Die Karte selbst („Raketenfeld“) schreibt tools/daten.py in Daten.luau.
#   python3 tools/raketen.py            (im Ordner projekt/roblox)
# Längen bleiben hier in Spiel-Einheiten (cm); der Server rechnet mit D.MASS in Studs um.
import re,json,os,math
H=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','..','Blechduell.html')
s=open(H,encoding='utf-8').read()
def stueck(anfang,ende):
    i=s.index(anfang);return s[i+len(anfang):s.index(ende,i)]
def lua(js):
    # JS-Schreibweise einfacher Listen und Tabellen → Luau (Texte bleiben unberührt)
    out=[]
    for t in re.split(r"('(?:[^'\\]|\\.)*')",js):
        if t.startswith("'"): out.append(json.dumps(t[1:-1],ensure_ascii=False))
        else:
            t=re.sub(r'([A-Za-z_]\w*):',r'\1=',t).replace('[','{').replace(']','}')
            out.append(re.sub(r'(?<![\w.])\.(\d)',r'0.\1',t))
    return ''.join(out).replace('\n',' ').strip()
def zahl(name):
    m=re.search(r'[ ,]'+name+r'=(-?[\d.]+)[,;]',s);assert m,name;return m.group(1)
def liste(name):
    m=re.search(name+r'=s=>(\[[\d.,]+\])\[',s);assert m,name;return lua(m.group(1))
RKR=lua('['+stueck('const RKR=[','];')+']')
# Raketen, die es nur in Roblox gibt (seit R-3.3), immer hinten anhängen: Die Kaufnummer ist 4 + Stelle in der Liste.
# streu: so weit streut die Salve um den Kern · abst: Sekunden zwischen zwei Raketen · sp: Schaden an Robotern im Einschlag · lohn: Schrott fürs Abfangen
# kl: kleine Rakete – die Abwehr nimmt sie erst aufs Korn, wenn keine große kommt, und je Salve zählt nur eine als abgefangen
MEHR=['{id="heuler",n="Heuler",p=150,dmg=45,r=110,T=7,hp=1,k=8,streu=330,abst=0.3,sp=22,lohn=5,kl=1,d="8 kleine Pfeif-Raketen – wenig Schaden, viel Krach"}']
RKR=RKR[:-1]+''.join(',  '+m for m in MEHR)+'}'
RKB=lua('['+stueck('const RKB=[','];')+']')
lv=stueck('const RKLV=[','];');lv=re.sub(r",d:\[[^\]]*\]",'',lv)
RKLV=lua('['+lv+']')
RKW=lua('['+stueck('const RKW=[',']')+']')
RKF=lua(stueck('const RKF=',',RKMG'))
RKTW=lua(stueck('const RKTW=',';'))
RKHEAL=lua(stueck('RKHEAL=',';'))
RKBK=lua(stueck('const RKBK=',';'))
m=re.search(r'const rkCoreHp=\(a,ts\)=>a===2\?(\d+)\*\(ts===3\?3:2\):(\d+);',s);assert m
KERN_TEAM,KERN_ALLEIN=m.group(1),m.group(2)
m=re.search(r'const MSC=([\d.]+)',s);assert m;MSC=float(m.group(1))
m=re.search(r"\{n:'Raketenfeld',th:'desert',rmap:1,sz:\[(\d+),(\d+)\]",s);assert m;W0,H0=int(m.group(1)),int(m.group(2))
# Basen: dieselbe Rechnung wie rkBases (die Prüfungen schlagen an, wenn sich dort etwas ändert)
for teil in ['c0=[400*MSC,380*MSC]','R=270*MSC','[[0,0],[1,1],[1,0],[0,1]]','slots:[-18,18,-55,55,-100,100].map(a=>at(a,R))','silo:at(180,230*MSC)','sp:[at(-38,185*MSC),at(38,185*MSC),at(0,150*MSC)]']:
    assert teil in s,teil
W1,H1=round(W0*MSC),round(H0*MSC)
jr=lambda x:math.floor(x+.5)
basen=[]
for mx,my in [[0,0],[1,1],[1,0],[0,1]]:
    x=W1-400*MSC if mx else 400*MSC;y=H1-380*MSC if my else 380*MSC
    f=math.atan2(H1/2-y,W1/2-x)
    at=lambda a,r:[jr(x+math.cos(f+math.radians(a))*r),jr(y+math.sin(f+math.radians(a))*r)]
    basen.append({'x':x,'y':y,'f':round(f,5),'slots':[at(a,270*MSC) for a in [-18,18,-55,55,-100,100]],'silo':at(180,230*MSC),'sp':[at(-38,185*MSC),at(38,185*MSC),at(0,150*MSC)]})
# Waffenständer wie rkStands, Schrotthaufen wie rkScrapSpots (Fassung mit 4 Basen)
m=re.search(r'for\(const\[k,x,y\]of(\[\[[\d,\[\]]+\]\])\)for\(const\[mx,my\]of\[\[0,0\],\[1,0\],\[0,1\],\[1,1\]\]\)add\(k,mx\?W0-x:x,my\?H0-y:y\)',s);assert m
staender=[]
for k,x,y in json.loads(m.group(1)):
    for mx,my in [[0,0],[1,0],[0,1],[1,1]]:
        a=[jr((W0-x if mx else x)*MSC),jr((H0-y if my else y)*MSC)]
        if not any(math.hypot(q['x']-a[0],q['y']-a[1])<40 for q in staender): staender.append({'k':k,'x':a[0],'y':a[1]})
m=re.search(r'function rkScrapSpots\(m\)\{.*?q=(\[\[[\d,\[\]]+\]\]),out=\[\]',s);assert m
schrott=[]
for x,y in json.loads(m.group(1)):
    for mx,my in [[0,0],[1,0],[0,1],[1,1]]:
        a=[jr((W0-x if mx else x)*MSC),jr((H0-y if my else y)*MSC)]
        if not any(math.hypot(a[0]-b[0],a[1]-b[1])<60 for b in schrott): schrott.append(a)
schrott=[a for a in schrott if 0<a[0]<W1 and 0<a[1]<H1]
m=re.search(r"v:far\?Math\.round\(rnd\((\d+),(\d+)\)\):Math\.round\(rnd\((\d+),(\d+)\)\)",s);assert m;haufen=m.groups()
m=re.search(r'function rkKill\(t,src\)\{.*?rkGive\(src,(\d+),',s);assert m;abschuss=m.group(1)
m=re.search(r'rkKillRocket\(r,b\.o,P\.h\);if\(b\.o\)rkGive\(b\.o,(\d+),',s);assert m;abfang=m.group(1)
m=re.search(r'rkGive\(src,(\d+),s\.x,s\.y\);src\.score\+=(\d+)\}',s);assert m;kernweg=m.groups()
for teil in ['dmg*.4*(1-.5*d/Rk.r)','explode(x,y,Math.min(Rk.r,300),Math.min(Rk.dmg*.25,95),src)','a=.16,Hc=520','A=clamp(L*.32,650,1600)','s.hp=Math.min(s.mhp,s.hp+500)','if(d>1900*rkK())continue','T:clamp(d3/2600,.2,.8)','P.q<.5','?.62:.8)','dmg:6,','sp=ri===2?190:ri===0?70:0','T:Rk.T+k*.22','s.shT=6','G.map.sz[0]/3200','rnd(5,9)/Math.min(1.5,k)','Math.round(6*Math.min(1.7,k))','b.tur?.6:1']:
    assert teil in s,teil
def L(v):
    if isinstance(v,dict): return '{'+','.join('%s=%s'%(k,L(x)) for k,x in v.items())+'}'
    if isinstance(v,list): return '{'+','.join(L(x) for x in v)+'}'
    return '%g'%v
o=['-- Erzeugt von tools/raketen.py aus Blechduell.html – nicht von Hand ändern. Längen in Spiel-Einheiten (16 = 1 Stud).','local RK = {}',
 'RK.RAKETEN = '+RKR,'RK.BAUWERKE = '+RKB,'RK.STUFEN = '+RKLV,'RK.STAENDER_WAFFEN = '+RKW,'RK.STAENDER_NAH = '+zahl('RKWR'),
 'RK.FEUER = '+RKF,'RK.MAGNET_MAX = '+zahl('RKMG'),'RK.FUNKTURM = '+RKTW,'RK.HEILEN = '+RKHEAL,'RK.BAUWERK_SCHROTT = '+RKBK,
 'RK.EINKOMMEN = '+zahl('RKINC'),'RK.START = '+zahl('RKSTART'),'RK.WIEDER = '+zahl('RKRESP'),'RK.ZEIT = '+zahl('RKLIM'),'RK.ENDSPURT = '+zahl('RKRUSH'),
 'RK.KERNBREITE = '+zahl('RKCW'),'RK.EMP = '+zahl('RKEMP'),'RK.REPARATUR_PAUSE = '+zahl('RKREP'),'RK.REPARATUR = 500','RK.SCHROTT_MAX = 9999',
 'RK.KERN_TEAM = '+KERN_TEAM+' -- mal 2 (Zweier-Teams) oder mal 3 (Dreier-Teams)','RK.KERN_ALLEIN = '+KERN_ALLEIN,
 'RK.TURM_TAKT = '+liste('rkTurCd'),'RK.TURM_WEIT = '+liste('rkTurR'),'RK.TURM_SCHADEN = 6','RK.TURM_KUGELN_AUF_BAUTEN = 0.6',
 'RK.ABWEHR_TAKT = '+liste('rkFlakCd'),'RK.ABWEHR_TREFFER = '+liste('rkFlakP'),'RK.ABWEHR_WEIT = 1900 -- mal Kartenmaß',
 'RK.ABWEHR_AB = 0.5 -- ab der Hälfte der Flugbahn','RK.TARN_AB = {0.8, 0.62} -- Tarnkappe sichtbar ab (ohne Radar, mit Radar)',
 'RK.SCHILD = '+liste('rkShMax'),'RK.SCHILD_LADEN = '+liste('rkShReg'),'RK.SCHILD_PAUSE = 6','RK.PRESSE = '+liste('rkPress'),
 'RK.ABSCHUSS = '+abschuss,'RK.ABFANGEN = '+abfang,'RK.KERN_ZERSTOERT = {%s, %s} -- Schrott, Punkte'%kernweg,
 'RK.HAUFEN = {%s, %s, %s, %s} -- Wert in der Mitte (von, bis), sonst (von, bis)'%haufen,'RK.HAUFEN_TAKT = {5, 9}','RK.HAUFEN_ZAHL = 6',
 'RK.BAUTEN_ANTEIL = 0.4 -- Raketenschaden an Bauwerken','RK.STREUUNG = {70, 0, 190} -- Spatz, sonst, Schwarm','RK.ABSTAND = 0.22 -- Sekunden zwischen den Raketen eines Schwarms',
 'RK.FLUG = {steig = 0.16, hoch = 520, bogen = 0.32, bogenMin = 650, bogenMax = 1600}',
 'RK.KARTENMASS = %g'%(W0/3200),'RK.BASEN = '+L(basen),'RK.STAENDER = '+L(staender),'RK.SCHROTT = '+L(schrott),'return RK','']
open(os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','src','shared','RaketenDaten.luau'),'w',encoding='utf-8').write('\n'.join(o))
print(RKR.count('id='),'Raketen,',RKB.count('id='),'Bauwerke,',len(basen),'Basen,',len(staender),'Waffenständer,',len(schrott),'Schrott-Stellen')
