--!strict
-- Kleine Zierde in der Ferne ausblenden: Schrauben, Fugen, Lämpchen und Rohrschellen, die dort nur noch ein paar Bildpunkte groß sind. Eine Karte hat davon
-- über tausend, und jedes Teil kostet beim Zeichnen gleich viel, ob groß oder klein.
-- Auf „Mittel“ und „Niedrig“ immer, auf „Hoch“ nur als weiche Entlastung für „Auto“ (Leistung.sparen); sonst rechnet hier auf „Hoch“ nichts, und alles ist da.
-- Damit nichts aufblitzt: Es zählt der Abstand ganzer Felder der Karte, ausgeblendet wird erst ein Stück hinter der Grenze, und je Bild nur ein paar Teile.
local RunService = game:GetService("RunService")
local Leistung = require(script.Parent.Leistung)

local K = {}
K.FELD = 20 -- Kantenlänge eines Felds in Studs
K.KLASSEN = { 0.5, 0.9, 1.3 } -- längste Seite; was größer ist, bleibt immer
K.FEIN = { 0.25, 0.35, 0.45, 0.55, 0.65, 0.8, 1, 1.3 } -- dasselbe für „Mittel“ und „Niedrig“: feiner, damit jedes so früh geht, wie man es darf
K.WEIT = { 150, 110, 80 } -- je Schritt der Entlastung: So viele Studs weit weg darf ein 1 Stud großes Teil sein (ein halb so großes halb so weit)
-- „Mittel“ und „Niedrig“: Weg ist, was weniger als etwa 5 Bildpunkte groß wäre (bei 1080 Zeilen; am Handy sind es noch weniger). Gemessen an der Fläche:
-- Eine Leiste von 0,15 × 4 Studs zählt wie 0,8 × 0,8 – sie wäre dort nur noch ein Strich, dünner als ein Bildpunkt.
K.WEIT_SPARSAM = 150
K.MINDESTENS = 45
K.MINDESTENS_SPARSAM = 36
K.PUFFER = 12 -- erst so weit hinter der Grenze verschwindet es
K.JE_BILD = 60 -- so viele Teile ändern sich höchstens in einem Bild
K.zahl, K.aus = 0, 0 -- bekannte und gerade ausgeblendete Teile (für die Prüfung)

local NAMEN: { [string]: boolean } = { Mauerwerk = true, Hauszier = true, Zierwerk = true, Detail = true, Dose = true, Sackzipfel = true, Raum = true, Fassade = true, Anbau = true }
-- nur auf „Mittel“ und „Niedrig“: Augen, Arme und Fähnchen der Zuschauer (sie bleiben auf ihrem Platz), Zapfen, Blätter, Flecken, Kleinteile der
-- Spielereien (Spiel) und an den Stellungen im Raketenkrieg (Basis)
local SPARSAM: { [string]: boolean } = { Augen = true, ArmL = true, ArmR = true, Stock = true, Tuch = true, Eiszapfen = true, Farnwedel = true, Fenster = true, Efeu = true, Russ = true, Bambusblatt = true,
	Lavaader = true, Fussspur = true, Betonriss = true, Laubblatt = true, Pappkarton = true, Kabelkanal = true, Platte = true, Spiel = true, Basis = true }
type Gruppe = { x: number, z: number, weit: number, teile: { BasePart }, weg: boolean, bei: number } -- weit: Größe der Klasse; bei: so weit ist der Wechsel gekommen
local gruppen: { Gruppe } = {}
local dran = 1
local woher: { [Instance]: number } = {} -- Ordner → Zahl seiner Kinder beim Einsammeln
local sammelt = false
local unsere: { [BasePart]: boolean } = {} -- gerade von hier ausgeblendet
local nachFlaeche = false -- so wurde zuletzt eingesammelt
local gesammeltAb = 0 -- und dann
local function sparsam(): boolean return Leistung.stufe <= 2 end
-- So weit weg darf ein 1 Stud großes Teil sein; 0 = nichts ausblenden
local function weite(): number
	if sparsam() then return K.WEIT_SPARSAM end
	return if Leistung.sparen > 0 then K.WEIT[math.min(Leistung.sparen, 3)] else 0
