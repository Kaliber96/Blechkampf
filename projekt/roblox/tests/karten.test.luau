-- Prüfungen für das Aussehen der Karten (Weltding, seit 22.12.). Läuft in tests/werkbank.sh mit (dort stehen M, D, Karten, Kampf, pruefe, karteBauen, aufraeumen bereit).
-- Festgehalten ist der Stand vom 22.12. VOR dem Umbau: Teile, Lichter, Zahl und Prüfsumme aller festen Körper (Form, Ort, Maße).
-- Ändert jemand die Körper mit Absicht (neue Deckung, andere Kartengröße), müssen Zahl und Prüfsumme hier neu eingetragen werden.
local VORHER: { [string]: { number } } = {
	["Werkhalle"] = { 1839, 9, 80, 793671028 },
	["Neonkreuzung"] = { 2017, 10, 83, 915681433 },
	["Tempelhof"] = { 1654, 10, 87, 16738316 },
	["Mondbasis"] = { 1863, 10, 85, 409593425 },
	["Gletscher"] = { 1607, 6, 83, 475509005 },
	["Wüstenfort"] = { 1256, 6, 77, 614183974 },
	["Lavagrube"] = { 1559, 10, 83, 558219911 },
	["Dachgarten"] = { 1867, 6, 75, 753020676 },
	["Containerhafen"] = { 1811, 5, 74, 49358838 },
	["Kirschgarten"] = { 1598, 9, 86, 549315468 },
	["Kristallhöhle"] = { 1597, 10, 84, 270564247 },
	["Turmarena"] = { 2157, 12, 88, 267926455 },
	["Polarstation"] = { 1559, 6, 79, 991835736 },
	["Schrottplatz"] = { 1934, 11, 84, 462975748 },
	["Großstadt"] = { 3428, 21, 250, 420907453 },
	["Neon-Distrikt"] = { 3772, 19, 230, 874701564 },
	["Tempelruinen"] = { 2926, 27, 220, 189587380 },
	["Frostfestung"] = { 2987, 12, 250, 63610215 },
	["Vulkankrater"] = { 3063, 25, 200, 986843031 },
	["Atomsiedlung"] = { 1600, 11, 90, 876910276 },
	["Raketenfeld"] = { 2099, 49, 246, 479142641 },
}
local LAMPENMAX = 12
local DETAILMAX = 2600 -- seit R-2.0: dazu so viele Teile der Details (server/Detail.luau) je Karte; mit ihnen in Studio gemessen: 60 Bilder je Sekunde
do
	local koerperAnders, zuViele, lichtZuViel, schatten, leuchtGross, imWeg, ungleich = {}, {}, {}, {}, {}, {}, {}
	local summeVor, summeNach = 0, 0
	local gesicht: { [string]: { [string]: boolean } } = {} -- Welt → Namen der Zierteile
	local function f2(x: number): string return string.format("%.2f", x) end
	-- Ausdehnung in Weltachsen
	local function box(t: any): (any, number, number, number)
		local cf, g = t.CFrame, t.Size
		return cf.p, (math.abs(cf.r.X) * g.X + math.abs(cf.u.X) * g.Y + math.abs(cf.b.X) * g.Z) / 2, (math.abs(cf.r.Y) * g.X + math.abs(cf.u.Y) * g.Y + math.abs(cf.b.Y) * g.Z) / 2,
			(math.abs(cf.r.Z) * g.X + math.abs(cf.u.Z) * g.Y + math.abs(cf.b.Z) * g.Z) / 2
	end
	local function summe(liste: { string }): number
		table.sort(liste)
		local s = 7
		for _, z in liste do
			for i = 1, #z do s = (s * 31 + string.byte(z, i)) % 1000000007 end
		end
		return s
	end
	local function bauen(i: number)
		if i <= #D.KARTEN then Karten.bauen(i) else Karten.bauen(1, D.RAKETENKARTE) end
	end
	local function abdruck(): number
		local l = {}
		for _, t in Karten.ordner:GetDescendants() do
			if t:IsA("BasePart") then
				local p, x, y, z = box(t)
				table.insert(l, table.concat({ t.Name, tostring(t.Material), t.Color:ToHex(), f2(p.X), f2(p.Y), f2(p.Z), f2(x), f2(y), f2(z) }, ","))
			end
		end
		return summe(l)
	end
	local DT = holen("server/Detail")
	local detailMeist, detailWo = 0, ""
	for i = 1, #D.KARTEN + 1 do
		DT.merken = {}
		bauen(i)
		local a = Karten.aktuell
		local istDetail: { [any]: boolean } = {}
		for _, t in DT.merken do istDetail[t] = true end
		if #DT.merken > detailMeist then detailMeist, detailWo = #DT.merken, a.n end
		DT.merken = nil
		local alt = VORHER[a.n]
		local nacht = D.WELTEN[a.th].night == true
		local teile, lichter, koerper, feste, alle = 0, 0, {}, {}, {}
		for _, t in Karten.ordner:GetDescendants() do
			if t.ClassName == "PointLight" then
				lichter += 1
				if t.Shadows ~= false then table.insert(schatten, a.n) end
			elseif t:IsA("BasePart") then
				if not istDetail[t] then teile += 1 end
				table.insert(alle, t)
				if t.CanCollide ~= false or t.CanQuery ~= false then
					local p, x, y, z = box(t)
					table.insert(koerper, table.concat({ tostring(t.Shape or "Block"), tostring(t.CanCollide ~= false), tostring(t.CanQuery ~= false), f2(p.X), f2(p.Y), f2(p.Z), f2(x * 2), f2(y * 2), f2(z * 2) }, ","))
					if t.CanCollide ~= false and t.Name ~= "Boden" and t.Name ~= "Sperre" then table.insert(feste, { p.X - x, p.X + x, p.Y - y, p.Y + y, p.Z - z, p.Z + z }) end
				end
			end
		end
		-- 1. feste Körper genau wie vorher (nur der Kirschgarten hat statt des ersten Häuserpaars zwei begehbare Teehallen)
		if a.n ~= "Kirschgarten" and (#koerper ~= alt[3] or summe(koerper) ~= alt[4]) then table.insert(koerperAnders, a.n) end
		-- 2. Teile: höchstens +10 %, große Karten nicht mehr
		if teile > alt[1] * (if a.big then 1 else 1.1) then table.insert(zuViele, a.n .. " " .. alt[1] .. " → " .. teile) end
		summeVor += alt[1]
		summeNach += teile
		-- 3. Lichter: am Tag keine neuen, nachts höchstens 12
		if lichter > alt[2] + (if nacht then LAMPENMAX else 0) then table.insert(lichtZuViel, a.n .. " " .. alt[2] .. " → " .. lichter) end
		-- 4. keine großen Leuchtflächen (über 3 × 3 Studs), außer sie stecken als Leuchtrand in einem Teil
		for _, t in alle do
			if t.Material == M.Enum.Material.Neon then
				local g = { t.Size.X, t.Size.Y, t.Size.Z }
				table.sort(g)
				if g[2] > 3.05 then
					local c = t.CFrame.p
					local steckt = false
					for _, u in alle do
						if u.Material ~= M.Enum.Material.Neon then
							local p, x, y, z = box(u)
							if math.abs(c.X - p.X) < x + 0.1 and math.abs(c.Z - p.Z) < z + 0.1 and math.abs(c.Y - p.Y) <= y + 0.3 and math.max(x, z) * 2 > g[2] * 0.9 then
								steckt = true
								break
							end
						end
					end
					if not steckt then table.insert(leuchtGross, a.n .. ": " .. t.Name) end
				end
			end
		end
		-- 5. Zierde steht nie frei im Weg: In Körperhöhe liegt sie an einem festen Teil oder an der Außenmauer an (höchstens 1,5 Studs davor – Türschwelle, Markise),
		--    alles andere ist flach (höchstens 0,2 Studs hoch) oder hängt über 5,5 Studs
		gesicht[a.th] = gesicht[a.th] or {}
		for _, t in Karten.ordner:FindFirstChild("Zierde"):GetDescendants() do
			if t:IsA("BasePart") and t.Name ~= "Luft" and t.Name ~= "Horizontglut" then
				local p, x, y, z = box(t)
				-- (Berge prüft der Ablauf-Test genau: Ihr gedrehter Kasten ist hier viel zu groß)
				local drin = math.abs(p.X) < a.w / 2 and math.abs(p.Z) < a.h / 2
				if not drin and p.Y - y < 5.5 and t.Name ~= "Gelaende" and t.Name ~= "Berg" and t.Name ~= "Bergkappe" and t.Name ~= "Lavastrom" and math.abs(p.X) - x < a.w / 2 - 1.5 and math.abs(p.Z) - z < a.h / 2 - 1.5 then
					table.insert(imWeg, string.format("%s: %s ragt von außen herein bei %.0f/%.0f", a.n, t.Name, p.X, p.Z))
				end
				if drin then
					gesicht[a.th][t.Name] = true
					if p.Y + y > 0.2 and p.Y - y < 5.5 then
						local x0, x1, z0, z1 = p.X - x, p.X + x, p.Z - z, p.Z + z
						local rand = if istDetail[t] then 2.1 else 1.5 -- Details lehnen am Sockel der Mauer (der ist 0,6 Studs dick)
						local an = x0 < -a.w / 2 + rand or x1 > a.w / 2 - rand or z0 < -a.h / 2 + rand or z1 > a.h / 2 - rand
						if not an then
							for _, b in feste do
								if x0 > b[1] - 2.2 and x1 < b[2] + 2.2 and z0 > b[5] - 2.2 and z1 < b[6] + 2.2 and p.X > b[1] - 1.5 and p.X < b[2] + 1.5 and p.Z > b[5] - 1.5 and p.Z < b[6] + 1.5 then
									an = true
									break
								end
							end
						end
						if not an then table.insert(imWeg, string.format("%s: %s bei %.0f/%.0f", a.n, t.Name, p.X, p.Z)) end
					end
				end
			end
		end
		-- 6. gleiche Karte = gleiches Bild
		local eins = abdruck()
		bauen(i)
		if abdruck() ~= eins then table.insert(ungleich, a.n) end
	end
	local function text(l: { string }): string
		return if #l == 0 then "keine" else #l .. ": " .. table.concat(l, ", ", 1, math.min(4, #l))
	end
	pruefe("Karten: feste Körper (Form, Ort, Maße) auf 19 Karten und dem Raketenfeld genau wie vor dem Umbau", #koerperAnders == 0, "anders: " .. text(koerperAnders))
	pruefe("Karten: Teile je Karte höchstens +10 %, große Karten nicht mehr als vorher, zusammen weniger (ohne Details)", #zuViele == 0 and summeNach < summeVor, "zusammen " .. summeVor .. " → " .. summeNach .. ", zu viele: " .. text(zuViele))
	pruefe("Karten: Details bringen höchstens " .. DETAILMAX .. " Teile je Karte dazu", detailMeist > 0 and detailMeist <= DETAILMAX, detailMeist .. " (" .. detailWo .. ")")
	pruefe("Karten: am Tag keine neuen Lichter, nachts höchstens 12 mehr, keins wirft Schatten", #lichtZuViel == 0 and #schatten == 0, "zu viele: " .. text(lichtZuViel))
	pruefe("Karten: keine freie Leuchtfläche über 3 × 3 Studs", #leuchtGross == 0, text(leuchtGross))
	pruefe("Karten: Zierde steht nie frei im Weg (liegt an, ist flach oder hängt hoch)", #imWeg == 0, text(imWeg))
	pruefe("Karten: zweimal gebaut ergibt dasselbe Bild", #ungleich == 0, "verschieden: " .. text(ungleich))
	-- 7. Jede Welt hat ihr eigenes Gesicht: Zwei Welten teilen höchstens 45 % ihrer Zierteil-Arten
	local groesste, paar, welten = 0, "", {}
	for w in gesicht do table.insert(welten, w) end
	table.sort(welten)
	for i = 1, #welten do
		for j = i + 1, #welten do
			local a, b, gleich, alleArten = gesicht[welten[i]], gesicht[welten[j]], 0, 0
			for n in a do
				alleArten += 1
				if b[n] then gleich += 1 end
			end
			for n in b do
				if not a[n] then alleArten += 1 end
			end
			if gleich / alleArten > groesste then groesste, paar = gleich / alleArten, welten[i] .. "/" .. welten[j] end
		end
	end
	pruefe("Karten: jede der 11 Welten hat eigene Deckungen und Zierde (zwei Welten teilen höchstens 45 % ihrer Arten)", #welten == 11 and groesste <= 0.45, string.format("größte Ähnlichkeit %.0f %% (%s)", groesste * 100, paar))
end

-- Begehbare Teehallen im Kirschgarten: Bots laufen von draußen hinein, von drinnen hinaus und finden den Weg durch die Türen
do
	karteBauen("Kirschgarten")
	local hallen = {}
	for _, p in Karten.aktuell.parts do
		if p[7] == "teedach" then table.insert(hallen, p) end
	end
	local faelle, daneben, erster, frei = 0, 0, "", 0
	for _, p in hallen do
		local mitte = M.Vector3.new(p[1] + p[3] / 2 - Karten.aktuell.w / 2, 3.2, p[2] + p[4] / 2 - Karten.aktuell.h / 2)
		if Karten.frei(mitte.X, mitte.Z, 1.5) and Karten.erreichbar(mitte.X, mitte.Z) then frei += 1 end
		for nr = 1, 12 do
			local aussen = Karten.startpunkt()
			for _ = 1, 100 do
				local d = (aussen - mitte).Magnitude
				if d > 25 and d < 90 then break end
				aussen = Karten.startpunkt()
			end
			local start, ziel = aussen, mitte
			if nr > 6 then start, ziel = mitte + M.Vector3.new(((nr % 3) - 1) * 2.5, 0, ((nr % 2) - 0.5) * 3), aussen end
			faelle += 1
			local k = Kampf.neu({ name = "B", bot = true, stufe = "normal", botWaffe = 2 })
			k.ups = {}
			Kampf.aufstellen(k, start)
			Kampf.botPlan = function() return { wp = ziel } end
			M.lauf(16)
			local q = k.wurzel.Position
			local rest = M.Vector3.new(q.X - ziel.X, 0, q.Z - ziel.Z).Magnitude
			if rest > 3 then
				daneben += 1
				if erster == "" then erster = string.format(" – von %.0f/%.0f nach %.0f/%.0f: noch %.1f Studs", start.X, start.Z, ziel.X, ziel.Z, rest) end
			end
			aufraeumen()
		end
	end
	pruefe("Kirschgarten: Bots laufen in beide Teehallen hinein und wieder hinaus (je 12 Wege in höchstens 16 s)", #hallen == 2 and frei == 2 and faelle == 24 and daneben == 0,
		#hallen .. " Hallen, " .. faelle .. " Wege, nicht angekommen: " .. daneben .. erster)
end

