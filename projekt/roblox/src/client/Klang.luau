--!strict
-- Raumklang und Publikum: Jede Kartenwelt hallt anders (Höhle lang, Dachgarten fast gar nicht, in einem Haus kurz und dicht), die Menge auf
-- den Tribünen murmelt und jubelt, bei wenig Leben pocht das Herz und die Welt klingt dumpf. Alles nur auf dem eigenen Rechner.
-- Kosten: ein Hall und ein Klangregler für alle Kampf-Töne zusammen, ein Strahl nach oben alle 0,4 s. Auf „Niedrig“ ist der Hall aus.
-- Die Töne: kostenlos aus dem Roblox Creator Store (ProSoundEffects, APMOfficial), in echtem Studio geladen und gemessen.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local Ton = require(script.Parent.Ton)
local Leben = require(script.Parent.Leben)
local Leistung = require(script.Parent.Leistung)

local K = {}
K.MURMELN = { 9119562311, 9119562843 } -- die Menge zwischen den Abschüssen
K.JUBEL = { 9120974507, 9120974515, 9120974708, 9120974700 }
K.GROSS = { 9120975130 } -- Ende eines gewonnenen Matches
K.HERZ = { 9043365727 }
-- Nachhall je Kartenwelt: { Dauer in s, Lautstärke des Halls in dB }. Der Ton selbst bleibt überall gleich laut.
K.RAUM = {
	hall = { 1.9, -9 }, neon = { 1.6, -13 }, temple = { 2.6, -9 }, moon = { 1.2, -16 }, ice = { 1.5, -14 }, desert = { 0.8, -20 },
	lava = { 2.4, -10 }, port = { 1.3, -14 }, sakura = { 0.9, -19 }, cave = { 3.4, -6 }, roof = { 0.7, -20 }, zmb = { 1.8, -11 }, lobby = { 1.4, -13 },
} :: { [string]: { number } }
K.INNEN = { 0.9, -6 } -- unter einem Dach: kurz und dicht
K.FANS = 8 -- weniger Zuschauer als das: keine Menge zu hören
K.HERZ_AB = 0.3 -- unter diesem Anteil Leben pocht das Herz

K.welt = "lobby"
K.erregung = 0 -- 0 = ruhig, 1 = die Menge tobt; klingt in ein paar Sekunden ab
K.menge = false -- hört man gerade Publikum?
K.innen = 0 -- 0 = draußen, 1 = unter einem Dach
K.herz = 0
local hall: ReverbSoundEffect? = nil
local regler: EqualizerSoundEffect? = nil
local murmeln: Sound? = nil
local herz: Sound? = nil
local laufen = false -- läuft ein Match (oder sein Ende) mit Publikum?
local zuletzt, nr = -99, 0
local taktAb, letzter, dachAb, zaehlAb = 0, 0, 0, 0
local dachZiel = 0
local strahl = RaycastParams.new()
strahl.FilterType = Enum.RaycastFilterType.Exclude

local function schleife(name: string, id: number): Sound
	local s = Instance.new("Sound")
	s.Name = name
	s.SoundId = "rbxassetid://" .. id
	s.Looped = true
	s.Volume = 0
	s.SoundGroup = Ton.effekte
	s.Parent = SoundService
	return s
end

-- Die Tribüne, die dem Spieler am nächsten steht: Von dort kommt der Jubel
function K.tribuene(ohr: Vector3): (Vector3?, number)
	local ort: Vector3?, nah, zahl = nil, math.huge, 0
	for _, d in Leben.dinge do
		if d.art == "fan" then
			zahl += 1
			local p = d.basis.Position
			local weg = (p - ohr).Magnitude
			if weg < nah then ort, nah = p, weg end
		end
	end
	return ort, zahl
end

