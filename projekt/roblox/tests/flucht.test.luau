-- ===== Zombies: die Flucht mit dem Hubschrauber, vom Funkgerät bis zur Abrechnung (siehe tests/flucht.sh) =====
M.lauf(0.5)
skript("client/Main", cl)
local Fl, HS, FB = geladen["server/Flucht"], geladen["shared/Hubschrauber"], geladen["client/Fluchtbild"]
local Sps, F, Bo = geladen["server/Spielstand"], holen("shared/Fortschritt"), geladen["server/Bosse"]
local Gui, Zo, Anz = geladen["client/Gui"], geladen["client/ZmOrte"], geladen["client/Ansage"]
local CF = M.CFrame
local UIS = game:GetService("UserInputService")
local pg = A:FindFirstChild("PlayerGui")
local cam = workspace.CurrentCamera
local st, zst = Fl.zustand, Zm.zustand
local function leute(): { any } return { A, B, C } end
local function heil() for _, sp in leute() do local k = kampf(sp) if k then k.hp, k.schutzBis, k.schutzFest = k.maxHp, M.jetzt() + 1e5, M.jetzt() + 1e5 end end end
local function toeten() for _, z in table.clone(Kampf.liste) do if z.zombie and z.lebt then Kampf.schaden(z, 1e9, kampf(A) or kampf(B), false, z.wurzel.Position, { kette = true }) end end end
-- eine laufende Welle r mit einem Schlag überstehen
local function ueberstanden(r: number)
	weg()
	Fl.beginn()
	ZZ.runde, ZZ.zmOffen, ZZ.zmPause = r, 0, 0
	table.clear(zst.kommen) -- auch wer gerade noch hinter dem Gitter steckt
	zst.werte, zst.laeuft, zst.bosse, zst.bossOffen, zst.bereit = Wel.werte(r, 3), true, {}, {}, {}
	for _, sp in leute() do local k = kampf(sp) if k then k.zmDabei, k.zmSchussVor, k.letzterSchuss = true, 0, M.jetzt() end end
	heil()
	M.lauf(0.6)
end
local function flucht(sp: any, was: string) tun(sp, "zmOrt", "flucht:" .. was) end
local function bis(p: string?, sek: number): boolean
	local ab = M.jetzt()
	while M.jetzt() - ab < sek do
		if st.phase == p then return true end
		M.lauf(0.25)
	end
	return st.phase == p
end
local function funk(sp: any, seit: number?) steh(sp, HS.FUNK + V3.new(seit or 0, 0, -3.5)) end
local TUER = (HS.lage("steht", 0) * HS.TUER)
local function vorTuer(sp: any, n: number?) steh(sp, TUER + V3.new((n or 0) * 1.5, 0, 1)) end

local function drehung(a: any, b: any): number -- größte Drehung einer Achse (Bogenmaß)
	local n = 0
	for _, v in { "RightVector", "UpVector", "LookVector" } do n = math.max(n, 2 * math.asin(math.min(1, (a[v] - b[v]).Magnitude / 2))) end
	return n
end

