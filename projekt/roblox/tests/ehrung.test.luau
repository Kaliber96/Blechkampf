-- Siegerehrung und Rangliste am Matchende (Sieger.luau, Ansage.luau, Buehne.luau), ohne Server: Krone, Karten, Texte, Schriftgrößen auf kleinen Handys
local V, C = M.Vector3.new, M.Color3.fromRGB
local gut, schlecht = 0, 0
local function pruefe(was: string, ok: boolean, mehr: string?)
	if ok then gut += 1 else schlecht += 1 end
	print((if ok then "  ✓ " else "  ✗ ") .. was .. (if mehr and mehr ~= "" then "  (" .. mehr .. ")" else ""))
end
local ich = M.spieler("Ich", 1, true)
local pg = ich:WaitForChild("PlayerGui")
local Regung, Leistung = holen("client/Regung"), holen("client/Leistung")
Regung.standgesten = false
Regung.start()
local cam = workspace.CurrentCamera
local A, S, SL, HB, AB = holen("client/Ansage"), holen("client/Sieger"), holen("client/SkinLeben"), holen("shared/HutBau"), holen("client/Buehne")
local Sprache = holen("shared/Sprache")
local Dienst, GS = game:GetService("RunService"), game:GetService("GuiService")
local menue = M.inst("ScreenGui", "Blechduell")
menue.Enabled = true
menue.Parent = pg
AB.puppe = Regung.puppe
cam.ViewportSize = M.Vector2.new(1280, 720)
A.los()
A.ehrung, A.ehrungZu = S.start, S.zu
Dienst:BindToRenderStep("Ehrung", 1, function(dt: number)
	cam.CameraType, cam.FieldOfView = M.Enum.CameraType.Custom, 80
	cam.CFrame = M.CFrame.lookAt(V(40, 50, 40), V(0, 4, 0))
	S.bild(cam, dt)
end)
local AUSSEHEN = { { 12, 7, 5 }, { 9, 12, 7 }, { 26, 16, 3 }, { 3, 0, 1 }, { 20, 21, 9 }, { 30, 27, 6 }, { 14, 3, 2 }, { 7, 5, 8 } } -- Skin, Hut, Waffe
local function endstand(modus: string, anzahl: number, podest: number, eigener: number, mehr: { [string]: any }?): any
	local s: any = { phase = "ende", modus = modus, modusName = modus, tafel = {}, podest = {}, sieger = "Bot1", runde = 7, stufen = 11, teams = { 3, 2 }, rest = 12 }
	for i = 1, anzahl do
		s.tafel[i] = { id = 100 + i, name = "Bot" .. i, k = 20 - i, t = 3, punkte = 100 - i, stufe = 4, farbe = C(255, 90, 80), uid = if i == eigener then 1 else nil }
	end
	for i = 1, podest do
		local a = AUSSEHEN[i]
		s.podest[i] = { id = 100 + i, farbe = C(60 + i * 20, 90, 200), arm = C(90, 90, 100), skin = a[1], hut = a[2], wi = a[3], hs = i, d = 1000 * i + 0.4 }
	end
	for k, v in mehr or {} do s[k] = v end
	return s
end
local function los(s: any) A.stand({ phase = "spiel", modus = s.modus, tafel = s.tafel, rest = 0 }, s) end
local function lagen(f: any): { [any]: any }
	local kinder: { [any]: { any } } = {}
	local ruhe = {}
	for _, j in f:GetDescendants() do
		if j.ClassName == "Motor6D" or j.ClassName == "Weld" or j.ClassName == "WeldConstraint" then
			kinder[j.Part0] = kinder[j.Part0] or {}
			table.insert(kinder[j.Part0], j)
			ruhe[j] = if j.ClassName == "WeldConstraint" then j.Part0.CFrame:Inverse() * j.Part1.CFrame else nil
		end
	end
	local lage = {}
	local function rein(p: any, c: any)
		if lage[p] then return end
		lage[p] = c
		for _, j in kinder[p] or {} do
			local q = c * (ruhe[j] or j.C0 or M.CFrame.new())
			if j.Transform then q = q * j.Transform end
			if j.C1 then q = q * j.C1:Inverse() end
			rein(j.Part1, q)
		end
	end
	rein(f.PrimaryPart, f.PrimaryPart.CFrame)
	return lage
