-- Prüfungen der Lobby-Halle (25.12.): Startplätze, Wege, Zeiten, Treppen, niemand fällt hinaus oder steckt fest, Platz um die Portale, Teile und Lichter je Stufe.
-- Geht auch an einem alten Stand (PROJEKT=…): Dort müssen die meisten rot sein.
local gut, schlecht = 0, 0
local function pruefe(name: string, ok: boolean, zusatz: string?)
	if ok then gut += 1 else schlecht += 1 end
	print((if ok then "✓ " else "✗ ") .. name .. (if zusatz then " – " .. zusatz else ""))
end
local Enum, Vector3, CFrame = M.Enum, M.Vector3, M.CFrame
local Lob, Leistung = holen("server/Lobby"), holen("client/Leistung")
Lob.sofort = true
Lob.bauen()
local halle: any = workspace:FindFirstChild("Lobby")
-- ---------- Boden am Start: keine Platte steckt in einer anderen (Meldung des Besitzers vom 30.12.) ----------
local function bodenPruefen()
	local HM = holen("shared/Hallenmass")
	local mitte = Lob.MITTE + HM.START
	local l = {}
	for _, t in halle:GetDescendants() do
		if t:IsA("BasePart") and t.Transparency < 0.9 and not t.CanCollide and (t.Position - mitte).Magnitude < 60 then
			local cf, h = t.CFrame, t.Size / 2
			local walze = t.Shape == Enum.PartType.Cylinder
			if walze and math.abs(cf.RightVector.Y) > 0.99 and t.Position.Y + h.X < Lob.MITTE.Y + 0.4 then
				table.insert(l, { n = t.Name, oben = t.Position.Y + h.X, p = t.Position, r = h.Y })
			elseif not walze and cf.UpVector.Y > 0.99 and t.Position.Y + h.Y < Lob.MITTE.Y + 0.4 then
				table.insert(l, { n = t.Name, oben = t.Position.Y + h.Y, p = t.Position, rx = cf.RightVector, rz = cf.LookVector, hx = h.X, hz = h.Z, grund = t.Material == Enum.Material.DiamondPlate })
			end
		end
	end
	local bahnen, flimmern, wo, ort = 0, 0, "", ""
	for x = -34, 34, 0.4 do
		for z = -34, 34, 0.4 do
			if x * x + z * z > 34 * 34 then continue end
			local a, b, an, bn, n = -9, -9, "", "", 0
			local gesehen: { [any]: boolean } = {}
			for _, t in l do
				local dx, dz = mitte.X + x - t.p.X, mitte.Z + z - t.p.Z
				local da = if t.r then dx * dx + dz * dz < t.r * t.r else math.abs(dx * t.rx.X + dz * t.rx.Z) < t.hx and math.abs(dx * t.rz.X + dz * t.rz.Z) < t.hz
				if not da then continue end
				-- runde Platten mit derselben Mitte liegen mit Absicht aufeinander, alles andere nicht (kleine Runde sind Ölflecken)
				local gruppe = if t.r and t.r < 4 then nil elseif t.r then string.format("%.1f/%.1f", t.p.X, t.p.Z) elseif t.grund then t else nil
				if gruppe and not gesehen[gruppe] then
					gesehen[gruppe] = true
					n += 1
				end
				if t.oben > a then a, b, an, bn = t.oben, a, t.n, an elseif t.oben > b then b, bn = t.oben, t.n end
			end
			if n > 1 then
				bahnen += 1
				ort = string.format("%.1f/%.1f %s + %s", x, z, an, bn)
			end
			if a - b < 0.0099 and a > 0 then
				flimmern += 1
				wo = string.format("%s + %s bei %.1f/%.1f", an, bn, x, z)
			end
		end
	end
	pruefe("Bodenteile am Start gefunden", #l > 40, tostring(#l))
	pruefe("Am Start liegen nie zwei Wege oder Platten ineinander", bahnen == 0, bahnen .. " Stellen " .. ort)
	pruefe("Am Start flimmert kein Boden", flimmern == 0, flimmern .. " Stellen " .. wo)
end
local MX, MZ, R = Lob.MITTE.X, Lob.MITTE.Z, Lob.RADIUS
bodenPruefen()
local TEMPO, SPRUNG, HOCH, BREIT, TRITT = 22, 3.85, 4.7, 1.1, 0.65 -- Laufen, Sprunghöhe, Körper, halbe Breite, Stufe ohne Sprung

-- ---------- Säulen: Was steht über jedem Punkt eines Rasters fest im Weg? ----------
local RAST = 1
local N = math.ceil(R + 6)
local BR = 2 * N + 1
local saeule: { [number]: { { number } } } = {}
local function nr(ix: number, iz: number): number return (ix + N) * BR + iz + N end
-- Schnitt einer senkrechten Linie mit einem Teil, das nach der Seite um „rand“ dicker gedacht ist: unten, oben
local function schnitt(t: any, x: number, z: number, rand: number): (number?, number?)
	local cf, g = t.CFrame, t.Size
	local p = cf.Position
	local rx, ux, lx = cf.RightVector, cf.UpVector, -cf.LookVector
	local h = { g.X / 2, g.Y / 2, g.Z / 2 }
	local achsen = { rx, ux, lx }
	local dx, dz = x - p.X, z - p.Z
	local walze, keil = t.Shape == Enum.PartType.Cylinder, t.Shape == Enum.PartType.Wedge
	if walze and math.abs(rx.Y) > 0.99 then
		if dx * dx + dz * dz > (h[2] + rand) ^ 2 then return nil end
		return p.Y - h[1], p.Y + h[1]
	end
	if t.Shape == Enum.PartType.Ball then
		local q = (h[1] + rand) ^ 2 - dx * dx - dz * dz
		if q <= 0 then return nil end
		local s = math.min(h[1], math.sqrt(q))
		return p.Y - s, p.Y + s
	end
	local von, bis = -1e9, 1e9
	local function ebene(a: number, b: number, grenze: number): boolean -- a + b·y <= grenze
		if math.abs(b) < 1e-6 then return a <= grenze end
		local y = (grenze - a) / b
		if b > 0 then bis = math.min(bis, y) else von = math.max(von, y) end
		return true
	end
	for i = 1, 3 do
		local a = achsen[i]
		local eben = dx * a.X + dz * a.Z
		local dick = h[i] + rand * math.sqrt(math.max(0, 1 - a.Y * a.Y))
		if not ebene(eben, a.Y, dick) or not ebene(-eben, -a.Y, dick) then return nil end
	end
	if keil then -- Schräge: oben vorn (−Z) fehlt
		local ny, nz = h[3], -h[2]
		local l = math.sqrt(ny * ny + nz * nz)
		local n = (ux * (ny / l) + lx * (nz / l))
		if not ebene(dx * n.X + dz * n.Z, n.Y, rand * 0) then return nil end
	end
	if von >= bis then return nil end
	return p.Y + von, p.Y + bis
end
local fest = {}
for _, t in halle:GetDescendants() do
	if t:IsA("BasePart") and t.CanCollide then table.insert(fest, t) end
end
for _, t in fest do
	if t.Name == "Boden" then continue end
	local cf, g = t.CFrame, t.Size
	local ex = (math.abs(cf.RightVector.X) * g.X + math.abs(cf.UpVector.X) * g.Y + math.abs(cf.LookVector.X) * g.Z) / 2 + BREIT
	local ez = (math.abs(cf.RightVector.Z) * g.X + math.abs(cf.UpVector.Z) * g.Y + math.abs(cf.LookVector.Z) * g.Z) / 2 + BREIT
	local x, z = cf.Position.X - MX, cf.Position.Z - MZ
	for ix = math.max(-N, math.ceil(x - ex)), math.min(N, math.floor(x + ex)) do
		for iz = math.max(-N, math.ceil(z - ez)), math.min(N, math.floor(z + ez)) do
			local u, o = schnitt(t, MX + ix, MZ + iz, BREIT)
			if u and o and o > 0.02 then
				local k = nr(ix, iz)
				local l = saeule[k] or {}
				saeule[k] = l
				table.insert(l, { u, o })
			end
		end
	end
end
-- Standplätze je Rasterpunkt: Oberseiten mit Platz für den Körper darüber
local function stellen(ix: number, iz: number): { number }
	local l = saeule[nr(ix, iz)]
	if not l then return { 0 } end
	table.sort(l, function(a, b) return a[1] < b[1] end)
	local da: { number } = {}
	local oben = 0
	for _, s in l do
		if s[1] - oben >= HOCH then table.insert(da, oben) end
		if s[2] > oben then oben = s[2] end
	end
	table.insert(da, oben)
	return da
end
type Ort = { ix: number, iz: number, y: number, nach: { Ort }, zu: { Ort }, da: boolean, heim: boolean }
local orte: { [number]: { Ort } } = {}
for ix = -N, N do
	for iz = -N, N do
		if ix * ix + iz * iz < (R + 5) ^ 2 then
			local l = {}
			for _, y in stellen(ix, iz) do table.insert(l, { ix = ix, iz = iz, y = y, nach = {}, zu = {}, da = false, heim = false }) end
			orte[nr(ix, iz)] = l
		end
	end
end
-- Von a nach b: höchstens ein Sprung hinauf, hinunter beliebig; beim Übertreten muss der Körper durchpassen
local function frei(ix: number, iz: number, von: number, bis: number): boolean
	for _, s in saeule[nr(ix, iz)] or {} do
		if s[2] > von + 0.02 and s[1] < bis + HOCH then return false end
	end
	return true
end
local RICHTUNG = { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } }
for _, l in orte do
	for _, a in l do
		for _, r in RICHTUNG do
			for _, b in orte[nr(a.ix + r[1], a.iz + r[2])] or {} do
				local d = b.y - a.y
				local geht = if d > 0 then d <= SPRUNG and frei(a.ix, a.iz, a.y, b.y) else frei(b.ix, b.iz, b.y, a.y)
				if geht then
					table.insert(a.nach, b)
					table.insert(b.zu, a)
				end
			end
		end
	end
