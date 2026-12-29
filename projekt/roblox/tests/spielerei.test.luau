-- ===== Kleine Spielereien: Formen, Bewegung, Plätze, Auslösen, kein Vorteil, Grenzen =====
local gut, schlecht = 0, 0
local function pruefe(was: string, ok: boolean, mehr: any?)
	if ok then gut += 1 else schlecht += 1 end
	print((if ok then "  ✓ " else "  ✗ ") .. was .. (if mehr ~= nil and mehr ~= "" then "  (" .. tostring(mehr) .. ")" else ""))
end
local function ende()
	for i = 1, math.min(5, #M.fehler) do print("     Fehler: " .. string.sub(M.fehler[i], 1, 400)) end
	print(string.format("%s: %d richtig, %d falsch", if schlecht == 0 then "Spielereien: alles in Ordnung" else "Spielereien: FEHLER", gut, schlecht))
	if schlecht > 0 then error("Spielerei-Prüfung nicht bestanden", 0) end
end
local V, CF = M.Vector3, M.CFrame
local ich = M.spieler("Ich", 1, true)
local S, SP, B = holen("shared/Spielerei"), holen("server/Spielereien"), holen("client/Spielereibild")
if not S or not SP or not B then
	pruefe("Es gibt Spielerei, Spielereien und Spielereibild", false, "fehlt – alle übrigen Prüfungen hängen daran")
	ende()
end
local D, Karten, Lei, Ton, K = holen("shared/Daten"), holen("server/Karten"), holen("client/Leistung"), holen("client/Ton"), holen("client/Effektkasten")
local ZK, ZW, RD, Lobby = holen("shared/ZmKarte"), holen("server/ZmWege"), holen("shared/RaketenDaten"), holen("server/Lobby")
local Run = game:GetService("RunService")
local function liste(l: { string }): string return table.concat(l, ", ", 1, math.min(#l, 6)) end

-- 1) Formen
local namen, seltene = {}, 0
for n, a in S.ARTEN do
	table.insert(namen, n)
	if a.selten then seltene += 1 end
end
table.sort(namen)
pruefe("Mindestens 14 verschiedene Dinge, dazu seltene", #namen - seltene >= 14 and seltene >= 1, `{#namen - seltene} und {seltene} seltene`)
do
	local falsch, viele, wenige, meist = {}, 0, 999, 0
	for _, n in namen do
		for nr = 0, 11 do
			local f, grob = S.form(n, nr), 0
			for _, t in f.teile do if not t.fein then grob += 1 end end
			viele, wenige, meist = math.max(viele, #f.teile), math.min(wenige, #f.teile), math.max(meist, grob / #f.teile)
			if (#f.teile < 8 or #f.teile > 30) or grob > #f.teile / 2 then table.insert(falsch, `{n}: {#f.teile} Teile, {grob} auf Niedrig`) break end
		end
	end
	pruefe("Jedes Ding hat eine richtige Form, auf „Niedrig“ höchstens halb so viele Teile", #falsch == 0, if #falsch > 0 then table.concat(falsch, " | ") else `{wenige} bis {viele} Teile, Niedrig höchstens {math.floor(meist * 100)} %`)
	local ohne = {}
	for w, l in S.WELTEN do for _, n in l do if not S.ARTEN[n] or not B.WIRKUNG[n] then table.insert(ohne, w .. ":" .. n) end end end
	for w in D.WELTEN do if not S.WELTEN[w] then table.insert(ohne, w) end end
	pruefe("Für jede Welt gibt es eine passende Mischung", #ohne == 0, liste(ohne))
end

-- 2) Bewegung: jedes Ding für sich an einer Prüfwand
local cam = workspace.CurrentCamera
local toene: { any } = {}
do
	local alt = Ton.ton
	Ton.ton = function(name, tempo, laut, ort, weit)
		table.insert(toene, { name = name, laut = laut or 0.5, ort = ort, weit = weit })
		return alt(name, tempo, laut, ort, weit)
	end
end
local function karteWeg() local k = workspace:FindFirstChild("Karte") if k then k:Destroy() end end
local function pruefkarte(l: { string }, quer: number?): any
	karteWeg()
	local m, f = M.inst("Model", "Karte"), M.inst("Folder", "Spielereien")
	for i, n in l do
		f:SetAttribute("Art" .. i, n)
		f:SetAttribute("Ort" .. i, CF.new((i - 1) * (quer or 12), 5, 0))
		f:SetAttribute("Farbe" .. i, i)
	end
	f:SetAttribute("Ab", 0)
	f:SetAttribute("Zahl", #l)
	f.Parent = m
	m.Parent = workspace
	return m
end
-- baut in Häppchen, braucht darum ein paar Bilder
local function schau()
	M.task.spawn(B.schauen)
	M.lauf(0.6)
end
local BILD = 1 / 60
local function bilder(n: number, je: ((i: number) -> ())?)
	for i = 1, n do
		M.lauf(BILD)
		Run.Heartbeat:Fire(BILD)
		if je then je(i) end
	end
end
local function teileVon(nr: number): { any }
	local l, o = {}, workspace:FindFirstChild("Spielereien")
	local m = o and o:FindFirstChild("Karte")
	for i, d in B.dinge do if d.nr == nr then for _, t in m:GetChildren()[i]:GetChildren() do table.insert(l, t) end end end
	return l
end
local ECKEN = {}
for x = -1, 1, 2 do for y = -1, 1, 2 do for z = -1, 1, 2 do table.insert(ECKEN, V.new(x / 2, y / 2, z / 2)) end end end
local function kasten(t: any, wo: any): (number, number, number, number) -- wie weit ragt das Teil quer, hoch, aus der Wand; und kleinster z-Wert
	local cf, g = t.CFrame, t.Size
	local r, u, l = cf.RightVector, cf.UpVector, cf.LookVector
	local p = cf.Position - wo
	if t.Shape == M.Enum.PartType.Ball then return math.abs(p.X) + g.X / 2, math.abs(p.Y) + g.X / 2, p.Z + g.X / 2, p.Z - g.X / 2 end
	local function halb(a, b, c)
		if t.Shape == M.Enum.PartType.Cylinder then return math.abs(a) * g.X / 2 + math.sqrt(math.max(0, 1 - a * a)) * g.Y / 2 end
		return (math.abs(a) * g.X + math.abs(b) * g.Y + math.abs(c) * g.Z) / 2
	end
	local z = halb(r.Z, u.Z, l.Z)
	return math.abs(p.X) + halb(r.X, u.X, l.X), math.abs(p.Y) + halb(r.Y, u.Y, l.Y), p.Z + z, p.Z - z
end
Lei.stufe = 3
Ton.start()
M.lauf(3)
schau()
do
	local tief, breit, sprung, unruhe, starr, stumm, laut, meldung = {}, {}, {}, {}, {}, {}, {}, {}
	local tiefste, laengste, schnellste = 0, 0, 0
	for _, n in namen do
		pruefkarte({ n })
		schau()
		local d, A = B.dinge[1], S.ARTEN[n]
		if not d or #B.dinge ~= 1 then
			table.insert(meldung, n)
			continue
		end
		cam.CFrame = CF.new(V.new(0, 5, 12), V.new(0, 5, 0))
		local wo = V.new(0, 5, 0)
		local l = teileVon(1)
		local vorher, letzte, tempo = {}, {}, {}
		for i, t in l do
			vorher[i] = { t.CFrame, t.Size, t.Color, t.Transparency }
			letzte[i] = t.CFrame
			tempo[i] = V.zero
			local x, y, z = kasten(t, wo)
			if z > 0.601 then tief[n] = `Ruhe {t.Size} {z}` end
			if x > A.b / 2 + 0.3 or y > A.h / 2 + 0.3 then breit[n] = string.format("Ruhe %.2f %.2f", x - A.b / 2, y - A.h / 2) end
			tiefste = math.max(tiefste, z)
		end
		table.clear(toene)
		B.ausloesen(d, 1, 1)
		local weg, fertig = 0, nil
		bilder(60 * 16, function(i)
			if fertig then return end
			if i == 50 then B.ausloesen(d, 1, -1) end -- mitten in der Bewegung noch ein Treffer
			for j, t in l do
				local cf = t.CFrame
				if t.Transparency < 0.95 then
					local x, y, z = kasten(t, wo)
					tiefste = math.max(tiefste, z)
					if z > 0.602 then tief[n] = string.format("%.2f nach %.1f s", z, i * BILD) end
					if x > A.b / 2 + 0.36 or y > A.h / 2 + 0.36 then breit[n] = string.format("%.2f/%.2f nach %.1f s", x - A.b / 2, y - A.h / 2, i * BILD) end
					-- Sprung: Weg eines Punkts am Rand des Teils in einem Bild, und wie plötzlich sich sein Tempo ändert
					for _, e in { ECKEN[1], ECKEN[8] } do
						local s = ((cf * CF.new(e * t.Size)).Position - (letzte[j] * CF.new(e * t.Size)).Position).Magnitude
						weg = math.max(weg, s)
						schnellste = math.max(schnellste, s / BILD)
						if s / BILD > 24 then sprung[n] = string.format("%.0f Studs/s nach %.1f s", s / BILD, i * BILD) end
					end
				end
				letzte[j] = cf
			end
			if not d.an then fertig = i * BILD end
		end)
		if weg < 0.004 then table.insert(starr, n) end
		if not fertig or B.laeuft() then unruhe[n] = "läuft noch" else laengste = math.max(laengste, fertig) end
		for j, t in l do
			local v = vorher[j]
			if (t.CFrame.Position - v[1].Position).Magnitude > 1e-4 or (t.CFrame.RightVector - v[1].RightVector).Magnitude > 1e-4 or (t.Size - v[2]).Magnitude > 1e-4 or math.abs(t.Color.R - v[3].R) + math.abs(t.Color.G - v[3].G) + math.abs(t.Color.B - v[3].B) > 0.002 or t.Transparency ~= v[4] then unruhe[n] = "steht danach anders da" end
		end
		if #toene == 0 then table.insert(stumm, n) end
		for _, e in toene do
			local neben = string.sub(e.name, 1, 3) == "fx_" or string.sub(e.name, 1, 3) == "ab_"
			if e.laut > 0.2001 or not e.ort or (e.weit or 999) > 30 or not neben or not (Ton.NEU[e.name] or e.name == "fx_ping") then laut[n] = `{e.name} {e.laut} {e.weit}` end
		end
	end
	local function zeig(t: any): string
		local l = {}
		for n, e in t do table.insert(l, n .. ": " .. e) end
		return table.concat(l, " | ")
	end
	pruefe("Alle lassen sich bauen", #meldung == 0, liste(meldung))
	pruefe("Nichts ragt weiter als 0,6 Studs von der Wand ab, auch nicht in Bewegung", next(tief) == nil, if next(tief) then zeig(tief) else string.format("am weitesten %.3f", tiefste))
	pruefe("Alles bleibt in seinem Feld (0,35 Studs um das Brett)", next(breit) == nil, zeig(breit))
	pruefe("Jedes Ding bewegt sich", #starr == 0, liste(starr))
	pruefe("Keine Bewegung springt", next(sprung) == nil, if next(sprung) then zeig(sprung) else string.format("schnellster Punkt %.1f Studs/s", schnellste))
	pruefe("Jedes kommt von selbst zur Ruhe und steht wieder genau wie vorher", next(unruhe) == nil, if next(unruhe) then zeig(unruhe) else string.format("spätestens nach %.1f s", laengste))
	pruefe("Jedes hat seinen Ton", #stumm == 0, liste(stumm))
	pruefe("Alle Töne sind leise (≤ 0,2), reichen ≤ 30 Studs und verdrängen nie einen Schuss", next(laut) == nil, zeig(laut))
end
-- Grenzen
do
	local l = {}
	for i = 1, 12 do l[i] = namen[i] end
	pruefkarte(l, 9)
	schau()
	cam.CFrame = CF.new(V.new(50, 5, 40), V.new(50, 5, 0))
	pruefe("In Ruhe läuft nichts je Bild", not B.laeuft() and #B.aktiv == 0)
	for _, d in B.dinge do B.ausloesen(d, 1, 1) end
	bilder(30)
	pruefe("Höchstens 6 Dinge bewegen sich zugleich", #B.aktiv == 6 and B.HOECHSTENS == 6, #B.aktiv)
	bilder(60 * 14)
	pruefe("Danach läuft wieder nichts je Bild", not B.laeuft() and #B.aktiv == 0)
	cam.CFrame = CF.new(V.new(50, 5, 200), V.new(50, 5, 0))
	pruefe("Weit weg bewegt sich nichts", B.ausloesen(B.dinge[5], 1, 1) == false and not B.laeuft())
	cam.CFrame = CF.new(V.new(50, 5, 40), V.new(50, 5, 0))
	local function zahl(): (number, number)
		local n, fest = 0, 0
		for _, t in workspace:FindFirstChild("Spielereien"):GetDescendants() do
			if t:IsA("BasePart") then
				n += 1
				if t.CanCollide or t.CanQuery or t.CanTouch or not t.Anchored then fest += 1 end
			end
			if t:IsA("ParticleEmitter") or t:IsA("Light") or t:IsA("Sound") then fest += 1 end
		end
		return n, fest
	end
	local hoch, fest = zahl()
	Lei.stufe = 1
	schau()
	local tief, fest1 = zahl()
	pruefe("Auf „Niedrig“ höchstens halb so viele Teile", tief <= hoch / 2 and tief > 0, `{hoch} und {tief} bei 12 Dingen`)
	pruefe("Niemand stößt an, kein Strahl trifft sie, keine dauernden Teilchen oder Lichter", fest == 0 and fest1 == 0)
	Lei.stufe = 3
	schau()
	-- Dauerfeuer: Töne und Rechenzeit bleiben begrenzt
	table.clear(toene)
	K.meistTon = 0
	cam.CFrame = CF.new(V.new(4, 5, 10), V.new(4, 5, 0))
	for i = 1, 120 do
		B.schuss(V.new(0, 5, 30), V.new(0, 5, 0))
		B.schuss(V.new(9, 5, 30), V.new(9, 5, 0))
		bilder(1)
	end
	pruefe("Dauerfeuer mit 120 Kugeln in 2 s: nie mehr als 6 Töne zugleich", K.meistTon <= 6 and K.meistTon > 0 and #toene < 90, `{K.meistTon} zugleich, {#toene} insgesamt`)
	bilder(60 * 14)
	-- Treffer erkennen
	local function trifft(a, b): number
		local n = 0
		B.schuss(a, b)
		n = #B.aktiv
		for _ = 1, 60 * 16 do if #B.aktiv == 0 then break end bilder(1) end
		return n
	end
	pruefe("Schuss von vorn, von schräg: ausgelöst", trifft(V.new(0, 5, 40), V.new(0, 5, 0)) == 1 and trifft(V.new(-20, 8, 20), V.new(0.4, 5.2, 0)) == 1)
	pruefe("Daneben, von hinten, vorher aufgehalten: nicht ausgelöst", trifft(V.new(4.5, 5, 40), V.new(4.5, 5, 0)) == 0 and trifft(V.new(0, 5, -20), V.new(0, 5, -0.3)) == 0 and trifft(V.new(0, 5, 40), V.new(0, 5, 3)) == 0)
	local ok, warum = pcall(function()
		B.spur(nil)
		B.spur({ von = 1, nach = { "x", V.new(0 / 0, 0, 0) } })
		B.spur({ von = V.new(0, 5, 20), nach = 3 })
		B.gemeldet({ nr = 0 / 0 })
		B.gemeldet(7)
	end)
	pruefe("Unsinn im Ereignis stört nicht", ok and #B.aktiv == 0, warum)
	karteWeg()
	schau()
	pruefe("Mit der Karte verschwinden auch die Dinge", #B.dinge == 0 and #workspace:FindFirstChild("Spielereien"):GetDescendants() == 0)
end

-- 3) Plätze auf allen Karten. Nachgemessen wird hier unabhängig vom Suchen: Teil für Teil gegen den Kasten des Dings
local function ueberlappt(t: any, b: any, hx: number, hy: number, z0: number, z1: number): boolean
	local q = b:ToObjectSpace(t.CFrame)
	local g, p = t.Size / 2, q.Position
	if t:IsA("Part") and t.Shape == M.Enum.PartType.Ball then
		local dx, dy, dz = math.max(0, math.abs(p.X) - hx), math.max(0, math.abs(p.Y) - hy), math.max(0, z0 - p.Z, p.Z - z1)
		return dx * dx + dy * dy + dz * dz < g.X * g.X
	end
	-- genau: trennende Achsen zweier Kästen
	local m, h = V.new(0, 0, (z0 + z1) / 2), V.new(hx, hy, (z1 - z0) / 2)
	local d = p - m
	local a = { q.RightVector, q.UpVector, q.LookVector }
	local e, f = { V.new(1, 0, 0), V.new(0, 1, 0), V.new(0, 0, 1) }, { g.X, g.Y, g.Z }
	local achsen = table.clone(a)
	for i = 1, 3 do
		table.insert(achsen, e[i])
		for j = 1, 3 do
			local c = a[i]:Cross(e[j])
			if c.Magnitude > 1e-3 then table.insert(achsen, c.Unit) end
		end
	end
	for _, n in achsen do
		local r1 = f[1] * math.abs(a[1]:Dot(n)) + f[2] * math.abs(a[2]:Dot(n)) + f[3] * math.abs(a[3]:Dot(n))
		local r2 = h.X * math.abs(n.X) + h.Y * math.abs(n.Y) + h.Z * math.abs(n.Z)
		if math.abs(d:Dot(n)) >= r1 + r2 - 0.005 then return false end
	end
	return true
end
local OHNE = { Lichthof = true, PortalStrahl = true, Luft = true, Horizontglut = true, Fuge = true, Boden = true, Sperre = true, Grenze = true, Himmel = true }
local zeilen, mangel = {}, {}
local function summe(ord: any): string
	local n, s = 0, 0
	for _, t in ord:GetDescendants() do
		if t:IsA("BasePart") and t.Name ~= "Spielbrett" then
			n += 1
			local p = t.Position
			s = (s + p.X * 3.1 + p.Y * 7.7 + p.Z * 1.3 + t.Size.X + t.Size.Y * 2 + t.Color.R) % 1e6
		end
	end
	return string.format("%d/%.3f", n, s)
end
local function sehen(name: string, wo: string, ord: any, soll: number, boden: (any) -> number, zuFuss: (any) -> boolean)
	local l = SP.liste(wo)
	local f = ord:FindFirstChild("Spielereien")
	local function schlimm(t: string) table.insert(mangel, name .. ": " .. t) end
	if not f or f:GetAttribute("Zahl") ~= #l then schlimm("Angaben für die Spieler fehlen") return end
	local selten, arten, fest = 0, {}, 0
	for _, t in f:GetChildren() do if t.CanCollide or t.CanQuery or t.CanTouch then fest += 1 end end
	if fest > 0 then schlimm("ein Brett ist fest") end
	for _, t in f:GetChildren() do if not t:GetAttribute("Basis") then schlimm("ein Brett verschwände auf „Niedrig“") end end
	local alle = ord:GetDescendants()
	for i, e in l do
		local A = S.ARTEN[e.art]
		if A.selten then selten += 1 end
		arten[e.art] = true
		local b, p = e.b, e.b.Position
		if f:GetAttribute("Art" .. i) ~= e.art then schlimm("Angabe falsch") end
		-- Wand im Rücken: Hinter dem ganzen Brett liegt ein einziges Teil, höchstens SP.HAENGT dahinter; davor steckt nichts
		local wand, stoert, vorn = false, nil, nil
		local fuss = boden(e)
		for _, t in alle do
			if not t:IsA("BasePart") or OHNE[t.Name] or t:IsDescendantOf(f) or (t.Transparency > 0.97 and not t.CanCollide) then continue end
			if (t.Position - p).Magnitude > t.Size.Magnitude / 2 + 8 then continue end
			local top = t.Position.Y + (math.abs(t.CFrame.RightVector.Y) * t.Size.X + math.abs(t.CFrame.UpVector.Y) * t.Size.Y + math.abs(t.CFrame.LookVector.Y) * t.Size.Z) / 2
			if top <= fuss + 0.12 then continue end
			if ueberlappt(t, b, A.b / 2 + 0.3, A.h / 2 + 0.3, 0.02, 0.6) then stoert = t.Name elseif ueberlappt(t, b, A.b / 2 + 0.3, A.h / 2 + 0.3, 0.6, 2.9) then vorn = t.Name end
			local q = t.CFrame:PointToObjectSpace((b * CF.new(0, 0, -SP.HAENGT)).Position)
			local da = true
			for _, k in { { -1, -1 }, { 1, -1 }, { -1, 1 }, { 1, 1 } } do
				local c = t.CFrame:PointToObjectSpace((b * CF.new(k[1] * A.b / 2, k[2] * A.h / 2, -SP.HAENGT)).Position)
				if math.abs(c.X) > t.Size.X / 2 + 0.01 or math.abs(c.Y) > t.Size.Y / 2 + 0.01 or math.abs(c.Z) > t.Size.Z / 2 + 0.01 then da = false end
			end
			if da and t.Transparency < 0.1 and q then wand = true end
		end
		-- Gesprühte Bilder hängen auf durchsichtigen Trägern: Auch sie dürfen sich nicht mit einem Ding überschneiden
		for _, t in alle do
			if t:IsA("BasePart") and t:GetAttribute("Graffiti") and ueberlappt(t, b, A.b / 2, A.h / 2, -0.3, 1) then schlimm(e.art .. " hängt auf einem Graffiti") end
		end
		if not wand then schlimm(e.art .. " hängt in der Luft") end
		if stoert then schlimm(e.art .. " steckt in „" .. stoert .. "“") end
		if vorn then schlimm(e.art .. " ist verdeckt von „" .. vorn .. "“") end
		if p.Y - A.h / 2 < fuss + 0.05 or p.Y - fuss > 9 then schlimm(e.art .. " hängt zu tief oder zu hoch") end
		if not zuFuss((b * CF.new(0, 0, 3)).Position) then schlimm(e.art .. " ist nicht erreichbar") end
		for j = 1, i - 1 do if (l[j].b.Position - p).Magnitude < 7.9 then schlimm(e.art .. " hängt zu nah an " .. l[j].art) end end
	end
	local n = 0
	for _ in arten do n += 1 end
	if #l - selten < soll or #l - selten > 14 then schlimm(`{#l - selten} Dinge`) end
	if selten ~= 1 then schlimm(`{selten} seltene`) end
	if n < 7 then schlimm(`nur {n} verschiedene`) end
	table.insert(zeilen, `{name} {#l - selten}+{selten}`)
end
local echt = SP.karte
local function ort(e: any): string return string.format(" %.3f %.3f %.3f", e.b.Position.X, e.b.Position.Y, e.b.Position.Z) end
for nr = 1, #D.KARTEN + 2 do
	local plan = if nr == #D.KARTEN + 1 then D.RAKETENKARTE elseif nr == #D.KARTEN + 2 then ZK.PLAN else nil
	local kn = if plan then 1 else nr
	-- dieselbe Karte ohne Spielereien: Kein anderes Teil und kein Feld des Wegenetzes darf sich unterscheiden
	SP.karte = function() end
	Karten.bauen(kn, plan)
	local ohne, netzOhne = summe(Karten.ordner), if Karten.netz then Karten.netz.zu else nil
	SP.karte = echt
	local m = Karten.bauen(kn, plan)
	local name = if plan then plan.n or tostring(nr) else D.KARTEN[nr].n
	if summe(Karten.ordner) ~= ohne then table.insert(mangel, name .. ": die Karte selbst hat sich geändert") end
	if netzOhne then
		for c, z in netzOhne do if Karten.netz.zu[c] ~= z then table.insert(mangel, name .. ": das Wegenetz hat sich geändert") break end end
	end
	local eins = {}
	for i, e in SP.liste() do eins[i] = e.art .. ort(e) end
	local zm = m.zm
	sehen(name, "karte", Karten.ordner, 8, function(e)
		if not zm then return 0 end
		return ZW.bodenBei((e.b * CF.new(0, 0, 2)).Position)
	end, function(p)
		if zm then
			local q = ZW.freierPlatz(V.new(p.X, ZW.bodenBei(p) + 0.5, p.Z), nil, 2)
			return q ~= nil and V.new(q.X - p.X, 0, q.Z - p.Z).Magnitude < 1.6
		end
		return Karten.frei(p.X, p.Z, 1) and Karten.erreichbar(p.X, p.Z)
	end)
	if zm then
		for _, e in SP.liste() do
			for _, p in ZK.PLAETZE do if math.abs(p.pos.Y - e.b.Position.Y) < 9 and V.new(p.pos.X - e.b.Position.X, 0, p.pos.Z - e.b.Position.Z).Magnitude < 6.5 then table.insert(mangel, "Zombies: " .. e.art .. " an einer Kaufstelle") end end
			for _, t in ZK.TUEREN do if math.abs(t.pos.Y - e.b.Position.Y) < 9 and V.new(t.pos.X - e.b.Position.X, 0, t.pos.Z - e.b.Position.Z).Magnitude < 6 then table.insert(mangel, "Zombies: " .. e.art .. " an einer Tür") end end
		end
	end
	if m.rk then
		for _, e in SP.liste() do
			for _, q in RD.STAENDER do
				if V.new(q.x / D.MASS - m.w / 2 - e.b.Position.X, 0, q.y / D.MASS - m.h / 2 - e.b.Position.Z).Magnitude < 9 then table.insert(mangel, "Raketenkrieg: " .. e.art .. " am Waffenständer") end
			end
		end
	end
	if nr == 3 then
		Karten.bauen(kn, plan)
		local gleich = #eins == #SP.liste()
		for i, e in SP.liste() do if eins[i] ~= e.art .. ort(e) then gleich = false end end
		pruefe("Gleiche Karte = gleiche Plätze", gleich)
	end
end
do -- Lobby
	Lobby.sofort = true
	Lobby.abbauen()
	Lobby.bauen()
	sehen("Lobby", "lobby", workspace:FindFirstChild("Lobby"), 6, function() return 0 end, function(p)
		-- in Brusthöhe steht dort nichts
		for _, t in workspace:FindFirstChild("Lobby"):GetDescendants() do
			if t:IsA("BasePart") and t.CanCollide and t.Name ~= "Boden" then
				local q = t.CFrame:PointToObjectSpace(V.new(p.X, 3, p.Z))
				if math.abs(q.X) < t.Size.X / 2 + 0.8 and math.abs(q.Y) < t.Size.Y / 2 and math.abs(q.Z) < t.Size.Z / 2 + 0.8 then return false end
			end
		end
		return true
	end)
	Lobby.abbauen()
end
pruefe("Alle Karten, Raketenfeld, Sperrwerk und Lobby: genug Dinge und genau ein seltenes, Wand im Rücken, nichts davor, zu Fuß erreichbar, weg von Kaufstellen und Türen; Karte und Wegenetz unverändert", #mangel == 0, if #mangel > 0 then table.concat(mangel, " | ", 1, math.min(25, #mangel)) else nil)
print("     " .. table.concat(zeilen, ", "))
do -- im laufenden Betrieb: in Häppchen, ohne Ruckler
	Karten.bauen(16)
	local soll = Karten.ordner:FindFirstChild("Zierde"):GetAttribute("Zahl")
	local happen = SP.HAPPEN
	SP.HAPPEN = -1 -- die Uhr der Nachbildung steht beim Rechnen still: So macht die Suche trotzdem nach jedem Schritt eine Pause
	Karten.bauen(16, nil, true)
	local zier = Karten.ordner:FindFirstChild("Zierde")
	pruefe("Solange gesucht wird, warten die Rechner mit Rohren und Fugen", zier:GetAttribute("Zahl") == soll + 1, zier:GetAttribute("Zahl"))
	pruefe("… und noch hängt nichts halb Fertiges", Karten.ordner:FindFirstChild("Spielereien") == nil)
	local pausen = 0
	while not Karten.ordner:FindFirstChild("Spielereien") and pausen < 400 do M.lauf(0.5) pausen += 1 end
	SP.HAPPEN = happen
	M.lauf(6)
	pruefe("… danach stimmt die Zahl der Zierteile wieder", zier:GetAttribute("Zahl") == soll and #zier:GetChildren() == soll, zier:GetAttribute("Zahl"))
	pruefe("… und sind nach wenigen Sekunden da", #SP.liste() >= 9, #SP.liste())
	Karten.bauen(2, nil, true)
	Karten.bauen(3, nil, true)
	M.lauf(6)
	local o, n = Karten.ordner:FindFirstChild("Spielereien"), 0
	for _, k in Karten.ordner:GetChildren() do if k.Name == "Spielereien" then n += 1 end end
	pruefe("Zwei Karten kurz nacheinander: nur die Dinge der letzten hängen da", n == 1 and o:GetAttribute("Zahl") == #SP.liste())
end

-- 4) Benutzen: Der Server prüft Abstand, Takt und Unsinn, und es bringt nichts ein
do
	local gemeldet = {}
	local Netz = holen("shared/Netz")
	local ev = Netz.holen("Effekt")
	local METH = M.meta.METH
	local alt = METH.FireAllClients
	METH.FireAllClients = function(self, a, ...)
		if self == ev and a == "spielerei" then table.insert(gemeldet, (...)) end
		return alt(self, a, ...)
	end
	local e = SP.liste()[1]
	local f = M.inst("Model", "Figur")
	local h, w = M.inst("Humanoid", "Humanoid"), M.inst("Part", "HumanoidRootPart")
	h.MaxHealth, h.Health = 100, 70
	h.Parent, w.Parent = f, f
	f.PrimaryPart = w
	f.Parent = workspace
	local function hin(z: number, x: number?) local p = (e.b * CF.new(x or 0, 0, z)).Position w.CFrame = CF.new(V.new(p.X, 3, p.Z)) end
	ich.Character = f
	hin(3)
	pruefe("Davor stehen und benutzen: Alle bekommen genau eine Meldung", SP.benutzen(ich, 1) == true and #gemeldet == 1 and gemeldet[1].nr == 1 and gemeldet[1].u == 1)
	pruefe("Sofort noch einmal: zu schnell, nichts geht hinaus", SP.benutzen(ich, 1) == false and #gemeldet == 1)
	M.lauf(1)
	local falsch = 0
	for _, x in { 0, -1, 1.5, 99, 101, 1e9, 0 / 0, 1 / 0, "1", {}, true } :: { any } do if SP.benutzen(ich, x) then falsch += 1 end end
	if SP.benutzen(ich, nil) then falsch += 1 end
	hin(14)
	if SP.benutzen(ich, 1) then falsch += 1 end
	hin(-3)
	if SP.benutzen(ich, 1) then falsch += 1 end
	hin(3)
	h.Health = 0
	if SP.benutzen(ich, 1) then falsch += 1 end
	h.Health = 70
	ich.Character = nil
	if SP.benutzen(ich, 1) then falsch += 1 end
	ich.Character = f
	pruefe("Unsinnige Nummern, zu weit weg, durch die Wand, tot, ohne Figur: alles abgewiesen", falsch == 0 and #gemeldet == 1, `{falsch} durchgelassen`)
	local seit = M.jetzt()
	for _ = 1, 200 do
		SP.benutzen(ich, 1)
		M.lauf(0.02)
	end
	local dauer = M.jetzt() - seit
	pruefe("200 Bitten schnell hintereinander: höchstens alle 0,8 s eine Meldung", #gemeldet - 1 <= dauer / 0.8 + 1 and #gemeldet > 3, string.format("%d in %.1f s", #gemeldet - 1, dauer))
	pruefe("Keine Heilung", h.Health == 70)
	METH.FireAllClients = alt
	f:Destroy()
	ich.Character = nil
end
local boese = 0
for _, f in M.fehler do
	boese += 1
	if boese <= 5 then print("     " .. string.sub(f, 1, 300)) end
end
pruefe("Keine Fehler unterwegs", boese == 0, boese)
ende()
