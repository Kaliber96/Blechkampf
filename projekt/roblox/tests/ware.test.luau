-- ===== Ware der ersten drei Laden-Artikel (gestartet von tests/ware.sh, davor steht tests/umriss.luau) =====
local function hol(pfad: string): any
	for i, p in knoten do if p == pfad then return req(i) end end
	error("fehlt " .. pfad)
end
local D, Verkauf, KT, Bau, SB, HB, AB = hol("shared/Daten"), hol("shared/Verkauf"), hol("shared/Kaufteile"), hol("shared/Bau"), hol("shared/SkinBild"), hol("shared/HutBau"), hol("shared/AuraBild")
local GS, Gui, Rang, W, E, Leistung = hol("client/Goldschild"), hol("client/Gui"), hol("client/Rang"), hol("client/Werk"), hol("client/Effekte"), hol("client/Leistung")
local Sp, Aktion = game:GetService("Players"), hol("shared/Netz").holen("Aktion")
local Kampf, Lobby = hol("server/Kampf"), hol("server/Lobby")
local X = M.kauf
local V3, U2 = M.Vector3.new, M.UDim2
-- pruefe mit Gegenprobe: fehler() liefert "" (gut) oder was falsch ist; kaputt() baut einen Fehler ein und gibt die Rücknahme zurück
local function beides(was: string, fehler: () -> string, kaputt: () -> (() -> ()), mehr: any?)
	local a = fehler()
	local heil = kaputt()
	local ok2, b = pcall(fehler)
	heil()
	pruefe(was, a == "" and ok2 and b ~= "", if a ~= "" then a elseif not ok2 then "Gegenprobe abgestürzt: " .. tostring(b) elseif b == "" then "GEGENPROBE BLIEB GRÜN" else mehr)
end
local function kommt(name: string, id: number, warte: number?): any
	local s = M.spieler(name, id)
	Sp.PlayerAdded:Fire(s)
	M.lauf(warte or 4)
	return s
end
local function schickt(s: any, ...)
	Aktion.OnServerEvent:Fire(s, ...)
	M.lauf(0.06)
end
local kampfVon, lobbyHat = Kampf.von, Lobby.hat
Kampf.von = function(s: any): any return if s._c == "Player" and s.UserId >= 6000 then nil else kampfVon(s) end
Lobby.hat = function(s: any): boolean return s.UserId >= 6000 or lobbyHat(s) end
local AN = Verkauf.an("fresh")
for _, x in { { 901, 59 }, { 902, 199 }, { 903, 149 } } do X.pass[x[1]] = { PriceInRobux = x[2], IsForSale = true, Name = "x" } end
local function kachelText(wo: any): string
	local t = {}
	for _, o in wo:GetDescendants() do if (o:IsA("TextLabel") or o:IsA("TextButton")) and o.Text ~= "" then table.insert(t, o.Text) end end
	return table.concat(t, "\n")
end
local function gibtGold(wo: any): number
	local n = 0
	for _, o in wo:GetDescendants() do if o.Name == "Goldtafel" or o.Name == "Goldschrift" or o.Name == "Goldkante" or o.Name == "Gruss" then n += 1 end end
	return n
end
local pg = ich:WaitForChild("PlayerGui")

-- ---------- 0) Alle Nummern 0: nichts davon gibt es ----------
if not AN then
	local s = kommt("Ohne", 6500)
	X.paesse[6500] = { [901] = "ja", [902] = "ja", [903] = "ja" }
	for _, t in { "skin_fresh", "hut_fresh", "schuss_fresh", "aura_vip", "schuss_vip", "schild_vip", "skin_night" } do schickt(s, "kaufTeil", t, true) end
	schickt(s, "skin", 1001)
	schickt(s, "zier", "a", 1001)
	M.lauf(3)
	local k = Spielstand.kleid(s)
	pruefe("Nummern 0: kein Teil lässt sich tragen, kein Schild, keine Begrüßung, kein Gold auf dem Bildschirm", k.skin == 0 and k.hut == 0 and k.aura == 0 and k.schuss == 0
		and s:GetAttribute("KaufSchild") == nil and GS.gegruesst == 0 and gibtGold(pg) == 0, k.skin .. "/" .. k.hut .. "/" .. k.aura .. "/" .. k.schuss)
	fehlerZeigen("Ware aus")
	print(if ok then "Ware (alles aus): bestanden" else "FEHLER in der Ware (alles aus)")
	if not ok then error("Ware fehlgeschlagen") end
	return
end

