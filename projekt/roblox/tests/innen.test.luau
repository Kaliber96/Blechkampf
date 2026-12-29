-- Innen-Prüfungen (siehe innen.sh): begehbare Häuser auf den Karten 1 bis 20 (server/Innen.luau, shared/InnenDaten.luau).
-- Maße eines Hauses: x entlang der langen Seite (Blickfang bei −x), z quer dazu; die Türen liegen bei z = ±9.
local Karten, D, Kampf, Leistung = holen("server/Karten"), holen("shared/Daten"), holen("server/Kampf"), holen("client/Leistung")
local ID: any, IN: any = nil, nil
pcall(function() ID, IN = holen("shared/InnenDaten"), holen("server/Innen") end) -- alter Stand: rot werden, nicht abbrechen
local V = M.Vector3.new
M.karte = function() return Karten.ordner end
Kampf.start()
local gut, schlecht = 0, 0
local function pruefe(name: string, ok: boolean, info: string?)
	if ok then gut += 1 else schlecht += 1 end
	print((if ok then "  ✓ " else "  ✗ ") .. name .. (if info then "  (" .. info .. ")" else ""))
end
local function liste(l: { string }): string
	if #l == 0 then return "" end
	return "\n        " .. table.concat(l, "\n        ", 1, math.min(#l, 40)) .. (if #l > 40 then "\n        … und " .. #l - 40 .. " weitere" else "")
end

local gassen: { string }, engste = {}, 1e9
local wenige, eng, tuer, ecken, fremd, start, weit, schuss, schief, viele, lampen, haengt = {}, {}, {}, {}, {}, {}, {}, {}, {}, {}, {}, {}
local raeume, starts, strahlen, wegeBots, maxTeile, maxNiedrig, maxMittel, groessteAbw, felder = 0, 0, 0, 0, 0, 0, 0, 0, 0
local blicke: { [string]: string } = {}
local doppelt: { string } = {}
-- Jedes Haus aller Karten hat eine eigene Außenform (server/Innenform.luau)
local gleich: { string }, vor: { string }, ragt: { string }, alleBilder: { { any } }, formen, naechste, fern, fernWer = {}, {}, {}, {}, 0, 1e9, 1e9, ""
local ART = M.Enum.PartType
-- Dachlandschaft eines Hauses: höchster Punkt über jedem Rasterfeld (2 × 2 Studs, ab 9 Studs Höhe), in den Achsen des Hauses
local function dachbild(inv: any, teile: { any }): { number }
	local formen: { { any } } = {}
	for _, t in teile do
		local c, g = inv * t.CFrame, t.Size / 2
		local p, r, u, l = c.Position, c.RightVector, c.UpVector, c.LookVector
		if p.Magnitude > 60 then continue end
		table.insert(formen, { p.X, p.Y, p.Z, r.X, r.Y, r.Z, u.X, u.Y, u.Z, -l.X, -l.Y, -l.Z, g.X, g.Y, g.Z, if t.ClassName == "WedgePart" then 3 elseif t.Shape == ART.Cylinder then 1 elseif t.Shape == ART.Ball then 2 else 0 })
	end
	local bild: { number } = {}
	for x = -14, 14, 2 do
		for z = -11, 11, 2 do
			local hoch = 9
			for _, f in formen do
				for y = 30, hoch + 0.5, -0.5 do
					local a, b, c = x - f[1], y - f[2], z - f[3]
					local i, j, k = a * f[4] + b * f[5] + c * f[6], a * f[7] + b * f[8] + c * f[9], a * f[10] + b * f[11] + c * f[12]
					if math.abs(i) > f[13] or math.abs(j) > f[14] or math.abs(k) > f[15] then continue end
					if f[16] == 1 and j * j + k * k > f[14] ^ 2 or f[16] == 2 and i * i + j * j + k * k > f[13] ^ 2 or f[16] == 3 and j / f[14] > k / f[15] then continue end
					hoch = y
					break
				end
			end
			table.insert(bild, hoch)
		end
	end
	return bild
end

for nr = 1, 20 do
	if NUR and NUR ~= nr then continue end
	local name = D.KARTEN[nr].n
	Karten.bauen(nr)
	Kampf.modus, Kampf.laeuft = "dm", true
	local m = Karten.aktuell
	local W, H = m.w, m.h
	local haeuser = m.innen or {}
	if #haeuser < 3 then table.insert(wenige, name .. ": " .. #haeuser) end
	raeume += #haeuser
	local n = Karten.netz
	local alle: { any } = {}
	for _, t in Karten.ordner:GetDescendants() do
		if t:IsA("BasePart") then table.insert(alle, t) end
	end
	-- Rechteck im Plan → Weltgrenzen
	local function haus(h: any): any
		local b = M.CFrame.new(h.x + h.b / 2 - W / 2, 0, h.y + h.t / 2 - H / 2) * (if h.quer then M.CFrame.Angles(0, math.pi / 2, 0) else M.CFrame.new())
		if h.spiegel and not h.quer then b = b * M.CFrame.Angles(0, math.pi, 0) end -- (der Blickfang zeigt immer zur äußeren Seite)
		return b
	end
	-- Halbe Ausdehnung eines Teils in den Achsen des Hauses
	local function kiste(inv: any, t: any): (any, any)
		local c, g = inv * t.CFrame, t.Size / 2
		local r, u, l = c.RightVector, c.UpVector, c.LookVector
		return c.Position, V(math.abs(r.X) * g.X + math.abs(u.X) * g.Y + math.abs(l.X) * g.Z, math.abs(r.Y) * g.X + math.abs(u.Y) * g.Y + math.abs(l.Y) * g.Z, math.abs(r.Z) * g.X + math.abs(u.Z) * g.Y + math.abs(l.Z) * g.Z)
	end
	for i, h in haeuser do
		local wo = name .. " " .. h.bild .. (if h.spiegel then " (rechts)" else "")
		local b = haus(h)
		local inv = b:Inverse()
		-- 1b) Rund um das Haus kommt man überall durch: Kein anderer fester Bau und kein anderes Haus steht näher als 3,4 Studs, zur Arenamauer ebenso
		for _, p in m.parts do
			if p[3] <= 0 or p[9] == i and p[7] == IN.ART or p[5] >= 5.2 or p[6] <= 0.6 then continue end
			local a = math.max(p[1] - h.x - h.b, h.x - p[1] - p[3], p[2] - h.y - h.t, h.y - p[2] - p[4])
			engste = math.min(engste, a)
			if a < 3.4 then table.insert(gassen, string.format("%s: %.1f zu %s %.1f/%.1f/%.1f/%.1f", wo, a, tostring(p[7]), p[1], p[2], p[3], p[4])) end
		end
		local rand = math.min(h.x, h.y, W - h.x - h.b, H - h.y - h.t)
		engste = math.min(engste, rand)
		if rand < 3.4 then table.insert(gassen, string.format("%s: %.1f zur Arenamauer", wo, rand)) end
		-- 2) In der Mitte 16 × 16 Studs frei, Türen 9 breit und 9 hoch, davor Platz (alles Feste zählt, auch die unsichtbaren Körper)
		local sichtbar, fein, klein, lamp = 0, 0, 0, 0
		for _, t in alle do
			local p, g = kiste(inv, t)
			if math.abs(p.X) - g.X > 14 or math.abs(p.Z) - g.Z > 14 then continue end
			local eigen = t.Name == "Innen" or t.Name == "Innenschmuck" or t.Name == "Feinheit" or t.Name == "Innenwand"
			local drin = math.abs(p.X) - g.X < 11 and math.abs(p.Z) - g.Z < 8 and p.Y - g.Y < 11 and p.Y + g.Y > 0.3
			if t.CanCollide ~= false then
				if math.abs(p.X) - g.X < 7.98 and math.abs(p.Z) - g.Z < 7.98 and p.Y - g.Y < 8 and p.Y + g.Y > 0.6 then table.insert(eng, string.format("%s: %s bei %.1f/%.1f/%.1f", wo, t.Name, p.X, p.Y, p.Z)) end
				if math.abs(p.X) - g.X < 4.1 and math.abs(p.Z) - g.Z < 11.5 and p.Y - g.Y < 8.95 and p.Y + g.Y > 0.6 and math.abs(p.Z) > 5 then table.insert(tuer, string.format("%s: %s bei %.1f/%.1f/%.1f", wo, t.Name, p.X, p.Y, p.Z)) end
			end
			if drin and t.Shape == M.Enum.PartType.Ball then -- (Kugeln sind in den Ecken ihres Rahmens leer)
				local q = V(math.clamp(p.X, -11, 11), math.clamp(p.Y, 0.3, 11), math.clamp(p.Z, -8, 8))
				drin = (q - p).Magnitude < t.Size.X / 2
			end
			if drin and not eigen and t.Transparency ~= 1 and not (t.Parent and t.Parent.Name == "Luft") then table.insert(fremd, string.format("%s: %s bei %.1f/%.1f/%.1f", wo, t.Name, p.X, p.Y, p.Z)) end
		end
		for _, mo in Karten.ordner:GetDescendants() do
			if mo.Name ~= "Innenraum" and mo.Name ~= "Innenbau" then continue end
			for _, t in mo:GetDescendants() do
				if t.ClassName == "PointLight" or t.ClassName == "SpotLight" or t.ClassName == "SurfaceLight" then
					local p = inv * t.Parent.Position
					if math.abs(p.X) < 12 and math.abs(p.Z) < 9 then
						lamp += 1
						if t.Brightness > 0.6 or t.Range > 16 or t.Shadows then lamp += 10 end
					end
				elseif t:IsA("BasePart") then
					local p = inv * t.Position
					if math.abs(p.X) < 14 and math.abs(p.Z) < 11 then
						sichtbar += 1
						if t.Name == "Feinheit" then fein += 1 end
						if t.Name == "Feinheit" or t.Name == "Innenschmuck" or (t.Name == "Innen" and math.max(t.Size.X, t.Size.Y, t.Size.Z) < 3.2 and t.Material ~= M.Enum.Material.Neon) then klein += 1 end
					end
				end
			end
		end
		sichtbar -= #IN.QUADER -- die 20 festen Wandstücke zählen für sich
		maxTeile, maxMittel, maxNiedrig = math.max(maxTeile, sichtbar), math.max(maxMittel, sichtbar - fein), math.max(maxNiedrig, sichtbar - klein)
		if sichtbar > 64 then table.insert(viele, wo .. ": " .. sichtbar) end
		if lamp ~= 1 then table.insert(lampen, wo .. ": " .. lamp) end
		-- 3) Von der Mitte durch jede der beiden Türen einzeln hinaus; keine abgeschnittene Ecke
		if not (Karten.frei(b.Position.X, b.Position.Z, 1.5) and Karten.erreichbar(b.Position.X, b.Position.Z)) then table.insert(tuer, wo .. ": Mitte nicht erreichbar") end
		for _, v in { -1, 1 } do
			for _, x in { -2.5, 0, 2.5 } do
				if not Karten.geradeFrei(b * V(x, 0, 0), b * V(x, 0, v * 13)) then table.insert(tuer, string.format("%s: kein gerader Weg durch Tür %d bei x %.1f", wo, v, x)) end
			end
		end
		for ix = -10, 10 do
			for iz = -7, 7 do
				local p = b * V(ix, 0, iz)
				local cx, cz = math.floor((p.X + W / 2) / 1.5), math.floor((p.Z + H / 2) / 1.5)
				if not n.zu[cz * n.nx + cx + 1] then
					felder += 1
					if not Karten.erreichbar(p.X, p.Z) then table.insert(ecken, string.format("%s: %d/%d", wo, ix, iz)) end
				end
				if math.abs(ix) < 7 and math.abs(iz) < 6 and Karten.imMauerwerk(V(p.X, 3, p.Z)) then table.insert(ecken, string.format("%s: %d/%d gilt als Wand", wo, ix, iz)) end
			end
		end
		-- 5) Schüsse: durch Türen und Fenster (auf Augenhöhe 4,5), nicht durch Wände und Brüstungen
		local par = Karten.strahlKarte()
		local function strahl(a: any, z: any, durch: boolean, was: string)
			strahlen += 1
			local von = b * a
			local r = M.workspace:Raycast(von, b * z - von, par)
			if (r == nil) ~= durch then table.insert(schuss, wo .. ": " .. was .. (if r then " – getroffen: " .. tostring(r.Instance and r.Instance.Name) else " – ging durch")) end
		end
		for _, v in { -1, 1 } do
			strahl(V(0, 4.5, 0), V(0, 4.5, v * 11), true, "Tür")
			for _, u in { -1, 1 } do
				strahl(V(u * 8.1, 5, 0), V(u * 8.1, 5, v * 10.5), true, "Fenster")
				strahl(V(u * 8.1, 1.5, v * 6.5), V(u * 8.1, 1.5, v * 10.5), false, "Brüstung")
				strahl(V(u * 5.3, 5, 0), V(u * 5.3, 5, v * 10.5), false, "Pfosten")
			end
			strahl(V(0, 10, v * 6), V(0, 10, v * 10.5), false, "Sturz")
		end
		strahl(V(0, 5.2, 0), V(13.5, 5.2, 0), true, "Fenster gegenüber dem Blickfang")
		strahl(V(0, 5, 0), V(-13.5, 5, 0), false, "Wand hinter dem Blickfang")
		strahl(V(0, 5, 0), V(0, 13, 0), false, "Dach")
	end
	-- 4) Startpunkte: nie in einem Haus fest, immer mit Weg in jeden Raum; Wege beider Seiten gleich lang (±5 %)
	local mengen: { any } = {}
	for i, h in haeuser do mengen[i] = Karten.feld(V(h.x + h.b / 2 - W / 2, 0, h.y + h.t / 2 - H / 2)) end
	for z = 1, 80 do
		local s = Karten.startpunkt(if z <= 30 then 0 elseif z <= 60 then 1 else nil)
		starts += 1
		if Karten.imMauerwerk(V(s.X, 3, s.Z)) or not Karten.erreichbar(s.X, s.Z) then table.insert(start, name) end
		for i, f in mengen do
			local p, l = Karten.wegpunkt(f, s)
			if not p or (l == 0 and (s - V(haeuser[i].x + haeuser[i].b / 2 - W / 2, 3.2, haeuser[i].y + haeuser[i].t / 2 - H / 2)).Magnitude > 3) then table.insert(start, name .. ": kein Weg von " .. math.floor(s.X) .. "/" .. math.floor(s.Z) .. " nach " .. haeuser[i].bild) end
		end
	end
	-- Mittel der Weglängen von je 60 festen, gespiegelten Orten im Startbereich jedes Teams
	local summe: { { number } } = {}
	local orte = 0
	for i in haeuser do summe[i] = { 0, 0 } end
	for ix = 0, 5 do
		for iz = 0, 9 do
			local x, z = (0.04 + ix * 0.048) * W - W / 2, (0.07 + iz * 0.0955) * H - H / 2
			if Karten.frei(x, z, 2) and Karten.frei(-x, z, 2) then
				orte += 1
				for i, f in mengen do
					for s, q in { V(x, 0, z), V(-x, 0, z) } do
						local _, l = Karten.wegpunkt(f, q)
						summe[i][s] += l
					end
				end
			end
		end
	end
	if #haeuser > 0 and orte < 15 then table.insert(weit, name .. ": nur " .. orte .. " Vergleichsorte") end
	for i, h in haeuser do
		-- (ein Paar: linkes Team zum linken Haus gegen rechtes Team zum rechten; und über Kreuz)
		local gegen = i
		for j, q in haeuser do if j ~= i and q.bild == h.bild then gegen = j end end
		for s = 1, 2 do
			local a, z = summe[i][s] / orte, summe[gegen][3 - s] / orte
			local ab = math.abs(a - z) / math.max(a, z, 1)
			groessteAbw = math.max(groessteAbw, ab)
			if ab > 0.05 then table.insert(weit, string.format("%s %s: %.0f gegen %.0f Studs", name, h.bild, a, z)) end
		end
		if gegen == i and math.abs(h.x + h.b / 2 - W / 2) > 0.01 then table.insert(schief, name .. " " .. h.bild .. " steht allein und nicht in der Mitte") end
	end
	-- 8) Jedes Haus der Karte hat seine eigene Außenform (Spiegelpaare zählen einmal), und unten steht außen nichts weiter vor als 0,6 Studs
	do
		local bilder: { { any } } = {}
		for _, h in haeuser do
			local inv = haus(h):Inverse()
			local nah: { any } = {}
			for _, mo in Karten.ordner:GetDescendants() do
				if mo.Name ~= "Innenraum" and mo.Name ~= "Innenbau" then continue end
				for _, t in mo:GetChildren() do
					if not t:IsA("BasePart") then continue end
					local p, g = kiste(inv, t)
					if math.abs(p.X) > 16 or math.abs(p.Z) > 14 then continue end
					table.insert(nah, t)
					local ax, az, unten, oben = math.abs(p.X), math.abs(p.Z), p.Y - g.Y, p.Y + g.Y
					local wo = string.format("%s %s: %s bei %.1f/%.1f/%.1f", name, h.bild, t.Name, p.X, p.Y, p.Z)
					if unten < 9 and (ax + g.X > 12.605 or az + g.Z > 9.605) then table.insert(vor, wo .. " steht zu weit vor") end
					if t.Name ~= "Innenwand" and (t.CanCollide or t.CanQuery) then table.insert(vor, wo .. " ist fest") end
					if oben > 12.7 and unten < 10.9 and ax - g.X < 10.9 and az - g.Z < 7.9 then table.insert(ragt, wo .. " ragt vom Dach in den Raum") end
					-- außen vor einer Tür oder einem Fenster (0,2 Rand für Rahmen und Bank)
					local vorTuer = ax - g.X < 4.2 and oben > 0.6 and unten < 8.8
					local vorFenster = ax - g.X < 9.9 and ax + g.X > 6.3 and oben > 3.6 and unten < 8.8
					if az > 9 and az + g.Z > 9.01 and (vorTuer or vorFenster) then table.insert(vor, wo .. " steht vor einer Öffnung") end
					if p.X > 12 and az - g.Z < 3.8 and oben > 3.6 and unten < 7.8 then table.insert(vor, wo .. " steht vor dem Stirnfenster") end
				end
			end
			if not h.spiegel then
				formen += 1
				local e = { h.bild, dachbild(inv, nah) }
				for _, q in alleBilder do
					local summe = 0
					for k, y in e[2] do summe += math.abs(y - q[2][k]) end
					if summe / #e[2] < fern then fern, fernWer = summe / #e[2], h.bild .. " und " .. q[1] end
				end
				table.insert(bilder, e)
				table.insert(alleBilder, e)
			end
		end
		for i = 1, #bilder do
			for j = i + 1, #bilder do
				local a, b, summe = bilder[i][2], bilder[j][2], 0
				for k, y in a do summe += math.abs(y - b[k]) end
				summe /= #a
				naechste = math.min(naechste, summe)
				if summe < 1 then table.insert(gleich, string.format("%s: %s und %s unterscheiden sich im Mittel nur um %.2f Studs", name, bilder[i][1], bilder[j][1], summe)) end
			end
		end
	end
	-- 6) Gespiegelt heißt gespiegelt: jedes feste Teil links hat rechts sein Gegenstück
	for _, h in haeuser do
		if h.spiegel then continue end
		if blicke[h.bild] and blicke[h.bild] ~= name then table.insert(doppelt, h.bild .. " auf " .. name .. " und " .. blicke[h.bild]) end
		blicke[h.bild] = name
	end
	local function schluessel(p: any, g: any, v: number): string return string.format("%.2f %.2f %.2f %.2f", p.X * v + 0.0001, p.Y, p.Z, g.X * g.Y * g.Z) end
	local da: { [string]: number } = {}
	local teile: { any } = {}
	for _, mo in Karten.ordner:GetDescendants() do
		if mo.Name ~= "Innenraum" and mo.Name ~= "Innenbau" then continue end
		for _, t in mo:GetChildren() do
			local r, runde = t.Position, function(x: number): number return math.floor(x * 20 + 0.5) / 20 end
			local s = string.format("%.2f %.2f %.2f %.1f", runde(r.X) + 0, runde(r.Y), runde(r.Z), t.Size.X * t.Size.Y * t.Size.Z)
			da[s] = (da[s] or 0) + 1
			if math.abs(r.X) > 9.5 then table.insert(teile, t) end
		end
	end
	local ohne = 0
	for _, t in teile do
		local r = t.Position
		local fund = false
		for _, dx in { 0, 0.05, -0.05 } do
			local runde = function(x: number): number return math.floor(x * 20 + 0.5) / 20 end
			if da[string.format("%.2f %.2f %.2f %.1f", runde(-r.X) + dx, runde(r.Y), runde(r.Z), t.Size.X * t.Size.Y * t.Size.Z)] then fund = true end
		end
		if not fund then ohne += 1 end
	end
	if ohne > 0 then table.insert(schief, name .. ": " .. ohne .. " Teile ohne Gegenstück") end
	-- 7) Bots laufen von draußen hinein, durch die andere Tür hinaus und bleiben nicht hängen
	for i, h in haeuser do
		if h.spiegel and nr % 2 == 0 then continue end -- (die Hälfte der gespiegelten Häuser genügt)
		local b = haus(h)
		for w = 1, 2 do
			local mitte = b * V(0, 3.2, 0)
			local aussen = mitte
			for _ = 1, 200 do
				local s = Karten.startpunkt()
				local d = (s - mitte).Magnitude
				if d > 25 and d < 75 then aussen = s break end
			end
			local von, ziel = aussen, if w == 1 then b * V(-6, 3.2, 5) else b * V(6, 3.2, -5)
			if w == 2 then von, ziel = ziel, von end
			wegeBots += 1
			local k = Kampf.neu({ name = "B", bot = true, stufe = "normal", botWaffe = 2 })
			k.ups = {}
			Kampf.aufstellen(k, von)
			Kampf.botPlan = function() return { wp = ziel } end
			M.lauf(16)
			local q = k.wurzel.Position
			local rest = V(q.X - ziel.X, 0, q.Z - ziel.Z).Magnitude
			if rest > 3 then table.insert(haengt, string.format("%s %s: von %.0f/%.0f nach %.0f/%.0f, noch %.1f Studs", name, h.bild, von.X, von.Z, ziel.X, ziel.Z, rest)) end
			Kampf.botPlan = function() return nil end
			Kampf.alleWeg()
			for j = #Kampf.liste, 1, -1 do Kampf.entfernen(Kampf.liste[j]) end
		end
	end
