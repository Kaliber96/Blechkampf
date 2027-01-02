-- ===== Wie Zombies klingen (siehe tests/zmklang.sh; Anfang aus tests/zmhilfe.luau) =====
print("== Zombies hören ==")
skript("client/Main", cl)
M.lauf(3) ruhe() weg()
local Ton, Uhr, Leistung = geladen["client/Ton"], geladen["shared/Uhr"], geladen["client/Leistung"]
local K: any = if MOD["client/Zmklang"] then geladen["client/Zmklang"] else nil
local cam = workspace.CurrentCamera
local H = V3.new(0, 2.4, 0)
-- NUR: nur diese Abschnitte (für die Gegenproben), leer = alle
local function nur(n: number): boolean return NUR == "" or string.find("," .. NUR .. ",", "," .. n .. ",", 1, true) ~= nil end

-- Zu welchem Anlass gehört eine Aufnahme? (Der alte Stand hat keine Liste: Dort zählen die Namen, unter denen Zombies klangen)
local anlass: { [string]: string } = {}
local LAUTE: any = if K then K.LAUTE else {}
for name, e in LAUTE do for i = 1, #e do anlass["rbxassetid://" .. e[i][1]] = name end end
local function was(g: any): string?
	return if g.name == "Zombie" then anlass[g.id] elseif g.name == "zombie_laut" or g.name == "zombie_tot" then g.name else nil
end

-- Die Kamera ist das Ohr: fest an einem Ort mit Blick auf einen anderen
local auge, blick = V3.new(0, 5, 0), V3.new(0, 5, -10)
M.renderSchritte.AAkamera = function() cam.CFrame = M.CFrame.lookAt(auge, blick) end
local meiste, meisteLeise, instanzen = 0, 0, 0
local function bild()
	cam.CFrame = M.CFrame.lookAt(auge, blick)
	local a = kampf(A)
	if a and a.lebt then a.hp, a.stillSek = a.maxHp, 0 end
	if not K then return end
	meiste = math.max(meiste, #K.stimmen)
	local leise = 0
	for _, v in K.stimmen do if string.find(v.name, "^murren") or string.find(v.name, "^knurren") then leise += 1 end end
	meisteLeise = math.max(meisteLeise, leise)
end
-- lässt die Zeit laufen und gibt zurück, was von Zombies zu hören war: { Anlass → wie oft }, dazu die Folge
local function hoeren(sek: number, jeBild: (() -> ())?): ({ [string]: number }, { any })
	table.clear(M.gespielt)
	local folge: { any } = {}
	local nr = 0
	M.lauf(sek, function()
		bild()
		if jeBild then jeBild() end
		for i = nr + 1, #M.gespielt do
			local w = was(M.gespielt[i])
			if w then table.insert(folge, { was = w, id = M.gespielt[i].id, t = M.jetzt(), tempo = M.gespielt[i].tempo }) end
		end
		nr = #M.gespielt
	end)
	local zahl: { [string]: number } = {}
	for _, f in folge do zahl[f.was] = (zahl[f.was] or 0) + 1 end
	return zahl, folge
end
local function liste(z: { [string]: number }): string
	local l = {}
	for n, k in z do table.insert(l, n .. " " .. k) end
	table.sort(l)
	return table.concat(l, ", ")
end
local function summe(z: { [string]: number }, muster: string): number
	local n = 0
	for w, k in z do if string.find(w, muster) then n += k end end
	return n
end
local alles: { [string]: boolean } = {}
local function merken(z: { [string]: number }) for w in z do alles[w] = true end end

-- Ein freier Platz: die Halle, in der das Match beginnt
local mitte = kampf(A).wurzel.Position - V3.new(0, 2.35, 0)
-- „vorn“ ist dort, wo 30 Studs weit keine Wand im Weg steht (wo das Match beginnt, wechselt mit der Saat)
local vornW, weitF = 0, -1
do
	local nur = M.RaycastParams.new()
	nur.FilterType = M.Enum.RaycastFilterType.Include
	nur.FilterDescendantsInstances = { workspace:FindFirstChild("Karte") }
	for g = 0, 350, 10 do
		local w = math.rad(g)
		local t = workspace:Raycast(mitte + V3.new(0, 4, 0), V3.new(-math.sin(w), 0, -math.cos(w)) * 40, nur)
		local d = if t then (t.Position - mitte - V3.new(0, 4, 0)).Magnitude else 40
		if d > weitF then vornW, weitF = w, d end
	end
	print(string.format("  (freie Sicht: %.0f Studs)", weitF))
end
local function beiMir(x: number, z: number): any return mitte + V3.new(x * math.cos(vornW) + z * math.sin(vornW), 0, -x * math.sin(vornW) + z * math.cos(vornW)) end
auge, blick = mitte + V3.new(0, 4, 0), beiMir(0, -20) + V3.new(0, 4, 0)
local function still(z: any) z.hum.WalkSpeed = 0 z.ki.hieb = M.jetzt() + 1e6 return z end

-- ---------- 1) Die Liste ----------
if nur(1) then
	local schon, doppelt, kurz, n, hell = {}, 0, {}, 0, {}
	for name, e in LAUTE do
		n += 1
		if #e < 2 then table.insert(kurz, name) end
		if e.hoehe[2] > 1.05 then table.insert(hell, name) end
		for i = 1, #e do
			local a = e[i]
			if schon[a[1]] or type(a[2]) ~= "number" or a[2] <= 0 then doppelt += 1 end
			schon[a[1]] = true
		end
	end
	pruefe("Mindestens 45 Anlässe mit eigenen Aufnahmen, keine Aufnahme doppelt, jeder Anlass hat mehrere, alles tiefer gestimmt", n >= 45 and doppelt == 0 and #kurz == 0 and #hell == 0, n .. " Anlässe, " .. doppelt .. " doppelt " .. table.concat(kurz, " ") .. table.concat(hell, " "))
	pruefe("Im Zombie-Match geladen und an der Reihe", K ~= nil and K.an and K.bereit and Ton.zm == K)
end

-- ---------- 2) Jede Art hat ihre eigene Stimme ----------
for _, x in if nur(2) then { { 1, "1", "Schlurfer" }, { 2, "2", "Krabbler" }, { 3, "3", "Koloss" }, { 4, "4", "Zünder" }, { 8, "8", "Flicker" } } else {} do
	weg()
	auge = mitte + V3.new(0, 4, 0)
	still(zombie(beiMir(0, -26), x[1]))
	local z = hoeren(40)
	merken(z)
	local eigen, fremd = summe(z, "^murren" .. x[2] .. "$"), 0
	local redet = eigen + summe(z, "^knurren" .. (if x[2] == "8" then "1" else x[2]) .. "$") + summe(z, "^schrei")
	for _, a in { "1", "2", "3", "4", "8", "boss" } do if a ~= x[2] then fremd += summe(z, "^murren" .. a .. "$") + (if x[2] == "8" and a == "1" then 0 else summe(z, "^knurren" .. a .. "$")) end end
	pruefe(x[3] .. " stöhnt mit seiner eigenen Stimme", eigen >= 1 and redet >= 4 and fremd == 0, liste(z))
