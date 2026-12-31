--!strict
-- Zombies, Orte zum Kaufen: der Hinweis, wenn man vor etwas steht (Name, Preis, ein Satz Wirkung), die eigenen Perks und laufenden Extras am Rand, und alles, was sich an den Stationen
-- bewegt und leuchtet. Entschieden wird hier nichts: Ein Druck schickt nur die Kennung des Orts (Aktion „zmOrt“), gekauft wird auf dem Server (ZmKauf.luau).
-- Name, Preis und Wirkung kommen aus shared/ZmWaren.luau – aus denselben Funktionen, mit denen der Server abrechnet.
local os = require(game:GetService("ReplicatedStorage").Shared.Uhr).os -- die Spieluhr (steht in der Pause)
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local RS = game:GetService("ReplicatedStorage")
local D: any = require(RS.Shared.Daten)
local R = require(RS.Shared.Regeln)
local W = require(RS.Shared.ZmWaren)
local Mo = require(RS.Shared.ZmMoebel)
local Bau = require(RS.Shared.Bau)
local Netz = require(RS.Shared.Netz)
local Sprache = require(RS.Shared.Sprache)
local Text = require(script.Parent.Text)
local Glas = require(script.Parent.Glas)
local Ton = require(script.Parent.Ton)
local Buehne = require(script.Parent.Buehne)
local Leistung = require(script.Parent.Leistung)
local Hud = require(script.Parent.Hud)
local Zmbild = require(script.Parent.Zmbild)
local Warenkarte = require(script.Parent.Warenkarte)
local Fahrplan = require(script.Parent.Fahrplan)
local Ausbau = require(script.Parent.ZmAusbau)

local O = {}
local WEISS, TINTE = Color3.fromRGB(244, 248, 255), Color3.fromRGB(16, 20, 28)
local GOLD, ROT, GRAU = Color3.fromRGB(255, 208, 84), Color3.fromRGB(255, 128, 112), Color3.fromRGB(190, 200, 216)
local FETT = Enum.Font.GothamBold
local spieler = Players.LocalPlayer

O.eingabe = nil :: (() -> string)? -- "tastatur" | "pad" | "touch" (Gui.eingabe)
O.mehr = nil :: ((Vector3) -> any)?
O.verdeckt = nil :: (() -> boolean)? -- ist das Menü offen?
O.nutzen = nil :: ((boolean) -> ())? -- Handy: Knopf NUTZEN zeigen oder nicht

local karte: any = nil -- ZmKarte; fehlt sie, gibt es hier nichts zu tun
local plaetze: { W.Platz } = {}
do
	local m = RS.Shared:FindFirstChild("ZmKarte")
	if m then
		karte = (require :: any)(m)
		plaetze = W.verteilen(karte)
	end
end
O.plaetze = plaetze
local stand: any = nil -- s.zm.kauf
local ganz: any = nil -- der ganze Stand
local offen: { [string]: boolean } = {}
local empfangen = 0

local function neu(klasse: string, e: { [string]: any }, eltern: Instance?): any
	local i: any = Instance.new(klasse)
	for k, v in e do i[k] = v end
	if eltern then i.Parent = eltern end
	return i
end
local function wurzel(): BasePart?
	local f = spieler.Character
	local h = f and f:FindFirstChildOfClass("Humanoid")
	local w = f and f:FindFirstChild("HumanoidRootPart")
	return if w and w:IsA("BasePart") and h and h.Health > 0 then w else nil
end
local function eingabe(): string return if O.eingabe then O.eingabe() else "tastatur" end

-- ---------- Was biete ich an? ----------
local nurKarte = RaycastParams.new()
nurKarte.FilterType = Enum.RaycastFilterType.Include
local kartenModell: Instance? = nil
local function kartenStrahl(): RaycastParams?
	local k = workspace:FindFirstChild("Karte")
	if k ~= kartenModell then
		kartenModell = k
		nurKarte.FilterDescendantsInstances = if k then { k } else {}
	end
	return if k then nurKarte else nil
end
O.kartenStrahl = kartenStrahl
local function punkte(): number
	for _, e in ganz and ganz.tafel or {} do
		if e.uid == spieler.UserId then return e.punkte or 0 end
	end
	return 0
end
local waffeWi = 1
function O.waffe(wi: number) waffeWi = wi end -- Main.client: welche Waffe gerade in der Hand ist
local function zustand(): W.Zustand
	local h = spieler.Character and spieler.Character:FindFirstChildOfClass("Humanoid")
	local seit = os.clock() - empfangen
	return {
		strom = stand.strom == true, halb = (stand.halb or 0) - seit > 0, runde = ganz.runde or 1, wi = waffeWi, stufen = ganz.zm.stufen or {}, perks = stand.perks or {}, plaetze = stand.plaetze or 4,
		chanceN = stand.chanceN or 0, art = stand.art or "", n = stand.n or 0, heil = h ~= nil and h.Health >= h.MaxHealth - 0.5, bahnWarte = math.max(0, (stand.bahn or 0) - seit), kaeufe = stand.kaeufe or {}, mal = stand.mal, ziele = stand.ziele,
	}
end
export type Fund = { id: string, a: W.Angebot, frei: boolean, art: string, ware: string, wi: number?, stufe: number? }
local function sucheTuer(pos: Vector3, fuss: number, weit: number): (any, number)
	local best, bd = nil, weit
	for _, t in karte.TUEREN do
		if offen[t.id] or not W.gleicheHoehe(t.pos.Y, fuss) then continue end
		local d = W.tuerAbstand(t, pos)
		if d < bd then best, bd = t, d end
	end
	return best, bd
end
-- Wovor stehe ich gerade? Dieselben Regeln wie auf dem Server (ZmKauf.beiPlatz, beiTuer), nur etwas enger
function O.suchen(): Fund?
	local w = wurzel()
	local strahl = kartenStrahl()
	if not karte or not stand or not w or not strahl then return nil end
	local pos = w.Position
	local fuss = pos.Y - 2.3
	local function sieht(ziel: Vector3): boolean
		local auge = pos + Vector3.new(0, 1.45, 0)
		return (ziel - auge).Magnitude < 0.5 or workspace:Raycast(auge, ziel - auge, strahl) == nil
	end
	local z = zustand()
	-- gefallener Mitspieler geht vor
	for _, g in stand.liegen or {} do
		local v = pos - g.pos
		if Vector3.new(v.X, 0, v.Z).Magnitude < W.HILFE.nah - 1 and math.abs(v.Y) < W.HOCH and sieht(g.pos) then -- nicht durch die Wand: Der Server lehnt das ab, und der Hinweis verdeckte die Kaufstelle
			return { id = "hilf:" .. g.id, a = { n = g.name, d = "Hilf auf und bleib daneben stehen", preis = 0 }, frei = true, art = "hilf", ware = "" }
		end
	end
	local liegt_ = Ausbau.suchen(pos, fuss, sieht) -- Versorgungskiste, Sicherung
	if liegt_ then return liegt_ end
	local flucht = if O.mehr then O.mehr(pos) else nil -- Funkgerät und Hubschrauber (Fluchtbild)
	if flucht then return flucht end
	local best: W.Platz? = nil
	local bd = W.NAH
	for _, p in plaetze do
		if p.ware == "" or not W.gleicheHoehe(p.pos.Y, fuss) then continue end
		local d = W.abstand(p, pos)
		if d < bd and W.vonVorn(p, pos) and sieht(W.sehen(p, pos)) then best, bd = p, d end
	end
	local t, td = sucheTuer(pos, fuss, bd)
	if t and td < bd and sieht(W.tuerSehen(t, pos)) then
		-- auf welcher Seite stehe ich? Zählt der Raum, dessen Fläche mich enthält
		local hier: any = nil
		for _, id in { t.von, t.nach } do
			local r = karte.RAEUME[id]
			if r and pos.X >= r.x0 and pos.X <= r.x1 and pos.Z >= r.z0 and pos.Z <= r.z1 then hier = id end
		end
		return { id = W.tuerId(t.id), a = W.tuer(t, z, karte, hier) :: W.Angebot, frei = true, art = "tuer", ware = tostring(t.art) }
	end
	if not best then return nil end
	local p = best :: W.Platz
	local lage: string? = stand.lagen and stand.lagen[tostring(p.nr)] or nil
	local ki = stand.kiste
	if p.art == "kiste" then
		lage = if not ki or ki.nr ~= p.nr then "leer" elseif ki.phase == "frei" then nil else "besetzt"
		if ki and ki.nr == p.nr and ki.phase == "zeigt" and ki.ich and ki.wi then
			return { id = W.platzId(p.nr), a = { n = D.WAFFEN[ki.wi].n, d = "Nimm die Waffe, bevor die Kiste zugeht", preis = 0 }, frei = true, art = "nehmen", ware = "", wi = ki.wi }
		end
	end
	local a = W.angebot(p.art, p.ware, z, lage)
	return { id = W.platzId(p.nr), a = a, frei = a.grund == nil, art = p.art, ware = p.ware, wi = if p.art == "waffe" then W.nummer(p.ware) else nil,
		stufe = if (p.art == "werkbank" or p.art == "schmiede" or p.ware == "panzer") and a.preis > 0 then (z.stufen[p.ware] or 0) + 1 else nil }
