--!strict
-- Zombies: Minimap. Klein in einer Ecke: der Ausschnitt um einen herum auf der eigenen Etage. Groß (Taste N, Steuerkreuz rechts, am Handy antippen): die ganze Etage
-- mit Raumnamen, dort lassen sich auch die anderen Etagen ansehen. Räume und Türen kommen aus shared/ZmKarte.luau, die Kaufstellen aus ZmOrte.plaetze.
-- Norden (−z) ist immer oben: Die Karte dreht sich nicht mit, so bleibt ein Raum immer an derselben Stelle. Wohin man schaut, zeigt der Lichtkegel am eigenen Punkt.
-- (Außerdem schneidet Roblox gedrehte Rahmen am Rand nicht ab.)
-- Flüssig: Jede Etage wird einmal gebaut. Danach bewegen sich nur die Leinwand (ein Rahmen) und die paar Marken, höchstens 15-mal je Sekunde. Die Räume färbt nur um, wer eine
-- Tür öffnet. Hängt über Mehr.luau am Spiel (start, stand, effekt, taste, bild).
-- Einstellungen im Spielstand (Spielstand.luau, „ein“): mk = an/aus, mg = Größe (0 normal, 1 groß, 2 klein), mp = Stelle (0 = wo das Spiel sie hinlegt, sonst siehe M.packen).
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local UIS = game:GetService("UserInputService")
local Netz = require(RS.Shared.Netz)
local Glas = require(script.Parent.Glas)
local Text = require(script.Parent.Text)
local Hud = require(script.Parent.Hud)
local Ansage = require(script.Parent.Ansage)
local ZmOrte = require(script.Parent.ZmOrte)
local Hub = require(RS.Shared.Hubschrauber)

local M = {}
local WEISS, DUNKEL = Color3.fromRGB(244, 248, 255), Color3.fromRGB(12, 16, 26)
local ROT, GOLD, STROM = Glas.AKZENT, Color3.fromRGB(255, 200, 60), Color3.fromRGB(255, 232, 70)
local OFFEN, ZU, HIER = Color3.fromRGB(92, 108, 146), Color3.fromRGB(34, 40, 56), Color3.fromRGB(128, 148, 192)
local TUER, HINAUF, HINUNTER = Color3.fromRGB(255, 120, 60), Color3.fromRGB(150, 226, 255), Color3.fromRGB(255, 196, 130)
local ORANGE, GRUEN = Color3.fromRGB(255, 160, 60), Color3.fromRGB(80, 232, 160)
local FETT = Enum.Font.GothamBold
local TAKT = 1 / 15
local FUSS = 2.35 -- so hoch liegt die Mitte einer Figur über dem Boden
local WECHSEL = 5 -- so weit unter dem oberen Boden zählt man auf der Treppe schon (und noch) zur oberen Etage
local spieler = Players.LocalPlayer

local function neu(klasse: string, e: { [string]: any }, eltern: Instance?): any
	local i: any = Instance.new(klasse)
	for k, v in e do i[k] = v end
	if eltern then i.Parent = eltern end
	return i
end
local function flaeche(eltern: Instance, name: string, farbe: Color3, durch: number, pos: UDim2, groesse: UDim2, z: number): Frame
	return neu("Frame", { Name = name, BackgroundColor3 = farbe, BackgroundTransparency = durch, BorderSizePixel = 0, Position = pos, Size = groesse, ZIndex = z }, eltern)
end
local function schrift(eltern: Instance, name: string, gross: number, farbe: Color3, e: { [string]: any }): TextLabel
	local l: any = neu("TextLabel", { Name = name, BackgroundTransparency = 1, Text = "", Font = FETT, TextColor3 = farbe, TextScaled = true, TextStrokeTransparency = 0.5 })
	for k, v in e do l[k] = v end
	neu("UITextSizeConstraint", { MaxTextSize = gross, MinTextSize = math.min(gross, 7) }, l)
	l.Parent = eltern
	return l
end
local function rund(i: Instance, r: number?) neu("UICorner", { CornerRadius = if r then UDim.new(0, r) else UDim.new(1, 0) }, i) end
local function setz(l: TextLabel, t: string)
	if l.Text ~= t and l:GetAttribute("TextDe") ~= t then l.Text = t end
end

-- ---------- Rechnen (ohne Bild, auch für die Prüfungen) ----------
local karte: any = nil -- ZmKarte; fehlt sie, gibt es hier nichts zu tun
local EBENEN: { number } = {} -- von unten nach oben
local x0: number, z0: number, BREIT: number, TIEF: number = 0, 0, 1, 1
do
	local m = RS.Shared:FindFirstChild("ZmKarte")
	if m then
		karte = (require :: any)(m)
		local da: { [number]: boolean } = {}
		local a0: { number }, a1: { number } = { math.huge, math.huge }, { -math.huge, -math.huge }
		for _, r in karte.RAEUME do
			if not da[r.ebene] then
				da[r.ebene] = true
				table.insert(EBENEN, r.ebene)
			end
			a0 = { math.min(a0[1], r.x0), math.min(a0[2], r.z0) }
			a1 = { math.max(a1[1], r.x1), math.max(a1[2], r.z1) }
		end
		table.sort(EBENEN)
		x0, z0, BREIT, TIEF = a0[1], a0[2], a1[1] - a0[1], a1[2] - a0[2]
	end
end
M.EBENEN = EBENEN
function M.name(e: number): string return if e == -1 then "Keller" elseif e == 0 then "Erdgeschoss" elseif e == 1 then "1. Stock" elseif e == 2 then "2. Stock" else e .. ". Stock" end
-- Welche Etage? fuss = Höhe der Füße; alt = die bisherige (kurz vor der Grenze bleibt es dabei, sonst flackerte die Karte auf der Treppe)
function M.etage(fuss: number, alt: number?): number
	local e = EBENEN[1]
	for _, x in EBENEN do
		if fuss >= karte.HOEHE[x] - WECHSEL + (if alt == nil then 0 elseif alt >= x then -1 else 1) then e = x end
	end
	return e
end
local function ebeneBei(y: number): number
	for _, e in EBENEN do if math.abs(karte.HOEHE[e] - y) < 1 then return e end end
	return 0
end
function M.raum(pos: Vector3, e: number): string?
	for id, r in karte.RAEUME do
		if r.ebene == e and pos.X >= r.x0 and pos.X <= r.x1 and pos.Z >= r.z0 and pos.Z <= r.z1 then return id end
	end
	return nil
end
-- Räume und Treppen, in die man vom Start aus schon kommt
function M.erreichbar(offen: { [string]: boolean }): { [string]: boolean }
	local nach: { [string]: { string } } = {}
	local function kante(a: string, b: string)
		nach[a] = nach[a] or {}
		table.insert(nach[a], b)
	end
	for _, l in { karte.TUEREN, karte.DURCHGAENGE } do
		for _, t in l do
			if t.art == "frei" or offen[t.id] then
				kante(t.a, t.b)
				kante(t.b, t.a)
			end
		end
	end
	local da: { [string]: boolean }, reihe: { string } = {}, {}
	for id, r in karte.RAEUME do
		if r.start then
			da[id] = true
			table.insert(reihe, id)
		end
	end
	while #reihe > 0 do
		for _, b in nach[table.remove(reihe) :: string] or {} do
			if not da[b] then
				da[b] = true
				table.insert(reihe, b)
			end
		end
	end
	return da
