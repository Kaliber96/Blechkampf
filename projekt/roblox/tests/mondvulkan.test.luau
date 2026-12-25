-- ===== Blutmond und Vulkan =====
-- Beide Auren laufen hier Bild für Bild (60 je Sekunde) über zwei ganze Runden. Gemessen wird nur, was am Ende in der Welt steht (Lage, Helligkeit, Teilchen), nicht, wie es gerechnet ist.
local Bau, AB, AuraBau, Zi = holen("shared/Bau"), holen("shared/AuraBild"), holen("shared/AuraBau"), holen("shared/Zier")
local V3, CFr = M.Vector3.new, M.CFrame
local gut, schlecht = 0, 0
local function pruefe(was: string, ok: boolean, mehr: any?)
	if ok then gut += 1 else schlecht += 1 end
	print((if ok then "  ✓ " else "  ✗ ") .. was .. (if mehr ~= nil and mehr ~= "" then "  (" .. tostring(mehr) .. ")" else ""))
end
local function liste(l: { string }): string
	return if #l == 0 then "" else #l .. "-mal: " .. table.concat(l, "; ", 1, math.min(4, #l))
end
local STUFE = { "Niedrig", "Mittel", "Hoch" }
local METH = M.meta.METH
local BILDER = 60
local cam = workspace.CurrentCamera
cam.CFrame = CFr.lookAt(V3(0, 6, -16), V3(0, 2.5, 0))
local function nummer(name: string): number
	for i, x in Zi.AUREN do if x.n == name then return i end end
	error("Aura fehlt: " .. name)
end
local function roboter(nr: number): any
	local f = Bau.roboter({ name = "T", farbe = M.Color3.new(1, 0, 0), akzent = M.Color3.new(0, 1, 0), arm = M.Color3.new(0, 0, 1), waffe = 1, skin = 1, aura = nr })
	f.PrimaryPart.CFrame = CFr.new(0, AB.FUSS, 0)
	f.Parent = workspace
	return f
end
local gross: ({ any }, { string }) -> (), verdeckt: (any, number, { any }, { any }, any?) -> number
-- Wert eines Verlaufs an der Stelle z (0 … 1)
local function stelle(s: any, z: number): number
	if type(s) == "number" then return s end
	local a = s.a[1]
	if type(a) == "number" then return a + ((s.a[2] or a) - a) * math.clamp(z, 0, 1) end
	local v = a[1]
	for _, k in a do
		if z <= k.a[1] then
			local d = k.a[1] - v.a[1]
			return if d <= 0 then k.a[2] else v.a[2] + (k.a[2] - v.a[2]) * (z - v.a[1]) / d
		end
		v = k
	end
	return v.a[2]
end
-- Kürzester Weg zwischen zwei Winkeln
local function drehung(a: number, b: number): number return math.abs((a - b + math.pi) % (2 * math.pi) - math.pi) end
-- Wie viel des Mondes liegt im Schatten? Zwei gleich große Scheiben, d = Abstand der Mitten in Halbmessern
local function bedeckt(d: number): number
	if d >= 2 then return 0 end
	return (2 * math.acos(d / 2) - d / 2 * math.sqrt(4 - d * d)) / math.pi
end

