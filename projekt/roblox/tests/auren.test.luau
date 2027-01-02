-- ===== Auren-Prüfungen =====
-- Die Uhr des Spiels läuft hier nur von Bild zu Bild. Damit das Malen einer Zeichnung „Zeit kostet“, rückt sie auf Wunsch bei jedem Nachsehen ein Stück vor.
local uhr, teuer, extra = M.os.clock, 0, 0
M.os.clock = function(): number
	extra += teuer
	return uhr() + extra
end
local Bau, AB, AuraBau, Zi = holen("shared/Bau"), holen("shared/AuraBild"), holen("shared/AuraBau"), holen("shared/Zier")
holen("shared/Neuheiten").einraeumen(4e9) -- auch die Teile, die erst später kommen (Neuheiten.luau), werden hier geprüft
local AL, Lei, Regung = holen("client/AuraLeben"), holen("client/Leistung"), holen("client/Regung")
local V3, CFr = M.Vector3.new, M.CFrame
-- Alle Auren zum Durchgehen: die erspielten und die aus dem Laden (Kaufteile.luau), die schon eine Bauanleitung haben
local ALLE: { [number]: any } = {}
for nr, x in Zi.AUREN do ALLE[nr] = x end
local KAUF = {}
for _, x in holen("shared/Kaufteile").TEILE do
	if x.art == "aura" and AuraBau.BAU[x.n] then ALLE[x.nr] = Zi.AUREN[x.nr] table.insert(KAUF, x.nr) end
end
for _, x in holen("shared/Passmonat").TEILE do if x.art == "aura" then ALLE[x.nr] = Zi.AUREN[x.nr] end end -- und die aus dem Blech-Pass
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
	for _, nr in KAUF do if not AuraBau.kreis(ALLE[nr].n) then table.insert(fehlt, ALLE[nr].n .. " ohne Zeichen am Boden") end end
	if #KAUF < 1 then table.insert(fehlt, "keine Aura aus dem Laden dabei") end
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
		for nr, x in ALLE do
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
	for nr, x in ALLE do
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
		for nr, x in ALLE do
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

