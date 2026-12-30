-- ===== Kartenbild-Prüfungen =====
-- Das neue Aussehen darf nur aussehen: Wege, Startpunkte, feste Blöcke, Hüllen und Sichtlinien bleiben, jede andere Karte bleibt ganz, wie sie war,
-- und nach der Karte (oder nach einem Wechsel der Grafikstufe) steht das Licht wieder genau auf den Werten des Servers.
if not game:GetService("Players").LocalPlayer then M.spieler("Probe", 1, true) end
local Karten, D, KB = holen("server/Karten"), holen("shared/Daten"), holen("shared/Kartenbild")
local Lei, Zier, MW, Fe = holen("client/Leistung"), holen("client/Zierwerk"), holen("client/Mauerwerk"), holen("client/Ferne")
local KL, An = holen("client/Kartenlicht"), holen("client/Anbau")
local Lighting = game:GetService("Lighting")
local typeof = M.typeof
local gut, schlecht = 0, 0
local function pruefe(was: string, ok: boolean, mehr: string?)
	if ok then gut += 1 else schlecht += 1 end
	print((if ok then "  ✓ " else "  ✗ ") .. was .. (if mehr and mehr ~= "" then "  (" .. mehr .. ")" else ""))
end
local function kurz(l: { string }): string return #l .. (if #l > 0 then ": " .. table.concat(l, "; ", 1, math.min(6, #l)) else "") end
-- Das Raketenfeld hat seit dem 29.12. auch ein eigenes Bild (shared/BildFeld.luau), geprüft in tests/rkbild.sh. Hier steht es ohne sein Bild für „eine Karte ohne eigenes Aussehen“
KB.BILD[D.RAKETENKARTE.n] = nil
local ALLE_BILDER = table.clone(KB.BILD)
if NUR_KARTEN ~= "" then for n in ALLE_BILDER do if not string.find("," .. NUR_KARTEN .. ",", "," .. n .. ",", 1, true) then KB.BILD[n] = nil end end end
local BILD = table.clone(KB.BILD)
local namen, nummer = {}, {}
for i, m in D.KARTEN do
	nummer[m.n] = i
	if BILD[m.n] then table.insert(namen, m.n) end
