-- ===== Raketenkrieg: das Basis-Menü =====
-- LAUF: pc (Maus und Controller), handy (Finger), alle („Alle gegen alle“). Gespielt wird über den echten Server; die Klicks gehen auf die echten Knöpfe.
-- Läuft auch gegen den alten Stand (PROJEKT=…): Dort fehlen „Empfohlen“ und das große Feld, die Prüfungen dazu werden rot, nichts bricht ab.
local FINGER = LAUF ~= "pc"
M.studio = true
do
	local u = game:GetService("UserInputService")
	u._p.TouchEnabled, u._p.MouseEnabled, u._p.KeyboardEnabled = FINGER, not FINGER, not FINGER
end
local kamera = M.workspace.CurrentCamera
kamera.ViewportSize = if FINGER then M.Vector2.new(844, 390) else M.Vector2.new(1280, 720)
workspace:SetAttribute("TestModus", "rk")
workspace:SetAttribute("TestKarte", 2)
workspace:SetAttribute("PauseStart", 4)
if LAUF == "alle" then
	local RW = holen("server/Rundenregeln")
	local beginn = RW.beginn
	RW.beginn = function(modus: string, w: any, privat: any) return beginn(modus, { rkArt = "alle" }, privat) end
end
local stand: any = nil
local gesendet: { any } = {}
local halt = false -- true: Ein Kauf wird nur mitgeschrieben, der Server erfährt nichts davon
do
	local alt = M.meta.METH.FireClient
	M.meta.METH.FireClient = function(self: any, sp: any, a: any, ...)
		if self.Name == "Stand" and sp.UserId == 1001 then stand = a end
		return alt(self, sp, a, ...)
	end
	local raus = M.meta.METH.FireServer
	M.meta.METH.FireServer = function(self: any, art: any, a: any, b: any, ...)
		if self.Name == "Aktion" and (art == "rkKauf" or art == "mehr") then
			table.insert(gesendet, { art = art, a = a, b = b })
			if halt then return end
		end
		return raus(self, art, a, b, ...)
	end
end
skript("server/Main", sv)
local ich = M.spieler("Tester", 1001, true)
game:GetService("Players").PlayerAdded:Fire(ich)
M.lauf(1)
local Kampf, Karten, RKs, Kauf = holen("server/Kampf"), holen("server/Karten"), holen("server/Raketen"), holen("server/RkKauf")
M.karte = function() return Karten.ordner end
for _, s in holen("shared/Fortschritt").SCHRITTE do holen("server/Spielstand").von(ich).ew[s.id] = true end
skript("client/Main", cl)
if FINGER then
	local tg, j = M.inst("ScreenGui", "TouchGui"), M.inst("ImageButton", "JumpButton")
	j.Size, j.Position = M.UDim2.fromOffset(70, 70), M.UDim2.new(1, -95, 1, -90)
	j._p.AbsoluteSize = M.Vector2.new(70, 70)
	tg.Parent = ich.PlayerGui
	j.Parent = tg
end
local Gui, Hud, BM = holen("client/Gui"), holen("client/Hud"), holen("client/Basismenue")
local RD, R, X, Wa, Sprache = holen("shared/RaketenDaten"), holen("shared/Regeln"), holen("shared/RkZusatz"), holen("shared/RkWaren"), holen("shared/Sprache")
local KC = M.Enum.KeyCode
local pg: any = ich.PlayerGui
local function lauf(sek: number)
	local bis = M.jetzt() + sek
	repeat
		for _, k in Kampf.liste do
			if k.bot then k.stunBis = 1e9 end -- Die Bots schauen zu: Hier geht es nur um das Menü
			if k.spieler then
				k.stillSek = 0
				if k.lebt then k.hp, k.schutzBis = k.maxHp, os.clock() + 1 end
			end
		end
		M.lauf(0.05)
	until M.jetzt() >= bis
end
do
	local bis = M.jetzt() + 60
	while not (stand and stand.phase == "spiel" and stand.modus == "rk") and M.jetzt() < bis do lauf(0.1) end
end
lauf(11)
local ichK = Kampf.von(ich)
local meine = RKs.seiten[ichK.team + 1]
local function teil(name: string): any return pg:FindFirstChild(name, true) end
local feld = teil("Basismenue")
local function text(l: { any }, n: number?): string -- jeder Mangel einmal
	local da, m = {}, {}
	for _, x in l do
		local k = string.gsub(tostring(x), "^%d+ [^:]+: ", "")
		if not da[k] then
			da[k] = true
			table.insert(m, x)
		end
	end
	return if #m == 0 then "nichts" else #m .. ": " .. table.concat(m, "; ", 1, math.min(#m, n or 8))
end

-- ---------- Hilfen ----------
local NEU = feld:FindFirstChild("Auswahl") ~= nil
local function klick(b: any) b.Activated:Fire() end
local function abteil(a: number): any return feld:FindFirstChild("Abteil" .. a) end
local function kachel(a: number, i: number): any return abteil(a) and abteil(a):FindFirstChild("Zeile" .. i) end
local function rollen(a: number): any return abteil(a) end
local function geld(n: number)
	ichK.schrott = n
	lauf(1.1)
