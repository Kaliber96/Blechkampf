--!strict
-- Besondere Filmteile der LEGENDÄREN Truhe (Stufe 4, Titan-Kiste). Alles, was hier nicht steht, macht der gemeinsame Film (Truhenfilm.luau).
-- Kammer: ein goldener Sonnensaal mit drehendem Strahlenkranz und Feuerschalen. Spannung: Bei jedem Ruck fahren die vier Säulen ein Stück aus (unter ihnen
-- glüht der Kern), der Strahlenkamm hebt sich, zuletzt springen Lichtbögen von den Säulen zum Kamm. Geht der Deckel auf, steigt der Kamm als glühende Sonne
-- hinter ihm empor und bleibt hinter dem Fund stehen. Dazu ein Lichtsturm: Zwei Funkenarme wirbeln um die Truhe nach oben. Am Ende steigt sie als Wirbel aus Münzen, Rubinen und Goldstaub auf.
-- Zahlen und Farben: Truhen.luau, Eintrag „legendaer“ (dort „eigen“); was hier stehen darf, erklärt Truhenhilfe.luau („Szene“).
local RS = game:GetService("ReplicatedStorage")
local Truhen = require(RS.Shared.Truhen)
local Truhenbau = require(RS.Shared.Truhenbau)
local H = require(script.Parent.Truhenhilfe)
type Lauf = H.Lauf

local V, CF, W = Vector3.new, CFrame.new, CFrame.Angles
local sin, cos, clamp, PI = math.sin, math.cos, math.clamp, math.pi
local WEISS, SCHWARZ = Color3.new(1, 1, 1), Color3.new(0, 0, 0)
local NEON, GLATT, METALL = Enum.Material.Neon, Enum.Material.SmoothPlastic, Enum.Material.Metal
local WALZE, KUGEL = Enum.PartType.Cylinder, Enum.PartType.Ball
local LIEGT, ACHSE_Z = W(0, 0, PI / 2), W(0, PI / 2, 0)
local GLITZER, FLAMME = "rbxasset://textures/particles/sparkles_main.dds", "rbxasset://textures/particles/fire_main.dds"
local WAND_R, WAND_H, BODEN = 17, 17, -0.6 -- Maße der gemeinsamen Kammer (Münzen und Kamera rechnen damit)
local SONNE = CF(0, 5.4, -14.6) -- Mitte des Strahlenkranzes an der Rückwand

local S: H.Szene = {}

