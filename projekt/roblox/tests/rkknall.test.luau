-- ===== Raketenkrieg: Einschläge, Kriegstöne, Ende einer Basis =====
-- Der Anfang (Server, Spieler-Teil, Zähler, `knall`, `stufe`, `lauf`) kommt aus tests/rkeffekte.test.luau.
-- ---------- Mitschreiben ----------
type Klang = { t: number, name: string, laut: number, tempo: number, weit: number, reich: number, gruppe: string, ort: any }
local mit = nil :: { Klang }? -- Töne seit dem letzten `horchen`
local abT = 0
do
	local alt = M.meta.METH.Play
	M.meta.METH.Play = function(s: any, ...)
		local l = mit
		if l and s.ClassName == "Sound" then
			local eltern: any = s.Parent
			local ort = if eltern and eltern.ClassName == "Attachment" then eltern.Position elseif eltern and eltern.ClassName == "Part" then eltern.Position else nil
			table.insert(l, { t = M.jetzt() - abT, name = s.Name, laut = s.Volume, tempo = s.PlaybackSpeed, weit = if ort then (ort - cam.CFrame.Position).Magnitude else 0,
				reich = if ort then s.RollOffMaxDistance else 0, gruppe = if s.SoundGroup then s.SoundGroup.Name else "-", ort = ort })
		end
		return alt(s, ...)
	end
end
local spuren = nil :: { { t: number, name: string, n: number } }?
do
	local alt = M.meta.METH.Emit
	M.meta.METH.Emit = function(s: any, n: any)
		if spuren then table.insert(spuren :: any, { t = M.jetzt() - abT, name = s.Name, n = n or 16 }) end
		return alt(s, n)
	end
end
local function horchen() mit, spuren, abT = {}, {}, M.jetzt() end
-- So laut kommt ein Ton an (wie Roblox es bei linearem Abfall rechnet)
local function kommtAn(k: Klang): number return if k.ort then k.laut * math.clamp(1 - k.weit / k.reich, 0, 1) else k.laut end
local function kernFallen(s: any)
	s.schutzBis = nil
	RKs.kernSchaden(s, 1e9, nil)
end
local function teileDa(name: string): number
	local o, n = workspace:FindFirstChild("Effekte"), 0
	for _, x in if o then o:GetDescendants() else {} do if x:IsA("BasePart") and x.Name == name and x.Transparency < 0.99 then n += 1 end end
	return n
end