end
table.sort(namen)
assert(#namen > 0, "Keine dieser Karten hat ein Bild: " .. NUR_KARTEN)
local OHNE = 0 -- eine Karte ohne eigenes Bild (haben alle eins: das Raketenfeld)
for i = #D.KARTEN, 1, -1 do if not BILD[D.KARTEN[i].n] then OHNE = i end end
local function mit(an: boolean) for n, b in BILD do KB.BILD[n] = if an then b else nil end end
local function zahl(v: any): string return string.format("%.3f", v or 0) end
local function cfText(cf: any): string
	local p, r, u = cf.Position, cf.RightVector, cf.UpVector
	return zahl(p.X) .. "/" .. zahl(p.Y) .. "/" .. zahl(p.Z) .. "/" .. zahl(r.X) .. "/" .. zahl(r.Y) .. "/" .. zahl(r.Z) .. "/" .. zahl(u.X) .. "/" .. zahl(u.Y) .. "/" .. zahl(u.Z)
end
local function halb(o: any, g: any): (number, number, number)
	local r, u, l = o.RightVector, o.UpVector, o.LookVector
	return (math.abs(r.X) * g.X + math.abs(u.X) * g.Y + math.abs(l.X) * g.Z) / 2, (math.abs(r.Y) * g.X + math.abs(u.Y) * g.Y + math.abs(l.Y) * g.Z) / 2, (math.abs(r.Z) * g.X + math.abs(u.Z) * g.Y + math.abs(l.Z) * g.Z) / 2
end
-- Alles, was Körper, Weg und Schuss betrifft (art 1), oder auch das Aussehen (art 2)
local function lesen(art: number): { string }
	local l = {}
	for i, t in workspace.Karte:GetDescendants() do
		local s = t.ClassName .. " " .. t.Name
		if art == 1 and (t.Name == "Eiszapfen" or t.Name == "Riesenzapfen") then -- laufen spitz zu, statt Klötze zu sein: Es zählt der Kasten, den sie füllen, und dass sie nie fest sind
			local hx, hy, hz = halb(t.CFrame, t.Size)
			local p = t.Position
			s ..= " " .. zahl(p.X) .. "/" .. zahl(p.Y) .. "/" .. zahl(p.Z) .. " " .. zahl(hx) .. "/" .. zahl(hy) .. "/" .. zahl(hz) .. " " .. tostring(t.CanCollide) .. tostring(t.CanQuery) .. tostring(t.CanTouch) .. tostring(t.Anchored)
		elseif t:IsA("BasePart") then
			s ..= " " .. zahl(t.Size.X) .. "/" .. zahl(t.Size.Y) .. "/" .. zahl(t.Size.Z) .. " " .. cfText(t.CFrame) .. " " .. tostring(t.CanCollide) .. tostring(t.CanQuery) .. tostring(t.CanTouch) .. tostring(t.Anchored) .. tostring(t.Shape)
			if art == 2 then s ..= " " .. zahl(t.Color.R) .. zahl(t.Color.G) .. zahl(t.Color.B) .. tostring(t.Material) .. zahl(t.Transparency) .. zahl(t.Reflectance) .. tostring(t.CastShadow) end
		elseif art == 2 and t.ClassName == "PointLight" then
			s ..= zahl(t.Range) .. zahl(t.Brightness) .. tostring(t.Enabled)
		elseif art == 2 and t.ClassName == "ParticleEmitter" then
			s ..= zahl(t.Rate) .. zahl(t.LightInfluence)
		end
		l[i] = s
	end
	return l
end
local function gleich(a: { string }, b: { string }): string?
	if #a ~= #b then return #a .. " statt " .. #b .. " Dinge" end
	for i = 1, #a do
		if a[i] ~= b[i] then return a[i] .. " statt " .. b[i] end
	end
	return nil
end
local function lichtText(): string return KB.lesen() end
-- Spielereien suchen sich ihren Platz nach den Bildern und Bögen an der Wand, hängen vorher und nachher also woanders. Der Vergleich gilt der Karte, darum bleiben sie hier weg
if not MIT_SPIELEREIEN then holen("server/Spielereien").karte = function() end end
local function bauen(nr: number) if nr == 0 then Karten.bauen(1, D.RAKETENKARTE) else Karten.bauen(nr) end end
local Ton, SD, KS = holen("client/Ton"), holen("shared/StoffDaten"), holen("client/Kartenstoff")
-- Bilder laden und alle Teile umstellen lassen. false = wurde nie fertig
local function stoffeDa(): boolean
	for _ = 1, 3000 do
		KS.pruefen()
		if KS.ruht() then return true end
		M.lauf(0.03)
	end
	return false
end
-- Der Rechner des Spielers: alles bauen lassen
local function fertig(): boolean
	for _ = 1, 2500 do
		Zier.pruefen() MW.pruefen() Fe.pruefen() An.pruefen()
		M.lauf(0.03)
		if workspace:FindFirstChild("Karte") == nil or Lei.stufe <= 1 then return true end
		if Zier.fertig and MW.fertig and Fe.fertig and An.fertig then
			stoffeDa()
			return true
		end
	end
	return false
end

local MaterialService = game:GetService("MaterialService")
-- Zierrat, den ein Anstrich mit „fort“ wegnimmt: Für den Vergleich Teil für Teil nur verstecken und merken, sonst verrutscht die Reihenfolge
local echtWeg = KB.wegnehmen
local versteckt: { any } = {}
local function verstecken(an: boolean)
	KB.wegnehmen = if an then function(t: any) t.Transparency = 1 table.insert(versteckt, t) end else echtWeg
end
verstecken(true)
-- Der Stoff, der für die Reibung zählt
local function griff(t: any): any return if t.CustomPhysicalProperties then t.CustomPhysicalProperties.a[1] else t.Material end

-- ---------- 1. Karten mit neuem Aussehen: dieselben Körper ----------
local anders = 0 -- so viele Blöcke klängen ohne den Zettel „Tritt“ lauter oder leiser als vorher
for _, n in namen do
	local nr = nummer[n]
	mit(false)
	bauen(nr)
	local a1, l1 = lesen(1), lichtText()
	local s1, w1 = {}, {}
	for i = 1, 40 do math.randomseed(i) local p = Karten.startpunkt(1 + i % 2, {}) s1[i] = cfText(M.CFrame.new(p)) end
	local f1 = #lesen(2)
	mit(true)
	bauen(nr)
	local a2, l2 = lesen(1), lichtText()
	for i = 1, 40 do math.randomseed(i) local p = Karten.startpunkt(1 + i % 2, {}) w1[i] = cfText(M.CFrame.new(p)) end
	pruefe(n .. ": jeder Block, jede Hülle, jede Zierde steht gleich, ist gleich groß und gleich fest", gleich(a2, a1) == nil and #a1 > 2000 and f1 == #a1, gleich(a2, a1) or #a1 .. " Dinge")
	pruefe(n .. ": dieselben Startpunkte", gleich(w1, s1) == nil, gleich(w1, s1))
	pruefe(n .. ": Der Server stellt dasselbe Licht ein wie bisher", l1 == l2)
	pruefe(n .. ": Die Karte meldet ihr Bild", workspace.Karte:GetAttribute("Bild") == n and #string.split(Lighting:GetAttribute("Grundlicht"), ";") == #KB.WERTE)
	-- Reibung und Lautstärke der Schritte hängen am Stoff: Beides gehört zum Spiel und bleibt
	do
		local stoffe, glatt, leise, spitz, zapfen = {}, {}, {}, 0, 0
		mit(false)
		bauen(nr)
		for i, t in workspace.Karte:GetDescendants() do if t:IsA("BasePart") then stoffe[i] = { griff(t), t.Material } end end
		mit(true)
		bauen(nr)
		local gewechselt, lautOhne = 0, 0
		for i, t in workspace.Karte:GetDescendants() do
			if not t:IsA("BasePart") then continue end
			if t.CanCollide then
				if t.Material ~= stoffe[i][2] then gewechselt += 1 end
				if griff(t) ~= stoffe[i][1] then table.insert(glatt, t.Name .. " " .. tostring(griff(t)) .. " statt " .. tostring(stoffe[i][1])) end
				local v, w = (Ton.BODEN[stoffe[i][2]] or { 1, 1 })[2], Ton.klangAuf(t, t.Material)[2]
				if math.abs(w - v) > 1e-6 then table.insert(leise, t.Name .. " " .. w .. " statt " .. v) end
				local mitBild = SD.VARIANTEN[t:GetAttribute(KB.STOFF) or ""]
				if mitBild then -- mit Bild steht man auf dem Material seines Stoffs
					KB.zeigen(t)
					w = Ton.klangAuf(t, t.Material)[2]
					if t.Material ~= mitBild[1] or math.abs(w - v) > 1e-6 then table.insert(leise, t.Name .. " mit Bild " .. w .. " statt " .. v) end
					KB.verbergen(t)
				end
				-- Gegenprobe: ohne den Zettel am Block, nur nach dem Material unter den Füßen
				if math.abs(Ton.klang(if mitBild then mitBild[1] else t.Material)[2] - v) > 1e-6 then lautOhne += 1 end
			end
			if t.Name == "Eiszapfen" or t.Name == "Riesenzapfen" then
				zapfen += 1
				if (t.Shape == M.Enum.PartType.Wedge or t.Shape == M.Enum.PartType.CornerWedge) and t.CFrame.UpVector.Y < -0.99 then spitz += 1 end
			end
		end
		pruefe(n .. ": Jeder feste Block ist so griffig oder glatt wie vorher, auch wenn er jetzt aus anderem Stoff ist", #glatt == 0 and gewechselt > 10, gewechselt .. " mit neuem Stoff, falsch " .. kurz(glatt))
		pruefe(n .. ": Schritte sind auf jedem festen Block genauso laut wie vorher (daran hört man Gegner)", #leise == 0, "ohne den Zettel „Tritt“ wären " .. lautOhne .. " Blöcke anders laut; falsch " .. kurz(leise))
		anders += lautOhne
		pruefe(n .. ": Alle Eiszapfen laufen nach unten spitz zu", spitz == zapfen, spitz .. " von " .. zapfen)
		do
			local klotz = 0
			mit(false)
			bauen(nr)
			for _, t in workspace.Karte:GetDescendants() do if (t.Name == "Eiszapfen" or t.Name == "Riesenzapfen") and t.Shape == M.Enum.PartType.Block then klotz += 1 end end
			pruefe("Gegenprobe: Ohne eigenes Bild wären es Klötze", klotz == zapfen, klotz .. " Klötze")
			mit(true)
			bauen(nr)
		end
		local b = workspace.Karte.Boden
		local eigenerGriff = b.CustomPhysicalProperties ~= nil
		b.CustomPhysicalProperties = nil
		local vorher = stoffe[table.find(workspace.Karte:GetDescendants(), b)]
		-- nur, wo das Bild für den Stoff des Bodens einen eigenen Klang nennt (Neon-Distrikt nennt ihn nur für Schwellen und Dächer); verglichen wird mit dem Boden von vorher
		if eigenerGriff and (BILD[n].schritt or {})[b.Material] then pruefe("Gegenprobe: ohne die Angabe wäre der Boden griffiger, und ohne den eigenen Klang wären Schritte leiser", griff(b) ~= vorher[1] and (Ton.BODEN[b.Material] or { 1, 1 })[2] < (Ton.BODEN[vorher[2]] or { 1, 1 })[2]) end
		mit(true)
		bauen(nr)
	end
	-- Gegenprobe: Ein verschobenes Teil fällt auf
	local w = workspace.Karte:FindFirstChild("Wand")
	w.CFrame *= M.CFrame.new(0.01, 0, 0)
	pruefe("Gegenprobe: ein um 0,01 Studs verschobener Block fällt auf", gleich(lesen(1), a1) ~= nil)
	-- unsichtbar oder weg darf nur werden, was flacher Zierrat ohne Trefferfläche ist
	local weg, da = {}, {}
	mit(false)
	bauen(nr)
	for i, t in workspace.Karte:GetDescendants() do da[i] = not t:IsA("BasePart") or t.Transparency >= 1 end
	mit(true)
	table.clear(versteckt)
	bauen(nr)
	local ZIER = { Lichthof = true, Eisriss = true, Streifen = true, Pfuetze = true, Schneefleck = true, Eingefrorenes = true, Fassade = true, Detail = true }
	for _, a in BILD[n].anstrich do if a.fort or a.weg then for _, name in a.namen or {} do ZIER[name] = true end end end -- fest oder Ziel darf davon keins sein
	local fest, alleTeile = 0, 0
	for i, t in workspace.Karte:GetDescendants() do
		if not t:IsA("BasePart") then continue end
		alleTeile += 1
		if t.CanCollide or t.CanQuery then fest += 1 end
		if t.Transparency >= 1 and not da[i] and (not ZIER[t.Name] or t.CanCollide or t.CanQuery) then table.insert(weg, t.Name) end
	end
	local zier = #versteckt
	pruefe(n .. ": Nur Zierrat ohne Trefferfläche ist weg, nichts Festes", #weg == 0, zier .. " Zierteile, falsch " .. kurz(weg))
	-- im echten Spiel fallen genau diese Teile weg, alle festen bleiben
	verstecken(false)
	bauen(nr)
	local fest2, alle2 = 0, 0
	for _, t in workspace.Karte:GetDescendants() do
		if not t:IsA("BasePart") then continue end
		alle2 += 1
		if t.CanCollide or t.CanQuery then fest2 += 1 end
	end
	verstecken(true)
	pruefe(n .. ": Im Spiel fehlen genau diese Zierteile, jedes feste Teil bleibt", fest2 == fest and alle2 == alleTeile - zier and fest > 100, alleTeile .. " → " .. alle2 .. " Teile, fest " .. fest .. " → " .. fest2)
	do -- Gegenprobe: ein Anstrich, der eine feste Wand wegnehmen will, tut nichts
		local o = M.Instance.new("Folder")
		local w = M.Instance.new("Part")
		w.Name, w.CanCollide, w.Parent = "Wand", true, o
		KB.wegnehmen = echtWeg
		KB.anstreichen(o, { anstrich = { { namen = { "Wand" }, fort = true } } } :: any)
		local steht = #o:GetChildren() == 1
		w.CanCollide, w.CanQuery = false, false
		KB.anstreichen(o, { anstrich = { { namen = { "Wand" }, fort = true } } } :: any)
		pruefe("Gegenprobe: Eine feste Wand lässt sich nicht wegnehmen, dieselbe ohne Trefferfläche schon", steht and #o:GetChildren() == 0)
		verstecken(true)
	end
end

if #namen > 2 then pruefe("Gegenprobe: Nur nach dem Material gefragt, wären Schritte auf einigen Blöcken lauter oder leiser", anders > 0, anders .. " Blöcke") end
do
	-- Im Spiel fragt Ton.luau, auf welchem Block man steht: Auf einem Block mit Zettel zählt der alte Stoff, auf einer Karte ohne eigenes Bild wird gar nicht gefragt
	local figur, karteVor = M.Instance.new("Model"), M.karte
	M.karte = function() return workspace:FindFirstChild("Karte") end
	figur.Parent = workspace
	for _, n in namen do -- die erste Karte mit genug Kisten, die einen Zettel haben
		bauen(nummer[n])
		local gefunden, richtig = 0, 0
		for _, t in workspace.Karte:GetDescendants() do
			if t:IsA("BasePart") and t.Name == "Kiste" and t.CanCollide and t.CanQuery and t:GetAttribute(KB.TRITT) and t.CFrame.UpVector.Y > 0.99 and gefunden < 40 then
				local b = Ton.unterMir(figur, t.Position + M.Vector3.new(0, t.Size.Y / 2 + 3, 0))
				gefunden += 1
				if b == t and Ton.klangAuf(b, t.Material)[2] == (Ton.BODEN[M.Enum.Material[t:GetAttribute(KB.TRITT)]] or { 1, 1 })[2] then richtig += 1 end
			end
		end
		if gefunden > 5 then
			pruefe(n .. ": Wer auf einer Kiste steht, steht für den Klang auf dieser Kiste", richtig >= gefunden * 0.7, richtig .. " von " .. gefunden .. ", auf den übrigen steht noch etwas")
			break
		end
	end
	bauen(OHNE)
	pruefe("Auf einer Karte ohne eigenes Bild wird nicht gefragt, alles klingt wie bisher", Ton.unterMir(figur, M.Vector3.new(0, 5, 0)) == nil)
	figur:Destroy()
	M.karte = karteVor
end

-- ---------- Gesprühte Bilder: dieselben Motive in denselben Farben wie vorher ----------
do
	local G = holen("client/Graffiti")
	local falsch, zahl, ohneZettel = {}, 0, 0
	for _, n in namen do
		local nr = nummer[n]
		local welt = D.KARTEN[nr].th
		local function wahl(ohne: boolean?): { string }
			local traeger = {}
			for _, t in workspace.Karte:GetDescendants() do
				if t:IsA("BasePart") and t:GetAttribute("Graffiti") then
					if ohne then t:SetAttribute("AlteWand", nil) end
					table.insert(traeger, t)
				end
			end
			local l = {}
			for i, e in G.zuordnen(traeger, welt) do l[i] = e.motiv.n .. " in " .. e.farben end
			return l
		end
		mit(false)
		bauen(nr)
		local alt = wahl()
		mit(true)
		bauen(nr)
		local neu, blind = wahl(), wahl(true)
		zahl += #alt
		for i, a in alt do
			if neu[i] ~= a then table.insert(falsch, n .. " " .. i .. ": " .. tostring(neu[i]) .. " statt " .. a) end
			if blind[i] ~= a then ohneZettel += 1 end
		end
	end
	pruefe("Gesprühte Bilder: dieselben Motive in denselben Farben wie auf den alten Karten", #falsch == 0 and zahl > 3, zahl .. " Bilder, falsch " .. kurz(falsch))
	if #namen > 5 then pruefe("Gegenprobe: Ohne die gemerkte alte Wandfarbe wechselten einige die Farbe", ohneZettel > 0, tostring(ohneZettel)) end
end

-- ---------- 2. Alle anderen Karten: gar nichts anders ----------
do
	local anders, zahlen = {}, 0
	local liste = { 0 }
	for i, m in D.KARTEN do if not BILD[m.n] then table.insert(liste, i) end end
	for _, nr in liste do
		mit(false)
		bauen(nr)
		local a, l = lesen(2), lichtText()
		mit(true)
		bauen(nr)
		local b, k = lesen(2), lichtText()
		zahlen += #a
		if gleich(a, b) or l ~= k or workspace.Karte:GetAttribute("Bild") ~= nil then table.insert(anders, (if nr == 0 then "Raketenfeld" else D.KARTEN[nr].n) .. " " .. (gleich(a, b) or "Licht")) end
	end
	pruefe("Alle anderen Karten und das Raketenfeld bleiben Teil für Teil, wie sie waren (Farbe, Stoff, Lampen, Licht)", #anders == 0, if #anders == 0 then #liste .. " Karten, " .. zahlen .. " Dinge" else kurz(anders))
end

verstecken(false) -- ab hier wie im Spiel

-- ---------- 3. Licht: über das des Servers und wieder zurück ----------
Lei.start()
KL.start()
local function lichtFalsch(soll: string): string?
	local s = KB.werte(soll)
	for k, v in KB.werte(KB.lesen()) do
		local w = s[k]
		if typeof(v) == "Color3" then
			if math.abs(v.R - w.R) + math.abs(v.G - w.G) + math.abs(v.B - w.B) > 1e-3 then return k end
		elseif math.abs(v - w) > 1e-3 then
			return k .. " " .. v .. " statt " .. w
		end
	end
	return nil
end
local function ordnerZahl(n: string): number
	local z = 0
	for _, k in workspace:GetChildren() do if k.Name == n then z += 1 end end
	return z
end
do
	local falsch, wechsel = {}, 0
	for _, n in namen do
		for i, m in D.KARTEN do
			if BILD[m.n] then continue end
			for _, st in { 1, 2, 3 } do -- „Hoch“, „Mittel“, „Niedrig“
				if st > 1 and i > 6 then continue end
				Lei.setze(1)
				bauen(nummer[n])
				M.lauf(0.1)
				if KL.an ~= n or lichtFalsch(Lighting:GetAttribute("Grundlicht")) == nil then table.insert(falsch, n .. ": eigenes Licht fehlt") end
				Lei.setze(st)
				-- wie in Roblox: Was der Server zuletzt schon so gesetzt hatte, überträgt er nicht noch einmal
				local vorher = KB.werte(Lighting:GetAttribute("Grundlicht"))
				local ist = KB.werte(KB.lesen())
				bauen(i)
				for k, v in if KL.an then KB.werte(Lighting:GetAttribute("Grundlicht")) else {} do -- kam das neue Licht vor dem Abbau der alten Karte an?
					local alt = vorher[k]
					if (typeof(v) == "Color3" and v.R == alt.R and v.G == alt.G and v.B == alt.B) or (type(v) == "number" and math.abs(v - (alt :: number)) < 1e-6) then KB.setzen({ [k] = ist[k] }) end
				end
				M.lauf(0.1)
				wechsel += 1
				local f = lichtFalsch(Lighting:GetAttribute("Grundlicht"))
				if f or KL.an ~= nil or ordnerZahl("Kartenlicht") > 0 then table.insert(falsch, m.n .. " Stufe " .. st .. ": " .. tostring(f)) end
			end
		end
	end
	pruefe("Nach der Karte hat jede andere genau das Licht des Servers, auch wenn der Server gleiche Werte nicht noch einmal schickt", #falsch == 0, if #falsch == 0 then wechsel .. " Wechsel" else kurz(falsch))
end
do
	-- Gegenprobe: ohne Zurückstellen bliebe etwas stehen
	Lei.setze(1)
	local mitRand = namen[1] -- lieber eine Karte mit dunklen Ecken
	for _, n in namen do if BILD[n].rand then mitRand = n break end end
	bauen(nummer[mitRand])
	M.lauf(0.1)
	pruefe("Gegenprobe: Auf der neuen Karte weicht das Licht wirklich ab", lichtFalsch(Lighting:GetAttribute("Grundlicht")) ~= nil, lichtFalsch(Lighting:GetAttribute("Grundlicht")))
	Lei.setze(2)
	local f = lichtFalsch(Lighting:GetAttribute("Grundlicht"))
	local uhr = BILD[mitRand].licht.flach["Lighting.ClockTime"] or KB.werte(Lighting:GetAttribute("Grundlicht"))["Lighting.ClockTime"] -- eine Karte darf auf „Mittel“ eine eigene Uhrzeit nennen (Großstadt, Werkhalle: Tag statt Nacht)
	local uhrGleich = math.abs(Lighting.ClockTime - (uhr :: number)) < 1e-3
	pruefe("„Mittel“ behält den Sonnenstand (ohne Schatten würde der Boden sonst zu dunkel) und ist nicht dunkler als bisher", uhrGleich and (f ~= nil or next(BILD[mitRand].licht.flach) == nil) and Lighting.Ambient.G + 1e-4 >= KB.werte(Lighting:GetAttribute("Grundlicht"))["Lighting.Ambient"].G)
	Lei.setze(1)
	Karten.abbauen()
	M.lauf(0.1)
	pruefe("In der Lobby (keine Karte) gilt wieder das Licht des Servers", lichtFalsch(Lighting:GetAttribute("Grundlicht")) == nil and KL.an == nil, lichtFalsch(Lighting:GetAttribute("Grundlicht")))
	if BILD[mitRand].rand then
	local r = game:GetService("Players").LocalPlayer.PlayerGui:FindFirstChild("Kartenrand")
	pruefe("Die dunklen Bildecken sind dann auch weg", r ~= nil and r.Rand.Visible == false)
	-- Der Verlauf muss bis in die Ecken reichen. Ohne Streckung endet die Ellipse schon in der Mitte jeder Bildkante: ein dunkler Rahmen, in dem Gegner verschwinden
	local v = r and r.Rand:FindFirstChildOfClass("UIGradient")
	local function dunkel(x: number, y: number, streck: number): number -- x, y: −1 bis 1
		local e, k = math.min(1, math.sqrt(x * x + y * y) / streck), v.Transparency.a[1]
		for i = 2, #k do
			local p, q = k[i - 1].a, k[i].a
			if e <= q[1] + 1e-9 then return 1 - (p[2] + (q[2] - p[2]) * (e - p[1]) / (q[1] - p[1])) end
		end
		return 1 - k[#k].a[2]
	end
	pruefe("Dunkel sind nur die Ecken: an der Mitte der Bildkanten höchstens 6 %", v ~= nil and dunkel(1, 0, v.Scale) <= 0.06 and dunkel(0, 1, v.Scale) <= 0.06 and dunkel(1, 1, v.Scale) > 0.15, v and string.format("Kante %.0f %%, Ecke %.0f %%", dunkel(1, 0, v.Scale) * 100, dunkel(1, 1, v.Scale) * 100) or "")
	pruefe("Gegenprobe: ohne Streckung wären die Kanten schon ganz dunkel", v ~= nil and dunkel(1, 0, 1) > 0.15)
	end
end
-- Turmarena, Mondbasis und Dachgarten sind umgestellt, und die Turmarena sieht nicht mehr aus wie die Neonkreuzung
do
	local ohne = {}
	for _, n in { "Turmarena", "Mondbasis", "Dachgarten" } do
		if (NUR_KARTEN == "" or string.find("," .. NUR_KARTEN .. ",", "," .. n .. ",", 1, true)) and not ALLE_BILDER[n] then table.insert(ohne, n) end
	end
	pruefe("Turmarena, Mondbasis und Dachgarten haben ein eigenes Bild", #ohne == 0, "ohne " .. kurz(ohne))
	if NUR_KARTEN == "" or string.find(NUR_KARTEN, "Turmarena", 1, true) then
		-- Jeder Bereich hat seine Farbe: Mittel aller Hauswände im Norden, in der Mitte und im Süden (ohne die hellen Türme)
		Lei.setze(1)
		bauen(nummer["Turmarena"])
		M.lauf(0.2)
		local summe, zahlen = { M.Vector3.new(0, 0, 0), M.Vector3.new(0, 0, 0), M.Vector3.new(0, 0, 0) }, { 0, 0, 0 }
		for _, t in workspace.Karte:GetDescendants() do
			if not t:IsA("BasePart") or t.Name ~= "Wand" or (t.Size.Y > 13 and tostring(t.Shape) ~= "Enum.PartType.Cylinder") then continue end
			local i = if t.Position.Z < -15 then 1 elseif t.Position.Z > 15 then 3 else 2
			summe[i] += M.Vector3.new(t.Color.R, t.Color.G, t.Color.B)
			zahlen[i] += 1
		end
		local nord, mitte, sued = summe[1] / math.max(1, zahlen[1]), summe[2] / math.max(1, zahlen[2]), summe[3] / math.max(1, zahlen[3])
		local nah = math.min((nord - mitte).Magnitude, (nord - sued).Magnitude, (mitte - sued).Magnitude)
		pruefe("Turmarena: Norden, Mitte und Süden haben klar verschiedene Wandfarben, Norden warm, Süden kühl", nah > 0.1 and nord.X > nord.Z + 0.1 and sued.X < sued.Y,
			string.format("kleinster Abstand %.2f, Rot−Blau %.2f / %.2f / %.2f", nah, nord.X - nord.Z, mitte.X - mitte.Z, sued.X - sued.Z))
		local a, b = ALLE_BILDER["Turmarena"], ALLE_BILDER["Neonkreuzung"]
		local gleiche = {}
		if a and b then
			for _, v in KB.stoffe(a) do if table.find(KB.stoffe(b), v) then table.insert(gleiche, v) end end
		end
		pruefe("Turmarena und Neonkreuzung sind klar verschieden: Tag gegen Nacht, anderer Boden, wenig gleiche Oberflächen", a ~= nil and b ~= nil and a.licht.flach["Lighting.ClockTime"] ~= nil and b.licht.flach["Lighting.ClockTime"] == nil and #gleiche <= 4 and not table.find(KB.stoffe(b), "BD_Pflaster"), "gemeinsam " .. kurz(gleiche))
	end
end
-- Tempelhof, Kirschgarten und Tempelruinen sind umgestellt und sehen einander nicht ähnlich, obwohl zwei davon dieselbe Welt haben
do
	local drei = { "Tempelhof", "Kirschgarten", "Tempelruinen" }
	local function dran(n: string): boolean return NUR_KARTEN == "" or string.find("," .. NUR_KARTEN .. ",", "," .. n .. ",", 1, true) ~= nil end
	local ohne = {}
	for _, n in drei do if dran(n) and not ALLE_BILDER[n] then table.insert(ohne, n) end end
	pruefe("Tempelhof, Kirschgarten und Tempelruinen haben ein eigenes Bild", #ohne == 0, "ohne " .. kurz(ohne))
	-- Boden und Mauer, so wie sie auf der Karte liegen: Stoff und Farbe
	local mass, zeichen = {}, {}
	for _, n in drei do
		if not dran(n) then continue end
		Lei.setze(1)
		bauen(nummer[n])
		M.lauf(0.2)
		for _, t in workspace.Karte:GetDescendants() do
			if not t:IsA("BasePart") then continue end
			if t.Name == "Boden" then
				local f = KB.roh(t)
				mass[n] = { boden = tostring(t.MaterialVariant) .. "/" .. tostring(t.Material), farbe = M.Vector3.new(f.R, f.G, f.B) }
			elseif t.Name == "Papierstreifen" and (t.Transparency or 0) < 1 then
				table.insert(zeichen, t.Name)
			elseif t.Name == "Strohseil" or t.Name == "Toriitafel" then -- beide haben eine Hülle und bleiben deshalb stehen: als dunkles Holz wie die Balken daneben
				local f = KB.roh(t)
				if t.Material ~= M.Enum.Material.Wood or f.R > 0.55 then table.insert(zeichen, t.Name .. " sieht noch aus wie vorher") end
			end
		end
	end
	if dran(drei[1]) and dran(drei[2]) and dran(drei[3]) then
		local gleich = {}
		for i = 1, 3 do
			for j = i + 1, 3 do
				local a, b = drei[i], drei[j]
				if mass[a].boden == mass[b].boden then table.insert(gleich, a .. " und " .. b .. ": Boden " .. mass[a].boden) end
				local x, y = ALLE_BILDER[a], ALLE_BILDER[b]
				if not x or not y then table.insert(gleich, a .. " und " .. b .. ": kein Bild") continue end
				local gemeinsam = 0
				for _, v in KB.stoffe(x) do if table.find(KB.stoffe(y), v) then gemeinsam += 1 end end
				if gemeinsam > 5 then table.insert(gleich, string.format("%s und %s: %d gleiche Stoffe", a, b, gemeinsam)) end
				if x.mauerwerk.stil == y.mauerwerk.stil then table.insert(gleich, a .. " und " .. b .. ": Wandstil") end
			end
		end
		pruefe("Die drei haben verschiedene Böden, eigene Wandstile und höchstens fünf gemeinsame Oberflächen", #gleich == 0, kurz(gleich))
	end
	if dran("Kirschgarten") then pruefe("Am großen Tor im Kirschgarten hängen kein Papier, kein Strohseil und keine goldene Tafel (Zeichen eines Glaubens): Seil und Tafel sind schlichte Holzbalken", #zeichen == 0, kurz(zeichen)) end
end
-- Wüstenfort, Atomsiedlung und Kristallhöhle sind umgestellt und sehen einander nicht ähnlich, obwohl zwei davon dieselbe Welt haben
do
	local drei = { "Wüstenfort", "Atomsiedlung", "Kristallhöhle" }
	local function dran(n: string): boolean return NUR_KARTEN == "" or string.find("," .. NUR_KARTEN .. ",", "," .. n .. ",", 1, true) ~= nil end
	local ohne = {}
	for _, n in drei do if dran(n) and not ALLE_BILDER[n] then table.insert(ohne, n) end end
	pruefe("Wüstenfort, Atomsiedlung und Kristallhöhle haben ein eigenes Bild", #ohne == 0, "ohne " .. kurz(ohne))
	local mass, falsch, kristalle = {}, {}, 0
	for _, n in drei do
		if not dran(n) then continue end
		Lei.setze(1)
		bauen(nummer[n])
		M.lauf(0.2)
		stoffeDa() -- erst danach tragen die Teile ihre Oberfläche
		local holz, waende = 0, 0
		for _, t in workspace.Karte:GetDescendants() do
			if not t:IsA("BasePart") or (t.Transparency or 0) >= 1 then continue end
			if t.Name == "Boden" then
				mass[n] = tostring(t.MaterialVariant) .. "/" .. tostring(t.Material)
			elseif t.Name == "Wand" then
				waende += 1
				if t.Material == M.Enum.Material.WoodPlanks then holz += 1 end
			elseif n == "Kristallhöhle" then
				if t.Name == "Mond" then table.insert(falsch, "Mond in der Höhle") end
				if t.Name:find("^Kristall") and t.Material == M.Enum.Material.Neon then kristalle += 1 end
			end
		end
		if n == "Atomsiedlung" and holz * 2 < waende then table.insert(falsch, string.format("Atomsiedlung: nur %d von %d Wänden aus Holz", holz, waende)) end
		if n == "Wüstenfort" and holz > 0 then table.insert(falsch, "Wüstenfort: Wände aus Holz") end
	end
	if dran(drei[1]) and dran(drei[2]) and dran(drei[3]) then
		local gleich = {}
		for i = 1, 3 do
			for j = i + 1, 3 do
				local a, b = drei[i], drei[j]
				if mass[a] == mass[b] then table.insert(gleich, a .. " und " .. b .. ": Boden " .. mass[a]) end
				local x, y = ALLE_BILDER[a], ALLE_BILDER[b]
				if not x or not y then table.insert(gleich, a .. " und " .. b .. ": kein Bild") continue end
				local gemeinsam = 0
				for _, v in KB.stoffe(x) do if table.find(KB.stoffe(y), v) then gemeinsam += 1 end end
				if gemeinsam > 5 then table.insert(gleich, string.format("%s und %s: %d gleiche Stoffe", a, b, gemeinsam)) end
				if x.mauerwerk.stil == y.mauerwerk.stil then table.insert(gleich, a .. " und " .. b .. ": Wandstil") end
			end
		end
		pruefe("Fort, Siedlung und Höhle haben verschiedene Böden, eigene Wandstile und höchstens fünf gemeinsame Oberflächen", #gleich == 0, kurz(gleich))
		pruefe("Die Siedlung besteht aus Holzhäusern, das Fort nicht; in der Höhle scheint kein Mond", #falsch == 0, kurz(falsch))
		pruefe("Die Kristalle der Höhle leuchten weiter", kristalle > 100, tostring(kristalle))
		-- Fort und Siedlung teilen sich das Gelände ringsum (gleiche Welt, gleiche Größe), nicht aber dessen Farben
		local sand = {}
		for i, n in { drei[1], drei[2], drei[1] } do
			bauen(nummer[n])
			M.lauf(3)
			fertig()
			sand[i] = tostring(M.gelaendeFarben.Sand:ToHex())
		end
		pruefe("Die Dünen wechseln mit der Karte die Farbe, auch zwischen zwei Karten derselben Welt", sand[1] == sand[3] and sand[1] ~= sand[2], table.concat(sand, " "))
	end
end
-- Gletscher und Frostfestung sind umgestellt und sehen weder einander noch der Polarstation ähnlich, obwohl alle drei dieselbe Welt haben
do
	local drei = { "Gletscher", "Frostfestung", "Polarstation" }
	local function dran(n: string): boolean return NUR_KARTEN == "" or string.find("," .. NUR_KARTEN .. ",", "," .. n .. ",", 1, true) ~= nil end
	local ohne = {}
	for i = 1, 2 do if dran(drei[i]) and not ALLE_BILDER[drei[i]] then table.insert(ohne, drei[i]) end end
	pruefe("Gletscher und Frostfestung haben ein eigenes Bild", #ohne == 0, "ohne " .. kurz(ohne))
	if dran(drei[1]) and dran(drei[2]) then
		local boden, falsch = {}, {}
		for _, n in drei do
			Lei.setze(1)
			bauen(nummer[n])
			M.lauf(0.2)
			stoffeDa()
			local wand = {}
			for _, t in workspace.Karte:GetDescendants() do
				if not t:IsA("BasePart") or (t.Transparency or 0) >= 1 then continue end
				if t.Name == "Boden" then boden[n] = tostring(t.MaterialVariant) .. "/" .. tostring(t.Material) end
				if t.Name == "Wand" then wand[t.Material] = (wand[t.Material] or 0) + 1 end
				if n ~= drei[3] and (t.Name == "Lichthof" or t.Name == "Streifen") then table.insert(falsch, n .. ": " .. t.Name) end
			end
			local E = M.Enum.Material
			if n == drei[1] and ((wand[E.Ice] or 0) < 20 or wand[E.Brick]) then table.insert(falsch, "Gletscher: Wände nicht aus Eis") end
			if n == drei[2] and ((wand[E.Brick] or 0) < 90 or (wand[E.WoodPlanks] or 0) < 30 or wand[E.Ice] or wand[E.Metal]) then table.insert(falsch, "Frostfestung: Wände nicht aus Stein und Holz") end
		end
		pruefe("Der Gletscher besteht aus Eis, die Frostfestung aus Stein und Holz; keine Leuchtstreifen mehr", #falsch == 0, kurz(falsch))
		local gleich = {}
		for i = 1, 3 do
			for j = i + 1, 3 do
				local a, b = drei[i], drei[j]
				if boden[a] == boden[b] then table.insert(gleich, a .. " und " .. b .. ": Boden " .. boden[a]) end
				local x, y = ALLE_BILDER[a], ALLE_BILDER[b]
				if not x or not y then table.insert(gleich, a .. " und " .. b .. ": kein Bild") continue end
				local gemeinsam = 0
				for _, v in KB.stoffe(x) do if table.find(KB.stoffe(y), v) then gemeinsam += 1 end end
				if gemeinsam > 5 then table.insert(gleich, string.format("%s und %s: %d gleiche Stoffe", a, b, gemeinsam)) end
				if x.mauerwerk.stil == y.mauerwerk.stil then table.insert(gleich, a .. " und " .. b .. ": Wandstil") end
			end
		end
		pruefe("Gletscher, Frostfestung und Polarstation haben verschiedene Böden, eigene Wandstile und höchstens fünf gemeinsame Oberflächen", #gleich == 0, kurz(gleich))
	end
end
-- Lavagrube und Vulkankrater sind umgestellt: gleiche Welt, aber die eine ist eine Gießerei, der andere wilder Fels. Alles, was Lava ist, bleibt am Ort und leuchtet; Leuchtschmuck nicht mehr
do
	local zwei = { "Lavagrube", "Vulkankrater" }
	local function dran(n: string): boolean return NUR_KARTEN == "" or string.find("," .. NUR_KARTEN .. ",", "," .. n .. ",", 1, true) ~= nil end
	local LAVA = { Lavafall = true, Lavabad = true, Lavanase = true, Lavaader = true, Schmelze = true, Glutstein = true }
	local ohne = {}
	for _, n in zwei do if dran(n) and not ALLE_BILDER[n] then table.insert(ohne, n) end end
	pruefe("Lavagrube und Vulkankrater haben ein eigenes Bild", #ohne == 0, "ohne " .. kurz(ohne))
	local boden, wand, falsch, kalt, lavaZahl = {}, {}, {}, {}, 0
	local E = M.Enum.Material
	for _, n in zwei do
		if not dran(n) then continue end
		-- jede Lava vorher: Name, Ort und Größe
		local function lesen(): { [string]: any }
			local l = {}
			for _, t in workspace.Karte:GetDescendants() do
				if t:IsA("BasePart") and LAVA[t.Name] then l[string.format("%s %.3f %.3f %.3f %.3f %.3f %.3f", t.Name, t.Position.X, t.Position.Y, t.Position.Z, t.Size.X, t.Size.Y, t.Size.Z)] = t end
			end
			return l
		end
		Lei.setze(1)
		mit(false)
		bauen(nummer[n])
		local vorher = lesen()
		mit(true)
		bauen(nummer[n])
		M.lauf(0.2)
		stoffeDa()
		local jetzt = lesen()
		for k in vorher do
			lavaZahl += 1
			local t = jetzt[k]
			if not t or t.Material ~= E.Neon or (t.Transparency or 0) >= 1 or t.Color.R < 0.9 or t.Color.G < 0.3 or t.Color.B > 0.4 then table.insert(kalt, n .. ": " .. k) end
		end
		wand[n] = {}
		for _, t in workspace.Karte:GetDescendants() do
			if not t:IsA("BasePart") or (t.Transparency or 0) >= 1 then continue end
			if t.Name == "Boden" then boden[n] = tostring(t.MaterialVariant) .. "/" .. tostring(t.Material) end
			if t.Name == "Wand" then wand[n][t.Material] = (wand[n][t.Material] or 0) + 1 end
			if t.Name == "Lichthof" or t.Name == "Streifen" or t.Name == "Glutriss" or (t.Name == "Glutfuge" and t.Material == E.Neon) or (n == zwei[2] and (t.Name == "Kette" or t.Name == "Kettenanker")) then table.insert(falsch, n .. ": " .. t.Name) end
		end
	end
	pruefe("Jede Lava ist noch genau dort, wo sie war, und leuchtet orange", lavaZahl > 100 * (if dran(zwei[1]) then 1 else 0) and #kalt == 0, lavaZahl .. " Stück, kalt oder weg: " .. kurz(kalt))
	pruefe("Keine Leuchtlinien und Glutrisse mehr, im Krater keine Ketten", #falsch == 0, kurz(falsch))
	if dran(zwei[1]) and dran(zwei[2]) then
		local a, b = zwei[1], zwei[2]
		pruefe("Die Lavagrube ist aus Ziegeln und altem Blech gebaut, der Krater aus Fels mit ein paar Blechhütten",
			(wand[a][E.Brick] or 0) >= 28 and (wand[a][E.CorrodedMetal] or 0) >= 20 and not wand[a][E.Rock] and (wand[b][E.Rock] or 0) >= 60 and (wand[b][E.Metal] or 0) >= 40 and not wand[b][E.Brick],
			string.format("Grube Ziegel %d Blech %d, Krater Fels %d Blech %d", wand[a][E.Brick] or 0, wand[a][E.CorrodedMetal] or 0, wand[b][E.Rock] or 0, wand[b][E.Metal] or 0))
		local x, y = ALLE_BILDER[a], ALLE_BILDER[b]
		local gemeinsam = 99
		if x and y then
			gemeinsam = 0
			for _, v in KB.stoffe(x) do if table.find(KB.stoffe(y), v) then gemeinsam += 1 end end
		end
		pruefe("Beide haben verschiedene Böden, eigene Wandstile und keine gemeinsame Oberfläche", boden[a] ~= boden[b] and gemeinsam == 0 and x.mauerwerk.stil ~= y.mauerwerk.stil, gemeinsam .. " gemeinsame, Boden " .. boden[a] .. " und " .. boden[b])
	end
end
-- Wolken: Das Bild kann aus einer Nachtkarte einen Tag machen. Dann stehen sie am Himmel, und zwar immer dieselben, egal welche Karte davor war
do
	local function decke(): string
		local w = workspace.Terrain:FindFirstChildOfClass("Clouds")
		return string.format("%s %.2f/%.2f %.2f/%.2f/%.2f", tostring(w.Enabled), w.Cover, w.Density, w.Color.R, w.Color.G, w.Color.B)
	end
	local falsch, tage, ohne = {}, 0, 0
	local davor = {}
	-- zwei Karten mit verschiedenen Wolken; am liebsten ohne eigenes Bild, sonst solche, deren Bild Uhrzeit und Wolken der Welt lässt
	for _, auch in { false, true } do
		for i, m in D.KARTEN do
			local bild = ALLE_BILDER[m.n]
			if bild and (not auch or bild.licht.flach["Lighting.ClockTime"] or bild.licht.hoch["Lighting.ClockTime"]) then continue end
			if Karten.STIMMUNG[m.th].wolken and (#davor == 0 or Karten.STIMMUNG[D.KARTEN[davor[1]].th].wolken[1] ~= Karten.STIMMUNG[m.th].wolken[1]) and #davor < 2 then table.insert(davor, i) end
		end
	end
	for _, n in namen do
		local uhr = BILD[n].licht.flach["Lighting.ClockTime"]
		if not uhr or uhr < 6 or uhr > 18 then continue end
		tage += 1
		for _, st in { 1, 2, 3 } do -- „Niedrig“, „Mittel“, „Hoch“: so zählt das Spiel (Lei.setze zählt andersherum)
			local da = {}
			for _, i in davor do
				Lei.setze(4 - st)
				bauen(i)
				M.lauf(0.1)
				bauen(nummer[n])
				if not workspace.Terrain:FindFirstChildOfClass("Clouds").Enabled then ohne += 1 end -- so lässt sie der Server
				M.lauf(0.1)
				table.insert(da, decke())
			end
			if da[1] ~= da[2] or string.sub(da[1], 1, 4) ~= (if st >= 2 then "true" else "fals") then table.insert(falsch, n .. " Stufe " .. st .. ": " .. da[1] .. " und " .. da[2]) end
		end
	end
	if tage > 0 then
		pruefe("Tagkarten aus der Nacht haben auf „Hoch“ und „Mittel“ Wolken, und immer dieselben, egal welche Karte davor war", #davor == 2 and #falsch == 0, tage .. " Karten nach " .. D.KARTEN[davor[1]].n .. " und " .. D.KARTEN[davor[2]].n .. ", falsch " .. kurz(falsch))
		pruefe("Gegenprobe: Der Server allein lässt die Wolken dort aus", ohne == tage * 6, tostring(ohne))
	end
end
-- „Karte weg“ und die neuen Lichtwerte kommen ein Bild vor dem Merkmal „Grundlicht“ an: Das alte Grundlicht darf nicht stehen bleiben
do
	Lei.setze(1)
	-- so sieht das Licht ohne eigenes Bild aus (Lobby)
	Karten.stimmungSetzen("roof")
	local lobby = KB.werte(Lighting:GetAttribute("Grundlicht"))
	local lobbyText = Lighting:GetAttribute("Grundlicht")
	for _, n in namen do
		bauen(nummer[n])
		M.lauf(0.2)
		local alt = KB.werte(Lighting:GetAttribute("Grundlicht"))
		local an = KL.an == n
		workspace.Karte:Destroy()
		for k, w in lobby do -- nur was sich für den Server geändert hat, kommt an
			local a = alt[k]
			local gleichWert = if typeof(w) == "Color3" then math.abs(w.R - a.R) + math.abs(w.G - a.G) + math.abs(w.B - a.B) < 1e-6 else math.abs(w - a) < 1e-6
			if not gleichWert then KB.setzen({ [k] = w }) end
		end
		M.lauf(0.05)
		local dazwischen = lichtFalsch(lobbyText)
		Lighting:SetAttribute("Grundlicht", lobbyText)
		M.lauf(0.1)
		pruefe(n .. ": Kommt das neue Grundlicht ein Bild später als der Abbau, stimmt das Licht danach trotzdem", an and lichtFalsch(lobbyText) == nil, "danach " .. tostring(lichtFalsch(lobbyText)) .. ", dazwischen " .. tostring(dazwischen))
		-- (Der Dachgarten hat von sich aus dasselbe Licht wie die Lobby: Dort ändert sich für den Server nichts, also kann auch nichts Altes stehen bleiben)
		if Karten.STIMMUNG[D.KARTEN[nummer[n]].th] ~= Karten.STIMMUNG["roof"] then pruefe("Gegenprobe: Dazwischen stand wirklich noch altes Licht", dazwischen ~= nil) end
		Karten.abbauen()
	end
end

-- Sonne: Wie Roblox aus der Breite eine Richtung macht, ist nicht belegt. Mit jeder denkbaren Rechnung muss sie am Ende dort stehen, wo die Karte sie braucht
do
	local echt = Lighting.GetSunDirection
	local daneben = {}
	for _, n in namen do
		local s = BILD[n].sonne
		if not s then continue end
		for _, vz in { 1, -1 } do
			for _, neigung in { 23.4, -23.4 } do
				for _, traege in { false, true } do -- träge: Die Richtung stimmt erst im nächsten Bild
					local function rechnen(): any
						local a, o = Lighting.ClockTime / 12 * math.pi, math.rad(neigung - Lighting.GeographicLatitude)
						return M.Vector3.new(math.sin(a) * math.cos(o), -math.cos(a) * math.cos(o), vz * math.sin(o))
					end
					table.clear(KL.stand)
					Karten.abbauen()
					M.lauf(0.1)
					local gemerkt = rechnen()
					rawset(Lighting, "GetSunDirection", function(): any return if traege then gemerkt else rechnen() end)
					bauen(nummer[n])
					for _ = 1, 6 do
						M.lauf(4.2)
						gemerkt = rechnen()
						game:GetService("RunService").Heartbeat:Fire(4.2) -- Leistung.luau legt alle vier Sekunden das Licht nach
					end
					local d = rechnen().Unit:Dot(s.richtung.Unit)
					if d < 0.99 then table.insert(daneben, string.format("%s Vorzeichen %d Neigung %.1f träge %s: %.2f", n, vz, neigung, tostring(traege), d)) end
				end
			end
		end
	end
	rawset(Lighting, "GetSunDirection", nil)
	table.clear(KL.stand)
	Karten.abbauen()
	M.lauf(0.1)
	pruefe("Die Sonne steht am Ende richtig, gleich wie Roblox die Breite deutet", #daneben == 0 and Lighting.GetSunDirection == echt, kurz(daneben))
end

-- ---------- 4. Was der Rechner dazubaut ----------
local function sicht(t: any): boolean return math.max(t.Transparency or 0, t.LocalTransparencyModifier or 0) < 1 end
-- Flächen in einer Ebene: Zwei sichtbare Kästen, deren Seiten genau aufeinanderliegen, gleich gerichtet, aber verschieden gefärbt – das flimmert
local function flimmern(liste: { any }): { [string]: string }
	local nach: { [string]: { any } } = {}
	for _, t in liste do
		if not t:IsA("Part") or not sicht(t) or (t.Shape ~= nil and t.Shape ~= M.Enum.PartType.Block) or #t:GetChildren() > 0 and t:FindFirstChildOfClass("SpecialMesh") then continue end
		local r, u = t.CFrame.RightVector, t.CFrame.UpVector
		local gerade = math.max(math.abs(r.X), math.abs(r.Y), math.abs(r.Z)) > 0.99999 and math.max(math.abs(u.X), math.abs(u.Y), math.abs(u.Z)) > 0.99999
		if not gerade then continue end
		local hx, hy, hz = halb(t.CFrame, t.Size)
		local p = t.Position
		local k = { t = t, a = { p.X - hx, p.Y - hy, p.Z - hz }, b = { p.X + hx, p.Y + hy, p.Z + hz } }
		for achse = 1, 3 do
			for s = 1, 2 do
				local e = if s == 1 then k.a[achse] else k.b[achse]
				if achse == 2 and s == 1 and e < 0.05 then continue end -- Unterseite am Boden
				-- Fächer von 0,006 Studs; jeder steht auch im nächsten, damit auch fast gleiche Höhen zusammentreffen
				local fach = math.floor(e / 0.006)
				for d = 0, 1 do
					local name = achse .. " " .. s .. " " .. fach + d
					nach[name] = nach[name] or {}
					table.insert(nach[name], k)
				end
			end
		end
	end
	-- verdeckt = gleich vor der Stelle steckt etwas anderes (Rückseiten an der Wand, Flächen im Inneren)
	local netz: { [number]: { any } } = {}
	for _, t in liste do
		if t:IsA("BasePart") and sicht(t) and (t.Transparency or 0) < 0.05 then
			local hx, hy, hz = halb(t.CFrame, t.Size)
			local p = t.Position
			if hx > 60 and hz > 60 then continue end
			for ix = math.floor((p.X - hx) / 6), math.floor((p.X + hx) / 6) do
				for iz = math.floor((p.Z - hz) / 6), math.floor((p.Z + hz) / 6) do
					local nr = ix * 4096 + iz
					netz[nr] = netz[nr] or {}
					table.insert(netz[nr], t)
				end
			end
		end
	end
	local function verdeckt(x: number, y: number, z: number): boolean
		if y < 0 then return true end
		for _, t in netz[math.floor(x / 6) * 4096 + math.floor(z / 6)] or {} do
			local o = t.CFrame:PointToObjectSpace(M.Vector3.new(x, y, z))
			-- 0,004 Luft: ein Prüfpunkt genau auf der Fuge zweier Platten liegt trotzdem dahinter
			if math.abs(o.X) < t.Size.X / 2 + 0.004 and math.abs(o.Y) < t.Size.Y / 2 + 0.004 and math.abs(o.Z) < t.Size.Z / 2 + 0.004 then return true end
		end
		return false
	end
	local l = {}
	for name, g in nach do
		local achse = tonumber(string.sub(name, 1, 1)) :: number
		local a1, a2 = achse % 3 + 1, (achse + 1) % 3 + 1
		table.sort(g, function(x, y) return x.a[a1] < y.a[a1] end)
		for i, x in g do
			for j = i + 1, #g do
				local y = g[j]
				if y.a[a1] >= x.b[a1] then break end
				local b1, b2 = math.min(x.b[a1], y.b[a1]) - y.a[a1], math.min(x.b[a2], y.b[a2]) - math.max(x.a[a2], y.a[a2])
				local seite = string.sub(name, 3, 3)
				local ab = if seite == "1" then math.abs(x.a[achse] - y.a[achse]) else math.abs(x.b[achse] - y.b[achse])
				if ab < 0.006 and b1 > 0.05 and b2 > 0.05 and b1 * b2 > 0.02 then
					local c1, c2 = x.t.Color, y.t.Color
					if math.abs(c1.R - c2.R) + math.abs(c1.G - c2.G) + math.abs(c1.B - c2.B) > 0.08 or x.t.Material ~= y.t.Material then
						local p, q = x.t.Position, y.t.Position
						local m = { 0, 0, 0 }
						local s = tonumber(string.sub(name, 3, 3))
						m[achse] = if s == 1 then x.a[achse] - 0.008 else x.b[achse] + 0.008
						local offen = false
						for _, u in { 0.2, 0.5, 0.8 } do
							for _, v in { 0.2, 0.5, 0.8 } do
								m[a1] = y.a[a1] + b1 * u
								m[a2] = math.max(x.a[a2], y.a[a2]) + b2 * v
								if not verdeckt(m[1], m[2], m[3]) then offen = true end
							end
						end
						if not offen then continue end
						l[string.format("%s %s %.1f/%.1f/%.1f %s %.1f/%.1f/%.1f", string.sub(name, 1, 3), x.t.Name, p.X, p.Y, p.Z, y.t.Name, q.X, q.Y, q.Z)] = string.format("%.2f", b1 * b2)
					end
				end
			end
		end
	end
	return l
end
local function alle(ordner: { string }): { any }
	local l = {}
	for _, n in ordner do
		local o = workspace:FindFirstChild(n)
		for _, t in if o then o:GetDescendants() else {} do if t:IsA("BasePart") then table.insert(l, t) end end
	end
	return l
end
local WELT = { "Karte", "Zierwerk", "Mauerwerk", "Ferne", "Anbau", "Laubwerk", "Weichfleck", "Kartenlicht" }
local function zaehlen(): { [string]: number }
	local z = { netze = 0, sichtbar = 0, schatten = 0, lampen = 0, lampenSchatten = 0, teilchen = 0, zugleich = 0, baender = 0 }
	for _, n in WELT do
		local o = workspace:FindFirstChild(n)
		for _, t in if o then o:GetDescendants() else {} do
			if t:IsA("BasePart") then
				if sicht(t) then
					z.sichtbar += 1
					local form = t:FindFirstChildOfClass("SpecialMesh")
					if form and form.MeshType == M.Enum.MeshType.FileMesh then z.netze += 1 end -- fertige Formen kosten mehr als ein Kasten
					if t.CastShadow ~= false and Lighting.GlobalShadows ~= false then z.schatten += 1 end
				end
			elseif (t.ClassName == "PointLight" or t.ClassName == "SpotLight") and t.Enabled ~= false then
				z.lampen += 1
				if t.Shadows then z.lampenSchatten += 1 end
			elseif t.ClassName == "ParticleEmitter" and t.Enabled ~= false and t.Name == "Treiben" then
				z.teilchen += t.Rate
				z.zugleich += t.Rate * (t.Lifetime.a[2] or t.Lifetime.a[1])
			elseif t.ClassName == "Beam" and t.Enabled ~= false then
				z.baender += 1
			end
		end
	end
	return z
end
-- Wie hell Boden, Mauern und Wände ohne Sonne sind (Farbe mal Grundlicht, nach Fläche gewichtet) – davor sieht man Gegner im Schatten
local function hellOhneSonne(): { [string]: number }
	local z, f = {}, {}
	-- mit Schatten zählt draußen das Himmelslicht, ohne Schatten („Mittel“, „Niedrig“) nur das Grundlicht. Farbe ohne Bild: Das Bild macht dunkler, die Teilfarbe gleicht es aus
	local a, o = Lighting.Ambient, Lighting.OutdoorAmbient
	if Lighting.GlobalShadows ~= false then a = M.Color3.new(math.max(a.R, o.R), math.max(a.G, o.G), math.max(a.B, o.B)) end
	for _, t in workspace.Karte:GetDescendants() do
		if t:IsA("BasePart") and t.CanCollide and sicht(t) and (t.Name == "Boden" or t.Name == "Mauer" or t.Name == "Wand") then
			local g = t.Size.X * t.Size.Y + t.Size.Y * t.Size.Z + t.Size.X * t.Size.Z
			local f0 = KB.roh(t)
			z[t.Name] = (z[t.Name] or 0) + g * (0.21 * f0.R * a.R + 0.72 * f0.G * a.G + 0.07 * f0.B * a.B) * 255
			f[t.Name] = (f[t.Name] or 0) + g
		end
	end
	for n, w in z do z[n] = w / f[n] end
	return z
end
-- Heizrohr (0,4 dick, waagerecht): Jedes Ende stößt an etwas oder biegt in die Wand ab
local function loseRohre(): ({ string }, number)
	local lose, rohre = {}, 0
	local da = alle({ "Karte", "Mauerwerk", "Zierwerk" })
	for _, t in alle({ "Mauerwerk" }) do
		if t.Shape ~= M.Enum.PartType.Cylinder or math.abs(t.Size.Y - 0.4) > 0.001 or t.Size.X < 2.4 or math.abs(t.CFrame.RightVector.Y) > 0.1 then continue end
		rohre += 1
		for _, s in { -1, 1 } do
			local e = t.CFrame * M.Vector3.new(s * (t.Size.X / 2 + 0.02), 0, 0)
			local dran = false
			for _, u in da do
				if u == t or not sicht(u) then continue end
				local o = u.CFrame:PointToObjectSpace(e)
				if math.abs(o.X) < u.Size.X / 2 + 0.03 and math.abs(o.Y) < u.Size.Y / 2 and math.abs(o.Z) < u.Size.Z / 2 then
					dran = true
					break
				end
			end
			if not dran then table.insert(lose, string.format("%.1f/%.1f/%.1f", e.X, e.Y, e.Z)) end
		end
	end
	return lose, rohre
end
-- Sitzt das Teil an einem festen Block und ragt mit keiner Ecke mehr als 0,6 Studs davor? Dann stößt man an den Block, nicht ins Leere
local function amBlock(t: any, bloecke: { any }): boolean
	for _, b in bloecke do
		local o = b.CFrame:ToObjectSpace(t.CFrame)
		local hx, hy, hz = halb(o, t.Size)
		local g = b.Size / 2
		local px, py, pz = math.abs(o.Position.X) + hx - g.X, math.abs(o.Position.Y) + hy - g.Y, math.abs(o.Position.Z) + hz - g.Z
		if px <= 0.6001 and py <= 0.6001 and pz <= 0.6001 then return true end
	end
	return false
end
-- Was ein Teil des Strahlers falsch macht: Eine Ecke ragt zu weit ins Feld, oder es steckt in Rohr, Schiene oder Tür
local function strahlerFehler(t: any, bx: number, bz: number): { string }
	local l = {}
	-- jede Ecke messen, nicht nur die Mitte: Ein schräges Gehäuse ragte so fast 1 Stud ins Feld
	local hx, hy, hz = halb(t.CFrame, t.Size)
	local p = t.Position
	local bloecke = {}
	for _, w in alle({ "Karte" }) do if w.CanCollide then table.insert(bloecke, w) end end
	if bz - math.abs(p.Z) + hz > 0.6 and bx - math.abs(p.X) + hx > 0.6 and not amBlock(t, bloecke) then table.insert(l, string.format("%s %.1f/%.1f ragt %.2f heraus", t.Name, p.X, p.Z, math.min(bz - math.abs(p.Z) + hz, bx - math.abs(p.X) + hx))) end
	for _, w in alle({ "Mauerwerk" }) do
		local a, b, d = halb(w.CFrame, w.Size)
		local q = w.Position
		if w.Size.Z > 0.03 and math.abs(p.X - q.X) < hx + a - 0.01 and math.abs(p.Y - q.Y) < hy + b - 0.01 and math.abs(p.Z - q.Z) < hz + d - 0.01 and math.max(w.Size.X, w.Size.Y) > 0.3 and d > 0.04 then table.insert(l, string.format("%s steckt in Mauerwerk %.1f/%.1f/%.1f", t.Name, q.X, q.Y, q.Z)) end
	end
	return l
end
for _, n in namen do
	local nr = nummer[n]
	local bild = BILD[n]
	for st, name in { "Hoch", "Mittel", "Niedrig" } do
		Lei.setze(1)
		mit(false)
		bauen(nr)
		Lei.setze(st)
		M.lauf(3)
		local ok1 = fertig()
		M.lauf(1)
		local vor = zaehlen()
		local alt = flimmern(alle(WELT))
		local hellVor = hellOhneSonne()
		local gelaende = workspace.Terrain.CastShadow
		local himmelVor = Lighting.OutdoorAmbient.G -- Nachtkarten haben von sich aus weniger
		Lei.setze(1)
		mit(true)
		bauen(nr)
		Lei.setze(st)
		M.lauf(3)
		local ok2 = fertig()
		M.lauf(1)
		local nach = zaehlen()
		local text = {}
		for _, k in { "sichtbar", "netze", "schatten", "lampen", "teilchen", "zugleich", "baender" } do table.insert(text, k .. " " .. vor[k] .. " → " .. nach[k]) end
		local grenzen = nach.sichtbar <= vor.sichtbar and nach.lampen <= vor.lampen and nach.lampenSchatten == 0 and nach.teilchen <= vor.teilchen and nach.zugleich <= vor.zugleich
			and nach.schatten <= vor.schatten + (if st == 1 then 90 else 0) and nach.baender <= vor.baender + (if st == 1 then 8 else 0)
			and nach.netze <= vor.netze + (if st == 1 and bild.anbau then bild.anbau.netze else 0)
		pruefe(n .. " auf „" .. name .. "“: nicht mehr Teile, Lampen und Teilchen als vorher, fertige Formen nur auf „Hoch“ mehr", ok1 and ok2 and grenzen, table.concat(text, ", "))
		if st == 2 and bild.mauerwerk then -- Gegenprobe: dunklere Mauern fallen auf
			local merk = {}
			for _, t in workspace.Karte:GetDescendants() do
				if t:IsA("BasePart") and t.Name == (if hellVor.Mauer then "Mauer" else "Wand") then
					local f0 = KB.roh(t)
					merk[t] = { t.Color, t:GetAttribute(KB.ROH) }
					t:SetAttribute(KB.ROH, nil)
					t.Color = M.Color3.new(f0.R * 0.4, f0.G * 0.4, f0.B * 0.4)
				end
			end
			local art = if hellVor.Mauer then "Mauer" else "Wand" -- der Tempelhof hat keinen Teil namens „Mauer“, dort heißt auch die Außenmauer „Wand“
			local dunkel = hellOhneSonne()[art]
			for t, w in merk do t.Color = w[1] t:SetAttribute(KB.ROH, w[2]) end
			pruefe("Gegenprobe: Mauern mit zwei Fünfteln der Helligkeit wären dunkler als vorher", dunkel < hellVor[art] * 0.95, string.format("%.0f statt %.0f", dunkel, hellVor[art]))
		end
		local neu = {}
		for k, v in flimmern(alle(WELT)) do if not alt[k] then table.insert(neu, k .. " " .. v) end end
		table.sort(neu)
		pruefe(n .. " auf „" .. name .. "“: keine neuen deckungsgleichen Flächen (Flimmern)", #neu == 0, kurz(neu))
		do
			local text2, dunkler = {}, false
			for k, v in hellOhneSonne() do
				table.insert(text2, string.format("%s %.0f → %.0f", k, hellVor[k], v))
				if v < hellVor[k] * 0.95 then dunkler = true end
			end
			table.sort(text2)
			pruefe(n .. " auf „" .. name .. "“: Boden, Mauern und Wände sind im Schatten nicht dunkler als vorher", not dunkler, table.concat(text2, ", "))
		end
		if st <= 2 and bild.mauerwerk then
			local leitung = (MW.BILD[bild.mauerwerk.stil] or {}).leitung ~= nil
			pruefe(n .. " auf „" .. name .. "“: Der Wandstil „" .. bild.mauerwerk.stil .. "“ ist da", MW.BILD[bild.mauerwerk.stil] ~= nil)
			pruefe(n .. " auf „" .. name .. "“: Keine Wand über 60 Quadrat-Studs bleibt eine leere glatte Platte", MW.leer == 0 and (MW.trassen > 10 or not leitung), MW.leer .. " leer, " .. MW.trassen .. " mit Leitung")
			local lose, rohre = loseRohre()
			pruefe(n .. " auf „" .. name .. "“: Kein Rohr hört in der Luft auf", (rohre > 10 or not leitung) and #lose == 0, rohre .. " Rohre, lose " .. kurz(lose))
		end
		if st <= 2 and not (bild.anbau and bild.anbau.schneefarbe) then -- (im Schnee der Polarstation liegen die Spuren von Anfang an flacher)
			-- Was flach auf dem Boden liegt, liegt mindestens 0,03 Studs darüber: Näher beieinander flimmern zwei Flächen aus der Ferne
			local boden = workspace.Karte:FindFirstChild("Boden")
			local oben = boden.Position.Y + boden.Size.Y / 2
			local function zuNah(): number
				local z = 0
				for _, t in alle({ "Anbau" }) do
					local _, hy = halb(t.CFrame, t.Size)
					local h = t.Position.Y + hy - oben
					if sicht(t) and h > -0.02 and h < 0.0299 and hy < 0.2 then z += 1 end
				end
				return z
			end
			local eng = zuNah()
			local mein = alle({ "Anbau" })
			local merk = {}
			for i, t in mein do merk[i] = t.CFrame t.CFrame -= M.Vector3.new(0, 0.025, 0) end
			local tiefer = zuNah()
			for i, t in mein do t.CFrame = merk[i] end
			pruefe(n .. " auf „" .. name .. "“: Nichts liegt weniger als 0,03 Studs über dem Boden (Flimmern)", eng == 0 and (st > 1 or #mein == 0 or tiefer > 0), eng .. " zu nah; Gegenprobe, alles 0,025 tiefer: " .. tiefer)
		end
		if st == 1 then
			-- Anbau: niedrig, ohne Treffer, in der Arena, nicht in einem festen Block
			local bx, bz = workspace.Karte:GetAttribute("Breite") / 2, workspace.Karte:GetAttribute("Tiefe") / 2
			local fest, hoch, aussen, tief, wirft = 0, {}, 0, {}, 0
			local bloecke = {}
			for _, t in workspace.Karte:GetDescendants() do if t:IsA("BasePart") and t.CanCollide and (t.Name == "Wand" or t.Name == "Kiste" or t.Name == "Mauer" or t.Name == "Innenwand") then table.insert(bloecke, t) end end -- Innenwand: die festen Wände der begehbaren Häuser
			local mein = alle({ "Anbau" })
			for _, t in mein do
				local hx, hy, hz = halb(t.CFrame, t.Size)
				local p = t.Position
				if t.CanCollide or t.CanQuery or t.CanTouch or not t.Anchored then fest += 1 end
				if p.Y + hy > An.HOCH and not amBlock(t, bloecke) then table.insert(hoch, string.format("%.2f", p.Y + hy)) end
				if math.abs(p.X) > bx + 1 or math.abs(p.Z) > bz + 1 then aussen += 1 end
				if t.CastShadow then wirft += 1 end
				for _, b in bloecke do
					local o = b.CFrame:PointToObjectSpace(p)
					if math.abs(o.X) < b.Size.X / 2 - 0.7 and math.abs(o.Y) < b.Size.Y / 2 and math.abs(o.Z) < b.Size.Z / 2 - 0.7 then table.insert(tief, string.format("%.1f/%.1f in %s %.1f/%.1f/%.1f %.1f/%.1f/%.1f", p.X, p.Z, b.Name, b.Position.X, b.Position.Y, b.Position.Z, b.Size.X, b.Size.Y, b.Size.Z)) end
				end
			end
			if bild.anbau then
				local p = M.Instance.new("Part")
				p.Size, p.CFrame = M.Vector3.new(1, 1, 0.7), bloecke[1].CFrame * M.CFrame.new(0, 0, bloecke[1].Size.Z / 2 + 0.35)
				local q = M.Instance.new("Part")
				q.Size, q.CFrame = M.Vector3.new(1, 1, 0.5), bloecke[1].CFrame * M.CFrame.new(0, 0, bloecke[1].Size.Z / 2 + 0.25)
				pruefe("Gegenprobe: Ein Brett, das 0,7 Studs vor einem Block steht, fällt auf, eines mit 0,5 nicht", not amBlock(p, { bloecke[1] }) and amBlock(q, { bloecke[1] }))
			end
			pruefe(n .. ": Anbauten bleiben unter 0,55 Studs oder höchstens 0,6 Studs vor einem festen Block, niemand stößt daran, kein Schuss trifft sie", fest == 0 and #hoch == 0 and aussen == 0 and #tief == 0 and #mein == An.teile, #mein .. " Teile, zu hoch " .. kurz(hoch) .. ", im Block " .. kurz(tief) .. ", außen " .. aussen .. ", fest " .. fest)
			pruefe(n .. ": Vorrat an Teilen und Schatten eingehalten", not bild.anbau or (#mein <= bild.anbau.teile[3] and (#mein > 100 or not bild.anbau.schneefarbe) and wirft <= bild.anbau.schatten), #mein .. " Teile, " .. wirft .. " Schatten")
			-- Wandschmuck: Was in Reichweite hängt, steht mit keiner Ecke mehr als 0,6 Studs von allem Festen ab, sonst läuft man sichtbar hindurch
			local festes = {}
			for _, t in workspace.Karte:GetDescendants() do if t:IsA("BasePart") and t.CanCollide then table.insert(festes, { cf = t.CFrame, g = t.Size / 2, r = t.Size.Magnitude / 2 }) end end
			local function abstand(q: any): number
				local d = math.huge
				for _, b in festes do
					if (b.cf.Position - q).Magnitude > b.r + 0.7 then continue end
					local o = b.cf:PointToObjectSpace(q)
					d = math.min(d, M.Vector3.new(math.max(0, math.abs(o.X) - b.g.X), math.max(0, math.abs(o.Y) - b.g.Y), math.max(0, math.abs(o.Z) - b.g.Z)).Magnitude)
				end
				return d
			end
			local function absteher(l: { any }): { string }
				local weit = {}
				for _, t in l do
					local _, hy = halb(t.CFrame, t.Size)
					if not sicht(t) or t.Position.Y + hy < 0.62 or t.Position.Y - hy > 12 or amBlock(t, bloecke) then continue end
					local g = t.Size / 2
					for i = 0, 7 do
						local q = t.CFrame * M.Vector3.new(if i % 2 == 0 then g.X else -g.X, if i % 4 < 2 then g.Y else -g.Y, if i < 4 then g.Z else -g.Z)
						if q.Y > 0.62 and q.Y < 12 and math.abs(q.X) < bx and math.abs(q.Z) < bz and abstand(q) > 0.62 then table.insert(weit, string.format("%.1f/%.1f/%.1f", t.Position.X, t.Position.Y, t.Position.Z)) break end
					end
				end
				return weit
			end
			local schmuck = alle({ "Mauerwerk" })
			local ab = absteher(schmuck)
			pruefe(n .. ": Wandschmuck steht höchstens 0,6 Studs vor etwas Festem", #ab == 0 and #schmuck > 0, #schmuck .. " Teile, zu weit " .. kurz(ab))
			if #schmuck > 0 then
				local merkCf = {}
				for i, t in schmuck do merkCf[i] = t.CFrame t.CFrame += M.Vector3.new(0.7, 0, 0.7) end
				local viele = #absteher(schmuck)
				for i, t in schmuck do t.CFrame = merkCf[i] end
				pruefe(n .. ": Gegenprobe: Alles um 0,7 Studs verschoben fällt auf", viele > 20, tostring(viele))
			end
			-- Trittspuren: keine steckt unter einem Weg oder Schneefleck
			local platten, versteckt, spuren = {}, {}, 0
			for _, t in workspace.Karte:GetDescendants() do
				if t:IsA("BasePart") and not t.CanCollide and sicht(t) and t.Position.Y < 0.4 and t.Position.Y > -1 then table.insert(platten, t) end
			end
			local function unterPlatte(t: any): string?
				local p = t.Position
				local _, hy = halb(t.CFrame, t.Size)
				for _, k in platten do
					local ax, ay, az = halb(k.CFrame, k.Size)
					if k.Position.Y + ay < p.Y + hy or k.Position.Y - ay > p.Y then continue end
					local dx, dz = math.abs(k.Position.X - p.X), math.abs(k.Position.Z - p.Z)
					local o = k.CFrame:PointToObjectSpace(p)
					local drin = if k.Shape == M.Enum.PartType.Cylinder then math.sqrt(dx * dx + dz * dz) < math.min(k.Size.Y, k.Size.Z) / 2 else math.abs(o.X) < k.Size.X / 2 and math.abs(o.Z) < k.Size.Z / 2
					if drin then return k.Name end
				end
				return nil
			end
			for _, t in mein do
				if t:FindFirstChildOfClass("SpecialMesh") or t.Position.Y > 0.4 then continue end
				spuren += 1
				local w = unterPlatte(t)
				if w then table.insert(versteckt, w) end
			end
			local winter = bild.anbau and bild.anbau.schneefarbe
			pruefe(n .. ": Was flach auf dem Boden liegt (Trittspuren), ist zu sehen", #versteckt == 0 and (spuren > 40 or not winter), spuren .. " Teile, verdeckt " .. kurz(versteckt))
			do
				local weg
				for _, k in platten do if k.Name == "Weg" then weg = k end end
				if weg then
				local p = M.Instance.new("Part")
				p.Size, p.CFrame = M.Vector3.new(0.72, 0.02, 0.34), M.CFrame.new(weg.Position.X, 0.012, weg.Position.Z)
				pruefe("Gegenprobe: eine Spur in alter Höhe mitten auf dem Weg wäre verdeckt", unterPlatte(p) ~= nil)
				end
			end
			-- Ruckelt es, fallen die zusätzlichen Schatten weg und kommen danach wieder
			if bild.schatten then
				local function wirft(): number
					local z = 0
					for _, t in alle({ "Karte", "Anbau" }) do if sicht(t) and t.CastShadow ~= false then z += 1 end end
					return z
				end
				local voll = wirft()
				Lei.sparen = 1
				An.pruefen()
				local wenig = wirft()
				local dach
				for _, t in alle({ "Karte" }) do if sicht(t) and bild.schatten[t.Name] and not t.CastShadow then dach = t end end
				dach.CastShadow = true
				pruefe("Gegenprobe: Ein Schatten, den der Server fest einschaltet, bliebe auch beim Ruckeln", wirft() == wenig + 1)
				dach.CastShadow = false
				Lei.sparen = 0
				An.pruefen()
				pruefe(n .. ": Zusätzliche Schatten fallen schon bei der kleinsten Entlastung weg und kommen zurück", voll - wenig >= 5 and wirft() == voll and nach.schatten - vor.schatten - (voll - wenig) <= 0, voll .. " → " .. wenig .. " → " .. wirft())
			end
			-- alles fest Aussehende hat eine Trefferfläche: Dazu kommt nichts, was höher oder tiefer als erlaubt ist
			local frech = {}
			for _, t in alle({ "Kartenlicht" }) do
				if t.CanCollide or t.CanQuery or t.CanTouch or t.CastShadow then table.insert(frech, t.Name) end
				if not sicht(t) then continue end
				for _, f in strahlerFehler(t, bx, bz) do table.insert(frech, f) end
			end
			pruefe(n .. ": Strahler hängen an der Mauer und ragen mit keiner Ecke mehr als 0,6 Studs heraus, und stecken in nichts", #frech == 0, kurz(frech))
			if bild.strahler and bild.strahler[1] then -- so hing er vorher: ein tiefes Gehäuse, zum Licht hin gekippt
				local p = M.Instance.new("Part")
				p.Size, p.CFrame = M.Vector3.new(1.5, 0.6, 1.4), M.CFrame.new(bild.strahler[1].ort) * M.CFrame.Angles(0.7, 0, 0) + M.Vector3.new(0, 0, 0.3)
				pruefe("Gegenprobe: ein tiefes, gekipptes Gehäuse fällt auf", #strahlerFehler(p, bx, bz) > 0, kurz(strahlerFehler(p, bx, bz)))
			end
			-- Mehr Bildkontrast (erst 0,2, seit 25.12. 0,28) hebt die Kante des Gegners überall, solange der Grund draußen hell ist. Draußen ist es umgekehrt, dort zählt OutdoorAmbient
			-- Gegner bleiben zu sehen: Schatten nicht zu schwarz, Lichtbahnen dünn, Bildmitte frei
			local a, o = Lighting.Ambient, Lighting.OutdoorAmbient
			local duenn = true
			for _, b in bild.baender or {} do if b.durch < 0.85 then duenn = false end end
			local rahmen = game:GetService("Players").LocalPlayer.PlayerGui:FindFirstChild("Kartenrand")
			local r = rahmen and rahmen.Rand
			local mitte, ecke = 0, 0
			for _, k in if bild.rand and r then r:FindFirstChildOfClass("UIGradient").Transparency.a[1] else {} do
				if k.a[1] <= 0.6 and k.a[2] < 1 then mitte += 1 end
				ecke = math.max(ecke, 1 - k.a[2])
			end
			pruefe(n .. ": Schatten bleiben hell genug für Gegner, Lichtbahnen dünn, die Bildmitte frei", a.G * 255 >= 60 and o.G * 255 >= math.min(225, himmelVor * 255 * 0.95) and (bild.licht.hoch["ColorCorrectionEffect.Contrast"] or 0) <= 0.3 and duenn and mitte == 0 and ecke <= 0.251 and (not bild.rand or r and r.Visible), string.format("Schatten %.0f/%.0f, Ecken %.0f %%", a.G * 255, o.G * 255, ecke * 100))
			pruefe(n .. ": Der Dunst fängt erst hinter der Kampfentfernung an, und das Gelände wirft keinen Schatten aufs Feld", (Lighting:FindFirstChildOfClass("Atmosphere").StartDistance or 0) >= 50 and (bild.tal == nil or workspace.Terrain.CastShadow == false))
			-- zweimal gebaut = gleich
			local function abdruck(): string
				local s, z = 0, 0
				for _, t in alle({ "Anbau", "Kartenlicht" }) do
					local p = t.Position
					z += 1
					s = (s * 31 + math.floor(p.X * 1000) + math.floor(p.Y * 1000) * 7 + math.floor(p.Z * 1000) * 13 + math.floor(t.Size.X * 1000)) % 2147483647
				end
				return z .. "/" .. s
			end
			local e1 = abdruck()
			local ordnerVor = ordnerZahl("Anbau") .. ordnerZahl("Kartenlicht")
			Karten.abbauen()
			M.lauf(1)
			Zier.pruefen() MW.pruefen() Fe.pruefen() An.pruefen()
			local leer = ordnerZahl("Anbau") + ordnerZahl("Kartenlicht") + ordnerZahl("Mauerwerk")
			pruefe(n .. ": Nach dem Abbau bleibt nichts liegen", leer == 0, leer .. " Ordner")
			bauen(nr)
			M.lauf(1)
			fertig()
			local e2 = abdruck()
			pruefe(n .. ": Zweimal gebaut sieht es gleich aus", e1 == e2 and ordnerVor == ordnerZahl("Anbau") .. ordnerZahl("Kartenlicht") and ordnerZahl("Anbau") <= 1 and ordnerZahl("Kartenlicht") <= 1, e1 .. " und " .. e2)
			-- danach eine Karte derselben Welt und Größe: kein Tal mehr, das Gelände wirft wieder Schatten wie vorher
			for i, m in D.KARTEN do
				if m.th == D.KARTEN[nr].th and not BILD[m.n] then
					bauen(i)
					M.lauf(1)
					fertig()
					pruefe(m.n .. " direkt danach: Gelände wie immer, nichts vom Anbau", workspace.Terrain.CastShadow == gelaende and #alle({ "Anbau" }) == 0 and lichtFalsch(Lighting:GetAttribute("Grundlicht")) == nil)
					break
				end
			end
		end
	end
end
-- mitten im Bauen kommt die nächste Karte
do
	Lei.setze(1)
	bauen(nummer[namen[1]])
	Zier.pruefen() An.pruefen() MW.pruefen()
	M.lauf(0.4)
	bauen(OHNE)
	M.lauf(0.2)
	fertig()
	M.lauf(2)
	pruefe("Kommt mitten im Bauen die nächste Karte, bleibt nichts übrig", #alle({ "Anbau", "Kartenlicht" }) == 0 and lichtFalsch(Lighting:GetAttribute("Grundlicht")) == nil)
end
-- Gegenproben zum Vorrat: Bekommen die Tafeln keinen Anteil, bleiben Wände leer; ohne Vorrat an fertigen Formen gibt es keine Wehen; ein Rohr mitten in der Luft fällt auf
for _, n in namen do
	local bild = BILD[n]
	if not bild.mauerwerk or MW.TAFELN[3] == 0 then continue end
	local plan: any = bild.anbau or { netze = 0 }
	local anteil, netze = MW.TAFELN, plan.netze
	Lei.setze(1)
	mit(true)
	MW.TAFELN, plan.netze = { 0, 0, 0 }, 0
	bauen(nummer[n])
	M.lauf(3)
	fertig()
	MW.TAFELN, plan.netze = anteil, netze
	local formen = 0
	for _, t in alle({ "Anbau" }) do if t:FindFirstChildOfClass("SpecialMesh") then formen += 1 end end
	pruefe("Gegenprobe: Ohne eigenen Anteil für die Tafeln blieben Wände leer", MW.leer > 5, MW.leer .. " leer")
	pruefe("Gegenprobe: Die Grenze für fertige Formen wirkt", formen == 0, formen .. " Formen")
	local r = M.Instance.new("Part")
	r.Shape, r.Size, r.CFrame, r.Parent = M.Enum.PartType.Cylinder, M.Vector3.new(6, 0.4, 0.4), M.CFrame.new(0, 90, 0), workspace.Mauerwerk
	pruefe("Gegenprobe: ein Rohr mitten in der Luft fällt auf", #(loseRohre()) >= 2)
	Karten.abbauen()
end

-- Gegenprobe für die Flimmer-Prüfung: ein doppeltes Blech mit anderer Farbe muss auffallen
do
	local function blech(f: any): any
		local p = M.Instance.new("Part")
		p.Name, p.Size, p.CFrame, p.Color = "Probe", M.Vector3.new(4, 1, 4), M.CFrame.new(0, 5, 0), f
		return p
	end
	local a, b = blech(M.Color3.fromRGB(200, 0, 0)), blech(M.Color3.fromRGB(0, 0, 200))
	local n = 0
	for _ in flimmern({ a, b }) do n += 1 end
	pruefe("Gegenprobe: zwei deckungsgleiche Bleche fallen auf", n == 6, n .. " Seiten")
	b.CFrame, b.Size, n = M.CFrame.new(0, 5.005, 0), M.Vector3.new(0.18, 1, 0.3), 0
	for _ in flimmern({ a, b }) do n += 1 end
	pruefe("Gegenprobe: auch eine kleine Schelle, die nur 0,005 Studs höher liegt, fällt auf", n >= 1, n .. " Seiten")
	b.CFrame, n = M.CFrame.new(0, 5.02, 0), 0
	for _ in flimmern({ a, b }) do n += 1 end
	pruefe("Gegenprobe: 0,02 Studs Abstand sind genug", n == 0, n .. " Seiten")
end
-- ---------- 5. Stoffe mit echten Bildern ----------
do
	-- Was steht in der Projektdatei? Nur dort dürfen Bilder stehen, denn ein Skript darf sie im Spiel nicht setzen
	local function eintraege(text: string): { [string]: { [string]: string } }
		local l = {}
		for name, innen in string.gmatch(text, '"([%w_]+)"%s*:%s*{%s*"$className"%s*:%s*"MaterialVariant"%s*,%s*"$properties"%s*:%s*(%b{})') do
			local e = {}
			for k, v in string.gmatch(innen, '"(%w+)"%s*:%s*"?([^",}%s]*)"?') do e[k] = v end
			l[name] = e
		end
		return l
	end
	-- Fehler eines Stoffs: fehlt, falsches Material, unsinnige Kachelgröße, fehlendes oder falsches Bild (Nummern unter einer Million sind Beispiele und Tippfehler)
	local function fehler(name: string, da: { [string]: { [string]: string } }): string?
		local e, v = da[name], SD.VARIANTEN[name]
		if not e then return name .. " fehlt in der Projektdatei" end
		if not v then return name .. " fehlt in StoffDaten" end
		if e.BaseMaterial ~= v[1].Name then return name .. ": " .. tostring(e.BaseMaterial) .. " statt " .. v[1].Name end
		local studs = tonumber(e.StudsPerTile) or 0
		if studs < 2 or studs > 64 then return name .. ": Kachel " .. tostring(e.StudsPerTile) .. " Studs" end
		for i, k in { "ColorMap", "NormalMap", "RoughnessMap" } do
			local nr = tonumber(string.match(e[k] or "", "^rbxassetid://(%d+)$"))
			if not nr or nr < 1000000 or nr ~= v[2 + i] then return name .. ": " .. k .. " " .. tostring(e[k]) end
		end
		return nil
	end
	local da = eintraege(PROJEKT)
	local anzahl, falsch, gebraucht = 0, {}, {}
	for _, b in ALLE_BILDER do for _, v in KB.stoffe(b) do gebraucht[v] = true end end
	for _, v in KB.stoffe(holen("shared/BildLobby").Lobby) do gebraucht[v] = true end -- die Lobby-Halle trägt auch echte Stoffe
	for name in da do
		anzahl += 1
		local f = fehler(name, da)
		if f then table.insert(falsch, f) end
		if not gebraucht[name] then table.insert(falsch, name .. " braucht weder Karte noch Lobby") end
	end
	for name in gebraucht do if not da[name] then table.insert(falsch, name .. " fehlt") end end
	pruefe("Projektdatei: genau die Stoffe, die eine Karte braucht, mit gleichem Material, allen drei Bildern und vernünftiger Kachel", anzahl > 0 and #falsch == 0, anzahl .. " Stoffe, falsch " .. kurz(falsch))
	do
		local n1 = next(da) :: string
		local l = {}
		for was, p in {
			Material = string.gsub(PROJEKT, '("BaseMaterial"%s*:%s*)"%w+"', '%1"Neon"'), Nummer = string.gsub(PROJEKT, "rbxassetid://%d+", "rbxassetid://12345"),
			Relief = string.gsub(PROJEKT, '("NormalMap"%s*:%s*)"[^"]*"', '%1"rbxassetid://10434469001"'), Rauheit = string.gsub(PROJEKT, '"RoughnessMap"%s*:%s*"[^"]*"', '"Egal": "x"'),
			Kachel = string.gsub(PROJEKT, '("StudsPerTile"%s*:%s*)[%d%.]+', "%10.1"),
		} do
			if fehler(n1, eintraege(p)) == nil then table.insert(l, was) end
		end
		pruefe("Gegenprobe: fehlender Stoff, falsches Material, zu kleine Nummer, falsches Relief, fehlende Rauheit und winzige Kachel fallen auf", fehler("BD_GibtEsNicht", da) ~= nil and #l == 0, "übersehen " .. kurz(l))
	end
	local function gestartet(text: string): boolean return string.find("\n" .. text, "\nKartenstoff%.start%(%)") ~= nil end
	pruefe("Main.client startet Kartenstoff", gestartet(HAUPTSKRIPT))
	pruefe("Gegenprobe: ein auskommentierter Start fällt auf", not gestartet((string.gsub(HAUPTSKRIPT, "\nKartenstoff%.start", "\n--Kartenstoff.start"))))

	local ORTE = { "Karte", "Mauerwerk", "Anbau", "Zierwerk", "Ferne" }
	local function benutzt(): ({ [string]: number }, number, { string })
		local l, z, schief = {}, 0, {}
		for _, t in alle(ORTE) do
			local v = t.MaterialVariant or ""
			if v == "" then continue end
			if not l[v] then z += 1 end
			l[v] = (l[v] or 0) + 1
			if SD.VARIANTEN[v] and t.Material ~= SD.VARIANTEN[v][1] then table.insert(schief, t.Name .. " " .. v) end
		end
		return l, z, schief
	end
	local function hell(f: any): number return 0.21 * f.R + 0.72 * f.G + 0.07 * f.B end
	-- Sieht jedes Teil richtig aus? Mit Stoff: Farbe mal Bild ungefähr so hell wie vorgesehen. Ohne: keine aufgehellte Farbe
	local function falschHell(): ({ string }, number)
		local l, z = {}, 0
		for _, t in alle({ "Karte", "Mauerwerk", "Anbau" }) do
			local v = t.MaterialVariant or ""
			local f, m = KB.roh(t)
			if v ~= "" then
				z += 1
				local e = SD.EINGEBAUT[m] or M.Color3.new(1, 1, 1)
				local soll, ist = hell(M.Color3.new(f.R * e.R, f.G * e.G, f.B * e.B)), hell(M.Color3.new(t.Color.R * SD.VARIANTEN[v][2].R, t.Color.G * SD.VARIANTEN[v][2].G, t.Color.B * SD.VARIANTEN[v][2].B))
				if ist < soll * 0.8 or ist > soll * 1.1 then table.insert(l, string.format("%s %s %.2f statt %.2f", t.Name, v, ist, soll)) end
			elseif t:GetAttribute(KB.ROH) then
				table.insert(l, t.Name .. " heller Rest")
			end
		end
		return l, z
	end
	-- So sieht jedes Teil aus; anders() zählt, was davon abweicht (Farben auf eine Stufe von 255 genau: So fein wird die eigene Farbe gemerkt)
	local function aussehen(): { [any]: { any } }
		local l = {}
		for _, t in alle({ "Karte" }) do l[t] = { t.Color, t.Material, t.MaterialVariant or "" } end
		return l
	end
	local function anders(l: { [any]: { any } }): number
		local z = 0
		for t, v in l do
			local c1 = t.Color
			if math.max(math.abs(c1.R - v[1].R), math.abs(c1.G - v[1].G), math.abs(c1.B - v[1].B)) > 0.006 or t.Material ~= v[2] or (t.MaterialVariant or "") ~= v[3] then z += 1 end
		end
		return z
	end
	-- Laden nachstellen: wie[Bildnummer] = „nie“, „Fehler“ oder ein Stand; gezählt wird, wie oft nach einem Bild gefragt wurde
	local wie: { [string]: any }, gefragt, echtLaden = {}, {}, M.meta.METH.PreloadAsync
	M.meta.METH.PreloadAsync = function(_, liste, ruf)
		local adr = {}
		for i, a in liste do adr[i] = if type(a) == "string" then a else a.Image end
		for _, a in adr do gefragt[a] = (gefragt[a] or 0) + 1 end
		M.task.wait(0.05)
		for i, a in adr do
			-- eine bloße Nummer meldet echtes Roblox als Failure, auch wenn das Bild da ist (in Studio gemessen)
			local w = if type(liste[i]) == "string" then M.Enum.AssetFetchStatus.Failure else wie[a] or wie.alle
			if w == "nie" then M.task.wait(1e6) elseif w == "Fehler" then error("Netz weg") end
			ruf(a, w or M.Enum.AssetFetchStatus.Success)
		end
	end
	local HOECHSTENS = 9
	for _, n in namen do
		local bild = BILD[n]
		if #KB.stoffe(bild) == 0 then continue end
		mit(true)
		for st, name in { "Hoch", "Mittel" } do
			Lei.setze(st)
			bauen(nummer[n])
			M.lauf(1)
			fertig()
			local l, z, schief = benutzt()
			local erlaubt = KB.stoffe(bild, Lei.stufe)
			local fehlt, namenListe = {}, {}
			for v in l do
				table.insert(namenListe, v)
				local f = fehler(v, da)
				if f then table.insert(fehlt, f) end
				if not table.find(erlaubt, v) then table.insert(fehlt, v .. " gehört nicht auf diese Stufe") end
			end
			table.sort(namenListe)
			local grenze = if st == 1 then HOECHSTENS else 6
			pruefe(n .. " auf „" .. name .. "“: jeder benutzte Stoff steht in der Projektdatei, höchstens " .. grenze .. ", Material passt", #fehlt == 0 and #schief == 0 and z == #erlaubt and z <= grenze, z .. " Stoffe: " .. table.concat(namenListe, " ") .. ", falsch " .. kurz(fehlt) .. ", Material " .. kurz(schief))
			local bl, zahlStoff = falschHell()
			pruefe(n .. " auf „" .. name .. "“: Mit Bild ist jedes Teil ungefähr so hell wie vorgesehen (80 bis 110 %)", #bl == 0 and zahlStoff > 100, zahlStoff .. " Teile, falsch " .. kurz(bl))
			if st == 1 then
				local w
				local wenigste = 1e9 -- ein Teil, dessen Bild am dunkelsten macht
				for _, t in alle({ "Karte" }) do
					if (t.MaterialVariant or "") == "" then continue end
					local f, m = KB.roh(t)
					local e, b = SD.EINGEBAUT[m] or M.Color3.new(1, 1, 1), SD.VARIANTEN[t.MaterialVariant][2]
					local q = hell(M.Color3.new(f.R * b.R, f.G * b.G, f.B * b.B)) / math.max(1e-3, hell(M.Color3.new(f.R * e.R, f.G * e.G, f.B * e.B)))
					if q < wenigste then w, wenigste = t, q end
				end
				local merk = w.Color
				local f0 = KB.roh(w)
				w.Color = if wenigste < 0.79 then f0 else M.Color3.new(w.Color.R * 0.7, w.Color.G * 0.7, w.Color.B * 0.7) -- machen alle Bilder dieser Karte kaum dunkler: ein Teil von Hand abdunkeln
				pruefe("Gegenprobe: Ohne den Ausgleich der Farbe wäre ein Teil zu dunkel", #falschHell() == 1)
				w.Color = merk
			end
		end

		-- Solange ein Bild nicht da ist, steht nirgends die aufgehellte Farbe: noch unterwegs, zu langsam, Netz weg, gelöscht
		Lei.setze(1)
		local krank = KB.stoffe(bild)[2]
		local nr = "rbxassetid://" .. SD.VARIANTEN[krank][3]
		KS.WARTE = 0
		for _, art in { "nie", "Fehler", M.Enum.AssetFetchStatus.TimedOut, M.Enum.AssetFetchStatus.Failure } do
			local name = if type(art) == "string" then art else art.Name
			KS.vergessen()
			table.clear(gefragt)
			wie[nr] = art
			bauen(nummer[n])
			for _ = 1, 400 do Zier.pruefen() MW.pruefen() Fe.pruefen() An.pruefen() KS.pruefen() M.lauf(0.03) end
			local l, z = benutzt()
			local bl = falschHell()
			local mal = gefragt[nr] or 0
			local grenze = if name == "nie" or name == "Failure" then 1 else KS.VERSUCHE
			pruefe(n .. ": Bild „" .. name .. "“: Seine Teile bleiben beim eingebauten Material in ihrer eigenen Farbe, die anderen Stoffe sind da", l[krank] == nil and z == #KB.stoffe(bild) - 1 and #bl == 0 and mal == grenze, krank .. ", " .. z .. " andere, " .. mal .. "-mal gefragt, falsch " .. kurz(bl))
			wie[nr] = nil
			if name ~= "nie" and name ~= "Failure" then
				bauen(nummer[n]) -- nächste Karte: noch einmal versuchen
				M.lauf(1)
				fertig()
				pruefe("… und mit der nächsten Karte klappt es wieder", (benutzt()[krank] or 0) > 0)
			end
		end
		KS.WARTE = 20
		KS.vergessen()
		wie.alle = "nie"
		bauen(nummer[n])
		for _ = 1, 60 do KS.pruefen() M.lauf(0.03) end
		local _, z0 = benutzt()
		pruefe(n .. ": Bevor ein Bild geladen ist, zeigt kein Teil einen Stoff", z0 == 0 and #falschHell() == 0)
		wie.alle = nil
		KS.vergessen()

		-- „Niedrig“: kein Bild wird je angefordert
		table.clear(gefragt)
		Lei.setze(3)
		bauen(nummer[n])
		M.lauf(1)
		fertig()
		stoffeDa()
		local _, z3 = benutzt()
		pruefe(n .. " auf „Niedrig“: kein Stoff zu sehen und kein einziges Bild angefordert", z3 == 0 and next(gefragt) == nil and Lei.stufe == 1)
		Lei.setze(2)
		fertig()
		local zuviel = {}
		for a in gefragt do
			local ok = false
			for _, v in KB.stoffe(bild, 2) do for i = 3, 5 do if a == "rbxassetid://" .. SD.VARIANTEN[v][i] then ok = true end end end
			if not ok then table.insert(zuviel, a) end
		end
		pruefe(n .. " auf „Mittel“: nur die Bilder der großen Flächen", next(gefragt) ~= nil and #zuviel == 0, kurz(zuviel))

		-- von „Hoch“ auf „Niedrig“ und zurück
		Lei.setze(1)
		bauen(nummer[n])
		fertig()
		local vorher, reibung = aussehen(), {}
		for i, t in alle({ "Karte" }) do reibung[i] = if t.CanCollide then griff(t) else false end
		-- in Häppchen: Mit winziger Rechenzeit je Bild wechselt in jedem Bild höchstens ein Teil, mit riesiger alles auf einmal
		local echt, happen, jeBild, gewechselt = KB.verbergen, Lei.HAPPEN, 0, 0
		KB.verbergen = function(t: any) jeBild += 1 gewechselt += 1 echt(t) end
		local hoechstens = 0
		Lei.HAPPEN = { -1, 0.004, 0.004 } -- die Uhr der Nachbildung steht innerhalb eines Bildes: -1 heißt „Bild ist immer voll“
		Lei.setze(3)
		KS.pruefen()
		for _ = 1, 6000 do
			hoechstens = math.max(hoechstens, jeBild)
			jeBild = 0
			if KS.ruht() then break end
			M.lauf(0.03)
		end
		pruefe(n .. ": Beim Wechsel auf „Niedrig“ wird in Häppchen umgestellt, nicht alles in einem Bild", KS.ruht() and gewechselt > 100 and hoechstens <= 2, gewechselt .. " Teile, höchstens " .. hoechstens .. " je Bild")
		local mitStoff, rutscht = 0, 0
		for i, t in alle({ "Karte" }) do
			if t:GetAttribute(KB.STOFF) then mitStoff += 1 end
			if t.CanCollide and griff(t) ~= reibung[i] then rutscht += 1 end
		end
		local _, z5 = benutzt()
		pruefe(n .. " auf „Niedrig“: kein Stoff mehr, jedes Teil in seiner eigenen Farbe, dieselbe Reibung", z5 == 0 and mitStoff > 40 and #falschHell() == 0 and rutscht == 0, mitStoff .. " Teile, Reibung anders " .. rutscht)
		Lei.HAPPEN = { 1e6, 1e6, 1e6 }
		Lei.setze(1)
		stoffeDa()
		jeBild = 0
		Lei.setze(3)
		KS.pruefen()
		pruefe("Gegenprobe: mit unbegrenzter Rechenzeit ginge alles in einem Bild", jeBild > 100, jeBild .. " Teile")
		KB.verbergen, Lei.HAPPEN = echt, happen
		Lei.setze(1)
		fertig()
		pruefe(n .. ": Wieder auf „Hoch“ sieht jedes Teil aus wie vorher", anders(vorher) == 0, "anders " .. anders(vorher))
		-- der Boden, sonst das erste Teil mit einem echten Stoff (der Rasen im Kirschgarten hat keinen)
		local vergessen = workspace.Karte:FindFirstChild("Boden")
		if (vergessen.MaterialVariant or "") == "" then
			for _, t in alle({ "Karte" }) do if (t.MaterialVariant or "") ~= "" then vergessen = t break end end
		end
		vergessen.MaterialVariant = ""
		pruefe("Gegenprobe: ein vergessenes Teil fällt auf", anders(vorher) == 1)

		-- ein Teil, das erst später ankommt
		for st, name in { "Hoch", "Mittel", "Niedrig" } do
			Lei.setze(st)
			bauen(nummer[n])
			fertig()
			stoffeDa()
			local p = M.Instance.new("Part")
			local probe = KB.stoffe(bild, 2)[1]
			p.Name, p.Material, p.CanCollide = "Wand", SD.VARIANTEN[probe][1], true
			p:SetAttribute(KB.STOFF, probe)
			p.Parent = workspace.Karte
			local sofort = p.MaterialVariant or ""
			stoffeDa()
			pruefe("Ein Teil, das auf „" .. name .. "“ erst später ankommt, bekommt den richtigen Stoff", sofort == "" and (p.MaterialVariant or "") == (if st == 3 then "" else probe))
			p:Destroy()
		end

		-- Die Variante gibt es nicht (etwa mit einer alten Datei): eingebautes Material, sonst alles wie immer
		Lei.setze(1)
		local weg = KB.stoffe(bild)[1]
		local alt = MaterialService:FindFirstChild(weg)
		alt.Parent = nil
		KS.vergessen()
		bauen(nummer[n])
		M.lauf(1)
		fertig()
		local l2, z2 = benutzt()
		pruefe(n .. ": Fehlt ein Stoff in der Spieldatei, behalten seine Teile das eingebaute Material", l2[weg] == nil and z2 == #KB.stoffe(bild) - 1 and #falschHell() == 0, weg .. " fehlt, " .. z2 .. " andere bleiben")
		alt.Parent = MaterialService
		stoffeDa()
		pruefe("… und kommt er später an, ist er zu sehen", (benutzt()[weg] or 0) > 0)

		-- Wandbilder malen abgeplatzte Stellen in der Farbe ihres Trägers: Sie muss die der neuen Wand sein
		local function fremd(): (number, number)
			local z, f = 0, 0
			for _, t in alle({ "Karte" }) do
				if t.Name ~= "Fassade" or not t:GetAttribute("Graffiti") then continue end
				z += 1
				local passt = false
				for _, w in alle({ "Karte" }) do
					if w.CanCollide and (w.Name == "Wand" or w.Name == "Mauer") then
						local o, c1 = w.CFrame:PointToObjectSpace(t.Position), (KB.roh(w))
						if math.abs(o.X) < w.Size.X / 2 + 0.3 and math.abs(o.Y) < w.Size.Y / 2 and math.abs(o.Z) < w.Size.Z / 2 + 0.3 and math.abs(c1.R - t.Color.R) + math.abs(c1.B - t.Color.B) < 0.02 then passt = true end
					end
				end
				if not passt then f += 1 end
			end
			return z, f
		end
		local zt, ft = fremd()
		pruefe(n .. ": Träger der Wandbilder haben die Farbe der neuen Wand", ft == 0, zt .. " Träger, falsch " .. ft)
		for _, t in alle({ "Karte" }) do if t:GetAttribute("Graffiti") then t.Color = M.Color3.fromRGB(71, 122, 165) end end
		pruefe("Gegenprobe: das alte Blau fällt auf", zt == 0 or select(2, fremd()) == zt)

		-- Sockel: läuft an den langen Mauern durch, kein kurzes grünes Rechteck
		if bild.mauerwerk and bild.mauerwerk.stoffe and bild.mauerwerk.stoffe.sockel then
			local function sockel(): (number, number, number)
				local z, lang, kurzS = 0, 0, 0
				for _, t in alle({ "Mauerwerk" }) do
					if math.abs(t.Size.Z - 0.05) > 0.001 or t.Size.Y < 0.9 or t:GetAttribute(KB.STOFF) ~= bild.mauerwerk.stoffe.sockel then continue end
					if math.abs(t.Position.Z) < workspace.Karte:GetAttribute("Tiefe") / 2 - 0.5 then continue end
					z += 1
					lang += t.Size.X
					if t.Size.X < 1.9 then kurzS += 1 end
				end
				return z, lang, kurzS
			end
			local z, lang, kurzS = sockel()
			local breit = workspace.Karte:GetAttribute("Breite") * 2
			pruefe(n .. ": Der Sockel läuft an beiden langen Mauern durch (über 85 %), kein Stück unter 2 Studs", lang > breit * 0.85 and kurzS == 0, string.format("%d Stücke, %.0f von %.0f Studs, kurz %d", z, lang, breit, kurzS))
			local t = M.Instance.new("Part")
			t.Size, t.CFrame, t.Parent = M.Vector3.new(1, 3, 0.05), M.CFrame.new(0, 2, workspace.Karte:GetAttribute("Tiefe") / 2), workspace.Mauerwerk
			t:SetAttribute(KB.STOFF, bild.mauerwerk.stoffe.sockel)
			pruefe("Gegenprobe: ein kurzes Stück fällt auf", select(3, sockel()) == 1)
		end
	end

	-- ---------- Von einer Karte mit Stoffen zur nächsten: keine Reste ----------
	-- Eine Runde durch alle Karten mit eigenem Bild, wie im Spiel ohne Neustart. Danach muss jede genau so aussehen, als wäre sie die erste gewesen
	local reihe = {}
	for _, n in namen do if #KB.stoffe(BILD[n]) > 0 then table.insert(reihe, n) end end
	if #reihe < 2 then print("  (Wechsel von Stoff-Karte zu Stoff-Karte: braucht mindestens zwei Karten, übersprungen)") end
	local function abdruck(): { string }
		local licht = string.split(lichtText(), ";")
		licht[table.find(KB.WERTE, "Lighting.GeographicLatitude") :: number] = "" -- die Breite sucht Kartenlicht.luau selbst (Abschnitt 3 prüft das); die feste Sonne der Nachbildung lässt es weitersuchen
		local l = { table.concat(licht, ";") }
		for _, t in alle({ "Karte", "Mauerwerk", "Anbau" }) do
			table.insert(l, t.Name .. " " .. zahl(t.Size.X) .. "/" .. zahl(t.Size.Y) .. "/" .. zahl(t.Size.Z) .. " " .. cfText(t.CFrame) .. " " .. zahl(t.Color.R) .. zahl(t.Color.G) .. zahl(t.Color.B) .. tostring(t.Material) .. " " .. (t.MaterialVariant or "") .. " " .. tostring(griff(t)))
		end
		return l
	end
	-- Was ist auf dieser Karte falsch? Stoffe, die nicht zu ihr gehören (an einem Teil oder noch freigegeben), aufgehellte Farben ohne Bild
	local function reste(n: string): { string }
		local l, eigen, z = {}, KB.stoffe(BILD[n], Lei.stufe), benutzt()
		for v, wieviel in z do if not table.find(eigen, v) then table.insert(l, wieviel .. " Teile mit fremdem " .. v) end end
		for _, v in eigen do if not z[v] then table.insert(l, v .. " fehlt") end end
		for v in SD.VARIANTEN do if KB.erlaubt(v) and not table.find(eigen, v) then table.insert(l, v .. " noch freigegeben") end end
		for _, f in (falschHell()) do table.insert(l, f) end
		return l
	end
	-- Bilder, die geholt wurden, obwohl diese Karte sie auf dieser Stufe nicht zeigt
	local function fremdeBilder(n: string): ({ string }, number)
		local eigen, l, z = {}, {}, 0
		for _, v in KB.stoffe(BILD[n], Lei.stufe) do for i = 3, 5 do eigen["rbxassetid://" .. SD.VARIANTEN[v][i]] = true end end
		for a in gefragt do
			z += 1
			if not eigen[a] then table.insert(l, a) end
		end
		return l, z
	end
	-- Der Server zeigt nie einen Stoff, hier teilen sich Server und Gerät aber die Freigaben: solange er baut, gelten sie nicht. Danach gilt wieder, was das Gerät von der alten Karte noch hat
	local freigeben = KB.erlauben
	local function serverBaut(n: string)
		local da = {}
		for v in SD.VARIANTEN do if KB.erlaubt(v) then table.insert(da, v) freigeben(v, false) end end
		bauen(nummer[n])
		for _, v in da do freigeben(v, true) end
	end
	local function aufstellen(n: string)
		math.randomseed(1)
		table.clear(gefragt)
		serverBaut(n)
		M.lauf(1)
		fertig()
	end
	for st, name in if #reihe >= 2 then { "Hoch", "Mittel" } else {} do
		Lei.setze(st)
		local allein: { [string]: { string } } = {}
		local zuviel, bilder = {}, {}
		for _, n in reihe do
			Karten.abbauen()
			M.lauf(0.1)
			KS.vergessen()
			aufstellen(n)
			allein[n] = abdruck()
			local f, z = fremdeBilder(n)
			for _, a in f do table.insert(zuviel, n .. " " .. a) end
			if z ~= #KB.stoffe(BILD[n], Lei.stufe) * 3 then table.insert(zuviel, n .. ": " .. z .. " Bilder") end
			table.insert(bilder, n .. " " .. z)
		end
		pruefe("„" .. name .. "“: Jede Karte holt genau die Bilder ihrer eigenen Stoffe (drei je Stoff), keins einer anderen Karte", #zuviel == 0, table.concat(bilder, ", ") .. ", falsch " .. kurz(zuviel))
		KS.vergessen()
		aufstellen(reihe[#reihe])
		local falsch, anderes, fremde, geholt = {}, {}, {}, {}
		for _, n in reihe do
			aufstellen(n)
			for _, r in reste(n) do table.insert(falsch, n .. ": " .. r) end
			local u = gleich(abdruck(), allein[n])
			if u then table.insert(anderes, n .. ": " .. u) end
			local f, z = fremdeBilder(n)
			for _, a in f do table.insert(fremde, n .. " " .. a) end
			table.insert(geholt, n .. " " .. z)
		end
		pruefe("„" .. name .. "“: Beim Wechsel von einer Stoff-Karte zur nächsten bleibt kein Stoff und keine aufgehellte Farbe der alten Karte", #falsch == 0, kurz(falsch))
		pruefe("„" .. name .. "“: … jedes Teil und das Licht sehen aus, als wäre die Karte die erste gewesen", #anderes == 0, kurz(anderes))
		pruefe("„" .. name .. "“: … nachgeladen wird nur, was die neue Karte braucht", #fremde == 0, "Bilder: " .. table.concat(geholt, ", ") .. ", falsch " .. kurz(fremde))
		-- Die Bilder der alten Karte sind noch unterwegs, wenn die neue kommt
		KS.vergessen()
		serverBaut(reihe[1])
		KS.pruefen()
		local unterwegs = not KS.ruht()
		aufstellen(reihe[2])
		local u = gleich(abdruck(), allein[reihe[2]])
		pruefe("„" .. name .. "“: Kommen die Bilder der alten Karte erst nach dem Wechsel an, zeigt sie niemand", unterwegs and #reste(reihe[2]) == 0 and u == nil, kurz(reste(reihe[2])) .. (u or ""))
		if st == 1 then
			-- Gegenproben: Freigabe der alten Karte vergessen; Rest an der Wand; eine Karte, die alles lädt
			local echtE, echtS = KB.erlauben, KB.stoffe
			aufstellen(reihe[1])
			KB.erlauben = function(v: string, ja: boolean) if ja then echtE(v, ja) end end
			aufstellen(reihe[2])
			pruefe("Gegenprobe: Würde die Freigabe der alten Karte vergessen, fiele es auf", #reste(reihe[2]) > 0, kurz(reste(reihe[2])))
			KB.erlauben = echtE
			for v in SD.VARIANTEN do echtE(v, false) end
			KS.vergessen()
			aufstellen(reihe[2])
			local vor = #reste(reihe[2])
			local fremd = ""
			for _, v in KB.stoffe(BILD[reihe[1]]) do if not table.find(KB.stoffe(BILD[reihe[2]]), v) then fremd = v end end
			local t = M.Instance.new("Part")
			t.Material, t.MaterialVariant, t.Parent = SD.VARIANTEN[fremd][1], fremd, workspace.Mauerwerk
			pruefe("Gegenprobe: ein einziges liegen gebliebenes Teil der alten Karte fällt auf", vor == 0 and #reste(reihe[2]) > 0 and gleich(abdruck(), allein[reihe[2]]) ~= nil, fremd)
			t:Destroy()
			KS.vergessen()
			KB.stoffe = function() local l = {} for v in SD.VARIANTEN do table.insert(l, v) end return l end
			aufstellen(reihe[2])
			KB.stoffe = echtS
			pruefe("Gegenprobe: Eine Karte, die alle Bilder der Spieldatei holt, fiele auf", #(fremdeBilder(reihe[2])) > 0, #(fremdeBilder(reihe[2])) .. " fremde Bilder")
			KS.vergessen()
		end
	end
	M.meta.METH.PreloadAsync = echtLaden
	-- Karten ohne neues Aussehen tragen keinen Stoff
	-- (serverBaut oben gibt nach dem Bauen Stoffe der alten Karte wieder frei. Im Spiel gibt nur Kartenstoff.luau frei, darum hier aufräumen: Das Raketenfeld trägt Zettel)
	for v in SD.VARIANTEN do KB.erlauben(v, false) end
	Lei.setze(1)
	bauen(OHNE)
	M.lauf(1)
	fertig()
	local _, z = benutzt()
	pruefe("Eine Karte ohne eigenes Bild benutzt keinen Stoff", z == 0, z .. " Stoffe")
end

-- ---------- Die letzten leeren Stellen (Teil 9): Boden, Wände und Ferne ----------
do
	local function dran(n: string): boolean return NUR_KARTEN == "" or string.find("," .. NUR_KARTEN .. ",", "," .. n .. ",", 1, true) ~= nil end
	local function auf(n: string): (any, any)
		Lei.setze(1)
		bauen(nummer[n])
		M.lauf(1)
		fertig()
		local an, ferne = {}, {}
		for _, w in { workspace.Anbau, workspace:FindFirstChild("Ferne") } do
			if w then for _, t in w:GetDescendants() do if t:IsA("BasePart") then table.insert(if w.Name == "Anbau" then an else ferne, t) end end end
		end
		return an, ferne
	end
	local function zaehle(l: { any }, f: (any) -> boolean): number
		local n = 0
		for _, t in l do if f(t) then n += 1 end end
		return n
	end
	local function flach(stoff: string, gross: number): (any) -> boolean
		return function(t: any): boolean return t.MaterialVariant == stoff and t.Size.Y < 0.12 and t.Size.X * t.Size.Z > gross end
	end
	local function kante(t: any): boolean return t.Material.Name == "Concrete" and math.abs(t.Size.Y - 0.25) < 0.001 and math.min(t.Size.X, t.Size.Z) < 0.5 end
	if dran("Neonkreuzung") then
		local an = auf("Neonkreuzung")
		local b, k = zaehle(an, flach("BD_Asphalt", 60)), zaehle(an, kante)
		pruefe("Neonkreuzung: Fahrbahnen aus Asphalt mit Bordsteinen statt einer leeren grauen Fläche", b >= 10 and k >= 20, b .. " Bahnen, " .. k .. " Bordsteine")
		local flaschen = zaehle(workspace.Karte:GetDescendants(), function(t: any): boolean
			if not t:IsA("BasePart") or t.Shape ~= M.Enum.PartType.Cylinder then return false end
			return math.abs(t.Size.X - 0.6) < 0.001 and math.abs(t.Size.Y - 0.36) < 0.001
		end)
		pruefe("Neonkreuzung: Im Regal der Nudelbar stehen keine schlanken bunten Flaschen", flaschen == 0, flaschen .. " Flaschen")
	end
	if dran("Neon-Distrikt") then
		local an = auf("Neon-Distrikt")
		local b, g = zaehle(an, flach("BD_Asphalt", 60)), zaehle(an, flach("BD_Pflaster", 20))
		pruefe("Neon-Distrikt: Fahrbahnen und gepflasterte Gleise füllen die Bodenmitte", b >= 12 and g >= 2, b .. " Bahnen, " .. g .. " Pflasterbetten")
	end
	if dran("Atomsiedlung") then
		auf("Atomsiedlung")
		pruefe("Atomsiedlung: Der Wüstenboden ist feiner Kies statt glatter Betonplatten", workspace.Karte.Boden.MaterialVariant == "BD_Lehmputz", tostring(workspace.Karte.Boden.MaterialVariant))
	end
	if dran("Schrottplatz") then
		local _, fe = auf("Schrottplatz")
		local r = zaehle(fe, function(t: any): boolean return t.Name == "Kranrippe" or t.Name == "Krangurt" end)
		local fest = zaehle(fe, function(t: any): boolean return string.sub(t.Name, 1, 4) == "Kran" and (t.CanCollide or t.CanQuery or t.CastShadow) end)
		pruefe("Schrottplatz: Die Kranbrücke hat Gurte und Rippen, nichts davon ist fest oder wirft Schatten", r >= 40 and fest == 0, r .. " Teile, fest " .. fest)
	end
	if dran("Turmarena") then
		local _, fe = auf("Turmarena")
		local p, s = zaehle(fe, function(t: any): boolean return t.Name == "Turmpfeiler" end), zaehle(fe, function(t: any): boolean return t.Name == "Turmsims" end)
		pruefe("Turmarena: Die Hochhäuser haben Pfeiler, Gesimse und Fensterbänder statt glatter Wände", p >= 100 and s >= 20, p .. " Pfeiler, " .. s .. " Gesimse")
	end
	if dran("Kirschgarten") then
		local an = auf("Kirschgarten")
		local w = zaehle(an, flach("BD_Kies", 40))
		local toene, z = {}, 0
		for _, t in an do
			if t.Material.Name == "LeafyGrass" and not toene[t.Color:ToHex()] then toene[t.Color:ToHex()] = true z += 1 end
		end
		pruefe("Kirschgarten: Kieswege teilen den Rasen, die Hecken haben mehrere Grüntöne", w >= 12 and z >= 4, w .. " Wege, " .. z .. " Töne")
	end
	-- Berge: In jeder Welt mit Fels ziehen Schichten durch das Gestein, und jede hat ihre Farbe
	local Gel, glatt, welten = holen("client/Gelaende"), {}, 0
	for welt in Gel.WELT do
		local L = Gel.land(welt, 240, 140)
		if not L or welt == "moon" then continue end
		welten += 1
		local arten, n = {}, 0
		for y = 0, 120, 2 do
			local grund = if welt == "desert" or welt == "lava" then M.Enum.Material.Sandstone else M.Enum.Material.Rock
			local st = if L.schicht then L.schicht(y, grund, 200, 90) else grund
			if not arten[st] then arten[st] = true n += 1 end
			if not L.farben[st] then table.insert(glatt, welt .. " ohne Farbe") end
		end
		if n < 2 then table.insert(glatt, welt) end
	end
	pruefe("Berge: Fels hat in jeder Welt Schichten statt einer einzigen Farbe", welten >= 9 and #glatt == 0, welten .. " Welten, glatt " .. kurz(glatt))
end

-- ---------- Rasen, Nässe, Laub und Gestein (Teil 10) ----------
do
	local function dran(n: string): boolean return NUR_KARTEN == "" or string.find("," .. NUR_KARTEN .. ",", "," .. n .. ",", 1, true) ~= nil end
	local function stehen(n: string, stufe: number)
		Lei.setze(1)
		bauen(nummer[n])
		Lei.setze(stufe)
		M.lauf(3)
		fertig()
		M.lauf(1)
	end
	local FLECK = { Pfuetze = true, Oelfleck = true, Moos = true, Gras = true, Rasen = true, Rasenmatte = true, Aschefleck = true, Lehmfleck = true }
	local function scheiben(): number
		local n = 0
		for _, t in workspace.Karte:GetDescendants() do
			if t:IsA("Part") and FLECK[t.Name] and t.Shape == M.Enum.PartType.Cylinder and sicht(t) then n += 1 end
		end
		for _, t in alle({ "Anbau" }) do -- auch die Anbauten legen keine runden Lachen mehr hin (Gullydeckel aus Metall und die Krater im Mondstaub dürfen rund sein)
			local m = t.Material.Name
			if t:IsA("Part") and t.Shape == M.Enum.PartType.Cylinder and sicht(t) and t.Size.X < 0.06 and t.Size.Y > 1.4 and math.abs(t.CFrame.RightVector.Y) > 0.99 and t.Position.Y < 0.4 and (m == "SmoothPlastic" or m == "Asphalt" or m == "Grass" or m == "LeafyGrass" or m == "Ground" or m == "Sand") then n += 1 end
		end
		return n
	end
	-- weiche Formen auf der Fläche mit diesem Namen: Farben und kleinster Auslauf (Bildpunkte)
	local function weich(name: string): (number, { any }, number)
		local n, farben, schmal = 0, {}, 1e9
		local o = workspace:FindFirstChild("Weichfleck")
		for _, g in if o then o:GetDescendants() else {} do
			if g.ClassName ~= "SurfaceGui" or g.Name ~= name then continue end
			for _, r in g:GetChildren() do
				local s = r:FindFirstChildOfClass("UIShadow")
				if s then n += 1 schmal = math.min(schmal, s.BlurRadius.Offset) table.insert(farben, s.Color) end
			end
		end
		return n, farben, schmal
	end
	local hart, leer, eng, weg, viel = {}, {}, {}, {}, {}
	for _, n in namen do
		if not dran(n) then continue end
		stehen(n, 3)
		local alt = scheiben()
		if alt == 0 then continue end
		for _, st in { 1, 2 } do
			stehen(n, st)
			local z, _, schmal = weich("Weichfleck")
			if scheiben() > 0 then table.insert(hart, n .. " " .. scheiben()) end
			if z < alt / 5 then table.insert(leer, n .. " " .. z .. " statt " .. alt .. " Scheiben") end
			if z > 0 and schmal < 1 then table.insert(eng, n .. " " .. schmal) end
			if z > (if st == 1 then 460 else 170) then table.insert(viel, n .. " " .. z) end
		end
		Lei.setze(3)
		M.lauf(3)
		fertig()
		if scheiben() ~= alt then table.insert(weg, n .. " " .. scheiben() .. " statt " .. alt) end
	end
	pruefe("Flecken am Boden: Auf „Hoch“ und „Mittel“ ist keine der runden Scheiben mehr zu sehen, weiche Flecken liegen an ihrer Stelle", #hart == 0 and #leer == 0 and #eng == 0, kurz(hart) .. " / " .. kurz(leer) .. " / " .. kurz(eng))
	pruefe("Flecken am Boden: höchstens 460 weiche Formen auf „Hoch“, 170 auf „Mittel“; wer auf „Niedrig“ umschaltet, bekommt die einfachen Scheiben zurück", #viel == 0 and #weg == 0, kurz(viel) .. " / " .. kurz(weg))

	if dran("Kirschgarten") then
		stehen("Kirschgarten", 1)
		local _, s, v = (KB.roh(workspace.Karte.Boden)):ToHSV()
		local _, farben = weich("Weichfleck")
		local toene, z = {}, 0
		for _, f in farben do if f.G >= f.B and not toene[f:ToHex()] then toene[f:ToHex()] = true z += 1 end end
		pruefe("Kirschgarten: Der Rasen ist gedeckt statt hellgrün und hat mindestens fünf ineinanderlaufende Töne", s < 0.25 and v < 0.62 and z >= 5, string.format("Sättigung %.2f, Helligkeit %.2f, %d Töne", s, v, z))
	end
	if dran("Neonkreuzung") then
		stehen("Neonkreuzung", 1)
		local z, farben = weich("Glanz")
		local arten, n = {}, 0
		for _, f in farben do local h, s = f:ToHSV() local k = math.floor(h * 12) if s > 0.25 and not arten[k] then arten[k] = true n += 1 end end
		local tafeln, lisenen = 0, 0
		local waende = {}
		for _, t in workspace.Karte:GetDescendants() do if t:IsA("BasePart") and t.Name == "Innenwand" then table.insert(waende, t) end end
		for _, t in alle({ "Anbau" }) do
			if t.MaterialVariant == "BD_Platten" then
				for _, w in waende do
					local o = w.CFrame:PointToObjectSpace(t.Position)
					if math.abs(o.X) < w.Size.X / 2 + 0.1 and math.abs(o.Y) < w.Size.Y / 2 and math.abs(o.Z) < w.Size.Z / 2 + 0.1 then tafeln += 1 break end
				end
			elseif t.MaterialVariant == "BD_Beton" and t.Size.X < 0.7 and t.Size.Y > 5 then lisenen += 1 end
		end
		pruefe("Neonkreuzung: Der nasse Asphalt spiegelt die Lichter in mindestens vier Farben, weich und ohne harte Streifen", z >= 150 and z <= 380 and n >= 4, z .. " Formen, " .. n .. " Farben")
		pruefe("Neonkreuzung: Die glatten Häuser haben Fassadenplatten, die ruhigen Wände Lisenen", tafeln >= 60 and lisenen >= 30, tafeln .. " Platten, " .. lisenen .. " Lisenen")
	end
	local kahl, ragt = {}, {}
	for _, n in { "Kirschgarten", "Tempelhof", "Tempelruinen", "Wüstenfort", "Atomsiedlung" } do
		if not dran(n) then continue end
		stehen(n, 1)
		local kronen = {}
		for _, t in workspace.Karte:GetDescendants() do if t:IsA("BasePart") and (t.Name == "Krone" or t.Name == "Palmwedel") and sicht(t) then table.insert(kronen, t) end end
		local dazu, schoepfe = {}, alle({ "Laubwerk" })
		for _, t in schoepfe do
			local gut = false
			for _, k in kronen do
				local o, g = k.CFrame:PointToObjectSpace(t.Position), k.Size / 2
				if (o.X / g.X) ^ 2 + (o.Y / g.Y) ^ 2 + (o.Z / g.Z) ^ 2 <= 1 then -- die Mitte des Büschels sitzt in der Krone, außen steht nur sein Rand vor
					gut = true
					dazu[k] = dazu[k] or {}
					dazu[k][t.Color:ToHex()] = true
				end
			end
			if not gut or t.CanCollide or t.CanQuery or t.CastShadow or t.Position.Y < 7.5 then table.insert(ragt, n) end
		end
		for _, k in kronen do
			local z = 0
			for _ in dazu[k] or {} do z += 1 end
			if z < 2 then table.insert(kahl, n) end
		end
	end
	pruefe("Bäume und Palmen: An jeder Krone sitzen Büschel in mindestens zwei weiteren Tönen, keins ist fest oder schwebt daneben", #kahl == 0 and #ragt == 0, "kahl " .. kurz(kahl) .. ", falsch " .. kurz(ragt))
	if dran("Kristallhöhle") then
		stehen("Kristallhöhle", 1)
		local L = holen("client/Gelaende").land("cave", 240, 140)
		local land = KB.fuer("Kristallhöhle").land
		local min, max, arten = 1, 0, {}
		for y = 0, 110, 2 do
			local st = L.schicht(y, M.Enum.Material.Rock, 160, 90)
			local f = land[st] or L.farben[st]
			local v = 0.3 * f.R + 0.59 * f.G + 0.11 * f.B
			min, max = math.min(min, v), math.max(max, v)
			arten[st] = (arten[st] or 0) + 1
		end
		local n, grau = 0, true
		for st in arten do n += 1 if not land[st] then grau = false end end
		local lagen = 0
		for _, t in alle({ "Anbau" }) do if t.MaterialVariant == "BD_Mond" and t.Size.X > 3 and t.Size.Y < 1.2 and t.Position.Y > 1 then lagen += 1 end end
		pruefe("Kristallhöhle: Drei deutlich verschieden helle Gesteinsschichten in den Farben der Karte, auch an den Felswänden der Arena", n >= 3 and grau and max - min > 0.18 and lagen >= 150, string.format("%d Arten, Abstand %.2f, %d Lagen", n, max - min, lagen))
	end
	Lei.setze(1)
end

-- ---------- Nichts überstrahlt (R-4.5) ----------
-- In echtem Roblox scheinen Lampen durch Wände und addieren sich: Mit Strahlern von 13 bis 20 und voller Belichtung waren Wände und Böden in Studio weiß.
do
	local zuviel, n = {}, 0
	for name, bild in KB.BILD do
		local h = bild.licht and bild.licht.hoch or {}
		for _, s in bild.strahler or {} do
			n += 1
			if s.hell > 12 then table.insert(zuviel, name .. " Strahler " .. s.hell) end
		end
		local a = h["Lighting.OutdoorAmbient"]
		local summe = (if a then (a.R + a.G + a.B) / 3 else 0.5) * 2 ^ (h["Lighting.ExposureCompensation"] or 0)
		if not string.find(name, "Polar") and not string.find(name, "Container") and summe > 1.3 then table.insert(zuviel, string.format("%s Grundlicht %.2f", name, summe)) end
	end
	pruefe("Kein Strahler und kein Grundlicht brennt die Wände weiß", n > 20 and #zuviel == 0, n .. " Strahler, zu hell: " .. table.concat(zuviel, ", ", 1, math.min(#zuviel, 8)))
end

pruefe("Keine Fehler im Hintergrund", #M.fehler == 0, tostring(M.fehler[1]))
print(string.format("Kartenbild: %d gut, %d schlecht", gut, schlecht))
if schlecht > 0 then error("Kartenbild-Prüfung fehlgeschlagen") end