function S.raum(b: Lauf)
	local f, st, stufe = b.ordner :: Folder, b.st, b.stufe
	local C = st.farben
	local teil = H.teil
	local gold, dunkel = C.silber, C.stahl2
	teil(f, "Boden", V(1, 2 * WAND_R + 3, 2 * WAND_R + 3), CF(0, BODEN - 0.5, 0) * LIEGT, C.boden, GLATT, WALZE).Reflectance = 0.1
	teil(f, "Decke", V(1, 2 * WAND_R + 3, 2 * WAND_R + 3), CF(0, WAND_H, 0) * LIEGT, C.wand:Lerp(SCHWARZ, 0.5), GLATT, WALZE).CastShadow = true
	for i = 2, 6 do teil(f, "Wand", V(14.4, WAND_H + 1, 1), W(0, i * PI / 4, 0) * CF(0, WAND_H / 2 - 0.5, WAND_R + 0.5), C.wand, GLATT).CastShadow = true end
	-- (hinter der Kamera stehen keine Wände)
	-- Podest: dunkler Marmor mit goldenen Rändern, in der Platte liegt eine Sonne
	teil(f, "Stufe", V(0.3, 13, 13), CF(0, BODEN + 0.15, 0) * LIEGT, C.boden:Lerp(WEISS, 0.1), GLATT, WALZE)
	teil(f, "Goldrand", V(0.28, 13.4, 13.4), CF(0, BODEN + 0.12, 0) * LIEGT, dunkel, METALL, WALZE)
	teil(f, "Ring", V(0.12, 9.9, 9.9), CF(0, -0.22, 0) * LIEGT, C.licht, NEON, WALZE)
	teil(f, "Podest", V(0.3, 9.6, 9.6), CF(0, -0.15, 0) * LIEGT, gold, METALL, WALZE)
	teil(f, "Platte", V(0.02, 8.9, 8.9), CF(0, 0, 0) * LIEGT, C.boden:Lerp(SCHWARZ, 0.25), GLATT, WALZE)
	if stufe >= 2 then
		for k = 0, 3 do teil(f, "Einlage", V(8.4, 0.02, 0.16), CF(0, 0.008, 0) * W(0, k * PI / 4 + PI / 8, 0), dunkel, METALL) end
	end
	-- Sonne an der Rückwand: der Lichtkranz nimmt im Film die Farbe der Seltenheit an, dahinter drehen sich goldene Strahlen
	b.eigen.sonne = {}
	for k = 0, if stufe >= 2 then 5 else 2 do
		local lang = if k % 2 == 0 then 18.4 else 15.6
		local p = teil(f, "Sonnenstrahl", V(lang, 0.62, 0.2), SONNE * W(0, 0, k * PI / (if stufe >= 2 then 6 else 3)), if k % 2 == 0 then gold else dunkel, METALL)
		table.insert(b.eigen.sonne, p)
	end
	b.halo = teil(f, "Kranz", V(0.3, 11.6, 11.6), SONNE * CF(0, 0, 0.3) * ACHSE_Z, C.tief, NEON, WALZE)
	teil(f, "Kranzscheibe", V(0.36, 10.9, 10.9), SONNE * CF(0, 0, 0.4) * ACHSE_Z, C.wand:Lerp(SCHWARZ, 0.3), GLATT, WALZE)
	-- goldene Säulen; an den Seiten auf „Mittel“ und „Hoch“ zwei Feuerschalen
	for i, w in if stufe >= 2 then { -0.72, 0.72, -1.15, 1.15 } else { -0.72, 0.72 } do
		local c = W(0, PI - w, 0) * CF(0, 0, 13.4)
		teil(f, "Saeule", V(WAND_H, 1.9, 1.9), c * CF(0, WAND_H / 2 + BODEN, 0) * LIEGT, if i <= 2 then dunkel else C.wand:Lerp(gold, 0.25), METALL, WALZE)
		if i <= 2 then
			teil(f, "Kapitell", V(0.8, 2.7, 2.7), c * CF(0, BODEN + 0.4, 0) * LIEGT, gold, METALL, WALZE)
			if stufe >= 3 then
				teil(f, "Kapitell", V(0.35, 2.3, 2.3), c * CF(0, 7.4, 0) * LIEGT, gold, METALL, WALZE)
			end
			teil(f, "Streifen", V(0.2, WAND_H, 0.16), c * CF(0, WAND_H / 2 + BODEN, -0.94), C.licht, NEON)
		end
	end
	if stufe >= 2 then
		for _, s in { -1, 1 } do
			local c = CF(s * 6.9, BODEN, -3.4)
			teil(f, "Schale", V(2.0, 0.44, 0.44), c * CF(0, 1.0, 0) * LIEGT, dunkel, METALL, WALZE)
			teil(f, "Schale", V(0.4, 1.7, 1.7), c * CF(0, 2.1, 0) * LIEGT, gold, METALL, WALZE)
			teil(f, "Flamme", V(0.9, 0.9, 0.9), c * CF(0, 2.24, 0), C.licht:Lerp(C.hell, 0.4), NEON, KUGEL)
		end
	end
end

