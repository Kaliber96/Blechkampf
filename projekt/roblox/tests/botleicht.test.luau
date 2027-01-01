-- Bot-Stärke (siehe botleicht.sh)
local Karten, Kampf, G = holen("server/Karten"), holen("server/Kampf"), holen("server/Rundenregeln")
local Spielstand = holen("server/Spielstand")
M.karte = function() return Karten.ordner end
Kampf.start()
local V3 = M.Vector3
local gut, schlecht = 0, 0
local function pruefe(name: string, ok: boolean, info: string?)
	if ok then gut += 1 else schlecht += 1 end
	print((if ok then "  ✓ " else "  ✗ ") .. name .. (if info then "  (" .. info .. ")" else ""))
end
local LEVEL = 20
Spielstand.level = function() return LEVEL end
-- Schaden je Minute. Der Gegner läuft quer mit 16 Studs je Sekunde, alle 1,2 s andersherum. Jeder Kampf dauert 6 s und beginnt damit, dass der Bot ihn gerade erst sieht
Karten.bauen(1, { w = 200, h = 120, th = "hall", n = "Werkbank", parts = {} })
local ID = 7000
local function messen(modus: string, level: number, kn: number?, staerke: number?, mensch: boolean): number
	LEVEL = level
	local summe, zeit = 0, 0
	for _, wi in { 2, 3, 5 } do
		for lauf = 1, 6 do
			Kampf.modus, Kampf.laeuft = modus, true
			G.satz.botStaerke = staerke or 0
			ID += 1
			local z: any
			if mensch then
				local sp = M.spieler("Z" .. ID, ID)
				z = Kampf.neu({ name = "Z", spieler = sp })
				if kn then Kampf.koennenSetzen(sp, kn) end
			else
				z = Kampf.neu({ name = "Z", bot = false })
			end
			local b = Kampf.neu({ name = "B", bot = true, stufe = "normal", botWaffe = wi })
			b.neigung = 0
			z.ups, b.ups = {}, {}
			if modus == "tdm" then z.team, b.team = 0, 1 end
			Kampf.aufstellen(z, V3.new(14, 3.2, 0))
			Kampf.aufstellen(b, V3.new(-14, 3.2, 0))
			z.schutzBis, b.schutzBis = 0, 0
			b.ki.ziel = z
			local seite, um = (if lauf % 2 == 0 then 1 else -1), M.jetzt() + 0.6
			for _ = 1, 50 do
				if M.jetzt() >= um then seite, um = -seite, M.jetzt() + 1.2 end
				local w = z.wurzel
				w.AssemblyLinearVelocity = V3.new(0, 0, 16 * seite)
				w.CFrame = M.CFrame.new(V3.new(14, 3.2, math.clamp(w.Position.Z + 16 * seite * 0.12, -14, 14)))
				M.lauf(0.12)
				if z.hp < 100 then
					summe += 100 - z.hp
					z.hp = 100
					z.hum.Health = 100
				end
			end
			zeit += 6
			Kampf.alleWeg()
			for i = #Kampf.liste, 1, -1 do Kampf.entfernen(Kampf.liste[i]) end
		end
	end
	return summe / zeit * 60
end
-- { Name, Spielart, Level, Können, Stärke im Menü, Mensch?, Schaden je Minute in R-4.12 }
local ALT = { ANFAENGER = 201, MITTEL = 503, GUT = 1482, TEAM = 890, LEICHT = 226, MENUE2 = 853, SCHWER = 2398 }
local neu: { [string]: number } = {}
for _, f in { { "ANFAENGER", "dm", 1, 0.1, nil, true }, { "MITTEL", "dm", 20, 0.8, nil, true }, { "GUT", "dm", 40, 1.6, nil, true }, { "TEAM", "tdm", 20, nil, nil, false },
	{ "LEICHT", "dm", 20, 0.8, 1, true }, { "MENUE2", "dm", 20, 0.8, 2, true }, { "SCHWER", "dm", 20, 0.8, 3, true } } :: { any } do
	neu[f[1]] = messen(f[2], f[3], f[4], f[5], f[6])
	print(string.format("  %-10s %6.0f Schaden je Minute (R-4.12: %d)", f[1], neu[f[1]], ALT[f[1]]))
end
for _, n in { "ANFAENGER", "MITTEL", "GUT", "LEICHT", "MENUE2" } do
	pruefe("Bots treffen Menschen weniger als in R-4.12: " .. n, neu[n] <= ALT[n] * 0.75 and neu[n] > 0, string.format("%.0f statt %d", neu[n], ALT[n]))
end
pruefe("Im Team kämpfen Bots gegen Bots so stark wie bisher (sonst gewänne das Team mit den Menschen von allein)", neu.TEAM > ALT.TEAM * 0.7 and neu.TEAM < ALT.TEAM * 1.3, string.format("%.0f statt %d", neu.TEAM, ALT.TEAM))
pruefe("Runden-Menü: Leicht, Mittel und Schwer sind deutlich verschieden", neu.LEICHT * 1.4 < neu.MENUE2 and neu.MENUE2 * 1.4 < neu.SCHWER, string.format("%.0f / %.0f / %.0f", neu.LEICHT, neu.MENUE2, neu.SCHWER))
print((if schlecht == 0 then "✓" else "✗") .. " botleicht: " .. (if schlecht == 0 then gut .. " Prüfungen" else "Fehler oben"))
if schlecht > 0 then error("botleicht") end
