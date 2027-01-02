-- Gesten-Prüfung (siehe gesten.sh). Die Gelenke rechnet `punkte` selbst nach (Part1 = Part0 · C0 · Transform · C1⁻¹), unabhängig von Gestenwerk.luau.
local V, C = M.Vector3.new, M.Color3.fromRGB
local gut, schlecht = 0, 0
local function pruefe(name: string, ok: boolean, info: string?)
	if ok then gut += 1 else schlecht += 1 end
	print((if ok then "  ✓ " else "  ✗ ") .. name .. (if info and info ~= "" then "  (" .. info .. ")" else ""))
end
local function schluss()
	print(string.format("Gesten-Prüfung: %d gut, %d schlecht", gut, schlecht))
	if schlecht > 0 then error("Gesten-Prüfung nicht bestanden", 0) end
end
print("Gesten")
-- NUR=3,6 prüft nur diese Abschnitte, WER=salto,tanz nur diese Gesten (zum schnellen Nachbessern)
local function an(nr: number): boolean return NUR == "" or string.find("," .. NUR .. ",", "," .. nr .. ",", 1, true) ~= nil end
local ICH = M.spieler("Ich", 1, true)
local Gesten = holen("shared/Gesten")
local Regung = holen("client/Regung")
-- die Nachbildung dreht bei Lerp nicht mit, hier schon (wie in roboter.test.luau)
local CF = getmetatable(M.CFrame.new(V(0, 0, 0)))
CF.Lerp = function(a: any, b: any, t: number): any
	local d = a:Inverse() * b
	local w = math.acos(math.clamp((d.r.X + d.u.Y + d.b.Z - 1) / 2, -1, 1))
	local achse = V(d.u.Z - d.b.Y, d.b.X - d.r.Z, d.r.Y - d.u.X)
	local o = a.p:Lerp(b.p, t)
	if w < 1e-5 or achse.Magnitude < 1e-6 then return (if t < 0.5 then a.Rotation else b.Rotation) + o end
	local n = achse.Unit
	local c, s, k = math.cos(w * t), math.sin(w * t), 1 - math.cos(w * t)
	local function spalte(v: any): any return v * c + n:Cross(v) * s + n * (n:Dot(v) * k) end
	local r, u, z = spalte(V(1, 0, 0)), spalte(V(0, 1, 0)), spalte(V(0, 0, 1))
	return a.Rotation * M.CFrame.new(0, 0, 0, r.X, u.X, z.X, r.Y, u.Y, z.Y, r.Z, u.Z, z.Z) + o
end

-- 1) Liste: viele, die alten an ihrem Platz, die Hälfte von Anfang an, jedes Level höchstens eine
do
	local ALT = { { "winken", 1 }, { "tanz", 1 }, { "jubel", 1 }, { "verbeugen", 2 }, { "robo", 13 }, { "wirbel", 17 }, { "gitarre", 23 }, { "salto", 28 } }
	local fest, gleich = true, ""
	for i, a in ALT do
		local g = Gesten.LISTE[i]
		if not g or g.id ~= a[1] or g.lv ~= a[2] then fest = false end
	end
	local frei, hoechst, level, namen = 0, 0, {} :: any, {} :: any
	for i, g in Gesten.LISTE do
		if g.lv <= 1 then frei += 1 elseif level[g.lv] then gleich ..= " Level " .. g.lv else level[g.lv] = true end
		if g.lv > 1 and Gesten.beiLevel(g.lv) ~= i then gleich ..= " " .. g.id end
		if namen[g.n] or namen[g.id] then gleich ..= " doppelt " .. g.n end
		namen[g.n], namen[g.id] = true, true
		hoechst = math.max(hoechst, g.lv)
	end
	local n = #Gesten.LISTE
	pruefe("Mindestens 24 Gesten; die acht alten behalten Nummer und Level; etwa die Hälfte ist von Anfang an offen, die letzte kommt bis Level 40", n >= 24 and fest and gleich == "" and frei >= n * 0.45 and frei <= n * 0.6 and hoechst <= 40, n .. " Gesten, " .. frei .. " sofort, letzte mit Level " .. hoechst .. gleich)
	-- Die Level-Straße nennt zu jedem Level das Beste zuerst: Eine Geste verdrängt dort weder den geschenkten Hut noch den neuen Rang
	local Ziele, eng = holen("shared/Ziele"), ""
	for _, g in Gesten.LISTE do
		if g.lv > 1 then
			local preise = Ziele.levelPreise({ level = 1, pr = 0, fl = 0, skins = {}, huete = {} }, g.lv)
			for _, x in preise do if x.art == "hut" or x.art == "rang" then eng ..= " " .. g.id .. " auf Level " .. g.lv .. ": " .. x.n end end
			if #preise > 4 then eng ..= " " .. g.id .. ": " .. #preise .. " Dinge auf Level " .. g.lv end
		end
	end
	pruefe("Keine Geste liegt auf einem Level mit Hut oder Rang; kein Level bringt mit Geste mehr als vier Dinge", eng == "", eng)
	local offen = true
	for i, g in Gesten.LISTE do offen = offen and Gesten.offen(i, g.lv) and not Gesten.offen(i, g.lv - 1) end
	pruefe("Gesperrtes und unsinnige Nummern gelten nicht als offen", offen and not Gesten.offen(0, 999) and not Gesten.offen(n + 1, 999) and not Gesten.offen(-3, 999))
