-- ===== Zombies: zwei Funde der unabhängigen Durchsicht vor R-4.4 (siehe tests/zmnachlese.sh) =====
-- ---------- 1) Sprung von der Galerie ----------
do
ruhe()
local function stelle(p: any) Kampf.versetzen(Kampf.von(A), p + V3.new(0, 2.35, 0)) end
local S = Kampf.SCHUTZ
local k = kampf(A)
Zm.zustand.werte = Wel.werte(3, 3)
for _, t in ZK.TUEREN do ZB.oeffnen(t.id) end
Karten.takt()
local z = S.zaehler
local function null() for n in z do z[n] = 0 end end
local g = workspace.Gravity
-- wirft die Figur wie im echten Spiel: Anlauf, Absprung, freier Fall; boden = Hoehe unter dem Ziel
local function sprung(name: string, von: any, dir: any, tempo: number)
	S.an = false
	stelle(von)
	M.lauf(0.4)
	S.an = true
	k.hp = k.maxHp
	M.lauf(1.2)
	null()
	local p = k.wurzel.Position
	local start = p
	local vy = math.sqrt(2 * g * k.hum.JumpHeight)
	local dt = 0.03
	local gelandet, wo, t, minimal = false, nil, 0, 0
	local stehen0 = M.stehen
	M.stehen = function(q: any) return q end
	local hoechst = 0
	while t < 1.2 do
		local vor = k.wurzel.Position
		if (vor - p).Magnitude > 1 then wo = vor break end -- der Server hat ihn versetzt
		vy -= g * dt
		p = p + dir * tempo * dt + V3.new(0, vy * dt, 0)
		local b = ZW.bodenBei(p) + 2.35
		if p.Y <= b then p = V3.new(p.X, b, p.Z) vy = 0 gelandet = true end
		k.wurzel.CFrame = M.CFrame.new(p)
		k.wurzel.AssemblyLinearVelocity = V3.new(dir.X * tempo, vy, dir.Z * tempo)
		M.lauf(dt)
		t += dt
		if gelandet then break end
	end
	M.stehen = stehen0
	M.lauf(0.1)
	local e = k.wurzel.Position
	return gelandet and wo == nil and z.flug == 0 and (k.schussSperre or 0) <= M.jetzt(), string.format("%s, flug %d", tostring(ZW.raumVon(e)), z.flug)
end
local N = V3.new(0, 0, -1)
local KANTE = -holen("shared/ZmKarte").RAEUME.galerie.z0 - 3 -- 3 Studs hinter dem Geländer der Galerie
do
	local gutN, wie = 0, ""
	for _, s in { { -10, KANTE, 16 }, { 0, KANTE, 16 }, { 20, KANTE, 16 }, { 8, KANTE - 0.5, 22 } } do
		local ok, was = sprung("", V3.new(s[1], 18, -s[2]), N, s[3])
		if ok then gutN += 1 end
		wie = was
	end
	pruefe("Sprung von der Galerie hinunter in die Gießerei: niemand wird zurückgesetzt, Schießen geht sofort", gutN == 4, gutN .. " von 4, zuletzt " .. wie)
	local x, xw = sprung("", V3.new(0, 0, -KANTE - 14), V3.new(1, 0, 0), 10)
	local y, yw = sprung("", V3.new(-10, 18, -KANTE + 5), V3.new(1, 0, 0), 10)
	pruefe("Gewöhnliche Sprünge unten und oben sind erlaubt", x and y, xw .. " | " .. yw)
end

-- Gegenprobe Cheat: ueber der Giesserei schweben (von der Galerie aus) muss weiter auffallen
do
	S.an = false stelle(V3.new(0, 18, -KANTE)) M.lauf(0.4) S.an = true M.lauf(1.2) null()
	local alt = M.stehen M.stehen = function(q: any) return q end
	local von = M.jetzt()
	local p = k.wurzel.Position
	while M.jetzt() < von + 6 do
		k.wurzel.CFrame = M.CFrame.new(p.X + math.sin(M.jetzt() * 3), p.Y + 1, -KANTE - 14)
		M.lauf(0.03)
	end
	M.stehen = alt
	pruefe("Gegenprobe: Wer 6 s über der Gießerei schwebt, fällt weiter auf", z.flug > 0, z.flug .. " Rückstellungen")
end
Kampf.SCHUTZ.an = false
end

-- ---------- 2) Aufhelfen hinter der Wand ----------
M.lauf(0.5)
local Gui, Zo, Wu, HudC, Zb = geladen["client/Gui"], nil, nil, nil, nil
skript("client/Main", cl)
Gui, Zo, Wu, HudC, Zb = geladen["client/Gui"], geladen["client/ZmOrte"], geladen["client/Wurf"], geladen["client/Hud"], geladen["client/Zmbild"]
ZZ.runde = 3
Zm.zustand.werte = Wel.werte(3, 3)
ruhe()
M.lauf(1.5)
local UIS = game:GetService("UserInputService")
local K, T = M.Enum.KeyCode, M.Enum.UserInputType
local pg = A:FindFirstChild("PlayerGui")
local function warte(sek: number) M.lauf(sek) ruhe() end
local function taste(k: any, art: any?) UIS.InputBegan:Fire({ UserInputType = art or T.Keyboard, KeyCode = k, Position = { X = 0, Y = 0 } }, false) end
local function los(k: any, art: any?) UIS.InputEnded:Fire({ UserInputType = art or T.Keyboard, KeyCode = k, Position = { X = 0, Y = 0 } }, false) end
local gesendet: { any } = {}
do
	local alt = M.meta.METH.FireServer
	M.meta.METH.FireServer = function(self: any, ...)
		if self.Name == "Aktion" then table.insert(gesendet, { ... }) end
		return alt(self, ...)
	end
