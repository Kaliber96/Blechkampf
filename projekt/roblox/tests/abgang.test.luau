-- ===== Abschuss-Effekte, Night-Shift-Teile, Feuerwerk =====
if not game:GetService("Players").LocalPlayer then M.spieler("Probe", 1, true) end
local Zi, KT, Bahn, FD = holen("shared/Zier"), holen("shared/Kaufteile"), holen("shared/AbgangBahn"), holen("shared/Fortschritt")
local Bau, HB, AB, AuraBau = holen("shared/Bau"), holen("shared/HutBau"), holen("shared/AuraBild"), holen("shared/AuraBau")
local A, Regung, Lei, Ef, Ton, FW = holen("client/Abgang"), holen("client/Regung"), holen("client/Leistung"), holen("client/Effekte"), holen("client/Ton"), holen("client/Feuerwerk")
local V3, CFr = M.Vector3.new, M.CFrame
local gut, schlecht = 0, 0
local function pruefe(was: string, ok: boolean, mehr: any?)
	if ok then gut += 1 else schlecht += 1 end
	print((if ok then "  ✓ " else "  ✗ ") .. was .. (if mehr ~= nil and mehr ~= "" then "  (" .. tostring(mehr) .. ")" else ""))
end
-- Bild für Bild: Das Bild (RenderStepped) meldet die Nachbildung nicht von selbst
local RunS = game:GetService("RunService")
local function lauf(sek: number) M.lauf(sek, function() RunS.RenderStepped:Fire(0.03) end) end
local STUFE = { "Niedrig", "Mittel", "Hoch" }
local cam = workspace.CurrentCamera
cam.CFrame = CFr.lookAt(V3(0, 5, 24), V3(0, 2, 0))
Regung.start()
A.start()
local BODEN = -2.3
local function rund(x: number): string return string.format("%.2f", x) end

-- 1) Liste: erspielt und aus dem Laden sauber getrennt
local alle: { { nr: number, x: any } } = {}
do
	for nr, x in Zi.EFFEKTE do table.insert(alle, { nr = nr, x = x }) end
	local erspielt, falsch = #alle, {}
	for _, nr in { 1001, 1002 } do table.insert(alle, { nr = nr, x = Zi.stueck("e", nr) or {} }) end
	for _, e in alle do
		if not e.x.art or not Bahn.ARTEN[e.x.art] then table.insert(falsch, tostring(e.x.n) .. " ohne Bahn") end
		if e.x.art and not Ton.NEU[Bahn.ARTEN[e.x.art].ton] then table.insert(falsch, tostring(e.x.n) .. " ohne Ton") end
	end
	pruefe("Jeder Abschuss-Effekt hat eine Bahn und einen Ton mit Ersatz; drei gibt es ohne Robux", erspielt >= 3 and #alle == erspielt + 2 and #falsch == 0, table.concat(falsch, "; "))
	local p: any = { st = { kills = 99 }, effekte = {}, effekt = 1 }
	local vor = Zi.hat(p, "e", 1)
	p.st.kills = 100
	pruefe("Frostbruch gehört einem ab 100 Abschüssen, vorher nicht", not vor and Zi.hat(p, "e", 1) and Zi.stueck("e", 1001).ab == nil and not Zi.hat({ effekte = {} }, "e", 1))
	pruefe("In Kisten und Sammlung stecken keine Abschuss-Effekte", FD.ZIER_SORTE.e == nil and FD.ZIER_SORTE.a == "a")
end

-- 2) Bahn: endet rechtzeitig, bleibt nah und über dem Boden, flackert nicht
do
	local spaet, weit, tief, flackert, sprung = 0, 0, 0, {}, 0
	for _, e in alle do
		local art = e.x.art
		if not Bahn.ARTEN[art] then continue end
		for i = 1, 160 do
			local s = Bahn.neu(art, i, e.x.f, BODEN, math.random)
			local war, wieder, vorher, steigt = false, false, 0, 0
			local ort: any = nil
			for k = 0, 170 do
				local t = k / 60
				local cf, g = Bahn.lage(s, t)
				if g > 0 then
					spaet = math.max(spaet, t)
					weit = math.max(weit, cf.Position.Magnitude)
					tief = math.max(tief, BODEN - cf.Position.Y)
					if war and vorher == 0 then wieder = true end
					if vorher > 0 and Bahn.stufe(g) > Bahn.stufe(vorher) and t > 0.4 then steigt += 1 end
					if ort then sprung = math.max(sprung, (cf.Position - ort).Magnitude) end
					war, ort = true, cf.Position
				end
				vorher = g
			end
			if wieder or steigt > 1 then flackert[art] = true end
		end
	end
	pruefe("Jedes Stückchen ist nach höchstens 2,6 s weg", spaet <= 2.6 and spaet > 2, rund(spaet) .. " s")
	pruefe("Nichts fliegt weiter als 6,5 Studs oder durch den Boden, nichts springt", weit <= 6.5 and tief <= 0 and sprung < 0.5, rund(weit) .. " / " .. rund(tief) .. " / " .. rund(sprung))
	pruefe("Kein Stückchen verschwindet und kommt wieder (kein Flackern)", next(flackert) == nil, next(flackert) or "")
	-- Glut: wird einmal heller und danach nur dunkler
	local dreht, letzte, richtung = 0, -1, 1
	local x = Zi.stueck("e", 1001)
	for k = 0, 156 do
		local c = Bahn.glut(x.f, M.Color3.fromRGB(60, 80, 120), k / 60)
		local h = 0.3 * c.R + 0.59 * c.G + 0.11 * c.B
		if letzte >= 0 and (h - letzte) * richtung < -1e-4 then
			dreht += 1
			richtung = -richtung
		end
		letzte = h
	end
	pruefe("„Licht aus“: Die Teile glühen einmal auf und verlöschen dann nur noch (kein Blitzen)", dreht == 1 and letzte < 0.35, "Wechsel: " .. dreht)
