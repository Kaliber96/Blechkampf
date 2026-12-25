-- Eigene Prüfungen: GEWÖHNLICHE Truhe (Blechkiste). Läuft in tests/truhen.sh nach den allgemeinen Prüfungen dieser Stufe.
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
	local spalt, war, gipfel, zuletzt, steigt = 0, 0, 0, 0, false
	local unten, ruht, vorn, wander, ort = 9, 9, 9, 0, nil :: any
	local haken, pendel = nil :: any, 0
	local flickWeg = 0
	local reste, tiefste, hoechste, gross, k0, sichtbar = 0, 9, 0, 0, 0, -1
	local anfang = h.zaehle(Werk.gespielt, "truhe_klappern")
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
			local d, k, s, f
			local lage = 9
			for _, x in b.truhe.stuecke do
				if x.gruppe == "d" then d = d or x elseif x.gruppe == "k" then k = k or x elseif x.gruppe == "flick" then f = f or x elseif x.gruppe == "s" then
					s = s or x
					lage = math.min(lage, tief(x.teil))
				end
			end
			local kc = k.teil.CFrame * k.ort:Inverse()
			local function winkel(x: any): number return math.deg(math.acos(math.clamp((x.teil.CFrame * x.ort:Inverse()).UpVector:Dot(kc.UpVector), -1, 1))) end
			if t > ab.spannung and t < ab.oeffnen then
				local a = winkel(d)
				-- zählt, wie oft der Deckel aufklappt und wieder zufällt
				if a > war + 0.05 then steigt = true elseif a < war - 0.05 and steigt then
					steigt = false
					if war > 1 then gipfel += 1 end
				end
				war, spalt = a, math.max(spalt, a)
				flickWeg = math.max(flickWeg, winkel(f))
			end
			-- Das Schloss fällt, liegt dann still vor der Kiste auf dem Podest
			if t > ab.schloss then unten = math.min(unten, lage) end
			if t > ab.enthuellung + 0.4 then
				ruht, vorn = lage, math.min(vorn, s.teil.CFrame.Position.Z - Truhen.ORT.Z)
				if ort then wander = math.max(wander, (s.teil.CFrame.Position - ort).Magnitude) end
				ort = s.teil.CFrame.Position
			end
		end
		for _, x in b.ordner:GetChildren() do
			if x.Name == "Laterne" and x.Size.X > 3 then
				haken = haken or x.CFrame
				pendel = math.max(pendel, (x.CFrame.RightVector - haken.RightVector).Magnitude)
				break
			end
		end
		-- Zerfall: Bretter fallen auf das Podest, keine große Platte bleibt, nichts steckt im Boden
		if t > ab.abschluss + 0.03 and b.eigen.bretter then
			local kk = (t - ab.abschluss) / sek.abschluss
			k0 = math.max(k0, #b.eigen.bretter)
			if #alle == 0 then for _, x in b.eigen.bretter do table.insert(alle, x.teil) end end
			sichtbar = nochDa()
			for _, x in b.eigen.bretter do
				local p = x.teil
				local g = p.Size
				if p.Transparency < 1 then
					local u = tief(p)
					if kk > 0.56 and kk < 0.63 then
						reste += 1
						tiefste, hoechste = math.min(tiefste, u), math.max(hoechste, u)
					end
					if math.min(g.X, g.Y, g.Z) > 0.5 or (math.max(g.X, g.Y, g.Z) > 2 and g.X * g.Y + g.Y * g.Z + g.X * g.Z > 3.2) then gross += 1 end
				end
			end
		end
	end)
	local toene = h.zaehle(Werk.gespielt, "truhe_klappern") - anfang
	pruefe(h.was .. ": Der Deckel klappert bei jedem Ruck zweimal, der Flicken scheppert mit", gipfel >= 2 * #h.st.rucke and toene == 2 * #h.st.rucke and spalt > 2 and flickWeg > 1.5, string.format("%d-mal bis %.1f°, %d Töne, Flicken %.1f°", gipfel, spalt, toene, flickWeg))
	pruefe(h.was .. ": Das Schloss plumpst vor die Kiste, bleibt flach auf dem Podest liegen und steckt nie darin", unten > -0.12 and ruht > -0.05 and ruht < 0.08 and vorn > h.form.kante.Y + 0.4 and wander < 0.01, string.format("tiefster Punkt %.2f, liegt %.2f über dem Podest, %.2f vor der Mitte, rutscht %.3f", unten, ruht, vorn, wander))
	pruefe(h.was .. ": Beide Laternen pendeln mit", h.zaehle(h.raum, "Laterne") >= 8 and pendel > 0.03, string.format("%.3f", pendel))
	pruefe(h.was .. ": Sie fällt in Bretter auseinander, alle liegen auf dem Podest, keine große Platte darunter", k0 > 60 and reste > 100 and tiefste > -0.16 and hoechste < 0.75 and gross == 0, string.format("%d Stücke, tiefstes %.2f, höchstes %.2f, %d große", k0, tiefste, hoechste, gross))
	pruefe(h.was .. ": Am Ende des Films sind fast alle Bretter fort", sichtbar >= 0 and sichtbar < k0 * 0.35, sichtbar .. " von " .. k0)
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
	pruefe(h.was .. ": In der Lobby höchstens 30 Teile", klein.anzahl <= 30, klein.anzahl)
	klein.modell:Destroy()
end
