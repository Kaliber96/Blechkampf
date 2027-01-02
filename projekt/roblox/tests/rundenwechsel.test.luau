-- Klassik: Zwischen zwei Runden darf nichts stehen bleiben. Die nächste Karte entsteht während der Fähigkeiten-Wahl in Häppchen (Karten.naechste) und tauscht dann mit der alten.
local ok, zahl = true, 0
local function pruefe(name: string, gut: boolean, info: any?)
	zahl += 1
	print((if gut then "  ✓ " else "  ✗ ") .. name .. (if info then "  (" .. tostring(info) .. ")" else ""))
	if not gut then ok = false end
end
M.studio = true
workspace:SetAttribute("PauseStart", 25)
workspace:SetAttribute("TestModus", "kl")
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
M.lauf(0.5)
local laengstes, doppelt, meiste, neu = 0, 0, 0, 0
do -- so viele Dinge entstehen je Bild
	local alt, klon = M.Instance.new, M.meta.METH.Clone
	M.Instance.new = function(k: any, e: any) neu += 1 return alt(k, e) end
	M.meta.METH.Clone = function(s: any) neu += 1 return klon(s) end
end
local function bild()
	for _, k in Kampf.liste do if k.spieler then k.stillSek = 0 end end
	local a, b = os.clock(), neu
	M.lauf(0.03)
	laengstes, meiste = math.max(laengstes, os.clock() - a), math.max(meiste, neu - b)
	local n = 0
	for _, o in workspace:GetChildren() do if (o.Name == "Karte" or o.Name == "Vorkarte" or o.Name == "KarteAlt") and #o:GetChildren() > 0 then n += 1 end end
	if n > 1 then doppelt += 1 end
end
local function bis(f: () -> any, sek: number): boolean
	local e = M.jetzt() + sek
	while not f() do
		if M.jetzt() >= e then return false end
		bild()
	end
	return true
end
-- Die Uhr steht hier innerhalb eines Bildes still: Statt nach Zeit gibt der Bau nach jeweils 150 Teilen ab
local Takt, gebaut = geladen["shared/Takt"], 0
Takt.punkt = function()
	gebaut += 1
	if gebaut % 150 == 0 then Takt.bild() end