end

-- ---------- Anzeige ----------
local gui: ScreenGui? = nil
local tafel: Frame
local balken: Frame
local leiste: Frame -- eigene Perks
local extraLeiste: Frame
local granate: Frame -- PC und Controller: Vorrat neben der Munition
local granateZahl: TextLabel
local granateTaste: TextLabel
local granateBild: Frame
local fund: Fund? = nil
O.jetzt = function(): Fund? return fund end

local function zahl(n: number): string -- 1.500 (die anderen Sprachen stellen die Trennzeichen selbst um)
	local t = tostring(math.floor(n + 0.5))
	return if n >= 1000 then string.sub(t, 1, -4) .. "." .. string.sub(t, -3) else t
end
local function schrift(eltern: Instance, n: string, gr: number, font: Enum.Font, farbe: Color3, e: { [string]: any }): TextLabel
	local l: TextLabel = neu("TextLabel", { Name = n, BackgroundTransparency = 1, Text = "", Font = font, TextColor3 = farbe, TextScaled = true, TextXAlignment = Enum.TextXAlignment.Left }, eltern)
	for k, v in e do (l :: any)[k] = v end
	neu("UITextSizeConstraint", { MaxTextSize = gr, MinTextSize = 8 }, l)
	return l
end
-- Kleines 3D-Bild (Kopf eines Automaten, Granate, Extra) in einen Kasten
local vorlagen: { [string]: Model } = {}
function O.bild(kasten: any, gruppe: string, id: string): any
	local key = gruppe .. ":" .. id
	local m = vorlagen[key]
	if not m then
		m = Mo.bild(gruppe, id)
		vorlagen[key] = m
	end
	local vp, kam = Buehne.viewport(nil, kasten.ZIndex + 1)
	vp.Name = "Bild"
	vp:SetAttribute("Was", gruppe .. "_" .. id)
	vp.Ambient, vp.LightColor, vp.LightDirection = Color3.fromRGB(132, 140, 162), Color3.fromRGB(255, 246, 228), Vector3.new(0.5, -0.8, 1)
	local c = m:Clone()
	c.Parent = vp
	local cf, gr = c:GetBoundingBox()
	local r = math.max(gr.X, gr.Y) / 2
	kam.FieldOfView = 24
	local weit = r / math.tan(math.rad(12)) * 1.08 + gr.Z / 2
	kam.CFrame = CFrame.lookAt(cf.Position + Vector3.new(-0.34, 0.2, -1).Unit * weit, cf.Position)
	vp.Parent = kasten
	return vp
end