end
local function letzteAktion(was: string): any
	for i = #gesendet, 1, -1 do if gesendet[i][1] == was then return gesendet[i] end end
	return nil
end
local g = pg:FindFirstChild("Zmorte")
pruefe("Die Anzeige steht, sobald das Zombie-Match läuft", g ~= nil and g.Enabled and g.AutoLocalize == false, Gui.stand and Gui.stand.modus)
local hinweis = g:FindFirstChild("Kaufhinweis")
local function text(n: string): string return hinweis:FindFirstChild(n).Text end
local k = kampf(A)
local function vor(p: any): any
	if p.art == "falle" then return p.kauf + V3.new(-2.5, 0, -2.5) end
	if p.art == "geschuetz" then return p.pos + W.vorn(p.blick) * 3.4 end
	return p.kauf + W.vorn(p.blick) * 0.5
end
local function hin(p: any)
	steh(A, vor(p))
	warte(0.4)
end

-- ---------- 1) Kaufhinweis ----------
local fern = V3.new(0, 0, 0)
for x = -20, 20, 5 do -- eine Stelle, an der es nichts gibt
	steh(A, V3.new(x, 0, 0))
	if not Zo.suchen() then fern = V3.new(x, 0, 0) break end
end
k.punkte = 50000
Zk.zustand.strom = true
for _, t in ZK.TUEREN do ZB.oeffnen(t.id) end
Karten.takt()
warte(1.2)
local b = kampf(B)
local function hinB(p: any)
	if not b.lebt then Kampf.aufstellen(b, p) end
	b.schutzBis = 0
	Kampf.versetzen(b, p + V3.new(0, 2.35, 0))
	b.t += 0
	Kampf.tot(b, nil, false)
end
local n, falsch, richtig, ohne, gezeigt = 0, 0, 0, 0, 0
local bsp: { string } = {}
for _, p in Zo.plaetze do
	if p.ware == "" then continue end
	hin(p)
	local f0 = Zo.jetzt()
	if not f0 or f0.id ~= W.platzId(p.nr) then continue end
	local hier = k.wurzel.Position
	local raum = ZW.raumVon(hier)
	local hinter: any = nil
	for i = 0, 23 do
		for _, r in { 4.5, 5.5 } do
			local q = hier - V3.new(0, 2.35, 0) + V3.new(math.cos(i * math.pi / 12) * r, 0, math.sin(i * math.pi / 12) * r)
			local rq = ZW.raumVon(q + V3.new(0, 2.35, 0))
			if rq and rq ~= raum and math.abs(ZW.bodenBei(q + V3.new(0, 2.35, 0)) - q.Y) < 0.6 and not Karten.imMauerwerk(q + V3.new(0, 2.35, 0)) and not Kampf.sicht(hier + V3.new(0, 1.45, 0), q + V3.new(0, 2.35, 0)) then hinter = q break end
		end
		if hinter then break end
	end
	n += 1
	if not hinter then ohne += 1 continue end
	hinB(hinter)
	steh(A, hier - V3.new(0, 2.35, 0))
	warte(1.3)
	local f = Zo.jetzt()
	if b.lebt or not f then continue end
	if string.sub(f.id, 1, 5) == "hilf:" then
		gezeigt += 1
		local vorP, vorH = k.punkte, next(Zk.zustand.hilfe)
		local anzahl = #effekte
		taste(K.E) M.lauf(0.3) los(K.E) ruhe()
		local begonnen = next(Zk.zustand.hilfe) ~= nil
		if not begonnen then
			falsch += 1
			if #bsp < 6 then table.insert(bsp, string.format("%s in %s, Bodo liegt in %s: Hinweis „%s“, E: Hilfe beginnt nicht, Punkte %d > %d", f0.a.n, tostring(raum), tostring(ZW.raumVon(b.totPos)), text("Name") .. " / " .. text("Wirkung"), vorP, k.punkte)) end
		else richtig += 1 end
	end
end
pruefe("Aufhelfen: Der Hinweis erscheint nie durch die Wand und verdeckt keine Kaufstelle", n >= 40 and n - ohne >= 3 and falsch == 0, falsch .. " falsche Hinweise an " .. (n - ohne) .. " von " .. n .. " Kaufstellen mit einer Stelle hinter der Wand")
-- Gegenprobe: im selben Raum mit freier Sicht
do
	Zk.zustand.hilfe = Zk.zustand.hilfe
	hinB(fern + V3.new(0, 0, 4)) steh(A, fern) warte(1.3)
	local f = Zo.jetzt()
	taste(K.E) M.lauf(0.3) los(K.E) ruhe()
	pruefe("Gegenprobe: Mit freier Sicht kommt der Hinweis, und die Hilfe beginnt", f ~= nil and string.sub(f.id, 1, 5) == "hilf:" and next(Zk.zustand.hilfe) ~= nil, f and f.id)
end
print(string.format("zmnachlese: %d gut, %d schlecht", gut, schlecht))
if schlecht > 0 then error("zmnachlese: " .. schlecht .. " Prüfungen schlugen fehl", 0) end