end

-- ---------- 3) Näher = häufiger und aggressiver, mit Ort ----------
if nur(3) then
	weg()
	local z = still(zombie(beiMir(0, -60), 1))
	hoeren(8)
	local fern = hoeren(60)
	z.figur:PivotTo(M.CFrame.new(beiMir(0, -9) + H))
	hoeren(5)
	local amOrt = true
	local nah = hoeren(60, function()
		if not K then return end
		for _, v in K.stimmen do if v.wesen and v.wesen.figur == z.figur and (v.ton.Parent.Position - z.wurzel.Position).Magnitude > 3 then amOrt = false end end
	end)
	merken(nah)
	local f, n = summe(fern, "urren1$") + summe(fern, "^zombie_laut"), summe(nah, "urren1$") + summe(nah, "^schrei1$") + summe(nah, "^zombie_laut")
	pruefe("Aus 9 Studs hört man ihn mindestens doppelt so oft wie aus 60, und er knurrt statt zu stöhnen", n >= 2 * f and f >= 3 and summe(nah, "^knurren1") > 3 * summe(nah, "^murren1") and summe(fern, "^knurren1") == 0, "fern: " .. liste(fern) .. " | nah: " .. liste(nah))
	pruefe("Die Stimme sitzt am Zombie", K ~= nil and amOrt)
end

