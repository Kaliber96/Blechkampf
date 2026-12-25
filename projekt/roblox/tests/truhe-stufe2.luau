-- Eigene Prüfungen: SELTENE Truhe (Große Kiste). Läuft in tests/truhen.sh nach den allgemeinen Prüfungen dieser Stufe.
-- h.st = ihr Eintrag in Truhen.STUFEN, h.form = ihre Form, h.was = ihr Name, h.art = Kistenart, h.raum = { [Name] = Zahl } aller Teile und Modelle der Kammer im
-- ganzen Film; h.film(teil, jedes) spielt den Film ab und ruft jedes Bild jedes(b, t); h.zaehle(raum, name)
return function(h: any)
	-- Tiefster Punkt eines Teils über dem Podest
	local function tief(p: any): number
		local c, g = p.CFrame, p.Size
		local y = c.Position.Y - Truhen.ORT.Y
		if p.Shape and p.Shape.Name == "Ball" then return y - g.Y / 2 end
		if p.Shape and p.Shape.Name == "Cylinder" then return y - math.abs(c.RightVector.Y) * g.X / 2 - math.sqrt(math.max(0, 1 - c.RightVector.Y ^ 2)) * g.Y / 2 end
		return y - (math.abs(c.RightVector.Y) * g.X + math.abs(c.UpVector.Y) * g.Y + math.abs(c.LookVector.Y) * g.Z) / 2
	end
	local drehungen = (h.st.eigen :: any).drehungen
	local wege, halt, war, richtung = {} :: { number }, 0, nil :: any, 0
	local torWar, tor, ruhig = nil :: any, 0, 0
	local an, rueck, aus = 0, false, 99
	local riegel, unten, flach, ruht, seite, wander, ort = 0, 9, 0, 9, 0, 0, nil :: any
	local winkel, k0, links, rechts, hoch, boden, uebrig = {} :: any, 0, 0, 0, 0, 9, -1
	local vorher = table.clone(Werk.gespielt)
	-- Alle Stücke des Zerfalls beim ersten Mal merken; am Ende zählt, was davon noch da und zu sehen ist
	local alle = {} :: { any }
	local function nochDa(): number
		local n = 0
		for _, p in alle do if p.Parent and not rawget(p, "_weg") and p.Transparency < 1 then n += 1 end end
		return n
	end
	h.film({ t = "s", i = 12, selten = "r" }, function(b, t)
		local ab, sek = b.ab, b.sek
		if b.truhe and t < ab.abschluss then
			local rad, k, r, s
			local lage = 9
			for _, x in b.truhe.stuecke do
				if x.gruppe == "rad" and x.ort.Position.Y > h.form.schloss.Position.Y + 0.5 then rad = rad or x elseif x.gruppe == "k" then k = k or x elseif x.gruppe == "r" then r = r or x elseif x.gruppe == "s" then s = s or x end
				if x.gruppe == "s" or x.gruppe == "rad" then lage = math.min(lage, tief(x.teil)) end
			end
			local kc = k.teil.CFrame * k.ort:Inverse()
			if t > ab.spannung and t < ab.schloss then
				local o = kc:Inverse() * rad.teil.CFrame.Position - h.form.schloss.Position
				local w = math.atan2(o.X, o.Y)
				if war then
					local d = (w - war + math.pi) % (2 * math.pi) - math.pi
					if math.abs(d) < 0.004 then halt += 1 else
						local z = if d > 0 then 1 else -1
						if z ~= richtung then
							richtung = z
							table.insert(wege, 0)
						end
						wege[#wege] += math.deg(d)
					end
					-- Das große Rad der Tresortür dreht nur, wenn das kleine dreht
					local c = b.eigen.rad[1].teil.CFrame
					if torWar then
						local u = math.deg(math.acos(math.clamp(c.RightVector:Dot(torWar.RightVector), -1, 1)))
						if math.abs(d) < 0.001 then ruhig = math.max(ruhig, u) else tor += u end
					end
					torWar = c
				end
				war = w
			end
			if t > ab.schloss and r then riegel = math.max(riegel, ((kc:Inverse() * r.teil.CFrame).Position - r.ort.Position).Magnitude) end
			if t > ab.schloss then unten = math.min(unten, lage) end
			if t > ab.enthuellung + 0.6 then
				ruht, flach, seite = lage, math.abs(s.teil.CFrame.RightVector.Y), s.teil.CFrame.Position.X - Truhen.ORT.X
				if ort then wander = math.max(wander, (s.teil.CFrame.Position - ort).Magnitude) end
				ort = s.teil.CFrame.Position
			end
		end
		-- Lichter rund ums Podest
		if b.eigen.an < an and t < ab.abschluss then rueck = true end
		if t < ab.abschluss then an = b.eigen.an else aus = b.eigen.an end
		-- Wirbel
		if t > ab.abschluss + 0.03 and b.eigen.stuecke then
			if #alle == 0 then for _, x in b.eigen.stuecke do table.insert(alle, x.teil) end end
			k0, uebrig = math.max(k0, #b.eigen.stuecke), nochDa()
			for _, x in b.eigen.stuecke do
				local p = x.teil
				if p.Transparency >= 1 then continue end
				local o = p.CFrame.Position - Truhen.ORT
				hoch, boden = math.max(hoch, o.Y), math.min(boden, o.Y)
				if o.X * o.X + o.Z * o.Z > 0.2 then
					local w = math.atan2(o.X, o.Z)
					if winkel[p] then
						local d = (w - winkel[p] + math.pi) % (2 * math.pi) - math.pi
						if d > 0.01 then rechts += 1 elseif d < -0.01 then links += 1 end
					end
					winkel[p] = w
				end
			end
		end
	end)
	local function neu(n: string): number return h.zaehle(Werk.gespielt, "truhe_" .. n) - h.zaehle(vorher, "truhe_" .. n) end
	local text = {}
	local gut = #wege == #drehungen
	for i, w in wege do
		table.insert(text, string.format("%.0f°", w))
		local soll = drehungen[i]
		if not soll or math.abs(math.abs(w) - math.abs(soll.grad)) > 14 or (i > 1 and w * wege[i - 1] >= 0) then gut = false end
	end
	pruefe(h.was .. ": Das Handrad dreht hin, zurück und wieder hin, dazwischen steht es, jede Drehung rastet hörbar ein", gut and halt >= 3 and neu("drehen") == #drehungen and neu("raste") == #drehungen, table.concat(text, ", ") .. string.format(", %d Bilder still, %d Rastgeräusche", halt, neu("raste")))
	pruefe(h.was .. ": Das große Rad der Tresortür dreht mit und steht, wenn das Handrad steht", tor > 60 and ruhig < 0.5, string.format("%.0f° im Ganzen, im Stillstand %.2f°", tor, ruhig))
	pruefe(h.was .. ": Rund ums Podest gehen zwölf Lichter nacheinander an, keines zwischendurch aus, im Zerfall alle aus", h.zaehle(h.raum, "Zaehler") == 12 and an == 12 and not rueck and aus <= 1, string.format("%d an, am Ende %d", an, aus))
	pruefe(h.was .. ": Die Riegel fahren zurück, bevor das Schloss abfällt", riegel > 0.25, string.format("%.2f Studs", riegel))
	pruefe(h.was .. ": Das Schloss rollt zur Seite, kippt um und bleibt flach auf dem Podest liegen", unten > -0.12 and ruht > -0.05 and ruht < 0.12 and flach > 0.99 and seite > 1.2 and wander < 0.01, string.format("tiefster Punkt %.2f, liegt %.2f über dem Podest, %.2f neben der Mitte, Achse %.2f", unten, ruht, seite, flach))
	pruefe(h.was .. ": Im Wirbel kreisen alle Stücke in dieselbe Richtung, keines im Boden, am Ende sind sie fort", k0 > 80 and rechts > 200 and links < rechts * 0.01 and boden > 0 and hoch < 8.5 and uebrig < k0 * 0.2, string.format("%d Stücke, %d Schritte mit, %d gegen den Wirbel, von %.2f bis %.1f, übrig %d", k0, rechts, links, boden, hoch, uebrig))
	-- So lange steht der Name des Fundes voll da: von seiner fertigen Einblendung bis zum Ende der Belohnung (kürzeste Fassung, gewöhnlicher Fund)
	local echt, ein, los, lesbar, kurz = Werk.tween, nil :: any, nil :: any, 0, false
	Werk.tween = function(o: any, sek: number, ...)
		if o.Name == "Name" and o.Parent and o.Parent.Name == "Schau" then ein, los = sek, M.jetzt() end
		return echt(o, sek, ...)
	end
	h.film({ t = "s", i = 3, selten = "c" }, function(b, t)
		kurz = math.abs(b.sek.belohnung - h.st.dauer.belohnung[1]) < 1e-6
		if los and t < b.ab.abschluss then lesbar = M.jetzt() - los - ein end
	end)
	Werk.tween = echt
	pruefe(h.was .. ": Der Name des Fundes steht mindestens 0,6 Sekunden voll lesbar da", kurz and lesbar >= 0.6, string.format("%.2f s", lesbar))
	local klein = TB.bauen(Truhen.KISTEN[h.art], { fein = 0 })
	pruefe(h.was .. ": In der Lobby höchstens 45 Teile", klein.anzahl <= 45, klein.anzahl)
	klein.modell:Destroy()
end