local function aufbauen(): ScreenGui
	local g: ScreenGui = neu("ScreenGui", { AutoLocalize = false, Name = "Zmorte", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 3 })
	tafel = Warenkarte.bauen(g)
	balken = neu("Frame", { Name = "Balken", AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 10, 1, -3), Size = UDim2.new(0, 0, 0, 4), BackgroundColor3 = Color3.fromRGB(80, 232, 160), BorderSizePixel = 0, Visible = false }, tafel)
	neu("UICorner", { CornerRadius = UDim.new(1, 0) }, balken)
	leiste = neu("Frame", { Name = "Perks", AnchorPoint = Vector2.new(0, 1), BackgroundTransparency = 1 }, g)
	neu("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder, VerticalAlignment = Enum.VerticalAlignment.Bottom }, leiste)
	extraLeiste = neu("Frame", { Name = "Extras", AnchorPoint = Vector2.new(0, 1), BackgroundTransparency = 1 }, g)
	neu("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder }, extraLeiste)
	granate = neu("Frame", { Name = "Granaten", AnchorPoint = Vector2.new(1, 1), Visible = false }, g)
	Glas.tafel(granate, 12, nil, 0.36)
	granateBild = neu("Frame", { Name = "Kasten", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 4, 0.5, 0), Size = UDim2.fromScale(0.52, 0.9) }, granate)
	granateZahl = schrift(granate, "Zahl", 24, FETT, WEISS, { Position = UDim2.fromScale(0.56, 0.06), Size = UDim2.fromScale(0.36, 0.52), TextXAlignment = Enum.TextXAlignment.Center })
	granateTaste = schrift(granate, "Taste", 12, FETT, GRAU, { Position = UDim2.fromScale(0.56, 0.6), Size = UDim2.fromScale(0.36, 0.3), TextXAlignment = Enum.TextXAlignment.Center })
	g.Parent = spieler:WaitForChild("PlayerGui")
	Text.beobachten(g)
	return g
end

-- Orte und Größen: Handy links der Knöpfe über der Lebenstafel, sonst unten in der Mitte (vgl. Hud.anordnen)
local mass = { b = 0, h = 0, touch = false, kasten = 34, eb = 68, eh = 26 }
function O.anordnen(b: number, h: number, touch: boolean)
	if not gui then return end
	mass.b, mass.h, mass.touch = b, h, touch
	local klein = h < 560 or b < 900
	local tablet = touch and math.min(b, h) > 500
	local breit = if touch and not tablet then 268 elseif tablet then math.min(420, b - 392) elseif klein then math.clamp(b - 480, 300, 420) else 500
	-- weg von den Knöpfen rechts (Handy, Tablet) und von den Punkten links (kleines Fenster)
	local mx = if tablet then math.min(0, b / 2 - 380 - breit / 2) elseif touch then math.min(0, b / 2 - 272 - breit / 2) elseif klein then math.max(0, 240 + breit / 2 - b / 2) else 0 -- kleines Fenster: genau in der Mitte, solange links die Punkte Platz haben
	local hoch = Warenkarte.hoch(klein)
	tafel.Size = UDim2.fromOffset(breit, hoch)
	tafel.Position = UDim2.new(0.5, mx, 1, if touch then (if tablet then -96 else -56) elseif klein then -72 else -112)
	if Hud.handy then -- zwischen Leiste und Knöpfen, wo gerade am meisten frei ist
		local l, r = Hud.frei(h - 56 - hoch, h - 56, 2)
		breit = math.min(320, r - l)
		tafel.Size = UDim2.fromOffset(breit, hoch)
		tafel.Position = UDim2.new(0, math.floor(Hud.mitteIn(l, r, breit)), 1, -56)
	end
	Warenkarte.anordnen(breit, klein, touch) -- am Handy drückt man NUTZEN, dort braucht es keine Taste im Bild
	local flach = touch and h < 340 -- kleinste Handys (568×320): Perks und Extras in einer Reihe, sonst ragten sie unter die Karte „Nächste Welle“
	local k = if flach then 24 elseif touch and not tablet then 30 elseif klein then 28 else 40
	mass.kasten = k
	mass.eb, mass.eh = if flach then 36 elseif klein then 58 else 68, if flach then 24 elseif klein then 22 else 26
	-- Perks: über den Punkten (Hud.anordnen: „schrott“), darüber die Extras
	local unten = if touch then UDim2.new(0, 18, 0.5, -4) else UDim2.new(0, 18, 1, if klein then -112 else -104)
	leiste.Position, leiste.Size = unten, UDim2.fromOffset(6 * k + 25, k)
	extraLeiste.Position, extraLeiste.Size = unten + (if flach then UDim2.fromOffset(6 * k + 29, 0) else UDim2.fromOffset(0, -k - 6)), UDim2.fromOffset(3 * mass.eb + 10, mass.eh)
	for _, x in leiste:GetChildren() do
		if x:IsA("Frame") then x.Size = UDim2.fromOffset(k, k) end
	end
	for _, x in extraLeiste:GetChildren() do
		if x:IsA("Frame") then x.Size = UDim2.fromOffset(mass.eb, mass.eh) end
	end
	-- Granaten: links neben der Munitionstafel (am Handy zeigt sie der Knopf)
	granate.Position, granate.Size = UDim2.new(1, if klein then -180 else -218, 1, -12), UDim2.fromOffset(if klein then 78 else 92, if klein then 50 else 62)
end

local function setz(l: TextLabel, t: string)
	if l.Text ~= t then l.Text = t end
end
local hilfeBis, hilfeSek = 0, 0
local function hinweisBild(jetzt: number)
	local f = fund
	local sichtbar = f ~= nil and not (O.verdeckt and O.verdeckt())
	local neuDa = tafel.Visible ~= sichtbar
	if neuDa then
		tafel.Visible = sichtbar
		if not sichtbar then Warenkarte.weg() end
	end
	if O.nutzen then O.nutzen(sichtbar) end
	if neuDa and Hud.handy then
		if sichtbar then O.anordnen(mass.b, mass.h, mass.touch) end
		Hud.platzNeu() -- Meldungen weichen aus
	end
	if not f or not sichtbar then return end
	local cam = workspace.CurrentCamera
	local v = if cam and cam.ViewportSize.X > 1 then cam.ViewportSize else Vector2.new(1280, 720)
	local touch = eingabe() == "touch"
	if v.X ~= mass.b or v.Y ~= mass.h or touch ~= mass.touch then
		O.anordnen(v.X, v.Y, touch)
		Hud.platzNeu()
	end
	Warenkarte.zeigen({
		id = f.id, art = f.art, ware = f.ware, wi = f.wi or waffeWi, n = f.a.n, d = f.a.d, grund = f.a.grund, preis = f.a.preis, punkte = punkte(), stufe = f.stufe, taste = if eingabe() == "pad" then "Y" else "E",
		preisText = if f.a.preis > 0 then zahl(f.a.preis) .. " Punkte" elseif f.a.grund then "" else "Kostenlos",
	})
	local rest = hilfeBis - jetzt
	balken.Visible = rest > 0 and string.sub(f.id, 1, 5) == "hilf:"
	if balken.Visible then balken.Size = UDim2.new(1 - rest / math.max(0.1, hilfeSek), -20 * (1 - rest / math.max(0.1, hilfeSek)), 0, 4) end
end

-- Was am Handy im Weg ist: Kaufhinweis, Perks (nur so breit, wie es welche gibt), Extras
local function daheim(f: () -> (number?, number, number, number)): () -> (number?, number, number, number)
	return function()
		if not gui or not (gui :: ScreenGui).Enabled then return nil, 0, 0, 0 end
		return f()
	end
end
local function reihe(f: Frame, b: number, hoch: number): (number?, number, number, number)
	local n = 0
	for _, x in f:GetChildren() do if x:IsA("Frame") then n += 1 end end
	if n == 0 then return nil, 0, 0, 0 end
	local x, y = f.Position.X.Offset, f.Position.Y.Scale * mass.h + f.Position.Y.Offset
	return x, y - hoch, x + n * (b + 5) - 5, y
end
Hud.imWeg.zmHinweis = { rang = 2, o = daheim(function(): (number?, number, number, number)
	if not tafel.Visible then return nil, 0, 0, 0 end
	local x, y = tafel.Position.X.Scale * mass.b + tafel.Position.X.Offset, mass.h + tafel.Position.Y.Offset
	return x - tafel.Size.X.Offset / 2, y - tafel.Size.Y.Offset, x + tafel.Size.X.Offset / 2, y
end) }
Hud.imWeg.zmPerks = { rang = 1, o = daheim(function(): (number?, number, number, number) return reihe(leiste, mass.kasten, mass.kasten) end) }
Hud.imWeg.zmExtras = { rang = 1, o = daheim(function(): (number?, number, number, number) return reihe(extraLeiste, mass.eb, mass.eh) end) }
Hud.imWeg.zmPunkte = { rang = 1, o = daheim(function(): (number?, number, number, number)
	local o = Hud.teile.schrott
	if not o or not o.Visible or o.Text == "" then return nil, 0, 0, 0 end
	local y = o.Position.Y.Scale * mass.h + o.Position.Y.Offset
	return o.Position.X.Offset, y - 22, o.Position.X.Offset + math.min(o.Size.X.Offset, Sprache.breite((string.gsub(o.Text, "<[^>]+>", ""))) * 0.6 * 18), y
end) }

-- Handy: Steht der Kaufhinweis da, machen ihm die Texte unter dem Fadenkreuz (KOPFSCHUSS …) und am kleinsten Handy auch Schaden und XP Platz
table.insert(Hud.beiPlatz, function()
	if not gui then return end
	local da = tafel.Visible and (gui :: ScreenGui).Enabled
	if da then O.anordnen(mass.b, mass.h, mass.touch) end
	local oben = mass.h - 56 - tafel.Size.Y.Offset
	Hud.punkteZu = da and oben < mass.h / 2 + 56
	Hud.textZu.banner, Hud.textZu.hinweis = da and mass.h / 2 + 97 > oben, da and mass.h / 2 + 82 > oben
	Hud.texteLegen()
end)

local gezeigt = ""
local function perksBild()
	local l = {}
	for _, p in W.PERKS do
		if stand.perks and stand.perks[p.id] then table.insert(l, p.id) end
	end
	local key = table.concat(l, ",") .. "|" .. tostring(stand.plaetze)
	if key == gezeigt then return end
	gezeigt = key
	for _, x in leiste:GetChildren() do
		if x:IsA("Frame") then x:Destroy() end
	end
	if #l == 0 then return end
	for i, id in l do
		local f: Frame = neu("Frame", { Name = "Perk_" .. id, LayoutOrder = i, Size = UDim2.fromOffset(mass.kasten, mass.kasten) }, leiste)
		Glas.tafel(f, 9, W.PERK[id].farbe, 0.42)
		O.bild(f, "perk", id)
	end
	for i = #l + 1, stand.plaetze or 4 do -- freie Plätze: leerer Rahmen
		local f: Frame = neu("Frame", { Name = "Frei", LayoutOrder = i, BackgroundColor3 = TINTE, BackgroundTransparency = 0.72, Size = UDim2.fromOffset(mass.kasten, mass.kasten) }, leiste)
		neu("UICorner", { CornerRadius = UDim.new(0, 9) }, f)
		neu("UIStroke", { Color = WEISS, Transparency = 0.72, Thickness = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, f)
	end
end
local extraBilder: { [string]: { f: Frame, l: TextLabel } } = {}
local function extrasBild()
	local seit = os.clock() - empfangen
	for i, x in { { "doppelt", stand.doppelt }, { "halb", stand.halb }, { "schutz", stand.schutz } } do
		local id: string, rest = x[1] :: string, ((x[2] :: any) or 0) - seit
		local b = extraBilder[id]
		if rest > 0 and not b then
			local f: Frame = neu("Frame", { Name = "Extra_" .. id, LayoutOrder = i, Size = UDim2.fromOffset(mass.eb, mass.eh) }, extraLeiste)
			Glas.tafel(f, 8, W.EXTRA[id].farbe, 0.36)
			local k: Frame = neu("Frame", { Name = "Kasten", BackgroundTransparency = 1, Position = UDim2.fromOffset(2, 1), Size = UDim2.new(0.42, 0, 1, -2) }, f)
			O.bild(k, "extra", id)
			b = { f = f, l = schrift(f, "Zeit", 15, FETT, WEISS, { Position = UDim2.new(0.48, 0, 0, 2), Size = UDim2.new(0.5, 0, 1, -4) }) }
			extraBilder[id] = b
		end
		if b then
			if rest <= 0 then
				b.f:Destroy()
				extraBilder[id] = nil :: any
			else
				setz(b.l, tostring(math.ceil(rest)))
			end
		end
	end
end
local granateArt = ""
function O.vorrat(): (string, number)
	return if stand then stand.art or "" else "", if stand then stand.n or 0 else 0
end
function O.vorratSetzen(art: string, n: number) -- gleich nach dem Wurf, der Stand kommt erst mit der nächsten Sekunde
	if stand then stand.art, stand.n = art, n end
end
O.granatenKnopf = nil :: any -- Handy: der Knopf (Wurf.luau malt nichts, hier kommen Bild und Zahl hinein)
local function granatenBild()
	local art, n = O.vorrat()
	local touch = eingabe() == "touch"
	granate.Visible = not touch and art ~= "" and wurzel() ~= nil and not (O.verdeckt and O.verdeckt())
	setz(granateZahl, tostring(n))
	setz(granateTaste, if eingabe() == "pad" then "R1" else "G")
	granateZahl.TextColor3 = if n > 0 then WEISS else ROT
	local k = O.granatenKnopf
	if k then
		local z = k:FindFirstChild("Zahl") or schrift(k, "Zahl", 15, FETT, WEISS, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, -0.04), Size = UDim2.fromScale(0.36, 0.36), TextXAlignment = Enum.TextXAlignment.Center, TextStrokeTransparency = 0.3, ZIndex = 5 })
		setz(z, tostring(n))
		z.TextColor3 = if n > 0 then WEISS else ROT
	end
	if art ~= granateArt and W.GRANATE[art] then
		granateArt = art
		for _, x in if k then { granateBild, k } else { granateBild } do
			local alt = x:FindFirstChild("Bild")
			if alt then alt:Destroy() end
			local vp = O.bild(x, "granate", art)
			if x == k then
				vp.AnchorPoint, vp.Position, vp.Size = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.4), UDim2.fromScale(0.58, 0.58) -- darunter steht das Wort
				vp.ZIndex = 3
				local sym = x:FindFirstChild("Symbol")
				if sym then sym.Visible = false end
			end
		end
	end