-- ---------- 4) Entdecken, im Rücken ----------
if nur(4) then
	weg()
	hoeren(5)
	still(zombie(beiMir(0, -24), 1))
	local frei = hoeren(4)
	merken(frei)
	pruefe("Er sieht einen und schreit", summe(frei, "^schrei1") >= 1, liste(frei))
	-- hinter einer Wand
	weg()
	hoeren(5)
	local wand = M.inst("Part", "Probewand")
	wand.Size, wand.CFrame, wand.Anchored, wand.CanCollide, wand.CanQuery = V3.new(6, 60, 6), M.CFrame.new(beiMir(0, -14)), true, true, true
	wand.Parent = workspace:FindFirstChild("Karte")
	still(zombie(beiMir(0, -24), 1))
	local zu = hoeren(4)
	wand:Destroy()
	pruefe("Durch eine Wand entdeckt er niemanden", K ~= nil and summe(zu, "^schrei1") == 0, liste(zu))
	weg()
	still(zombie(beiMir(0, 8), 1)) -- hinter der Kamera
	local hinten = hoeren(20)
	merken(hinten)
	weg()
	still(zombie(beiMir(0, -8), 1))
	local vorn = hoeren(20)
	pruefe("Steht einer im Rücken, atmet er einem in den Nacken; steht er vorn, nicht", summe(hinten, "^nacken") >= 4 and summe(vorn, "^nacken") == 0, "hinten " .. summe(hinten, "^nacken") .. ", vorn " .. summe(vorn, "^nacken"))
end

-- ---------- 5) Zuschlagen, treffen, sterben: über den echten Server ----------
if nur(5) then
	for _, x in { { 1, "1" }, { 2, "2" }, { 3, "3" } } do
		weg()
		steh(A, mitte)
		local z = zombie(beiMir(0, -2.5), x[1])
		if x[1] == 3 then steh(A, beiMir(0, 1)) end
		local hieb = hoeren(4, function() kampf(A).hiebAb = 0 end)
		merken(hieb)
		pruefe("Art " .. x[1] .. " schlägt zu: eigener Kampfschrei, beim Spieler Biss und harter Schlag", summe(hieb, "^angriff" .. x[2]) >= 1 and summe(hieb, "^biss") >= 1 and summe(hieb, "^hieb") >= 1, liste(hieb))
		still(z)
	end
	for _, x in { { 1, "1" }, { 2, "2" }, { 3, "3" }, { 4, "4" }, { 8, "1" } } do
		weg()
		steh(A, beiMir(0, 6))
		local z = still(zombie(beiMir(0, -14), x[1]))
		hoeren(0.6)
		z.hp, z.maxHp = 900, 900
		local nr = 0
		local wehe = hoeren(3, function()
			nr += 1
			if nr % 5 == 0 then Kampf.schaden(z, 5, kampf(A), nr % 10 == 0, z.wurzel.Position) end
		end)
		merken(wehe)
		local ende = hoeren(1.2, function() if z.lebt then Kampf.tot(z, kampf(A), true, true) end end)
		merken(ende)
		pruefe("Art " .. x[1] .. ": Treffer knacken, er heult auf, stirbt mit eigener Stimme, schwerer Kopftreffer, der Körper schlägt auf",
			summe(wehe, "^fleisch") >= 8 and summe(wehe, "^schmerz") >= 1 and summe(ende, "^tod" .. x[2]) == 1 and summe(ende, "^kopf") == 1 and summe(ende, "^fall") == 1 and summe(ende, "^zombie_tot") == 0,
			liste(wehe) .. " | " .. liste(ende))
	end
	-- zehn auf einmal
	weg()
	local viele = {}
	for i = 1, 10 do table.insert(viele, still(zombie(beiMir(i * 2 - 11, -15), 1))) end
	hoeren(0.6)
	local masse = hoeren(1, function() for _, z in viele do if z.lebt then Kampf.tot(z, kampf(A), false) end end end)
	pruefe("Zehn auf einmal: höchstens drei Todesschreie", summe(masse, "^tod1") >= 1 and summe(masse, "^tod1") <= 3, liste(masse))
end

-- ---------- 6) Hereinklettern ----------
for _, art in if nur(6) then { "fenster", "schacht", "gully", "haufen" } else {} do
	weg()
	local e: any = nil
	local offen = geladen["client/ZmEinbruch"].loecher
	for nr, x in ZK.EINSTIEGE do if x.art == art and not offen[nr] then e = x break end end -- einer, durch den noch keiner kam
	local p = V3.new(e.pos.X, e.pos.Y, e.pos.Z)
	local innen = p + W.vorn(e.blick) * 12
	auge, blick = innen + V3.new(0, 4, 0), p + V3.new(0, 2, 0)
	hoeren(1)
	local erst = {}
	local _, folge = hoeren(3, function() if not erst.da then erst.da = true Zm.herein(1, e) end end)
	local z: { [string]: number } = {}
	local tK, tB = nil, nil
	for _, f in folge do
		z[f.was] = (z[f.was] or 0) + 1
		-- (Der Spuk klopft auch einmal irgendwo: Es zählt das Klopfen kurz vor dem Durchbruch)
		if f.was == "klopfen_" .. art and not tB then tK = f.t elseif f.was == "bruch_" .. art then tB = tB or f.t end
	end
	merken(z)
	pruefe("Einstieg „" .. art .. "“: Erst arbeitet er daran, dann bricht er durch", tK ~= nil and tB ~= nil and tB - tK > 0.3 and tB - tK < 2, liste(z))
