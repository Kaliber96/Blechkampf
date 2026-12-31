--!strict
-- Zombies, Bild vom Ausbau der Karte: Schleuderplatte, Stampfkolben und Funkenspule in Bewegung, die Auftragstafeln, der Sicherungskasten, die Drohne mit der Versorgungskiste und die drei Sicherungen.
-- Entschieden wird hier nichts (server/ZmZiele.luau). ZmOrte.luau ruft an: lesen, stand, an, aus, suchen, effekt und takt.
local os = require(game:GetService("ReplicatedStorage").Shared.Uhr).os -- die Spieluhr (steht in der Pause)
local RS = game:GetService("ReplicatedStorage")
local W = require(RS.Shared.ZmWaren)
local Plan = require(RS.Shared.ZmPlan)
local Mo = require(RS.Shared.ZmMoebel)
local Sprache = require(RS.Shared.Sprache)
local Ton = require(script.Parent.Ton)
local Leistung = require(script.Parent.Leistung)
local Zmbild = require(script.Parent.Zmbild)
local Text = require(script.Parent.Text)

local A = {}
local rgb = Color3.fromRGB
local WEISS, GOLD, GRUEN, ROT, GRAU = rgb(244, 248, 255), rgb(255, 208, 84), rgb(80, 232, 160), rgb(255, 128, 112), rgb(190, 200, 216)
local FUNKE, SICHER = rgb(170, 150, 255), rgb(255, 206, 90)
local FETT = Enum.Font.GothamBold
local WEG = CFrame.new(0, -500, 0)
A.ansage = nil :: ((string, Color3) -> ())?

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

-- ---------- Was an den Stationen beweglich ist ----------
type Gelenk = { teile: { BasePart }, ab: { CFrame }, mitte: CFrame, lage: number } -- lage: So steht es gerade (Winkel oder Höhe), 0 = Ruhe
type Maschine = { platte: Gelenk?, kolben: { Gelenk }, von: number, bis: number, wurf: number }
local maschinen: { [number]: Maschine } = {}
local tafeln: { { kopf: TextLabel, satz: TextLabel, stand: TextLabel } } = {}
local faecher: { { teile: { BasePart }, zeiger: BasePart? } } = {}
local kastenOrt: Vector3? = nil
local plaetze: { W.Platz } = {}
local function gelenk(m: Instance): Gelenk?
	local mitte = m:GetAttribute("Mitte")
	if typeof(mitte) ~= "CFrame" then return nil end
	local g: Gelenk = { teile = {}, ab = {}, mitte = mitte, lage = 0 }
	for _, t in m:GetDescendants() do
		if t:IsA("BasePart") then
			table.insert(g.teile, t)
			local ab: CFrame = mitte:ToObjectSpace(t.CFrame)
			table.insert(g.ab, ab)
		end
	end
	return g
end
local function stellen(g: Gelenk, lage: number, cf: CFrame)
	if g.lage == lage then return end
	g.lage = lage
	local orte: { CFrame } = {}
	local m = g.mitte * cf
	for i, ab in g.ab do orte[i] = m * ab end
	workspace:BulkMoveTo(g.teile, orte, Enum.BulkMoveMode.FireCFrameChanged)
end
local function tafelBauen(teil: BasePart)
	local g = neu("SurfaceGui", { AutoLocalize = false, Name = "Text", Face = Enum.NormalId.Front, SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud, PixelsPerStud = 50, LightInfluence = 0, MaxDistance = 70, ZOffset = 1 }, teil)
	local function zeile(n: string, y: number, h: number, gr: number, farbe: Color3): TextLabel
		local l: TextLabel = neu("TextLabel", { Name = n, BackgroundTransparency = 1, Text = "", Font = FETT, TextColor3 = farbe, TextScaled = true, TextWrapped = true, Position = UDim2.new(0, 10, y, 0), Size = UDim2.new(1, -20, h, 0) }, g)
		neu("UITextSizeConstraint", { MaxTextSize = gr, MinTextSize = 8 }, l)
		return l
	end
	table.insert(tafeln, { kopf = zeile("Kopf", 0.04, 0.24, 24, GOLD), satz = zeile("Satz", 0.3, 0.42, 23, WEISS), stand = zeile("Stand", 0.74, 0.22, 22, GRAU) })