end

-- ---------- Stationen in Bewegung ----------
type Gruppe = { teile: { BasePart }, ab: { CFrame }, mitte: CFrame, achse: string, tempo: number, strom: boolean, nr: number, w: number, art: string }
local gruppen: { Gruppe } = {}
local vonNr: { [number]: Gruppe } = {} -- Köpfe der Geschütze, Walzen, Deckel
local moebel: Instance? = nil
local waffen: { [number]: Model } = {}
local laeuft: { [number]: number } = {} -- Falle oder Geschütz läuft bis …
local deckel: Gruppe? = nil
local deckelAuf, deckelZiel = 0, 0
local kistenModell: Instance? = nil
local kiste: any = nil -- { nr, phase, bis, wi, naechst }
local function gruppe(m: Instance, nr: number): Gruppe?
	local mitte = m:GetAttribute("Mitte")
	if typeof(mitte) ~= "CFrame" then return nil end
	local g: Gruppe = { teile = {}, ab = {}, mitte = mitte, achse = tostring(m:GetAttribute("Achse") or "y"), tempo = tonumber(m:GetAttribute("Tempo")) or 0, strom = m:GetAttribute("Strom") == true, nr = nr, w = 0, art = m.Name }
	for _, t in m:GetDescendants() do
		if t:IsA("BasePart") then
			table.insert(g.teile, t)
			local ab: CFrame = mitte:ToObjectSpace(t.CFrame)
			table.insert(g.ab, ab)
		end
	end
	return g
end
local function stellen(g: Gruppe, dreh: CFrame, hin: CFrame?)
	local orte: { CFrame } = {}
	local m = (hin or g.mitte) * dreh
	for i, ab in g.ab do orte[i] = m * ab end
	workspace:BulkMoveTo(g.teile, orte, Enum.BulkMoveMode.FireCFrameChanged)
end
local ACHSE: { [string]: (number) -> CFrame } = {
	x = function(w) return CFrame.Angles(w, 0, 0) end, y = function(w) return CFrame.Angles(0, w, 0) end, z = function(w) return CFrame.Angles(0, 0, w) end,
}
-- Leuchtschilder: Name und Preis auf jede Station, die Chancen auf die Tafel der Zufallskiste. Text.fest übersetzt sie nach einem Sprachwechsel neu
local PUNKTE = 50 -- Bildpunkte je Stud
local function schildGui(teil: BasePart, weit: number): SurfaceGui
	return neu("SurfaceGui", { AutoLocalize = false, Name = "Text", Face = Enum.NormalId.Front, SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud, PixelsPerStud = PUNKTE, LightInfluence = 0, MaxDistance = weit, ZOffset = 1 }, teil)
end
local function schildText(g: SurfaceGui, n: string, gr: number, farbe: Color3, pos: UDim2, groesse: UDim2, aus: Enum.TextXAlignment, text: () -> string)
	local l = schrift(g, n, gr, FETT, farbe, { Position = pos, Size = groesse, TextXAlignment = aus })
	Text.fest(l, text)