end
local function platz(f: any): number
	local x = f.PrimaryPart.Position.X - S.ORT.X
	return if math.abs(x) < 1 then 1 elseif x > 0 then 2 else 3
end
local function helden(): { any }
	local l = {}
	for _, m in workspace:GetChildren() do
		if m.ClassName == "Model" and m.Name == "Sieger" then table.insert(l, m) end
	end
	table.sort(l, function(x: any, y: any) return platz(x) < platz(y) end)
	return l
end
local function buehne(): any return workspace:FindFirstChild("Siegerbuehne") end
local function bild(): any
	local g = pg:FindFirstChild("BlechduellSieger")
	return if g then g:FindFirstChild("Ehrung") else nil
end
local function fertigmachen()
	A.stand({ phase = "ende", modus = "dm" }, { phase = "pause", modus = "dm", tafel = {} })
	S.zu()
	M.lauf(0.8)
end
local function bisRang(s: any)
	los(s)
	local n = 0
	while not A.rang and n < 12 do M.lauf(0.06) n += 0.06 end
end
Leistung.stufe = 3

-- 1) Krone bleibt auf dem Kopf (Treppchen): Verbeugung und Salto, ohne Hut und mit hohem Hut
do
	local weit, bei = 0, ""
	for _, g in { "verbeugen", "salto", "tanz", "gleiten", "kopfstand" } do
		for _, hut in { 0, 12 } do
			local s = endstand("dm", 6, 3, 1)
			s.podest[1].g, s.podest[1].hut = g, hut
			los(s)
			M.lauf(1)
			local f, ab, ruhe = helden()[1], M.jetzt(), nil
			local kr = buehne():FindFirstChild("Siegerkrone")
			while S.laeuft() and not A.rang do
				M.lauf(0.03)
				local kopf = lagen(f)[f:FindFirstChild("Kuppel")]
				ruhe = ruhe or kopf.p.Y - f.PrimaryPart.Position.Y
				if M.jetzt() - ab > 2.7 and kr.Position.Y < f.PrimaryPart.Position.Y + HB.kroneHoch(hut) + 0.6 then
					local d = (kr.Position - kopf * V(0, HB.kroneHoch(hut) - ruhe, 0)).Magnitude
					if d > weit then weit, bei = d, g .. " Hut " .. hut end
				end
			end
			fertigmachen()
		end
	end
	pruefe("Siegerehrung: Die Krone bleibt auf dem Kopf, auch wenn der Sieger sich verbeugt oder einen Salto schlägt", weit < 1, string.format("höchstens %.2f Studs daneben, %s", weit, bei))
end

-- 2) Karten: eine je Bild
do
	local n = 0
	local s = endstand("dm", 8, 3, 1)
	local an = pg.DescendantAdded:Connect(function() n += 1 end)
	A.rangliste(s, 1)
	local gleich = #A.rang:GetDescendants()
	M.lauf(1.6)
	an:Disconnect()
	local da = 0
	for i = 1, 3 do if A.rang.Blatt:FindFirstChild("Podest" .. i) and A.rang.Blatt["Podest" .. i].Visible then da += 1 end end
	pruefe("Rangliste: Die Karten entstehen nacheinander, eine je Bild (kein Ruckler)", gleich < 400 and da == 3, gleich .. " Instanzen im ersten Bild, danach " .. da .. " Karten zu sehen")
	fertigmachen()
	A.rangZu(true)
end

