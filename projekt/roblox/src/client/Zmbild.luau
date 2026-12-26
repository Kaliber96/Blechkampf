--!strict
-- Zombies, nur Bild: Zündkreise am Boden (Zünder und Kettenzünder), Reparatur-Welle des Flickers, Druckwelle des Ersatz-Akkus, die Karte zwischen den Wellen
-- („Nächste Welle in …“ mit dem Knopf BEREIT) und die kleine Feier bei Meilensteinen. Alle Zahlen kommen vom Server (Zombies.luau).
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local RS = game:GetService("ReplicatedStorage")
local Netz = require(RS.Shared.Netz)
local Text = require(script.Parent.Text)
local Glas = require(script.Parent.Glas)
local Ton = require(script.Parent.Ton)
local Ansage = require(script.Parent.Ansage)
local Hud = require(script.Parent.Hud)
local Leistung = require(script.Parent.Leistung)
local Laden = require(RS.Shared.ZmLaden)

local B = {}
local WEISS, TINTE = Color3.fromRGB(244, 248, 255), Color3.fromRGB(24, 16, 12)
local GLUT, GRUEN, STROM = Color3.fromRGB(255, 96, 32), Color3.fromRGB(80, 232, 160), Color3.fromRGB(127, 231, 255)
local GOLD = Color3.fromRGB(255, 200, 60)
local WEG = CFrame.new(0, -500, 0)
local LIEGT = CFrame.Angles(0, 0, math.pi / 2)

local function neu(klasse: string, e: { [string]: any }, eltern: Instance?): any
	local i: any = Instance.new(klasse)
	for k, v in e do i[k] = v end
	if eltern then i.Parent = eltern end
	return i
end
local function scheibe(name: string, farbe: Color3, durch: number): Part
	return neu("Part", { Name = name, Shape = Enum.PartType.Cylinder, Material = Enum.Material.Neon, Color = farbe, Transparency = durch, Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false,
		CastShadow = false, Size = Vector3.new(0.1, 1, 1), CFrame = WEG }, workspace:FindFirstChild("Effekte") or workspace)
end

-- ---------- Kreise am Boden ----------
-- Zündkreis: weißer Rand (Form), glutrote Fläche, darin ein dunkler Kern, der bis zum Knall wächst. Hell gegen Dunkel: lesbar auch ohne Rot und Grün zu unterscheiden
-- und auf jeder Grafikstufe. Undurchsichtig: Übereinanderliegende halb durchsichtige Scheiben malt Roblox sonst in wechselnder Reihenfolge. Zehn aus dem Vorrat; mehr Zünder sind nie zugleich scharf, sonst wird der älteste Kreis neu verwendet.
type Kreis = { rand: Part, flaeche: Part, kern: Part, von: number, bis: number, r: number, ort: Vector3 }
local ZAHL = 10
local kreise: { Kreis } = {}
local nr = 0
function B.zuenden(ort: Vector3, r: number, sek: number)
	nr = nr % ZAHL + 1
	local k = kreise[nr]
	if not k or not k.rand.Parent or not k.flaeche.Parent or not k.kern.Parent then
		k = { rand = scheibe("Zuendrand", WEISS, 0), flaeche = scheibe("Zuendkreis", GLUT, 0), kern = scheibe("Zuendkern", TINTE, 0), von = 0, bis = 0, r = r, ort = ort }
		k.kern.Material = Enum.Material.SmoothPlastic
		kreise[nr] = k
	end
	k.von, k.bis, k.r, k.ort = os.clock(), os.clock() + sek, r, ort
	k.rand.Size = Vector3.new(0.08, r * 2, r * 2)
	k.rand.CFrame = CFrame.new(ort + Vector3.new(0, 0.08, 0)) * LIEGT
	k.flaeche.Size = Vector3.new(0.08, r * 2 - 0.9, r * 2 - 0.9)
	k.flaeche.CFrame = CFrame.new(ort + Vector3.new(0, 0.16, 0)) * LIEGT
	Ton.ton("rk_alarm", 1.7, 0.25, ort, 60)
end

