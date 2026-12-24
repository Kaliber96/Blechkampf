-- Prüft die Regeln mit dem Luau-Programm (ohne Roblox):  luau tests/lauf.luau
local D, R, F, Z = ...
local n, f = 0, 0
local function ok(b, name, info)
	n += 1
	if not b then f += 1 end
	print((if b then "  ✓ " else "  ✗ ") .. name .. (if info ~= nil then "  → " .. tostring(info) else ""))
end
-- Zahlen aus dem Browser-Spiel (xpNeed)
ok(R.xpBedarf(1) == 120 and R.xpBedarf(2) == 160 and R.xpBedarf(50) == 2082.5, "XP-Bedarf wie im Spiel", R.xpBedarf(50))
for l = 1, 100 do if D.XP[l] ~= R.xpBedarf(l) then ok(false, "XP-Tabelle Level " .. l) end end
ok(#D.XP == 100, "XP-Tabelle hat 100 Einträge")
local l1 = R.level(0); local l2 = R.level(120); local l3 = R.level(1e9)
ok(l1 == 1 and l2 == 2 and l3 == 100, "Level 1, 2 und Deckel 100", l1 .. "/" .. l2 .. "/" .. l3)
ok(R.rang(1).n == "Blechbüchse" and R.rang(30).n == "Plasma-Pirat", "Ränge", R.rang(30).n)
-- Daily-Code: 14.12.2026 ist Tag 20801 → (20801·7+3) mod 31
local t = 20801 * 86400 + 5000
local c = R.dailyCode(t)
ok(c == D.DAILY[(20801 * 7 + 3) % 31 + 1] .. "1500", "Daily-Code des Tages", c)
ok(R.dailyCode(t + 86400) ~= c, "Am nächsten Tag ein anderes Wort", R.dailyCode(t + 86400))
local seen = {}; local cnt = 0
for i = 0, 30 do local w = R.dailyCode(i * 86400); if not seen[w] then seen[w] = true; cnt += 1 end end
ok(cnt == 31, "31 Tage, 31 verschiedene Wörter", cnt)
ok(R.codeNorm(" anker-1500 ") == "ANKER1500", "Eingabe wird bereinigt")
-- Waffen
local b = R.waffe(1)
ok(b.dmg == 18 and b.mag == 10 and math.abs(b.reichweite - 720 * 1.1 / 16) < 1e-6, "Blaster: Schaden 18, Magazin 10, Reichweite 49,5 Studs", b.reichweite)
local a = R.waffe(5, { 3, 1, 3, 3 }, 3, 1)
do -- Seltenheit wie bei den Skins: Stufen c, u, r, e, l; jede Waffe, die man kaufen kann, hat eine
	local fehlt = ""
	for _, w in D.WAFFEN do
		if not w.gg and not (R.SELTEN and R.SELTEN[w.id]) then fehlt ..= w.id .. " " end
	end
	ok(fehlt == "" and R.seltenStufe("weste", 3) == "e" and R.seltenStufe("helm", 1) == "r" and R.seltenStufe("sight", 1) == "c" and R.seltenStufe("grip", 3) == "r" and R.seltenStufe("weste", 0) == nil, "Seltenheit für Waffen, Aufsätze, Westen und Helm", fehlt)
end
ok(a.mag == 43 and math.abs(a.inacc - 0.05 * 0.4) < 1e-9 and math.abs(a.ruestung - 0.74) < 1e-9 and a.kopf == 1.1, "AK-47 mit Aufsätzen, Kampfpanzer, Helm", a.mag .. " Schuss")
ok(R.aufsatzPreis(1, "sight", 1) == 4000 and R.aufsatzPreis(5, "sight", 1) == 7200, "Aufsatz-Preise wie im Spiel", R.aufsatzPreis(5, "sight", 1))
local p = R.waffe(4)
ok(R.schaden(p, 0, false, 1.35, 1) == 10 and R.schaden(p, 1000, false, 1.35, 1) == 3.5, "Schrot: nah 10, weit 3,5")
ok(math.abs(R.schaden(b, 5, true, 1.35, 0.9) - 18 * 1.35 * 0.9) < 1e-9, "Kopftreffer und Weste")
-- Belohnung
ok(F.belohnung({ modus = "dm", k = 3, d = 300, t = 20, sieg = true, online = true }).coins == 0, "Unter 60 Sekunden: keine Coins")
ok(#D.KARTEN == 20 and #D.WAFFEN == 11 and #D.DAILY == 31, "20 Karten, 11 Waffen, 31 Daily-Wörter")
-- Klassik: Fähigkeiten (Zahlen aus Blechduell.html)
local P = R.PERKS
local aktiv = 0
for _, u in P.LISTE do if not u.aus then aktiv += 1 end end
ok(#P.LISTE == 44 and aktiv == 37 and P.VON.sniper.aus == true, "44 Fähigkeiten übernommen, 37 davon in Roblox aktiv (ohne „Scharfschütze“, der schwächer machte)", aktiv)
local g = R.perkWerte({})
ok(g.dmg == b.dmg and g.rate == b.rate and g.mag == b.mag and g.reichweite == b.reichweite and g.maxHp == 100 and g.spruenge == 1 and g.faecher == 0 and g.mass == 1, "Ohne Fähigkeiten: genau der Blaster, 100 Leben")
ok(R.perkWerte({ hp = 4 }).maxHp == 200 and R.perkWerte({ hp = 9 }).maxHp == 200, "Panzerplatten: +25 je Stufe, höchstens 4 Stufen")
local gl = R.perkWerte({ glass = 1 })
ok(math.abs(gl.dmg - 18 * 1.4) < 1e-9 and gl.maxHp == 65, "Glaskanone: +40 % Schaden, 65 Leben", gl.dmg)
local sf = R.perkWerte({ shotgun = 1 })
ok(sf.mag == 6 and sf.count == 4 and math.abs(sf.faecher - 0.25) < 1e-9 and math.abs(sf.dmg - 12.6) < 1e-9 and math.abs(sf.reichweite - 720 * 0.66 / 16) < 1e-9, "Schrotflinte: 4 Kugeln im Fächer, Magazin 6, Schaden 12,6", sf.faecher)
ok(math.abs(R.perkWerte({ tank = 2 }).ruestung - 0.81) < 1e-9, "Stahlhaut zweimal: 19 % weniger Schaden")
local ko = R.perkWerte({ giant = 1 })
ok(ko.maxHp == 155 and math.abs(ko.mass - 29 / 22) < 1e-9 and math.abs(ko.spd - 0.88) < 1e-9, "Koloss: 155 Leben, größer, 12 % langsamer", ko.mass)
local sp = R.perkWerte({ jump = 1, triple = 1 })
ok(sp.spruenge == 3 and math.abs(sp.sprung - (1.15 * 1.05) ^ 2) < 1e-9, "Sprungfedern + Dreifachsprung: 3 Sprünge", sp.sprung)
local mu = R.perkWerte({ multi = 2, rate = 3, rel = 1, mag = 3 })
ok(mu.count == 3 and math.abs(mu.dmg - 18 * 0.75 * 0.75) < 1e-9 and math.abs(mu.rate - 3.2 * 1.18 ^ 3) < 1e-9 and mu.mag == 25 and math.abs(mu.reload - 1.05) < 1e-9, "Doppellauf, Schnellfeuer, Schnelllader, Großes Magazin rechnen wie im Spiel")
ok(math.abs(R.perkWerte({ multi = 1 }).faecher - 0.056) < 1e-9 and math.abs(R.perkWerte({ multi = 2 }).faecher - 0.112) < 1e-9 and math.abs(sf.dmg - 12.6) < 1e-9, "Doppellauf: enger Fächer (3 und 6 Grad), der Schaden je Kugel bleibt", R.perkWerte({ multi = 2 }).faecher)
-- Angebot
local falsch, doppelt, zaehl = 0, 0, {}
for _ = 1, 3000 do
	local a = R.perkAngebot({ hp = 4, slow = 1 }, 4)
	if #a ~= 4 then falsch += 1 end
	local da = {}
	for _, id in a do
		if da[id] then doppelt += 1 end
		da[id] = true
		if P.VON[id].aus or id == "hp" or id == "slow" then falsch += 1 end
		zaehl[P.VON[id].r] = (zaehl[P.VON[id].r] or 0) + 1
	end
end
ok(falsch == 0 and doppelt == 0, "Angebot: 4 verschiedene Karten, nie eine ausgereizte oder abgeschaltete", falsch .. "/" .. doppelt)
ok(zaehl.c > zaehl.l * 4 and zaehl.l > 0, "Angebot: Gewöhnliches kommt viel öfter als Legendäres", zaehl.c .. " zu " .. zaehl.l)
local voll = {}
for _, u in P.LISTE do voll[u.id] = u.max end
voll.crit = 1
local rest = R.perkAngebot(voll, 4)
ok(#rest == 1 and rest[1] == "crit", "Angebot: Ist fast alles ausgereizt, kommt nur noch der Rest", #rest)
do
	local gefunden = false
	for _, x in F.belohnung({ modus = "kl", k = 2, d = 200, t = 200, r = 3, online = true }).teile do
		if x[2] == 105 then gefunden = true end
	end
	ok(gefunden, "Klassik: 35 XP je Rundensieg")
end
-- Raketenkrieg
local RK = R.RAK
ok(#RK.RAKETEN == 10 and #RK.BAUWERKE == 5 and #RK.BASEN == 4 and #RK.STAENDER == 16 and #RK.SCHROTT == 44, "Raketenkrieg: 10 Raketen, 5 Bauwerke, 4 Basen, 16 Waffenständer, 44 Schrott-Stellen")
ok(RK.RAKETEN[1].p == 150 and RK.RAKETEN[1].dmg == 260 and RK.START == 300 and RK.EINKOMMEN == 5 and RK.ZEIT == 360, "Raketenkrieg: Spatz 150 Schrott / 260 Schaden, Start 300, 5 pro Sekunde, 6 Minuten")
ok(R.rkEndspurt(120, RK.ZEIT) and not R.rkEndspurt(121, RK.ZEIT), "Raketenkrieg: Der Endspurt beginnt nach 4 der 6 Minuten")
do
	local P0 = R.ZM_PREIS or {}
	local teuer = true
	for id, preis in P0 do if id ~= "lmg" and preis > (P0.lmg or 0) then teuer = false end end
	ok(P0.rpg == 3000 and P0.lmg == 3500 and teuer, "Zombie-Shop: Raketenwerfer 3.000 Punkte, das LMG bleibt das Teuerste", P0.rpg)
end
do
	-- Endet das Match von selbst, zählt es ab 20 s; wer selbst geht, braucht weiter 60 s
	local function b(t: number, ende: boolean?): any return F.belohnung({ modus = "gg", k = 11, d = 1200, hs = 2, bs = 5, t = t, sieg = true, online = true, ende = ende }) end
	ok(b(42, true).coins > 0 and b(42, true).zaehlt and b(42, true).medaille > 0 and b(20, true).zaehlt and not b(19.9, true).zaehlt, "Kurzes Match zu Ende gespielt: Sieg, Coins und Medaille ab 20 Sekunden", b(42, true).coins)
	ok(b(42).coins == 0 and b(59.9).coins == 0 and b(60).coins > 0, "Wer selbst geht, braucht weiter 60 Sekunden", b(42).coins)
	ok(F.belohnung({ modus = "gg", k = 0, d = 0, t = 300, ende = true }).coins == 0, "Nur zusehen zählt auch am Matchende nicht")
end
do
	local v = {}
	for _, a in F.ERFOLG_STUFEN.zmBest do table.insert(v, a.id .. "=" .. a.v .. (if string.find(a.d, " " .. a.v .. " ", 1, true) then "" else " Text falsch")) end
	ok(table.concat(v, " ") == "zmBest_3=3 zmBest_5=5 zmBest_7=7 zmBest_10=10 zmBest_15=12 zmBest_20=15 zmBest_30=20", "Zombie-Erfolge: 3, 5, 7, 10, 12, 15 und 20 Runden, die Kennungen bleiben", table.concat(v, " "))
end
ok(R.rkKern(3) == 7500 and R.rkKern(2) == 5000, "Raketenkrieg: Kern 2.500 Leben je Teammitglied", R.rkKern(3))
ok(R.rkEndspurt(240, 720) and not R.rkEndspurt(241, 720) and R.rkEndspurt(100, 300) and not R.rkEndspurt(101, 300), "Endspurt: letzte 4 Minuten, höchstens ein Drittel der Spielzeit")
ok(R.rkHeilPreis(60) == 60 and R.rkHeilPreis(5) == 20 and R.rkHeilPreis(0.4) == 20, "Heilen: 1 Schrott je Lebenspunkt, mindestens 20")
-- Fortschritt (R-0.6): Aufgaben, Belohnung, Kisten, Pass, Prestige
local FD = F.D
local gleich = true
for _, pr in FD.PROBE_TAGE do
	local ids = F.tagesAufgaben(pr[1])
	for i = 1, 3 do if ids[i] ~= pr[2][i] then gleich = false end end
end
ok(gleich, "Tagesaufgaben: dieselbe Auswahl wie im Browser-Spiel (6 Probe-Tage)", table.concat(F.tagesAufgaben(20801), ","))
gleich = true
for _, pr in FD.PROBE_WOCHEN do
	local ids = F.wochenAufgaben(pr[1])
	for i = 1, 3 do if ids[i] ~= pr[2][i] then gleich = false end end
end
ok(gleich, "Wochenaufgaben: dieselbe Auswahl wie im Browser-Spiel (5 Probe-Wochen)", table.concat(F.wochenAufgaben(2970), ","))
local wdh = 0
for tag = 20800, 21200 do
	local a, b2 = F.tagesAufgaben(tag), F.tagesAufgaben(tag + 1)
	for i = 1, 3 do
		if a[i] == b2[i] then wdh += 1 end
		if FD.TAGES[a[i] + 1].t ~= i - 1 then wdh += 100 end
	end
end
ok(wdh == 0, "Tagesaufgaben: je eine leichte, mittlere, schwere – nie dieselbe an zwei Tagen hintereinander (400 Tage)", wdh)
ok(F.wocheNr(4) == 1 and F.wocheNr(3) == 0 and F.wocheNr(10) == 1 and F.wocheNr(11) == 2, "Woche wechselt am Montag")
gleich = true
for _, pr in FD.PROBE_ZM do if F.zmRunden(pr[1]) ~= pr[2] then gleich = false end end
ok(gleich, "Zombies: XP für überlebte Runden wie im Spiel", F.zmRunden(8))
local function xpVon(b, name)
	for _, x in b.teile do
		if string.sub(x[1], 1, #name) == name then return x[2] end
	end
	return nil
end
local bl = F.belohnung({ modus = "dm", k = 10, d = 1200, hs = 2, bs = 4, t = 300, sieg = true, online = true })
-- 60 Zeit + 250 Abschüsse + 30 Kopf + 0 Runden + 100 Schaden + 40 Serie + 150 Sieg = 630 → ×1,3 = 819 XP; Leistung (630-60)/5 = 114 → Silber (+15 % Coins)
ok(bl.xp == 819 and bl.medaille == 2 and bl.leistung == 114 and bl.coins == 75 and bl.coins == math.floor((819 * 0.35 + 40) * 0.2 * 1.15 + 0.5) and bl.punkte == 491, "Belohnung online: 819 XP, 75 Coins, Silber, 491 Pass-Punkte", bl.xp .. " XP, " .. bl.coins .. " Coins")
local ba = F.belohnung({ modus = "dm", k = 10, d = 1200, hs = 2, bs = 4, t = 300, sieg = true, online = false })
ok(ba.xp == 630 and ba.coins == 30 and ba.coins == math.floor((630 * 0.35 + 40) * 0.2 * 0.5 * 1.15 + 0.5), "Belohnung allein mit Bots: 630 XP, halbe Coins", ba.xp .. " XP, " .. ba.coins .. " Coins")
local bk = F.belohnung({ modus = "dm", k = 3, d = 400, t = 40, sieg = true, online = true })
ok(bk.zaehlt == false and bk.coins == 0 and bk.medaille == 0 and bk.xp > 0, "Unter 60 s: XP ja, Coins, Medaille und Wertung nein")
local bg = F.belohnung({ modus = "dm", k = 14, d = 1500, hs = 3, bs = 5, t = 300, sieg = true, online = true })
local bb = F.belohnung({ modus = "dm", k = 4, d = 500, t = 300, online = true })
ok(bb.medaille == 1 and F.medaille("dm", 200) == 4 and F.medaille("zm", 200) == 3 and F.medaille("rk", 60) == 2 and bg.medaille == 3 and bg.coins == math.floor((bg.xp * 0.35 + 40) * 0.2 * 1.3 + 0.5), "Medaillen: Bronze bis Platin nach Leistung je Minute; Gold gibt 30 % mehr Coins", bg.leistung)
local bz = F.belohnung({ modus = "zm", k = 50, d = 30000, hs = 10, t = 600, r = 8, online = true })
ok(xpVon(bz, "Abschüsse") == 400 and xpVon(bz, "Kopfschüsse") == 40 and xpVon(bz, "Überlebte") == 352 and xpVon(bz, "Schaden") == 300, "Zombies: 8 XP je Abschuss, 4 je Kopfschuss, Runden steigend, Schaden gedeckelt", bz.xp)
local br = F.belohnung({ modus = "rk", k = 0, d = 0, t = 400, sieg = true, online = true, rk = { rl = 30, rs = 2, cd = 9000, bk = 1, tw = 20 } })
ok(br.zaehlt and xpVon(br, "Raketen gestartet") == 240 and xpVon(br, "Raketen abgefangen") == 30 and xpVon(br, "Basis-Schaden") == 750 and xpVon(br, "Bauwerke") == 30 and xpVon(br, "Funkturm") == 30, "Raketenkrieg: Ziele bringen XP, alles gedeckelt (Raketen 20, Basis-Schaden 6.000)", br.xp)
ok(F.matchKiste(true, true, 7, 0.99) == "b" and F.matchKiste(true, false, 7, 0.36) == nil and F.matchKiste(false, true, 7, 0.41) == nil and F.matchKiste(false, false, 7, 0.09) == "b" and F.matchKiste(false, false, 20, 0.9) == "g", "Kiste am Matchende: online nach Sieg sicher, sonst 35 %; allein 40 % / 10 %; jedes 10. Match eine Große")
ok(F.levelCoins(10, 1) == 30 and F.levelCoins(10, 0.5) == 15 and F.ueberlauf(1000, 1) == 20 and F.ueberlauf(0, 1) == 0, "Level-Aufstieg und XP über Level 100 geben Coins wie im Spiel")
-- Kisten
local function reihe(werte)
	local i = 0
	return function() i += 1 return werte[(i - 1) % #werte + 1] end
end
local nichts = function(_i) return false end
local alles = function(_i) return true end
local sum = { c = 0, tok = 0, gem = 0, i = 0, n = 0, l = 0 }
for _ = 1, 4000 do
	for _, x in F.kiste("b", nichts) do
		sum[x.k] += 1
		if x.k == "i" and F.skinSelten(x.i) == "l" then sum.l += 1 end
		if x.k == "c" and (x.v < 25 or x.v > 140) then sum.n += 1 end
		if x.k == "i" and (D.SKINS[x.i + 1].bp or x.i == 0) then sum.n += 1 end
	end
end
ok(sum.n == 0 and sum.i > 4000 * 2 * 0.12 * 0.75 and sum.i < 4000 * 2 * 0.12 * 1.25 and sum.gem > 100 and sum.gem < 400, "Blechkiste: 2 Plätze, 12 % Teile, 6 % Juwelen, nie ein Prestige-Skin (4.000 Kisten)", sum.i .. " Teile, " .. sum.gem .. "× Juwelen")
local tsum = { i = 0, l = 0, gem = 0, schlecht = 0, min = 99 }
for _ = 1, 600 do
	local inhalt = F.kiste("t", nichts)
	local hatL, teile = false, 0
	for _, x in inhalt do
		if x.k == "gem" then tsum.gem += 1 end
		if x.k == "i" then
			teile += 1
			local ra = F.skinSelten(x.i)
			if ra == "l" then hatL = true end
			if ra == "c" or ra == "u" then tsum.schlecht += 1 end
		end
	end
	if hatL then tsum.l += 1 end
	tsum.min = math.min(tsum.min, teile)
end
ok(tsum.l == 600 and tsum.gem == 600 and tsum.schlecht == 0 and tsum.min >= 1, "Titan-Kiste: ein legendäres Teil und Juwelen sicher, nie gewöhnlich (600 Kisten)", tsum.l)
local voll = F.kiste("t", alles)
local nurGeld = true
for _, x in voll do if x.k == "i" then nurGeld = false end end
ok(nurGeld and voll[#voll].k == "gem" and voll[#voll].v >= 20, "Titan-Kiste, wenn man alles hat: Juwelen statt Teile", voll[#voll].v)
local fest = F.kiste("g", nichts, reihe({ 0.99 }))
ok(#fest == 1 and fest[1].k == "c" and fest[1].v == 4 * 109, "Große Kiste mit festem Würfel: 4 Plätze Münzen (je 109)", fest[1].v)
-- Hüte in Kisten (nur Roblox, seit 20.12.): nur mit hatHut, nie ein Hut, den man hat, Seltenheit wie beim Skin-Topf
do
	local MD = F.MD
	local h, s0, falsch, doppelt = 0, 0, 0, 0
	for _ = 1, 3000 do
		local gesehen = {}
		for _, x in F.kiste("m", nichts, nil, function(i) return i % 2 == 0 end) do
			if x.k == "i" then
				if x.t == "h" then
					h += 1
					if not MD.HUETE[x.i] or x.i % 2 == 0 or F.teilSelten(x) ~= MD.HUT_SELTEN[x.i] then falsch += 1 end
				else
					s0 += 1
				end
				local key = tostring(x.t) .. x.i
				if gesehen[key] then doppelt += 1 end
				gesehen[key] = true
			end
		end
	end
	ok(h > 200 and s0 > h and falsch == 0 and doppelt == 0, "Kisten mit Hüten: Hüte kommen vor, nie einer, den man schon hat, nie doppelt in einer Kiste (3.000 Mega-Kisten)", h .. " Hüte, " .. s0 .. " Skins")
	local ohne = 0
	for _ = 1, 1500 do
		for _, x in F.kiste("m", nichts) do
			if x.k == "i" and x.t ~= "s" then ohne += 1 end
		end
	end
	ok(ohne == 0, "Kisten ohne Hut-Angabe: nur Skins, wie im Browser-Spiel (1.500 Mega-Kisten)", ohne)
	-- Wer alle Skins und alle Hüte außer der Krone hat, bekommt als Teil nur noch die Krone
	local krone, anderes = 0, 0
	for _ = 1, 800 do
		for _, x in F.kiste("m", alles, nil, function(i) return i ~= 7 end) do
			if x.k == "i" then
				if x.t == "h" and x.i == 7 then krone += 1 else anderes += 1 end
			end
		end
	end
	ok(krone > 100 and anderes == 0, "Kisten mit Hüten: Fehlt nur noch die Krone, kommt als Teil nur die Krone (800 Mega-Kisten)", krone .. " × Krone")
	local schlecht, th = 0, 0
	for _ = 1, 600 do
		for _, x in F.kiste("t", nichts, nil, nichts) do
			if x.k == "i" and x.t == "h" then
				th += 1
				local ra = F.teilSelten(x)
				if ra == "c" or ra == "u" then schlecht += 1 end
			end
		end
	end
	ok(th > 50 and schlecht == 0, "Titan-Kiste mit Hüten: nie ein gewöhnlicher oder ungewöhnlicher Hut (600 Kisten)", th .. " Hüte")
	-- Wer alle gewöhnlichen Teile hat, bekommt dafür ungewöhnliche – nicht plötzlich legendäre (im Browser-Spiel springt die Reihe dorthin)
	local function hatGew(i) return F.skinSelten(i) == "c" end
	local function hatGewHut(i) return MD.HUT_SELTEN[i] == "c" end
	local zahl = { c = 0, u = 0, r = 0, e = 0, l = 0 }
	for _ = 1, 6000 do
		for _, x in F.kiste("b", hatGew, nil, hatGewHut) do
			if x.k == "i" then zahl[F.teilSelten(x)] += 1 end
		end
	end
	local teileB = zahl.u + zahl.r + zahl.e + zahl.l
	ok(zahl.c == 0 and teileB > 800 and zahl.u > teileB * 0.7 and zahl.l < teileB * 0.04, "Blechkiste, alle gewöhnlichen Teile gesammelt: stattdessen ungewöhnliche, legendär bleibt selten (6.000 Kisten)",
		string.format("%d Teile: %d ungewöhnlich, %d selten, %d episch, %d legendär", teileB, zahl.u, zahl.r, zahl.e, zahl.l))
	-- Titan-Kiste: Wer alle legendären Skins hat, bekommt als sicheres Teil einen legendären Hut
	local function hatLeg(i) return F.skinSelten(i) == "l" end
	local legHut, ohneLeg = 0, 0
	for _ = 1, 300 do
		local da = false
		for _, x in F.kiste("t", hatLeg, nil, nichts) do
			if x.k == "i" and x.t == "h" and F.teilSelten(x) == "l" then da = true end
		end
		if da then legHut += 1 else ohneLeg += 1 end
	end
	ok(legHut == 300 and ohneLeg == 0, "Titan-Kiste mit Hüten: Sind alle legendären Skins gesammelt, ist ein legendärer Hut sicher (300 Kisten)", legHut)
	-- Glücksleiste: episch oder legendär, Skin oder Hut; nichts mehr da → nil
	local gh, gs, gFalsch = 0, 0, 0
	for _ = 1, 2000 do
		local x = F.glueckGewinn(nichts, nichts)
		local ra = x and F.teilSelten(x)
		if not x or (ra ~= "e" and ra ~= "l") then gFalsch += 1 elseif x.t == "h" then gh += 1 else gs += 1 end
	end
	local nurHut = F.glueckGewinn(alles, function(i) return i ~= 7 end)
	ok(gFalsch == 0 and gh > 100 and gs > 100 and F.glueckGewinn(alles, alles) == nil and nurHut ~= nil and nurHut.t == "h" and nurHut.i == 7,
		"Glücksleiste: Bonus ist ein epischer oder legendärer Skin oder Hut, den man noch nicht hat (2.000 Würfe)", gh .. " Hüte, " .. gs .. " Skins")
	ok(F.lohnText({ k = "i", t = "h", i = 7 }) == "Hut „Krone“" and F.lohnText({ k = "i", t = "s", i = 1 }) == "Skin „" .. D.SKINS[2].n .. "“" and F.lohnText({ k = "i", i = 1 }) == F.lohnText({ k = "i", t = "s", i = 1 }),
		"Text eines Gewinns: Hut und Skin beim Namen", F.lohnText({ k = "i", t = "h", i = 7 }))
	-- Sammlung (seit 20.12.): Hüte zählen mit – jeder genau 1, in seiner Seltenheit
	local function nie(_: number): boolean return false end
	local skinsZahl, hutZahl = 0, 0
	for i0, sk in D.SKINS do
		local ra = F.skinSelten(i0 - 1)
		if i0 > 1 and not sk.bp and (ra == "c" or ra == "u" or ra == "r" or ra == "e" or ra == "l") then skinsZahl += 1 end
	end
	for _ in MD.HUETE do hutZahl += 1 end
	local h0, a0 = F.sammlung(nie, nie)
	local h1, a1, je1 = F.sammlung(nie, function(i) return i == 7 end)
	local hAlle, aAlle, jeHat, jeAlle = F.sammlung(alles, alles)
	local summe, voll = 0, true
	for ra, n in jeAlle do
		summe += n
		if jeHat[ra] ~= n then voll = false end
	end
	ok(hutZahl == 27 and h0 == 0 and a0 == skinsZahl + hutZahl and h1 == 1 and a1 == a0 and je1[MD.HUT_SELTEN[7]] == 1 and hAlle == aAlle and aAlle == a0 and summe == a0 and voll,
		"Sammlung: alle 27 Hüte zählen mit, ein Hut zählt genau 1 in seiner Seltenheit", h1 .. " von " .. a1 .. " (" .. skinsZahl .. " Skins + " .. hutZahl .. " Hüte)")
end
-- Ziele und Kisten-Chancen (Ziele.luau)
do
	local FD = F.D
	local function nie(_: number): boolean return false end
	local function alles(_: number): boolean return true end
	-- Die angezeigten Prozente gegen den echten Würfel des Servers: Der Wurf für die Seltenheit läuft in 2.000 gleichen Schritten von 0 bis 1.
	-- Alle anderen Würfe stehen fest (erster Platz: ein Teil, die übrigen: keins). So kommt die Verteilung von F.kiste ohne Zufall heraus.
	local function wuerfel(art: string, hat: any, hatHut: any): { [string]: number }
		local n: { [string]: number } = { c = 0, u = 0, r = 0, e = 0, l = 0 }
		for i = 1, 2000 do
			local nr = 0
			local folge = { 0, (i - 0.5) / 2000, 0 }
			local inhalt = F.kiste(art, hat, function(): number
				nr += 1
				return folge[nr] or 0.999
			end, hatHut)
			local mein: any = nil
			for _, x in inhalt do
				if x.k == "i" then mein = x end
			end
			if mein then n[F.teilSelten(mein)] += 1 end
		end
		for ra, z in n do n[ra] = z / 20 end
		return n
	end
	local function gleich(a: any, b: any): boolean
		for _, ra in Z.FOLGE do
			if math.abs((a[ra] or 0) - (b[ra] or 0)) > 0.06 then return false end
		end
		return true
	end
	local function lesbar(t: any): string
		local l = {}
		for _, ra in Z.FOLGE do table.insert(l, ra .. " " .. Z.prozent(t[ra])) end
		return table.concat(l, ", ")
	end
	local alleSumme, alleGleich, alleTabelle, was = true, true, true, {}
	local ohneC = function(i: number): boolean return F.skinSelten(i) == "c" end
	local ohneCHut = function(i: number): boolean return F.MD.HUT_SELTEN[i] == "c" end
	for _, art in { "b", "g", "m", "t" } do
		for _, x in { { nie, nie }, { ohneC, ohneCHut }, { alles, alles } } do
			local c = Z.chancen(art, x[1], x[2])
			local s = 0
			for _, ra in Z.FOLGE do s += c.teil[ra] end
			if math.abs(s - (if x[1] == alles then 0 else 100)) > 1e-9 then alleSumme = false end
			if art ~= "t" and not gleich(c.teil, wuerfel(art, x[1], x[2])) then alleGleich = false end
		end
		local c = Z.chancen(art)
		if not gleich(c.teil, FD.KISTEN_TEIL[art]) then alleTabelle = false end
		table.insert(was, art .. ": " .. lesbar(c.teil))
	end
	ok(alleSumme, "Kisten-Chancen: je Kiste genau 100 % (oder 0 %, wenn man alles hat)")
	ok(alleGleich, "Kisten-Chancen: Anzeige = Würfel des Servers (Blech-, Große, Mega-Kiste; neu, ohne freie gewöhnliche Teile, alles gesammelt)", lesbar(wuerfel("b", ohneC, ohneCHut)))
	ok(alleTabelle, "Kisten-Chancen: Anzeige = Tabelle KISTEN_TEIL für alle vier Kisten", table.concat(was, " | "))
	-- Titan mit echtem Zufall: 20.000 Teile, das sichere legendäre nicht mitgezählt
	do
		local n, alle = { c = 0, u = 0, r = 0, e = 0, l = 0 }, 0
		for _ = 1, 4000 do
			local leg = 0
			for _, x in F.kiste("t", nie, nil, nie) do
				if x.k == "i" then
					local ra = F.teilSelten(x)
					if ra == "l" then leg += 1 end
					if ra ~= "l" or leg > 1 then
						n[ra] += 1
						alle += 1
					end
				end
			end
		end
		-- doppelte Teile werden zu Coins, darum liegen kleine Töpfe etwas unter dem Wert: 6 Prozentpunkte Luft
		ok(math.abs(n.e / alle * 100 - 50) < 6 and math.abs(n.l / alle * 100 - 40) < 6 and math.abs(n.r / alle * 100 - 10) < 6 and n.c + n.u == 0 and Z.chancen("t").sicher == "l" and Z.chancen("t").mindestens == 100,
			"Titan-Kiste: 4.000 geöffnet, Anteile wie angezeigt (10 / 50 / 40 %), ein legendäres sicher", string.format("%.1f / %.1f / %.1f von %d", n.r / alle * 100, n.e / alle * 100, n.l / alle * 100, alle))
	end
	-- Nur noch ein legendäres Teil frei: Das sichere ist es, danach gibt es kein zweites – die Anzeige sagt das auch
	do
		local letztes = 0
		for i0 in D.SKINS do
			local i = i0 - 1
			if i > 0 and not D.SKINS[i0].bp and F.skinSelten(i) == "l" then letztes = i end
		end
		local function hatS(i: number): boolean return F.skinSelten(i) == "l" and i ~= letztes end
		local function hatH(i: number): boolean return F.teilSelten({ k = "i", t = "h", i = i }) == "l" end
		local einmal, coins, kisten = 0, 0, 500
		for _ = 1, kisten do
			local leg = 0
			for _, x in F.kiste("t", hatS, nil, hatH) do
				if x.k == "i" and F.teilSelten(x) == "l" then leg += 1 end
			end
			if leg == 1 then einmal += 1 end
		end
		local c = Z.chancen("t", hatS, hatH)
		ok(letztes > 0 and einmal == kisten and c.sicher == "l" and c.teil.l == 0 and math.abs(c.teil.e + c.teil.r - 100) < 1e-6, "Titan-Kiste, nur noch ein legendäres Teil frei: genau das eine, für weitere Plätze zeigt die Anzeige keine legendäre Chance", c.teil.l .. " %")
		local _ = coins
	end
	ok(math.abs(Z.chancen("b").mindestens - (1 - 0.88 ^ 2) * 100) < 1e-9 and Z.prozent(12) == "12 %" and Z.prozent(22.56) == "22,6 %", "Mindestens ein Teil in der Blechkiste", Z.prozent(Z.chancen("b").mindestens))
	-- Sofort-Punkte = Abrechnung
	local d, z = Z.sofort("dm"), Z.sofort("zm", 4)
	ok(d.k == 25 and d.hs == 15 and d.r == 35 and z.k == 8 and z.hs == 4 and z.r == F.zmRunden(5) - F.zmRunden(4), "Sofort-Punkte wie in der Abrechnung", d.k .. " / " .. d.hs .. " / " .. d.r .. ", Zombies " .. z.k .. " / " .. z.hs .. " / " .. z.r)
	ok(Z.serie("dm", 1, 2) == 0 and Z.serie("dm", 2, 3) == 20 and Z.serie("dm", 11, 12) == 20 and Z.serie("dm", 12, 13) == 0 and Z.serie("zm", 2, 3) == 0, "Serien-Punkte: ab 3 je 20, Deckel 200, nicht bei Zombies")
	ok(Z.aufgabeZaehler(FD.TAGES[8].n, false) == "kills" and Z.aufgabeZaehler("gibt es nicht", false) == nil, "Aufgabe findet ihren Zähler")
	-- Ziele
	local p: any = { level = 1, gesamt = 1, xp = 100, cur = 100, need = 120, pr = 0, coins = 1000, wf = { blaster = true }, weste = {}, helm = {}, aufgaben = { { n = "A", v = 10, ist = 9, lohn = "35 Coins" }, { n = "B", v = 10, ist = 10, fertig = true, lohn = "" } } }
	local f1 = Z.freischaltung(p)
	ok(f1 ~= nil and f1.titel == "Glock" and f1.lv == 3 and f1.fehlt == 180 and Z.xpFuer(3) == 280, "Nächste Freischaltung am Anfang: Glock ab Level 3, noch 180 XP", f1 and f1.text)
	ok(Z.levelBringt(p, 3) == "schaltet Glock frei" and Z.levelBringt(p, 4) == "schaltet Erweitertes Magazin frei" and Z.levelBringt(p, 16) == "schenkt dir einen Hut" and Z.levelBringt(p, 21) == "bringt " .. F.punkte(F.levelLohn(21, F.D.ALLEIN).c) .. " Coins", "Was bringt das nächste Level?", Z.levelBringt(p, 16))
	local t1, a1 = Z.fast(p)
	ok(string.find(t1, "Fast geschafft: A", 1, true) ~= nil and a1 == 0.9, "„Fast geschafft“ nennt das naheste Ziel (Aufgabe 9 von 10)", t1)
	p.level, p.gesamt, p.xp, p.coins, p.aufgaben = 3, 3, 280, 2500, {}
	local k1 = Z.kauf(p)
	ok(k1 ~= nil and k1.titel == "Glock" and k1.jetzt == true and Z.fast(p) == "Deine Coins reichen für: Glock", "Nächster Kauf: Glock, die Coins reichen", k1 and k1.text)
	p.pr, p.gesamt = 1, 103
	local f2 = Z.freischaltung(p)
	ok(f2 ~= nil and f2.art == "prestige" and f2.titel == "Prestige 2", "Nach dem Prestige ist alles offen: Ziel ist das nächste Prestige", f2 and f2.text)
	local b = Z.bereit({ pass = { stufe = 3, own = false, cf = { ["1"] = true }, cp = {} }, boxes = { b = 2, g = 1 }, geschenk = { da = true } })
	ok(b.pass == 2 and b.kisten == 3 and b.geschenk and not b.sammler and b.alle == 6, "Was bereitliegt: 2 Pass-Stufen, 3 Kisten, Geschenk", b.alle)
	local h, s = Z.teilAusText("Hut „Krone“"), Z.teilAusText(F.lohnText({ k = "i", t = "s", i = 5 }))
	ok(h ~= nil and h.t == "h" and h.i == 7 and s ~= nil and s.t == "s" and s.i == 5 and Z.teilAusText("50 Coins") == nil, "Gewinn-Zeile führt zum richtigen Teil")
	ok(F.punkte(1234567) == "1.234.567" and F.punkte(999) == "999" and F.punkte(0) == "0", "Tausenderpunkte")
end
-- Level-Straße und Waffen-Meisterschaft (nur Roblox-Fassung)
do
	local leer, kisten, luecke, seit, faellt = 0, 0, 0, 0, false
	for l = 2, 100 do
		local w = F.levelLohn(l, 0.5)
		if w.c < 100 then leer += 1 end
		if l > 2 and w.c <= F.levelLohn(l - 1, 0.5).c then faellt = true end
		seit += 1
		if w.b then
			kisten += 1
			luecke = math.max(luecke, seit)
			seit = 0
		end
		if FD.LEVEL_KISTE[l] and (w.b ~= FD.LEVEL_KISTE[l].b or w.g ~= FD.LEVEL_KISTE[l].g) then faellt = true end
	end
	ok(leer == 0 and not faellt and luecke <= 5, "Jedes Level bringt mindestens 100 Coins und mehr als das davor, spätestens alle 5 Level eine Kiste, die Kisten aus dem Browser-Spiel bleiben", kisten .. " Kisten, größte Lücke " .. luecke)
	ok(F.levelLohn(10, 1).c == 30 + 300 and F.levelLohn(10, 1).b == "g" and F.levelLohn(5, 1).b == "b" and F.levelLohn(5, 1).skin and not F.levelLohn(6, 1).skin and F.levelLohn(6, 1).b == nil, "Level 5: Blechkiste und Skin, Level 10: Große Kiste und 330 Coins", F.levelLohn(10, 1).c)
	-- Meisterschaft
	local steigt, vor = true, { ab = 0, c = 0 } :: any
	for _, m in F.MEISTER do
		if m.ab <= vor.ab or m.c <= vor.c or (m.b and not FD.KISTEN[m.b]) then steigt = false end
		vor = m
	end
	ok(steigt and #F.MEISTER == 6 and F.MEISTER[1].ab == 5, "Meisterschaft: sechs Stufen, jede verlangt mehr und bringt mehr; die erste schafft man im ersten Match")
	ok(F.meisterStufe(0) == 0 and F.meisterStufe(4.75) == 0 and F.meisterStufe(5) == 1 and F.meisterStufe(74.75) == 2 and F.meisterStufe(75) == 3 and F.meisterStufe(1e9) == 6, "Meisterschaft: Stufen genau an der Grenze")
	local w1, w2 = F.meisterWeg(4.75), F.meisterWeg(5)
	ok(w1 ~= nil and w1.nr == 1 and w1.fehlt == 1 and w2 ~= nil and w2.nr == 2 and w2.fehlt == 20 and w2.anteil == 0.2 and F.meisterWeg(1000) == nil, "Meisterschaft: was bis zur nächsten Stufe fehlt")
	ok(F.lack(80) == 3 and F.lack(80, 1) == 1 and F.lack(80, 0) == 0 and F.lack(80, 6) == 3 and F.lack(80, 0 / 0) == 3 and F.lack(80, "x") == 3 and F.lack(0, 2) == 0, "Lack: ohne Wahl der beste, nie einer, den man nicht hat")
	ok(F.meisterSumme({ a = 5, b = 80 }) == 4, "Meisterschaft: Summe aller Stufen")
	-- Was die nächsten Level bringen
	local p: any = { level = 7, gesamt = 7, xp = 0, cur = 90, need = 360, pr = 0, coins = 3000, wf = { blaster = true, glock = true }, weste = {}, helm = {}, aufgaben = {}, st = { matches = 8 }, pass = { stufe = 0, tok = 900 } }
	local l8, l5, l13 = Z.levelPreise(p, 8), Z.levelPreise(p, 5), Z.levelPreise(p, 13)
	ok(l8[1].art == "w" and l8[1].n == "MP5" and l8[#l8].art == "coins" and l5[1].art ~= "coins" and #l5 >= 3 and #l13 == 2 and l13[1].n == "Geste: Roboter-Tanz" and l13[2].n == "378 Coins" and Z.levelBringt(p, 13) == "bringt die Geste „Roboter-Tanz“", "Level-Straße: Waffe zuerst, dann Geste, Coins zuletzt", l8[1].n .. " / " .. l5[1].n .. " / " .. l13[1].n)
	p.pr = 1
	ok(Z.levelPreise(p, 8)[1].art == "coins" and Z.levelPreise(p, 13)[1].art == "coins", "Level-Straße nach dem Prestige: Waffen und Gesten gelten schon als offen")
	p.pr = 0
	ok(Z.levelBringt(p, 10) == "schaltet " .. Z.neuAb(9, 10)[1].n .. " frei" and Z.levelBringt(p, 35) == "bringt: " .. FD.KISTEN.g.n .. " + Skin", "Was bringt Level 35?", Z.levelBringt(p, 35))
	-- Nach dem Match: die nächsten Ziele
	local e = { xp = 300, coins = 500, punkte = 180, zaehlt = true, k = 9, waffen = { { i = 2, n = 6, vor = 64, nach = 70 }, { i = 1, n = 3, vor = 0, nach = 3 } } }
	local n = Z.nahe(p, e)
	local s = ""
	for _, x in n do s ..= x.titel .. " (" .. string.format("%.2f", x.matches) .. ")  " end
	ok(#n == 3 and n[1].art == "pass" and n[2].art == "meister" and n[2].titel == "Glock: Gold-Lack" and n[2].bild ~= nil and n[2].bild[2] == 23 and n[3].art == "level" and n[3].titel == "Level 8: MP5" and n[3].matches == 0.9, "Nach dem Match: die drei nahesten Ziele, das naheste zuerst", s)
	p.coins = 8000
	p.level, p.gesamt = 8, 8
	local n2 = Z.nahe(p, e)
	ok(n2[1].art == "kauf" and n2[1].matches == 0 and n2[1].titel ~= "", "Reichen die Coins, steht der Kauf ganz oben", n2[1].titel)
	p.pass, p.coins, p.need, p.cur, p.st.matches = { stufe = 50, tok = 50000 }, 0, 0, 0, 19
	local n3 = Z.nahe(p, { xp = 0, coins = 0, punkte = 0, zaehlt = true, k = 0, waffen = {} })
	ok(#n3 == 1 and n3[1].art == "kiste" and n3[1].matches == 1 and n3[1].text == "Im nächsten Match", "Die Große Kiste bei jedem 10. Match wird angekündigt", #n3)
	ok(#Z.nahe({ level = 1, wf = { blaster = true } }, {}) == 0, "Ohne Angaben keine Ziele und kein Fehler")
	-- Pech-Schutz
	local alleS = function(_: number): boolean return true end
	local keiner = function(_: number): boolean return false end
	local t = F.sicherTeil("b", keiner, keiner)
	ok(t ~= nil and t.k == "i" and F.sicherTeil("b", alleS, alleS) == nil, "Pech-Schutz: ein sicheres Teil, solange noch eins fehlt")
end
-- Angebote des Tages: nie teurer als der Inhalt einzeln, und die Ersparnis auf dem Schild stimmt
do
	local teurer, falsch = {}, {}
	for _, o in FD.ANGEBOTE do
		local einzeln = F.angebotWert(o) / (if o.cost[1] == "gem" then F.JUWEL_WERT else 1)
		if o.cost[2] > einzeln then table.insert(teurer, o.n) end
		local pro = tonumber(string.match(o.tag, "(%d+) %%"))
		if pro and (o.old == nil or math.abs((1 - o.cost[2] / o.old) * 100 - pro) > 3) or not pro and (o.old ~= nil or o.tag ~= "TAUSCH") then table.insert(falsch, o.n .. " " .. o.tag) end
	end
	ok(#FD.ANGEBOTE == 6 and #teurer == 0, "Angebote: keins kostet mehr als sein Inhalt einzeln", table.concat(teurer, ", "))
	ok(#falsch == 0, "Angebote: Ersparnis auf dem Schild ist nachgerechnet", table.concat(falsch, ", "))
	ok(FD.PASS.stufePreis == FD.PASS.stufeJuwelen * F.JUWEL_WERT, "Pass-Stufe: in Coins so teuer wie in Juwelen", FD.PASS.stufePreis)
	ok(F.passBonus(50999) == 0 and F.passBonus(51000) == 1 and F.passBonus(53400) == 3 and F.passBonus(0) == 0, "Blech-Pass: Bonus-Kiste je 1.000 Punkte über Stufe 50")
	local alle: any = {}
	for i = 1, #D.SKINS do alle[tostring(i - 1)] = true end
	ok(Z.alleSkins({ skins = alle }) and not Z.alleSkins({ skins = { ["1"] = true } }) and not Z.alleSkins({}), "Alle Skins gesammelt wird erkannt")
	ok(Z.levelBringt({ pr = 1, skins = alle }, 35) == "bringt: " .. FD.KISTEN.g.n .. " + 15 Juwelen" and Z.levelPreise({ pr = 1, skins = alle }, 35)[2].n == "15 Juwelen" and Z.levelPreise({ pr = 1, skins = {} }, 35)[2].n == "Skin geschenkt",
		"Mit voller Sammlung verspricht das Level Juwelen statt Skin", Z.levelBringt({ pr = 1, skins = alle }, 35))
	local tag = false
	for _, x in Z.levelPreise({ pr = 0 }, R.DAILY_LEVEL) do tag = tag or x.art == "code" end
	ok(tag and Z.bereit({ daily = "X", dailyDa = false }).code and Z.bereit({ daily = "X", dailyDa = false }).alle == 1 and not Z.bereit({ daily = "X", dailyDa = true }).code and not Z.bereit({}).code, "Daily-Code: steht auf der Level-Straße und unter „Liegt bereit“")
	local fremd = {}
	for _, l in { FD.TAGES, FD.WOCHEN } do
		for _, q in l do
			if string.find(q.k, "^[mw]_") and not F.AUFGABE_ART[q.k] then table.insert(fremd, q.k) end
		end
	end
	ok(#fremd == 0, "Jede Aufgabe für eine Spielart kennt ihr Portal", table.concat(fremd, ", "))
end
-- Pass
ok(F.passStufe(0) == 0 and F.passStufe(999) == 0 and F.passStufe(1000) == 1 and F.passStufe(1e9) == 50, "Blech-Pass: 1.000 Punkte je Stufe, 50 Stufen")
ok(F.passLohn("f", 1).v == 120 and F.passLohn("f", 5).b == "b" and F.passLohn("f", 10).b == "g" and F.passLohn("f", 50).b == "m" and F.passLohn("f", 7).k == "gem" and F.passLohn("p", 6).v == 15 and F.passLohn("p", 15).b == "m" and F.passLohn("p", 2).v == 1700, "Blech-Pass: Belohnungen der Stufen wie im Spiel")
ok(F.passLohn("p", 1).v == 2000 and F.passLohn("p", 1).statt == "Pass-Chrom" and F.passLohn("f", 25).statt == "Glutspur", "Blech-Pass: Teile, die es hier nicht gibt, werden zu 2.000 Coins")
ok(F.saison(1796601600) == "2026-12", "Saison = Kalendermonat", F.saison(1796601600))
ok(F.saisonTage(1797897600) == 10 and F.saisonTage(1798675200) == 1 and F.saisonTage(1798761600) == 31, "Saison: Resttage (22.12. = 10, 31.12. = 1, 1.1. = 31)", F.saisonTage(1797897600) .. "/" .. F.saisonTage(1798675200) .. "/" .. F.saisonTage(1798761600))
-- Prestige und Skins
ok(F.prestigeLohn(1).g == 50 and F.prestigeLohn(10).g == 200 and F.prestigeLohn(1).b == "m" and F.prestigeSkin(1) == 44 and F.prestigeSkin(10) == 53 and F.prestigeSkin(11) == nil, "Prestige: 50 Juwelen (Stufe 10: 200), Mega-Kiste, eigener Skin je Stufe", F.prestigeSkin(1))
ok(F.skinPreis(1) == 150 and F.skinPreis(9) == 9000 and F.skinSelten(9) == "l" and F.skinSelten(1) == "c" and #FD.SKIN_PREIS == #D.SKINS, "Skins: Preise und Seltenheit wie im Spiel", F.skinPreis(9))
ok(R.xpMax() == math.floor(R.xpMax()) and (R.level(R.xpMax())) == 100 and (R.level(R.xpMax() - 1)) == 99, "Level 100 ist mit ganzen XP erreichbar", R.xpMax())
print(""); print(if f == 0 then "Alle " .. n .. " Prüfungen bestanden" else f .. " von " .. n .. " fehlgeschlagen")
return f