end
if not gibtEs("client/Gestenwerk") then
	pruefe("Jede Geste ist neu bewegt (Gestenwerk.luau)", false, "fehlt")
	schluss()
end

local Bau, Werk, Haltung, Effekt, Leistung = holen("shared/Bau"), holen("client/Gestenwerk"), holen("client/Gestenhaltung"), holen("client/Gesteneffekt"), holen("client/Leistung")
local boden = M.Instance.new("Part") boden.Name = "Boden" boden.Size = V(4000, 2, 4000) boden.Position = V(0, -1, 0) boden.CanCollide = true boden.Anchored = true
local karte = M.inst("Folder", "Karte") karte.Parent = workspace boden.Parent = karte
Regung.start()
Regung.standgesten = false
local cam = workspace.CurrentCamera
cam.CFrame = M.CFrame.lookAt(V(6, 5, -10), V(0, 2, 0))
local function figur(name: string, waffe: any?, ort: any?, mass: number?): any
	local f = Bau.roboter({ name = name, farbe = C(214, 60, 52), akzent = C(61, 252, 255), waffe = waffe, mass = mass })
	f.Parent = workspace
	f.PrimaryPart.CFrame = M.CFrame.new(ort or V(0, 2.3, 0))
	return f
end

-- Kette der Gelenke bis zu den Stellen, die man sieht
local ZIELE = { "Kuppel", "Antennenkugel", "Bauch", "FaustR", "FaustL", "StiefelR", "StiefelL" }
local function kette(f: any): ({ any }, { [string]: any }, { any })
	local zu: { [any]: any } = {}
	for _, j in f:GetDescendants() do
		if j.ClassName == "Motor6D" or j.ClassName == "Weld" or j.ClassName == "WeldConstraint" then zu[j.Part1] = j end
	end
	local folge, drin, ziele = {}, {}, {} :: any
	local function rein(p: any)
		if p == f.PrimaryPart or drin[p] then return end
		local j = zu[p]
		assert(j, "Teil hängt nirgends: " .. p.Name)
		rein(j.Part0)
		drin[p] = true
		table.insert(folge, { p = p, q = j.Part0, j = j, fest = if j.ClassName == "WeldConstraint" then j.Part0.CFrame:Inverse() * j.Part1.CFrame else nil })
	end
	for _, n in ZIELE do
		local p = f:FindFirstChild(n)
		assert(p, n .. " fehlt")
		rein(p)
		ziele[n] = p
	end
	local gelenke = {}
	for _, j in f:GetDescendants() do
		if j.ClassName == "Motor6D" and string.sub(j.Name, 1, 2) == "G_" then table.insert(gelenke, j) end
	end
	return folge, ziele, gelenke
end
local F = figur("A")
local NIMM = {} -- diese Gesten werden vermessen
for _, g in Gesten.LISTE do
	if WER == "" or string.find("," .. WER .. ",", "," .. g.id .. ",", 1, true) then table.insert(NIMM, g) end
end
local FOLGE, TEIL, GELENKE = kette(F)
-- Lage der Teile im Raum der Wurzel
local function lagen(folge: { any }, wurzel: any): { [any]: any }
	local l: { [any]: any } = { [wurzel] = M.CFrame.new() }
	for _, x in folge do
		local q = l[x.q]
		if x.fest then
			q = q * x.fest
		else
			q = q * (x.j.C0 or M.CFrame.new())
			if x.j.ClassName == "Motor6D" and x.j.Transform then q = q * x.j.Transform end
			if x.j.C1 then q = q * x.j.C1:Inverse() end
		end
		l[x.p] = q
	end
	return l
end
M.lauf(0.6)
local r = Regung.von(F)
local GRUND = {} -- so steht er ohne Geste da
for _, j in GELENKE do GRUND[j] = j.Transform end
local function zurueck() for _, j in GELENKE do j.Transform = GRUND[j] end end
local STEHT = lagen(FOLGE, F.PrimaryPart)
local uhr = 1000
local function dauer(name: string): number
	local x = Haltung.LISTE[name]
	return if x.halt then math.max(4.5, math.min(x.dauer, 8)) + 0.5 else x.dauer
end
-- Lässt eine Geste laufen (von Hand, mit genau „hz“ Bildern je Sekunde) und ruft je Bild je(s, lage)
-- abbruch: loslaufen nach so vielen Sekunden; gerechnet wird dann erst ab kurz davor (alles hängt nur an der Zeit)
local function laufen(name: string, hz: number, bis: number, je: ((number, { [any]: any }) -> ())?, abbruch: number?): boolean
	uhr += 50
	r.geste, r.gesteWeg, r.gesteNach = nil, nil, nil
	zurueck()
	assert(Werk.start(r, name, uhr), name .. " lässt sich nicht starten")
	local n, aus = if abbruch then math.max(0, math.floor((abbruch - 0.05) * hz)) else 0, false
	while n / hz <= bis do
		local s = n / hz
		zurueck()
		if abbruch and s >= abbruch - 1e-6 then r.gesteWeg = r.gesteWeg or uhr + s end
		aus = Werk.stellen(r, uhr + s, 0) or aus
		if je then je(s, lagen(FOLGE, F.PrimaryPart)) end
		n += 1
		if aus then break end
	end
	if not aus and Werk.laeuft(r) then
		Werk.vergessen(r)
	end
	r.geste, r.gesteWeg, r.gesteNach = nil, nil, nil
	zurueck()
	return aus