function S.kammer(b: Lauf)
	local st, stufe, C = b.st, b.stufe, b.st.farben
	local n = st.teilchen
	local e = st.eigen :: any
	-- Aura: Goldfunken steigen rund um die Truhe auf
	for i, s in { -1, 1 } do
		local aura = H.emitter(b, "aura" .. i, H.anker(b, "Aura" .. i, V(1.2, 0.2, 5), CF(s * 2.8, 0.2, 0)), GLITZER, C.licht:Lerp(WEISS, 0.25), { Size = H.kurve(0, 0, 0.2, 0.3, 1, 0), Lifetime = NumberRange.new(1.1, 2), Speed = NumberRange.new(1.4, 3),
			SpreadAngle = Vector2.new(8, 8), Acceleration = V(-s * 0.7, 0.6, 0), RotSpeed = NumberRange.new(-90, 90) })
		aura.Rate, aura.Enabled = n.aura[stufe] / 2, n.aura[stufe] > 0
	end
	-- Funken aus den Spalten der Säulen
	for _, x in { -1, 1 } do
		for _, z in { -1, 1 } do
			local name = "saeulen" .. (x + 1) .. (z + 1)
			H.emitter(b, name, H.anker(b, "Spalt", V(0.5, 0.1, 0.5), CF(x * 2.1, 1.1, z * 1.34)), GLITZER, C.hell, { Size = H.kurve(0, 0.3, 1, 0), Lifetime = NumberRange.new(0.25, 0.5), Speed = NumberRange.new(3, 6), SpreadAngle = Vector2.new(80, 80), Acceleration = V(0, -10, 0) })
		end
	end
	-- Lichtsturm: zwei Arme, deren Quelle um die Truhe nach oben wandert (S.bild)
	for i = 1, 2 do
		H.emitter(b, "sturm" .. i, H.anker(b, "Sturm" .. i, V(0.4, 0.4, 0.4), CF(0, 0.3, 0)), GLITZER, if i == 1 then C.hell else C.licht, { Size = H.kurve(0, 0.2, 0.2, 0.75, 1, 0), Transparency = H.kurve(0, 0, 0.6, 0.2, 1, 1), Lifetime = NumberRange.new(0.6, 1.1), Speed = NumberRange.new(0.4, 1.6),
			SpreadAngle = Vector2.new(180, 180), Drag = 1.5, RotSpeed = NumberRange.new(-200, 200) })
	end
	if stufe >= 2 then
		for i, s in { -1, 1 } do
			local fl = H.emitter(b, "flamme" .. i, H.anker(b, "Feuer" .. i, V(0.7, 0.1, 0.7), CF(s * 6.9, 1.8, -3.4)), FLAMME, C.licht, { Size = H.kurve(0, 1.3, 1, 0.2), Transparency = H.kurve(0, 0.35, 0.6, 0.55, 1, 1), Lifetime = NumberRange.new(0.5, 0.8), Speed = NumberRange.new(2, 3.4), SpreadAngle = Vector2.new(8, 8), Rotation = NumberRange.new(-20, 20) })
			fl.Rate, fl.Enabled = n.flamme[stufe], n.flamme[stufe] > 0
		end
	end
	-- Zwei Lichtbögen von den vorderen Säulen zum Kamm; bis zum dritten Ruck unsichtbar
	local wo = H.anker(b, "Bogen", V(0.2, 0.2, 0.2), CF())
	local mitte = H.punkt(wo, V(0, 4.1, 0.3))
	b.eigen.bogenOrt, b.eigen.boegen, b.eigen.bogenMitte = wo, {}, mitte
	for _, s in { -1, 1 } do
		local a = H.punkt(wo, V(s * 2.1, 3.1 + e.saeulenHoch, 1.34))
		a.CFrame = CF(a.Position) * W(0, 0, s * 0.5 + PI / 2) -- der Bogen verlässt die Säule nach oben
		local bogen = Instance.new("Beam")
		bogen.Name = "Lichtbogen"
		bogen.Attachment0, bogen.Attachment1 = a, mitte
		bogen.CurveSize0, bogen.CurveSize1 = 1.1, 0
		bogen.Width0, bogen.Width1, bogen.FaceCamera, bogen.Segments = 0.34, 0.5, true, 10
		bogen.Color = ColorSequence.new(C.licht, C.hell)
		bogen.Transparency = H.kurve(0, 0.2, 0.5, 0.35, 1, 0.1)
		bogen.LightEmission, bogen.LightInfluence, bogen.Brightness = 1, 0, 0
		bogen.Parent = wo
		table.insert(b.eigen.boegen, bogen)
	end