end
local function fluten(von: { Ort }, welche: string, merk: string)
	local q = von
	for _, o in von do (o :: any)[merk] = true end
	local i = 1
	while i <= #q do
		for _, b in (q[i] :: any)[welche] do
			if not b[merk] then
				b[merk] = true
				table.insert(q, b)
			end
		end
		i += 1
	end
end

-- ---------- Startplätze ----------
math.randomseed(7)
local starts = {}
local eng, engWo = 1e9, ""
for i = 1, 600 do
	local p = Lob.startpunkt()
	table.insert(starts, p)
	for _, t in fest do
		if t.Name ~= "Boden" then
			local q = t.CFrame:PointToObjectSpace(Vector3.new(p.X, math.clamp(t.Position.Y, 0.7, 5), p.Z))
			local d = Vector3.new(math.max(0, math.abs(q.X) - t.Size.X / 2), math.max(0, math.abs(q.Y) - t.Size.Y / 2), math.max(0, math.abs(q.Z) - t.Size.Z / 2)).Magnitude
			if d < eng then eng, engWo = d, string.format("%s bei %.0f/%.0f", t.Name, p.X - MX, p.Z - MZ) end
		end
	end
end
pruefe("Startplätze: 600 gewürfelte Plätze stehen frei (ringsum mindestens 2 Studs)", eng >= 2, string.format("engster Abstand %.2f, %s", eng, engWo))

