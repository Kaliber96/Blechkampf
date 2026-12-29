--!strict
-- Weichfleck: Pfützen, Öl, Moos, Rasentöne und Staub mit weichem, unregelmäßigem Rand. Vorher bestand jeder Fleck aus drei bis fünf harten Scheiben und sah aus wie ein Kleeblatt.
-- Alle Flecken einer Karte liegen auf EINEM durchsichtigen Teil knapp über dem Boden (wie Bodenlicht.luau): ein Teil und ein Zeichenbefehl statt mehrerer hundert Scheiben.
-- Die runden Pfützen und Moosflecken, die der Server legt, werden dafür nur auf diesem Rechner ausgeblendet; W.aus() holt sie zurück. „Niedrig“ behält die Scheiben.
local Bildart = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Bildart"))

export type Art = "nass" | "oel" | "matt"
local W = {}
W.HOEHE = 0.225 -- über allem, was flach am Boden liegt (0,2), unter Mittelbild (0,232) und Bodenlicht (0,26)
W.PUNKTE = 10 -- Bildpunkte je Stud
W.MEHR = { 0, 170, 460 } -- so viele weiche Formen je Karte (Niedrig, Mittel, Hoch)
W.SCHEIN = 380 -- und so viele leuchtende Spiegelungen (zweites Teil, Farbe unabhängig vom Licht)
W.zahl, W.schein = 0, 0
W.NAMEN = { Pfuetze = "nass", Oelfleck = "oel", Moos = "matt", Gras = "matt", Rasen = "matt", Rasenmatte = "matt", Aschefleck = "matt", Lehmfleck = "matt" } :: { [string]: Art }

local PI = math.pi
local WEISS = Color3.new(1, 1, 1)
local flaeche: SurfaceGui?, glanz: SurfaceGui? = nil, nil
local breite, tiefe = 1, 1
local ordner: Folder? = nil -- eigener Ordner in workspace, wie Laubwerk: höchstens zwei durchsichtige Teile
local versteckt: { { t: BasePart, durch: number } } = {}

-- Die Schattenart, aus der die weichen Formen bestehen, ist neu in Roblox: Fehlt sie, bleiben die Scheiben
local kann: boolean? = nil
function W.geht(): boolean
	if kann == nil then kann = pcall(function() (Instance.new("UIShadow" :: any) :: any):Destroy() end) end
	return kann == true
end

function W.aus()
	flaeche, glanz = nil, nil
	if ordner then ordner:Destroy() end
	ordner = nil
	W.zahl, W.schein = 0, 0
	for _, e in versteckt do
		if e.t.Parent then e.t.Transparency = e.durch end
	end
	table.clear(versteckt)
end

local function blatt(h: Bildart.Anbauzeug, leuchtet: boolean?): SurfaceGui
	local da = if leuchtet then glanz else flaeche
	if da then return da end
	breite, tiefe = h.breite, h.tiefe
	local p = Instance.new("Part")
	p.Name = "Weichfleck"
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Material, p.Size, p.CFrame = Enum.Material.SmoothPlastic, Vector3.new(tiefe, 0.05, breite), CFrame.new(0, W.HOEHE - (if leuchtet then 0.021 else 0.025), 0) * CFrame.Angles(0, -PI / 2, 0) -- so zeigt rechts nach +X und unten nach +Z
	p.Transparency = 1
	local g = Instance.new("SurfaceGui")
	g.AutoLocalize = false
	g.Name, g.Face, g.ResetOnSpawn = if leuchtet then "Glanz" else "Weichfleck", Enum.NormalId.Top, false
	g.SizingMode, g.PixelsPerStud, g.LightInfluence, g.MaxDistance, g.ZOffset = Enum.SurfaceGuiSizingMode.PixelsPerStud, W.PUNKTE, if leuchtet then 0 else 1, 0, if leuchtet then 1 else 0
	g.ClipsDescendants = true
	g.Parent = p
	if not ordner then
		local o = Instance.new("Folder")
		o.Name = "Weichfleck"
		o.Parent = workspace
		ordner = o
	end
	p.Parent = ordner
	if leuchtet then glanz = g else flaeche = g end
	return g
end

-- Eine weiche Form: Mitte, Maße in Studs, Drehung um die Hochachse, Farbe, Deckung (0 bis 1), Breite des Auslaufs. ebene: was höher liegt, wird später gemalt
function W.form(h: Bildart.Anbauzeug, x: number, z: number, sx: number, sz: number, w: number, f: Color3, deckt: number, weich: number, ebene: number?, leuchtet: boolean?)
	if (if leuchtet then W.schein >= W.SCHEIN else W.zahl >= W.MEHR[math.clamp(h.stufe, 1, 3)]) then return end
	local g = blatt(h, leuchtet)
	local r = Instance.new("Frame")
	r.BackgroundTransparency, r.BorderSizePixel, r.AnchorPoint = 1, 0, Vector2.new(0.5, 0.5)
	r.Position, r.Size = UDim2.fromScale(0.5 + x / breite, 0.5 + z / tiefe), UDim2.fromScale(sx / breite, sz / tiefe)
	r.Rotation, r.ZIndex = math.deg(w), ebene or 1
	local e = Instance.new("UICorner")
	e.CornerRadius = UDim.new(0.5, 0)
	e.Parent = r
	local n: any = Instance.new("UIShadow" :: any)
	n.Color, n.Transparency = f, 1 - deckt
	n.BlurRadius, n.Spread = UDim.new(0, weich * W.PUNKTE), UDim2.fromOffset(0, 0)
	n.Parent = r
	r.Parent = g
	if leuchtet then W.schein += 1 else W.zahl += 1 end
end