end

-- Wann beginnt welcher Ruck?
local function ruck(b: Lauf, i: number): number
	local r = b.st.rucke[i]
	return b.ab.spannung + r.ab * b.sek.spannung
end
-- 0 = eingefahren, 1 = ganz ausgefahren: bei jedem Ruck ein Drittel, mit einem kleinen Nachfedern
local function ausgefahren(b: Lauf, t: number): number
	local n, k = #b.st.rucke, 0
	for i = 1, n do k += H.feder(t - ruck(b, i) - 0.04, 11, 0.6) / n end
	return k
end

function S.planen(b: Lauf, am: (number, () -> ()) -> ())
	local ab = b.ab
	local e = b.st.eigen :: any
	for i = 1, #b.st.rucke do
		am(ruck(b, i) + 0.04, function()
			H.klang(b, "saeule", 0.88 + 0.12 * i)
			for _, x in { 0, 2 } do
				for _, z in { 0, 2 } do
					local q = b.spruehen["saeulen" .. x .. z]
					local n = b.st.teilchen.saeulen[b.stufe]
					if q and n > 0 then q:Emit(n) end
				end
			end
		end)
	end
	am(ruck(b, #b.st.rucke) + 0.36, function() H.klang(b, "bogen") end)
	am(ab.enthuellung + 0.05, function()
		H.klang(b, "sturm")
		for i = 1, 2 do
			local q = b.spruehen["sturm" .. i]
			local n = b.st.teilchen.sturm[b.stufe]
			if q then q.Rate, q.Enabled = n, n > 0 end
		end
	end)
	am(ab.enthuellung + 0.05 + e.sturmSek, function()
		for i = 1, 2 do
			local q = b.spruehen["sturm" .. i]
			if q then q.Rate, q.Enabled = 0, false end
		end
	end)
end

-- Sonnenaufgang: Geht der Deckel auf, steigen die Strahlen des Kamms hinter ihm empor, werden größer und glühen in der Farbe des Fundes
local FORM4 = Truhenbau.form("legendaer")
local GELENK, KAMM = CF(FORM4.scharnier), V(0, 4.08, 0.16) -- Mitte des Kamms (wie in Truhenform4)
local function aufgang(b: Lauf, t: number): number return H.weich((t - b.ab.oeffnen - 0.06) / 0.55) end
local function sonne(b: Lauf, t: number, auf: number, eigen: { [string]: CFrame })
	local k = aufgang(b, t)
	if k <= 0 then return end
	local e = b.st.eigen :: any
	local deckel = GELENK * W(-auf * math.rad(b.st.deckel.winkel), 0, 0) * GELENK:Inverse()
	local ort = (deckel * KAMM):Lerp(V(0, e.sonneHoch, e.sonneTief), k)
	for i = 0, 4 do eigen["strahl" .. i] = deckel:Inverse() * CF(ort) * deckel.Rotation:Lerp(CF(), k) * CF(-KAMM) end
end

function S.lage(b: Lauf, t: number, c: CFrame, lage: Truhenbau.Lage): (CFrame, Truhenbau.Lage)
	local e = b.st.eigen :: any
	local k = ausgefahren(b, t)
	local eigen: { [string]: CFrame } = { saeulen = CF(0, e.saeulenHoch * k, 0) }
	-- Der Kamm hebt sich von der Mitte nach außen: Jeder Strahl kommt ein wenig später
	for i = 0, 4 do
		local s = ausgefahren(b, t - 0.045 * i)
		eigen["strahl" .. i] = CF(0, e.kammTief * (s - 1) * (1 - 0.1 * i), 0)
	end
	-- Funkenkränze: kreisen gegeneinander, im Lichtsturm schneller, und steigen dabei
	local sturm = math.max(0, t - b.ab.enthuellung)
	local schwung = 5 * (1 - math.exp(-sturm * 1.6))
	local w = t * e.kreisen + schwung
	eigen.funkenA = CF(0, 0.12 * sin(t * 1.7) + 0.9 * H.weich(sturm / 1.4), 0) * W(0, w, 0)
	eigen.funkenB = CF(0, 0.12 * sin(t * 1.4 + 2) + 0.5 * H.weich(sturm / 1.4), 0) * W(0, -w * 0.85, 0)
	sonne(b, t, lage.auf or 0, eigen)
	lage.eigen = eigen
	return c, lage
end

-- Lichtbögen, Strahlenkranz, Quelle des Lichtsturms
function S.bild(b: Lauf, t: number, _: number)
	local e, ab = b.st.eigen :: any, b.ab
	for i, p in b.eigen.sonne :: { Part } do p.CFrame = CF(Truhen.ORT) * SONNE * W(0, 0, (i - 1) * PI / #b.eigen.sonne + t * 0.12 + 0.5 * H.weich((t - ab.enthuellung) / 1.6)) end
	-- Sonnenaufgang: Die Strahlen wachsen und glühen, langsam heller und dunkler
	local k, truhe = aufgang(b, t), b.truhe
	if k > 0 and truhe and t < ab.abschluss then
		local liste: any = b.eigen.kamm
		if not liste then
			liste = {}
			for _, s in truhe.stuecke do if string.sub(s.gruppe, 1, 6) == "strahl" then table.insert(liste, { s = s, ort = s.ort, g = s.teil.Size, f = s.teil.Color }) end end
			b.eigen.kamm = liste
		end
		local m = 1 + (e.sonneGross - 1) * k
		local puls = 0.5 + 0.5 * sin((t - ab.enthuellung) * 2.4)
		for i, x in liste do
			if x.mass ~= m then
				x.mass = m
				x.s.ort = CF(KAMM + (x.ort.Position - KAMM) * m) * x.ort.Rotation
				x.s.teil.Size = V(x.g.X, x.g.Y * m, x.g.Z * m)
			end
			if t > ab.enthuellung then
				x.s.teil.Material = NEON
				x.s.teil.Color = x.f:Lerp(b.farbe, 0.55):Lerp(SCHWARZ, 0.3 - 0.22 * puls + (if i % 2 == 0 then 0.14 else 0))
			end
		end
	end
	local an = H.weich((t - ruck(b, #b.st.rucke) - 0.3) / 0.25) * (1 - H.weich((t - ab.oeffnen) / 0.15))
	for i, x in b.eigen.boegen :: { Beam } do
		x.Brightness = e.boegen * 2.4 * an
		x.Enabled = an > 0.01
		x.CurveSize0 = 1.1 + 0.35 * sin(t * 7 + i * 2)
	end
	if b.letzte and an > 0 then (b.eigen.bogenOrt :: Part).CFrame = b.letzte end
	local s = (t - ab.enthuellung - 0.05) / e.sturmSek
	if s > 0 and s < 1 then
		for i = 1, 2 do
			local a = b.anker["Sturm" .. i]
			local w = s * 2.3 * 2 * PI + i * PI
			local r = e.sturmWeit * (1 - 0.35 * s)
			if a then a.CFrame = CF(Truhen.ORT + V(cos(w) * r, 0.2 + e.sturmHoch * s * s ^ 0.2, sin(w) * r)) end
		end
	end
end

-- Zerfall: Die Truhe löst sich von oben nach unten in einen goldenen Wirbel auf. Große Teile werden zu Münzen und Rubinen, kleine wirbeln selbst davon
local function wirbel(ort: Vector3, r: number, saat: number): Vector3
	local w = math.atan2(ort.Z, ort.X) + 4.2 * r * r + 0.5 * r
	local weit = math.sqrt(ort.X * ort.X + ort.Z * ort.Z)
	weit = weit + (1.5 + 0.7 * saat - weit) * H.weich(r * 1.3)
	return V(cos(w) * weit, ort.Y + (4.6 + 2.6 * saat) * r * r, sin(w) * weit)
end
function S.zerfall(b: Lauf, k: number): boolean
	local truhe = b.truhe
	if not truhe then return true end
	local st, C = b.st.splitter, b.st.farben
	local z: any = b.zerfall
	if not z then
		z = {}
		for i, s in truhe.stuecke do
			local c, g = s.teil.CFrame, s.teil.Size
			local ort = c.Position - Truhen.ORT
			table.insert(z, { s = s, ab = 0.42 * clamp(1 - ort.Y / 5.4, 0, 1) + 0.08 * ((i * 0.618) % 1), g = g, cf = c.Rotation, w = V(sin(i * 2.4), cos(i * 1.7), sin(i)) * 5, ort = ort, saat = (i * 0.377) % 1, gross = math.max(g.X, g.Y, g.Z) > st.ab, sagt = false })
		end
		b.zerfall = z
	end
	for i = #z, 1, -1 do
		local x = z[i]
		local r = (k - x.ab) / (if x.gross then 0.14 else 0.52)
		if r <= 0 then continue end
		local p: Part = x.s.teil
		if not x.sagt then
			x.sagt = true
			if x.gross then
				for j = 1, 2 + math.min(4, math.ceil(math.max(x.g.X, x.g.Y, x.g.Z))) do
					if b.splitterZahl >= st.zahl[b.stufe] then break end
					b.splitterZahl += 1
					local n = b.splitterZahl
					local z1, z2, z3 = (n * 0.618) % 1, (n * 0.377 + i * 0.21) % 1, (n * 0.271 + 0.4) % 1
					local ort = (CF(x.ort) * x.cf * V((z1 - 0.5) * x.g.X, (z2 - 0.5) * x.g.Y, (z3 - 0.5) * x.g.Z))
					local d = st.klein + (st.gross - st.klein) * z2
					local rubin = n % 6 == 5
					local q = H.teil(b.ordner :: Folder, "Splitter", if rubin then V(d, d, d) * 0.62 else V(0.08, d, d), CF(ort), if rubin then C.rubin else b.st.gold[n % #b.st.gold + 1], if rubin then NEON else METALL, if rubin then nil else WALZE)
					table.insert(b.splitter, { teil = q, ab = b.t, ort = ort, v = V(z1, 0, 0), g = q.Size, cf = W(z1 * 6, z2 * 6, j), w = V(z2 - 0.5, z3 - 0.5, z1 - 0.5) * 16 })
				end
			elseif i % 3 == 0 then
				p.Material, p.Color = NEON, if i % 2 == 0 then C.licht else C.hell
			end
		end
		if r >= 1 then
			p:Destroy()
			z[i] = z[#z]
			table.remove(z)
		elseif x.gross then
			p.Transparency = r
		else
			local g = x.g * (1 - r * r)
			p.Size = V(math.max(0.05, g.X), math.max(0.05, g.Y), math.max(0.05, g.Z))
			p.CFrame = CF(Truhen.ORT + wirbel(x.ort, r, x.saat)) * W(x.w.X * r, x.w.Y * r, x.w.Z * r) * x.cf
		end
	end
	for i = #b.splitter, 1, -1 do
		local x = b.splitter[i]
		local s = b.t - x.ab
		local r = s / st.sek
		if r >= 1 then
			x.teil:Destroy()
			table.remove(b.splitter, i)
			continue
		end
		local g = x.g * (1 - r * r * r)
		x.teil.Size = V(math.max(0.05, g.X), math.max(0.05, g.Y), math.max(0.05, g.Z))
		x.teil.CFrame = CF(Truhen.ORT + wirbel(x.ort, r, x.v.X)) * W(x.w.X * s, x.w.Y * s, x.w.Z * s) * x.cf
	end
	-- die Münzen auf dem Boden vergehen dabei
	for i, m in b.muenzen do
		local r = clamp((k - 0.1 - 0.02 * i) / 0.4, 0, 1)
		if r >= 1 then m.teil.Transparency = 1 elseif r > 0 then m.teil.Size = V(0.1, 0.58, 0.58) * (1 - r * 0.9) end
	end
	return true
end

return S