-- Welle, die nach außen läuft und verblasst (Flicker, Ersatz-Akku): vier aus dem Vorrat
type Welle = { teil: Part, von: number, sek: number, r: number, ort: Vector3 }
local wellen: { Welle } = {}
local wellenNr = 0
function B.welle(ort: Vector3, r: number, farbe: Color3, sek: number)
	wellenNr = wellenNr % 4 + 1
	local w = wellen[wellenNr]
	if not w or not w.teil.Parent then
		w = { teil = scheibe("Zmwelle", farbe, 0.4), von = 0, sek = 0, r = r, ort = ort }
		wellen[wellenNr] = w
	end
	w.teil.Color = farbe
	w.von, w.sek, w.r, w.ort = os.clock(), sek, r, ort
end

local function kreisBild()
	local jetzt = os.clock()
	for _, k in kreise do
		if k.bis <= 0 then continue end
		if jetzt >= k.bis then
			k.bis = 0
			k.rand.CFrame, k.flaeche.CFrame, k.kern.CFrame = WEG, WEG, WEG
		else
			local d = (k.r * 2 - 0.9) * math.clamp((jetzt - k.von) / (k.bis - k.von), 0.02, 1)
			k.kern.Size = Vector3.new(0.08, d, d)
			k.kern.CFrame = CFrame.new(k.ort + Vector3.new(0, 0.24, 0)) * LIEGT
		end
	end
	for _, w in wellen do
		if w.sek <= 0 then continue end
		local t = (jetzt - w.von) / w.sek
		if t >= 1 then
			w.sek = 0
			w.teil.CFrame = WEG
		else
			local d = math.max(0.5, w.r * 2 * (1 - (1 - t) ^ 2))
			w.teil.Size = Vector3.new(0.1, d, d)
			w.teil.CFrame = CFrame.new(w.ort + Vector3.new(0, 0.14, 0)) * LIEGT
			w.teil.Transparency = 0.4 + 0.6 * t
		end
	end
end

-- ---------- Karte zwischen den Wellen ----------
local gui: ScreenGui? = nil
local karte: Frame
local zeileOben: TextLabel
local zeileUnten: TextLabel
local bereit: TextButton
local laden: TextButton
local ladenPuls: UIScale
B.eingabe = nil :: (() -> string)? -- "tastatur" | "pad" | "touch" (Gui.eingabe)
B.bereitDruck = nil :: (() -> ())? -- der Druck auf BEREIT (Main.client)
B.ladenDruck = nil :: (() -> ())? -- der Druck auf SHOP
B.verdeckt = nil :: (() -> boolean)? -- ist das Menü offen? Dann bleibt die Karte weg
local werben = false -- noch nichts gekauft, aber genug Punkte: Der Knopf SHOP pulsiert
local offen = false -- steht die Karte gerade?
function B.kannBereit(): boolean return offen end
-- Am Handy steht die Karte in der Lücke neben MENÜ, sonst in der Mitte
local function karteLegen()
	if not gui then return end
	if Hud.handy then
		local l, r = Hud.frei(68, 116, 2)
		local b = math.min(440, r - l)
		karte.Position, karte.Size = UDim2.fromOffset(math.floor(Hud.mitteIn(l, r, b)), 68), UDim2.fromOffset(b, 48)
	else
		karte.Position, karte.Size = UDim2.new(0.5, 0, 0, 68), UDim2.new(1, -16, 0, 48)
	end
end
table.insert(Hud.beiPlatz, 1, function() if gui and karte.Visible then karteLegen() end end) -- vor den Ansagen: Die weichen ihr aus
local function karteZeigen(an: boolean)
	if not gui then return end
	if an then karteLegen() end
	if karte.Visible == an then return end
	karte.Visible = an
	Hud.pauseKarte = an -- Ansagen und Meldungen rücken darunter
	Hud.toasts()
	Ansage.anordnen()
end
Hud.imWeg.zmKarte = { rang = 2, o = function(): (number?, number, number, number)
	if not gui or not karte.Visible or not Hud.handy then return nil, 0, 0, 0 end
	local m, b = karte.Position.X.Offset, karte.Size.X.Offset
	return m - b / 2, 68, m + b / 2, 116
end }