end
-- Neue Karte oder neue Möbel (ZmOrte.moebelLesen); nil = es gibt keine mehr
function A.lesen(moebel: Instance?, orte: { W.Platz })
	plaetze = orte
	maschinen, tafeln, faecher, kastenOrt = {}, {}, {}, nil
	if not moebel then return end
	for _, p in moebel:GetChildren() do
		local nr = tonumber(p:GetAttribute("Nr")) or 0
		local x = plaetze[nr]
		if not x then continue end
		if x.art == "falle" and (x.ware == "schleuder" or x.ware == "kolben") then
			local m: Maschine = { platte = nil, kolben = {}, von = 0, bis = 0, wurf = -9 }
			local pl = p:FindFirstChild("Platte")
			if pl then m.platte = gelenk(pl) end
			for r = 1, W.KOLBEN_REIHEN do
				local k = p:FindFirstChild("Kolben" .. r)
				local g = if k then gelenk(k) else nil
				if g then table.insert(m.kolben, g) end
			end
			maschinen[nr] = m
		elseif x.art == "auftrag" then
			local t = p:FindFirstChild("Tafel")
			if t and t:IsA("BasePart") then tafelBauen(t) end
		elseif x.art == "sicherung" then
			kastenOrt = x.kauf
			for i = 1, Plan.TEILE do
				local f = p:FindFirstChild("Fach" .. i)
				local l: { BasePart } = {}
				for _, t in if f then f:GetDescendants() else {} do
					if t:IsA("BasePart") then table.insert(l, t) end
				end
				faecher[i] = { teile = l, zeiger = p:FindFirstChild("Zeiger" .. i) :: BasePart? }
			end
		end
	end
	A.neuMalen()
end
function A.an(nr: number, sek: number)
	local m = maschinen[nr]
	if m then m.von, m.bis = os.clock(), os.clock() + sek end
end
local function ruhe(m: Maschine)
	if m.platte then stellen(m.platte, 0, CFrame.new()) end
	for _, g in m.kolben do stellen(g, 0, CFrame.new()) end
end
function A.aus(nr: number)
	local m = maschinen[nr]
	if not m then return end
	m.bis = 0
	ruhe(m)
end
A.HUB = 1.6 -- so weit kommt ein Kolben heraus (Studs)
A.KLAPP = 58 -- so weit klappt die Platte auf (Grad)
local function maschinenBild(jetzt: number, pos: Vector3, weit: number)
	for nr, m in maschinen do
		if m.bis <= 0 then continue end
		if jetzt > m.bis then
			m.bis = 0
			ruhe(m)
			continue
		end
		local v = plaetze[nr].pos - pos
		if v.Magnitude > weit or math.abs(v.Y) > 16 then continue end
		if m.platte then
			local t = jetzt - m.wurf
			local w = if t < 0.1 then t / 0.1 elseif t < 0.9 then 1 - (t - 0.1) / 0.8 else 0 -- schnellt hoch, sinkt langsam zurück
			stellen(m.platte, w, CFrame.Angles(math.rad(A.KLAPP) * w, 0, 0))
		end
		local takt = (jetzt - m.von) / W.FALLEN_TAKT
		local reihe, teil = math.floor(takt) % W.KOLBEN_REIHEN + 1, takt % 1
		for i, g in m.kolben do
			local h = if i == reihe then math.min(1, teil / 0.18) elseif i % W.KOLBEN_REIHEN + 1 == reihe then math.max(0, 1 - teil / 0.8) else 0
			stellen(g, h, CFrame.new(0, A.HUB * h, 0))
		end
	end
end

-- ---------- Funkenspule: gezackte Blitze aus dem Vorrat ----------
local blitze: { { t: Part, bis: number } } = {}
local blitzNr = 0
local function strich(a: Vector3, b: Vector3, dick: number)
	blitzNr = blitzNr % 16 + 1
	local s = blitze[blitzNr]
	if not s or not s.t.Parent then
		s = { t = luft("Spulenfunke", { Material = Enum.Material.Neon, Color = FUNKE }), bis = 0 }
		blitze[blitzNr] = s
	end
	local lang = (b - a).Magnitude
	if lang < 0.05 then return end
	s.t.Size = Vector3.new(dick, dick, lang)
	s.t.CFrame = CFrame.lookAt((a + b) / 2, b)
	s.t.Transparency = 0.05
	s.bis = os.clock() + 0.14