end

-- ---------- 7) Schritte ----------
if nur(7) then
	weg()
	auge, blick = mitte + V3.new(0, 4, 0), beiMir(0, -20) + V3.new(0, 4, 0)
	hoeren(5)
	for _, x in { { 1, "schritt1" }, { 2, "schritt2" }, { 3, "stampf" } } do
		weg()
		local z = still(zombie(beiMir(-15, -12), x[1]))
		hoeren(0.8)
		local t0 = M.jetzt()
		local geht = hoeren(5, function()
			local s = (M.jetzt() - t0) * 6
			z.wurzel.CFrame = M.CFrame.lookAt(beiMir(-15 + s, -12) + H * (z.groesse or 1), beiMir(-14 + s, -12) + H * (z.groesse or 1))
			z.wurzel.AssemblyLinearVelocity = V3.new(6, 0, 0)
		end)
		merken(geht)
		pruefe("Art " .. x[1] .. " geht hörbar: " .. x[2], summe(geht, "^" .. x[2] .. "$") >= 3, liste(geht))
	end
end

-- ---------- 8) Welle und Gebäude ----------
if nur(8) then
	weg()
	local st = table.clone(stand[A])
	st.zm = table.clone(st.zm or {})
	st.runde = (tonumber(st.runde) or 0) + 1
	hoeren(3)
	local welle = hoeren(6, function() if st then Netz.holen("Stand").OnClientEvent:Fire(st) st = nil end end)
	merken(welle)
	pruefe("Eine neue Welle beginnt mit einem fernen Chor und einem dumpfen Schlag", summe(welle, "^chor$") >= 3 and summe(welle, "^chorschlag") == 1, liste(welle))
	hoeren(5)
	local haus = hoeren(240)
	merken(haus)
	local n = summe(haus, "^fern") + summe(haus, "^knarren") + summe(haus, "^droehnen") + summe(haus, "^fluestern") + summe(haus, "^kratzen") + summe(haus, "^klopfen")
	pruefe("Auch ohne Zombies lebt das Gebäude: in vier Minuten 15 bis 45 Geräusche, von jeder Sorte welche", n >= 15 and n <= 45 and summe(haus, "^fern") > 0 and summe(haus, "^knarren") > 0 and summe(haus, "^droehnen") > 0 and summe(haus, "^fluestern") > 0, liste(haus))
end

-- ---------- 9) Dreißig Zombies, lange ----------
-- (Abgüsse der echten Figuren ohne Server dahinter: Die Ohren merken keinen Unterschied, und die Prüfung rechnet nicht minutenlang Wege)
local puppen: { any } = {}
local function puppenWeg()
	for _, p in puppen do p:Destroy() end
	table.clear(puppen)
end
local function gedraenge(sek: number): ({ [string]: number }, { any })
	weg()
	puppenWeg()
	hoeren(2)
	for i = 1, 30 do
		local w, r = i * 2.4, 6 + i * 1.3
		local z = still(zombie(beiMir(math.sin(w) * r, math.cos(w) * r), ({ 1, 1, 2, 1, 3, 4, 1, 2, 5, 6, 7, 8 })[i % 12 + 1]))
		local p = z.figur:Clone()
		p.PrimaryPart = p:FindFirstChild(z.wurzel.Name)
		p.Parent = workspace
		table.insert(puppen, p)
	end
	weg()
	meiste, meisteLeise = 0, 0
	local nr = 0
	return hoeren(sek, function()
		nr += 1
		if nr % 20 == 0 then for _, p in puppen do if math.random() < 0.05 then p:SetAttribute("Schlag", M.jetzt()) end end end
	end)
