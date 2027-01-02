-- ===== Truhen: Öffnungsfilm, Modell, Kleinbilder, Schutz vor Doppeltippen (wird von tests/truhe.sh hinter den Anfang von spiel.test.luau gehängt) =====
local TF, Truhen, TB = geladen["client/Truhenfilm"], geladen["shared/Truhen"], geladen["shared/Truhenbau"]
local Gui, Werk, Buehne, Leistung = geladen["client/Gui"], geladen["client/Werk"], geladen["client/Buehne"], geladen["client/Leistung"]
local Aktion = Netz.holen("Aktion")
local cam = workspace.CurrentCamera
local Licht = game:GetService("Lighting")
local pg = ich:WaitForChild("PlayerGui")
local V = M.Vector3.new
if not TF then
	-- Gegenprobe am alten Stand: Das alles gibt es dort nicht
	for _, was in { "Phasen", "Deckel federt", "Beschleunigen", "Aufräumen", "Abbruch", "Bester Fund", "Kleine Bildschirme", "Kleinbild und gesperrt", "Leistung" } do pruefe("Truhenfilm: " .. was, false, "Truhenfilm.luau fehlt") end
end

local function knopf(name: string): boolean
	for _, o in pg:GetDescendants() do
		if o.ClassName == "TextButton" and o.Name == name and not rawget(o, "_weg") then
			Gui.klickZeit = -1
			o.Activated:Fire()
			return true
		end
	end
	return false
end
local function gibt(name: string): any
	for _, o in pg:GetDescendants() do
		if o.Name == name and not rawget(o, "_weg") then return o end
	end
	return nil
end
local function kiste(art: string, teil: any?, wert: string?): any
	local inhalt: { any } = { { text = "300 Coins", art = "c", selten = "c" } }
	if wert == "gem" then table.insert(inhalt, { text = "12 Juwelen", art = "gem", selten = "c" }) end
	if teil then table.insert(inhalt, { text = teil.n or "Fund", art = "i", selten = teil.selten, t = teil.t, i = teil.i, doppelt = teil.doppelt }) end
	return { art = art, name = "Probe", inhalt = inhalt, rest = 0, coins = 0, glueckVoll = 0 }
end
-- Alles, was der Film verändern oder liegen lassen könnte
local function bestand(): { [string]: any }
	local z = { teile = 0, gui = 0, figuren = 0, namen = {} :: { [string]: number } }
	-- Karte und Lobby wechseln von selbst; gezählt wird, was sonst in der Welt liegt
	-- (auch die Vorführ-Roboter „Besucher“: Sie tauschen alle elf Sekunden den Skin, dann haben sie mehr oder weniger Teile)
	for _, o in workspace:GetChildren() do if o.Name ~= "Karte" and o.Name ~= "Vorkarte" and o.Name ~= "Lobby" and o.Name ~= "Besucher" and not o:FindFirstChildOfClass("Humanoid") then
		local n = 1 + #o:GetDescendants()
		-- Einschläge der Roboter im Hintergrund: ein Vorrat, den das Spiel immer wieder benutzt (Effekte.luau), kein Rest der Truhe
		if o.Name == "Effekte" then for _, x in o:GetChildren() do if x.Name == "Einschlag" or x.Name == "EffektOrt" then n -= 1 + #x:GetDescendants() end end end
		-- Auren liegen neben ihren Robotern, auch die der Vorführ-Roboter. Ein Rest ist nur, was zu keinem gehört
		if o.Name == "Auren" then
			n = 0
			for _, a in o:GetChildren() do
				local meins = false
				for _, r in geladen["client/AuraLeben"].liste do if r.aura and r.aura.ordner == a and r.figur.Parent then meins = true end end
				if not meins then n += 1 end
			end
		end
		z.teile += n
		z.namen[o.Name] = (z.namen[o.Name] or 0) + n
	end end
	for _, x in workspace:GetChildren() do if x.Name == "Truhenfund" or x.Name == "Truhenkammer" then z.figuren += 1 end end
	z.gui = #gibt("KistenFilm"):GetDescendants()
	return z
end
local function licht(): string
	return table.concat({ tostring(Licht.Brightness), tostring(Licht.ClockTime), tostring(Licht.Ambient), tostring(Licht.OutdoorAmbient), tostring(Licht.ExposureCompensation), tostring(Licht.FogEnd), tostring(Licht.EnvironmentDiffuseScale) }, " ")
end
local function kamera(): { any } return { cam.CameraType, cam.CameraSubject, cam.FieldOfView, cam.CFrame.Position } end
local function gleich(a: { any }, b: { any }): (boolean, string)
	local weg = (a[4] - b[4]).Magnitude
	return a[1] == b[1] and a[2] == b[2] and math.abs(a[3] - b[3]) < 0.5 and weg < 3, string.format("%s FOV %.1f→%.1f, Abstand %.2f", tostring(b[1]), a[3], b[3], weg)
end

Gui.menu(true, "kisten")
M.lauf(0.5)
Gui.kistenTempo = 1
Leistung.stufe = 3