end
local function funken(nr: number, orte: { any })
	local p = plaetze[nr]
	if not p then return end
	local von = p.pos + Vector3.new(0, 5.2, 0)
	for i, nach in orte do
		if typeof(nach) ~= "Vector3" or i > W.SPULE.ziele then continue end
		if Leistung.stufe <= 1 then
			strich(von, nach, 0.14)
			continue
		end
		local a = von
		for j = 1, 3 do
			local b = if j == 3 then nach else von:Lerp(nach, j / 4 + 0.1) + Vector3.new(math.random() - 0.5, math.random() - 0.3, math.random() - 0.5) * 2.4
			strich(a, b, 0.2 - j * 0.03)
			a = b
		end
	end
	Ton.ton("rk_blitz", 1.7, 0.3, von, 60)
end

-- ---------- Versorgungskiste ----------
type Kiste = { nr: number, m: Model, drohne: Model?, saeule: Part, schild: BillboardGui, pos: Vector3, hoch: number, da: number, bis: number, unten: boolean, inhalt: string }
local kiste: Kiste? = nil
local genommen = 0 -- Nummer der zuletzt geöffneten: Der Stand hinkt eine Sekunde nach
local function kisteWeg()
	local k = kiste
	if not k then return end
	kiste = nil
	k.m:Destroy()
	k.saeule:Destroy()
	k.schild:Destroy()
	if k.drohne then k.drohne:Destroy() end
end
local function kisteHin(nr: number, pos: Vector3, hoch: number, inhalt: string, sek: number, rest: number)
	if nr <= genommen or (kiste and kiste.nr == nr) then return end
	kisteWeg()
	local m = Mo.bild("ware", "abwurf")
	m.Name = "Versorgungskiste"
	m.Parent = ordner()
	local drohne: Model? = nil
	if sek > 0 then
		drohne = Mo.bild("ware", "drohne");
		(drohne :: Model).Name = "Drohne";
		(drohne :: Model).Parent = ordner()
		Ton.ton("rk_zisch", 0.7, 0.8, pos + Vector3.new(0, hoch, 0), 120)
	end
	local lang = math.min(hoch + 3, 30)
	local saeule = luft("Lichtsaeule", { Shape = Enum.PartType.Cylinder, Material = Enum.Material.Neon, Color = GRUEN, Transparency = 0.8, Size = Vector3.new(lang, 0.7, 0.7) })
	saeule.CFrame = CFrame.new(pos + Vector3.new(0, lang / 2, 0)) * CFrame.Angles(0, 0, math.pi / 2)
	local schild: BillboardGui = neu("BillboardGui", { AutoLocalize = false, Name = "Schild", Size = UDim2.fromOffset(190, 24), StudsOffsetWorldSpace = Vector3.new(0, math.min(6, lang * 0.4), 0), MaxDistance = 170, AlwaysOnTop = true, LightInfluence = 0, Adornee = saeule }, saeule)
	local l: TextLabel = neu("TextLabel", { Name = "Name", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Font = FETT, TextColor3 = GRUEN:Lerp(WEISS, 0.35), TextScaled = true, TextStrokeTransparency = 0.3, Text = Sprache.t(Plan.inhalt(inhalt).n) }, schild)
	neu("UITextSizeConstraint", { MaxTextSize = 16, MinTextSize = 8 }, l)
	local jetzt = os.clock()
	kiste = { nr = nr, m = m, drohne = drohne, saeule = saeule, schild = schild, pos = pos, hoch = hoch, da = jetzt + sek, bis = jetzt + rest, unten = false, inhalt = inhalt }
end
local function kistenBild(jetzt: number)
	local k = kiste
	if not k then return end
	if jetzt >= k.bis then
		kisteWeg()
		return
	end
	local rest = k.da - jetzt
	if rest > 0 then
		local f = math.clamp(rest / Plan.ABWURF.fall, 0, 1)
		local h = k.hoch * f
		k.m:PivotTo(CFrame.new(k.pos + Vector3.new(0, 1.15 + h, 0)) * CFrame.Angles(math.sin(jetzt * 1.7) * 0.06, jetzt * 0.3, math.sin(jetzt * 1.3) * 0.06))
		if k.drohne then k.drohne:PivotTo(CFrame.new(k.pos + Vector3.new(0, 4.2 + h, 0)) * CFrame.Angles(0, jetzt * 0.3, math.sin(jetzt * 2) * 0.05)) end
		return
	end
	if not k.unten then
		k.unten = true
		k.m:PivotTo(CFrame.new(k.pos + Vector3.new(0, 1.15, 0)) * CFrame.Angles(0, k.da * 0.3, 0))
		if rest > -2 then
			Zmbild.welle(k.pos + Vector3.new(0, 0.1, 0), 7, GRUEN, 0.6)
			Ton.ton("rk_luke", 0.9, 0.8, k.pos, 90)
		end
	end
	local d = k.drohne
	if d then -- sie fliegt leer davon
		if rest < -2.2 then
			d:Destroy()
			k.drohne = nil
		else
			local w = -rest / 2.2
			d:PivotTo(CFrame.new(k.pos + Vector3.new(0, 4.2 + k.hoch * w * w, 0)) * CFrame.Angles(0, k.da * 0.3 + w * 3, 0.1 * w))
		end
	end