end
if nur(9) then
	local viel, folge = gedraenge(120)
	merken(viel)
	pruefe("Dreißig Zombies: nie mehr als 14 Stimmen, davon höchstens 6 stöhnen", K ~= nil and meiste <= 14 and meisteLeise <= 6 and meiste >= 8, meiste .. " Stimmen, " .. meisteLeise .. " davon stöhnen")
	pruefe("Es ist immer etwas zu hören, aber keine Lawine: 1,5 bis 7 neue Laute je Sekunde", #folge >= 180 and #folge <= 840, string.format("%.1f je Sekunde; %s", #folge / 120, liste(viel)))
	local letzteId: { [string]: string } = {}
	local wieder, dicht, bald, seit = 0, math.huge, 0, {} :: { [string]: number }
	for _, f in folge do
		if letzteId[f.was] == f.id then wieder += 1 end
		letzteId[f.was] = f.id
		if seit[f.id] and string.find(f.was, "urren") then
			dicht = math.min(dicht, f.t - seit[f.id])
			if f.t - seit[f.id] < 4 then bald += 1 end
		end
		seit[f.id] = f.t
	end
	pruefe("Nie dieselbe Aufnahme zweimal nacheinander, dasselbe Stöhnen fast nie binnen vier Sekunden und nie binnen zweieinhalb", #folge > 50 and wieder == 0 and bald <= #folge * 0.02 and dicht > 2.5, wieder .. " von " .. #folge .. string.format("; %d zu bald, frühestens nach %.1f s", bald, dicht))
	-- Alle Kopien belegt: Was nicht zu hören war, darf nicht als „eben gehört“ zählen (sonst kommt die Aufnahme davor gleich noch einmal)
	local doppelt, gehoert = 0, 0
	if K then
		weg()
		puppenWeg()
		hoeren(6)
		local _, f = hoeren(60, function() K.spielen("angriff3", beiMir(0, -8)) end)
		local vorig = ""
		for _, x in f do
			if x.was ~= "angriff3" then continue end
			gehoert += 1
			if x.id == vorig then doppelt += 1 end
			vorig = x.id
		end
	end
	pruefe("Auch wenn alle Kopien klingen, folgt nie dieselbe Aufnahme auf sich selbst", gehoert > 30 and doppelt == 0, doppelt .. " von " .. gehoert)
	local function zaehlen(): number
		local n = 0
		for _, l in if K then K.kopien else {} do n += #l end
		return n
	end
	local vorher = zaehlen()
	gedraenge(100)
	pruefe("Nach langem Gedränge liegen kaum mehr Töne herum (je Aufnahme höchstens zwei)", K ~= nil and zaehlen() <= vorher * 1.5 and vorher > 20, vorher .. " → " .. zaehlen())
	local alt = Leistung.stufe
	for _, x in { { 1, 6, 3 }, { 2, 10, 4 } } do
		Leistung.stufe = x[1]
		hoeren(8)
		gedraenge(30)
		local v = Ton.kampf:FindFirstChild("Zombies")
		v = v and v:FindFirstChild("DistortionSoundEffect", true)
		pruefe("Grafikstufe " .. x[1] .. ": höchstens " .. x[2] .. " Stimmen, " .. x[3] .. " stöhnen; der Verzerrer läuft nur ab „Mittel“", K ~= nil and v.Enabled == (x[1] > 1) and meiste <= x[2] and meisteLeise <= x[3] and meiste >= x[2] - 3, meiste .. "/" .. meisteLeise)
	end
	Leistung.stufe = alt
end

-- ---------- 10) Schüsse und „Kling“ gehen vor ----------
if nur(10) then
	if #puppen == 0 then gedraenge(3) end
	local g = Ton.kampf:FindFirstChild("Zombies")
	hoeren(3)
	local ruhig = if g then g.Volume else 0
	local knall = nil
	for name in Ton.TON_NAMEN do if string.sub(name, 1, 7) == "schuss_" then knall = name end end
	Ton.ton(knall, 1, 0.5)
	hoeren(0.15)
	local schuss = if g then g.Volume else 0
	hoeren(2)
	Ton.ton("kling", 1, 0.6)
	hoeren(0.2)
	local kling = if g then g.Volume else 0
	hoeren(3)
	pruefe("Beim Schuss treten die Zombies zurück, beim „Kling“ noch mehr, danach sind sie wieder da", g ~= nil and schuss < ruhig * 0.8 and kling < schuss and math.abs(g.Volume - ruhig) < 0.02, string.format("%.2f, Schuss %.2f, Kling %.2f", ruhig, schuss, kling))
	local v = g and g:FindFirstChild("Kehlen")
	pruefe("Die Kehlen laufen durch Verzerrer und Regler, der Nachhall der Karte liegt darüber", v ~= nil and v:FindFirstChildOfClass("DistortionSoundEffect") ~= nil and v:FindFirstChildOfClass("EqualizerSoundEffect").LowGain > 0 and g.Parent == Ton.kampf)
end

-- ---------- 11) Pause ----------
if nur(11) then
	if #puppen == 0 then gedraenge(3) end
	hoeren(2)
	local vorher = if K then #K.stimmen else 0
	for _, sp in { A, B, C } do tun(sp, "pause", true) end -- alle drei stimmen zu: die echte gemeinsame Pause
	hoeren(0.5)
	local laufen = 0
	for _, v in if K then K.stimmen else {} do if v.ton.IsPlaying then laufen += 1 end end
	local stand0 = Uhr.steht
	local z = hoeren(20)
	local steht = if K then #K.stimmen else -1
	tun(C, "pause", true) -- weiter: erst zählt es drei Sekunden herunter
	local wieder, warten = 0, 0
	while Uhr.steht and warten < 60 do
		hoeren(0.1)
		warten += 1
	end
	for _, v in if K then K.stimmen else {} do if v.ton.IsPlaying then wieder += 1 end end
	pruefe("In der Pause schweigt alles und kommt danach wieder", stand0 and not Uhr.steht and laufen == 0 and next(z) == nil and steht >= 3 and wieder > 2, vorher .. " Stimmen, in der Pause " .. laufen .. " von " .. steht .. ", neue: " .. liste(z) .. ", danach " .. wieder)
