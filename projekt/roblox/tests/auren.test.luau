-- ===== Auren-Prüfungen =====
-- Die Uhr des Spiels läuft hier nur von Bild zu Bild. Damit das Malen einer Zeichnung „Zeit kostet“, rückt sie auf Wunsch bei jedem Nachsehen ein Stück vor.
local uhr, teuer, extra = M.os.clock, 0, 0
M.os.clock = function(): number
	extra += teuer
	return uhr() + extra
end
local Bau, AB, AuraBau, Zi = holen("shared/Bau"), holen("shared/AuraBild"), holen("shared/AuraBau"), holen("shared/Zier")
local AL, Lei, Regung = holen("client/AuraLeben"), holen("client/Leistung"), holen("client/Regung")
local V3, CFr = M.Vector3.new, M.CFrame
local gut, schlecht = 0, 0
local function pruefe(was: string, ok: boolean, mehr: any?)
	if ok then gut += 1 else schlecht += 1 end
	print((if ok then "  ✓ " else "  ✗ ") .. was .. (if mehr ~= nil and mehr ~= "" then "  (" .. tostring(mehr) .. ")" else ""))
end
local function liste(l: { string }): string
	return if #l == 0 then "" else #l .. "-mal: " .. table.concat(l, "; ", 1, math.min(5, #l))
end
local STUFE = { "Niedrig", "Mittel", "Hoch" }
local cam = workspace.CurrentCamera
local function kamera(weit: number, hoch: number?)
	cam.CFrame = CFr.lookAt(V3(0, hoch or 5, weit), V3(0, 2, 0))
end
kamera(20)
local function roboter(nr: number, ort: any?, mass: number?): any
	local f = Bau.roboter({ name = "T", farbe = M.Color3.new(1, 0, 0), akzent = M.Color3.new(0, 1, 0), arm = M.Color3.new(0, 0, 1), waffe = 1, skin = 1, aura = nr })
	f:SetAttribute("Skin", 1)
	if mass then f:SetAttribute("Mass", mass) end
	f.PrimaryPart.CFrame = CFr.new(ort or V3(0, 2.3, 0))
	return f
end

