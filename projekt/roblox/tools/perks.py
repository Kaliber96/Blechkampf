#!/usr/bin/env python3
# Baut src/shared/PerkDaten.luau: die Fähigkeiten der Spielart Klassik – Namen, Texte, Seltenheit, Höchststufe und
# Wirkung wörtlich aus Blechduell.html (Liste UPS, Seltenheiten RAR, Grundwerte baseStats).
#   python3 tools/perks.py            (im Ordner projekt/roblox)
import re,json,os
H=os.path.join(os.path.dirname(__file__),'..','..','Blechduell.html')
s=open(H,encoding='utf-8').read()
i=s.index('const UPS=[');t=s[i:s.index('];',i)]
# Diese sechs brauchen fliegende Kugeln (Abprallen, Lenken, Durchfliegen, Abfangen). Die Roblox-Fassung trifft sofort – sie bleiben weg.
AUS={'bounce','home','ghost','split','pierce','orbit'}
def lu(js):
    js=js.replace('Math.max','math.max').replace('||',' or ')
    js=re.sub(r'Math\.round\(([^()]*)\)',r'math.floor(\1+0.5)',js)
    js=re.sub(r'(?<![\w.])\.(\d)',r'0.\1',js)
    return js.replace(';','; ')
ups=[]
for m in re.finditer(r"\{id:'(\w+)',n:'([^']*)',d:'([^']*)',r:'(\w)',max:(\d+),f:s=>\{(.*?)\}\}",t):
    ups.append(m.groups())
assert len(ups)==44,len(ups)
i=s.index('jumpV:430');a=s.rindex('({',0,i);b=s.index('})',i)
base=s[a+2:b]
bs=[]
# Leben: im Spiel 100 mal Lebens-Regler der Lobby (hpMul, normal 1)
m=re.search(r'maxHp:Math\.round\((\d+)\*',s[i-900:i]);assert m;bs.append('maxHp='+m.group(1))
for kv in base.split(','):
    k,v=kv.split(':')
    if not re.match(r'^-?[\d.]+$',v): continue
    bs.append('%s=%s'%(k.strip(),lu(v)))
i=s.index('const RAR=');r=s[i:s.index('};',i)]
rar=re.findall(r"(\w):\{n:'([^']*)',col:'(#\w+)',dk:'#\w+',w:([\d.]+)\}",r)
assert len(rar)==5
o=['-- Erzeugt von tools/perks.py aus Blechduell.html – nicht von Hand ändern.','local P = {}',
   'P.GRUND = function(): any','\treturn {'+','.join(bs)+'}','end',
   'P.SELTEN = {'+','.join('%s={n=%s,farbe=%s,w=%s}'%(k,json.dumps(n,ensure_ascii=False),json.dumps(c),w) for k,n,c,w in rar)+'}',
   'P.LISTE = {']
for id,n,d,r,mx,f in ups:
    o.append('\t{id=%s,n=%s,d=%s,r=%s,max=%s,%sf=function(s: any) %s end},'%(json.dumps(id),json.dumps(n,ensure_ascii=False),json.dumps(d,ensure_ascii=False),json.dumps(r),mx,'aus=true,' if id in AUS else '',lu(f)))
o+=['} :: { any }','P.VON = {} :: { [string]: any }','for _, u in P.LISTE do P.VON[u.id] = u end','return P','']
open(os.path.join(os.path.dirname(__file__),'..','src','shared','PerkDaten.luau'),'w',encoding='utf-8').write('\n'.join(o))
print(len(ups),'Fähigkeiten,',len(bs),'Grundwerte')
