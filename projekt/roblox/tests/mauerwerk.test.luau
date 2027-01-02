-- ===== Mauerwerk-Prüfungen =====
-- Große leere Wände bekommen Fugen, Rohre, Risse, Klappen … (src/client/Mauerwerk.luau). Nur der Rechner des Spielers baut sie: Niemand stößt daran, kein Schuss trifft sie,
-- Fenster, Türen und Wandbilder bleiben frei, auf „Niedrig“ gibt es nichts, und nach jeder Karte bleibt nichts liegen.
-- eine Uhr, die der Test verstellen kann (muss stehen, bevor die Module geladen werden): jede Zeitmessung und jedes neue Teil „kostet“ Zeit
local uhr, aufschlag, jeMessung = M.os.clock, 0, 0
M.os.clock = function()
	aufschlag += jeMessung
	return uhr() + aufschlag
end
local Karten, D = holen("server/Karten"), holen("shared/Daten")
local Lei, Zier, MW = holen("client/Leistung"), holen("client/Zierwerk"), holen("client/Mauerwerk")
local gut, schlecht = 0, 0
local function pruefe(was: string, ok: boolean, mehr: string?)
	if ok then gut += 1 else schlecht += 1 end
	print((if ok then "  ✓ " else "  ✗ ") .. was .. (if mehr and mehr ~= "" then "  (" .. mehr .. ")" else ""))
end
local function kurz(l: { string }): string
	return #l .. ": " .. table.concat(l, "; ", 1, math.min(6, #l))
end
local function fertig(): boolean -- warten, bis alles steht (höchstens 30 s der Nachbildung)
	for _ = 1, 1000 do
		Zier.pruefen()
		MW.pruefen()
		if MW.fertig then return true end
		M.lauf(0.03)
	end
	return false
end
local function ordner(): { any }
	local l = {}
	for _, o in workspace:GetChildren() do
		if o.Name == "Mauerwerk" then table.insert(l, o) end
	end
	return l
end
local function teile(): { any } -- (ohne die Rahmen und Läden der begehbaren Häuser: tests/hauszier.sh)
	local o = workspace:FindFirstChild("Mauerwerk")
	local l = {}
	for _, t in if o then o:GetDescendants() else {} do
		if t.Name ~= "Hauszier" then table.insert(l, t) end
	end
	return l
end

-- ---------- Netz: Was ist in der Nähe? ----------
local KACHEL = 8
local function halb(o: any, g: any): (number, number, number)
	local r, u, l = o.RightVector, o.UpVector, o.LookVector
	return (math.abs(r.X) * g.X + math.abs(u.X) * g.Y + math.abs(l.X) * g.Z) / 2, (math.abs(r.Y) * g.X + math.abs(u.Y) * g.Y + math.abs(l.Y) * g.Z) / 2, (math.abs(r.Z) * g.X + math.abs(u.Z) * g.Y + math.abs(l.Z) * g.Z) / 2
end
type Kasten = { t: any, x0: number, x1: number, y0: number, y1: number, z0: number, z1: number }
local function kasten(t: any): Kasten
	local hx, hy, hz = halb(t.CFrame, t.Size)
	local p = t.CFrame.Position
	return { t = t, x0 = p.X - hx, x1 = p.X + hx, y0 = p.Y - hy, y1 = p.Y + hy, z0 = p.Z - hz, z1 = p.Z + hz }
end
local function netzNeu(liste: { any }): { [number]: { Kasten } }
	local netz = {}
	for _, t in liste do
		local k = kasten(t)
		for ix = math.floor(k.x0 / KACHEL), math.floor(k.x1 / KACHEL) do
			for iz = math.floor(k.z0 / KACHEL), math.floor(k.z1 / KACHEL) do
				local nr = ix * 4096 + iz
				netz[nr] = netz[nr] or {}
				table.insert(netz[nr], k)
			end
		end
	end
	return netz