end

-- 3) Verdeckung: Von vorn gesehen, dahinter steht ein Gegner (2,2 × 4,4 Studs). Wie viel von ihm ist verdeckt? Raster aus 0,05 Studs
do
	local schlimm, werte = 0, {}
	for _, e in alle do
		local art = Bahn.ARTEN[e.x.art or ""]
		if not art then continue end
		local meist = 0
		for lauf = 1, 6 do
			local l = {}
			for i = 1, art.zahl[3] do table.insert(l, Bahn.neu(e.x.art, i, e.x.f, BODEN, math.random)) end
			for k = 1, 25 do
				local zu, felder = {}, 0
				for _, s in l do
					local cf, g = Bahn.lage(s, k / 10)
					if g <= 0 then continue end
					-- genau gerechnet: Trifft der Sehstrahl (Richtung −Z) den Quader, die Kugel?
					local h = s.g * g / 2
					local bx = math.abs(cf.RightVector.X * h.X) + math.abs(cf.UpVector.X * h.Y) + math.abs(cf.LookVector.X * h.Z)
					local by = math.abs(cf.RightVector.Y * h.X) + math.abs(cf.UpVector.Y * h.Y) + math.abs(cf.LookVector.Y * h.Z)
					local achsen = { { cf.RightVector, h.X }, { cf.UpVector, h.Y }, { cf.LookVector, h.Z } }
					for px = math.max(-22, math.floor((cf.X - bx) * 20)), math.min(21, math.floor((cf.X + bx) * 20)) do
						for py = math.max(-44, math.floor((cf.Y - by) * 20)), math.min(43, math.floor((cf.Y + by) * 20)) do
							local dx, dy = (px + 0.5) / 20 - cf.X, (py + 0.5) / 20 - cf.Y
							local von, bis = -1e9, 1e9
							if art.form == "K" then
								if dx * dx + dy * dy > h.X * h.X then bis = -2e9 end
							else
								for _, q in achsen do
									local o, d = dx * q[1].X + dy * q[1].Y, q[1].Z
									if math.abs(d) < 1e-6 then
										if math.abs(o) > q[2] then bis = -2e9 end
									else
										local t1, t2 = (-q[2] - o) / d, (q[2] - o) / d
										von, bis = math.max(von, math.min(t1, t2)), math.min(bis, math.max(t1, t2))
									end
								end
							end
							if von <= bis then
								local id = px * 1000 + py
								zu[id] = 1 - (1 - (zu[id] or 0)) * art.durch
							end
						end
					end
				end
				for _, d in zu do felder += d end
				meist = math.max(meist, felder / (44 * 88))
			end
		end
		schlimm = math.max(schlimm, meist)
		table.insert(werte, e.x.art .. " " .. math.floor(meist * 100 + 0.5) .. " %")
	end
	pruefe("Selbst auf Hoch verdecken die Stückchen höchstens ein Fünftel eines Gegners dahinter", schlimm <= 0.2, table.concat(werte, ", "))