end
local SICHT = {}
for _, n in ZIELE do table.insert(SICHT, TEIL[n]) end

-- 2) Jede Geste hat ihre Bewegung, bewegt die Figur deutlich, steht nie still und ist anders als alle anderen
local BILDER: { [string]: { any } } = {}
if an(2) then
	local fehlt, lahm, starr = "", "", ""
	for _, g in NIMM do
		local x = Haltung.LISTE[g.id]
		if not x then
			fehlt ..= " " .. g.id
			continue
		end
		local weit, still, laengst, vor = 0, 0, 0, nil :: any
		local folge = {}
		local d = dauer(g.id)
		laufen(g.id, 30, d, function(s, l)
			local ist, schnell = {}, 0
			for i, p in SICHT do
				ist[i] = l[p].p
				weit = math.max(weit, (ist[i] - STEHT[p].p).Magnitude)
				if vor then schnell = math.max(schnell, (ist[i] - vor[i]).Magnitude * 30) end
			end
			if vor and s < d - 0.3 then
				still = if schnell < 0.035 then still + 1 / 30 else 0
				laengst = math.max(laengst, still)
			end
			vor = ist
			table.insert(folge, ist)
		end)
		BILDER[g.id] = folge
		if weit < 1 then lahm ..= string.format(" %s %.2f", g.id, weit) end
		if laengst > 0.34 then starr ..= string.format(" %s %.2f s", g.id, laengst) end
		if ZEIG then print(string.format("    %-12s %.1f s, weitester Weg %.2f, längste Ruhe %.2f s", g.id, d, weit, laengst)) end
	end
	pruefe("Zu jeder Geste der Liste gibt es eine Bewegung", fehlt == "", fehlt)
	pruefe("Jede Geste bewegt Kopf, Hände oder Füße um mindestens einen Stud", lahm == "", lahm)
	pruefe("Keine Pose friert ein: Irgendetwas ist immer in Bewegung", starr == "", starr)
	-- Abstand zweier Gesten: an 16 gleich verteilten Augenblicken, im Mittel über alle Stellen
	local nah, paar = math.huge, ""
	for a = 1, #NIMM do
		for b = a + 1, #NIMM do
			local x, y = BILDER[NIMM[a].id], BILDER[NIMM[b].id]
			if not x or not y then continue end
			local summe = 0
			for k = 1, 16 do
				local p, q = x[1 + math.floor((#x - 1) * (k - 0.5) / 16)], y[1 + math.floor((#y - 1) * (k - 0.5) / 16)]
				for i in SICHT do summe += (p[i] - q[i]).Magnitude end
			end
			summe /= 16 * #SICHT
			if summe < nah then nah, paar = summe, NIMM[a].id .. " – " .. NIMM[b].id end
		end
	end
	pruefe("Alle Gesten sind deutlich verschieden", nah > 0.25, string.format("am ähnlichsten: %s, im Mittel %.2f Studs", paar, nah))
end

-- 3) Keine Sprünge: Bei 240 Bildern je Sekunde ist jeder Schritt klein (ein Sprung bliebe groß, so fein man auch rechnet). Die schnellste Faust macht 48 Studs je Sekunde
local function messe(name: string, abbruch: number?, bis: number, hz: number): (number, string, number, string)
	local weg, wo, dreh, gelenk = 0, "", 0, ""
	local vor: any, vorG = nil, {}
	laufen(name, hz, bis, function(s, l)
		for i, p in SICHT do
			if vor then
				local w = (l[p].p - vor[i]).Magnitude
				if w > weg then weg, wo = w, string.format("%s bei %.2f s", p.Name, s) end
			end
		end
		vor = {}
		for i, p in SICHT do vor[i] = l[p].p end
		for _, j in GELENKE do
			local t, a = j.Transform, vorG[j]
			if a then
				local w = math.acos(math.clamp(((a.r:Dot(t.r) + a.u:Dot(t.u) + a.b:Dot(t.b)) - 1) / 2, -1, 1))
				if w > dreh then dreh, gelenk = w, string.format("%s bei %.2f s", j.Name, s) end
			end
			vorG[j] = t
		end
	end, abbruch)
	return weg, wo, dreh, gelenk
end
if an(3) then
	local schlimm, max1, max2 = "", 0, 0
	for _, g in NIMM do
		local weg, wo, dreh, gelenk = messe(g.id, nil, dauer(g.id) + 0.1, 240)
		max1, max2 = math.max(max1, weg), math.max(max2, dreh)
		if weg > 0.2 then schlimm ..= string.format("\n      %s: %s %.2f Studs je 1/240 s", g.id, wo, weg) end
		if dreh > 0.25 then schlimm ..= string.format("\n      %s: %s %.2f rad je 1/240 s", g.id, gelenk, dreh) end
		if ZEIG then print(string.format("    %-12s %s %.3f, %s %.3f", g.id, wo, weg, gelenk, dreh)) end
	end
	pruefe("Keine Geste springt: kein Teil und kein Gelenk macht einen Satz", schlimm == "", string.format("größter Schritt je 1/240 s: %.3f Studs, %.3f rad", max1, max2) .. schlimm)
end

-- 4) Füße, Hände, Kopf: nichts steckt tief im Boden; wer fest steht, dessen Fuß rutscht nicht
if an(4) then
	local tief, info, rutscht = 0, "", ""
	local STAND: { [string]: string } = { winken = "L", verbeugen = "L", gitarre = "R", boxen = "L", wellen = "R", hula = "L", stirn = "L", applaus = "R", karate = "L", muskeln = "R", salut = "L", schlagzeug = "L", dj = "R" }
	local EIGEN: { [string]: number } = { karate = 0.08, salut = 0.14 } -- da setzt auch dieser Fuß einmal um
	for _, g in NIMM do
		local gTief, gWo = 0, ""
		local stand = STAND[g.id]
		local p0: any, weg = nil, 0
		laufen(g.id, 60, dauer(g.id), function(s, l)
			for _, n in ZIELE do
				local p = TEIL[n]
				local c, h = l[p], p.Size / 2
				local y = if n == "StiefelR" or n == "StiefelL" then c.p.Y - math.abs(c.r.Y) * h.X - math.abs(c.u.Y) * h.Y - math.abs(c.b.Y) * h.Z else c.p.Y - math.min(h.X, h.Y, h.Z) * (if n == "Kuppel" then 0.9 else 0.8)
				local t = -2.3 - y
				if t > gTief then gTief, gWo = t, string.format("%s %s bei %.2f s", g.id, n, s) end
			end
			if stand and s > 0.55 and s < dauer(g.id) - 0.5 then
				-- die Spitze des Stiefels: Um sie rollt der Fuß ab
				local p = TEIL["Stiefel" .. stand]
				local q = l[p] * V(0, -p.Size.Y / 2, -p.Size.Z / 2)
				if p0 then weg = math.max(weg, V(q.X - p0.X, 0, q.Z - p0.Z).Magnitude) else p0 = q end
			end
		end)
		if gTief > tief then tief = gTief info = gWo end
		if ZEIG then print(string.format("    %-12s %.2f im Boden (%s), Standfuß wandert %.2f", g.id, gTief, gWo, weg)) end
		if weg > (EIGEN[g.id] or 0.05) + 0.03 then rutscht ..= string.format(" %s %.2f", g.id, weg) end
	end
	pruefe("Nichts steckt tief im Boden (Füße, Fäuste, Kopf, Antenne)", tief < 0.14, string.format("am tiefsten %.2f: %s", tief, info))
	pruefe("Der Standfuß bleibt stehen, auch wenn Hüfte und Arme arbeiten", rutscht == "", rutscht)
end

-- 5) Gleich bei 30, 60 und 120 Bildern
if an(5) then
	local schief, groesst = "", 0
	for _, g in NIMM do
		local soll = {}
		for _, hz in { 120, 60, 30 } do
			laufen(g.id, hz, dauer(g.id) - 0.02, function(s, l)
				local k = math.floor(s * 10 + 0.5)
				if math.abs(s * 10 - k) > 1e-4 then return end
				local da = soll[k]
				if not da then
					da = {}
					for i, p in SICHT do da[i] = l[p].p end
					soll[k] = da
				else
					for i, p in SICHT do
						local w = (l[p].p - da[i]).Magnitude
						groesst = math.max(groesst, w)
						if w > 0.002 and not string.find(schief, g.id, 1, true) then schief ..= string.format(" %s %.3f bei %.1f s und %d Bildern", g.id, w, s, hz) end
					end
				end
			end)
		end
	end
	pruefe("Jede Geste sieht bei 30, 60 und 120 Bildern je Sekunde gleich aus", schief == "", string.format("größter Unterschied %.4f", groesst) .. schief)
