--!strict
-- Kartenlicht (25.12.): legt auf Karten mit neuem Aussehen (shared/Kartenbild.luau) deren Licht über das des Servers – tiefere Sonne, kühle Schatten,
-- Dunst erst ab einem Abstand, dunkle Bildecken – und stellt dazu Strahler, Lichtbahnen und Staub auf. Alles nur auf dem eigenen Gerät und je Grafikstufe.
-- Wichtig ist das Zurückstellen: Setzt der Server auf der nächsten Karte denselben Wert wie vorher, überträgt Roblox nichts, und ein örtlich geänderter
-- Wert bliebe stehen. Darum merkt sich der Server sein ganzes Licht im Attribut „Grundlicht“, und hier wird immer der volle Satz geschrieben.
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local KB = require(RS.Shared.Kartenbild)
local Leistung = require(script.Parent.Leistung)
local Vollbild = require(script.Parent.Vollbild)

local KL = {}
KL.an = nil :: string? -- Karte, deren Licht gerade gilt
KL.stufe = 0
KL.zahl = { strahler = 0, baender = 0, staub = 0 } -- gerade aufgestellt (für die Prüfung)
KL.ECKE = 1.4142
KL.GEHAEUSE = Vector3.new(1.5, 0.6, 0.44)
KL.WEICH = "rbxasset://textures/particles/explosion01_implosion_main.dds" -- eingebauter weicher weißer Fleck

local werte: KB.Werte? = nil -- Grundlicht mit den Werten der Karte darüber
local schluessel = ""

-- ---------- Sonne ----------
-- Aus Uhrzeit und Breite macht Roblox die Richtung; wie genau, steht nirgends. Darum nachsehen statt rechnen: alle Breiten einmal durchgehen und die
-- nehmen, bei der die Sonne dort steht, wo die Karte sie braucht. Meldet Roblox die neue Richtung erst im nächsten Bild, sehen alle Breiten gleich aus –
-- dann gilt die erste aus der Liste, und jeder spätere Durchlauf (alle 4 Sekunden) misst nach und versucht notfalls die nächste.
type Stand = { breite: number, offen: { number }, beste: number, mass: number, seit: number }
local stand: { [string]: Stand } = {}
KL.stand = stand
local function messen(ziel: Vector3): number return Lighting:GetSunDirection().Unit:Dot(ziel) end
local function sonne(name: string, bild: KB.Bild, w: KB.Werte)
	local s = bild.sonne
	if not s then return end
	w["Lighting.ClockTime"] = s.uhr
	local st = stand[name]
	if not st then
		local alteUhr, alteBreite = Lighting.ClockTime, Lighting.GeographicLatitude
		local ziel = s.richtung.Unit
		Lighting.ClockTime = s.uhr
		Lighting.GeographicLatitude = s.breiten[1]
		local wahl, beste = s.breiten[1], messen(ziel)
		local erste, bewegt = beste, false
		for b = -90, 90, 2 do
			Lighting.GeographicLatitude = b
			local wert = messen(ziel)
			if math.abs(wert - erste) > 0.02 then bewegt = true end
			if wert > beste + 0.002 then wahl, beste = b, wert end
		end
		Lighting.ClockTime, Lighting.GeographicLatitude = alteUhr, alteBreite
		if not bewegt then wahl, beste = s.breiten[1], -2 end
		st = { breite = wahl, offen = if bewegt then {} else table.clone(s.breiten), beste = wahl, mass = -2, seit = os.clock() }
		stand[name] = st
	end
	w["Lighting.GeographicLatitude"] = st.breite
end
-- nachmessen, sobald die Sonne steht. true = andere Breite nehmen
local function nachmessen(name: string, bild: KB.Bild): boolean
	local s, st = bild.sonne, stand[name]
	if not s or not st or #st.offen == 0 or math.abs(Lighting.GeographicLatitude - st.breite) > 0.01 or os.clock() - st.seit < 1 then return false end
	local wert = messen(s.richtung.Unit)
	if wert > st.mass then st.beste, st.mass = st.breite, wert end
	table.remove(st.offen, 1)
	if wert > 0.97 then
		table.clear(st.offen)
		return false
	end
	local neu = st.offen[1] or st.beste
	if neu == st.breite then return false end
	st.breite, st.seit = neu, os.clock()
	return true
end