-- Der Schattenverlauf bekommt jeden Ort nur, wenn sich etwas ändert: Er steht als Offset am Verlauf, der sich im Lauf der Runde bewegt
type Flaeche = { g: any, we: any, breit: number, schatten: { any } }
-- Zieht die Aura an, malt sie fertig und lässt sie anlaufen; zurück: Figur, Aura, Zeichnungen, Bänder, Gruppen aus Teilen, Strahlen
local function anziehen(name: string, stufe: number): any
	local nr = nummer(name)
	local f = roboter(nr)
	local a = AB.anziehen(f, nr, stufe)
	assert(a, name .. " baut sich nicht auf")
	local n = 0
	repeat
		a.bild(n * 0.001, 0.001, 0)
		n += 1
	until a.offen() == 0 or n > 6000
	assert(a.offen() == 0, name .. ": nicht fertig gemalt")
	local x = { f = f, a = a, flaechen = {} :: { Flaeche }, baender = {}, huebe = {}, strahlen = {}, teile = #a.ordner:GetDescendants() }
	local gruppe = {}
	for _, k in a.ordner:GetDescendants() do
		local c = k.ClassName
		if c == "SurfaceGui" then
			local verlaeufe = {}
			for _, v in k:GetDescendants() do if v.ClassName == "UIGradient" and string.find(tostring(v.Type), "Radial") then table.insert(verlaeufe, v) end end
			table.insert(x.flaechen, { g = k, we = k.Parent:FindFirstChildOfClass("Weld"), breit = k.Parent.Size.X, schatten = verlaeufe })
		elseif c == "Trail" then
			-- Der helle Kern eines Bandes hängt an denselben Punkten und zählt nicht noch einmal
			local neu = true
			for _, b in x.baender do if b.Attachment0 == k.Attachment0 then neu = false end end
			if neu then table.insert(x.baender, k) end
		elseif c == "Motor6D" then
			gruppe[k.Parent] = { m = k, l = {} }
			table.insert(x.huebe, gruppe[k.Parent])
		elseif c == "Beam" then table.insert(x.strahlen, k) end
	end
	for _, p in a.ordner:GetChildren() do
		local we = p:FindFirstChildOfClass("Weld")
		if we and gruppe[we.Part0] then table.insert(gruppe[we.Part0].l, p) end
	end
	return x
end
-- Nimmt „runden“ ganze Runden auf und eine halbe Sekunde dazu. Jedes Bild: s = Sekunden in der Runde, je Schicht Lage und Helligkeit, Teilchenstöße
local function aufnehmen(x: any, RUNDE: number, runden: number): any
	local a = x.a
	local ab = math.ceil(600 / RUNDE) * RUNDE
	local emit, leer = METH.Emit, METH.Clear
	local stoesse: { any } = {}
	local neu: { [any]: boolean } = {} -- Schweife, die in diesem Bild neu anfangen: Von dort zieht sich kein Strich
	METH.Clear = function(s: any, ...)
		neu[s] = true
		return leer(s, ...)
	end
	METH.Emit = function(s: any, n: number)
		local an = s.Parent
		table.insert(stoesse, { e = s, n = n, p = if an.ClassName == "Attachment" then an.Position else V3(0, 0, 0) })
	end
	for i = -2 * BILDER, 0 do a.bild(ab + i / BILDER, 1 / BILDER, 0) end
	local filme = {}
	local leben: { any } = {} -- Teilchen aus Stößen, die noch in der Luft sind (längste Lebensdauer)
	for i = 1, math.floor(RUNDE * runden * BILDER + 0.5) + 30 do
		stoesse = {}
		table.clear(neu)
		local t = ab + i / BILDER
		a.bild(t, 1 / BILDER, 0)
		local b = { t = t - ab, s = (t - ab) % RUNDE, r = math.floor((t - ab) / RUNDE + 1e-9), fl = {}, bd = {}, hb = {}, st = {}, stoesse = stoesse, boden = 0, lebend = 0 }
		for j, q in x.flaechen do
			local c = q.we.C0
			local ort = c.Position
			local an = q.g.Enabled ~= false
			b.fl[j] = { an = an, x = ort.X, y = ort.Y + AB.FUSS, z = ort.Z, w = math.atan2(c.RightVector.Z, c.RightVector.X), flach = c.UpVector.Y > 0.98, hell = q.g.Brightness }
			if an and q.breit > 3 then b.boden += q.g.Brightness * q.breit * q.breit end
		end
		for j, k in x.baender do b.bd[j] = { an = k.Brightness > 0.05, neu = neu[k] == true, p = (k.Attachment0.Position + k.Attachment1.Position) / 2 } end
		for j, h in x.huebe do b.hb[j] = { an = h.l[1] ~= nil and h.l[1].Transparency < 0.95, p = (h.m.Transform or CFr.new()).Position } end
		for j, k in x.strahlen do b.st[j] = { an = k.Enabled ~= false and k.Brightness > 0.05, p = k.Attachment1.Position } end
		for _, z in stoesse do table.insert(leben, { bis = t + z.e.Lifetime.a[2], n = z.n }) end
		for z = #leben, 1, -1 do
			if leben[z].bis <= t then table.remove(leben, z) else b.lebend += leben[z].n end
		end
		filme[i] = b
	end
	METH.Emit, METH.Clear = emit, leer
	return filme
end
-- Größter Schritt von Bild zu Bild, solange etwas zu sehen ist; naht = nur am Übergang zur nächsten Runde
local function schritte(film: { any }, art: string, naht: boolean): (number, string)
	local weit, wo = 0, ""
	for i = 2, #film do
		if naht and film[i].r == film[i - 1].r then continue end
		for j, q in film[i][art] do
			local v = film[i - 1][art][j]
			if not (q.an and v.an) or q.neu then continue end
			local d = if q.p then (q.p - v.p).Magnitude else math.sqrt((q.x - v.x) ^ 2 + (q.y - v.y) ^ 2 + (q.z - v.z) ^ 2)
			if q.w then d = math.max(d, if q.flach then drehung(q.w, v.w) * 3 else 0) end -- am Rand eines großen Kreises
			if d > weit then weit, wo = d, string.format("%s %d bei %.2f s", art, j, film[i].s) end
		end
	end
	return weit, wo
end
local function mittel(film: { any }, von: number, bis: number, was: (any) -> number): number
	local s, n = 0, 0
	for _, b in film do if b.s >= von and b.s < bis then s += was(b) n += 1 end end
	return if n > 0 then s / n else 0
end
local function boden(b: any): number return b.boden end
local function grenzen(name: string, x: any, film: { any }, stufe: number, teile: { number }, l: { string }, zahl: { string })
	local meist = 0
	for _, b in film do meist = math.max(meist, b.lebend) end
	meist = math.floor(meist + x.a.teilchen + 0.5)
	if x.teile > teile[stufe] or x.a.schichten > AB.SCHICHTEN[stufe] or meist > AB.TEILCHEN[stufe] then
		table.insert(l, string.format("%s: %d Bauteile (höchstens %d), %d Schichten, %d Teilchen (höchstens %d)", STUFE[stufe], x.teile, teile[stufe], x.a.schichten, meist, AB.TEILCHEN[stufe]))
	end
	table.insert(zahl, string.format("%d/%d/%d", x.teile, x.a.schichten, meist))
end

-- ---------- Was steht da groß herum, und was liegt über dem Mond? ----------
-- Alles, was groß über dem Boden steht: Bauteile (einzeln oder als Gruppe an einem Gelenk). l = { p = Teil, cf = Lage, durch = Durchsichtigkeit, g = Gruppe }, Höhe 0 = Sohlen
local HOCH = 0.6
function gross(l: { any }, wohin: { string })
	local hoelle: { [any]: any } = {}
	for _, x in l do
		if x.durch > 0.9 then continue end
		local g, cf = x.p.Size / 2, x.cf
		local a, b, c = cf.RightVector * g.X, cf.UpVector * g.Y, cf.LookVector * g.Z
		local e = V3(math.abs(a.X) + math.abs(b.X) + math.abs(c.X), math.abs(a.Y) + math.abs(b.Y) + math.abs(c.Y), math.abs(a.Z) + math.abs(b.Z) + math.abs(c.Z))
		if cf.Position.Y + e.Y < HOCH then continue end -- liegt am Boden
		local h = hoelle[x.g or x.p]
		if not h then
			h = { u = cf.Position - e, o = cf.Position + e }
			hoelle[x.g or x.p] = h
		end
		local u, o = cf.Position - e, cf.Position + e
		h.u = V3(math.min(h.u.X, u.X), math.min(h.u.Y, u.Y), math.min(h.u.Z, u.Z))
		h.o = V3(math.max(h.o.X, o.X), math.max(h.o.Y, o.Y), math.max(h.o.Z, o.Z))
	end
	for _, h in hoelle do
		local d = h.o - h.u
		local m = { d.X, d.Y, d.Z }
		table.sort(m)
		if m[2] > 2 then table.insert(wohin, string.format("Bauteile %.1f mal %.1f Studs, bis %.1f hoch", m[3], m[2], h.o.Y)) end
	end
end
-- Dasselbe in der Spielwelt, dazu breite Strahlen, große deckende Teilchen und Schilder
local function stehtGross(x: any, wohin: { string }): { any }
	local l = {}
	for _, p in x.a.ordner:GetChildren() do
		local we = p:FindFirstChildOfClass("Weld")
		if p.Name ~= "AuraTeil" or not we then continue end
		local m = we.Part0:FindFirstChildOfClass("Motor6D")
		table.insert(l, { p = p, cf = CFr.new(0, AB.FUSS, 0) * (if m then m.Transform or CFr.new() else CFr.new()) * we.C0, durch = p.Transparency, g = we.Part0 })
	end
	gross(l, wohin)
	for _, k in x.strahlen do
		local breit, dicht = math.max(k.Width0, k.Width1), 0
		for i = 0, 4 do dicht = math.max(dicht, 1 - stelle(k.Transparency, i / 4)) end
		if k.Enabled ~= false and k.Brightness > 0.05 and dicht > 0.1 and breit > 2 then table.insert(wohin, string.format("Strahl %.1f breit", breit)) end
	end
	for _, e in x.a.ordner:GetDescendants() do
		if e.ClassName == "BillboardGui" and math.max(e.Size.X.Scale, e.Size.Y.Scale) > 2.5 then table.insert(wohin, "großes Schild") end
		if e.ClassName ~= "ParticleEmitter" or string.find(tostring(e.Orientation or ""), "Perpendicular") then continue end
		for i = 1, 9 do
			if stelle(e.Size, i / 10) > 3 and stelle(e.Transparency, i / 10) < 0.6 then
				table.insert(wohin, string.format("Teilchen %.1f groß", stelle(e.Size, i / 10)))
				break
			end
		end
	end
	return l
end
-- Wie dicht deckt eine Zeichnung an einer Stelle (u, v: 0 … 1 von links oben)? Flächen mit Drehung, runden Ecken und Verlauf; Linien sind zu dünn
local function deckt(gui: any, u: number, v: number): number
	local frei = 1
	local px = gui.PixelsPerStud * gui.Parent.Size.X
	local function hinein(eltern: any)
		for _, k in eltern:GetChildren() do
			if not k:IsA("GuiObject") or k.Visible == false then continue end
			local s = k.Size
			if s.X.Scale >= 1 and s.Y.Scale >= 1 then
				if k.BackgroundTransparency ~= nil and k.BackgroundTransparency < 1 and k:IsA("Frame") then frei *= k.BackgroundTransparency end
				hinein(k)
				continue
			end
			local bild = k.ClassName == "ImageLabel"
			local dicht = 1 - (if bild then k.ImageTransparency or 0 else k.BackgroundTransparency or 0)
			if dicht <= 0.01 or s.X.Offset < 4 or s.Y.Offset < 4 then continue end
			local dx, dy, w = (u - k.Position.X.Scale) * px - k.Position.X.Offset, (v - k.Position.Y.Scale) * px - k.Position.Y.Offset, -math.rad(k.Rotation or 0)
			local x, y = dx * math.cos(w) - dy * math.sin(w), dx * math.sin(w) + dy * math.cos(w)
			local b, h = s.X.Offset / 2, s.Y.Offset / 2
			if math.abs(x) > b or math.abs(y) > h then continue end
			if bild then
				dicht *= math.max(0, 1 - math.sqrt((x / b) ^ 2 + (y / h) ^ 2)) -- weicher Fleck
			elseif k:FindFirstChildOfClass("UICorner") then
				local r = math.min(b, h)
				local ex, ey = math.max(0, math.abs(x) - (b - r)), math.max(0, math.abs(y) - (h - r))
				if ex * ex + ey * ey > r * r then continue end
			end
			local g = k:FindFirstChildOfClass("UIGradient")
			if g and g.Transparency then
				local z
				if string.find(tostring(g.Type), "Radial") then
					local o = g.Offset
					local mx, my = if o then o.X * 2 * b else 0, if o then o.Y * 2 * h else 0
					z = math.sqrt((x - mx) ^ 2 + (y - my) ^ 2) / math.max(b, h) / (g.Scale or 1)
				else
					local a = math.rad(g.Rotation or 0)
					z = 0.5 + (x * math.cos(a) + y * math.sin(a)) / (2 * (b * math.abs(math.cos(a)) + h * math.abs(math.sin(a))))
				end
				dicht *= 1 - stelle(g.Transparency, z)
			end
			frei *= 1 - dicht
		end
	end
	hinein(gui)
	return 1 - frei
end
-- Welcher Anteil des Mondes ist zugedeckt? Mitte und Halbmesser des Mondes; darüber = Zeichnungen, teile wie bei gross()
function verdeckt(mitte: any, halb: number, darueber: { any }, teile: { any }, selbst: any?): number
	local summe, n = 0, 0
	for ring = 0, 4 do
		for i = 1, math.max(1, ring * 6) do
			local a = i / math.max(1, ring * 6) * 2 * math.pi + ring
			local ort = mitte + V3(math.cos(a), 0, math.sin(a)) * (ring / 4.4 * halb)
			local frei = 1
			for _, q in darueber do
				local p = q.cf:PointToObjectSpace(ort)
				local u, v = 0.5 - p.Z / q.breit, 0.5 + p.X / q.breit
				if u > 0 and u < 1 and v > 0 and v < 1 then frei *= 1 - deckt(q.g, u, v) end
			end
			for _, x in teile do
				if x.p == selbst or x.durch > 0.95 or x.cf.Position.Y <= mitte.Y + 0.005 then continue end
				-- senkrecht über der Stelle: Punkt auf Höhe des Teils
				local p = x.cf:PointToObjectSpace(V3(ort.X, x.cf.Position.Y, ort.Z))
				local g = x.p.Size / 2
				if math.abs(p.X) <= g.X and math.abs(p.Y) <= g.Y and math.abs(p.Z) <= g.Z and not (string.find(tostring(x.p.Shape), "Cylinder") and p.Y * p.Y + p.Z * p.Z > g.Y * g.Y) then frei *= x.durch end
			end
			summe += 1 - frei
			n += 1
		end
	end
	return summe / n
end

-- ---------- Blutmond ----------
do
	local RUNDE = 11
	local steht, liegt, finster, licht, sprung, zuviel, zahl = {}, {}, {}, {}, {}, {}, {}
	local dunkelZeit, kranzMal, blitzMal, frei = 0, 1e9, 1e9, 1
	for stufe = 1, 3 do
		local wo = STUFE[stufe]
		local x = anziehen("Blutmond", stufe)
		local film = aufnehmen(x, RUNDE, 2)
		-- 1) Kein großes Bild steht, schaut zum Betrachter oder hängt in der Luft
		local hoch = 0
		for _, b in film do
			for j, q in b.fl do
				if x.flaechen[j].breit < 3 or not q.an then continue end
				hoch = math.max(hoch, if q.flach then q.y else 99)
			end
		end
		if hoch > 0.4 then table.insert(steht, wo .. ": großes Bild " .. (if hoch >= 99 then "steht aufrecht" else string.format("%.1f Studs hoch", hoch))) end
		-- … auch nicht aus Bauteilen, breiten Strahlen oder großen deckenden Teilchen
		do
			local emit, da = METH.Emit, {}
			METH.Emit = function() end
			for i = 1, RUNDE * 2 do
				x.a.bild(6600 + i / 2, 1 / 60, 0)
				if #da == 0 then stehtGross(x, da) end
			end
			METH.Emit = emit
			if #da > 0 then table.insert(steht, wo .. ": " .. da[1]) end
		end
		-- 2) Der Mond ist die Zeichnung, über die der Schatten zieht: Das ist die einzige mit einem Verlauf, der wandert
		local mond, v = nil :: any, nil :: any
		local nr = 0
		local emit = METH.Emit
		METH.Emit = function() end
		local vorher = {}
		for _, s in { 5.5, 6.5, 9 } do
			x.a.bild(6600 + s, 1 / 60, 0)
			for j, q in x.flaechen do
				for _, g in q.schatten do
					local o = g.Offset
					local jetzt = if o then { o.X, o.Y } else { 0, 0 }
					local alt = vorher[g]
					if alt and math.abs(alt[1] - jetzt[1]) + math.abs(alt[2] - jetzt[2]) > 0.05 then mond, v, nr = q, g, j end
					vorher[g] = jetzt
				end
			end
		end
		METH.Emit = emit
		if not mond then
			table.insert(liegt, wo .. ": keine Zeichnung mit wanderndem Schatten")
			table.insert(finster, wo .. ": keine Verfinsterung")
		else
			local tief, oben, aus, matt = 1e9, -1e9, 0, 1e9
			for _, b in film do
				local q = b.fl[nr]
				if not q.an or not q.flach or q.x * q.x + q.z * q.z > 0.04 then aus += 1 end
				tief, oben, matt = math.min(tief, q.y), math.max(oben, q.y), math.min(matt, q.hell)
			end
			-- Nichts Großes liegt darüber: zugedeckt ist, was höher liegt oder weiter oben gestapelt ist
			local zu = 0
			METH.Emit = function() end
			for i = 0, RUNDE do
				x.a.bild(6600 + i + 0.3, 1 / 60, 0)
				local hier, darueber = mond.we.C0, {}
				for _, q in x.flaechen do
					if q == mond or q.g.Enabled == false or q.we.C0.UpVector.Y < 0.9 or q.breit < 2 then continue end
					if q.we.C0.Position.Y > hier.Position.Y + 0.003 or (q.g.ZOffset or 0) > (mond.g.ZOffset or 0) then table.insert(darueber, { g = q.g, cf = q.we.C0, breit = q.breit }) end
				end
				local teile = {}
				for _, p in stehtGross(x, {}) do table.insert(teile, { p = p.p, cf = CFr.new(0, -AB.FUSS, 0) * p.cf, durch = p.durch }) end
				zu = math.max(zu, verdeckt(hier.Position, mond.breit / 2, darueber, teile))
			end
			METH.Emit = emit
			frei = math.min(frei, 1 - zu)
			-- Wer sich duckt, dessen Mitte sinkt um 1,2 Studs: Der Mond bleibt trotzdem am Boden
			x.a.bild(6601, 1 / 60, 1.2)
			local geduckt = mond.we.C0.Position.Y + AB.FUSS - 1.2
			x.a.bild(6601.1, 1 / 60, 0)
			if aus > 0 or tief < 0.03 or oben > 0.3 or math.abs(geduckt - oben) > 0.02 or mond.breit < 5 or mond.breit > 7.5 or matt < 0.6 or zu > 0.4 then
				table.insert(liegt, string.format("%s: %.1f breit, %.2f bis %.2f hoch, geduckt %.2f, %d Bilder fehlt er, Helligkeit ab %.2f, zu %d %% verdeckt", wo, mond.breit, tief, oben, geduckt, aus, matt, zu * 100))
			end
			-- 3) Verfinsterung: lange frei, dann zieht der Schatten in Ruhe darüber, deckt alles und geht auf der anderen Seite wieder; jede Runde aus einer anderen Richtung
			local dichte: { { number } }, richtung = { {}, {} }, {}
			METH.Emit = function() end
			for r = 0, 1 do
				for i = 1, RUNDE * 20 do
					x.a.bild(6600 + r * RUNDE + i / 20, 1 / 20, 0)
					local o, k = v.Offset, v.Parent
					local d = if k.Visible == false then 2 else 2 * math.sqrt(o.X * o.X + o.Y * o.Y)
					dichte[r + 1][i] = bedeckt(d)
					if not richtung[r + 1] and k.Visible ~= false and dichte[r + 1][i] > 0.1 then richtung[r + 1] = math.atan2(o.Y, o.X) end
				end
			end
			METH.Emit = emit
			local warum = ""
			for r, l in dichte do
				local frei, ganz, wandert, wechsel, steigt = 0, 0, 0, 0, false
				for i, d in l do
					if d < 0.02 then frei += 1 / 20 elseif d > 0.99 then ganz += 1 / 20 else wandert += 1 / 20 end
					local z = l[i - 1]
					if z and math.abs(d - z) > 0.004 and (d > z) ~= steigt then
						steigt = d > z
						wechsel += 1
					end
				end
				dunkelZeit = ganz
				if frei < 3 or ganz < 0.6 or ganz > 2.5 or wandert < 1.5 or wechsel ~= 2 or l[1] > 0.02 or l[#l] > 0.02 then
					warum = string.format("%s, Runde %d: %.1f s frei, %.1f s ganz dunkel, %.1f s dazwischen, %d Wechsel", wo, r, frei, ganz, wandert, wechsel)
				end
			end
			if warum == "" and not (richtung[1] and richtung[2] and drehung(richtung[1], richtung[2]) > 0.5) then warum = wo .. ": der Schatten kommt immer von derselben Seite" end
			if warum ~= "" then table.insert(finster, warum) end
		end
		-- 4) Der Feuerkranz am Boden lodert auf, während der Mond dunkel ist; kommt das Licht zurück, blitzt der Rand auf, und Funken fliegen – einmal je Runde (ab „Mittel“)
		if stufe >= 2 then
			local ruhig = mittel(film, 0.5, 4, boden)
			local lodert, blitz = mittel(film, 7, 8, boden) / ruhig, 0
			for _, b in film do if b.s > 8 and b.s < 9.5 then blitz = math.max(blitz, b.boden / ruhig) end end
			local je = { 0, 0 }
			for _, b in film do if #b.stoesse > 0 then je[math.min(2, b.r + 1)] += 1 end end
			kranzMal, blitzMal = math.min(kranzMal, lodert), math.min(blitzMal, blitz)
			if lodert < 1.1 or blitz < 1.7 or je[1] ~= 1 or je[2] ~= 1 then
				table.insert(licht, string.format("%s: finster %.2f-mal, Blitz %.2f-mal so hell wie in Ruhe, Funkenstöße %d und %d", wo, lodert, blitz, je[1], je[2]))
			end
		end
		-- 5) Nichts springt, auch nicht am Ende der Runde
		for _, z in { { "fl", 0.3 }, { "st", 0.4 } } :: { any } do
			local weit, was = schritte(film, z[1], false)
			if weit > z[2] then table.insert(sprung, string.format("%s: %.2f Studs, %s", wo, weit, was)) end
		end
		for i = 2, #film do
			if film[i].r ~= film[i - 1].r and math.abs(film[i].boden / film[i - 1].boden - 1) > 0.08 then table.insert(sprung, string.format("%s: Helligkeit springt am Ende der Runde von %.0f auf %.0f", wo, film[i - 1].boden, film[i].boden)) end
		end
		grenzen("Blutmond", x, film, stufe, { 450, 1250, 1700 }, zuviel, zahl)
		x.f:Destroy()
	end
	pruefe("Blutmond: Kein großes Bild, Bauteil oder breiter Strahl steht hinter oder schwebt über dem Roboter, auf jeder Grafikstufe", #steht == 0, liste(steht))
	pruefe("Blutmond: Der Mond liegt groß, hell und mittig am Boden unter den Füßen, auch wenn man sich duckt, und nichts deckt ihn zu", #liegt == 0, if #liegt > 0 then liste(liegt) else string.format("mindestens %d %% frei", frei * 100))
	pruefe("Blutmond: Der Schatten zieht einmal je Runde über den ganzen Mond und wieder herunter, jedes Mal aus einer anderen Richtung", #finster == 0, if #finster > 0 then liste(finster) else string.format("%.1f s ganz dunkel", dunkelZeit))
	pruefe("Blutmond: Im Dunkeln lodert der Feuerkranz am Boden, danach blitzt der Rand einmal auf", #licht == 0, if #licht > 0 then liste(licht) else string.format("%.2f-mal und %.2f-mal so hell wie in Ruhe", kranzMal, blitzMal))
	pruefe("Blutmond: Nichts springt, auch nicht am Ende der Runde", #sprung == 0, liste(sprung))
	pruefe("Blutmond: Bauteile, Schichten und Teilchen bleiben je Grafikstufe in ihren Grenzen", #zuviel == 0, if #zuviel > 0 then liste(zuviel) else table.concat(zahl, ", "))
end

-- ---------- Vulkan ----------
do
	local RUNDE = VULKANRUNDE
	local ENDE = RUNDE - 1 -- ab hier grollt es
	local ruhe, grollen, knall, aus, gleich, sprung, zuviel, zahl = {}, {}, {}, {}, {}, {}, {}, {}
	local hellMal, hoechst, bebtMal, hellerMal = 1e9, 1e9, 1e9, 1e9
	for stufe = 1, 3 do
		local wo = STUFE[stufe]
		local x = anziehen("Vulkan", stufe)
		local film = aufnehmen(x, RUNDE, 2)
		local bomben = #x.baender
		local function fliegen(b: any): number
			local n = 0
			for _, q in b.bd do if q.an then n += 1 end end
			return n
		end
		-- Felsplatten sind die Gruppen aus Teilen, die im Lauf der Runde verschwinden
		local platte: { [number]: boolean } = {}
		for _, b in film do for j, q in b.hb do if not q.an then platte[j] = true end end end
		local platten = 0
		for _ in platte do platten += 1 end
		local function offen(b: any): number
			local n = 0
			for j, q in b.hb do if platte[j] and q.an then n += 1 end end
			return n
		end
		-- Zittern der Kruste: Weg aller Zeichnungen am Boden je Sekunde
		local function zittern(von: number, bis: number): number
			local weg, n = 0, 0
			for i = 2, #film do
				local b, v = film[i], film[i - 1]
				if b.s < von or b.s >= bis or b.r ~= v.r then continue end
				n += 1
				for j, q in b.fl do weg += math.abs(q.x - v.fl[j].x) + math.abs(q.z - v.fl[j].z) end
			end
			return weg / math.max(1, n) * BILDER
		end
		local still = zittern(2.4, 3.4)
		-- 1) Ruhe: Zwischen 2,4 und 3,4 Sekunden fliegt nichts, keine Platte steht offen, die Kruste treibt nur langsam
		local fliegt, auf = 0, 0
		for _, b in film do if b.s >= 2.4 and b.s < 3.4 then fliegt, auf = math.max(fliegt, fliegen(b)), math.max(auf, offen(b)) end end
		if fliegt > 0 or auf > 0 or still > 0.6 then table.insert(ruhe, string.format("%s: %d Brocken fliegen, %d Platten offen, Kruste %.2f Studs/s", wo, fliegt, auf, still)) end
		-- 2) Grollen: In der letzten Sekunde bebt die Kruste, der Boden wird heller, und Geysire brechen in immer kürzeren Abständen auf (ab „Mittel“)
		local bebt = zittern(ENDE, RUNDE - 0.05)
		local heller = mittel(film, RUNDE - 0.5, RUNDE - 0.05, boden) / mittel(film, 2.4, 3.4, boden)
		local vorher, abstand, geysire, kuerzer = nil :: number?, 1e9, 0, true
		if stufe >= 2 then
			for _, b in film do
				if b.r > 0 or b.s < 2.4 or #b.stoesse == 0 then continue end
				geysire += 1
				if vorher then
					local d = b.s - (vorher :: number)
					if d > abstand + 0.02 then kuerzer = false end
					abstand = d
				end
				vorher = b.s
			end
		end
		bebtMal, hellerMal = math.min(bebtMal, bebt / still), math.min(hellerMal, heller)
		if bebt < 1 or bebt < 3 * still or heller < 1.05 or (stufe >= 2 and (geysire < 5 or not kuerzer)) then
			table.insert(grollen, string.format("%s: Beben %.2f statt %.2f Studs/s, Boden %.2f-mal, %d Geysire%s", wo, bebt, still, heller, geysire, if kuerzer then "" else ", nicht immer schneller"))
		end
		-- 3) Ausbruch: Der Boden flammt mit einem Schlag auf, alle Brocken fliegen zugleich hoch über den Kopf, die Platten klappen auf, es kracht zweimal
		local gipfel = 0
		for _, b in film do if b.s < 0.3 then gipfel = math.max(gipfel, b.boden) end end
		gipfel /= mittel(film, 2.4, RUNDE - 0.05, boden)
		local zugleich, hoch, klappt, stoesse = 0, 0, 0, 0
		for _, b in film do
			if b.s > 1.5 then continue end
			zugleich, klappt = math.max(zugleich, fliegen(b)), math.max(klappt, offen(b))
			for _, q in b.bd do if q.an then hoch = math.max(hoch, q.p.Y) end end
			if b.r == 0 and b.s < 0.6 then
				local n = 0
				for _, z in b.stoesse do n += z.n end
				if n >= 12 then stoesse += 1 end
			end
		end
		hellMal, hoechst = math.min(hellMal, gipfel), math.min(hoechst, hoch)
		if gipfel < 1.45 or zugleich < bomben or bomben < 1 or hoch < 3.5 or (stufe >= 2 and (klappt < 8 or stoesse < 1 or bomben < 6)) then
			table.insert(knall, string.format("%s: Boden %.2f-mal so hell, %d von %d Brocken zugleich, %.1f hoch, %d Platten offen, %d große Stöße", wo, gipfel, zugleich, bomben, hoch, klappt, stoesse))
		end
		-- 4) Ausklang: Der Boden kühlt stetig ab, bis 2,4 s liegt alles, und wo ein Brocken aufschlägt, spritzt es genau einmal
		local letzter, kuehlt = 1e9, true
		for i = 1, 7 do
			local h = mittel(film, 0.1 + i * 0.2, 0.3 + i * 0.2, boden)
			if h > letzter * 1.02 then kuehlt = false end
			letzter = h
		end
		local luft, gelandet, falsch = 0, 0, 0
		for i = 2, #film - 3 do
			local b = film[i]
			if b.s >= 2.4 and b.s < ENDE then luft = math.max(luft, fliegen(b) + offen(b)) end
			if b.r > 0 or b.s < 0.5 then continue end
			for j, q in b.bd do
				if not q.an or film[i + 1].bd[j].an then continue end
				-- hier endet ein Flug: In den nächsten Bildern spritzt es an dieser Stelle (Tropfen und Pfütze)
				gelandet += 1
				local n = 0
				for d = 0, 3 do
					for _, z in film[i + d].stoesse do if math.abs(z.p.X - q.p.X) + math.abs(z.p.Z - q.p.Z) < 0.3 then n += 1 end end
				end
				if n ~= 2 then falsch += 1 end
			end
		end
		if not kuehlt or luft > 0 or gelandet ~= bomben or (stufe >= 2 and falsch > 0) then
			table.insert(aus, string.format("%s: %s, nach 2,4 s noch %d in der Luft, %d von %d Brocken landen, %d ohne eigenen Spritzer", wo, if kuehlt then "kühlt ab" else "kühlt nicht stetig ab", luft, gelandet, bomben, falsch))
		end
		-- 5) Zweimal dasselbe: Jede Runde stößt gleich oft und gleich viel aus
		local je, wann = { 0, 0 }, { 0, 0 }
		local lang = math.floor(RUNDE * BILDER + 0.5)
		for i, b in film do
			-- von einer halben Sekunde nach dem Schlag bis zur selben Stelle der nächsten Runde
			local k = (i - 31) // lang + 1
			if k < 1 or k > 2 then continue end
			for _, z in b.stoesse do
				je[k] += z.n
				wann[k] += 1
			end
		end
		if je[1] ~= je[2] or wann[1] ~= wann[2] or (stufe >= 2 and je[1] == 0) then table.insert(gleich, string.format("%s: %d Teilchen in %d Stößen, dann %d in %d", wo, je[1], wann[1], je[2], wann[2])) end
		-- 6) Nichts springt: Brocken, Platten, Kruste und Schweife
		for _, z in { { "fl", 0.2 }, { "hb", 0.35 }, { "bd", 0.6 }, { "st", 0.4 } } :: { any } do
			local weit, was = schritte(film, z[1], false)
			if weit > z[2] then table.insert(sprung, string.format("%s: %.2f Studs, %s", wo, weit, was)) end
		end
		grenzen("Vulkan", x, film, stufe, { 300, 800, 900 }, zuviel, zahl)
		x.f:Destroy()
	end
	pruefe("Vulkan, Ruhe: Nach dem Ausbruch fliegt nichts, keine Platte steht offen, die Kruste treibt nur langsam", #ruhe == 0, liste(ruhe))
	pruefe("Vulkan, Grollen: Vor dem Ausbruch bebt die Kruste, der Boden wird heller, Geysire kommen immer schneller", #grollen == 0, if #grollen > 0 then liste(grollen) else string.format("Beben %.0f-mal, Boden %.2f-mal so stark wie in Ruhe", bebtMal, hellerMal))
	pruefe("Vulkan, Ausbruch: Der Boden flammt auf, alle Lavabrocken fliegen zugleich hoch, die Felsplatten klappen auf", #knall == 0, if #knall > 0 then liste(knall) else string.format("%.2f-mal so hell, %.1f Studs hoch", hellMal, hoechst))
	pruefe("Vulkan, Ausklang: Er kühlt stetig ab, nach 2,4 Sekunden liegt alles, jeder Brocken spritzt genau einmal", #aus == 0, liste(aus))
	pruefe("Vulkan: Jede Runde stößt gleich oft und gleich viel aus", #gleich == 0, liste(gleich))
	pruefe("Vulkan: Nichts springt, auch nicht am Ende der Runde", #sprung == 0, liste(sprung))
	pruefe("Vulkan: Bauteile, Schichten und Teilchen bleiben je Grafikstufe in ihren Grenzen", #zuviel == 0, if #zuviel > 0 then liste(zuviel) else table.concat(zahl, ", "))
end

-- ---------- Schwache Geräte, Pausen und der Laden ----------
do
	-- a) Auf „Niedrig“ sind nur sechs Schichten da: Keine Fledermaus darf nur einen von zwei Flügelschlägen haben, sonst blinkt sie
	local x = anziehen("Blutmond", 1)
	local film = aufnehmen(x, 11, 1)
	local wenig, viel = 1e9, 0
	for _, b in film do
		local n = 0
		for j, q in b.fl do if x.flaechen[j].breit < 3 and q.an then n += 1 end end
		wenig, viel = math.min(wenig, n), math.max(viel, n)
	end
	pruefe("Blutmond auf „Niedrig“: Es sind immer gleich viele Fledermäuse zu sehen, keine blinkt", wenig == viel, wenig .. " bis " .. viel)
	x.f:Destroy()
	-- b) … und der Vulkan bricht auch dort sichtbar aus
	x = anziehen("Vulkan", 1)
	film = aufnehmen(x, VULKANRUNDE, 1)
	local n = 0
	for _, b in film do for _, z in b.stoesse do if b.s < 0.6 or b.s > VULKANRUNDE - 0.02 then n += z.n end end end
	pruefe("Vulkan auf „Niedrig“: Beim Ausbruch schießt eine Fontäne hoch, in Ruhe sprudelt sie nicht (höchstens 9 Teilchen zugleich)", n >= 10 and x.a.teilchen <= 9, string.format("%d Teilchen, in Ruhe %.1f", n, x.a.teilchen))
	x.f:Destroy()
	-- … und auf „Mittel“ spritzt es nur, wo auch ein Brocken zu sehen war
	x = anziehen("Vulkan", 2)
	film = aufnehmen(x, VULKANRUNDE, 1)
	n = 0
	for _, b in film do
		if b.r > 0 or b.s < 1 or b.s > 2.4 then continue end
		for _, z in b.stoesse do
			local nah = false
			for _, q in b.bd do if math.abs(z.p.X - q.p.X) + math.abs(z.p.Z - q.p.Z) < 0.3 then nah = true end end
			if not nah and z.p.Y < 0.2 and math.abs(b.s - 1.9) > 0.03 then n += 1 end
		end
	end
	pruefe("Vulkan auf „Mittel“: Kein Spritzer ohne Lavabrocken", n == 0, n .. " Stöße aus dem Nichts")
	x.f:Destroy()
	-- c) Wer sich umdreht, sieht die Aura eine Weile nicht (sie ruht). Schaut er mitten in der Ruhe wieder hin, darf der verpasste Ausbruch nicht nachkommen
	x = anziehen("Vulkan", 3)
	aufnehmen(x, VULKANRUNDE, 1)
	local emit = METH.Emit
	n = 0
	METH.Emit = function(_: any, z: number) n += z end
	x.a.bild(200 * VULKANRUNDE + 3, 0.1, 0)
	x.a.bild(200 * VULKANRUNDE + 3.02, 0.02, 0)
	METH.Emit = emit
	pruefe("Vulkan: Nach einer Pause wird kein Ausbruch nachgeholt", n <= 20, n .. " Teilchen auf einmal in der Ruhe")
	x.f:Destroy()
	-- d) Im Laden (dort malt AuraBild.malen): Alle wichtigen Teilchen bekommen Bilder, und der Mond liegt als feste Scheibe da, die dunkel wird
	local leer = {}
	local alt = AuraBau.BAU["Vulkan"]
	-- AuraBild liest den Bauplan zweimal (erst zählen, dann malen): Es gilt der letzte Durchgang
	AuraBau.BAU["Vulkan"] = function(w: any)
		local f = w.quelle
		leer = {}
		w.quelle = function(o: any): any
			local q = f(o)
			if (o.rang or 2) == 1 and not (q and #q.flocken >= 3) then table.insert(leer, "Tempo " .. (if o.v then o.v[#o.v] else 0)) end
			return q
		end
		alt(w)
		w.quelle = f
	end
	local rahmen = M.inst("Frame", "Laden")
	local f = roboter(nummer("Vulkan"))
	local g = AB.malen(f, rahmen, rahmen, nummer("Vulkan"), 1)
	AuraBau.BAU["Vulkan"] = alt
	pruefe("Laden: Keine wichtige Teilchenschicht des Vulkans geht leer aus (Fontäne, Flammen)", #leer == 0, liste(leer))
	g.weg()
	f:Destroy()
	f = roboter(nummer("Blutmond"))
	g = AB.malen(f, rahmen, rahmen, nummer("Blutmond"), 1)
	local scheibe
	g.bild(6602, 1 / 60, CFr.lookAt(V3(6, 5, -13), V3(0, 3, 0)), M.Vector2.new(460, 460))
	for _, p in f:GetDescendants() do -- die oberste große Scheibe; darunter liegt nur ihr heller Rand
		if p.Name == "AuraTeil" and math.max(p.Size.Y, p.Size.Z) >= 5 and not (scheibe and scheibe.Position.Y >= p.Position.Y) then scheibe = p end
	end
	local hell, zu, steht = {}, 0, {}
	for i, s in { 2, 7.5 } do
		g.bild(6600 + s, 1 / 60, CFr.lookAt(V3(6, 5, -13), V3(0, 3, 0)), M.Vector2.new(460, 460))
		local l = {}
		for _, p in f:GetDescendants() do if p.Name == "AuraTeil" then table.insert(l, { p = p, cf = p.CFrame, durch = p.Transparency, g = "Laden" }) end end
		gross(l, steht)
		if scheibe then zu = math.max(zu, verdeckt(scheibe.CFrame.Position, 3, {}, l, scheibe)) end
		hell[i] = if scheibe then scheibe.Color.R + scheibe.Color.G + scheibe.Color.B else 0
	end
	pruefe("Laden: Der Mond liegt als scharfe Scheibe am Boden und wird in der Finsternis dunkel", scheibe ~= nil and scheibe.Position.Y < 0.3 and hell[2] < 0.5 * hell[1] and zu < 0.4 and #steht == 0, if #steht > 0 then liste(steht) elseif zu >= 0.4 then string.format("zu %d %% verdeckt", zu * 100) elseif scheibe then string.format("%.2f und %.2f hell", hell[1], hell[2]) else "keine Scheibe")
	g.weg()
	f:Destroy()
end
pruefe("Kein Laufzeitfehler", #M.fehler == 0, if #M.fehler > 0 then string.sub(M.fehler[1], 1, 300) else "")
pruefe("Nichts benutzt, was echtes Roblox ablehnt", #M.verboten == 0, if #M.verboten > 0 then #M.verboten .. "x, z. B. " .. tostring(M.verboten[1]) else "")
print("mondvulkan: " .. gut .. " Prüfungen bestanden, " .. schlecht .. " rot")
if schlecht > 0 then error("mondvulkan: nicht alle Prüfungen bestanden", 0) end