end

-- 6) Abbruch in jedem Augenblick: weich, in gut einer Viertelsekunde vorbei, danach steht er da wie vorher
if an(6) then
	local schlimm, lang, rest, zahl = "", "", "", 0
	for _, g in NIMM do
		local d = dauer(g.id)
		local ab = 0.05
		while ab < d - 0.1 do
			zahl += 1
			local weg, wo, dreh, gelenk = messe(g.id, ab, ab + 0.5, 120)
			if (weg > 0.5 or dreh > 0.65) and not string.find(schlimm, g.id, 1, true) then schlimm ..= string.format("\n      %s abgebrochen bei %.2f: %s %.2f / %s %.2f", g.id, ab, wo, weg, gelenk, dreh) end
			local letzt: any, ende = nil, 0
			local aus = laufen(g.id, 60, ab + 0.5, function(s, l) letzt, ende = l, s end, ab)
			if not aus or ende - ab > 0.3 then lang ..= string.format(" %s %.2f", g.id, ende - ab) end
			for i, p in SICHT do
				if (letzt[p].p - STEHT[p].p).Magnitude > 1e-3 then
					rest ..= " " .. g.id
					break
				end
			end
			ab += 0.37
		end
	end
	pruefe("Abbruch in jedem Augenblick: kein Ruck auf dem Weg zurück", schlimm == "", zahl .. " Abbrüche" .. schlimm)
	pruefe("Abbruch: spätestens nach 0,3 s ist die Geste vorbei und jedes Gelenk wieder in der Grundhaltung", lang == "" and rest == "", lang .. rest)