end
local function nachbarn(netz: { [number]: { Kasten } }, x0: number, x1: number, z0: number, z1: number, tu: (k: Kasten) -> ())
	local war = {}
	for ix = math.floor(x0 / KACHEL), math.floor(x1 / KACHEL) do
		for iz = math.floor(z0 / KACHEL), math.floor(z1 / KACHEL) do
			for _, k in netz[ix * 4096 + iz] or {} do
				if not war[k] then
					war[k] = true
					tu(k)
				end
			end
		end
	end
end

-- Kahle Wand: An den Seiten aller Mauern liegt alle 1,5 Studs ein Messpunkt. Kahl ist er, wenn im Umkreis von 1,6 Studs nichts Sichtbares an der Wand ist.
local function messpunkte(karte: any, bx: number, bz: number): { { any } }
	local l = {}
	for _, w in karte:GetDescendants() do
		-- (runde Schornsteine und Tanks heißen auch „Wand“: An denen hängt keine Tafel, und der Kasten um sie herum wäre Luft)
		if w:IsA("BasePart") and w.CanCollide and (w.Name == "Wand" or w.Name == "Mauer") and w.Size.Y > 4 and not (w.Shape and w.Shape.Name == "Cylinder") then
			local k = kasten(w)
			for _, s in { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } } do
				local quer = s[1] == 0 -- die Seite läuft entlang X
				local a0, a1 = if quer then k.x0 else k.z0, if quer then k.x1 else k.z1
				local ebene = if s[1] == 1 then k.x1 elseif s[1] == -1 then k.x0 elseif s[2] == 1 then k.z1 else k.z0
				if math.abs(ebene) >= (if quer then bz else bx) - 0.1 then continue end -- außen
				for a = a0 + 1, a1 - 1, 1.5 do
					for y = 2, math.min(11, k.y1 - 1), 1.5 do
						local x, z = if quer then a else ebene, if quer then ebene else a
						table.insert(l, { x, y, z, s[1], s[2] })
					end
				end
			end
		end
	end
	return l
end
local function kahl(punkte: { { any } }, netz: { [number]: { Kasten } }): (number, { boolean })
	local n, l = 0, {}
	for i, p in punkte do
		local da = false
		local x, y, z, nx, nz = p[1], p[2], p[3], p[4], p[5]
		nachbarn(netz, x - 1.6, x + 1.6, z - 1.6, z + 1.6, function(k: Kasten)
			if da or k.y0 > y + 1.6 or k.y1 < y - 1.6 then return end
			-- vor der Wand, nah genug daran
			local vorn, hinten
			if nx ~= 0 then
				if k.z0 > z + 1.6 or k.z1 < z - 1.6 then return end
				vorn, hinten = if nx > 0 then k.x1 - x else x - k.x0, if nx > 0 then k.x0 - x else x - k.x1
			else
				if k.x0 > x + 1.6 or k.x1 < x - 1.6 then return end
				vorn, hinten = if nz > 0 then k.z1 - z else z - k.z0, if nz > 0 then k.z0 - z else z - k.z1
			end
			if vorn > 0.01 and hinten < 1.2 and (k.t.Size.Magnitude < 40) then da = true end
		end)
		l[i] = not da
		if not da then n += 1 end
	end
	return n, l
end

-- Der Sockel ist ein flacher Anstrich am Mauerfuß (samt Leiste und Handlauf höchstens 0,2 Studs dick) und läuft hinter allem durch, was auf dem Boden davor steht (Schneehaufen,
-- Kisten, Pfeiler): Sonst zerfiele er in Stücke. Verdeckt ist davon nichts – vorausgesetzt, das Ding steht unten und ragt deutlich weiter vor als der Anstrich.
-- Türen, Fenster und Wandbilder sind flach und bleiben verboten
local function laeuftDahinter(t: any, a: any): boolean
	if t.Size.Z > 0.201 or t.Size.X < 1.9 or t:GetAttribute("Graffiti") or a:GetAttribute("Graffiti") ~= nil then return false end
	local o = t.CFrame:ToObjectSpace(a.CFrame)
	local _, hy, hz = halb(o, a.Size)
	return o.Position.Z + hz > t.Size.Z / 2 + 0.2 and a.Position.Y - hy < t.Position.Y - t.Size.Y / 2 + 1