-- ---------- Dunkle Bildecken ----------
local rand: Frame? = nil
local function raender(dunkel: number)
	local r = rand
	if dunkel <= 0 then
		if r then r.Visible = false end
		return
	end
	if not r then
		local g = Instance.new("ScreenGui")
		g.AutoLocalize = false
		g.Name, g.ResetOnSpawn, g.IgnoreGuiInset, g.DisplayOrder = "Kartenrand", false, true, 1 -- unter Fernrohr (4) und Anzeige (5)
		local f = Instance.new("Frame")
		f.Name, f.BackgroundColor3, f.BorderSizePixel, f.Active = "Rand", Color3.fromRGB(6, 9, 16), 0, false
		local v = Instance.new("UIGradient")
		-- von der Mitte nach außen; ohne diese Art gäbe es einen schrägen Balken quer durchs Bild, dann lieber gar nichts
		local ok = pcall(function() v.Type = Enum.GradientType.Elliptical end)
		if not ok then
			g:Destroy()
			return
		end
		-- Ohne Streckung reicht die Ellipse nur bis zur Mitte der Bildkanten, und alles dahinter wäre voll dunkel: ein Rahmen statt dunkler Ecken.
		-- Mal Wurzel 2 liegt ihr Ende genau in den Ecken
		v.Scale = KL.ECKE
		v.Parent = f
		f.Parent = g
		g.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
		Vollbild.flaeche(f)
		rand, r = f, f
	end
	local f = r :: Frame
	local v = f:FindFirstChildOfClass("UIGradient")
	if v then
		v.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.6, 1), NumberSequenceKeypoint.new(0.82, 1 - dunkel * 0.4), NumberSequenceKeypoint.new(1, 1 - dunkel),
		})
	end
	f.Visible = true
end

-- ---------- Strahler, Lichtbahnen, Staub ----------
local ordner: Folder? = nil
local baender: { Beam } = {}
local function teil(name: string, groesse: Vector3, cf: CFrame, f: Folder): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Size, p.CFrame = groesse, cf
	p.Parent = f
	return p
end
local function abbauen()
	local o = ordner
	ordner = nil
	table.clear(baender)
	KL.zahl = { strahler = 0, baender = 0, staub = 0 }
	if o then o:Destroy() end
end
local function aufbauen(bild: KB.Bild, stufe: number)
	abbauen()
	if stufe <= 1 then return end -- „Niedrig“ bekommt nichts dazu
	local f = Instance.new("Folder")
	f.Name = "Kartenlicht"
	for _, s in bild.strahler or {} do
		local cf = CFrame.lookAt(s.ort, s.ziel)
		local p
		if s.halle then -- hängt an der Lampe, die in der Halle schon leuchtet
			p = teil("Strahler", Vector3.new(0.2, 0.2, 0.2), cf, f)
			p.Transparency = 1
		else
			-- Das Gehäuse sitzt gerade und flach an der Wand (sonst ragte eine Ecke fast 1 Stud ins Feld), nur das Licht darin ist geneigt
			local weg = s.ziel - s.ort
			local gerade = if math.abs(weg.X) > math.abs(weg.Z) then Vector3.new(math.sign(weg.X), 0, 0) else Vector3.new(0, 0, math.sign(weg.Z))
			local flach = CFrame.lookAt(s.ort, s.ort + gerade)
			local kasten = teil("Strahler", KL.GEHAEUSE, flach, f)
			kasten.Color, kasten.Material = Color3.fromRGB(52, 57, 64), Enum.Material.Metal
			local glas = teil("Strahlerglas", Vector3.new(1.24, 0.34, 0.06), flach * CFrame.new(0, -0.04, -KL.GEHAEUSE.Z / 2), f)
			glas.Color, glas.Material = s.farbe:Lerp(Color3.new(1, 1, 1), 0.35), Enum.Material.Neon
			p = teil("Strahlerlicht", Vector3.new(0.2, 0.2, 0.2), cf, f)
			p.Transparency = 1
		end
		local l = Instance.new("SpotLight")
		l.Face, l.Angle, l.Range, l.Brightness, l.Color, l.Shadows = Enum.NormalId.Front, s.winkel, s.weit, s.hell, s.farbe, false
		l.Parent = p
		KL.zahl.strahler += 1
	end
	if stufe >= 3 then
		local anker: Part? = nil
		for _, b in (bild.baender or {}) :: { KB.Band } do
			local a = anker or teil("Anker", Vector3.new(0.2, 0.2, 0.2), CFrame.new(), f)
			a.Transparency = 1
			anker = a
			local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
			a0.Position, a1.Position = b.von, b.nach
			a0.Parent, a1.Parent = a, a
			local z = Instance.new("Beam")
			z.Name = "Lichtbahn"
			z.Attachment0, z.Attachment1 = a0, a1
			z.Width0, z.Width1 = b.breit0, b.breit1
			z.Texture, z.TextureMode, z.TextureLength, z.TextureSpeed = KL.WEICH, Enum.TextureMode.Stretch, 1, 0
			z.Color = ColorSequence.new(b.farbe)
			z.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, b.durch), NumberSequenceKeypoint.new(1, math.min(1, b.durch + 0.08)) })
			z.LightEmission, z.LightInfluence, z.FaceCamera, z.Segments = 1, 0, true, 1
			z.Parent = a
			table.insert(baender, z)
			KL.zahl.baender += 1
		end
		for _, s in bild.staub or {} do
			local p = teil("Staub", s.groesse, CFrame.new(s.ort), f)
			p.Transparency = 1
			local e = Instance.new("ParticleEmitter")
			e.Name = "Treiben" -- so schaltet Leistung.luau alles ab, was durch die Luft treibt
			e.Texture = KL.WEICH
			e.Rate, e.Lifetime, e.Speed = s.rate, NumberRange.new(4, 7), NumberRange.new(0.1, 0.4)
			e.SpreadAngle = Vector2.new(180, 180)
			e.Size = NumberSequence.new(0.07)
			e.Color = ColorSequence.new(Color3.fromRGB(255, 240, 214))
			e.LightInfluence, e.LightEmission = 1, 0.2
			e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.3, 0.45), NumberSequenceKeypoint.new(0.7, 0.45), NumberSequenceKeypoint.new(1, 1) })
			e.Parent = p
			KL.zahl.staub += 1
		end
	end
	f.Parent = workspace
	ordner = f
