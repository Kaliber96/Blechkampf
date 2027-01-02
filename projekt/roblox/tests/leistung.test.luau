-- Feste Obergrenzen: So viel darf auf jeder Karte und jeder Grafik-Stufe höchstens zu zeichnen sein. Echter Server mit Bots, echter Spieler-Teil.
-- Gezählt wird, was ein Spieler an sechs Plätzen der Karte vor sich hätte (ohne das, was die Stufe in der Ferne weglässt). Das sind Stückzahlen, keine Bilder pro Sekunde.
-- KARTEN={2} prüft nur diese, KARTEN={"rk"} die Lobby und das Raketenfeld (die Zombie-Karte prüft zmkarte.test.luau); WERTE=true schreibt die Zahlen zum Abschreiben in die Liste unten.
local KARTEN = KARTEN or { 15, 18, 17, 16, 19 }
local WERTE = WERTE or false
local ok, zahl = true, 0
local function pruefe(name: string, gut: boolean, info: any?)
	zahl += 1
	print((if gut then "  ✓ " else "  ✗ ") .. name .. (if info then "  (" .. tostring(info) .. ")" else ""))
	if not gut then ok = false end
end
-- je Karte: sichtbare Teile auf Hoch, Mittel, Niedrig; Schattenwerfer auf Hoch; Lichter auf Hoch; Teilchen auf Hoch; Durchsichtiges auf Hoch
local GRENZE: { [any]: { number } } = {
	-- gemessen mit R-4.15, dazu 3 % Luft bei den Teilen. Wer mehr braucht, spart zuerst anderswo; die Zahlen wachsen nicht von allein mit
	[1] = { 10400, 5700, 2500, 310, 39, 720, 70 }, -- Werkhalle
	[2] = { 11250, 5850, 2500, 240, 38, 440, 155 }, -- Neonkreuzung
	[3] = { 11050, 6200, 2450, 320, 19, 280, 70 }, -- Tempelhof
	[4] = { 10650, 5400, 2500, 270, 43, 400, 70 }, -- Mondbasis
	[5] = { 9500, 5550, 2350, 270, 25, 430, 86 }, -- Gletscher
	[6] = { 9800, 5350, 2400, 300, 25, 400, 70 }, -- Wüstenfort
	[7] = { 10650, 5650, 2550, 260, 39, 610, 70 }, -- Lavagrube
	[8] = { 11350, 6100, 2350, 250, 26, 320, 70 }, -- Dachgarten
	[9] = { 11350, 5650, 2250, 250, 23, 500, 70 }, -- Containerhafen
	[10] = { 11250, 6600, 2750, 270, 24, 1470, 70 }, -- Kirschgarten
	[11] = { 9500, 5400, 2850, 260, 42, 430, 70 }, -- Kristallhöhle
	[12] = { 11350, 5900, 2650, 300, 32, 230, 70 }, -- Turmarena
	[13] = { 9100, 5250, 2350, 270, 26, 780, 88 }, -- Polarstation
	[14] = { 11600, 5900, 2550, 270, 40, 550, 70 }, -- Schrottplatz
	[15] = { 15650, 7950, 4150, 560, 52, 530, 70 }, -- Großstadt
	[16] = { 14750, 7400, 3650, 530, 55, 450, 208 }, -- Neon-Distrikt
	[17] = { 15200, 8450, 3950, 590, 33, 330, 70 }, -- Tempelruinen
	[18] = { 15550, 7650, 3550, 600, 30, 520, 86 }, -- Frostfestung
	[19] = { 13450, 6650, 3700, 470, 50, 1190, 70 }, -- Vulkankrater
	[20] = { 10550, 5550, 2350, 280, 24, 290, 70 }, -- Atomsiedlung
	rk = { 14000, 7750, 4270, 540, 50, 1050, 150 }, -- Raketenfeld
	lobby = { 9300, 7100, 3900, 980, 65, 1100, 150 }, -- Lobby samt Besuchern, ohne die Karte, die dort schon für das nächste Match entsteht
}
local RK = KARTEN[1] == "rk"
M.studio = true
workspace:SetAttribute("PauseStart", if RK then 60 else 3)
workspace:SetAttribute("TestModus", if RK then "rk" else "dm")
workspace:SetAttribute("TestKarte", if RK then 1 else KARTEN[1])
workspace.CurrentCamera.ViewportSize = M.Vector2.new(1280, 720)
local stand: any = {}
do
	local alt = M.meta.METH.FireClient
	M.meta.METH.FireClient = function(self: any, sp: any, a: any, ...)
		if self.Name == "Stand" then stand = a end
		return alt(self, sp, a, ...)
	end
end
skript("server/Main", sv)
local Kampf, Karten = geladen["server/Kampf"], geladen["server/Karten"]
M.karte = function() return Karten.ordner end
local ich = M.spieler("Eins", 2001, true)
game:GetService("Players").PlayerAdded:Fire(ich)
skript("client/Main", cl)
M.lauf(0.5)
local Lei, KK = geladen["client/Leistung"], geladen["client/Kleinkram"]
Lei.bauzeit = function(gilt: any): any -- hier zählt nur, was am Ende steht: Der Aufbau läuft ohne Pausen durch
	return { weiter = function() return gilt() end, warten = function(f: any) f() end, sekunden = function() return 0 end }
