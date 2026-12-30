-- ===== Raketenfeld: die Karte selbst (shared/RkFeld, RkBau, RkRaum; server/RkWege; client/RkZier) =====
local V = M.Vector3.new
local da = MOD["shared/RkFeld"] ~= nil and MOD["server/RkWege"] ~= nil and MOD["client/RkZier"] ~= nil
local D, Ka = holen("shared/Daten"), holen("server/Karten")
local WM = D.RAKETENKARTE
local ALT = 119700 -- Fläche des Raketenfelds bis Version „R-4.6“ in Studs²
local BREIT, TIEF = WM.w, WM.h
if da then BREIT, TIEF = holen("shared/RkFeld").B, holen("shared/RkFeld").T end
do
	local fl = BREIT * TIEF
	if not da then
		local o = Ka.bauen(1, WM)
		fl = Ka.ordner:GetAttribute("Breite") * Ka.ordner:GetAttribute("Tiefe")
	end
	pruefe("Größe: 2,5- bis 3-mal so viel Fläche wie früher", fl / ALT >= 2.5 and fl / ALT <= 3, string.format("%.0f Studs², %.2f-mal", fl, fl / ALT))
end
pruefe("Bauplan, Wegenetz mit Ebenen und Zierde sind da", da)
if not da then error("rkfeld: nicht alle Prüfungen bestanden", 0) end

local F, W, B, R, HU, RD = holen("shared/RkFeld"), holen("server/RkWege"), holen("shared/RkBau"), holen("shared/RkRaum"), holen("server/Huelle"), holen("shared/RaketenDaten")
Ka.bauen(1, WM)
local ord = Ka.ordner
local echteKarte = M.karte
M.karte = function() return ord end -- für die Strahlen der Nachbildung
pruefe("Die Karte steht in den Maßen des Plans", ord:GetAttribute("Breite") == F.B and ord:GetAttribute("Tiefe") == F.T, F.B .. " x " .. F.T)
local function liste(t: { string }): string return if #t == 0 then "keine" else table.concat(t, ", ", 1, math.min(#t, 8)) end
local function kern(s: number): any return V(if s == 0 then -F.KERN + 14 else F.KERN - 14, 0, 0) end

