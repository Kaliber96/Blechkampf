-- Prüft die Regeln mit dem Luau-Programm (ohne Roblox):  luau tests/lauf.luau
local D, R = ...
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
ok(a.mag == 43 and math.abs(a.inacc - 0.05 * 0.4) < 1e-9 and math.abs(a.ruestung - 0.74) < 1e-9 and a.kopf == 1.1, "AK-47 mit Aufsätzen, Kampfpanzer, Helm", a.mag .. " Schuss")
ok(R.aufsatzPreis(1, "sight", 1) == 4000 and R.aufsatzPreis(5, "sight", 1) == 7200, "Aufsatz-Preise wie im Spiel", R.aufsatzPreis(5, "sight", 1))
local p = R.waffe(4)
ok(R.schaden(p, 0, false, 1.35, 1) == 10 and R.schaden(p, 1000, false, 1.35, 1) == 3.5, "Schrot: nah 10, weit 3,5")
ok(math.abs(R.schaden(b, 5, true, 1.35, 0.9) - 18 * 1.35 * 0.9) < 1e-9, "Kopftreffer und Weste")
-- Belohnung
local w = R.belohnung({ k = 10, d = 1200, hs = 2, bs = 4, t = 300, sieg = true })
ok(w.zaehlt and w.xp == math.floor((350 + 20 + 100 + 40 + 150) * 1.3 + 0.5) and w.coins == math.floor(w.xp * 0.35 + 40 + 0.5), "Belohnung für ein gewonnenes Match", w.xp .. " XP, " .. w.coins .. " Coins")
ok(R.belohnung({ k = 3, d = 300, t = 20, sieg = true }).coins == 0, "Unter 60 Sekunden: keine Coins")
ok(#D.KARTEN == 20 and #D.WAFFEN == 11 and #D.DAILY == 31, "20 Karten, 11 Waffen, 31 Daily-Wörter")
-- Klassik: Fähigkeiten (Zahlen aus Blechduell.html)
local P = R.PERKS
local aktiv = 0
for _, u in P.LISTE do if not u.aus then aktiv += 1 end end
ok(#P.LISTE == 44 and aktiv == 38, "44 Fähigkeiten übernommen, 38 davon in Roblox aktiv", aktiv)
local g = R.perkWerte({})
ok(g.dmg == b.dmg and g.rate == b.rate and g.mag == b.mag and g.reichweite == b.reichweite and g.maxHp == 100 and g.spruenge == 1 and g.faecher == 0 and g.mass == 1, "Ohne Fähigkeiten: genau der Blaster, 100 Leben")
ok(R.perkWerte({ hp = 4 }).maxHp == 200 and R.perkWerte({ hp = 9 }).maxHp == 200, "Panzerplatten: +25 je Stufe, höchstens 4 Stufen")
local gl = R.perkWerte({ glass = 1 })
ok(math.abs(gl.dmg - 18 * 1.4) < 1e-9 and gl.maxHp == 65, "Glaskanone: +40 % Schaden, 65 Leben", gl.dmg)
local sf = R.perkWerte({ shotgun = 1 })
ok(sf.mag == 6 and sf.count == 4 and math.abs(sf.faecher - 0.39 * 3) < 1e-9 and math.abs(sf.dmg - 12.6) < 1e-9 and math.abs(sf.reichweite - 720 * 0.66 / 16) < 1e-9, "Schrotflinte: 4 Kugeln im Fächer, Magazin 6, Schaden 12,6", sf.faecher)
ok(math.abs(R.perkWerte({ tank = 2 }).ruestung - 0.81) < 1e-9, "Stahlhaut zweimal: 19 % weniger Schaden")
local ko = R.perkWerte({ giant = 1 })
ok(ko.maxHp == 155 and math.abs(ko.mass - 29 / 22) < 1e-9 and math.abs(ko.spd - 0.88) < 1e-9, "Koloss: 155 Leben, größer, 12 % langsamer", ko.mass)
local sp = R.perkWerte({ jump = 1, triple = 1 })
ok(sp.spruenge == 3 and math.abs(sp.sprung - (1.15 * 1.05) ^ 2) < 1e-9, "Sprungfedern + Dreifachsprung: 3 Sprünge", sp.sprung)
local mu = R.perkWerte({ multi = 2, rate = 3, rel = 1, mag = 3 })
ok(mu.count == 3 and math.abs(mu.dmg - 18 * 0.75 * 0.75) < 1e-9 and math.abs(mu.rate - 3.2 * 1.18 ^ 3) < 1e-9 and mu.mag == 25 and math.abs(mu.reload - 1.05) < 1e-9, "Doppellauf, Schnellfeuer, Schnelllader, Großes Magazin rechnen wie im Spiel")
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
ok(R.belohnung({ k = 2, d = 200, t = 200, rs = 3 }).teile[3][2] == 105, "Klassik: 35 XP je Rundensieg")
-- Raketenkrieg
local RK = R.RAK
ok(#RK.RAKETEN == 9 and #RK.BAUWERKE == 5 and #RK.BASEN == 4 and #RK.STAENDER == 16 and #RK.SCHROTT == 44, "Raketenkrieg: 9 Raketen, 5 Bauwerke, 4 Basen, 16 Waffenständer, 44 Schrott-Stellen")
ok(RK.RAKETEN[1].p == 150 and RK.RAKETEN[1].dmg == 260 and RK.START == 300 and RK.EINKOMMEN == 5 and RK.ZEIT == 720, "Raketenkrieg: Spatz 150 Schrott / 260 Schaden, Start 300, 5 pro Sekunde, 12 Minuten")
ok(R.rkKern(3) == 7500 and R.rkKern(2) == 5000, "Raketenkrieg: Kern 2.500 Leben je Teammitglied", R.rkKern(3))
ok(R.rkEndspurt(240, 720) and not R.rkEndspurt(241, 720) and R.rkEndspurt(100, 300) and not R.rkEndspurt(101, 300), "Endspurt: letzte 4 Minuten, höchstens ein Drittel der Spielzeit")
ok(R.rkHeilPreis(60) == 60 and R.rkHeilPreis(5) == 20 and R.rkHeilPreis(0.4) == 20, "Heilen: 1 Schrott je Lebenspunkt, mindestens 20")
print(""); print(if f == 0 then "Alle " .. n .. " Prüfungen bestanden" else f .. " von " .. n .. " fehlgeschlagen")
return f