end
local MITTIG = Enum.TextXAlignment.Center
local preisSchilder: { [SurfaceGui]: number } = setmetatable({}, { __mode = "k" }) :: any
local preisMal = 1 -- Regel „Preise“ der laufenden Runde (O.stand)
local function beschriften(p: W.Platz, teil: BasePart)
	local g = schildGui(teil, 90)
	local name_, geld = "", 0
	if p.art == "waffe" then
		name_, geld = D.WAFFEN[W.nummer(p.ware)].n, R.ZM_PREIS[p.ware] or 0
	elseif p.art == "automat" then
		name_, geld = W.PERK[p.ware].n, W.PERK[p.ware].preis
	elseif p.art == "granaten" then
		name_, geld = W.GRANATE[p.ware].n, W.GRANATE[p.ware].preis
	elseif p.art == "strom" then
		name_ = "Hauptschalter"
	elseif p.art == "auftrag" or p.art == "sicherung" then
		name_ = if p.art == "auftrag" then "Auftragstafel" else "Sicherungskasten"
	else -- Werkbank, Schmiede, Rüstung: Der Preis steigt mit jeder Stufe, er steht im Kaufhinweis
		name_ = if p.ware == "kraft" then "Waffe verstärken" elseif p.ware == "magazin" then "Mehr Munition" elseif p.ware == "panzer" then "Panzerung" else "Reparatur"
	end
	local zwei = geld > 0
	schildText(g, "Name", if zwei then 30 else 38, WEISS, UDim2.new(0, 10, 0, 3), UDim2.new(1, -20, if zwei then 0.58 else 1, if zwei then -2 else -6), MITTIG, function() return Sprache.t(name_) end)
	if zwei then
		schildText(g, "Preis", 21, GOLD, UDim2.new(0, 10, 0.58, 0), UDim2.new(1, -20, 0.42, -3), MITTIG, function() return Sprache.t(zahl(W.malPreis(geld, preisMal)) .. " Punkte") end)
		preisSchilder[g] = geld
	end
end
local function chancenTafel(teil: BasePart)
	local g = schildGui(teil, 60)
	schildText(g, "Name", 27, GOLD, UDim2.fromOffset(12, 5), UDim2.new(1, -24, 0, 30), MITTIG, function() return Sprache.t("Zufallskiste") end)
	local halb = math.ceil(#W.CHANCEN / 2)
	for i, c in W.CHANCEN do
		local spalte, zeile = (i - 1) // halb, (i - 1) % halb
		local f = neu("Frame", { Name = "Zeile" .. i, BackgroundColor3 = WEISS, BackgroundTransparency = if zeile % 2 == 0 then 0.9 else 0.95, BorderSizePixel = 0, Position = UDim2.new(spalte * 0.5, 7, 0, 40 + zeile * 26), Size = UDim2.new(0.5, -14, 0, 24) }, g)
		neu("Frame", { Name = "Anteil", BackgroundColor3 = GOLD, BackgroundTransparency = 0.55, BorderSizePixel = 0, AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new((c[2] :: number) / 14, 0, 0, 3) }, f)
		schildText(f :: any, "Waffe", 18, WEISS, UDim2.fromOffset(6, 1), UDim2.new(1, -58, 1, -4), Enum.TextXAlignment.Left, function() return Sprache.t(D.WAFFEN[W.nummer(c[1])].n) end)
		schildText(f :: any, "Chance", 18, GOLD, UDim2.new(1, -52, 0, 1), UDim2.new(0, 46, 1, -4), Enum.TextXAlignment.Right, function() return Sprache.zahlen(c[2] .. " %") end)
	end
end
local function moebelLesen()
	local k = workspace:FindFirstChild("Karte")
	local m = k and k:FindFirstChild("ZmMoebel")
	if m ~= moebel then
		moebel = m
		gruppen, vonNr, deckel, kistenModell = {}, {}, nil, nil
		for _, w in waffen do w:Destroy() end
		waffen, laeuft, kiste = {}, {}, nil
		Ausbau.lesen(m, plaetze)
		if m then
			for _, p in m:GetChildren() do
				local nr = tonumber(p:GetAttribute("Nr")) or 0
				if p.Name == "Zufallskiste" then continue end
				local tafel_ = p:FindFirstChild("Schild")
				if tafel_ and plaetze[nr] then beschriften(plaetze[nr], tafel_ :: BasePart) end
				for _, x in p:GetDescendants() do
					if not x:IsA("Model") then continue end
					local g = if x.Name == "Dreher" or x.Name == "Walze" or x.Name == "Kopf" then gruppe(x, nr) else nil
					if g then
						if x.Name == "Dreher" then table.insert(gruppen, g) else vonNr[nr] = g end
					end
				end
			end
		end
	end
	local z = moebel and (moebel :: Instance):FindFirstChild("Zufallskiste")
	if z ~= kistenModell then
		kistenModell = z
		local d = z and z:FindFirstChild("Deckel")
		deckel = if d then gruppe(d, 0) else nil
		deckelAuf, deckelZiel = 0, 0
		local tafel_ = z and z:FindFirstChild("Schild")
		if tafel_ then chancenTafel(tafel_ :: BasePart) end
	end
end

-- Schwebende Waffe über der Kiste
local schau: Model? = nil
local schauWi = 0
local function schauen(wi: number?)
	if schau and wi ~= schauWi then
		schau:Destroy()
		schau = nil
	end
	schauWi = wi or 0
	if not wi or schau then return end
	local m = Bau.waffe(wi, Color3.fromRGB(90, 200, 255), true)
	for _, t in m:GetDescendants() do
		if t:IsA("BasePart") then t.Anchored, t.CanCollide, t.CanQuery, t.CanTouch = true, false, false, false end
	end
	m.Name = "Kistenwaffe"
	m.Parent = workspace:FindFirstChild("Effekte") or workspace
	schau = m
end
local function mittig(m: Model, ort: CFrame) -- die Mitte der Waffe an diese Stelle, längs quer zum Blick
	local cf = m:GetBoundingBox()
	m:PivotTo(ort * cf:Inverse() * m:GetPivot())
end
local function kistenBild(jetzt: number, dt: number)
	if deckel and deckelAuf ~= deckelZiel then
		deckelAuf += math.clamp(deckelZiel - deckelAuf, -dt * 3, dt * 3)
		stellen(deckel, CFrame.Angles(math.rad(105) * deckelAuf, 0, 0))
	end
	local k = kiste
	if not k then return end
	local p = plaetze[k.nr]
	if not p then return end
	local mitte = p.pos + W.vorn(p.blick) * 2.2
	if k.phase == "dreht" then
		local f = math.clamp(1 - (k.bis - jetzt) / W.KISTE.dreht, 0, 1)
		if jetzt >= k.naechst then
			k.naechst = jetzt + 0.09 + f * f * 0.45 -- wird langsamer
			local c = W.CHANCEN[math.random(1, #W.CHANCEN)]
			schauen(W.nummer(c[1]))
			Ton.ton("rk_klack", 1.4 + f * 0.4, 0.25, mitte, 40)
		end
		if schau then mittig(schau, CFrame.new(mitte + Vector3.new(0, 2.6 + f * 2, 0)) * CFrame.Angles(0, math.rad(p.blick) + jetzt * 1.5, 0)) end
	elseif k.phase == "zeigt" then
		if jetzt >= k.bis then
			kiste, deckelZiel = nil, 0
			schauen(nil)
			return
		end
		-- sinkt in den letzten Sekunden zurück in die Kiste
		if schau then mittig(schau, CFrame.new(mitte + Vector3.new(0, 1.6 + 3 * math.clamp((k.bis - jetzt) / 4, 0, 1) + 0.15 * math.sin(jetzt * 2), 0)) * CFrame.Angles(0, math.rad(p.blick) + jetzt, 0)) end
	end
end

-- Waffen an den Wänden: nur die in der Nähe, schlicht. Auf Werkbänken liegt die eigene Waffe
local bankWi: { [number]: number } = {}
local function wandWaffen(pos: Vector3)
	local weit = if Leistung.stufe <= 1 then 36 else 70
	for nr, p in plaetze do
		local bank = p.art == "werkbank"
		if p.art ~= "waffe" and not bank then continue end
		local da = moebel ~= nil and (p.pos - pos).Magnitude < weit and math.abs(p.pos.Y - pos.Y) < 14
		local w = waffen[nr]
		if w and bank and bankWi[nr] ~= waffeWi then -- er hält jetzt eine andere in der Hand
			w:Destroy()
			waffen[nr] = nil :: any
		end
		w = waffen[nr]
		if da and not w then
			local m = Bau.waffe(if bank then waffeWi else W.nummer(p.ware), Color3.fromRGB(255, 200, 80), true)
			for _, t in m:GetDescendants() do
				if t:IsA("BasePart") then t.Anchored, t.CanCollide, t.CanQuery, t.CanTouch, t.CastShadow = true, false, false, false, false end
			end
			m.Name = "Wandwaffe"
			local gr = m:GetExtentsSize()
			local lang = math.max(gr.X, gr.Z)
			if lang > 0.1 then m:ScaleTo(math.min((if bank then 3.4 else 4.6) / lang, if bank then 1.5 else 1.8)) end
			mittig(m, CFrame.new(p.pos + W.vorn(p.blick) * (if bank then 1.75 else 0.5) + Vector3.new(0, if bank then 3.75 else 4.6, 0)) * CFrame.Angles(0, math.rad(p.blick + 90), 0))
			m.Parent = workspace:FindFirstChild("Effekte") or workspace
			waffen[nr] = m
			bankWi[nr] = waffeWi
		elseif w and not da then
			w:Destroy()
			waffen[nr] = nil :: any
		end
	end
end

-- Werkbank: Beim Verbessern sprühen Funken über der Waffe, dreimal kurz wie beim Schleifen
local function bankFunken(p: W.Platz)
	local farbe = if p.ware == "kraft" then Color3.fromRGB(255, 190, 90) else Color3.fromRGB(150, 215, 255)
	Zmbild.welle(p.kauf + Vector3.new(0, 0.1, 0), 4, farbe, 0.5)
	if Leistung.stufe <= 1 then return end
	local t: Part = neu("Part", { Name = "Funken", Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, Transparency = 1, Size = Vector3.new(1.6, 0.2, 0.2), CFrame = CFrame.new(p.pos + W.vorn(p.blick) * 1.75 + Vector3.new(0, 3.8, 0)) * CFrame.Angles(0, math.rad(p.blick), 0) }, workspace:FindFirstChild("Effekte") or workspace)
	local e: ParticleEmitter = neu("ParticleEmitter", { Enabled = false, Texture = "rbxasset://textures/particles/sparkles_main.dds", Color = ColorSequence.new(farbe, Color3.fromRGB(255, 96, 30)), LightEmission = 1, Lifetime = NumberRange.new(0.25, 0.6), Speed = NumberRange.new(9, 18), SpreadAngle = Vector2.new(50, 50),
		Acceleration = Vector3.new(0, -34, 0), Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.22), NumberSequenceKeypoint.new(1, 0.02) }), Orientation = Enum.ParticleOrientation.VelocityParallel, Drag = 1.5 }, t)
	local licht: PointLight = neu("PointLight", { Color = farbe, Range = 12, Brightness = 0 }, t)
	task.spawn(function()
		for i = 1, 3 do
			e:Emit(if Leistung.stufe >= 3 then 18 else 9)
			licht.Brightness = 2.6
			task.wait(0.07)
			licht.Brightness = 0.4
			task.wait(0.11)
		end
		licht.Brightness = 0
		task.wait(0.7)
		t:Destroy()
	end)