-- ---------- 1) Bewegung: ohne Sprünge, Anfang und Ende stimmen ----------
do
	local function pruefeWeg(art: string, T: number)
		local dt = 1 / 60
		local alt, vAlt, wAlt = HS.lage(art, 0), nil, nil
		local weit, ruck, winkel, wruck, tief = 0, 0, 0, 0, math.huge
		for i = 1, math.floor(T / dt) do
			local c = HS.lage(art, i * dt)
			local v = (c.Position - alt.Position) / dt
			local w = drehung(alt, c)
			w = math.deg(math.abs(w)) / dt
			weit = math.max(weit, v.Magnitude)
			if vAlt then ruck = math.max(ruck, (v - vAlt).Magnitude / dt) end
			winkel = math.max(winkel, w)
			if wAlt then wruck = math.max(wruck, math.abs(w - wAlt) / dt) end
			tief = math.min(tief, c.Position.Y - HS.ORT.Y)
			alt, vAlt, wAlt = c, v, w
		end
		return weit, ruck, winkel, wruck, tief
	end
	for _, q in { { "anflug", HS.ANFLUG }, { "abflug", HS.FILM } } do
		local v, a, w, wa, y = pruefeWeg(q[1], q[2])
		pruefe("Weg „" .. q[1] .. "“: keine Sprünge (Tempo, Beschleunigung, Drehung je Bild begrenzt), nie unter dem Dach", v < 130 and a < 90 and w < 60 and wa < 160 and y > -0.35,
			string.format("%.0f Studs/s, %.0f Studs/s², %.0f°/s, %.0f°/s², tiefste Stelle %.2f", v, a, w, wa, y))
	end
	local e, s = HS.lage("anflug", HS.ANFLUG), HS.lage("steht", 0)
	local w = drehung(e, s)
	pruefe("Der Anflug endet genau dort, wo er steht; der Abflug beginnt genau dort", (e.Position - s.Position).Magnitude < 0.02 and math.abs(w) < 0.01 and (HS.lage("abflug", 0).Position - s.Position).Magnitude < 0.02)
	local fest = {}
	for _, q in Karten.ordner:GetDescendants() do if q:IsA("BasePart") and q.Transparency < 1 and q.Position.X < -60 and q.Position.Y + q.Size.Y / 2 > 34 then table.insert(fest, q) end end
	local alt, weit, dreh, nah, inWand = HS.kamera(0), 0, 0, math.huge, 0
	for i = 1, math.floor(HS.FILM * 60) do
		local t = i / 60
		local c = HS.kamera(t)
		local w1 = drehung(alt, c)
		weit, dreh = math.max(weit, (c.Position - alt.Position).Magnitude), math.max(dreh, math.deg(math.abs(w1)))
		nah = math.min(nah, (c.Position - (HS.lage("abflug", t) * V3.new(0, 4, 0))).Magnitude)
		for _, q in fest do
			local l = q.CFrame:PointToObjectSpace(c.Position)
			if math.abs(l.X) < q.Size.X / 2 + 0.3 and math.abs(l.Y) < q.Size.Y / 2 + 0.3 and math.abs(l.Z) < q.Size.Z / 2 + 0.3 then inWand += 1 end
		end
		alt = c
	end
	pruefe("Filmkamera: höchstens 2 Studs und 1,5° je Bild, nie im Hubschrauber, nie in einer Wand", weit < 2 and dreh < 1.5 and nah > 9 and inWand == 0, string.format("%.2f Studs, %.2f°, Abstand %.1f, in der Wand %d", weit, dreh, nah, inWand))
	-- Gegenprobe: ein Weg aus geraden Stücken fällt durch
	local echt = HS.lage
	HS.lage = function(art: string, t: number) local n = math.floor(t) return echt(art, n):Lerp(echt(art, n + 1), t - n) end
	local _, a2 = pruefeWeg("abflug", HS.FILM)
	HS.lage = echt
	pruefe("Gegenprobe: ein eckiger Weg aus geraden Stücken fiele auf", a2 > 90, string.format("%.0f Studs/s²", a2))
end