end

-- 4) In der Welt: Wer hat was, wer sieht was
local Sp = game:GetService("Players")
local taeter = M.spieler("Sieger", 501)
Sp.PlayerAdded:Fire(taeter)
local opferNr = 0
local function opfer(ort: any): any
	opferNr += 1
	local f = Bau.roboter({ name = "Opfer" .. opferNr, farbe = M.Color3.new(0.2, 0.4, 1), akzent = M.Color3.new(0, 1, 1), arm = M.Color3.new(0.3, 0.3, 0.4), waffe = 1, skin = 1 })
	f:SetAttribute("Skin", 1)
	f.PrimaryPart.CFrame = CFr.new(ort)
	f.Parent = workspace:FindFirstChild("Figuren") or workspace
	return f
end
local function kill(ort: any, mehr: any?): any
	local e: any = { taeter = "Sieger", opfer = "Opfer" .. opferNr, taeterId = 501, opferId = -opferNr, pos = ort, of = M.Color3.new(0.2, 0.4, 1) }
	for k, v in mehr or {} do e[k] = v end
	return e
end
local function teile(name: string): (number, { any })
	local n, l = 0, {}
	for _, p in workspace:GetDescendants() do
		if p.Name == name and p.Position.Y < 5000 then
			n += 1
			table.insert(l, p)
		end
	end
	return n, l
end
do
	taeter:SetAttribute("KaufEffekt", nil)
	local ohne = A.fuer(kill(V3(0, 2.3, 0)))
	taeter:SetAttribute("KaufEffekt", 1002)
	local mit = A.fuer(kill(V3(0, 2.3, 0)))
	local zombie, selbst, bot = A.fuer(kill(V3(0, 2.3, 0), { zombie = true })), A.fuer(kill(V3(0, 2.3, 0), { opferId = 501 })), A.fuer(kill(V3(0, 2.3, 0), { taeterId = -7 }))
	taeter:SetAttribute("KaufEffekt", 4711)
	local unsinn = A.fuer(kill(V3(0, 2.3, 0)))
	taeter:SetAttribute("KaufEffekt", 1002)
	A.profil({ ein = { ae = 0 } })
	local aus = A.fuer(kill(V3(0, 2.3, 0)))
	opfer(V3(0, 2.3, 0))
	lauf(0.3)
	A.abschuss(kill(V3(0, 2.3, 0)))
	lauf(0.1)
	local ausTeile = teile("Abgang")
	A.profil({ ein = { ae = 1 } })
	pruefe("Nur wer einen Effekt trägt, löst ihn aus: nicht Zombies, Bots, der eigene Absturz oder eine falsche Nummer", ohne == nil and mit ~= nil and zombie == nil and selbst == nil and bot == nil and unsinn == nil)
	pruefe("Einstellung „Abschuss-Effekte: Aus“: Es bleibt beim normalen Zerfallen", aus == nil and ausTeile == 0 and A.an)
	lauf(3.5)
