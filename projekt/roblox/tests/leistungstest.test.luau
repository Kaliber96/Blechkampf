-- ===== Leistungstest (Besitzer-Menü), am echten Server mit dem Spieler-Teil des Besitzers =====
workspace:SetAttribute("PauseStart", nil)
local Sp = game:GetService("Players")
local spiel: any = M.game
M.studio = false
spiel._p.CreatorId, spiel._p.CreatorType = 2001, M.Enum.CreatorType.User
workspace.CurrentCamera.ViewportSize = M.Vector2.new(844, 390)
local stand: { [any]: any }, saetze = {}, {}
do
	local alt = M.meta.METH.FireClient
	M.meta.METH.FireClient = function(self: any, sp: any, a: any, ...)
		if self.Name == "Stand" then stand[sp] = a elseif self.Name == "Meldung" then table.insert(saetze, tostring(a)) end
		return alt(self, sp, a, ...)
	end
end
skript("server/Main", sv)
local Kampf, Netz, Karten = geladen["server/Kampf"], geladen["shared/Netz"], geladen["server/Karten"]
M.karte = function() return Karten.ordner end
local Aktion = Netz.holen("Aktion")
local function dazu(name: string, id: number, lokal: boolean?): any
	local sp = M.spieler(name, id, lokal == true)
	Sp.PlayerAdded:Fire(sp)
	return sp
end
local ich = dazu("Eins", 2001, true)
skript("client/Main", cl)
M.lauf(0.5)
local Gui = geladen["client/Gui"]
local function messen(sp: any, w: any)
	Aktion.OnServerEvent:Fire(sp, "besitzer", "messen", w)
	M.lauf(0.6)
end
local function tafel(): any return ich.PlayerGui:FindFirstChild("LeistungsTafel") end
local function menueZu()
	if Gui.menuOffen then Gui.menu(false) end
	M.lauf(0.3)
end

-- 1) Ohne Test ist nichts davon da
pruefe("Leistungstest: Solange er nicht läuft, ist das Modul nicht einmal geladen", geladen["client/Leistungstest"] == nil)