end
-- Größe eines Teils für die Klassen: längste Seite, auf „Mittel“ und „Niedrig“ die Seite eines gleich großen Quadrats
local function mass(g: Vector3, flaeche: boolean): number
	local lang = math.max(g.X, g.Y, g.Z)
	if not flaeche then return lang end
	return math.sqrt(lang * (g.X + g.Y + g.Z - lang - math.min(g.X, g.Y, g.Z)))
end

local function klein(t: Instance): BasePart?
	if not t:IsA("BasePart") or not (NAMEN[t.Name] or sparsam() and SPARSAM[t.Name]) or t.CanCollide or t.CanQuery or not t.Anchored then return nil end
	if mass(t.Size, sparsam()) >= K.KLASSEN[#K.KLASSEN] or t.Transparency >= 1 or (t.LocalTransparencyModifier ~= 0 and not unsere[t]) then return nil end
	if t:GetAttribute("Huelle") ~= nil or t:GetAttribute("Basis") ~= nil or #t:GetChildren() > 0 then return nil end -- fest, Teil eines Bauwerks oder Träger von etwas
	return t
end

local function ordner(): { Instance }
	local l = {}
	for _, n in { "Mauerwerk", "Zierwerk", "Anbau" } do
		local o = workspace:FindFirstChild(n)
		if o then table.insert(l, o) end
	end
	for _, n in if sparsam() then { "Basenbild", "Spielereien" } else {} do
		local o = workspace:FindFirstChild(n)
		if o then table.insert(l, o) end
	end
	local karte = workspace:FindFirstChild("Karte")
	local zier = karte and karte:FindFirstChild("Zierde")
	if zier then table.insert(l, zier) end
	return l
end

local function zeigen(g: Gruppe, bis: number)
	for i = g.bei, bis, -1 do
		local t = g.teile[i]
		unsere[t] = nil
		-- „Mittel“ (Leistung.luau) stellt die winzigsten selbst unsichtbar: die bleiben es
		if t.LocalTransparencyModifier == 1 and not Leistung.verborgen(t) then t.LocalTransparencyModifier = 0 end
		K.aus -= 1
	end
	g.bei = math.min(g.bei, bis - 1)
end

local function sammeln()
	sammelt = true
	local flaeche = sparsam()
	local klassen = if flaeche then K.FEIN else K.KLASSEN
	local da = ordner()
	local zahlen: { [Instance]: number } = {}
	for _, o in da do zahlen[o] = #o:GetChildren() end
	local nach: { [string]: Gruppe } = {}
	local zeit = Leistung.bauzeit(function(): boolean return weite() > 0 and sparsam() == flaeche end)
	local zahl = 0
	for _, o in da do
		for i, t in o:GetDescendants() do
			local p = klein(t)
			if p then
				local ort = p.Position
				local lang = mass(p.Size, flaeche)
				local art = 1
				while lang >= klassen[art] do art += 1 end
				local ix, iz = ort.X // K.FELD, ort.Z // K.FELD
				local name = ix .. " " .. iz .. " " .. art
				local g = nach[name]
				if not g then
					g = { x = (ix + 0.5) * K.FELD, z = (iz + 0.5) * K.FELD, weit = klassen[art], teile = {}, weg = false, bei = 0 }
					nach[name] = g
				end
				table.insert(g.teile, p)
				if unsere[p] then -- schon ausgeblendet: nach vorn, damit es nicht kurz aufblitzt
					g.bei += 1
					g.weg = true
					g.teile[#g.teile], g.teile[g.bei] = g.teile[g.bei], p
				end
				zahl += 1
			end
			if i % 100 == 0 and not zeit.weiter() then
				sammelt = false
				return
			end
		end
	end
	-- was eben noch hierher gehörte und jetzt zu groß ist (andere Stufe, anderes Maß): wieder herzeigen
	for _, g in nach do for i = 1, g.bei do unsere[g.teile[i]] = nil end end
	for t in unsere do
		if t.Parent and t.LocalTransparencyModifier == 1 and not Leistung.verborgen(t) then t.LocalTransparencyModifier = 0 end
	end
	nachFlaeche, gesammeltAb = flaeche, os.clock()
	table.clear(gruppen)
	table.clear(woher)
	table.clear(unsere)
	for o, n in zahlen do woher[o] = n end
	K.zahl, K.aus, dran = zahl, 0, 1
	for _, g in nach do
		table.insert(gruppen, g)
		for i = 1, g.bei do unsere[g.teile[i]] = true end
		K.aus += g.bei
	end
	sammelt = false
end

-- Hat sich etwas geändert (neue Karte, Mauerwerk fertig gebaut)?
local function veraltet(): boolean
	if nachFlaeche ~= sparsam() then return true end
	local n = 0
	for _, o in ordner() do
		n += 1
		-- Basen: Dort kommt und geht im Kampf laufend etwas. Alles neu einzusammeln lohnt sich dafür nur ab und zu
		if woher[o] ~= #o:GetChildren() and (o.Name ~= "Basenbild" or os.clock() - gesammeltAb > 12) then return true end
	end
	for _ in woher do n -= 1 end
	return n ~= 0
end

function K.schritt()
	local weit = weite()
	if weit <= 0 then
		if #gruppen == 0 then return end
		-- Entlastung vorbei: nach und nach wieder herzeigen
		local rest = K.JE_BILD
		for i = #gruppen, 1, -1 do
			local g = gruppen[i]
			local n = math.min(rest, g.bei)
			zeigen(g, g.bei - n + 1)
			rest -= n
			if g.bei > 0 then return end
			gruppen[i] = nil
		end
		table.clear(woher)
		K.zahl, K.aus, dran = 0, 0, 1
		return
	end
	local cam = workspace.CurrentCamera
	if not cam or #gruppen == 0 then return end
	local auge = cam.CFrame.Position
	local rest = K.JE_BILD
	for _ = 1, math.min(40, #gruppen) do
		dran = dran % #gruppen + 1
		local g = gruppen[dran]
		local dx, dz = math.max(0, math.abs(auge.X - g.x) - K.FELD / 2), math.max(0, math.abs(auge.Z - g.z) - K.FELD / 2)
		local d = math.sqrt(dx * dx + dz * dz) -- bis zum Rand des Felds
		local grenze = math.max(if sparsam() then K.MINDESTENS_SPARSAM else K.MINDESTENS, g.weit * weit)
		if d > grenze + K.PUFFER then g.weg = true elseif d < grenze then g.weg = false end
		if g.weg and g.bei < #g.teile then
			local bis = math.min(#g.teile, g.bei + rest)
			for i = g.bei + 1, bis do
				local t = g.teile[i]
				if t.LocalTransparencyModifier == 0 then
					t.LocalTransparencyModifier = 1
					unsere[t] = true
				end
				K.aus += 1
			end
			rest -= bis - g.bei
			g.bei = bis
		elseif not g.weg and g.bei > 0 then
			local n = math.min(rest, g.bei)
			zeigen(g, g.bei - n + 1)
			rest -= n
		end
		if rest <= 0 then return end
	end
end

function K.start()
	local zeit = 0
	RunService.Heartbeat:Connect(function(dt: number)
		zeit += dt
		if zeit > 2 then
			zeit = 0
			if weite() > 0 and not sammelt and veraltet() then
				task.spawn(function()
					local gut, f = pcall(sammeln)
					sammelt = false
					if not gut then warn("[Blechduell] Kleinkram:", f) end
				end)
			end
		end
		if not sammelt then K.schritt() end -- was beim Sammeln verschwände, stünde in keiner Gruppe und bliebe für immer weg
	end)
end

return K