if ZEITACHSE then
	local function zeigen(titel: string, sek: number)
		local zeile = {}
		for _, x in spuren :: any do
			local k = string.format("%.1f", x.t)
			zeile[k] = zeile[k] or {}
			zeile[k][x.name] = (zeile[k][x.name] or 0) + x.n
		end
		print("== " .. titel .. " (Stufe " .. Lei.stufe .. ")")
		for i = 0, sek * 10 do
			local k = string.format("%.1f", i / 10)
			local was = {}
			for name, n in zeile[k] or {} do table.insert(was, name .. " " .. n) end
			table.sort(was)
			for _, x in mit :: any do if string.format("%.1f", x.t) == k then table.insert(was, string.format("TON %s %.2f@%.2f (%.0f St.)", x.name, kommtAn(x), x.tempo, x.weit)) end end
			if #was > 0 then print("  " .. k .. " s: " .. table.concat(was, ", ")) end
		end
	end
	lauf(4)
	for _, s in if NUR == "Ende" then {} else { 3, 1 } do
		stufe(s)
		for _, id in { "heuler", "hammer", "titan" } do
			for _, d in if s == 3 then { 35, 200 } else { 35 } do
				local ziel = A.pos + V3.new(vorn * 30, 0, 0)
				auge = M.CFrame.lookAt(ziel + V3.new(vorn * d * 0.9, d * 0.3, d * 0.3), ziel)
				lauf(6)
				horchen()
				Eff.meistTeilchen = 0
				local meist, l, bruch = 0, 0, 0
				knall(id, ziel)
				lauf(7, function() meist, l, bruch = math.max(meist, inDerLuft()), math.max(l, lichter()), math.max(bruch, teileDa("Truemmer")) end)
				zeigen(id .. " aus " .. d .. " Studs", 7)
				print(string.format("  höchstens %d Teilchen, %d Lampen, %d Trümmer, %d Töne, %d Teile in Effekte", meist, l, bruch, #(mit :: any), #workspace.Effekte:GetDescendants()))
			end
		end
	end
	stufe(3)
	bauAlles()
	lauf(6)
	auge = M.CFrame.lookAt(A.pos + V3.new(vorn * 40, 20, 24), A.pos + V3.new(0, 4, 0))
	lauf(2)
	horchen()
	local b: any = nil
	for _, q in A.alle do if q.b then b = q.b break end end
	RKs.bauSchaden(b, 1e9, nil)
	local st = 0
	lauf(5, function() st = math.max(st, BB.brockenZahl()) end)
	zeigen("Bauwerk zerstört", 5)
	print("  höchstens " .. st .. " Stücke")
	auge = nil
	horchen()
	local nBau = 0
	for _, q in A.alle do if q.b then nBau += 1 end end
	kernFallen(A)
	local meist, l, stk = 0, 0, 0
	local ab, ehr = M.jetzt(), nil
	lauf(8, function()
		meist, l, stk = math.max(meist, inDerLuft()), math.max(l, lichter()), math.max(stk, BB.brockenZahl())
		if not ehr and workspace:FindFirstChild("Siegerehrung") then ehr = M.jetzt() - ab end
	end)
	zeigen("Ende des Matches, " .. nBau .. " Bauten", 8)
	print(string.format("  höchstens %d Teilchen, %d Lampen, %d Stücke; Ehrung ab %s", meist, l, stk, tostring(ehr)))
	return
end

-- ---------- Prüfungen ----------
local KBd, KT, RF, Wf = geladen["client/Knallbild"], geladen["client/Knallton"], geladen["client/Rkfinale"], geladen["client/Waffe"]
local Ef = Netz.holen("Effekt").OnClientEvent
local function von(d: number, ort: any) auge = M.CFrame.lookAt(ort + V3.new(vorn * d * 0.96, d * 0.28, 0), ort) end
local function toene(name: string?): { Klang }
	local l = {}
	for _, k in mit :: any do if not name or k.name == name then table.insert(l, k) end end
	return l
end
local function ausgestossen(name: string, ab: number?, bisT: number?): number
	local n = 0
	for _, x in spuren :: any do if x.name == name and x.t >= (ab or -1) and x.t <= (bisT or 1e9) then n += x.n end end
	return n
end
local function an(name: string): number -- so viele Strahler dieses Namens laufen gerade
	local n = 0
	for _, x in workspace.Effekte:GetDescendants() do if x.Name == name and x.ClassName == "ParticleEmitter" and x.Enabled then n += 1 end end
	return n
end
local function brocken(): { any }
	local l = {}
	for _, x in workspace.Effekte:GetChildren() do if x.Name == "Brocken" then table.insert(l, x) end end
	return l
end
-- So schief liegt ein Stück: 0 = eine seiner Achsen zeigt genau nach oben
local function schief(p: any): number
	local c = p.CFrame
	return 1 - math.max(math.abs(c.UpVector.Y), math.abs(c.RightVector.Y), math.abs(c.LookVector.Y))
end
-- Stützpunkte eines Verlaufs (so merkt ihn sich die Nachbildung)
local function punkte(f: any): { { any } }
	local a = f.a
	if type(a[1]) == "table" and a[1]._t == nil then
		local l = {}
		for i, k in a[1] do l[i] = { k.a[1], k.a[2] } end
		return l
	end
	return { { 0, a[1] }, { 1, if a[2] ~= nil then a[2] else a[1] } }
end
local ziel = A.pos + V3.new(vorn * 34, 0, 0)

abschnitt("Einschlag", function()
	stufe(3)
	local t, gut = {}, true
	local vorher = 0
	for _, id in { "heuler", "hammer", "titan", "koloss" } do
		von(38, ziel)
		lauf(7)
		horchen()
		Kn.alleWeg()
		local bruch, spur, nachher = 0, 0, 0
		knall(id, ziel)
		lauf(6, function()
			bruch = math.max(bruch, teileDa("Truemmer"))
			local s = 0
			for _, x in workspace.Effekte:GetDescendants() do if x.Name == "Glutspur" and x.Enabled then s += 1 end end
			spur = math.max(spur, s)
		end)
		for _, x in spuren :: any do nachher += x.n end
		local feuer, ring, erde, rauch = ausgestossen("Feuer", 0, 0.12), ausgestossen("Staubring", 0, 0.12), ausgestossen("Erde", 0, 0.12), ausgestossen("Rauch", 0, 0.12)
		if not (feuer >= 5 and ring >= 5 and erde >= 4 and rauch >= 4) or nachher <= vorher or bruch > KBd.STUECKE[3] or (id ~= "heuler" and (bruch < 5 or spur < 2)) then gut = false end
		vorher = nachher
		table.insert(t, string.format("%s: Feuer %d, Staubring %d, Erde %d, Rauch %d, %d Trümmer, %d Glutspuren, zusammen %d Teilchen", id, feuer, ring, erde, rauch, bruch, spur, nachher))
	end
	pruefe("Einschlag: Feuerball, Staubwelle am Boden, Erdfontäne und Rauch zugleich, dazu Trümmer mit Glutspur; je größer die Rakete, desto mehr", gut, table.concat(t, " | "))
	-- Sicht: Was am Boden steht, darf einen Gegner nur kurz und nie ganz verdecken
	local lang = {}
	for _, e in workspace.Effekte:GetDescendants() do
		if e.ClassName == "ParticleEmitter" and (e.Name == "Rauch" or e.Name == "Staubring" or e.Name == "Kraterdunst" or e.Name == "Schwaden") then
			local dicht = 0
			for i = 0, 40 do
				local x, k = i / 40, punkte(e.Transparency)
				local wert = k[#k][2]
				for j = 2, #k do
					if x <= k[j][1] then
						wert = k[j - 1][2] + (k[j][2] - k[j - 1][2]) * (x - k[j - 1][1]) / math.max(1e-6, k[j][1] - k[j - 1][1])
						break
					end
				end
				if wert < 0.6 then dicht += e.Lifetime.Max / 40 end
			end
			lang[e.Name] = math.max(lang[e.Name] or 0, dicht)
		end
	end
	local zu, text = 0, {}
	for name, s in lang do zu = math.max(zu, s) table.insert(text, string.format("%s %.2f s", name, s)) end
	pruefe("Einschlag: Der Rauch am Boden ist höchstens 1 s lang dicht, danach sieht man hindurch", zu <= 1 and lang.Rauch ~= nil and lang.Staubring ~= nil and lang.Kraterdunst ~= nil, table.concat(text, ", "))
	-- Keine bunten Ringe, keine gläsernen Kugeln
	local bunt, kugeln = {}, 0
	local altRing = Eff.ring
	Eff.ring = function(p: any, f: any, ...) local _, s = f:ToHSV() if s > 0.45 then table.insert(bunt, string.format("%.0f,%.0f,%.0f", f.R * 255, f.G * 255, f.B * 255)) end return altRing(p, f, ...) end
	for _, id in { "heuler", "hammer", "titan", "koloss", "streu", "bunker", "inferno", "doppel", "bohrer" } do
		knall(id, ziel)
		lauf(1.4, function() for _, p in workspace.Effekte:GetChildren() do if p:IsA("BasePart") and p.Shape == M.Enum.PartType.Ball and p.Size.X > 14 and p.Transparency < 0.95 then kugeln += 1 end end end)
	end
	Eff.ring = altRing
	pruefe("Einschlag: keine bunten Ringe und keine glatten Kugeln, nur Staub und Feuer", #bunt == 0 and kugeln == 0, #bunt .. " bunte Ringe " .. table.concat(bunt, " ", 1, math.min(4, #bunt)) .. ", " .. kugeln .. " Kugeln")
	lauf(9)
	pruefe("Einschlag: Nach 9 s fliegt nichts mehr, und kein Krater raucht", KBd.fliegen == 0 and Kn.nachZahl() == 0 and an("Kraterflammen") == 0 and an("Kraterdunst") == 0, KBd.fliegen .. " Stücke, " .. Kn.nachZahl() .. " Krater")
end)

abschnitt("Salve", function()
	local t, gut = {}, true
	for s = 3, 1, -1 do
		stufe(s)
		von(60, ziel)
		lauf(6)
		local meist, bruch, klang, blitz0 = 0, 0, 0, Eff.blitzZahl
		local blitzMax, fenster = 0, {}
		local function salve()
			for i = 1, 8 do
				knall("heuler", ziel + V3.new(i * 3 - 12, 0, i % 3 * 6 - 6))
				lauf(0.09, function()
					meist, bruch, klang = math.max(meist, inDerLuft()), math.max(bruch, teileDa("Truemmer")), math.max(klang, schlachtToene())
					table.insert(fenster, { M.jetzt(), Eff.blitzZahl })
					while fenster[1][1] < M.jetzt() - 1 do table.remove(fenster, 1) end
					blitzMax = math.max(blitzMax, Eff.blitzZahl - fenster[1][2])
				end)
			end
			lauf(5)
		end
		for _ = 1, 3 do salve() end
		local teile = #workspace.Effekte:GetDescendants()
		salve()
		local mehr = #workspace.Effekte:GetDescendants() - teile
		if meist > Eff.GRENZE[s] or bruch > KBd.STUECKE[s] or klang > St.TOENE[s] * 1.6 + 1 or mehr > 2 or blitzMax > 3 then gut = false end
		table.insert(t, string.format("Stufe %d: %d Teilchen (höchstens %d), %d Trümmer, %d Töne, %d neue Teile, %d Blitze je Sekunde", s, meist, Eff.GRENZE[s], bruch, klang, mehr, blitzMax))
	end
	pruefe("Salve aus acht kleinen Raketen: keine Lawine, alles bleibt unter den Grenzen und kommt aus Vorräten", gut, table.concat(t, " | "))
end)

abschnitt("Töne", function()
	stufe(3)
	local function hoeren(id: string, d: number): { [string]: Klang }
		von(d, ziel)
		lauf(7)
		horchen()
		knall(id, ziel)
		lauf(4)
		local l = {}
		for _, k in mit :: any do if not l[k.name] then l[k.name] = k end end
		return l
	end
	local t, gut = {}, true
	for id, haupt in { heuler = "rk_klein", hammer = "rk_einschlag", titan = "rk_einschlag" } do
		local n, f = hoeren(id, 32), hoeren(id, 210)
		local a, b = n[haupt], f[haupt]
		if not a or not b then gut = false table.insert(t, id .. ": " .. haupt .. " fehlt") continue end
		local soll = 0.31 -- 210 Studs bei 450 Studs je Sekunde, die ersten 70 zählen nicht
		local mehr = {}
		for name, k in f do table.insert(mehr, name .. string.format(" %.2f@%.0f", k.t, k.weit)) end
		if a.t > 0.06 or a.gruppe ~= "KnallNah" or b.gruppe ~= "KnallFern" or math.abs(b.t - soll) > 0.08 or kommtAn(b) > kommtAn(a) * 0.55 or not n.rk_flak or not n.rk_druck or f.rk_flak or (f.rk_druck and id ~= "titan") or not (f.rk_fern or f.rk_grollen) then gut = false end
		table.insert(t, string.format("%s nah %.2f@%.2f nach %.2f s (%s), fern %.2f@%.2f nach %.2f s (%s)", id, kommtAn(a), a.tempo, a.t, a.gruppe, kommtAn(b), b.tempo, b.t, b.gruppe) .. " [" .. table.concat(mehr, ", ") .. (if n.rk_flak then "" else "; nah ohne Riss") .. (if n.rk_druck then "" else "; nah ohne Druck") .. "]")
	end
	pruefe("Ton: nah sofort, hart und mit Druck; fern leiser, dumpf, nur Wummern und Nachhall, und der Schall kommt später an", gut, table.concat(t, " | "))
	local weit = hoeren("titan", 450)
	local spaet = if weit.rk_titan then weit.rk_titan.t else 0
	pruefe("Ton: Den Titan hört man noch aus 450 Studs, und der Schall braucht höchstens 1 s, egal wie weit", spaet > 0.78 and spaet < 0.95 and KT.laufzeit(5000) == 1 and KT.laufzeit(60) == 0, string.format("%.2f s", spaet))
	-- Große klingen schwerer als kleine
	local h, k = hoeren("hammer", 32), hoeren("koloss", 32)
	local hi = hoeren("heuler", 32)
	pruefe("Ton: je schwerer die Rakete, desto tiefer der Druck und desto später fallen die Trümmer", hi.rk_druck.tempo > h.rk_druck.tempo and h.rk_druck.tempo > k.rk_druck.tempo + 0.1 and h.rk_truemmer ~= nil and k.rk_truemmer ~= nil and k.rk_truemmer.t > h.rk_truemmer.t + 0.08 and hi.rk_truemmer == nil,
		string.format("Druck heuler %.2f, hammer %.2f, koloss %.2f; Trümmer nach %.2f und %.2f s", hi.rk_druck.tempo, h.rk_druck.tempo, k.rk_druck.tempo, h.rk_truemmer.t, k.rk_truemmer.t))
	-- Direkt daneben: kurz dumpf und Ohrenklingeln, danach wieder normal; die Sirene geht einen eigenen Weg
	local function taub(id: string, d: number): (number, number, boolean)
		von(d, ziel)
		lauf(7)
		horchen()
		knall(id, ziel)
		local tief, rest = 0, 0
		lauf(0.2, function() local e = Ton.kampf:FindFirstChild("Taub") if e and e.Enabled then tief = math.min(tief, e.HighGain) end end)
		lauf(2.2)
		local e = Ton.kampf:FindFirstChild("Taub")
		if e and e.Enabled then rest = e.HighGain end
		return tief, rest, #toene("kn_klingeln") > 0
	end
	local t1, r1, k1 = taub("titan", 12)
	local t2, _, k2 = taub("heuler", 12)
	local t3, _, k3 = taub("titan", 60)
	pruefe("Ton: Neben einem Titan klingt die Welt kurz dumpf und die Ohren klingeln, nach 2,4 s ist alles wie vorher; ein Heuler oder 60 Studs Abstand tun das nicht", t1 <= -8 and r1 == 0 and k1 and t2 == 0 and not k2 and t3 == 0 and not k3, string.format("Höhen %.0f dB, danach %.0f; Heuler %.0f, aus 60 Studs %.0f", t1, r1, t2, t3))
	local function weg(s: any): string return if s and s.SoundGroup then s.SoundGroup.Name else "-" end
	von(30, ziel)
	lauf(1)
	local sirene = Ton.ton("rk_sirene", 1, 0.75, ziel, 420, Ton.effekte)
	pruefe("Ton: Sirenen laufen nicht über den Kampfweg (sie bleiben auch halb taub verständlich)", weg(sirene) == Ton.effekte.Name and Ton.effekte ~= Ton.kampf and not Ton.effekte:IsDescendantOf(Ton.kampf), weg(sirene))
end)

abschnitt("Anflug", function()
	stufe(3)
	local nr = nrVon("hammer")
	local T = RD.RAKETEN[nr].T
	local p0, p1 = B.pos + V3.new(-vorn * 20, 0, 0), ziel
	local function flug(wo: any): ({ number }, { number }, { Klang })
		auge = wo
		lauf(5)
		horchen()
		rid += 1
		RB.start({ id = rid, art = nr, p0 = p0, p1 = p1, T = T, von = B.i, nach = A.i, i = 0 })
		local hoehe, laut = {}, {}
		lauf(T - 0.1, function()
			local r = RB.raketen[rid]
			if r and r.brausen then
				table.insert(hoehe, r.brausen.s.PlaybackSpeed / r.brausen.tempo)
				table.insert(laut, r.brausen.s.Volume)
			end
		end)
		local l = mit
		RB.weg(rid)
		return hoehe, laut, l :: any
	end
	local hoehe, laut, l = flug(M.CFrame.lookAt(p1 + V3.new(vorn * 20, 6, 0), p1 + V3.new(0, 10, 0)))
	local sprung = 0
	for i = 2, #hoehe do sprung = math.max(sprung, math.abs(hoehe[i] - hoehe[i - 1])) end
	local meist = 0
	for _, x in hoehe do meist = math.max(meist, x) end
	pruefe("Anflug: Kommt sie auf einen zu, steigt die Tonhöhe ohne Sprünge, und in den letzten 2 s schwillt das Brausen an", #hoehe > 20 and meist > 1.08 and meist <= 1.55 and sprung < 0.12 and laut[#laut] > laut[1] * 1.8, string.format("%d Bilder, Tonhöhe bis %.2f, größter Schritt %.3f, lauter um %.1f", #hoehe, meist, sprung, (laut[#laut] or 0) / math.max(0.01, laut[1] or 0)))
	local d0 = (p1 + V3.new(vorn * 20, 6, 0) - p0).Magnitude
	local g: any = nil
	for _, k in l do if k.name == "rk_grollen" then g = k break end end
	pruefe("Ferner Abschuss: Man hört nur ein dumpfes Wummern, und es kommt später an", d0 > KT.FERN and g ~= nil and g.gruppe == "KnallFern" and g.t > 0.2 and g.t < 1.1, string.format("%.0f Studs weit, %s", d0, if g then string.format("nach %.2f s, kommt mit %.2f an", g.t, kommtAn(g)) else "nichts"))
	local hinten = flug(M.CFrame.lookAt(p0 + V3.new(-vorn * 6, 4, 0), p1))
	local tief = 9
	for _, x in hinten do tief = math.min(tief, x) end
	pruefe("Abflug: Fliegt sie von einem weg, wird der Ton tiefer", tief < 0.95 and tief >= 0.7, string.format("bis %.2f", tief))
end)

abschnitt("Granaten", function()
	-- Hier gelten die Regeln außerhalb des Raketenkriegs: Rkstimmung ist aus
	stufe(3)
	local an0 = St.bild
	local deckel0 = Ton.deckel
	local function frei(sek: number, je: any) lauf(sek, function() Eff.grenzeAn, Ton.deckel = false, nil if je then je() end end) end
	frei(4)
	local karte = workspace.Karte
	local wo = ziel + V3.new(0, 0.6, 0)
	von(24, wo)
	frei(1)
	local function wurf(d: number): any
		von(d, wo)
		frei(4)
		horchen()
		Wf.explosion(wo, 9)
		frei(2)
		return KBd.letzte
	end
	local lage = wurf(24)
	local n = toene("knall")[1]
	local nah = n ~= nil and n.gruppe == "KnallNah" and n.t < 0.05 and #toene("kn_riss") == 1 and #toene("kn_druck") == 1 and #toene("kn_splitter") == 1 and #toene("kn_hall") == 1
	local bild = ausgestossen("Feuer", 0, 0.05) >= 4 and ausgestossen("Flammen", 0, 0.05) >= 3 and ausgestossen("Rauch", 0, 0.05) >= 4 and ausgestossen("Staubring", 0, 0.05) >= 6 and ausgestossen("Auswurf") > 0 and ausgestossen("Kern") == 1
	pruefe("Granate im Freien: heller Kern, Feuer, Rauch, Staubring, Dreck vom Boden; dazu Knall, Riss, Druck, Splitter und Nachhall", nah and bild and not lage.innen and lage.boden ~= nil, string.format("Boden %s, Töne: Riss %d, Druck %d, Splitter %d, Hall %d", lage.stoff, #toene("kn_riss"), #toene("kn_druck"), #toene("kn_splitter"), #toene("kn_hall")))
	wurf(135)
	local f = toene("knall")[1]
	pruefe("Ferne Granate: dumpf, tiefer, leiser und später, ohne Riss und Druck", f ~= nil and f.gruppe == "KnallFern" and f.t > 0.12 and f.tempo < n.tempo * 0.9 and kommtAn(f) < kommtAn(n) * 0.5 and #toene("kn_riss") + #toene("kn_druck") == 0, if f then string.format("nach %.2f s, %.2f@%.2f (nah %.2f@%.2f)", f.t, kommtAn(f), f.tempo, kommtAn(n), n.tempo) else "kein Ton")
	-- Boden: Was hochfliegt, passt dazu. Innen: Staub von der Decke, kein Nachhall von draußen
	local P = M.Instance.new("Part")
	P.Name, P.Anchored, P.Size, P.CFrame = "Boden", true, V3.new(40, 0.2, 40), M.CFrame.new(wo - V3.new(0, 0.5, 0))
	P.Parent = karte
	local farbe = {}
	for _, m in { "Metal", "Grass", "WoodPlanks", "Snow" } do
		P.Material = M.Enum.Material[m]
		local l = wurf(24)
		for _, p in workspace.Effekte:GetChildren() do if p.Name == "Truemmer" and p.Transparency < 1 then farbe[p.Material.Name] = true end end
		farbe[l.stoff] = true
	end
	pruefe("Granate: Splitter und Staub richten sich nach dem Boden (Metall, Erde, Holz, Schnee)", farbe.metall and farbe.erde and farbe.holz and farbe.schnee and farbe.Metal and farbe.Slate and farbe.Wood and farbe.Snow, "")
	P.Material = M.Enum.Material.Concrete
	local De = P:Clone()
	De.Name, De.CFrame = "Decke", M.CFrame.new(wo + V3.new(0, 9, 0))
	De.Parent = karte
	local l = wurf(18)
	pruefe("Granate im Innenraum: Staub und Krümel rieseln von der Decke, innen bröckelt Geröll, und es hallt nicht wie draußen", l.innen and ausgestossen("Deckenstaub") > 0 and ausgestossen("Deckenkrumen") > 0 and #toene("kn_geroell") == 1 and #toene("kn_hall") == 0 and ausgestossen("Schwaden") == 0, tostring(l.innen))
	De:Destroy()
	-- Besondere Granaten bleiben erkennbar
	local arten, gut = {}, true
	for art in KBd.SONDER do
		frei(4)
		horchen()
		Eff.sonderknall(wo, 10, art)
		KT.sonder(art, wo, false)
		frei(1)
		local p: any = nil
		for _, x in workspace.Effekte:GetChildren() do if x.Name == "Sonderknall" and (x.Position - wo).Magnitude < 3 then p = x end end
		local c = p and punkte(p:FindFirstChild("Ballen").Color)[1][2]
		if not c or ausgestossen("Ballen") < 3 or ausgestossen("Sonderfunken") < 3 or #(mit :: any) < 2 then gut = false end
		table.insert(arten, string.format("%s %d Töne", art, #(mit :: any)))
	end
	pruefe("Besondere Granaten: Jede Art hat ihre eigenen Ballen, Funken und Töne (Kälte, Brand, Magnet, Flick, Stoß)", gut and #arten == 5, table.concat(arten, ", "))
	-- Viele auf einmal
	local t, grenzen = {}, true
	for s = 3, 1, -1 do
		stufe(s)
		frei(4)
		local summe, bruch, alt = 0, 0, {}
		local kerne = {}
		horchen()
		for i = 1, 24 do
			Wf.explosion(wo + V3.new(i % 5 * 3 - 6, 0, i % 4 * 3 - 5), 9)
			frei(0.06, function() bruch = math.max(bruch, teileDa("Truemmer")) end)
		end
		for _, x in spuren :: any do
			if x.t <= 1 and x.name ~= "FxGlut" then summe += x.n end
		end
		local teile = #workspace.Effekte:GetDescendants()
		frei(3)
		for i = 1, 24 do Wf.explosion(wo + V3.new(i % 5 * 3 - 6, 0, i % 4 * 3 - 5), 9) frei(0.06) end
		local mehr = #workspace.Effekte:GetDescendants() - teile
		if bruch > KBd.STUECKE[s] or mehr > 2 or summe > KBd.SCHUB[s] * 2.2 then grenzen = false end
		table.insert(t, string.format("Stufe %d: %d Teilchen in der ersten Sekunde, %d Splitter, %d neue Teile", s, summe, bruch, mehr))
	end
	pruefe("24 Explosionen in anderthalb Sekunden: Teilchen, Splitter und Teile bleiben begrenzt", grenzen, table.concat(t, " | "))
	stufe(3)
	-- Der Wurf selbst: klackert beim Aufkommen und rollt aus
	frei(4)
	horchen()
	Wf.granate(wo + V3.new(-14, 5, 0), wo, 1.1)
	local lag = 0
	frei(1.3, function() for _, p in workspace.Effekte:GetChildren() do if p.Name == "Wurfgranate" and p.Transparency < 0.5 and p.Position.Y < wo.Y + 0.9 then lag += 1 end end end)
	pruefe("Geworfene Granate: Sie setzt mit einem Klackern auf und rollt, bevor sie hochgeht", #toene("fx_blech") >= 1 and #toene("kn_rollen") == 1 and lag >= 3, #toene("fx_blech") .. " Klacken, " .. #toene("kn_rollen") .. " Rollen, " .. lag .. " Bilder am Boden")
	P:Destroy()
	frei(3)
	Eff.grenzeAn, Ton.deckel = true, deckel0
	lauf(1)
end)

abschnitt("Bauwerk", function()
	stufe(3)
	for nr = 1, 4 do
		ki.schrott, ki.rkKaufAb = 9000, 0
		RKs.kaufen(ki, nr)
	end
	lauf(5)
	local b: any, m: any = nil, nil
	for _, q in A.alle do -- das größte der festen Bauwerke
		local x = if q.b then BB.bauten[q.b.modell] else nil
		if x and (x.art == "tur" or x.art == "flak" or x.art == "mine" or x.art == "shd") and (not m or x.zahl > m.zahl) then b, m = q.b, x end
	end
	von(40, m.ort.Position)
	lauf(4)
	m = BB.bauten[b.modell]
	RKs.bauSchaden(b, 1e9, nil)
	lauf(0.3)
	local hoch = 0
	for _, p in brocken() do hoch = math.max(hoch, p.Size.Y) end
	local zahl = BB.brockenZahl()
	lauf(2.1)
	local krumm, tief, liegt = 0, 0, 0
	for _, p in brocken() do
		if p.Transparency > 0.5 then continue end
		liegt += 1
		if schief(p) > 0.03 then krumm += 1 end
		if p.Position.Y > math.max(p.Size.X, p.Size.Y, p.Size.Z) * 0.55 + 0.3 or p.Position.Y < 0 then tief += 1 end
	end
	lauf(1.9)
	pruefe("Bauwerk zerstört: Hohe Stücke kippen ganz um, der Rest rollt aus; nach 2,4 s liegt fast alles flach am Boden, nach 4,3 s ist es weg", zahl >= 15 and hoch >= 3 and liegt >= 8 and krumm <= liegt * 0.2 and tief == 0 and BB.brockenZahl() == 0, string.format("%d Stücke, das höchste %.1f Studs, nach 2,4 s liegen %d, davon %d schief und %d in der Luft", zahl, hoch, liegt, krumm, tief))
end)

-- Ein Kern fällt, ohne dass das Match endet: Die Klötze des Servers verschwinden nur für die Dauer der Prüfung
local function probefall(s: any, kurz: boolean?, sek: number, je: ((number) -> ())?): () -> ()
	local o = s.modell.Parent
	local weg = {}
	for _, q in s.alle do
		if q.b and q.b.modell.Parent == o then
			Ef:Fire("explosion", { pos = q.b.pos + V3.new(0, 3, 0), r = 7, bau = q.b.pos, fall = true })
			table.insert(weg, q.b.modell)
		end
	end
	Ef:Fire("rkKern", { pos = s.pos, team = s.i, alle = kurz })
	table.insert(weg, s.modell)
	for _, k in weg do k.Parent = nil end
	local ab = M.jetzt()
	lauf(sek, function() if je then je(M.jetzt() - ab) end end)
	return function() for _, k in weg do pcall(function() k.Parent = o end) end end -- (was der Server inzwischen selbst weggeräumt hat, bleibt weg)
end
local function kernZahl(s: any): number return if BB.bauten[s.modell] then 1 else 0 end

abschnitt("Finale", function()
	bauAlles()
	for nr, s in if GEGENPROBE then { { 3, A } } else { { 3, A }, { 2, B }, { 1, A } } do
		local st, seite = s[1], s[2]
		stufe(st)
		lauf(7)
		auge = nil
		local bauten = 0
		for _, q in seite.alle do if q.b then bauten += 1 end end
		local meist, stuecke, lampen, blitzMax, fenster = 0, 0, 0, 0, {}
		local stand, gefallen, risse, weite = {}, {}, 0, {}
		local lagen = {}
		for _, q in seite.alle do if q.b then lagen[q.b.modell] = (q.b.pos - seite.pos).Magnitude end end
		horchen()
		local ruck = {}
		local licht, warm, rest = game:GetService("Lighting"), 99, {}
		local zurueck = probefall(seite, nil, 9, function(t: number)
			meist, stuecke, lampen = math.max(meist, inDerLuft()), math.max(stuecke, BB.brockenZahl()), math.max(lampen, lichter())
			table.insert(fenster, { t, Eff.blitzZahl })
			while fenster[1][1] < t - 1 do table.remove(fenster, 1) end
			blitzMax = math.max(blitzMax, Eff.blitzZahl - fenster[1][2])
			risse = math.max(risse, teileDa("Lichtriss"))
			for m, d in lagen do
				if not BB.bauten[m] and not gefallen[m] then gefallen[m] = t end
			end
			if t > 0.15 and not stand.frueh then
				stand.frueh = { kernZahl(seite), 0 }
				for m in lagen do if BB.bauten[m] then stand.frueh[2] += 1 end end
			end
			if t > RF.HAUPT - 0.1 and not stand.knapp then
				stand.knapp = { kernZahl(seite), 0, BB.ruinenZahl() }
				for m in lagen do if BB.bauten[m] then stand.knapp[2] += 1 end end
			end
			if t > RF.HAUPT + 0.1 and not stand.danach then stand.danach = { kernZahl(seite), BB.ruinenZahl() } end
			if t > 6.4 and not stand.spaet then stand.spaet = { BB.brockenZahl(), 0 } for _, p in brocken() do if schief(p) > 0.03 and p.Transparency < 0.5 then stand.spaet[2] += 1 end end end
			if BB.faehrt() then table.insert(ruck, { t, cam.CFrame.LookVector }) end
			if licht:FindFirstChild("Kernblitz") then warm = math.min(warm, t) end
		end)
		if licht:FindFirstChild("Kernblitz") then table.insert(rest, "Kernblitz") end
		local name = "Stufe " .. st .. (if seite == A then " (eigene Basis)" else " (gegnerische Basis)") .. ": "
		pruefe(name .. "Die Bauwerke stehen noch, wenn der Kern überlastet; sie fallen nacheinander, der Kern zuletzt", stand.frueh[1] == 1 and stand.frueh[2] == bauten and stand.knapp[1] == 1 and stand.knapp[2] == 0 and stand.knapp[3] == 0 and stand.danach[1] == 0 and stand.danach[2] == 1,
			string.format("nach 0,15 s stehen %d von %d, kurz vor dem Schlag %d, danach Ruinen: %d", stand.frueh[2], bauten, stand.knapp[2], stand.danach[2]))
		-- von außen nach innen: Wer weiter weg steht, fällt nie später als jemand, der deutlich näher steht
		local verkehrt, erst, letzt = 0, 99, 0
		for m, d in lagen do
			erst, letzt = math.min(erst, gefallen[m] or 99), math.max(letzt, gefallen[m] or 99)
			for m2, d2 in lagen do if d > d2 + 2 and (gefallen[m] or 99) > (gefallen[m2] or 99) + 0.04 then verkehrt += 1 end end
		end
		if bauten > 0 then pruefe(name .. "Die Kette wandert von außen nach innen (0,35 bis 1,45 s)", verkehrt == 0 and erst > 0.3 and letzt < 1.5 and letzt - erst > 0.7, string.format("%.2f bis %.2f s, %d verkehrt", erst, letzt, verkehrt)) end
		local vorK, hauptK, nachK = 0, 0, 0
		for _, x in spuren :: any do
			if x.t < RF.HAUPT - 0.02 then vorK += x.n elseif x.t < RF.HAUPT + 0.3 then hauptK += x.n else nachK += x.n end
		end
		local zweit = 0
		for _, d in RF.NACH do if ausgestossen("Feuer", RF.HAUPT + d - 0.05, RF.HAUPT + d + 0.08) > 0 then zweit += 1 end end
		pruefe(name .. "Der große Schlag ist der größte Augenblick, und drei Nachzünder folgen", hauptK > 0 and hauptK / 0.3 > vorK / RF.HAUPT * 1.5 and ausgestossen("Pilzfeuer", RF.HAUPT - 0.05) > 0 and ausgestossen("Kernsog", RF.HAUPT - 0.5, RF.HAUPT) > 0 and zweit == 3, string.format("%d Teilchen davor, %d im Schlag (0,3 s), %d danach, Pilzfeuer %d, Sog %d, %d Nachzünder", vorK, hauptK, nachK, ausgestossen("Pilzfeuer", RF.HAUPT - 0.05), ausgestossen("Kernsog", RF.HAUPT - 0.5, RF.HAUPT), zweit))
		pruefe(name .. "Grenzen: Teilchen, Stücke, Lampen und Blitze", meist <= Eff.GRENZE[st] and stuecke <= BB.TRUEMMERFELD[st] and lampen <= 12 and blitzMax <= 3 and risse <= RF.RISSE[st] * 3 and risse >= RF.RISSE[st] * 2, string.format("%d von %d Teilchen, %d von %d Stücken, %d Lampen, %d Blitze je Sekunde, %d Riss-Streifen", meist, Eff.GRENZE[st], stuecke, BB.TRUEMMERFELD[st], lampen, blitzMax, risse))
		local function zeit(n: string): number local l = toene(n) return if l[1] then l[1].t else -1 end
		pruefe(name .. "Ton: erst Sirene, Überlast und ächzender Stahl, dann die Kette, der Schlag, der Einsturz und ferner Donner", zeit("rk_sirene") >= 0 and zeit("rk_sirene") < 0.2 and zeit("rk_ueberlast") >= 0 and zeit("rk_ueberlast") < 0.2 and zeit("rk_aechzen") > 0.1 and zeit("rk_kette") > 0.3 and zeit("rk_titan") >= RF.HAUPT and zeit("rk_titan") < RF.HAUPT + 0.15 and zeit("rk_einsturz") > RF.HAUPT + 0.2 and zeit("rk_grollen") > RF.HAUPT + 0.7,
			string.format("Sirene %.1f, Ächzen %.1f, Kette %.1f, Schlag %.2f, Einsturz %.1f, Donner %.1f s", zeit("rk_sirene"), zeit("rk_aechzen"), zeit("rk_kette"), zeit("rk_titan"), zeit("rk_einsturz"), zeit("rk_grollen")))
		if st > 1 then pruefe(name .. "Die Trümmer bleiben liegen, und zwar flach", stand.spaet[1] >= (if bauten > 0 then 45 * (st - 1) else 20) and stand.spaet[2] <= stand.spaet[1] * 0.12, stand.spaet[1] .. " Stücke nach 6,4 s, davon " .. stand.spaet[2] .. " schief") end
		-- Kamera: Unruhe je halbe Sekunde
		local function unruhe(a: number, e: number): number
			local s, n = 0, 0
			for i = 2, #ruck do if ruck[i][1] > a and ruck[i][1] <= e then s += math.deg(math.acos(math.clamp(ruck[i][2]:Dot(ruck[i - 1][2]), -1, 1))) n += 1 end end
			return if n > 0 then s / n else -1
		end
		local u0, u1, u2, u3 = unruhe(0.1, 0.6), unruhe(RF.HAUPT, RF.HAUPT + 0.4), unruhe(RF.HAUPT + 1, RF.HAUPT + 1.5), unruhe(RF.HAUPT + 2.2, RF.HAUPT + 2.8)
		pruefe(name .. "Die Kamera bebt beim Schlag am stärksten und beruhigt sich weich", u0 >= 0 and u1 > u0 * 2 and u1 > u2 * 1.8 and u2 > u3 and u3 < u1 * 0.2, string.format("Grad je Bild: %.2f, %.2f, %.2f, %.2f", u0, u1, u2, u3))
		for _, e in { "Rauchsaeule", "Glutregen", "Asche", "Kernsog" } do if an(e) > 0 then table.insert(rest, e) end end
		pruefe(name .. "Nach 9 s ist das Finale vorbei: keine Risse, kein Regen, keine Sirene, kein Farbschleier (er kommt erst mit dem Schlag, auf Niedrig nie)", (if st == 1 then warm == 99 else warm >= RF.HAUPT - 0.05 and warm < RF.HAUPT + 0.15) and #RF.faelle == 0 and teileDa("Lichtriss") == 0 and #rest == 0 and Eff.sparen == 1, table.concat(rest, ", "))
		zurueck()
		RB.alleWeg()
		lauf(4)
	end
	if GEGENPROBE then return end
	-- Ein zweites Mal entsteht nichts Neues
	stufe(3)
	probefall(A, nil, 9)()
	RB.alleWeg()
	lauf(6)
	local vor = #workspace.Effekte:GetDescendants()
	probefall(A, nil, 9)()
	RB.alleWeg()
	lauf(6)
	local nach = #workspace.Effekte:GetDescendants()
	pruefe("Finale: Beim nächsten Mal kommt alles aus Vorräten", nach <= vor + 6, vor .. " → " .. nach)
end)

abschnitt("Kurz", function()
	stufe(3)
	lauf(5)
	von(60, A.pos)
	lauf(1)
	horchen()
	local faehrt = false
	local z = probefall(A, true, 6, function() if BB.faehrt() then faehrt = true end end)
	local l = toene("rk_titan")[1]
	pruefe("Alle gegen alle: kurze Fassung ohne Kamerafahrt, Sirene und Ascheregen; der Schlag kommt nach 0,7 s, nach 4 s ist alles vorbei", not faehrt and l ~= nil and math.abs(l.t - 0.7) < 0.12 and #toene("rk_sirene") == 0 and an("Asche") == 0 and #RF.faelle == 0 and BB.ruinenZahl() == 1 and RB.entschieden == false, if l then string.format("Schlag nach %.2f s", l.t) else "kein Schlag")
	z()
	lauf(4)
end)

abschnitt("Abbruch", function()
	-- Die Karte verschwindet mitten im Finale
	stufe(3)
	lauf(4)
	auge = nil
	local z = probefall(A, nil, 3.2)
	local mitten = { an("Glutregen") + an("Asche"), BB.brockenZahl(), #RF.faelle }
	local klang = 0
	local o = Karten.ordner
	local eltern = o.Parent
	o.Parent = nil
	RB.alleWeg()
	lauf(0.4)
	local rest = {}
	for _, x in workspace.Effekte:GetDescendants() do
		if x.ClassName == "ParticleEmitter" and x.Enabled and table.find({ "Glutregen", "Asche", "Rauchsaeule", "Kernsog", "Kraterflammen", "Kraterdunst", "Nachrauch" }, x.Name) then table.insert(rest, x.Name) end
		if x:IsA("BasePart") and (x.Name == "Lichtriss" or x.Name == "Truemmer") and x.Transparency < 0.99 then table.insert(rest, x.Name) end
		if x.Name == "Brocken" and x:IsA("BasePart") then table.insert(rest, x.Name) end
	end
	horchen()
	lauf(4)
	for _, k in mit :: any do if string.sub(k.name, 1, 3) == "rk_" and k.name ~= "rk_turm" then klang += 1 end end
	pruefe("Karte weg mitten im Finale: Regen, Rauch, Trümmer und Risse sind sofort fort, kein Nachzünder kommt mehr", mitten[1] == 2 and mitten[2] >= 30 and mitten[3] == 1 and #rest == 0 and #RF.faelle == 0 and BB.brockenZahl() == 0 and BB.ruinenZahl() == 0 and Eff.sparen == 1 and klang == 0, string.format("vorher %d Stücke; Rest: %s; danach %d Töne", mitten[2], table.concat(rest, ", "), klang))
	o.Parent = eltern
	z()
	lauf(4)
end)

-- Zuletzt der echte Weg: Der Server lässt den Kern fallen
abschnitt("Server", function()
	stufe(3)
	bauAlles()
	lauf(5)
	auge = nil
	local nach = { pos = 0, fall = 0 }
	local horcher = Ef:Connect(function(art: string, e: any)
		if art == "explosion" and e.fall then nach.fall += 1 elseif art == "explosion" and not e.fall then nach.pos += 1 end
	end)
	local n = 0
	for _, q in A.alle do if q.b then n += 1 end end
	kernFallen(A)
	local ab, ende, sieht, bilder = M.jetzt(), nil, 0, 0
	local phase0 = geladen["client/Gui"].stand.phase
	lauf(7, function()
		if not ende then
			bilder += 1
			if BB.faehrt() then sieht += 1 end
			if geladen["client/Gui"].stand.phase ~= phase0 then ende = M.jetzt() - ab end
		end
	end)
	horcher:Disconnect()
	pruefe("Echter Ablauf: Jedes Bauwerk meldet sich mit „fall“, 4,6 s lang sehen alle zu, dann kommt das Ergebnis", nach.fall == n and n >= 5 and ende ~= nil and ende >= 4.4 and ende <= 5.3 and sieht >= bilder * 0.9 and #RF.nachricht == 0, string.format("%d von %d Bauwerken, Ergebnis nach %.2f s, Kamera in %d von %d Bildern", nach.fall, n, ende or -1, sieht, bilder))
end)

pruefe("Nichts benutzt, was echtes Roblox ablehnt", #(M.verboten) == 0, table.concat(M.verboten, "; "))
fehlerZeigen("rkknall")
print(if ok then "rkknall: alle " .. n .. " Prüfungen bestanden" else "rkknall: FEHLER")
if not ok then error("rkknall: nicht alle Prüfungen bestanden", 0) end