end
-- Echte Breite der Schrift (Montserrat, so sieht Roblox’ Gotham aus), in Tausendsteln der Schriftgröße
local BREIT: { [string]: { [number]: number } } = {}
do
	local Z = "ABCDEFGHIJKLMNOPQRSTUVWXYZÄÖÜabcdefghijklmnopqrstuvwxyzäöüß0123456789 .,:;!?-–+/%()„“×"
	local W = {
		GothamBold = "628 628 601 678 550 524 632 663 269 444 607 495 783 663 692 600 692 603 523 507 646 612 954 586 555 550 628 692 646 506 566 485 568 518 317 574 567 247 252 541 247 861 567 537 566 566 354 436 357 564 491 769 488 491 445 506 537 564 568 557 322 484 486 565 488 523 509 541 523 232 215 215 215 215 237 483 317 410 491 322 719 293 294 409 409 491",
		GothamMedium = "600 621 593 678 550 521 633 666 254 421 590 487 783 666 689 592 689 596 509 482 649 584 924 552 531 539 600 689 649 491 559 468 559 502 290 566 559 229 233 505 229 867 559 521 559 559 336 411 340 555 459 737 453 459 427 491 521 555 555 547 304 471 469 549 471 506 491 528 506 221 186 186 186 186 220 470 314 410 477 289 692 276 277 341 341 477",
	}
	for name, w in W do
		local l, t = string.split(w, " "), {}
		local i = 0
		for _, c in utf8.codes(Z) do
			i += 1
			t[c] = tonumber(l[i])
		end
		BREIT[name] = t
	end
end
local function breite(font: string, s: string): number
	local t, n = BREIT[font] or BREIT.GothamBold, 0
	for _, c in utf8.codes(s) do n += t[c] or 600 end
	return n / 1000
end
-- Mit welcher Schriftgröße steht der Text da? (TextScaled: so groß, dass er in seinen Kasten passt) – zweitens: passt er überhaupt?
local function schrift(l: any): (number, boolean)
	local b, h = l.AbsoluteSize.X, l.AbsoluteSize.Y
	local font = string.match(tostring(l.Font), "([%w]+)$") or "GothamBold"
	local grenze = l:FindFirstChildOfClass("UITextSizeConstraint")
	local g = if l.TextScaled then math.min(if grenze then grenze.MaxTextSize else 100, h) else l.TextSize
	while true do
		local zeilen, x, lang = 1, 0, 0
		for w in string.gmatch(l.Text, "%S+") do
			local wb = breite(font, w) * g
			if x > 0 and x + breite(font, " ") * g + wb > b + 0.5 then zeilen, x = zeilen + 1, wb else x += (if x > 0 then breite(font, " ") * g else 0) + wb end
			lang = math.max(lang, x)
		end
		if lang <= b + 0.5 and zeilen * g <= h + 1 then return g, true end
		if not l.TextScaled then return g, l.TextTruncate == M.Enum.TextTruncate.AtEnd end
		if g <= (if grenze then grenze.MinTextSize else 1) then return g, false end
		g -= 0.5
	end
end
local function sichtbar(o: any): boolean
	while o and o ~= pg do
		if o:IsA("GuiObject") and not o.Visible then return false end
		o = o.Parent
	end
	return true
end
-- Alles im Menü, was man sieht
local function teile(): { any }
	local l = {}
	for _, o in feld:GetDescendants() do
		if o:IsA("GuiObject") and sichtbar(o) then table.insert(l, o) end
	end
	return l
end
local ABTEILE_ALLE = if NEU then { 6, 1, 2, 3, 4, 5 } else { 1, 2, 3, 4, 5 }

-- ---------- Platz, Schrift, Tippflächen in einem offenen Abteil ----------
local maengel: { [string]: { string } } = { raus = {}, ueber = {}, klein = {}, tipp = {}, knopf = {} }
local function ansehen(wo: string)
	local p, q = feld.AbsolutePosition, feld.AbsoluteSize
	local v = kamera.ViewportSize
	if p.X < 0 or p.Y < 0 or p.X + q.X > v.X or p.Y + q.Y > v.Y then table.insert(maengel.raus, wo .. ": das Fenster selbst") end
	for name, o in Hud.teile do -- Knöpfe und Anzeigen daneben
		if type(o) ~= "table" or not o.AbsolutePosition or not table.find({ "band", "leben", "muni", "feed", "xp", "feuer", "zielen", "laden", "ducken", "sprint", "nutzen", "kommando", "basis", "tafel", "menue" }, name) then continue end
		if o.Visible == false or (not FINGER and o:FindFirstChild("Symbol") and name ~= "kommando") then continue end
		local a, b = o.AbsolutePosition, o.AbsoluteSize
		if b.X > 0 and b.Y > 0 and p.X < a.X + b.X and a.X < p.X + q.X and p.Y < a.Y + b.Y and a.Y < p.Y + q.Y then table.insert(maengel.ueber, wo .. ": Fenster auf " .. name) end
	end
	M.genau = true
	for _, o in teile() do
		local a, b = o.AbsolutePosition, o.AbsoluteSize
		local in3D = false
		local e, roll = o.Parent, nil
		while e and e ~= feld do
			if e.ClassName == "ViewportFrame" or e.Name == "Symbol" then in3D = true end
			if e.ClassName == "ScrollingFrame" then roll = e end
			e = e.Parent
		end
		if in3D then continue end
		local wer = wo .. ": " .. o.Name .. (if (o:IsA("TextLabel")) then " „" .. o.Text .. "“" else "")
		if roll then -- in der Liste: nichts ragt zur Seite oder unter das Ende hinaus
			local r, s = roll.AbsolutePosition, roll.AbsoluteSize
			if a.X < r.X - 0.5 or a.X + b.X > r.X + s.X + 0.5 or a.Y + b.Y > r.Y - roll.CanvasPosition.Y + roll.CanvasSize.Y.Offset + 1 then table.insert(maengel.raus, wer) end
		elseif a.X < p.X - 0.5 or a.Y < p.Y - 3.5 or a.X + b.X > p.X + q.X + 0.5 or a.Y + b.Y > p.Y + q.Y + 0.5 then table.insert(maengel.raus, wer) end
		if (o:IsA("TextLabel") or o:IsA("TextButton")) and o.Text ~= "" then
			local g, passt = schrift(o)
			if g < 11 or not passt then table.insert(maengel.klein, string.format("%s %.1f%s", wer, g, if passt then "" else " passt nicht")) end
		end
		if o:IsA("TextButton") and FINGER and (b.X < 44 or b.Y < 44) then table.insert(maengel.tipp, string.format("%s %.0fx%.0f", wer, b.X, b.Y)) end
	end
	M.genau = false
	for _, m in Anzeige.maengel(pg) do -- Text auf Text, Text auf Knopf (ganze Anzeige)
		if not string.find(m, "BASIS", 1, true) then table.insert(maengel.ueber, wo .. ": " .. m) end
	end