end

-- 7) Im echten Ablauf (Regung.luau): starten, ineinander wechseln, loslaufen, Waffe, Aufräumen
if an(7) then
	local function bild(sek: number, je: (() -> ())?) M.lauf(sek, je) end
	local hum, w = F:FindFirstChildOfClass("Humanoid"), F.PrimaryPart
	hum.WalkSpeed = 17
	zurueck()
	bild(0.3)
	local nichts, weiter, spaet = "", "", ""
	for _, g in NIMM do
		if not Regung.geste(F, g.id) then nichts ..= " " .. g.id end
		bild(0.9)
		if r.geste ~= g.id or not Werk.laeuft(r) then nichts ..= " " .. g.id end
		hum:Move(V(1, 0, 0))
		bild(0.6)
		if r.geste ~= nil or Werk.laeuft(r) then weiter ..= " " .. g.id end
		if F:FindFirstChild("GestenZeug") then spaet ..= " " .. g.id end
		hum:Move(V(0, 0, 0))
		w.CFrame = M.CFrame.new(V(0, 2.3, 0))
		bild(0.4)
	end
	pruefe("Jede Geste beginnt über Regung.geste, Loslaufen beendet sie", nichts == "" and weiter == "", nichts .. " /" .. weiter)
	pruefe("Nach dem Loslaufen ist kein Gerät mehr da", spaet == "" and Effekt.aktiv() == 0, spaet .. " " .. Effekt.aktiv())
	-- bleibende laufen weiter, die anderen enden von selbst
	local falsch = ""
	for _, g in NIMM do
		local x = Haltung.LISTE[g.id]
		if x.dauer > 5 and not x.halt then continue end
		Regung.geste(F, g.id)
		bild(x.dauer + 0.4)
		if (r.geste == g.id) ~= (x.halt == true) then falsch ..= " " .. g.id end
	end
	pruefe("Tänze, Sitzen, Schlafen … gehen weiter, bis man sich bewegt; die übrigen enden von selbst", falsch == "", falsch)
	-- eine Geste in die andere
	local folge, groesst, wo = lagen(FOLGE, w), 0, ""
	for i = 1, #NIMM do
		local g = NIMM[(i * 7) % #NIMM + 1]
		Regung.geste(F, g.id)
		bild(0.8, function()
			local l = lagen(FOLGE, w)
			for _, n in { "Kuppel", "Bauch" } do
				local s = (l[TEIL[n]].p - folge[TEIL[n]].p).Magnitude
				if s > groesst then groesst, wo = s, g.id .. " " .. n end
			end
			folge = l
		end)
	end
	pruefe("Mitten in einer Geste die nächste drücken: Kopf und Rumpf gehen weich hinüber", groesst < 1.2, string.format("größter Schritt je Bild (0,03 s) %.2f: %s", groesst, wo))
	hum:Move(V(1, 0, 0)) bild(0.7) hum:Move(V(0, 0, 0)) bild(0.5)
	pruefe("Unbekannte Namen tun nichts", Regung.geste(F, "quatsch") == false and Regung.geste(F, "") == false and r.geste == nil)
	-- mit Waffe (Treppchen): solange weggesteckt, danach wieder da
	local B = figur("B", 6, V(8, 2.3, 0))
	bild(0.6)
	local rb = Regung.von(B)
	local function zu(): number
		local n = 0
		for _, t in B:FindFirstChild("Waffe"):GetDescendants() do if t:IsA("BasePart") and t.LocalTransparencyModifier > 0.5 then n += 1 end end
		return n
	end
	local vorher = zu()
	Regung.geste(B, "gitarre", true)
	bild(1)
	local weg = zu()
	local humB = B:FindFirstChildOfClass("Humanoid")
	humB.WalkSpeed = 17
	humB:Move(V(-1, 0, 0)) -- im Blick der Kamera bleiben
	bild(0.7)
	pruefe("Mit Waffe in der Hand: während der Geste unsichtbar, danach wieder da", vorher == 0 and weg > 3 and zu() == 0 and rb.geste == nil, string.format("%d / %d / %d", vorher, weg, zu()))
	B:Destroy()
	-- auf dem Treppchen: niemand läuft von seiner Stufe
	local T = figur("T", nil, V(-8, 2.3, 0))
	bild(0.5)
	local fT, zT = kette(T)
	local seit = 0
	for _, name in { "zombie", "gleiten" } do
		Regung.geste(T, name, true)
		bild(5, function() local p = lagen(fT, T.PrimaryPart)[zT.Bauch].p seit = math.max(seit, V(p.X, 0, p.Z).Magnitude) end)
	end
	pruefe("Auf dem Siegertreppchen gehen Zombie-Gang und Gleitschritt auf der Stelle", seit < 0.7, string.format("%.2f Studs von der Mitte", seit))
	T:Destroy()
	bild(0.5)
end

-- 8) Geräte aus Licht: Obergrenze je Grafikstufe, stören nichts, verschwinden mit ihrer Figur
if an(8) then
	local stufe0 = Leistung.stufe
	local text, ok = "", true
	local teileVor = 0
	for stufe = 1, 3 do
		Leistung.stufe = stufe
		local leute = {}
		for i = 1, 12 do table.insert(leute, figur("D" .. i, nil, V(-22 + i * 3.5, 2.3, 8))) end
		M.lauf(0.4)
		for i, f in leute do Regung.geste(f, if i % 2 == 0 then "dj" else "schlagzeug") end
		M.lauf(1)
		local mit, teile, stoert = 0, 0, 0
		for _, f in leute do
			local z = f:FindFirstChild("GestenZeug")
			if z then
				mit += 1
				for _, p in z:GetDescendants() do
					if p:IsA("BasePart") then
						teile += 1
						if p.CanCollide ~= false or p.CanQuery ~= false or p.CanTouch ~= false or p.CastShadow ~= false then stoert += 1 end
					end
				end
			end
		end
		if mit > Effekt.HOECHSTENS[stufe] or mit == 0 or stoert > 0 or teile > 24 * mit or Effekt.aktiv() ~= mit then ok = false end
		text ..= string.format("Stufe %d: %d von 12 mit Gerät, %d Teile; ", stufe, mit, teile)
		-- mitten im Spiel verschwinden alle
		for _, f in leute do f:Destroy() end
		M.lauf(0.4)
		if Effekt.aktiv() ~= 0 then ok = false text ..= "ZÄHLT WEITER " end
	end
	Leistung.stufe = stufe0
	pruefe("Geräte aus Licht: begrenzt je Grafikstufe, stoßen nirgends an, gehen mit der Figur", ok, text)
	local falsch, kennt = "", { ton = true, staub = true, ring = true, funken = true, glut = true, dampf = true, licht = true, saeule = true, feuerwerk = true } :: any
	local TN = holen("client/Ton")
	for name, x in Haltung.LISTE do
		if x.zeug and not Effekt.ZEUG[x.zeug] then falsch ..= " " .. name .. ":" .. x.zeug end
		for _, m in x.marken or {} do
			if not kennt[m.was] then falsch ..= " " .. name .. ":" .. m.was end
			if m.was == "ton" and (not TN.DATEN or not TN.DATEN[m.ton]) and TN.DATEN then falsch ..= " " .. name .. ":" .. tostring(m.ton) end
			if m.was == "ton" and (m.laut or 1) > 0.35 then falsch ..= " " .. name .. " zu laut" end
			if not x.periode and m.t > x.dauer then falsch ..= " " .. name .. " zu spät" end
		end
	end
	pruefe("Alle Geräte, Effekte und Töne gibt es, die Töne sind leise", falsch == "", falsch)
	-- Besucher der Lobby und fremde Figuren ohne Spieler bleiben stumm
	local Kasten = holen("client/Effektkasten")
	local toene, ton0 = 0, Kasten.ton
	Kasten.ton = function(...: any) toene += 1 return nil end
	local S = figur("Besucher", nil, V(0, 2.3, 8))
	M.lauf(0.3)
	Regung.geste(S, "salto")
	M.lauf(1.8)
	local still = toene
	local echt = ICH
	local char0 = echt.Character
	echt.Character = S
	Regung.geste(S, "salto")
	M.lauf(1.8)
	echt.Character = char0
	Kasten.ton = ton0
	pruefe("Besucher machen Gesten lautlos, die eigene Figur hört man", still == 0 and toene >= 2, still .. " / " .. toene)
	S:Destroy()
	M.lauf(0.3)
