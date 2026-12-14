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
print(""); print(if f == 0 then "Alle " .. n .. " Prüfungen bestanden" else f .. " von " .. n .. " fehlgeschlagen")
return f