-- 3) Zahl und Einheit
do
	local s = endstand("gg", 8, 3, 1)
	A.rangliste(s, 1)
	M.lauf(1.6)
	local bl = A.rang.Blatt
	local function lies(l: any): string return if l.Einheit.LayoutOrder < l.Wert.LayoutOrder then l.Einheit.Text .. " " .. l.Wert.Text else l.Wert.Text .. " " .. l.Einheit.Text end
	local a, b = lies(bl.Podest1.Platte.Leistung), lies(bl.Rang5.Leistung)
	A.rangZu(true)
	s = endstand("bz", 8, 3, 1)
	s.tafel[1].punkte, s.tafel[5].punkte = 2, 1
	A.rangliste(s, 1)
	M.lauf(1.6)
	local c, d = lies(A.rang.Blatt.Podest1.Platte.Leistung), lies(A.rang.Blatt.Rang5.Leistung)
	A.rangZu(true)
	Sprache.setzen("en")
	A.rangliste(s, 1)
	M.lauf(1.6)
	local e = lies(A.rang.Blatt.Rang5.Leistung)
	A.rangZu(true)
	Sprache.setzen("de")
	pruefe("Rangliste: „Stufe 4“ statt „4 Stufe“, „1 Punkt“ statt „1 Punkte“, englisch „1 Point“", a == "Stufe 4" and b == "Stufe 4" and c == "2 Punkte" and d == "1 Punkt" and e == "1 Point", table.concat({ a, b, c, d, e }, " | "))
end

-- 4) Name des Siegers wird nicht übersetzt
do
	Sprache.setzen("en")
	local s = endstand("dm", 6, 3, 2)
	s.tafel[1].name, s.sieger = "Kaktus", "Kaktus"
	los(s)
	M.lauf(3)
	local a = bild().Oben.Unter.Text
	while not A.rang do M.lauf(0.12) end
	M.lauf(0.5)
	local b = A.rang.Blatt:FindFirstChild("Zeile").Unter.Text
	fertigmachen()
	s = endstand("tdm", 6, 3, 2, { siegerTeam = 0, sieger = "Team Rot" })
	for i, z in s.tafel do z.team = i % 2 end
	bisRang(s)
	local c = A.rang.Blatt:FindFirstChild("Zeile").Unter.Text
	fertigmachen()
	Sprache.setzen("de")
	pruefe("Siegerehrung auf Englisch: Der Name des Siegers bleibt stehen, der Rest ist übersetzt", a == "Kaktus wins  ·  Place 2 of 6" and b == a and c == "Team Red wins  ·  Place 2 of 6", a .. " | " .. b .. " | " .. c)
end

-- ---------- Schrift ----------
-- Breite je Zeichen in Tausendstel der Schriftgröße, gelesen aus den Schriftdateien von Roblox Studio (_ steht für das Leerzeichen, Ziffern 0 bis 9 getrennt).
-- TextSize ist in Roblox die Zeilenhöhe: Die Buchstaben selbst sind um den Faktor ZEILE kleiner (an einem echten Bildschirmfoto geeicht).
local ZEILE = { mo = 1.219, fr = 1.21 } -- mo = Gotham/Montserrat fett, fr = Fredoka
local BREIT: { [string]: { [string]: number } } = {}
for art, z in {
	mo = { "_283 !289 \"437 #720 $638 %877 &728 '230 (357 )358 *434 +599 ,262 -386 .262 /392 :262 ;262 <599 =599 >599 ?589 @1035 A766 B765 C733 D826 E671 F639 G771 H808 I328 J541 K740 L604 M955 N808 O844 P732 Q844 R735 S638 T618 U788 V746 W1163 X714 Y676 Z671 [368 \\392 ]368 ^600 `600 a617 b690 c591 d692 e631 f387 g700 h691 i301 j307 k660 l301 m1049 n691 o655 p690 q690 r431 s531 t435 u687 v598 w937 x595 y598 z543 {391 |309 }391 ~599 ä617 ö655 ü687 Ä766 Ö844 Ü788 ß693 ·302 –500 „498 “498 …798 ×599", "679 392 590 592 689 595 637 620 660 637" },
	fr = { "_253 !267 \"429 #749 $475 %838 &748 '208 (384 )384 *503 +527 ,238 -433 .237 /526 :238 ;237 <627 =478 >627 ?512 @908 A765 B646 C679 D704 E638 F637 G714 H699 I257 J549 K639 L587 M870 N720 O775 P632 Q830 R631 S583 T731 U726 V783 W999 X741 Y686 Z643 [348 \\528 ]348 ^526 `482 a596 b592 c517 d598 e573 f450 g585 h605 i255 j252 k536 l327 m851 n606 o600 p582 q582 r457 s489 t449 u606 v638 w793 x567 y604 z586 {381 |217 }381 ~651 ä596 ö600 ü606 Ä765 Ö775 Ü726 ß633 ·237 –561 „482 “482 …911 ×521", "608 407 609 608 592 530 560 561 582 560" },
} do
	local t: { [string]: number } = {}
	for wort in string.gmatch(z[1], "%S+") do
		local zeichen, n = string.match(wort, "^(.-)(%d+)$")
		t[if zeichen == "_" then " " else zeichen] = tonumber(n)
	end
	local i = 0
	for n in string.gmatch(z[2], "%d+") do t[tostring(i)] = tonumber(n) i += 1 end
	BREIT[art] = t