-- ---------- 1) Kaufen und tragen ----------
local s = kommt("Goldi", 6501)
do
	local WAS = { [901] = { skin = 1001, hut = 1001, schuss = 1001 }, [902] = { aura = 1001, schuss = 1002, schild = 1001 }, [903] = { skin = 1002 } }
	for nr, soll in WAS do
		local vor = Spielstand.kleid(s)
		local frei = true
		for art, x in soll do if vor[art] == x then frei = false end end
		X.fertig(s, "ja", nil, nr)
		M.lauf(1)
		for _, a in Verkauf.ARTIKEL do if a.nummer == nr then for _, t in a.teile do schickt(s, "kaufTeil", t, true) end end end
		local k, falsch = Spielstand.kleid(s), ""
		for art, x in soll do if k[art] ~= x then falsch ..= art .. "=" .. tostring(k[art]) .. " " end end
		pruefe("Kauf " .. nr .. ": vorher nicht da, danach getragen", frei and falsch == "", falsch)
	end
	pruefe("Merkmal des goldenen Schilds steht am Spieler", s:GetAttribute("KaufSchild") == 1001)
end

-- ---------- 2) Aussehen: alles gebaut, Grenzen, Trefferfläche ----------
local GRENZE = { 10, 24, 50 }
local function figur(nr: number, o: any?): any
	local x: any = o or {}
	local st = D.SKINS[nr + 1]
	local farbe = if x.team then x.team elseif st.c1 then Bau.farbe(st.c1) else Bau.farbe(x.farbe or "#ff5a4e")
	return Bau.roboter({ name = "x", farbe = farbe, arm = if st.c1 and not x.team then Bau.farbe(st.arm or st.c2) else nil, akzent = Bau.farbe("#3dfcff"), skin = nr, hut = x.hut or 0, aura = x.aura or 0, team = x.team ~= nil })
end
-- Was ein Schuss treffen kann: Name, Größe, Lage (auf 1/1000)
local function trefferflaeche(f: any): string
	local l = {}
	for _, t in f:GetDescendants() do
		if t:IsA("BasePart") and t.CanQuery ~= false then
			local c = f.PrimaryPart.CFrame:Inverse() * t.CFrame
			table.insert(l, string.format("%s %.3f %.3f %.3f @ %.3f %.3f %.3f", t.Name, t.Size.X, t.Size.Y, t.Size.Z, c.Position.X, c.Position.Y, c.Position.Z))
		end
	end
	table.sort(l)
	return table.concat(l, ";")