end
-- Die Stelle als eine Zahl: 0 = von selbst, sonst 1 + x·1001 + y. x und y in Tausendsteln des freien Wegs (0 = ganz links/oben, 1000 = ganz rechts/unten):
-- So liegt die Karte auf jedem Bildschirm und auch nach dem Drehen des Handys ganz im Bild.
M.HOECHSTENS = 1 + 1000 * 1001 + 1000
function M.packen(fx: number, fy: number): number
	return 1 + math.floor(math.clamp(fx, 0, 1) * 1000 + 0.5) * 1001 + math.floor(math.clamp(fy, 0, 1) * 1000 + 0.5)
end
function M.auspacken(n: number): (number?, number?)
	if n ~= n or n < 1 or n > M.HOECHSTENS then return nil, nil end
	n = math.floor(n) - 1
	return n // 1001 / 1000, n % 1001 / 1000
end
-- Der freie Platz, der dem Wunsch am nächsten ist. zu = belegte Rechtecke { links, oben, rechts, unten }; ist es überall eng, wird die Karte kleiner.
-- Niedriger als mindest wird sie nur, wenn sie sonst nirgends hinpasst
local RAND, LUFT = 8, 4
function M.legen(b: number, h: number, breit: number, hoch: number, fx: number, fy: number, zu: { { number } }, mindest: number): (number?, number, number, number)
	local bx: number?, by, bb, bh, best = nil, 0, 0, 0, math.huge
	for stufe = 0, 11 do
		local f = 1 - stufe * 0.05
		local strafe = stufe * 30 -- lieber ein Stück weiter weg als winzig
		if strafe >= best or (bx and hoch * f < mindest) then break end
		local w, v = math.floor(math.min(breit * f, b - 2 * RAND)), math.floor(math.min(hoch * f, h - 2 * RAND))
		local rx, ry = b - w - RAND, h - v - RAND
		local wx, wy = RAND + fx * (rx - RAND), RAND + fy * (ry - RAND)
		local xs, ys = { wx, RAND, rx }, { wy, RAND, ry }
		for _, o in zu do
			table.insert(xs, o[1] - w - LUFT)
			table.insert(xs, o[3] + LUFT)
			table.insert(ys, o[2] - v - LUFT)
			table.insert(ys, o[4] + LUFT)
		end
		for _, x in xs do
			if x < RAND - 0.01 or x > rx + 0.01 then continue end
			for _, y in ys do
				if y < RAND - 0.01 or y > ry + 0.01 then continue end
				local d = math.sqrt((x - wx) ^ 2 + (y - wy) ^ 2) + strafe
				if d >= best then continue end
				local frei = true
				for _, o in zu do
					if x < o[3] + LUFT - 0.01 and x + w > o[1] - LUFT + 0.01 and y < o[4] + LUFT - 0.01 and y + v > o[2] - LUFT + 0.01 then
						frei = false
						break
					end
				end
				if frei then bx, by, bb, bh, best = x, y, w, v, d end
			end
		end
	end
	return bx, by, bb, bh
end

-- ---------- Zustand ----------
local G: any = nil -- Gui
local ein = { mk = 1, mg = 0, mp = 0 }
local profilVon: any = nil
local ganz: any = nil -- letzter Stand
local kauf: any = nil -- s.zm.kauf
local offen: { [string]: boolean } = {}
local offenKey = "?"
local da: { [string]: boolean } = {} -- erreichbar
local gui: ScreenGui? = nil -- die kleine Karte
local dach: ScreenGui -- große Karte und Verschieben
local klein: TextButton
local fenster: Frame -- Ausschnitt der kleinen Karte
local kopf: TextLabel
local ortL: TextLabel
local tasteL: TextLabel
local tafel: Frame -- die große Karte
local grossFenster: Frame
local reiter: { [number]: TextButton } = {}
local hinweisL: TextLabel
local legende: Frame
local etagenL: TextLabel
local mausFrei: TextButton
local leinwand: Frame -- die ganze Karte; liegt im kleinen oder im großen Fenster
local marken: Frame
type Stock = { f: Frame, raeume: { [string]: Frame }, stufen: { [string]: { Frame } }, tueren: { [string]: Frame }, namen: Frame, orte: Frame, wohin: { TextLabel }, strom: { Frame } }
local stoecke: { [number]: Stock } = {}
local kiste: Frame
local hier: Frame, kegel: UIGradient, licht: Frame, nase: Frame -- man selbst
type Marke = { f: Frame, rand: UIStroke, tag: TextLabel, name: TextLabel, key: string }
local leute: { Marke } = {}
local boese: { Marke } = {}
local bosse: { Model } = {}
M.gross, M.schiebt = false, false
M.etageJetzt, M.gezeigt = 0, 0 -- wo man steht, was zu sehen ist
local wahl: number? = nil -- große Karte: selbst gewählte Etage
local hierRaum: string? = nil
local ausschnitt = { b = 0, h = 0, m = 1 } -- Fenster in Bildpunkten, Bildpunkte je Stud
local ort = { x = 0, y = 0, b = 0, h = 0, da = false } -- wo die kleine Karte liegt
local ortKey = ""

local function touch(): boolean return G ~= nil and G.touch == true end
local function schirm(): (number, number)
	local g = gui
	local a = if g then g.AbsoluteSize else nil
	if a and a.X > 1 then return a.X, a.Y end
	local c = workspace.CurrentCamera
	local v = if c then c.ViewportSize else nil
	if v and v.X > 1 then return v.X, v.Y end
	return 1280, 720
end

-- ---------- Karte zeichnen ----------
local function px(x: number): number return (x - x0) / BREIT end
local function pz(z: number): number return (z - z0) / TIEF end
-- Punkte der Kaufstellen: Farbe je Art, dazu das Wort für die Legende. Was hier nicht steht (Fallen, Geschütz, Schnellbahn …), ist grau
local GERAET = Color3.fromRGB(168, 178, 198)
local ARTEN: { { any } } = {
	{ "waffe", WEISS, "Waffen" }, { "automat", Color3.fromRGB(90, 190, 255), "Perks" }, { "werkbank", Color3.fromRGB(255, 160, 60), "Werkbank" }, { "ruestung", Color3.fromRGB(120, 235, 170), "Rüstung" },
	{ "granaten", Color3.fromRGB(190, 230, 80), "Granaten" }, { "schmiede", Color3.fromRGB(206, 130, 255), "Schmiede" }, { "strom", STROM, "Hauptschalter" }, { "kiste", GOLD, "Zufallskiste" },
}
local FARBE: { [string]: Color3 } = {}
for _, a in ARTEN do FARBE[a[1]] = a[2] end

local function faerben()
	for _, s in stoecke do
		for id, f in s.raeume do
			local frei = da[id] == true
			f.BackgroundColor3 = if id == hierRaum then HIER elseif frei then OFFEN else ZU
			f.BackgroundTransparency = if frei or id == hierRaum then 0.12 else 0.4
		end
		for id, l in s.stufen do
			for _, f in l do f.BackgroundTransparency = if da[id] then 0 else 0.5 end
		end
		for id, f in s.tueren do
			local auf = offen[id] == true
			f.BackgroundColor3 = if auf then OFFEN else TUER -- offen: Die Wand hat dort eine Lücke in der Farbe des Bodens
			f:SetAttribute("Offen", auf)
		end
	end