end
local function breite(t: string, gr: number, art: string?): number
	local a, n = art or "mo", 0
	for _, c in utf8.codes(t) do n += BREIT[a][utf8.char(c)] or 600 end
	return n / 1000 * gr / ZEILE[a]
end
-- TextScaled: größte Schrift, mit der der Text in b × h passt (Umbruch nur an Leerzeichen)
local function passt(t: string, b: number, h: number, hoechstens: number, mindestens: number): (number, number)
	local g = hoechstens
	while g > mindestens do
		local zeilen, x, geht = 1, 0, true
		for wort in string.gmatch(t, "%S+") do
			local w = breite(wort, g)
			if w > b then geht = false break end
			local luecke = if x > 0 then breite(" ", g) else 0
			if x > 0 and x + luecke + w > b then zeilen += 1 x = w else x += luecke + w end
		end
		if geht and zeilen * g <= h + 0.01 then return g, zeilen end
		g -= 0.1
	end
	return mindestens, 0
end

-- 5) Zeilen für Platz 4 bis 8: Der Name (er darf sein Feld ganz füllen) endet vor der Zahl, und lange Namen passen auf kleinen Handys noch in zwei Zeilen
do
	local eng, ab = {}, {}
	local knapp = 99
	for _, g in { { 667, 375 }, { 844, 390 }, { 1366, 768 }, { 1920, 1080 }, { 1024, 768 } } do
		cam.ViewportSize = M.Vector2.new(g[1], g[2])
		for _, x in { { "dm", 17 }, { "dm", 30 }, { "zm", 1730 }, { "zm", 2480 }, { "zm", 10714 } } do
			for _, name in { "MoKampfGongHDMWX", "LegendaryBeast_1234X" } do
				local s = endstand(x[1] :: string, 8, 3, 1)
				s.tafel[5].name, s.tafel[5].k, s.tafel[5].punkte = name, x[2], x[2]
				A.rangliste(s, 1)
				M.lauf(0.9)
				local bl = A.rang.Blatt
				local z, mass = bl.Rang5, bl.Mass.Scale
				local n, l = z:FindFirstChild("Name"), z.Leistung
				local b, h = z.Size.X.Offset, z.Size.Y.Offset
				local feld, hoch = n.Size.X.Scale * b + n.Size.X.Offset, n.Size.Y.Scale * h + n.Size.Y.Offset
				local anfang = b - 10 - breite(l.Wert.Text, l.Wert.TextSize, "fr") - 4 - breite(l.Einheit.Text, l.Einheit.TextSize)
				local luft = (anfang - n.Position.X.Offset - feld) * mass
				knapp = math.min(knapp, luft)
				local wo = string.format("%d×%d %s %s", g[1], g[2], l.Wert.Text, l.Einheit.Text)
				if luft < 0 then table.insert(eng, string.format("%s: %.1f", wo, luft)) end
				-- Passt der Name nicht in eine Zeile, bricht ihn Roblox in der kleinsten Größe um
				local klein = n:FindFirstChildOfClass("UITextSizeConstraint")
				local gr, zeilen = passt(name, feld * mass, hoch * mass, klein.MaxTextSize, klein.MinTextSize)
				if zeilen == 0 and math.ceil(breite(name, gr) / (feld * mass)) > hoch * mass // gr then table.insert(ab, wo .. " " .. name) end
				A.rangZu(true)
				M.lauf(0.05)
			end
		end
	end
	cam.ViewportSize = M.Vector2.new(1280, 720)
	pruefe("Rangliste: Ein langer Name läuft nicht in die Zahl daneben", #eng == 0, if #eng > 0 then table.concat(eng, "; ") else string.format("mindestens %.1f Bildpunkte Luft", knapp))
	pruefe("Rangliste: Lange Namen werden auf keinem Bildschirm abgeschnitten", #ab == 0, table.concat(ab, "; "))
end

-- 6) „Weniger Bewegung“: kein Blitz auf den Karten
do
	GS.ReducedMotionEnabled = true
	local hell = 1
	A.rangliste(endstand("dm", 6, 3, 1), 1)
	local function horch()
		for i = 1, 3 do
			local k = A.rang.Blatt:FindFirstChild("Podest" .. i)
			local bl = k and k:FindFirstChild("Blitz")
			if bl and not bl:GetAttribute("Horch") then
				bl:SetAttribute("Horch", true)
				bl:GetPropertyChangedSignal("BackgroundTransparency"):Connect(function() hell = math.min(hell, bl.BackgroundTransparency) end)
			end
		end
	end
	for _ = 1, 60 do horch() M.lauf(0.03) end
	A.rangZu(true)
	GS.ReducedMotionEnabled = nil
	pruefe("Rangliste: Mit „weniger Bewegung“ blitzen die Karten nicht", hell == 1, string.format("Blitz mit Durchsicht %.2f", hell))
end

-- 7) Kleines Handy (667×375): Zeilen der Karten mindestens 12 Bildpunkte, Punkte auf den Zombie-Schildern vorn mindestens 12 und hinten 10
do
	cam.ViewportSize = M.Vector2.new(667, 375)
	Leistung.stufe = 3
	A.rangliste(endstand("dm", 8, 3, 6), 1)
	M.lauf(1.6)
	local bl = A.rang.Blatt
	local was, wieviel = bl.Podest1.Platte.Was1.TextSize * bl.Mass.Scale, bl.Podest1.Platte.Wieviel1.TextSize * bl.Mass.Scale
	A.rangZu(true)
	pruefe("Rangliste am kleinen Handy: Die Zeilen auf den Karten sind mindestens 12 Bildpunkte groß", was >= 11.95 and wieviel >= 11.95, string.format("%.1f und %.1f", was, wieviel))
	local klein, texte = 99, {}
	local s = endstand("zm", 8, 8, 3)
	for i, z in s.tafel do z.punkte, z.k = 10714 - 1150 * i, 90 - 9 * i end
	los(s)
	local ab = M.jetzt()
	while M.jetzt() - ab < 5.5 and not A.rang do
		M.lauf(0.25)
		if M.jetzt() - ab < 3 then continue end -- erst wenn alle oben stehen und die Kamera die Gruppe zeigt
		for _, g in workspace:GetDescendants() do
			if g.ClassName == "BillboardGui" and g.Name == "Schild" and g.Enabled then
				local o = cam.CFrame:PointToObjectSpace(g.Adornee.Position)
				local px = 375 / (2 * math.tan(math.rad(cam.FieldOfView) / 2) * -o.Z)
				local l = g.Feld.Punkte
				local gr = passt(l.Text, l.Size.X.Scale * g.Size.X.Scale * px, l.Size.Y.Scale * g.Size.Y.Scale * px, 100, 1)
				klein = math.min(klein, gr)
				texte[l.Text] = true
			end
		end
	end
	fertigmachen()
	local einer = next(texte)
	cam.ViewportSize = M.Vector2.new(1280, 720)
	los(s)
	M.lauf(3.5)
	local gross = ""
	for _, g in workspace:GetDescendants() do if g.ClassName == "BillboardGui" and g.Name == "Schild" then gross = g.Feld.Punkte.Text end end
	fertigmachen()
	pruefe("Siegerehrung bei Zombies am kleinen Handy: Die Punkte auf den Schildern sind lesbar (die Abschüsse stehen dort nur am PC)", klein >= 10 and klein < 99 and not string.find(einer or "·", "·", 1, true) and string.find(gross, "Absch", 1, true) ~= nil,
		string.format("kleinste Schrift %.1f Bildpunkte, Handy „%s“, PC „%s“", klein, tostring(einer), gross))