-- 1) Liste: Zu jeder Aura gehört eine Bauanleitung und ein eigenes Zeichen am Boden; die Mythischen sind rot und die teuersten
do
	local fehlt, namen = {}, {}
	for _, x in Zi.AUREN do
		if not AB.kennt(x.n) then table.insert(fehlt, x.n .. " ohne Bauanleitung") end
		if not AuraBau.kreis(x.n) then table.insert(fehlt, x.n .. " ohne Zeichen am Boden") end
		if namen[x.n] then table.insert(fehlt, x.n .. " doppelt") end
		namen[x.n] = true
	end
	pruefe("Jede Aura hat eine Bauanleitung und ein eigenes Zeichen am Boden", #fehlt == 0 and #Zi.AUREN >= 36, if #fehlt > 0 then liste(fehlt) else #Zi.AUREN .. " Auren")
	local RANG = { c = 1, u = 2, r = 3, e = 4, l = 5, m = 6 }
	local tief, hoch, rote, falsch = {}, {}, 0, {}
	for _, x in Zi.AUREN do
		local r = RANG[x.r]
		if not r then table.insert(falsch, x.n .. ": Seltenheit " .. tostring(x.r)) continue end
		tief[r], hoch[r] = math.min(tief[r] or 1e9, x.p), math.max(hoch[r] or 0, x.p)
		if x.r == "m" then
			rote += 1
			local c = x.f[1]
			if c.R < 0.9 or c.G > 0.35 or c.B > 0.35 then table.insert(falsch, x.n .. " ist nicht rot") end
		end
	end
	for r = 2, 6 do
		if not tief[r] or tief[r] <= hoch[r - 1] then table.insert(falsch, "Stufe " .. r .. " kostet nicht mehr als Stufe " .. (r - 1)) end
	end
	pruefe("Seltenheit: Jede Stufe kostet mehr als die vorige; ganz oben stehen die roten „mythischen“", #falsch == 0 and rote == 6, if #falsch > 0 then liste(falsch) else rote .. " mythische ab " .. tief[6] .. " Coins")
end

local EFFEKT = { ParticleEmitter = true, Trail = true, Beam = true, BillboardGui = true, SurfaceGui = true, Highlight = true }

-- 2) In der Spielwelt: alle Auren auf allen drei Grafikstufen, je sechs Sekunden
do
	local falsch, offen, grenze, stoert, licht, schalter = {}, {}, {}, {}, {}, {}
	-- Schriftzeichen gibt es nur, wo sie das Thema sind: Ziffern und Silben im Matrixregen, drei große Schriftzeichen bei Drache und Donner. Alles andere ist gezeichnet
	local SCHRIFT = { ["龍"] = true, ["炎"] = true, ["雷"] = true }
	local bildzeichen, gemeldet = {}, {}
	local meist, weit, weitName = { 0, 0, 0 }, 0, ""
	for stufe = 1, 3 do
		for nr, x in Zi.AUREN do
			local wo = x.n .. " (" .. STUFE[stufe] .. ")"
			local f = roboter(nr)
			f.Parent = workspace
			local ok, a = pcall(AB.anziehen, f, nr, stufe)
			if not ok or not a then
				table.insert(falsch, wo .. ": " .. string.sub(tostring(a), 1, 160))
				f:Destroy()
				continue
			end
			local schichten = {}
			for _, k in a.ordner:GetDescendants() do if EFFEKT[k.ClassName] then table.insert(schichten, k) end end
			local gut2, warum = pcall(function()
				for i = 0, 120 do
					a.bild(100 + i * 0.05, 0.05, 0)
					if i % 8 ~= 3 then continue end
					-- aus und wieder an, wie beim Weggehen und Zurückkommen: Danach muss genau dasselbe leuchten wie vorher
					local vorher, noch, anders = {}, 0, 0
					for j, k in schichten do vorher[j] = k.Enabled ~= false end
					a.sichtbar(false)
					for _, k in schichten do if k.Enabled ~= false then noch += 1 end end
					a.sichtbar(true)
					for j, k in schichten do if (k.Enabled ~= false) ~= vorher[j] then anders += 1 end end
					if noch > 0 or anders > 0 then
						table.insert(schalter, string.format("%s: %d bleiben an, %d sind danach anders", wo, noch, anders))
						break
					end
				end
			end)
			if not gut2 then table.insert(falsch, wo .. ": " .. string.sub(tostring(warum), 1, 160)) end
			if a.offen() ~= 0 then table.insert(offen, wo .. ": " .. a.offen() .. " Zeichnungen fehlen") end
			if a.schichten > AB.SCHICHTEN[stufe] or a.teilchen > AB.TEILCHEN[stufe] + 1 then table.insert(grenze, string.format("%s: %d Schichten, %d Teilchen", wo, a.schichten, a.teilchen)) end
			local n = 0
			for _, k in a.ordner:GetDescendants() do
				n += 1
				if k:IsA("BasePart") then
					if k.CanCollide or k.CanQuery or k.CanTouch or k.CastShadow or not k.Massless or k.Anchored then table.insert(stoert, wo .. ": " .. k.Name) end
				elseif k:IsA("PointLight") then
					if stufe < 3 or k.Shadows then table.insert(licht, wo) end
				elseif k:IsA("BillboardGui") or k:IsA("SurfaceGui") then
					if k.AlwaysOnTop then table.insert(stoert, wo .. ": " .. k.Name .. " scheint durch Wände") end
				elseif k:IsA("TextLabel") then
					local rein = string.gsub(string.gsub(k.Text, "<[^>]*>", ""), "[%w%s%p]", "")
					for _, c in utf8.codes(rein) do
						local z = utf8.char(c)
						if (c >= 0x30A0 and c <= 0x30FF) or SCHRIFT[z] or gemeldet[x.n .. z] then continue end
						gemeldet[x.n .. z] = true
						table.insert(bildzeichen, x.n .. ": " .. z)
					end
				elseif k:IsA("Attachment") then
					local p = k.Position
					local d = math.sqrt(p.X * p.X + p.Z * p.Z)
					if not (d < 1e6 and math.abs(p.Y) < 1e6) then table.insert(falsch, wo .. ": Punkt im Nichts") elseif d > weit then weit, weitName = d, x.n end
				end
			end
			meist[stufe] = math.max(meist[stufe], n)
			f:Destroy()
		end
	end
	pruefe("Welt: Jede Aura baut sich auf allen drei Grafikstufen auf und bewegt sich ohne Fehler", #falsch == 0, if #falsch > 0 then liste(falsch) else #Zi.AUREN * 3 .. " Auren, je 6 s; am weitesten reicht " .. weitName .. ": " .. string.format("%.1f Studs", weit))
	pruefe("Welt: Ausgeschaltet ist ganz aus; wieder eingeschaltet leuchtet genau dasselbe wie vorher (kein dunkler Blitz geht an)", #schalter == 0, liste(schalter))
	pruefe("Welt: Keine Emojis und Bildzeichen aus Schriften – Blätter, Herzen, Schnee, Noten, Sterne und Runen sind gezeichnet", #bildzeichen == 0, liste(bildzeichen))
	pruefe("Welt: Alle Zeichnungen werden fertig gemalt", #offen == 0, liste(offen))
	pruefe("Welt: Höchstzahl an Schichten und Teilchen je Grafikstufe ist eingehalten", #grenze == 0 and meist[1] <= 640 and meist[2] <= 1420 and meist[3] <= 1700, if #grenze > 0 then liste(grenze) else string.format("höchstens %d / %d / %d Bauteile", meist[1], meist[2], meist[3]))
	pruefe("Welt: Nichts an einer Aura stößt an, hält Kugeln auf, wirft Schatten oder scheint durch Wände", #stoert == 0, liste(stoert))
	pruefe("Welt: Lichter gibt es nur auf „Hoch“ und ohne Schatten", #licht == 0, liste(licht))
end

do -- Deckel: Auch eine maßlose Aura bekommt nur so viele Teilchen, wie die Grafikstufe erlaubt
	table.insert(Zi.AUREN, { n = "Probe", r = "c", p = 1, f = { M.Color3.new(1, 1, 1) }, d = "" })
	AuraBau.BAU["Probe"] = function(w: any)
		for _ = 1, 200 do w.quelle({ b = "schein", f = w.f, r = 90, l = { 1, 1 }, g = { 1 }, rang = 1 }) end
	end
	local zahlen, ok = {}, true
	for stufe = 1, 3 do
		local f = roboter(0)
		local a = AB.anziehen(f, #Zi.AUREN, stufe)
		local in_der_luft = 0
		for _, k in a.ordner:GetDescendants() do if k:IsA("ParticleEmitter") then in_der_luft += k.Rate * k.Lifetime.a[1] end end
		if in_der_luft > AB.TEILCHEN[stufe] + 1 or in_der_luft < AB.TEILCHEN[stufe] * 0.5 or a.schichten > AB.SCHICHTEN[stufe] then ok = false end
		table.insert(zahlen, string.format("%.0f", in_der_luft))
		f:Destroy()
	end
	table.remove(Zi.AUREN)
	AuraBau.BAU["Probe"] = nil
	pruefe("Deckel: Eine maßlose Aura bekommt nur so viele Teilchen, wie die Grafikstufe erlaubt", ok, table.concat(zahlen, " / ") .. " von " .. table.concat(AB.TEILCHEN, " / "))
end

-- 3) Malen kostet Zeit: Es verteilt sich auf mehrere Bilder, und halb fertige Zeichnungen sind nie zu sehen
do
	local zuLang, halb, nieFertig, bilderMeist = {}, {}, {}, 0
	for nr, x in Zi.AUREN do
		local f = roboter(nr)
		f.Parent = workspace
		local a = AB.anziehen(f, nr, 3)
		local kreise = {}
		for _, k in a.ordner:GetDescendants() do
			if k.Name == "AuraKreis" then table.insert(kreise, k) end
		end
		local voll: { [any]: number } = {}
		teuer = 0.0002
		local n = 0
		while a.offen() > 0 and n < 900 do
			n += 1
			local vorher = extra
			AB.malzeit(0.002)
			a.bild(100 + n * 0.03, 0.03, 0)
			if extra - vorher > 0.006 then table.insert(zuLang, string.format("%s Bild %d: %.1f ms", x.n, n, (extra - vorher) * 1000)) end
			for _, k in kreise do
				local z = #k:GetDescendants()
				if z > 2 then -- zwei leere Blätter haben Zeichnungen mit Blickrichtung von Anfang an
					if voll[k] and z ~= voll[k] and not (z > voll[k] and #k:GetChildren() == 2) then table.insert(halb, x.n .. ": wächst noch, obwohl sie schon zu sehen ist") end
					voll[k] = z
				end
			end
		end
		teuer = 0
		if a.offen() > 0 then table.insert(nieFertig, x.n) end
		bilderMeist = math.max(bilderMeist, n)
		f:Destroy()
	end
	AB.malzeit(nil)
	pruefe("Malen: höchstens rund 2 ms je Bild, auch bei der aufwendigsten Aura", #zuLang == 0 and bilderMeist >= 5, if #zuLang > 0 then liste(zuLang) else "längste Zeichnung über " .. bilderMeist .. " Bilder verteilt")
	pruefe("Malen: Eine Zeichnung erscheint erst, wenn sie fertig ist", #halb == 0 and #nieFertig == 0, liste(#halb > 0 and halb or nieFertig))
end

-- 4) Im Menü: dieselben Auren als Bilder vor und hinter dem Roboter, groß (Vorschau) und klein (Kachel)
do
	local gui = M.inst("ScreenGui", "Probe")
	local falsch, zuViel, leer, rest = {}, {}, {}, {}
	local meist = { 0, 0 }
	for i, menge in { 1, 0.5 } do
		for nr, x in Zi.AUREN do
			local wo = x.n .. (if i == 1 then " (groß)" else " (klein)")
			local hinten, vorn, f = M.inst("Frame", "Hinten"), M.inst("Frame", "Vorn"), roboter(nr)
			hinten.Parent, vorn.Parent, f.Parent = gui, gui, gui
			local ok, warum = pcall(function()
				local g = AB.malen(f, hinten, vorn, nr, menge)
				local gr = if i == 1 then M.Vector2.new(420, 520) else M.Vector2.new(120, 150)
				local blick = CFr.lookAt(V3(3, 4.4, -13), V3(0, 2.8, 0))
				for b = 0, 40 do g.bild(50 + b * 0.05, 0.05, blick, gr) end
				local grenze = if i == 1 then AB.BILDER.gross else AB.BILDER.klein
				meist[i] = math.max(meist[i], g.bilder)
				if g.bilder > grenze then table.insert(zuViel, wo .. ": " .. g.bilder) end
				local da = 0
				for _, fl in { hinten, vorn } do
					for _, k in fl:GetChildren() do if k.Visible then da += 1 end end
				end
				if da < 5 then table.insert(leer, wo .. ": " .. da .. " Bilder") end
				g.weg()
				if #hinten:GetChildren() + #vorn:GetChildren() > 0 or f:FindFirstChild("AuraBild") then table.insert(rest, wo) end
			end)
			if not ok then table.insert(falsch, wo .. ": " .. string.sub(tostring(warum), 1, 160)) end
			hinten:Destroy()
			vorn:Destroy()
			f:Destroy()
		end
	end
	pruefe("Menü: Jede Aura lässt sich groß und klein malen, ohne Fehler, und es ist etwas zu sehen", #falsch == 0 and #leer == 0, liste(#falsch > 0 and falsch or leer))
	pruefe("Menü: Höchstzahl an Bildern je Aura ist eingehalten", #zuViel == 0, if #zuViel > 0 then liste(zuViel) else "höchstens " .. meist[1] .. " groß, " .. meist[2] .. " klein")
	pruefe("Menü: Nach dem Schließen bleibt nichts übrig", #rest == 0, liste(rest))
end

-- 5) Im Spiel (AuraLeben): wer wann eine Aura zeigt
local ich = M.spieler("Ich", 1, true)
AL.start()
local function hat(f: any): any return f:FindFirstChild("AuraBild") end
local function an(f: any): number -- so viele Schichten sind eingeschaltet
	local n, o = 0, hat(f)
	for _, x in (if o then o:GetDescendants() else {}) do
		if EFFEKT[x.ClassName] and x.Enabled ~= false then n += 1 end
	end
	return n
end
local gebaut: { number } = {}
local anziehen = AB.anziehen
AB.anziehen = function(f: any, nr: number, stufe: number): any
	table.insert(gebaut, nr)
	return anziehen(f, nr, stufe)
end
do
	Lei.stufe = 3
	kamera(20)
	local f = roboter(13)
	f.Parent = workspace
	local ab, da = M.jetzt(), nil
	M.lauf(1.2, function() if not da and hat(f) then da = M.jetzt() - ab end end)
	pruefe("Eine Aura erscheint 0,35 s nach ihrem Roboter (nicht mitten im Aufbau der Figur)", da ~= nil and da >= 0.3 and da <= 0.65, da and string.format("%.2f s", da) or "gar nicht")
	-- Wechsel in der Lobby: wildes Hin- und Herschalten baut nur einmal neu, und zwar die letzte
	table.clear(gebaut)
	for i = 1, 10 do
		f:SetAttribute("Aura", 14 + i)
		M.lauf(0.06)
	end
	M.lauf(0.8)
	pruefe("Schnelles Umschalten: Nur die zuletzt gewählte Aura wird gebaut", #gebaut == 1 and gebaut[1] == 24 and hat(f) ~= nil, table.concat(gebaut, ", "))
	-- Ducken: Die Mitte sinkt, die Kreise bleiben trotzdem auf dem Boden
	local von = Regung.von
	Regung.von = function() return { tief = 0.8 } end
	M.lauf(0.4)
	local w = nil
	for _, k in hat(f):GetDescendants() do
		if k:IsA("Weld") and k.Part1 and k.Part1.Name == "AuraTraeger" and k.Part1.Size.X < 0.3 then w = k end
	end
	local y = w and w.C0.Position.Y
	Regung.von = von
	M.lauf(0.4)
	pruefe("Ducken: Die Aura steigt am Körper mit, ihre Kreise bleiben auf dem Boden", y ~= nil and math.abs(y - (0.8 - AB.FUSS)) < 0.02 and math.abs(w.C0.Position.Y + AB.FUSS) < 0.1, y and string.format("%.2f statt %.2f", y, 0.8 - AB.FUSS))
	-- Tod: sofort weg
	f:FindFirstChildOfClass("Humanoid").Health = 0
	M.lauf(0.2)
	local weg1 = not hat(f)
	f:Destroy()
	f = roboter(13)
	f.Parent = workspace
	M.lauf(1)
	local da2 = hat(f) ~= nil
	f:SetAttribute("Tot", true)
	M.lauf(0.2)
	pruefe("Wer umfällt, verliert seine Aura sofort", weg1 and da2 and not hat(f), tostring(weg1) .. ", " .. tostring(da2))
	f:Destroy()
	M.lauf(0.3)
end

do -- Grenzen je Grafikstufe: Nur die nächsten Roboter tragen eine sichtbare Aura
	local alle, falsch = {}, {}
	for i = 1, 13 do
		alle[i] = roboter(i + 6, V3(0, 2.3, 20 - 6 - i * 2)) -- 6 + 2, 6 + 4 … 32 Studs vor der Kamera
		alle[i].Parent = workspace
	end
	for stufe = 3, 1, -1 do
		Lei.stufe = stufe
		M.lauf(4)
		local n, weitester, naechster = 0, 0, 99
		for i, f in alle do
			if hat(f) then
				n += 1
				weitester = math.max(weitester, i)
			else
				naechster = math.min(naechster, i)
			end
		end
		if n ~= AL.HOECHSTENS[stufe] or weitester > naechster then table.insert(falsch, STUFE[stufe] .. ": " .. n .. " Auren, weiteste an Platz " .. weitester) end
		for _, r in AL.liste do if r.aura and r.stufe ~= stufe then table.insert(falsch, STUFE[stufe] .. ": noch nach Stufe " .. r.stufe .. " gebaut") end end
	end
	pruefe("Bei 13 Robotern leuchten nur die nächsten 9 / 5 / 2 (Hoch, Mittel, Niedrig); nach dem Umstellen der Grafik wird neu gebaut", #falsch == 0, liste(falsch))
	for _, f in alle do f:Destroy() end
	M.lauf(0.3)
end

do -- Entfernung: Weit weg ist die Aura ganz aus, nicht nur halb; beim Näherkommen geht nichts an, was gerade dunkel sein soll
	local falsch, geprueft = {}, 0
	for _, fall in { { stufe = 2, fern = 50 }, { stufe = 3, fern = 85 } } do
		Lei.stufe = fall.stufe
		for _, nr in { 8, 15, 23, 24, 25, 29, 33, 35 } do
			kamera(28)
			local f = roboter(nr)
			f.Parent = workspace
			M.lauf(1.6)
			local nah = an(f)
			kamera(fall.fern)
			M.lauf(0.21)
			table.clear(M.teilchen)
			local meist, rechnet = 0, 0
			M.lauf(3, function()
				meist = math.max(meist, an(f))
				rechnet += AL.bewegt
			end)
			local stoss = 0
			for _, z in M.teilchen do stoss += z end
			kamera(28)
			M.lauf(0.3)
			local wieder = an(f)
			geprueft += 1
			if nah < 5 or not hat(f) or meist > 0 or stoss > 0 or rechnet > 0 or wieder < 5 then
				table.insert(falsch, string.format("%s (%s): nah %d an, fern %d an, %d Teilchen und %d-mal bewegt, zurück %d an", Zi.AUREN[nr].n, STUFE[fall.stufe], nah, meist, stoss, rechnet, wieder))
			end
			f:Destroy()
			M.lauf(0.2)
		end
	end
	pruefe("Entfernung: Weit weg ist eine Aura ganz aus und kostet keine Rechenzeit; kommt der Roboter näher, ist sie wieder da", #falsch == 0, if #falsch > 0 then liste(falsch) else geprueft .. " Fälle")
	kamera(20)
	Lei.stufe = 3
	local f = roboter(13)
	f.Parent = workspace
	M.lauf(1)
	local vor = hat(f) ~= nil
	kamera(200)
	M.lauf(0.4)
	pruefe("Entfernung: Noch weiter weg wird sie ganz abgebaut", vor and not hat(f))
	f:Destroy()
	kamera(20)
	M.lauf(0.3)
end

do -- eigene Figur: in der Ich-Sicht unsichtbar, von außen zu sehen; auch gleich nach dem Kauf
	local f = roboter(0)
	f:SetAttribute("Skin", nil) -- so kommt die eigene Figur an: ohne Skin-Nummer und ohne Aura
	f:SetAttribute("Aura", nil)
	ich.Character = f
	f.Parent = workspace
	M.lauf(1)
	local ohne = not hat(f)
	f:SetAttribute("Aura", 7)
	M.lauf(1)
	local gekauft = hat(f) ~= nil
	cam.CFrame = CFr.new(V3(0, 3.8, 0))
	M.lauf(0.4)
	local innen = not hat(f)
	kamera(12)
	M.lauf(1)
	pruefe("Eigene Figur: Nach dem Kauf ist die Aura da, in der Ich-Sicht unsichtbar, von außen wieder zu sehen", ohne and gekauft and innen and hat(f) ~= nil, string.format("vorher ohne %s, gekauft %s, innen weg %s", tostring(ohne), tostring(gekauft), tostring(innen)))
	ich.Character = nil
	f:Destroy()
	kamera(20)
	M.lauf(0.3)
end

do -- großer Roboter: Die Aura wächst mit
	local breit = {}
	for i, mass in { 1, 1.5 } do
		local f = roboter(23, nil, mass)
		f.Parent = workspace
		M.lauf(1)
		local g = 0
		for _, k in (if hat(f) then hat(f):GetDescendants() else {}) do
			if k:IsA("BasePart") and k.Name == "AuraTraeger" then g = math.max(g, k.Size.X) end
		end
		breit[i] = g
		f:Destroy()
		M.lauf(0.2)
	end
	pruefe("Der große Roboter (Koloss) trägt eine entsprechend größere Aura", breit[1] > 3 and math.abs(breit[2] / breit[1] - 1.5) < 0.01, string.format("%.1f und %.1f Studs", breit[1], breit[2]))
end

do -- Geht eine Aura kaputt, laufen alle anderen weiter
	local echt = AB.anziehen
	AB.anziehen = function(f: any, nr: number, stufe: number): any
		if nr == 3 then error("Probe: kaputt beim Bauen") end
		local a = echt(f, nr, stufe)
		if nr == 5 and a then a.bild = function() error("Probe: kaputt beim Bewegen") end end
		return a
	end
	local l = {}
	for i, nr in { 3, 5, 13, 21 } do
		l[i] = roboter(nr, V3(i * 3 - 7, 2.3, 8 - i))
		l[i].Parent = workspace
	end
	local vorW, vorF = #M.warnungen, #M.fehler
	M.lauf(2.5)
	local warn = #M.warnungen - vorW
	local laeuft = AL.bewegt
	pruefe("Eine kaputte Aura fällt allein weg: Die anderen laufen weiter, gemeldet wird sie einmal", not hat(l[1]) and not hat(l[2]) and hat(l[3]) ~= nil and hat(l[4]) ~= nil and laeuft == 2 and warn == 2 and #M.fehler == vorF, laeuft .. " laufen, " .. warn .. " Meldungen")
	AB.anziehen = echt
	for _, f in l do f:Destroy() end
	M.lauf(0.3)
end

do -- Aufräumen: Roboter kommen und gehen, die Lobby wird auf- und abgebaut – nichts bleibt hängen
	local f = roboter(13)
	f.Parent = workspace
	M.lauf(1)
	local r = AL.liste[1]
	f.Parent = nil -- so nimmt Roblox eine Figur beim Spieler weg
	M.lauf(0.4)
	f:SetAttribute("Aura", 4)
	local getrennt = r ~= nil and r.nr == 13
	-- weg, während noch gemalt wird
	teuer = 0.0002
	for i = 1, 6 do
		local g = roboter(26 + i % 4)
		g.Parent = workspace
		M.lauf(0.3 + i * 0.06)
		g:Destroy()
		M.lauf(0.1)
	end
	teuer = 0
	for _ = 1, 3 do
		local lobby = M.inst("Model", "Lobby")
		for i = 1, 5 do
			local s = M.inst("Model", "Statue")
			if i == 5 then s:SetAttribute("Skin", 3) end
			s.Parent = lobby
		end
		lobby.Parent = workspace
		M.lauf(0.4)
		lobby:Destroy()
		M.lauf(0.4)
	end
	local w = 0
	for _ in AL.wartet do w += 1 end
	pruefe("Aufräumen: Gegangene Roboter und die abgebaute Lobby bleiben nicht im Speicher hängen", #AL.liste == 0 and w == 0 and getrennt, #AL.liste .. " in der Liste, " .. w .. " warten, Verbindung getrennt: " .. tostring(getrennt))
end
do -- Regung zählt die Gelenke des Roboters, bevor sie ihn bewegt: Die Gelenke seiner Aura gehören nicht dazu, sonst finge sie an, bevor alles angekommen ist
	local f, zuege = nil :: any, 0
	for nr in Zi.AUREN do
		f = roboter(nr)
		f.Parent = workspace
		M.lauf(0.6)
		zuege = 0
		for _, t in f:GetDescendants() do if t.Name == "AuraZug" then zuege += 1 end end
		if zuege >= 1 then break end
		f:Destroy()
	end
	local arm: any = nil
	for _, t in f:GetDescendants() do
		if t:IsA("Motor6D") and t.Name ~= "AuraZug" and t.Name ~= "SkinZug" and t.Name ~= "HutZug" then arm = t end
	end
	local an = arm.Parent
	arm.Parent = nil
	local frueh = Regung.puppe(f)
	arm.Parent = an
	local spaet = Regung.puppe(f)
	pruefe("Bewegung: Ein Roboter mit Aura wird erst bewegt, wenn alle seine eigenen Gelenke da sind", zuege >= 1 and frueh == nil and spaet ~= nil, zuege .. " Gelenke in der Aura")
	f:Destroy()
	M.lauf(0.3)
end

do -- „Niedrig“ blendet winzige Zierteile an Robotern aus. Aura-Teile bleiben: Seifenblasen fangen winzig an und wachsen
	local vor = Lei.stufe
	Lei.start()
	Lei.stufe = 1
	kamera(20)
	local weg, teile, mit = {}, 0, 0
	for nr, x in Zi.AUREN do
		local f = roboter(nr)
		f.Parent = workspace
		M.lauf(0.7)
		local n, zu = 0, 0
		for _, t in f:GetDescendants() do
			if t.Name == "AuraTeil" then
				n += 1
				if t.LocalTransparencyModifier >= 1 then zu += 1 end
			end
		end
		teile += n
		if n > 0 then mit += 1 end
		if zu > 0 then table.insert(weg, x.n .. ": " .. zu .. " von " .. n) end
		f:Destroy()
	end
	pruefe("Grafik „Niedrig“: Kein Teil einer Aura wird ausgeblendet", #weg == 0 and mit >= 3, if #weg > 0 then liste(weg) else teile .. " Teile an " .. mit .. " Auren")
	Lei.stufe = vor
	M.lauf(0.3)
end
-- Auftritt der roten Auren: Die Lichtsäule kommt beim Anlegen, nicht noch einmal, nur weil man sich umdreht
do
	local vor = Lei.stufe
	Lei.stufe = 3
	M.lauf(0.3)
	local anfang, wieder = 0, 0
	for nr, x in Zi.AUREN do
		if x.r ~= "m" then continue end
		local f = roboter(nr, V3(0, 2.3, -20))
		f.Parent = workspace
		local n, an = 0, false
		local function schauen(sek: number, ziel: number)
			cam.CFrame = CFr.lookAt(V3(0, 5, 0), V3(0, 3, ziel))
			M.lauf(sek, function()
				local hell = false
				local o = f:FindFirstChild("AuraBild")
				for _, b in if o then o:GetDescendants() else {} do
					if b.ClassName == "Beam" and b.Enabled ~= false and (b.Brightness or 0) > 0.1 and b.Attachment0.Position.Y - b.Attachment1.Position.Y > 14 then hell = true end
				end
				if hell and not an then n += 1 end
				an = hell
			end)
		end
		schauen(2, -20)
		anfang += n
		n = 0
		for _ = 1, 3 do
			schauen(0.8, 20)
			schauen(1.2, -20)
		end
		wieder += n
		f:Destroy()
		M.lauf(0.4)
	end
	pruefe("Rote Auren: Die Lichtsäule des Auftritts kommt beim Anlegen, aber nicht bei jedem Umdrehen", anfang >= 5 and wieder == 0, anfang .. " beim Anlegen, " .. wieder .. " beim Umdrehen")
	Lei.stufe = vor
	kamera(20)
	M.lauf(0.3)
end
pruefe("Kein Laufzeitfehler", #M.fehler == 0, if #M.fehler > 0 then string.sub(M.fehler[1], 1, 300) else "")
pruefe("Nichts benutzt, was echtes Roblox ablehnt (Eigenschaft, Wert, Klasse, Enum)", #M.verboten == 0, if #M.verboten > 0 then #M.verboten .. "x, z. B. " .. table.concat(M.verboten, " | ", 1, math.min(3, #M.verboten)) else "")
print(gut .. " Auren-Prüfungen bestanden, " .. schlecht .. " rot")
if schlecht > 0 then error("rot") end