end

-- ---------- Sicherungen ----------
type Teil = { m: Model, pos: Vector3 }
local teile: { [number]: Teil } = {}
local teilWeg: { [number]: number } = {} -- eben genommen: nicht gleich wieder hinstellen
local function teilRaus(nr: number)
	local t = teile[nr]
	if t then t.m:Destroy() end
	teile[nr] = nil :: any
end
local function teilHin(nr: number, pos: Vector3)
	if teile[nr] or os.clock() < (teilWeg[nr] or 0) then return end
	local m = Mo.bild("ware", "sicherung")
	m.Name = "Sicherung"
	m:ScaleTo(0.8)
	if Leistung.stufe >= 2 then
		local p = luft("Licht", { Transparency = 1, Size = Vector3.new(0.2, 0.2, 0.2), CFrame = CFrame.new() })
		neu("PointLight", { Range = 9, Brightness = 1.6, Color = SICHER, Shadows = false }, p)
		p.Parent = m
	end
	m.Parent = ordner()
	m:PivotTo(CFrame.new(pos + Vector3.new(0, 1.7, 0)))
	teile[nr] = { m = m, pos = pos }
end

-- ---------- Stand ----------
local stand: any = nil -- s.zm.kauf.ziele
local function setz(l: any, was: string, wert: any)
	if l[was] ~= wert then l[was] = wert end
end
function A.neuMalen()
	local a = stand and stand.auf
	local s = stand and stand.such
	for _, t in tafeln do
		setz(t.kopf, "Text", if a then Sprache.t("Auftrag: +" .. a.lohn .. " Punkte für alle") else "")
		setz(t.satz, "Text", if a then Sprache.t(Plan.satz(a)) else "")
		local wort, farbe = "", GRAU
		if a then
			if a.phase == "offen" then
				wort, farbe = "Hier annehmen", GOLD
			elseif a.phase == "laeuft" then
				wort, farbe = if a.art == "heil" then "Der Auftrag läuft" else a.hat .. " / " .. a.ziel, GRUEN
			elseif a.phase == "fertig" then
				wort, farbe = "Geschafft!", GRUEN
			else
				wort, farbe = "Gleich gibt es einen neuen", ROT
			end
		end
		setz(t.stand, "Text", Sprache.t(wort))
		setz(t.stand, "TextColor3", farbe)
	end
	local n = if s then (if s.fertig then Plan.TEILE else s.n) else 0
	for i, f in faecher do
		local da = s ~= nil and s.fertig == true
		for _, t in f.teile do setz(t, "Transparency", if da then tonumber(t:GetAttribute("Durch")) or 0 else 1) end
		if f.zeiger then setz(f.zeiger, "Color", if i <= n then GRUEN else rgb(255, 58, 44)) end -- grün = diese Sicherung ist gefunden
	end
end
Text.beiWechsel(A.neuMalen) -- andere Sprache: Die Tafeln stehen nicht unter den Anzeigen, die Text.luau umstellt
function A.stand(z: any)
	stand = z
	if not z then
		kisteWeg()
		for nr in teile do teilRaus(nr) end
		for _, m in maschinen do
			m.bis = 0
			ruhe(m)
		end
		genommen = 0
		table.clear(teilWeg)
		return
	end
	A.neuMalen()
	local k = z.kiste
	if k then
		kisteHin(k.nr, k.pos, k.hoch, k.inhalt, k.sek, k.rest)
	elseif kiste and os.clock() > kiste.bis - Plan.ABWURF.liegt - Plan.ABWURF.fall + 2 then
		kisteWeg() -- jemand war schneller, und die Meldung ging verloren
	end
	local da: { [number]: boolean } = {}
	for _, t in z.such and z.such.teile or {} do
		da[t.nr] = true
		teilHin(t.nr, t.pos)
	end
	for nr in teile do
		if not da[nr] then teilRaus(nr) end
	end
