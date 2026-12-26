--!strict
-- Granaten auf dem Rechner des Spielers: Taste halten zeigt den Bogen, loslassen wirft. Der Server bekommt nur die Richtung und rechnet Bahn und Wirkung selbst (server/Granaten.luau).
-- Der Bogen hier kommt aus derselben Rechnung (ZmWaren.flug) und aus derselben Karte, darum landet die Granate dort, wo der Kreis liegt.
-- Dazu alles, was man von Granaten sieht und hört: Flug, Kälte, Feuer, Magnet und eingefrorene Zombies.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local RS = game:GetService("ReplicatedStorage")
local W = require(RS.Shared.ZmWaren)
local Mo = require(RS.Shared.ZmMoebel)
local Netz = require(RS.Shared.Netz)
local Ton = require(script.Parent.Ton)
local Leistung = require(script.Parent.Leistung)
local Zmbild = require(script.Parent.Zmbild)
local Orte = require(script.Parent.ZmOrte)

local B = {}
local spieler = Players.LocalPlayer
B.zielt = false
B.explosion = nil :: ((Vector3, number) -> ())? -- Main.client: Waffe.explosion
B.feuer = nil :: ((Vector3, number, number) -> ())? -- Main.client: Waffe.brandfeld
B.darf = nil :: (() -> boolean)? -- im Spiel, kein Menü offen?
local WEG = CFrame.new(0, -500, 0)

local function neu(klasse: string, e: { [string]: any }, eltern: Instance?): any
	local i: any = Instance.new(klasse)
	for k, v in e do i[k] = v end
	if eltern then i.Parent = eltern end
	return i
end
local function ordner(): Instance return workspace:FindFirstChild("Effekte") or workspace end
local function luft(name: string, e: { [string]: any }): Part
	local p: Part = neu("Part", { Name = name, Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false, CFrame = WEG })
	for k, v in e do (p :: any)[k] = v end
	p.Parent = ordner()
	return p
end
local function auge(): Vector3?
	local f = spieler.Character
	local w, h = f and f:FindFirstChild("HumanoidRootPart"), f and f:FindFirstChildOfClass("Humanoid")
	return if w and w:IsA("BasePart") and h and h.Health > 0 then w.Position + Vector3.new(0, 1.45, 0) else nil
end

-- ---------- Bogen ----------
local punkte: { Part } = {}
local kreis: Part? = nil
local function bogenWeg()
	for _, p in punkte do p.CFrame = WEG end
	if kreis then kreis.CFrame = WEG end
end
local function strahl(p: Vector3, weg: Vector3): (Vector3?, Vector3?)
	local nur = Orte.kartenStrahl()
	local t = if nur then workspace:Raycast(p, weg, nur) else nil
	if t then return t.Position, t.Normal end
	return nil, nil
end
function B.bahn(): ({ Vector3 }?, W.Granate?)
	local von, cam = auge(), workspace.CurrentCamera
	local art = Orte.vorrat()
	local g = W.GRANATE[art]
	if not von or not cam or not g then return nil, nil end
	return W.flug(von, cam.CFrame.LookVector, g, strahl), g