-- ---------- Wege am Boden ----------
-- Entfernung jedes Rasterpunkts bis zum Ziel (16 Richtungen, höchstens 3 % länger als der gerade Weg)
local sperrig: { [number]: boolean } = {}
for ix = -N, N do
	for iz = -N, N do
		local l = orte[nr(ix, iz)]
		sperrig[nr(ix, iz)] = not l or l[1].y > TRITT
	end
end
local SCHRITTE = {}
for dx = -2, 2 do
	for dz = -2, 2 do
		if (dx ~= 0 or dz ~= 0) and (math.abs(dx) == 1 or math.abs(dz) == 1) then table.insert(SCHRITTE, { dx, dz, math.sqrt(dx * dx + dz * dz) }) end
	end
end
table.insert(SCHRITTE, { 1, 0, 1 }) table.insert(SCHRITTE, { -1, 0, 1 }) table.insert(SCHRITTE, { 0, 1, 1 }) table.insert(SCHRITTE, { 0, -1, 1 })
local function feld(zx: number, zz: number, weit: number): { [number]: number }
	local d: { [number]: number } = {}
	local eimer: { [number]: { number } } = {}
	local function dazu(k: number, w: number)
		if d[k] and d[k] <= w then return end
		d[k] = w
		local e = math.floor(w)
		eimer[e] = eimer[e] or {}
		table.insert(eimer[e], k)
	end
	for ix = math.floor(zx - weit), math.ceil(zx + weit) do
		for iz = math.floor(zz - weit), math.ceil(zz + weit) do
			if (ix - zx) ^ 2 + (iz - zz) ^ 2 <= weit * weit and not sperrig[nr(ix, iz)] then dazu(nr(ix, iz), 0) end
		end
	end
	for e = 0, 600 do
		local l = eimer[e]
		local i = 1
		while l and i <= #l do
			local k = l[i]
			local w = d[k]
			if math.floor(w) == e then
				local ix, iz = k // BR - N, k % BR - N
				for _, s in SCHRITTE do
					local jx, jz = ix + s[1], iz + s[2]
					if math.abs(jx) <= N and math.abs(jz) <= N and not sperrig[nr(jx, jz)] and not sperrig[nr(ix + math.round(s[1] / 2), iz + math.round(s[2] / 2))] then dazu(nr(jx, jz), w + s[3]) end
				end
			end
			i += 1
		end
	end
	return d
end
-- Wie viele Portale stehen da? Ihre Lage kommt aus Hallenmass; an einem alten Stand schauen sie noch zur Hallenmitte
local PORTALE = 0
while PORTALE < 20 and Lob.portal(PORTALE + 1) do PORTALE += 1 end
local daHM, HM = pcall(holen, "shared/Hallenmass")
local function portalLage(i: number): any
	if daHM and HM.portal then return HM.portal(Lob.MITTE, i) end
	local p = Lob.portal(i)
	return CFrame.lookAt(Vector3.new(p.X, 0, p.Z), Vector3.new(MX, 0, MZ))
end
local ziele = {}
for i = 1, PORTALE do
	local p = Lob.portal(i)
	table.insert(ziele, { name = "Portal " .. i, portal = true, f = feld(p.X - MX, p.Z - MZ, 7.4) })
