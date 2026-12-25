-- Eigene Prüfungen: LEGENDÄRE Truhe (Titan-Kiste). Läuft in tests/truhen.sh nach den allgemeinen Prüfungen dieser Stufe (was in h steht: tests/truhe-stufe3.luau).
return function(h: any)
	local st, e = h.st, h.st.eigen
	local ORT = Truhen.ORT
	-- Lage eines beweglichen Teils gegenüber seinem Platz in der Form, gemessen am Körper (oder am Deckel)
	local function lage(b: any, gruppe: string, an: string): any
		local a, k
		for _, s in b.truhe.stuecke do
			if s.gruppe == gruppe and not a then a = s elseif s.gruppe == an and not k then k = s end
		end
		if not a or not k then return nil end
		return (k.teil.CFrame * k.ort:Inverse()):Inverse() * (a.teil.CFrame * a.ort:Inverse())
	end
	local stufen, kamm, bogenVor, bogenAn, bogenNach = {}, {}, 0, 0, 0
	local dreh, zuvor, zeit0 = { ruhe = 0, sturm = 0 }, nil :: any, 0
	local hoch, runden, winkel0 = 0, 0, nil :: any
	local spitze, rest, meist, oben = "", 999, 0, 0
	local toene0 = table.clone(Werk.gespielt)
	local sonne, sonneTief, sonneNeon = 999, 999, 0
	h.film({ t = "s", i = 53, selten = "l", n = "Skin-Probe" }, function(b, t)
		local ab, sek = b.ab, b.sek
		local anteil = (t - ab.spannung) / sek.spannung
		if b.truhe and t < ab.abschluss then
			local s = lage(b, "saeulen", "k")
			if s and t < ab.oeffnen then
				for i, a in { 0.03, st.rucke[2].ab - 0.02, st.rucke[3].ab - 0.02, 1.02 } do if anteil < a then stufen[i] = s.Position.Y end end
			end
			local k = lage(b, "strahl0", "d")
			if k and t < ab.oeffnen then
				kamm[1] = kamm[1] or k.Position.Y
				kamm[2] = k.Position.Y
			end
			local f = lage(b, "funkenA", "k")
			if f then
				local w = math.atan2(f.LookVector.X, f.LookVector.Z)
				if zuvor then
					local d = math.abs((w - zuvor + math.pi) % (2 * math.pi) - math.pi) / math.max(0.001, t - zeit0)
					if t < ab.oeffnen then dreh.ruhe = math.max(dreh.ruhe, d) elseif t > ab.enthuellung and t < ab.enthuellung + 0.8 then dreh.sturm = math.max(dreh.sturm, d) end
				end
				zuvor, zeit0 = w, t
			end
		end
		local an = 0
		for _, x in b.ordner:GetDescendants() do if x.Name == "Lichtbogen" and x.Enabled and x.Brightness > 0.3 then an += 1 end end
		if anteil < st.rucke[3].ab then bogenVor = math.max(bogenVor, an) elseif t < ab.oeffnen then bogenAn = math.max(bogenAn, an) elseif t > ab.enthuellung then bogenNach = math.max(bogenNach, an) end
		-- Quelle des Lichtsturms: steigt und umrundet die Truhe
		local q = b.anker.Sturm1
		if t > ab.enthuellung + 0.08 and t < ab.enthuellung + e.sturmSek then
			local p = q.CFrame.Position - ORT
			hoch = math.max(hoch, p.Y)
			local w = math.atan2(p.Z, p.X)
			if winkel0 then runden += math.abs((w - winkel0 + math.pi) % (2 * math.pi) - math.pi) / (2 * math.pi) end
			winkel0 = w
		end
		-- Der Strahlenkamm ist bis zum Öffnen ganz im Bild (nur bei ruhiger Kamera nah am Schloss darf die Spitze an den Rand)
		if b.truhe and t > ab.ankunft + 0.3 and t < ab.schloss then
			for _, x in b.truhe.stuecke do if x.gruppe == "strahl0" then
				local r = cam.CFrame:Inverse() * (x.teil.CFrame * V(0, x.teil.Size.Y / 2, 0))
				if math.abs(r.Y) > math.tan(math.rad(cam.FieldOfView) / 2) * -r.Z then spitze = string.format("bei %.2f s", t) end
			end end
		end
		-- Sonnenaufgang: Während der Fund schwebt, stehen Strahlen über und neben dem offenen Deckel, hinter dem Fund
		if b.truhe and t > ab.belohnung and t < ab.abschluss then
			local n = 0
			for _, x in b.truhe.stuecke do if string.sub(x.gruppe, 1, 6) == "strahl" then
				local s = x.teil.CFrame * V(0, x.teil.Size.Y / 2, 0) - ORT
				if s.Y > 6 then n += 1 end
				sonneTief = math.min(sonneTief, -s.Z)
				if x.teil.Material.Name == "Neon" then sonneNeon += 1 end
			end end
			sonne = math.min(sonne, n)
		end
		if t > ab.abschluss then
			meist = math.max(meist, #b.splitter)
			for _, x in b.splitter do oben = math.max(oben, x.teil.CFrame.Position.Y - ORT.Y) end
			if b.truhe and t > ab.abschluss + 0.96 * sek.abschluss then
				local n = 0
				for _, p in b.truhe.modell:GetDescendants() do if p:IsA("BasePart") and p.Transparency < 1 then n += 1 end end
				rest = math.min(rest, n)
			end
		end
	end)
	local v = e.saeulenHoch
	pruefe(h.was .. ": Die Säulen fahren bei jedem Ruck ein Drittel aus", stufen[4] ~= nil and math.abs(stufen[1]) < 0.02 and math.abs(stufen[2] - v / 3) < 0.05 and math.abs(stufen[3] - v * 2 / 3) < 0.05 and math.abs(stufen[4] - v) < 0.06,
		string.format("%.2f, %.2f, %.2f, %.2f von %.2f", stufen[1] or -1, stufen[2] or -1, stufen[3] or -1, stufen[4] or -1, v))
	pruefe(h.was .. ": Der Strahlenkamm hebt sich aus dem Deckel", kamm[1] ~= nil and math.abs(kamm[1] + e.kammTief) < 0.03 and math.abs(kamm[2]) < 0.04, string.format("%.2f → %.2f", kamm[1] or 9, kamm[2] or 9))
	pruefe(h.was .. ": Der Strahlenkamm bleibt bis zum Schloss ganz im Bild", spitze == "", spitze)
	pruefe(h.was .. ": Lichtbögen springen erst nach dem dritten Ruck über und sind beim Lichtstoß weg", bogenVor == 0 and bogenAn == 2 and bogenNach == 0, bogenVor .. ", " .. bogenAn .. ", " .. bogenNach)
	pruefe(h.was .. ": Im Lichtsturm kreisen die Funken viel schneller", dreh.sturm > 3 * dreh.ruhe and dreh.ruhe > 0.2, string.format("%.1f → %.1f je Sekunde", dreh.ruhe, dreh.sturm))
	pruefe(h.was .. ": Der Lichtsturm umrundet die Truhe mehrmals und steigt über sie hinaus", runden > 1.8 and hoch > 6, string.format("%.1f Runden, %.1f hoch", runden, hoch))
	pruefe(h.was .. ": Sie steigt als Wirbel aus Münzen und Rubinen auf, am Ende ist nichts mehr da", meist >= 30 and meist <= st.splitter.zahl[3] and oben > 6 and rest <= 6, string.format("%d Splitter, %.1f hoch, %d Teile übrig", meist, oben, rest))
	pruefe(h.was .. ": Hinter dem offenen Deckel geht eine Sonne auf und bleibt stehen, solange der Fund schwebt", sonne >= 8 and sonne < 999 and sonneTief > 1.5 and sonneNeon > 0, string.format("%d Strahlenhälften, mindestens %.1f hinter dem Fund", sonne, sonneTief))
	local fehlt = {}
	for _, n in { "saeule", "bogen", "sturm", "zerfall" } do if (Werk.gespielt["truhe_" .. n] or 0) <= (toene0["truhe_" .. n] or 0) then table.insert(fehlt, n) end end
	pruefe(h.was .. ": Säulen, Lichtbögen, Lichtsturm und Zerfall sind zu hören", #fehlt == 0, table.concat(fehlt, ", "))
	pruefe(h.was .. ": eigener Sonnensaal mit Strahlenkranz und Feuerschalen", h.zaehle(h.raum, "Sonnenstrahl") == 6 and h.zaehle(h.raum, "Flamme") == 2 and h.zaehle(h.raum, "Kristalle") == 0)
end