end
do
	local soll = trefferflaeche(figur(0))
	beides("Trefferfläche: beide Skins, der Farbeimer und die Goldnieten ändern sie auf keiner Stufe", function(): string
		local falsch = ""
		for _, nr in { 1001, 1002 } do
			for stufe = 1, 3 do
				local f = figur(nr, { hut = 1001, aura = 1001 })
				local k = SB.anziehen(f, nr, stufe, true)
				local a = AB.anziehen(f, 1001, stufe)
				k.bild(3, 14)
				if a and a.bild then a.bild(3, 0.016) end
				if trefferflaeche(f) ~= soll then falsch ..= nr .. "/" .. stufe .. " " end
				f:Destroy()
			end
		end
		return falsch
	end, function()
		local echt = SB.anziehen
		SB.anziehen = function(f: any, ...) f.Kuppel.CanQuery = true f.Kuppel.Size *= 1.2 local p = M.inst("Part", "Zuviel") p.Size = V3(1, 1, 1) p.CanQuery = true p.Parent = f return echt(f, ...) end
		return function() SB.anziehen = echt end
	end, select(2, string.gsub(soll, "@", "")) .. " treffbare Teile")
	beides("Auren aus dem Laden auf Niedrig: höchstens 30 Teile (die reichste erspielte hat dort 27)", function(): string
		local falsch = ""
		for _, nr in { 1001, 1002 } do
			local f = figur(0, { aura = nr })
			f.Parent = M.workspace
			local a = AB.anziehen(f, nr, 1)
			a.bild(3, 0.016)
			local zahl = 0
			for _, t in a.ordner:GetDescendants() do if t:IsA("BasePart") then zahl += 1 end end
			if zahl > 30 or zahl < 5 then falsch ..= nr .. ": " .. zahl .. " Teile " end
			a.ordner:Destroy()
			f:Destroy()
		end
		return falsch
	end, function()
		local echt = AB.anziehen
		AB.anziehen = function(f: any, nr: number, _: number) return echt(f, nr, 2) end -- so viele Teile wie auf „Mittel“ (wie vorher)
		return function() AB.anziehen = echt end
	end)
	beides("Bauteile: höchstens 10/24/50 je Stufe, auf „Hoch“ mindestens 40 (reicher als die meisten)", function(): string
		local falsch = ""
		for _, nr in { 1001, 1002 } do
			for stufe = 1, 3 do
				local f = figur(nr)
				local vor = 0
				for _, t in f:GetDescendants() do if t:IsA("BasePart") then vor += 1 end end
				SB.anziehen(f, nr, stufe, true)
				local nach = 0
				for _, t in f:GetDescendants() do if t:IsA("BasePart") then nach += 1 end end
				if nach - vor > GRENZE[stufe] or nach == vor or (stufe == 3 and nach - vor < 40) then falsch ..= string.format("%d/%d: %d ", nr, stufe, nach - vor) end
				f:Destroy()
			end
		end
		return falsch
	end, function()
		local alt = GRENZE[2]
		GRENZE[2] = 5
		return function() GRENZE[2] = alt end
	end)
	-- bewegt sich etwas, und zwar weich? Weitester Weg eines Zierteils von Bild zu Bild
	beides("Bewegung: beide Skins bewegen Teile, nichts springt (höchstens 0,35 Studs je Bild)", function(): string
		local falsch = ""
		for _, nr in { 1001, 1002 } do
			local f = figur(nr)
			local k = SB.anziehen(f, nr, 3, true)
			local alt: { [any]: any }, weit, wege = {}, 0, {} :: { [any]: number }
			for i = 0, 60 * 14 do
				k.bild(100 + i / 60, 0)
				for _, t in f:GetDescendants() do
					if t:IsA("BasePart") and (t.Transparency or 0) < 0.9 then
						local o = t.Position
						if alt[t] then
							local d = (o - alt[t]).Magnitude
							weit = math.max(weit, d)
							wege[t] = (wege[t] or 0) + d
						end
						alt[t] = o
					else alt[t] = nil end
				end
			end
			local rege = 0
			for _, w in wege do if w > 0.3 then rege += 1 end end
			if weit > 0.35 or rege < 3 then falsch ..= string.format("%d: %d bewegte Teile, %.2f weit ", nr, rege, weit) end
			f:Destroy()
		end
		return falsch
	end, function()
		local echt = SB.anziehen
		SB.anziehen = function(...) local k = echt(...) return { bild = function() end, kleid = k } end
		return function() SB.anziehen = echt end
	end)
	pruefe("Farbeimer: höchstens 14 Teile, eigener Bauplan", HB.plan(1001) ~= nil and #HB.plan(1001).formen <= HB.HOECHSTENS and #HB.plan(1001).formen >= 8, #HB.plan(1001).formen)
end

-- ---------- 3) Schüsse: mit jeder Laden-Farbe zu sehen, nie schwächer oder dicker als erlaubt ----------
do
	local cam = workspace.CurrentCamera
	local eff = workspace:FindFirstChild("Effekte")
	local altCF, altStufe = cam.CFrame, Leistung.stufe
	cam.CFrame = M.CFrame.lookAt(V3(0, 3, 12), V3(0, 2, 0))
	local function hell(nr: number?): (number, number) -- Zeit in Bildern, in denen Neon zu sehen ist; größte Dicke
		local bilder, dick = 0, 0
		E.spur(V3(0, 2, 0), V3(0, 2, -60), nil, nr)
		for _ = 1, 60 do
			local da = false
			for _, t in eff:GetDescendants() do
				if t:IsA("BasePart") and t.Name == "Spur" and t.Transparency < 0.6 and t.Position.Y > -400 then
					if t.Material == M.Enum.Material.Neon then da = true end
					dick = math.max(dick, math.min(t.Size.X, t.Size.Y))
				end
			end
			if da then bilder += 1 end
			E.bild(1 / 60)
		end
		return bilder, dick
	end
	for stufe = 1, 3 do
		Leistung.stufe = stufe
		local b0, d0 = hell(nil)
		for _, nr in { 1001, 1002 } do
			local b, d = hell(nr)
			pruefe("Schuss " .. nr .. ", Stufe " .. stufe .. ": mindestens so lange zu sehen wie der normale, höchstens viermal so dick", b >= b0 and b0 > 3 and d >= d0 * 0.8 and d <= d0 * 4.05, string.format("%d/%d Bilder, %.2f/%.2f dick", b, b0, d, d0))
		end
	end
	cam.CFrame, Leistung.stufe = altCF, altStufe
end