-- Spiegelung einer Leuchte auf nassem Boden: ein zusammenhängender weicher Schein in ihrer Farbe, nahe der Leuchte heller. weg zeigt vom Licht fort.
-- Keine einzelnen Streifen: Echte Spiegelungen ziehen sich immer zum Betrachter hin, gemalte lägen für jeden, der die Wand entlangschaut, quer über dem Weg
function W.spiegelung(h: Bildart.Anbauzeug, x: number, z: number, weg: Vector3, breit: number, lang: number, f: Color3, stark: number)
	local w = math.atan2(weg.Z, weg.X)
	local function hin(vor: number, l: number, b: number, farbe: Color3, deckt: number, weich: number, e: number)
		W.form(h, x + weg.X * vor, z + weg.Z * vor, l, b, w, farbe, deckt, weich, e, true)
	end
	local b = math.max(breit, lang * 0.6) -- nie ein schmaler Balken
	hin(lang * 0.46, lang * 0.64, b * 0.72, f, 0.24 * stark, math.min(b, lang) * 0.3, 1)
	hin(lang * 0.32, lang * 0.4, b * 0.5, f:Lerp(WEISS, 0.14), 0.24 * stark, math.min(b, lang) * 0.24, 2)
	hin(lang * 0.22, lang * 0.2, b * 0.34, f:Lerp(WEISS, 0.3), 0.16 * stark, math.min(b, lang) * 0.14, 3)
end

-- Unregelmäßiger Fleck mit Umkreis r. Er rechnet mit eigenem Zufall aus seinem Ort: Die Zahlenfolge der Karte und der Anbauten bleibt, wie sie ist
function W.fleck(h: Bildart.Anbauzeug, x: number, z: number, r: number, f: Color3, art: Art, deckt: number?)
	local s = math.floor(math.abs(x * 131.7 + z * 57.3 + r * 911)) % 99991 + 17
	local function q(): number
		s = (s * 16807) % 2147483647
		return s / 2147483647
	end
	for _ = 1, 3 do q() end
	local w = q() * PI
	local cw, sw = math.cos(w), math.sin(w)
	-- Teilformen sitzen entlang einer schiefen, leicht gebogenen Achse; keine ist rund, keine gleich groß
	local function lappen(n: number, laenge: number, dick: number, farbe: Color3, stark: number, weich: number, ebene: number, streu: number)
		local bogen = (q() - 0.5) * 0.7
		for i = 1, n do
			local t = if n == 1 then 0 else (i - 1) / (n - 1) * 2 - 1
			t += (q() - 0.5) * 0.3
			local u, v = t * r * laenge, (bogen * (t * t - 0.4) + (q() - 0.5) * streu) * r
			local lang = r * dick * (1.25 + q() * 0.7) * (1.1 - math.abs(t) * 0.35)
			W.form(h, x + cw * u - sw * v, z + sw * u + cw * v, lang, lang * (0.42 + q() * 0.26), w + (q() - 0.5) * 1.1, farbe, stark, math.max(weich * r, 0.13), ebene)
		end
	end
	local d = deckt or 1
	local viel = h.stufe >= 3 -- „Mittel“ bekommt halb so viele Formen je Fleck
	if art == "matt" then
		lappen(if viel then 4 else 2, 0.56, 0.86, f, 0.46 * d, 0.34, 1, 0.5)
		return
	end
	-- nasser Saum weit und zart, darin die dunkle Lache, darauf der Himmel: ein paar schmale helle Bahnen
	local dunkel = f:Lerp(Color3.new(0.03, 0.035, 0.045), if art == "oel" then 0.62 else 0.55)
	lappen(if viel then 2 else 1, 0.4, 1.1, dunkel, 0.3 * d, 0.36, 1, 0.4)
	lappen(if viel then 4 else 2, 0.5, 0.66, dunkel, (if viel then 0.56 else 0.68) * d, 0.11, 2, 0.34)
	if art == "nass" then
		lappen(if viel then 2 else 1, 0.34, if viel then 0.42 else 0.3, f:Lerp(Color3.fromRGB(178, 194, 206), 0.5), (if viel then 0.36 else 0.28) * d, 0.16, 3, 0.26)
		if viel then lappen(1, 0, 0.3, f:Lerp(Color3.fromRGB(214, 224, 230), 0.62), 0.42 * d, 0.07, 3, 0.4) end
	else
		lappen(1, 0, 0.42, f:Lerp(Color3.fromRGB(120, 124, 132), 0.4), 0.26 * d, 0.16, 3, 0.3)
	end
end

-- Blendet die runden Flecken der Karte aus und gibt zurück, was an ihrer Stelle gemalt werden soll
export type Ersatz = { x: number, z: number, r: number, f: Color3, art: Art }
function W.ersetzen(karte: Instance): { Ersatz }
	local l: { Ersatz } = {}
	if not W.geht() then return l end
	local name, mitte, d = "", Vector3.zero, 0
	for _, t in karte:GetDescendants() do
		local art = W.NAMEN[t.Name]
		if not art or not t:IsA("Part") or t.Shape ~= Enum.PartType.Cylinder or t.CanCollide or t.CanQuery or t.Transparency >= 1 or t:GetAttribute("Huelle") then continue end
		local p, g = t.Position, t.Size.Y
		-- die erste Scheibe eines Flecks ist die größte, die übrigen sitzen auf ihrem Rand (Weltding.luau: klecks)
		if t.Name ~= name or g > d + 0.01 or (p - mitte).Magnitude > d * 0.6 then
			name, mitte, d = t.Name, p, g
			table.insert(l, { x = p.X, z = p.Z, r = g * 0.74, f = t.Color, art = art })
		end
		table.insert(versteckt, { t = t, durch = t.Transparency })
		t.Transparency = 1
	end
	return l
end

return W
