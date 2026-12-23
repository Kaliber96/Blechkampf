#!/usr/bin/env python3
# Baut src/shared/Daten.luau aus den echten Werten von Blechduell.
#   1) node tools/daten-export.js   (liest das Spiel im Testbrowser aus, schreibt data.json in den Zwischenordner)
#   2) python3 tools/daten.py <data.json>
# Maße: 16 Spiel-Einheiten = 1 Roblox-Stud (Lauftempo 270 → 16,9 Studs/s, Wand 130 → 8,1 Studs).
import json,re,sys,os
SC=16.0
d=json.load(open(sys.argv[1],encoding='utf-8'))
def lua(v,ind=0):
    if v is None: return 'nil'
    if v is True: return 'true'
    if v is False: return 'false'
    if isinstance(v,(int,float)):
        return ('%g'%v) if isinstance(v,float) else str(v)
    if isinstance(v,str): return json.dumps(v,ensure_ascii=False)
    if isinstance(v,list): return '{'+','.join(lua(x) for x in v)+'}'
    if isinstance(v,dict):
        return '{'+','.join((k if re.match(r'^[A-Za-z_]\w*$',k) and k not in('end','and','or','not','in','do','if','then','else','for','nil','true','false','function','local','return','while','repeat','until','break') else '['+json.dumps(k)+']')+'='+lua(x) for k,x in v.items() if x is not None)+'}'
    raise TypeError(v)
r2=lambda x:round(x/SC,2)
maps=[]
for m in d['MAPS']:
    if m['lobby'] or m['zmap'] or m['rmap']: continue
    # Große Karten: Das Spiel rechnet BW*MSC und BH*MSC (MSC = 1,25), die Teile sind schon vergrößert
    w,h=(d['BW']*1.25,d['BH']*1.25) if m['big'] else (d['W'],d['H'])
    maps.append({'n':m['n'],'th':m['th'],'big':bool(m['big']),'w':r2(w),'h':r2(h),
      'parts':[[r2(p[0]),r2(p[1]),r2(p[2]),r2(p[3]),r2(p[4]),r2(p[5])] for p in m['parts']]})
hexes=lambda s:re.findall(r'#[0-9a-fA-F]{6}\b|#[0-9a-fA-F]{3}\b',s)
def h6(c): return c if len(c)==7 else '#'+''.join(x*2 for x in c[1:])
skins=[]
for i,s in enumerate(d['SKINS']):
    hs=[h6(c) for c in hexes(s['g'])]
    arm=d['SKARM'].get(str(i))
    skins.append({'n':s['n'],'bp':bool(s['bp']),'c1':hs[-1] if hs else None,'c2':hs[0] if hs else None,'arm':arm[0] if arm else None})
# Raketenkrieg: die Karte „Raketenfeld“ (Fassung mit 4 Basen; die Maße sind im Spiel schon vergrößert)
rm=[m for m in d['MAPS'] if m['rmap']][0]
rk={'n':rm['n'],'th':rm['th'],'big':True,'rk':True,'w':r2(max(p[0]+p[2] for p in rm['parts'])),'h':r2(max(p[1]+p[3] for p in rm['parts'])),
  'parts':[[r2(p[0]),r2(p[1]),r2(p[2]),r2(p[3]),r2(p[4]),r2(p[5])] for p in rm['parts']]}
th={k:{'sky':v['sky'],'fog':v['fog'],'fn':v['fn'],'hemi':v['hemi'],'sun':v['sun'],'fc':v['fc'],'wc':v['wc'],'ground':v['ground'],'night':bool(v.get('night'))} for k,v in d['THEMES'].items()}
wpn=[{'id':w['id'],'n':w['n'],'lv':w['lv'],'p':w['p'],'m':w['m'],'gg':bool(w.get('gg')),'rec':w['rec'],'info':w['info'],'d':w['d']} for w in d['WPN']]
ach=[a for a in d['ACH'] if a['k'] in('kills','wins','matches','hs','lvl','dmg','zmK','zmBest','bestS')]
ach=[{'id':a['id'],'n':a['n'],'d':a['d'],'k':a['k'],'v':a['v'],'c':a['c'],'g':a['g']} for a in ach]
out='''-- Automatisch erzeugt von tools/daten.py aus Blechduell %s – nicht von Hand ändern.
-- Alle Längen in Studs (16 Spiel-Einheiten = 1 Stud).
local D = {}
D.MASS = %g
D.WAFFEN = %s
D.AUFSATZ = %s
D.AUFSATZ_PLATZ = {"sight","barrel","mag","grip"}
D.AUFSATZ_NAME = {sight="Visier",barrel="Lauf",mag="Magazin",grip="Griff"}
D.WESTE = %s
D.HELM = %s
D.RAENGE = %s
D.XP = %s
D.KARTEN = %s
D.RAKETENKARTE = %s
D.WELTEN = %s
D.SKINS = %s
D.FARBEN = %s
D.TEAMFARBEN = %s
D.BOTNAMEN = %s
D.BOTSTUFE = %s
D.ERFOLGE = %s
D.DAILY = %s
D.ZOMBIE = %s
return D
'''%(sys.argv[2] if len(sys.argv)>2 else '',SC,lua(wpn),lua(d['ATT']),lua(d['VEST']),lua(d['HELM']),lua(d['RANKS']),lua(d['xp'][1:]),
     lua(maps),lua(rk),lua(th),lua(skins),lua(d['COLS']),lua(d['TEAMC']),lua(d['BOTPOOL']),lua(d['DIFF']),lua(ach),lua(d['dc']),
     lua([{'hp':1,'dmg':1,'sc':1,'pts':0,'n':'Schlurfer'},{'hp':.45,'dmg':.6,'sc':.68,'pts':0,'n':'Krabbler'},{'hp':5,'dmg':1.8,'sc':1.5,'pts':150,'n':'Koloss'},{'hp':.8,'dmg':1,'sc':1,'pts':20,'n':'Zünder'}]))
p=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','src','shared','Daten.luau')
open(p,'w',encoding='utf-8').write(out.replace('},{','},\n{'))
print('geschrieben',p,len(out),'Zeichen;',len(maps),'Karten,',len(wpn),'Waffen,',len(skins),'Skins,',len(ach),'Erfolge')