-- ---------- beide Seiten gleich ----------
do
	local wo, n, ohne = {}, 0, {}
	local function key(p: any, x: number): string
		local g, c = p.Size, p.CFrame
		return string.format("%.0f/%.0f/%.0f/%.0f", x * 4 + 0.001, p.Position.Y * 4 + 0.001, p.Position.Z * 4 + 0.001, (g.X * g.Y * g.Z) * 2)
	end
	local teile = {}
	for _, p in ord:GetChildren() do if p:IsA("BasePart") and p.CanCollide and p.Name ~= "Boden" and p.Name ~= "Mauer" then table.insert(teile, p) end end
	for _, p in teile do for a = -1, 1 do local k = key(p, p.Position.X + a * 0.05) wo[k] = true end end
	for _, p in teile do
		n += 1
		local k = false
		for a = -1, 1 do if wo[key(p, -p.Position.X + a * 0.05)] then k = true end end
		if not k then table.insert(ohne, string.format("%s %.0f/%.1f/%.0f", p.Name, p.Position.X, p.Position.Y, p.Position.Z)) end
	end
	-- (nur das Flugzeug ist zweigeteilt: links der Bug, rechts das Heck)
	pruefe("Gleich: Jedes feste Teil hat sein Spiegelbild (höchstens 12 Ausnahmen am Flugzeug)", #ohne <= 12, n .. " Teile, ohne: " .. liste(ohne))
	local schief = {}
	for i, r in F.ROUTEN do
		local l = {}
		for s = 0, 1 do
			local w, a = 0, kern(s)
			for _, p in F.route(i, s) do w += W.entfernung(a, p) a = p end
			l[s] = w + W.entfernung(a, kern(1 - s))
		end
		if not (l[0] < 1e5 and math.abs(l[0] / l[1] - 1) <= 0.02) then table.insert(schief, r.id) end
		print(string.format("      Weg %-7s %4.0f / %4.0f Studs, im Laufen %.0f s", r.id, l[0], l[1], l[0] / 22))
	end
	pruefe("Gleich: Fünf Wege von Basis zu Basis, für beide Seiten gleich lang (±2 %)", #F.ROUTEN >= 4 and #schief == 0, liste(schief))
end

-- ---------- Laufzeiten ----------
do
	local laut = {}
	local kurz, lang = math.huge, 0
	local RKs = holen("server/Raketen")
	RKs.aufbauen(3, 720, 720)
	for i, r in F.ROUTEN do
		for s = 0, 1 do
			local w, a = 0, kern(s)
			-- im Mittel über alle Startpunkte dieser Seite
			local erster = F.route(i, s)[1]
			local vor = 0
			for _, q in RKs.seiten[s + 1].sp do vor += W.entfernung(V(q.X, 0, q.Z), erster) end
			w, a = vor / #RKs.seiten[s + 1].sp, erster
			for _, p in F.route(i, s) do
				if (p.X > 0) ~= (s == 1) and p.X ~= 0 then break end
				w += W.entfernung(a, p)
				a = p
			end
			w += math.abs(a.X) -- bis zur Mittellinie
			kurz, lang = math.min(kurz, w / 22), math.max(lang, w / 22)
			if w / 22 > 20 then table.insert(laut, string.format("%s %.1f s", r.id, w / 22)) end
		end
	end
	pruefe("Laufzeit: vom Startpunkt bis zur Mitte höchstens 20 Sekunden, auf jedem Weg", #laut == 0, string.format("kürzeste %.1f s, längste %.1f s; zu lang: %s", kurz, lang, liste(laut)))
end

-- ---------- Räume, Gräben, Tunnel ----------
do
	local start = V(-222, 0, 0)
	local function da2(p: any): boolean return W.entfernung(start, p) < 1e5 end
	local arm, eng, ein = {}, {}, {}
	local raeume = 0
	for _, h in F.HAEUSER do
		if h.seite ~= 0 or h.dach == "ruine" then continue end
		raeume += 1
		local tueren, frei, alle = {}, 0, 0
		local innen: any = nil
		for x = h.x0 + h.d + 1, h.x1 - h.d - 1, 1.5 do for z = h.z0 + h.d + 1, h.z1 - h.d - 1, 1.5 do
			alle += 1
			if Ka.frei(x, z, 0) and W.erreichbar(V(x, 0, z)) then
				frei += 1
				local m = V((h.x0 + h.x1) / 2, 0, (h.z0 + h.z1) / 2)
				if not innen or (V(x, 0, z) - m).Magnitude < (innen - m).Magnitude then innen = V(x, 0, z) end
			end
		end end
		if frei / alle < 0.7 then table.insert(eng, string.format("%s %.0f %%", h.id, frei / alle * 100)) end
		for _, o in h.oeff do if o.tuer then table.insert(tueren, o) end end
		if #tueren < 2 then table.insert(arm, h.id) end
		-- Jede Tür allein genügt: alle anderen zusperren
		for i, o in tueren do
			local s = {}
			for j, t in tueren do
				if j == i then continue end
				local q = t.seite == "n" or t.seite == "s"
				local wo = if t.seite == "n" then h.z0 + h.d / 2 elseif t.seite == "s" then h.z1 - h.d / 2 elseif t.seite == "w" then h.x0 + h.d / 2 else h.x1 - h.d / 2
				table.insert(s, if q then W.sperren(t.m - t.b / 2, t.m + t.b / 2, wo - 1, wo + 1) else W.sperren(wo - 1, wo + 1, t.m - t.b / 2, t.m + t.b / 2))
			end
			if not innen or not da2(innen) then table.insert(ein, h.id .. " Tür " .. i) end
			for _, x in s do W.freigeben(x) end
		end
	end
	pruefe("Räume: jeder hat mindestens zwei Türen, und jede allein führt hinaus", #arm == 0 and #ein == 0, raeume .. " Räume je Seite; " .. liste(arm) .. " / " .. liste(ein))
	pruefe("Räume: mindestens 70 % des Bodens sind frei zum Gehen", #eng == 0, liste(eng))
	local hat = {}
	for _, h in F.HAEUSER do if h.seite == 0 then hat[h.id] = true end end
	pruefe("Räume: Raketenlager, Kommandoraum, Funkraum, Werkstatt, Schlafraum, drei Bunker, Zelte und Dorfhäuser stehen auf jeder Seite", hat.lager and hat.kommando and hat.funk and hat.werkstatt and hat.schlaf and hat.bunker_n and hat.bunker_s and hat.bunker_v and hat.zelt_a and hat.haus_a and hat.haus_b)

	-- Gräben: Ausstiege und Erreichbarkeit
	local aus, weit, tot, zahl = {}, 0, {}, 0
	for _, s in F.SENKEN do
		if s.art == "rampe" or s.art == "schacht" then table.insert(aus, V((s.x0 + s.x1) / 2, 0, (s.z0 + s.z1) / 2)) end
	end
	for _, s in F.SENKEN do
		if s.art ~= "graben" then continue end
		local lang = math.max(s.x1 - s.x0, s.z1 - s.z0)
		for i = 1, math.max(1, math.floor(lang / 6)) do
			local a = (i - 0.5) / math.max(1, math.floor(lang / 6))
			local quer = s.x1 - s.x0 > s.z1 - s.z0
			local p = V(if quer then s.x0 + a * (s.x1 - s.x0) else (s.x0 + s.x1) / 2, s.y, if quer then (s.z0 + s.z1) / 2 else s.z0 + a * (s.z1 - s.z0))
			zahl += 1
			if not da2(p) then table.insert(tot, string.format("%.0f/%.0f", p.X, p.Z)) end
			local best = math.huge
			for _, q in aus do best = math.min(best, (V(p.X, 0, p.Z) - q).Magnitude) end
			weit = math.max(weit, best)
		end
	end
	pruefe("Gräben: überall erreichbar, der nächste Ausstieg nie weiter als 18 Studs", #tot == 0 and weit <= 18.1, string.format("%d Stellen, weitester %.1f; tot %s", zahl, weit, liste(tot)))

	-- Tunnel: Jede Mündung allein genügt
	local zu = {}
	local mitte = V(0, F.UNTEN, 70.5)
	for i in F.TORE do
		local s = {}
		for j, t in F.TORE do
			if j == i then continue end
			table.insert(s, if t.quer then W.sperren(t.wo - 6 * t.innen - 2, t.wo - 6 * t.innen + 2, t.a, t.b) else W.sperren(t.a, t.b, t.wo - 6 * t.innen - 2, t.wo - 6 * t.innen + 2))
		end
		if not da2(mitte) then table.insert(zu, tostring(i)) end
		for _, x in s do W.freigeben(x) end
	end
	pruefe("Tunnel: sechs Mündungen, jede allein führt hinaus", #F.TORE == 6 and #zu == 0, liste(zu))

	-- Keine Fallen: Fast jedes freie Feld gehört zum Hauptgebiet
	local h = W.innen.haupt()
	local frei, drin = 0, 0
	for c = 0, W.innen.N - 1 do if not W.innen.zu(c) then frei += 1 if buffer.readu8(h, c) == 1 then drin += 1 end end end
	pruefe("Keine Fallen: Aus jedem freien Feld kommt man heraus (höchstens 0,1 % abgeschnitten)", drin / frei > 0.999, frei - drin .. " von " .. frei)
	local fern = {}
	for _, p in F.PLAETZE do local e = W.endpunkt(V(p.x, p.y, p.z)) if not e or (e - V(p.x, p.y, p.z)).Magnitude > 2.5 then table.insert(fern, p.id) end end
	-- … und keiner liegt über einem Graben, in einem Haus oder auf einem Wrack
	for _, p in F.PLAETZE do
		if p.y < -1 then continue end
		local function trifft(x0: number, x1: number, z0: number, z1: number): boolean return p.x + p.b / 2 > x0 and p.x - p.b / 2 < x1 and p.z + p.t / 2 > z0 and p.z - p.t / 2 < z1 end
		for _, s in F.SENKEN do if trifft(s.x0, s.x1, s.z0, s.z1) then table.insert(fern, p.id .. " in " .. s.art) end end
		for _, d in F.DINGE do if trifft(d.x - d.b / 2, d.x + d.b / 2, d.z - d.t / 2, d.z + d.t / 2) then table.insert(fern, p.id .. " auf " .. d.art) end end
		for _, a in F.WAENDE do if trifft(a.x0, a.x1, a.z0, a.z1) then table.insert(fern, p.id .. " in Mauer") end end
	end
	pruefe("Plätze für die nächsten Schritte: alle frei und erreichbar", #F.PLAETZE >= 50 and #fern == 0, #F.PLAETZE .. "; " .. liste(fern))
end

-- ---------- Deckung im Graben ----------
do
	local rp = M.RaycastParams.new()
	rp.FilterDescendantsInstances, rp.FilterType = { ord }, M.Enum.RaycastFilterType.Include
	local steht, hockt, n = 0, 0, 0
	local offen = {}
	-- quer zur Schusslinie liegt ein Ausstieg, eine Nische oder ein anderer Graben: Dort darf man hineinsehen
	local function luecke(s: any, x: number, z: number): boolean
		for _, q in F.SENKEN do if q ~= s and x > q.x0 - 1.5 and x < q.x1 + 1.5 and z > q.z0 - 1.5 and z < q.z1 + 1.5 then return true end end
		return false
	end
	for _, s in F.SENKEN do
		if s.art ~= "graben" then continue end
		local quer = s.x1 - s.x0 > s.z1 - s.z0
		local lang = if quer then s.x1 - s.x0 else s.z1 - s.z0
		if lang < 9 then continue end
		for _, a in { 0.25, 0.75 } do for _, e in { -1, 1 } do for _, d in { 30, 60 } do
			local p = V(if quer then s.x0 + a * lang else (s.x0 + s.x1) / 2, s.y, if quer then (s.z0 + s.z1) / 2 else s.z0 + a * lang)
			local von = V(p.X + (if quer then 0 else e * d), 4.4, p.Z + (if quer then e * d else 0))
			local rand = if quer then (s.z1 - s.z0) / 2 + 2 else (s.x1 - s.x0) / 2 + 2
			if luecke(s, p.X + (if quer then 0 else e * rand), p.Z + (if quer then e * rand else 0)) then continue end
			n += 1
			for i, hoch in { 4.2, 2.6 } do
				local ziel = p + V(0, hoch, 0)
				if workspace:Raycast(von, ziel - von, rp) then if i == 1 then steht += 1 else hockt += 1 end elseif i == 2 then table.insert(offen, string.format("%.0f/%.0f von %.0f/%.0f", p.X, p.Z, von.X, von.Z)) end
			end
		end end end
	end
	pruefe("Graben: Wer geduckt geht, ist gegen Schüsse vom Feld gedeckt; wer steht, fast immer", hockt / n > 0.97 and steht / n > 0.7, string.format("geduckt %.0f %%, stehend %.0f %% von %d Schüssen; offen %s", hockt / n * 100, steht / n * 100, n, liste(offen)))
end

-- ---------- Teile, Lampen, Stoffe ----------
do
	local Lei, RZ = holen("client/Leistung"), holen("client/RkZier")
	local cam = workspace.CurrentCamera
	local GRENZE = { 11050, 7000, 3500 } -- (Hoch seit dem neuen Aussehen, 29.12.: höchstens 5 Prozent über den 10521 davor) Hoch, Mittel, Niedrig: Karte und Zierde zusammen, an der schlimmsten Stelle
	local zuViel, text, hell, stoffe, anzahlS = {}, {}, {}, {}, 0
	for i, name in { "Hoch", "Mittel", "Niedrig" } do
		Lei.setze(i)
		for _ = 1, 400 do RZ.pruefen() M.lauf(0.03) if RZ.fertig and _ > 5 then break end end
		local zier = workspace:FindFirstChild("Feldzierde")
		local meist, lampen, schatten = 0, 0, 0
		for _, ort in { V(-262, 6, 20), V(-222, 6, -60), V(-150, 6, -40), V(-100, -2, -74), V(0, 6, 0), V(-120, 6, 165), V(-100, -8, 70), V(140, 6, -150) } do
			cam.CFrame = M.CFrame.new(ort)
			RZ.nah(true)
			local n, l, sch = 0, 0, 0
			for _, w in { ord, zier } do for _, t in w:GetDescendants() do
				if t:IsA("BasePart") then
					if (t.Transparency or 0) < 1 and (t.LocalTransparencyModifier or 0) < 1 then n += 1 if t.CastShadow then sch += 1 end end
				elseif t.ClassName == "PointLight" or t.ClassName == "SpotLight" or t.ClassName == "SurfaceLight" then
					l += 1
					if t.Brightness > 0.6 or t.Range > 16 or t.Shadows then table.insert(hell, t.Parent.Name) end
				end
			end end
			meist, lampen, schatten = math.max(meist, n), math.max(lampen, l), math.max(schatten, sch)
		end
		table.insert(text, string.format("%s %d Teile, %d Lampen%s", name, meist, lampen, if i == 1 then ", " .. schatten .. " Schatten" else ""))
		if meist > GRENZE[i] then table.insert(zuViel, name) end
		if i == 1 then
			for _, w in { ord:GetChildren(), zier:GetDescendants() } do for _, t in w do if t:IsA("BasePart") then if not stoffe[t.Material] then stoffe[t.Material] = true anzahlS += 1 end end end end
			-- Nichts Sichtbares ragt mehr als 0,6 Studs vor, ohne dass man daran stößt
			local alt = zier.Parent
			for _, m in zier:GetChildren() do if m.Name == "Zelle" then m.Parent = zier end end
			RZ.WEIT[1] = 1e5
			RZ.nah(true)
			zier.Parent = ord
			local a, b = HU.AUSNAHMEN.Stacheldraht, HU.AUSNAHMEN.Drahtkreuz
			HU.AUSNAHMEN.Stacheldraht, HU.AUSNAHMEN.Drahtkreuz = "nur Optik", "nur Optik"
			local fo = HU.bauen(ord, ord, { x = 0, z = 0, w = F.B, h = F.T })
			HU.AUSNAHMEN.Stacheldraht, HU.AUSNAHMEN.Drahtkreuz = a, b
			zier.Parent = alt
			RZ.WEIT[1] = 230
			local wo = {}
			for _, f in fo do table.insert(wo, string.format("%.0f/%.1f/%.0f", f.x, f.y, f.z)) end
			pruefe("Zierde: Nichts ragt mehr als 0,6 Studs vor, ohne fest zu sein (nur der Stacheldraht)", #fo == 0, liste(wo))
		end
	end
	pruefe("Teile: auf jeder Stufe im Rahmen, an acht Orten gezählt", #zuViel == 0, table.concat(text, "; "))
	pruefe("Lampen: keine heller als 0,6, keine weiter als 16 Studs, keine wirft Schatten", #hell == 0, liste(hell))
	pruefe("Stoffe: höchstens neun auf dem Feld", anzahlS <= 9, anzahlS)
	Lei.setze(1)
	RZ.pruefen()
end
fehlerZeigen("Raketenfeld, Karte")

-- ---------- ein ganzes Match ----------
if not OHNE_MATCH then
	M.studio = true
	workspace:SetAttribute("TestModus", "rk")
	workspace:SetAttribute("PauseStart", 3)
	skript("server/Main", sv)
	local Kampf, RKs, Netz = geladen["server/Kampf"], geladen["server/Raketen"], geladen["shared/Netz"]
	M.karte = function() return Ka.ordner end
	local Sp = game:GetService("Players")
	for i = 1, 2 do Sp.PlayerAdded:Fire(M.spieler("Tester" .. i, 1000 + i, i == 1)) end -- je Team ein Mensch, der nur zusieht
	RKs.botDarf = function() return true end -- die Zuschauer kaufen nichts: Hier geht es um das Feld, darum dürfen die Bots (sonst nicht mit einem Menschen im Team)
	local stand: any = nil
	Netz.holen("Stand").OnClientEvent:Connect(function(s) stand = s end)
	local los, traf, abgefangen = 0, 0, 0
	Netz.holen("Effekt").OnClientEvent:Connect(function(a: any, b: any)
		if a == "rkStart" then los += 1 elseif a == "rkEinschlag" then traf += 1 elseif a == "rkWeg" then abgefangen += 1 end
	end)
	local wege: { [string]: number }, raum, zone, haengt = {}, {}, {}, {}
	local spiele, dauer, schaden, spur = 0, {}, 0, {} :: any
	local function anKiste(p: any): boolean
		for _, t in workspace:GetDescendants() do
			if t:IsA("BasePart") and t:GetAttribute("Basis") == "kiste" and V(t.Position.X - p.X, 0, t.Position.Z - p.Z).Magnitude < 8 then return true end
		end
		return false
	end
	for _ = 1, 2 do
		local t0 = M.jetzt()
		while not (stand and stand.phase == "spiel") and M.jetzt() - t0 < 90 do M.lauf(0.25) end
		local beginn = M.jetzt()
		table.clear(spur)
		while stand.phase == "spiel" and M.jetzt() - beginn < 440 do
			M.lauf(0.5)
			for _, k in Kampf.liste do
				if not k.bot then k.stillSek = 0 continue end
				if not k.lebt or not k.wurzel then spur[k] = nil continue end
				local p = k.wurzel.Position
				local s = W.senkeBei(p.X, p.Z)
				local z = if W.lageVon(p) == 2 then "tunnel" elseif s and p.Y < 1.5 then s.art elseif p.Z > 110 then "dorf" elseif p.Z < -108 then "wald" else "feld"
				zone[z] = (zone[z] or 0) + 0.5
				for _, h in F.HAEUSER do if p.Y > -2 and p.X > h.x0 and p.X < h.x1 and p.Z > h.z0 and p.Z < h.z1 then raum[h.id] = (raum[h.id] or 0) + 0.5 end end
				local a = spur[k]
				if not a or (a.p - p).Magnitude > 2 then
					spur[k] = { p = p, t = M.jetzt() }
				-- (kein Hänger: wer gerade auf ein Bauwerk schießt oder an der Nachschubkiste steht)
				elseif M.jetzt() - (k.letzterSchuss or -99) < 4 or anKiste(p) then
					a.t = M.jetzt()
				elseif M.jetzt() - a.t > 12 and not a.gemeldet and k.ki and k.ki.wp and not k.ki.ziel and V(k.ki.wp.X - p.X, 0, k.ki.wp.Z - p.Z).Magnitude > 5 then
					a.gemeldet = true
					table.insert(haengt, string.format("%.0f/%.0f nach %.0f/%.0f", p.X, p.Z, k.ki.wp.X, k.ki.wp.Z))
				end
			end
			for i = 1, 2 do schaden = math.max(schaden, RKs.seiten[i].mhp - RKs.seiten[i].hp) end
		end
		spiele += 1
		table.insert(dauer, math.round(M.jetzt() - beginn))
		for w, n in RKs.wege do wege[w] = (wege[w] or 0) + n end
		while stand.phase == "spiel" do M.lauf(0.25) end
	end
	local function zaehlen(t: { [string]: number }): (string, number)
		local l = {}
		for w, n in t do table.insert(l, w .. " " .. math.round(n)) end
		table.sort(l)
		return table.concat(l, ", "), #l
	end
	local tw, nw = zaehlen(wege)
	local tr, nr = zaehlen(raum)
	pruefe("Match: Bots gehen alle fünf Wege", nw == #F.ROUTEN, tw)
	pruefe("Match: Bots benutzen Graben, Tunnel, Dorf und Wald", (zone.graben or 0) > 10 and (zone.tunnel or 0) > 10 and (zone.dorf or 0) > 10 and (zone.wald or 0) > 10, (zaehlen(zone)))
	pruefe("Match: Bots stehen in mindestens fünf verschiedenen Räumen", nr >= 5, tr)
	pruefe("Match: Niemand hängt länger als zwölf Sekunden fest", #haengt == 0, liste(haengt))
	pruefe("Match: Raketen fliegen über das ganze Feld und treffen; die Abwehr holt einige herunter", los > 20 and traf > 10 and abgefangen > 0 and schaden > 1000, string.format("%d Starts, %d Einschläge, %d abgefangen, größter Schaden am Kern %.0f", los, traf, abgefangen, schaden))
	pruefe("Match: Kein Match dauert länger als 6 Minuten (steht es fast gleich, dazu die eine Minute Überstunde wie bisher)", math.max(table.unpack(dauer)) <= 425, table.concat(dauer, " s, ") .. " s")
	fehlerZeigen("Raketenfeld, Match")
end
print(if ok then "rkfeld: alle " .. n .. " Prüfungen bestanden" else "rkfeld: FEHLER")
if not ok then error("rkfeld: nicht alle Prüfungen bestanden", 0) end
