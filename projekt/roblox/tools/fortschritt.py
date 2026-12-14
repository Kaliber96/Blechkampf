#!/usr/bin/env python3
# Baut src/shared/FortschrittDaten.luau: Tages- und Wochenaufgaben, Kisten, Blech-Pass, Angebote, Medaillen, Prestige –
# wörtlich aus Blechduell.html. Die Listen und die Pass-Belohnungen rechnet Node mit dem Original-Code des Spiels aus.
#   python3 tools/fortschritt.py            (im Ordner projekt/roblox; braucht node)
import re,json,os,subprocess
H=os.path.join(os.path.dirname(__file__),'..','..','Blechduell.html')
s=open(H,encoding='utf-8').read()
def stueck(anfang,ende,ab=0):
    i=s.index(anfang,ab);j=s.index(ende,i)+len(ende);return s[i:j]
js=[]
js.append(stueck('function seeded(s){','}}'))
js.append(stueck('const QPOOL=[','}];'))
js.append(stueck('function qPerm(','return L}'))
js.append(stueck('function qCycle(','return L}'))
js.append(stueck('function qPick(D){','return ids}'))
js.append(stueck('const WPOOL=[','}];'))
js.append(stueck('function wPick(W){','return ids}'))
js.append(stueck('const BPP=',';'))
js.append(stueck('const BOXT={','TBP={gem:250,coin:60000};'))
js.append(stueck('function bpR(tr,n){',"return{k:'c',v:Math.round((1500+n*90)/100)*100}}"))
js.append(stueck('const OFFERS=[','}];'))
js.append(stueck('const MINT=60,',';'))
js.append(stueck('const COINF=',';'))
js.append(stueck('const SKP=[','];'))
js.append(stueck('const SKR=[',"'],")[:-1]+';')
js.append(stueck('function zmRxp(r){','}'))
js.append(stueck('function lvMile(l){',':null}'))
js.append('const MAXL=100,PRMAX=10;')
m=re.search(r'OFFC=([\d.]+);',s);assert m;js.append('const OFFC=%s;'%m.group(1))
# Feste Zahlen in Funktionen, die hier von Hand nachgebaut sind – ändert sich das Original, bricht der Bau ab
FEST=["k==='t'?{c:0,u:0,r:10,e:50,l:40}:k==='m'?{c:28,u:30,r:24,e:12,l:6}:k==='g'?{c:40,u:30,r:18,e:9,l:3}:{c:52,u:28,r:14,e:5,l:1}",
 "if(r<T.item+.15){tk+=Math.round(rnd(80,200)*(k==='t'?2.4:k==='m'?1.6:k==='g'?1.25:1)/10)*10;continue}c+=Math.round(rnd(T.coin[0],T.coin[1]))}",
 "const gch={b:.03,g:.06,m:.12,t:1}[k];if(Math.random()<gch*T.drops)it.unshift({k:'gem',v:Math.round(rnd(k==='t'?20:k==='m'?8:k==='g'?4:2,k==='t'?45:k==='m'?20:k==='g'?10:5))+gx})",
 "if(!x&&k==='t'){gx+=Math.round(rnd(15,30));continue}",
 "function prRew(k){const sk=WSK.findIndex(s=>s.ps===k),rs=SKINS.findIndex(s=>s.ps===k);return{g:k>=PRMAX?200:50,b:'m',sk:sk>0?sk:null,rs:rs>0?rs:null}}",
 "const bpt=Math.round(xp*.6);bpAdd(bpt)",
 "if(cnt){if(Math.random()<(onl?(won?1:.35):(won?.4:.1)))box='b';if(((+PROG.st.matches)|0)%10===0)box='g'}",
 "mult=G.mode==='duo'?.6:G.mode==='solo'?({leicht:.75,normal:1,schwer:1.4}[opt.diff]||1):onl?1.3:1,cf=onl?1:OFFC",
 "tXp=cnt?Math.round(Math.min(20,min)*12):0",
 "parts.push(['Abschüsse ×'+ms.k,ms.k*(zm?8:25)]);if(hs)parts.push(['Kopfschüsse ×'+hs,hs*(zm?4:15)])",
 "Math.round(zm?Math.min(ms.d/80,ms.k*6):ms.d/12)",
 "Math.min(rs.rl|0,20)*12","Math.min(rs.rs|0,30)*15","Math.round(Math.min(rs.cd,6000)/8)","Math.min(rs.bk|0,25)*30","Math.round(Math.min(rs.tw,180)*1.5)",
 "if(!zm&&ms.fl)parts.push(['Runden ohne Schaden ×'+ms.fl,ms.fl*25]);if(!zm&&bs>=3)parts.push(['Beste Serie: '+bs,Math.min(200,(bs-2)*20)])",
 "if(won&&cnt)parts.push(['Matchsieg',Math.round(150*clamp(min/3,.4,1))])",
 "perf=Math.round((raw-tXp)/Math.max(2,min)),med=cnt?medOf(G.gm,perf):0",
 "let coins=cnt?Math.round((xp*.35+(won?40:10))*COINF*cf*(1+MEDB[med])):0",
 "ovc=ov?Math.max(1,Math.round(ov*.1*COINF*cf)):0",
 "const c=Math.round((50+l*10)*COINF*cf),m=lvMile(l)",
 "if(rankUp!=null){coins+=RKREW[ra];PROG.gems=gems()+25}",
 "function medOf(gm,v){const T=MEDT[gm]||MEDT0;return v>=T[2]?4:v>=T[1]?3:v>=T[0]?2:1}",
 "function bpTier(){return Math.min(BPT,Math.floor(bpS().tok/BPS))}",
 "if(r.k==='i'){if(r.i<0)return{k:'c',v:2000};if(ownsIt(r.t,r.i)){PROG.coins+=2000;return{k:'c',v:2000}}giveIt(r.t,r.i);return r}",
 "function wNo(dt){return Math.floor((qDayNo(dt)+3)/7)}",
 "const cnt=sec>=MINT&&((ms.k|0)>0||ms.d>=100||obj>0||(zm&&(ms.r|0)>0))",
 "obj=rs?(rs.rl|0)+(rs.rs|0)+(rs.bk|0)+(rs.cd>=50?1:0):0",
 "if(g.t==='s'?0:0)" if False else "c.sort((a,b)=>a.p-b.p);const g=c[Math.floor(Math.random()*Math.min(3,c.length))]",
 "ups.push({l,c,gift:l%5===0?giftItem():null})"]
