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
ok(R.aufsatzPreis(1, "sight", 1) == 400 and R.aufsatzPreis(5, "sight", 1) == 2000 and R.aufsatzPreis(9, "sight", 1) == 7000, "Aufsatz-Preise richten sich nach dem Preis der Waffe", R.aufsatzPreis(5, "sight", 1))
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
		if x[2] == 147 then gefunden = true end
	end
	ok(gefunden, "Klassik: 49 XP je Rundensieg (35 × 1,4)")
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
	ok(table.concat(v, " ") == "zmBest_3=3 zmBest_5=5 zmBest_7=7 zmBest_10=10 zmBest_15=20 zmBest_20=30 zmBest_30=50 zmBest_75=75 zmBest_100=100", "Zombie-Erfolge: 3, 5, 7, 10, 20, 30, 50, 75 und 100 Runden, die Kennungen bleiben", table.concat(v, " "))
end
ok(R.rkKern(3) == 7500 and R.rkKern(2) == 5000, "Raketenkrieg: Kern 2.500 Leben je Teammitglied", R.rkKern(3))
ok(R.rkEndspurt(240, 720) and not R.rkEndspurt(241, 720) and R.rkEndspurt(100, 300) and not R.rkEndspurt(101, 300), "Endspurt: letzte 4 Minuten, höchstens ein Drittel der Spielzeit")
ok(R.rkHeilPreis(60) == 60 and R.rkHeilPreis(5) == 20 and R.rkHeilPreis(0.4) == 20, "Heilen: 1 Schrott je Lebenspunkt, mindestens 20")
-- Fortschritt (R-0.6): Aufgaben, Belohnung, Kisten, Pass, Prestige
local FD = F.D
local gleich = true
local alteTage, alteWochen = table.move(FD.TAGES, 1, 20, 1, {}), table.move(FD.WOCHEN, 1, 18, 1, {}) -- ohne die angehängten Raketenkrieg-Aufgaben
for _, pr in FD.PROBE_TAGE do
	local ids = F.ziehen(pr[1], alteTage, "quest")
	for i = 1, 3 do if ids[i] ~= pr[2][i] then gleich = false end end
end
ok(gleich, "Tagesaufgaben: ohne Raketenkrieg dieselbe Auswahl wie im Browser-Spiel (6 Probe-Tage)", table.concat(F.tagesAufgaben(20801), ","))
gleich = true
for _, pr in FD.PROBE_WOCHEN do
	local ids = F.ziehen(pr[1], alteWochen, "woche")
	for i = 1, 3 do if ids[i] ~= pr[2][i] then gleich = false end end