end

-- ---------- Anwenden und Zurückstellen ----------
-- Läuft bei jeder neuen Karte, jedem Stufenwechsel und alle vier Sekunden (Leistung.nachLicht); geschrieben wird nur, was abweicht
function KL.pruefen()
	local karte = workspace:FindFirstChild("Karte")
	local name = karte and karte:GetAttribute("Bild") :: string?
	local bild = KB.fuer(name)
	local grund = Lighting:GetAttribute("Grundlicht") :: string?
	if not bild or not grund or not name then
		if KL.an then
			KL.an, werte, schluessel = nil, nil, ""
			abbauen()
			raender(0)
		end
		-- Jedes Mal, nicht nur beim ersten: Kommt „Karte weg“ ein Bild früher an als das neue Grundlicht, hätte das alte sonst das letzte Wort
		if grund then KB.setzen(KB.werte(grund)) end
		Leistung.wolken()
		return
	end
	local stufe = Leistung.stufe
	local s = name .. " " .. stufe .. " " .. grund
	if stufe >= 3 and s == schluessel and werte and nachmessen(name, bild) then werte["Lighting.GeographicLatitude"] = stand[name].breite end
	if s ~= schluessel then
		schluessel = s
		local w = KB.werte(grund)
		for k, v in if stufe >= 3 then bild.licht.hoch else bild.licht.flach do w[k] = v end
		if stufe >= 3 then sonne(name, bild, w) end
		werte = w
		aufbauen(bild, stufe)
		raender(if bild.rand then bild.rand[math.clamp(stufe, 1, 3)] else 0)
		KL.an, KL.stufe = name, stufe
	end
	KB.setzen(werte :: KB.Werte)
	Leistung.wolken()
	local zeigen = Leistung.sparen < 2 -- Entlastung für „Auto“: zuerst ohne Lichtbahnen
	for _, b in baender do
		if b.Enabled ~= zeigen then b.Enabled = zeigen end
	end
end

function KL.start()
	Leistung.nachLicht = KL.pruefen
	local function karte(k: Instance)
		if k.Name == "Karte" then task.defer(KL.pruefen) end
	end
	Leistung.beiKarte(function() task.defer(KL.pruefen) end)
	workspace.ChildRemoved:Connect(karte)
	Lighting:GetAttributeChangedSignal("Grundlicht"):Connect(KL.pruefen)
	KL.pruefen()
end

return KL