end
-- Steht man an der Kiste oder an einer Sicherung? (dieselben Regeln wie ZmZiele.fund, nur enger)
function A.suchen(pos: Vector3, fuss: number, sieht: (Vector3) -> boolean): any
	local function nah(p: Vector3): boolean
		return Vector3.new(pos.X - p.X, 0, pos.Z - p.Z).Magnitude < Plan.FUND_NAH and W.gleicheHoehe(p.Y, fuss) and sieht(p + Vector3.new(0, 1.6, 0))
	end
	local k = kiste
	if k and os.clock() >= k.da and nah(k.pos) then
		local x = Plan.inhalt(k.inhalt)
		return { id = "fund:kiste", a = { n = x.n, d = x.d, preis = 0 }, frei = true, art = "abwurf", ware = "" }
	end
	for nr, t in teile do
		if nah(t.pos) then return { id = "fund:teil" .. nr, a = { n = "Alte Sicherung", d = "Drei davon gehören in den Sicherungskasten in der Start-Halle", preis = 0 }, frei = true, art = "teil", ware = "" } end
	end
	return nil
end

-- ---------- Was der Server meldet ----------
function A.effekt(art: string, e: any)
	if art == "zmSchleuder" then
		local m = maschinen[e.nr]
		if m then
			m.wurf = os.clock()
			Ton.ton("rk_klack", 0.6, 1, plaetze[e.nr].pos, 80)
			Zmbild.welle(plaetze[e.nr].pos + Vector3.new(0, 0.2, 0), 6, rgb(196, 232, 60), 0.4)
		end
	elseif art == "zmFunken" and type(e.orte) == "table" and type(e.nr) == "number" then
		funken(e.nr, e.orte)
	elseif art == "zmFeder" and typeof(e.pos) == "Vector3" then
		Zmbild.welle(e.pos - Vector3.new(0, 2.1, 0), 5, rgb(196, 232, 60), 0.35)
		Ton.ton("rk_klack", 1.5, 0.6, e.pos, 50)
	elseif art == "zmAuftrag" then
		if e.phase == "fertig" then
			Ton.ton("medaille", 1.1, 0.8)
			if A.ansage then A.ansage("Auftrag geschafft!", GRUEN) end
		else
			Ton.ton(if e.phase == "laeuft" then "geladen" else "leer", 0.9, 0.6)
		end
	elseif art == "zmAbwurf" and typeof(e.pos) == "Vector3" and type(e.nr) == "number" then
		kisteHin(e.nr, e.pos, tonumber(e.hoch) or 12, tostring(e.inhalt), tonumber(e.sek) or 0, tonumber(e.rest) or 60)
	elseif art == "zmFund" and typeof(e.pos) == "Vector3" then
		Zmbild.welle(e.pos + Vector3.new(0, 0.2, 0), 5, if e.was == "kiste" then GRUEN else SICHER, 0.5)
		Ton.ton(if e.was == "kiste" then "kiste" else "medaille", 1.2, 0.8, e.pos, 90)
		if e.was == "kiste" then
			if kiste then genommen = kiste.nr end
			kisteWeg()
		elseif type(e.nr) == "number" then
			teilWeg[e.nr] = os.clock() + 3
			teilRaus(e.nr)
		end
	elseif art == "zmZusatz" then
		Ton.ton("rk_emp", 1.3, 0.8)
		if kastenOrt then Zmbild.welle(kastenOrt + Vector3.new(0, 0.2, 0), 26, SICHER, 1) end
		if A.ansage then A.ansage("Zusatzstrom!", SICHER) end
	end
end

-- ---------- Jedes Bild ----------
local bildAb = 0
function A.takt(pos: Vector3)
	local jetzt = os.clock()
	for _, s in blitze do
		if s.bis > 0 and jetzt > s.bis then
			s.bis = 0
			s.t.CFrame = WEG
		end
	end
	if jetzt < bildAb then return end
	local niedrig = Leistung.stufe <= 1
	bildAb = jetzt + (if niedrig then 0.08 else 1 / 40)
	maschinenBild(jetzt, pos, if niedrig then 40 elseif Leistung.stufe == 2 then 65 else 90)
	kistenBild(jetzt)
	for _, t in teile do
		if (t.pos - pos).Magnitude < 45 and not niedrig then t.m:PivotTo(CFrame.new(t.pos + Vector3.new(0, 1.7 + 0.2 * math.sin(jetzt * 2), 0)) * CFrame.Angles(0, jetzt * 1.4, 0)) end
	end
end

return A