-- 4b) Im Laden wird geteilt: Keine Teilchenquelle geht leer aus, weil die ersten Schichten alle Bilder verbrauchen, und die Hauptfigur (rang 1, etwa die Flügel) bleibt ganz
do
	local gui = M.inst("ScreenGui", "Probe")
	local GROSS, KLEIN = AB.BILDER.gross, AB.BILDER.klein
	-- Baut das Bild einer Aura und schreibt auf, wie viele Bilder jede Schicht bekommen hat (frei = ohne Grenze: so viele möchte sie)
	local function bekommt(nr: number, name: string, menge: number, frei: boolean): { any }
		if frei then AB.BILDER.gross, AB.BILDER.klein = 9999, 9999 end
		local hinten, vorn, f = M.inst("Frame", "Hinten"), M.inst("Frame", "Vorn"), roboter(nr)
		hinten.Parent, vorn.Parent, f.Parent = gui, gui, gui
		local l: { any } = {}
		local alt = AuraBau.BAU[name]
		AuraBau.BAU[name] = function(w: any)
			l = {} -- der Bauplan wird zweimal gelesen (erst zählen, dann malen): Es gilt der letzte Durchgang
			local echt, unten = {}, false
			for _, art in { "quelle", "band", "strahl", "siegel", "zeichen", "boden" } do
				local g = w[art]
				echt[art] = g
				w[art] = function(o: any, ...)
					if art == "boden" then
						unten = o
						return g(o)
					end
					local vor = #hinten:GetChildren()
					local q = g(o, ...)
					table.insert(l, { art = art, rang = o.rang or 2, unten = unten, kern = not unten and o.rang == 1, q = q, n = #hinten:GetChildren() - vor })
					return q
				end
			end
			alt(w)
			for art, g in echt do w[art] = g end
		end
		local ok, g = pcall(AB.malen, f, hinten, vorn, nr, menge)
		AuraBau.BAU[name] = alt
		AB.BILDER.gross, AB.BILDER.klein = GROSS, KLEIN
		assert(ok and g, name .. ": " .. tostring(g))
		for _, x in l do if x.art == "quelle" then x.n = if x.q then #x.q.flocken else 0 end end
		g.weg()
		hinten:Destroy()
		vorn:Destroy()
		f:Destroy()
		return l
	end
	local leer, halb, zahl, stueck, fehlen, federn, kranz = {}, {}, {}, {}, {}, {}, {}
	for _, menge in { 1, 0.6, 0.5 } do
		local viele, ohne = 0, 0
		for nr, x in ALLE do
			local da, soll = bekommt(nr, x.n, menge, false), bekommt(nr, x.n, menge, true)
			local n, fehlt, kaputt = 0, 0, 0
			for i, s in soll do
				if s.n == 0 then continue end
				local hat = da[i].n
				if s.art == "quelle" then
					n += 1
					if hat < math.min(2, s.n) then fehlt += 1 end
				elseif s.kern and hat < s.n then kaputt += 1 end
				if s.unten or s.art == "quelle" then continue end
				-- Bänder und Strahlen gibt es ganz oder gar nicht, Zeichnungen dürfen etwas dünner sein; Wichtiges fehlt nie, in der großen Vorschau auch das Zarte nicht
				local ding = string.format("%s (%s), %s %d: %d von %d", x.n, tostring(menge), s.art, i, hat, s.n)
				if s.art == "siegel" and s.n > 1 then
					if hat < s.n * 0.7 then table.insert(stueck, ding) end
				elseif hat > 0 and hat < s.n then table.insert(stueck, ding) end
				if hat == 0 and (s.rang <= 2 or menge == 1) then table.insert(fehlen, ding) end
			end
			-- Der Farbkranz ist die erste Zeichnung am Boden: rundum ganz, sonst sieht er zerbrochen aus
			if x.n == "Regenbogen-Prisma" and menge ~= 0.6 then
				for i, s in soll do
					if s.art ~= "siegel" or not s.unten then continue end
					if da[i].n < s.n then table.insert(kranz, string.format("%s: %d von %d", tostring(menge), da[i].n, s.n)) end
					break
				end
			end
			-- Flügel: Hinter jeder Feder liegt derselbe Glanz, links wie rechts, oben wie unten (die zweite Schicht nach dem breiten Schein)
			if x.n == "Phönixglut" and menge ~= 0.5 then
				local glanz, matt = 0, 0
				for i, s in soll do
					if s.art ~= "strahl" or s.rang ~= 3 or not (soll[i - 1] and soll[i - 1].art == "strahl" and soll[i - 1].rang <= 2) then continue end
					if da[i].n == s.n then glanz += 1 else matt += 1 end
				end
				if glanz < 22 or matt > 3 then table.insert(federn, string.format("%s: %d Federn mit Glanz, %d ohne", tostring(menge), glanz, matt)) end
			end
			viele += n
			ohne += fehlt
			if fehlt > 0 then table.insert(leer, string.format("%s (%s): %d von %d", x.n, tostring(menge), fehlt, n)) end
			if kaputt > 0 then table.insert(halb, string.format("%s (%s)", x.n, tostring(menge))) end
		end
		table.insert(zahl, string.format("%d von %d", ohne, viele))
	end
	pruefe("Menü: Keine Teilchenquelle geht leer aus, groß, auf „Mittel“ und als Kachel", #leer == 0, "leer: " .. table.concat(zahl, " / ") .. (if #leer > 0 then "; " .. liste(leer) else ""))
	pruefe("Menü: Die Hauptfigur einer Aura (Flügel, Drachenleib) ist nie nur halb gemalt", #halb == 0, liste(halb))
	pruefe("Menü: Kein Band und kein Strahl ist ein Stückwerk, keine Zeichnung über dem Boden verliert mehr als 30 Prozent", #stueck == 0, liste(stueck))
	pruefe("Menü: Über dem Boden fehlt keine wichtige Schicht, in der großen Vorschau gar keine", #fehlen == 0, liste(fehlen))
	pruefe("Menü: Alle Federn des Phönix glänzen gleich, nicht nur die oberen", #federn == 0, liste(federn))
	pruefe("Menü: Der Farbkranz unter dem Regenbogen-Prisma ist rundum ganz", #kranz == 0, liste(kranz))
	-- Gebogene, spitze Strahlen (Hörner): Die Stücke hängen aneinander, knicken nirgends scharf ab und werden zur Spitze hin schmaler
	local krumm = {}
	for _, menge in { 1, 0.6, 0.5 } do
		local nr
		for i, x in Zi.AUREN do if x.n == "Dämonenschwingen" then nr = i end end
		local hinten, vorn, f = M.inst("Frame", "Hinten"), M.inst("Frame", "Vorn"), roboter(nr)
		hinten.Parent, vorn.Parent, f.Parent = gui, gui, gui
		local alt, hoerner = AuraBau.BAU["Dämonenschwingen"], {}
		AuraBau.BAU["Dämonenschwingen"] = function(w: any)
			hoerner = {}
			local g = w.strahl
			w.strahl = function(o: any)
				local vor = #hinten:GetChildren()
				local s = g(o)
				if s and o.teile and o.teile > 4 and o.breit[1] > 0.5 then
					local l = {}
					for i, k in hinten:GetChildren() do if i > vor then table.insert(l, k) end end
					table.insert(hoerner, l)
				end
				return s
			end
			alt(w)
			w.strahl = g
		end
		local ok, g = pcall(AB.malen, f, hinten, vorn, nr, menge)
		AuraBau.BAU["Dämonenschwingen"] = alt
		assert(ok and g, tostring(g))
		for b = 0, 3 do g.bild(50 + b * 0.05, 0.05, CFr.lookAt(V3(3, 4.4, -13), V3(0, 2.8, 0)), M.Vector2.new(460, 460)) end
		if #hoerner ~= 2 then table.insert(krumm, menge .. ": " .. #hoerner .. " Hörner") end
		for _, l in hoerner do
			if #l < 3 then table.insert(krumm, menge .. ": nur " .. #l .. " Stücke") end
			for i = 2, #l do
				local a, b = l[i - 1], l[i]
				local wa, wb = math.rad(a.Rotation), math.rad(b.Rotation)
				-- runde Stücke ragen an jedem Ende um ihre halbe Dicke über den Knick hinaus
				local la, lb = (a.Size.X.Offset - a.Size.Y.Offset) / 2, (b.Size.X.Offset - (if b:FindFirstChildOfClass("UICorner") then b.Size.Y.Offset else 0)) / 2
				local dx = a.Position.X.Offset + math.cos(wa) * la - (b.Position.X.Offset - math.cos(wb) * lb)
				local dy = a.Position.Y.Offset + math.sin(wa) * la - (b.Position.Y.Offset - math.sin(wb) * lb)
				local rund = a:FindFirstChildOfClass("UICorner") ~= nil
				if math.sqrt(dx * dx + dy * dy) > 1.5 or not rund or b.Size.Y.Offset >= a.Size.Y.Offset then table.insert(krumm, string.format("%s: Stück %d liegt %.1f Bildpunkte daneben%s", tostring(menge), i, math.sqrt(dx * dx + dy * dy), if rund then "" else ", harte Kante")) end
			end
		end
		g.weg()
		hinten:Destroy()
		vorn:Destroy()
		f:Destroy()
	end
	pruefe("Menü: Die Hörner sind glatt gebogen und laufen spitz zu", #krumm == 0, liste(krumm))
end

-- 5) Im Spiel (AuraLeben): wer wann eine Aura zeigt
local ich = M.spieler("Ich", 1, true)
AL.start()
local function hat(f: any): any -- in der Figur (Denkmal, Vorschau) oder dort, wo AuraLeben sie aufhebt
	local o = f:FindFirstChild("AuraBild")
	if o then return o end
	for _, r in AL.liste do if r.figur == f and r.aura and r.aura.ordner.Parent then return r.aura.ordner end end
	return nil
end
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
	-- Springen: Der Körper geht hoch, der Kreis bleibt am Boden liegen und wird blasser; nach der Landung ist er wieder voll da
	do
		local function lage(): (number?, number?)
			local koerper, grund = nil, nil
			for _, k in hat(f):GetDescendants() do
				if not k:IsA("Weld") or not k.Part1 then continue end
				if k.Part1.Name == "AuraTraeger" and k.Part1.Size.X < 0.3 then koerper = k.C0.Position.Y elseif k.Part1.Name == "AuraGrund" then grund = k.C0.Position.Y end
			end
			return koerper, grund
		end
		M.lauf(1.5) -- fertig gezeichnet
		local striche: { [any]: number } = {}
		for _, k in hat(f):GetDescendants() do
			if k:IsA("UIStroke") and k:FindFirstAncestor("AuraKreis") and k.Transparency < 1 then striche[k] = k.Transparency end
		end
		-- Mittel über die Striche des Bodenkreises: die, die weit oben ganz verschwinden (schwebende Zeichen bleiben)
		local function durch(): number
			local d, n = 0, 0
			for k in striche do d, n = d + k.Transparency, n + 1 end
			return d / math.max(1, n)
		end
		local k0, g0 = lage()
		local mitteWerte: { [any]: number } = {}
		Regung.von = function() return { tief = 0, inLuft = true, boden = AB.FUSS + 5 } end
		M.lauf(0.5)
		local k1, g1 = lage()
		for k in striche do mitteWerte[k] = k.Transparency end
		-- Die letzte Messung ist alt (2 Studs), er ist aber schon 5 hoch: Es zählt, wo er jetzt ist
		local wurzelY = f.PrimaryPart.Position.Y
		Regung.von = function() return { tief = 0, inLuft = true, boden = AB.FUSS + 2, bodenY = wurzelY - AB.FUSS - 5 } end
		M.lauf(0.2)
		local _, gAlt = lage()
		pruefe("Springen: Auch zwischen zwei Messungen bleibt der Kreis genau auf dem Boden", g0 ~= nil and gAlt ~= nil and math.abs(gAlt - g0 + 5) < 0.05, tostring(g0) .. " → " .. tostring(gAlt))
		Regung.von = function() return { tief = 0, inLuft = true, boden = nil } end
		M.lauf(0.6)
		local n, d0, d1 = 0, 0, 0
		for k, v in striche do
			if k.Transparency < v + 0.02 then
				striche[k] = nil
			else
				n, d0, d1 = n + 1, d0 + v, d1 + mitteWerte[k]
			end
		end
		d0, d1 = d0 / math.max(1, n), d1 / math.max(1, n)
		local d2 = durch()
		Regung.von = function() return { tief = 0, inLuft = false, boden = AB.FUSS } end
		M.lauf(0.2)
		local _, g3 = lage()
		local d3 = durch()
		M.lauf(0.8)
		local d4 = durch()
		Regung.von = von
		pruefe("Springen: Der Kreis bleibt am Boden liegen, die Aura am Körper geht mit hoch", k0 ~= nil and g0 ~= nil and math.abs(k1 - k0) < 0.05 and math.abs(g1 - g0 + 5) < 0.05 and math.abs(g3 - g0) < 0.05, string.format("Körper %.2f, Boden %.2f", k1 or 0, g1 or 0))
		pruefe("Springen: Er blendet nur leicht aus, bleibt auch weit oben gut zu sehen und kommt nach der Landung weich zurück", n >= 2 and d1 > d0 + 0.08 and d2 > d0 + 0.08 and d2 < d0 + 0.4 and d2 < 0.75 and d3 > d0 + 0.05 and math.abs(d4 - d0) < 0.01, string.format("%d Striche: %.2f, im Sprung %.2f, hoch oben %.2f, gelandet %.2f, danach %.2f", n, d0, d1, d2, d3, d4))
	end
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

do -- Zerstört und wieder da: Dieselbe Aura zieht auf die neue Figur um, nichts wird neu gebaut
		for _, x in AL.lager do x.bis = 0 end
		local f = roboter(13)
		f.Parent = workspace
		M.lauf(3)
		local ordner = hat(f)
		local offen = 0
		for _, r in AL.liste do if r.figur == f and r.aura then offen = r.aura.offen() end end
		f:Destroy() -- so macht es der Server (Kampf.figurWeg): ohne Vorwarnung, in einem Bild
		local ab1, wartet = hat(f) == nil, #AL.lager
		M.lauf(0.4)
		table.clear(gebaut)
		local f2 = roboter(13)
		f2.PrimaryPart.CFrame = CFr.new(V3(7, f2.PrimaryPart.Position.Y, -4))
		f2.Parent = workspace
		M.lauf(1.5)
		local o2 = hat(f2)
		local fest, naeher, teile = true, 0, 0
		for _, j in (if o2 then o2:GetDescendants() else {}) do
			if (j:IsA("Weld") or j:IsA("Motor6D")) and (j.Part0 == nil or j.Part0 ~= f2.PrimaryPart and j.Part0.Parent ~= o2) then fest = false end
			if j:IsA("BasePart") then teile += 1 naeher = math.max(naeher, (j.Position - f2.PrimaryPart.Position).Magnitude) end
		end
		pruefe("Nach dem Tod zieht die Aura auf die neue Figur um, statt neu gebaut zu werden", ab1 and wartet == 1 and o2 ~= nil and o2 == ordner and #gebaut == 0 and fest and naeher < 12 and #AL.lager == 0,
			string.format("ab %s, im Lager %d, offen %d, neu gebaut %d, hängt %s, weitestes Teil %.1f", tostring(ab1), wartet, offen, #gebaut, tostring(fest), naeher))
		f2:FindFirstChildOfClass("Humanoid").Health = 0
		M.lauf(0.4)
		f2:Destroy()
		local vor = #AL.lager
		for _, x in AL.lager do x.bis = 0 end
		f = roboter(14)
		f.Parent = workspace
		M.lauf(1)
		pruefe("… und wer nicht wiederkommt, dessen Aura verschwindet aus dem Speicher", vor == 1 and #AL.lager == 0 and hat(f) ~= nil, vor .. " → " .. #AL.lager)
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
	local sofort = true
	for _ = 1, 3 do
		local lobby = M.inst("Model", "Lobby")
		for i = 1, 5 do
			local s = M.inst("Model", "Statue")
			if i == 5 then s:SetAttribute("Skin", 3) end
			s.Parent = lobby
		end
		lobby.Parent = workspace
		M.lauf(0.4)
		local fuenf = lobby:GetChildren()[5]
		fuenf.Parent = nil
		for _, r in AL.liste do if r.figur == fuenf then sofort = false end end
		fuenf.Parent = lobby
		M.lauf(0.1)
		lobby:Destroy()
		M.lauf(0.4)
	end
	pruefe("Aufräumen: Verschwindet ein Denkmal, wird seine Aura noch im selben Bild eingepackt", sofort)
	local w = 0
	for _ in AL.wartet do w += 1 end
	pruefe("Aufräumen: Gegangene Roboter und die abgebaute Lobby bleiben nicht im Speicher hängen", #AL.liste == 0 and w == 0 and getrennt, #AL.liste .. " in der Liste, " .. w .. " warten, Verbindung getrennt: " .. tostring(getrennt))
end
do -- Regung zählt die Gelenke des Roboters, bevor sie ihn bewegt: Die Gelenke seiner Aura gehören nicht dazu, sonst finge sie an, bevor alles angekommen ist
	local f, zuege = nil :: any, 0
	for nr in ALLE do
		f = roboter(nr)
		f.Parent = workspace
		M.lauf(0.6)
		zuege = 0
		if hat(f) then hat(f).Parent = f end -- wie bei den Figuren in Menü und Schaukasten: dort liegt die Aura in der Figur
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
	for nr, x in ALLE do
		local f = roboter(nr)
		f.Parent = workspace
		M.lauf(0.7)
		local n, zu = 0, 0
		for _, t in if hat(f) then hat(f):GetDescendants() else {} do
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
	for nr, x in ALLE do
		if x.r ~= "m" then continue end
		local f = roboter(nr, V3(0, 2.3, -20))
		f.Parent = workspace
		local n, an = 0, false
		local function schauen(sek: number, ziel: number)
			cam.CFrame = CFr.lookAt(V3(0, 5, 0), V3(0, 3, ziel))
			M.lauf(sek, function()
				local hell = false
				local o = hat(f)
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
-- Paket aura1: Staubwirbel bis Kirschblüten laufen in Runden: Am Höhepunkt wird der Boden deutlich heller als in der Ruhe und ein Teilchenstoß bricht los,
-- genau einmal je Runde, im ersten Bild nie, nach einem Sprung der Uhr nie; und nichts springt
do
	-- Name, Runde, Höhepunkt (Sekunden in der Runde)
	local FALL = { { "Staubwirbel", 6, 3.9 }, { "Seifenblasen", 7, 4.9 }, { "Glühwürmchen", 8, 5.6 }, { "Herbstlaub", 8, 4.4 }, { "Zahnräder", 6, 4 }, { "Konfetti", 6, 3.6 }, { "Schneegestöber", 8, 4.2 }, { "Herzklopfen", 7, 5.4 }, { "Kirschblüten", 9, 5.6 } }
	local matt, falsch, weit = {}, {}, {}
	local jetzt = 0
	local stoss: { any } = {}
	local frisch: { [any]: boolean } = {}
	local METH = M.meta.METH
	local emit, leer = METH.Emit, METH.Clear
	METH.Emit = function(q: any, n: number)
		table.insert(stoss, { q = q, n = n, t = jetzt })
		return emit(q, n)
	end
	METH.Clear = function(q: any)
		frisch[q] = true
		return leer(q)
	end
	kamera(20)
	for _, x in FALL do
		local name, runde, spitze = x[1], x[2], x[3]
		local nr = 0
		for i, y in Zi.AUREN do if y.n == name then nr = i end end
		local f = roboter(nr)
		f.Parent = workspace
		local a = AB.anziehen(f, nr, 3)
		-- Das erste Bild liegt kurz nach dem Höhepunkt: Der wird nicht nachgeholt
		jetzt = 700 * runde + spitze + 0.05
		table.clear(stoss)
		a.bild(jetzt, 1 / 60)
		local zuviel = #stoss
		local n = 0
		repeat
			a.bild(n * 0.03, 0.03)
			n += 1
		until a.offen() == 0 or n > 4000
		for i = 0, 180 do a.bild(800 * runde + i / 60, 1 / 60) end -- der Auftritt ist vorbei
		local teile = a.ordner:GetDescendants()
		local alt: { [any]: any } = {}
		local sprung, was = 0, ""
		local function folgt(k: any, ort: any, da: boolean)
			local vor = alt[k]
			if da and vor and (ort - vor).Magnitude > sprung then sprung, was = (ort - vor).Magnitude, k.ClassName end
			alt[k] = if da then ort else nil
		end
		table.clear(stoss)
		local ab = 801 * runde
		local dunkel, hell, wann = math.huge, 0, 0
		for i = 0, runde * 120 - 1 do
			jetzt = ab + (i + 0.5) / 60
			table.clear(frisch)
			a.bild(jetzt, 1 / 60)
			local summe = 0
			for _, k in teile do
				local art = k.ClassName
				if art == "SurfaceGui" then
					local we = k.Parent:FindFirstChildOfClass("Weld")
					if not we then continue end
					folgt(k, we.C0.Position, k.Enabled)
					if k.Enabled and we.C0.Position.Y < -1.9 and math.abs(we.C0.UpVector.Y) > 0.97 then summe += k.Brightness * k.Parent.Size.X ^ 2 end
				elseif art == "Trail" then
					if frisch[k] then alt[k] = nil end
					folgt(k, k.Attachment0.Position, k.Brightness > 0.1)
				end
			end
			dunkel = math.min(dunkel, summe)
			if summe > hell then hell, wann = summe, (jetzt - ab) % runde end
		end
		if hell < 1.5 * dunkel or wann < spitze or wann > spitze + 0.6 then table.insert(matt, string.format("%s %.1f-mal so hell bei %.1f s", name, hell / dunkel, wann)) end
		if sprung > 0.6 then table.insert(weit, string.format("%s: %s %.1f", name, was, sprung)) end
		-- Stöße: am Höhepunkt der stärkste, in beiden Runden dieselben
		local je: { { [string]: number } } = { {}, {} }
		local mitte, gesamt = { 0, 0 }, 0
		for _, y in stoss do
			local r = if y.t < ab + runde then 1 else 2
			local s = y.t - ab - (r - 1) * runde
			local wort = string.format("%d Teilchen bei %.1f s", y.n, s)
			je[r][wort] = (je[r][wort] or 0) + 1
			gesamt += y.n
			if s >= spitze and s < spitze + 0.6 then mitte[r] += y.n end
		end
		local gleich = mitte[1] == mitte[2] and mitte[1] >= 12 and mitte[1] * 2 >= gesamt / 4
		for wort, m in je[1] do if je[2][wort] ~= m then gleich = false end end
		for wort, m in je[2] do if je[1][wort] ~= m then gleich = false end end
		-- lange weggeschaut: Die Uhr springt über viele Höhepunkte
		table.clear(stoss)
		a.bild(jetzt + 5 * runde + spitze + 0.1, 1 / 60)
		zuviel += #stoss
		if not gleich or zuviel > 0 then table.insert(falsch, string.format("%s (%d und %d am Höhepunkt, %d zu viel)", name, mitte[1], mitte[2], zuviel)) end
		f:Destroy()
	end
	METH.Emit, METH.Clear = emit, leer
	pruefe("Neun Auren von Staubwirbel bis Kirschblüten: Am Höhepunkt ist der Boden mindestens anderthalbmal so hell wie in der Ruhe", #matt == 0, liste(matt))
	pruefe("Neun Auren von Staubwirbel bis Kirschblüten: Der Teilchenstoß kommt genau einmal je Runde und wird nie nachgeholt", #falsch == 0, liste(falsch))
	pruefe("Neun Auren von Staubwirbel bis Kirschblüten: Zeichnungen und Lichtspuren bewegen sich ohne Sprung", #weit == 0, liste(weit))
end
-- Paket aura2: Schweißfunken bis Schattenrauch laufen nicht im Kreis, sondern haben einen Ablauf: Einmal je Runde kommt der Höhepunkt (der Boden blitzt deutlich auf, Teilchen spritzen),
-- jede Runde genau gleich oft und zur selben Zeit; nichts springt, und ein Sprung der Uhr holt nichts nach
do
	local RUNDE = { ["Schweißfunken"] = 6, Giftnebel = 7, Notenwirbel = 8, Feuerkreis = 6, Frostkristalle = 8, Funkenblitz = 5, Magnetringe = 7, Wasserspirale = 7, Schattenrauch = 8 }
	local BILDER = 30 -- je Sekunde
	local matt, ungleich, sprung, nachgeholt = {}, {}, {}, {}
	local geprueft, jetzt = 0, 0
	local stoesse: { any } = {}
	local METH = M.meta.METH
	local emit = METH.Emit
	METH.Emit = function(s: any, n: number)
		table.insert(stoesse, { q = s, n = n, t = jetzt })
		return emit(s, n)
	end
	kamera(20)
	for nr, x in ALLE do
		local takt = RUNDE[x.n]
		if not takt then continue end
		geprueft += 1
		local f = roboter(nr)
		f.Parent = workspace
		local a = AB.anziehen(f, nr, 3)
		local n = 0
		repeat
			a.bild(n * 0.03, 0.03)
			n += 1
		until a.offen() == 0 or n > 4000
		for i = 0, 90 do a.bild(5000 + i / BILDER, 1 / BILDER) end -- der Auftritt ist vorbei
		local tafeln, strahlen = {}, {}
		for _, k in a.ordner:GetDescendants() do
			if k.ClassName == "SurfaceGui" then
				local we = k.Parent:FindFirstChildOfClass("Weld")
				if we then table.insert(tafeln, { g = k, we = we, gr = k.Parent.Size.X ^ 2 }) end
			elseif k.ClassName == "Beam" and x.n ~= "Funkenblitz" then -- seine Bögen zacken absichtlich
				table.insert(strahlen, k)
			end
		end
		local alt = {}
		local weit, wo = 0, ""
		local function folgt(key: any, p: any, an: boolean, was: string)
			local q = alt[key]
			if an and q then
				local d = (p - q).Magnitude
				if d > weit then weit, wo = d, was end
			end
			alt[key] = if an then p else nil
		end
		-- zwei ganze Runden
		local anfang = math.ceil(5010 / takt) * takt
		a.bild(anfang - 0.5 / BILDER, 1 / BILDER)
		table.clear(alt)
		table.clear(stoesse)
		local dunkel, hell = math.huge, 0
		for i = 0, takt * 2 * BILDER - 1 do
			jetzt = anfang + (i + 0.5) / BILDER
			a.bild(jetzt, 1 / BILDER)
			local summe = 0
			for _, k in tafeln do
				local c = k.we.C0
				folgt(k.g, c.Position, k.g.Enabled, "Zeichnung")
				if k.g.Enabled and c.Position.Y < -1.9 and math.abs(c.UpVector.Y) > 0.97 then summe += k.g.Brightness * k.gr end
			end
			for _, k in strahlen do
				local an = k.Enabled and k.Brightness > 0.05
				folgt(k.Attachment0, k.Attachment0.Position, an, "Strahl")
				folgt(k.Attachment1, k.Attachment1.Position, an, "Strahl")
			end
			dunkel, hell = math.min(dunkel, summe), math.max(hell, summe)
		end
		if hell < dunkel * 1.6 then table.insert(matt, string.format("%s: Boden nur %.2f-mal so hell wie in Ruhe", x.n, hell / dunkel)) end
		if weit > 1.25 then table.insert(sprung, string.format("%s: %s %.1f weit in einem Bild", x.n, wo, weit)) end
		-- jede Quelle: dieselben Stöße in beiden Runden
		local quellen: { [any]: any } = {}
		local meist = 0
		for _, y in stoesse do
			local r = if y.t < anfang + takt then 1 else 2
			quellen[y.q] = quellen[y.q] or { {}, {} }
			table.insert(quellen[y.q][r], { n = y.n, s = y.t - anfang - (r - 1) * takt })
			meist = math.max(meist, y.n)
		end
		local gleich = meist >= 12
		for _, y in quellen do
			if #y[1] ~= #y[2] then
				gleich = false
				continue
			end
			for i, z in y[1] do
				if z.n ~= y[2][i].n or math.abs(z.s - y[2][i].s) > 1.5 / BILDER then gleich = false end
			end
		end
		if not gleich then table.insert(ungleich, x.n) end
		-- die Uhr springt (Aura war lange nicht zu sehen): kein Stoß wird nachgeholt
		table.clear(stoesse)
		a.bild(jetzt + 4 * takt + 0.6 * takt, 1 / BILDER)
		if #stoesse > 0 then table.insert(nachgeholt, x.n) end
		f:Destroy()
	end
	METH.Emit = emit
	pruefe("Aura-Ablauf 2: Bei neun Auren leuchtet der Boden im Höhepunkt mindestens 1,6-mal so hell wie im dunkelsten Augenblick", geprueft == 9 and #matt == 0, liste(matt))
	pruefe("Aura-Ablauf 2: Teilchenstöße kommen in jeder Runde genau einmal zur selben Zeit, ein Sprung der Uhr holt nichts nach", #ungleich == 0 and #nachgeholt == 0, liste(ungleich) .. liste(nachgeholt))
	pruefe("Aura-Ablauf 2: Keine Zeichnung und kein Strahl springt", #sprung == 0, liste(sprung))
end
-- Paket aura3: Plasmakugel bis Drachenfeuer haben einen Ablauf mit Höhepunkt: Der Boden blitzt einmal je Runde deutlich auf, Teilchenstöße kommen in jeder Runde genau einmal zur selben Zeit,
-- nichts springt, und ein Sprung der Uhr holt nichts nach
do
	local RUNDE = { Plasmakugel = 6, ["Phönixglut"] = 8, Sternenstaub = 9, Matrixregen = 7, Runenkreis = 8, Geisterschar = 9, Supernova = 7, Drachenfeuer = 10 }
	local BILDER = 30 -- je Sekunde
	local matt, ungleich, sprung, nachgeholt = {}, {}, {}, {}
	local geprueft, jetzt = 0, 0
	local stoesse: { any } = {}
	local METH = M.meta.METH
	local emit = METH.Emit
	METH.Emit = function(s: any, n: number)
		table.insert(stoesse, { q = s, n = n, t = jetzt })
		return emit(s, n)
	end
	kamera(20)
	for nr, x in ALLE do
		local takt = RUNDE[x.n]
		if not takt then continue end
		geprueft += 1
		local f = roboter(nr)
		f.Parent = workspace
		local a = AB.anziehen(f, nr, 3)
		local n = 0
		repeat
			a.bild(n * 0.03, 0.03)
			n += 1
		until a.offen() == 0 or n > 4000
		for i = 0, 90 do a.bild(5000 + i / BILDER, 1 / BILDER) end -- der Auftritt ist vorbei
		local tafeln, strahlen = {}, {}
		for _, k in a.ordner:GetDescendants() do
			if k.ClassName == "SurfaceGui" then
				local we = k.Parent:FindFirstChildOfClass("Weld")
				if we then table.insert(tafeln, { g = k, we = we, gr = k.Parent.Size.X ^ 2 }) end
			elseif k.ClassName == "Beam" then
				table.insert(strahlen, k)
			end
		end
		local alt = {}
		local weit, wo = 0, ""
		local function folgt(key: any, p: any, an: boolean, was: string)
			local q = alt[key]
			if an and q then
				local d = (p - q).Magnitude
				if d > weit then weit, wo = d, was end
			end
			alt[key] = if an then p else nil
		end
		-- zwei ganze Runden
		table.clear(stoesse)
		local anfang = math.ceil(5010 / takt) * takt
		local dunkel, hell = math.huge, 0
		for i = 0, takt * 2 * BILDER - 1 do
			jetzt = anfang + (i + 0.5) / BILDER
			a.bild(jetzt, 1 / BILDER)
			local summe = 0
			for _, k in tafeln do
				local c = k.we.C0
				folgt(k.g, c.Position, k.g.Enabled, "Zeichnung")
				if k.g.Enabled and c.Position.Y < -1.9 and math.abs(c.UpVector.Y) > 0.97 then summe += k.g.Brightness * k.gr end
			end
			for _, k in strahlen do
				local an = k.Enabled and k.Brightness > 0.05
				folgt(k.Attachment0, k.Attachment0.Position, an, "Strahl")
				folgt(k.Attachment1, k.Attachment1.Position, an, "Strahl")
			end
			dunkel, hell = math.min(dunkel, summe), math.max(hell, summe)
		end
		if hell < dunkel * 1.6 then table.insert(matt, string.format("%s: Boden nur %.2f-mal so hell wie in Ruhe", x.n, hell / dunkel)) end
		if weit > 1.25 then table.insert(sprung, string.format("%s: %s %.1f weit in einem Bild", x.n, wo, weit)) end
		-- jede Quelle: dieselben Stöße in beiden Runden
		local quellen: { [any]: any } = {}
		local meist = 0
		for _, y in stoesse do
			local r = if y.t < anfang + takt then 1 else 2
			quellen[y.q] = quellen[y.q] or { {}, {} }
			table.insert(quellen[y.q][r], { n = y.n, s = y.t - anfang - (r - 1) * takt })
			meist = math.max(meist, y.n)
		end
		local gleich = meist >= 12
		for _, y in quellen do
			if #y[1] ~= #y[2] then
				gleich = false
				continue
			end
			for i, z in y[1] do
				if z.n ~= y[2][i].n or math.abs(z.s - y[2][i].s) > 1.5 / BILDER then gleich = false end
			end
		end
		if not gleich then table.insert(ungleich, x.n) end
		-- die Uhr springt (Aura war lange nicht zu sehen): kein Stoß wird nachgeholt
		table.clear(stoesse)
		a.bild(jetzt + 4 * takt + 0.6 * takt, 1 / BILDER)
		if #stoesse > 0 then table.insert(nachgeholt, x.n) end
		f:Destroy()
	end
	METH.Emit = emit
	pruefe("Aura-Ablauf 1: Bei acht Auren leuchtet der Boden im Höhepunkt mindestens 1,6-mal so hell wie im dunkelsten Augenblick", geprueft == 8 and #matt == 0, liste(matt))
	pruefe("Aura-Ablauf 1: Teilchenstöße kommen in jeder Runde genau einmal zur selben Zeit, ein Sprung der Uhr holt nichts nach", #ungleich == 0 and #nachgeholt == 0, liste(ungleich) .. liste(nachgeholt))
	pruefe("Aura-Ablauf 1: Keine Zeichnung und kein Strahl springt", #sprung == 0, liste(sprung))
end
do -- Paket aura4: acht Auren mit einer Runde aus Ruhe, Ankündigung, Höhepunkt und Ausklang
	-- { Name, Länge der Runde, Höhepunkt, Zahl der Teilchenstöße je Runde (mindestens) }
	local RUNDEN: { { any } } = {
		{ "Schwarzes Loch", 8, 6.4, 1 }, { "Regenbogen-Prisma", 7, 4.2, 3 }, { "Donnergott", 9, 7, 5 }, { "Kaiserglanz", 8, 5.4, 2 },
		{ "Rosenregen", 9, 5.6, 2 }, { "Rubinsplitter", 7, 3.6, 10 }, { "Roter Blitz", 7, 4.7, 6 }, { "Dämonenschwingen", 8, 4.66, 4 },
	}
	local METH = M.meta.METH
	local emit, clear = METH.Emit, METH.Clear
	local stoesse, neu = {}, {}
	METH.Emit = function(s, n)
		table.insert(stoesse, n)
		return emit(s, n)
	end
	METH.Clear = function(s)
		neu[s] = true
		return clear(s)
	end
	local matt, ungleich, nachgeholt, ruckelt, gipfel = {}, {}, {}, {}, 1e9
	for _, r in RUNDEN do
		local name, lang, hoehe = r[1], r[2], r[3]
		local nr = 0
		for i, x in Zi.AUREN do if x.n == name then nr = i end end
		local f = roboter(nr)
		f.Parent = workspace
		local a = AB.anziehen(f, nr, 3)
		local t = lang * 200 - 2.5
		repeat
			t += 0.0005
			a.bild(t, 0.0005)
		until a.offen() == 0 or t > lang * 200 - 0.5
		t = lang * 200
		a.bild(t, 0)
		a.bild(t, 0)
		table.clear(stoesse)
		-- was sich nicht sprunghaft bewegen darf: Zeichnungen und alles, was eine Spur zieht (gezackte Blitze springen mit Absicht)
		local dinge = {}
		for _, d in a.ordner:GetDescendants() do
			if d.ClassName == "SurfaceGui" then
				table.insert(dinge, { d = d, naht = d.Parent:FindFirstChildOfClass("Weld") })
			elseif d.ClassName == "Trail" then
				table.insert(dinge, { d = d })
			end
		end
		local lampe = a.ordner:FindFirstChildWhichIsA("PointLight", true)
		local licht, folge, weit = {}, { {}, {} }, 0
		for bild = 1, 2 * lang * 60 do
			local zeit = t + bild / 60
			a.bild(zeit, 1 / 60)
			local s = (zeit - t) % lang
			local runde = if bild <= lang * 60 then 1 else 2
			for _, n in stoesse do table.insert(folge[runde], string.format("%.2f:%d", s, n)) end
			table.clear(stoesse)
			if runde == 1 then table.insert(licht, { s, if lampe then lampe.Brightness else 0 }) end
			for _, x in dinge do
				local an = x.d.Enabled ~= false and not neu[x.d]
				local p = if x.naht then x.naht.C0.Position else x.d.Attachment0.Position
				if x.p and x.an and an then weit = math.max(weit, (p - x.p).Magnitude) end
				x.p, x.an = p, an
			end
			table.clear(neu)
		end
		-- Höhepunkt: deutlich heller als der Rest der Runde, und dort fliegen Teilchen
		local spitze, werte = 0, {}
		for _, l in licht do
			table.insert(werte, l[2])
			if l[1] >= hoehe - 0.05 and l[1] <= hoehe + 0.35 then spitze = math.max(spitze, l[2]) end
		end
		table.sort(werte)
		local mitte = math.max(0.01, werte[#werte // 2])
		local dabei = false
		for _, x in folge[1] do
			local z = tonumber(string.match(x, "^[%d%.]+")) :: number
			if math.abs(z - hoehe) < 0.1 then dabei = true end
		end
		gipfel = math.min(gipfel, spitze / mitte)
		if spitze < 1.6 * mitte or not dabei then table.insert(matt, string.format("%s: %.1f-mal so hell%s", name, spitze / mitte, if dabei then "" else ", keine Teilchen")) end
		if #folge[1] < r[4] or table.concat(folge[1], " ") ~= table.concat(folge[2], " ") then table.insert(ungleich, name .. ": " .. #folge[1] .. " / " .. #folge[2]) end
		if weit > 0.6 then table.insert(ruckelt, string.format("%s: %.2f Studs", name, weit)) end
		-- die Uhr springt über den Höhepunkt hinweg (Pause, Ruckler): Es wird nichts nachgeholt
		a.bild(t + 3 * lang + hoehe - 1.5, 1 / 60)
		table.clear(stoesse)
		a.bild(t + 3 * lang + hoehe + 0.75, 1 / 60)
		if #stoesse > 0 then table.insert(nachgeholt, name .. ": " .. #stoesse) end
		table.clear(stoesse)
		f:Destroy()
	end
	METH.Emit, METH.Clear = emit, clear
	pruefe("Runden (acht Auren): Der Höhepunkt ist deutlich heller als der Rest der Runde und wirft Teilchen", #matt == 0, if #matt > 0 then liste(matt) else string.format("mindestens %.1f-mal so hell", gipfel))
	pruefe("Runden (acht Auren): Jedes Ereignis kommt genau einmal je Runde, jede Runde läuft gleich ab", #ungleich == 0, liste(ungleich))
	pruefe("Runden (acht Auren): Springt die Uhr, wird kein Ereignis nachgeholt", #nachgeholt == 0, liste(nachgeholt))
	pruefe("Runden (acht Auren): Nichts springt – höchstens 0,6 Studs je Bild", #ruckelt == 0, liste(ruckelt))
end
pruefe("Kein Laufzeitfehler", #M.fehler == 0, if #M.fehler > 0 then string.sub(M.fehler[1], 1, 300) else "")
pruefe("Nichts benutzt, was echtes Roblox ablehnt (Eigenschaft, Wert, Klasse, Enum)", #M.verboten == 0, if #M.verboten > 0 then #M.verboten .. "x, z. B. " .. table.concat(M.verboten, " | ", 1, math.min(3, #M.verboten)) else "")
print(gut .. " Auren-Prüfungen bestanden, " .. schlecht .. " rot")
if schlecht > 0 then error("rot") end