end
-- Partikel der laufenden Fallen: je Falle eine Handvoll Quellen, „Niedrig“ nur eine
local quellen: { [number]: { Part } } = {}
local function falleAn(nr: number, sek: number)
	laeuft[nr] = os.clock() + sek
	Ausbau.an(nr, sek)
	local p = plaetze[nr]
	if not p or p.art ~= "falle" then return end
	local f = W.FALLE[p.ware]
	local l: { Part } = {}
	local ordner = workspace:FindFirstChild("Effekte") or workspace
	local n = if p.ware == "schleuder" then 0 elseif Leistung.stufe <= 1 then 1 elseif Leistung.stufe == 2 then 2 else 3
	for x = 1, n do
		for y = 1, n do
			local basis = CFrame.new(p.pos) * CFrame.Angles(0, math.rad(p.blick), 0)
			local t: Part = neu("Part", { Name = "Fallenquelle", Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, Transparency = 1, Size = Vector3.new(if p.ware == "dampf" then 1 else f.b / n, 0.2, f.t / n),
				CFrame = basis * CFrame.new((x - (n + 1) / 2) * f.b / n * 0.85, 0.3, (y - (n + 1) / 2) * f.t / n * 0.85) }, ordner)
			local e: ParticleEmitter = neu("ParticleEmitter", { EmissionDirection = Enum.NormalId.Top, Color = ColorSequence.new(f.farbe), LightEmission = if p.ware == "dampf" then 0.1 else 1 })
			if p.ware == "dampf" then
				e.Texture = "rbxasset://textures/particles/smoke_main.dds"
				e.Rate, e.Lifetime, e.Speed, e.SpreadAngle = 14, NumberRange.new(0.7, 1.2), NumberRange.new(7, 11), Vector2.new(12, 12)
				e.Size, e.Transparency = NumberSequence.new(1, 3.4), NumberSequence.new(0.55, 1)
			else
				e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
				e.Rate, e.Lifetime, e.Speed, e.SpreadAngle = if p.ware == "gitter" then 26 else 14, NumberRange.new(0.15, 0.4), NumberRange.new(5, 12), Vector2.new(60, 60)
				e.Size, e.Transparency = NumberSequence.new(0.35, 0), NumberSequence.new(0, 0.4)
			end
			e.Parent = t
			table.insert(l, t)
		end
	end
	quellen[nr] = l
	Ton.ton(if p.ware == "gitter" then "rk_blitz" elseif p.ware == "saege" or f.neu then "rk_luke" else "rk_dampf", 1, 0.7, p.pos, 80)
end
local function falleAus(nr: number)
	laeuft[nr] = nil :: any
	Ausbau.aus(nr)
	for _, t in quellen[nr] or {} do t:Destroy() end
	quellen[nr] = nil :: any
end
O.falleAus = falleAus

-- Leuchtspur des Geschützes: drei Striche im Vorrat
local spuren: { { t: Part, bis: number } } = {}
local spurNr = 0
local function salve(nr: number, nach: Vector3)
	local g, p = vonNr[nr], plaetze[nr]
	if not g or not p then return end
	local kopf = p.pos + Vector3.new(0, 4.5, 0)
	local flach = Vector3.new(nach.X - kopf.X, 0, nach.Z - kopf.Z)
	if flach.Magnitude > 0.5 then stellen(g, CFrame.new(), CFrame.lookAt(kopf, kopf + flach)) end
	spurNr = spurNr % 3 + 1
	local s = spuren[spurNr]
	if not s or not s.t.Parent then
		s = { t = neu("Part", { Name = "Geschuetzspur", Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false, Material = Enum.Material.Neon, Color = Color3.fromRGB(255, 214, 120) }, workspace:FindFirstChild("Effekte") or workspace), bis = 0 }
		spuren[spurNr] = s
	end
	local von = kopf + (if flach.Magnitude > 0.5 then flach.Unit * 1.9 else Vector3.zero)
	s.t.Size = Vector3.new(0.12, 0.12, (nach - von).Magnitude)
	s.t.CFrame = CFrame.lookAt((von + nach) / 2, nach)
	s.t.Transparency = 0.1
	s.bis = os.clock() + 0.07
	Ton.ton("rk_flak", 1.6, 0.22, kopf, 60)
end

