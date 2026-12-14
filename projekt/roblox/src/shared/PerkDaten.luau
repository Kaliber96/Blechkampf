-- Erzeugt von tools/perks.py aus Blechduell.html – nicht von Hand ändern.
local P = {}
P.GRUND = function(): any
	return {maxHp=100,speed=270,rate=3.2,dmg=18,bspd=720,bsize=6,count=1,spread=0.14,range=1.1,bounce=0,ghost=0,explode=0,homing=0,leech=0,regen=0,dodge=0,shield=0,knock=0,crit=0,split=0,grenade=0,deathBomb=0,poison=0,slow=0,orbit=0,adren=0,thorns=0,lastst=0,pierce=0,stun=0,medkit=0,boots=0,armor=1,chain=0,mines=0,camper=0,bigshot=0,phoenix=0,radius=22,jumps=1,jumpV=430,mag=10,reload=1.5}
end
P.SELTEN = {c={n="Gewöhnlich",farbe="#a7b4c9",w=10},u={n="Ungewöhnlich",farbe="#5fd46a",w=7},r={n="Selten",farbe="#3ab0ff",w=5},e={n="Episch",farbe="#b46bff",w=2.2},l={n="Legendär",farbe="#ffb02e",w=1}}
P.LISTE = {
	{id="hp",n="Panzerplatten",d="+25 maximale Lebenspunkte",r="c",max=4,f=function(s: any) s.maxHp+=25 end},
	{id="rate",n="Schnellfeuer",d="+18 % Feuerrate",r="c",max=3,f=function(s: any) s.rate*=1.18 end},
	{id="dmg",n="Großkaliber",d="+15 % Schaden und dickere Kugeln",r="u",max=3,f=function(s: any) s.dmg*=1.15; s.bsize+=1.2 end},
	{id="spd",n="Turbobeine",d="+10 % Laufgeschwindigkeit",r="c",max=3,f=function(s: any) s.speed*=1.1 end},
	{id="bspd",n="Hochdrucklauf",d="+35 % Kugeltempo, dadurch mehr Reichweite",r="u",max=3,f=function(s: any) s.bspd*=1.35 end},
	{id="regen",n="Selbstreparatur",d="Repariert 1,2 Lebenspunkte pro Sekunde",r="c",max=3,f=function(s: any) s.regen+=1.2 end},
	{id="knock",n="Rückstoß",d="Treffer schleudern Gegner zurück",r="u",max=2,f=function(s: any) s.knock+=280 end},
	{id="mag",n="Großes Magazin",d="+5 Schuss pro Magazin",r="c",max=3,f=function(s: any) s.mag+=5 end},
	{id="rel",n="Schnelllader",d="Nachladen 30 % schneller",r="c",max=3,f=function(s: any) s.reload*=0.7 end},
	{id="jump",n="Sprungfedern",d="Doppelsprung und höhere Sprünge",r="u",max=1,f=function(s: any) s.jumps+=1; s.jumpV*=1.15 end},
	{id="multi",n="Doppellauf",d="+1 Kugel pro Schuss, −25 % Schaden",r="r",max=2,f=function(s: any) s.count+=1; s.dmg*=0.75 end},
	{id="bounce",n="Abpraller",d="Kugeln prallen 2× öfter von Wänden ab",r="r",max=3,aus=true,f=function(s: any) s.bounce+=2 end},
	{id="leech",n="Vampirkern",d="Heilt dich um 10 % deines Schadens",r="r",max=2,f=function(s: any) s.leech+=0.1 end},
	{id="dodge",n="Ausweichchip",d="8 % Chance, einem Treffer auszuweichen",r="r",max=2,f=function(s: any) s.dodge+=0.08 end},
	{id="shield",n="Energieschild",d="Blockt einen Treffer und lädt sich wieder auf",r="r",max=2,f=function(s: any) s.shield+=1 end},
	{id="crit",n="Schwachstelle",d="15 % Chance auf doppelten Schaden",r="r",max=2,f=function(s: any) s.crit+=0.15 end},
	{id="slow",n="Frostmunition",d="Treffer bremsen Gegner 1,5 s um 40 %",r="r",max=1,f=function(s: any) s.slow=1 end},
	{id="poison",n="Säurekugeln",d="Treffer ätzen 3 s lang nach",r="r",max=2,f=function(s: any) s.poison+=3 end},
	{id="dbomb",n="Letzter Knall",d="Riesige Explosion, wenn du fällst",r="r",max=1,f=function(s: any) s.deathBomb+=1 end},
	{id="glass",n="Glaskanone",d="+40 % Schaden, −35 maximale Lebenspunkte",r="r",max=1,f=function(s: any) s.dmg*=1.4; s.maxHp=math.max(30,s.maxHp-35) end},
	{id="giant",n="Koloss",d="+55 Lebenspunkte, aber größer und langsamer",r="r",max=2,f=function(s: any) s.maxHp+=55; s.radius+=7; s.speed*=0.88 end},
	{id="tiny",n="Winzling",d="Kleiner und 20 % schneller, −20 Lebenspunkte",r="r",max=2,f=function(s: any) s.radius=math.max(14,s.radius-5); s.speed*=1.2; s.maxHp=math.max(30,s.maxHp-20) end},
	{id="boom",n="Sprenggeschosse",d="Kugeln explodieren beim Aufprall",r="e",max=2,f=function(s: any) s.explode+=45 end},
	{id="home",n="Zielsuchkopf",d="Kugeln biegen leicht zu Gegnern vor dir ab",r="e",max=2,aus=true,f=function(s: any) s.homing+=1 end},
	{id="ghost",n="Geisterkugeln",d="Kugeln fliegen durch Wände, −30 % Schaden, je Wand −50 %",r="l",max=1,aus=true,f=function(s: any) s.ghost=1; s.dmg*=0.7 end},
	{id="split",n="Splitter",d="Kugeln zerplatzen beim Aufprall in Splitter",r="e",max=2,aus=true,f=function(s: any) s.split+=3 end},
	{id="gren",n="Granatwerfer",d="Wirft automatisch Granaten auf Gegner",r="e",max=2,f=function(s: any) s.grenade+=1 end},
	{id="orbit",n="Kreiselklingen",d="+1 kreisende Klinge, die Kugeln abfängt",r="l",max=2,aus=true,f=function(s: any) s.orbit+=1 end},
	{id="shotgun",n="Schrotflinte",d="+3 Kugeln mit Streuung, −30 % Schaden je Kugel, −40 % Reichweite und Magazin",r="l",max=1,f=function(s: any) s.mag=math.max(4,math.floor(s.mag*0.6+0.5)); s.count+=3; s.spread+=0.25; s.range*=0.6; s.dmg*=0.7 end},
	{id="sniper",n="Scharfschütze",d="+40 % Kugeltempo, +30 % Reichweite, −15 % Feuerrate",r="u",max=2,f=function(s: any) s.bspd*=1.4; s.range*=1.3; s.rate*=0.85 end},
	{id="adren",n="Adrenalin",d="Nach einem Abschuss 3 s lang schneller laufen und feuern",r="u",max=2,f=function(s: any) s.adren+=1 end},
	{id="thorns",n="Stachelpanzer",d="Wirft 20 % des erlittenen Schadens zurück",r="r",max=2,f=function(s: any) s.thorns+=0.2 end},
	{id="lastst",n="Letztes Aufbäumen",d="Unter 30 % Leben machst du 35 % mehr Schaden",r="r",max=1,f=function(s: any) s.lastst=1 end},
	{id="pierce",n="Durchschlag",d="Kugeln fliegen durch einen Gegner hindurch",r="e",max=2,aus=true,f=function(s: any) s.pierce+=1 end},
	{id="stun",n="Schockkugeln",d="8 % Chance, Gegner kurz zu lähmen",r="e",max=2,f=function(s: any) s.stun+=0.08 end},
	{id="medkit",n="Sanitäter",d="Jeder Abschuss repariert 30 Lebenspunkte",r="u",max=2,f=function(s: any) s.medkit+=30 end},
	{id="boots",n="Raketenstiefel",d="Sprinten ist 25 % schneller",r="c",max=2,f=function(s: any) s.boots+=0.325 end},
	{id="triple",n="Dreifachsprung",d="Ein zusätzlicher Sprung in der Luft",r="r",max=1,f=function(s: any) s.jumps+=1; s.jumpV*=1.05 end},
	{id="tank",n="Stahlhaut",d="Du nimmst 10 % weniger Schaden",r="u",max=2,f=function(s: any) s.armor=(s.armor or 1)*0.9 end},
	{id="chain",n="Kettenblitz",d="Treffer springen auf einen zweiten Gegner über",r="l",max=1,f=function(s: any) s.chain=1 end},
	{id="mines",n="Minenleger",d="Legt alle 7 s eine Mine, die bei Gegnern hochgeht",r="e",max=2,f=function(s: any) s.mines+=1 end},
	{id="camper",n="Ruhepuls",d="Im Stillstand reparierst du 3,5 Lebenspunkte pro Sekunde",r="c",max=2,f=function(s: any) s.camper+=3.5 end},
	{id="bigshot",n="Kanonenkugel",d="Jeder 6. Schuss ist eine Riesenkugel mit dreifachem Schaden",r="e",max=1,f=function(s: any) s.bigshot=1 end},
	{id="phoenix",n="Phönix",d="Einmal pro Leben stehst du mit 40 % Leben wieder auf",r="l",max=1,f=function(s: any) s.phoenix=1 end},
} :: { any }
P.VON = {} :: { [string]: any }
for _, u in P.LISTE do P.VON[u.id] = u end
return P