end
-- Siegerkrone und Kopfschmuck des Skins (ohne Hut): keine zweite Krone, sonst schwebt sie darüber
do
	local D, SB = holen("shared/Daten"), holen("shared/SkinBild")
	local function skin(n: string): number
		for i, x in D.SKINS do if x.n == n then return i - 1 end end
		return 0
	end
	local text = ""
	for _, e in { { "Rubinfürst", false }, { "Frostkaiser", false }, { "Goldritter", true }, { "Bonbon", true } } do
		local s = endstand("dm", 6, 3, 1)
		s.podest[1].hut, s.podest[1].skin = 0, skin(e[1])
		los(s)
		M.lauf(1)
		if (buehne():FindFirstChild("Siegerkrone") ~= nil) ~= e[2] then text ..= e[1] .. " falsch " end
		fertigmachen()
	end
	local wieHoch = SB.kroneHoch or HB.kroneHoch
	local hoch = wieHoch(0, skin("Goldritter")) or 0
	pruefe("Siegerehrung: Trägt der Skin selbst eine Krone, kommt keine zweite; über einem Strahlenkranz schwebt sie", text == "" and hoch - 0.13 > 2.47 and wieHoch(12, skin("Goldritter")) == HB.kroneHoch(12), text .. string.format("%.2f", hoch))