-- ---------- 4) Goldenes Schild ----------
local lageEcht, phase, zu = GS.lage, "pause", false
GS.lage = function() return phase, zu end
do
	-- eine Figur in der Welt, damit das Namensschild etwas zum Anhängen hat
	local function mitFigur(sp: any)
		if not sp.Character then
			local f = figur(0)
			f.Parent = workspace
			sp.Character = f
		end
		if not sp:GetAttribute("Level") then sp:SetAttribute("Level", 12) end
	end
	local n = kommt("Normal", 6502)
	mitFigur(s) mitFigur(n)
	local function schildVon(sp: any): any return sp.Character:FindFirstChild("Rangschild") end
	local function gold(sp: any): boolean
		local b = schildVon(sp)
		return b ~= nil and b:FindFirstChild("VipOrt") ~= nil and b.Wer:FindFirstChild("Goldschrift") ~= nil
	end
	M.lauf(2.2)
	beides("Lobby: VIP hat Tafel und goldenen Namen über dem Kopf, der andere nicht", function(): string
		M.lauf(1.2)
		if not schildVon(s) or not schildVon(n) then return "kein Namensschild" end
		return (if gold(s) then "" else "VIP ohne Gold ") .. (if gibtGold(schildVon(n)) > 0 then "Gold ohne Kauf" else "")
	end, function()
		s:SetAttribute("KaufSchild", nil)
		return function() s:SetAttribute("KaufSchild", 1001) end
	end)
	beides("Kampf und Ende des Matches: niemand trägt Gold über dem Kopf, der Name sieht aus wie bei allen", function(): string
		local falsch = ""
		for _, ph in { "spiel", "ende" } do
			if phase ~= "kaputt" then phase = ph end
			M.lauf(1.2)
			local a, b = schildVon(s).Wer, schildVon(n).Wer
			if gibtGold(schildVon(s)) > 0 or a.TextColor3:ToHex() ~= b.TextColor3:ToHex() or a.TextStrokeColor3:ToHex() ~= b.TextStrokeColor3:ToHex() or a.TextSize ~= b.TextSize or schildVon(s).Size.Y.Offset ~= schildVon(n).Size.Y.Offset then falsch ..= string.format("%s: %d Gold, %s/%s, Rand %s/%s, %s/%s ", ph, gibtGold(schildVon(s)), a.TextColor3:ToHex(), b.TextColor3:ToHex(), a.TextStrokeColor3:ToHex(), b.TextStrokeColor3:ToHex(), a.TextSize, b.TextSize) end
		end
		return falsch
	end, function()
		local echt = GS.lobby
		GS.lobby = function() return true end
		return function() GS.lobby = echt phase = "pause" end
	end)
	-- Blechschädel und Tafel nebeneinander
	s:SetAttribute("Meister", 6)
	M.lauf(1.2)
	local b = schildVon(s)
	pruefe("Mit Blechschädel daneben: beide sichtbar, ohne sich zu überdecken", b.Meister.Position.X.Offset - 23 >= b.VipOrt.Position.X.Offset + 26, b.VipOrt.Position.X.Offset .. " / " .. b.Meister.Position.X.Offset)
	-- Abschalten geht über den Server
	schickt(s, "kaufTeil", "schild_vip", false)
	s:SetAttribute("Meister", 6)
	M.lauf(1.2)
	pruefe("Schild abgeschaltet: Gold ist weg", not gold(s) and gibtGold(b) == 0 and b.Meister.Position.X.Offset == 0)
	schickt(s, "kaufTeil", "schild_vip", true)
	M.lauf(1.2)
	pruefe("… und wieder an", gold(s))
	-- Punktetafel
	phase = "spiel"
	local altStand = Gui.stand
	local st = table.clone(standLetzt)
	st.phase = "spiel"
	st.tafel = {}
	for i, x in { { s.UserId, "Goldi" }, { n.UserId, "Normal" }, { -5, "Bot" }, { ich.UserId, "Tester" } } do
		table.insert(st.tafel, { uid = x[1], name = x[2], farbe = M.Color3.fromRGB(255, 159, 58), k = 5 - i, punkte = 5 - i, stufe = 1, lebt = true, tode = 0, t = 0, d = 0 })
	end
	beides("Punktetafel: genau eine Zeile in Gold, auch der Bot bleibt gewöhnlich, der Platz stimmt", function(): string
		Gui.stand = st
		Gui.tafelNeu()
		local l = {}
		for _, z in Gui.tafel:GetChildren() do if z:IsA("TextLabel") and z.LayoutOrder >= 1 then l[z.LayoutOrder] = z end end
		local falsch = if #l == 4 then "" else #l .. " Zeilen "
		for i, z in l do
			local g = z:FindFirstChild("Goldkante") ~= nil and string.find(z.Text, "VIP", 1, true) ~= nil and string.find(z.Text, "#FFCE54", 1, true) ~= nil or z:FindFirstChild("Goldkante") ~= nil and string.find(z.Text, "#ffce54", 1, true) ~= nil and string.find(z.Text, "VIP", 1, true) ~= nil
			if g ~= (i == 1) or (i > 1 and (gibtGold(z) > 0 or string.find(z.Text, "VIP", 1, true))) then falsch ..= i .. ": " .. z.Text .. " " end
		end
		return falsch
	end, function()
		s:SetAttribute("KaufSchild", nil)
		return function() s:SetAttribute("KaufSchild", 1001) end
	end)
	beides("Punktetafel im Team-Match: Der Name des Käufers bleibt in der Teamfarbe, nur „VIP“ und die Kante sind golden", function(): string
		local st2 = table.clone(st)
		st2.modus = "tdm"
		Gui.stand = st2
		Gui.tafelNeu()
		local namen = {}
		for _, z in Gui.tafel:GetChildren() do if z:IsA("TextLabel") and z.LayoutOrder >= 1 and z.LayoutOrder <= 2 then namen[z.LayoutOrder] = string.match(z.Text, '<font color="(#%x+)">') end end
		return if namen[1] and namen[1] == namen[2] then "" else tostring(namen[1]) .. " statt " .. tostring(namen[2])
	end, function()
		local echt = Rang.name
		Rang.name = function(e: any, f: string) return echt(e, f, false) end
		return function() Rang.name = echt end
	end)
	Gui.stand = altStand
	if altStand then Gui.tafelNeu() end
	-- Siegerehrung
	beides("Siegerehrung: Tafel links neben dem Namen, beide im alten Feld; ohne Kauf bleibt alles, wie es war", function(): string
		local function feld(uid: any): (any, any)
			local f = M.inst("Frame", "F")
			local l = W.neu("TextLabel", { Position = U2.fromScale(0.05, 0.5), Size = U2.fromScale(0.9, 0.26), Text = "Goldi", ZIndex = 2 }, f)
			GS.podest(l, uid)
			return f, l
		end
		local f, l = feld(s.UserId)
		local o = f:FindFirstChild("VipOrt")
		if not o then return "keine Tafel" end
		local rechts = l.Position.X.Scale + l.Size.X.Scale
		if o.Position.X.Scale + o.Size.X.Scale > l.Position.X.Scale or math.abs(rechts - 0.95) > 1e-6 or l.Size.X.Scale < 0.6 then return "überdeckt" end
		for _, uid in { n.UserId, -5, "x" } :: { any } do
			local f2, l2 = feld(uid)
			if gibtGold(f2) > 0 or l2.Size.X.Scale ~= 0.9 then return "Gold ohne Kauf" end
		end
		return ""
	end, function()
		local echt = GS.nrVon
		GS.nrVon = function() return 1001 end
		return function() GS.nrVon = echt end
	end)
	phase = "pause"
	n.Parent = nil
