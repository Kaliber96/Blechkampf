-- Prüfungen zur Mitte der sieben Portale (02.01.). Geht auch an einem alten Stand (PROJEKT=…): Dort sind sie rot.
local gut, schlecht = 0, 0
local function pruefe(name: string, ok: boolean, zusatz: string?)
	if ok then gut += 1 else schlecht += 1 end
	print((if ok then "✓ " else "✗ ") .. name .. (if zusatz then "  (" .. zusatz .. ")" else ""))
end
local V, C = M.Vector3.new, M.CFrame
local Lob, Lei, PO, G, ST = holen("server/Lobby"), holen("client/Leistung"), holen("client/Portalbild"), holen("client/Portalgang"), holen("client/Portalstoff")
local HM, R, Bau = holen("shared/Hallenmass"), holen("shared/Regeln"), holen("shared/Bau")
local rs = game:GetService("RunService")
Lob.MITTE = V(0, 0, 0)
local ich = game:GetService("Players").LocalPlayer or M.spieler("Probe", 1, true)
if not ich:FindFirstChildOfClass("PlayerGui") then M.Instance.new("PlayerGui").Parent = ich end
Lob.sofort = true
Lob.bauen()
M.lauf(3)
local wahl = {}
for i, m in R.PORTALE do wahl[i] = { modus = m, karte = 2, modusName = m, karteName = m } end
local cam = workspace.CurrentCamera or M.Instance.new("Camera")
workspace.CurrentCamera, cam.FieldOfView, cam.Parent = cam, 70, workspace
local stand = { phase = "pause", wartet = true, wahl = wahl, stimmen = { 0, 0, 0, 0, 0, 0, 0 } }
local function aufstellen(stufe: number)
	Lei.stufe = stufe
	PO.stand(stand)
	for _ = 1, 20 do PO.pruefen() M.lauf(0.1) end
	for _, p in PO.portale do p.nah, p.schwung = 0, 0.8 end
end
local function portal(nr: number): any
	for _, p in PO.portale do if p.nr == nr then return p end end
	return nil
end
local nrb = 0
-- Ein Bild mit Blick aus k auf die Mitte von Portal p (Raum des Portals)
local function bild(p: any, k: any, dt: number)
	nrb += 1
	local auge, ziel = p.basis * k, p.basis * V(0, 9, 0)
	cam.CFrame = C.lookAt(auge, ziel)
	PO.takt(dt, auge, (ziel - auge).Unit, auge)
	if Lei.stufe > 1 then PO.bild(dt, auge, (ziel - auge).Unit, auge, nrb) end
end
local function scheiben(p: any): { any }
	local l = {}
	for _, t in p.ordner:GetChildren() do if t.Name == "Wirbelscheibe" then table.insert(l, t) end end
	return l
end
local function motive(p: any): { any }
	local l = {}
	for _, t in p.ordner:GetDescendants() do if t.Name == "Motiv" then table.insert(l, t) end end
	return l
end
local function winkel(p: any, t: any): number -- so weit ist die Scheibe gedreht
	local r = p.basis:ToObjectSpace(t.CFrame).RightVector
	return math.atan2(r.Y, r.X)
end
local function rund(a: number): number return (a + math.pi) % (2 * math.pi) - math.pi end

