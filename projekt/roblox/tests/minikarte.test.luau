-- ===== Zombies: Minimap – Etagen, Türen, Treppen, Mitspieler, große Karte, Einstellungen, Verschieben, Platz auf dem Bildschirm (siehe tests/minikarte.sh) =====
-- FINGER = true | false stellt das .sh voran: Die Touch-Knöpfe entstehen beim Start, also ein eigener Lauf
do local u = game:GetService("UserInputService") u._p.TouchEnabled, u._p.MouseEnabled, u._p.KeyboardEnabled = FINGER, not FINGER, not FINGER end
if FINGER then workspace.CurrentCamera.ViewportSize = M.Vector2.new(844, 390) end
M.lauf(0.5)
skript("client/Main", cl)
local Gui, HudC, Mk = geladen["client/Gui"], geladen["client/Hud"], geladen["client/Minikarte"]
ZZ.runde = 3
Zm.zustand.werte = Wel.werte(3, 3)
ruhe()
M.lauf(1.5)
local UIS = game:GetService("UserInputService")
local K, T = M.Enum.KeyCode, M.Enum.UserInputType
local pg = A:FindFirstChild("PlayerGui")
local kam = M.workspace.CurrentCamera
local function warte(sek: number) M.lauf(sek) ruhe() end
local function taste(k: any, art: any?) UIS.InputBegan:Fire({ UserInputType = art or T.Keyboard, KeyCode = k, Position = { X = 0, Y = 0 } }, false) warte(0.3) end
Gui.menu(false)
warte(0.6)
if FINGER then
	local An = geladen["client/Ansage"]
	pruefe("Handy: Solange die Startkarte da ist, ist die Minimap weg", An.karte.Visible and not (pg:FindFirstChild("Minikarte") and pg.Minikarte.Karte.Visible))
	for _ = 1, 40 do if An.karte.Visible then warte(0.5) end end
	warte(0.5)
end
local g = pg:FindFirstChild("Minikarte")
pruefe("Die Minimap steht, sobald das Zombie-Match läuft", g ~= nil and g.AutoLocalize == false and g.Karte.Visible)
local karte, dach = g.Karte, pg.Minikartegross
pruefe("Auch die große Karte übersetzt das Spiel selbst", dach.AutoLocalize == false)
local function auf(id: string): any local r = ZK.RAEUME[id] return V3.new((r.x0 + r.x1) / 2, ZK.HOEHE[r.ebene], (r.z0 + r.z1) / 2) end
local function lein(): any return g:FindFirstChild("Leinwand", true) or dach:FindFirstChild("Leinwand", true) end
local function marken(): any return g:FindFirstChild("Marken", true) or dach:FindFirstChild("Marken", true) end
local function sichtbar(name: string): { any }
	local l = {}
	for _, x in marken():GetChildren() do if x.Name == name and x.Visible then table.insert(l, x) end end
	return l
end

-- ---------- 1) Etagen und Räume ----------
local start = "halle"
local ein = geladen["server/Spielstand"].von(A).ein
local tafel = dach.Tafel
local function ziehe(nx: number, ny: number, art: any)
	local p = karte.AbsolutePosition
	local i: any = { UserInputType = art, KeyCode = K.Unknown, Position = V3.new(p.X + 10, p.Y + 10, 0) }
	karte.InputBegan:Fire(i)
	local j = if art == T.Touch then i else { UserInputType = T.MouseMovement, KeyCode = K.Unknown, Position = i.Position }
	j.Position = V3.new(nx + 10, ny + 10, 0)
	UIS.InputChanged:Fire(j, true)
	local mitte = karte.AbsolutePosition
	UIS.InputEnded:Fire(i, true)
	warte(0.4)
	return mitte