for f in FEST: assert f in s,f
js.append('''
const bpIdx=(t,n)=>({t,n});
const pass={f:[],p:[]};for(let n=1;n<=BPT;n++){pass.f.push(bpR('f',n));pass.p.push(bpR('p',n))}
const tage=[20801,20802,20836,20850,21000,21007].map(D=>[D,qPick(D)]),wochen=[2970,2971,2975,2990,3000].map(W=>[W,wPick(W)]);
const lv={};for(let l=2;l<=100;l++){const m=lvMile(l);if(m)lv[l]=m}
console.log(JSON.stringify({QPOOL,WPOOL,BOXT,TBP,BPP,BPT,BPS,BPG,TIERC,TIERG,OFFERS,MINT,MEDN,MEDB,MEDP,MEDT0,MEDT,COINF,RKREW,OFFC,SKP,SKR,pass,tage,wochen,lv,PRMAX,zm:[1,5,8,20].map(r=>[r,zmRxp(r)])}));
''')
aus=subprocess.run(['node','-e','\n'.join(js)],capture_output=True,text=True)
assert aus.returncode==0,aus.stderr[-2000:]
d=json.loads(aus.stdout)
def lu(v):
    if v is None: return 'nil'
    if isinstance(v,bool): return 'true' if v else 'false'
    if isinstance(v,(int,float)): return repr(v) if isinstance(v,float) and v!=int(v) else str(int(v))
    if isinstance(v,str): return json.dumps(v,ensure_ascii=False)
    if isinstance(v,list): return '{'+','.join(lu(x) for x in v)+'}'
    return '{'+','.join(('%s=%s'%(k,lu(x)) if re.match(r'^[A-Za-z_]\w*$',k) else '[%s]=%s'%(json.dumps(k) if not k.isdigit() else k,lu(x))) for k,x in v.items())+'}'