-- ---------- 2) Landeplatz und Funkgerät: frei und erreichbar ----------
do
	local eng = {}
	for w = 0, 330, 30 do
		for _, r in { 4, 9, 13 } do
			local p = HS.ORT + V3.new(math.cos(math.rad(w)) * r, 0.5, math.sin(math.rad(w)) * r)
			if not ZW.freierPlatz(p, 0, 1.5) then table.insert(eng, w .. "/" .. r) end
		end
	end
	pruefe("Der Landeplatz ist frei (Ring bis 13 Studs)", #eng == 0, table.concat(eng, " "))
	local hoch = {}
	for _, t in Karten.ordner:GetDescendants() do
		if t:IsA("BasePart") and t.CanCollide and t.Transparency < 1 then
			local p, g = t.Position, t.Size / 2
			local dx, dz = math.max(0, math.abs(p.X - HS.ORT.X) - g.X), math.max(0, math.abs(p.Z - HS.ORT.Z) - g.Z)
			if dx * dx + dz * dz < 14.5 ^ 2 and p.Y + g.Y > HS.ORT.Y + 0.4 then table.insert(hoch, t.Name) end
		end
	end
	pruefe("Nichts ragt in den Kreis der Rotoren", #hoch == 0, table.concat(hoch, " "))
	-- Anflug: In jedem Bild ist unter und neben dem Hubschrauber Luft
	local stoesst = {}
	for _, t in Karten.ordner:GetDescendants() do
		if not t:IsA("BasePart") or t.Transparency >= 1 or t.Position.Y + t.Size.Y / 2 < HS.ORT.Y + 1 then continue end
		for i = 0, 120 do
			local c = HS.lage(if i <= 60 then "anflug" else "abflug", if i <= 60 then i / 60 * HS.ANFLUG else (i - 60) / 60 * HS.FILM).Position
			local d = t.Position - c
			if math.abs(d.X) < 13 + t.Size.X / 2 and math.abs(d.Z) < 13 + t.Size.Z / 2 and t.Position.Y + t.Size.Y / 2 > c.Y + 0.2 and t.Position.Y - t.Size.Y / 2 < c.Y + 10 then stoesst[t.Name] = true end
		end
	end
	local l = {}
	for n in stoesst do table.insert(l, n) end
	pruefe("Anflug und Abflug streifen kein Bauteil der Karte", #l == 0, table.concat(l, " "))
	pruefe("Vor dem Funkgerät kann man stehen und es ist vom Start aus ohne Tür erreichbar", ZW.freierPlatz(HS.FUNK + V3.new(0, 0.5, -4), nil, 2) ~= nil and ZW.entfernung(ZW.start(), HS.FUNK + V3.new(0, 2, -4)) < 200)
	local nah = nil
	for _, p in Zk.zustand.plaetze do
		if p.pos.Y < 5 and (p.pos - HS.FUNK).Magnitude < 12 then nah = p.art end
	end
	for _, e in ZK.EINSTIEGE do if math.abs(e.pos.Y) < 3 and (e.pos - HS.FUNK).Magnitude < 7 then nah = e.art end end
	pruefe("Neben dem Funkgerät steht keine andere Kaufstelle und kein Einstieg", nah == nil, nah)
	pruefe("Vorher ist der Weg aufs Dach zu", ZW.entfernung(ZW.start(), HS.ORT + V3.new(0, 2, 0)) == math.huge)
end

-- ---------- 3) Angebot genau nach 20, 25, 30 … ----------
do
	local falsch = {}
	for r = 1, 101 do
		if Fl.moeglich(r) ~= (r >= 20 and r % 5 == 0) then table.insert(falsch, r) end
	end
	pruefe("Möglich ist die Flucht genau nach Welle 20, 25, 30 …", #falsch == 0, table.concat(falsch, " "))
	ueberstanden(19)
	pruefe("Nach Welle 19: kein Angebot, gewöhnliche Pause", st.phase == nil and ZZ.zmPause - M.jetzt() <= Wel.pause(20))
	ueberstanden(20)
	pruefe("Nach Welle 20: Angebot, 25 bis 30 Sekunden Pause", st.phase == "angebot" and ZZ.zmPause - M.jetzt() > 24 and ZZ.zmPause - M.jetzt() <= 30, st.phase)
	M.lauf(1.2)
	Anz.karte.Visible = false -- (die Startkarte des Matches steht sonst noch an dieser Stelle)
	M.lauf(1.2)
	pruefe("Der Bildschirm zeigt das Angebot und den Wegweiser zum Funkgerät", pg:FindFirstChild("Fluchtkarte") ~= nil and pg.Fluchtkarte.Karte.Visible and pg:FindFirstChild("Fluchtschild") ~= nil and workspace:FindFirstChild("Funkgeraet") ~= nil,
		(pg:FindFirstChild("Fluchtkarte") and pg.Fluchtkarte.Karte.Oben.Text or "keine Leiste") .. " · " .. tostring(FB.zustand.p))
	-- niemand ruft: weiter wie immer
	local r = ZZ.runde
	ZZ.zmPause = M.jetzt()
	M.lauf(0.6)
	pruefe("Niemand ruft: Es geht mit der gewöhnlichen Welle 21 weiter", ZZ.runde == r + 1 and st.phase == nil and zst.werte.zahl == Wel.werte(21, 3).zahl)
	ueberstanden(25)
	pruefe("Fünf Wellen später gibt es das Angebot wieder", st.phase == "angebot")
end

-- ---------- 4) Abstimmung ----------
do
	ueberstanden(20)
	steh(A, V3.new(0, 0, -20)) steh(B, V3.new(3, 0, -20)) steh(C, V3.new(6, 0, -20))
	flucht(A, "funk")
	pruefe("Von weit weg lässt sich das Funkgerät nicht bedienen", not st.gerufen)
	flucht(A, "ja")
	pruefe("Zustimmen geht erst, wenn jemand gerufen hat", not st.gerufen)
	funk(A)
	M.lauf(0.3)
	local f = Zo.suchen()
	pruefe("Am Funkgerät steht der Hinweis zum Rufen", f ~= nil and f.id == "flucht:funk", f and f.id)
	flucht(A, "funk")
	M.lauf(0.3)
	pruefe("Einer von drei reicht nicht", st.phase == "angebot" and st.gerufen)
	flucht(A, "funk") flucht(A, "ja")
	pruefe("Doppelt drücken zählt nicht doppelt", st.phase == "angebot")
	-- ablehnen: alle bereit
	for _, sp in leute() do tun(sp, "zmBereit") end
	M.lauf(2.5)
	pruefe("Zu wenige Stimmen und alle bereit: gewöhnliche Welle, keine Flucht", ZZ.runde == 21 and st.phase == nil and zst.laeuft and zst.werte.zahl == Wel.werte(21, 3).zahl)
	ueberstanden(20)
	steh(A, V3.new(0, 0, -20))
	funk(B)
	flucht(B, "funk")
	M.lauf(1.2)
	pruefe("Auch wer woanders steht, kann zustimmen (Taste J)", FB.kannZustimmen() and pg.Fluchtkarte.Karte.Zustimmen.Visible)
	UIS.InputBegan:Fire({ UserInputType = M.Enum.UserInputType.Keyboard, KeyCode = M.Enum.KeyCode.J, Position = { X = 0, Y = 0 } }, false)
	M.lauf(0.4)
	pruefe("Zwei von drei: beschlossen", st.phase == "vorlauf", st.phase)
	pruefe("Der Weg aufs Dach ist jetzt offen, die Lichter führen hin", ZW.entfernung(ZW.start(), HS.ORT + V3.new(0, 2, 0)) < 600 and st.weg and #st.weg > 20 and (st.weg[#st.weg] - HS.ORT).Magnitude < 22,
		string.format("%.0f Studs, %d Lichter", ZW.entfernung(ZW.start(), HS.ORT + V3.new(0, 2, 0)), st.weg and #st.weg or 0))
	local spr, wo = 0, ""
	for i = 2, #st.weg do
		local d = (st.weg[i] - st.weg[i - 1]).Magnitude
		if d > spr then spr, wo = d, tostring(st.weg[i - 1]) .. " → " .. tostring(st.weg[i]) end
	end
	pruefe("Zwischen zwei Lichtern liegt keine Lücke", spr < 13, string.format("%.1f bei %s", spr, wo))
end

-- ---------- 5) Fluchtwelle und Boss ----------
local function losfliegen(r: number, wer: { any })
	ueberstanden(r)
	for i, sp in wer do funk(sp, i) end
	for _, sp in wer do flucht(sp, "funk") end
	bis("welle", 12)
end
do
	pruefe("Nach dem Vorlauf kommt die Fluchtwelle", bis("welle", 12) and ZZ.runde == 21, st.phase)
	local w, n = zst.werte, Wel.werte(21, 3)
	pruefe("Sie ist deutlich schwerer als die nächste gewöhnliche Welle", w.zahl >= n.zahl * 1.3 and w.leben >= n.leben * 1.3 and w.hieb >= n.hieb * 1.25 and w.besonders == nil,
		string.format("Zombies %d statt %d, Leben %.0f statt %.0f, Hieb %.0f statt %.0f", w.zahl, n.zahl, w.leben, n.leben, w.hieb, n.hieb))
	M.lauf(1)
	local b = zst.bosse[1]
	pruefe("Ihr Boss ist der Kettenwächter", b ~= nil and b.art == "waechter" and #zst.bosse == 1, b and b.name)
	local l, zu = {}, true
	for _, r in { 20, 30, 40, 50, 75, 100 } do table.insert(l, math.floor(Wel.bossLeben("waechter", r + 1, 1) * Fl.bossMal(r))) end
	for i = 2, #l do if l[i] <= l[i - 1] then zu = false end end
	pruefe("Sein Leben wächst mit der Welle", zu, table.concat(l, " / "))
	local sonst = {}
	for r = 1, 200 do for _, id in Wel.werte(r, 1).bosse do if id == "waechter" then table.insert(sonst, r) end end end
	pruefe("In gewöhnlichen Wellen kommt er nie", #sonst == 0)
	heil()
	steh(A, b.wurzel.Position * V3.new(1, 0, 1) + V3.new(12, 0, 0))
	M.lauf(3)
	heil()
	Kampf.schaden(b, b.maxHp * 0.6, kampf(A), false, b.wurzel.Position, { kette = true })
	pruefe("Er verträgt mehr als die Hälfte seines Lebens", b.lebt)
	pruefe("Solange er steht, kommt kein Hubschrauber", st.phase == "welle")
	Kampf.schaden(b, b.maxHp, kampf(A), false, b.wurzel.Position, { kette = true })
	M.lauf(0.6)
	pruefe("Fällt er, ist der Hubschrauber im Anflug", not b.lebt and st.phase == "anflug", st.phase)
	do
		local Pa = geladen["server/Pause"]
		for _, sp in leute() do Pa.wunsch(sp, true) end
		pruefe("Solange der Hubschrauber fliegt, gibt es keine Pause", not Pa.an())
	end
	M.lauf(0.4)
	pruefe("Er fliegt auf dem Bildschirm", workspace:FindFirstChild("Fluchthubschrauber") ~= nil and FB.flug() ~= nil)
	toeten()
	M.lauf(1)
	pruefe("Es kommen weiter Zombies, die Welle endet nicht", zst.laeuft and ZZ.runde == 21 and ZZ.zmOffen > 0)
	flucht(A, "ein")
	pruefe("Vor der Landung kann niemand einsteigen", kampf(A).imFlug == nil)
end

-- ---------- 6) Landung, Einsteigen, Film, Abrechnung ----------
local lohn: { [any]: any } = {}
do
	local alt = Sps.abrechnen
	Sps.abrechnen = function(sp: any, e: any)
		local r = alt(sp, e)
		lohn[sp] = lohn[sp] or {}
		table.insert(lohn[sp], { e = e, r = r })
		return r
	end
end
do
	heil()
	pruefe("Er landet nach " .. HS.ANFLUG .. " Sekunden", bis("warten", HS.ANFLUG + 2), st.phase)
	M.lauf(0.3)
	steh(A, V3.new(0, 0, 0))
	flucht(A, "ein")
	pruefe("Von weit weg kann niemand einsteigen", kampf(A).imFlug == nil)
	vorTuer(A)
	M.lauf(0.3)
	local f = Zo.suchen()
	pruefe("Vor der offenen Tür steht der Hinweis „Hubschrauber“", f ~= nil and f.id == "flucht:ein", f and f.id)
	flucht(A, "ein")
	local a = kampf(A)
	pruefe("Einsteigen: Er sitzt, unsichtbar und verankert", a.imFlug == 1 and a.wurzel.Anchored and a.figur.PrimaryPart.Transparency == 1)
	a.schutzBis, a.schutzFest = math.max(a.schutzBis, M.jetzt() + 3000), math.max(a.schutzFest, M.jetzt() + 3000)
	local hp = a.hp
	Kampf.schaden(a, 1e6, nil, false, a.wurzel.Position)
	pruefe("Drin kann er nicht sterben", a.lebt and a.hp == hp)
	local z = zombie(TUER + V3.new(0, 0, 9))
	M.lauf(1.2)
	pruefe("Kein Zombie jagt ihn noch", z.ki.fussZiel ~= a)
	pruefe("Der Bildschirm zeigt ihn im Hubschrauber, die Kamera schaut von außen zu", workspace:FindFirstChild("Fluchtgast") ~= nil and FB.sitzt() and cam.CameraType == M.Enum.CameraType.Scriptable)
	do -- seine Aura: Sie liegt nicht in der Figur, und der Gast im Hubschrauber trägt sie schon
		a.figur:SetAttribute("Aura", 3)
		M.lauf(1.5)
		local da = false
		for _, r in geladen["client/AuraLeben"].liste do if r.figur == a.figur and r.aura then da = true end end
		pruefe("Die unsichtbare Figur am Sitz zeigt keine Aura", not da)
		a.figur:SetAttribute("Aura", nil)
	end
	pruefe("Solange andere draußen leben, wartet er", st.phase == "warten")
	vorTuer(B)
	flucht(B, "ein")
	M.lauf(0.5)
	pruefe("Zwei drin, der Dritte nicht: Er wartet weiter", kampf(B).imFlug == 2 and st.phase == "warten")
	steh(C, V3.new(0, 0, 0))
	heil()
	local a0 = M.jetzt()
	while st.phase == "warten" and M.jetzt() - a0 < 60 do
		local c = kampf(C)
		c.hp = c.maxHp
		M.lauf(0.25)
	end
	pruefe("Nach " .. HS.WARTEN .. " Sekunden hebt er ohne ihn ab", st.phase == "film" and not Kampf.laeuft, st.phase)
	-- Film: Jede Bewegung am Bildschirm bleibt klein
	M.lauf(0.6)
	local h = FB.flug().h
	local teil = h.fest.teile[1]
	local pos, ck, sprung, ksprung, da = teil.Position, cam.CFrame.Position, 0, 0, true
	local wege = 0
	for _ = 1, 100 do
		M.lauf(0.1)
		if not FB.flug() then break end
		local p, c = teil.Position, cam.CFrame.Position
		sprung, ksprung = math.max(sprung, (p - pos).Magnitude), math.max(ksprung, (c - ck).Magnitude)
		wege += (p - pos).Magnitude
		pos, ck = p, c
		if ZZ.phase ~= "spiel" then da = false end
	end
	pruefe("Der Film läuft: Er fliegt weit weg, ohne Sprung", da and wege > 250 and sprung < 9 and ksprung < 12, string.format("%.0f Studs geflogen, größter Schritt in 0,1 s: %.1f, Kamera %.1f", wege, sprung, ksprung))
	pruefe("Im Film sind die Anzeigen weg", not pg.Fluchtkarte.Enabled or not pg.Fluchtkarte.Karte.Visible)
	local ab = M.jetzt()
	while ZZ.phase == "spiel" and M.jetzt() - ab < 6 do M.lauf(0.25) end
	pruefe("Danach ist das Match zu Ende: „Entkommen“", ZZ.phase == "ende" and ZZ.sieger == "Entkommen nach Welle 20", ZZ.sieger)
	M.lauf(1.5)
	pruefe("Kamera und Hubschrauber: alles aufgeräumt", not FB.sitzt() and FB.flug() == nil and workspace:FindFirstChild("Fluchtgast") == nil and workspace:FindFirstChild("Fluchthubschrauber") == nil)
	pruefe("Abgerechnet wird jeder genau einmal", #(lohn[A] or {}) == 1 and #(lohn[B] or {}) == 1 and #(lohn[C] or {}) == 1)
	local function hat(sp: any): boolean
		for _, t in lohn[sp][1].r.teile do if t[1] == "Flucht geschafft" then return true end end
		return false
	end
	pruefe("Die Zeile „Flucht geschafft“ bekommen nur die beiden im Hubschrauber", hat(A) and hat(B) and not hat(C))
	pruefe("Die Fluchtwelle zählt nicht als überstandene Welle (Bestwert bleibt ehrlich)", (kampf(A) or { wellen = 0 }).wellen == nil or lohn[A][1].e.r <= 25)
	pruefe("Der Zähler für die Erfolge steht auf 1", Sps.von(A).st.zmFl == 1 and (Sps.von(C).st.zmFl or 0) == 0 and Sps.von(A).ach.zmFl_1 == true)
	local s = stand[A]
	local e = Anz.endeBild(s, 101)
	pruefe("Der Endbildschirm sagt „ENTKOMMEN“, wer dabei war und was es extra gab", e.titel == "ENTKOMMEN" and string.find(e.unter, "Bodo") ~= nil and string.find(e.unter, "XP") ~= nil, e.titel .. " | " .. e.unter)
	local ec = Anz.endeBild(stand[C], 103)
	pruefe("Wer draußen blieb, liest das nicht", ec.titel ~= "ENTKOMMEN", ec.titel .. " | " .. ec.unter)
end

-- ---------- 7) Belohnung in Zahlen: entkommen gegen sterben ----------
do
	local function rechnen(r: number, fl: number?, anteil: number?): any
		local p = Sps.von(B)
		p.xp, p.st.matches, p.pr = 60000, 50, 0
		return Sps.abrechnen(B, { ende = true, modus = "zm", k = r * 12, d = r * 2500, hs = r * 2, bs = 0, t = r * 50, tode = 1, sieg = false, online = true, menschen = 2, r = r, jeWaffe = {}, flucht = fl, anteil = anteil })
	end
	for _, r in { 20, 30, 40 } do
		local tot, frei = rechnen(r), rechnen(r, r)
		pruefe("Welle " .. r .. ": Entkommen bringt mehr als doppelt so viel wie Sterben", frei.xp > 2 * tot.xp and frei.flucht.c > 0, string.format("XP %d statt %d, Coins dazu %d", frei.xp, tot.xp, frei.flucht.c))
	end
	local privat = rechnen(30, 30, 0.5)
	pruefe("Private Runde: kein Lohn für die Flucht", privat.flucht == nil)
end

-- ---------- 8) Abbruchfälle ----------
local function neuesMatch()
	local ab = M.jetzt()
	while (ZZ.phase ~= "spiel" or ZZ.modus ~= "zm") and M.jetzt() - ab < 200 do M.lauf(1) end
	M.lauf(3)
	ruhe()
	lohn = {}
end
do
	neuesMatch()
	pruefe("Das nächste Match beginnt ohne Rest der Flucht", ZZ.phase == "spiel" and st.phase == nil and next(st.entkommen) == nil and kampf(A).imFlug == nil and not kampf(A).wurzel.Anchored)
	-- niemand steigt ein
	losfliegen(20, { A, B })
	M.lauf(1)
	toeten()
	bis("warten", HS.ANFLUG + 3)
	for _, sp in leute() do steh(sp, V3.new(0, 0, 0)) end
	local ab = M.jetzt()
	while st.phase == "warten" and M.jetzt() - ab < 60 do heil() toeten() M.lauf(0.5) end
	pruefe("Niemand steigt ein: Er fliegt leer ab, das Match läuft weiter", (st.phase == "leer" or not zst.laeuft) and FB.zustand.p == "leer" and FB.flug() ~= nil and Kampf.laeuft and ZZ.phase == "spiel", st.phase)
	for _ = 1, 30 do heil() toeten() M.lauf(0.5) end
	pruefe("Danach geht es mit der nächsten Welle weiter", st.phase == nil and not zst.laeuft or ZZ.runde >= 22, ZZ.runde)
	pruefe("Und die Kamera war nie weg", not FB.sitzt())
	-- einer steigt ein und verlässt das Spiel; danach sterben die anderen
	losfliegen(25, { A, B })
	M.lauf(1)
	toeten()
	bis("warten", HS.ANFLUG + 3)
	vorTuer(C)
	flucht(C, "ein")
	pruefe("Einer sitzt", kampf(C).imFlug == 1)
	Sp.PlayerRemoving:Fire(C)
	C.Parent = nil
	M.lauf(1)
	pruefe("Er verlässt das Spiel: Der Platz ist wieder frei, es geht weiter", st.phase == "warten" and next(st.sitz) == nil, st.phase)
	pruefe("Und er gilt nicht als entkommen", lohn[C] ~= nil and lohn[C][1].e.flucht == nil)
	zst.akkus = 0
	for _, sp in { A, B } do
		local k = kampf(sp)
		k.schutzBis, k.schutzFest = 0, 0
		Kampf.tot(k, nil, false)
	end
	ab = M.jetzt()
	while ZZ.phase == "spiel" and M.jetzt() - ab < 5 do M.lauf(0.25) end
	pruefe("Alle tot, während er wartet: das gewöhnliche Ende, niemand ist entkommen", ZZ.phase == "ende" and string.find(ZZ.sieger, "Entkommen") == nil and next(st.entkommen) == nil, ZZ.sieger)
	M.lauf(1.5)
	pruefe("Der Bildschirm ist wieder frei", not FB.sitzt() and FB.flug() == nil)
end
do
	neuesMatch()
	-- allein: eine Stimme genügt; er geht mitten im Film
	Sp.PlayerRemoving:Fire(B)
	B.Parent = nil
	M.lauf(1)
	losfliegen(30, { A })
	pruefe("Allein genügt die eigene Stimme", st.phase == "welle", st.phase)
	M.lauf(1)
	toeten()
	bis("warten", HS.ANFLUG + 3)
	vorTuer(A)
	flucht(A, "ein")
	M.lauf(0.6)
	pruefe("Alle Lebenden sind drin: Er hebt gleich ab", st.phase == "film", st.phase)
	M.lauf(3)
	-- die Verbindung zum Server hängt: Der Bildschirm gibt die Kamera nach einer Weile selbst frei
	Sp.PlayerRemoving:Fire(A)
	A.Parent = nil
	M.lauf(2)
	pruefe("Geht der Letzte mitten im Film, bekommt er seinen Lohn trotzdem, genau einmal", lohn[A] ~= nil and #lohn[A] == 1 and lohn[A][1].e.flucht == 30)
	pruefe("Und der Server hängt nicht fest", ZZ.phase ~= "spiel" or #Kampf.liste == 0 or st.phase == nil, ZZ.phase)
end
print(string.format("flucht: %d von %d Prüfungen bestanden", gut, gut + schlecht))
if schlecht > 0 then error("flucht: FEHLER") end
print("flucht: alle " .. gut .. " Prüfungen bestanden")