end

if nur(11) then
	Ton.ton("kling", 1, 0.6)
	hoeren(3)
	local g = Ton.kampf:FindFirstChild("Zombies")
	pruefe("Auch nach einer Pause kommen die Zombies nach einem „Kling“ wieder in voller Lautstärke", g ~= nil and g.Volume > K.LAUT - 0.02, g and g.Volume)
end

-- ---------- 12) Ende: aufgeräumt, andere Modi wie bisher ----------
do
	if NUR == "" then pruefe("Alle Anlässe kamen vor", K ~= nil and (function()
		local fehlt = {}
		for n in LAUTE do if not alles[n] and n ~= "murrenboss" and not string.find(n, "^schrei[234]") and n ~= "knurren8" then table.insert(fehlt, n) end end
		if #fehlt > 0 then print("    fehlt: " .. table.concat(fehlt, " ")) end
		return #fehlt == 0
	end)()) end
	if #puppen == 0 then gedraenge(10) end
	local st = table.clone(stand[A])
	st.phase = "ende"
	local anker = 0
	local function punkte(): number
		local n = 0
		for _, t in workspace:GetDescendants() do if t.ClassName == "Sound" and t.Name == "Zombie" then n += 1 end end
		return n
	end
	anker = punkte()
	Netz.holen("Stand").OnClientEvent:Fire(st)
	local danach = punkte()
	pruefe("Nach dem Match ist alles weg: keine Stimme, kein Ton, keine Gruppe", K ~= nil and anker > 5 and danach == 0 and #K.stimmen == 0 and Ton.zm == nil and Ton.kampf:FindFirstChild("Zombies") == nil, anker .. " → " .. danach)
	-- der alte Weg gilt wieder, wenn das Modul nicht dran ist
	st.modus, st.phase = "tdm", "spiel"
	local zu = hoeren(20, function() Netz.holen("Stand").OnClientEvent:Fire(st) end)
	local fremd = 0
	for w, n in zu do if w ~= "zombie_laut" and w ~= "zombie_tot" then fremd += n end end
	pruefe("In einem anderen Modus spielt das Modul nichts, Ton.luau klingt wie bisher", K ~= nil and fremd == 0 and (zu.zombie_laut or 0) > 0, liste(zu))
	st.modus = "zm"
	local neu = hoeren(8, function() Netz.holen("Stand").OnClientEvent:Fire(st) end)
	pruefe("Im nächsten Zombie-Match ist sofort alles wieder da", summe(neu, "urren") > 3 and summe(neu, "^zombie_laut") == 0, liste(neu))
end
pruefe("Keine Fehler unterwegs", #M.fehler == 0 and #M.verboten == 0, (M.fehler[1] or "") .. (M.verboten[1] or ""))
print(string.format("zmklang: %d ok, %d schlecht", gut, schlecht))
if schlecht > 0 then error("zmklang: " .. schlecht .. " Prüfungen fehlgeschlagen") end