-- Extras am Boden
type Liegt = { m: Model, schild: BillboardGui, licht: PointLight?, pos: Vector3, bis: number }
local liegt: { [number]: Liegt } = {}
local function extraHin(nr: number, art: string, pos: Vector3, sek: number)
	local g = gui
	if liegt[nr] or not W.EXTRA[art] or sek <= 0 or not g then return end
	local m = Mo.bild("extra", art)
	m.Name = "Extra"
	local anker: Part = neu("Part", { Name = "Licht", Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, Transparency = 1, Size = Vector3.new(0.2, 0.2, 0.2) }, m)
	local licht: PointLight? = if Leistung.stufe >= 2 then neu("PointLight", { Range = 12, Brightness = 2, Color = W.EXTRA[art].farbe, Shadows = false }, anker) else nil
	local schild: BillboardGui = neu("BillboardGui", { AutoLocalize = false, Name = "Schild", Size = UDim2.fromOffset(150, 22), StudsOffset = Vector3.new(0, 2, 0), MaxDistance = 60, LightInfluence = 0, Adornee = anker }, g)
	local l = schrift(schild, "Name", 16, FETT, W.EXTRA[art].farbe:Lerp(WEISS, 0.3), { Size = UDim2.fromScale(1, 1), TextXAlignment = Enum.TextXAlignment.Center, TextStrokeTransparency = 0.3 })
	l.Text = W.EXTRA[art].n
	m.Parent = workspace:FindFirstChild("Effekte") or workspace
	liegt[nr] = { m = m, schild = schild, licht = licht, pos = pos, bis = os.clock() + sek }
	m:PivotTo(CFrame.new(pos))
	Ton.ton("geladen", 1.3, 0.5, pos, 70)
end
local function extraWeg(nr: number)
	local e = liegt[nr]
	if e then
		e.m:Destroy()
		e.schild:Destroy()
	end
	liegt[nr] = nil :: any
end

-- ---------- Stand ----------
function O.stand(s: any)
	local z = if type(s) == "table" and s.modus == "zm" and s.phase == "spiel" and type(s.zm) == "table" and not s.untaetig then s.zm.kauf else nil
	ganz = s
	if type(z) ~= "table" or not karte then
		stand, fund = nil, nil
		Ausbau.stand(nil)
		if gui then gui.Enabled = false end
		if O.nutzen then O.nutzen(false) end
		for nr in liegt do extraWeg(nr) end
		for nr in laeuft do falleAus(nr) end
		schauen(nil)
		for nr, w in waffen do
			w:Destroy()
			waffen[nr] = nil :: any
		end
		return
	end
	stand, empfangen = z, os.clock()
	if (z.mal or 1) ~= preisMal then
		preisMal = z.mal or 1
		for g, geld in preisSchilder do
			local l = g:FindFirstChild("Preis")
			if l and l:IsA("TextLabel") then l.Text = Sprache.t(zahl(W.malPreis(geld, preisMal)) .. " Punkte") end
		end
	end
	Ausbau.stand(z.ziele)
	if not gui then
		gui = aufbauen()
		local v = if workspace.CurrentCamera then workspace.CurrentCamera.ViewportSize else Vector2.new(1280, 720)
		O.anordnen(v.X, v.Y, eingabe() == "touch")
	end
	(gui :: ScreenGui).Enabled = true
	table.clear(offen)
	for _, id in z.offen or {} do offen[id] = true end
	perksBild()
	extrasBild()
	granatenBild()
	-- wer später dazukommt, sieht auch, was schon liegt
	local da: { [number]: boolean } = {}
	for _, e in z.extras or {} do
		da[e.nr] = true
		extraHin(e.nr, e.art, e.pos, e.sek)
	end
	for nr in liegt do
		if not da[nr] and os.clock() > liegt[nr].bis - W.EXTRA_LIEGT + 2 then extraWeg(nr) end
	end
end

-- Vor einer Station: der Fahrplan mit allen Stationen, von oben (Dach) nach unten (Keller)
function O.fahrplan(f: Fund)
	local nr = tonumber(string.match(f.id, "%d+")) or 0
	local auf: { [number]: boolean } = {}
	for _, n in stand.halte or {} do auf[n] = true end
	local l: { Fahrplan.Halt } = {}
	for _, p in plaetze do
		if p.art == "bahn" then
			local r = karte.RAEUME[p.raum]
			table.insert(l, { nr = p.nr, n = r.n, etage = r.ebene, auf = auf[p.nr] == true, hier = p.nr == nr })
		end
	end
	table.sort(l, function(a: Fahrplan.Halt, b: Fahrplan.Halt): boolean return if a.etage == b.etage then a.nr < b.nr else a.etage > b.etage end)
	Fahrplan.eingabe = O.eingabe
	Fahrplan.zeigen(nr, l, zahl(f.a.preis) .. " Punkte", function(ziel: number) Netz.holen("Aktion"):FireServer("zmOrt", "fahrt:" .. nr .. "_" .. ziel) end)
end

-- E, Y oder NUTZEN gedrückt. Wahr: Hier gab es etwas zu kaufen, die Taste ist verbraucht
function O.druck(): boolean
	local f = O.suchen()
	fund = f
	if not f then return false end
	if f.frei and f.art == "bahn" and f.a.preis <= punkte() then
		O.fahrplan(f)
		return true
	end
	if f.frei then
		if f.a.preis > punkte() then Ton.ton("leer", 0.8, 0.5) end
		Netz.holen("Aktion"):FireServer("zmOrt", f.id)
	else
		Ton.ton("leer", 0.8, 0.5)
	end
	return true
end