end
local function stromBild()
	local an = kauf ~= nil and kauf.strom == true
	for _, s in stoecke do
		for _, f in s.strom do -- solange er aus ist, sieht man ihn schon von Weitem
			local g = if an then 5 else 10
			if f.Size.X.Offset ~= g then f.Size = UDim2.fromOffset(g, g) end
		end
	end
end
local function kisteBild()
	local k = if kauf then kauf.kiste else nil
	local p: any = if k then ZmOrte.plaetze[k.nr] else nil
	local e = if p then ebeneBei(p.pos.Y) else nil
	kiste.Visible = e ~= nil and e == M.gezeigt
	if p then kiste.Position = UDim2.fromScale(px(p.pos.X), pz(p.pos.Z)) end
end
-- Was nur zeitweise da ist, mit seinem Namen auf der großen Karte: Funkgerät und Landeplatz (Flucht), die Versorgungskiste
local gaeste: { [string]: { f: Frame, name: TextLabel } } = {}
local function gast(id: string, wort: string, farbe: Color3, pos: Vector3?)
	local g = gaeste[id]
	if not pos then
		if g then g.f.Visible = false end
		return
	end
	if not g then
		local f = flaeche(leinwand, "Gast_" .. id, farbe, 0, UDim2.new(), UDim2.fromOffset(11, 11), 6)
		f.AnchorPoint = Vector2.new(0.5, 0.5)
		rund(f)
		neu("UIStroke", { Color = DUNKEL, Thickness = 1.5, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, f)
		local n = schrift(f, "Name", 12, farbe, { Text = wort, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 0, -2), Size = UDim2.fromOffset(90, 14), ZIndex = 6 })
		g = { f = f, name = n }
		gaeste[id] = g
	end
	g.f.Position = UDim2.fromScale(px(pos.X), pz(pos.Z))
	g.f.Visible = ebeneBei(pos.Y) == M.gezeigt
	g.name.Visible = M.gross
end
local function gaesteBild()
	local zm = if kauf and ganz then ganz.zm else nil
	local p = if zm and zm.flucht then zm.flucht.p else nil
	gast("funk", "Flucht", ORANGE, if p == "angebot" then Hub.FUNK else nil)
	gast("dach", "Flucht", ORANGE, if p and p ~= "angebot" and p ~= "leer" then Hub.ORT else nil)
	local k = if kauf and kauf.ziele then kauf.ziele.kiste else nil
	gast("abwurf", "Versorgung", GRUEN, if k then k.pos else nil)
