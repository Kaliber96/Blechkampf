-- ===== Fähigkeiten in Klassik: Karten der Wahl, Anzeige im Kampf, die ersten 22 Bilder =====
if not game:GetService("Players").LocalPlayer then M.spieler("Probe", 1, true) end
local cam = workspace.CurrentCamera
cam.ViewportSize = M.Vector2.new(1280, 720)
local P, Sprache, Leistung = holen("shared/PerkDaten"), holen("shared/Sprache"), holen("client/Leistung")
local Hud, PerkBild, Gui = holen("client/Hud"), holen("client/PerkBild"), holen("client/Gui")
Leistung.stufe = 3
-- Breite, Höhe, Finger
local GROESSEN = { { 568, 320, true }, { 667, 375, true }, { 844, 390, true }, { 1024, 768, true }, { 810, 444, false }, { 1024, 768, false }, { 1280, 720, false }, { 1920, 1080, false } }
local function fenster(b: number, h: number, finger: boolean)
	cam.ViewportSize = M.Vector2.new(b, h)
	Hud.anordnen(b, h, finger)
end
type Eck = { number }
-- Rechteck eines Felds in seinem Elternfeld
local function eck(o: any, e: Eck): Eck
	local b, h = e[3] - e[1], e[4] - e[2]
	local w, hh = o.Size.X.Scale * b + o.Size.X.Offset, o.Size.Y.Scale * h + o.Size.Y.Offset
	local ax, ay = if o.AnchorPoint then o.AnchorPoint.X else 0, if o.AnchorPoint then o.AnchorPoint.Y else 0
	local p = o.Position
	local x, y = e[1] + (if p then p.X.Scale * b + p.X.Offset else 0) - ax * w, e[2] + (if p then p.Y.Scale * h + p.Y.Offset else 0) - ay * hh
	return { x, y, x + w, y + hh }
end
local function drin(i: Eck, a: Eck, luft: number): boolean return i[1] >= a[1] - luft and i[2] >= a[2] - luft and i[3] <= a[3] + luft and i[4] <= a[4] + luft end
local function beruehrt(a: Eck, b: Eck): boolean return a[1] < b[3] and b[1] < a[3] and a[2] < b[4] and b[2] < a[4] end
-- Größte Schrift (höchstens gross), mit der ein Text samt Umbruch in den Kasten passt; ein Buchstabe ist im Mittel 0,46 der Schriftgröße breit (gemessen), hier mit Zuschlag
local function schrift(s: string, b: number, h: number, gross: number): number
	local zeichen = 0.52
	for g = gross, 1, -1 do
		local zeilen, x, geht = 1, 0, true
		-- ohne Leerzeichen (Chinesisch, Japanisch, Thai) wird überall umgebrochen
		local fliesst = Sprache.sprache == "ja" or string.sub(Sprache.sprache, 1, 2) == "zh" or Sprache.sprache == "th"
		if fliesst then
			zeilen = math.ceil(Sprache.breite(s) * g * zeichen / (b - g))
		else
			for wort in string.gmatch(s, "%S+") do
				local w = Sprache.breite(wort) * g * zeichen
				if w > b then geht = false end
				if x > 0 and x + 0.3 * g + w > b then zeilen, x = zeilen + 1, 0 end
				x += w + (if x > 0 then 0.3 * g else 0)
			end
		end
		if geht and zeilen * g * 1.2 <= h then return g end
	end
	return 0
end