end
for _, t in halle:GetDescendants() do
	if t:IsA("ProximityPrompt") then
		local p = (t.Parent :: any).Position
		table.insert(ziele, { name = t.ObjectText, portal = false, f = feld(p.X - MX, p.Z - MZ, 11) }) -- (antippen kann man ab 14 Studs, gemessen von der Mitte des Bildschirms)
	end
end
local fehlt, naechst, geraet, alleP, wer = 0, 0, 0, 0, ""
for _, p in starts do
	local k = nr(math.round(p.X - MX), math.round(p.Z - MZ))
	local kurz = 1e9
	for _, z in ziele do
		local w = z.f[k]
		if not w then
			fehlt += 1
			wer = z.name
			continue
		end
		if z.portal then
			kurz = math.min(kurz, w)
			alleP = math.max(alleP, w / TEMPO)
		elseif w / TEMPO > geraet then
			geraet, wer = w / TEMPO, z.name
		end
	end
	naechst = math.max(naechst, kurz / TEMPO)
end
pruefe("Wege: von jedem Startplatz kommt man zu Fuß und ohne Sprung zu allen 7 Portalen und 6 Geräten", fehlt == 0 and PORTALE == 7 and #ziele == 13, #ziele .. " Ziele, " .. fehlt .. " fehlende Wege")
pruefe("Zeiten: höchstens 3,5 s zum nächsten und 6 s zum fernsten Portal, 5 s zum weitesten Gerät – in einer Halle mit mindestens 110 Studs Halbmesser", naechst <= 3.5 and alleP <= 6 and geraet <= 5 and R >= 110, string.format("nächstes Portal %.2f s, weitestes Portal %.2f s, weitestes Gerät %.2f s (%s), Halbmesser %d", naechst, alleP, geraet, wer, R))
do -- Gegenprobe: ein Ring aus Wänden um die Startplätze
	local alt = table.clone(sperrig)
	for g = 0, 1439 do
		local sm = if daHM and HM.START then HM.START else Vector3.zero
		local x, z = sm.X + math.sin(math.rad(g / 4)) * 34, sm.Z + math.cos(math.rad(g / 4)) * 34
		for a = -1, 1 do for b = -1, 1 do sperrig[nr(math.round(x) + a, math.round(z) + b)] = true end end
	end
	local p = Lob.portal(1)
	local f = feld(p.X - MX, p.Z - MZ, 7.4)
	local s = starts[1]
	pruefe("Gegenprobe Wege: hinter einer geschlossenen Wand gibt es keinen Weg", f[nr(math.round(s.X - MX), math.round(s.Z - MZ))] == nil)
	sperrig = alt
end

-- ---------- Überall hin, nirgends hinaus, nirgends fest ----------
local heim: { Ort } = {}
for _, p in starts do
	local o = (orte[nr(math.round(p.X - MX), math.round(p.Z - MZ))] or {})[1]
	if o and not o.da then
		o.da = true
		table.insert(heim, o)
	end
end
fluten(table.clone(heim), "nach", "da")
fluten(table.clone(heim), "zu", "heim")
local hoechst, hWo, draussen, stecken, sWo, oben, plaetze = 0, "", 0, 0, {}, 0, 0
for _, l in orte do
	for _, o in l do
		if o.da then
			plaetze += 1
			local r = math.sqrt(o.ix * o.ix + o.iz * o.iz)
			if o.y > hoechst then hoechst, hWo = o.y, string.format("%d/%d", o.ix, o.iz) end
			if r > R + 0.5 then draussen += 1 end
			if not o.heim then stecken += 1 else
				for _, b in o.nach do -- wo geht es hinein, aber nicht mehr heraus?
					if not b.heim and #sWo < 8 then table.insert(sWo, string.format("%d/%.1f/%d → %d/%.1f/%d", o.ix, o.y, o.iz, b.ix, b.y, b.iz)) end
				end
			end
			if o.y > 19 and o.y < 21 and r > 94 then oben += 1 end
		end
	end
end
pruefe("Niemand kommt durch oder über die Wand hinaus", draussen == 0, string.format("%d erreichbare Plätze, höchster %.1f bei %s, draußen %d", plaetze, hoechst, hWo, draussen))
pruefe("Niemand steckt irgendwo fest: von jedem erreichbaren Platz führt ein Weg zurück", stecken == 0 and plaetze > 5000, stecken .. " Fallen " .. table.concat(sWo, ", "))
pruefe("Obergeschoss: Man kommt hinauf, und dort ist Platz (mindestens 2.500 Plätze von 1 mal 1 Stud)", oben >= 2500, oben .. " Plätze")

-- Treppen: nur gehen, nie springen
local treppen = {}
for _, t in halle:GetChildren() do if t.Name == "Treppe" then table.insert(treppen, t) end end
local rauf, bruch = 0, ""
for _, t in treppen do
	local lang = t.Size.Z
	local y, ok, stufe = 0, true, 0
	for i = 0, math.floor(lang) + 7 do
		local p = t.CFrame * Vector3.new(0, 0, -lang / 2 - 4 + i)
		local best = nil
		for _, s in stellen(math.round(p.X - MX), math.round(p.Z - MZ)) do
			if math.abs(s - y) <= 1.5 then best = s end -- das Raster ist 1 Stud weit, die Rampe steigt je Stud 0,63, quer dazu gerundet bis 1,4; den Absatz selbst misst die Schräge unten
		end
		if not best then
			ok = false
			bruch ..= string.format(" bei %.0f/%.0f auf %.1f", p.X - MX, p.Z - MZ, y)
			break
		end
		stufe = math.max(stufe, best - y)
		y = best
	end
	if ok and y > 19 then rauf += 1 end
end
-- Schräge und Absatz genau gemessen: Sprung am oberen Ende und Steigung
local absatz, steil = 0, 0
for _, t in treppen do
	steil = math.max(steil, math.deg(math.atan2(t.Size.Y, t.Size.Z)))
	local kante = (t.CFrame * CFrame.new(0, t.Size.Y / 2, t.Size.Z / 2)).Position
	local gang = 1e9
	for _, f in halle:GetChildren() do
		if f.Name == "Laufgang" then
			for i = 0, 40 do -- von der Oberkante der Treppe 2 Studs zurück bis 2 vor: Wo beginnt der Gang?
				local p = (t.CFrame * CFrame.new(0, 0, t.Size.Z / 2 - 2 + i * 0.1)).Position
				local q = f.CFrame:PointToObjectSpace(Vector3.new(p.X, f.Position.Y, p.Z))
				if math.abs(q.X) <= f.Size.X / 2 and math.abs(q.Z) <= f.Size.Z / 2 then
					local hier = math.min(kante.Y, kante.Y - (2 - i * 0.1) * t.Size.Y / t.Size.Z)
					gang = math.min(gang, f.Position.Y + f.Size.Y / 2 - hier)
					break
				end
			end
		end
	end
	absatz = math.max(absatz, gang)
end
pruefe("Treppen: zwei Stück, begehbar ohne Sprung (Steigung unter 40 Grad, Absatz oben höchstens 0,6 Studs)", #treppen == 2 and rauf == 2 and steil < 40 and absatz <= 0.6, string.format("%d Treppen, %d begehbar%s, %.0f Grad, Absatz %.2f", #treppen, rauf, bruch, steil, absatz))

-- ---------- Platz um die Portale ----------
local imWeg, was = 0, {}
for i = 1, PORTALE do
	local cf = portalLage(i)
	for _, t in halle:GetDescendants() do
		if t:IsA("BasePart") and (t.Transparency < 1 or t.CanCollide) and not string.find(t.Name, "^Portal") and t.Name ~= "Boden" and t.Name ~= "Gehaeuse" and t.Name ~= "Bildschirm" and t.Name ~= "Bildrahmen" and t.Name ~= "Schirmholm" and t.Name ~= "Huelle" and t.Name ~= "Lichthof" and not t:FindFirstAncestor("Flieger") then
			local q = cf:ToObjectSpace(t.CFrame)
			local g = t.Size
			local a, b, c = q.RightVector, q.UpVector, q.LookVector
			-- trennt eine Achse die beiden Kästen? (6 Flächenrichtungen reichen hier)
			local hx, hy, hz = 17, 23.7, 18
			local d = q.Position - Vector3.new(0, 24.3, 4)
			local ex = (math.abs(a.X) * g.X + math.abs(b.X) * g.Y + math.abs(c.X) * g.Z) / 2
			local ey = (math.abs(a.Y) * g.X + math.abs(b.Y) * g.Y + math.abs(c.Y) * g.Z) / 2
			local ez = (math.abs(a.Z) * g.X + math.abs(b.Z) * g.Y + math.abs(c.Z) * g.Z) / 2
			local drin = math.abs(d.X) < hx + ex and math.abs(d.Y) < hy + ey and math.abs(d.Z) < hz + ez
			if drin then
				for k, ax in { a, b, c } do
					local halb = ({ g.X, g.Y, g.Z })[k] / 2
					if math.abs(d:Dot(ax)) > halb + math.abs(ax.X) * hx + math.abs(ax.Y) * hy + math.abs(ax.Z) * hz then drin = false end
				end
			end
			if drin and q.Position.Y + ey > 0.62 then
				imWeg += 1
				if #was < 6 then table.insert(was, string.format("%s an Portal %d (%.0f/%.0f/%.0f)", t.Name, i, t.Position.X - MX, t.Position.Y, t.Position.Z - MZ)) end
			end
		end
	end
end
-- Einmal ganz herum: Von einem Punkt zum nächsten auf einem Rechteck knapp um das Gestell (es reicht von −18,8 bis 17,1; dazu ein halber Spieler und ein Stud Luft) kommt man zu Fuß, ohne Sprung und ohne Umweg
local rundum, enge, hinten = 0, "", 1e9
for i = 1, PORTALE do
	local cf = portalLage(i)
	local p = Lob.portal(i)
	hinten = math.min(hinten, R - math.sqrt((p.X - MX) ^ 2 + (p.Z - MZ) ^ 2))
	local ecken = { { -21, -13 }, { 19.3, -13 }, { 19.3, 21 }, { -21, 21 }, { -21, -13 } }
	local zu, n = 0, 0
	for k = 1, 4 do
		local a, e = ecken[k], ecken[k + 1]
		for s = 0, 33 do
			local q = cf * Vector3.new(a[1] + (e[1] - a[1]) * s / 34, 0, a[2] + (e[2] - a[2]) * s / 34)
			n += 1
			if sperrig[nr(math.round(q.X - MX), math.round(q.Z - MZ))] then zu += 1 end
		end
	end
	if zu == 0 then rundum += 1 else enge ..= string.format(" Portal %d an %d von %d Stellen zu", i, zu, n) end
end
pruefe("Portale: Um jedes läuft man ganz herum (Rechteck knapp um das Gestell, keine Stelle zu), dahinter bleiben mindestens 12 Studs bis zur Wand", PORTALE == 7 and rundum == 7 and hinten >= 34, string.format("%d von %d rundum frei%s, Wand %.0f Studs hinter der Mitte", rundum, PORTALE, enge, hinten))
pruefe("Portale: 34 breit, 48 hoch, 14 davor bis 22 dahinter ist alles frei", PORTALE == 7 and imWeg == 0, imWeg .. " Dinge im Weg " .. table.concat(was, ", "))
-- Zwei Freiräume dürfen sich nirgends überschneiden (trennende Richtung suchen)
local eng7, wer7 = 1e9, ""
for i = 1, PORTALE do
	for k = 1, i - 1 do
		local A, Bk = portalLage(i), portalLage(k)
		local ea, eb = {}, {}
		for _, e in { { -17, -14 }, { 17, -14 }, { 17, 22 }, { -17, 22 } } do
			table.insert(ea, A * Vector3.new(e[1], 0, e[2]))
			table.insert(eb, Bk * Vector3.new(e[1], 0, e[2]))
		end
		local best = -1e9
		for _, ax in { A.RightVector, A.LookVector, Bk.RightVector, Bk.LookVector } do
			local a0, a1, b0, b1 = 1e9, -1e9, 1e9, -1e9
			for q = 1, 4 do
				local u, v = ea[q]:Dot(ax), eb[q]:Dot(ax)
				a0, a1, b0, b1 = math.min(a0, u), math.max(a1, u), math.min(b0, v), math.max(b1, v)
			end
			best = math.max(best, b0 - a1, a0 - b1)
		end
		if best < eng7 then eng7, wer7 = best, k .. " und " .. i end
	end
end
pruefe("Portale: Die Freiräume von zwei Portalen überschneiden sich nirgends", PORTALE == 7 and eng7 >= 0, string.format("engste Stelle %.1f Studs zwischen %s", eng7, wer7))

-- ---------- Blick beim Ankommen: Sieht man sofort alle sieben? ----------
-- Kamera wie im Spiel (Main.client.luau, sichtSetzen): HM.BLICK_WEIT hinter dem Kopf, HM.BLICK darüber (früher 12 dahinter und 0,8 darunter), Bild 16:9 mit 68 Grad. Der eigene Roboter steht mit im Bild. Strahlen zu 15 Punkten in der Öffnung und 9 auf dem Schild
do
	local sicht = {}
	for _, t in halle:GetDescendants() do
		if t:IsA("BasePart") and t.Transparency < 0.5 and t.Name ~= "Boden" then
			table.insert(sicht, { cf = t.CFrame:Inverse(), g = t.Size / 2, p = t.Position, r = t.Size.Magnitude / 2, name = t.Name })
		end
	end
	local function trifft(q: any, a: any, e: any): boolean
		local u, v = q.cf * a, q.cf * e
		local d = v - u
		local t0, t1 = 0, 1
		for _, k in { "X", "Y", "Z" } do
			local o, r, h = (u :: any)[k], (d :: any)[k], (q.g :: any)[k]
			if math.abs(r) < 1e-9 then
				if math.abs(o) > h then return false end
			else
				local x, y = (-h - o) / r, (h - o) / r
				if x > y then x, y = y, x end
				t0, t1 = math.max(t0, x), math.min(t1, y)
				if t0 > t1 then return false end
			end
		end
		return true
	end
	local schlecht0, werNicht, schilder0, rand0 = 1, "", 1, 0
	local verdeckt: { string } = {}
	local s = if daHM and HM.START then HM.START else Vector3.new(0, 0, 24)
	local feld0 = if daHM and HM.STARTFELD then HM.STARTFELD else Vector3.new(10, 0, 3)
	for _, x in { -1, 0, 1 } do
		local auge = Lob.MITTE + s + Vector3.new(x * feld0.X, 5.7, 0)
		local vorn = ((if daHM and HM.START then Lob.MITTE + s - Vector3.new(0, -5.7, 140) else Lob.MITTE + Vector3.new(0, 5.7, 0)) - auge).Unit
		local kopf = auge
		auge = kopf - vorn * (if daHM and HM.BLICK_WEIT then HM.BLICK_WEIT else 12) + Vector3.new(0, if daHM and HM.BLICK then HM.BLICK else -0.8, 0)
		local ich = { cf = CFrame.new(kopf - Vector3.new(0, 2, 0)):Inverse(), g = Vector3.new(1.9, 2.75, 1), p = kopf - Vector3.new(0, 2, 0), r = 3.5, name = "EigenerRoboter" }
		local blick = CFrame.lookAt(auge, kopf):Inverse()
		-- nur Teile zwischen Kamera und Portalen
		for i = 1, PORTALE do
			local cf = portalLage(i)
			local ziel = cf.Position + Vector3.new(0, 18, 0)
			local weit = (ziel - auge).Magnitude
			local rich = (ziel - auge).Unit
			local nah: { any } = { ich }
			for _, q in sicht do
				local d = q.p - auge
				local l = d:Dot(rich)
				local quer = (d - rich * l).Magnitude
				-- was zum Portal selbst gehört, verdeckt es nicht
				local z = cf:PointToObjectSpace(q.p)
				if l > -q.r and l < weit + q.r and quer < q.r + 22 and not (math.abs(z.X) < 17 and z.Z > -14 and z.Z < 22 and q.r < 26) then table.insert(nah, q) end
			end
			local grund: { [string]: number } = {}
			local function frei(px: number, py: number, pz: number): boolean
				local e = cf * Vector3.new(px, py, pz)
				local b = blick * e
				if b.Z > -1 or math.abs(b.X / b.Z) > math.tan(math.rad(34)) * 16 / 9 or math.abs(b.Y / b.Z) > math.tan(math.rad(34)) then grund.Bildrand = (grund.Bildrand or 0) + 1 return false end
				for _, q in nah do
					if trifft(q, auge, e) then
						grund[q.name] = (grund[q.name] or 0) + 1
						return false
					end
				end
				return true
			end
			local da, n, da2, n2 = 0, 0, 0, 0
			for a = -2, 2 do for _, y in { 5, 12, 19 } do n += 1 if frei(a * 2.6, y, 0) then da += 1 end end end
			for a = -1, 1 do for _, y in { 28.5, 32, 35.5 } do n2 += 1 if frei(a * 8, y, 5.3) then da2 += 1 end end end
			if da / n < schlecht0 then schlecht0, werNicht = da / n, "Portal " .. i .. " von Startplatz " .. x end
			schilder0 = math.min(schilder0, da2 / n2)
			if da / n < 0.6 or da2 / n2 < 0.6 then
				for g, z in grund do table.insert(verdeckt, string.format("P%d/%d %s %d", i, x, g, z)) end
			end
			rand0 = math.max(rand0, math.abs(math.deg(math.atan2((blick * ziel).X, -(blick * ziel).Z))))
		end
	end
	pruefe("Ankommen: Von jedem Startplatz sieht man alle sieben Portale zugleich, ohne sich zu drehen (von jeder Öffnung mindestens 60 %, von jedem Schild mindestens 60 %)", PORTALE == 7 and schlecht0 >= 0.6 and schilder0 >= 0.6,
		string.format("%d Portale, schlechteste Öffnung %.0f %% (%s), schlechtestes Schild %.0f %%, äußerste Mitte bei %.0f Grad %s", PORTALE, schlecht0 * 100, werNicht, schilder0 * 100, rand0, table.concat(verdeckt, ", ")))
end
-- Immer dieselben: Reihenfolge wie in den Regeln, sieben verschiedene Farben, und nach zehnmal Abbauen und Aufbauen steht jedes am selben Ort – sofort, nicht erst nach und nach
do
	local farben, folge, verschieden = {}, {}, true
	for i = 1, PORTALE do
		local q = if daHM and type(HM.PORTALE[i]) == "table" then HM.PORTALE[i] else nil
		if q then
			folge[i] = q.art
			for _, f in farben do if math.abs(f.R - q.farbe.R) + math.abs(f.G - q.farbe.G) + math.abs(f.B - q.farbe.B) < 0.25 then verschieden = false end end
			table.insert(farben, q.farbe)
		end
	end
	local RG = holen("shared/Regeln")
	local soll = if type(RG.PORTALE) == "table" then table.concat(RG.PORTALE, " ") else "dm tdm gg bz kl rk zm"
	local ort = {}
	for i = 1, PORTALE do ort[i] = Lob.portal(i) end
	local weg = 0
	Lob.sofort = false
	for _ = 1, 10 do
		Lob.abbauen()
		Lob.bauen()
		for i = 1, 7 do
			local p = Lob.portal(i)
			if not p or not ort[i] or (p - ort[i]).Magnitude > 0.001 then weg += 1 end
		end
		local n = 0
		for _, t in workspace.Lobby:GetChildren() do if t.Name == "PortalFeld" then n += 1 end end
		if n ~= 7 then weg += 1 end
	end
	Lob.abbauen()
	M.lauf(0.2)
	Lob.sofort = true
	Lob.bauen()
	halle = workspace:FindFirstChild("Lobby")
	pruefe("Dauerhaft: zehnmal auf- und abgebaut stehen immer alle sieben sofort am selben Ort, in der Reihenfolge der Regeln, jedes in seiner Farbe", weg == 0 and #farben == 7 and verschieden and table.concat(folge, " ") == soll, weg .. " Abweichungen, " .. table.concat(folge, " "))
end

-- ---------- Flüssig: Teile, Lichter, Stoffe ----------
-- Der Parcours (31.12.) hat seine eigene Grenze, siehe tests/parcours.sh
local function imParcours(t: any): boolean
	while t and t ~= halle do
		if t.Name == "PcStation" then return true end
		t = t.Parent
	end
	return false
end
local licht = 0
for _, t in halle:GetDescendants() do if imParcours(t) then continue end if t:IsA("Light") or t.ClassName == "PointLight" or t.ClassName == "SpotLight" or t.ClassName == "SurfaceLight" then licht += 1 end end
Leistung.start()
local zahl = {}
for _, st in { 3, 2, 1 } do
	Leistung.setze(4 - st)
	for _ = 1, 150 do game:GetService("RunService").Heartbeat:Fire(1 / 60) end
	local n = 0
	for _, t in halle:GetDescendants() do if t:IsA("BasePart") and t.Transparency < 1 and (t.LocalTransparencyModifier or 0) == 0 and not imParcours(t) then n += 1 end end
	zahl[st] = n
end
Leistung.setze(1)
-- genauso gezählt: vor dem Umbau 3.808 / 3.464 / 2.688 sichtbare Teile und 33 Lichter, Halle mit drei Portalen 4.929 / 4.066 / 2.601. Erlaubt sind davon 5 % mehr
pruefe("Flüssig: mit sieben Portalen höchstens 5 % mehr sichtbare Teile als mit dreien, höchstens 39 Lichter", PORTALE == 7 and zahl[3] <= 5175 and zahl[2] <= 4269 and zahl[1] <= 2731 and licht <= 39, string.format("Hoch %d, Mittel %d, Niedrig %d, Lichter %d", zahl[3], zahl[2], zahl[1], licht))
local SD = holen("shared/StoffDaten").VARIANTEN
local stoffe, falsch, traegt = {}, 0, 0
for _, t in halle:GetDescendants() do
	local n = t:IsA("BasePart") and t:GetAttribute("Stoff")
	if n then
		traegt += 1
		stoffe[n] = true
		if not SD[n] or t:FindFirstChildOfClass("SpecialMesh") then falsch += 1 end
	end
end
local n9 = 0
for _ in stoffe do n9 += 1 end
local da, BL = pcall(holen, "shared/BildLobby")
local KB = holen("shared/Kartenbild")
local hoch, mittel, niedrig = 0, 0, -1
if da then hoch, mittel, niedrig = #KB.stoffe(BL.Lobby, 3), #KB.stoffe(BL.Lobby, 2), #KB.stoffe(BL.Lobby, 1) end
pruefe("Stoffe mit echten Bildern: höchstens 9 auf Hoch, 6 auf Mittel, 0 auf Niedrig; jedes Teil trägt einen, den es gibt", da and hoch == n9 and hoch <= 9 and mittel <= 6 and niedrig == 0 and falsch == 0 and traegt > 300, string.format("%d Teile, %d Stoffe; %d/%d/%d geladen, %d falsch", traegt, n9, hoch, mittel, niedrig, falsch))

-- ---------- In Häppchen ----------
Lob.abbauen()
Lob.sofort = false
Lob.bauen()
local vor, spitze, bilder = #workspace.Lobby:GetDescendants(), 0, 0
for _ = 1, 400 do
	M.lauf(1 / 60)
	local jetzt = #workspace.Lobby:GetDescendants()
	spitze = math.max(spitze, jetzt - vor)
	if jetzt ~= vor then bilder += 1 end
	vor = jetzt
end
pruefe("Der Aufbau kommt in kleinen Stücken an (höchstens 420 Dinge je Bild)", spitze <= 420 and bilder > 20, string.format("größtes Stück %d Dinge, %d Bilder lang, am Ende %d Dinge", spitze, bilder, vor))
Lob.abbauen()

print(string.format("Halle: %d gut, %d schlecht", gut, schlecht))
if schlecht > 0 then error("Hallen-Prüfungen fehlgeschlagen", 0) end
