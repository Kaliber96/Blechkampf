-- Eigene Prüfungen: MYTHISCHE Truhe (Drachentruhe). Läuft in tests/truhen.sh nach den allgemeinen Prüfungen dieser Stufe (was in h steht: tests/truhe-stufe3.luau).
return function(h: any)
	local st, e = h.st, h.st.eigen
	local ORT = Truhen.ORT
	local function stueck(b: any, gruppe: string): any
		for _, s in b.truhe.stuecke do if s.gruppe == gruppe then return s end end
		return nil
	end
	-- Abstand des Lids von der Mitte seines Auges: 0 = zu
	local function lid(b: any, seite: string): number?
		local a, l = stueck(b, "auge" .. seite), stueck(b, "lid" .. seite)
		if not a or not l then return nil end
		return (a.teil.CFrame:Inverse() * l.teil.CFrame).Position.Magnitude
	end
	local function maul(b: any): number
		local d, k = stueck(b, "d"), stueck(b, "k")
		if not d or not k then return -1 end
		return math.deg(math.acos(math.clamp((d.teil.CFrame * d.ort:Inverse()).UpVector:Dot((k.teil.CFrame * k.ort:Inverse()).UpVector), -1, 1)))
	end
	local schlaf, aufR, aufL, blick = 0, nil :: any, nil :: any, { 0, 0 }
	local platten, kreis, zunge = "", { 9, -9 }, 0
	local offen, zu, wiederAuf, hoerner, rest, meist, glut = 0, 999, 0, 0, 999, 0, 0
	local toene, gesehen = {}, table.clone(Werk.gespielt)
	local maulLeer, maulVoll, rachen, zungeAlt, zungeSprung = "", 0, "", nil :: any, 0 -- Zuschnappen: was im Maul zu sehen ist
	local gaumen = {} :: any
	local hornBild, zahnTief, sprung, hornVor, augen, fussX = 999, 9, 0, nil :: any, 9, 9
	h.film({ t = "s", i = 53, selten = "l", n = "Skin-Probe" }, function(b, t)
		local ab, sek = b.ab, b.sek
		for n, x in Werk.gespielt do if string.sub(n, 1, 6) == "truhe_" and x ~= (gesehen[n] or 0) then
			toene[string.sub(n, 7)] = toene[string.sub(n, 7)] or t
			toene.zahlAtem = (toene.zahlAtem or 0) + (if n == "truhe_atem" then 1 else 0)
			gesehen[n] = x
		end end
		if not b.truhe then return end
		if t < ab.oeffnen then
			local r, l = lid(b, "R"), lid(b, "L")
			if r and l then
				if t < ab.spannung + (e.auge1 - 0.02) * sek.spannung then schlaf = math.max(schlaf, r, l) end
				if r > 0.12 then aufR = aufR or t end
				if l > 0.12 then aufL = aufL or t end
			end
			local a, p = stueck(b, "augeR"), stueck(b, "pupilleR")
			if a and p then
				local x = (a.teil.CFrame:Inverse() * p.teil.CFrame).Position.X - (a.ort:Inverse() * p.ort).Position.X
				blick = { math.min(blick[1], x), math.max(blick[2], x) }
			end
		end
		if t < ab.enthuellung then
			for _, s in b.truhe.stuecke do if string.sub(s.gruppe, 1, 7) == "platten" then
				local p = s.teil.CFrame.Position - ORT
				if t > ab.spannung and p.Z > 1.4 and p.Y > 2.1 and math.abs(p.X) < 2.2 then platten = string.format("bei %.2f s", t) end
				if s.gruppe == "plattenA" and t > ab.spannung then kreis = { math.min(kreis[1], p.X), math.max(kreis[2], p.X) } end
			end end
		end
		-- Offenes Maul: Wie viele Hornteile ragen seitlich oder oben über den Kiefer hinaus? Hängen die Reißzähne? Springt beim Wechsel auf den frischen Kopf nichts?
		if t > ab.enthuellung + 0.4 and t < ab.abschluss + (e.schnapp - 0.03) * sek.abschluss then
			local links, rechts = 0, 0
			for _, s in b.truhe.stuecke do
				local p = s.teil.CFrame.Position - ORT
				if string.sub(s.gruppe, 1, 4) == "horn" and math.abs(p.X) > 1.95 and p.Y > 3.6 then if p.X < 0 then links += 1 else rechts += 1 end end
			end
			hornBild = math.min(hornBild, links, rechts)
			-- der Fuß jedes Horns steht neben dem Kiefer, nicht mehr oben auf ihm
			for seite, x in { hornL = -1.12, hornR = 1.12 } do
				local s = stueck(b, seite)
				if s then fussX = math.min(fussX, math.abs((s.teil.CFrame * s.ort:Inverse() * V(x, 2.98, -0.35)).X - ORT.X)) end
			end
			-- beide Augen stehen über dem Rand des Oberkiefers und sehen nach vorn
			for _, seite in { "L", "R" } do
				local x = stueck(b, "auge" .. seite)
				local vorn = if x then (x.teil.CFrame * x.ort:Inverse()).LookVector.Z else 9
				augen = math.min(augen, if x and vorn < -0.8 then x.teil.CFrame.Position.Y - ORT.Y else 0)
			end
			local a = stueck(b, "zahnV")
			if a then zahnTief = math.min(zahnTief, (a.teil.CFrame * a.ort:Inverse()).UpVector.Y) end
		end
		local h1 = stueck(b, "hornL")
		if h1 and t > ab.enthuellung + 0.2 and t < ab.abschluss + (e.glut - 0.02) * sek.abschluss then
			local p = h1.teil.CFrame * h1.ort:Inverse() * V(-1.12, 2.98, -0.35)
			if hornVor and t < ab.abschluss + (e.schnapp + 0.02) * sek.abschluss then sprung = math.max(sprung, (p - hornVor).Magnitude) end
			hornVor = p
		end
		local z = stueck(b, "zunge")
		if z and t > ab.enthuellung + 0.3 and t < ab.belohnung then
			local k = stueck(b, "k")
			zunge = math.max(zunge, ((k.teil.CFrame * k.ort:Inverse()):Inverse() * z.teil.CFrame).Position.Z - z.ort.Position.Z)
		end
		if t > ab.enthuellung + 0.4 and t < ab.belohnung then for _, s in b.truhe.stuecke do if s.gruppe == "gaumen" and s.teil.Material.Name ~= "Neon" and s.teil.Size.X * s.teil.Size.Z > 1.5 then gaumen[s] = s.teil.Color end end end
		if t > ab.enthuellung + 0.6 and t < ab.abschluss + (e.glut - 0.02) * sek.abschluss then
			local da, w = {} :: any, maul(b)
			for _, s in b.truhe.stuecke do if s.teil.Parent and not rawget(s.teil, "_weg") and s.teil.Transparency < 1 then da[s.gruppe] = (da[s.gruppe] or 0) + 1 end end
			local ganz = (da.schatz or 0) >= 5 and (da.gaumen or 0) >= 3 and (da.zunge or 0) >= 1
			if w > 0.3 * h.st.deckel.winkel then
				if not ganz then maulLeer = string.format("bei %.2f s (%.0f°): Schatz %d, Gaumen %d, Zunge %d", t, w, da.schatz or 0, da.gaumen or 0, da.zunge or 0) elseif t > ab.abschluss then maulVoll += 1 end
			elseif t > ab.abschluss + e.schnapp * sek.abschluss + 0.25 and (da.schatz or da.gaumen or da.zunge) then rachen = string.format("bei %.2f s", t) end
			local z, k = stueck(b, "zunge"), stueck(b, "k")
			local p = if z and k then ((k.teil.CFrame * k.ort:Inverse()):Inverse() * z.teil.CFrame * z.ort:Inverse()).Position.Z else nil
			if p and zungeAlt and t < ab.abschluss + (e.schnapp - 0.02) * sek.abschluss then zungeSprung = math.max(zungeSprung, math.abs(p - zungeAlt)) end
			zungeAlt = p
		end
		if t > ab.abschluss then
			local r = (t - ab.abschluss) / sek.abschluss
			if r < e.schnapp - 0.03 then offen = math.max(offen, maul(b)) end
			if r > e.schnapp + 0.13 and r < e.glut then
				zu = math.min(zu, maul(b))
				if r > e.glut - 0.05 then wiederAuf = math.max(wiederAuf, maul(b)) end
				local n = 0
				for _, s in b.truhe.stuecke do if string.sub(s.gruppe, 1, 4) == "horn" and s.teil.CFrame.Position.Y - ORT.Y > 3.6 then n += 1 end end
				hoerner = math.max(hoerner, n)
			end
			meist = math.max(meist, #b.splitter)
			for _, x in b.splitter do if x.teil.Material.Name == "Neon" then glut = math.max(glut, x.teil.CFrame.Position.Y - ORT.Y) end end
			if r > 0.97 then
				local n = 0
				for _, p in b.truhe.modell:GetDescendants() do if p:IsA("BasePart") and p.Transparency < 1 then n += 1 end end
				rest = math.min(rest, n)
			end
		end
	end)
	local w = h.was
	pruefe(w .. ": Der Drache schläft mit geschlossenen Augen", schlaf < 0.06 and aufR ~= nil, string.format("Lid höchstens %.2f vom Auge", schlaf))
	pruefe(w .. ": Erst geht ein Auge auf, dann das zweite, dann knurrt er", aufR ~= nil and aufL ~= nil and toene.knurren ~= nil and aufR + 0.3 < aufL and aufL < toene.knurren + 0.05, string.format("%.2f, %.2f, %.2f", aufR or 0, aufL or 0, toene.knurren or 0))
	pruefe(w .. ": Das erste Auge sieht sich nach beiden Seiten um", blick[1] < -0.08 and blick[2] > 0.08, string.format("%.2f bis %.2f", blick[1], blick[2]))
	pruefe(w .. ": Im Schlaf ist er zu hören", (toene.zahlAtem or 0) >= 1, toene.zahlAtem or 0)
	pruefe(w .. ": Die Platten kreisen um ihn und verdecken nie sein Gesicht", platten == "" and kreis[2] - kreis[1] > 4, platten .. string.format(" von %.1f bis %.1f", kreis[1], kreis[2]))
	pruefe(w .. ": Mit dem Feuer schnellt die Zunge heraus", zunge > 0.3 and (M.teilchen.Truhe_feuer or 0) > 0, string.format("%.2f weit", zunge))
	pruefe(w .. ": Beim offenen Maul stehen die Hörner sichtbar daneben und die Reißzähne hängen vor dem Gaumen", hornBild >= 3 and hornBild < 999 and fussX > 1.6 and fussX < 9 and zahnTief > 0.6 and zahnTief <= 1, string.format("%d Hornteile je Seite, Fuß %.2f neben der Mitte, Zähne %.2f", hornBild, fussX, zahnTief))
	pruefe(w .. ": Beim offenen Maul spähen beide Augen über seinen Rand nach vorn", augen > 5 and augen < 7.5, string.format("mindestens %.1f hoch", augen))
	pruefe(w .. ": Die Hörner springen nicht, wenn der frische Kopf kommt", sprung < 0.75, string.format("höchstens %.2f Studs von Bild zu Bild", sprung))
	pruefe(w .. ": Fliegt der Fund davon, schnappt das Maul zu und bleibt zu, mit Hörnern", offen > 75 and zu >= 0 and zu < 3 and wiederAuf < 3 and hoerner >= 4, string.format("%.0f° → %.1f°, %.1f°, %d Teile über der Stirn", offen, zu, wiederAuf, hoerner))
	pruefe(w .. ": Danach zerfällt er zu Glut, die aufsteigt; am Ende ist nichts mehr da", meist >= 30 and meist <= st.splitter.zahl[3] and glut > 4 and rest <= 6, string.format("%d Glutstücke, %.1f hoch, %d Teile übrig", meist, glut, rest))
	pruefe(w .. ": Solange das Maul offen ist, sind Gold, Gaumen und Zunge darin, auch beim Zuschnappen; die Zunge springt nicht, und im geschlossenen Maul liegt nichts mehr", maulLeer == "" and maulVoll >= 5 and rachen == "" and zungeSprung < 0.2, if maulLeer ~= "" then maulLeer else string.format("%d Bilder im Abschluss, Zunge höchstens %.2f von Bild zu Bild %s", maulVoll, zungeSprung, rachen))
	-- Der häufigste Fund ist ein roter Roboter (Farbe wie Werk.AKZENT). Das rote Licht hellt den Gaumen im Bild rund 8,7-fach auf (gemessen); auch so muss er sich abheben
	do
		local function linear(v: number): number return math.min(1, (if v <= 0.04045 then v / 12.92 else ((v + 0.055) / 1.055) ^ 2.4) * 8.7) end
		local function licht2(c: any): number return 0.2126 * linear(c.R) + 0.7152 * linear(c.G) + 0.0722 * linear(c.B) end
		local n, mind = 0, 99
		for _, c in gaumen do
			n += 1
			mind = math.min(mind, (licht2(Werk.AKZENT) + 0.05) / (licht2(c) + 0.05))
		end
		pruefe(w .. ": Ein roter Roboter hebt sich deutlich vom Gaumen ab", n >= 2 and mind >= 3, string.format("Kontrast %.1f, %d Flächen", mind, n))
	end
	-- Boden der Höhle: Zwischen den Schollen glühen schmale Risse, keine großen Dreiecke – auf jeder Grafik-Stufe
	local boden, bodenGut = {}, true
	local tempo = Gui.kistenTempo
	Gui.kistenTempo = 0.15
	for g = 1, 3 do
		Leistung.stufe = g
		local platten2: { any }? = nil
		h.film(nil, function(b)
			if platten2 then return end
			platten2 = {}
			for _, x in b.ordner:GetDescendants() do if x.Name == "Scholle" then table.insert(platten2 :: any, { c = x.CFrame, g = x.Size }) end end
		end)
		local breit, offen2, alle = 0, 0, 0
		for i = -105, 105, 2 do for j = -105, 105, 2 do
			local x, z = i / 10, j / 10
			local r = math.sqrt(x * x + z * z)
			if r > 6.6 and r < 10.4 then
				alle += 1
				local nah = r - 6.4 -- bis zum Podest
				for _, s in platten2 or {} do
					local q = s.c:Inverse() * V(ORT.X + x, s.c.Position.Y, ORT.Z + z)
					nah = math.min(nah, math.sqrt(math.max(0, math.abs(q.X) - s.g.X / 2) ^ 2 + math.max(0, math.abs(q.Z) - s.g.Z / 2) ^ 2))
				end
				if nah > 0.02 then offen2 += 1 end
				breit = math.max(breit, nah * 2)
			end
		end end
		local anteil = offen2 / alle
		table.insert(boden, string.format("%d: Riss bis %.2f breit, %.1f %% glühen", g, breit, anteil * 100))
		if breit > 0.9 or anteil < 0.01 or anteil > 0.08 then bodenGut = false end
	end
	Gui.kistenTempo, Leistung.stufe = tempo, 3
	pruefe(w .. ": Zwischen den Felsschollen glühen nur schmale Risse, auf jeder Grafik-Stufe", bodenGut, table.concat(boden, "; "))
	local folge, richtig, alt = {}, true, -1
	for _, n in { "atem", "auge", "knurren", "klick", "knarren", "stoss", "schnapp", "asche" } do
		table.insert(folge, n .. (if toene[n] then string.format(" %.2f", toene[n]) else " fehlt"))
		if not toene[n] or toene[n] < alt then richtig = false end
		alt = toene[n] or alt
	end
	pruefe(w .. ": Atem, Auge, Knurren, Siegel, Maul, Feuer, Zuschnappen, Glut – zu hören in dieser Folge", richtig, table.concat(folge, ", "))
	pruefe(w .. ": eigene Drachenhöhle mit Glutsee und Rippen", h.zaehle(h.raum, "Glutsee") == 1 and h.zaehle(h.raum, "Rippe") >= 8 and h.zaehle(h.raum, "Kristalle") == 0)
end