end
F:Destroy()
M.lauf(0.3)

-- 9) Kleine Bilder: jede Nummer hat ihr Bild, keine zwei Nummern geraten durcheinander
if an(9) then
	local AB, PB = holen("client/Buehne"), holen("client/PerkBild")
	local fehlt, viele, arten = "", 0, {}
	for nr, g in Gesten.LISTE do
		local vp = M.inst("ViewportFrame", "B")
		local b = AB.teil(vp, Gesten.BILD + nr)
		local n, summe = 0, 0
		for _, p in vp:GetDescendants() do if p:IsA("BasePart") then n += 1 summe += p.Position.X * 3 + p.Position.Y * 7 + p.Position.Z * 11 end end
		viele = math.max(viele, n)
		if not b or n < 20 or not b.mitte or not b.weit then fehlt ..= " " .. g.id end
		local key = string.format("%.2f", summe)
		if arten[key] then fehlt ..= " gleich " .. g.id end
		arten[key] = true
		vp:Destroy()
	end
	local RD = holen("shared/RaketenDaten")
	local raketen = 0
	for _, x in RD do if type(x) == "table" and #x > raketen then raketen = #x end end
	local frei = true
	for nr in Gesten.LISTE do if PB.TEILE[Gesten.BILD + nr] then frei = false end end
	pruefe("Jede Geste hat ihr eigenes Bild, ihre Nummern stoßen mit keinem anderen Bild zusammen", fehlt == "" and frei and Gesten.BILD > PB.RAKETE + raketen and viele <= 60 and PB.gibt(Gesten.BILD + 1), string.format("höchstens %d Teile", viele) .. fehlt)
end