end
local aktion = game:GetService("ReplicatedStorage"):FindFirstChild("Aktion", true)
bis(function() return M.jetzt() > 20 end, 30) -- bis dahin steht die erste Karte bereit
meiste = 0
pruefe("Klassik beginnt", bis(function() return stand.phase == "spiel" and #Kampf.liste > 1 end, 60))
bis(function() return false end, 1)
pruefe("Matchstart: Die Figuren kommen nacheinander, in keinem Bild entstehen mehr als zwei", #Kampf.liste >= 6 and meiste < 620, string.format("höchstens %d Dinge je Bild, %d Kämpfer", meiste, #Kampf.liste))
local spanne, dinge, wartezeit = 0, 0, 0
local summe = 0
local alte: { [any]: boolean } = setmetatable({}, { __mode = "k" }) :: any -- alle Teile der Karten von eben; schwach: Was niemand mehr festhält, verschwindet hier
for lauf = 1, 3 do
	local vorher, vorige, runde = Karten.ordner, Karten.aktuell and Karten.aktuell.n, stand.runde
	bis(function() return false end, 1)
	if Karten.ordner then for _, t in Karten.ordner:GetDescendants() do alte[t] = true summe += 1 end end
	-- alle bis auf einen fallen
	for _, k in table.clone(Kampf.liste) do if k ~= Kampf.liste[1] and k.lebt then Kampf.tot(k, Kampf.liste[1], false, true) end end
	bis(function() return stand.klPhase == "wahl" end, 8)
	laengstes, doppelt, meiste = 0, 0, 0
	local steht = workspace:FindFirstChild("Karte") == vorher
	-- der Mensch sucht zwei Sekunden lang aus
	bis(function() return false end, 2)
	local standLange = workspace:FindFirstChild("Karte") == vorher
	aktion.OnServerEvent:Fire(ich, "karte", 1)
	aktion.OnServerEvent:Fire(ich, "perk", 1)
	aktion.OnServerEvent:Fire(ich, "wahl", 1)
	aktion.OnServerEvent:Fire(ich, "kl", 1)
	local gewaehlt = M.jetzt()
	local weiter = bis(function() return stand.klPhase == "kampf" and stand.runde ~= runde end, 40)
	local dauer = M.jetzt() - gewaehlt
	bis(function() for _, k in Kampf.liste do if not k.lebt then return false end end return true end, 1)
	spanne, dinge, wartezeit = math.max(spanne, laengstes), math.max(dinge, meiste), math.max(wartezeit, dauer)
	pruefe("Runde " .. lauf + 1 .. " beginnt auf einer anderen Karte; die alte bleibt während der Wahl stehen", weiter and steht and standLange and Karten.ordner ~= vorher and workspace:FindFirstChild("Karte") == Karten.ordner and vorher.Parent == nil and Karten.aktuell.n ~= vorige,
		string.format("%s → %s, nach der Wahl %.1f s", tostring(vorige), tostring(Karten.aktuell and Karten.aktuell.n), dauer))
	pruefe("… alle stehen auf ihr, niemand fällt", (function() for _, k in Kampf.liste do if not k.lebt or not k.wurzel or not k.wurzel.Parent or k.wurzel.Position.Y < 0 then return false end end return #Kampf.liste > 1 end)(), #Kampf.liste)
	pruefe("… höchstens zwei Bilder lang stehen alte und neue Karte zugleich da", doppelt <= 2, doppelt)
end
local b = neu
Karten.bauen(5, nil, true)
local stueck = neu - b
pruefe("Nach der Wahl geht es in höchstens 3 Sekunden weiter (bei 60 Bildern etwa halb so lang)", wartezeit <= 3, string.format("%.1f s bei 33 Bildern je Sekunde", wartezeit))
pruefe("Kein Bild hält beim Rundenwechsel an: in keinem entsteht mehr als ein Viertel einer Karte", dinge < stueck / 4, string.format("höchstens %d Dinge je Bild, eine ganze Karte hat %d; längstes Bild %.0f ms", dinge, stueck, spanne * 1000))
do -- vor der Entscheidung, und der Letzte lässt seine Wahlzeit verstreichen: Seine zweite Karte darf den Tausch nicht aufhalten
	local Kl = geladen["server/Klmehr"]
	local k, bot: any = Kampf.von(ich), nil
	for _, q in Kampf.liste do
		q.punkte = 0
		if not q.spieler then bot = q end
	end
	bot.punkte = 3
	local vorher, runde, hatte = Karten.ordner, stand.runde, 0
	for _, x in k.ups do hatte += x end
	for _, q in table.clone(Kampf.liste) do if q ~= bot and q.lebt then Kampf.tot(q, bot, false, true) end end
	bis(function() return stand.klPhase == "wahl" end, 8)
	local leerAb: number? = nil
	local weiter = bis(function()
		Kl.stand(k, ich) -- der Stand geht jederzeit hinaus
		if not leerAb and workspace:FindFirstChild("Karte") ~= vorher then leerAb = M.jetzt() end
		return stand.klPhase == "kampf" and stand.runde ~= runde
	end, 60)
	local leer = M.jetzt() - (leerAb or 0)
	local hat = 0
	for _, x in k.ups do hat += x end
	pruefe("Entscheidung: Läuft die Zeit ab, geht es sofort weiter, und der Letzte hat trotzdem beide Karten", weiter and leer < 3 and hat == hatte + 2, string.format("%.1f s ohne Karte, %d Fähigkeiten mehr", leer, hat - hatte))
end
do
	bis(function() return false end, 3)
	collectgarbage("collect")
	collectgarbage("collect")
	local rest = 0
	for t in alte do if t.Parent == nil then rest += 1 end end
	pruefe("Von drei abgebauten Karten hält niemand mehr Teile im Speicher fest", rest <= 60, rest .. " von " .. summe)
end
pruefe("Keine Fehler", #M.fehler == 0, if #M.fehler > 0 then string.sub(tostring(M.fehler[1]), 1, 300) else nil)
print(if ok then "✓ rundenwechsel: " .. zahl .. " Prüfungen" else "✗ rundenwechsel")
if not ok then error("rundenwechsel rot") end