end
local function stockBauen(e: number): Stock
	local f = flaeche(leinwand, "Etage" .. e, DUNKEL, 1, UDim2.new(), UDim2.fromScale(1, 1), 1)
	local s: Stock = { f = f, raeume = {}, stufen = {}, tueren = {}, namen = flaeche(f, "Namen", DUNKEL, 1, UDim2.new(), UDim2.fromScale(1, 1), 5), orte = flaeche(f, "Orte", DUNKEL, 1, UDim2.new(), UDim2.fromScale(1, 1), 4), wohin = {}, strom = {} }
	for id, r in karte.RAEUME do
		if r.ebene ~= e then continue end
		local pos, gr = UDim2.fromScale(px(r.x0), pz(r.z0)), UDim2.fromScale((r.x1 - r.x0) / BREIT, (r.z1 - r.z0) / TIEF)
		local z = flaeche(f, "Raum_" .. id, ZU, 0.4, pos, gr, 1)
		neu("UIStroke", { Color = WEISS, Transparency = 0.35, Thickness = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, z)
		s.raeume[id] = z
		schrift(s.namen, "Name_" .. id, 13, WEISS, { Text = r.n, Position = pos + UDim2.fromOffset(3, 3), Size = gr + UDim2.fromOffset(-6, -6), TextWrapped = true })
	end
	-- Treppen: Stufen, die nach oben hin breiter und heller werden. Blau führt von hier hinauf, orange hinunter
	for id, t in karte.TREPPEN do
		local rauf = ebeneBei(t.unten) == e
		if not rauf and ebeneBei(t.oben) ~= e then continue end
		local b, h = (t.x1 - t.x0) / BREIT, (t.z1 - t.z0) / TIEF
		local k = flaeche(f, "Treppe_" .. id, DUNKEL, 0.2, UDim2.fromScale(px(t.x0), pz(t.z0)), UDim2.fromScale(b, h), 2)
		k:SetAttribute("Hinauf", rauf)
		neu("UIStroke", { Color = if rauf then HINAUF else HINUNTER, Transparency = 0.2, Thickness = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, k)
		s.stufen[id] = {}
		for i = 1, 9 do
			local a = if t.auf > 0 then i / 9 else (10 - i) / 9 -- 1 = ganz oben
			local st = flaeche(k, "Stufe", DUNKEL:Lerp(if rauf then HINAUF else HINUNTER, 0.25 + 0.75 * a), 0, UDim2.fromScale(0.5, (i - 0.5) / 9), UDim2.fromScale(0.4 + 0.52 * a, 0.065), 1)
			st.AnchorPoint = Vector2.new(0.5, 0.5)
			table.insert(s.stufen[id], st)
		end
		local w = neu("TextLabel", { Name = "Wohin", BackgroundColor3 = DUNKEL, BackgroundTransparency = 0.15, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(46, 12), ZIndex = 6, Font = FETT, TextColor3 = if rauf then HINAUF else HINUNTER, TextScaled = true }, k)
		neu("UITextSizeConstraint", { MaxTextSize = 10, MinTextSize = 6 }, w)
		rund(w, 4)
		table.insert(s.wohin, w)
	end
	for _, l in { karte.TUEREN, karte.DURCHGAENGE } do
		for _, t in l do
			if ebeneBei(t.pos.Y) ~= e then continue end
			local d = flaeche(f, "Tuer_" .. t.id, OFFEN, 0, UDim2.fromScale(px(t.pos.X), pz(t.pos.Z)), if t.quer then UDim2.new(0, 3, t.breite / TIEF, 0) else UDim2.new(t.breite / BREIT, 0, 0, 3), 3)
			d.AnchorPoint = Vector2.new(0.5, 0.5)
			if t.art ~= "frei" then s.tueren[t.id] = d end
		end
	end
	for _, p in ZmOrte.plaetze :: { any } do
		if p.ware == "" or p.art == "kiste" or ebeneBei(p.pos.Y) ~= e then continue end
		local d = flaeche(if p.art == "strom" then f else s.orte, "Ort_" .. p.art, FARBE[p.art] or GERAET, 0, UDim2.fromScale(px(p.pos.X), pz(p.pos.Z)), UDim2.fromOffset(5, 5), 4)
		d.AnchorPoint = Vector2.new(0.5, 0.5)
		rund(d)
		if p.art == "strom" then
			neu("UIStroke", { Color = DUNKEL, Thickness = 1.5, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, d)
			table.insert(s.strom, d)
		end
	end
	return s
end
-- Klein: an den Treppen steht nur +1 oder −1 (dieselben Zeichen wie bei den Mitspielern), am Handy fehlen die Punkte der Kaufstellen – sonst sähe man vor lauter Zeichen den Raum nicht
local winzig = false
local function gradBild(s: Stock)
	s.namen.Visible = M.gross
	s.orte.Visible = M.gross or not winzig
	for _, w in s.wohin do
		local rauf = (w.Parent :: any):GetAttribute("Hinauf") == true
		setz(w, if M.gross then (if rauf then "Hinauf" else "Hinunter") elseif rauf then "+1" else "−1")
		w.Size = if M.gross then UDim2.fromOffset(46, 12) else UDim2.fromOffset(17, 11)
	end
end
local function stockZeigen(e: number)
	if not stoecke[e] then
		stoecke[e] = stockBauen(e)
		faerben()
		stromBild()
	end
	for x, s in stoecke do
		if s.f.Visible ~= (x == e) then s.f.Visible = x == e end
	end
	gradBild(stoecke[e])
	M.gezeigt = e
	kisteBild()
	gaesteBild()
end

-- ---------- Marken: Spieler und Bosse ----------
local function marke(name: string, eckig: boolean): Marke
	local f = flaeche(marken, name, WEISS, 0, UDim2.new(), UDim2.fromOffset(9, 9), 3)
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.Visible = false
	rund(f, if eckig then 2 else nil)
	local rand: UIStroke = neu("UIStroke", { Color = WEISS, Thickness = 1.5, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, f)
	local tag = schrift(f, "Etage", 11, WEISS, { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(1, 2, 0.5, 0), Size = UDim2.fromOffset(18, 12), TextXAlignment = Enum.TextXAlignment.Left, TextStrokeTransparency = 0.1 })
	tag:SetAttribute("Fest", true)
	local n = schrift(f, "Wer", 12, WEISS, { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 0, -2), Size = UDim2.fromOffset(110, 14), TextStrokeTransparency = 0.1 })
	n:SetAttribute("Fest", true)
	return { f = f, rand = rand, tag = tag, name = n, key = "" }
end
-- unterschied: so viele Etagen über (+) oder unter (−) der gezeigten
local function markeStellen(m: Marke, x: number, y: number, unterschied: number, farbe: Color3, wer: string, liegt: boolean, dick: number)
	local r = dick / 2 + 3
	local rechts = ausschnitt.b - r - (if unterschied ~= 0 then 18 else 0)
	m.f.Position = UDim2.fromOffset(math.floor(math.clamp(x, r, math.max(r, rechts)) + 0.5), math.floor(math.clamp(y, r, ausschnitt.h - r) + 0.5)) -- weiter weg: am Rand in seiner Richtung
	local key = unterschied .. farbe:ToHex() .. wer .. tostring(liegt) .. tostring(M.gross) .. dick
	if key ~= m.key then
		m.key = key
		m.f.Size = UDim2.fromOffset(dick, dick)
		m.f.BackgroundColor3 = if liegt then ROT else farbe
		m.f.BackgroundTransparency = if unterschied == 0 or liegt then 0 else 0.5
		m.rand.Transparency = if unterschied == 0 or liegt then 0 else 0.45
		m.tag.Visible = unterschied ~= 0
		m.tag.Text = if unterschied > 0 then "+" .. unterschied elseif unterschied < 0 then "−" .. -unterschied else ""
		m.name.Visible = M.gross
		m.name.Text = wer
	end
	if liegt then m.rand.Thickness = 2 + 1.5 * math.sin(os.clock() * 6) elseif m.rand.Thickness ~= 1.5 then m.rand.Thickness = 1.5 end -- wer liegt, pulsiert
	if not m.f.Visible then m.f.Visible = true end
end
local function wurzelVon(p: Player): BasePart?
	local c = p.Character
	local w, h = c and c:FindFirstChild("HumanoidRootPart"), c and c:FindFirstChildOfClass("Humanoid")
	return if w and w:IsA("BasePart") and h and h.Health > 0 then w else nil
end
local bossAb = 0
local function markenBild(jetzt: number, mx: number, mz: number, ich: BasePart?, blick: Vector3)
	local m = ausschnitt.m
	local function hin(p: Vector3): (number, number) return ausschnitt.b / 2 + (p.X - mx) * m, ausschnitt.h / 2 + (p.Z - mz) * m end
	hier.Visible = ich ~= nil
	if ich then
		local x, y = hin(ich.Position)
		hier.Position = UDim2.fromOffset(math.floor(x + 0.5), math.floor(y + 0.5))
		local w = math.deg(math.atan2(blick.Z, blick.X))
		if math.abs(kegel.Rotation - w) > 1 then
			kegel.Rotation = w
			nase.Rotation = w
			nase.Position = UDim2.new(0.5, math.cos(math.rad(w)) * 10, 0.5, math.sin(math.rad(w)) * 10)
		end
		local blass = M.gezeigt ~= M.etageJetzt
		if (hier.BackgroundTransparency > 0.3) ~= blass then hier.BackgroundTransparency = if blass then 0.6 else 0 end
	end
	local n = 0
	local function wer(pos: Vector3, name: string, farbe: Color3, liegt: boolean)
		n += 1
		leute[n] = leute[n] or marke("Mitspieler", false)
		local x, y = hin(pos)
		markeStellen(leute[n], x, y, M.etage(pos.Y - FUSS) - M.gezeigt, farbe, name, liegt, if liegt then 13 else 9)
	end
	local liegen: { [number]: boolean } = {}
	for _, g in if kauf then kauf.liegen or {} else {} do
		liegen[g.id] = true
		wer(g.pos, g.name, ROT, true)
	end
	for _, p in Players:GetPlayers() do
		if p == spieler or liegen[p.UserId] then continue end
		local w = wurzelVon(p)
		if not w then continue end
		local farbe = HINAUF
		for _, e in if ganz then ganz.tafel or {} else {} do
			if e.uid == p.UserId and typeof(e.farbe) == "Color3" then farbe = Hud.lesbar(e.farbe) end
		end
		wer(w.Position, p.DisplayName, farbe, false)
	end
	for i = n + 1, #leute do if leute[i].f.Visible then leute[i].f.Visible = false end end
	-- Bosse sieht man, gewöhnliche Zombies nicht: Dutzende Punkte verdeckten die Räume, und das Lauschen nach Schritten wäre überflüssig
	if jetzt >= bossAb then
		bossAb = jetzt + 0.5
		table.clear(bosse)
		if type(workspace:GetAttribute("BossName")) == "string" then
			for _, o in workspace:GetChildren() do
				if o:IsA("Model") and o:GetAttribute("BossNr") ~= nil then table.insert(bosse, o) end
			end
		end
	end
	local b = 0
	for _, o in bosse do
		local w = o:FindFirstChild("HumanoidRootPart") or o.PrimaryPart
		if not o.Parent or not w or not w:IsA("BasePart") then continue end
		b += 1
		boese[b] = boese[b] or marke("Boss", true)
		local x, y = hin(w.Position)
		markeStellen(boese[b], x, y, M.etage(w.Position.Y - FUSS) - M.gezeigt, ROT, "", false, 12)
	end
	for i = b + 1, #boese do if boese[i].f.Visible then boese[i].f.Visible = false end end
end

-- ---------- Wohin mit der kleinen Karte? ----------
local MASSE = { winzig = { 76, 74, 92 }, handy = { 112, 74, 88 }, klein = { 176, 132, 126 }, tablet = { 196, 150, 126 }, pc = { 224, 168, 130 } } -- Breite, Höhe, so viele Studs sieht man in der Höhe
local FAKTOR = { [0] = 1, [1] = 1.35, [2] = 0.76 }
-- Alles, was auf dem Bildschirm einen festen Platz hat. Was kommt und geht (Ansagen, Meldungen, Kaufhinweis), hat am PC die Mitte für sich und weicht am Handy der Karte aus (Hud.imWeg)
function M.hindernisse(b: number, h: number): { { number } }
	local l: { { number } } = {}
	local T = Hud.teile
	local finger = touch()
	local function kasten(o: any, breit: number?)
		if not o or not o.Parent then return end
		local w, v = breit or (o.Size.X.Scale * b + o.Size.X.Offset), o.Size.Y.Scale * h + o.Size.Y.Offset
		local x, y = o.Position.X.Scale * b + o.Position.X.Offset - o.AnchorPoint.X * w, o.Position.Y.Scale * h + o.Position.Y.Offset - o.AnchorPoint.Y * v
		table.insert(l, { x, y, x + w, y + v })
	end
	table.insert(l, { 0, 0, 200, 54 }) -- Knöpfe von Roblox
	kasten(T.leben)
	kasten(T.muni)
	kasten(T.band)
	kasten(T.feed)
	kasten(T.schrott, 230) -- die eigenen Punkte
	if finger then
		for _, n in { "feuer", "zielen", "laden", "ducken", "sprint", "nutzen", "menue", "tafel", "granate" } do kasten(T[n]) end
		if math.min(b, h) > 500 then table.insert(l, { b - 170, h - 210, b - 50, h - 90 }) else table.insert(l, { b - 95, h - 90, b - 25, h - 20 }) end -- Sprungknopf
		table.insert(l, { 0, h * 0.62, b * 0.3, h }) -- der Daumen zum Laufen
	end
	if not Hud.handy then table.insert(l, { 0, 108, 290, 164 }) end -- „Aufgabe geschafft“ (Lohn)
	local pg = spieler:FindFirstChild("PlayerGui")
	local z = pg and pg:FindFirstChild("Zmorte")
	if z then
		for _, n in { "Perks", "Extras", "Granaten" } do
			if n ~= "Granaten" or not finger then kasten(z:FindFirstChild(n)) end
		end
	end
	local halb = math.min(300, b * 0.24)
	table.insert(l, { b / 2 - halb, 0, b / 2 + halb, h }) -- Fadenkreuz, Ansagen, Kaufhinweis
	return l
end
local function fensterMass(b: number, h: number, studs: number)
	ausschnitt.b, ausschnitt.h, ausschnitt.m = b, h, h / studs
	leinwand.Size = UDim2.fromOffset(BREIT * ausschnitt.m, TIEF * ausschnitt.m)
end
local function mass(b: number): { number }
	return if Hud.handy then (if b < 600 then MASSE.winzig else MASSE.handy) elseif touch() then MASSE.tablet elseif Hud.klein then MASSE.klein else MASSE.pc
end
local function kleinMass()
	klein.Position, klein.Size = UDim2.fromOffset(ort.x, ort.y), UDim2.fromOffset(ort.b, ort.h)
	-- oben ein Streifen für die Etage, unten einer für den Raum (am Handy fehlt dafür der Platz): Auf der Karte selbst liegt keine Schrift darüber
	local eng = ort.h < 110
	local oben, unten = if eng then 13 else 18, if eng then 3 else 17
	fenster.Position, fenster.Size = UDim2.fromOffset(3, oben), UDim2.new(1, -6, 1, -oben - unten)
	if not M.gross then fensterMass(ort.b - 6, ort.h - oben - unten, mass((schirm()))[3]) end
	kopf.Size = UDim2.new(1, if touch() then -12 else -30, 0, oben - 2)
	ortL.Size = UDim2.new(1, -12, 0, unten - 2)
	if winzig ~= eng then
		winzig = eng
		for _, s in stoecke do gradBild(s) end
		gaesteBild()
	end
	local k = if eng then 32 else 46
	licht.Size = UDim2.fromOffset(k, k)
	tasteL.Visible = not touch()
	ortL.Visible = not eng
end
local function ortNeu()
	local b, h = schirm()
	local pg = spieler:FindFirstChild("PlayerGui")
	local z = pg and pg:FindFirstChild("Zmorte")
	local perks: any = z and z:FindFirstChild("Perks")
	local key = table.concat({ b, h, ein.mg, ein.mp, tostring(touch()), tostring(Hud.handy), tostring(Hud.klein), tostring(perks and perks.Position), tostring(Hud.teile.feuer ~= nil) }, "|")
	if key == ortKey then return end
	ortKey = key
	local m = mass(b)
	local f = FAKTOR[ein.mg] or 1
	local breit, hoch = m[1] * f, m[2] * f
	if m == MASSE.winzig and f > 1 then -- sonst blieben den Balken zweier Bosse daneben keine lesbaren Namen
		breit, hoch = m[1], m[2]
	elseif m == MASSE.handy and f > 1 then -- in der Höhe ist am Handy kein Platz mehr, in der Breite schon
		breit, hoch = m[1] * 1.4, m[2]
	end
	local fx: number?, fy: number? = M.auspacken(ein.mp)
	if not fx or not fy then fx, fy = if touch() then 0 else 1, if touch() then 0 else 0.22 end -- mit Fingern oben links, mit der Maus rechts unter der Liste der Abschüsse
	local x, y, w, v = M.legen(b, h, breit, hoch, fx :: number, fy :: number, M.hindernisse(b, h), if Hud.handy then 54 else 88)
	ort.da = x ~= nil
	if x then ort.x, ort.y, ort.b, ort.h = math.floor(x), math.floor(y), w, v end
	kleinMass()
	if klein.Visible then Hud.platzNeu() end
end
Hud.imWeg.minikarte = { rang = 0, start = true, o = function(): (number?, number, number, number) -- start: Solange die Startkarte da ist, ist die Minimap am Handy weg
	if not gui or not klein.Visible or not ort.da then return nil, 0, 0, 0 end
	return ort.x, ort.y, ort.x + ort.b, ort.y + ort.h
end }

-- ---------- Große Karte ----------
local function grossMass()
	local b, h = schirm()
	local flach = h < 420
	local oben, unten = if flach then 34 else 44, 28
	local m = math.min((b - 28) / BREIT, (h - 20 - oben - unten) / TIEF, 2.6)
	local w, v = BREIT * m, TIEF * m
	tafel.Size = UDim2.fromOffset(math.floor(w + 12), math.floor(v + oben + unten))
	grossFenster.Position, grossFenster.Size = UDim2.fromOffset(6, oben), UDim2.fromOffset(w, v)
	fensterMass(w, v, TIEF)
	local platz = (w - 6 * (#EBENEN + 1)) / (#EBENEN + 1)
	for i, e in EBENEN do
		reiter[e].Position, reiter[e].Size = UDim2.fromOffset(6 + (i - 1) * (platz + 6), 5), UDim2.fromOffset(platz, oben - 10)
	end
	hinweisL.Position, hinweisL.Size = UDim2.new(1, -platz - 6, 0, 5), UDim2.fromOffset(platz, oben - 10)
	-- niedriges Bild: Legende und Satz untereinander, sonst nebeneinander
	legende.Position, legende.Size = UDim2.new(0, 6, 1, -unten + 2), if flach then UDim2.new(1, -12, 0, 13) else UDim2.new(0.76, -12, 0, unten - 4)
	etagenL.Position, etagenL.Size = if flach then UDim2.new(0, 6, 1, -13) else UDim2.new(0.76, 0, 1, -unten + 2), if flach then UDim2.new(1, -12, 0, 11) else UDim2.new(0.24, -8, 0, unten - 4)
end
local function reiterBild()
	for e, r in reiter do
		local an = e == M.gezeigt
		r.BackgroundColor3 = if an then ROT else WEISS
		r.BackgroundTransparency = if an then 0.08 else Glas.KNOPF
	end
	local e = if G then G.eingabe() else "tastatur"
	setz(hinweisL, if e == "touch" then "Karte antippen: zu" elseif e == "pad" then "L1 und R1: Etage" else "N = Schließen")
end
function M.zeigen(an: boolean)
	if an == M.gross or not gui or (an and (M.schiebt or not klein.Visible)) then return end
	M.gross = an
	wahl = nil
	leinwand.Parent, marken.Parent = if an then grossFenster else fenster, if an then grossFenster else fenster
	tafel.Visible = an
	mausFrei.Visible = an and not touch() -- PC: gibt den Mauszeiger frei; ein Klick neben die Karte schließt sie. Am Handy kann man daneben weiterlaufen
	if an then grossMass() else kleinMass() end
	stockZeigen(M.etageJetzt)
	reiterBild()
	M.sofort()
end
function M.etageWaehlen(e: number)
	if not M.gross or not table.find(EBENEN, e) then return end
	wahl = if e == M.etageJetzt then nil else e
	stockZeigen(e)
	reiterBild()
	M.sofort()
end

-- ---------- Einstellungen ----------
local function merken(was: string, wert: number)
	(ein :: any)[was] = wert
	Netz.holen("Aktion"):FireServer("einstellung", was, wert)
end
local function einlesen() -- der Spielstand ist neu
	if not G or G.profil == profilVon then return end
	profilVon = G.profil
	local e = if profilVon then profilVon.ein else nil
	if type(e) == "table" then ein = { mk = tonumber(e.mk) or 1, mg = tonumber(e.mg) or 0, mp = tonumber(e.mp) or 0 } end
end
-- Drei Zeilen im Menü „Profil“ (Gui.luau ruft das an der richtigen Stelle)
function M.zeilen(nr: number)
	einlesen()
	local an = ein.mk ~= 0
	G.eintrag(nr, if an then "Minimap: An" else "Minimap: Aus", "Im Zombie-Modus: Räume, Treppen und Mitspieler. Groß machen: Taste N, Steuerkreuz rechts oder antippen.", "Ändern", nil, function() merken("mk", if an then 0 else 1) end).Name = "MinimapAn"
	G.eintrag(nr + 1, if ein.mg == 1 then "Größe der Minimap: Groß" elseif ein.mg == 2 then "Größe der Minimap: Klein" else "Größe der Minimap: Normal", "Wo wenig Platz ist, wird sie von selbst etwas kleiner.", "Ändern", nil, function() merken("mg", (ein.mg + 1) % 3) end).Name = "MinimapGroesse"
	G.eintrag(nr + 2, "Platz der Minimap", "Zieh sie dorthin, wo du sie haben willst. Zurücksetzen geht dort auch.", "Verschieben", nil, function() M.schieben(true) end).Name = "MinimapPlatz"
end

-- ---------- Verschieben ----------
local decke: Frame -- alles, was beim Verschieben dazukommt
local belegt: Frame
local finger: InputObject? = nil
local griffX, griffY = 0, 0
local function belegtBild()
	belegt:ClearAllChildren()
	local b, h = schirm()
	for _, o in M.hindernisse(b, h) do
		local f = flaeche(belegt, "Belegt", ROT, 0.82, UDim2.fromOffset(o[1], o[2]), UDim2.fromOffset(o[3] - o[1], o[4] - o[2]), 1)
		rund(f, 8)
	end
end
function M.schieben(an: boolean)
	if an == M.schiebt or not karte then return end
	if an and not M.bauen() then return end
	M.zeigen(false)
	M.schiebt = an
	finger = nil
	decke.Visible = an
	local g: ScreenGui = gui :: ScreenGui
	g.DisplayOrder = if an then 22 else 3
	local hud = Hud.teile.leben and Hud.teile.leben.Parent
	if an then
		if ein.mk == 0 then merken("mk", 1) end -- wer sie verschiebt, will sie sehen
		G.deckt("minikarte", true) -- das Menü tritt so lange zurück
		Glas.unscharf("minikarte", false)
		if hud then hud.Visible = true end -- man soll sehen, was sonst noch auf dem Bildschirm steht
		ortKey = ""
		ortNeu()
		belegtBild()
		klein.Visible = ort.da
		stockZeigen(M.etageJetzt)
		G.padWahl(decke, decke:FindFirstChild("Ecke", true))
	else
		G.deckt("minikarte", false)
		if hud then hud.Visible = not G.menuOffen end
		if G.menuOffen then G.padWahl(G.tafel.Parent, G.ersterKnopf()) end
		if G.profil and G.menuOffen then G.profilNeu(G.profil) end
	end
	M.sofort()
end
function M.ablegen(x: number, y: number) -- linke obere Ecke in Bildpunkten
	local b, h = schirm()
	merken("mp", M.packen((x - RAND) / math.max(1, b - ort.b - 2 * RAND), (y - RAND) / math.max(1, h - ort.h - 2 * RAND)))
	ortKey = ""
	ortNeu()
end
local ECKEN = { { 0, 0 }, { 1, 0.25 }, { 1, 1 }, { 0, 0.5 } }
local ecke = 0
function M.naechsteEcke() -- mit dem Controller kann man nicht ziehen
	ecke = ecke % #ECKEN + 1
	merken("mp", M.packen(ECKEN[ecke][1], ECKEN[ecke][2]))
	ortKey = ""
	ortNeu()
end
function M.zurueck()
	merken("mp", 0)
	ortKey = ""
	ortNeu()
end
local function ziehen(i: InputObject)
	if not finger then return end
	local b, h = schirm()
	klein.Position = UDim2.fromOffset(math.clamp(i.Position.X - griffX, RAND, b - ort.b - RAND), math.clamp(i.Position.Y - griffY, RAND, h - ort.h - RAND))
end

-- ---------- Aufbau ----------
function M.bauen(): boolean
	if gui then return true end
	if not karte or #EBENEN == 0 then return false end
	local g: ScreenGui = neu("ScreenGui", { AutoLocalize = false, Name = "Minikarte", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 3, ZIndexBehavior = Enum.ZIndexBehavior.Sibling })
	klein = neu("TextButton", { Name = "Karte", Text = "", AutoButtonColor = false, Selectable = false, Visible = false }, g)
	Glas.tafel(klein, 10, nil, 0.3)
	fenster = flaeche(klein, "Fenster", DUNKEL, 0.35, UDim2.fromOffset(3, 3), UDim2.new(1, -6, 1, -6), 1)
	fenster.ClipsDescendants = true
	rund(fenster, 8)
	kopf = schrift(klein, "Etage", 13, WEISS, { Position = UDim2.fromOffset(6, 1), Size = UDim2.new(1, -34, 0, 15), TextXAlignment = Enum.TextXAlignment.Left, TextStrokeTransparency = 0.1, ZIndex = 6 })
	ortL = schrift(klein, "Raum", 12, WEISS, { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 6, 1, -1), Size = UDim2.new(1, -12, 0, 14), TextXAlignment = Enum.TextXAlignment.Left, TextStrokeTransparency = 0.1, ZIndex = 6 })
	tasteL = neu("TextLabel", { Name = "Taste", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -5, 0, 2), Size = UDim2.fromOffset(17, 14), BackgroundColor3 = DUNKEL, BackgroundTransparency = 0.2, BorderSizePixel = 0, Text = "N", TextSize = 11, Font = FETT, TextColor3 = WEISS, ZIndex = 6 }, klein)
	tasteL:SetAttribute("Fest", true)
	rund(tasteL, 4)

	dach = neu("ScreenGui", { AutoLocalize = false, Name = "Minikartegross", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 12, ZIndexBehavior = Enum.ZIndexBehavior.Sibling })
	mausFrei = neu("TextButton", { Name = "MausFrei", Modal = true, Selectable = false, Text = "", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 1, AutoButtonColor = false, Visible = false }, dach)
	mausFrei.Activated:Connect(function() M.zeigen(false) end)
	tafel = neu("Frame", { Name = "Tafel", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Visible = false, Active = true, ZIndex = 2 }, dach)
	Glas.tafel(tafel, 14, nil, 0.05)
	rund(flaeche(tafel, "Grund", DUNKEL, 0.12, UDim2.new(), UDim2.fromScale(1, 1), 0), 14) -- Welle, Leben und Munition dahinter sollen nicht durchscheinen
	grossFenster = flaeche(tafel, "Fenster", DUNKEL, 0.45, UDim2.fromOffset(6, 44), UDim2.fromOffset(100, 100), 1)
	grossFenster.ClipsDescendants = true
	local antippen: TextButton = neu("TextButton", { Name = "MausFrei", Selectable = false, Text = "", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 9, AutoButtonColor = false }, grossFenster)
	antippen.Activated:Connect(function() if touch() then M.zeigen(false) end end)
	for _, e in EBENEN do
		local b: TextButton = neu("TextButton", { Name = "Reiter" .. e, Text = M.name(e), Font = FETT, TextColor3 = WEISS, TextScaled = true, BorderSizePixel = 0, BackgroundColor3 = WEISS, BackgroundTransparency = Glas.KNOPF, ZIndex = 3 }, tafel)
		neu("UITextSizeConstraint", { MaxTextSize = 15, MinTextSize = 7 }, b)
		neu("UIPadding", { PaddingLeft = UDim.new(0, 5), PaddingRight = UDim.new(0, 5), PaddingTop = UDim.new(0, 3), PaddingBottom = UDim.new(0, 3) }, b)
		rund(b, 9)
		b.Activated:Connect(function() M.etageWaehlen(e) end)
		reiter[e] = b
	end
	hinweisL = schrift(tafel, "Hinweis", 13, WEISS, { TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 3 })
	legende = flaeche(tafel, "Legende", DUNKEL, 1, UDim2.new(), UDim2.new(), 3)
	neu("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, SortOrder = Enum.SortOrder.LayoutOrder, VerticalAlignment = Enum.VerticalAlignment.Center }, legende)
	local eintraege: { { any } } = table.clone(ARTEN)
	table.insert(eintraege, { "geraet", GERAET, "Geräte" })
	table.insert(eintraege, { "tuer", TUER, "Tür zu" })
	for i, a in eintraege do
		local z = flaeche(legende, "L_" .. a[1], DUNKEL, 1, UDim2.new(), UDim2.fromScale(1 / #eintraege, 1), 1)
		z.LayoutOrder = i
		local p = flaeche(z, "Punkt", a[2], 0, UDim2.new(0, 5, 0.5, 0), UDim2.fromOffset(7, if a[1] == "tuer" then 3 else 7), 1)
		p.AnchorPoint = Vector2.new(0.5, 0.5)
		if a[1] ~= "tuer" then rund(p, if a[1] == "kiste" then 1 else nil) end
		schrift(z, "Wort", 12, WEISS, { Text = a[3], Position = UDim2.fromOffset(12, 0), Size = UDim2.new(1, -15, 1, 0), TextXAlignment = Enum.TextXAlignment.Left })
	end
	etagenL = schrift(tafel, "Etagen", 12, WEISS, { Text = "+1 höher, −1 tiefer als die gezeigte Etage", TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 3 })

	leinwand = flaeche(fenster, "Leinwand", DUNKEL, 1, UDim2.fromScale(0.5, 0.5), UDim2.fromOffset(BREIT, TIEF), 1)
	marken = flaeche(fenster, "Marken", DUNKEL, 1, UDim2.new(), UDim2.fromScale(1, 1), 4)
	kiste = flaeche(leinwand, "Zufallskiste", GOLD, 0, UDim2.new(), UDim2.fromOffset(9, 9), 6)
	kiste.AnchorPoint, kiste.Visible = Vector2.new(0.5, 0.5), false
	rund(kiste, 2)
	neu("UIStroke", { Color = DUNKEL, Thickness = 1.5, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, kiste)
	-- man selbst: weißer Punkt mit rotem Rand, davor ein Kegel aus Licht und eine kurze Nase in Blickrichtung
	hier = flaeche(marken, "Ich", WEISS, 0, UDim2.new(), UDim2.fromOffset(10, 10), 5)
	hier.AnchorPoint = Vector2.new(0.5, 0.5)
	rund(hier)
	neu("UIStroke", { Color = ROT, Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, hier)
	licht = flaeche(hier, "Kegel", WEISS, 0, UDim2.fromScale(0.5, 0.5), UDim2.fromOffset(46, 46), 0)
	licht.AnchorPoint = Vector2.new(0.5, 0.5)
	rund(licht)
	kegel = neu("UIGradient", { Transparency = Glas.kurve(0, 1, 0.56, 1, 0.75, 0.72, 1, 0.3) }, licht)
	nase = flaeche(hier, "Nase", WEISS, 0, UDim2.new(0.5, 10, 0.5, 0), UDim2.fromOffset(10, 4), 1)
	nase.AnchorPoint = Vector2.new(0.5, 0.5)
	rund(nase, 2)

	-- Verschieben
	decke = neu("Frame", { Name = "Verschieben", BackgroundColor3 = DUNKEL, BackgroundTransparency = 0.6, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), Visible = false, ZIndex = 5 }, dach)
	neu("TextButton", { Name = "MausFrei", Modal = true, Selectable = false, Text = "", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 1, AutoButtonColor = false }, decke)
	belegt = flaeche(decke, "Flaechen", DUNKEL, 1, UDim2.new(), UDim2.fromScale(1, 1), 2)
	local kasten: Frame = neu("Frame", { Name = "Kasten", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(0.46, 0, 0, 132), ZIndex = 3 }, decke)
	neu("UISizeConstraint", { MaxSize = Vector2.new(440, 132) }, kasten)
	Glas.tafel(kasten, 14, ROT, 0.12)
	schrift(kasten, "Titel", 17, WEISS, { Text = "Zieh die Minimap an ihren Platz", Position = UDim2.fromOffset(12, 8), Size = UDim2.new(1, -24, 0, 22) })
	schrift(kasten, "Satz", 13, Color3.fromRGB(200, 210, 224), { Text = "Rote Flächen sind belegt, dort rückt sie daneben.", Position = UDim2.fromOffset(12, 32), Size = UDim2.new(1, -24, 0, 30), TextWrapped = true })
	for i, k in { { "Ecke", "Nächste Stelle", M.naechsteEcke }, { "Zurueck", "Zurücksetzen", M.zurueck }, { "Fertig", "Fertig", function() M.schieben(false) end } } :: { { any } } do
		local b: TextButton = G.knopf(kasten, k[2], if i == 3 then ROT else nil, k[3])
		b.Name = k[1]
		b.Position, b.Size, b.ZIndex = UDim2.new((i - 1) / 3, 8, 1, -50), UDim2.new(1 / 3, -16, 0, 40), 2
		b.TextScaled = true
		neu("UITextSizeConstraint", { MaxTextSize = 15, MinTextSize = 7 }, b)
		neu("UIPadding", { PaddingLeft = UDim.new(0, 4), PaddingRight = UDim.new(0, 4) }, b)
	end

	klein.Activated:Connect(function() if not M.schiebt then M.zeigen(true) end end)
	klein.InputBegan:Connect(function(i: InputObject)
		if not M.schiebt or (i.UserInputType ~= Enum.UserInputType.Touch and i.UserInputType ~= Enum.UserInputType.MouseButton1) then return end
		finger = i
		griffX, griffY = i.Position.X - klein.Position.X.Offset, i.Position.Y - klein.Position.Y.Offset
	end)
	UIS.InputChanged:Connect(function(i: InputObject)
		local f = finger
		if f and (i == f or (f.UserInputType == Enum.UserInputType.MouseButton1 and i.UserInputType == Enum.UserInputType.MouseMovement)) then ziehen(i) end
	end)
	UIS.InputEnded:Connect(function(i: InputObject)
		local f = finger
		if not f or (i ~= f and i.UserInputType ~= f.UserInputType) then return end
		if f.UserInputType == Enum.UserInputType.Touch and i ~= f then return end -- ein anderer Finger
		finger = nil
		if M.schiebt then M.ablegen(klein.Position.X.Offset, klein.Position.Y.Offset) end
	end)
	local pg = spieler:WaitForChild("PlayerGui")
	gui = g
	g.Parent, dach.Parent = pg, pg
	Text.beobachten(g)
	Text.beobachten(dach)
	return true
end

-- ---------- Mehr.luau ----------
function M.start(g: any)
	G = g
	g.minikarte = M
end
local function offenNeu()
	local l = {}
	for id in offen do table.insert(l, id) end
	table.sort(l)
	local key = table.concat(l, ",")
	if key == offenKey then return end
	offenKey = key
	da = M.erreichbar(offen)
	faerben()
end
function M.stand(_vor: any, s: any)
	local z = if type(s) == "table" and s.modus == "zm" and s.phase == "spiel" and type(s.zm) == "table" and not s.untaetig then s.zm.kauf else nil
	ganz = s
	kauf = if type(z) == "table" then z else nil
	if M.schiebt and type(s) == "table" and s.phase == "ende" then M.schieben(false) end
	if not karte then return end
	table.clear(offen)
	for _, id in if kauf then kauf.offen or {} else {} do offen[id] = true end
	offenNeu()
	if gui then
		stromBild()
		kisteBild()
		gaesteBild()
	end
end
function M.effekt(art: any, e: any) -- nicht erst mit dem nächsten Stand
	if not kauf or not gui or type(e) ~= "table" then return end
	if art == "zmTuer" and type(e.id) == "string" then
		offen[e.id] = true
		offenNeu()
	elseif art == "zmStrom" then
		kauf.strom = true
		stromBild()
	elseif art == "zmKiste" and e.phase == "weg" then
		kisteBild() -- ZmOrte hat den neuen Platz schon eingetragen
	end
end
function M.taste(k: Enum.KeyCode): boolean
	if not kauf then return false end
	if k == Enum.KeyCode.N or k == Enum.KeyCode.DPadRight then
		if not M.gross and (not gui or not klein.Visible) then return false end
		M.zeigen(not M.gross)
		return true
	end
	if not M.gross then return false end
	local hoch = if k == Enum.KeyCode.ButtonR1 or k == Enum.KeyCode.PageUp then 1 elseif k == Enum.KeyCode.ButtonL1 or k == Enum.KeyCode.PageDown then -1 else 0
	if hoch ~= 0 then
		local i = table.find(EBENEN, M.gezeigt)
		if i and EBENEN[i + hoch] then M.etageWaehlen(EBENEN[i + hoch]) end
		return true
	elseif k == Enum.KeyCode.ButtonB then
		M.zeigen(false)
		return true
	end
	return false
end
local bildAb, langsamAb = 0, 0
function M.sofort() bildAb, langsamAb = 0, 0 end
function M.bild(_dt: number, cam: Camera, wurzel: BasePart?)
	local jetzt = os.clock()
	einlesen()
	if M.gross and mausFrei.Visible then UIS.MouseIconEnabled = true end -- Main.client schaltet den Zeiger jedes Bild aus
	if jetzt < bildAb then return end
	bildAb = jetzt + TAKT
	if M.schiebt and not G.menuOffen then M.schieben(false) end -- M, B: Das Menü ist zu, also auch das Verschieben
	local an = M.schiebt or (kauf ~= nil and ein.mk ~= 0 and not G.menuOffen and not G.filmOffen and not G.kaufOffen)
	if an and not M.bauen() then return end
	if not gui then return end
	if not an and M.gross then M.zeigen(false) end
	if jetzt >= langsamAb then
		langsamAb = jetzt + 0.25
		if an and not finger then ortNeu() end
		if M.gross then grossMass() end
	end
	local zuSehen = an and ort.da and (M.schiebt or not M.gross) and (M.schiebt or not (G.tafel.Visible or (Hud.handy and Ansage.karte.Visible)))
	if klein.Visible ~= zuSehen then
		klein.Visible = zuSehen
		Hud.platzNeu() -- am Handy rücken die anderen zur Seite oder zurück
	end
	if not zuSehen and not M.gross then return end
	-- wo bin ich? Ohne Roboter (zerstört) zählt die Kamera, beim Verschieben in der Lobby die Mitte des Starts
	local pos = if kauf == nil then Vector3.new(0, FUSS, 0) elseif wurzel then wurzel.Position else cam.CFrame.Position
	local e = M.etage(pos.Y - (if wurzel or kauf == nil then FUSS else 4), M.etageJetzt)
	if e ~= M.etageJetzt or not stoecke[M.gezeigt] then
		M.etageJetzt = e
		if not wahl or wahl == e then
			wahl = nil
			stockZeigen(e)
			reiterBild()
		end
	end
	local r = M.raum(pos, e)
	if r ~= hierRaum then
		hierRaum = r
		faerben()
		setz(ortL, if r then karte.RAEUME[r].n else "")
	end
	setz(kopf, M.name(e))
	local mx, mz = pos.X, pos.Z
	if M.gross then mx, mz = x0 + BREIT / 2, z0 + TIEF / 2 end
	leinwand.Position = UDim2.fromOffset(math.floor(ausschnitt.b / 2 - (mx - x0) * ausschnitt.m + 0.5), math.floor(ausschnitt.h / 2 - (mz - z0) * ausschnitt.m + 0.5))
	markenBild(jetzt, mx, mz, if kauf then wurzel else nil, cam.CFrame.LookVector)
end

return M
