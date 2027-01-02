--!strict
-- Besucher: Ein paar Roboter laufen in der Lobby herum, bleiben stehen, schauen sich um und hüpfen – sonst wirkt die Halle leer, wenn man allein ist.
-- Sie gibt es nur auf dem eigenen Rechner: kein Mitspieler, kein Name, nichts, woran man anstößt, keine Last für den Server.
-- Wie viele, hängt an der Grafik (Hoch 5, Mittel 3, Niedrig keine). Beine und Arme bewegt Regung.luau.
local RunService = game:GetService("RunService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Bau = require(Shared:WaitForChild("Bau"))
local D = require(Shared:WaitForChild("Daten"))
local F = require(Shared:WaitForChild("Fortschritt"))
local Zier = require(Shared:WaitForChild("Zier"))
local Takt = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Takt"))
local Leistung = require(script.Parent.Leistung)
local Regung = require(script.Parent.Regung)

local G = {}
local PI = math.pi
-- Zwei freie Bahnen um den Platz zwischen Koloss und Portalen, innerhalb der Statuen (Maße der Halle)
local HM = require(Shared:WaitForChild("Hallenmass"))
G.BAHNEN = HM.BAHNEN
G.HOCH = 2.4 -- so hoch steht die Mitte der Figur über dem Boden
local TEMPO = 7 -- Studs je Sekunde
-- Was Besucher und die Figuren auf dem Laufsteg vorführen: So sieht man, welche Gesten es noch zu holen gibt
local KUNST = { "tanz", "tanz", "robo", "gitarre", "wirbel", "salto", "verbeugen", "applaus", "boxen", "wellen", "hula", "muskeln", "dj", "schlagzeug", "spagat", "karate", "kreisel", "sieger", "schweben", "zombie" }
local SCHAU = { "winken", "tanz", "robo", "gitarre", "verbeugen", "wellen", "muskeln", "hula", "boxen", "salut", "schlagzeug" }

-- nur Skins mit kräftigen Farben: fast weißes Blech überstrahlt im Licht der Halle
G.SKINS = {} :: { any }
for _, s: any in D.SKINS do
	if s.c1 and not s.ps then -- den Skin aus dem Pass+ trägt nur, wer ihn geholt hat
		local c = Bau.farbe(s.c1)
		if 0.3 * c.R + 0.59 * c.G + 0.11 * c.B < 0.68 then table.insert(G.SKINS, s) end
	end
end

type Gast = { figur: Model, wurzel: BasePart, bahn: number, w: number, richtung: number, tut: string, bis: number, blick: number, soll: number, start: number }
G.liste = {} :: { Gast }
local halle: Instance? = nil
local mitte = Vector3.zero

local function ort(g: Gast): Vector3
	local r = G.BAHNEN[g.bahn]
	return mitte + Vector3.new(math.sin(g.w) * r, G.HOCH, -math.cos(g.w) * r)
end

local function neuer(i: number)
	local s: any = G.SKINS[math.random(#G.SKINS)]
	local f = Bau.roboter({ name = "Besucher", farbe = Bau.farbe(s.c1), akzent = if i % 2 == 0 then Color3.fromRGB(255, 160, 60) else Color3.fromRGB(61, 252, 255),
		arm = Bau.farbe(s.arm or s.c2), skin = table.find(D.SKINS, s) :: number - 1, hut = if i % 3 == 0 then math.random(1, 20) else 0, schlicht = true })
	local hum = f:FindFirstChildOfClass("Humanoid")
	if hum then hum:Destroy() end
	for _, t in f:GetDescendants() do
		if t:IsA("BasePart") then t.CanCollide, t.CanQuery, t.CanTouch = false, false, false end
	end
	local wurzel = f.PrimaryPart :: BasePart
	wurzel.Anchored = true
	local g: Gast = { figur = f, wurzel = wurzel, bahn = 1 + i % 2, w = i * 2 * PI / 5 + math.random() * 0.6, richtung = if i % 2 == 0 then 1 else -1, -- je Bahn alle in dieselbe Richtung, so läuft niemand durch den anderen
		 tut = "geht", bis = os.clock() + 2 + math.random() * 6, blick = 0, soll = 0, start = 0 }
	g.blick = -g.w - g.richtung * PI / 2
	f:PivotTo(CFrame.new(ort(g)) * CFrame.Angles(0, g.blick, 0))
	f.Parent = workspace
	table.insert(G.liste, g)
end

local function alleWeg()
	-- Alle auf einmal wegzuräumen, stockte beim Start (rund 2.600 Teile): einer nach dem anderen, die Halle ist da schon leer
	local alle = {}
	for _, g in G.liste do table.insert(alle, g.figur) end
	task.spawn(function()
		for i, f in alle do
			f:Destroy()
			if i < #alle then task.wait() end
		end
	end)
	table.clear(G.liste)
end

local function drehen(von: number, zu: number, anteil: number): number
	return von + ((zu - von + PI) % (2 * PI) - PI) * anteil
end

-- Steht jemand auf derselben Bahn dicht voraus? Dann warten
local function vorneFrei(g: Gast): boolean
	for _, a in G.liste do
		if a ~= g and a.bahn == g.bahn and ((a.w - g.w) * g.richtung) % (2 * PI) * G.BAHNEN[g.bahn] < 5 then return false end
	end
	return true
end

local function schritt(g: Gast, dt: number)
	local t = os.clock()
	if t >= g.bis then
		if g.tut == "geht" then
			-- stehen bleiben: zur Mitte schauen (dort hängt der Schriftzug), nach außen zu den Portalen – oder vor Freude hüpfen
			local zufall = math.random()
			g.tut = if zufall < 0.25 then "huepft" else "steht"
			g.bis = t + (if g.tut == "huepft" then 1.8 else 2 + math.random() * 5)
			g.soll = (if math.random() < 0.5 then -g.w + PI else -g.w) + (math.random() - 0.5) * 0.9
			g.start = t
			if zufall > 0.62 then -- einer tanzt oder zeigt, was er kann …
				local was = KUNST[math.random(#KUNST)]
				Regung.geste(g.figur, was)
				g.bis = math.max(g.bis, t + math.min(5, Regung.GESTEN[was]) + 0.3) -- nicht mitten im Salto weitergehen
			elseif zufall > 0.4 then Regung.geste(g.figur, "winken") end -- … oder winkt
		else
			g.tut = "geht"
			g.bis = t + 4 + math.random() * 9
		end
	end
	local hoch = 0
	if g.tut == "geht" then
		if vorneFrei(g) then g.w += g.richtung * TEMPO * dt / G.BAHNEN[g.bahn] end
		g.soll = -g.w - g.richtung * PI / 2 -- Blick in Laufrichtung
	elseif g.tut == "huepft" then
		hoch = math.abs(math.sin((t - g.start) * PI / 0.6)) * 1.5
	end
	g.blick = drehen(g.blick, g.soll, 1 - math.exp(-dt * 6))
	g.wurzel.CFrame = CFrame.new(ort(g) + Vector3.new(0, hoch, 0)) * CFrame.Angles(0, g.blick, 0)
end

-- Laufsteg in der Skin-Koje (Podeste „SchauSockel“ aus server/Halle.luau): drei Roboter drehen sich dort langsam und wechseln reihum ihren Skin und ihre Aura
type Schau = { sockel: BasePart, figur: Model, wurzel: BasePart, bis: number, dreh: number, mass: number }
G.schau = {} :: { Schau }
G.SCHAUZEIT = 11 -- so lange zeigt ein Podest denselben Skin
G.SCHAUSKINS = {} :: { number } -- nur seltene mit Muster und Anbauten
for i, s: any in D.SKINS do
	local r = F.skinSelten(i - 1)
	if s.c1 and (r == "e" or r == "l" or r == "m" or s.bp) then table.insert(G.SCHAUSKINS, i - 1) end
end
local schauNr = math.random(100)
local function schauWeg()
	for _, s in G.schau do Takt.abreissen(s.figur, 60, function() return true end) end
	table.clear(G.schau)
end
local function schauNeu(sockel: BasePart, dreh: number, versatz: number): Schau
	schauNr += 1
	local nr = G.SCHAUSKINS[1 + (schauNr * 7) % #G.SCHAUSKINS]
	local s: any = D.SKINS[nr + 1]
	local aura = 1 + (schauNr * 7) % #Zier.AUREN -- in Siebenerschritten: Nebeneinander stehen so verschiedene Seltenheiten, und jede kommt einmal dran
	local gross = if sockel:GetAttribute("Nr") == 2 then 1.35 else 1.15
	local f = Bau.roboter({ name = "Besucher", farbe = Bau.farbe(s.c1), akzent = Color3.fromRGB(255, 90, 220), arm = Bau.farbe(s.arm or s.c2), skin = nr, aura = aura, mass = gross })
	local hum = f:FindFirstChildOfClass("Humanoid")
	if hum then hum:Destroy() end
	for _, t in f:GetDescendants() do
		if t:IsA("BasePart") then t.CanCollide, t.CanQuery, t.CanTouch = false, false, false end
	end
	local wurzel = f.PrimaryPart :: BasePart
	wurzel.Anchored = true
	f:PivotTo(CFrame.new(sockel.Position + Vector3.new(0, 0.08 + 2.3 * gross, 0)) * CFrame.Angles(0, dreh, 0))
	f.Parent = workspace
	return { sockel = sockel, figur = f, wurzel = wurzel, bis = os.clock() + G.SCHAUZEIT + versatz, dreh = dreh, mass = gross }
end
local function schauBild(dt: number, t: number)
	for i, s in G.schau do
		if t >= s.bis then
			s.figur:Destroy()
			G.schau[i] = schauNeu(s.sockel, s.dreh, 0)
			Regung.geste(G.schau[i].figur, SCHAU[math.random(#SCHAU)], true)
		else
			s.dreh += dt * 0.55
			s.wurzel.CFrame = CFrame.new(s.sockel.Position + Vector3.new(0, 0.08 + 2.3 * s.mass, 0)) * CFrame.Angles(0, s.dreh, 0)
		end
	end
end
local function schauPruefen(jetzt: Instance?, an: boolean)
	if not jetzt or not an then
		if #G.schau > 0 then schauWeg() end
		return
	end
	if #G.schau > 0 and not G.schau[1].sockel.Parent then schauWeg() end
	for _, k in jetzt:GetChildren() do -- einer je Durchgang: kein Ruckler
		if k.Name == "SchauSockel" and k:IsA("BasePart") then
			local da = false
			for _, s in G.schau do da = da or s.sockel == k end
			if not da then
				local nr = tonumber(k:GetAttribute("Nr")) or 1
				table.insert(G.schau, schauNeu(k, nr * 2.1, (nr - 1) * G.SCHAUZEIT / 3))
				return
			end
		end
	end
end

local pruefAb = 0
function G.bild(dt: number)
	local t = os.clock()
	if t >= pruefAb then
		pruefAb = t + 0.5
		local jetzt = workspace:FindFirstChild("Lobby")
		if jetzt ~= halle then
			alleWeg()
			halle = jetzt
		end
		local boden = jetzt and jetzt:FindFirstChild("Boden")
		local soll = if not boden then 0 elseif Leistung.stufe >= 3 then 5 elseif Leistung.stufe == 2 then 3 else 0
		if boden and boden:IsA("BasePart") then mitte = Vector3.new(boden.Position.X, boden.Position.Y + boden.Size.X / 2, boden.Position.Z) + HM.PLATZ end
		-- Die Halle steht auch, wenn im Match ein Untätiger dort wartet: Wer weit weg kämpft, baut und bewegt keine Besucher
		local cam = workspace.CurrentCamera
		if not cam or (cam.CFrame.Position - mitte).Magnitude > 300 then soll = 0 end
		schauPruefen(jetzt, soll > 0)
		if #G.liste > soll then
			alleWeg()
		elseif #G.liste < soll then
			neuer(#G.liste + 1) -- einer je halbe Sekunde: kein Ruckler beim Aufbau der Halle
		end
	end
	for _, g in G.liste do schritt(g, dt) end
	schauBild(dt, t)
end

function G.start()
	RunService.PreSimulation:Connect(G.bild)
end

return G