end
-- „3 – 2 – 1“: Ton.stand und Ansage.stand bekommen denselben Stand wie im Spiel – je Zahl genau ein Klick
do
	local T = holen("client/Ton")
	local n, ton0, ansage0 = 0, T.ton, A.ton
	T.ton = function(name: string, ...) if name == "zaehler" or name == "countdown" then n += 1 end return ton0(name, ...) end
	A.ton = function(...) return T.ton(...) end
	local vor: any = nil
	for rest = 5, 1, -1 do
		local s = { phase = "pause", modus = "dm", tafel = {}, rest = rest, wartet = false, karte = "Halle" }
		A.stand(vor, s)
		T.stand(s)
		vor = s
		M.lauf(1)
	end
	T.ton, A.ton = ton0, ansage0
	pruefe("Countdown: 3 – 2 – 1 klickt dreimal, nicht doppelt", n == 3, n .. " Klicks")
end
if #M.fehler > 0 then pruefe("Keine Fehler beim Ablauf", false, table.concat(M.fehler, " | ")) end
pruefe("Nichts benutzt, was echtes Roblox ablehnt (Eigenschaft, Wert, Klasse, Enum)", #M.verboten == 0, if #M.verboten > 0 then #M.verboten .. "x, z. B. " .. table.concat(M.verboten, " | ", 1, math.min(3, #M.verboten)) else "")
print(gut .. " Ehrungs-Prüfungen bestanden, " .. schlecht .. " fehlgeschlagen")
if schlecht > 0 then error("FEHLER in der Ehrungs-Prüfung") end