-- ---------- 1) Der Wirbel: jedes Bild ein Stück weiter, bei jeder Bildrate gleich schnell ----------
do
	aufstellen(3)
	local p = portal(3)
	local wege, grob, ruck, steht, zahl = {}, 0, 0, 0, 0
	for _, fps in { 30, 60, 120 } do
		p.nah, p.schwung, p.puls, p.pulsSoll, p.ausbruch = 0, 0.8, 0, 0, 1e9
		for _ = 1, 3 * fps do bild(p, V(0, 6, -12), 1 / fps) end -- einschwingen
		local weg, alt, tempo = {}, {}, {}
		for i, t in scheiben(p) do weg[i], alt[i] = 0, winkel(p, t) end
		for n = 1, 4 * fps do
			bild(p, V(0, 6, -12), 1 / fps)
			for i, t in scheiben(p) do
				local w = winkel(p, t)
				local d = rund(w - alt[i])
				alt[i] = w
				weg[i] += d
				if math.abs(d) < 1e-5 then steht += 1 end
				if fps == 60 then grob = math.max(grob, math.abs(math.deg(d))) end
				if tempo[i] then ruck = math.max(ruck, math.abs(d * fps - tempo[i])) end -- Änderung der Geschwindigkeit von Bild zu Bild
				tempo[i] = d * fps
				zahl += 1
			end
		end
		table.insert(wege, weg)
	end
	local ab = 0
	for i in wege[1] do
		for k = 2, 3 do ab = math.max(ab, math.abs(wege[k][i] / wege[1][i] - 1)) end
	end
	pruefe("Wirbel: Drei Scheiben drehen sich in jedem Bild weiter, nie ein Sprung, bei 30, 60 und 120 Bildern gleich schnell (Abweichung unter 2 %)", #wege[1] == 3 and steht == 0 and zahl > 0 and ab < 0.02 and grob < 3 and ruck < 0.12,
		string.format("%d Scheiben, %d-mal gestanden, größter Schritt %.2f Grad bei 60 Bildern, Abweichung %.2f %%, größter Ruck %.3f", #wege[1], steht, grob, ab * 100, ruck))
	local tief = {}
	for i, t in scheiben(p) do tief[i] = -p.seite * p.basis:ToObjectSpace(t.CFrame).Z end
	local function quer(x: number): { number }
		for _ = 1, 40 do bild(p, V(x, 6, -12), 1 / 60) end
		local l = {}
		for i, t in scheiben(p) do l[i] = p.basis:ToObjectSpace(t.CFrame).X end
		return l
	end
	local links, rechts = quer(-7), quer(7)
	local d = {}
	for i in links do d[i] = math.abs(links[i] - rechts[i]) end
	pruefe("Wirbel: Tiefe – geht man daran vorbei, verschieben sich die Scheiben gegeneinander, die hinterste am meisten", #d == 3 and d[1] > 0.2 and d[2] > d[1] * 1.5 and d[3] > d[2] * 1.3, if #d == 3 then string.format("%.2f, %.2f, %.2f Studs", d[1], d[2], d[3]) else "keine Scheiben")
end

-- ---------- 2) Die Motive ----------
do
	local arten, falsch, klotz, kante = {}, {}, {}, {}
	local gross30, gross60, still = 0, 0, 0
	for nr = 1, 7 do
		local p = portal(nr)
		local l = motive(p)
		local formen = {}
		local koerper, licht = 0, 0
		for _, t in l do
			table.insert(formen, string.format("%.1f/%.1f", t.Size.X, t.Size.Y))
			if t.Material == M.Enum.Material.Neon then licht += 1 elseif math.max(t.Color.R, t.Color.G, t.Color.B) > 0.15 then koerper += 1 end
		end
		table.sort(formen)
		local art = table.concat(formen, " ")
		if arten[art] or #l < 12 then table.insert(falsch, nr) end
		arten[art] = true
		if koerper < 7 then table.insert(klotz, nr) end
		if licht < 2 then table.insert(kante, nr) end
		for _, fps in { 30, 60 } do
			for _ = 1, fps do bild(p, V(0, 6, -12), 1 / fps) end
			local alt = {}
			for i, t in l do alt[i] = t.Position end
			for _ = 1, 3 * fps do
				bild(p, V(0, 6, -12), 1 / fps)
				local meist = 0
				for i, t in l do
					local s = (t.Position - alt[i]).Magnitude
					alt[i] = t.Position
					meist = math.max(meist, s)
				end
				if meist < 1e-5 then still += 1 end
				if fps == 30 then gross30 = math.max(gross30, meist) else gross60 = math.max(gross60, meist) end
			end
		end
	end
	pruefe("Motiv: Jede Spielart hat ihr eigenes Standbild aus mindestens sieben beschienenen Körpern (kein schwarzer Umriss) mit leuchtender Kante", #falsch == 0 and #klotz == 0 and #kante == 0, string.format("ohne eigenes: %s, zu dunkel: %s, ohne Kante: %s", table.concat(falsch, " "), table.concat(klotz, " "), table.concat(kante, " ")))
	pruefe("Motiv: Es bewegt sich in jedem Bild und nie sprunghaft (höchstens 0,9 Studs je Bild bei 30, 0,45 bei 60 Bildern – das ist der Läufer)", still == 0 and gross30 > 0 and gross30 <= 0.9 and gross60 <= 0.45 and gross60 < gross30 * 0.65, string.format("%.2f und %.2f Studs, %d-mal still", gross30, gross60, still))
	-- Von hinten: dasselbe, aufrecht und dem Betrachter zugewandt; Rot bleibt auf der roten Hälfte
	local p = portal(2)
	local function rot(z: number): (number, number)
		for _ = 1, 60 do bild(p, V(0, 6, z), 1 / 60) end
		local x, n, tief = 0, 0, 0
		for _, t in motive(p) do
			if t.Material ~= M.Enum.Material.Neon and t.Color.R > 0.6 and t.Color.B < 0.4 then
				local o = p.basis:ToObjectSpace(t.CFrame).Position
				x += o.X
				tief += o.Z
				n += 1
			end
		end
		return if n > 0 then x / n else 0, n
	end
	local vorn, n1 = rot(-12)
	local hinten, n2 = rot(12)
	pruefe("Motiv: Wer um das Portal herumgeht, sieht es dort genauso; Rot bleibt auf der roten Seite des Rahmens", n1 > 0 and n1 == n2 and math.abs(vorn) > 1 and math.sign(vorn) == math.sign(hinten), string.format("vorn %.1f (%d), hinten %.1f (%d)", vorn, n1, hinten, n2))
end

-- ---------- 3) Teilchen: jede Spielart zieht ihr Eigenes in den Wirbel ----------
do
	local wer, doppelt, falsch = {}, 0, {}
	for nr = 1, 7 do
		local p = portal(nr)
		local n = {}
		for _, t in scheiben(p) do
			for _, e in t:GetChildren() do
				if e.ClassName ~= "ParticleEmitter" or e.Name == "Wolke" then continue end
				if not e.LockedToPart or e.ShapeInOut ~= M.Enum.ParticleEmitterShapeInOut.Inward or not string.find(e.Texture, "^rbxasset://textures/particles/") then table.insert(falsch, e.Name) end
				if wer[e.Name] then doppelt += 1 end
				wer[e.Name] = true
				table.insert(n, e.Name)
			end
		end
		if #n < 2 then table.insert(falsch, "Portal " .. nr) end
	end
	pruefe("Sog: Jede Spielart zieht mindestens zwei eigene Stoffe auf Spiralen in die Mitte (am drehenden Träger, nach innen, nur Roblox-Bilder)", doppelt == 0 and #falsch == 0, string.format("%d doppelt, falsch: %s", doppelt, table.concat(falsch, ", ")))
end

-- ---------- 4) Nichts ist überstrahlt ----------
do
	local weiss, schlimmst = {}, 0
	for nr = 1, 7 do
		local p = portal(nr)
		for _ = 1, 30 do bild(p, V(0, 6, -12), 1 / 30) end
		for _, b in p.riss.himmel do
			if b:IsA("BasePart") then -- seit 02.01. feste Flächen
				local w = math.min(b.Color.R, b.Color.G, b.Color.B)
				schlimmst = math.max(schlimmst, w)
				if w > 0.5 then weiss[nr] = true end
				continue
			end
			for _, k in b.Color.a[1] do
				local c = k.a[2]
				local w = math.min(c.R, c.G, c.B) * b.Brightness
				schlimmst = math.max(schlimmst, w)
				if w > 0.5 then weiss[nr] = true end
			end
		end
	end
	local l = {}
	for nr in weiss do table.insert(l, nr) end
	pruefe("Farbe: Die Fläche hinter dem Wirbel ist nirgends fast weiß (schwächster Farbkanal höchstens 0,5)", #l == 0, string.format("höchstens %.2f, zu hell: %d Portale", schlimmst, #l))
end
-- Auch nicht in einer einzigen Farbe: Rote Bahnen vor rotem Himmel waren in echtem Roblox eine platte rote Fläche (das rote Licht war am Anschlag)
do
	local platt, werte = {}, {}
	for name, st in ST.STOFFE do
		local function zweiter(c: any): number -- zweitstärkster Farbkanal: erst er macht aus Rot ein Orange
			local k = { c.R, c.G, c.B }
			table.sort(k)
			return k[2]
		end
		local h = st.himmel[2]:Lerp(st.himmel[1], 0.5)
		if zweiter(st.kante) > 0.35 or zweiter(h) > 0.2 then continue end -- (Mischfarben haben noch Luft nach oben)
		local arm = st.arm or st.kante2 or st.kante
		local hell = math.max(h.R, h.G, h.B)
		table.insert(werte, string.format("%s: Grund %.2f, zweite Bahn %.2f", name, hell, zweiter(arm)))
		if hell > 0.25 or zweiter(arm) < 0.4 then table.insert(platt, name) end
	end
	pruefe("Farbe: Wo Rand und Grund dieselbe reine Farbe haben, ist der Grund fast schwarz und jede zweite Bahn eine andere Farbe", #platt == 0 and #werte > 0, table.concat(werte, "; "))
end
-- Hinter dem Motiv steht kein Kreuz: Kein Pfosten ragt über einen Balken hinaus, der an ihm beiderseits übersteht
do
	local We = holen("client/Portalwelt")
	local kreuze = {}
	for name, sz in We.SZENEN do
		local l = We.auswahl(sz, We.MENGE[3])
		for _, p in l do
			if p[2] ~= "b" or p[5] > 1.3 or p[6] < 3 or math.abs(p[7] or 0) > 20 then continue end -- ein Pfosten
			for _, b in l do
				if b[2] ~= "b" or b[5] < 2 or b[6] > 1.2 or math.abs(b[7] or 0) > 20 then continue end -- ein Balken
				local links, rechts = p[3] - p[5] / 2 - (b[3] - b[5] / 2), b[3] + b[5] / 2 - (p[3] + p[5] / 2)
				local drueber = p[4] + p[6] / 2 - (b[4] + b[6] / 2)
				if links > 0.25 and rechts > 0.25 and drueber > 0.25 then table.insert(kreuze, name) break end
			end
		end
	end
	pruefe("Welt: Hinter dem Motiv sieht nichts aus wie ein Kreuz", #kreuze == 0, if #kreuze == 0 then "keins" else table.concat(kreuze, ", "))
end

-- ---------- 5) Näher kommen: weich stärker ----------
do
	local p = portal(6)
	local function menge(): number
		local n = 0
		for _, e in p.ordner:GetDescendants() do if e.ClassName == "ParticleEmitter" and e.Enabled then n += e.Rate * (e.Lifetime.Min + e.Lifetime.Max) / 2 end end
		return n
	end
	p.ausbruch, p.puls, p.pulsSoll = 1e9, 0, 0
	for _ = 1, 240 do bild(p, V(0, 6, -40), 1 / 60) end
	local fern, fernTempo = menge(), p.schwung or 0
	local function licht(): number
		local n, z = 0, 0
		for _, b in p.ordner:GetDescendants() do if b.Name == "Wirbelarm" and b.LightEmission > 0 then n += b.Brightness z += 1 end end
		return if z > 0 then n / z else 0
	end
	local hell0, vt, vl, st, sl = licht(), fernTempo, licht(), 0, 0
	local rueck = 0
	for i = 1, 180 do -- drei Sekunden heran, von 40 auf 4 Studs
		bild(p, V(0, 6, -40 + 36 * i / 180), 1 / 60)
		local t, l = p.schwung or 0, licht()
		st, sl = math.max(st, math.abs(t - vt)), math.max(sl, math.abs(l - vl))
		if t < vt - 1e-4 then rueck += 1 end
		vt, vl = t, l
	end
	for _ = 1, 60 do bild(p, V(0, 6, -4), 1 / 60) end
	local nahMenge, nahTempo, hell1 = menge(), p.schwung or 0, licht()
	pruefe("Annäherung: Der Wirbel wird schneller, heller und dichter – in lauter kleinen Schritten, nie ruckartig", nahTempo > fernTempo * 1.5 and hell1 > hell0 * 1.1 and nahMenge > fern * 1.15 and st < 0.06 and sl < 0.08 and rueck == 0,
		string.format("Tempo %.2f auf %.2f (je Bild höchstens %.3f), Licht %.2f auf %.2f (je Bild %.3f), Teilchen %.0f auf %.0f", fernTempo, nahTempo, st, hell0, hell1, sl, fern, nahMenge))
	-- Ausbruch: alle paar Sekunden, an- und abschwellend
	p.ausbruch = 0.5
	local raus, alt = 0, M.meta.METH.Emit
	M.meta.METH.Emit = function(_, n) raus += n or 16 end
	local spitze, sprung, v = 0, 0, p.puls or 0
	for _ = 1, 240 do
		bild(p, V(0, 6, -10), 1 / 60)
		local x = p.puls or 0
		spitze, sprung = math.max(spitze, x), math.max(sprung, math.abs(x - v))
		v = x
	end
	M.meta.METH.Emit = alt
	pruefe("Ausbruch: Alle paar Sekunden schießt ein Schwall heraus; er schwillt an und wieder ab (höchstens ein Zehntel je Bild)", raus > 0 and spitze > 0.3 and v < spitze * 0.2 and sprung <= 0.1, string.format("%d Teilchen, Spitze %.2f, am Ende %.2f, je Bild höchstens %.3f", raus, spitze, v, sprung))
end

-- ---------- 6) Eine Minute davor: nichts wächst, und die Grenzen halten ----------
do
	local function zaehle(o: any): { [string]: number }
		local z = { teile = 0, Beam = 0, ParticleEmitter = 0, licht = 0, alle = 0 } :: any
		for _, x in o:GetDescendants() do
			z.alle += 1
			if x:IsA("BasePart") then z.teile += 1 end
			if z[x.ClassName] then z[x.ClassName] += 1 end
			if x.ClassName == "PointLight" or x.ClassName == "SpotLight" or x.ClassName == "SurfaceLight" then z.licht += 1 end
		end
		return z
	end
	local VORHER = { { Beam = 77, ParticleEmitter = 14, licht = 0 }, { Beam = 196, ParticleEmitter = 60, licht = 2 }, { Beam = 203, ParticleEmitter = 60, licht = 3 } } -- bis 01.01.: alle sieben zusammen
	for s = 1, 3 do
		aufstellen(s)
		M.lauf(6)
		local o = workspace:FindFirstChild("Portalbild")
		local p = portal(4)
		for _ = 1, 150 do bild(p, V(0, 6, -14), 1 / 30) end
		M.lauf(6)
		local a = zaehle(o)
		local w0 = #workspace:GetDescendants()
		for i = 1, 60 * 30 do
			bild(portal(1 + i // 260 % 7), V(6 * math.sin(i / 50), 6, if i // 400 % 2 == 0 then -12 else 12), 1 / 30)
			if i % 10 == 0 then M.lauf(0.33) end
		end
		M.lauf(6)
		local b = zaehle(o)
		local w1 = #workspace:GetDescendants()
		local v = VORHER[s]
		local mal = if s == 3 then 1.25 else 1
		pruefe(({ "Niedrig", "Mittel", "Hoch" })[s] .. ": Nach einer Minute ist kein einziges Teil dazugekommen; " .. (if s == 3 then "höchstens ein Viertel mehr Bahnen, Quellen und Lichter als vorher" else "nicht mehr Bahnen, Quellen und Lichter als vorher"),
			a.alle == b.alle and w1 <= w0 and b.Beam <= v.Beam * mal + 0.5 and b.ParticleEmitter <= v.ParticleEmitter * mal + 0.5 and b.licht <= v.licht, string.format("%d / %d Instanzen, Teile %d, Bahnen %d (vorher %d), Quellen %d (vorher %d), Lichter %d (vorher %d)", a.alle, b.alle, b.teile, b.Beam, v.Beam, b.ParticleEmitter, v.ParticleEmitter, b.licht, v.licht))
	end
end

-- ---------- 7) Der Durchgang: ein Wirbel um den Blick ----------
do
	aufstellen(3)
	local figur = Bau.roboter({ name = "Ich", farbe = M.Color3.fromRGB(230, 120, 40) })
	figur.Parent = workspace
	ich.Character = figur
	local p = portal(1)
	local function gehen(): (number, number, number, number, number)
		local gesehen, sprung, weg, blende, offen = 0, 0, 0, 0, 0
		local alt, sicht = nil, 1
		for i = 1, 150 do
			local z = -14 + i * 22 / 60
			local c = p.basis * C.new(0.4, 3.7, z) * C.Angles(0, math.pi, 0)
			figur.PrimaryPart.CFrame = c
			cam.CFrame = C.lookAt((p.basis * C.new(0.4, 7, z - 12)).Position, (p.basis * C.new(0.4, 5, z + 4)).Position)
			G.takt(1 / 60)
			PO.bild(1 / 60, cam.CFrame.Position, cam.CFrame.LookVector, c.Position, i)
			local t = cam:FindFirstChild("Portalschlieren")
			if t then
				local an, m = 0, 1
				for _, b in t:GetChildren() do if b.ClassName == "Beam" and b.Enabled then an += 1 m = b.LocalTransparencyModifier end end
				if an > 0 then
					gesehen += 1
					local r = cam.CFrame:ToObjectSpace(t.CFrame).RightVector
					local w = math.atan2(r.Y, r.X)
					if alt then
						local d = rund(w - alt)
						weg += math.abs(d)
						sprung = math.max(sprung, math.abs(d))
						if m > sicht then blende = math.max(blende, m - sicht) end
					end
					alt, sicht = w, m
				end
			end
			offen = math.max(offen, p.schwung or 0)
			M.lauf(0.016)
		end
		return gesehen, math.deg(weg), math.deg(sprung), blende, offen
	end
	local n, weg, sprung, blende, offen = gehen()
	pruefe("Durchgang: Um den Blick dreht sich ein Wirbel (mindestens eine Vierteldrehung, höchstens 7 Grad je Bild) und blendet weich aus; der Wirbel im Portal schießt an", n >= 30 and weg >= 90 and sprung <= 7 and blende <= 0.06 and offen > 3, string.format("%d Bilder, %.0f Grad, je Bild höchstens %.1f, Ausblenden je Bild %.3f, Tempo bis %.1f", n, weg, sprung, blende, offen))
	local echt = ST.ruhig
	ST.ruhig = function() return true end
	M.lauf(4)
	for _ = 1, 200 do G.takt(1 / 30) end
	local still = gehen()
	ST.ruhig = echt
	pruefe("Durchgang: Wer „Weniger Bewegung“ eingestellt hat, sieht keinen Wirbel um den Blick", still == 0 and n > 0, still .. " Bilder")
end
print(string.format("%d gut, %d schlecht", gut, schlecht))
if schlecht > 0 then error("Portalmitte: " .. schlecht .. " schlecht") end
