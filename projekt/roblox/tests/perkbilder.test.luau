-- Bilder der Fähigkeiten: Ausdehnung im Kamerabild, Fläche und Teile-Zahl (Aufruf über tests/perkbilder.sh)
-- Der Eigentümer fand die Bilder zu unauffällig: Ein Motiv soll 85 bis 98 % seines Kastens füllen, auch der Fläche nach etwas hermachen,
-- beim Schwenken nicht am Rand abgeschnitten werden und trotzdem billig bleiben.
local PB, PD = holen("client/PerkBild"), holen("shared/PerkDaten")
local V3 = M.Vector3
-- Fähigkeiten, deren Bild noch nicht neu gezeichnet ist (beim Zusammenführen leeren!)
local NOCH_ALT: { [string]: boolean } = {}
local AUSMASS_MIN, AUSMASS_MAX, SCHMAL_MIN, FLAECHE_MIN, TEILE_MAX, TEILE_MITTEL, UEBER = 85, 99, 60, 30, 90, 60, 2

local gut, schlecht = 0, 0
local function pruefe(was: string, ok: boolean, mehr: string?)
	if ok then gut += 1 else schlecht += 1 end
	print((if ok then "  ✓ " else "  ✗ ") .. was .. (if mehr and mehr ~= "" then "  (" .. mehr .. ")" else ""))
end

-- Umriss eines Teils als Punkte im Raum
local function punkte(p: any): { any }
	local cf, g = p.CFrame, p.Size
	local hx, hy, hz = g.X / 2, g.Y / 2, g.Z / 2
	local liste = {}
	local function an(x: number, y: number, z: number) table.insert(liste, cf * V3.new(x, y, z)) end
	local netz = p:FindFirstChildOfClass("SpecialMesh")
	local form = tostring(p.Shape or "")
	local kugel = netz and string.find(tostring(netz.MeshType), "Sphere", 1, true) or not netz and string.find(form, "Ball", 1, true)
	if kugel then
		for i = 0, 11 do
			for j = -2, 2 do
				local a, b = i * math.pi / 6, j * math.pi / 5
				an(math.cos(a) * math.cos(b) * hx, math.sin(b) * hy, math.sin(a) * math.cos(b) * hz)
			end
		end
		an(0, hy, 0) an(0, -hy, 0)
	elseif netz then -- Kegel, Spitze oben
		an(0, hy, 0)
		for i = 0, 11 do an(math.cos(i * math.pi / 6) * hx, -hy, math.sin(i * math.pi / 6) * hz) end
	elseif string.find(form, "Cylinder", 1, true) then
		local r = math.min(hy, hz)
		for i = 0, 11 do for _, s in { -1, 1 } do an(hx * s, math.cos(i * math.pi / 6) * r, math.sin(i * math.pi / 6) * r) end end
	else
		for _, x in { -hx, hx } do
			an(x, -hy, -hz) an(x, -hy, hz) an(x, hy, hz)
			if p.ClassName ~= "WedgePart" then an(x, hy, -hz) end
		end
	end
	return liste