end
do
	local function teil(gr: any, ort: any): any
		local p = M.Instance.new("Part")
		p.Size, p.CFrame = gr, M.CFrame.new(ort)
		return p
	end
	local V3 = M.Vector3.new
	local s = teil(V3(12, 3, 0.05), V3(0, 1.5, 0))
	pruefe("Der Sockel darf hinter einem Schneehaufen durchlaufen, aber keine Tür, kein Fenster und kein Wandbild verdecken", laeuftDahinter(s, teil(V3(2, 1, 2), V3(0, 0.4, 0.5))) and not laeuftDahinter(s, teil(V3(3, 6, 0.2), V3(0, 3, 0))) and not laeuftDahinter(s, teil(V3(2, 2, 0.6), V3(0, 3.2, 0))) and not laeuftDahinter(teil(V3(12, 3, 0.4), V3(0, 1.5, 0)), teil(V3(2, 1, 2), V3(0, 0.4, 0.5))))
end

-- ---------- 1. Jede Karte ----------
local LISTE: { number } = {}
if NUR_KARTEN ~= "" then
	for nr in string.gmatch(NUR_KARTEN, "%d+") do table.insert(LISTE, tonumber(nr) :: number) end
else
	for i = 1, #D.KARTEN do table.insert(LISTE, i) end
	-- (ohne Raketenfeld: Dort gibt es kein Mauerwerk, sondern eigene Zierde: client/RkZier.luau, geprüft in tests/rkfeld.sh)