end
local function ganzZuSehen(a: number): (number, number)
	local roll = rollen(a)
	local n, da = 0, 0
	for _, z in roll:GetChildren() do
		if not string.match(z.Name, "^Zeile%d+$") or not z.Visible then continue end
		n += 1
		local y = z.AbsolutePosition.Y - roll.AbsolutePosition.Y
		if y >= -0.5 and y + z.AbsoluteSize.Y <= roll.AbsoluteSize.Y + 0.5 then da += 1 end
	end
	return da, n
end
local function worte(a: number): number -- je Kachel
	local n, w = 0, 0
	for _, z in rollen(a):GetChildren() do
		if not string.match(z.Name, "^Zeile%d+$") or not z.Visible then continue end
		n += 1
		for _, o in z:GetDescendants() do
			if o:IsA("TextLabel") and sichtbar(o) and o.Name ~= "Taste" then
				for _ in string.gmatch(o.Text, "%S+") do w += 1 end
			end
		end
	end
	return w / math.max(1, n)
end
-- Ein Kauf über die Knöpfe: öffnen (Abteil b war zuletzt offen), Klicks zählen. Zurück: Klicks, was der Server gehört hätte
local function kaufweg(a: number, i: number, aus: boolean): (number, any)
	local n = 0
	local function druecken(b: any): boolean
		if not b or not sichtbar(b) then return false end
		n += 1
		klick(b)
		return true
	end
	table.clear(gesendet)
	if BM.abteil ~= a then druecken(feld:FindFirstChild("Reiter" .. a)) end
	lauf(0.35)
	local z = kachel(a, i)
	if NEU then
		if BM.wahl ~= i then druecken(z) end
		local A = feld.Auswahl
		if not druecken(if aus then A:FindFirstChild("Ausbauen") else A:FindFirstChild("Kaufen")) then return n, nil end
	else
		druecken(z and z:FindFirstChild(if aus then "Ausbauen" else "Kaufen"))
	end
	return n, gesendet[#gesendet]
end

local function preisText(o: any): string return if o and o:FindFirstChild("Schrott") and o.Schrott.Visible then o.Schrott.Zahl.Text else "" end

-- ===================================================== Team gegen Team =====================================================
if LAUF ~= "alle" then
	local wer = if FINGER then "Handy" else "PC"
	-- ---------- Empfohlen ----------
	BM.zeigen(false)
	geld(640)
	BM.zeigen(true)
	lauf(0.3)
	local raete = if NEU then BM.ABTEILE[6].zeilen else {}
	local ids = {}
	for _, z in raete do table.insert(ids, z.id) end
	pruefe(wer .. ": Das Menü geht mit „Empfohlen“ auf, darin höchstens vier Käufe", NEU and BM.abteil == 6 and #raete >= 3 and #raete <= 4, table.concat(ids, ", "))
	pruefe(wer .. ": Leere Basis, genug Schrott: Luftabwehr, Turm, Schrottpresse und die stärkste bezahlbare Rakete", table.find(ids, "flak") ~= nil and table.find(ids, "tur") ~= nil and table.find(ids, "mine") ~= nil and raete[4] ~= nil and raete[4].nr ~= nil and raete[4].preis <= 660 and raete[4].preis >= 500, table.concat(ids, ", "))
	halt = true
	-- Klicks bis zum Kauf: gleich nach dem Öffnen und wenn zuletzt ein anderes Abteil offen war
	local meist, falsch = 0, {}
	for _, zuletzt in { 6, 3 } do
		for i = 1, math.max(1, #raete) do
			BM.zeigen(false)
			if NEU then BM.zeigen(true, zuletzt) end
			BM.zeigen(false)
			lauf(0.3)
			BM.zeigen(true)
			lauf(0.3)
			table.clear(gesendet)
			local n = 0
			if NEU and BM.abteil ~= 6 then
				klick(feld.Reiter6)
				n += 1
				lauf(0.3)
			end
			local z = if NEU then BM.ABTEILE[6].zeilen[i] else nil
			local b = z and kachel(6, i) and kachel(6, i):FindFirstChild("Sofort")
			if b and sichtbar(b) then
				klick(b)
				n += 1
			end
			meist = math.max(meist, n)
			if not z or #gesendet ~= 1 or gesendet[1].a ~= z.was then table.insert(falsch, tostring(z and z.name)) end
		end
	end
	pruefe(wer .. ": Jede Empfehlung ist nach dem Öffnen mit höchstens 2 Klicks gekauft", NEU and #falsch == 0 and meist >= 1 and meist <= 2, "höchstens " .. meist .. " Klicks; falsch " .. text(falsch))
	if NEU then
		BM.zeigen(false)
		BM.zeigen(true, 6)
		lauf(0.3)
		table.clear(gesendet)
		klick(feld.Auswahl.Kaufen)
	end
	pruefe(wer .. ": Die erste Empfehlung ist schon gewählt: ein Klick auf den großen Knopf", NEU and #gesendet == 1 and gesendet[1].a == BM.ABTEILE[6].zeilen[1].was)

	-- ---------- Nichts geht verloren ----------
	meine.hp = 3000 -- damit auch die Reparatur etwas zu tun hat
	geld(99999)
	local soll: { [number]: { id: string, preis: number } } = {}
	for i, Rk in RD.RAKETEN do if not Rk.rb and not Rk.ware then soll[4 + i] = { id = Rk.id, preis = Rk.p } end end
	for i, W in RD.BAUWERKE do if not W.ware then soll[if i == X.STOER then X.KAUF.stoer else i - 1] = { id = W.id, preis = W.p } end end
	for i, q in Wa.LISTE do soll[Wa.KAUF + i] = { id = q.id, preis = q.p[1] } end
	soll[X.KAUF.netz] = { id = "netz", preis = X.NETZ.p }
	for i, V in R.RK_VERB do soll[23 + i] = { id = V.id, preis = V.p } end
	local anzahl = 0
	for _ in soll do anzahl += 1 end
	local da, klicks, fehlt, preise, bilder = 0, 0, {}, {}, 0
	BM.zeigen(true, 1)
	lauf(0.6)
	for a = 1, 5 do
		for i, z in BM.ABTEILE[a].zeilen do
			if z.kom then continue end
			local vor = BM.abteil
			local n, g = kaufweg(a, i, false)
			if BM.abteil == vor then klicks = math.max(klicks, n) end
			local s = soll[z.was]
			if g and g.art == "rkKauf" and g.a == z.was and s and s.id == z.id then da += 1 else table.insert(fehlt, z.name) end
			local p = if NEU then preisText(feld.Auswahl.Kaufen) else preisText(kachel(a, i).Kaufen)
			local auf = stand.mehr.preise and stand.mehr.preise[tostring(z.was)] or (s and s.preis)
			if p ~= Hud.zahl(auf) then table.insert(preise, z.name .. " " .. p .. " statt " .. tostring(auf)) end
			soll[z.was] = nil
			if not BM.offen then BM.zeigen(true, a) end
		end
	end
	for _, s in soll do table.insert(fehlt, s.id) end
	pruefe(wer .. ": Jede Ware ist über die Knöpfe zu kaufen, mit ihrer alten Kauf-Nummer", da == anzahl and #fehlt == 0, da .. " von " .. anzahl .. ", höchstens " .. klicks .. " Klicks im offenen Abteil; fehlt " .. text(fehlt))
	pruefe(wer .. ": Am Knopf steht der Preis des Servers", #preise == 0, text(preise))
	-- Kommandos
	local kom = {}
	for i, z in BM.ABTEILE[5].zeilen do
		if z.kom then
			local _, g = kaufweg(5, i, false)
			if g and g.art == "mehr" and g.a == "komWahl" then kom[g.b] = true end
		end
	end
	pruefe(wer .. ": Die drei Kommandos sind wählbar", kom[1] and kom[2] and kom[3])

	-- ---------- Ausbauen: erst wenn etwas dasteht ----------
	halt = false
	local function bestellen(id: string, mal: number, aus: number)
		for a = 1, 5 do
			for i, z in BM.ABTEILE[a].zeilen do
				if z.id ~= id then continue end
				for n = 1, mal + aus do
					ichK.schrott = 99999
					BM.zeigen(true, a)
					BM.wahl = i
					lauf(0.3)
					BM.kaufen(i, n > mal)
					lauf(0.5)
				end
			end
		end
	end
	local davor = if NEU then feld.Auswahl.Ausbauen else nil
	BM.zeigen(true, 3)
	if NEU then BM.waehlen(1) end
	local leerWeg = davor ~= nil and not davor.Visible
	bestellen("flak", 2, 2) -- steht ganz und ist fertig
	bestellen("radar", 1, 1)
	bestellen("stoer", 1, 0)
	bestellen("schnellflak", 1, 0)
	bestellen("mauer", 1, 2)
	bestellen("lenk", 1, 0)
	bestellen("tur", 1, 0)
	geld(99999)
	halt = true
	local aus, ausFalsch = 0, {}
	for a = 1, 5 do
		for i, z in BM.ABTEILE[a].zeilen do
			if not z.aus then continue end
			local w = if z.ware then stand.mehr.kauf.waren[z.ware] else nil
			local grund = if w then w[4] else stand.rk.warum[tostring(z.aus)]
			local _, g = kaufweg(a, i, true)
			if grund == "" then
				if g and g.a == z.aus then aus += 1 else table.insert(ausFalsch, z.name .. " geht nicht") end
			elseif NEU and g then table.insert(ausFalsch, z.name .. " bietet Ausbau an: " .. tostring(grund)) end
			if not BM.offen then BM.zeigen(true, a) end
		end
	end
	pruefe(wer .. ": „Zu Stufe …“ gibt es genau dort, wo es geht, und es schickt die richtige Nummer", leerWeg and aus >= 7 and #ausFalsch == 0, aus .. " Ausbauten; falsch " .. text(ausFalsch))

	-- ---------- Ordnung ----------
	BM.zeigen(false)
	geld(330)
	BM.zeigen(true, 3)
	lauf(0.4)
	local reihen: { any } = {}
	for i, z in BM.ABTEILE[3].zeilen do
		local f = kachel(3, i)
		local w = if z.ware then stand.mehr.kauf.waren[z.ware] else nil
		local g1 = if w then w[3] else stand.rk.warum[tostring(z.was)]
		local g2 = if w then w[4] elseif z.aus then stand.rk.warum[tostring(z.aus)] else "aus"
		local fertig = z.id == "flak" or z.id == "stoer"
		table.insert(reihen, { y = f.AbsolutePosition.Y * 1000 + f.AbsolutePosition.X, r = if fertig then 3 elseif g1 == "" or g2 == "" then 1 else 2, name = z.name, f = f })
	end
	table.sort(reihen, function(p, q) return p.y < q.y end)
	local sortiert, zahlen = true, { 0, 0, 0 }
	local folge = {}
	for n, r in reihen do
		if n > 1 and r.r < reihen[n - 1].r then sortiert = false end
		zahlen[r.r] += 1
		table.insert(folge, r.r)
	end
	pruefe(wer .. ": Was geht, steht vorn, was nicht geht, dahinter, Fertiges am Ende", sortiert and zahlen[1] > 1 and zahlen[2] > 1 and zahlen[3] == 2, table.concat(folge, " "))
	local zu, matt, hell = true, true, 0
	for _, r in reihen do
		if r.r == 3 and (r.f.AbsoluteSize.X > 50 or (r.f:FindFirstChild("Titel") and r.f.Titel.Visible)) then zu = false end
		if r.r == 1 and r.f.BackgroundTransparency > hell then hell = r.f.BackgroundTransparency end
	end
	for _, r in reihen do -- was gerade nicht geht, ist blasser als alles, was geht
		if r.r == 2 and r.f.BackgroundTransparency < hell + 0.09 then matt = false end
	end
	pruefe(wer .. ": Fertiges ist zu kleinen Bildern zusammengefasst, nicht Kaufbares ist gedimmt", NEU and zu and matt and abteil(3).Fertig.Visible)
	local vorher = {}
	for _, r in reihen do vorher[r.f] = r.f.Position end
	geld(600)
	lauf(1)
	local sprung = 0
	for f, p in vorher do if f.Position ~= p then sprung += 1 end end
	pruefe(wer .. ": Mehr Schrott bei offenem Menü: Keine Kachel springt weg", sprung == 0, sprung .. " verschoben")

	-- ---------- Merken ----------
	if NEU then
		BM.zeigen(true, 2)
		BM.waehlen(5)
		BM.zeigen(true, 4)
		BM.waehlen(3)
		BM.zeigen(false)
	else
		BM.zeigen(true, 2)
		BM.wahl = 5
		BM.zeigen(true, 4)
		BM.wahl = 3
		BM.zeigen(false)
	end
	lauf(1.2)
	BM.zeigen(true)
	local a1, w1 = BM.abteil, BM.wahl
	BM.zeigen(true, 2)
	pruefe(wer .. ": Abteil und Auswahl sind beim nächsten Öffnen dieselben", a1 == 4 and w1 == 3 and BM.wahl == 5, a1 .. "/" .. w1 .. ", zurück in Verteidigung: " .. BM.wahl)

	-- ---------- Der Grund steht auf dem Knopf ----------
	geld(10)
	BM.zeigen(true, 2)
	if NEU then BM.waehlen(7) end
	lauf(0.3)
	local tun = if NEU then feld.Auswahl.Kaufen.Tun.Text else ""
	pruefe(wer .. ": Zu wenig Schrott: Auf dem großen Knopf steht, wie viel fehlt", string.find(tun, "^Es fehlen 1[234]%d$") ~= nil, tun) -- (150 minus 10 und was inzwischen dazukam: 5 je Sekunde, aufgelesener Schrott)
	meine.hp, meine.rep = 3000, 25
	lauf(1.2)
	BM.zeigen(true, 4)
	local iRep = 0
	for i, z in BM.ABTEILE[4].zeilen do if z.id == "rep" then iRep = i end end
	if NEU then BM.waehlen(iRep) end
	lauf(0.2)
	pruefe(wer .. ": Sperrzeit: Die Kachel zählt, der Satz sagt es auch", NEU and string.match(kachel(4, iRep).Lage.Text, "^2%d s$") ~= nil and string.find(feld.Auswahl.Wirkung.Text, "wieder in 2%d s") ~= nil, NEU and feld.Auswahl.Wirkung.Text)
	meine.rep = 0

	-- ---------- Die Empfehlung folgt der Lage ----------
	local function raten(hp: number, schrott: number): { string }
		BM.zeigen(false)
		meine.hp = hp
		geld(schrott)
		BM.zeigen(true, if NEU then 6 else 1)
		lauf(0.3)
		local l = {}
		for i, z in if NEU then BM.ABTEILE[6].zeilen else {} do table.insert(l, z.id .. (if BM.rat[i].aus then "+" else "")) end
		return l
	end
	local l1 = raten(3000, 2000)
	pruefe(wer .. ": Kern beschädigt: Reparatur steht ganz vorn; Luftabwehr und Turm sind da und fehlen in der Liste", l1[1] == "rep" and not table.find(l1, "flak") and not table.find(l1, "tur"), table.concat(l1, ", "))
	local l2 = raten(7500, 700)
	pruefe(wer .. ": Kern heil: keine Reparatur, dafür Schrottpresse und Rakete", #l2 > 0 and not table.find(l2, "rep") and table.find(l2, "mine") ~= nil, table.concat(l2, ", "))
	local l3 = raten(7500, 20)
	pruefe(wer .. ": Ohne Schrott bleibt die Liste voll und sagt, wie viel fehlt", #l3 >= 3 and string.find(feld.Auswahl.Kaufen.Tun.Text, "Es fehlen", 1, true) ~= nil, table.concat(l3, ", "))
	if NEU then -- ein Rat ist erledigt, an seine Stelle rückt ein anderer: Wer dort gerade drückt, kauft nicht aus Versehen den
		raten(7500, 5000)
		halt = false
		local i = table.find(BM.ABTEILE[6].zeilen, (function() for _, z in BM.ABTEILE[6].zeilen do if z.id == "mine" then return z end end return nil end)()) or 1
		local andere = {}
		for n, z in BM.ABTEILE[6].zeilen do if n ~= i then andere[n] = z end end
		klick(kachel(6, i).Sofort)
		local bis = M.jetzt() + 3
		while BM.ABTEILE[6].zeilen[i] and BM.ABTEILE[6].zeilen[i].id == "mine" and not BM.rat[i].aus and M.jetzt() < bis do M.lauf(0.05) end
		table.clear(gesendet)
		klick(kachel(6, i).Sofort)
		local still = #gesendet == 0
		local gleich = true
		for n, z in andere do if BM.ABTEILE[6].zeilen[n] ~= z then gleich = false end end
		pruefe(wer .. ": Erledigter Rat: Nur sein Platz ändert sich, und ein Klick im selben Augenblick kauft nichts Falsches", still and gleich and BM.ABTEILE[6].zeilen[i].id ~= "mine" or (still and gleich and BM.rat[i].aus), BM.ABTEILE[6].zeilen[i].id)
		halt = true
	else pruefe(wer .. ": Erledigter Rat", false, "kein „Empfohlen“") end

	-- ---------- Platz, Schrift, Tippflächen ----------
	local sicht: { string } = {}
	local genug = true
	for _, g in if FINGER then { { 844, 390, 6, 6 }, { 667, 375, 4, 3 } } else { { 1280, 720, 12, 6 } } do
		BM.zeigen(false)
		kamera.ViewportSize = M.Vector2.new(g[1], g[2])
		Gui.anordnen()
		for _, lage in { "voll", "leer" } do -- viel zu kaufen, fast nichts zu kaufen
			geld(if lage == "voll" then 640 else 60)
			for _, a in ABTEILE_ALLE do
				BM.zeigen(true, a)
				lauf(0.7)
				ansehen(g[1] .. " Abteil " .. a)
				local d, n = ganzZuSehen(a)
				if lage == "voll" then
					table.insert(sicht, string.format("%s%d/%d", if a == ABTEILE_ALLE[1] then g[1] .. ": " else "", d, n))
					if a ~= 6 and d < math.min(n, if a == 1 then g[3] else g[4]) then genug = false end
				end
				if NEU then -- jede Ware einmal ins große Feld
					for i in BM.ABTEILE[a].zeilen do
						BM.waehlen(i)
						ansehen(g[1] .. " " .. BM.ABTEILE[a].zeilen[i].name)
					end
				end
			end
		end
	end
	if not FINGER then -- kleines Fenster (in echtem Roblox gesehen: „Rocket defense“ stand dort halb so groß wie „Turret“)
		BM.zeigen(false)
		kamera.ViewportSize = M.Vector2.new(797, 483)
		Gui.anordnen()
		geld(2000)
		BM.zeigen(true, 6)
		lauf(0.7)
		M.genau = true
		local winzig: { string } = {}
		for i = 1, 4 do
			local z = kachel(6, i)
			local g, passt = schrift(z.Titel)
			if g < 10 or not passt then table.insert(winzig, string.format("%s %.1f", z.Titel.Text, g)) end
		end
		M.genau = false
		pruefe(wer .. ": Kleines Fenster: Alle vier Namen in „Empfohlen“ sind mindestens 10 Punkte groß", #winzig == 0, text(winzig))
		BM.zeigen(false)
		kamera.ViewportSize = M.Vector2.new(1280, 720)
		Gui.anordnen()
	end
	pruefe(wer .. ": Ohne Rollen ganz zu sehen: am PC 12 Raketen, am Handy 6 und 4", genug, table.concat(sicht, " "))
	pruefe(wer .. ": Nichts ragt aus dem Fenster oder aus der Liste", #maengel.raus == 0, text(maengel.raus))
	pruefe(wer .. ": Nichts liegt übereinander, auch nicht auf Knöpfen, Leben und Munition", #maengel.ueber == 0, text(maengel.ueber))
	pruefe(wer .. ": Kein Text im Menü ist kleiner als 11 Punkt", #maengel.klein == 0, text(maengel.klein))
	if FINGER then pruefe("Handy: Jede Tippfläche ist mindestens 44 × 44 Punkte groß", #maengel.tipp == 0, text(maengel.tipp)) end
	local meistWorte, w = 0, {}
	for a = 1, 5 do
		BM.zeigen(true, a)
		lauf(0.2)
		local n = worte(a)
		meistWorte = math.max(meistWorte, n)
		table.insert(w, string.format("%.1f", n))
	end
	pruefe(wer .. ": Kurze Kacheln: im Schnitt höchstens 5 Wörter und Zahlen", meistWorte <= 5, table.concat(w, " / "))
	if FINGER then pruefe("Handy: Das Fadenkreuz scheint nicht durch das offene Menü", feld.AbsolutePosition.X + feld.AbsoluteSize.X < kamera.ViewportSize.X / 2 - 12 or not Gui.kreuz.Visible) end
	BM.zeigen(false)
	lauf(0.3)

	-- ---------- Auf und zu sammelt nichts ----------
	local function zaehlen(): number return #feld:GetDescendants() end
	for _ = 1, 2 do for _, a in ABTEILE_ALLE do BM.zeigen(true, a) lauf(1) end BM.zeigen(false) end
	local n1 = zaehlen()
	for _ = 1, 3 do
		for _, a in ABTEILE_ALLE do
			BM.zeigen(true, a)
			if NEU then for i in BM.ABTEILE[a].zeilen do BM.waehlen(i) end end
			lauf(1)
		end
		BM.zeigen(false)
	end
	lauf(1)
	pruefe(wer .. ": Öffnen, Wechseln und Wählen legt auf Dauer nichts Neues an", math.abs(zaehlen() - n1) < 40, n1 .. " → " .. zaehlen() .. " Teile") -- das 3D-Bild der gewählten Ware hat mal mehr, mal weniger

	-- ---------- Controller ----------
	if not FINGER then
		local echt = Gui.eingabe
		Gui.eingabe = function() return "pad" end
		geld(99999)
		BM.zeigen(true, ABTEILE_ALLE[1])
		lauf(0.4)
		local function taste(k: any): boolean
			for _, x in M.aktionen do
				if table.find(x.tasten, k) then
					x.tun("x", M.Enum.UserInputState.Begin, { KeyCode = k })
					return true
				end
			end
			return false
		end
		local function waehlen(i: number) if NEU then BM.waehlen(i) else BM.wahl = i end end
		local abteile, tot = {}, {}
		for _ = 1, 8 do
			local a = BM.abteil
			abteile[a] = true
			-- von der gewählten Kachel aus mit dem Steuerkreuz überall hin?
			local offen, schon = { BM.wahl }, { [BM.wahl] = true }
			while #offen > 0 do
				local i = table.remove(offen) :: number
				for _, k in { KC.DPadDown, KC.DPadUp, KC.DPadLeft, KC.DPadRight } do
					BM.zeigen(true, a)
					waehlen(i)
					taste(k)
					if BM.abteil == a and not schon[BM.wahl] then
						schon[BM.wahl] = true
						table.insert(offen, BM.wahl)
					end
				end
			end
			for i, z in BM.ABTEILE[a].zeilen do if not schon[i] then table.insert(tot, z.name) end end
			BM.zeigen(true, a)
			if not taste(KC.ButtonR1) then taste(KC.DPadRight) end
			lauf(0.1)
		end
		local na = 0
		for _ in abteile do na += 1 end
		pruefe("Controller: RB erreicht alle sechs Abteile, das Steuerkreuz darin jede Ware", na == 6 and #tot == 0, na .. " Abteile; nicht erreicht " .. text(tot))
		BM.zeigen(true, 3)
		local iFlak = 0
		for i, z in BM.ABTEILE[3].zeilen do if z.id == "schnellflak" then iFlak = i end end
		waehlen(iFlak)
		lauf(0.4)
		table.clear(gesendet)
		taste(KC.ButtonA)
		lauf(0.4)
		taste(KC.ButtonX)
		local z = BM.ABTEILE[3].zeilen[iFlak]
		pruefe("Controller: A kauft, X baut aus, beide Knöpfe nennen ihre Taste", #gesendet == 2 and gesendet[1].a == z.was and gesendet[2].a == z.aus and NEU and feld.Auswahl.Kaufen.Padtaste.Visible and feld.Auswahl.Ausbauen.Padtaste.Text == "X", #gesendet .. " Käufe")
		-- die gewählte Kachel ist immer ganz im Bild
		BM.zeigen(true, 1)
		local weg = 0
		for _ = 1, 20 do
			taste(KC.DPadDown)
			local f, roll = kachel(1, BM.wahl), rollen(1)
			local y = f.Position.Y.Offset - roll.CanvasPosition.Y
			if y < -0.5 or y + f.Size.Y.Offset > roll.AbsoluteSize.Y + 0.5 then weg += 1 end
		end
		pruefe("Controller: Die Liste rollt mit", weg == 0, weg)
		taste(KC.ButtonB)
		pruefe("Controller: B schließt", not BM.offen)
		Gui.eingabe = echt
		lauf(0.3)
		-- Tastatur
		geld(99999)
		BM.zeigen(true, 2)
		lauf(0.4)
		table.clear(gesendet)
		game:GetService("UserInputService").InputBegan:Fire({ UserInputType = M.Enum.UserInputType.Keyboard, KeyCode = KC.Three }, false)
		pruefe("PC: Die Zifferntaste kauft die Ware mit dieser Zahl", #gesendet == 1 and gesendet[1].a == BM.ABTEILE[2].zeilen[3].was)
		BM.zeigen(false)
	end

	-- ---------- Sprachen ----------
	local deutsch, liste = {}, { "Empfohlen", "Dein Kern ist beschädigt", "Noch keine Luftabwehr", "Noch kein Turm in deiner Basis", "Genug Schrott für den Start", "Schützt deinen Kern", "Für jeden im Team", "Stufe 1: Leben 380", "Jetzt: Leben 380", "Danach: Mehr Leben, trifft öfter", "Kern 7.500", "Zu Stufe 2", "Es fehlen 120", "Fertig", "Nicht nötig", "Noch nicht wieder bereit" }
	for _, s in Sprache.LISTE do
		if s.code == "de" then continue end
		Sprache.setzen(s.code)
		for _, t in liste do if Sprache.t(t) == t then table.insert(deutsch, s.code .. ": " .. t) end end
	end
	-- Zahlen: englisch 9,214 und 2,800, nicht 9.214 (in echtem Roblox gesehen: Preise, Schrott und Kern blieben deutsch geschrieben)
	local Text = holen("client/Text")
	Text.sprache("en")
	local punkte: { string }, komma = {}, 0
	local function zahlenLesen(wurzel: any)
		for _, o in wurzel:GetDescendants() do
			if o.ClassName ~= "TextLabel" and o.ClassName ~= "TextButton" then continue end
			if string.find(o.Text, "%d%.%d%d%d") then table.insert(punkte, o.Name .. " „" .. o.Text .. "“") end
			if string.find(o.Text, "^%d+,%d%d%d$") then komma += 1 end
		end
	end
	BM.zeigen(false)
	BM.zeigen(true, 1)
	lauf(0.5)
	zahlenLesen(feld)
	zahlenLesen(teil("Basisleiste"))
	Text.sprache("de")
	pruefe(wer .. ": Die neuen Texte gibt es in allen 21 Sprachen", #deutsch == 0, text(deutsch))
	pruefe(wer .. ": Auf Englisch stehen auch Preise, Schrott und Kern englisch (2,800 statt 2.800)", #punkte == 0 and komma >= 3, komma .. " Zahlen; falsch " .. text(punkte))
else
	-- ===================================================== Alle gegen alle =====================================================
	halt = true
	local fehler = {}
	for _, g in { { 844, 390 }, { 667, 375 } } do
		kamera.ViewportSize = M.Vector2.new(g[1], g[2])
		Gui.anordnen()
		geld(640)
		BM.zeigen(true, 1)
		lauf(0.6)
		ansehen(g[1] .. " zu")
		local d = ganzZuSehen(1)
		local knopf = abteil(1):FindFirstChild("Zielwahl")
		if not knopf then table.insert(fehler, g[1] .. ": keine Zielwahl") elseif d < 3 then table.insert(fehler, g[1] .. ": nur " .. d .. " Raketen") end
		if knopf then klick(knopf) end
		lauf(0.3)
		ansehen(g[1] .. " auf")
		local n, nummern = 0, {}
		table.clear(gesendet)
		for i = 0, 7 do
			local b = abteil(1):FindFirstChild("Ziel" .. i)
			if b and b.Visible then
				n += 1
				klick(b)
				if gesendet[#gesendet] and gesendet[#gesendet].a == "rkZiel" then nummern[gesendet[#gesendet].b] = true end
				if knopf and not b.Visible then klick(knopf) end
			end
		end
		local m = 0
		for _ in nummern do m += 1 end
		if n ~= 8 or m ~= 8 then table.insert(fehler, g[1] .. ": " .. n .. " Ziele, " .. m .. " Nummern") end
		BM.zeigen(false)
	end
	pruefe("Alle gegen alle: Ein Knopf zeigt das Ziel, ein Tipp klappt alle acht auf, darunter bleiben Raketen zu sehen", #fehler == 0, text(fehler))
	pruefe("Alle gegen alle: Nichts ragt hinaus, nichts liegt übereinander", #maengel.raus == 0 and #maengel.ueber == 0, text(maengel.raus) .. " / " .. text(maengel.ueber))
	pruefe("Alle gegen alle: Text ab 11 Punkt, Tippflächen ab 44 Punkte", #maengel.klein == 0 and #maengel.tipp == 0, text(maengel.klein) .. " / " .. text(maengel.tipp))
	BM.zeigen(true, if NEU then 6 else 1)
	lauf(0.3)
	local gross = {}
	for _, z in if NEU then BM.ABTEILE[6].zeilen else {} do if (z.ware and z.bau) or z.id == "stoer" then table.insert(gross, z.name) end end
	pruefe("Alle gegen alle: „Empfohlen“ rät nur, was in die kleine Stellung passt", NEU and #BM.ABTEILE[6].zeilen >= 3 and #gross == 0, text(gross))
	BM.zeigen(false)
end
pruefe("Basis-Menü (" .. LAUF .. "): kein Fehler im Spieler-Teil", #M.fehler == 0, M.fehler[1])
fehlerZeigen("Basis-Menü " .. LAUF)
print(if ok then "\nBasis-Menü " .. LAUF .. ": alles in Ordnung (" .. n .. " Prüfungen)" else "\nBasis-Menü " .. LAUF .. ": FEHLER")
if not ok then error("Basis-Menü " .. LAUF .. ": rot", 0) end