end
-- Konvexe Hülle in der Bildebene
local function huelle(q: { { number } }): { { number } }
	table.sort(q, function(a, b) return a[1] < b[1] or a[1] == b[1] and a[2] < b[2] end)
	local function kreuz(o, a, b) return (a[1] - o[1]) * (b[2] - o[2]) - (a[2] - o[2]) * (b[1] - o[1]) end
	local h: { { number } } = {}
	for lauf = 1, 2 do
		local ab = #h + 1
		for i = 1, #q do
			local p = q[if lauf == 1 then i else #q + 1 - i]
			while #h >= ab + 1 and kreuz(h[#h - 1], h[#h], p) <= 0 do table.remove(h) end
			table.insert(h, p)
		end
		table.remove(h)
	end
	return h
end
local N = 48
-- Die Kamera steht wie in PerkBild (WEIT, HOCH, WINKEL) vor ihrem Ziel; w = Winkel des Schwenks. Ergebnis: Ausdehnung in Prozent des Kastens und bedeckte Fläche
local WEIT, HOCH, WINKEL = 12, 2.6, 0.38
local function messen(teile: { any }, kam: any, w: number)
	local function platz(winkel: number) return V3.new(math.sin(winkel) * WEIT, HOCH, math.cos(winkel) * WEIT) end
	local von = kam.CFrame.Position - platz(WINKEL) + platz(w)
	local vor = (platz(w) * -1).Unit
	local fov = kam.FieldOfView
	local rechts = V3.new(-vor.Z, 0, vor.X).Unit
	local oben = rechts:Cross(vor)
	local f = 1 / math.tan(math.rad(fov / 2))
	local x0, x1, y0, y1 = 9, -9, 9, -9
	local feld = {}
	for _, p in teile do
		if p.Transparency < 0.5 then -- Schein und Rauch zählen nicht als Form
			local q = {}
			for _, w in punkte(p) do
				local d = w - von
				local t = d:Dot(vor)
				local x, y = d:Dot(rechts) / t * f, d:Dot(oben) / t * f
				x0, x1, y0, y1 = math.min(x0, x), math.max(x1, x), math.min(y0, y), math.max(y1, y)
				table.insert(q, { x, y })
			end
			local h = huelle(q)
			for zeile = 0, N - 1 do
				local y = (zeile + 0.5) / N * 2 - 1
				local a, b = 9, -9
				for i = 1, #h do
					local u, v = h[i], h[i % #h + 1]
					if (u[2] <= y) ~= (v[2] <= y) then
						local x = u[1] + (v[1] - u[1]) * (y - u[2]) / (v[2] - u[2])
						a, b = math.min(a, x), math.max(b, x)
					end
				end
				for s = math.max(0, math.ceil((a + 1) / 2 * N - 0.5)), math.min(N - 1, math.floor((b + 1) / 2 * N - 0.5)) do feld[zeile * N + s] = true end
			end
		end
	end
	local voll = 0
	for _ in feld do voll += 1 end
	return { breite = (x1 - x0) * 50, hoehe = (y1 - y0) * 50, ueber = math.max(-1 - x0, x1 - 1, -1 - y0, y1 - 1) * 50, flaeche = voll / N / N * 100, rand = string.format("%.0f/%.0f/%.0f/%.0f", (x0 + 1) * 50, (1 - x1) * 50, (1 - y1) * 50, (y0 + 1) * 50) }
end

local leer, schmal, ab, duenn, viele = "", "", "", "", ""
local summe, zahl, alt = 0, 0, 0
for _, u in PD.LISTE do
	if NOCH_ALT[u.id] then alt += 1 continue end
	local vp = PB.bild(M.Instance.new("Frame"), u.id, false)
	local vpB = PB.bild(M.Instance.new("Frame"), u.id, true) -- das große, das hin und her schwenkt
	local kam, kamB = vp and vp:FindFirstChildOfClass("Camera"), vpB and vpB:FindFirstChildOfClass("Camera")
	local teile = {}
	for _, x in vp and vp:GetDescendants() or {} do if x:IsA("BasePart") then table.insert(teile, x) end end
	if not kam or not kamB or #teile == 0 then
		leer ..= u.id .. " fehlt "
		continue
	end
	local m, rechts, vorn, weit = messen(teile, kam, WINKEL), messen(teile, kamB, WINKEL), messen(teile, kamB, 0), messen(teile, kamB, -WINKEL)
	local gross, klein = math.max(m.breite, m.hoehe), math.min(m.breite, m.hoehe)
	local ueber = math.max(m.ueber, rechts.ueber, weit.ueber, vorn.ueber)
	if gross < AUSMASS_MIN or gross > AUSMASS_MAX then leer ..= string.format("%s %.0f ", u.id, gross) end
	if klein < SCHMAL_MIN then schmal ..= string.format("%s %.0f ", u.id, klein) end
	if ueber > UEBER then ab ..= string.format("%s %.1f ", u.id, ueber) end
	if m.flaeche < FLAECHE_MIN then duenn ..= string.format("%s %.0f ", u.id, m.flaeche) end
	if #teile > TEILE_MAX then viele ..= u.id .. " " .. #teile .. " " end
	summe += #teile
	zahl += 1
	if ZEIG then print(string.format("    %-8s %2d Teile  Breite %3.0f  Höhe %3.0f  Fläche %2.0f  Rand links/rechts/oben/unten: ruhend %s, vorn %s, anderes Ende %s", u.id, #teile, m.breite, m.hoehe, m.flaeche, m.rand, vorn.rand, weit.rand)) end
end
print("Bilder der Fähigkeiten: " .. zahl .. " geprüft" .. (if alt > 0 then ", " .. alt .. " noch alt (ausgenommen)" else ""))
pruefe("Jedes Motiv füllt seinen Kasten zu " .. AUSMASS_MIN .. " bis " .. AUSMASS_MAX .. " %", leer == "" and zahl > 0, leer)
pruefe("Auch die schmalere Seite ist mindestens " .. SCHMAL_MIN .. " % lang", schmal == "", schmal)
pruefe("Nichts wird abgeschnitten, auch nicht am Ende des Schwenks (höchstens " .. UEBER .. " % über dem Rand)", ab == "", ab)
pruefe("Die Form bedeckt mindestens " .. FLAECHE_MIN .. " % des Kastens", duenn == "", duenn)
pruefe("Höchstens " .. TEILE_MAX .. " Teile je Bild, im Mittel höchstens " .. TEILE_MITTEL, viele == "" and summe <= TEILE_MITTEL * math.max(1, zahl), viele .. string.format("im Mittel %.1f", summe / math.max(1, zahl)))
print(string.format("%d von %d bestanden", gut, gut + schlecht))
if schlecht > 0 then error("Bilder der Fähigkeiten: " .. schlecht .. " Prüfungen rot", 0) end