-- ---------- Was der Server meldet ----------
function O.effekt(art: string, e: any)
	if type(e) ~= "table" then return end
	Ausbau.effekt(art, e)
	local ich = e.id == spieler.UserId
	local p = if type(e.nr) == "number" then plaetze[e.nr] else nil
	if art == "zmKauf" and p then
		local ort = p.pos + Vector3.new(0, 3, 0)
		Ton.ton("kauf", 1, if ich then 0.7 else 0.35, if ich then nil else ort, 50)
		if ich then Warenkarte.gekauft() end
		if p.art == "automat" then
			Zmbild.welle(p.kauf + Vector3.new(0, 0.1, 0), 4, W.PERK[p.ware].farbe, 0.6)
			if ich then Ton.ton("level", 1.1, 0.5) end
		elseif p.art == "werkbank" then
			Ton.ton("rk_klack", if p.ware == "kraft" then 0.9 else 1.3, 1, ort, 60)
			bankFunken(p)
		elseif p.art == "schmiede" then
			Ton.ton("rk_klack", 0.8, 1, ort, 70)
			local m = moebel and (moebel :: Instance):FindFirstChild("Platz" .. p.nr)
			local stempel = m and m:FindFirstChild("Stempel")
			if stempel and stempel:IsA("BasePart") then
				local cf = stempel.CFrame
				task.spawn(function()
					for i = 1, 12 do
						if not stempel.Parent then return end
						stempel.CFrame = cf * CFrame.new(0, -1.5 * math.sin(math.pi * i / 12), 0)
						task.wait(0.03)
					end
					stempel.CFrame = cf
				end)
			end
		end
	elseif art == "zmTuer" and typeof(e.pos) == "Vector3" then
		Ton.ton(if e.art == "schutt" then "rk_truemmer" else "rk_luke", 1, 0.9, e.pos, 90)
		if type(e.id) == "string" then offen[e.id] = true end
	elseif art == "zmStrom" and typeof(e.pos) == "Vector3" then
		Ton.ton("rk_emp", 1.2, 0.8)
		Zmbild.welle(e.pos, 30, Color3.fromRGB(127, 231, 255), 1)
		if stand then stand.strom = true end
	elseif art == "zmLage" and p then
		if e.an then falleAn(p.nr, tonumber(e.sek) or 20) else falleAus(p.nr) end
		if stand and stand.lagen then stand.lagen[tostring(p.nr)] = if e.an then "an" else "ruht" end
	elseif art == "zmSalve" and typeof(e.nach) == "Vector3" and p then
		salve(p.nr, e.nach)
	elseif art == "zmKiste" and p then
		local jetzt = os.clock()
		local ort = p.pos + Vector3.new(0, 2, 0)
		if e.phase == "dreht" then
			kiste, deckelZiel = { nr = p.nr, phase = "dreht", bis = jetzt + (tonumber(e.sek) or 3), naechst = jetzt }, 1
			Ton.ton("kiste", 1, 0.8, ort, 60)
		elseif e.phase == "zeigt" and type(e.wi) == "number" and D.WAFFEN[e.wi] then
			kiste, deckelZiel = { nr = p.nr, phase = "zeigt", bis = jetzt + (tonumber(e.sek) or 10), wi = e.wi }, 1
			schauen(e.wi)
			Ton.ton("selten3", 1, 0.7, ort, 60)
			if stand and stand.kiste then stand.kiste.phase, stand.kiste.wi, stand.kiste.ich = "zeigt", e.wi, ich end
		else
			kiste, deckelZiel = nil, 0
			schauen(nil)
			if stand and stand.kiste and e.phase == "zu" then stand.kiste.phase = "frei" end
			if e.phase == "weg" then
				if stand and stand.kiste and type(e.nach) == "number" then stand.kiste.nr, stand.kiste.phase = e.nach, "frei" end
				Zmbild.welle(p.pos + W.vorn(p.blick) * 2.2 + Vector3.new(0, 0.6, 0), 6, GOLD, 0.7)
				Ton.ton("rk_dampf", 1.2, 0.6, ort, 60)
			end
		end
	elseif art == "zmBahnAb" and p then
		Ton.ton("rk_luke", 1.4, 0.7, p.pos, 60)
		Zmbild.welle(p.pos + Vector3.new(0, 0.4, 0), 4.4, Color3.fromRGB(80, 190, 255), tonumber(e.sek) or 1)
	elseif art == "zmBahn" and typeof(e.von) == "Vector3" and typeof(e.nach) == "Vector3" then
		for _, x in { e.von, e.nach } do
			Zmbild.welle(x - Vector3.new(0, 2, 0), 5, Color3.fromRGB(80, 190, 255), 0.5)
			Ton.ton("rk_zisch", 0.9, 0.7, x, 60)
		end
	elseif art == "zmExtra" and type(e.nr) == "number" and typeof(e.pos) == "Vector3" then
		extraHin(e.nr, tostring(e.art), e.pos, tonumber(e.sek) or W.EXTRA_LIEGT)
	elseif art == "zmExtraDa" and type(e.nr) == "number" and W.EXTRA[e.art] then
		extraWeg(e.nr)
		Ton.ton(if e.art == "kaputt" then "rk_druck" elseif e.art == "schutz" then "schild" else "medaille", 1, 0.8)
		if stand and e.art ~= "voll" and e.art ~= "kaputt" then
			stand[e.art] = (tonumber(e.sek) or 0) + os.clock() - empfangen
			extrasBild()
		end
		if O.ansage then O.ansage(W.EXTRA[e.art].n, W.EXTRA[e.art].farbe) end
	elseif art == "zmHilfe" then
		hilfeSek = tonumber(e.sek) or 0
		hilfeBis = os.clock() + hilfeSek
	elseif art == "zmKern" and typeof(e.pos) == "Vector3" then
		Zmbild.welle(e.pos - Vector3.new(0, 2.2, 0), 12, Color3.fromRGB(120, 220, 255), 0.7)
		Ton.ton("schild", 0.7, 0.8, e.pos, 90)
	end
end
O.ansage = nil :: ((string, Color3) -> ())? -- Main.client: Schriftzug in der Mitte

-- ---------- Jedes Bild ----------
local suchAb, langsamAb, bewegtAb = 0, 0, 0
function O.takt(dt: number)
	local jetzt = os.clock()
	if not stand or not gui then
		Fahrplan.zu()
		return
	end
	local cam = workspace.CurrentCamera
	local pos = if cam then cam.CFrame.Position else Vector3.zero
	if jetzt >= suchAb then
		suchAb = jetzt + 0.12
		fund = O.suchen()
		if Fahrplan.offen and (not fund or fund.id ~= W.platzId(Fahrplan.nr)) then Fahrplan.zu() end -- weggegangen, gefallen oder Match vorbei
		hinweisBild(jetzt)
	elseif hilfeBis > jetzt then
		hinweisBild(jetzt)
	end
	if jetzt >= langsamAb then
		langsamAb = jetzt + 0.5
		local v = if cam then cam.ViewportSize else Vector2.new(1280, 720)
		if v.X > 1 and (v.X ~= mass.b or v.Y ~= mass.h or (eingabe() == "touch") ~= mass.touch) then O.anordnen(v.X, v.Y, eingabe() == "touch") end
		moebelLesen()
		wandWaffen(pos)
		extrasBild()
		granatenBild()
		for nr, bis in laeuft do
			if jetzt > bis + 1 then falleAus(nr) end -- die Meldung ging verloren
		end
	end
	Warenkarte.takt(dt)
	-- Räder, Ringe, Schüsseln: nur in der Nähe, auf „Niedrig“ zehnmal, sonst dreißigmal in der Sekunde
	local takt = if Leistung.stufe <= 1 then 0.1 else 1 / 30
	if jetzt >= bewegtAb then
		local d = math.min(0.2, jetzt - bewegtAb + takt)
		bewegtAb = jetzt + takt
		local weit = if Leistung.stufe <= 1 then 28 elseif Leistung.stufe == 2 then 55 else 80
		for _, g in gruppen do
			if g.strom and not stand.strom then continue end
			local v = g.mitte.Position - pos
			if v.Magnitude > weit or math.abs(v.Y) > 16 then continue end
			g.w = (g.w + math.rad(g.tempo) * d) % (math.pi * 2)
			stellen(g, ACHSE[g.achse](g.w))
		end
		for nr in laeuft do
			local g = vonNr[nr]
			if g and g.art == "Walze" then
				g.w = (g.w + math.rad(700) * d) % (math.pi * 2)
				stellen(g, CFrame.Angles(g.w, 0, 0), g.mitte + Vector3.new(0, 0.7, 0)) -- läuft: Die Klingen stehen höher heraus
			end
		end
	end
	kistenBild(jetzt, dt)
	Ausbau.takt(pos)
	for _, s in spuren do
		if s.bis > 0 and jetzt > s.bis then
			s.bis = 0
			s.t.Transparency = 1
		end
	end
	for nr, e in liegt do
		if jetzt >= e.bis then
			extraWeg(nr)
			continue
		end
		e.m:PivotTo(CFrame.new(e.pos + Vector3.new(0, 0.3 * math.sin(jetzt * 2.4), 0)) * CFrame.Angles(0, jetzt * 1.6, 0))
		if e.licht then e.licht.Brightness = if e.bis - jetzt < 6 then 1 + math.sin(jetzt * 9) else 2 end -- gleich ist es weg
	end
end

function O.start()
	Ausbau.ansage = function(t: string, farbe: Color3) if O.ansage then O.ansage(t, farbe) end end
	Netz.holen("Effekt").OnClientEvent:Connect(O.effekt)
	RunService:BindToRenderStep("BlechduellZmOrte", Enum.RenderPriority.Last.Value, O.takt)
end

return O