-- 1) Die Karten der Wahl
local function karten(von: number, zahl: number): { any }
	local l = {}
	for i = 0, zahl - 1 do
		local u = P.LISTE[(von + i - 1) % #P.LISTE + 1]
		local s = P.SELTEN[u.r]
		table.insert(l, { id = u.id, n = u.n, d = u.d, farbe = s.farbe, selten = s.n, stufe = 1, max = u.max })
	end
	return l
end
local w = Gui.wahlFenster
local mass = w:FindFirstChildOfClass("UISizeConstraint")
local reihe: any = nil
local function wahlEck(b: number, h: number): Eck
	local wb, wh = math.min(b * w.Size.X.Scale + w.Size.X.Offset, mass.MaxSize.X), math.clamp(w.Size.Y.Offset, if mass.MinSize then mass.MinSize.Y else 0, mass.MaxSize.Y)
	local x, y = b * w.Position.X.Scale + w.Position.X.Offset - w.AnchorPoint.X * wb, h * w.Position.Y.Scale + w.Position.Y.Offset - w.AnchorPoint.Y * wh
	return { x, y, x + wb, y + wh }
end
local TEILE = { "Selten", "Buehne", "Titel", "Text", "Stufe" }
local groessen, klemmt, eng, zuKlein = {}, {}, {}, {}
local function kartenPruefen(b: number, h: number, zahl: number, was: string, mindest: number)
	local fe = wahlEck(b, h)
	local wo = b .. "×" .. h .. was .. " (" .. zahl .. "): "
	if fe[1] < 0 or fe[2] < 0 or fe[3] > b or fe[4] > h then table.insert(klemmt, wo .. "Fenster ragt hinaus") end
	local l = Gui.wahlKarten()
	reihe = l[1].Parent
	local re = eck(reihe, fe)
	local kb = (re[3] - re[1]) / zahl - 10
	local ganz = zahl * kb + (zahl - 1) * 10
	for i, k in l do
		local x = (re[1] + re[3] - ganz) / 2 + (i - 1) * (kb + 10)
		local ke = { x, re[2], x + kb, re[4] }
		local bild = k:FindFirstChild("Bild")
		local g = bild.Size.X.Offset
		if i == 1 then table.insert(groessen, b .. "×" .. h .. was .. (if zahl == 3 then " " else "/4 ") .. g) end
		if g < mindest then table.insert(zuKlein, wo .. g) end
		local da: { Eck } = {}
		for _, n in TEILE do
			local o = k:FindFirstChild(n)
			if not o then
				table.insert(klemmt, wo .. n .. " fehlt")
				return
			end
			local e = eck(o, ke)
			if e[3] - e[1] < 20 or e[4] - e[2] < 8 or not drin(e, ke, 0) then table.insert(klemmt, wo .. n .. " hat keinen Platz") end
			for j, a in da do
				if beruehrt(a, e) then table.insert(klemmt, wo .. n .. " auf " .. TEILE[j]) end
			end
			table.insert(da, e)
		end
		if not drin(eck(bild, ke), da[2], 0) then table.insert(klemmt, wo .. "Bild ragt aus der Bühne") end
	end
end
-- Kleinste Schrift über alle Fähigkeiten in einer Sprache
local lesbar = {}
local function lesen(b: number, h: number, zahl: number, was: string, sprache: string)
	local fe = wahlEck(b, h)
	local kb = (fe[3] - fe[1] - 24) / zahl - 10
	local kh = fe[4] - fe[2] - 54
	local k = Gui.wahlKarten()[1]
	Sprache.setzen(sprache)
	for _, u in P.LISTE do
		for _, x in { { "Titel", u.n, 9 }, { "Text", u.d, 10 } } do
			local o = k:FindFirstChild(x[1])
			local s = Sprache.t(x[2])
			local g = schrift(s, o.Size.X.Scale * kb + o.Size.X.Offset, o.Size.Y.Scale * kh + o.Size.Y.Offset, if x[1] == "Text" then 14 else 16)
			lesbar[was .. x[1]] = math.min(lesbar[was .. x[1]] or 99, g)
			if g < x[3] then table.insert(eng, b .. "×" .. h .. was .. "/" .. zahl .. " " .. sprache .. " „" .. s .. "“ " .. g) end
		end
	end
	Sprache.setzen("de")
end
for _, g in GROESSEN do
	local b, h = g[1] :: number, g[2] :: number
	fenster(b, h, g[3] :: boolean)
	for zahl = 3, 4 do
		Gui.klWahl(nil)
		Gui.klWahl(karten(zahl * 3, zahl), 20)
		kartenPruefen(b, h, zahl, "", if Hud.klein then 90 else 145)
		for _, s in Sprache.LISTE do lesen(b, h, zahl, "", s.code) end
		-- Die anderen kämpfen noch: Das Fenster steht unten und ist niedriger (so stellt es die Wahl während der Runde)
		local ap, po, gr = w.AnchorPoint, w.Position, w.Size
		w.AnchorPoint, w.Position, w.Size = M.Vector2.new(0.5, 1), M.UDim2.new(0.5, 0, 1, -97), M.UDim2.new(0.92, 0, 0, if Hud.klein then 224 else 250)
		if h >= 375 then -- auf 320 Bildpunkten steht das Fenster selbst mit 224 schon am oberen Rand
			kartenPruefen(b, h, zahl, " im Kampf", if Hud.klein then 60 else 100)
			for _, s in { "de", "ar", "ru" } do lesen(b, h, zahl, " im Kampf", s) end
		end
		w.AnchorPoint, w.Position, w.Size = ap, po, gr
	end
end
pruefe("Wahl-Karten: Das Bild ist die Hauptsache – mindestens 145 px am PC, 90 px am Handy (während die anderen kämpfen 100 und 60)", #zuKlein == 0, if #zuKlein > 0 then #zuKlein .. " zu klein, z. B. " .. zuKlein[1] else table.concat(groessen, ", "))
pruefe("Wahl-Karten: 3 und 4 nebeneinander bleiben auf allen Größen im Bild, und auf der Karte liegt nichts übereinander", #klemmt == 0, if #klemmt > 0 then #klemmt .. " Fehler, z. B. " .. klemmt[1] else nil)
pruefe("Wahl-Karten: Name und Text aller 50 Fähigkeiten bleiben lesbar, auch lang und in allen Sprachen", #eng == 0, if #eng > 0 then #eng .. " zu eng, z. B. " .. table.concat(eng, ", ", 1, math.min(6, #eng))
	else "kleinste Schrift " .. tostring(lesbar.Titel) .. " / " .. tostring(lesbar.Text) .. ", im Kampf " .. tostring(lesbar[" im KampfTitel"]) .. " / " .. tostring(lesbar[" im KampfText"]))
-- Zusammengefaltet (nur die Überschrift) darf nichts das Fenster wieder aufziehen
do
	fenster(844, 390, true)
	Gui.klWahl(nil)
	Gui.klWahl(karten(1, 4), 20)
	local ap, gr = w.AnchorPoint, w.Size
	w.AnchorPoint = M.Vector2.new(0.5, 1)
	w.Size = M.UDim2.fromOffset(330, 42)
	local f = wahlEck(844, 390)
	pruefe("Wahl-Karten: Ein zusammengefaltetes Fenster bleibt 42 px hoch", f[4] - f[2] == 42, f[4] - f[2])
	w.AnchorPoint, w.Size = ap, gr
	-- Handy gedreht oder Fenster gezogen, während die Karten offen sind
	fenster(1280, 720, false)
	w.Size = M.UDim2.new(0.92, 0, 0, 251)
	w.Size = gr
	local g = Gui.wahlKarten()[1]:FindFirstChild("Bild").Size.X.Offset
	pruefe("Wahl-Karten: Offene Karten ordnen sich neu, wenn sich das Fenster ändert", g >= 145, g)
	M.lauf(0.6)
	local bilder = 0
	for _, k in Gui.wahlKarten() do if k:FindFirstChild("Bild"):FindFirstChild("PerkBild") then bilder += 1 end end
	pruefe("Wahl-Karten: Kurz nach dem Aufgehen hat jede Karte ihr Bild", bilder == 4, bilder)
	Gui.klWahl(nil)
end

-- 2) Eigene Fähigkeiten im Kampf
local text = Gui.eigeneText
local halter = text:FindFirstChild("EigeneBilder")
local function kacheln(): { any }
	local l = {}
	for _, k in halter:GetChildren() do
		if string.sub(k.Name, 1, 6) == "Eigen_" then table.insert(l, k) end
	end
	return l
end
local function haben(zahl: number, stufe: number?): any
	local ups = {}
	for i = 1, zahl do ups[P.LISTE[i * 3 % #P.LISTE + 1].id] = stufe or 1 end
	return ups
end
do
	local liste, nr = kacheln, 0
	Gui.touch = true
	Gui.touchKnoepfe({ feuer = function() end, ziehen = function() end, zielen = function() end, laden = function() end, ducken = function() end, sprint = function() return true end, tafel = function() end, menue = function() end, basis = function() end, nutzen = function() end })
	local fehler, klein, masse = {}, {}, {}
	local KNOEPFE = { "feuer", "zielen", "laden", "ducken", "sprint", "nutzen", "menue", "tafel", "basis" }
	for _, g in GROESSEN do
		local b, h, finger = g[1] :: number, g[2] :: number, g[3] :: boolean
		fenster(b, h, finger)
		local ganz = { 0, 0, b, h }
		local andere: { [string]: Eck } = {}
		for _, n in { "leben", "muni", "band", "feed", "zustand", "hinweis", "banner", "eHinweis", "xp" } do andere[n] = eck(Hud.teile[n], ganz) end
		if finger then for _, n in KNOEPFE do andere[n] = eck(Hud.teile[n], ganz) end end
		for _, n in { "zustand", "hinweis", "banner", "eHinweis" } do -- mittig gesetzter Text: Nur die Mitte ist beschrieben
			local e = andere[n]
			local m, halb = (e[1] + e[3]) / 2, math.min(130, (e[3] - e[1]) / 2)
			e[1], e[3] = m - halb, m + halb
		end
		for _, zahl in { 1, 4, 8, 12 } do
			nr += 1
			Gui.eigeneBilder(nil)
			Gui.eigeneBilder(haben(zahl, 3))
			local wo = b .. "×" .. h .. (if finger then " Finger" else "") .. " (" .. zahl .. "): "
			local te = eck(text, ganz)
			local pad = text:FindFirstChildOfClass("UIPadding")
			local unten = pad and pad.PaddingBottom and pad.PaddingBottom.Offset or 0
			local innen = { te[1], te[2], te[3], te[4] - unten }
			if innen[4] - innen[2] < 26 then table.insert(fehler, wo .. "für die Namen bleiben nur " .. innen[4] - innen[2] .. " px") end
			local he = eck(halter, innen)
			local da: { Eck } = {}
			local l = liste()
			if #l ~= math.min(zahl, 8) then table.insert(fehler, wo .. #l .. " Bilder") end
			for i, k in l do
				local e = eck(k, he)
				if not k.Position then e = { he[1] + (i - 1) * (k.Size.X.Offset + 3), he[2], he[1] + (i - 1) * (k.Size.X.Offset + 3) + k.Size.X.Offset, he[2] + k.Size.Y.Offset } end
				if e[3] - e[1] < (if Hud.klein then 38 else 48) then table.insert(klein, wo .. e[3] - e[1]) end
				if zahl == 4 and i == 1 then table.insert(masse, b .. ": " .. e[3] - e[1]) end
				e = { e[1] - 2, e[2] - 2, e[3] + 3, e[4] + 3 } -- mit Rahmen und Schild der Stufe
				if not drin(e, ganz, 0) then table.insert(fehler, wo .. k.Name .. " ragt hinaus") end
				if e[2] < innen[4] - 0.01 then table.insert(fehler, wo .. k.Name .. " auf den Namen") end
				for n, a in andere do if beruehrt(a, e) then table.insert(fehler, wo .. k.Name .. " auf " .. n) end end
				for _, a in da do if beruehrt({ a[1] + 2, a[2] + 2, a[3] - 3, a[4] - 3 }, e) then table.insert(fehler, wo .. "zwei Bilder übereinander") end end
				table.insert(da, e)
			end
			for n, a in andere do if zahl > 0 and beruehrt(a, { innen[1], innen[2], innen[3], innen[4] }) then table.insert(fehler, wo .. "Namen auf " .. n) end end
		end
	end
	Gui.touch = false
	pruefe("Eigene Fähigkeiten im Kampf: Bilder mindestens 48 px am PC und 38 px am Handy", #klein == 0, if #klein > 0 then klein[1] else table.concat(masse, ", "))
	pruefe("Eigene Fähigkeiten im Kampf: nichts liegt auf Leben, Munition, Knöpfen, Texten oder aufeinander (1, 4, 8 und 12 Fähigkeiten, alle Größen)", #fehler == 0, if #fehler > 0 then #fehler .. " Fehler, z. B. " .. table.concat(fehler, ", ", 1, math.min(6, #fehler)) else nil)
end
do
	fenster(1280, 720, false)
	Gui.eigeneBilder(nil)
	Leistung.stufe = 1
	Gui.eigeneBilder({ hp = 1, dmg = 2 })
	local l = kacheln()
	local alle = #l == 2
	for _, k in l do
		local da = false
		for _, o in k:GetDescendants() do if o.Name == "PerkBild" then da = true end end
		alle = alle and da
	end
	pruefe("Eigene Fähigkeiten: Auch auf „Niedrig“ sind die Bilder da (sie stehen still)", alle, #l)
	Leistung.stufe = 3
	Gui.eigeneBilder(nil)
	Gui.eigeneBilder({ hp = 1, dmg = 2, spd = 1 })
	M.lauf(1)
	local vor = M.zaehler.ViewportFrame
	Gui.eigeneBilder({ hp = 1, dmg = 2, spd = 1, crit = 1 })
	local neue = M.zaehler.ViewportFrame - vor
	vor = M.zaehler.ViewportFrame
	Gui.eigeneBilder({ hp = 2, dmg = 2, spd = 1, crit = 1 })
	Gui.eigeneBilder({ hp = 2, dmg = 2, spd = 1, crit = 1 })
	pruefe("Eigene Fähigkeiten: Kommt eine dazu, wird nur ihr Bild gebaut; eine neue Stufe baut keins (sonst ruckelt es)", neue == 1 and M.zaehler.ViewportFrame == vor, neue .. " und " .. M.zaehler.ViewportFrame - vor)
	local function masse(id: string): (number, boolean, string?)
		local k = halter:FindFirstChild("Eigen_" .. id)
		local kern = k and k:FindFirstChild("Kern")
		if not kern then return 0, false, nil end
		local s, st = kern:FindFirstChildOfClass("UIScale"), kern:FindFirstChild("Stufe")
		return if s then s.Scale else 1, kern:FindFirstChild("Stoss") ~= nil, if st and st.Visible then st.Text else nil
	end
	local Werk, von = holen("client/Werk"), {}
	local plopp = Werk.plopp
	Werk.plopp = function(i: any, sek: number?, ab: number?): any
		table.insert(von, ab or 0.2)
		return plopp(i, sek, ab)
	end
	Gui.eigeneBilder({ hp = 2, dmg = 2, spd = 1, crit = 1, slow = 1 })
	Werk.plopp = plopp
	local _, ring0 = masse("slow")
	M.lauf(1)
	local m1, ring1 = masse("slow")
	-- (in der Nachbildung ist ein Tween sofort am Ziel: Die Größe am Anfang steht in Werk.plopp)
	pruefe("Eigene Fähigkeiten: Eine neue springt groß herein und wirft einen Ring, nach einer Sekunde ist sie ruhig; die anderen bleiben stehen", #von == 1 and von[1] > 1.5 and ring0 and math.abs(m1 - 1) < 0.02 and not ring1, table.concat(von, ", ") .. " → " .. m1)
	local _, _, s1 = masse("hp")
	local _, _, s2 = masse("spd")
	pruefe("Eigene Fähigkeiten: Die Stufe steht ab 2 im Schild", s1 == "2" and s2 == nil, tostring(s1) .. " / " .. tostring(s2))
	Gui.eigeneBilder(nil)
	Gui.eigeneBilder(haben(6))
	local springt = 0
	for _, k in kacheln() do
		local kern = k:FindFirstChild("Kern")
		if not kern or kern:FindFirstChild("Stoss") then springt += 1 end
	end
	pruefe("Eigene Fähigkeiten: Wer mitten ins Match kommt, sieht seine Bilder ohne Feuerwerk", springt == 0, springt)
	Gui.eigeneBilder(nil)
	pruefe("Eigene Fähigkeiten: Nach dem Match sind sie weg und der Text hat wieder seinen ganzen Platz", #kacheln() == 0 and text:FindFirstChildOfClass("UIPadding").PaddingBottom.Offset == 0, #kacheln())
end

-- 3) Die ersten 22 Bilder: genug Teile für Einzelheiten, nicht zu viele fürs Handy, und sie füllen den Kasten
do
	local summe, meist, leer, zuViel, weit = 0, 0, {}, {}, {}
	for i = 1, 22 do
		local id = P.LISTE[i].id
		local kasten = M.inst("Frame", "Kasten")
		local vp = PerkBild.bild(kasten, id)
		local kam = vp.CurrentCamera
		local inv, tan = kam.CFrame:Inverse(), math.tan(math.rad(kam.FieldOfView / 2))
		local x0, x1, y0, y1, zahl = 9, -9, 9, -9, 0
		for _, p in vp:GetDescendants() do
			if not p:IsA("BasePart") then continue end
			zahl += 1
			local c = p.CFrame.Position
			if math.abs(c.X) > 3 or math.abs(c.Y) > 3 then table.insert(weit, id) end
			if (p.Transparency or 0) >= 0.5 then continue end
			local g = p.Size / 2
			for k = 0, 7 do
				local q
				if p.Shape == M.Enum.PartType.Ball then q = c + M.Vector3.new(math.cos(k * math.pi / 4) * g.X, math.sin(k * math.pi / 4) * g.X, 0)
				elseif p.Shape == M.Enum.PartType.Cylinder then q = p.CFrame * M.Vector3.new(if k % 2 == 0 then g.X else -g.X, math.cos(k // 2 * math.pi / 2) * g.Y, math.sin(k // 2 * math.pi / 2) * g.Z)
				else
					local y, z = if k % 4 < 2 then -1 else 1, if k < 4 then -1 else 1
					if p.ClassName == "WedgePart" and y == 1 and z == -1 then continue end
					q = p.CFrame * M.Vector3.new(if k % 2 == 0 then g.X else -g.X, g.Y * y, g.Z * z)
				end
				local s = inv * q
				local x, y = s.X / -s.Z / tan, s.Y / -s.Z / tan
				x0, x1, y0, y1 = math.min(x0, x), math.max(x1, x), math.min(y0, y), math.max(y1, y)
			end
		end
		summe += zahl
		meist = math.max(meist, zahl)
		if zahl > 90 or zahl < 30 then table.insert(zuViel, id .. " " .. zahl) end
		local voll = math.max(x1 - x0, y1 - y0) / 2
		if voll < 0.85 or voll > 0.97 or math.max(-x0, x1, -y0, y1) > 1 then table.insert(leer, string.format("%s %.2f", id, voll)) end
		kasten:Destroy()
	end
	pruefe("Bilder 1–22: jedes füllt 85 bis 97 % seines Kastens und wird nirgends abgeschnitten", #leer == 0, table.concat(leer, ", "))
	pruefe("Bilder 1–22: 30 bis 90 Teile je Bild, im Mittel höchstens 60, alle nah an der Mitte", #zuViel == 0 and summe / 22 <= 60 and #weit == 0, string.format("Mittel %.1f, höchstens %d %s %s", summe / 22, meist, table.concat(zuViel, ", "), table.concat(weit, ", ")))
	local vor = M.zaehler.Part or 0
	local kasten = M.inst("Frame", "Kasten")
	PerkBild.bild(kasten, "hp")
	local eins = (M.zaehler.Part or 0) - vor
	pruefe("Bilder: Ein schon gemaltes Bild wird kopiert statt neu gerechnet", eins <= 90 and kasten:FindFirstChild("PerkBild") ~= nil, eins)
end
-- Klares Glas wie auf dem iPhone (Wunsch vom 24.12.): kein Grau hinter der Wahl
do (function()
	local GuiK, GlasK, P = holen("client/Gui"), holen("client/Glas"), holen("shared/PerkDaten")
	local w = GuiK.wahlFenster
	local l = {}
	for i = 1, 4 do
		local p = P.LISTE[i]
		l[i] = { id = p.id, n = p.n, d = p.d, farbe = P.SELTEN[p.r].farbe, selten = P.SELTEN[p.r].n, stufe = 1, max = p.max }
	end
	local menuVor, schauVor = GuiK.menuOffen, GlasK.schau
	GuiK.menuOffen = false
	GlasK.schau = false
	GlasK.unscharf("menue", false)
	w.AnchorPoint = M.Vector2.new(0.5, 0.5)
	GuiK.klWahl(nil)
	local HudK = holen("client/Hud")
	if not HudK.teile.feuer then
		local nichts = function() end
		GuiK.touchKnoepfe({ feuer = nichts, ziehen = nichts, zielen = nichts, laden = nichts, ducken = nichts, sprint = function() return true end, tafel = nichts, menue = nichts, basis = nichts, nutzen = nichts })
		GuiK.touch = false
	end
	local function tasten(): number
		local n = 0
		for _, x in { "feuer", "zielen", "laden", "ducken", "sprint", "tafel" } do if HudK.teile[x].Visible then n += 1 end end
		return n
	end
	local t0 = tasten()
	local vor = GlasK.unscharfAn
	GuiK.klWahl(l, 14)
	M.lauf(0.3)
	local mitte, t1 = GlasK.unscharfAn, tasten()
	local dicht: { string } = {}
	local function hell(c: any): number return math.min(c.R, c.G, c.B) end
	if w.BackgroundTransparency < 0.8 or hell(w.BackgroundColor3) < 0.9 then table.insert(dicht, "Fenster " .. w.BackgroundTransparency) end
	for _, k in GuiK.wahlKarten() do
		if k.BackgroundTransparency < 0.88 or hell(k.BackgroundColor3) < 0.9 then table.insert(dicht, "Karte " .. k.BackgroundTransparency) end
		if k.Buehne.BackgroundTransparency < 0.55 then table.insert(dicht, "Bild " .. k.Buehne.BackgroundTransparency) end
		for _, n in { "Selten", "Titel", "Text", "Stufe" } do
			local s: any = k:FindFirstChild(n)
			local u: any = s and s:FindFirstChildOfClass("UIStroke")
			if not u or u.Thickness < 1.5 or u.Transparency > 0.2 or math.max(u.Color.R, u.Color.G, u.Color.B) > 0.1 or u.ApplyStrokeMode ~= M.Enum.ApplyStrokeMode.Contextual then
				table.insert(dicht, n .. " ohne kräftigen dunklen Umriss")
			end
			if s and s.Font ~= M.Enum.Font.GothamBold then table.insert(dicht, n .. " nicht fett") end
		end
	end
	w.AnchorPoint = M.Vector2.new(0.5, 1)
	local unten = GlasK.unscharfAn
	w.AnchorPoint = M.Vector2.new(0.5, 0.5)
	GuiK.klWahl(nil)
	local danach, t2 = GlasK.unscharfAn, tasten()
	GuiK.menuOffen, GlasK.schau = menuVor, schauVor
	pruefe("Wahl-Karten: Am Handy scheinen Feuer, Zielen, Laden, Ducken, Sprint und Tafel nicht durch das Glas, danach sind alle sechs wieder da", t0 == 6 and t1 == 0 and t2 == 6, t0 .. ", " .. t1 .. ", " .. t2)
	pruefe("Wahl-Karten: klares, helles Glas – Fenster mindestens 80 %, Karten 88 %, Bildgrund 55 % durchsichtig, jede Schrift fett und mit kräftigem dunklem Umriss", #dicht == 0, table.concat(dicht, ", ", 1, math.min(5, #dicht)))
	pruefe("Wahl-Karten: Das Spiel dahinter ist nur weich, wenn das Fenster in der Mitte steht; kämpfen die anderen noch, bleibt es scharf", not vor and mitte and not unten and not danach,
		string.format("vorher %s, Mitte %s, unten %s, danach %s", tostring(vor), tostring(mitte), tostring(unten), tostring(danach)))
end)() end
print(if ok then "faehigkeiten: alle " .. n .. " Prüfungen bestanden" else "faehigkeiten: FEHLER")
if not ok then error("faehigkeiten: nicht alle Prüfungen bestanden", 0) end