end

-- ---------- 5) Begrüßung ----------
do
	local ort = GS.platz()
	pruefe("Begrüßung: steht in der Liste der Meldungen", ort ~= nil)
	local function karten(): number
		local z = 0
		for _, k in ort:GetChildren() do if k.Name == "Gruss" then z += 1 end end
		return z
	end
	local function kaeufer(name: string, id: number): any
		X.paesse[id] = { [902] = "ja" }
		return kommt(name, id, 0.2)
	end
	M.lauf(8)
	phase = "spiel"
	local vor = GS.gegruesst
	local a = kaeufer("Erster", 6601)
	local b = kaeufer("Zweiter", 6602)
	local meist = 0
	M.lauf(6, function() meist = math.max(meist, karten()) end)
	pruefe("Im Kampf: keine Begrüßung", meist == 0 and GS.gegruesst == vor and a:GetAttribute("KaufSchild") == 1001)
	phase, zu = "pause", true
	M.lauf(3, function() meist = math.max(meist, karten()) end)
	pruefe("Bei offenem Fenster: keine Begrüßung", meist == 0 and GS.gegruesst == vor)
	zu = false
	local namen, zeit = {}, 0
	M.lauf(12, function()
		meist = math.max(meist, karten())
		for _, k in ort:GetChildren() do if k.Name == "Gruss" then namen[k.Wer.Text .. ": " .. k.Satz.Text] = true zeit += 1 end end
	end)
	local l = {}
	for t in namen do table.insert(l, t) end
	table.sort(l)
	pruefe("In der Lobby: beide nacheinander, nie zwei zugleich, danach weg", meist == 1 and #l == 2 and GS.gegruesst == vor + 2 and karten() == 0, table.concat(l, " | "))
	-- Schalter hin und her: nicht noch einmal
	schickt(a, "kaufTeil", "schild_vip", false)
	schickt(a, "kaufTeil", "schild_vip", true)
	M.lauf(7)
	pruefe("Schild aus und wieder an: keine zweite Begrüßung", GS.gegruesst == vor + 2)
	-- ich selbst
	X.fertig(ich, "ja", nil, 902)
	schickt(ich, "kaufTeil", "schild_vip", true)
	local selbst = ""
	M.lauf(6, function() for _, k in ort:GetChildren() do if k.Name == "Gruss" then selbst = k.Satz.Text end end end)
	pruefe("Der Käufer selbst wird mit eigenem Satz begrüßt", selbst == "Schön, dass du da bist!" or selbst == "Good to see you!", selbst)
	-- Beginnt das Match, verschwindet die Karte sofort
	kaeufer("Dritter", 6603)
	M.lauf(1)
	local da = karten()
	phase = "spiel"
	M.lauf(0.5)
	pruefe("Das Match beginnt: Die Karte verschwindet sofort", da == 1 and karten() == 0, da .. " / " .. karten())
	-- ohne Kauf
	phase = "pause"
	local v2 = GS.gegruesst
	kommt("Ohne", 6604)
	M.lauf(4)
	pruefe("Ohne Kauf keine Begrüßung", GS.gegruesst == v2 and karten() == 0)
	for _, id in { 6601, 6602, 6603, 6604 } do
		local x = Sp:GetPlayerByUserId(id)
		if x then Sp.PlayerRemoving:Fire(x) x.Parent = nil end
	end
end
GS.lage = lageEcht
fehlerZeigen("Ware")

-- ---------- 6) Nachtschicht auf der dunkelsten Karte: mindestens so gut zu sehen wie der gewöhnliche Roboter ----------
-- Nachgerechnet: Ambient-Licht und Belichtung der Karte, Farbabstand (CIELAB) jedes Bildpunkts zu den häufigsten Farben der Karte; „gut sichtbar“ = Abstand ab 20
do
	local Li, KB = game:GetService("Lighting"), hol("shared/Kartenbild")
	local function lum(r: number, g: number, b: number): number return 0.2126 * r ^ 2.2 + 0.7152 * g ^ 2.2 + 0.0722 * b ^ 2.2 end
	local function lab(r: number, g: number, b: number): (number, number, number)
		local function f(t: number): number return if t > 0.008856 then t ^ (1 / 3) else 7.787 * t + 16 / 116 end
		local x, y, z = f((0.4124 * r + 0.3576 * g + 0.1805 * b) / 0.9505), f(0.2126 * r + 0.7152 * g + 0.0722 * b), f((0.0193 * r + 0.1192 * g + 0.9505 * b) / 1.089)
		return 116 * y - 16, 500 * (x - y), 200 * (y - z)
	end
	local dunkelste: any, karten6 = nil, {} :: { any }
	for nr = 1, #D.KARTEN do
		if not pcall(Karten.bauen, nr) then continue end
		local w: { [string]: any } = {}
		local bild = KB.fuer(D.KARTEN[nr].name or D.KARTEN[nr].n)
		if bild and bild.licht then for k, v in bild.licht.hoch do w[k] = v end end
		local am, k = w["Lighting.Ambient"] or Li.Ambient, 2 ^ (w["Lighting.ExposureCompensation"] or Li.ExposureCompensation)
		local topf, reihe, hell, summe = {} :: { [string]: any }, {}, 0, 0
		for _, p in Karten.ordner:GetDescendants() do
			if not p:IsA("BasePart") or (p.Transparency or 0) >= 0.3 or p.Position.Y <= -3 or p.Position.Y >= 14 or math.abs(p.Position.X) >= 120 or math.abs(p.Position.Z) >= 70 or p.Material == M.Enum.Material.Neon then continue end
			local g, c = p.Size, p.Color
			local a = if g.Y < 1.5 then g.X * g.Z else math.max(g.X, g.Z) * math.min(g.Y, 8)
			if a <= 40 then continue end
			a = math.min(a, 6000)
			hell += lum(c.R * am.R, c.G * am.G, c.B * am.B) * k * a
			summe += a
			local name = string.format("%d %d %d", c.R * 24, c.G * 24, c.B * 24)
			if not topf[name] then
				topf[name] = { 0, 0, 0, 0 }
				table.insert(reihe, topf[name])
			end
			local t = topf[name]
			t[1] += c.R * a t[2] += c.G * a t[3] += c.B * a t[4] += a
		end
		hell /= math.max(1, summe)
		local karte6 = { name = D.KARTEN[nr].name or D.KARTEN[nr].n, hell = hell, am = am, k = k, reihe = reihe }
		table.insert(karten6, karte6)
		if not dunkelste or hell < dunkelste.hell then dunkelste = karte6 end
	end
	local m, farben, weiss = dunkelste, {} :: { any }, 1
	-- ab hier wird mit dem Licht und den Farben dieser Karte gerechnet
	local function nimm(karte: any)
	m, farben = karte, {}
	weiss = m.k * 0.9 / math.max(0.25, m.k * lum(m.am.R, m.am.G, m.am.B) * 2.2)
	table.sort(m.reihe, function(a, b) return a[4] > b[4] end)
	local da = 0
	for i = 1, math.min(16, #m.reihe) do da += m.reihe[i][4] end
	for i = 1, math.min(16, #m.reihe) do
		local t = m.reihe[i]
		local L, A, B = lab((t[1] / t[4] * m.am.R) ^ 2.2 * weiss, (t[2] / t[4] * m.am.G) ^ 2.2 * weiss, (t[3] / t[4] * m.am.B) ^ 2.2 * weiss)
		farben[i] = { L, A, B, t[4] / da }
	end
	end
	nimm(dunkelste)
	-- Bildpunkte einer Figur (r, g, b, leuchtet): einmal malen, auf jeder Karte neu bewerten
	local function punkte(f: any): { { number } }
		local aus = {}
		local l = Umriss.lesen(f)
		local nl = {}
		for i, p in l do
			nl[i] = table.clone(p)
			local v = if p.neon then 1 else 0
			nl[i].cr, nl[i].cg, nl[i].cb = v, v, v
		end
		for _, dreh in { 0, 1.6, 3.14 } do
			local b, h = 32, 42
			local tief, bild = Umriss.malen(l, dreh, 0.05, b, h, 3, 2.7, true)
			local _, neon = Umriss.malen(nl, dreh, 0.05, b, h, 3, 2.7, false)
			for i = 0, b * h - 1 do
				if buffer.readf32(tief, i * 4) >= 1e8 then continue end
				local r, g, q = buffer.readf32(bild, i * 12), buffer.readf32(bild, i * 12 + 4), buffer.readf32(bild, i * 12 + 8)
				table.insert(aus, { r, g, q, buffer.readf32(neon, i * 12) })
			end
		end
		f:Destroy()
		return aus
	end
	local function wert(aus: { { number } }): number
		local gut, zahl = 0, 0
		for _, y in aus do
				local r, g, q = y[1], y[2], y[3]
				local L, A, B
				if y[4] > 0.5 then L, A, B = lab(math.min(1.4, r ^ 2.2 * 1.3), math.min(1.4, g ^ 2.2 * 1.3), math.min(1.4, q ^ 2.2 * 1.3))
				else L, A, B = lab((r * m.am.R) ^ 2.2 * weiss, (g * m.am.G) ^ 2.2 * weiss, (q * m.am.B) ^ 2.2 * weiss) end
				zahl += 1
				for _, x in farben do if (L - x[1]) ^ 2 + (A - x[2]) ^ 2 + (B - x[3]) ^ 2 >= 400 then gut += x[4] end end
		end
		return gut / zahl * 100
	end
	local function sichtbar(f: any): number return wert(punkte(f)) end
	local standard = 0
	for _, hex in D.FARBEN do standard += sichtbar(figur(0, { farbe = hex })) / #D.FARBEN end
	local text = ""
	local gratis: { { { number } } } = {}
	for i = 1, #D.SKINS - 1 do
		if not D.SKINS[i + 1] then continue end
		local f = figur(i)
		local k = SB.anziehen(f, i, 2, true)
		if k then k.bild(3.3, 0) end
		table.insert(gratis, punkte(f))
	end
	-- Bis R-4.2 war der Containerhafen die dunkelste Karte (dort: höchstens 2 Punkte unter dem gewöhnlichen Roboter). Seit er am Morgen spielt, ist es der
	-- Dachgarten: viel heller, warme Farben, fast jeder Skin ist dort gut zu sehen. Maßstab sind darum auch die Gratis-Skins
	local gratisDunkel = {}
	for _, q in gratis do table.insert(gratisDunkel, wert(q)) end
	beides("Dunkelste Karte: Nachtschicht ist auf jeder Stufe und ganz weit weg keine Tarnung (höchstens 8 Punkte unter dem gewöhnlichen Roboter, mindestens zehn Gratis-Skins sind schlechter zu sehen)", function(): string
		local falsch = ""
		if text ~= "" then print("      gemessen – " .. text) end
		text = string.format("%s: gewöhnlich %.1f %%", m.name, standard)
		for stufe = 0, 3 do
			local f = figur(1002)
			if stufe > 0 then SB.anziehen(f, 1002, stufe, true).bild(3.3, 0) end
			local v = sichtbar(f)
			text ..= string.format(", Stufe %d %.1f %%", stufe, v)
			local schlechter = 0
			for _, q in gratisDunkel do if q < v then schlechter += 1 end end
			if v < standard - 8 or schlechter < 10 then falsch ..= string.format("Stufe %d nur %.1f statt %.1f, schlechter sind %d; ", stufe, v, standard, schlechter) end
		end
		return falsch
	end, function()
		local st = D.SKINS[1003]
		local a, b, c = st.c1, st.c2, st.arm
		-- die häufigsten Farben genau dieser Karte (ein festes Braun taugte nur, solange der Dachgarten die dunkelste war)
		local function hex(i: number): string
			local t = m.reihe[math.min(i, #m.reihe)]
			return string.format("#%02x%02x%02x", t[1] / t[4] * 255, t[2] / t[4] * 255, t[3] / t[4] * 255)
		end
		st.c1, st.c2, st.arm = hex(1), hex(2), hex(3)
		return function() st.c1, st.c2, st.arm = a, b, c end
	end)
	print("      Gegenprobe (dunkler Lack) – " .. text)
	-- Alle Karten, auch die hellen: Auf hellem Boden ist er schlechter zu sehen als der gewöhnliche Roboter. Das ist erlaubt, solange einige
	-- Gratis-Skins dort noch schlechter zu sehen sind und er nie unter 70 % fällt: So ist er nie eine Tarnung für Geld
	local text2 = ""
	local gewoehnlich = {}
	for _, hex in D.FARBEN do table.insert(gewoehnlich, punkte(figur(0, { farbe = hex }))) end
	beides("Alle Karten, auch die hellen: Nachtschicht ist auf jeder Stufe zu mindestens 70 % zu sehen, höchstens 17 Punkte schlechter als der gewöhnliche Roboter, und mindestens drei Gratis-Skins sind noch schlechter zu sehen", function(): string
		local falsch, tief, eng = "", { 999, "" } :: { any }, { 999, "" } :: { any }
		local nacht = {}
		for stufe = 0, 3 do
			local f = figur(1002)
			if stufe > 0 then SB.anziehen(f, 1002, stufe, true).bild(3.3, 0) end
			nacht[stufe] = punkte(f)
		end
		for _, karte in karten6 do
			nimm(karte)
			local v = 999
			for stufe = 0, 3 do v = math.min(v, wert(nacht[stufe])) end
			local schlechter = 0
			for _, g in gratis do if wert(g) < v then schlechter += 1 end end
			if v < tief[1] then tief = { v, karte.name } end
			if schlechter < eng[1] then eng = { schlechter, karte.name } end
			local normal = 0
			for _, q in gewoehnlich do normal += wert(q) / #gewoehnlich end
			if v < 70 or v < normal - 17 or schlechter < 3 then falsch ..= string.format("%s %.0f %% (gewöhnlich %.0f), schlechter sind %d; ", karte.name, v, normal, schlechter) end
		end
		if text2 == "" then text2 = string.format("%d Karten, %d Gratis-Skins; am schlechtesten %.0f %% (%s); auf %s sind noch %d Gratis-Skins schlechter zu sehen", #karten6, #gratis, tief[1], tief[2], eng[2], eng[1]) end
		return falsch
	end, function()
		local st = D.SKINS[1003]
		local a, b, c = st.c1, st.c2, st.arm
		st.c1, st.c2, st.arm = "#b9a98c", "#a89a80", "#b0a084" -- Sandfarbe: auf der Wüste kaum zu sehen
		return function() st.c1, st.c2, st.arm = a, b, c end
	end)
	print("      gemessen – " .. text2)
end
fehlerZeigen("Sichtbarkeit")
print(if ok then "Alle " .. n .. " Ware-Prüfungen bestanden" else "FEHLER in den Ware-Prüfungen")
if not ok then error("Ware-Prüfungen fehlgeschlagen") end