-- Ein Jubel von der nächsten Tribüne. ab: so weit springt die Aufnahme vor (sie schwellen erst nach einer halben Sekunde an).
-- ueberall: ohne Ort – am Matchende springt die Kamera zur Siegerehrung, 4000 Studs weg von jeder Tribüne. Verklingt nach 8 s, vor der Lobby.
local function rufen(ids: { number }, laut: number, ab: number, ueberall: boolean?): boolean
	local cam = workspace.CurrentCamera
	if not cam then return false end
	local ort = K.tribuene(cam.CFrame.Position)
	if not ort then return false end
	nr += 1
	local s = Instance.new("Sound")
	s.Name = "Jubel"
	s.SoundId = "rbxassetid://" .. ids[(nr - 1) % #ids + 1]
	s.SoundGroup = Ton.effekte
	s.RollOffMode = Enum.RollOffMode.Linear
	s.RollOffMinDistance = 70 -- in der ganzen Arena gut zu hören, aber aus der richtigen Richtung
	s.RollOffMaxDistance = 420
	s.PlaybackSpeed = 0.96 + math.random() * 0.08
	s.Volume = 0
	s.TimePosition = ab
	if ueberall then
		s.Parent = SoundService
		task.delay(8, function() TweenService:Create(s, TweenInfo.new(1), { Volume = 0 }):Play() end)
		task.delay(9.2, function() s:Destroy() end)
	else
		local anker = Ton.anker()
		anker.Name = "Jubel"
		anker.Position = ort
		s.Parent = anker
		task.delay(13, function() anker:Destroy() end) -- der Ton hängt daran und geht mit
	end
	s:Play()
	TweenService:Create(s, TweenInfo.new(0.15), { Volume = laut }):Play()
	return true
end

-- Ein Abschuss auf der Karte. eigen: vom Spieler selbst; gross: Kopfschuss, Rache oder Serie. Gibt zurück, ob gejubelt wurde.
function K.abschuss(eigen: boolean, gross: boolean?): boolean
	if not K.menge then return false end
	K.erregung = math.min(1, K.erregung + (if eigen then (if gross then 0.8 else 0.55) else 0.18))
	local jetzt = os.clock()
	-- eigene Abschüsse fast immer, fremde nur ab und zu: Sonst wird aus dem Jubel ein Dauerrauschen
	if jetzt - zuletzt < (if eigen then 1.5 else 7) then return false end
	zuletzt = jetzt
	return rufen(K.JUBEL, if eigen then (if gross then 0.55 else 0.4) else 0.14, 0.3)
end

-- Neuer Stand vom Server
function K.stand(vor: any, s: any)
	if type(s) ~= "table" then return end
	local _, welt = Ton.lageAus(s)
	K.welt = welt
	-- Bei Zombies ist niemand mehr auf den Rängen, der jubelt
	laufen = (s.phase == "spiel" or s.phase == "ende") and s.modus ~= "zm"
	zaehlAb = 0
	if s.phase == "ende" and vor and vor.phase == "spiel" and K.menge then
		K.erregung = 1
		zuletzt = os.clock() + 6
		if s.ergebnis and s.ergebnis.sieg then rufen(K.GROSS, 0.5, 0, true) else rufen(K.JUBEL, 0.25, 0.3, true) end
	end
end

local function naeher(ist: number, ziel: number, t: number): number
	return ist + (ziel - ist) * math.clamp(t, 0, 1)
end

-- Zehnmal je Sekunde: Lautstärken und Hall nachführen
function K.takt()
	local jetzt = os.clock()
	if jetzt < taktAb then return end
	local dt = math.clamp(jetzt - letzter, 0.05, 0.5)
	letzter = jetzt
	taktAb = jetzt + 0.1
	local cam = workspace.CurrentCamera
	if not cam then return end
	-- Publikum
	if jetzt >= zaehlAb then
		zaehlAb = jetzt + 2
		local _, zahl = K.tribuene(cam.CFrame.Position)
		K.menge = laufen and zahl >= K.FANS
	end
	K.erregung = math.max(0, K.erregung - dt * (0.1 + K.erregung * 0.25))
	local soll = if K.menge then 0.1 + K.erregung * 0.28 else 0
	local m = murmeln
	if not m and soll > 0 then
		m = schleife("Publikum", K.MURMELN[math.random(#K.MURMELN)])
		m:Play()
		murmeln = m
	end
	if m then
		m.Volume = naeher(m.Volume, soll, dt * (if soll > m.Volume then 5 else 1.2))
		if soll == 0 and m.Volume < 0.005 then
			m:Destroy()
			murmeln = nil
		end
	end
	-- Drinnen oder draußen?
	if jetzt >= dachAb then
		dachAb = jetzt + 0.4
		local ich = Players.LocalPlayer.Character
		strahl.FilterDescendantsInstances = if ich then { ich, cam } else { cam }
		dachZiel = if workspace:Raycast(cam.CFrame.Position, Vector3.new(0, 16, 0), strahl) then 1 else 0
	end
	K.innen = naeher(K.innen, dachZiel, dt * 4)
	local h = hall
	if h then
		local r = K.RAUM[K.welt] or K.RAUM.hall
		h.Enabled = Leistung.stufe >= 2
		h.DecayTime = naeher(h.DecayTime, r[1] + (K.INNEN[1] - r[1]) * K.innen, dt * 4)
		h.WetLevel = naeher(h.WetLevel, r[2] + (K.INNEN[2] - r[2]) * K.innen, dt * 4)
	end
	-- Wenig Leben: Das Herz pocht, alles andere klingt dumpf
	local figur = Players.LocalPlayer.Character
	local hum = figur and figur:FindFirstChildOfClass("Humanoid")
	local anteil = if hum and hum.MaxHealth > 0 then hum.Health / hum.MaxHealth else 1
	local not_ = if cam.CameraType ~= Enum.CameraType.Scriptable and K.welt ~= "lobby" and anteil > 0 and anteil < K.HERZ_AB then 1 - anteil / K.HERZ_AB else 0
	K.herz = naeher(K.herz, if not_ > 0 then 0.35 + 0.65 * not_ else 0, dt * 5)
	local z = herz
	if not z and not_ > 0 then
		z = schleife("Herz", K.HERZ[1])
		z:Play()
		herz = z
	end
	if z then
		z.Volume = K.herz * 0.55
		z.PlaybackSpeed = 1 + K.herz * 0.25
		if not_ == 0 and K.herz < 0.02 then
			z:Destroy()
			herz = nil
		end
	end
	local e = regler
	if e then
		e.HighGain, e.MidGain = -16 * K.herz, -5 * K.herz
		e.Enabled = K.herz > 0.01
	end
end

function K.start()
	local h = Instance.new("ReverbSoundEffect")
	h.DryLevel = 0
	h.WetLevel = -13
	h.DecayTime = 1.4
	h.Parent = Ton.kampf
	hall = h
	local e = Instance.new("EqualizerSoundEffect")
	e.LowGain, e.MidGain, e.HighGain = 0, 0, 0 -- Roblox stellt neue Regler sonst auf 0 / −10 / −20
	e.Enabled = false
	e.Parent = Ton.kampf
	regler = e
	task.spawn(function()
		Ton.vorladen(K.MURMELN) -- sonst bleibt die Menge die ersten Sekunden stumm
		Ton.vorladen(K.JUBEL)
		Ton.vorladen(K.GROSS)
	end)
	RunService:BindToRenderStep("BlechduellKlang", Enum.RenderPriority.Last.Value, K.takt)
end

return K