local function aufbauen(): ScreenGui
	local g: ScreenGui = neu("ScreenGui", { AutoLocalize = false, Name = "Zmkarte", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 4 })
	-- derselbe Platz wie der Lebensbalken der Bosse: Zwischen den Wellen gibt es keinen Boss
	karte = neu("Frame", { Name = "Karte", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 68), Size = UDim2.new(1, -16, 0, 48), Visible = false }, g)
	neu("UISizeConstraint", { MaxSize = Vector2.new(440, 48) }, karte)
	Glas.tafel(karte, 12, GRUEN, 0.3)
	zeileOben = neu("TextLabel", { Name = "Zeit", BackgroundTransparency = 1, Position = UDim2.fromOffset(12, 5), Size = UDim2.new(1, -246, 0, 21), Text = "", TextScaled = true, Font = Enum.Font.GothamBold, TextColor3 = WEISS, TextXAlignment = Enum.TextXAlignment.Left }, karte)
	neu("UITextSizeConstraint", { MaxTextSize = 16, MinTextSize = 9 }, zeileOben)
	zeileUnten = neu("TextLabel", { Name = "Info", BackgroundTransparency = 1, Position = UDim2.fromOffset(12, 26), Size = UDim2.new(1, -246, 0, 16), Text = "", TextScaled = true, Font = Enum.Font.GothamMedium, TextColor3 = Color3.fromRGB(200, 210, 224), TextXAlignment = Enum.TextXAlignment.Left }, karte)
	neu("UITextSizeConstraint", { MaxTextSize = 13, MinTextSize = 8 }, zeileUnten)
	bereit = neu("TextButton", { Name = "Bereit", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -6, 0.5, 0), Size = UDim2.fromOffset(112, 38), Text = "", TextScaled = true, Font = Enum.Font.GothamBold, TextColor3 = Color3.fromRGB(12, 26, 20), BackgroundColor3 = GRUEN, BorderSizePixel = 0 }, karte)
	neu("UICorner", { CornerRadius = UDim.new(0, 9) }, bereit)
	neu("UIPadding", { PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 6) }, bereit)
	neu("UITextSizeConstraint", { MaxTextSize = 15, MinTextSize = 8 }, bereit)
	bereit.Activated:Connect(function()
		if B.bereitDruck then B.bereitDruck() end
	end)
	-- SHOP gleich daneben: Wer den Laden nicht kennt, kommt sonst kaum über Welle 10
	laden = neu("TextButton", { Name = "Laden", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -174, 0.5, 0), Size = UDim2.fromOffset(104, 38), Text = "", TextScaled = true, Font = Enum.Font.GothamBold, TextColor3 = Color3.fromRGB(36, 22, 4), BackgroundColor3 = GOLD, BorderSizePixel = 0 }, karte)
	neu("UICorner", { CornerRadius = UDim.new(0, 9) }, laden)
	neu("UIPadding", { PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 6) }, laden)
	neu("UITextSizeConstraint", { MaxTextSize = 15, MinTextSize = 8 }, laden)
	ladenPuls = neu("UIScale", { Name = "Puls", Scale = 1 }, laden)
	laden.Activated:Connect(function()
		if B.ladenDruck then B.ladenDruck() end
	end)
	g.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	Text.beobachten(g)
	return g
end

local WAS: { [string]: string } = { boss = "Gleich kommt ein Boss", regen = "Gleich: Krabbler-Regen, doppelte Punkte", atem = "Gleich: eine ruhige Welle" }
-- Neuer Stand vom Server (jede Sekunde)
function B.stand(s: any)
	local z = s.zm
	offen = s.modus == "zm" and s.phase == "spiel" and type(z) == "table" and z.pause ~= nil and not s.untaetig
	if not offen then
		karteZeigen(false)
		return
	end
	if not gui then gui = aufbauen() end
	karteZeigen(not (B.verdeckt and B.verdeckt()) and not Ansage.karte.Visible) -- die Startkarte steht an derselben Stelle und geht nach ein paar Sekunden
	local punkte = 0
	for _, e in s.tafel or {} do
		if e.uid == Players.LocalPlayer.UserId then punkte = e.punkte or 0 end
	end
	werben = (s.runde or 0) <= 10 and next(z.stufen or {}) == nil and punkte >= (Laden.preis("kraft", 1) or math.huge)
	zeileOben.Text = "Nächste Welle in " .. z.pause .. " s"
	zeileUnten.Text = if werben then "Du kannst deine Waffe verstärken!" else WAS[z.naechst or ""] or (if (z.best or 0) > 0 then "Bestwert: Welle " .. z.best else "Zeit zum Einkaufen")
	bereit.Active, bereit.AutoButtonColor = not z.ich, not z.ich
	bereit.BackgroundTransparency = if z.ich then 0.55 else 0
	bereit.TextColor3 = if z.ich then WEISS else Color3.fromRGB(12, 26, 20)
	local e = if B.eingabe then B.eingabe() else "tastatur"
	laden.Text = if e == "touch" then "SHOP" elseif e == "pad" then "Steuerkreuz runter = Shop" else "B = Shop"
	bereit.Text = if z.ich or z.bereit > 0 then "Bereit: " .. z.bereit .. " von " .. z.menschen elseif e == "touch" then "BEREIT" elseif e == "pad" then "Y = Bereit" else "E = Bereit"