assert len(d['QPOOL'])==20 and len(d['WPOOL'])==18 and len(d['OFFERS'])==6 and len(d['pass']['f'])==50
# Skins der Roblox-Fassung: dieselbe Liste wie SKINS im Spiel (Daten.luau) – Preis und Seltenheit je Stelle
o=['-- Erzeugt von tools/fortschritt.py aus Blechduell.html – nicht von Hand ändern.','local F = {}']
def zeilen(name,liste):
    o.append('F.%s = {'%name)
    for x in liste: o.append('\t'+lu(x)+',')
    o.append('} :: { any }')
zeilen('TAGES',d['QPOOL']);zeilen('WOCHEN',d['WPOOL'])
o.append('F.KISTEN = '+lu({k:{kk:vv for kk,vv in v.items() if kk in('n','drops','item','coin','c1')} for k,v in d['BOXT'].items()})+' :: { [string]: any }')
o.append('-- Seltenheit eines Teils aus der Kiste in Prozent: c gewöhnlich, u ungewöhnlich, r selten, e episch, l legendär')
o.append('F.KISTEN_TEIL = {t={c=0,u=0,r=10,e=50,l=40},m={c=28,u=30,r=24,e=12,l=6},g={c=40,u=30,r=18,e=9,l=3},b={c=52,u=28,r=14,e=5,l=1}} :: { [string]: any }')
o.append('F.KISTEN_PUNKTE = {t=2.4,m=1.6,g=1.25,b=1} :: { [string]: number } -- Pass-Punkte: 80–200 mal diesem Wert')
o.append('F.KISTEN_JUWEL = {b={0.03,2,5},g={0.06,4,10},m={0.12,8,20},t={1,20,45}} :: { [string]: any } -- Chance je Platz, von, bis')
o.append('F.TITAN = '+lu(d['TBP']))
o.append('F.PASS = {preis=%d,juwelen=%d,stufen=%d,punkte=%d,stufePreis=%d,stufeJuwelen=%d,ersatz=2000,anteil=0.6}'%(d['BPP'],d['BPG'],d['BPT'],d['BPS'],d['TIERC'],d['TIERG']))
zeilen('PASS_FREI',d['pass']['f']);zeilen('PASS_PLUS',d['pass']['p'])
zeilen('ANGEBOTE',[{k:v for k,v in x.items() if k in('id','n','d','give','cost','old','tag')} for x in d['OFFERS']])
o.append('F.MIN_SEK = %d'%d['MINT'])
o.append('F.MEDAILLE = {name=%s,bonus=%s,punkte=%s,grenze=%s,grenzeZm=%s,grenzeRk=%s}'%(lu(d['MEDN'][1:]),lu(d['MEDB'][1:]),lu(d['MEDP'][1:]),lu(d['MEDT0']),lu(d['MEDT']['zm']),lu(d['MEDT']['rak'])))
o.append('F.COINF = %s'%lu(d['COINF']));o.append('F.ALLEIN = %s -- Coins, wenn kein zweiter echter Spieler dabei ist'%lu(d['OFFC']))
o.append('F.RANG_COINS = '+lu(d['RKREW'][1:])+' -- Coins beim Aufstieg in Rang 2 … 16');o.append('F.RANG_JUWELEN = 25')
o.append('F.LEVEL_KISTE = '+lu(d['lv'])+' :: { [number]: any }')
o.append('F.PRESTIGE = {max=%d,juwelen=50,juwelenMax=200,kiste="m"}'%d['PRMAX'])
o.append('F.SKIN_PREIS = '+lu(d['SKP']));o.append('F.SKIN_SELTEN = '+lu(d['SKR']))
o.append('-- Proben aus dem Original (Tag bzw. Woche → gezogene Aufgaben, Stellen ab 0): daran prüft der Test den Nachbau der Auswahl')
o.append('F.PROBE_TAGE = '+lu(d['tage']));o.append('F.PROBE_WOCHEN = '+lu(d['wochen']));o.append('F.PROBE_ZM = '+lu(d['zm']))
o+=['return F','']
open(os.path.join(os.path.dirname(__file__),'..','src','shared','FortschrittDaten.luau'),'w',encoding='utf-8').write('\n'.join(o))
print(len(d['QPOOL']),'Tagesaufgaben,',len(d['WPOOL']),'Wochenaufgaben,',len(d['BOXT']),'Kisten,',d['BPT'],'Pass-Stufen,',len(d['OFFERS']),'Angebote,',len(d['SKP']),'Skin-Preise')