end

-- Die Sendezonen und Verstärker des Team-Deathmatch sucht sich das Spiel selbst: Auch mit den Häusern und den Masten soll jedes Team gleich weit laufen
local Tm = holen("server/Tdmmehr")
local tdm, tdmZahl, tdmGroesste = {}, 0, 0
for nr = 1, 20 do
	if ID == nil then break end
	Karten.bauen(nr)
	local m = Karten.aktuell
	local zonen, verst = Tm.plaetze()
	for _, p in zonen do Karten.sperren(p.X - 0.7, p.X + 0.7, p.Z - 0.7, p.Z + 0.7) end
	if #zonen < 5 or #verst < 3 then table.insert(tdm, m.n .. ": nur " .. #zonen .. " Zonen und " .. #verst .. " Verstärker") end
	for _, l in { zonen, verst } do
		for _, p in l do
			local s = { 0, 0 }
			for seite = 1, 2 do
				for _, fz in { 0.2, 0.5, 0.8 } do
					local ort = M.Vector3.new((if seite == 1 then -0.34 else 0.34) * m.w, 0, (fz - 0.5) * m.h)
					local wp, d = Karten.wegpunkt(Karten.feld(ort), p + M.Vector3.new(0, 0, 1.6))
					if not wp then table.insert(tdm, string.format("%s: kein Weg nach %.0f/%.0f", m.n, p.X, p.Z)) end
					s[seite] += d / 3
				end
			end
			tdmZahl += 1
			local u = math.abs(s[1] - s[2])
			tdmGroesste = math.max(tdmGroesste, u)
			if u > 8 then table.insert(tdm, string.format("%s: %.0f/%.0f um %.1f Studs", m.n, p.X, p.Z, u)) end
		end
	end