-- 2) Nur der Besitzer, nur erlaubte Werte, nur allein
do
	spiel._p.CreatorId = 999
	messen(ich, "neon")
	local fremd = ich:GetAttribute("Messen")
	spiel._p.CreatorId = 2001
	messen(ich, "atom") messen(ich, 2) messen(ich, nil) messen(ich, "aus")
	pruefe("Leistungstest: Fremde und unbekannte Werte ändern nichts", fremd == nil and ich:GetAttribute("Messen") == nil and stand[ich].phase == "pause", tostring(fremd) .. " " .. stand[ich].phase)
	local zwei = dazu("Zwei", 2002)
	M.lauf(0.5)
	messen(ich, "neon")
	pruefe("Leistungstest: nicht, solange jemand anderes auf dem Server ist", ich:GetAttribute("Messen") == nil and string.find(saetze[#saetze] or "", "allein", 1, true) ~= nil, saetze[#saetze])
	Sp.PlayerRemoving:Fire(zwei)
	zwei:Destroy()
	M.lauf(0.5)
end

-- 3) Die Plätze
local function lebendig(): number
	local n = 0
	for _, k in Kampf.liste do if k.lebt and k.zombie then n += 1 end end
	return n
end
local PLAETZE: any = PLATZ or { "neon", "rakete", "zombie" }
local LT: any
local erster: any = nil
for _, platz in PLAETZE do
	for _ = 1, 60 do
		if stand[ich].phase == "pause" then break end
		M.lauf(1)
	end
	messen(ich, platz)
	menueZu()
	LT = geladen["client/Leistungstest"]
	local name = tostring(ich:GetAttribute("Messen"))
	local eigen = platz == "rakete" or platz == "zombie"
	local k = Kampf.von(ich)
	pruefe(platz .. ": Das Match startet sofort, " .. (if eigen then "der eigene Roboter steht geschützt herum" else "nur Bots kämpfen"),
		stand[ich].phase == "spiel" and name ~= "nil" and (if eigen then k ~= nil and k.schutzBis == math.huge else k == nil) and LT ~= nil, name .. " " .. stand[ich].modus)
	if not LT then fehlerZeigen("Start") error("Modul fehlt", 0) end
	M.lauf((if platz == "zombie" then LT.VORLAUF_ZM or LT.VORLAUF else LT.VORLAUF) + 1)
	if platz == "zombie" then pruefe("zombie: Wenn gemessen wird, sind die Zombies schon da", stand[ich].zombies >= 5 and lebendig() >= 5, lebendig()) end
	local cam = workspace.CurrentCamera
	local orte, hoch, tief = {}, -1e9, 1e9
	local knaelle = 0
	local Eff = geladen["client/Effekte"]
	local altKnall = Eff.explosion
	Eff.explosion = function(p: any, r: any)
		knaelle += 1
		return altKnall(p, r)
	end
	local fest = 0 -- steckt die Kamera in einem festen Körper?
	for i = 1, 28 do
		M.lauf(2)
		if tafel() then break end
		local p = cam.CFrame.Position
		table.insert(orte, p)
		hoch, tief = math.max(hoch, p.Y), math.min(tief, p.Y)
		if Karten.imMauerwerk(p) then fest += 1 end
	end
	Eff.explosion = altKnall
	local weg = 0
	for i = 2, #orte do weg += (orte[i] - orte[i - 1]).Magnitude end
	pruefe(platz .. ": Die Kamera fährt die ganze Zeit, über dem Boden und nicht durch Mauern", #orte >= 26 and weg > 300 and (platz == "zombie" or tief > 2 and fest <= 1), string.format("%d Orte, %.0f Studs, Höhe %.1f bis %.1f, in Mauern %d", #orte, weg, tief, hoch, fest))
	pruefe(platz .. ": Explosionen kommen im festen Takt", knaelle >= 16 and knaelle <= (if platz == "rakete" then 60 else 26), knaelle)
	if eigen then pruefe(platz .. ": Der eigene Roboter lebt noch", k.lebt and Kampf.von(ich) == k) end
	for _ = 1, 20 do
		if tafel() then break end
		M.lauf(1)
	end
	local t = tafel()
	local texte = {}
	if t then
		for _, x in t:GetDescendants() do if x:IsA("TextLabel") then table.insert(texte, x.Text) end end
	end
	local alle = table.concat(texte, " | ")
	pruefe(platz .. ": Danach steht die Tafel da, mit Gerät, Karte, Stufe, Bildern, Hänger", t ~= nil and string.find(alle, "Gerät", 1, true) ~= nil and string.find(alle, name, 1, true) ~= nil and string.find(alle, "schlechtesten 1 %", 1, true) ~= nil
		and string.find(alle, "Längster Hänger", 1, true) ~= nil and string.find(alle, "nan", 1, true) == nil and string.find(alle, "inf", 1, true) == nil, alle)
	if not t then break end
	M.lauf(1)
	pruefe(platz .. ": Die Tafel bleibt sichtbar, der Mauszeiger ist da", t.Enabled and t.Parent ~= nil and not geladen["client/Zuschauen"].filmt)
	if not erster then erster = orte end
	t.Grund.Schliessen.Activated:Fire()
	M.lauf(1)
	pruefe(platz .. ": Nach „Schließen“ ist alles vorbei", ich:GetAttribute("Messen") == nil and tafel() == nil and stand[ich].phase ~= "spiel", stand[ich].phase)
end

-- 4) Die Antwort des Servers lässt auf sich warten; und jemand kommt während des Tests dazu
do
	for _ = 1, 60 do
		if stand[ich].phase == "pause" then break end
		M.lauf(1)
	end
	messen(ich, "neon")
	menueZu()
	M.lauf(LT.VORLAUF + 5)
	local zwei = dazu("Drei", 2003)
	for _ = 1, 70 do
		if tafel() then break end
		M.lauf(1)
	end
	local t = tafel()
	local ruf = LT.fertig
	LT.fertig = nil
	t.Grund.Schliessen.Activated:Fire()
	M.lauf(0.5)
	pruefe("Nach „Schließen“ fängt keine zweite Fahrt an", not LT.laeuft and tafel() == nil)
	LT.fertig = ruf
	messen(ich, "aus")
	M.lauf(1)
	pruefe("Ist inzwischen jemand da, geht sein Match weiter, und der Besitzer spielt mit", stand[zwei].phase == "spiel" and Kampf.von(zwei) ~= nil and Kampf.von(ich) ~= nil and ich:GetAttribute("Film") == nil and ich:GetAttribute("Messen") == nil, stand[zwei].phase)
end

-- 5) Rechnen
do
	local d = {}
	for i = 1, 200 do d[i] = 1 / 60 end
	d[50], d[150] = 0.12, 0.06
	local w = LT.auswerten(d)
	pruefe("Auswertung: Schnitt, schlechteste 1 % und Hänger stimmen", math.abs(w.mittel - 200 / (198 / 60 + 0.18)) < 0.01 and math.abs(w.schlecht - 2 / 0.18) < 0.01 and w.laengstes == 120 and w.ueber50 == 2 and w.ueber100 == 1,
		string.format("%.2f, %.2f, %.0f, %d, %d", w.mittel, w.schlecht, w.laengstes, w.ueber50, w.ueber100))
	local z = LT.zeilen("Probe", w, { "Hoch" })
	local leer = true
	for _, x in z do
		if x[1] == "Speicher" or x[1] == "Ping" or x[1] == "Zeichenaufrufe je Bild" then leer = false end
	end
	pruefe("Tafel: Was Roblox nicht hergibt, steht nicht da", leer, #z .. " Zeilen")
	local a, b = LT.weg(workspace:FindFirstChild("Karte") or workspace, { 60, 40 }), LT.weg(workspace:FindFirstChild("Karte") or workspace, { 60, 40 })
	local gleich = #a == #b
	for i = 1, #a do if (a[i] - b[i]).Magnitude > 1e-6 then gleich = false end end
	pruefe("Weg: zweimal gerechnet derselbe", gleich and #a == LT.PUNKTE)
end
fehlerZeigen("Leistungstest")
print(if ok then "leistungstest: alle " .. n .. " Prüfungen bestanden" else "leistungstest: FEHLER")
if not ok then error("leistungstest: nicht alle Prüfungen bestanden", 0) end
