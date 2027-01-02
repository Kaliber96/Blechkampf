-- ===== Karte „Sperrwerk“: saubere Flächen, echte Löcher, alles an seinem Platz (Meldung des Besitzers vom 30.12.) =====
print("== Sperrwerk: Flächen, Löcher, Plätze an der Wand ==")
local V3, CFrame = M.Vector3, M.CFrame
local ZK, ZBau, ZR, W, ZM = holen("shared/ZmKarte"), holen("server/ZmBau"), holen("server/ZmRaeume"), holen("shared/ZmWaren"), holen("shared/ZmMoebel")
local karte = M.inst("Model", "Karte")
for k, v in { Ebenen = true, Breite = ZK.B, Tiefe = ZK.T } do karte:SetAttribute(k, v) end
ZBau.bauen(karte)
karte.Parent = workspace
local plaetze = W.verteilen(ZK)
ZM.aufstellen(plaetze, karte)

-- ---------- 1) An jeder Wand: Türen, Einstiege und Plätze überdecken sich nicht ----------
do
	local function wandVon(r: any, pos: any, d: number): number
		return if math.abs(pos.X - r.x0) < d then 1 elseif math.abs(pos.X - r.x1) < d then 2 elseif math.abs(pos.Z - r.z0) < d then 3 elseif math.abs(pos.Z - r.z1) < d then 4 else 0
	end
	local function zaehlen(verschieben: number): { string }
		local l = {}
		for id, r in ZK.RAEUME do
			local an: { { any } } = { {}, {}, {}, {} }
			for _, liste in { ZK.TUEREN, ZK.DURCHGAENGE } do
				for _, t in liste do
					if t.a == id or t.b == id then
						local s = if t.quer then (if math.abs(t.pos.X - r.x0) < 0.1 then 1 else 2) else (if math.abs(t.pos.Z - r.z0) < 0.1 then 3 else 4)
						local m = if t.quer then t.pos.Z else t.pos.X
						table.insert(an[s], { m - t.breite / 2 - 0.6, m + t.breite / 2 + 0.6, "Tür " .. t.id })
					end
				end
			end
			for _, e in ZK.EINSTIEGE do
				if e.raum == id and e.art ~= "gully" then
					local s = if e.blick == -90 then 1 elseif e.blick == 90 then 2 elseif e.blick == 180 then 3 else 4
					local m = if s <= 2 then e.pos.Z else e.pos.X
					local b = ZR.nische(e, 17.9).b / 2 + 0.7
					table.insert(an[s], { m - b, m + b, e.art })
				end
			end
			for _, p in ZK.PLAETZE do
				if p.raum == id and p.wand then
					local s = if p.blick == -90 then 1 elseif p.blick == 90 then 2 elseif p.blick == 180 then 3 else 4
					local m = (if s <= 2 then p.pos.Z else p.pos.X) + (if p.art == "waffe" then verschieben else 0)
					local b = ZK.MASS[p.art].b / 2
					table.insert(an[s], { m - b, m + b, p.art })
				end
			end
			for s = 1, 4 do
				local von, bis = (if s <= 2 then r.z0 else r.x0) + 1, (if s <= 2 then r.z1 else r.x1) - 1
				table.sort(an[s], function(a: any, b: any): boolean return a[1] < b[1] end)
				for i, x in an[s] do
					if x[1] < von - 0.7 or x[2] > bis + 0.7 then table.insert(l, string.format("%s Seite %d: %s ragt über die Ecke", id, s, x[3])) end
					for j = i + 1, #an[s] do
						local y = an[s][j]
						if y[1] < x[2] - 0.05 then table.insert(l, string.format("%s Seite %d: %s (%.1f–%.1f) und %s (%.1f–%.1f)", id, s, x[3], x[1], x[2], y[3], y[1], y[2])) end
					end
				end
			end
		end
		return l
	end
	local l = zaehlen(0)
	pruefe("Türen, Löcher und alles zum Kaufen liegen an jeder Wand nebeneinander, nie übereinander", #l == 0, table.concat(l, "\n      "))
	pruefe("Gegenprobe: 9 Studs verschoben überdeckt sich einiges", #zaehlen(9) >= 3, #zaehlen(9))
end

-- ---------- alle Teile als Kästen ----------
local B: { any } = {}
local nebel = {} -- durchsichtige Teile zählen nicht
for _, t in karte:GetDescendants() do
	if t:IsA("BasePart") and t.Transparency < 0.6 then
		local c, h = t.CFrame, t.Size / 2
		local r, u, l = c.RightVector, c.UpVector, c.LookVector
		local function gerade(a: any): boolean return math.max(math.abs(a.X), math.abs(a.Y), math.abs(a.Z)) > 0.9999 end
		local form = if t.ClassName == "WedgePart" then "Wedge" elseif t.Shape then t.Shape.Name else "Block"
		if gerade(r) and gerade(u) and form ~= "Wedge" and form ~= "Ball" then
			local x = math.abs(r.X) * h.X + math.abs(u.X) * h.Y + math.abs(l.X) * h.Z
			local y = math.abs(r.Y) * h.X + math.abs(u.Y) * h.Y + math.abs(l.Y) * h.Z
			local z = math.abs(r.Z) * h.X + math.abs(u.Z) * h.Y + math.abs(l.Z) * h.Z
			local p = c.Position
			table.insert(B, { n = t.Name, m = t.Material.Name, f = t.Color:ToHex(), par = t.Parent.Name, fest = t.CanCollide, lo = { p.X - x, p.Y - y, p.Z - z }, hi = { p.X + x, p.Y + y, p.Z + z },
				achse = if form == "Cylinder" then (if math.abs(r.X) > 0.9 then 1 elseif math.abs(r.Y) > 0.9 then 2 else 3) else nil })
		end
	end
end
local FACH = 12
local function gitter(liste: { any }): { [string]: { any } }
	local g = {}
	for _, q in liste do
		for x = math.floor(q.lo[1] / FACH), math.floor(q.hi[1] / FACH) do
			for z = math.floor(q.lo[3] / FACH), math.floor(q.hi[3] / FACH) do
				local s = x .. "," .. z
				if not g[s] then g[s] = {} end
				table.insert(g[s], q)
			end
		end
	end
	return g
end
local ALLES = gitter(B)
-- eine Walze ist rund: Die Ecken ihres Kastens zählen nicht
local function inWalze(w: any, p: { number }): boolean
	if not w.achse then return true end
	local a, b = w.achse % 3 + 1, (w.achse + 1) % 3 + 1
	local r = (w.hi[a] - w.lo[a]) / 2
	return (p[a] - (w.lo[a] + w.hi[a]) / 2) ^ 2 + (p[b] - (w.lo[b] + w.hi[b]) / 2) ^ 2 < r * r
end
local function drin(p: { number }, ausser: any, ausser2: any): boolean
	for _, w in ALLES[math.floor(p[1] / FACH) .. "," .. math.floor(p[3] / FACH)] or {} do
		if w ~= ausser and w ~= ausser2 and inWalze(w, p) and p[1] >= w.lo[1] and p[1] <= w.hi[1] and p[2] >= w.lo[2] and p[2] <= w.hi[2] and p[3] >= w.lo[3] and p[3] <= w.hi[3] then return true end
	end
	return false
end
local function raumBei(p: { number }): string
	for id, r in ZK.RAEUME do
		if p[1] >= r.x0 and p[1] <= r.x1 and p[3] >= r.z0 and p[3] <= r.z1 and p[2] > r.y - 0.6 and p[2] < r.y + 17.4 then return id end
	end
	return "draußen/Treppe"
end
-- ---------- 2) Keine zwei sichtbaren Flächen auf (fast) derselben Ebene ----------
-- NAH: Bei weniger Abstand flimmern sie aus der Ferne. Verdeckte Stellen (ein drittes Teil liegt davor) zählen nicht
local NAH, KLEIN = 0.0049, 0.3
local GROSS, NAH_GROSS = 3, 0.0199 -- große Flächen sieht man von weit weg: Sie brauchen mehr Abstand
local GEMUSTERT: { [string]: boolean } = { Concrete = true, Brick = true, WoodPlanks = true, DiamondPlate = true, Slate = true, Leather = true, Carpet = true }
local function flimmern(ax: number, seite: number): ({ string }, number)
	local a, b = ax % 3 + 1, (ax + 1) % 3 + 1
	local gruppen, faelle = {}, 0
	local gesehen: { [any]: { [any]: boolean } } = {}
	for _, fach in ALLES do
		table.sort(fach, function(p: any, q: any): boolean return (if seite > 0 then p.hi[ax] else p.lo[ax]) < (if seite > 0 then q.hi[ax] else q.lo[ax]) end)
		for i, p in fach do
			if p.achse and p.achse ~= ax then continue end
			local e = if seite > 0 then p.hi[ax] else p.lo[ax]
			for j = i + 1, #fach do
				local q = fach[j]
				local e2 = if seite > 0 then q.hi[ax] else q.lo[ax]
				if e2 - e > NAH_GROSS then break end
				-- gleiche Farbe und gleicher glatter Stoff: da sieht man nichts flimmern
				if p.f == q.f and p.m == q.m and not (GEMUSTERT[p.m] and (p.hi[a] - p.lo[a]) * (p.hi[b] - p.lo[b]) > 6 and (q.hi[a] - q.lo[a]) * (q.hi[b] - q.lo[b]) > 6) then continue end
				if (q.achse and q.achse ~= ax) or (gesehen[p] and gesehen[p][q]) then continue end
				local a0, a1 = math.max(p.lo[a], q.lo[a]), math.min(p.hi[a], q.hi[a])
				local b0, b1 = math.max(p.lo[b], q.lo[b]), math.min(p.hi[b], q.hi[b])
				if a1 - a0 < KLEIN or b1 - b0 < KLEIN then continue end
				if e2 - e > NAH and (a1 - a0) * (b1 - b0) < GROSS then continue end
				if not gesehen[p] then gesehen[p] = {} end
				gesehen[p][q] = true
				local frei = false
				for _, k in { { 0.5, 0.5 }, { 0.1, 0.1 }, { 0.9, 0.9 }, { 0.1, 0.9 }, { 0.9, 0.1 } } do
					local o = { 0, 0, 0 }
					o[ax], o[a], o[b] = (if seite > 0 then math.max(e, e2) else math.min(e, e2)) + seite * 0.03, a0 + (a1 - a0) * k[1], b0 + (b1 - b0) * k[2]
					if not drin(o, p, q) then
						frei = true
						break
					end
				end
				if frei then
					faelle += 1
					local o = { 0, 0, 0 }
					o[ax], o[a], o[b] = e, (a0 + a1) / 2, (b0 + b1) / 2
					table.insert(gruppen, string.format("%s: %s/%s %s + %s/%s %s, %.1f × %.1f bei %.1f/%.1f/%.1f, Abstand %.3f", raumBei(o), p.n, p.m, p.par, q.n, q.m, q.par, a1 - a0, b1 - b0, o[1], o[2], o[3], math.abs(e - e2)))
				end
			end
		end
	end
	table.sort(gruppen)
	return gruppen, faelle
end
local function zeigen(l: { string }): string return #l .. (if #l > 0 then "\n      " .. table.concat(l, "\n      ", 1, math.min(tonumber(ZEIGEN) or 12, #l)) else "") end
for _, k in { { 2, 1, "Böden" }, { 2, -1, "Unterseiten" }, { 1, 1, "Wände nach Osten" }, { 1, -1, "Wände nach Westen" }, { 3, 1, "Wände nach Süden" }, { 3, -1, "Wände nach Norden" } } :: { any } do
	local l = flimmern(k[1], k[2])
	pruefe("Nichts flimmert: " .. k[3], #l == 0, zeigen(l))
end
do
	table.insert(B, { n = "Probe", m = "Concrete", f = "ffffff", par = "Probe", fest = true, lo = { 0, -1, -6 }, hi = { 4, 0.003, -2 } })
	ALLES = gitter(B)
	pruefe("Gegenprobe: eine zweite Fläche im Boden fällt auf", #(flimmern(2, 1)) >= 1)
	table.remove(B)
	ALLES = gitter(B)
end

-- ---------- 3) Hinter jeder Waffe an der Wand ist auch eine Wand, und nichts steckt darin ----------
do
	local function schlecht(schub: number): { string }
		local l = {}
		for nr, p in plaetze do
			if p.art ~= "waffe" then continue end
			local cf = CFrame.new(p.pos) * CFrame.Angles(0, math.rad(p.blick), 0)
			local fehlt = 0
			for u = -2.8, 2.8, 0.4 do
				for v = 1.9, 6.2, 0.4 do
					local q = (cf * CFrame.new(u + schub, v, 0.2)).Position
					if not drin({ q.X, q.Y, q.Z }, nil, nil) then fehlt += 1 end
				end
			end
			local a, b = cf * V3.new(-2.9, 1.9, -0.02), cf * V3.new(2.9, 6.3, -0.8)
			local lo, hi = { math.min(a.X, b.X), a.Y, math.min(a.Z, b.Z) }, { math.max(a.X, b.X), b.Y, math.max(a.Z, b.Z) }
			local steckt = {}
			for _, w in B do
				if w.par == "Platz" .. nr then continue end
				local mit = true
				for i = 1, 3 do if w.lo[i] > hi[i] - 0.01 or w.hi[i] < lo[i] + 0.01 then mit = false end end
				if mit then table.insert(steckt, w.n) end
			end
			if fehlt > 0 or #steckt > 0 then table.insert(l, string.format("%d %s in %s: %d Stellen ohne Wand, steckt: %s", nr, p.ware, p.raum, fehlt, table.concat(steckt, " "))) end
		end
		return l
	end
	local l = schlecht(0)
	pruefe("Jede Waffe hängt an einer Wand, nichts steckt in ihrer Tafel", #l == 0, table.concat(l, "\n      "))
	pruefe("Gegenprobe: 12 Studs weiter hinge manche in der Luft", #schlecht(12) > #l + 2, #schlecht(12))
end

-- ---------- 4) Jedes Loch ist wirklich ein Loch ----------
do
	local l, n = {}, 0
	for _, e in ZK.EINSTIEGE do
		local m = ZR.nische(e, if ZK.RAEUME[e.raum].ebene == 2 then 3.4 else 17.9)
		if not m then continue end
		n += 1
		local cf = CFrame.new(e.pos) * CFrame.Angles(0, math.rad(e.blick), 0)
		local mitte = (cf * CFrame.new(0, 0.9 + m.u * 0.6, 2.4 + 0.5)).Position
		local hinten = (cf * CFrame.new(0, 0.9 + m.u * 0.6, 2.4 + 0.85)).Position
		local offen, zu = true, false
		for _, w in B do
			if w.fest and mitte.X > w.lo[1] and mitte.X < w.hi[1] and mitte.Y > w.lo[2] and mitte.Y < w.hi[2] and mitte.Z > w.lo[3] and mitte.Z < w.hi[3] then offen = false end
			if w.fest and hinten.X > w.lo[1] and hinten.X < w.hi[1] and hinten.Y > w.lo[2] and hinten.Y < w.hi[2] and hinten.Z > w.lo[3] and hinten.Z < w.hi[3] then zu = true end
		end
		if not offen or not zu then table.insert(l, e.raum .. " " .. e.art .. (if offen then "" else " nicht ausgeschnitten") .. (if zu then "" else " hinten offen")) end
	end
	pruefe("Alle " .. n .. " Löcher der Zombies sind in die Wand geschnitten und hinten zu", n > 100 and #l == 0, table.concat(l, ", "))
end
fehlerZeigen("Flächen")
print(if ok then "✓ zmwand: " .. n .. " Prüfungen" else "✗ zmwand")
if not ok then error("zmwand rot") end