end

-- Rückwände: echte Dinge mit Tiefe statt flacher Bilder, und kein Bildstoff auf dem falschen Grundstoff (Roblox zeigt ihn dann nicht)
local flach, waende = {}, 0
do
	local Fo, Zg, Sd = holen("server/Innenform"), holen("server/Innenzeug"), holen("shared/StoffDaten")
	local RUND = { getriebe = true, teehaus = true, mondauto = true } -- Zahnrad, Mondfenster, Ersatzrad sind wirklich rund
	local KAHL = { eisbaer = true, kaminsaal = true } -- die Eiswand mit den Tatzen darüber und der Kamin selbst
	for karte, haeuser in Fo do
		if type(haeuser) ~= "table" then continue end
		for bild, form in haeuser do
			if type(form) ~= "table" or not form.bau then continue end
			local mo = M.Instance.new("Model")
			Zg.beginn(mo, false, false) Zg.grund(M.CFrame.new()) form.bau(M.CFrame.new()) Zg.schmuck(false) Zg.fein(false)
			waende += 1
			local dinge = 0
			for _, t in mo:GetDescendants() do
				if not t:IsA("BasePart") then continue end
				local c, s, q = t.CFrame, t.Size / 2, t.Position
				if q.X > -11.2 or q.Y < 1.5 or q.Y > 9 or math.abs(q.Z) > 7.6 then continue end
				local vor = -q.X + math.abs(c.RightVector.X) * s.X + math.abs(c.UpVector.X) * s.Y + math.abs(c.LookVector.X) * s.Z - 12
				if vor >= 0.36 then dinge += 1 end
				if t.Shape == M.Enum.PartType.Cylinder and math.abs(c.RightVector.X) > 0.9 and t.Size.Y > 3 and not RUND[bild] then table.insert(flach, karte .. " " .. bild .. ": große Scheibe") end
				if t.Material == M.Enum.Material.Neon and t.Size.Y > 4 then table.insert(flach, karte .. " " .. bild .. ": Leuchtstreifen") end
			end
			if dinge < 3 and not KAHL[bild] then table.insert(flach, string.format("%s %s: nur %d Dinge", karte, bild, dinge)) end
			for ort, st in form.wand or {} do
				local d = st[3] and Sd[st[3]]
				if d and d[1] ~= st[2] then table.insert(flach, karte .. " " .. bild .. ": " .. st[3] .. " passt nicht zum Grundstoff (" .. ort .. ")") end
			end
		end
	end
