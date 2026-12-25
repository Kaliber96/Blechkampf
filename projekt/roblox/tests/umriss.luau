-- Zeichnet einen Roboter Strahl für Strahl in ein kleines Bild (Parallelsicht, ohne Roblox) – für die Prüfung „jeder Skin sieht anders aus“ (roboter.test.luau).
-- Gleiche Augen für alle: Form (Quader, Kugel, Ei, Walze, Keil, Kegel), Maßstab und Versatz der Netze, Durchsicht, Leuchten. Keine Stoffmuster, keine Teilchen.
local Umriss = {}
do
	local NETZ_KEGEL = "1033714"
	-- Teile einer Figur einlesen: art, Mitte, Achsen, halbe Maße, Farbe, Durchsicht
	function Umriss.lesen(wurzel: any): { any }
		local l = {}
		for _, p in wurzel:GetDescendants() do
			if not p:IsA("BasePart") then continue end
			local t = p.Transparency or 0
			if t >= 0.97 then continue end
			local cf, g = p.CFrame, p.Size
			local gx, gy, gz = g.X, g.Y, g.Z
			local ox, oy, oz = 0, 0, 0
			local form = tostring(p.Shape or "")
			local art = if p.ClassName == "WedgePart" or string.find(form, "Wedge", 1, true) then "w" elseif string.find(form, "Cylinder", 1, true) then "z" elseif string.find(form, "Ball", 1, true) then "k" else "q"
			if art == "z" then gy = math.min(gy, gz) gz = gy end
			for _, m in p:GetChildren() do
				if m.ClassName == "SpecialMesh" then
					local mt = tostring(m.MeshType)
					local sc, of = m.Scale, m.Offset
					if string.find(mt, "FileMesh", 1, true) then
						art = if string.find(tostring(m.MeshId), NETZ_KEGEL, 1, true) then "c" else "k" -- diese Netze füllen ihr Teil aus (Form.luau)
					else
						art = if string.find(mt, "Sphere", 1, true) then "k" elseif string.find(mt, "Cylinder", 1, true) then "z" elseif string.find(mt, "Wedge", 1, true) then "w" else "q"
						gx, gy, gz = g.X * (if sc then sc.X else 1), g.Y * (if sc then sc.Y else 1), g.Z * (if sc then sc.Z else 1)
					end
					if of and art ~= "c" then ox, oy, oz = of.X, of.Y, of.Z end
				end
			end
			local r, u, b, m = cf.r, cf.u, cf.b, cf.p
			local mat = tostring(p.Material)
			local c = p.Color
			table.insert(l, {
				art = art, x = m.X + r.X * ox + u.X * oy + b.X * oz, y = m.Y + r.Y * ox + u.Y * oy + b.Y * oz, z = m.Z + r.Z * ox + u.Z * oy + b.Z * oz,
				rx = r.X, ry = r.Y, rz = r.Z, ux = u.X, uy = u.Y, uz = u.Z, bx = b.X, by = b.Y, bz = b.Z, a = gx / 2, b = gy / 2, c = gz / 2,
				cr = c.R, cg = c.G, cb = c.B, t = t, neon = string.find(mat, "Neon", 1, true) ~= nil, metall = string.find(mat, "Metal", 1, true) ~= nil or string.find(mat, "Foil", 1, true) ~= nil or string.find(mat, "Diamond", 1, true) ~= nil,
				glanz = p.Reflectance or 0, feld = string.find(mat, "ForceField", 1, true) ~= nil,
			})
		end
		return l
	end
	-- Blick auf die Figur: w = Winkel (0 = von vorn, π = von hinten), neig = von oben. hoch = halbe Bildhöhe in Studs um die Höhe my
	-- Gibt zurück: b × h Bildpunkte mit Tiefe (1e9 = leer) und Farbe (0 bis 1, drei je Punkt)
	function Umriss.malen(l: { any }, w: number, neig: number, b: number, h: number, hoch: number, my: number, licht: boolean?): (buffer, buffer)
		local cn, sn = math.cos(neig), math.sin(neig)
		local fx, fy, fz = math.sin(w) * cn, -sn, math.cos(w) * cn
		local rx, rz = -math.cos(w), math.sin(w)
		local ux, uy, uz = -(rz * fy), rz * fx - rx * fz, rx * fy -- oben = rechts × vor
		if uy < 0 then ux, uy, uz = -ux, -uy, -uz end
		local tief, bild = buffer.create(b * h * 4), buffer.create(b * h * 12)
		buffer.fill(tief, 0, 0)
		local LEER = 1e9
		for i = 0, b * h - 1 do buffer.writef32(tief, i * 4, LEER) end
		local px = 2 * hoch / h -- Studs je Bildpunkt
		local lx, ly, lz = 0.42, 0.72, -0.55
		if not licht then lx, ly, lz = 0, 1, 0 end
		local sqrt, abs, max, min, floor, ceil = math.sqrt, math.abs, math.max, math.min, math.floor, math.ceil
		local function teil(p: any, zweiter: boolean)
			local dx, dy, dz = p.x, p.y - my, p.z
			local mx, mh = dx * rx + dz * rz, dx * ux + dy * uy + dz * uz
			local mt = dx * fx + dy * fy + dz * fz
			local a, bb, c = p.a, p.b, p.c
			-- Achsen des Teils in Bildrichtungen: rechts, oben, vor
			local r1, r2, r3 = p.rx * rx + p.rz * rz, p.ux * rx + p.uz * rz, p.bx * rx + p.bz * rz
			local u1, u2, u3 = p.rx * ux + p.ry * uy + p.rz * uz, p.ux * ux + p.uy * uy + p.uz * uz, p.bx * ux + p.by * uy + p.bz * uz
			local f1, f2, f3 = p.rx * fx + p.ry * fy + p.rz * fz, p.ux * fx + p.uy * fy + p.uz * fz, p.bx * fx + p.by * fy + p.bz * fz
			local ex, ey = abs(r1) * a + abs(r2) * bb + abs(r3) * c, abs(u1) * a + abs(u2) * bb + abs(u3) * c
			local x0, x1 = max(0, floor((mx - ex) / px + b / 2)), min(b - 1, ceil((mx + ex) / px + b / 2))
			local y0, y1 = max(0, floor(h / 2 - (mh + ey) / px)), min(h - 1, ceil(h / 2 - (mh - ey) / px))
			local art, durch = p.art, p.t
			for y = y0, y1 do
				local vy = (h / 2 - y - 0.5) * px - mh
				for x = x0, x1 do
					local vx = (x + 0.5 - b / 2) * px - mx
					-- Strahl im Raum des Teils
					local o1, o2, o3 = r1 * vx + u1 * vy, r2 * vx + u2 * vy, r3 * vx + u3 * vy
					local t, n1, n2, n3 = nil :: number?, 0, 0, 0
					if art == "k" then
						local q1, q2, q3, d1, d2, d3 = o1 / a, o2 / bb, o3 / c, f1 / a, f2 / bb, f3 / c
						local A, B, C = d1 * d1 + d2 * d2 + d3 * d3, q1 * d1 + q2 * d2 + q3 * d3, q1 * q1 + q2 * q2 + q3 * q3 - 1
						local D = B * B - A * C
						if D >= 0 then
							local s = (-B - sqrt(D)) / A
							t = s
							n1, n2, n3 = (q1 + d1 * s) / a, (q2 + d2 * s) / bb, (q3 + d3 * s) / c
						end
					elseif art == "z" or art == "c" then
						local rein, raus = -1e9, 1e9
						local h1, h2, h3 = 0, 0, 0
						local A, B, C
						local achse, dachse, halb
						if art == "z" then
							local q2, q3, d2, d3 = o2 / bb, o3 / c, f2 / bb, f3 / c
							A, B, C = d2 * d2 + d3 * d3, q2 * d2 + q3 * d3, q2 * q2 + q3 * q3 - 1
							achse, dachse, halb = o1, f1, a
						else
							-- Kegel: Spitze oben bei +b, Radius unten 1
							local q1, q3, d1, d3 = o1 / a, o3 / c, f1 / a, f3 / c
							local k, dk = (bb - o2) / (2 * bb), -f2 / (2 * bb)
							A, B, C = d1 * d1 + d3 * d3 - dk * dk, q1 * d1 + q3 * d3 - k * dk, q1 * q1 + q3 * q3 - k * k
							achse, dachse, halb = o2, f2, bb
						end
						local ok = true
						if abs(dachse) < 1e-9 then
							if abs(achse) > halb then ok = false end
						else
							local s0, s1 = (-halb - achse) / dachse, (halb - achse) / dachse
							if s0 > s1 then s0, s1 = s1, s0 end
							rein, raus = s0, s1
							if art == "z" then h1 = if dachse > 0 then -1 else 1 else h2 = if dachse > 0 then -1 else 1 end
						end
						if ok then
							if abs(A) < 1e-9 then
								if C > 0 then ok = false end
							else
								local D = B * B - A * C
								if D < 0 then
									if A > 0 then ok = false end
								else
									local w0 = sqrt(D)
									local s0, s1 = (-B - w0) / A, (-B + w0) / A
									if A > 0 then
										if s0 > rein then
											rein = s0
											if art == "z" then
												h1, h2, h3 = 0, (o2 + f2 * s0) / (bb * bb), (o3 + f3 * s0) / (c * c)
											else
												h1, h2, h3 = (o1 + f1 * s0) / (a * a), (bb - o2 - f2 * s0) / (4 * bb * bb), (o3 + f3 * s0) / (c * c)
											end
										end
										raus = min(raus, s1)
									else -- steiler Blick in den Kegel: innen ist vor dem ersten oder hinter dem zweiten Schnitt; es zählt der Doppelkegel-Ast mit k > 0
										if s0 > s1 then s0, s1 = s1, s0 end
										if f2 < 0 then rein = max(rein, s1) else raus = min(raus, s0) end
									end
								end
							end
						end
						if ok and rein <= raus then t, n1, n2, n3 = rein, h1, h2, h3 end
					else
						local rein, raus = -1e9, 1e9
						local ok = true
						-- Quader: drei Plattenpaare
						if abs(f1) < 1e-9 then if abs(o1) > a then ok = false end else
							local s0, s1 = (-a - o1) / f1, (a - o1) / f1
							if s0 > s1 then s0, s1 = s1, s0 end
							if s0 > rein then rein, n1, n2, n3 = s0, (if f1 > 0 then -1 else 1), 0, 0 end
							raus = min(raus, s1)
						end
						if abs(f2) < 1e-9 then if abs(o2) > bb then ok = false end else
							local s0, s1 = (-bb - o2) / f2, (bb - o2) / f2
							if s0 > s1 then s0, s1 = s1, s0 end
							if s0 > rein then rein, n1, n2, n3 = s0, 0, (if f2 > 0 then -1 else 1), 0 end
							raus = min(raus, s1)
						end
						if abs(f3) < 1e-9 then if abs(o3) > c then ok = false end else
							local s0, s1 = (-c - o3) / f3, (c - o3) / f3
							if s0 > s1 then s0, s1 = s1, s0 end
							if s0 > rein then rein, n1, n2, n3 = s0, 0, 0, (if f3 > 0 then -1 else 1) end
							raus = min(raus, s1)
						end
						if art == "w" and ok then -- Keil: nur unter der Schräge von vorn unten nach hinten oben
							local q, dq = o2 * c - o3 * bb, f2 * c - f3 * bb
							if abs(dq) < 1e-9 then
								if q > 0 then ok = false end
							elseif dq < 0 then
								if -q / dq > rein then rein, n1, n2, n3 = -q / dq, 0, c, -bb end
							else
								raus = min(raus, -q / dq)
							end
						end
						if ok and rein <= raus then t = rein end
					end
					if t then
						local z = mt + t
						local i = y * b + x
						if z < buffer.readf32(tief, i * 4) - (if zweiter then 0.002 else 0) then
							local k = 1
							local nl = sqrt(n1 * n1 + n2 * n2 + n3 * n3)
							local cr, cg, cb = p.cr, p.cg, p.cb
							if licht and nl > 0 then
								n1, n2, n3 = n1 / nl, n2 / nl, n3 / nl
								if p.neon then
									cr, cg, cb = cr * 0.88 + 0.12, cg * 0.88 + 0.12, cb * 0.88 + 0.12
								else
									-- Licht kommt von links oben hinter der Kamera
									local s = n1 * (r1 * -0.42 + u1 * 0.74 - f1 * 0.52) + n2 * (r2 * -0.42 + u2 * 0.74 - f2 * 0.52) + n3 * (r3 * -0.42 + u3 * 0.74 - f3 * 0.52)
									k = 0.46 + 0.6 * max(0, s)
									cr, cg, cb = cr * k, cg * k, cb * k
									if p.metall then
										local s2 = n1 * (r1 * -0.24 + u1 * 0.42 - f1 * 0.87) + n2 * (r2 * -0.24 + u2 * 0.42 - f2 * 0.87) + n3 * (r3 * -0.24 + u3 * 0.42 - f3 * 0.87)
										local g = max(0, s2) ^ 26 * 0.4
										cr, cg, cb = cr + g, cg + g, cb + g
									end
									local e = p.glanz * 0.6
									cr, cg, cb = cr * (1 - e) + 0.8 * e, cg * (1 - e) + 0.86 * e, cb * (1 - e) + 0.94 * e
								end
							end
							local j = i * 12
							if zweiter then
								local d = if p.feld then 0.88 else durch
								buffer.writef32(bild, j, buffer.readf32(bild, j) * d + cr * (1 - d))
								buffer.writef32(bild, j + 4, buffer.readf32(bild, j + 4) * d + cg * (1 - d))
								buffer.writef32(bild, j + 8, buffer.readf32(bild, j + 8) * d + cb * (1 - d))
								if d < 0.55 then buffer.writef32(tief, i * 4, z) end
							else
								buffer.writef32(tief, i * 4, z)
								buffer.writef32(bild, j, cr) buffer.writef32(bild, j + 4, cg) buffer.writef32(bild, j + 8, cb)
							end
						end
					end
				end
			end
			p.tiefe = mt
		end
		local spaeter = {}
		for _, p in l do
			if p.a > 1e-6 and p.b > 1e-6 and p.c > 1e-6 then
				if p.t > 0.02 or p.feld then
					p.tiefe = (p.x) * fx + (p.y - my) * fy + p.z * fz
					table.insert(spaeter, p)
				else
					teil(p, false)
				end
			end
		end
		table.sort(spaeter, function(p, q) return p.tiefe > q.tiefe end)
		for _, p in spaeter do teil(p, true) end
		return tief, bild
	end
	-- Abstand zweier Schattenbilder: Anteil der Punkte, die nur einer von beiden bedeckt (0 = gleicher Umriss, 1 = nichts gemeinsam);
	-- dazu der mittlere Farbabstand auf der Fläche beider (leer gegen bedeckt zählt voll)
	function Umriss.abstand(a: any, b: any, n: number): (number, number)
		local nur, beide, farbe = 0, 0, 0
		for i = 0, n - 1 do
			local x, y = buffer.readf32(a[1], i * 4) < 1e8, buffer.readf32(b[1], i * 4) < 1e8
			if x and y then
				beide += 1
				local j = i * 12
				local r, g, q = buffer.readf32(a[2], j) - buffer.readf32(b[2], j), buffer.readf32(a[2], j + 4) - buffer.readf32(b[2], j + 4), buffer.readf32(a[2], j + 8) - buffer.readf32(b[2], j + 8)
				farbe += math.sqrt((r * r + g * g + q * q) / 3)
			elseif x or y then
				nur += 1
				farbe += 1
			end
		end
		local alle = math.max(1, nur + beide)
		return nur / alle, farbe / alle
	end
end