end

-- ---------- Meilenstein ----------
-- Schnipsel fallen über den oberen Teil des Bildes: 2,4 s, kein Blitzen. „Niedrig“ zeigt nur die Ansage.
local FARBEN = { GOLD, WEISS, GRUEN, STROM, Color3.fromRGB(255, 130, 70) }
local schnipsel: { { f: Frame, x: number, vx: number, vy: number, dreh: number } } = {}
local schnipselVon = -99
function B.feier(r: number, lohn: string?)
	Ansage.sagen("WELLE " .. r .. " GESCHAFFT", if lohn then "Belohnung: " .. lohn else nil, Color3.fromRGB(255, 200, 60), "medaille", 1)
	if Leistung.stufe <= 1 then return end
	if not gui then gui = aufbauen() end
	for _, s in schnipsel do s.f:Destroy() end
	table.clear(schnipsel)
	schnipselVon = os.clock()
	for i = 1, if Leistung.stufe >= 3 then 36 else 20 do
		local f: Frame = neu("Frame", { Name = "Schnipsel", BackgroundColor3 = FARBEN[i % #FARBEN + 1], BorderSizePixel = 0, Size = UDim2.fromOffset(math.random(6, 11), math.random(9, 16)), Position = UDim2.fromScale(0.5, 0.2), AnchorPoint = Vector2.new(0.5, 0.5), ZIndex = 1 }, gui)
		table.insert(schnipsel, { f = f, x = 0.5, vx = (math.random() - 0.5) * 0.75, vy = -0.25 - math.random() * 0.4, dreh = math.random(-400, 400) })
	end
end
local function schnipselBild()
	if #schnipsel == 0 then return end
	local t = os.clock() - schnipselVon
	if t > 2.4 then
		for _, s in schnipsel do s.f:Destroy() end
		table.clear(schnipsel)
		return
	end
	for _, s in schnipsel do
		s.f.Position = UDim2.fromScale(s.x + s.vx * t, 0.24 + s.vy * t + 0.42 * t * t)
		s.f.Rotation = s.dreh * t
		s.f.BackgroundTransparency = math.clamp((t - 1.7) / 0.7, 0, 1)
	end
end

function B.start()
	Netz.holen("Effekt").OnClientEvent:Connect(function(art: any, e: any)
		if type(e) ~= "table" then return end
		if art == "zmMeile" then
			B.feier(tonumber(e.r) or 0, if type(e.lohn) == "string" then e.lohn else nil)
			return
		end
		if typeof(e.pos) ~= "Vector3" then return end
		local r = math.clamp(tonumber(e.r) or 9, 1, 40)
		if art == "zmZuend" then
			B.zuenden(e.pos, r, math.clamp(tonumber(e.sek) or 0.7, 0.2, 5))
		elseif art == "zmPuls" then
			B.welle(e.pos, r, GRUEN, 0.7)
			Ton.ton("geladen", 1.5, 0.3, e.pos, 60)
		elseif art == "zmAkku" then
			B.welle(e.pos, r, STROM, 0.6)
			Ton.ton("schild", 0.7, 0.7, e.pos, 90)
		end
	end)
	RunService:BindToRenderStep("BlechduellZm", Enum.RenderPriority.Last.Value, function()
		kreisBild()
		schnipselBild()
		if gui and karte.Visible then
			if B.verdeckt and B.verdeckt() then karteZeigen(false) end -- das Menü ging gerade auf
			ladenPuls.Scale = if werben then 1.04 + 0.05 * math.sin(os.clock() * 5) else 1
		end
	end)
end

return B