end
local wenig, weit, lose, verdeckt, fest, hell, zahlen, vorherAlle, nachherAlle, schwach, proKarte, luftig = {}, {}, {}, {}, {}, {}, {}, 0, 0, {}, {}, {}
-- daran hängt etwas (Wand, Platten, Hauswände mit Fenstern): das darf berührt werden
local TRAEGER = { Wand = true, Mauer = true, RaumHuelle = true, Platte = true, Boden = true, Lichthof = true, PortalStrahl = true, Luft = true, Huelle = true, Innenwand = true }
for _, nr in LISTE do
	if nr == 0 then Karten.bauen(1, D.RAKETENKARTE) else Karten.bauen(nr) end
	M.lauf(0.5)
	local name = if nr == 0 then "Raketenfeld" else D.KARTEN[nr].n
	local karte = workspace.Karte
	local bx, bz = karte:GetAttribute("Breite") / 2, karte:GetAttribute("Tiefe") / 2
	Lei.stufe = 3
	local ok = fertig()
	local meine = {}
	for _, t in teile() do
		if t:IsA("BasePart") then table.insert(meine, t) end
	end
	local innenbau = 0
	for _, mo in karte:GetChildren() do if mo.Name == "Innenbau" then innenbau += 1 end end
	local grenze = MW.TEILE[3] * (if bx * 2 > 300 then MW.GROSS else 1) + 80 + innenbau * MW.JEHAUS[3]
	if not ok or #meine < 900 or #meine > grenze or #meine ~= MW.teile - MW.haus then table.insert(wenig, name .. " " .. #meine .. (if ok then "" else " (nicht fertig)")) end
	table.insert(zahlen, #meine)
	-- alles andere, was in der Arena sichtbar ist
	local andere, koerper, waende = {}, {}, {}
	for _, wurzel in { karte, workspace:FindFirstChild("Zierwerk"), workspace:FindFirstChild("Mauerwerk") } do
		for _, t in wurzel:GetDescendants() do
			if t:IsA("BasePart") and (wurzel.Name ~= "Mauerwerk" or t.Name == "Hauszier") and math.abs(t.Position.X) < bx + 4 and math.abs(t.Position.Z) < bz + 4 then
				if t.CanCollide and (t.Name == "Wand" or t.Name == "Mauer" or t.Name == "RaumHuelle" or t.Name == "Innenwand") then table.insert(koerper, t) end
				if t.Name == "Platte" or t.Name == "Fassade" then table.insert(koerper, t) end
				if t.Transparency == 0 and TRAEGER[t.Name] then table.insert(waende, t) end
				if (t.Transparency < 1 or t:GetAttribute("Graffiti") ~= nil) and not TRAEGER[t.Name] then table.insert(andere, t) end
			end
		end
	end
	local netzA, netzK, netzW = netzNeu(andere), netzNeu(koerper), netzNeu(waende)
	for _, t in meine do
		local k = kasten(t)
		if t.CanCollide or t.CanQuery or t.CanTouch or t.CastShadow or not t.Anchored then table.insert(fest, name) end
		if t.Material == M.Enum.Material.Neon and math.max(t.Size.X, t.Size.Y, t.Size.Z) > 3 then table.insert(hell, name .. string.format(" %.1f", math.max(t.Size.X, t.Size.Y, t.Size.Z))) end
		-- so weit steht es von der nächsten Mauer ab: die Seite, an der es hängt
		local ab, luft = math.huge, math.huge
		nachbarn(netzK, k.x0 - 1, k.x1 + 1, k.z0 - 1, k.z1 + 1, function(w: Kasten)
			if w.t.Name == "Fassade" or w.t.Name == "Platte" then return end
			local mx, my, mz = (k.x0 + k.x1) / 2, (k.y0 + k.y1) / 2, (k.z0 + k.z1) / 2
			if my < w.y0 - 0.2 or my > w.y1 + 0.2 then return end
			local a, b
			if mx > w.x0 - 0.05 and mx < w.x1 + 0.05 then
				a = math.max(k.z1 - w.z1, w.z0 - k.z0)
				b = math.max(k.z0 - w.z1, w.z0 - k.z1)
				if mz > w.z0 and mz < w.z1 then a, b = 0, 0 end
				if math.max(a, 0) < ab then ab, luft = math.max(a, 0), math.max(b, 0) end
			end
			if mz > w.z0 - 0.05 and mz < w.z1 + 0.05 then
				a = math.max(k.x1 - w.x1, w.x0 - k.x0)
				b = math.max(k.x0 - w.x1, w.x0 - k.x1)
				if mx > w.x0 and mx < w.x1 then a, b = 0, 0 end
				if math.max(a, 0) < ab then ab, luft = math.max(a, 0), math.max(b, 0) end
			end
		end)
		if ab > MW.WEIT + 0.05 then table.insert(weit, name .. string.format(" %.2f bei %.0f/%.0f/%.0f", ab, t.Position.X, t.Position.Y, t.Position.Z)) end
		if luft > 0.6 then table.insert(lose, name .. string.format(" %.2f", luft)) end
		-- hinter seiner Mitte muss eine sichtbare Wand sein, kein Zimmerfenster und keine Öffnung
		local m = t.Position
		local dahinter = false
		for _, r in { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } } do
			for _, tief in { 0.1, 0.35, 0.62 } do
				local x, z = m.X + r[1] * tief, m.Z + r[2] * tief
				nachbarn(netzW, x, x, z, z, function(w: Kasten)
					if x > w.x0 - 0.02 and x < w.x1 + 0.02 and z > w.z0 - 0.02 and z < w.z1 + 0.02 and m.Y > w.y0 - 0.03 and m.Y < w.y1 + 0.03 then dahinter = true end
				end)
			end
		end
		if not dahinter then table.insert(luftig, name .. string.format(" %.1f/%.1f/%.1f (%.1f×%.1f)", m.X, m.Y, m.Z, t.Size.X, t.Size.Y)) end
		-- ragt es in etwas anderes hinein? (etwas Luft für gedrehte Teile, deren Kasten größer ist als sie selbst)
		local e = 0.06
		nachbarn(netzA, k.x0, k.x1, k.z0, k.z1, function(a: Kasten)
			e = if a.t.Name == "Innenschmuck" then 0.2 else 0.06 -- ein Rohr darf im Eckpfosten eines Hauses enden
			if a.x0 < k.x1 - e and a.x1 > k.x0 + e and a.y0 < k.y1 - e and a.y1 > k.y0 + e and a.z0 < k.z1 + 0.02 and a.z1 > k.z0 - 0.02 then
				-- genau nachsehen: im Raum des anderen
				local o = a.t.CFrame:ToObjectSpace(t.CFrame)
				local hx, hy, hz = halb(o, t.Size)
				local g = a.t.Size
				if math.abs(o.Position.X) < hx + g.X / 2 - e and math.abs(o.Position.Y) < hy + g.Y / 2 - e and math.abs(o.Position.Z) < hz + g.Z / 2 - (if e > 0.1 then e else 0.001) and not laeuftDahinter(t, a.t) then
					table.insert(verdeckt, name .. " " .. a.t.Name .. string.format(" %.1f/%.1f/%.1f (%.1f×%.1f×%.2f in %.1f×%.1f×%.2f bei %.1f/%.1f/%.1f)", t.Position.X, t.Position.Y, t.Position.Z, t.Size.X, t.Size.Y, t.Size.Z, g.X, g.Y, g.Z, a.t.Position.X, a.t.Position.Y, a.t.Position.Z))
				end
			end
		end)
	end
	local punkte = messpunkte(karte, bx, bz)
	local vor, wo = kahl(punkte, netzA)
	local offen = {}
	for i, p in punkte do
		if wo[i] then table.insert(offen, p) end
	end
	local nach = kahl(offen, netzNeu(meine))
	vorherAlle += vor
	nachherAlle += nach
	table.insert(proKarte, string.format("%s %.0f→%.0f %%", name, 100 * vor / #punkte, 100 * nach / #punkte))
	if nach > vor * 0.72 then table.insert(schwach, string.format("%s %d → %d", name, vor, nach)) end
end
print("  Kahle Wandfläche: " .. table.concat(proKarte, ", "))
table.sort(zahlen)
pruefe("Auf jeder Karte steht Mauerwerk, nirgends mehr Teile als vorgesehen", #wenig == 0, if #wenig == 0 then #LISTE .. " Karten, " .. zahlen[1] .. " bis " .. zahlen[#zahlen] .. " Teile" else kurz(wenig))
pruefe("Die kahlen Stellen an den Wänden werden auf jeder Karte deutlich weniger (mindestens ein Viertel), im Ganzen um mehr als ein Drittel", #schwach == 0 and nachherAlle < vorherAlle * 0.66, if #schwach == 0 then string.format("%d → %d Messpunkte", vorherAlle, nachherAlle) else kurz(schwach))
pruefe("Nichts verdeckt ein Fenster, eine Tür, ein Wandbild oder sonst etwas, das schon da ist", #verdeckt == 0, kurz(verdeckt))
pruefe("Nichts ragt weiter als 0,6 Studs von der Mauer ab (sonst bräuchte es einen festen Körper)", #weit == 0, kurz(weit))
pruefe("Nichts schwebt vor der Wand oder vor einem Fenster ins Zimmer: Hinter jedem Teil ist sichtbare Mauer", #lose == 0 and #luftig == 0, "Abstand " .. kurz(lose) .. ", ohne Wand " .. kurz(luftig))
pruefe("Niemand stößt daran, kein Schuss trifft es, es wirft keinen Schatten", #fest == 0, kurz(fest))
pruefe("Kein leuchtendes Teil ist länger als 3 Studs", #hell == 0, kurz(hell))

-- ---------- 2. Jedes Ding für sich: bleibt es in seinem Platz? ----------
do
	local raus, dick, drin, n, arten, viel = {}, {}, {}, 0, 0, {}
	local war = {}
	local welten = {}
	for w, e in MW.WELT do table.insert(welten, { w, e }) end
	for w, e in MW.HAUS do table.insert(welten, { w .. "-Haus", e }) end
	for w, e in MW.BILD do -- Karten mit neuem Aussehen (Kartenbild.luau)
		table.insert(welten, { w .. "-Bild", e.welt })
		table.insert(welten, { w .. "-Bild-Haus", e.haus })
	end
	table.sort(welten, function(a, b) return a[1] < b[1] end)
	for _, w in welten do
		for _, d in w[2].dinge do
			if war[d.f] then continue end
			war[d.f] = true
			arten += 1
			for s = 2, 3 do
				Lei.stufe = s
				for _, g in { { d.b, d.h }, { math.min(d.B, 14), math.min(d.H, 13) }, { d.b, math.min(d.H, 13) }, { math.min(d.B, 14), d.h } } do
					for nr = 1, 8 do
						local o = workspace:FindFirstChild("Mauerwerk")
						if o then
							for _, t in o:GetChildren() do t:Destroy() end
						end
						MW.muster(d, M.CFrame.new(100, 0, 50), g[1], g[2], M.Color3.fromRGB(120, 110, 100), M.Enum.Material.Metal, nr * 7717 + 31)
						local zahl = 0
						for _, t in teile() do
							zahl += 1
							n += 1
							local k = kasten(t)
							if t.Shape == M.Enum.PartType.Block or t.Shape == nil then -- genauer als der Kasten: die vier Ecken der Vorderseite
								k.x0, k.x1, k.y0, k.y1 = math.huge, -math.huge, math.huge, -math.huge
								for _, e in { { 1, 1 }, { 1, -1 }, { -1, 1 }, { -1, -1 } } do
									local q = t.CFrame * M.Vector3.new(e[1] * t.Size.X / 2, e[2] * t.Size.Y / 2, 0)
									k.x0, k.x1, k.y0, k.y1 = math.min(k.x0, q.X), math.max(k.x1, q.X), math.min(k.y0, q.Y), math.max(k.y1, q.Y)
								end
							end
							local ueber = math.max(100 - g[1] / 2 - k.x0, k.x1 - 100 - g[1] / 2, -k.y0, k.y1 - g[2])
							if ueber > 0.13 then table.insert(raus, string.format("%s/%s %.2f (Platz %.1f×%.1f)", w[1], d.n, ueber, g[1], g[2])) end
							if k.z1 - 50 > MW.WEIT then table.insert(dick, string.format("%s %.2f", d.n, k.z1 - 50)) end
							if k.z1 - 50 < 0.015 then table.insert(drin, d.n) end
						end
						if zahl < 3 or zahl > 90 then table.insert(viel, d.n .. " " .. zahl) end
					end
				end
			end
		end
	end
	-- und die Fugen, Bretter, Balken jeder Welt auf kleinen und großen Flächen
	local fugen, welche = {}, 0
	for _, w in welten do
		if not w[2].linien then continue end
		welche += 1
		for s = 2, 3 do
			Lei.stufe = s
			for _, g in { { 2.7, 2.7 }, { 4, 8.8 }, { 15, 2.8 }, { 15, 13.6 } } do
				for nr = 1, 6 do
					for _, t in teile() do t:Destroy() end
					MW.muster({ n = "fugen", f = w[2].linien }, M.CFrame.new(100, 0, 50), g[1], g[2], M.Color3.fromRGB(120, 110, 100), M.Enum.Material.Metal, nr * 7717 + 31)
					for _, t in teile() do
						local k = kasten(t)
						if 100 - g[1] / 2 - k.x0 > 0.02 or k.x1 - 100 - g[1] / 2 > 0.02 or k.y0 < -0.02 or k.y1 > g[2] + 0.02 or k.z0 < 49.99 or k.z1 > 50.2 then table.insert(fugen, string.format("%s %.1f×%.1f auf %.1f×%.1f", w[1], t.Size.X, t.Size.Y, g[1], g[2])) end
					end
				end
			end
		end
	end
	pruefe("Fugen, Bretter, Balken und Anstrich bleiben auf ihrer Wandfläche", #fugen == 0 and welche >= 8, if #fugen == 0 then welche .. " Muster" else kurz(fugen))
	local o = workspace:FindFirstChild("Mauerwerk")
	if o then o:Destroy() end
	Karten.abbauen()
	M.lauf(0.2)
	MW.pruefen()
	pruefe("Jedes Ding bleibt in seinem Platz, ragt höchstens 0,6 Studs vor und liegt nirgends in der Wand", #raus == 0 and #dick == 0 and #drin == 0, if #raus + #dick + #drin == 0 then arten .. " Dinge, " .. n .. " Teile" else "zu breit " .. kurz(raus) .. " | zu dick " .. kurz(dick) .. " | in der Wand " .. kurz(drin))
	pruefe("Kein Ding braucht mehr als 90 Teile", #viel == 0 and arten >= 24, kurz(viel))
end

-- ---------- 3. Stufen, Wechsel, Aufräumen ----------
do
	local nr = LISTE[1]
	Karten.bauen(nr)
	M.lauf(0.4)
	Lei.stufe = 3
	fertig()
	local function abdruck(): (number, number)
		local n, s = 0, 0
		for _, t in teile() do
			n += 1
			s += math.abs(t.Position.X * 3.1 + t.Position.Y * 7.7 + t.Position.Z * 1.3) + t.Size.X + t.Size.Y * 2
		end
		return n, s
	end
	local n1, s1 = abdruck()
	Karten.abbauen()
	M.lauf(0.3)
	MW.pruefen()
	local leer = #ordner() == 0 and MW.teile == 0 and not MW.fertig
	Karten.bauen(nr)
	M.lauf(0.4)
	fertig()
	local n2, s2 = abdruck()
	pruefe("Dieselbe Karte bekommt immer dieselben Wände, und nach dem Abbau bleibt nichts liegen", leer and n1 > 500 and n1 == n2 and math.abs(s1 - s2) < n1 * 0.02 and #ordner() == 1, string.format("%d/%d Teile, Abdruck %.0f/%.0f, Ordner %d", n1, n2, s1, s2, #ordner()))
	Lei.stufe = 2
	fertig()
	local m = #teile()
	local ein = #ordner()
	Lei.stufe = 1
	MW.pruefen()
	M.lauf(1)
	MW.pruefen()
	M.lauf(MW.GEDULD + 3) -- so lange wartet der Bau höchstens auf das Zierwerk
	pruefe("„Mittel“ bekommt weniger, „Niedrig“ nichts", m >= 200 and m <= MW.TEILE[2] * MW.GROSS + 60 + 4 * MW.JEHAUS[2] and ein == 1 and #teile() == 0 and #ordner() == 0, "Mittel " .. m .. ", Niedrig " .. #teile())
	-- mitten im Bauen kommt die nächste Karte
	Lei.stufe = 3
	jeMessung = 0.0006 -- jede Zeitmessung „dauert“ 0,6 ms: Der Bau braucht viele Bilder
	Zier.pruefen()
	MW.pruefen()
	local halbFertig = false
	for _ = 1, 900 do
		Zier.pruefen()
		M.lauf(0.03)
		if MW.teile > 60 and not MW.fertig then
			halbFertig = true
			break
		end
	end
	local zweite = LISTE[2] or (nr % #D.KARTEN + 1)
	if zweite == 0 then zweite = 2 end
	Karten.bauen(zweite)
	M.lauf(0.4)
	jeMessung = 0
	fertig()
	M.lauf(1)
	local n3, s3 = abdruck()
	Karten.abbauen()
	M.lauf(0.2)
	MW.pruefen()
	Karten.bauen(zweite)
	M.lauf(0.4)
	fertig()
	local n4, s4 = abdruck()
	pruefe("Kommt mitten im Bauen die nächste Karte, bleibt vom halben Bau nichts übrig", halbFertig and #ordner() == 1 and n3 == n4 and math.abs(s3 - s4) < n3 * 0.02 and #teile() == MW.teile - MW.haus, string.format("halb fertig %s, %d/%d Teile", tostring(halbFertig), n3, n4))
end

-- ---------- 4. Rechenzeit: nie lange am Stück ----------
do
	-- Jedes neue Teil „kostet“ hier 40 Millionstel Sekunden, jede Zeitmessung 5: So lässt sich zählen, wie viel in ein Bild fällt
	local altNeu = M.Instance.new
	local meist, bilder = 0, 0
	Karten.bauen(LISTE[1])
	M.lauf(0.4)
	Lei.stufe = 3
	MW.pruefen()
	for _ = 1, 900 do
		Zier.pruefen()
		M.lauf(0.03)
		if Zier.fertig then break end
	end
	jeMessung = 0.000005
	M.Instance.new = function(...) aufschlag += 0.00004 return altNeu(...) end
	for _ = 1, 900 do
		local vor = aufschlag
		M.lauf(0.03)
		local imBild = aufschlag - vor
		if imBild > 0.0005 then bilder += 1 end
		meist = math.max(meist, imBild)
		if MW.fertig then break end
	end
	jeMessung, M.Instance.new = 0, altNeu
	pruefe("Gebaut wird in kleinen Stücken: kein Bild rechnet dafür länger als 7 ms", MW.fertig and bilder >= 12 and meist < 0.007, string.format("%d Bilder, längstes %.1f ms", bilder, meist * 1000))
end

-- ---------- 5. Bewegung ----------
do
	local mit = nil -- eine Karte mit Ventilatoren
	for _, nr in { 1, 2, 14, 15 } do
		Karten.bauen(nr)
		M.lauf(0.4)
		fertig()
		mit = nr
		break
	end
	-- Flügel: dünne Platten, die sich drehen
	local function drehen(sek: number): (number, any)
		local war = {}
		for _, t in teile() do war[t] = t.CFrame.RightVector end
		for _ = 1, math.ceil(sek / 0.05) do MW.bild(0.05) end
		local n, wo = 0, nil
		for t, r in war do
			if (t.CFrame.RightVector - r).Magnitude > 0.05 then
				n += 1
				wo = t.CFrame.Position
			end
		end
		return n, wo
	end
	local cam = workspace.CurrentCamera
	cam.CFrame = M.CFrame.new(4000, 50, 4000)
	local fern = drehen(1.3)
	cam.CFrame = M.CFrame.new(0, 6, 0)
	local nah = drehen(1.3)
	Lei.stufe = 2
	fertig()
	drehen(0.6)
	local mittel = drehen(1.3)
	pruefe("Ventilatoren drehen sich nur in der Nähe, höchstens sechs zugleich (auf „Mittel“ zwei)", fern == 0 and nah >= 5 and nah <= 30 and mittel <= 10, string.format("Flügel fern %d, nah %d, Mittel %d, Karte %s", fern, nah, mittel, tostring(mit)))
end
do
	local n = 0
	for _, f in M.fehler do
		n += 1
		if n < 4 then print("    " .. string.sub(tostring(f), 1, 300)) end
	end
	pruefe("Kein Fehler im Ablauf", n == 0, n .. " Fehler")
end
pruefe("Nichts benutzt, was echtes Roblox ablehnt (Eigenschaft, Wert, Klasse, Enum)", #M.verboten == 0, if #M.verboten > 0 then #M.verboten .. "x, z. B. " .. table.concat(M.verboten, " | ", 1, math.min(3, #M.verboten)) else "")
print(string.format("Mauerwerk: %d gut, %d rot", gut, schlecht))
if schlecht > 0 then error("Mauerwerk-Prüfung ROT", 0) end