end
local Zi, MW, An = geladen["client/Zierwerk"], geladen["client/Mauerwerk"], geladen["client/Anbau"]
local rs = game:GetService("RunService")
local function bis(b: () -> any, sek: number): boolean
	local ende = M.jetzt() + sek
	while not b() do
		if M.jetzt() >= ende then return false end
		for _, k in Kampf.liste do
			if k.spieler then
				k.stillSek = 0
				if k.maxHp then k.hp = k.maxHp end
				k.schutzBis = M.jetzt() + 5
			end
		end
		M.lauf(0.03)
		rs.Heartbeat:Fire(0.03)
		rs.RenderStepped:Fire(0.03)
	end
	return true
end
local function zaehlen(nur: { [string]: boolean }?): { number }
	local sicht, schatten, licht, teilchen, durch = 0, 0, 0, 0, 0
	local alle: { any } = {}
	for _, o in workspace:GetChildren() do
		if nur and not nur[o.Name] or o.Name == "Auren" then continue end -- (wer gerade welche Aura trägt, ist Zufall; ihre Grenzen prüft auren.test.luau)
		table.insert(alle, o)
		table.move(o:GetDescendants(), 1, #o:GetDescendants(), #alle + 1, alle)
	end
	for _, t in alle do
		if t:IsA("BasePart") then
			local d = 1 - (1 - t.Transparency) * (1 - (t.LocalTransparencyModifier or 0))
			if d < 0.995 then
				sicht += 1
				if d > 0.01 then durch += 1 end
				if t.CastShadow ~= false then schatten += 1 end
			end
		elseif t:IsA("PointLight") or t:IsA("SpotLight") or t:IsA("SurfaceLight") then
			if t.Enabled ~= false then licht += 1 end
		elseif t:IsA("ParticleEmitter") then
			if t.Enabled ~= false and (t.Rate or 0) > 0 then teilchen += t.Rate * (if t.Lifetime then t.Lifetime.Max else 1) end
		end
	end
	return { sicht, schatten, licht, math.floor(teilchen), durch }
end
local function ergebnis(karte: any, name: string, werte: { [number]: { number } }): { number }
	local h, mi, n = werte[3], werte[2], werte[1]
	local ist = { h[1], mi[1], n[1], h[2], h[3], h[4], h[5] }
	if WERTE then print(string.format("WERT\t%s\t%s\t%s", tostring(karte), name, table.concat(ist :: any, "\t"))) end
	local g, zuviel = GRENZE[karte], {}
	for i, was in { "Teile Hoch", "Teile Mittel", "Teile Niedrig", "Schatten", "Lichter", "Teilchen", "Durchsichtiges" } do
		if g and ist[i] > g[i] then table.insert(zuviel, was .. " " .. ist[i] .. " > " .. g[i]) end
	end
	pruefe(name .. ": nirgends mehr zu zeichnen als erlaubt", g ~= nil and #zuviel == 0, if #zuviel > 0 then table.concat(zuviel, ", ") else string.format("Teile %d / %d / %d, Schatten %d, Lichter %d, Teilchen %d, durchsichtig %d", table.unpack(ist)))
	return ist
end
if RK then -- zuerst die Lobby: Dort steht jeder am Anfang, und dort steht schon die nächste Karte (sie liegt 4000 Studs weg und zählt hier nicht)
	local werte: { [number]: { number } } = {}
	for _, stufe in { 3, 2, 1 } do
		Lei.setze(4 - stufe)
		bis(function() return false end, 6)
		werte[stufe] = zaehlen({ Lobby = true, LobbyFerne = true, Portalbild = true, Besucher = true, Parcoursbild = true, [ich.Name] = true })
	end
	pruefe("Lobby: Es ist Pause, niemand kämpft", stand.phase == "pause", stand.phase)
	ergebnis("lobby", "Lobby", werte)
end
for nr, karte in KARTEN do
	if not RK then workspace:SetAttribute("TestKarte", karte) end
	Lei.setze(1)
	if nr > 1 then
		Kampf.beiGGSieg(Kampf.liste[1])
		bis(function() return stand.phase == "pause" end, 90)
	end
	if not bis(function() return stand.phase == "spiel" and #Kampf.liste > 0 end, 120) then
		pruefe("Karte " .. tostring(karte) .. ": Match beginnt", false)
		continue
	end
	local name = Karten.aktuell.n
	local werte: { [number]: { number } } = {}
	for _, stufe in { 3, 2, 1 } do
		Lei.setze(4 - stufe)
		bis(function() return false end, 2)
		if stufe > 1 then -- der Spieler-Teil wartet nach der echten Uhr, bis von der Karte nichts mehr dazukommt
			local ende = os.clock() + 45
			while not (Zi.fertig and (MW.fertig or RK) and An.fertig) and os.clock() < ende do bis(function() return false end, 0.3) end
		end
		bis(function() return workspace:FindFirstChild("HalleAlt") == nil end, 90) -- die Lobby von eben geht in Häppchen weg, sie zählt nicht
		bis(function() return false end, 2.5) -- Kleinkram sammelt alle zwei Sekunden ein
		local summe, orte = { 0, 0, 0, 0, 0 }, 6
		for i = 1, orte do
			local w, r = i / orte * 2 * math.pi, if i % 2 == 0 then 30 elseif RK then 190 else 70 -- im Raketenkrieg auch draußen vor den Basen
			for _ = 1, 400 do -- alle Felder mehrmals ansehen; je Bild ändern sich nur wenige Teile
				workspace.CurrentCamera.CFrame = M.CFrame.new(math.cos(w) * r, 5, math.sin(w) * r)
				KK.schritt()
				if RK then rs.Heartbeat:Fire(0.03) end -- dort richtet sich noch mehr nach der Kamera (RkZier.luau)
			end
			for j, x in zaehlen() do summe[j] += x / orte end
		end
		for j, x in summe do summe[j] = math.floor(x + 0.5) end
		werte[stufe] = summe
	end
	local ist = ergebnis(karte, name, werte)
	pruefe(name .. ": „Mittel“ und „Niedrig“ lassen in der Ferne weg, was winzig ist; „Hoch“ nichts", KK.zahl == 0 or ist[3] < ist[2] and ist[2] < ist[1], string.format("%d / %d / %d", ist[1], ist[2], ist[3]))
	pruefe(name .. ": keine Fehler", #M.fehler == 0, if #M.fehler > 0 then string.sub(tostring(M.fehler[1]), 1, 300) else nil)
	table.clear(M.fehler)
end
-- Laufendes Match (auf der letzten Karte, „Hoch“): Was entsteht neu, wenn Roboter fallen und wiederkommen, und wie viel geht über das Netz?
-- Grenzen: gemessen mit R-4.15, dazu etwa ein Viertel Luft (die Kämpfe sind jedes Mal anders)
local LAUFEND = { neu = 560, daten = if RK then 5500 else 3500 } -- neue Dinge je gefallenem Roboter; Bytes je Sekunde und Spieler
do
	local function gross(x: any): number -- grob: Zahl 9, Wahrheitswert 2, Text 3 + Länge, Vektor 13, CFrame 20, Ding 5, Tabelle 3 + Inhalt
		local d = typeof(x)
		if x == nil then return 1 elseif d == "number" then return 9 elseif d == "boolean" then return 2 elseif d == "string" then return 3 + #x end
		if d == "Vector3" or d == "Color3" then return 13 elseif d == "CFrame" then return 20 elseif d ~= "table" or rawget(x, "_c") then return 5 end
		local s = 3
		for k, v in x do s += gross(v) + (if type(k) == "number" then 0 else gross(k)) end
		return s
	end
	local neu, tote, bytes, zaehlt = 0, 0, 0, false
	local alt, klon, tot = M.Instance.new, M.meta.METH.Clone, Kampf.tot
	M.Instance.new = function(k: any, e: any) if zaehlt then neu += 1 end return alt(k, e) end
	M.meta.METH.Clone = function(s: any) if zaehlt then neu += 1 end return klon(s) end
	Kampf.tot = function(...) if zaehlt then tote += 1 end return tot(...) end
	for _, n in { "FireClient", "FireAllClients" } do
		local f = M.meta.METH[n]
		M.meta.METH[n] = function(self: any, ...)
			if zaehlt then for i = if n == "FireClient" then 2 else 1, select("#", ...) do bytes += gross((select(i, ...))) end end
			return f(self, ...)
		end
	end
	Lei.setze(1)
	bis(function() return false end, 3)
	local ende = os.clock() + 45
	while not (Zi.fertig and (MW.fertig or RK) and An.fertig) and os.clock() < ende do bis(function() return false end, 0.3) end
	bis(function() return false end, 3)
	zaehlt = true
	local von, naechster = M.jetzt(), M.jetzt() + 2
	bis(function()
		if M.jetzt() >= naechster then -- alle zwei Sekunden fällt einer, damit es jedes Mal gleich viele sind
			naechster += 2
			for _, k in Kampf.liste do
				if k.bot and k.lebt then
					Kampf.tot(k, Kampf.liste[1], false, true)
					break
				end
			end
		end
		return stand.phase ~= "spiel"
	end, 40)
	zaehlt = false
	local sek = M.jetzt() - von
	pruefe("Laufendes Match: Fällt ein Roboter und kommt wieder, entsteht nicht mehr als erlaubt neu", sek > 20 and tote >= 10 and neu / math.max(1, tote) <= LAUFEND.neu, string.format("%.0f je Roboter; %d neue Dinge, %d gefallen in %.0f s", neu / math.max(1, tote), neu, tote, sek))
	pruefe("Laufendes Match: nicht mehr Daten je Spieler und Sekunde als erlaubt", bytes / sek <= LAUFEND.daten, string.format("%.1f KB je Sekunde (grob gerechnet)", bytes / sek / 1000))
end
print(if ok then "✓ leistung: " .. zahl .. " Prüfungen" else "✗ leistung")
if not ok then error("leistung rot") end