end

pruefe("Jede Karte hat mindestens drei begehbare Räume", #wenige == 0 and raeume > 0, raeume .. " Räume" .. liste(wenige))
pruefe("Jeder Raum hat eine eigene Einrichtung, die es auf keiner anderen Karte gibt", raeume > 0 and #doppelt == 0, liste(doppelt))
pruefe("In jedem Raum bleiben 16 × 16 Studs frei", raeume > 0 and #eng == 0, liste(eng))
pruefe("Rund um jedes Haus bleiben mindestens 3,4 Studs Platz zum nächsten Bau und zur Arenamauer", raeume > 0 and #gassen == 0, string.format("engste Stelle %.1f", engste) .. liste(gassen))
pruefe("Beide Türen: 9 breit, 9 hoch, davor frei, gerade hindurch kommt man, die Mitte hängt am Wegenetz", raeume > 0 and #tuer == 0, liste(tuer))
pruefe("Keine abgeschnittenen Ecken, kein Platz im Raum gilt als Wand", felder > 100 and #ecken == 0, felder .. " Orte" .. liste(ecken))
pruefe("Nichts Fremdes ragt in einen Raum", raeume > 0 and #fremd == 0, liste(fremd))
pruefe("Von jedem Startpunkt führt ein Weg in jeden Raum, keiner liegt in einer Wand", raeume > 0 and #start == 0, starts .. " Startpunkte" .. liste(start))
pruefe("Beide Teams haben gleich weite Wege in ihre Räume (höchstens 5 % Unterschied)", raeume > 0 and #weit == 0, string.format("größter Unterschied %.1f %%", groessteAbw * 100) .. liste(weit))
pruefe("Links und rechts sind Spiegelbilder, einzelne Häuser stehen genau in der Mitte", raeume > 0 and #schief == 0, liste(schief))
pruefe("Schüsse gehen durch Türen und Fenster, nicht durch Wände, Brüstungen und Dach", strahlen > 0 and #schuss == 0, strahlen .. " Strahlen" .. liste(schuss))
pruefe("Höchstens 64 sichtbare Teile je Raum samt Dach und Rahmen, dazu 20 feste Wandstücke", raeume > 0 and #viele == 0, string.format("Hoch höchstens %d, Mittel %d, Niedrig %d", maxTeile, maxMittel, maxNiedrig) .. liste(viele))
pruefe("Jedes Haus einer Karte sieht anders aus als die übrigen (Dachlandschaft im Mittel mindestens 1 Stud verschieden)", (if NUR then formen > 0 else formen >= 44) and #gleich == 0, string.format("%d Formen, ähnlichstes Paar %.2f Studs", formen, naechste) .. liste(gleich))
pruefe("Auch auf verschiedenen Karten gleicht kein Dach dem anderen (im Mittel mindestens 0,4 Studs verschieden)", NUR ~= nil or fern >= 0.4, string.format("ähnlichstes Paar %s: %.2f Studs", fernWer, fern))
pruefe("Kein Dach ragt durch die Decke in den Raum", formen > 0 and #ragt == 0, liste(ragt))
pruefe("Außen steht unter 9 Studs nichts mehr als 0,6 vor, nichts vor Türen und Fenstern, keine Zierde ist fest", (NUR ~= nil or formen > 0) and #vor == 0, liste(vor))
pruefe("An den Rückwänden hängen und lehnen räumliche Dinge, keine flachen Bilder; jeder Bildstoff passt zum Grundstoff", waende >= 44 and #flach == 0, waende .. " Wände" .. liste(flach))
pruefe("Genau eine schwache Lampe je Raum (höchstens 0,6 hell, 16 weit, ohne Schatten)", raeume > 0 and #lampen == 0, liste(lampen))
pruefe("Bots laufen hinein und wieder hinaus (höchstens 16 s)", wegeBots > 0 and #haengt == 0, wegeBots .. " Wege" .. liste(haengt))
pruefe("Team-Deathmatch: Beide Teams laufen zu jeder Zone und jedem Verstärker gleich weit (höchstens 8 Studs Unterschied)", tdmZahl > 0 and #tdm == 0, string.format("%d Orte, größter Unterschied %.1f", tdmZahl, tdmGroesste) .. liste(tdm))
pruefe("Keine Laufzeitfehler", #(M.fehler or {}) == 0, tostring(#(M.fehler or {})))
if schlecht > 0 then print("INNEN-PRUEFUNG: " .. schlecht .. " von " .. gut + schlecht .. " fehlgeschlagen") error("rot", 0) end
print("Alle " .. gut .. " Innen-Prüfungen bestanden")