end
if not FINGER then -- 1) bis 6) einmal, am PC
local proben: { [number]: string } = {}
for id, r in ZK.RAEUME do if not proben[r.ebene] or id < proben[r.ebene] then proben[r.ebene] = id end end
local falsch = {}
local etagen = 0
for e, id in proben do
	etagen += 1
	steh(A, auf(id))
	warte(0.6)
	local f = lein():FindFirstChild("Etage" .. e)
	local andere = 0
	for _, x in lein():GetChildren() do if string.sub(x.Name, 1, 5) == "Etage" and x.Visible then andere += 1 end end
	if Mk.etageJetzt ~= e or not f or not f.Visible or andere ~= 1 or karte.Etage.Text ~= Mk.name(e) or karte.Raum.Text ~= ZK.RAEUME[id].n then table.insert(falsch, e .. ":" .. Mk.etageJetzt .. ":" .. karte.Etage.Text .. ":" .. karte.Raum.Text) end
end
pruefe("Auf jeder der vier Etagen zeigt sie die richtige Etage und nennt den Raum", etagen == 4 and #falsch == 0, table.concat(falsch, " "))
local fehlt = {}
for e in proben do
	local f = lein()["Etage" .. e]
	for id, r in ZK.RAEUME do if r.ebene == e and not f:FindFirstChild("Raum_" .. id) then table.insert(fehlt, id) end end
	for id, t in ZK.TREPPEN do
		local unten, oben = math.abs(t.unten - ZK.HOEHE[e]) < 1, math.abs(t.oben - ZK.HOEHE[e]) < 1
		local x = f:FindFirstChild("Treppe_" .. id)
		if (unten or oben) ~= (x ~= nil) or (x and (x:GetAttribute("Hinauf") ~= unten or x.Wohin.Text ~= (if unten then "+1" else "−1"))) then table.insert(fehlt, e .. id) end
	end
end
pruefe("Alle Räume sind da; jede Treppe steht auf beiden Etagen, unten mit +1, oben mit −1", #fehlt == 0, table.concat(fehlt, " "))
do -- auf der Treppe: genau ein Wechsel, kein Flackern
	local wechsel, alt = 0, Mk.etage(-0.1, nil)
	for i = 0, 180 do
		local e = Mk.etage(i * 0.1 + math.sin(i) * 0.3, alt)
		if e ~= alt then wechsel += 1 end
		alt = e
	end
	pruefe("Auf der Treppe wechselt die Etage einmal und flackert nicht", wechsel == 1 and alt == 1, wechsel)
	local ohne, vor = 0, 0
	for i = 0, 180 do
		local e = Mk.etage(i * 0.1 + math.sin(i) * 0.3, nil)
		if e ~= vor then ohne += 1 end
		vor = e
	end
	pruefe("Gegenprobe: Ohne den Abstand flackerte sie", ohne > 1, ohne)
end

-- ---------- 2) Türen ----------
local tuer: any, von: any = nil, nil
for _, t in ZK.TUEREN do -- eine, die von den Räumen am Anfang in einen anderen Raum führt
	local a, b = ZK.RAEUME[t.a], ZK.RAEUME[t.b]
	if a and b and t.preis > 0 and (a.start == true) ~= (b.start == true) then tuer, von = t, if a.start then t.a else t.b break end
end
steh(A, auf(start))
warte(0.6)
local t0 = lein().Etage0
local tf = t0["Tuer_" .. tuer.id]
local ziel = if tuer.a == von then tuer.b else tuer.a
local zf = t0:FindFirstChild("Raum_" .. ziel)
local zu, dunkel = tf.BackgroundColor3, zf and zf.BackgroundTransparency
pruefe("Die Tür ist zu und farbig, der Raum dahinter dunkler als der Start", tf:GetAttribute("Offen") == false and zf ~= nil and dunkel > t0["Raum_" .. start].BackgroundTransparency, tuer.id .. " nach " .. ziel)
kampf(A).punkte = 50000
steh(A, V3.new(tuer.pos.X, 0, tuer.pos.Z) + (if tuer.quer then V3.new(math.sign(auf(von).X - tuer.pos.X) * 4, 0, 0) else V3.new(0, 0, math.sign(auf(von).Z - tuer.pos.Z) * 4)))
warte(0.5)
tun(A, "zmOrt", "tuer:" .. tuer.id)
warte(0.3)
pruefe("Nach dem Kauf ist sie eine Lücke, der Raum dahinter hell", tf:GetAttribute("Offen") == true and tf.BackgroundColor3 ~= zu and zf.BackgroundTransparency < dunkel)
do
	local alle = {}
	for _, t in ZK.TUEREN do alle[t.id] = true end
	local n, m, ges = 0, 0, 0
	for _ in Mk.erreichbar(alle) do n += 1 end
	for _ in Mk.erreichbar({}) do m += 1 end
	for _ in ZK.RAEUME do ges += 1 end
	pruefe("Mit allen Türen offen ist alles erreichbar, ohne nur der Anfang", n >= ges and m < ges / 2, n .. " und " .. m .. " von " .. ges)
end

-- ---------- 3) Mitspieler ----------
steh(A, auf(start))
steh(B, auf(start) + V3.new(8, 0, 0))
steh(C, V3.new(auf(start).X, 18, auf(start).Z))
kampf(C).wurzel.Anchored = true
warte(0.5)
local ich = marken().Ich
local l = sichtbar("Mitspieler")
local gleich, hoeher = nil, nil
for _, x in l do if x.Etage.Visible then hoeher = x else gleich = x end end
pruefe("Beide Mitspieler sind zu sehen, der auf der anderen Etage blasser und mit +1", #l == 2 and gleich ~= nil and hoeher ~= nil and hoeher.Etage.Text == "+1" and hoeher.BackgroundTransparency > gleich.BackgroundTransparency, #l)
pruefe("Wer östlich steht, ist rechts von mir", gleich ~= nil and gleich.Position.X.Offset > ich.Position.X.Offset and math.abs(gleich.Position.Y.Offset - ich.Position.Y.Offset) <= 2)
steh(B, auf(start) + V3.new(200, 0, 0))
kampf(B).wurzel.Anchored = true
warte(0.4)
local innen = true
for _, x in sichtbar("Mitspieler") do
	local w = x.Parent
	if x.Position.X.Offset < 0 or x.Position.X.Offset > w.AbsoluteSize.X or x.Position.Y.Offset < 0 or x.Position.Y.Offset > w.AbsoluteSize.Y then innen = false end
end
pruefe("Wer weit weg ist, steht am Rand der Karte statt daneben", #sichtbar("Mitspieler") == 2 and innen)
kam.CFrame = M.CFrame.lookAt(kam.CFrame.Position, kam.CFrame.Position + V3.new(0, 0, 1))
Mk.sofort()
Mk.bild(0.1, kam, kampf(A).wurzel)
local sued = ich.Nase.Position.Y.Offset
kam.CFrame = M.CFrame.lookAt(kam.CFrame.Position, kam.CFrame.Position + V3.new(0, 0, -1))
Mk.sofort()
Mk.bild(0.1, kam, kampf(A).wurzel)
pruefe("Die Nase am eigenen Punkt zeigt die Blickrichtung (Norden ist oben)", sued > 5 and ich.Nase.Position.Y.Offset < -5, sued .. " / " .. ich.Nase.Position.Y.Offset)
do -- am Boden
	local b = Gui.stand.zm.kauf
	b.liegen = { { id = 102, name = "Bodo", pos = auf(start) + V3.new(6, 2, 0) } }
	Mk.sofort()
	Mk.bild(0.1, kam, kampf(A).wurzel)
	local rot = nil
	for _, x in sichtbar("Mitspieler") do if x.Wer.Text == "Bodo" then rot = x end end
	pruefe("Wer am Boden liegt, ist rot und größer, und nur einmal da", rot ~= nil and rot.Size.X.Offset > 9 and #sichtbar("Mitspieler") == 2 and rot.BackgroundColor3.R > 0.9 and rot.BackgroundColor3.G < 0.4)
	b.liegen = {}
end
zombie(auf(start) + V3.new(0, 0, 8))
warte(0.4)
pruefe("Gewöhnliche Zombies stehen nicht auf der Karte", #sichtbar("Boss") == 0)
weg()

-- ---------- 4) Große Karte ----------
taste(K.N)
pruefe("N macht sie groß, mit Raumnamen, und gibt die Maus frei", Mk.gross and tafel.Visible and not karte.Visible and lein().Etage0.Namen.Visible and dach.MausFrei.Visible and UIS.MouseIconEnabled)
do
	local w = {}
	for _, x in lein().Etage0:GetDescendants() do if x.Name == "Wohin" then w[x.Text] = true end end
	pruefe("Groß steht an den Treppen „Hinauf“ und „Hinunter“", w["Hinauf"] and w["Hinunter"] and not w["+1"])
end
taste(K.PageUp)
pruefe("Bild auf zeigt die Etage darüber, man selbst wird dort blass", Mk.gezeigt == 1 and lein().Etage1.Visible and not lein().Etage0.Visible and marken().Ich.BackgroundTransparency > 0.3)
tafel["Reiter-1"].Activated:Fire()
warte(0.2)
pruefe("Der Reiter „Keller“ zeigt den Keller", Mk.gezeigt == -1)
taste(K.N)
pruefe("N macht sie wieder klein, auf der eigenen Etage", not Mk.gross and not tafel.Visible and karte.Visible and Mk.gezeigt == 0 and not dach.MausFrei.Visible)
taste(K.DPadRight, T.Gamepad1)
local pad = Mk.gross
taste(K.ButtonR1, T.Gamepad1)
local pad1 = Mk.gezeigt
taste(K.ButtonB, T.Gamepad1)
pruefe("Controller: Steuerkreuz rechts öffnet, R1 wechselt die Etage, B schließt", pad and pad1 == 1 and not Mk.gross)
taste(K.N)
Gui.menu(true)
warte(0.4)
pruefe("Mit offenem Menü sind beide Karten weg", not Mk.gross and not tafel.Visible and not karte.Visible)

-- ---------- 5) Einstellungen und Spielstand ----------
local function zeile(name: string): any return pg:FindFirstChild(name, true) end
local function druck(name: string)
	for _, x in zeile(name):GetDescendants() do if x:IsA("TextButton") then x.Activated:Fire() break end end
	warte(0.5)
end
Gui.menu(true, "einstellungen")
warte(0.4)
pruefe("In den Einstellungen stehen die drei Zeilen", zeile("MinimapAn") ~= nil and zeile("MinimapGroesse") ~= nil and zeile("MinimapPlatz") ~= nil and ein.mk == 1 and ein.mg == 0 and ein.mp == 0)
druck("MinimapAn")
Gui.menu(false)
warte(0.5)
pruefe("Ausgeschaltet: gespeichert und weg, auch N öffnet nichts", ein.mk == 0 and not karte.Visible)
taste(K.N)
pruefe("Aus bleibt aus", not Mk.gross and not tafel.Visible)
Gui.menu(true, "einstellungen")
warte(0.4)
druck("MinimapAn")
local vorher = karte.AbsoluteSize.X
druck("MinimapGroesse")
Gui.menu(false)
warte(0.6)
pruefe("Wieder an und groß", ein.mk == 1 and ein.mg == 1 and karte.Visible and karte.AbsoluteSize.X > vorher + 20, vorher .. " → " .. karte.AbsoluteSize.X)
local mpVor = ein.mp
for _, x in { -1, 1002002, 0 / 0, math.huge, "3", {}, true } :: { any } do tun(A, "einstellung", "mp", x) end
tun(A, "einstellung", "mk", 2)
tun(A, "einstellung", "mg", 3)
M.lauf(0.2)
pruefe("Unsinn vom Rechner des Spielers ändert nichts", ein.mp == mpVor and ein.mk == 1 and ein.mg == 1, tostring(ein.mp))
do
	local gut2 = Mk.auspacken(0) == nil and Mk.auspacken(Mk.HOECHSTENS + 1) == nil and Mk.auspacken(0 / 0) == nil
	for _, p in { { 0, 0 }, { 1, 1 }, { 0.123, 0.987 }, { 1, 0 } } do
		local x, y = Mk.auspacken(Mk.packen(p[1], p[2]))
		if math.abs(x - p[1]) > 0.001 or math.abs(y - p[2]) > 0.001 then gut2 = false end
	end
	pruefe("Die Stelle übersteht das Speichern", gut2 and Mk.packen(1, 1) == Mk.HOECHSTENS and Mk.packen(9, 9) == Mk.HOECHSTENS)
end

-- ---------- 6) Verschieben ----------
Gui.menu(true, "einstellungen")
warte(0.4)
druck("MinimapPlatz")
pruefe("„Verschieben“ öffnet die Ansicht und zeigt die Minimap davor", Mk.schiebt and dach.Verschieben.Visible and karte.Visible and g.DisplayOrder > dach.DisplayOrder and Gui.menuOffen)
local mitte = ziehe(20, 220, T.MouseButton1)
local p1 = karte.AbsolutePosition
pruefe("Mit der Maus gezogen: Sie folgt, bleibt dort und wird gespeichert", math.abs(mitte.X - 20) < 1 and math.abs(p1.X - 20) < 14 and math.abs(p1.Y - 220) < 14 and ein.mp > 0, p1.X .. "/" .. p1.Y .. ", mp " .. ein.mp)
local aus = ziehe(-900, 5000, T.MouseButton1)
local p2, s2 = karte.AbsolutePosition, karte.AbsoluteSize
pruefe("Weit aus dem Bild gezogen bleibt sie ganz im Bild", aus.X >= 0 and aus.Y + s2.Y <= 720 and p2.X >= 0 and p2.Y >= 0 and p2.X + s2.X <= 1280 and p2.Y + s2.Y <= 720, p2.X .. "/" .. p2.Y)
Mk.zurueck()
warte(0.3)
pruefe("Zurücksetzen legt sie wieder an ihren Platz", ein.mp == 0 and karte.AbsolutePosition.X > 900)
Mk.naechsteEcke()
warte(0.3)
pruefe("„Nächste Stelle“ geht ohne Ziehen (Controller)", ein.mp > 0 and karte.AbsolutePosition.X < 400)
Mk.zurueck()
for _, x in dach.Verschieben:GetDescendants() do if x.Name == "Fertig" and x:IsA("TextButton") then x.Activated:Fire() end end
warte(0.3)
pruefe("„Fertig“ führt zurück ins Menü", not Mk.schiebt and not dach.Verschieben.Visible and Gui.menuOffen)
Mk.schieben(true)
Gui.menu(false)
warte(0.5)
pruefe("Wer das Menü schließt, beendet auch das Verschieben, und die Anzeige ist da", not Mk.schiebt and karte.Visible and HudC.teile.leben.Parent.Visible and g.DisplayOrder == 3)

end

-- ---------- 7) Platz auf dem Bildschirm ----------
-- Was der Spieler zum Spielen braucht: an seiner wirklichen Stelle gemessen, nicht aus der Liste der Minimap
local function belegt(finger: boolean): { any }
	local r = {}
	local TT = HudC.teile
	for _, n in if finger then { "leben", "muni", "band", "feuer", "zielen", "laden", "ducken", "sprint", "menue", "tafel", "granate" } else { "leben", "muni", "band", "feed" } do
		if TT[n] then table.insert(r, { n, TT[n] }) end
	end
	local z = pg.Zmorte
	for _, n in { "Perks", "Extras" } do if z:FindFirstChild(n) then table.insert(r, { n, z[n] }) end end
	return r