end

-- 5) Acht Abschüsse in 1,2 Sekunden, auf jeder Stufe und mit jedem Effekt
for stufe = 1, 3 do
	Lei.stufe = stufe
	local hoechst, laenger, fest, licht, uebrig, wrackSpaet, da = 0, 0, 0, 0, 0, 0, 0
	local instanzen: number? = nil
	local waechst = 0
	for runde = 1, 2 do
		for _, e in alle do
			taeter:SetAttribute("KaufEffekt", e.nr)
			local figuren = {}
			for i = 1, 8 do figuren[i] = opfer(V3((i - 4.5) * 5, 2.3, -6)) end
			local erste = opferNr - 8
			lauf(0.4)
			local ende = 0
			for i = 1, 8 do
				local ort = V3((i - 4.5) * 5, 2.3, -6)
				if A.abschuss(kill(ort, { opfer = "Opfer" .. (erste + i), opferId = -(erste + i) })) then da += 1 end
				ende = M.os.clock()
				lauf(0.15)
				local n, l = teile("Abgang")
				hoechst = math.max(hoechst, n)
				for _, p in l do
					if p.CanCollide or p.CanQuery or p.CanTouch or p.CastShadow or not p.Anchored then fest += 1 end
					if #p:GetChildren() > 0 then licht += 1 end
				end
			end
			for _, w in Regung.vorrat do if not w.frei then wrackSpaet = math.max(wrackSpaet, w.bis - w.start) end end
			for _, f in figuren do f:Destroy() end
			while teile("Abgang") > 0 and M.os.clock() - ende < 5 do lauf(0.05) end
			laenger = math.max(laenger, M.os.clock() - ende)
			lauf(0.6)
			uebrig = math.max(uebrig, (teile("Abgang")))
		end
		local n = 0
		for _, p in workspace:GetDescendants() do if p.Name == "Abgang" then n += 1 end end
		if instanzen then waechst = n - instanzen end
		instanzen = n
	end
	pruefe(STUFE[stufe] .. ": acht Abschüsse kurz hintereinander bleiben im festen Vorrat und sind rechtzeitig weg", da >= 70 and hoechst > 8 and hoechst <= A.VORRAT[stufe] and laenger <= 2.75 and uebrig == 0 and waechst <= 0,
		hoechst .. " von " .. A.VORRAT[stufe] .. " Teilen, " .. rund(laenger) .. " s, " .. da .. " zerfallen, Zuwachs " .. waechst)
	pruefe(STUFE[stufe] .. ": Stückchen halten nichts auf, werfen keinen Schatten und tragen kein Licht; Wrackteile bleiben höchstens 2,6 s", fest == 0 and licht == 0 and wrackSpaet > 0 and wrackSpaet <= 2.6 + 1e-6, rund(wrackSpaet) .. " s")
end
do
	-- Umgefärbte Wrackteile kommen in den Vorrat zurück: Der nächste normale Abschuss sieht wieder normal aus
	Lei.stufe = 3
	taeter:SetAttribute("KaufEffekt", 1001)
	local f = opfer(V3(0, 2.3, 0))
	lauf(0.4)
	A.abschuss(kill(V3(0, 2.3, 0)))
	lauf(0.5)
	local glueht = 0
	for _, w in Regung.vorrat do if not w.frei and w.teil.Material == M.Enum.Material.Neon then glueht += 1 end end
	f:Destroy()
	lauf(3.5)
	taeter:SetAttribute("KaufEffekt", nil)
	f = opfer(V3(0, 2.3, 0))
	local neon = 0
	for _, p in f:GetDescendants() do if p:IsA("BasePart") and p.Material == M.Enum.Material.Neon then neon += 1 end end
	lauf(0.4)
	A.abschuss(kill(V3(0, 2.3, 0)))
	lauf(0.7)
	local nach, blau = 0, 0
	for _, w in Regung.vorrat do
		if not w.frei then
			if w.teil.Material == M.Enum.Material.Neon then nach += 1 end
			if w.teil.Color.B > w.teil.Color.R then blau += 1 end
		end
	end
	pruefe("„Licht aus“ färbt die Teile um; der nächste normale Abschuss sieht wieder aus wie immer", glueht >= 8 and nach <= math.min(neon, 3) and blau >= 6, glueht .. " glühen, danach " .. nach .. " Neon, " .. blau .. " blau")
	f:Destroy()
	lauf(3.5)
