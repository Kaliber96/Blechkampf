-- Prüfungen für das Aussehen der Karten (Weltding, seit 22.12.). Läuft in tests/werkbank.sh mit (dort stehen M, D, Karten, Kampf, pruefe, karteBauen, aufraeumen bereit).
-- Festgehalten ist der Stand vom 22.12. VOR dem Umbau: Teile, Lichter, Zahl und Prüfsumme aller festen Körper (Form, Ort, Maße).
-- Ändert jemand die Körper mit Absicht (neue Deckung, andere Kartengröße), müssen Zahl und Prüfsumme hier neu eingetragen werden.
local VORHER: { [string]: { number } } = {
	["Werkhalle"] = { 1839, 9, 146, 689260185 },
	["Neonkreuzung"] = { 2017, 10, 157, 341645495 },
	["Tempelhof"] = { 1654, 10, 165, 849599898 },
	["Mondbasis"] = { 1863, 10, 179, 15584888 },
	["Gletscher"] = { 1607, 6, 157, 779721323 },
	["Wüstenfort"] = { 1256, 6, 153, 274988546 },
	["Lavagrube"] = { 1559, 10, 163, 900328526 },
	["Dachgarten"] = { 1867, 6, 141, 67799947 },
	["Containerhafen"] = { 1811, 5, 146, 233725768 },
	["Kirschgarten"] = { 1598, 9, 98, 616467819 },
	["Kristallhöhle"] = { 1597, 10, 176, 101701761 },
	["Turmarena"] = { 2157, 12, 188, 938144684 },
	["Polarstation"] = { 1559, 6, 153, 159842451 },
	["Schrottplatz"] = { 1934, 11, 178, 59424964 },
	["Großstadt"] = { 3428, 21, 348, 921831795 },
	["Neon-Distrikt"] = { 3772, 19, 348, 686002123 },
	["Tempelruinen"] = { 2926, 27, 342, 77406053 },
	["Frostfestung"] = { 2987, 12, 356, 447509894 },
	["Vulkankrater"] = { 3063, 25, 304, 823940919 },
	["Atomsiedlung"] = { 1600, 11, 168, 630286815 },
	["Raketenfeld"] = { 2099, 49, 2781, 342323520 }, -- (seit R-4.12 ohne die Tücher der Wäscheleine; feste Körper neu seit R-4.7: große Karte mit Gräben, Tunnel, Räumen und Kaufplätzen)
}
-- (Wüstenfort: 1069 plus das Häuserpaar, das seit R-2.5 dort steht.)
-- Bauteile am Morgen des 22.12., bevor Horizont und Bodenleben dazukamen (Paket 6). Daraus folgt der Haushalt: je Karte höchstens ein Viertel mehr, nie über 4.200.
local HEUTE: { [string]: number } = {
	["Werkhalle"] = 1362, ["Neonkreuzung"] = 1559, ["Tempelhof"] = 1300, ["Mondbasis"] = 1184, ["Gletscher"] = 1282, ["Wüstenfort"] = 1190, ["Lavagrube"] = 1252,
	["Dachgarten"] = 1273, ["Containerhafen"] = 1465, ["Kirschgarten"] = 1611, ["Kristallhöhle"] = 1301, ["Turmarena"] = 1607, ["Polarstation"] = 1251, ["Schrottplatz"] = 1424,
	["Großstadt"] = 3140, ["Neon-Distrikt"] = 3147, ["Tempelruinen"] = 2567, ["Frostfestung"] = 2904, ["Vulkankrater"] = 2662, ["Atomsiedlung"] = 1409, ["Raketenfeld"] = 2055,
}
local LAMPENMAX = 12
local DETAILMAX = 2600 -- seit R-2.0: dazu so viele Teile der Details (server/Detail.luau) je Karte; mit ihnen in Studio gemessen: 60 Bilder je Sekunde
local RAUMTEILE, RAUMTEILE_GROSS, RAUMLAMPEN, RAUMLAMPEN_GROSS = 450, 750, 8, 12 -- die eingerichteten Räume hinter den Fenstern (server/Raum.luau) haben ihren eigenen Haushalt
local DETAIL = false -- true: lange Fehlerlisten zeigen
local SUMMEN = false -- true: Zahl und Prüfsumme der festen Körper ausgeben (zum Eintragen in VORHER)
do
	local koerperAnders, zuViele, lichtZuViel, schatten, leuchtGross, imWeg, ungleich = {}, {}, {}, {}, {}, {}, {}
	local rein, flackert, leer, staffel, matten, efeuZahl, kahl, einerlei = {}, {}, {}, {}, {}, 0, {}, {}
	local summeVor, summeNach, flachPaare, raumSumme = 0, 0, 0, 0
	local kante, kronen, ecken, gleichhoch = {}, 0, 0, 0
	local langAlle, langEnde = 0, 0
	local KRONE: { [string]: boolean } = { Kopfleiste = true, Gesims = true, Ziegelkante = true, Schneekante = true }
	local gesicht: { [string]: { [string]: boolean } } = {} -- Welt → Namen der Zierteile
	local function f2(x: number): string return string.format("%.2f", x) end
	-- Namen, die nur in den Gruppen am Mauerfuß vorkommen (Weltding, GRUPPE)
	local BODENLEBEN: { [string]: boolean } = {}
	for _, n in { "Halm", "Farnwedel", "Stiel", "Bluete", "Stein", "Bambus", "Bambusblatt", "Mooskissen", "Blumentopf", "Topfbusch", "Topfbluete", "Sandwehe", "Kaktus", "Kaktusarm", "Kaktuskopf", "Wirbel", "Rippe", "Schneeverwehung", "Eissplitter",
		"Obsidian", "Glutstein", "Aschewehe", "Pilzstiel", "Pilzhut", "Kristallspross", "Hoehlenmoos", "Staubwehe", "Schlauch", "Tauring", "Treibholz", "Muellsack", "Sackzipfel", "Dose", "Pappkarton", "Pappdeckel", "Ziegelbrocken", "Altrohr" } do BODENLEBEN[n] = true end
	-- Ausdehnung in Weltachsen
	local function box(t: any): (any, number, number, number)
		local cf, g = t.CFrame, t.Size
		if t:FindFirstChildOfClass("SpecialMesh") then -- fertige Formen (shared/Form.luau) sind rundlich: Gedreht werden sie nicht breiter, wie es ein Kasten würde
			local function halb(a: number, b: number, c: number): number return math.sqrt((a * g.X) ^ 2 + (b * g.Y) ^ 2 + (c * g.Z) ^ 2) / 2 end
			return cf.p, halb(cf.r.X, cf.u.X, cf.b.X), halb(cf.r.Y, cf.u.Y, cf.b.Y), halb(cf.r.Z, cf.u.Z, cf.b.Z)
		end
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
	-- Schneidet ein Teil (Kasten, Keil; Walzen als Kasten; Kugeln genau) den Raum über dem Spielfeld bis zur Mauerkrone? Trennachsen-Verfahren, auch für schräg stehende Berge genau
	local V = M.Vector3.new
	local WELTACHSEN = { V(1, 0, 0), V(0, 1, 0), V(0, 0, 1) }
	local function ragtRein(t: any, halbX: number, halbZ: number): boolean
		local cf, g = t.CFrame, t.Size
		local m, h = cf.p, V(halbX, 6.8, halbZ) -- Raum: 0,4 bis 14 Studs hoch
		local ab = V(m.X, m.Y - 7.2, m.Z)
		if t.Shape == M.Enum.PartType.Ball then
			local d = V(math.max(0, math.abs(ab.X) - h.X), math.max(0, math.abs(ab.Y) - h.Y), math.max(0, math.abs(ab.Z) - h.Z))
			return d.Magnitude < math.min(g.X, g.Y, g.Z) / 2
		end
		local kanten = { cf.r, cf.u, cf.b }
		local ecken = {}
		for _, sx in { -1, 1 } do
			for _, sy in { -1, 1 } do
				for _, sz in { -1, 1 } do
					if not (t.Shape == M.Enum.PartType.Wedge and sy == 1 and sz == -1) then table.insert(ecken, ab + cf.r * (sx * g.X / 2) + cf.u * (sy * g.Y / 2) + cf.b * (sz * g.Z / 2)) end
				end
			end
		end
		local achsen = { WELTACHSEN[1], WELTACHSEN[2], WELTACHSEN[3], cf.r, cf.u, cf.b }
		if t.Shape == M.Enum.PartType.Wedge then
			table.insert(kanten, cf.u * g.Y + cf.b * g.Z)
			table.insert(achsen, cf.u * g.Z - cf.b * g.Y)
		end
		for _, a in WELTACHSEN do
			for _, b in kanten do table.insert(achsen, a:Cross(b)) end
		end
		for _, a in achsen do
			if a.Magnitude > 1e-4 then
				local r = math.abs(a.X) * h.X + math.abs(a.Y) * h.Y + math.abs(a.Z) * h.Z
				local lo, hi = 1e9, -1e9
				for _, e in ecken do
					local d = e:Dot(a)
					lo, hi = math.min(lo, d), math.max(hi, d)
				end
				if lo > r or hi < -r then return false end
			end
		end
		return true
	end
	-- Grundfläche eines liegenden Teils: Mitte, halbe Maße, Richtung; nil, wenn es nicht flach liegt
	local function flachlage(t: any): any
		local cf, g = t.CFrame, t.Size
		local p, _, hy = box(t)
		local top = p.Y + hy
		if top < 0.02 or top > 0.3 or (t.Transparency or 0) > 0 then return nil end
		if math.abs(cf.u.Y) > 0.9999 then return { x = p.X, z = p.Z, a = g.X / 2, b = g.Z / 2, ax = cf.r.X, az = cf.r.Z, top = top, t = t } end
		if math.abs(cf.r.Y) > 0.9999 then return { x = p.X, z = p.Z, a = g.Y / 2, b = g.Z / 2, ax = cf.u.X, az = cf.u.Z, top = top, t = t, rund = t.Shape == M.Enum.PartType.Cylinder } end
		return nil
	end
	local function ueberlappt(p: any, q: any): boolean
		local dx, dz = q.x - p.x, q.z - p.z
		if p.rund and q.rund then return math.sqrt(dx * dx + dz * dz) < p.a + q.a - 0.05 end
		if p.rund ~= q.rund and (p.rund or q.rund) then
			local r, k = if p.rund then p else q, if p.rund then q else p -- runde Scheibe r, Rechteck k
			local ex, ez = r.x - k.x, r.z - k.z
			local u, v = math.max(0, math.abs(ex * k.ax + ez * k.az) - k.a), math.max(0, math.abs(ez * k.ax - ex * k.az) - k.b)
			return math.sqrt(u * u + v * v) < r.a - 0.05
		end
		local k, s = math.abs(p.ax * q.ax + p.az * q.az), math.abs(p.ax * q.az - p.az * q.ax)
		local E = 0.05
		return math.abs(dx * p.ax + dz * p.az) < p.a + q.a * k + q.b * s - E and math.abs(dz * p.ax - dx * p.az) < p.b + q.a * s + q.b * k - E
			and math.abs(dx * q.ax + dz * q.az) < q.a + p.a * k + p.b * s - E and math.abs(dz * q.ax - dx * q.az) < q.b + p.a * s + p.b * k - E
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
	local Ho = holen("server/Horizont")
	local ineinander, insgesamtIneinander, rand, randText, durchwuchs = {}, 0, {}, {}, {}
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
		local raumTeile, raumLichter = 0, 0
		local innenTeile, innenLichter = 0, 0 -- die begehbaren Häuser (server/Innen.luau) haben ihren eigenen Haushalt: je Haus 84 Teile (20 davon feste Wände) und eine Lampe
		local function koerperZeile(t: any, trefferDurch: boolean?): string
			local p, x, y, z = box(t)
			return table.concat({ tostring(t._p.Shape or "Block"), tostring(t.CanCollide ~= false), tostring(t.CanQuery ~= false and not trefferDurch), f2(p.X), f2(p.Y), f2(p.Z), f2(x * 2), f2(y * 2), f2(z * 2) }, ",")
		end
		-- Die unsichtbaren Sperren über der Mauer stehen im Ordner „Effekte“, damit Schüsse hindurchfliegen (server/Karten.luau): Fest sind sie trotzdem
		local effekte = workspace:FindFirstChild("Effekte")
		for _, t in if effekte then effekte:GetChildren() else {} do
			if t.Name == "Sperre" then table.insert(koerper, koerperZeile(t, true)) end
		end
		for _, t in Karten.ordner:GetDescendants() do
			if t.ClassName == "PointLight" then
				if t.Name == "Innenlampe" then innenLichter += 1 elseif t.Name == "Raumlampe" or t.Name == "Flackerlicht" then raumLichter += 1 else lichter += 1 end
				if t.Shadows ~= false then table.insert(schatten, a.n) end
			elseif t:IsA("BasePart") and t.Name ~= "Huelle" then -- Hüllen sind unsichtbar, sie haben eigene Prüfungen und ein eigenes Budget (huellen.test.luau)
				if t.Name == "Innen" or t.Name == "Innenwand" or (t.Parent and t.Parent.Name == "Innenraum") then innenTeile += 1 elseif t.Name == "Raum" or t.Name == "RaumHuelle" then raumTeile += 1 elseif not istDetail[t] then teile += 1 end
				table.insert(alle, t)
				if t.CanCollide ~= false or t.CanQuery ~= false then
					local p, x, y, z = box(t)
					table.insert(koerper, koerperZeile(t, t.Name == "Sperre")) -- ohne den Ordner „Effekte“ stehen die Sperren doch bei der Karte
					if t.CanCollide ~= false and t.Name ~= "Boden" and t.Name ~= "Sperre" then table.insert(feste, { p.X - x, p.X + x, p.Y - y, p.Y + y, p.Z - z, p.Z + z, if t.Shape == M.Enum.PartType.Cylinder and math.abs(t.CFrame.r.Y) > 0.99 then x else nil }) end
				end
			end
		end
		-- 1. feste Körper genau wie vorher (seit R-2.7 sind auf jeder Karte ein, auf großen Karten zwei Häuserpaare offene Hallen)
		if SUMMEN then print(string.format("SUMME %s %d %d", a.n, #koerper, summe(koerper))) end
		if a.n ~= "Kirschgarten" and (#koerper ~= alt[3] or summe(koerper) ~= alt[4]) then table.insert(koerperAnders, a.n) end
		-- 2. Teile: höchstens ein Viertel mehr als heute, nie über 4.200
		--    (große Karten seit R-2.5: überall gleich viele Häuser, deshalb bis 3.600 – Großstadt und Neon-Distrikt liegen schon länger darüber)
		if teile > math.min(4200, math.max(HEUTE[a.n] * 1.25, if a.big then 3600 else 0)) then table.insert(zuViele, a.n .. " " .. HEUTE[a.n] .. " → " .. teile) end
		if raumTeile > (if a.big then RAUMTEILE_GROSS else RAUMTEILE) then table.insert(zuViele, a.n .. " Räume " .. raumTeile) end
		raumSumme += raumTeile
		if innenTeile > 84 * #(a.innen or {}) then table.insert(zuViele, a.n .. " begehbare Häuser " .. innenTeile) end
		if innenLichter ~= #(a.innen or {}) then table.insert(lichtZuViel, a.n .. " begehbare Häuser " .. innenLichter) end
		summeVor += HEUTE[a.n]
		summeNach += teile
		-- 3. Lichter: am Tag keine neuen, nachts höchstens 12
		if lichter > alt[2] + (if nacht then LAMPENMAX else 0) then table.insert(lichtZuViel, a.n .. " " .. alt[2] .. " → " .. lichter) end
		if raumLichter > (if a.big then RAUMLAMPEN_GROSS else RAUMLAMPEN) then table.insert(lichtZuViel, a.n .. " Räume " .. raumLichter) end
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
				local drin = math.abs(p.X) < a.w / 2 + 0.3 and math.abs(p.Z) < a.h / 2 + 0.3
				-- was hinter der Mauer steht, bleibt dort (erst über der Mauerkrone dürfen Äste herüberhängen)
				if not drin and ragtRein(t, a.w / 2 - 1.5, a.h / 2 - 1.5) then table.insert(rein, string.format("%s: %s bei %.0f/%.0f", a.n, t.Name, p.X, p.Z)) end
				if drin then
					gesicht[a.th][t.Name] = true
					if t.Shape == M.Enum.PartType.Ball and p.Y < 0 then -- Wehe oder Polster: nur die Kuppe schaut aus dem Boden
						local r = t.Size.X / 2
						x = math.sqrt(math.max(0, r * r - p.Y * p.Y))
						z = x
					end
					-- winzige Zierde (Kiesel, Laub, Blütenblätter) bis Knöchelhöhe darf überall liegen
					local winzig = p.Y + y <= 0.5 and math.max(x, z) <= 0.65
					if p.Y + y > 0.201 and p.Y - y < 5.5 and not winzig then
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
		-- 5b. Nichts Flaches flackert: Wo sich zwei liegende Flächen überdecken und verschieden aussehen, liegt die eine mindestens 0,03 Studs höher
		do
			local flache = {}
			for _, t in alle do
				local f = flachlage(t)
				if f then table.insert(flache, f) end
			end
			for j = 1, #flache do
				for k = j + 1, #flache do
					local p, q = flache[j], flache[k]
					if (p.t.Material ~= q.t.Material or p.t.Color:ToHex() ~= q.t.Color:ToHex()) and ueberlappt(p, q) then
						flachPaare += 1
						if math.abs(p.top - q.top) < 0.0295 then table.insert(flackert, string.format("%s: %s %.3f / %s %.3f bei %.0f/%.0f", a.n, p.t.Name, p.top, q.t.Name, q.top, p.x, p.z)) end
					end
				end
			end
		end
		-- 5b3. Auch senkrecht flackert nichts, was ineinander steckt: Marktkarren (Tuch, Kasten, Rad), Eisbogen, Kristalle am Mauerfuß
		for _, gruppe in { { Markise = true, Kiste = true, Rad = true }, { Eisbogen = true }, { Kristall = true } } :: { { [string]: boolean } } do
			local l = {}
			for _, t in alle do if gruppe[t.Name] then table.insert(l, t) end end
			for j, p in l do
				for k = j + 1, #l do
					local q = l[k]
					local d = q.Position - p.Position
					if p.Color:ToHex() == q.Color:ToHex() or d.Magnitude > (p.Size.Magnitude + q.Size.Magnitude) / 2 then continue end
					for _, x in { "X", "Z" } do
						for _, y in { "X", "Z" } do
							local n = if x == "X" then p.CFrame.RightVector else p.CFrame.LookVector
							local m = if y == "X" then q.CFrame.RightVector else q.CFrame.LookVector
							if math.abs(n:Dot(m)) < 0.9999 or math.abs(math.abs(d:Dot(n)) - math.abs(p.Size[x] - q.Size[y]) / 2) > 0.01 then continue end
							-- Punkte der kleineren Fläche, die auch auf der größeren liegen
							local kl, gr, kx = p, q, x
							if p.Size.Magnitude > q.Size.Magnitude then kl, gr, kx = q, p, y end
							local breit, auf = if kx == "X" then kl.Size.Z else kl.Size.X, 0
							for u = -2, 2 do
								for v = -2, 2 do
									local o = gr.CFrame:PointToObjectSpace((kl.CFrame * (if kx == "X" then M.CFrame.new(0, v / 5 * kl.Size.Y, u / 5 * breit) else M.CFrame.new(u / 5 * breit, v / 5 * kl.Size.Y, 0))).Position)
									if math.abs(o.X) < gr.Size.X / 2 + 0.01 and math.abs(o.Y) < gr.Size.Y / 2 and math.abs(o.Z) < gr.Size.Z / 2 + 0.01 then auf += 1 end
								end
							end
							if auf / 25 * breit * kl.Size.Y > 0.2 then table.insert(flackert, string.format("%s: Seiten von %s und %s bei %.0f/%.0f/%.0f", a.n, p.Name, q.Name, kl.Position.X, kl.Position.Y, kl.Position.Z)) end
						end
					end
				end
			end
		end
		-- 5b2. Mauerkronen flackern nicht: Kein Leistenring endet auf derselben Höhe wie die Wand, um die er läuft, und wo sich zwei Leisten verschiedener Wände überdecken, meist auch nicht
		do
			local waende, leisten = {}, {}
			for _, t in alle do
				local p, x, y, z = box(t)
				if t.Name == "Wand" then table.insert(waende, { p.X, p.Z, x, z, p.Y + y }) end
				if KRONE[t.Name] then table.insert(leisten, { p.X, p.Z, x, z, p.Y + y }) end
			end
			for _, l in leisten do
				kronen += 1
				for _, w in waende do
					if math.abs(l[1] - w[1]) < 0.01 and math.abs(l[2] - w[2]) < 0.01 and l[3] > w[3] and l[4] > w[4] and math.abs(l[5] - w[5]) < 0.02 then table.insert(kante, string.format("%s: Krone %.2f bei %.0f/%.0f", a.n, l[5], l[1], l[2])) end
				end
			end
			for j = 1, #leisten do
				for k = j + 1, #leisten do
					local p, q = leisten[j], leisten[k]
					if math.abs(p[1] - q[1]) < p[3] + q[3] - 0.05 and math.abs(p[2] - q[2]) < p[4] + q[4] - 0.05 then
						ecken += 1
						if math.abs(p[5] - q[5]) < 0.02 then gleichhoch += 1 end
					end
				end
			end
		end
		-- 5c. Horizont: Aus der Mitte sieht man in jeder von 12 Richtungen etwas über der Mauer, und die Landschaft hat drei Tiefen (nah, mittel, fern)
		do
			local richtung, tiefe = {}, { 0, 0, 0 }
			for _, t in Karten.ordner:FindFirstChild("Zierde"):GetDescendants() do
				if t:IsA("BasePart") and (t.Transparency or 0) < 1 and t.Name ~= "Gelaende" and t.Name ~= "Vogel" and t.Name ~= "Vogelfluegel" then
					local p, x, y, z = box(t)
					local hinter = math.max(math.abs(p.X) - a.w / 2, math.abs(p.Z) - a.h / 2)
					local r = math.sqrt(p.X * p.X + p.Z * p.Z)
					if hinter > 6 and r > 1 and p.Y + y < 400 then
						local mauer = r * math.min(a.w / 2 / math.max(1e-6, math.abs(p.X)), a.h / 2 / math.max(1e-6, math.abs(p.Z)))
						local oben = if t.Shape == M.Enum.PartType.Ball then p.Y + t.Size.X / 2 else p.Y + y
						if (oben - 5) / r > (14.8 - 5) / mauer then
							tiefe[if hinter < 70 then 1 elseif hinter < 170 then 2 else 3] += 1
							local breit = math.atan2(math.min(math.max(x, z), oben), r)
							local w = math.atan2(p.Z, p.X)
							for _, d in { -breit, -breit / 2, 0, breit / 2, breit } do richtung[math.floor((w + d) / (math.pi * 2) * 12) % 12] = true end
						end
					end
				end
			end
			local n = 0
			for _ in richtung do n += 1 end
			if n < 12 then table.insert(leer, a.n .. " " .. n .. " von 12") end
			if math.min(tiefe[1], tiefe[2], tiefe[3]) < 4 then table.insert(staffel, a.n .. " nah " .. tiefe[1] .. ", mittel " .. tiefe[2] .. ", fern " .. tiefe[3]) end
		end
		-- 5d. Bewuchs ist nie eine gerade Matte und liegt an: Jede Laubplatte ist schräg gedreht (oder rund, oder ein Blattschopf), Efeu ragt höchstens 0,42 Studs aus Wand
		--     oder Kiste; an einer Säule steht auch die äußerste Ecke höchstens 0,6 Studs von der Rundung ab
		do
			local efeu, rund = 0, 0
			for _, t in alle do
				if t.Name == "Ranke" and math.max(t.Size.X, t.Size.Y) > 1.5 then table.insert(matten, a.n .. ": rechteckige Matte") end
				if t.Name == "Efeu" then
					efeu += 1
					local schief = math.abs(t.CFrame.r.Y)
					if t.Shape == M.Enum.PartType.Ball or t.Shape == M.Enum.PartType.Cylinder or t:FindFirstChildOfClass("SpecialMesh") or (schief > 0.15 and schief < 0.988) then rund += 1 end
					local p, x, _, z = box(t)
					local an = math.max(math.abs(p.X) + x - a.w / 2, math.abs(p.Z) + z - a.h / 2) > -0.42 or math.max(math.abs(p.X) - a.w / 2, math.abs(p.Z) - a.h / 2) > -0.42
					for _, b in feste do
						if an then break end
						if b[7] then -- Säule: jede Ecke der Platte messen
							local mx, mz = (b[1] + b[2]) / 2, (b[5] + b[6]) / 2
							if math.max(math.abs(p.X - mx), math.abs(p.Z - mz)) < b[7] + 1 then
								local weit = 0
								if t:FindFirstChildOfClass("SpecialMesh") then weit = math.sqrt((p.X - mx) ^ 2 + (p.Z - mz) ^ 2) + math.min(x, z) else
									for _, sx in { -0.5, 0.5 } do
										for _, sy in { -0.5, 0.5 } do
											for _, sz in { -0.5, 0.5 } do
												local e = t.CFrame * M.Vector3.new(t.Size.X * sx, t.Size.Y * sy, t.Size.Z * sz)
												weit = math.max(weit, math.sqrt((e.X - mx) ^ 2 + (e.Z - mz) ^ 2))
											end
										end
									end
								end
								an = weit < b[7] + 0.6
							end
						end
						an = an or (p.X - x > b[1] - 0.42 and p.X + x < b[2] + 0.42 and p.Z > b[5] - 0.42 and p.Z < b[6] + 0.42) or (p.Z - z > b[5] - 0.42 and p.Z + z < b[6] + 0.42 and p.X > b[1] - 0.42 and p.X < b[2] + 0.42)
					end
					if not an then table.insert(matten, string.format("%s: Efeu steht ab bei %.0f/%.0f", a.n, p.X, p.Z)) end
				end
			end
			efeuZahl += efeu
			if rund < efeu then table.insert(matten, a.n .. ": nur " .. rund .. " von " .. efeu .. " Platten rund oder schräg") end
			if (a.th == "temple" or a.th == "roof") and efeu < 80 then table.insert(matten, a.n .. ": nur " .. efeu .. " Polster") end
		end
		-- 5e. Bodenleben: genug davon auf jeder Karte; an langen Wänden im Feld (ab 16 Studs) sammelt es sich an den Enden, statt gleichmäßig verteilt zu sein; auch in den Ecken der Karte wächst oder liegt etwas
		do
			local n, eck = 0, {}
			for _, t in alle do
				if BODENLEBEN[t.Name] then
					local soviel = if t.Name == "Halm" or t.Name == "Farnwedel" then 3 else 1 -- ein fertiges Büschel zeigt so viel wie früher drei Halme oder Wedel
					n += soviel
					local p = t.CFrame.p
					if a.w / 2 - math.abs(p.X) < 7 and a.h / 2 - math.abs(p.Z) < 7 then eck[(if p.X < 0 then 0 else 2) + (if p.Z < 0 then 0 else 1)] = true end
					for _, b in feste do
						if b[3] < 1 and b[1] > -a.w / 2 and b[2] < a.w / 2 and b[5] > -a.h / 2 and b[6] < a.h / 2 then
							local lx, lz = b[2] - b[1], b[6] - b[5]
							local u = nil
							if lx >= 16 and p.X > b[1] and p.X < b[2] and math.min(math.abs(p.Z - b[5]), math.abs(p.Z - b[6])) < 1.8 then u = (p.X - b[1]) / lx end
							if lz >= 16 and p.Z > b[5] and p.Z < b[6] and math.min(math.abs(p.X - b[1]), math.abs(p.X - b[2])) < 1.8 then u = (p.Z - b[5]) / lz end
							if u then
								langAlle += soviel
								if math.min(u, 1 - u) < 0.2 then langEnde += soviel end
								break
							end
						end
					end
				end
			end
			local besetzt = 0
			for _ in eck do besetzt += 1 end
			if not a.feld and (n < 45 or besetzt < 3) then table.insert(kahl, a.n .. " " .. n .. " Teile, " .. besetzt .. " Ecken") end
		end
		-- 5f. Keine zwei Kisten gleichen sich genau: leicht andere Farbe je Stück
		do
			local farben, kisten, zahl = {}, 0, 0
			for _, t in alle do
				if t.Name == "Kiste" then
					kisten += 1
					if not farben[t.Color:ToHex()] then
						farben[t.Color:ToHex()] = true
						zahl += 1
					end
				end
			end
			if kisten >= 8 and zahl < kisten * 0.5 then table.insert(einerlei, a.n .. " " .. zahl .. " Farben für " .. kisten) end
		end
		-- 5e. (seit R-2.5) Zwei gleich hohe Körper liegen nie ineinander – ihre Oberseiten flackerten gegeneinander. Kein Baum wächst durch eine Tribüne.
		--     Große Karten: Kein Teil wurde an den Rand gequetscht (rechts und unten kleben nicht mehr Teile als links und oben).
		do
			local ps = a.parts
			for j = 1, #ps do
				for k = j + 1, #ps do
					local p, q = ps[j], ps[k]
					local u, v = math.min(p[1] + p[3], q[1] + q[3]) - math.max(p[1], q[1]), math.min(p[2] + p[4], q[2] + q[4]) - math.max(p[2], q[2])
					if u > 0.05 and v > 0.05 and math.abs(p[6] - q[6]) < 0.02 and p[5] < q[6] and q[5] < p[6] then
						insgesamtIneinander += 1
						table.insert(ineinander, string.format("%s bei %.0f/%.0f", a.n, p[1] - a.w / 2, p[2] - a.h / 2))
					end
				end
			end
			if a.big then
				local lo, ru = 0, 0
				for _, p in ps do
					if p[1] < 0.3 then lo += 1 end
					if p[2] < 0.3 then lo += 1 end
					if p[1] + p[3] > a.w - 0.3 then ru += 1 end
					if p[2] + p[4] > a.h - 0.3 then ru += 1 end
				end
				table.insert(randText, a.n .. " " .. lo .. "/" .. ru)
				if ru > lo + 3 then table.insert(rand, a.n .. " " .. lo .. "/" .. ru) end
			end
			local reihe, lang = Ho.tribuenen(a.w, a.rk)
			for _, t in alle do
				if not istDetail[t] and not string.find(t.Name, "uegel") and not string.find(t.Name, "berg") and (t.Material == M.Enum.Material.LeafyGrass or t.Material == M.Enum.Material.Grass or t.Name == "Schnee" or t.Material == M.Enum.Material.Wood) then
					local p, x, y, z = box(t)
					local hinten = math.abs(p.Z) - a.h / 2
					if hinten + z > 2 and hinten - z < 10.5 and p.Y + y > 15.5 and p.Y - y < 26 and hinten > 0 then
						for _, tx in reihe do
							if math.abs(p.X - tx) < lang / 2 + x - 0.5 then
								table.insert(durchwuchs, a.n .. ": " .. t.Name)
								break
							end
						end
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
		return if #l == 0 then "keine" else #l .. ": " .. table.concat(l, ", ", 1, math.min(if DETAIL then 40 else 4, #l))
	end
	pruefe("Karten: feste Körper (Form, Ort, Maße) auf 19 Karten und dem Raketenfeld genau wie vor dem Umbau", #koerperAnders == 0, "anders: " .. text(koerperAnders))
	pruefe("Karten: Teile je Karte höchstens ein Viertel mehr als vor Horizont und Bodenleben (große Karten bis 3.600), nie über 4.200", #zuViele == 0, "zusammen " .. summeVor .. " → " .. summeNach .. ", dazu " .. raumSumme .. " in den Räumen; zu viele: " .. text(zuViele))
	pruefe("Karten: Details bringen höchstens " .. DETAILMAX .. " Teile je Karte dazu", detailMeist > 0 and detailMeist <= DETAILMAX, detailMeist .. " (" .. detailWo .. ")")
	pruefe("Karten: am Tag keine neuen Lichter, nachts höchstens 12 mehr, keins wirft Schatten", #lichtZuViel == 0 and #schatten == 0, "zu viele: " .. text(lichtZuViel))
	pruefe("Karten: keine freie Leuchtfläche über 3 × 3 Studs", #leuchtGross == 0, text(leuchtGross))
	pruefe("Karten: Zierde steht nie frei im Weg (liegt an, ist flach oder hängt hoch)", #imWeg == 0, text(imWeg))
	pruefe("Karten: nichts von draußen ragt unter der Mauerkrone ins Spielfeld (Berge, Hügel, Häuser, Bäume genau gerechnet)", #rein == 0, text(rein))
	pruefe("Karten: nichts Flaches am Boden flackert (überdeckende Flächen mindestens 0,03 Studs auseinander)", #flackert == 0 and flachPaare > 1000, flachPaare .. " Paare, zu dicht: " .. text(flackert))
	pruefe("Karten: Mauerkronen flackern nicht (die Kopfleiste liegt über der Wand, Nachbarwände in anderer Höhe)", #kante == 0 and kronen > 300 and gleichhoch < ecken * 0.2, kronen .. " Leisten, " .. gleichhoch .. " von " .. ecken .. " Ecken gleich hoch; " .. text(kante))
	pruefe("Karten: Horizont – in jeder der 12 Richtungen steht etwas über der Mauer, gestaffelt in nah, mittel und fern", #leer == 0 and #staffel == 0, "Lücken: " .. text(leer) .. "; Staffelung fehlt: " .. text(staffel))
	pruefe("Karten: Bewuchs aus runden oder schräg gedrehten Laubstücken statt gerader Matten, liegt an Wand und Kiste an (höchstens 0,42 Studs davor)", #matten == 0 and efeuZahl > 600, efeuZahl .. " Polster; " .. text(matten))
	-- 60 statt 100: Bis R-4.1 zählten 36 Blechrippen der Container mit, weil sie auch „Rippe“ heißen. Sie sind durch Sicken ersetzt (BildRost.luau); der Bewuchs selbst ist gleich
	pruefe("Karten: Bodenleben auf jeder Karte, an langen Wänden vor allem an den Enden statt gleichmäßig verteilt", #kahl == 0 and langAlle > 60 and langEnde > langAlle * 0.6, langEnde .. " von " .. langAlle .. " an den Enden; zu kahl: " .. text(kahl))
	pruefe("Karten: jede Kiste hat ihren eigenen Farbton (mindestens die Hälfte verschieden)", #einerlei == 0, text(einerlei))
	pruefe("Karten: keine zwei gleich hohen Körper liegen ineinander (sonst flackern ihre Oberseiten)", #ineinander == 0, text(ineinander))
	pruefe("Große Karten: rechts und unten kleben nicht mehr Teile am Rand als links und oben", #rand == 0 and #randText >= 5, table.concat(randText, ", "))
	pruefe("Karten: kein Baum wächst durch eine Tribüne", #durchwuchs == 0, text(durchwuchs))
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

-- Offene Hallen auf allen anderen Karten (R-2.7): Mitte frei und erreichbar, durch das Schießfenster geht ein Strahl, darunter nicht, und Bots laufen hinein und hinaus
do
	local ohne, zu, blind, wege, daneben, erster = {}, {}, {}, 0, 0, ""
	for nr = 1, #D.KARTEN do
		local name = D.KARTEN[nr].n
		if name ~= "Kirschgarten" then
			karteBauen(name)
			local m = Karten.aktuell
			local hallen = {}
			for _, p in m.parts do
				if p[7] == "hallendach" then table.insert(hallen, p) end
			end
			if #hallen ~= (if m.big then 4 else 2) then table.insert(ohne, name .. " " .. #hallen) end
			for h, p in hallen do
				local mitte = M.Vector3.new(p[1] + p[3] / 2 - m.w / 2, 3.2, p[2] + p[4] / 2 - m.h / 2)
				if not (Karten.frei(mitte.X, mitte.Z, 1.5) and Karten.erreichbar(mitte.X, mitte.Z)) then table.insert(zu, name) end
				-- Fenster in beiden kurzen Seiten: in Augenhöhe frei, an der Brüstung nicht
				local laengs = if p[3] >= p[4] then M.Vector3.new(1, 0, 0) else M.Vector3.new(0, 0, 1)
				local halb = math.max(p[3], p[4]) / 2
				for _, s in { -1, 1 } do
					local par = Karten.strahlKarte()
					local oben = M.workspace:Raycast(M.Vector3.new(mitte.X, 4.5, mitte.Z), laengs * (s * (halb + 0.6)), par)
					local unten = M.workspace:Raycast(M.Vector3.new(mitte.X, 1.5, mitte.Z), laengs * (s * (halb + 0.6)), par)
					if oben or not unten then table.insert(blind, name) end
				end
				if h <= 2 then
					for w = 1, 2 do
						local aussen = Karten.startpunkt()
						for _ = 1, 100 do
							local d = (aussen - mitte).Magnitude
							if d > 20 and d < 70 then break end
							aussen = Karten.startpunkt()
						end
						local start, ziel = aussen, mitte
						if w == 2 then start, ziel = mitte, aussen end
						wege += 1
						local k = Kampf.neu({ name = "B", bot = true, stufe = "normal", botWaffe = 2 })
						k.ups = {}
						Kampf.aufstellen(k, start)
						Kampf.botPlan = function() return { wp = ziel } end
						M.lauf(16)
						local q = k.wurzel.Position
						local rest = M.Vector3.new(q.X - ziel.X, 0, q.Z - ziel.Z).Magnitude
						if rest > 3 then
							daneben += 1
							if erster == "" then erster = string.format(" – %s von %.0f/%.0f nach %.0f/%.0f: noch %.1f Studs", name, start.X, start.Z, ziel.X, ziel.Z, rest) end
						end
						aufraeumen()
					end
				end
			end
		end
	end
	pruefe("Offene Hallen: zwei auf jeder normalen, vier auf jeder großen Karte, die Mitte ist frei und erreichbar", #ohne == 0 and #zu == 0, table.concat(ohne, ", ") .. " " .. table.concat(zu, ", "))
	pruefe("Offene Hallen: Durch die Fenster der kurzen Seiten kann man schießen, die Brüstung schützt", #blind == 0, table.concat(blind, ", "))
	pruefe("Offene Hallen: Bots laufen hinein und wieder hinaus (höchstens 16 s)", wege == 76 and daneben == 0, wege .. " Wege, nicht angekommen: " .. daneben .. erster)
end

-- Mauerwerk (Schummel-Schutz, R-2.9): Kein Ort, an dem ein ehrlicher Roboter stehen kann, gilt als „in der Wand“ – auch nicht dicht an der Wand
-- und mitten in den offenen Hallen. Die Mitte jedes festen Hauses schon.
do
	local FA, DTw = holen("server/Fassade"), holen("server/Detail")
	local dahinter, geraeumt = {}, 0
	local falsch, durch, orte, haeuser, schweben = {}, {}, 0, 0, {}
	for nr = 1, #D.KARTEN do
		local name = D.KARTEN[nr].n
		karteBauen(name)
		local m = Karten.aktuell
		for _ = 1, 60 do
			orte += 1
			local s = Karten.startpunkt()
			if Karten.imMauerwerk(M.Vector3.new(s.X, 3, s.Z)) then table.insert(falsch, name) end
		end
		for _, p in m.parts do
			local mx, mz = p[1] + p[3] / 2 - m.w / 2, p[2] + p[4] / 2 - m.h / 2
			local y = (p[5] + p[6]) / 2
			if p[7] == "hallendach" then
				orte += 1
				if Karten.imMauerwerk(M.Vector3.new(mx, 3, mz)) then table.insert(falsch, name .. " (Halle)") end
			end
			if p[6] - p[5] > 2 and math.min(p[3], p[4]) > 2.5 then
				haeuser += 1
				if not Karten.imMauerwerk(M.Vector3.new(mx, y, mz)) then table.insert(durch, name) end
			end
			-- dicht an der Wand: die Mitte des schmalsten Roboters bleibt 0,5 davor
			if p[5] == 0 then
				orte += 1
				local dicht = M.Vector3.new(mx, 3, mz + p[4] / 2 + 0.5)
				local anders = false
				for _, q in m.parts do
					if q ~= p and dicht.X + m.w / 2 > q[1] and dicht.X + m.w / 2 < q[1] + q[3] and dicht.Z + m.h / 2 > q[2] and dicht.Z + m.h / 2 < q[2] + q[4] then anders = true end
				end
				-- (steht dort eine Hülle – Automat, Rohr –, kommt niemand hin)
				if not anders and dicht.Z < m.h / 2 and Karten.imMauerwerk(dicht) and not holen("server/Huelle").darin(m.formen, dicht) then table.insert(falsch, name .. " (dicht davor)") end
			end
		end
		if not (Karten.imMauerwerk(M.Vector3.new(m.w / 2 + 3, 3, 0)) and Karten.imMauerwerk(M.Vector3.new(0, 3, -m.h / 2 - 3))) then table.insert(durch, name .. " (Außenmauer)") end
		for _, s in FA.stellen do
			if s.steht and s.von > 0 then table.insert(schweben, name) end
		end
		-- Kein alter Wandschmuck (Tafel, Papierwand, Eisplatte …) schaut hinter einem neuen Bild hervor
		geraeumt += DTw.stand.dahinter
		for _, t in Karten.ordner:GetDescendants() do
			if not DTw.WEICHT[t.Name] or not t:IsA("BasePart") then continue end
			for _, s in FA.stellen do
				local o = s.b:PointToObjectSpace(t.Position)
				if math.abs(o.Z) < 0.5 and math.abs(o.X) < s.breit / 2 and o.Y > s.von and o.Y < s.bis then table.insert(dahinter, name .. ": " .. t.Name) end
			end
		end
	end
	pruefe("Mauerwerk: Freie Orte, offene Hallen und der Platz dicht vor jeder Wand gelten nie als Wand", #falsch == 0, orte .. " Orte" .. (if #falsch > 0 then ", falsch: " .. table.concat(falsch, ", ", 1, math.min(8, #falsch)) else ""))
	pruefe("Mauerwerk: Die Mitte jedes festen Hauses und alles hinter der Außenmauer gilt als Wand", #durch == 0 and haeuser > 200, haeuser .. " Häuser" .. (if #durch > 0 then ", durchlässig: " .. table.concat(durch, ", ", 1, math.min(8, #durch)) else ""))
	pruefe("Fassaden: Hinter keinem Bild steckt noch alter Wandschmuck", #dahinter == 0 and geraeumt > 300, geraeumt .. " Teile weggeräumt" .. (if #dahinter > 0 then ", noch da: " .. table.concat(dahinter, ", ", 1, math.min(6, #dahinter)) else ""))
	pruefe("Fassaden: Rohre, Ketten und Tore stehen immer auf dem Boden, keines hängt in der Luft", #schweben == 0, table.concat(schweben, ", "))
end

-- Ferne in Bewegung (Fernleben.luau): Vögel kreisen, Windräder drehen sich – nur ab „Mittel“, höchstens 18 Teile je Bild, nichts bleibt hängen, wenn die Karte geht
do
	local Fern, Lei = holen("client/Fernleben"), holen("client/Leistung")
	Fern.start()
	local stufe0 = Lei.stufe
	local meiste, fehler, bewegtOrte, still = 0, "", 0, true
	for _, name in { "Containerhafen", "Tempelhof", "Kirschgarten", "Werkhalle" } do
		karteBauen(name)
		Lei.stufe = 3
		local ordner = Karten.ordner:FindFirstChild("Zierde"):FindFirstChild("Fern")
		local vorher = {}
		for _, t in ordner:GetChildren() do vorher[t] = t.CFrame.p end
		M.lauf(1.3)
		meiste = math.max(meiste, Fern.bewegt)
		local soll = #ordner:GetChildren()
		if Fern.bewegt ~= soll then fehler ..= " " .. name .. ": " .. Fern.bewegt .. " von " .. soll .. " bewegt;" end
		for t, p in vorher do
			local q = t.CFrame.p
			if (q - p).Magnitude > 0.5 then bewegtOrte += 1 else fehler ..= " " .. name .. ": " .. t.Name .. " steht;" end
			-- Vögel bleiben über Kopfhöhe und dem Spielfeld, Windräder an ihrer Nabe
			if t.Name ~= "Windfluegel" and (q.Y < 24 or (q - p).Magnitude > 30) then fehler ..= " " .. name .. ": Vogel bei Höhe " .. math.floor(q.Y) .. ";" end
			if t.Name == "Windfluegel" and math.abs(q.Y - 58) > 14 then fehler ..= " Windflügel ab;" end
		end
		Lei.stufe = 1
		M.lauf(0.2)
		if Fern.bewegt ~= 0 then still = false end
	end
	Lei.stufe = stufe0
	pruefe("Ferne: Vögel kreisen und Windräder drehen sich, höchstens 18 Teile je Bild, auf „Niedrig“ keines", fehler == "" and meiste > 8 and meiste <= 18 and bewegtOrte > 30 and still, "höchstens " .. meiste .. " je Bild, " .. bewegtOrte .. " Teile bewegt" .. fehler)
end