end
local function stossen(finger: boolean): string
	local p, s = karte.AbsolutePosition, karte.AbsoluteSize
	local b, h = kam.ViewportSize.X, kam.ViewportSize.Y
	local aus = ""
	if p.X < 0 or p.Y < 0 or p.X + s.X > b or p.Y + s.Y > h then aus ..= " Rand" end
	if finger and p.X < 200 and p.Y < 50 then aus ..= " Roblox-Knöpfe" end
	if math.abs(p.X + s.X / 2 - b / 2) < s.X / 2 + 20 and math.abs(p.Y + s.Y / 2 - h / 2) < s.Y / 2 + 20 then aus ..= " Fadenkreuz" end
	for _, o in belegt(finger) do
		local q, w = o[2].AbsolutePosition, o[2].AbsoluteSize
		if p.X < q.X + w.X - 0.5 and p.X + s.X > q.X + 0.5 and p.Y < q.Y + w.Y - 0.5 and p.Y + s.Y > q.Y + 0.5 then aus ..= " " .. o[1] end
	end
	return aus
end
local function schirm(b: number, h: number, finger: boolean)
	kam.ViewportSize = M.Vector2.new(b, h)
	HudC.anordnen(b, h, finger)
	warte(0.8)
end
local wuensche = { 0, Mk.packen(0, 0), Mk.packen(1, 0), Mk.packen(0, 1), Mk.packen(1, 1), Mk.packen(0.5, 0.5), Mk.packen(1, 0.5), Mk.packen(0, 0.5), Mk.packen(0.8, 0.7) }
local gestossen = false
for _, x in { { 1280, 720, false }, { 844, 390, false }, { 568, 320, true }, { 667, 375, true }, { 844, 390, true }, { 390, 844, true }, { 1024, 768, true } } :: { { any } } do
	if x[3] ~= FINGER then continue end
	schirm(x[1], x[2], x[3])
	local l, kleinste = {}, math.huge
	for _, mg in { 0, 1, 2 } do
		tun(A, "einstellung", "mg", mg)
		for i, mp in wuensche do
			tun(A, "einstellung", "mp", mp)
			warte(0.5)
			if not karte.Visible then
				table.insert(l, mg .. "." .. i .. " fehlt")
				continue
			end
			local s = stossen(x[3])
			if s ~= "" then table.insert(l, mg .. "." .. i .. s) end
			kleinste = math.min(kleinste, karte.AbsoluteSize.Y)
			if DBG then print("DBG", x[1], x[2], mg, i, karte.AbsolutePosition.X, karte.AbsolutePosition.Y, karte.AbsoluteSize.X, karte.AbsoluteSize.Y) end
		end
	end
	pruefe(x[1] .. "×" .. x[2] .. (if x[3] then " mit Fingern" else " mit Maus") .. ": in jeder Größe und an jeder Stelle im Bild und nichts verdeckt", #l == 0 and kleinste >= 30, if #l > 0 then table.concat(l, ", ") else "kleinste Höhe " .. kleinste)
	if #l == 0 and x[1] == 568 then -- Gegenprobe: auf den Feuerknopf gelegt
		local alt = karte.Position
		local f = HudC.teile.feuer.AbsolutePosition
		karte.Position = M.UDim2.fromOffset(f.X, f.Y)
		gestossen = string.find(stossen(true), "feuer") ~= nil
		karte.Position = alt
	end
end
if FINGER then
pruefe("Gegenprobe: Auf dem Feuerknopf fiele sie auf", gestossen)
tun(A, "einstellung", "mg", 0)
tun(A, "einstellung", "mp", 0)
schirm(844, 390, true)
karte.Activated:Fire()
warte(0.3)
local tp, ts = tafel.AbsolutePosition, tafel.AbsoluteSize
pruefe("Handy: Antippen macht sie groß, ganz im Bild und ohne den Rest zu sperren", Mk.gross and tp.X >= 0 and tp.Y >= 0 and tp.X + ts.X <= 844 and tp.Y + ts.Y <= 390 and not dach.MausFrei.Visible, ts.X .. "×" .. ts.Y)
tafel.Fenster.MausFrei.Activated:Fire()
warte(0.3)
pruefe("Handy: nochmal antippen, und sie ist klein", not Mk.gross and karte.Visible)
Gui.menu(true)
Mk.schieben(true)
warte(0.4)
ziehe(330, 300, T.Touch)
local q = karte.AbsolutePosition
Gui.menu(false)
schirm(390, 844, true)
local q2, w2 = karte.AbsolutePosition, karte.AbsoluteSize
pruefe("Handy: mit dem Finger verschoben, gespeichert, und nach dem Drehen noch ganz im Bild", ein.mp > 0 and q2.X >= 0 and q2.Y >= 0 and q2.X + w2.X <= 390 and q2.Y + w2.Y <= 844 and karte.Visible, q.X .. "/" .. q.Y .. " → " .. q2.X .. "/" .. q2.Y)
schirm(844, 390, true)
end

-- ---------- 7b) Was nur zeitweise da ist: Funkgerät, Landeplatz, Versorgungskiste ----------
do
	local HS = geladen["shared/Hubschrauber"]
	local function malen(p: string?, kiste: any)
		local z = { modus = "zm", phase = "spiel", zm = { flucht = if p then { p = p } else nil, kauf = { offen = {}, ziele = { kiste = kiste } } } }
		Mk.stand(nil, z)
	end
	local function zu_sehen(id: string): boolean
		for _, o in { g, dach } do
			local f = o:FindFirstChild("Gast_" .. id, true)
			if f then return f.Visible end
		end
		return false
	end
	Mk.zeigen(true)
	Mk.etageWaehlen(0)
	malen("angebot", { pos = V3.new(10, 1, 5) })
	pruefe("Flucht möglich: Das Funkgerät steht auf der Karte, der Landeplatz noch nicht", zu_sehen("funk") and not zu_sehen("dach"))
	pruefe("Die Versorgungskiste steht auf der Karte", zu_sehen("abwurf"))
	malen("anflug", nil)
	pruefe("Im Erdgeschoss fehlt der Landeplatz: Er liegt oben", not zu_sehen("dach") and not zu_sehen("funk") and not zu_sehen("abwurf"))
	Mk.etageWaehlen(2)
	malen("anflug", nil)
	pruefe("Auf der Karte vom Dach ist der Landeplatz zu sehen", zu_sehen("dach"), HS.ORT)
	malen(nil, nil)
	pruefe("Ohne Flucht ist nichts davon da", not zu_sehen("dach") and not zu_sehen("funk"))
	Mk.zeigen(false)
	warte(1.5)
end

-- ---------- 8) Aufwand ----------
do
	if not FINGER then schirm(1280, 720, false) end
	local vor = #lein():GetDescendants()
	for i = 1, 40 do
		steh(A, auf(start) + V3.new(i % 7, 0, i % 5))
		M.lauf(0.05)
	end
	pruefe("Beim Laufen entsteht nichts Neues", #lein():GetDescendants() == vor, vor .. " Teile")
end
do
	local cf = {}
	for _, f in M.fehler or {} do table.insert(cf, tostring(f)) end
	pruefe("Kein Fehler im Spieler-Teil", #cf == 0, cf[1])
end
print("\nMinikarte: " .. (if schlecht == 0 then "alles in Ordnung" else schlecht .. " FEHLER") .. " (" .. gut + schlecht .. " Prüfungen)")
if schlecht > 0 then error("Minikarte: rot", 0) end