end
local PUNKTE = 22
local function bogen()
	local l, g = B.bahn()
	if not l or not g then
		bogenWeg()
		return
	end
	local n = if Leistung.stufe <= 1 then 12 else PUNKTE
	for i = 1, PUNKTE do
		local p = punkte[i]
		if not p or not p.Parent then
			p = luft("Wurfpunkt", { Shape = Enum.PartType.Ball, Material = Enum.Material.Neon, Size = Vector3.new(0.22, 0.22, 0.22) })
			punkte[i] = p
		end
		if i > n then
			p.CFrame = WEG
			continue
		end
		local f = 1 + (#l - 1) * i / n
		local a = math.min(math.floor(f), #l - 1)
		p.Color = g.farbe
		p.CFrame = CFrame.new(l[a]:Lerp(l[a + 1], f - a))
	end
	local k = kreis
	if not k or not k.Parent then
		k = luft("Wurfkreis", { Shape = Enum.PartType.Cylinder, Material = Enum.Material.Neon, Transparency = 0.72 })
		kreis = k
	end
	local ende = l[#l]
	local boden = strahl(ende, Vector3.new(0, -8, 0)) or ende
	local t = k :: Part
	t.Color = g.farbe
	t.Size = Vector3.new(0.08, g.r * 2, g.r * 2)
	t.CFrame = CFrame.new(boden + Vector3.new(0, 0.1, 0)) * CFrame.Angles(0, 0, math.pi / 2)
end

-- ---------- Taste ----------
local letzter = -9
function B.halten() -- Taste gedrückt
	if B.zielt or (B.darf and not B.darf()) or not auge() then return end
	local art, n = Orte.vorrat()
	if not W.GRANATE[art] then return end
	if n <= 0 then
		Ton.ton("leer", 1, 0.5)
		return
	end
	B.zielt = true
end
function B.lassen() -- losgelassen: werfen
	if not B.zielt then return end
	B.zielt = false
	bogenWeg()
	local cam = workspace.CurrentCamera
	local art, n = Orte.vorrat()
	if not cam or n <= 0 or (B.darf and not B.darf()) or not auge() or os.clock() - letzter < W.WURF_PAUSE then return end
	letzter = os.clock()
	Orte.vorratSetzen(art, n - 1)
	Netz.holen("Aktion"):FireServer("zmWurf", cam.CFrame.LookVector)
	Ton.ton("rk_klack", 1.7, 0.4)
end
function B.abbrechen()
	B.zielt = false
	bogenWeg()
end

-- ---------- Flug ----------
type Flug = { m: Model, l: { Vector3 }, von: number }
local fluege: { Flug } = {}
local function fliegen(art: string, l: { Vector3 })
	if not W.GRANATE[art] or #l < 2 then return end
	local m = Mo.bild("granate", art)
	m.Name = "Granate"
	m:ScaleTo(0.62)
	m.Parent = ordner()
	table.insert(fluege, { m = m, l = l, von = os.clock() })
end

-- ---------- Wirkung ----------
local zeitlich: { { t: Instance, bis: number, tun: ((number) -> ())? } } = {}
local function kurz(t: Instance, sek: number, tun: ((number) -> ())?) table.insert(zeitlich, { t = t, bis = os.clock() + sek, tun = tun }) end
local function kaelte(pos: Vector3, r: number, sek: number)
	Zmbild.welle(pos + Vector3.new(0, 0.1, 0), r, Color3.fromRGB(190, 240, 255), 0.5)
	Ton.ton("schild", 1.5, 0.9, pos, 90)
	Ton.ton("rk_dampf", 1.5, 0.5, pos, 70)
	-- Eiszacken schießen aus dem Boden und schmelzen
	local n = if Leistung.stufe <= 1 then 6 elseif Leistung.stufe == 2 then 12 else 20
	for i = 1, n do
		local w, d = i * 2.4, r * math.sqrt(i / n) * 0.9
		local boden = strahl(pos + Vector3.new(math.cos(w) * d, 1.5, math.sin(w) * d), Vector3.new(0, -5, 0))
		if not boden then continue end
		local h = 1.2 + (i * 7 % 5) * 0.45
		local lage = CFrame.new(boden) * CFrame.Angles(math.sin(i) * 0.3, w, math.cos(i * 2) * 0.3)
		local p = luft("Eiszacke", { Material = Enum.Material.Ice, Color = Color3.fromRGB(190, 236, 255), Transparency = 0.15, Size = Vector3.new(0.7, h, 0.7) })
		kurz(p, sek, function(rest)
			local f = math.clamp((sek - rest) / 0.15, 0, 1) * math.clamp(rest / 1, 0, 1)
			p.CFrame = lage * CFrame.new(0, h * (f - 0.5), 0)
		end)
	end
end
local function magnet(pos: Vector3, sek: number)
	local m = Mo.bild("granate", "magnet")
	m.Name = "Magnet"
	m:ScaleTo(1.1)
	m.Parent = ordner()
	local puls = 0
	Ton.ton("rk_emp", 0.8, 0.7, pos, 90)
	kurz(m, sek, function(rest)
		m:PivotTo(CFrame.new(pos + Vector3.new(0, 1.6 + 0.2 * math.sin(rest * 5), 0)) * CFrame.Angles(0, rest * (4 + (sek - rest) * 1.5), 0))
		if rest < sek - puls then
			puls += 1
			Zmbild.welle(pos + Vector3.new(0, 0.1, 0), 9, Color3.fromRGB(178, 92, 255), 0.8)
			Ton.ton("geladen", 0.6 + puls * 0.12, 0.35, pos, 60)
		end
	end)
end
function B.effekt(art: string, e: any)
	if type(e) ~= "table" then return end
	if art == "zmGranate" and type(e.punkte) == "table" then
		fliegen(tostring(e.art), e.punkte)
		if e.id ~= spieler.UserId and typeof(e.punkte[1]) == "Vector3" then Ton.ton("rk_klack", 1.7, 0.3, e.punkte[1], 40) end
	elseif art == "zmVorrat" and type(e.n) == "number" then
		Orte.vorratSetzen(tostring(e.art), e.n)
	elseif art == "zmWirkung" and typeof(e.pos) == "Vector3" and W.GRANATE[e.art] then
		local r, sek = tonumber(e.r) or 10, tonumber(e.sek) or 0
		if e.art == "splitter" then
			if B.explosion then B.explosion(e.pos, r) end
		elseif e.art == "kaelte" then
			kaelte(e.pos, r, sek)
		elseif e.art == "brand" then
			if B.feuer then B.feuer(e.pos, r, sek) end
			Ton.ton("rk_feuer", 1, 0.8, e.pos, 90)
		elseif e.art == "magnet" then
			magnet(e.pos, sek)
		end
	end
end

-- ---------- Eingefrorene Zombies ----------
-- Der Server setzt das Merkmal „Eis“ an die Figur; hier bekommt sie dafür eine Hülle aus Eis (aus dem Vorrat)
local huellen: { [Instance]: Part } = {}
local lager: { Part } = {}
local eisAb = 0
local function eisBild(jetzt: number)
	if jetzt < eisAb then return end
	eisAb = jetzt + 0.15
	for m, h in huellen do
		if not m.Parent or not m:GetAttribute("Eis") then
			h.CFrame = WEG
			table.insert(lager, h)
			huellen[m] = nil
		end
	end
	for _, m in workspace:GetChildren() do
		if not m:IsA("Model") or not m:GetAttribute("Eis") or huellen[m] then continue end
		local w = m.PrimaryPart
		if not w then continue end
		local h = table.remove(lager)
		if not h or not h.Parent then h = luft("Eishuelle", { Material = Enum.Material.Ice, Color = Color3.fromRGB(196, 238, 255), Transparency = 0.42 }) end
		local p = h :: Part
		p.Size = Vector3.new(2.9, 4.7, 2.7)
		p.CFrame = w.CFrame * CFrame.Angles(0, 0.4, 0)
		huellen[m] = p
	end
end

function B.takt()
	local jetzt = os.clock()
	if B.zielt then
		if (B.darf and not B.darf()) or not auge() then B.abbrechen() else bogen() end
	end
	for i = #fluege, 1, -1 do
		local f = fluege[i]
		local n = (jetzt - f.von) / W.BAHN_TAKT + 1
		if n >= #f.l or not f.m.Parent then
			f.m:Destroy()
			table.remove(fluege, i)
			continue
		end
		local a = math.max(1, math.floor(n))
		f.m:PivotTo(CFrame.new(f.l[a]:Lerp(f.l[a + 1], n - a)) * CFrame.Angles(jetzt * 9, jetzt * 4, 0))
	end
	for i = #zeitlich, 1, -1 do
		local z = zeitlich[i]
		local rest = z.bis - jetzt
		if rest <= 0 or not z.t.Parent then
			z.t:Destroy()
			table.remove(zeitlich, i)
		elseif z.tun then
			z.tun(rest)
		end
	end
	eisBild(jetzt)
end
function B.zahlen(): (number, number) return #fluege, #zeitlich end -- (für die Prüfungen)

function B.start()
	Netz.holen("Effekt").OnClientEvent:Connect(B.effekt)
	RunService:BindToRenderStep("BlechduellWurf", Enum.RenderPriority.Last.Value, B.takt)
end

return B