-- 10) Leiste: vier Seiten, Tasten, Wischen, Controller; passt auf Rechner und Handy
if an(10) then
	local GL = holen("client/GestenLeiste")
	local pl = ICH
	local UIS, GS = game:GetService("UserInputService"), game:GetService("GuiService")
	local halle = M.inst("Model", "Lobby")
	local b = M.inst("Part", "Boden") b.Position = V(0, 0, 0) b.Parent = halle halle.Parent = workspace
	local ich = figur("Ich", nil, V(0, 2.3, 0))
	pl.Character = ich
	local gesagt, art = {}, "tastatur"
	local Gui: any = { profil = nil, menuOffen = false, modusOffen = false, filmOffen = false, eingabe = function() return art end, meldung = function(t: string) table.insert(gesagt, t) end }
	local level = 40
	local Ziele = holen("shared/Ziele")
	Ziele.gesamt = function() return level end
	Gui.profil = {}
	local K, IT = M.Enum.KeyCode, M.Enum.UserInputType
	GL.start(Gui)
	M.lauf(0.6)
	local sg = pl:WaitForChild("PlayerGui"):FindFirstChild("Gesten")
	local leiste, knopf = sg.GestenLeiste, sg.GestenKnopf
	local ri = Regung.von(ich)
	local function taste(k: any, verarbeitet: boolean?) UIS.InputBegan:Fire({ KeyCode = k, UserInputType = if art == "pad" then IT.Gamepad1 else IT.Keyboard, Position = V(0, 0, 0) }, verarbeitet == true) end
	local function bilder(): number
		local n = 0
		for _, x in sg:GetDescendants() do if x.ClassName == "ViewportFrame" then n += 1 end end
		return n
	end
	-- jede Geste ist über die Seiten zu finden, mit Namen
	GL.zeigen(true)
	local da, seiten = {}, GL.seiten
	for s = 1, seiten do
		GL.blaettern(s)
		for i = 1, 8 do
			local k = leiste:FindFirstChild("Geste" .. i)
			if k.Visible then for _, x in k:GetChildren() do if x.ClassName == "TextLabel" then da[x.Text] = true end end end
		end
	end
	local fehlt = ""
	for _, g in Gesten.LISTE do if not da[g.n] then fehlt ..= " " .. g.n end end
	pruefe("Leiste: Auf den Seiten findet man jede Geste mit Namen", fehlt == "" and seiten == math.ceil(#Gesten.LISTE / 8), seiten .. " Seiten" .. fehlt)
	-- blättern im Kreis, Pfeiltasten, L1/R1
	GL.blaettern(1)
	taste(K.Left)
	local links = GL.seite
	taste(K.Right)
	local rechts = GL.seite
	art = "pad"
	taste(K.ButtonR1, true)
	local r1 = GL.seite
	taste(K.ButtonL1, true)
	local l1 = GL.seite
	art = "tastatur"
	leiste.Weiter.Activated:Fire()
	local weiter = GL.seite
	leiste.Zurueck.Activated:Fire()
	local zur = GL.seite
	leiste.Seite3.Activated:Fire()
	local drei = GL.seite
	pruefe("Leiste: Blättern mit Knöpfen, Punkten, Pfeiltasten, L1 und R1", links == seiten and rechts == 1 and r1 == 2 and l1 == 1 and weiter == 2 and zur == 1 and drei == 3, table.concat({ links, rechts, r1, l1, weiter, zur, drei }, " "))
	-- die Zifferntasten gelten für die gezeigte Seite, auch wenn die Leiste wieder zu ist
	local function macht(tun: () -> ()): string
		M.lauf(0.8)
		tun()
		M.lauf(0.1)
		return tostring(ri.geste)
	end
	GL.blaettern(2)
	GL.zeigen(false)
	local neun = macht(function() taste(K.One) end)
	GL.blaettern(1)
	local acht = macht(function() taste(K.Eight) end)
	pruefe("Leiste: Die Tasten 1 bis 8 machen die Gesten der zuletzt gezeigten Seite", neun == Gesten.LISTE[9].id and acht == Gesten.LISTE[8].id, neun .. " / " .. acht)
	-- gesperrt
	level = 1
	GL.blaettern(1)
	local zu8 = macht(function() ri.geste = nil taste(K.Eight) end)
	local sagt = gesagt[#gesagt] or ""
	pruefe("Leiste: Gesperrtes bleibt zu und sagt, ab welchem Level es kommt", zu8 ~= "salto" and string.find(sagt, "28", 1, true) ~= nil, sagt)
	-- antippen und wischen
	M.lauf(1)
	art = "finger"
	GL.zeigen(true)
	GL.blaettern(1)
	local k1 = leiste.Geste2
	local m = k1.AbsolutePosition + k1.AbsoluteSize / 2
	local function finger(von: any, bis: any)
		local ein = { KeyCode = K.Unknown, UserInputType = IT.Touch, Position = V(von.X, von.Y, 0) }
		UIS.InputBegan:Fire(ein, true)
		local aus = { KeyCode = K.Unknown, UserInputType = IT.Touch, Position = V(bis.X, bis.Y, 0) }
		k1.Activated:Fire(aus, 1)
		UIS.InputEnded:Fire(aus, true)
		M.lauf(0.05)
	end
	finger(m, m - M.Vector2.new(70, 4))
	local gewischt, nochOffen = GL.seite, GL.offen
	finger(m, m + M.Vector2.new(80, -6))
	local zurueckGewischt = GL.seite
	finger(m, m + M.Vector2.new(6, 3))
	M.lauf(0.1)
	pruefe("Handy: Wischen blättert und wählt nichts aus, Antippen macht die Geste und schließt die Leiste", gewischt == 2 and nochOffen and zurueckGewischt == 1 and not GL.offen and ri.geste == Gesten.LISTE[2].id, string.format("%d %s %d %s %s", gewischt, tostring(nochOffen), zurueckGewischt, tostring(GL.offen), tostring(ri.geste)))
	-- kleine Roboter: acht, bewegen sich, bleiben nicht liegen
	Leistung.stufe = 3
	M.lauf(1)
	GL.zeigen(true)
	M.lauf(0.2)
	local acht1 = bilder()
	local function spur(): { any }
		local l = {}
		for _, x in leiste.Geste1:GetDescendants() do if x:IsA("BasePart") then table.insert(l, x.CFrame.p) end end
		return l
	end
	local s1 = spur() M.lauf(0.4) local s2 = spur()
	local bewegt = 0
	for i, p in s1 do bewegt = math.max(bewegt, if s2[i] then (p - s2[i]).Magnitude else 0) end
	Leistung.stufe = 1
	M.lauf(0.6)
	local s3 = spur() M.lauf(0.4) local s4 = spur()
	local ruhig = 0
	for i, p in s3 do ruhig = math.max(ruhig, (p - s4[i]).Magnitude) end
	local teile0 = M.zaehler.Part or 0
	for s = 1, seiten do GL.blaettern(s) end
	GL.zeigen(false)
	local null = bilder()
	for _ = 1, 4 do GL.zeigen(true) GL.zeigen(false) end
	local mehr = (M.zaehler.Part or 0) - teile0
	pruefe("Leiste: acht kleine Roboter führen vor (auf „Niedrig“ stehen sie), zu bleibt keiner im Bild, öffnen und schließen baut nichts neu", acht1 == 8 and null == 0 and bewegt > 0.1 and ruhig < 1e-6 and mehr < 90, string.format("%d offen, %d zu, %.2f bewegt, %.3f auf Niedrig, %d Teile neu", acht1, null, bewegt, ruhig, mehr))
	Leistung.stufe = 3
	-- Anordnung
	local krumm = ""
	for _, g in { { 1280, 720 }, { 844, 390 }, { 667, 375 }, { 568, 320 }, { 1920, 1080 } } do
		cam.ViewportSize = M.Vector2.new(g[1], g[2])
		GL.zeigen(true)
		M.lauf(0.6)
		local name = g[1] .. "x" .. g[2]
		local l = {}
		for _, x in leiste:GetChildren() do if x:IsA("GuiObject") and x.Visible then table.insert(l, x) end end
		table.insert(l, knopf)
		if #l ~= 8 + 2 + seiten + 1 then krumm ..= " " .. name .. " Zahl " .. #l end
		for i, a in l do
			local p, s = a.AbsolutePosition, a.AbsoluteSize
			if p.X < 0 or p.Y < 0 or p.X + s.X > g[1] + 0.01 or p.Y + s.Y > g[2] + 0.01 then krumm ..= " " .. name .. " hinaus " .. a.Name end
			if g[1] >= 667 and a ~= knopf and (s.X < 40 or s.Y < 28) then krumm ..= string.format(" %s %s nur %dx%d", name, a.Name, s.X, s.Y) end
			for j = i + 1, #l do
				local q, t = l[j].AbsolutePosition, l[j].AbsoluteSize
				if p.X < q.X + t.X - 0.01 and q.X < p.X + s.X - 0.01 and p.Y < q.Y + t.Y - 0.01 and q.Y < p.Y + s.Y - 0.01 then krumm ..= " " .. name .. " " .. a.Name .. "/" .. l[j].Name end
			end
		end
		-- Schild, Nummer, Bild und Name auf der Kachel
		for i = 1, 8 do
			local k = leiste:FindFirstChild("Geste" .. i)
			local o, h = k.AbsolutePosition, k.AbsoluteSize
			local worte = {}
			for _, x in k:GetChildren() do
				if x.ClassName == "TextLabel" and x.Visible then
					local p, s = x.AbsolutePosition, x.AbsoluteSize
					if p.X < o.X or p.Y < o.Y or p.X + s.X > o.X + h.X + 0.01 or p.Y + s.Y > o.Y + h.Y + 0.01 then krumm ..= " " .. name .. " ragt " .. x.Text end
					for _, y in worte do
						local q, t = y.AbsolutePosition, y.AbsoluteSize
						if p.X < q.X + t.X - 0.01 and q.X < p.X + s.X - 0.01 and p.Y < q.Y + t.Y - 0.01 and q.Y < p.Y + s.Y - 0.01 then krumm ..= " " .. name .. " " .. x.Text .. "/" .. y.Text end
					end
					table.insert(worte, x)
				end
			end
		end
		local hoch = leiste.AbsoluteSize.Y / g[2]
		if hoch > 0.42 then krumm ..= string.format(" %s deckt %d %%", name, hoch * 100) end
		GL.zeigen(false)
	end
	pruefe("Leiste auf 1280×720, 844×390, 667×375 (und 568×320, 1920×1080): nichts überlappt, nichts ragt hinaus, große Tippflächen", krumm == "", krumm)
end
schluss()
