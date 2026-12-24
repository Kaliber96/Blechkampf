-- Raum-Prüfungen (siehe raum.sh): eingerichtete Räume hinter echten Fenstern (server/Raum.luau).
-- Begriffe: „Stelle“ = ein Raum (Grundlage b: Außenseite der Wand am Boden, +Z nach draußen). Alles wird im Maß der Stelle gerechnet.
local Karten, D, Leistung, Leben = holen("server/Karten"), holen("shared/Daten"), holen("client/Leistung"), holen("client/Leben")
local Ra: any = nil
pcall(function() Ra = holen("server/Raum") end) -- Fehlt das Modul (alter Stand), sollen die Prüfungen rot werden, nicht abbrechen
local V, PT = M.Vector3.new, M.Enum.PartType
M.karte = function() return Karten.ordner end -- die Blöcke der Karte sind in der Nachbildung feste Wände
local gut, schlecht = 0, 0
local function pruefe(name: string, ok: boolean, info: string?)
	if ok then gut += 1 else schlecht += 1 end
	print((if ok then "  ✓ " else "  ✗ ") .. name .. (if info then "  (" .. info .. ")" else ""))
end
local function kurz(l: { string }, n: number?): string
	local r = {}
	for i = 1, math.min(#l, n or 8) do r[i] = l[i] end
	return table.concat(r, "\n        ") .. (if #l > #r then "\n        … und " .. #l - #r .. " weitere" else "")
end
local function stellen(): { any } return if Ra then Ra.stellen() else {} end
local function istRaum(t: any): boolean return t.Name == "Raum" or t.Name == "RaumHuelle" end
local function istFest(t: any): boolean return t.CanCollide ~= false or t.CanQuery ~= false end -- (nil heißt in der Nachbildung: nie gesetzt, also an)
local U, O = if Ra then Ra.BRUESTUNG else 1.9, if Ra then Ra.OBEN else 6

-- Ein Teil im Maß einer Stelle: Mitte p, Achsen r/u/b (b = Rückseite), halbe Maße h, halbe Ausdehnung x/y/z entlang der Achsen der Stelle
local function mass(inv: any, t: any): any
	local w, g = inv * t.CFrame, t.Size / 2
	local r, u, l = w.RightVector, w.UpVector, w.LookVector
	return { t = t, p = w.Position, r = r, u = u, b = -l, h = g,
		x = math.abs(r.X) * g.X + math.abs(u.X) * g.Y + math.abs(l.X) * g.Z,
		y = math.abs(r.Y) * g.X + math.abs(u.Y) * g.Y + math.abs(l.Y) * g.Z,
		z = math.abs(r.Z) * g.X + math.abs(u.Z) * g.Y + math.abs(l.Z) * g.Z }
end

-- Trifft der Strahl o + t·d dieses Teil? Gibt t zurück (Quader, Walze, Kugel und Keil genau)
local function trifft(q: any, o: any, d: any): number?
	local e = o - q.p
	local ox, oy, oz = e:Dot(q.r), e:Dot(q.u), e:Dot(q.b)
	local dx, dy, dz = d:Dot(q.r), d:Dot(q.u), d:Dot(q.b)
	local h, form = q.h, q.t.Shape
	if form == PT.Ball then
		local r = math.min(h.X, h.Y, h.Z)
		local a, b, k = dx * dx + dy * dy + dz * dz, ox * dx + oy * dy + oz * dz, ox * ox + oy * oy + oz * oz - r * r
		local w = b * b - a * k
		if w < 0 then return nil end
		local t = (-b - math.sqrt(w)) / a
		return if t > 0.01 then t else nil
	end
	local t0, t1 = 0.01, 1e9
	local function platte(p: number, v: number, w: number): boolean
		if math.abs(v) < 1e-9 then return math.abs(p) <= w end
		local a, b = (-w - p) / v, (w - p) / v
		t0, t1 = math.max(t0, math.min(a, b)), math.min(t1, math.max(a, b))
		return t0 <= t1
	end
	if not platte(ox, dx, h.X) then return nil end
	if form == PT.Cylinder then
		local r = math.min(h.Y, h.Z)
		local a, b, k = dy * dy + dz * dz, oy * dy + oz * dz, oy * oy + oz * oz - r * r
		if a < 1e-12 then return if k <= 0 then t0 else nil end
		local w = b * b - a * k
		if w < 0 then return nil end
		t0, t1 = math.max(t0, (-b - math.sqrt(w)) / a), math.min(t1, (-b + math.sqrt(w)) / a)
		return if t0 <= t1 then t0 else nil
	end
	if not platte(oy, dy, h.Y) or not platte(oz, dz, h.Z) then return nil end
	if form == PT.Wedge then
		local a, k = h.Z * oy - h.Y * oz, h.Z * dy - h.Y * dz -- unter der Schräge: h.Z·y ≤ h.Y·z
		if math.abs(k) < 1e-9 then return if a <= 0 then t0 else nil end
		if k < 0 then t0 = math.max(t0, -a / k) else t1 = math.min(t1, -a / k) end
		if t0 > t1 then return nil end
	end
	return t0
end

-- Liegt der Punkt in diesem Teil?
local function steckt(q: any, o: any): boolean
	local e = o - q.p
	local x, y, z, h = e:Dot(q.r), e:Dot(q.u), e:Dot(q.b), q.h
	if q.t.Shape == PT.Ball then return e.Magnitude < math.min(h.X, h.Y, h.Z) end
	if math.abs(x) > h.X then return false end
	if q.t.Shape == PT.Cylinder then
		local r = math.min(h.Y, h.Z)
		return y * y + z * z < r * r
	end
	return math.abs(y) < h.Y and math.abs(z) < h.Z and (q.t.Shape ~= PT.Wedge or h.Z * y <= h.Y * z)
end

-- Ebene Flächen, die auf weniger als 0,03 Studs an derselben Stelle liegen, verschieden aussehen und zu sehen sind (dort flackert es).
-- Quader mit allen sechs Seiten (auch schräg an der Wand hängende), Walzen mit ihren beiden Stirnflächen. nah: Teile im Maß der Stelle s
local function doppelt(nah: { any }, s: any): { string }
	local gruppen, teile, l = { {}, {}, {}, {}, {}, {} }, {}, {}
	for _, q in nah do
		local t = q.t
		if (t.Transparency or 0) < 0.97 and q.p.Z - q.z < 0.8 and math.abs(q.p.X) - q.x < s.breit / 2 + 0.5 and q.p.Y - q.y < 9 then
			table.insert(teile, q)
			local rund = t.Shape == PT.Cylinder
			local achsen = if t.Shape == PT.Ball or t.Shape == PT.Wedge then {} elseif rund then { { q.r, q.h.X, q.u, q.h.Y, q.b, q.h.Z } } else { { q.r, q.h.X, q.u, q.h.Y, q.b, q.h.Z }, { q.u, q.h.Y, q.r, q.h.X, q.b, q.h.Z }, { q.b, q.h.Z, q.r, q.h.X, q.u, q.h.Y } }
			for _, a in achsen do
				for k = 1, 3 do
					if math.abs(if k == 1 then a[1].X elseif k == 2 then a[1].Y else a[1].Z) > 0.9999 then
						local mitte = if k == 1 then q.p.X elseif k == 2 then q.p.Y else q.p.Z
						for i, v in { -1, 1 } do table.insert(gruppen[k * 2 - 2 + i], { q = q, wo = mitte + v * a[2], v = v, u = a[3], hu = a[4], w = a[5], hw = a[6], rund = rund }) end
					end
				end
			end
		end
	end
	for g, liste in gruppen do
		if g == 5 then continue end -- Rückseiten: Ins Zimmer schaut man nur von vorn
		table.sort(liste, function(a, b) return a.wo < b.wo end)
		local k = (g + 1) // 2
		for i, a in liste do
			for j = i + 1, #liste do
				local b = liste[j]
				if b.wo - a.wo >= 0.03 then break end
				local p, q = a.q, b.q
				if p ~= q and (istRaum(p.t) or istRaum(q.t)) and (p.t.Color:ToHex() ~= q.t.Color:ToHex() or p.t.Material ~= q.t.Material)
					and math.abs(p.p.X - q.p.X) < p.x + q.x + 0.03 and math.abs(p.p.Y - q.p.Y) < p.y + q.y + 0.03 and math.abs(p.p.Z - q.p.Z) < p.z + q.z + 0.03 then
					-- die kleinere Fläche abtasten: Welche Punkte liegen auch auf der größeren, und steht nichts davor?
					local c, d = a, b
					if a.hu * a.hw > b.hu * b.hw then c, d = b, a end
					local n = 0
					local vor = V(if k == 1 then a.v else 0, if k == 2 then a.v else 0, if k == 3 then a.v else 0)
					local start = c.q.p + vor * ((if k == 1 then a.v * (c.wo - c.q.p.X) elseif k == 2 then a.v * (c.wo - c.q.p.Y) else a.v * (c.wo - c.q.p.Z)))
					local bei = nil
					for iu = 0, 7 do
						for iw = 0, 7 do
							local eu, ew = (iu + 0.5) / 4 - 1, (iw + 0.5) / 4 - 1
							if not c.rund or eu * eu + ew * ew < 1 then
								local pkt = start + c.u * (eu * c.hu) + c.w * (ew * c.hw)
								local e = pkt - d.q.p
								local du, dw = e:Dot(d.u) / d.hu, e:Dot(d.w) / d.hw
								if (if d.rund then du * du + dw * dw < 1 else math.abs(du) < 1 and math.abs(dw) < 1) then
									local da = pkt + vor * 0.06
									-- unsichtbar: im Boden, im Mauerwerk rund um das Zimmer
									local zu = da.Y < 0.02 or da.Z < -0.02 and (da.Z < -s.tief or math.abs(da.X) > s.breit / 2 or da.Y < s.boden or da.Y > s.decke)
									if not zu then
										for _, w in teile do
											if w ~= p and w ~= q and (w.t.Transparency or 0) < 0.1 and steckt(w, da) then zu = true break end
										end
									end
									if not zu then n += 1 bei = bei or da end
								end
							end
						end
					end
					local flaeche = n / 64 * c.hu * c.hw * 4
					if bei and flaeche > 0.1 then
						table.insert(l, string.format("%s/%s %s bei %.2f/%.2f/%.2f, %.2f Quadratstuds, Abstand %.3f (Größen %.2f/%.2f/%.2f und %.2f/%.2f/%.2f)", p.t.Name, q.t.Name, ({ "seitlich", "oben/unten", "vorn/hinten" })[k], bei.X, bei.Y - s.boden, bei.Z + s.tief, flaeche, b.wo - a.wo,
							p.t.Size.X, p.t.Size.Y, p.t.Size.Z, q.t.Size.X, q.t.Size.Y, q.t.Size.Z))
					end
				end
			end
		end
	end
	return l
end

local ANZAHL = #D.KARTEN
local zuWenig, zahlen, anders, leer, klein, verdeckt, draussen, fremd, flackert, teuer, dunkel, kugel, ungleich, form, nackt = {}, {}, {}, {}, {}, {}, {}, {}, {}, {}, {}, {}, {}, {}, {}
local fensterAlle, freiAlle, treffAlle, drinAlle, raeumeAlle = 0, 0, 0, 0, 0
local schlechteste, wo, aufbauten = 1, "", 0
local offen, ohneTuer = {}, {} -- fehlende Wände, Zimmer ohne Tür
local arten: { [string]: { [string]: boolean } } = {}
local artenAlle: { [string]: number } = {}

-- Alle festen Körper als Text (Form, Ort, Maße, Drehung) – mit und ohne Räume muss dasselbe herauskommen
local function koerper(): { string }
	local l = {}
	for _, t in Karten.ordner:GetDescendants() do
		if t:IsA("BasePart") and istFest(t) and t.Name ~= "Huelle" then -- (die Hüllen der Zierde, Huelle.luau, richten sich nach dem, was herumsteht)
			local p, g, r, u = t.Position, t.Size, t.CFrame.RightVector, t.CFrame.UpVector
			table.insert(l, string.format("%s %s %s %.3f %.3f %.3f %.3f %.3f %.3f %.3f %.3f %.3f %.3f", t.Name, tostring(t.CanCollide), tostring(t.CanQuery), p.X, p.Y, p.Z, g.X, g.Y, g.Z, r.X, r.Z, u.X, u.Y))
		end
	end
	table.sort(l)
	return l
end
local function zaehle(): (number, number)
	local n, l = 0, 0
	for _, t in Karten.ordner:GetDescendants() do
		if t:IsA("BasePart") then
			if t.Name ~= "Huelle" then n += 1 end
		elseif t:IsA("Light") or t.ClassName == "PointLight" then l += 1 end
	end
	return n, l
end
local function abdruck(): string
	local s = 7
	for _, t in Karten.ordner:GetDescendants() do
		if t:IsA("BasePart") then
			local p, g, c = t.Position, t.Size, t.Color
			local z = string.format("%.2f %.2f %.2f %.2f %.2f %.2f %s", p.X, p.Y, p.Z, g.X, g.Y, g.Z, c:ToHex())
			for i = 1, #z do s = (s * 31 + string.byte(z, i)) % 1000000007 end
		end
	end
	return tostring(s)
end

for nr = 1, ANZAHL do
	-- Vergleich: dieselbe Karte ohne Räume
	if Ra then Ra.aus = true end
	Karten.bauen(nr)
	local ohne, ohneTeile, ohneLicht = koerper(), zaehle()
	if Ra then Ra.aus = false end
	local m = Karten.bauen(nr)
	local mit, mitTeile, mitLicht = koerper(), zaehle()
	local st = stellen()
	local fenster = 0
	for _, s in st do fenster += #s.fenster end
	fensterAlle += fenster
	raeumeAlle += #st
	-- 1. genug Räume und Fenster
	local gross = m.w > 300
	if #st < (if gross then 8 else 5) or #st > (if gross then 12 else 7) or fenster < 8 or (not gross and fenster > 14) then table.insert(zuWenig, m.n .. ": " .. #st .. " Räume, " .. fenster .. " Fenster") end
	table.insert(zahlen, string.format("%-15s %2d Räume, %2d Fenster, Teile %d → %d (+%d), Lichter %d → %d (+%d)", m.n, #st, fenster, ohneTeile, mitTeile, mitTeile - ohneTeile, ohneLicht, mitLicht, mitLicht - ohneLicht))
	-- 2. feste Körper: gleich viele, gleich groß, am selben Ort
	if #ohne ~= #mit then table.insert(anders, m.n .. " " .. #ohne .. " → " .. #mit) else
		for i, z in ohne do
			if z ~= mit[i] then
				table.insert(anders, m.n .. ": " .. z .. " → " .. mit[i])
				break
			end
		end
	end
	-- 3. Haushalt: höchstens 70 Teile je Raum, höchstens 450/750 je Karte, ein Licht je Raum (Reichweite bis 14, ohne Schatten).
	--    Sonst wächst die Karte nicht: Neben den Räumen würfelt der übrige Schmuck neu, das macht je Karte bis zu 50 Teile mehr oder weniger
	local raumTeile, raumLicht = 0, 0
	for _, t in Karten.ordner:GetDescendants() do
		if t:IsA("BasePart") and istRaum(t) then
			raumTeile += 1
			if istFest(t) or t.CanTouch ~= false or not t.Anchored then table.insert(form, m.n .. ": " .. t.Name .. " stößt an oder fängt Schüsse") end
			if t.Name == "Raum" and t.CastShadow ~= false then table.insert(form, m.n .. ": Möbel mit Schatten") end
			for _, l in t:GetChildren() do
				if l.ClassName == "PointLight" then
					raumLicht += 1
					if l.Range > 14 or l.Shadows ~= false then table.insert(dunkel, m.n .. ": Licht zu weit oder mit Schatten") end
				end
			end
		end
	end
	if raumTeile == 0 or raumTeile > (if gross then 750 else 450) or mitTeile - ohneTeile > raumTeile + 60 then table.insert(teuer, m.n .. ": " .. raumTeile .. " Raumteile, Karte +" .. mitTeile - ohneTeile) end
	for i, n in if Ra then Ra.zahl else {} do
		if n > 70 then table.insert(teuer, m.n .. ": Raum " .. i .. " hat " .. n .. " Teile") end
	end
	if raumLicht ~= #st or #st == 0 or mitLicht - ohneLicht > (if gross then 12 else 8) then table.insert(dunkel, m.n .. ": " .. raumLicht .. " Lampen in " .. #st .. " Räumen, Lichter +" .. mitLicht - ohneLicht) end

	local alles = {}
	for _, t in Karten.ordner:GetDescendants() do if t:IsA("BasePart") then table.insert(alles, t) end end
	arten[m.th] = arten[m.th] or {}
	local maxW, maxH = m.w / 2, m.h / 2
	for i, s in st do
		arten[m.th][s.art] = true
		artenAlle[s.art] = (artenAlle[s.art] or 0) + 1
		local inv = s.b:Inverse()
		local name = m.n .. " Raum " .. i .. " (" .. s.art .. ")"
		-- nur, was in der Nähe liegt
		local nah, eigene = {}, {}
		for _, t in alles do
			local q = mass(inv, t)
			if math.abs(q.p.X) - q.x < s.breit / 2 + 2 and q.p.Y - q.y < 15 and q.p.Z + q.z > -s.tief - 1 and q.p.Z - q.z < 24 then
				table.insert(nah, q)
				-- Es gehört zu dem Raum, in dem seine Mitte liegt (in dicken Häusern stehen zwei Rücken an Rücken)
				if istRaum(t) and math.abs(q.p.X) < s.breit / 2 + 0.3 and q.p.Y < 10 and q.p.Z < 0.7 and q.p.Z > -s.tief - 0.05 then table.insert(eigene, q) end
			end
		end
		-- 4. Größe: Raum 5 bis 10 tief, Fenster 3,5 bis 6 breit, Brüstung 1,6 bis 2,2, Oberkante 5,4 bis 6,2
		if s.tief < 5 or s.tief > 10 or s.decke - s.boden < 6 or s.decke - s.boden > 8 then table.insert(klein, name .. string.format(" tief %.1f, hoch %.1f", s.tief, s.decke - s.boden)) end
		if U < 1.6 or U > 2.2 or O < 5.4 or O > 6.2 then table.insert(klein, "Fensterhöhe") end
		-- 5. alles liegt im erlaubten Raum: Möbel im Zimmer (Blumenkasten und Fensterbank höchstens 0,5 vor der Wand), nichts sticht durch die Wände
		for _, q in eigene do
			local t = q.t
			if t.Name == "Raum" then
				local davor = q.p.Z > 0 and q.p.Z + q.z <= 0.5 and q.p.Y + q.y < U + 0.7 and q.p.Y - q.y > 1.2
				if not davor and (math.abs(q.p.X) + q.x > s.breit / 2 + 0.02 or q.p.Y - q.y < s.boden - 0.02 or q.p.Y + q.y > s.decke + 0.02 or q.p.Z - q.z < -s.tief - 0.02 or q.p.Z + q.z > -0.3) then
					table.insert(draussen, string.format("%s: %s Größe %.1f/%.1f/%.1f bei %.2f/%.2f/%.2f reicht %.2f/%.2f/%.2f", name, tostring(t.Material), t.Size.X, t.Size.Y, t.Size.Z, q.p.X, q.p.Y, q.p.Z, q.x, q.y, q.z))
				end
			elseif q.p.Z + q.z > 0.5 and q.z < 5 then
				table.insert(draussen, name .. ": Hülle ragt " .. q.p.Z + q.z .. " vor die Wand")
			end
		end
		-- 6. nichts Fremdes steckt im Zimmer oder klebt vor der Scheibe
		for _, q in nah do
			local t = q.t
			if not istRaum(t) and (t.Transparency or 0) < 0.95 then
				local imZimmer = false
				for _, x in { -0.4, 0, 0.4 } do
					for _, y in { 0.15, 0.5, 0.85 } do
						-- quer durch den Raum tasten: von der Scheibe bis zur Rückwand
						local w = trifft(q, V(x * s.breit, s.boden + y * (s.decke - s.boden), -0.35), V(0, 0, -1))
						if w and w < s.tief - 0.4 then imZimmer = true end
					end
				end
				if imZimmer then table.insert(fremd, name .. ": " .. t.Name .. " im Zimmer") end
			end
		end
		-- 7. Sicht: von Augenhöhe 4 in 5, 10 und 20 Studs Abstand ein Raster durch jede Öffnung
		local bauten = {} -- alle festen Körper vor der Wand, auch die hinter dem Auge (Markise am Haus gegenüber), aber nicht der Boden
		for _, q in nah do if istFest(q.t) and q.t.Name ~= "Sperre" and q.p.Z + q.z > 0.6 and q.p.Y + q.y > 0.7 then table.insert(bauten, q) end end
		for _, f in s.fenster do
			if f.b < 3.5 or f.b > 6 then table.insert(klein, name .. string.format(" Fenster %.2f breit", f.b)) end
			for _, weit in { 5, 10, 20 } do
				local auge = V(f.x, 4, weit)
				local welt = (s.b * M.CFrame.new(f.x, 4, weit)).Position
				local steht = math.abs(welt.X) < maxW and math.abs(welt.Z) < maxH
				-- nur Teile zwischen Auge und Rückwand; feste Körper getrennt (Deckung steht im Feld, dafür kann das Fenster nichts)
				local sicht, fest = {}, {}
				for _, q in nah do
					local t = q.t
					if q.p.Z - q.z < weit and math.abs(q.p.X - f.x) - q.x < f.b / 2 + 3 + (if q.p.Z < 0 then 2 else 0) then
						if istFest(t) and t.Name ~= "Sperre" then
							if q.p.Z + q.z > 0.6 then
								table.insert(fest, q)
								if math.abs(q.p.X - f.x) < q.x + 1 and math.abs(q.p.Y - 4) < q.y and math.abs(q.p.Z - weit) < q.z + 1 then steht = false end -- dort kann niemand stehen
							end
						end
						if (t.Transparency or 0) < 0.5 then table.insert(sicht, q) end
					end
				end
				if weit == 5 and not steht then table.insert(verdeckt, name .. ": 5 Studs vor dem Fenster kann niemand stehen") end
				if steht then
					local frei, treff, drin, stoerer = 0, 0, 0, ""
					for ix = 0, 8 do
						for iy = 0, 6 do
							local ziel = V(f.x + ((ix + 0.5) / 9 - 0.5) * f.b, U + (iy + 0.5) / 7 * (O - U), 0)
							local r = ziel - auge
							local deckung = false
							for _, q in fest do
								local t = trifft(q, auge, r)
								if t and t < 0.97 then deckung = true break end
							end
							if not deckung then
								frei += 1
								local nahT, wer = 1e9, nil
								for _, q in sicht do
									local t = trifft(q, auge, r)
									if t and t < nahT then nahT, wer = t, q end
								end
								if wer and istRaum(wer.t) then
									treff += 1
									if (auge + r * nahT).Z < -0.4 then drin += 1 end
								elseif wer then
									-- Zierde, die an einer festen Deckung oder an einem anderen Haus sitzt (Solarflügel, Schneehaube, Markise), zählt zu dem Bau
									local gehoert = false
									for _, q in bauten do
										if math.abs(q.p.X - wer.p.X) < q.x + wer.x + 0.6 and math.abs(q.p.Y - wer.p.Y) < q.y + wer.y + 0.6 and math.abs(q.p.Z - wer.p.Z) < q.z + wer.z + 0.6 then gehoert = true break end
									end
									if gehoert then
										frei -= 1
										aufbauten += 1
									else
										stoerer = wer.t.Name
									end
								end
							end
						end
					end
					if weit == 5 and frei < 55 then table.insert(verdeckt, name .. ": feste Deckung direkt vor dem Fenster") end
					if frei >= 12 then
						freiAlle += frei
						treffAlle += treff
						drinAlle += drin
						if treff / frei < schlechteste then schlechteste, wo = treff / frei, name .. " aus " .. weit end
						if treff / frei < 0.7 then table.insert(verdeckt, string.format("%s aus %d Studs: nur %d von %d Strahlen (%s)", name, weit, treff, frei, stoerer)) end
						if weit == 5 and drin / frei < 0.55 then table.insert(verdeckt, string.format("%s: Rahmen und Vorhang nehmen zu viel weg (%d von %d ins Zimmer)", name, drin, frei)) end
					end
				end
			end
			-- 8. Kugeln schlagen an der Scheibe ein: Der Strahl gegen die Karte trifft den alten, jetzt unsichtbaren Körper
			local von = (s.b * M.CFrame.new(f.x, 4, 5)).Position
			local hit = M.workspace:Raycast(von, s.b.LookVector * 12, Karten.strahlKarte())
			if not hit or math.abs(hit.Distance - 5) > 0.05 or hit.Instance.Transparency ~= 1 or hit.Instance.CastShadow ~= false then table.insert(kugel, name .. ": " .. (if hit then string.format("%.2f", hit.Distance) else "kein Treffer")) end
		end
		-- 9. Flackern: keine zwei Flächen gleicher Richtung genau aufeinander (unter 0,03 Studs), wenn man sie sieht und sie verschieden aussehen
		for _, z in doppelt(nah, s) do table.insert(flackert, name .. ": " .. z) end
		-- 10. eingerichtet: mindestens 15 Möbelteile und 6 verschiedene Farben
		local farben, n, viele = {}, 0, 0
		for _, q in eigene do
			if q.t.Name == "Raum" then
				n += 1
				local h = q.t.Color:ToHex()
				if not farben[h] then farben[h] = true viele += 1 end
			end
		end
		if n < 15 or viele < 6 then table.insert(leer, name .. ": " .. n .. " Teile, " .. viele .. " Farben") end
		-- 11. ausgebaut: Aus der Mitte des Zimmers trifft man links, rechts, hinten, oben und unten seine Wände; an einer Innenwand sitzt eine Tür
		local halb = (s.decke - s.boden) / 2
		for wohin, a in { links = { V(-1, 0, 0), s.breit / 2 }, rechts = { V(1, 0, 0), s.breit / 2 }, hinten = { V(0, 0, -1), s.tief / 2 }, oben = { V(0, 1, 0), halb }, unten = { V(0, -1, 0), halb } } do
			local da = false
			for _, q in nah do
				if q.t.Name == "RaumHuelle" and (q.t.Transparency or 0) < 0.1 then
					local w = trifft(q, V(0, s.boden + halb, -s.tief / 2), a[1])
					if w and math.abs(w - a[2]) < 0.1 then da = true break end
				end
			end
			if not da then table.insert(offen, name .. ": " .. wohin .. " offen") end
		end
		local tuer = false
		for _, q in eigene do
			local g = { q.t.Size.X, q.t.Size.Y, q.t.Size.Z }
			table.sort(g)
			if q.t.Name == "Raum" and g[1] < 0.2 and g[2] > 2 and g[2] < 2.5 and g[3] > 5.5 and g[3] < 6.1 and q.u.Y > 0.99 and (math.abs(math.abs(q.p.X) - s.breit / 2) < 0.3 or math.abs(q.p.Z + s.tief) < 0.3) then tuer = true break end
		end
		if not tuer then table.insert(ohneTuer, name) end
	end
	-- 12. dieselbe Karte sieht beim nächsten Mal gleich aus (alle Teile, nicht nur die Räume)
	local a = abdruck()
	Karten.bauen(nr)
	if a ~= abdruck() or #st == 0 then table.insert(ungleich, m.n) end
	if #st == 0 then table.insert(kugel, m.n .. ": kein Fenster") table.insert(verdeckt, m.n .. ": kein Fenster") table.insert(leer, m.n .. ": kein Raum") end
end
for _, z in zahlen do print("      " .. z) end
pruefe("Räume: jede normale Karte hat 5 bis 7 (8 bis 14 Fenster), jede große 8 bis 12", #zuWenig == 0 and raeumeAlle > 0, if #zuWenig == 0 then raeumeAlle .. " Räume, " .. fensterAlle .. " Fenster" else kurz(zuWenig))
pruefe("Räume: Mauern, Häuser und Deckungen bleiben als feste Körper genau gleich (Zahl, Maße, Lage)", #anders == 0 and raeumeAlle > 0, kurz(anders))
pruefe("Räume: Kugeln schlagen genau an der Scheibe ein, der Körper dahinter ist unsichtbar und wirft keinen Schatten", #kugel == 0, kurz(kugel))
pruefe("Räume: Maße stimmen (5 bis 10 tief, Fenster 3,5 bis 6 breit auf Augenhöhe)", #klein == 0 and raeumeAlle > 0, kurz(klein))
pruefe("Räume: Aus 5, 10 und 20 Studs sieht man durch jedes Fenster zu mindestens 70 % den Raum und keine Zierde davor", #verdeckt == 0 and freiAlle > 0,
	if #verdeckt == 0 then string.format("%.0f %% von %d Strahlen treffen Raumteile, %.0f %% gehen ganz hinein, schlechtestes Fenster %.0f %%%s; %d weitere enden an Aufbauten auf Deckungen", treffAlle / freiAlle * 100, freiAlle, drinAlle / freiAlle * 100, schlechteste * 100, if wo == "" then "" else " (" .. wo .. ")", aufbauten) else kurz(verdeckt))
pruefe("Räume: Möbel bleiben im Zimmer, nichts sticht durch die Wände, vor der Wand höchstens 0,5 Studs", #draussen == 0 and raeumeAlle > 0, kurz(draussen))
pruefe("Räume: nichts Fremdes steckt im Zimmer", #fremd == 0 and raeumeAlle > 0, kurz(fremd))
pruefe("Räume: keine zwei sichtbaren großen Flächen liegen genau aufeinander (kein Flackern)", #flackert == 0 and raeumeAlle > 0, if #flackert == 0 then nil else #flackert .. " Stellen\n        " .. kurz(flackert, 14))
pruefe("Räume: höchstens 70 Teile je Raum, höchstens 450 je normaler und 750 je großer Karte; sonst wächst die Karte nicht", #teuer == 0, kurz(teuer))
pruefe("Räume: genau eine Lampe je Raum (Reichweite bis 14, ohne Schatten), höchstens 8 neue Lichter je normaler und 12 je großer Karte", #dunkel == 0, kurz(dunkel))
pruefe("Räume: Teile stoßen nicht an, fangen keine Schüsse, Möbel werfen keinen Schatten", #form == 0 and raeumeAlle > 0, kurz(form))
pruefe("Räume: jedes Zimmer ist eingerichtet (mindestens 15 Möbelteile in 6 Farben)", #leer == 0, kurz(leer))
pruefe("Räume: jedes Zimmer hat Boden, Decke und drei Wände, mindestens neun von zehn haben eine Tür", #offen == 0 and raeumeAlle > 0 and #ohneTuer <= raeumeAlle * 0.1, if #offen == 0 then raeumeAlle - #ohneTuer .. " von " .. raeumeAlle .. " mit Tür" else kurz(offen))
pruefe("Räume: dieselbe Karte sieht beim nächsten Mal in allen Teilen gleich aus", #ungleich == 0, if #ungleich == 0 then ANZAHL .. " Karten zweimal gebaut" else table.concat(ungleich, ", "))
do
	local wenig, n = {}, 0
	for w, l in arten do
		local k = 0
		for _ in l do k += 1 end
		if k < 2 then table.insert(wenig, w .. " " .. k) end
	end
	for _ in artenAlle do n += 1 end
	pruefe("Räume: mindestens zwei verschiedene Einrichtungen je Welt, keine Einrichtung bleibt ungenutzt", #wenig == 0 and n > 0 and (function()
		for a in if Ra then Ra.ART else {} do
			if not artenAlle[a] then table.insert(wenig, a .. " kommt nirgends vor") end
		end
		return #wenig == 0
	end)(), n .. " Einrichtungen" .. (if #wenig > 0 then ": " .. table.concat(wenig, ", ") else ""))
end
do
	-- Raketenfeld: dort gibt es keine Räume, es bleibt, wie es war
	local ok = pcall(function() Karten.bauen(1, D.RAKETENKARTE) end)
	local n = 0
	for _, t in Karten.ordner:GetDescendants() do if t:IsA("BasePart") and istRaum(t) then n += 1 end end
	pruefe("Räume: das Raketenfeld bleibt unverändert (keine Räume)", ok and n == 0 and #stellen() == 0, n .. " Raumteile")
end
do
	-- „Niedrig“: Leistung.luau löscht kleine Zierde. Die Zimmer behalten ihre Hülle ganz und den größten Teil der Möbel.
	Leistung.start()
	Leistung.setze(1)
	local schwach = {}
	local vorSumme, nachSumme = 0, 0
	for _, nr in { 1, 3, 9, 14 } do
		local m = Karten.bauen(nr)
		local st = stellen()
		local function je(): ({ number }, number)
			local l, h = {}, 0
			for i in st do l[i] = 0 end
			for _, t in Karten.ordner:GetDescendants() do
				if t.Name == "RaumHuelle" and t:IsA("BasePart") then h += 1 elseif t.Name == "Raum" and t:IsA("BasePart") then
					for i, s in st do
						local p = s.b:Inverse() * t.Position
						if math.abs(p.X) < s.breit / 2 and p.Z < 0.5 and p.Z > -s.tief then l[i] += 1 end
					end
				end
			end
			return l, h
		end
		local vor, hv = je()
		Leistung.setze(3)
		for _ = 1, 60 do M.game:GetService("RunService").Heartbeat:Fire(0.03) end -- löscht höchstens 150 Teile je Bild
		local nach, hn = je()
		Leistung.setze(1)
		if hv ~= hn or #st == 0 then table.insert(schwach, m.n .. ": Hülle " .. hv .. " → " .. hn) end
		for i, n in vor do
			vorSumme += n
			nachSumme += nach[i]
			if nach[i] < n * 0.6 then table.insert(schwach, m.n .. " Raum " .. i .. " (" .. st[i].art .. "): " .. n .. " → " .. nach[i]) end
		end
	end
	pruefe("Räume auf „Niedrig“: Wände und Rahmen bleiben ganz, jedes Zimmer behält mindestens 60 % seiner Möbelteile", #schwach == 0 and nachSumme > 0 and nachSumme < vorSumme, if #schwach == 0 then vorSumme .. " → " .. nachSumme .. " Möbelteile" else kurz(schwach))
end
do
	-- Flackernde Birne im verbarrikadierten Zimmer (client/Leben.luau): meistens hell, ab und zu kurz dunkel, auf „Niedrig“ ruhig
	Karten.bauen(14)
	Leben.suchen()
	local n, tief, zeit, wechsel, ruhig = 0, 1, 0, 0, true
	for l, b in Leben.birnen or {} do
		n += 1
		local letzte = l.Brightness
		for i = 1, 1200 do
			Leben.flackern(i / 60)
			tief = math.min(tief, l.Brightness / b.hell)
			if l.Brightness < b.hell then zeit += 1 end
			if l.Brightness ~= letzte then wechsel += 1 letzte = l.Brightness end
		end
		Leistung.stufe = 1
		for i = 1, 300 do
			Leben.flackern(100 + i / 60)
			if math.abs(l.Brightness - b.hell) > 1e-6 then ruhig = false end
		end
		Leistung.stufe = 3
	end
	pruefe("Räume: Im verbarrikadierten Zimmer flackert die Birne, auf „Niedrig“ leuchtet sie ruhig", n >= 1 and tief < 0.5 and zeit / n < 600 and wechsel / n >= 6 and wechsel / n <= 120 and ruhig,
		if n == 0 then "keine Birne" else string.format("%d Birnen, in 20 Sekunden %.0f Wechsel, %.1f Sekunden gedimmt", n, wechsel / n, zeit / n / 60))
end
do
	-- Nichts schwebt: Jedes Möbelteil hängt über seine Nachbarn (Lücke höchstens 0,25) an Boden, Decke oder Wand. Auf „Niedrig“ fehlen dabei Teile
	-- unter 0,9 (Leistung.luau) – Roblox speichert Maße als float32, darum fällt dort auch genau 0,9 weg.
	local function weite(q: any, n: any): number
		if q.t.Shape == PT.Ball then return math.min(q.h.X, q.h.Y, q.h.Z) end
		local a = math.abs(q.r:Dot(n))
		if q.t.Shape == PT.Cylinder then return a * q.h.X + math.sqrt(math.max(0, 1 - a * a)) * q.h.Y end
		return a * q.h.X + math.abs(q.u:Dot(n)) * q.h.Y + math.abs(q.b:Dot(n)) * q.h.Z
	end
	local function nahe(a: any, b: any): boolean -- berühren sich die beiden (Trennachsen: Achsen beider Teile, ihre Kreuzprodukte, Verbindung der Mitten)?
		local d = b.p - a.p
		local l = { a.r, a.u, a.b, b.r, b.u, b.b, d }
		for i = 1, 3 do for j = 4, 6 do table.insert(l, l[i]:Cross(l[j])) end end
		for _, n in l do
			if n.Magnitude > 0.05 and math.abs(d:Dot(n.Unit)) - weite(a, n.Unit) - weite(b, n.Unit) > 0.25 then return false end
		end
		return true
	end
	local lose: { [boolean]: { string } } = { [false] = {}, [true] = {} }
	local raeume = 0
	for nr = 1, ANZAHL do
		local m = Karten.bauen(nr)
		local alles = {}
		for _, t in Karten.ordner:GetDescendants() do if t:IsA("BasePart") and istRaum(t) then table.insert(alles, t) end end
		for i, s in stellen() do
			raeume += 1
			local inv = s.b:Inverse()
			local moebel, huelle = {}, {}
			for _, t in alles do
				local q = mass(inv, t)
				if math.abs(q.p.X) < s.breit / 2 + 0.3 and q.p.Y < s.decke + 0.3 and q.p.Z < 0.9 and q.p.Z > -s.tief - 0.2 then table.insert(if t.Name == "Raum" then moebel else huelle, q) end
			end
			for _, niedrig in { false, true } do
				local rest, fest = {}, {}
				for _, q in moebel do
					local g = q.t.Size
					if niedrig and q.t.Material ~= M.Enum.Material.Neon and math.max(g.X, g.Y, g.Z) < 0.9001 then continue end
					local halt = q.p.Y - q.y < s.boden + 0.25 or q.p.Y + q.y > s.decke - 0.25 or q.p.Z - q.z < -s.tief + 0.25 or math.abs(q.p.X) + q.x > s.breit / 2 - 0.25
					for _, h in huelle do halt = halt or nahe(q, h) end
					table.insert(if halt then fest else rest, q)
				end
				local k = 1
				while k <= #fest do
					for j = #rest, 1, -1 do if nahe(fest[k], rest[j]) then table.insert(fest, table.remove(rest, j)) end end
					k += 1
				end
				if #rest > 0 then
					local g = rest[1].t.Size
					table.insert(lose[niedrig], string.format("%s Raum %d (%s): %d Teile, z. B. %.2f/%.2f/%.2f in Höhe %.1f", m.n, i, s.art, #rest, g.X, g.Y, g.Z, rest[1].p.Y))
				end
			end
		end
	end
	pruefe("Räume: kein Möbelstück schwebt", #lose[false] == 0 and raeume > 0, #lose[false] .. " von " .. raeume .. " Räumen\n        " .. kurz(lose[false], 4))
	pruefe("Räume auf „Niedrig“: Auch ohne die kleinen Teile schwebt nichts (Lampen behalten ihre Schnur)", #lose[true] == 0 and raeume > 0, #lose[true] .. " von " .. raeume .. " Räumen\n        " .. kurz(lose[true], 4))
end
do
	-- Kugeln eines anderen auf jede Scheibe: Das Einschussloch sitzt auf dem Glas (0,105 hinter der Wandfläche) und ist hell wie auf Glas; auf der Mauer daneben bleibt alles, wie es war
	local Waffe = holen("client/Waffe")
	Leistung.stufe = 3
	local daneben, n, mauer = {}, 0, {}
	for _, nr in { 1, 4, 10, 16 } do
		local m = Karten.bauen(nr)
		for i, s in stellen() do
			for _, f in s.fenster do
				for _, o in { { 0, 4, true }, { f.b * 0.3, 2.6, true }, { f.b / 2 + 0.3, 4, false } } do
					local ziel = (s.b * M.CFrame.new(f.x + o[1], o[2], 0)).Position
					local cam = workspace.CurrentCamera
					if cam then cam.CFrame = M.CFrame.new((s.b * M.CFrame.new(f.x, 4, 12)).Position) end
					local vorher = {}
					for _, t in workspace:GetDescendants() do if t.Name == "Einschussloch" then vorher[t] = t.CFrame end end
					M.lauf(0.2)
					Waffe.fremderSchuss((s.b * M.CFrame.new(f.x + o[1], o[2], 8)).Position, { ziel }, 1)
					local z, farbe = nil, nil
					for _, t in workspace:GetDescendants() do
						if t.Name == "Einschussloch" and vorher[t] ~= t.CFrame then z, farbe = (s.b:Inverse() * t.Position).Z, t.Color end
					end
					n += 1
					local soll = if o[3] then -0.105 else 0
					if not z or math.abs(z - soll) > 0.03 or (o[3] and farbe:ToHex() ~= M.Color3.fromRGB(226, 236, 242):ToHex()) then
						table.insert(if o[3] then daneben else mauer, string.format("%s Raum %d: Loch %s", m.n, i, if z then string.format("%.3f vor der Fläche, Farbe %s", z - soll, farbe:ToHex()) else "fehlt"))
					end
				end
			end
		end
	end
	pruefe("Räume: Einschusslöcher sitzen auf der Scheibe und sehen nach Glas aus, daneben auf der Mauer", n > 0 and #daneben == 0 and #mauer == 0, n .. " Schüsse, falsch " .. #daneben + #mauer .. "\n        " .. kurz(#daneben > 0 and daneben or mauer, 4))
end
do
	-- Leuchtende Möbel stehen im Zimmer, nicht am Fuß des Hauses: Zierwerk reicht sie nicht an Bodenlicht weiter
	local Boden, Zier = holen("client/Bodenlicht"), holen("client/Zierwerk")
	local falsch, gesamt, alt = 0, 0, Boden.bauen
	Boden.bauen = function(b: any, teile: any, ...)
		for _, l in { teile.leuchten, teile.striche } do
			for _, t in l do
				gesamt += 1
				if t.Name == "Raum" then falsch += 1 end
			end
		end
		return alt(b, teile, ...)
	end
	Zier.start()
	Karten.bauen(2) -- Neonkreuzung, nachts
	M.game:GetService("RunService").Heartbeat:Fire(1)
	for _ = 1, 900 do
		if Zier.fertig and gesamt > 0 then break end
		M.lauf(0.03)
	end
	Boden.bauen = alt
	pruefe("Räume: Leuchtende Möbel färben nachts nicht den Schatten am Fuß des Hauses", gesamt > 0 and falsch == 0, falsch .. " von " .. gesamt .. " leuchtenden Teilen stehen in Zimmern")
end
pruefe("Nichts benutzt, was echtes Roblox ablehnt (Eigenschaft, Wert, Klasse, Enum)", #M.verboten == 0, if #M.verboten > 0 then #M.verboten .. "x, z. B. " .. table.concat(M.verboten, " | ", 1, math.min(3, #M.verboten)) else "")
print(gut .. " Raum-Prüfungen bestanden, " .. schlecht .. " fehlgeschlagen")
if schlecht > 0 then error("FEHLER in der Raum-Prüfung") end