if TF then
	-- 1) Phasen in richtiger Folge und Dauer, an echten Ereignissen gemessen (Töne, Deckel, Münzen, Schrift, Fach, Karten)
	do (function()
		local vor, l0 = kamera(), licht()
		local marken: { { any } }, wann: { [string]: number } = {}, {}
		local gesehen: { [string]: number } = {}
		for k, v in Werk.gespielt do gesehen[k] = v end
		local ab = M.jetzt()
		local function marke(name: string)
			if wann[name] then return end
			wann[name] = M.jetzt() - ab
			table.insert(marken, { name, M.jetzt() - ab })
		end
		local hoechst, ruhe, tiefst, fremd = 0, 0, 9, ""
		local wechsel, letzteFarbe: { number }, any = {}, nil
		local k = kiste("m", { t = "s", i = 12, selten = "e", n = "Skin-Probe" })
		local vorher = #k.inhalt
		Gui.kisteNeu(k)
		for _ = 1, 400 do
			M.lauf(0.03)
			for n, v in Werk.gespielt do
				if string.sub(n, 1, 6) == "truhe_" and v ~= (gesehen[n] or 0) then
					marke(string.sub(n, 7))
				end
			end
			local b = TF.stand()
			if b and not b.fertig then
				if b.truhe and b.t < b.ab.abschluss then
					-- Winkel des echten Deckels: aus einem Teil am Deckel gegen eines am Körper
					local d, kt
					for _, s in b.truhe.stuecke do
						if s.gruppe == "d" and not d then d = s elseif s.gruppe == "k" and not kt then kt = s end
					end
					local dc, kc = d.teil.CFrame * d.ort:Inverse(), kt.teil.CFrame * kt.ort:Inverse()
					local auf = math.deg(math.acos(math.clamp(dc.UpVector:Dot(kc.UpVector), -1, 1)))
					if b.t > b.ab.oeffnen then hoechst = math.max(hoechst, auf) else ruhe = math.max(ruhe, auf) end
					if hoechst > 100 and b.t > b.ab.enthuellung + 0.35 then tiefst = math.min(tiefst == 9 and 999 or tiefst, auf) end
				end
				if b.stufenNr ~= letzteFarbe then
					letzteFarbe = b.stufenNr
					table.insert(wechsel, M.jetzt() - ab)
				end
				if cam.CameraType.Name ~= "Scriptable" or (cam.CFrame.Position - Truhen.ORT).Magnitude > 25 then fremd = "falsche Kamera bei " .. b.t end
				if gibt("Name") and gibt("Schau") then marke("schrift") end
				if gibt("Inventar") then marke("fach") end
			end
			if gibt("Gewinn") then marke("karten") break end
		end
		local folge = {}
		for _, m in marken do table.insert(folge, m[1]) end
		local z: any = wann
		local d = Truhen.STUFEN.episch.dauer
		local soll = { "sturz", "aufsetzen", "ruck", "klick", "knarren", "stoss", "fund", "schrift", "flug", "inventar", "karten" }
		local letzte, richtig = -1, true
		for _, n in soll do
			if not z[n] or z[n] < letzte then richtig = false end
			letzte = z[n] or letzte
		end
		pruefe("Phasen: Sturz, Rucke, Schloss, Deckel, Licht, Fund, Schrift, Flug, Karten – in dieser Folge", richtig, table.concat(folge, " "))
		pruefe("Phasen: Bis der Deckel aufgeht, vergehen rund 2,2 Sekunden", z.knarren ~= nil and math.abs(z.knarren - 2.2) < 0.12, string.format("%.2f s", z.knarren or 0))
		local ganz = d.ankunft + d.spannung + d.schloss + d.oeffnen + d.enthuellung + d.belohnung[4] + d.abschluss
		pruefe("Phasen: Der ganze Film dauert so lange, wie es in Truhen.luau steht", z.karten ~= nil and math.abs(z.karten - ganz) < 0.45, string.format("%.2f s, Vorgabe %.2f s", z.karten or 0, ganz))
		local w = Truhen.STUFEN.episch.deckel.winkel
		pruefe("Deckel: schießt über und federt zurück", hoechst > w * 1.06 and hoechst < w * 1.3 and tiefst < w * 1.0, string.format("Ziel %d°, höchstens %.0f°, danach bis %.0f°", w, hoechst, tiefst))
		pruefe("Deckel: Beim Rucken öffnet er sich nur einen Spalt", ruhe > 2 and ruhe < 12, string.format("%.1f°", ruhe))
		pruefe("Kamera: Während des Films gilt nur seine", fremd == "", fremd)
		local dicht = 0
		for i, t in wechsel do
			local n = 0
			for j = i, #wechsel do if wechsel[j] - t < 0.999 then n += 1 end end
			dicht = math.max(dicht, n)
		end
		pruefe("Licht: höchstens drei Wechsel je Sekunde", #wechsel >= 4 and dicht <= 3, dicht .. " je Sekunde, " .. #wechsel .. " insgesamt")
		pruefe("Inhalt: Der Film verändert die Nachricht des Servers nicht, alle Gewinne kommen als Karten", #k.inhalt == vorher, vorher .. " Gewinne")
		pruefe("Licht des Spiels (Lighting) bleibt im Film unberührt", licht() == l0)
		M.lauf(1.5)
		local n = 0
		for _, o in pg:GetDescendants() do if o.Name == "Gewinn" and not rawget(o, "_weg") then n += 1 end end
		pruefe("Karten: jeder Gewinn hat eine, dazu die Knöpfe", n == vorher and gibt("Weiter") ~= nil and gibt("Anlegen") ~= nil, n .. " Karten")
		knopf("Weiter")
		M.lauf(0.6)
		local ok, text = gleich(vor, kamera())
		pruefe("Kamera: steht nach „Weiter“ wieder genau wie vorher", ok, text)
		fehlerZeigen("Ganzer Film")
	end)() end

	-- 2) Beschleunigen und Überspringen
	do (function()
		local function bisKarten(tipps: { number }): number
			local ab = M.jetzt()
			Gui.kisteNeu(kiste("m", { t = "h", i = 5, selten = "r" }))
			local i = 1
			for _ = 1, 400 do
				M.lauf(0.03)
				if tipps[i] and M.jetzt() - ab >= tipps[i] then
					i += 1
					knopf("Ueberspringen")
				end
				if gibt("Gewinn") then break end
			end
			local t = M.jetzt() - ab
			Gui.menu(false)
			M.lauf(0.1)
			Gui.menu(true, "kisten")
			M.lauf(0.1)
			return t
		end
		local ohne, eins, zwei = bisKarten({}), bisKarten({ 0.5 }), bisKarten({ 0.5, 0.7 })
		pruefe("Tippen: einmal macht den Film dreimal so schnell", math.abs(eins - (0.5 + (ohne - 0.5) / Truhen.TEMPO)) < 0.35, string.format("%.2f s statt %.2f s", eins, ohne))
		pruefe("Tippen: zweimal zeigt sofort die Karten", zwei < 0.95, string.format("%.2f s", zwei))
		fehlerZeigen("Tippen")
	end)() end

	-- 3) Alle Arten von bestem Fund und keiner
	do (function()
		local faelle = {
			{ "Skin gewöhnlich", { t = "s", i = 3, selten = "c" } }, { "Hut legendär", { t = "h", i = 5, selten = "l" } }, { "Aura mythisch", { t = "a", i = 34, selten = "m" } },
			{ "Schussfarbe selten", { t = "f", i = 3, selten = "r" } }, { "Skin doppelt", { t = "s", i = 12, selten = "e", doppelt = 400 } }, { "nur Juwelen", nil, "gem" }, { "nur Coins", nil },
		}
		local schlecht, hell = {}, {}
		local Reg, gesehen, sprung, schilder = geladen["client/Regung"], 0, 0, 0
		for _, f in faelle do
			local wellen0, fund, schrift, hoch, weg = M.teilchen.Truhe_welle or 0, false, "", -9, false
			Gui.kisteNeu(kiste("m", f[2], f[3]))
			local farbe: any = nil
			for _ = 1, 400 do
				M.lauf(0.03)
				local b = TF.stand()
				for _, m in workspace:GetChildren() do
					local r = m.Name == "Truhenfund" and Reg.von(m)
					if r then
						gesehen += 1
						if r.inLuft then sprung += 1 end
					end
				end
				if b and not b.fertig then
					if b.fund and b.t > b.ab.belohnung + 1.2 and b.t < b.ab.abschluss then
						fund = true
						hoch = math.max(hoch, b.anker.Fund.CFrame.Position.Y)
						farbe = b.farbe
					end
					if b.t > b.ab.enthuellung and b.t < b.ab.belohnung and gibt("Schau") then schrift = "zu früh" end
					local n = gibt("Schau")
					if n and n:FindFirstChild("Name") then schrift = n.Name end
				end
				local flieger = nil -- (der Träger der Funken heißt auch „Fund“)
				for _, x in if b and b.ordner then b.ordner:GetChildren() else {} do if x.Name == "Fund" and x:IsA("Model") then flieger = x end end
				if flieger and f[1] == "Aura mythisch" then
					local n = 0
					for _, x in flieger:GetDescendants() do if x.Name == "AuraTeil" then n += 1 end end
					schilder = math.max(schilder, n)
				end
				if gibt("Gewinn") then break end
			end
			for _, m in workspace:GetChildren() do if m.Name == "Truhenfund" then weg = true end end
			hell[f[1]] = farbe
			if not fund or schrift ~= "Schau" or weg or math.abs(hoch - Truhen.STUFEN.episch.gewinn.hoch) > 0.5 then table.insert(schlecht, f[1] .. string.format(" (Fund %s, Schrift %s, Höhe %.1f, bleibt %s)", tostring(fund), schrift, hoch, tostring(weg))) end
			local n = (M.teilchen.Truhe_welle or 0) - wellen0
			local soll = if f[2] and (f[2].selten == "l" or f[2].selten == "m") then 4 else 1
			if n ~= soll then table.insert(schlecht, f[1] .. ": " .. n .. " Druckwellen statt " .. soll) end
			knopf("Weiter")
			M.lauf(0.2)
		end
		pruefe("Fund: Der aufsteigende Roboter schwebt – er springt nicht und landet nicht mit Staub in der Luft", gesehen > 100 and sprung == 0, gesehen .. " Bilder, " .. sprung .. " im Sprung")
		pruefe("Bester Fund: Skin, Hut, Aura, Schussfarbe, doppelt und keiner – jeder steigt auf, wird benannt und wieder abgeräumt; ab legendär drei Druckwellen mehr", #schlecht == 0, table.concat(schlecht, "; "))
		pruefe("Bester Fund: Die festen Teile einer gewonnenen Aura fliegen mit ins Inventar", schilder > 0, schilder .. " Teile")
		local function wie(name: string, c: any): boolean
			local f = hell[name]
			return f ~= nil and math.abs(f.R - c.R) + math.abs(f.G - c.G) + math.abs(f.B - c.B) < 0.02
		end
		pruefe("Licht: verrät die Seltenheit", wie("Hut legendär", Werk.seltenFarbe("l")) and wie("Aura mythisch", Werk.seltenFarbe("m")) and wie("Schussfarbe selten", Werk.seltenFarbe("r")) and wie("nur Juwelen", Werk.BLAU))
		fehlerZeigen("Bester Fund")
	end)() end

	-- 4) Aufräumen: 20 Öffnungen hintereinander
	do (function()
		Gui.menu(false)
		M.lauf(0.5)
		Gui.menu(true, "kisten")
		M.lauf(0.5)
		local vor, k0, l0, schritte = bestand(), kamera(), licht(), #M.renderSchritte
		Gui.kistenTempo = 0.1
		local arten = { { t = "s", i = 3, selten = "c" }, { t = "h", i = 5, selten = "l" }, { t = "a", i = 7, selten = "m" }, { t = "f", i = 3, selten = "r" } }
		for i = 1, 20 do
			Gui.kisteNeu(kiste("m", arten[i % 5]))
			M.lauf(if i % 3 == 0 then 0.2 else 0.9) -- manche werden mitten im Film von der nächsten abgelöst
		end
		knopf("Weiter")
		Gui.menu(false)
		M.lauf(0.5)
		Gui.menu(true, "kisten")
		M.lauf(0.5)
		local nach = bestand()
		local mehr = {}
		for n, x in nach.namen do if x > (vor.namen[n] or 0) then table.insert(mehr, n .. " +" .. (x - (vor.namen[n] or 0))) end end
		pruefe("Aufräumen: 20 Öffnungen hintereinander lassen nichts zurück", nach.figuren == 0 and #mehr == 0 and nach.gui <= vor.gui and #M.renderSchritte == schritte and not TF.laeuft(), string.format("Teile %d → %d, Oberfläche %d → %d, Reste %d", vor.teile, nach.teile, vor.gui, nach.gui, nach.figuren) .. " " .. table.concat(mehr, ", "))
		local ok, text = gleich(k0, kamera())
		pruefe("Aufräumen: Kamera und Licht wie vorher", ok and licht() == l0, text)
		Gui.kistenTempo = 1
		fehlerZeigen("20 Öffnungen")
	end)() end

	-- 5) Abbruch in jeder Phase
	do (function()
		local schlecht = {}
		local function abbruch(name: string, phase: string, tun: () -> (), ohneKamera: boolean?)
			Gui.menu(true, "kisten")
			M.lauf(0.4)
			local k0, l0 = kamera(), licht()
			Gui.kisteNeu(kiste("m", { t = "s", i = 12, selten = "l" }))
			local da = false
			for _ = 1, 400 do
				M.lauf(0.03)
				local b = TF.stand()
				if b and (if phase == "karten" then b.fertig else b.t > b.ab[phase] + b.sek[phase] * 0.5) then da = true break end
			end
			tun()
			M.lauf(0.3)
			local ok, text = gleich(k0, kamera())
			if not da or TF.laeuft() or workspace:FindFirstChild("Truhenkammer") or workspace:FindFirstChild("Truhenfund") or (not ok and not ohneKamera) or licht() ~= l0 or geladen["client/Glas"].inKammer then table.insert(schlecht, name .. " in " .. phase .. ": " .. text) end
		end
		for _, p in { "ankunft", "spannung", "schloss", "oeffnen", "enthuellung", "belohnung", "abschluss", "karten" } do abbruch("Menü zu", p, function() Gui.menu(false) end) end
		pruefe("Abbruch: Menü zu in jeder Phase stellt Kamera, Sichtfeld, Licht und Unschärfe wieder her", #schlecht == 0, table.concat(schlecht, "; "))
		table.clear(schlecht)
		-- neue Figur mitten im Film: Die Kamera gehört ihr
		local alt = ich.Character
		local neu = M.inst("Model", "Neu")
		local wurzel = M.inst("Part", "HumanoidRootPart")
		wurzel.Parent = neu
		neu.PrimaryPart = wurzel
		wurzel.Position = alt.PrimaryPart.Position
		local kopf = M.inst("Part", "Head")
		kopf.Parent = neu
		local hum = M.inst("Humanoid", "Humanoid")
		hum.Parent = neu
		abbruch("Neue Figur", "enthuellung", function()
			ich.Character = neu
			M.lauf(0.06)
			if cam.CameraSubject ~= hum or cam.CameraType.Name ~= "Custom" then table.insert(schlecht, "Kamera folgt nicht der neuen Figur: " .. tostring(cam.CameraType)) end
			if not Gui.filmOffen then table.insert(schlecht, "Karten fehlen") end
			ich.Character = alt
			Gui.menu(false)
		end, true)
		-- Tod: keine Figur mehr
		abbruch("Ohne Figur", "spannung", function()
			ich.Character = nil
			M.lauf(0.1)
			Gui.menu(false)
			M.lauf(0.1)
			if (cam.CFrame.Position - Truhen.ORT).Magnitude < 200 then table.insert(schlecht, "Kamera hängt in der Kammer") end
			ich.Character = alt
		end, true)
		M.lauf(0.5)
		if cam.CameraSubject ~= alt:FindFirstChildOfClass("Humanoid") then table.insert(schlecht, "Kamera nicht wieder an der eigenen Figur") end
		-- Siegerehrung will die Kamera
		abbruch("Siegerehrung", "belohnung", function() TF.abgeben() Gui.menu(false) end, true)
		pruefe("Abbruch: neue Figur, keine Figur, Siegerehrung – niemand hängt in der Kammer fest", #schlecht == 0, table.concat(schlecht, "; "))
		fehlerZeigen("Abbruch")
	end)() end

	-- 6) Kaputter Film: Der alte springt ein, die Kiste geht trotzdem auf
	do (function()
		Gui.menu(true, "kisten")
		local echt = TB.bauen
		local kleine = 0
		TB.bauen = function(name: string, w: any)
			if w.innen and w.fein == 3 then error("Probe") end
			kleine += 1
			return echt(name, w)
		end
		Gui.kistenTempo = 0.05
		Gui.kisteNeu(kiste("m", { t = "s", i = 12, selten = "e" }))
		M.lauf(1.5)
		TB.bauen = echt
		pruefe("Geht der Film kaputt, zeigt der alte die Gewinne", gibt("Gewinn") ~= nil and gibt("Weiter") ~= nil and not TF.laeuft())
		knopf("Weiter")
		Gui.kistenTempo = 1
		M.lauf(0.2)
		fehlerZeigen("Rückfall")
	end)() end

	-- 7) Kleine Bildschirme: Truhe und Fund sind ganz im Bild
	do (function()
		local vorher = cam.ViewportSize
		local schlecht = {}
		for _, g in { { 1280, 720 }, { 844, 390 }, { 667, 375 }, { 390, 844 }, { 1024, 768 }, { 2400, 1080 } } do
			cam.ViewportSize = M.Vector2.new(g[1], g[2])
			local function drin(p: any, rand: number): boolean
				local q = cam.CFrame:Inverse() * p
				if q.Z > -0.5 then return false end
				local h = math.tan(math.rad(cam.FieldOfView) / 2) * -q.Z
				return math.abs(q.Y) < h * rand and math.abs(q.X) < h * g[1] / g[2] * rand
			end
			Gui.kisteNeu(kiste("m", { t = "s", i = 12, selten = "e" }))
			for _ = 1, 400 do
				M.lauf(0.03)
				local b = TF.stand()
				if not b or b.fertig then break end
				local t = b.t
				if (t > b.ab.ankunft + 0.3 and t < b.ab.spannung + b.sek.spannung * 0.6) or (t > b.ab.enthuellung + 0.1 and t < b.ab.belohnung) then
					local oben = if t > b.ab.enthuellung then 4.6 else 3.6
					for _, x in { -2.45, 2.45 } do
						for _, y in { 0.1, oben } do
							if not drin(Truhen.ORT + V(x, y, 0.5), 1.0) then schlecht[string.format("%dx%d Truhe", g[1], g[2])] = string.format("bei %.2f s", t) end
						end
					end
				end
				if b.fund and t > b.ab.belohnung + 1.2 and t < b.ab.abschluss then
					for _, d in { V(-1.4, 0, 0), V(1.4, 0, 0), V(0, 1.9, 0), V(0, -1.2, 0) } do
						if not drin(b.anker.Fund.CFrame.Position + d, 1) then schlecht[string.format("%dx%d Fund", g[1], g[2])] = string.format("bei %.2f s", t) end
					end
				end
			end
			Gui.menu(false)
			M.lauf(0.1)
			Gui.menu(true, "kisten")
			M.lauf(0.1)
		end
		cam.ViewportSize = vorher
		local l = {}
		for n, t in schlecht do table.insert(l, n .. " " .. t) end
		pruefe("Kleine Bildschirme: Truhe und Fund sind auf Handy (quer und hochkant), Tablet und PC ganz zu sehen", #l == 0, table.concat(l, "; "))
		fehlerZeigen("Kleine Bildschirme")
	end)() end

	-- 8) Leistung je Grafikstufe, „weniger Bewegung“
	do (function()
		for stufe = 1, 3 do
			Leistung.stufe = stufe
			local t0 = M.teilchen
			local vor = {}
			for n, x in t0 do vor[n] = x end
			Gui.kisteNeu(kiste("m", { t = "s", i = 12, selten = "l" }))
			for _ = 1, 400 do
				M.lauf(0.03)
				local b = TF.stand()
				if not b or b.fertig then break end
			end
			local summe = 0
			for n, x in M.teilchen do if string.sub(n, 1, 6) == "Truhe_" then summe += x - (vor[n] or 0) end end
			local m = TF.messung
			pruefe("Leistung Stufe " .. stufe .. ": Teile, Strahlen und Lichter im Rahmen", m.teile <= ({ 170, 300, 350 })[stufe] and m.strahlen <= 14 and m.lichter <= 3 and summe <= ({ 140, 250, 380 })[stufe], string.format("%d Teile, %d Strahlen, %d Lichter, %d Teilchen im ganzen Film", m.teile, m.strahlen, m.lichter, summe))
			Gui.menu(false)
			M.lauf(0.1)
			Gui.menu(true, "kisten")
			M.lauf(0.1)
		end
		Leistung.stufe = 3
		-- „weniger Bewegung“ in Roblox: kein Wackeln, kein Blitz
		local GS = game:GetService("GuiService")
		GS.ReducedMotionEnabled = true
		local zittern, blitz = 0, false
		Gui.kisteNeu(kiste("m", { t = "s", i = 12, selten = "l" }))
		for _ = 1, 400 do
			M.lauf(0.03)
			local b = TF.stand()
			if not b or b.fertig then break end
			local p, n = TF.kameraBei(b, b.t)
			zittern = math.max(zittern, (cam.CFrame.LookVector - (n - p).Unit).Magnitude)
			if b.blitz.BackgroundColor3 ~= nil and b.blitz.BackgroundTransparency < 0.99 then blitz = true end
		end
		GS.ReducedMotionEnabled = false
		Gui.menu(false)
		M.lauf(0.1)
		pruefe("„Weniger Bewegung“: Die Kamera zittert nicht, der Bildschirm blitzt nicht", zittern < 0.001 and not blitz, string.format("%.4f", zittern))
		-- Töne: jeder Name aus Truhen.luau ist ein echter Ton
		local Ton = geladen["client/Ton"]
		local fehlt = {}
		for n, l in Truhen.STUFEN.episch.toene do
			for _, k in l do
				M.lauf(0.6) -- spielen schon sehr viele Töne, lässt Ton.luau leise weg
				if not Ton.ton(k.ton, 1, 0.5) then table.insert(fehlt, n .. "/" .. k.ton) end
			end
		end
		pruefe("Töne: Alle Namen in Truhen.luau gibt es", #fehlt == 0, table.concat(fehlt, ", "))
		fehlerZeigen("Leistung")
	end)() end

	-- 12) Fund, Schrift, Abschluss: lesbar, frei zu sehen, kommt im Fach an; Splitter statt Klötze
	do (function()
		local st = Truhen.STUFEN.episch
		local vorher = cam.ViewportSize
		local function inVon(c: any): number
			local function l(x: number): number return if x <= 0.03928 then x / 12.92 else ((x + 0.055) / 1.055) ^ 2.4 end
			return 0.2126 * l(c.R) + 0.7152 * l(c.G) + 0.0722 * l(c.B)
		end
		local function kontrast(a: any, b: any): number
			local x, y = inVon(a), inVon(b)
			return (math.max(x, y) + 0.05) / (math.min(x, y) + 0.05)
		end
		-- „Fund“ heißen der Halter der Funken und das Modell: gemeint ist das Modell
		local function fundTeile(b: any): { any }
			for _, x in b.ordner:GetChildren() do if x.Name == "Fund" and x:IsA("Model") then return x:GetDescendants() end end
			return {}
		end
		-- Bildschirmlage eines Punkts: 0 bis 1 von links und von oben
		local function schirm(p: any): (number, number)
			local q = cam.CFrame:Inverse() * p
			local h = math.tan(math.rad(cam.FieldOfView) / 2) * -q.Z
			local seite = cam.ViewportSize.X / cam.ViewportSize.Y
			return 0.5 + q.X / (2 * h * seite), 0.5 - q.Y / (2 * h)
		end
		local schrift, flug, krone, tief, splitter = {}, {}, {}, 99, {}
		local ring, meiste, sprung, eingetaucht = 0, 0, 0, 9
		for nr, g in { { 1280, 720 }, { 844, 390 }, { 2532, 1170 }, { 390, 844 } } do
			cam.ViewportSize = M.Vector2.new(g[1], g[2])
			for _, f in if nr == 1 then { { "s", 12, "e" }, { "h", 5, "l" }, { "a", 7, "m" }, { "f", 3, "r" }, { "s", 3, "c" }, { "s", 4, "u" } } else { { "s", 12, "e" } } do
				Gui.kisteNeu(kiste("m", { t = f[1], i = f[2], selten = f[3] }))
				local wo = g[1] .. "x" .. g[2] .. " " .. f[1] .. f[2]
				local weg, letzte = 0, nil :: any
				local achsen: { [any]: any } = {}
				for _ = 1, 420 do
					M.lauf(0.03)
					local b = TF.stand()
					if not b or b.fertig then break end
					local t = b.t
					-- Schrift: Band dahinter, auch vor reinem Weiß gut lesbar
					local schau = gibt("Schau")
					if schau and t > b.ab.abschluss - 0.2 and t < b.ab.abschluss then
						local band = schau:FindFirstChild("Band")
						if not band then schrift[wo] = "kein Band" else
							local durch = 9
							for _, k in band:FindFirstChildOfClass("UIGradient").Transparency.a[1] do durch = math.min(durch, k.a[2]) end -- a = Punkte in der Nachbildung
							local grund = M.Color3.new(1, 1, 1):Lerp(band.BackgroundColor3, 1 - durch)
							for _, n in { "Seltenheit", "Name" } do
								local l = schau:FindFirstChild(n)
								local k = kontrast(l.TextColor3, grund)
								if k < 4.5 or l.TextStrokeTransparency > 0.05 then schrift[wo .. " " .. n] = string.format("Kontrast %.1f", k) end
								if l.Position.Y.Scale < band.Position.Y.Scale or l.Position.Y.Scale + l.Size.Y.Scale > band.Position.Y.Scale + band.Size.Y.Scale then schrift[wo .. " " .. n] = "neben dem Band" end
							end
						end
					end
					-- Krone der Truhe: höchstens einen Augenblick lang angeschnitten
					if b.truhe and t > b.ab.ankunft + 0.3 and t < b.ab.oeffnen then
						local hoch = 9
						for _, s in b.truhe.stuecke do if s.gruppe == "d" then local _, y = schirm(s.teil.Position + V(0, s.teil.Size.Y / 2, 0)) hoch = math.min(hoch, y) end end
						if hoch < 0 then krone[wo] = (krone[wo] or 0) + 0.03 end
					end
					if b.fund and t > b.ab.belohnung + st.gewinn.steigt and t < b.ab.abschluss then
						local alle = if b.fund.figur then b.fund.figur:GetDescendants() else fundTeile(b)
						if f[1] ~= "f" then for _, x in alle do if x:IsA("BasePart") and x.Transparency < 0.9 then tief = math.min(tief, x.Position.Y - x.Size.Y / 2) end end end
						local r = 0
						for _, x in b.ring do if x.Transparency < 0.1 then r += 1 end end
						ring = math.max(ring, r)
					end
					-- Flug: Fund und Kamera bleiben im freien Raum vor Säulen und Wand (Zylinder um die Truhe) – also verdeckt ihn nichts; am Ende ist er im Ring und passt hinein
					if b.fund and t >= b.ab.abschluss then
						local p = b.anker.Fund.CFrame.Position
						local d, c = p - Truhen.ORT, cam.CFrame.Position - Truhen.ORT
						for _, q in { d, c } do if q.X * q.X + q.Z * q.Z > 12.3 * 12.3 and q.Z < 0 or math.abs(q.X) > 14 or q.Z > 15.5 or q.Y > 16 then weg += 1 end end
						if b.fund.figur and t > b.ab.abschluss + 0.3 then flug[wo .. " lebt"] = "der lebende Roboter fliegt mit" end
						local lo, hi = 9, -9
						for _, x in fundTeile(b) do if x:IsA("BasePart") and x.Transparency < 0.9 then local _, y = schirm(x.Position) lo, hi = math.min(lo, y), math.max(hi, y) end end
						local x, y = schirm(p)
						if hi > lo then letzte = { x, y, hi - lo } end -- nach der Ankunft ist er weg
					end
					-- Zerfall: keine großen Teile in Leuchtfarbe, Splitter begrenzt
					if t > b.ab.abschluss then
						local n = #b.splitter
						meiste = math.max(meiste, n)
						for _, x in b.ordner:GetDescendants() do
							if x:IsA("BasePart") and (x.Name == "Truhe" and x.Parent.Name ~= "Kristalle" or x.Name == "Splitter") and x.Material.Name == "Neon" and x.Transparency < 0.5 and math.max(x.Size.X, x.Size.Y, x.Size.Z) > 1 and t > b.ab.abschluss + 0.5 then splitter[wo] = string.format("%.1f Studs groß bei %.2f s", math.max(x.Size.X, x.Size.Y, x.Size.Z), t) end
						end
					end
					-- Münzen: kippen weich auf die Seite, stecken nicht im Boden
					if nr == 1 and b.muenzLos and t < b.ab.abschluss then
						for _, m in b.muenzen do
							local c = m.teil.CFrame
							local a = c.RightVector
							if achsen[m] and (m.legt > 0 or m.still or m.prall > 1) then sprung = math.max(sprung, math.deg(math.acos(math.clamp(a:Dot(achsen[m]), -1, 1)))) end
							achsen[m] = a
							local boden = if m.ort.X * m.ort.X + m.ort.Z * m.ort.Z < 4.8 * 4.8 then 0 else -0.3
							eingetaucht = math.min(eingetaucht, m.ort.Y - 0.29 * math.sqrt(math.max(0, 1 - a.Y * a.Y)) - 0.05 * math.abs(a.Y) - boden)
						end
					end
				end
				if weg > 0 then flug[wo] = weg .. " Bilder verdeckt" end
				if not letzte then flug[wo] = "kein Flug" elseif math.abs(letzte[1] - TF.FACH.x) * g[1] / g[2] > 0.05 or math.abs(letzte[2] - TF.FACH.y) > 0.05 or letzte[3] > 0.155 then flug[wo .. " Ende"] = string.format("bei %.2f/%.2f, %.2f hoch", letzte[1], letzte[2], letzte[3]) end
				Gui.menu(false)
				M.lauf(0.1)
				Gui.menu(true, "kisten")
				M.lauf(0.1)
			end
		end
		cam.ViewportSize = vorher
		local function liste(t: any): string
			local l = {}
			for n, x in t do table.insert(l, n .. ": " .. tostring(x)) end
			return table.concat(l, "; ")
		end
		pruefe("Schrift zum Fund: dunkles Band dahinter, jede Seltenheit auch vor Weiß mit Kontrast 4,5 lesbar", next(schrift) == nil, liste(schrift))
		pruefe("Fund: fliegt frei vor Säulen und Wand, wird kleiner und landet im Ring", next(flug) == nil, liste(flug))
		local lang = 0
		for _, x in krone do lang = math.max(lang, x) end
		pruefe("Kamera: Die Kristallkrone bleibt bis zum Aufgehen im Bild", lang <= 0.15, liste(krone))
		pruefe("Fund: schwebt ganz über Truhenrand und Gold, unter ihm ein Lichtring", tief > 2.5 and ring >= 10, string.format("tiefster Punkt %.2f, Ring %d Stücke", tief, ring))
		pruefe("Zerfall: viele kleine Splitter, keine leuchtenden Klötze", next(splitter) == nil and meiste >= 30 and meiste <= st.splitter.zahl[3], meiste .. " Splitter zugleich " .. liste(splitter))
		pruefe("Münzen: rollen weich aus und stecken nicht im Boden", sprung < 40 and eingetaucht > -0.03, string.format("höchstens %.0f° je Bild, tiefster Rand %.3f", sprung, eingetaucht))
		-- Kamera: Der Lichtstoß wirft sie zurück, nicht schon der Deckel; das Schloss klirrt beim Aufschlag zweimal
		local k0 = Werk.gespielt.truhe_schlossfall or 0
		Gui.kisteNeu(kiste("m", { t = "h", i = 5, selten = "e" }))
		M.lauf(0.1)
		local b = TF.stand()
		local function wo(t: number): any local p = TF.kameraBei(b, t) return p end
		local a, m, e = wo(b.ab.oeffnen), wo(b.ab.enthuellung), wo(b.ab.enthuellung + 0.5)
		local anteil = (m - a).Magnitude / (e - a).Magnitude
		local schnell = (wo(b.ab.enthuellung + 0.05) - m).Magnitude / 0.05
		local davor = 0
		for i = 0, 10 do davor = math.max(davor, (wo(b.ab.oeffnen + i * 0.02) - wo(b.ab.oeffnen + i * 0.02 - 0.02)).Magnitude / 0.02) end
		pruefe("Kamera: Der Lichtstoß wirft sie zurück, der Deckel schiebt sie nur an", anteil < 0.45 and schnell > davor * 1.3, string.format("%.0f %% des Wegs vorher, %.0f vor und %.0f Studs/s nach dem Stoß", anteil * 100, davor, schnell))
		M.lauf(3)
		pruefe("Schloss: klirrt beim Aufschlag und beim Hüpfer", (Werk.gespielt.truhe_schlossfall or 0) - k0 == 2, tostring((Werk.gespielt.truhe_schlossfall or 0) - k0))
		-- Ohne Teil: über den Karten steht der Wert, keine zweite Truhe; mit Teil wird auch keine unsichtbare gebaut
		Gui.menu(false)
		M.lauf(0.1)
		Gui.menu(true, "kisten")
		local gebaut = 0
		local echt = Buehne.kiste3D
		Buehne.kiste3D = function(e: any, f: any, i: any, art: any, zu: any, offen: any) if offen then gebaut += 1 end return echt(e, f, i, art, zu, offen) end
		cam.ViewportSize = M.Vector2.new(1280, 720)
		Gui.kisteNeu(kiste("m", nil, "gem"))
		for _ = 1, 400 do M.lauf(0.03) if gibt("Gewinn") then break end end
		M.lauf(0.6)
		local f = gibt("BesterFund")
		pruefe("Ohne Teil: Über den Karten steht das Juwel, keine offene Truhe mehr", f ~= nil and f:FindFirstChild("Wert_gem") ~= nil and gibt("Kiste3D") == nil and gebaut == 0, gebaut .. " Truhen nebenher gebaut")
		knopf("Weiter")
		Gui.kisteNeu(kiste("m", { t = "s", i = 12, selten = "e" }))
		M.lauf(0.3)
		pruefe("Nebenher wird keine unsichtbare zweite Truhe gebaut", gebaut == 0 and gibt("Kiste3D") == nil, gebaut .. "")
		Buehne.kiste3D = echt
		cam.ViewportSize = vorher
		Gui.menu(false)
		M.lauf(0.1)
		fehlerZeigen("Fund und Abschluss")
	end)() end

	-- 13) Kamera bei halber Figur, Flackern, Doppeltipp, alle Mengen aus einer Datei, Teilezahl, Bewegungen im Menü, Ruhezustand der Lobby
	do (function()
		local st = Truhen.STUFEN.episch
		Gui.menu(true, "kisten")
		M.lauf(0.5)
		-- Die Figur ist schon gesetzt, ihr Humanoid kommt erst im Film an
		local alt = ich.Character
		ich.Character = nil
		M.lauf(0.1)
		local neu = M.inst("Model", "Neu")
		local w = M.inst("Part", "HumanoidRootPart")
		w.Parent = neu
		neu.PrimaryPart = w
		w.Position = alt.PrimaryPart.Position
		M.inst("Part", "Head").Parent = neu
		neu.Parent = workspace
		ich.Character = neu
		M.lauf(0.06)
		local start = cam.CameraType.Name
		Gui.kisteNeu(kiste("m", { t = "h", i = 5, selten = "r" }))
		M.lauf(0.1)
		local hum = M.inst("Humanoid", "Humanoid")
		hum.Health, hum.MaxHealth = 100, 100
		hum.Parent = neu
		M.lauf(0.6)
		Gui.menu(false)
		M.lauf(0.3)
		pruefe("Kamera: Kam die Figur erst im Film ganz an, folgt sie ihr danach", start == "Scriptable" and cam.CameraType.Name == "Custom" and cam.CameraSubject == hum, start .. " → " .. cam.CameraType.Name)
		ich.Character = alt
		neu:Destroy()
		M.lauf(0.3)

		-- Helligkeit der Lampe: Gipfel zählen, die mindestens 20 % über dem Tal davor und danach liegen
		local farben = {} -- auch die Farbe des Lichts darf nicht schneller springen
		local function gipfel(tipp: boolean): (number, string)
			local farbe, wechsel = nil :: any, {}
			Gui.menu(true, "kisten")
			M.lauf(0.3)
			Gui.kisteNeu(kiste("m", { t = "h", i = 5, selten = "l" }))
			local werte, zeiten = {}, {}
			for i = 1, 400 do
				M.lauf(0.03)
				local x = TF.stand()
				if not x or x.fertig then break end
				if tipp and x.tempo <= 1 then knopf("Ueberspringen") end
				table.insert(werte, x.lampe.Brightness)
				table.insert(zeiten, M.jetzt())
				local c = x.stufenNr
				if farbe and c ~= farbe then table.insert(wechsel, M.jetzt()) end
				farbe = c
			end
			local meist = 0
			for i, t in wechsel do
				local n = 0
				for j = i, #wechsel do if wechsel[j] - t < 1 then n += 1 end end
				meist = math.max(meist, n)
			end
			table.insert(farben, meist)
			Gui.menu(false)
			M.lauf(0.1)
			local spitzen, tal, hoch, hz, steigt = {}, werte[1], werte[1], zeiten[1], true
			for i = 2, #werte do
				if steigt then
					if werte[i] > hoch then hoch, hz = werte[i], zeiten[i] elseif werte[i] < hoch / 1.2 then
						if hoch > tal * 1.2 then table.insert(spitzen, hz) end
						steigt, tal = false, werte[i]
					end
				elseif werte[i] < tal then tal = werte[i] elseif werte[i] > tal * 1.2 then steigt, hoch, hz = true, werte[i], zeiten[i] end
			end
			local dicht, l = 0, {}
			for i, t in spitzen do
				local n = 0
				for j = i, #spitzen do if spitzen[j] - t < 1 then n += 1 end end
				dicht = math.max(dicht, n)
				table.insert(l, string.format("%.2f", t - zeiten[1]))
			end
			return dicht, table.concat(l, " ")
		end
		local n1, l1 = gipfel(false)
		local n2, l2 = gipfel(true)
		pruefe("Kein Flackern: höchstens drei Lichtgipfel und drei Farben je Sekunde, auch dreimal so schnell", n1 <= 3 and n2 <= 3 and farben[1] <= 3 and farben[2] <= 3, "Farben " .. farben[1] .. " und " .. farben[2] .. ", normal " .. n1 .. " (" .. l1 .. "), schnell " .. n2 .. " (" .. l2 .. ")")

		-- zweiter Tipp eines Doppeltipps auf „Öffnen“
		Gui.menu(true, "kisten")
		M.lauf(0.3)
		Gui.kisteNeu(kiste("m", { t = "h", i = 5, selten = "l" }))
		M.lauf(0.09)
		knopf("Ueberspringen")
		local t1 = TF.stand() and TF.stand().tempo
		M.lauf(0.3)
		knopf("Ueberspringen")
		local t2 = TF.stand() and TF.stand().tempo
		pruefe("Doppeltipp auf „Öffnen“ beschleunigt den Film nicht, ein Tipp danach schon", t1 == 1 and t2 == Truhen.TEMPO, tostring(t1) .. " → " .. tostring(t2))
		Gui.menu(false)
		M.lauf(0.1)

		-- alle Mengen auf 0: Dann kommt auch nichts
		local merk = { st.teilchen, st.treiben, st.strahlen, st.muenzen.zahl, st.nebel, st.schweif, st.splitter.zahl }
		local null = {}
		for n in st.teilchen do null[n] = { 0, 0, 0 } end
		st.teilchen, st.treiben, st.strahlen, st.muenzen.zahl, st.nebel, st.schweif, st.splitter.zahl = null, { 0, 0, 0 }, { 0, 0, 0 }, { 0, 0, 0 }, { 0, 0, 0 }, { 0, 0, 0 }, { 0, 0, 0 }
		local vor = table.clone(M.teilchen)
		Gui.menu(true, "kisten")
		M.lauf(0.3)
		Gui.kisteNeu(kiste("m", { t = "h", i = 5, selten = "l" }))
		local doch: { [string]: any } = {}
		for _ = 1, 400 do
			M.lauf(0.03)
			local b = TF.stand()
			if not b or b.fertig then break end
			for n, e in b.spruehen do if e.Enabled and e.Rate > 0 then doch[n] = e.Rate end end
			if #b.splitter > 0 then doch.splitterteile = #b.splitter end
			if gibt("Funke") then doch.funke = 1 end
		end
		for n, x in M.teilchen do if string.sub(n, 1, 6) == "Truhe_" and x > (vor[n] or 0) then doch[n] = x - (vor[n] or 0) end end
		st.teilchen, st.treiben, st.strahlen, st.muenzen.zahl, st.nebel, st.schweif, st.splitter.zahl = merk[1], merk[2], merk[3], merk[4], merk[5], merk[6], merk[7]
		local l = {}
		for n, x in doch do table.insert(l, n .. " " .. tostring(x)) end
		pruefe("Truhen.luau ist die einzige Quelle: Alle Mengen auf 0 heißt kein einziges Teilchen", #l == 0, table.concat(l, ", "))
		Gui.menu(false)
		M.lauf(0.1)

		-- Teile mit einem Roboter als Fund
		local viel = {}
		Gui.kistenTempo = 0.05
		for stufe = 2, 3 do
			Leistung.stufe = stufe
			for _, f in { { "s", 15 }, { "s", 53 }, { "s", 1 }, { "a", 7 } } do
				Gui.menu(true, "kisten")
				Gui.kisteNeu(kiste("m", { t = f[1], i = f[2], selten = "l" }))
				local meist = 0
				for _ = 1, 14 do
					M.lauf(0.03)
					local b = TF.stand()
					if b and not b.fertig then
						local n = 0
						for _, m in workspace:GetChildren() do
							if m.Name == "Truhenkammer" or (m.Name == "Truhenfund" and b.t >= b.ab.belohnung) then for _, p in m:GetDescendants() do if p:IsA("BasePart") and p.Transparency < 1 then n += 1 end end end
						end
						meist = math.max(meist, n)
					end
				end
				if meist > 350 or meist < 200 then table.insert(viel, "Stufe " .. stufe .. " " .. f[1] .. f[2] .. ": " .. meist) end
			end
		end
		Leistung.stufe, Gui.kistenTempo = 3, 1
		pruefe("Leistung: Kammer, Truhe und Roboter zusammen höchstens 350 Teile", #viel == 0, table.concat(viel, "; "))
		Gui.menu(false)
		M.lauf(0.1)

		-- Menü: Die Bewegungen der Kleinbilder enden mit ihrem Bild
		local pi = Spielstand.von(ich)
		local altC, altB = pi.coins, pi.boxes
		pi.coins, pi.boxes = 900000, { b = 0, g = 0, m = 5, t = 0 }
		local laeuft, neuGemacht = 0, 0
		local echt = M.meta.METH.Create
		M.meta.METH.Create = function(s: any, ziel: any, info: any, props: any)
			local t = echt(s, ziel, info, props)
			if not ((ziel._c == "UIStroke" and props.Transparency == 0.7) or (ziel._c == "Frame" and ziel._p.Name == "Bild" and props.Position)) then return t end
			neuGemacht += 1
			laeuft += 1
			return { Play = t.Play, Cancel = function() laeuft -= 1 end }
		end
		Gui.menu(true, "kistenkauf") -- dort stehen die Zeilen mit den Kleinbildern
		Spielstand.senden(ich)
		M.lauf(1)
		local eins = laeuft
		for _ = 1, 8 do
			Spielstand.senden(ich)
			M.lauf(0.6)
		end
		local zwei = laeuft
		M.meta.METH.Create = echt
		pi.coins, pi.boxes = altC, altB
		pruefe("Menü: Kleinbilder bereit schweben und atmen; beim Neuzeichnen sammeln sich keine Bewegungen an", eins >= 6 and zwei == eins and neuGemacht > eins * 3, eins .. " → " .. zwei .. " bei " .. neuGemacht .. " gestarteten")
		Gui.menu(false)
		M.lauf(0.3)

		-- Lobby: Kristalle und Fugen atmen, auf „Niedrig“ steht alles in seiner Farbe
		local lobby = workspace:FindFirstChild("Lobby")
		local t = lobby and lobby:FindFirstChild("Truhe", true)
		local hin = 0
		if t then
			local k0, typ = cam.CFrame, cam.CameraType
			M.lauf(5.5)
			local n = #TF.ruhende
			local x = TF.ruhende[1]
			local lo, hi, wechsel, letzte = 9, -9, 0, nil :: any
			-- nur der Takt selbst: Die Kamera steht dafür vor der Truhe
			if x then
				for _ = 1, 110 do
					M.lauf(0.03)
					cam.CFrame = M.CFrame.new(x.teil.Position + V(0, 0, 10))
					TF.bild(cam, 0.03)
					local h = x.teil.Color.R + x.teil.Color.G + x.teil.Color.B
					lo, hi = math.min(lo, h), math.max(hi, h)
					if letzte and h ~= letzte then wechsel += 1 end
					letzte = h
				end
			end
			Leistung.stufe = 1
			M.lauf(0.3)
			local zurueck = x ~= nil and x.teil.Color == x.farbe and #TF.ruhende == 0
			Leistung.stufe = 3
			cam.CFrame, cam.CameraType = k0, typ
			pruefe("Ruhezustand: Die Truhen der Lobby atmen langsam, auf „Niedrig“ stehen sie still", n >= 20 and n <= 180 and hi > lo * 1.4 and wechsel <= 30 and zurueck, string.format("%d Teile, Helligkeit %.2f bis %.2f, %d Wechsel in 3,3 s", n, lo, hi, wechsel))
			hin = n
		end
		pruefe("Ruhezustand: In der Lobby steht eine Truhe", hin > 0)
		-- „Niedrig“: Schild mit Ranke statt leerer Tafel, und in der Lobby bleibt sie auch ohne die Kleinteile sichtbar verziert
		local ranke = 0
		for _, s in TB.bauen("episch", { fein = 1, innen = true, vorn = true }).stuecke do
			local p = s.teil.Position
			if s.teil.Material.Name == "Neon" and p.Z > 1.3 and math.abs(math.abs(p.X) - 1.02) < 0.5 and math.abs(p.Y - 1.17) < 0.5 then ranke += 1 end
		end
		Leistung.stufe = 1
		local probe = M.inst("Model", "Probe")
		probe.Parent = lobby
		local dazu, bleibt = { Truhe = 0, TruheKlein = 0 }, { Truhe = 0, TruheKlein = 0 }
		for name in dazu do
			for _, x in TB.bauen("episch", { fein = 0, vorn = true, mass = 0.82 }).stuecke do
				local p = x.teil:Clone()
				p.Name, p.Anchored = name, true
				p.Parent = probe
				dazu[name] += 1
			end
		end
		for _ = 1, 3 do (game:GetService("RunService").Heartbeat :: any):Fire(0.03) end -- der Aufräumtakt von Leistung.luau (die Nachbildung ruft ihn nicht selbst)
		local vorn = 0
		for _, x in probe:GetChildren() do
			local p = x.Position / 0.82
			if x.Name == "Truhe" and x.Material.Name == "Neon" and p.Z > 1.3 and math.abs(math.abs(p.X) - 1.02) < 0.5 and math.abs(p.Y - 1.17) < 0.5 then vorn += 1 end
		end
		for _, x in probe:GetChildren() do if (x.LocalTransparencyModifier or 0) < 1 then bleibt[x.Name] += 1 end end
		Leistung.stufe = 3
		probe:Destroy()
		pruefe("„Niedrig“: Schilde mit Ranke, auch an der Lager-Truhe; die kleine Truhe fällt ganz weg", ranke >= 10 and vorn >= 10 and bleibt.TruheKlein == 0, ranke .. " Stücke Ranke im Film, " .. vorn .. " im Lager, dort bleiben " .. bleibt.Truhe .. " von " .. dazu.Truhe .. " Teilen, von der kleinen " .. bleibt.TruheKlein)
		fehlerZeigen("Kamera, Flackern, Mengen")
	end)() end

	-- 9) Kleinbilder, Lobby, Farbe gesperrt, eine Truhe überall
	do (function()
		local function bunt(m: any): number
			local s, n = 0, 0
			for _, x in m:GetDescendants() do
				if x:IsA("BasePart") then
					local c = x.Color
					s += math.max(c.R, c.G, c.B) - math.min(c.R, c.G, c.B)
					n += 1
				end
			end
			return s / math.max(1, n)
		end
		local a, b = TB.bauen("episch", { fein = 0 }), TB.bauen("episch", { fein = 0, gesperrt = true })
		local neon = 0
		for _, x in b.modell:GetDescendants() do if x:IsA("BasePart") and x.Material.Name == "Neon" then neon += 1 end end
		pruefe("Gesperrt: grau, ohne Leuchten, mit Kette", bunt(b.modell) < bunt(a.modell) * 0.4 and neon == 0 and b.anzahl > a.anzahl, string.format("Farbkraft %.2f → %.2f, %d → %d Teile", bunt(a.modell), bunt(b.modell), a.anzahl, b.anzahl))
		pruefe("Kleinbild: jede Truhe hat ein eigenes gesperrtes Bild", Buehne.kistenNr("m", true) ~= Buehne.kistenNr("m") and Buehne.kistenNr("b", true) ~= Buehne.kistenNr("b") and Buehne.kistenNr("m", true) ~= Buehne.kistenNr("b", true))
		local pi = Spielstand.von(ich)
		local altC, altB = pi.coins, pi.boxes
		local function reihen(): (number, number)
			Spielstand.senden(ich)
			M.lauf(0.3)
			Gui.menu(false)
			Gui.menu(true, "kistenkauf")
			M.lauf(0.6)
			local da, zu = 0, 0
			for _, o in pg:GetDescendants() do
				if o.Name == "Truhe" and o.ClassName == "Frame" and not rawget(o, "_weg") then
					da += 1
					if not o:FindFirstChildOfClass("UIStroke") then zu += 1 end
				end
			end
			return da, zu
		end
		pi.coins, pi.boxes = 0, { b = 0, g = 0, m = 0, t = 0 }
		local d1, z1 = reihen()
		pi.coins, pi.boxes = 900000, { b = 0, g = 0, m = 2, t = 0 }
		local d2, z2 = reihen()
		pi.coins, pi.boxes = altC, altB
		pruefe("Menü: Die Zeilen der Mega-Kiste zeigen die Truhe; ohne Kiste und Coins gesperrt, sonst bereit", d1 >= 3 and z1 >= 3 and z2 <= z1 - 3, d1 .. " Bilder, gesperrt " .. z1 .. " → " .. z2)
		local n = 0
		local lobby = workspace:FindFirstChild("Lobby")
		-- episch ist, was violett leuchtet (die anderen Stufen tragen ihren Namen an den leuchtenden Teilen, siehe tests/truhen.test.luau)
		local leuchtet = 0
		for _, x in TB.bauen("episch", { fein = 0, vorn = true }).stuecke do if x.teil.Material.Name == "Neon" then leuchtet += 1 end end
		for _, x in if lobby then lobby:GetDescendants() else {} do if (x.Name == "Truhe" or x.Name == "TruheKlein") and x:IsA("BasePart") and x.Material.Name == "Neon" and not x:GetAttribute("Stufe") then n += 1 end end
		pruefe("Lobby: Die Mega-Kisten im Lager und auf der Pass-Treppe sind dieselbe Truhe", n == 2 * leuchtet and leuchtet > 5, n .. " leuchtende Teile für zwei Truhen")
		fehlerZeigen("Kleinbilder")
	end)() end
end

-- 10) Der alte Film (Ende des Blech-Passes, und wenn der neue einmal ausfällt): dieselbe Zahl Teile, dieselben Schritte
do (function()
	Gui.menu(true, "kisten")
	M.lauf(0.3)
	Gui.kistenTempo = 1
	local schlecht = {}
	for _, art in { "pass" } do
		local k0 = kamera()
		Gui.kisteNeu(kiste(art, { t = "s", i = 12, selten = "e" }))
		M.lauf(0.3)
		local vp = gibt("Kiste3D")
		local n = 0
		for _, x in if vp then vp:GetDescendants() else {} do if x:IsA("BasePart") then n += 1 end end
		if n ~= 22 then table.insert(schlecht, art .. ": " .. n .. " Teile") end
		if workspace:FindFirstChild("Truhenkammer") then table.insert(schlecht, art .. ": Kammer") end
		local saeule = false
		for _ = 1, 130 do
			M.lauf(0.03)
			if gibt("Lichtsaeule") then saeule = true end
			if gibt("Schau") then break end
		end
		if not saeule or not gibt("Schau") then table.insert(schlecht, art .. ": Ablauf anders") end
		local ok, text = gleich(k0, kamera())
		if not ok then table.insert(schlecht, art .. ": Kamera " .. text) end
		knopf("Ueberspringen")
		M.lauf(0.6)
		if not gibt("Gewinn") then table.insert(schlecht, art .. ": ein Tipp überspringt nicht mehr") end
		knopf("Weiter")
		M.lauf(0.2)
	end
	pruefe("Kiste am Ende des Blech-Passes: Aussehen und Film unverändert, ein Tipp überspringt", #schlecht == 0, table.concat(schlecht, "; "))
	fehlerZeigen("Alter Film")
end)() end

-- 11) Doppeltippen: auf der Leitung (auch ein verändertes Spiel) und am Knopf
do (function()
	local pi = Spielstand.von(ich)
	local alt = { coins = pi.coins, boxes = pi.boxes }
	Gui.kistenTempo = 0.05
	pi.coins, pi.boxes = 900000, { b = 0, g = 0, m = 6, t = 0 }
	Spielstand.senden(ich)
	M.lauf(2)
	Aktion:FireServer("kiste", "m")
	M.lauf(0.12)
	Aktion:FireServer("kiste", "m")
	M.lauf(0.12)
	local nach = pi.boxes.m
	M.lauf(1)
	Aktion:FireServer("kiste", "m")
	M.lauf(0.12)
	pruefe("Doppeltippen: Der Server öffnet nur eine Kiste, nach der Sperre geht die nächste", nach == 5 and pi.boxes.m == 4, "6 → " .. nach .. " → " .. pi.boxes.m)
	M.lauf(1.5)
	local z0 = pi.st.kisten
	Aktion:FireServer("kisteJetzt", "m")
	M.lauf(0.06)
	Aktion:FireServer("kisteJetzt", "m")
	M.lauf(0.5)
	pruefe("Doppeltippen: „Kaufen und öffnen“ kauft nur einmal", pi.st.kisten - z0 == 1, (pi.st.kisten - z0) .. " gekauft")
	-- auch auf Vorrat gekauft wird nur einmal: Titan-Kiste und Fünferpack
	M.lauf(1)
	local vorT, vorB, vorG = pi.boxes.t, pi.boxes.b, pi.gems
	pi.gems = 9000
	Aktion:FireServer("titan", "gem")
	M.lauf(0.12)
	Aktion:FireServer("titan", "gem")
	Aktion:FireServer("kisteKauf", "b", 5)
	M.lauf(0.12)
	Aktion:FireServer("kisteKauf", "b", 5)
	M.lauf(0.1)
	local neuT, neuB = pi.boxes.t - vorT, pi.boxes.b - vorB
	M.lauf(0.5)
	Aktion:FireServer("kisteKauf", "b", 5)
	M.lauf(0.1)
	-- Drachentruhe: genauso, mit Juwelen und mit Coins
	local vorD = pi.boxes.d or 0
	Aktion:FireServer("drache", "gem")
	M.lauf(0.12)
	Aktion:FireServer("drache", "gem")
	M.lauf(0.12)
	local neuD = (pi.boxes.d or 0) - vorD
	pruefe("Doppeltippen: Die Drachentruhe wird nur einmal gekauft", neuD == 1, "+" .. neuD)
	pi.boxes.d = vorD
	pruefe("Doppeltippen: Titan-Kiste und Fünferpack werden nur einmal gekauft, nach der Sperre wieder", neuT == 1 and neuB == 5 and pi.boxes.b - vorB == 10, "Titan +" .. neuT .. ", Blech +" .. neuB .. ", danach +" .. (pi.boxes.b - vorB))
	pi.gems, pi.boxes.t, pi.boxes.b = vorG, vorT, vorB
	M.lauf(1.5)
	-- am Knopf „Nochmal“: zweimal ganz schnell gedrückt, solange die Antwort unterwegs ist
	local vorher = pi.boxes.m
	local da = knopf("Nochmal")
	knopf("Nochmal")
	M.lauf(0.4)
	local eins = pi.boxes.m
	M.lauf(1.5)
	-- und flüssig weiter: jede Öffnung nur einen Tipp
	local n = 0
	while pi.boxes.m > 0 and n < 6 do
		n += 1
		if not knopf("Nochmal") then break end
		M.lauf(1.6)
	end
	pruefe("Nochmal: ein Doppeltipp öffnet eine Kiste, danach geht es flüssig weiter", da and vorher - eins == 1 and pi.boxes.m == 0 and n == eins, vorher .. " → " .. eins .. " → " .. pi.boxes.m .. " mit " .. n .. " Tipps")
	pi.coins, pi.boxes = alt.coins, alt.boxes
	Gui.menu(false)
	fehlerZeigen("Doppeltippen")
end)() end

print(if ok then "Truhen: alle Prüfungen bestanden" else "Truhen: FEHLER")
if not ok then error("Truhen-Prüfung nicht bestanden", 0) end