end

-- 6) Night-Shift-Teile
do
	local p = HB.plan(1002)
	local kopf = Bau.roboter({ name = "Kopf", farbe = M.Color3.new(1, 0, 0), akzent = M.Color3.new(0, 1, 0), arm = M.Color3.new(0, 0, 1), waffe = 1, skin = 1, hut = 1002 })
	local licht, hutTeile = 0, 0
	for _, o in kopf:GetDescendants() do
		if o:IsA("Light") or o.ClassName == "PointLight" or o.ClassName == "SpotLight" or o.ClassName == "SurfaceLight" then licht += 1 end
		if o:IsA("BasePart") and o.Parent and string.find(o.Parent.Name, "Hut", 1, true) then hutTeile += 1 end
	end
	local ohne = Bau.roboter({ name = "Ohne", farbe = M.Color3.new(1, 0, 0), akzent = M.Color3.new(0, 1, 0), arm = M.Color3.new(0, 0, 1), waffe = 1, skin = 1 })
	for _, o in ohne:GetDescendants() do if o.ClassName == "PointLight" or o.ClassName == "SpotLight" or o.ClassName == "SurfaceLight" then licht -= 1 end end
	pruefe("Grubenlampe: höchstens 14 Teile, sitzt am Kopf, ihre Lampe beleuchtet nichts", p ~= nil and #p.formen <= HB.HOECHSTENS and hutTeile == #p.formen and licht == 0, if p then #p.formen .. " Teile, " .. hutTeile .. " am Kopf, Lichter " .. licht else "fehlt")
	-- Warnlichter: Bauplan, Zeichen am Boden, auf jeder Stufe sparsam, zwei Leuchten gegenüber
	local zahl = {}
	local gebaut = AB.kennt("Warnlichter") and AuraBau.kreis("Warnlichter")
	local function zaehlen(nr: number): number
		local vor = #workspace:GetDescendants()
		local f = Bau.roboter({ name = "Aura", farbe = M.Color3.new(1, 0, 0), akzent = M.Color3.new(0, 1, 0), arm = M.Color3.new(0, 0, 1), waffe = 1, skin = 1, aura = nr })
		f.PrimaryPart.CFrame = CFr.new(0, 2.3, 0)
		f.Parent = workspace
		lauf(1.5)
		local n = #workspace:GetDescendants() - vor
		f:Destroy()
		lauf(0.5)
		return n
	end
	holen("client/AuraLeben").start()
	local teuer = false
	for s = 1, 3 do
		Lei.stufe = s
		local neu, alt = zaehlen(1002), 0
		for _, nr in { 16, 22, 30 } do alt = math.max(alt, zaehlen(nr)) end
		zahl[s] = neu .. " statt " .. alt
		if neu > alt or neu < 20 then teuer = true end
	end
	pruefe("Aura „Warnlichter“: Bauanleitung, Zeichen am Boden, auf jeder Stufe nicht teurer als die üblichen Auren", gebaut and not teuer, table.concat(zahl, ", "))
end
do
	-- Signalbernstein: nie dünner oder blasser als ein Schuss mit weichem Schein, und kein schnelles Blinken
	local kleiner, wechsel, letzte, richtung = 0, 0, Ef.warnlicht(0), 1
	for k = 1, 600 do
		local w = Ef.warnlicht(k / 60)
		if w < 0 or w > 1 then kleiner += 1 end
		if (w - letzte) * richtung < -1e-9 then
			wechsel += 1
			richtung = -richtung
		end
		letzte = w
	end
	pruefe("Signalbernstein schwillt höchstens einmal je Sekunde an und wird nie schwächer als normal", kleiner == 0 and wechsel <= 20 and wechsel >= 16, wechsel .. " Wechsel in 10 s")
	local function staerke(nr: number): (number, number)
		local dick, stark = 1e9, 1e9
		for i = 1, 12 do
			Ef.leeren()
			for _ = 1, 60 do Ef.bild(0.05) end -- frühere Schüsse ausfliegen lassen: gemessen wird genau einer
			Ef.spur(V3(0, 5, 0), V3(60, 5, 0), nil, nr)
			local breit, deckt = 0, 0
			for _, p in workspace:GetDescendants() do
				if p:IsA("BasePart") and (p.Name == "Spur" or p.Name == "SpurZusatz") and p.Transparency < 1 and math.abs(p.Position.Y - 5) < 1 and math.abs(p.Position.Z) < 1 then
					breit = math.max(breit, math.min(p.Size.X, p.Size.Y))
					deckt += 1 - p.Transparency
				end
			end
			dick, stark = math.min(dick, breit), math.min(stark, deckt)
			lauf(0.11)
		end
		return dick, stark
	end
	Lei.stufe = 3
	cam.CFrame = CFr.lookAt(V3(20, 5, 24), V3(20, 5, 0))
	local schein = 0
	for nr, x in Zi.SCHUESSE do if x.art == "schein" and schein == 0 then schein = nr end end
	local d1, s1 = staerke(schein)
	local d2, s2 = staerke(1003)
	pruefe("Signalbernstein in der Welt: mindestens so breit und so deckend wie ein Schuss mit Schein", d1 > 0 and d1 < 1e9 and d2 >= d1 - 1e-6 and s2 >= s1 - 1e-6, rund(d2) .. " ≥ " .. rund(d1) .. ", " .. rund(s2) .. " ≥ " .. rund(s1))
	Ef.leeren()
end

-- 7) Feuerwerk
do
	local ich = Sp.LocalPlayer
	local lobby = workspace:FindFirstChild("Lobby")
	if not lobby then
		lobby = M.Instance.new("Model")
		lobby.Name = "Lobby"
		local b = M.Instance.new("Part")
		b.Name = "Boden"
		b.Position = V3(4000, 0, 0)
		b.Parent = lobby
		lobby.Parent = workspace
	end
	local figur = ich.Character
	if not figur or not figur.PrimaryPart then
		figur = Bau.roboter({ name = "Ich", farbe = M.Color3.new(1, 0, 0), akzent = M.Color3.new(0, 1, 0), arm = M.Color3.new(0, 0, 1), waffe = 1, skin = 1 })
		figur.Parent = workspace
		ich.Character = figur
	end
	local gesagt = {}
	FW.start(function(t: string) table.insert(gesagt, t) end)
	local toene: { [string]: number } = {}
	local echt = Ton.ton
	Ton.ton = function(n: string, ...) toene[n] = (toene[n] or 0) + 1 return echt(n, ...) end
	local Effekt = holen("shared/Netz").holen("Effekt")
	figur.PrimaryPart.CFrame = CFr.new(0, 3, 0)
	Effekt.OnClientEvent:Fire("feuerwerk", { u = 501 })
	local imMatch = FW.laeuft()
	cam.CFrame = CFr.lookAt(V3(4000, 12, 40), V3(4000, 30, -100))
	for stufe = 1, 3 do
		Lei.stufe = stufe
		table.clear(toene)
		figur.PrimaryPart.CFrame = CFr.new(4000, 3, 0)
		local vor = FW.gezeigt
		-- lebende Funken mitzählen: jede Abgabe lebt so lange wie ihre längste Lebensdauer
		local abgaben, scheine = {}, {}
		local emit = M.meta.METH.Emit
		M.meta.METH.Emit = function(s: any, n: any)
			table.insert(abgaben, { t = M.os.clock(), n = n or 16, bis = M.os.clock() + (s.Lifetime.Max or s.Lifetime.b or 2.3) })
			if s.Name == "Schein" then table.insert(scheine, M.os.clock()) end
			return emit(s, n)
		end
		local ab = M.os.clock()
		Effekt.OnClientEvent:Fire("feuerwerk", { u = 501 })
		lauf(2)
		Effekt.OnClientEvent:Fire("feuerwerk", { u = 502 }) -- ein zweites kommt nicht dazu
		local meist = 0
		while FW.laeuft() and M.os.clock() - ab < 20 do
			lauf(0.05)
			local n, t = 0, M.os.clock()
			for _, x in abgaben do if t < x.bis then n += x.n end end
			for _, p in workspace:GetDescendants() do if p.Name == "Schweif" and p.Enabled then n += p.Rate * 0.7 end end
			meist = math.max(meist, n)
		end
		local dauer = M.os.clock() - ab
		M.meta.METH.Emit = emit
		local eng = 1e9
		for i = 2, #scheine do eng = math.min(eng, scheine[i] - scheine[i - 1]) end
		local grenze = ({ 240, 480, 900 })[stufe]
		local rest = 0
		for _, p in workspace:GetDescendants() do
			if p.Name == "FwRakete" and p.Transparency < 1 then rest += 1 end
			if p.Name == "Schweif" and p.Enabled then rest += 1 end
			if string.sub(p.Name, 1, 2) == "Fw" and (p:FindFirstChildOfClass("PointLight") or p.CanCollide) then rest += 1 end
		end
		pruefe(STUFE[stufe] .. ": Feuerwerk rund zehn Sekunden, nur eines zugleich, höchstens " .. grenze .. " Funken auf einmal, kein Dauerblitzen", FW.gezeigt == vor + 1 and dauer > 9 and dauer < 11.5 and meist > 30 and meist <= grenze and eng >= 0.44 and #scheine >= 6 and rest == 0,
			rund(dauer) .. " s, " .. math.floor(meist) .. " Funken, Scheine " .. #scheine .. " mit mindestens " .. rund(eng) .. " s Abstand, Rest " .. rest)
	end
	-- Wo platzt es? Seit der großen Halle (25.12.) sucht jede Rakete beim Aufsteigen einen Platz, den ihr Zuschauer sieht. Ob dort wirklich nichts davorsteht und nichts in
	-- Dach, Koloss oder Portalen platzt, misst tests/feuerwerk.sh an der echten Halle. Hier: Der Ablauf ist bei allen gleich, jeder Platz liegt in den Maßen der Halle.
	-- (Früher stand hier auch das Ausblenden der acht Dachträger: Die neue Halle hat keine, platzt es, dann unter dem offenen Auge.)
	do
		local HM = holen("shared/Hallenmass")
		local a, b, gleich = FW.plan(501), FW.plan(501), true
		for i, s in a do if s.t ~= b[i].t or s.form ~= b[i].form or s.los ~= b[i].los then gleich = false end end
		local fest, tiefste = true, 1e9
		for _, p in FW.PLAETZE do
			local r = math.sqrt(p.ort.X ^ 2 + p.ort.Z ^ 2)
			tiefste = math.min(tiefste, p.ort.Y - p.weit)
			if p.zone == "fenster" then
				if r - p.weit < HM.RADIUS then fest = false end
			elseif p.zone == "oben" then
				if r + p.weit * 0.9 > HM.AUGE or p.ort.Y < HM.AUGE_HOCH + 10 then fest = false end
			elseif r + p.weit > HM.RADIUS or p.ort.Y + p.weit > HM.AUGE_HOCH then fest = false end
		end
		pruefe("Feuerwerk: bei allen derselbe Ablauf mit 18 Sternen, jeder Platz in den Maßen der Halle, alle Funken über den Köpfen", gleich and #a == 18 and fest and tiefste >= 10, #a .. " Sterne, " .. #FW.PLAETZE .. " Plätze, tiefster Funke " .. rund(tiefste))
		-- Wer es zündet, tut das im Menü: Es geht zu, sobald sein Feuerwerk wirklich beginnt; bei fremden bleibt es offen
		local zu = 0
		FW.eigenes = function() zu += 1 end
		figur.PrimaryPart.CFrame = CFr.new(4000, 3, 0)
		FW.los(501)
		local fremd = zu
		FW.aus()
		FW.los(ich.UserId)
		FW.eigenes = nil
		FW.aus()
		pruefe("Feuerwerk: Dem, der es zündet, macht das Menü Platz, allen anderen nicht", fremd == 0 and zu == 1, fremd .. " / " .. zu)
		table.clear(gesagt)
		for _ = 1, 3 do table.insert(gesagt, taeter.DisplayName .. " zündet ein Feuerwerk!") end
	end
	-- Im Finale prasselt es noch: Knall und Bass zählen im Tonzähler nur kurz (sonst fielen ab 16 Tönen alle Nebentöne weg, auch die der Halle)
	do
		lauf(5)
		local fiel, kam, vorher = 0, 0, Ton.ton
		Ton.ton = function(n: string, ...)
			local k = vorher(n, ...)
			if n == "fw_prasseln" or n == "fw_fern" or n == "fw_steigen" then
				if k then kam += 1 else fiel += 1 end
			end
			return k
		end
		local hoch = 0
		FW.los(501)
		while FW.laeuft() do
			lauf(0.1)
			hoch = math.max(hoch, Ton.zahl())
		end
		Ton.ton = vorher
		pruefe("Feuerwerk: Aufstieg, Ferne und Prasseln sind bis zum Schluss zu hören, der Tonzähler bleibt unter seiner Grenze von 16", fiel == 0 and kam > 20 and hoch < 16, kam .. " gespielt, " .. fiel .. " weggefallen, höchstens " .. hoch .. " gezählt")
		table.clear(gesagt)
		for _ = 1, 3 do table.insert(gesagt, taeter.DisplayName .. " zündet ein Feuerwerk!") end
	end
	local lagen = 0
	for _, n in FW.TOENE do if (toene[n] or 0) > 0 then lagen += 1 end end
	pruefe("Feuerwerk: fünf Tonschichten (Aufstieg, Knall, Bass, Ferne, Prasseln), jede mit Ersatzton", lagen == 5 and Ton.NEU.fw_knall ~= nil and #Ton.NEU.fw_knall.ersatz == 3, lagen .. " Schichten")
	pruefe("Feuerwerk: Die anderen erfahren, von wem es kommt", #gesagt == 3 and string.find(gesagt[1], "zündet ein Feuerwerk", 1, true) ~= nil and string.find(gesagt[1], taeter.DisplayName, 1, true) ~= nil, gesagt[1])
	-- Beginnt das Match, ist sofort Schluss
	FW.los(501)
	lauf(3)
	local lief = FW.laeuft()
	figur.PrimaryPart.CFrame = CFr.new(0, 3, 0)
	lauf(0.5)
	pruefe("Feuerwerk nur in der Lobby: im Match kommt keines, und mit dem Matchbeginn ist sofort Schluss", not imMatch and lief and not FW.laeuft())
	Ton.ton = echt
end

pruefe("Kein Laufzeitfehler", #M.fehler == 0, if #M.fehler > 0 then string.sub(M.fehler[1], 1, 300) else "")
pruefe("Nichts benutzt, was echtes Roblox ablehnt (Eigenschaft, Wert, Klasse, Enum)", #M.verboten == 0, if #M.verboten > 0 then #M.verboten .. "x, z. B. " .. table.concat(M.verboten, " | ", 1, math.min(3, #M.verboten)) else "")
print(gut .. " Abgang-Prüfungen bestanden, " .. schlecht .. " rot")
if schlecht > 0 then error("rot") end