end
ok(gleich, "Wochenaufgaben: ohne Raketenkrieg dieselbe Auswahl wie im Browser-Spiel (5 Probe-Wochen)", table.concat(F.wochenAufgaben(2970), ","))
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
for r = 1, 120 do if F.zmRunden(r) <= F.zmRunden(r - 1) or F.zmRunden(r) - F.zmRunden(r - 1) > 10 + r / 2 + 1 then gleich = false end end
ok(gleich and F.zmRunden(0) == 0 and F.zmRunden(8) == 98 and F.zmRunden(30) == 532, "Zombies: XP für überlebte Runden steigen langsam (Welle n rund 10 + n / 2)", F.zmRunden(8))
local function xpVon(b, name)
	for _, x in b.teile do
		if string.sub(x[1], 1, #name) == name then return x[2] end
	end
	return nil
end
local bl = F.belohnung({ modus = "dm", k = 10, d = 1200, hs = 2, bs = 4, t = 300, sieg = true, online = true })
-- 60 Zeit + 250 Abschüsse + 30 Kopf + 0 Runden + 100 Schaden + 40 Serie + 150 Sieg = 630 → ×1,5 = 945 XP; Leistung (630-60)/5 = 114 → Silber (+15 % Coins)
ok(bl.xp == 945 and bl.medaille == 2 and bl.leistung == 114 and bl.coins == 85 and bl.coins == math.floor((945 * 0.35 + 40) * 0.2 * 1.15 + 0.5) and bl.punkte == 567, "Belohnung online: 945 XP, 85 Coins, Silber, 567 Pass-Punkte", bl.xp .. " XP, " .. bl.coins .. " Coins")
local ba = F.belohnung({ modus = "dm", k = 10, d = 1200, hs = 2, bs = 4, t = 300, sieg = true, online = false })
ok(ba.xp == 630 and ba.coins == 30 and ba.coins == math.floor((630 * 0.35 + 40) * 0.2 * 0.5 * 1.15 + 0.5), "Belohnung allein mit Bots: 630 XP, halbe Coins", ba.xp .. " XP, " .. ba.coins .. " Coins")
local bk = F.belohnung({ modus = "dm", k = 3, d = 400, t = 40, sieg = true, online = true })
ok(bk.zaehlt == false and bk.coins == 0 and bk.medaille == 0 and bk.xp > 0, "Unter 60 s: XP ja, Coins, Medaille und Wertung nein")
local bg = F.belohnung({ modus = "dm", k = 14, d = 1500, hs = 3, bs = 5, t = 300, sieg = true, online = true })
local bb = F.belohnung({ modus = "dm", k = 4, d = 500, t = 300, online = true })
ok(bb.medaille == 1 and F.medaille("dm", 200) == 4 and F.medaille("zm", 200, 19) == 2 and F.medaille("zm", 0, 20) == 3 and F.medaille("rk", 109) == 1 and F.medaille("rk", 110) == 2 and F.medaille("rk", 260) == 4 and bg.medaille == 3 and bg.coins == math.floor((bg.xp * 0.35 + 40) * 0.2 * 1.3 + 0.5), "Medaillen: Bronze bis Platin nach Leistung je Minute; Gold gibt 30 % mehr Coins", bg.leistung)
local bz = F.belohnung({ modus = "zm", k = 50, d = 30000, hs = 10, t = 600, r = 8, online = true })
-- Seit dem 26.12. kommen doppelt so viele Zombies mit halbem Leben: je Abschuss halb so viel XP, je Minute gleich viel. Darum gilt: 100 halbe bringen, was vorher 50 ganze brachten (100 + 10 + 98 + 50)
local bz2 = F.belohnung({ modus = "zm", k = 100, d = 30000, hs = 20, t = 600, r = 8, online = true })
ok(xpVon(bz, "Abschüsse") == 50 and xpVon(bz, "Kopfschüsse") == 5 and xpVon(bz, "Überlebte") == 98 and xpVon(bz, "Schaden") == 25 and xpVon(bz2, "Abschüsse") == 100 and xpVon(bz2, "Kopfschüsse") == 10 and xpVon(bz2, "Schaden") == 50, "Zombies: 1 XP je Abschuss, 1 je zwei Kopfschüsse, Runden steigend, Schaden gedeckelt; doppelt so viele bringen so viel wie früher", bz.xp .. " / " .. bz2.xp)
local br = F.belohnung({ modus = "rk", k = 0, d = 0, t = 400, sieg = true, online = true, rk = { rl = 30, rs = 2, cd = 9000, bk = 1, tw = 20 } })
ok(br.zaehlt and xpVon(br, "Raketen gestartet") == 288 and xpVon(br, "Raketen abgefangen") == 36 and xpVon(br, "Basis-Schaden") == 900 and xpVon(br, "Bauwerke") == 36 and xpVon(br, "Funkturm") == 36, "Raketenkrieg: Ziele bringen XP, alles gedeckelt (Raketen 20, Basis-Schaden 6.000)", br.xp)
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
	ok(hutZahl == 27 and h0 == 0 and a0 == skinsZahl + hutZahl and h1 == 1 and a1 == a0 and je1[MD.HUT_SELTEN[7]] == 1 and hAlle == aAlle and aAlle == a0 + (jeAlle.m or 0) and summe == aAlle and voll,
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
	for _, art in F.KISTEN_ARTEN do
		for _, x in { { nie, nie }, { ohneC, ohneCHut }, { alles, alles } } do
			local c = Z.chancen(art, x[1], x[2])
			local s = 0
			for _, ra in Z.FOLGE do s += c.teil[ra] end
			if math.abs(s - (if x[1] == alles then 0 else 100)) > 1e-9 then alleSumme = false end
			if art ~= "t" and art ~= "d" and not gleich(c.teil, wuerfel(art, x[1], x[2])) then alleGleich = false end
		end
		local c = Z.chancen(art)
		if not gleich(c.teil, FD.KISTEN_TEIL[art]) then alleTabelle = false end
		table.insert(was, art .. ": " .. lesbar(c.teil))
	end
	ok(alleSumme, "Kisten-Chancen: je Kiste genau 100 % (oder 0 %, wenn man alles hat)")
	ok(alleGleich, "Kisten-Chancen: Anzeige = Würfel des Servers (Blech-, Große, Mega-Kiste; neu, ohne freie gewöhnliche Teile, alles gesammelt)", lesbar(wuerfel("b", ohneC, ohneCHut)))
	ok(alleTabelle, "Kisten-Chancen: Anzeige = Tabelle KISTEN_TEIL für alle fünf Kisten", table.concat(was, " | "))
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
	-- Anzeige der Chancen ehrlich: „Mindestens ein Teil“ gibt es nur, wenn auch eine der fünf Seltenheiten möglich ist (die mythische Aura hat ihre eigene Zeile)
	do
		local function ja(): boolean return true end
		local fehlt = {}
		for _, x in F.MYTHISCH do fehlt[x.t .. x.i] = true end
		local function ohneAura(t: string, i: number): boolean return not fehlt[t .. i] end -- hat alles außer den mythischen Auren
		local falsch = {}
		for _, art in F.KISTEN_ARTEN do for nr, c in { Z.chancen(art), Z.chancen(art, ja, ja, ohneAura) } do
			local summe = 0
			for _, v in c.teil do summe += v end
			if (summe == 0) ~= (c.mindestens == 0) and not c.sicher then table.insert(falsch, string.format("%s%d: Summe %.0f, mindestens %.0f", art, nr, summe, c.mindestens)) end
			if nr == 2 and (summe > 0 or c.sicher) then table.insert(falsch, art .. ": hat alles und soll noch etwas bekommen") end
		end end
		local d = Z.chancen("d", ja, ja, ohneAura)
		ok(#falsch == 0 and d.mythisch == true and d.mindestens == 0, "Chancen: Wer nur noch mythische Auren braucht, liest nirgends „Mindestens ein Teil“ mit mehr als 0 %", table.concat(falsch, "; "))
	end
	-- Sofort-Punkte = Abrechnung
	local d, z = Z.sofort("dm"), Z.sofort("zm", 4)
	ok(d.k == 25 and d.hs == 15 and d.r == 35 and z.k == 1 and z.hs == 0 and z.r == F.zmRunden(5) - F.zmRunden(4), "Sofort-Punkte wie in der Abrechnung", d.k .. " / " .. d.hs .. " / " .. d.r .. ", Zombies " .. z.k .. " / " .. z.hs .. " / " .. z.r)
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
-- Der mythische Skin am Ende des Pass+ (fehlt er ganz, sind die Proben rot statt abzubrechen)
do
	local nr = (F :: any).PASS_SKIN or -1
	local function nie(_: number): boolean return false end
	local function alles(_: number): boolean return true end
	local function ausser(i: number): boolean return i < nr end -- hat alles, nur ihn und die anderen aus dem Pass+ nicht
	local s = D.SKINS[nr + 1]
	local mythen = 0
	for i0, x in D.SKINS do if F.skinSelten(i0 - 1) == "m" then mythen += if x.ps then 1 else 99 end end
	local l = F.passLohn("p", 50, nil, (F :: any).PASS_ERSTER) -- (die Skins der Monate danach: tests/passmonat.test.luau)
	ok(s ~= nil and nr == 54 and #D.SKINS >= 55 and #FD.SKIN_PREIS == #D.SKINS and #FD.SKIN_SELTEN == #D.SKINS and D.SKINS[54].n == "Ewige Legende" and mythen == #D.SKINS - 54 and F.skinSelten(nr) == "m" and not s.bp and l.k == "i" and l.t == "s" and l.i == nr and F.teilSelten(l) == "m",
		"Pass+ Stufe 50: der mythische Skin, hinten angehängt (alte Nummern bleiben)", if s then s.n else "fehlt")
	ok(nr > 0 and F.lohnText(l) == "Skin „" .. (if s then s.n else "?") .. "“" and F.passLohn("f", 50).b == "m", "Pass+ Stufe 50: beim Namen genannt, die freie Reihe bleibt")
	-- Er kommt nur aus dem Pass+: Kisten, Glücksleiste, Pech-Schutz, Tagesshop und Level-Geschenk ziehen ihn nie – auch nicht, wenn sonst nichts mehr fehlt
	local daneben: { string } = {}
	local function pruef(woher: string, x: any) if x and x.k ~= "c" and x.t ~= "h" and (x.i or x) >= nr and (x.i or x) < 1000 then table.insert(daneben, woher) end end
	for _ = 1, 800 do
		for _, hat in { nie, ausser } do
			for _, art in F.KISTEN_ARTEN do
				for _, x in F.kiste(art, hat, nil, alles) do if x.k == "i" then pruef("Kiste " .. art, x) end end
				local t = F.sicherTeil(art, hat, alles)
				if t then pruef("sicheres Teil", t) end
			end
			local g = F.glueckGewinn(hat, alles)
			if g then pruef("Glücksleiste", g) end
			local n = F.geschenk(hat, math.random())
			if n == nr then table.insert(daneben, "Level-Geschenk") end
		end
	end
	for t = 20000, 20800 do for _, x in F.tagesShop(t) do if x.t == "s" and x.i == nr then table.insert(daneben, "Tagesshop") end end end
	ok(nr > 0 and #daneben == 0 and F.geschenk(ausser, 0.5) == nil and F.prestigeSkin(11) == nil, "Der mythische Skin steckt in keiner Kiste, keinem Shop und keinem Geschenk", table.concat(daneben, ", "))
	-- Sammlung: Wer ihn hat, hat ihn (und er zählt auch bei „gibt es“); wer ihn nicht hat, dem fehlt nichts zu 100 %
	local h1, a1, _, je1 = F.sammlung(ausser, alles)
	local h2, a2, jeH2, je2 = F.sammlung(alles, alles)
	ok(nr > 0 and h1 == a1 and je1.m == nil and h2 == a2 and a2 == a1 + #D.SKINS - 54 and je2.m == #D.SKINS - 54 and jeH2.m == je2.m, "Sammlung: Der mythische Skin zählt, sobald man ihn hat; ohne ihn sind 100 % trotzdem möglich", h1 .. "/" .. a1 .. " und " .. h2 .. "/" .. a2)
	-- Ersatz und Tauschgewinn: Juwelen der Reihe samt Ersatz bleiben unter dem Juwelen-Preis; alles zu kaufen bringt weniger zurück, als es kostet
	local ersatz = if nr > 0 then (F :: any).passGewinn(l, alles) else {}
	local juwelen, wert = 0, 0
	for _, spur in { "f", "p" } do
		for n = 1, 50 do
			local r = F.passLohn(spur, n)
			if nr > 0 then r = (F :: any).passGewinn(r, alles) end
			if r.k == "gem" then
				wert += r.v * F.JUWEL_WERT
				if spur == "p" then juwelen += r.v end
			elseif r.k == "c" then wert += r.v
			elseif r.k == "box" then wert += F.KISTEN_PREIS[r.b] end
		end
	end
	local kosten = math.min(FD.PASS.preis, FD.PASS.juwelen * F.JUWEL_WERT) + 50 * FD.PASS.stufePreis
	ok(nr > 0 and (F :: any).passGewinn(l, nie) == l and ersatz.k == "gem" and ersatz.v == 100 and juwelen < FD.PASS.juwelen and wert < kosten, "Pass+ Stufe 50: Wer den Skin schon hat, bekommt 100 Juwelen; der Pass+ bezahlt sich nie von selbst",
		juwelen .. " von " .. FD.PASS.juwelen .. " Juwelen, Wert " .. wert .. " von " .. kosten .. " Coins")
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
ok(F.passLohn("f", 1).v == 120 and F.passLohn("f", 5).b == "b" and F.passLohn("f", 10).b == "g" and F.passLohn("f", 50).b == "m" and F.passLohn("f", 7).k == "gem" and F.passLohn("p", 6).v == 15 and F.passLohn("p", 15).b == "m" and F.passLohn("p", 2).v == 600 and F.passLohn("p", 2, true).v == 1700, "Blech-Pass: Belohnungen der Stufen wie im Spiel")
ok(F.passLohn("p", 1).v == 700 and F.passLohn("p", 1).statt == "Pass-Chrom" and F.passLohn("f", 25, nil, "2027-01").statt == "Glutspur" and F.passLohn("f", 25, nil, "2027-01").v == 2000, "Blech-Pass: Teile, die es hier nicht gibt, werden zu 2.000 Coins (Pass+: 700)")
ok(F.saison(1796601600) == "2026-12", "Saison = Kalendermonat", F.saison(1796601600))
ok(F.saisonTage(1797897600) == 10 and F.saisonTage(1798675200) == 1 and F.saisonTage(1798761600) == 31, "Saison: Resttage (22.12. = 10, 31.12. = 1, 1.1. = 31)", F.saisonTage(1797897600) .. "/" .. F.saisonTage(1798675200) .. "/" .. F.saisonTage(1798761600))
-- Prestige und Skins
ok(F.prestigeLohn(1).g == 50 and F.prestigeLohn(10).g == 200 and F.prestigeLohn(1).b == "m" and F.prestigeSkin(1) == 44 and F.prestigeSkin(10) == 53 and F.prestigeSkin(11) == nil, "Prestige: 50 Juwelen (Stufe 10: 200), Mega-Kiste, eigener Skin je Stufe", F.prestigeSkin(1))
ok(F.skinPreis(1) == 150 and F.skinPreis(9) == 9000 and F.skinSelten(9) == "l" and F.skinSelten(1) == "c" and #FD.SKIN_PREIS == #D.SKINS, "Skins: Preise und Seltenheit wie im Spiel", F.skinPreis(9))
ok(R.xpMax() == math.floor(R.xpMax()) and (R.level(R.xpMax())) == 100 and (R.level(R.xpMax() - 1)) == 99, "Level 100 ist mit ganzen XP erreichbar", R.xpMax())
-- ---------- Wirtschaft (24.12.): je Punkt eine Probe. Fehlt eine Regel ganz, ist die Probe rot statt abzubrechen ----------
local function probe(name: string, f0: () -> (any, any))
	local lief, gut, info = pcall(f0)
	ok(lief and gut == true, name, if lief then info else "Abbruch: " .. tostring(gut))
end
local function dieWaffe(id: string): (any, number)
	for i, w in D.WAFFEN do if w.id == id then return w, i end end
	return nil, 0
end
probe("Pass+: Coins und Juwelen sind gleich viel wert, die Reihe gibt gut ein Drittel der Coins; wer ihn alt gekauft hat, behält die alten Belohnungen", function()
	local s, a = 0, 0
	for i = 1, 50 do
		local r, r0 = F.passLohn("p", i), F.passLohn("p", i, true)
		if r.k == "c" then s += r.v end
		if r0.k == "c" then a += r0.v end
	end
	local P0 = FD.PASS
	return math.abs(P0.preis / (P0.juwelen * F.JUWEL_WERT) - 1) < 0.01 and s == 43680 and a == 124700 and F.passAlt({ own = true }) and not F.passAlt({ own = true, v = F.PASS_FASSUNG }) and not F.passAlt({ own = false }),
		"Preis " .. P0.preis .. ", Reihe " .. s .. " Coins, alt " .. a
end)
probe("Tauschkreis: Kiste kaufen, öffnen und die Juwelen zu Coins machen bringt mit voller Sammlung nie Gewinn (je 20.000 Kisten)", function()
	local function alles(): boolean return true end
	local gut, t = true, {}
	local E = F.GLUECK_ERSATZ or { k = "gem", v = 40 } -- so viel zahlte die volle Leiste vorher
	for _, art in { "b", "g", "m" } do
		local w = 0
		for _ = 1, 20000 do
			for _, r in F.kiste(art, alles, nil, alles, alles) do
				if r.k == "c" then w += r.v elseif r.k == "gem" then w += r.v * F.JUWEL_WERT end
			end
		end
		w = w / 20000 + F.GLUECK.punkte[art] / F.GLUECK.voll * E.v * (if E.k == "gem" then F.JUWEL_WERT else 1)
		local preis = (F.kistenPreis(art, 5) :: number) / 5
		if w >= preis then gut = false end
		table.insert(t, string.format("%s %.0f für %.0f", art, w, preis))
	end
	-- Titan-Kiste und Drachentruhe: gerechnet in Juwelen (Juwelen lassen sich zu Coins machen, Coins nicht zu Juwelen)
	for art, T in { t = FD.TITAN, d = F.DRACHE } :: any do
		local c, g = 0, 0
		for _ = 1, 5000 do
			for _, r in F.kiste(art, alles, nil, alles, alles, alles) do
				if r.k == "c" then c += r.v elseif r.k == "gem" then g += r.v end
			end
		end
		c = c / 5000 + F.GLUECK.punkte[art] / F.GLUECK.voll * E.v
		g /= 5000
		if g >= T.gem * 0.9 or c + g * F.JUWEL_WERT >= T.coin * 0.9 then gut = false end
		table.insert(t, string.format("%s %.0f Juwelen und %.0f Coins für %d oder %d", art, g, c, T.gem, T.coin))
	end
	return gut, table.concat(t, ", ")
end)
probe("Angebote: Mega-Deal 12.000, Juwelen-Truhe 15.200, keines teurer als sein Inhalt einzeln", function()
	local c = {}
	local zuTeuer = 0
	for _, o in FD.ANGEBOTE do
		c[o.id] = o.cost[2]
		if o.cost[2] * (if o.cost[1] == "gem" then F.JUWEL_WERT else 1) > F.angebotWert(o) then zuTeuer += 1 end
	end
	return c.md == 12000 and c.jb == 15200 and c.ms == 60 and zuTeuer == 0, "Mega-Deal " .. c.md .. ", Truhe " .. c.jb .. ", zu teuer: " .. zuTeuer
end)
probe("Aufsätze: Keiner kostet mehr als zwei Drittel seiner Waffe, und für teurere Waffen wird keiner billiger", function()
	local schlimm, wo, faellt = 0, "", 0
	for wi, w in D.WAFFEN do
		if w.p > 0 and not w.gg then
			for platz, l in D.AUFSATZ do
				for st = 1, #l - 1 do
					local an = R.aufsatzPreis(wi, platz, st) / w.p
					if an > schlimm then schlimm, wo = an, w.n .. ": " .. l[st + 1].n end
					for wj, v in D.WAFFEN do
						if v.p > w.p and not v.gg and R.aufsatzPreis(wj, platz, st) < R.aufsatzPreis(wi, platz, st) then faellt += 1 end
					end
				end
			end
		end
	end
	return schlimm <= 2 / 3 and faellt == 0, string.format("teuerster %.0f %% (%s), fallend %d", schlimm * 100, wo, faellt)
end)
probe("Zielfernrohr vergrößert auf jeder Waffe (45 Grad), Schalldämpfer streut 40 % weniger; Schaden und Feuerrate der Aufsätze wie im Browser-Spiel (0,92)", function()
	local sf, sd = 0, 0
	for i, a in D.AUFSATZ.sight do if a.n == "Zielfernrohr" then sf = i - 1 end end
	for i, a in D.AUFSATZ.barrel do if a.n == "Schalldämpfer" then sd = i - 1 end end
	local _, ak = dieWaffe("ak47")
	local ohne, mitF, mitS = R.waffe(ak), R.waffe(ak, { sf, 0, 0, 0 }), R.waffe(ak, { 0, sd, 0, 0 })
	local tF, tS = D.AUFSATZ.sight[sf + 1].d, D.AUFSATZ.barrel[sd + 1].d
	return ohne.zoom == nil and mitF.zoom == 45 and mitF.dmg == ohne.dmg and math.abs(mitF.rate / ohne.rate - 0.92) < 1e-9 and math.abs(mitS.inacc / ohne.inacc - 0.6) < 1e-9 and math.abs(mitS.dmg / ohne.dmg - 0.92) < 1e-9 and mitS.rate == ohne.rate and mitS.sil == true
		and string.find(tF, "Vergrößert beim Zielen", 1, true) ~= nil and string.find(tS, "−40 % Streuung", 1, true) ~= nil,
		"Zoom " .. tostring(mitF.zoom) .. ", Streuung mit Dämpfer × " .. string.format("%.2f", mitS.inacc / ohne.inacc)
end)
probe("Glock: 18 Schuss, 0,9 s nachladen, 12 % schneller – 2.500 Coins, Schaden und Feuerrate wie im Browser-Spiel", function()
	local w, i = dieWaffe("glock")
	local s, b = R.waffe(i), R.waffe(1)
	return s.mag == 18 and math.abs(s.reload - 0.9) < 1e-9 and math.abs(s.spd - 1.12) < 1e-9 and w.p == 2500 and w.d.dmg == 13 and w.d.rate == 4.5 and s.mag > b.mag and s.reload < b.reload, "Magazin " .. s.mag .. ", " .. s.reload .. " s, Tempo " .. s.spd .. ", Schaden " .. w.d.dmg .. ", Rate " .. w.d.rate
end)
probe("Waffen nach der AK-47: M4A1, Desert Eagle, Scharfschützengewehr und LMG haben neue Preise, Magazine und Nachladezeiten; Schaden und Feuerrate bleiben", function()
	local SOLL = { m4 = { 24000, 30, 1.7 }, deagle = { 28000, 9, 1.5 }, sniper = { 35000 }, lmg = { 70000, 60, 3.8 } }
	local KRAFT = { m4 = { 14, 7 }, deagle = { 38, 1.9 }, sniper = { 80, 0.7 }, lmg = { 12, 9.5 } } -- aus Daten.luau, unverändert
	local gut, t = true, {}
	for id, x in SOLL do
		local w = dieWaffe(id)
		if w.p ~= x[1] or (x[2] and w.d.mag ~= x[2]) or (x[3] and w.d.reload ~= x[3]) or w.d.dmg ~= KRAFT[id][1] or w.d.rate ~= KRAFT[id][2] then gut = false end
		table.insert(t, id .. " " .. w.p .. "/" .. w.d.mag .. "/" .. w.d.reload .. "/" .. w.d.dmg .. "/" .. w.d.rate)
	end
	return gut and dieWaffe("lmg").d.spd == 0.92, table.concat(t, ", ")
end)
probe("Preise: Gefechtshelm 5.000, Pump-Schrotflinte 6.000, Titan-Kiste in Coins so viel wert wie in Juwelen", function()
	local h, p = D.HELM[2].p, dieWaffe("pump").p
	return h == 5000 and p == 6000 and FD.TITAN.coin == FD.TITAN.gem * F.JUWEL_WERT, h .. " / " .. p .. " / " .. FD.TITAN.coin
end)
probe("Kisten: 30 Auren und 21 Schussfarben stecken mit drin (121 statt 70 Teile), nie eine mythische, nie etwas doppelt", function()
	local da: { [string]: boolean } = {}
	local function hat(t: string): (number) -> boolean return function(i: number): boolean return da[t .. i] == true end end
	local function hatZ(t: string, i: number): boolean return da[t .. i] == true end
	local doppelt, mythisch, n0, kisten = 0, 0, { s = 0, h = 0, a = 0, f = 0 }, 0
	local h0, a0 = F.sammlung(hat("s"), hat("h"), hatZ)
	while (F.sammlung(hat("s"), hat("h"), hatZ)) < a0 and kisten < 5000 do
		kisten += 1
		for _, x in F.kiste(({ "b", "g", "m", "t" })[kisten % 4 + 1], hat("s"), nil, hat("h"), hatZ) do
			if x.k == "i" then
				if da[x.t .. x.i] then doppelt += 1 end
				da[x.t .. x.i] = true
				n0[x.t] += 1
				if F.teilSelten(x) == "m" then mythisch += 1 end
			end
		end
	end
	return h0 == 0 and a0 == 121 and doppelt == 0 and mythisch == 0 and n0.s == 43 and n0.h == 27 and n0.a == 30 and n0.f == 21, string.format("%d Teile: %d Skins, %d Hüte, %d Auren, %d Schussfarben; doppelt %d, mythisch %d", a0, n0.s, n0.h, n0.a, n0.f, doppelt, mythisch)
end)
probe("Kisten: Titan-Kiste, Glücksleiste, Pech-Schutz, Anzeige der Chancen und Text kennen Auren und Schussfarben", function()
	local function alles(): boolean return true end
	local function nurEine(t: string, i: number): boolean return not (t == "a" and i == 1) end
	local function nichts(): boolean return false end
	local g, f0 = 0, 0
	for _ = 1, 300 do
		local x = F.glueckGewinn(alles, alles, nil, nichts)
		if x and (F.teilSelten(x) == "e" or F.teilSelten(x) == "l") then g += 1 end
		local inhalt = F.kiste("t", alles, nil, alles, nichts)
		for _, r in inhalt do
			if r.k == "i" and F.teilSelten(r) == "l" then f0 += 1 break end
		end
	end
	local x = F.sicherTeil("b", alles, alles, nil, nurEine)
	local c = Z.chancen("b", alles, alles, nurEine)
	local text = F.lohnText({ k = "i", t = "a", i = 1 })
	local zurueck, schuss = Z.teilAusText(text), Z.teilAusText(F.lohnText({ k = "i", t = "f", i = 3 }))
	return g == 300 and f0 == 300 and x ~= nil and x.t == "a" and x.i == 1 and math.abs(c.teil[F.teilSelten(x)] - 100) < 1e-9 and Z.chancen("b", alles, alles, alles).mindestens == 0 and string.sub(text, 1, 8) == "Aura „" and zurueck.t == "a" and zurueck.i == 1 and schuss.t == "f" and schuss.i == 3,
		text .. ", " .. F.lohnText({ k = "i", t = "f", i = 3 })
end)
probe("Faktor je Spielart: Abschuss Blitz 20, Gun Game 30, Klassik 35, Raketenkrieg 30, Zombies 1 und je Mitspieler mehr; Vorschau und Abrechnung gleich", function()
	local t = {}
	for _, m in { "dm", "tdm", "bz", "gg", "kl", "rk", "zm" } do table.insert(t, Z.sofort(m).k) end
	local z8 = F.belohnung({ modus = "zm", k = 100, d = 0, t = 600, r = 5, online = true, menschen = 8 })
	local z1 = F.belohnung({ modus = "zm", k = 100, d = 0, t = 600, r = 5, online = true, menschen = 1 })
	return table.concat(t, " ") == "25 25 20 30 35 30 1" and Z.sofort("zm", 0, 8).k == 2 and math.abs(z8.xp / z1.xp - 1.7) < 0.01 and Z.einsatzXp(1, "bz") == 10 and Z.einsatzXp(1) == 12,
		table.concat(t, " ") .. ", Zombies zu acht " .. Z.sofort("zm", 0, 8).k .. ", XP zu acht " .. z8.xp .. " statt " .. z1.xp
end)
probe("Kiste am Matchende: Die Chance wächst ab 3 Minuten mit der Spielzeit, höchstens auf das Dreifache, und sinkt nie", function()
	local function chance(online: boolean, sieg: boolean, sek: number?): number
		local c = 0
		for i = 0, 999 do if F.matchKiste(online, sieg, 7, (i + 0.5) / 1000, sek) then c += 1 end end
		return c / 10
	end
	local a, b, c, d, e = chance(true, false, 60), chance(true, false, 360), chance(false, true, 360), chance(false, false, 3600), chance(false, false, nil)
	return a == 35 and b == 70 and c == 80 and d == 30 and e == 10 and chance(true, true, 5) == 100, string.format("1 min %g %%, 6 min %g %%, allein gewonnen %g %%, 1 h allein %g %%", a, b, c, d)
end)
probe("Aufgaben: Zombies verlangen 10 Wellen, der Raketenkrieg hat eine Tages- und zwei Wochenaufgaben ganz hinten, und sie werden auch gezogen", function()
	local T, W = FD.TAGES, FD.WOCHEN
	local zm, alt = 0, 0
	for _, l in { T, W } do
		for _, q in l do
			if string.find(q.n, "10 Zombie-Runden", 1, true) and q.k == "zm8" then zm += 1 end
			if string.find(q.n, " 8 Zombie-Runden", 1, true) then alt += 1 end
		end
	end
	local gezogen = 0
	for tag = 20800, 20900 do if table.find(F.tagesAufgaben(tag), #T - 1) then gezogen += 1 end end
	for w = 2970, 3020 do if table.find(F.wochenAufgaben(w), #W - 1) or table.find(F.wochenAufgaben(w), #W - 2) then gezogen += 1 end end
	return zm == 2 and alt == 0 and F.ZM_AUFGABE == 10 and #T == 21 and #W == 20 and T[21].k == "m_rak" and W[19].k == "m_rak" and W[20].k == "w_rak" and F.aufgabePasst("m_rak", "rk") and gezogen > 10, zm .. " mit 10 Wellen, " .. #T .. " Tages- und " .. #W .. " Wochenaufgaben, gezogen " .. gezogen
end)
probe("Coins eines Matches wachsen mit dem Level: 22 werden auf Level 50 zu 33 und auf Level 100 zu 44", function()
	return F.matchCoins(22, 1) == 22 and F.matchCoins(22, 50) == 33 and F.matchCoins(22, 100) == 44 and F.matchCoins(0, 100) == 0, F.matchCoins(22, 1) .. " / " .. F.matchCoins(22, 50) .. " / " .. F.matchCoins(22, 100)
end)
probe("Mit echten Mitspielern gibt es die Hälfte mehr XP", function()
	local e = { modus = "dm", k = 10, d = 1200, t = 300 }
	local on = table.clone(e) :: any
	on.online = true
	local a, b = F.belohnung(e).xp, F.belohnung(on).xp
	return math.abs(b / a - 1.5) < 0.002, a .. " → " .. b
end)
probe("Platz 2 und 3 bringen 75 und 40 XP – nur mit echten Mitspielern, nur in gewerteten Matches, nicht für Platz 4 und nicht zum Sieg dazu", function()
	local function xp(platz: number?, online: boolean, sek: number, sieg: boolean?): number
		local s = 0
		for _, t in F.belohnung({ modus = "dm", k = 5, d = 500, t = sek, online = online, platz = platz, sieg = sieg }).teile do
			if string.sub(t[1], 1, 6) == "Platz " then s += t[2] end
		end
		return s
	end
	return xp(2, true, 300) == 75 and xp(3, true, 300) == 40 and xp(4, true, 300) == 0 and xp(1, true, 300) == 0 and xp(2, false, 300) == 0 and xp(2, true, 30) == 0 and xp(2, true, 300, true) == 0 and xp(nil, true, 300) == 0, xp(2, true, 300) .. " / " .. xp(3, true, 300)
end)
-- Abstimmung mit sieben festen Portalen
local GROSS: { boolean } = {} -- 20 Karten, davon 5 große (so viele hat das Spiel mindestens; die echte Liste prüft tests/wahl.test.luau)
for i = 1, 20 do GROSS[i] = i > 15 end
probe("Portale: In 3.000 Pausen hat jede Spielart ihre Karte – erlaubt, nie doppelt, nie die eben gespielte; an keinem Portal kommt eine Karte vor der 4. Pause wieder", function()
	local gezeigt: { [string]: { [number]: number } } = {}
	local zuletzt: { [string]: number } = {}
	local gespielt: number? = nil
	local gut, eng, engWo = #R.PORTALE == 7, math.huge, ""
	for nr = 1, 3000 do
		local k = R.portalKarten(GROSS, gezeigt, gespielt, nr)
		local da: { [number]: boolean } = {}
		for _, m in R.PORTALE do
			local i = k[m]
			if m == "rk" or m == "zm" then -- haben ihre eigene Karte
				gut = gut and i == 0
				continue
			end
			gut = gut and GROSS[i] ~= nil and not da[i] and i ~= gespielt and (m ~= "bz" or GROSS[i]) and not (GROSS[i] and m == "kl")
			da[i] = true
			local her = nr - (zuletzt[m .. i] or -99)
			if her < eng then eng, engWo = her, m end
			zuletzt[m .. i] = nr
		end
		local m = R.PORTALE[math.random(1, 7)]
		gespielt = if m == "rk" or m == "zm" then nil else k[m]
	end
	return gut and eng >= 4, "frühestens nach " .. eng .. " Pausen wieder (" .. engWo .. ")"
end)
probe("Abstimmung: Die meisten Stimmen gewinnen; bei Gleichstand der Zufall, nur unter den besten und gleich oft", function()
	local klar = true
	for i = 1, 7 do
		local z = { 1, 1, 1, 1, 1, 1, 1 }
		z[i] = 2
		for _ = 1, 50 do klar = klar and R.wahlSieger(z, { dm = 9 }) == i end
	end
	local n = { 0, 0, 0, 0, 0, 0, 0 }
	for _ = 1, 3000 do n[R.wahlSieger({ 1, 0, 3, 0, 3, 0, 3 }, {})] += 1 end
	return klar and n[1] + n[2] + n[4] + n[6] == 0 and n[3] > 850 and n[5] > 850 and n[7] > 850, table.concat(n, " / ")
end)
probe("Abstimmung: Stimmt niemand, kommt dran, was am längsten nicht gespielt wurde – so ist in sieben Matches jede Spielart einmal dran", function()
	local gespielt: { [string]: number } = {}
	local gut, erste = true, {}
	for lauf = 1, 200 do
		table.clear(gespielt)
		for nr = 1, 21 do
			local m = R.PORTALE[R.wahlSieger({ 0, 0, 0, 0, 0, 0, 0 }, gespielt)]
			if nr == 1 then erste[m] = true end
			for _, x in R.PORTALE do gut = gut and (gespielt[m] or 0) <= (gespielt[x] or 0) end
			gespielt[m] = nr
		end
	end
	local n = 0
	for _ in erste do n += 1 end
	return gut and n == 7, "beim ersten Mal " .. n .. " verschiedene"
end)
print(""); print(if f == 0 then "Alle " .. n .. " Prüfungen bestanden" else f .. " von " .. n .. " fehlgeschlagen")
return f
