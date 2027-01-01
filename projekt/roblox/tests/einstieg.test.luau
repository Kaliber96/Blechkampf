-- ===== Einstiege der Zombies (tests/einstieg.sh) =====
print("== Einstiege der Zombies ==")
M.studio = true
workspace:SetAttribute("PauseStart", 3)
workspace:SetAttribute("TestModus", "zm")
workspace:SetAttribute("TestKarte", 2)
local V3, CFrame = M.Vector3, M.CFrame
local Sp = game:GetService("Players")
workspace.CurrentCamera.ViewportSize = M.Vector2.new(1280, 720)
local ZZ: any = nil
local Zm = holen("server/Zombies")
do
	local alt = Zm.einrichten
	Zm.einrichten = function(o: any) ZZ = o.Z return alt(o) end
end
skript("server/Main", sv)
local Kampf, Karten, Weg, ZK, W = holen("server/Kampf"), holen("server/Karten"), holen("server/ZmWege"), holen("shared/ZmKarte"), holen("server/Wellen")
M.karte = function() return Karten.ordner end
local H: any = if MOD["shared/ZmHerein"] then holen("shared/ZmHerein") else nil
local warnungen: { any } = {}
do
	local alle = M.meta.METH.FireAllClients
	M.meta.METH.FireAllClients = function(self: any, a: any, b: any, ...)
		if self.Name == "Effekt" and a == "zmEin" then table.insert(warnungen, { nr = b.nr, t = M.jetzt() }) end
		return alle(self, a, b, ...)
	end
end
local Regung = holen("client/Regung")
Regung.start()
local Einbruch: any = if MOD["client/ZmEinbruch"] then holen("client/ZmEinbruch") else nil
if Einbruch then
	Einbruch.start()
	M.renderSchritte.einbruch = Einbruch.bild -- (Heartbeat feuert die Nachbildung nicht)
end
local ich = M.spieler("Ich", 71, true)
Sp.PlayerAdded:Fire(ich)
local function k1(): any return Kampf.von(ich) end
local function bis(b: () -> any, hoechstens: number, jeBild: (() -> ())?): boolean
	local ende = M.jetzt() + hoechstens
	while not b() do
		if M.jetzt() >= ende then return false end
		M.lauf(0.03, jeBild)
	end
	return true
end
local function stark() local k = k1() if k and k.lebt then k.hp, k.stillSek = k.maxHp, 0 end end
local function zombies(): { any }
	local l = {}
	for _, k in Kampf.liste do if k.zombie and k.lebt then table.insert(l, k) end end
	return l
end
local function weg() for _, z in zombies() do Kampf.entfernen(z) end end
bis(function() return Zm.zustand.laeuft and k1() and k1().wurzel end, 90)
pruefe("Die erste Welle läuft", Zm.zustand.laeuft)
for _, t in ZK.TUEREN do Weg.oeffnen(t.id) end
local function welle(r: number)
	ZZ.runde = r
	Zm.zustand.werte = W.werte(r, 1)
end
-- Lage aller Teile einer Figur, aus den Gelenken gerechnet (die Nachbildung hat keine Physik)
local function lagen(f: any): { [any]: any }
	local kinder: { [any]: { any } } = {}
	for _, j in f:GetDescendants() do
		if (j.ClassName == "Motor6D" or j.ClassName == "Weld") and j.Part0 and j.Part1 then
			kinder[j.Part0] = kinder[j.Part0] or {}
			table.insert(kinder[j.Part0], j)
		end
	end
	local lage = {}
	local function rein(p: any, c: any)
		if lage[p] then return end
		lage[p] = c
		for _, j in kinder[p] or {} do
			local q = c * (j.C0 or CFrame.new())
			if j.Transform then q = q * j.Transform end
			if j.C1 then q = q * j.C1:Inverse() end
			rein(j.Part1, q)
		end
	end
	rein(f.PrimaryPart, f.PrimaryPart.CFrame)
	return lage
end
local function stelle(ort: any)
	k1().wurzel.CFrame = CFrame.new(ort)
	k1().wurzel.AssemblyLinearVelocity = V3.zero
end
local function einstiegBei(p: any): (any, number)
	local best, bw = nil, math.huge
	for _, e in ZK.EINSTIEGE do
		local d = (V3.new(e.pos.X, e.pos.Y, e.pos.Z) - p).Magnitude
		if d < bw then best, bw = e, d end
	end
	return best, bw
end
local function rahmen(e: any): any return CFrame.new(e.pos) * CFrame.Angles(0, math.rad(e.blick), 0) * CFrame.new(0, 0, if e.art == "gully" then 0 else 2.4) end

-- ---------- Wie lange braucht einer vom Abzählen bis zum Spieler? ----------
do
	for _, r in if NUR_MESSEN then { 3, 30 } else {} do
		local sum, n, weitS, soll = 0, 0, 0, 0
		for i = 1, 150 do
			weg()
			welle(r)
			local raeume = Weg.offene()
			local ort = Weg.irgendwo(raeume[(i * 7) % #raeume + 1]) + V3.new(0, 2.3, 0)
			-- einer steht aus, darf aber noch nicht: sonst wäre die Welle gleich vorbei
			ZZ.zmOffen = 1
			Zm.zustand.laeuft, Zm.zustand.werte.zugleich = true, 0
			stelle(ort)
			M.lauf(0.3, function() stark() stelle(ort) weg() end)
			ZZ.zmOffen = 1
			Zm.zustand.werte.zugleich = 5
			local ab: number? = nil
			local lauf = 0
			local da = bis(function()
				if not ab and ZZ.zmOffen == 0 then ab = M.jetzt() end
				if ab and #zombies() > 0 and not rawget(zombies()[1], "_w") then
					zombies()[1]._w = true
					lauf = Weg.entfernung(ort, zombies()[1].wurzel.Position)
				end
				if ab and zombies()[1] then return (zombies()[1].wurzel.Position - ort).Magnitude < 7 end
				return false
			end, 25, function() stark() stelle(ort) end)
			if da and ab and zombies()[1].art ~= 8 then -- (Flicker laufen zu anderen Zombies)
				sum += M.jetzt() - ab
				n += 1
				weitS += lauf
				soll += (lauf - 7) / zombies()[1].tempo
			end
		end
		print(string.format("  Welle %d: %.2f s vom Abzählen bis zum Spieler, nur gelaufen wären es %.2f s: mal %.2f (%d von 150 angekommen, Weg im Mittel %.0f)", r, sum / math.max(1, n), soll / math.max(1, n), sum / soll, n, weitS / math.max(1, n)))
	end
	if NUR_MESSEN then return end
end

-- ---------- Jeder kommt sichtbar durch sein Loch ----------
local je: { [string]: number } = {}
local aerger: { [string]: { string } } = {}
local function schlecht(was: string, text: string)
	aerger[was] = aerger[was] or {}
	table.insert(aerger[was], text)
end
local function aufnehmen(z: any, warnAb: number)
	local w = z.wurzel
	local e, d = einstiegBei(w.Position)
	local name = tostring(z.art) .. " " .. e.raum .. "/" .. e.art
	je[e.art] = (je[e.art] or 0) + 1
	local s = z.groesse or 1
	if d > 6.5 * math.max(1, s) then schlecht("ort", name .. string.format(" %.1f weit weg", d)) end
	local R = rahmen(e)
	local breit = ({ fenster = 5.2, schacht = 4.8, haufen = 5.8, gully = 4.6 } :: any)[e.art] / 2
	local boden = e.pos.Y
	local erste, vor, sprung, zone = nil :: any, nil :: any, 0, 0
	local spurWeg, steckt, tief, sichtbar0 = 0, "", 0, 0
	local hp = k1().hp
	local bilder = 0
	M.lauf(1.35, function()
		if not z.lebt then return end
		k1().stillSek = 0
		workspace.CurrentCamera.CFrame = CFrame.lookAt((R * CFrame.new(3, 5, -13)).p, w.Position)
		bilder += 1
		local l = lagen(z.figur)
		local rumpf = l[z.figur:FindFirstChild("G_Rumpf") or z.figur.Schaedel]
		if not rumpf then return end
		-- die Nachbildung bewegt geschweißte Teile nicht mit: hier von Hand, damit der Spieler-Teil sieht, was noch in der Wand steckt
		for t, c in l do if t ~= w then t.CFrame = c end end
		if bilder == 1 then return end -- (im ersten Bild stellt der Spieler-Teil sie erst auf)
		local p = rumpf.p
		erste = erste or p
		if vor then sprung = math.max(sprung, (p - vor).Magnitude) end
		vor = p
		zone = math.max(zone, (l[z.figur.Head].p - l[z.figur.Schaedel].p).Magnitude / s)
		-- liegt der Körper auf dem Weg, den der Server kennt?
		local nah = (p - w.Position).Magnitude
		if z.spur and z.spurFigur == z.figur then
			for i, q in z.spur do
				nah = math.min(nah, (p - q.p).Magnitude)
				local r = z.spur[i + 1]
				if r then
					local ab = r.p - q.p
					local t = math.clamp((p - q.p):Dot(ab) / math.max(1e-6, ab:Dot(ab)), 0, 1)
					nah = math.min(nah, (p - q.p - ab * t).Magnitude)
				end
			end
		end
		spurWeg = math.max(spurWeg, nah / s)
		for t, c in l do
			if t.Transparency >= 1 or t.LocalTransparencyModifier == 1 or t == w then continue end
			if bilder == 2 then sichtbar0 += 1 end
			local o = R:PointToObjectSpace(c.p)
			if e.art == "gully" then
				if c.p.Y < boden - 0.5 and math.sqrt(o.X * o.X + o.Z * o.Z) > 2.4 then steckt = t.Name .. string.format(" %.1f unter dem Boden", boden - c.p.Y) end
			else
				if o.Z > 0.05 and (math.abs(o.X) > breit + 0.35 * s or o.Z > 0.9) then steckt = t.Name .. string.format(" in der Wand %.1f/%.1f", o.X, o.Z) end
				tief = math.max(tief, boden - c.p.Y)
			end
		end
	end)
	if not z.lebt then return end
	if not erste then schlecht("bild", name) return end
	local o = R:PointToObjectSpace(erste)
	if e.art == "gully" then
		if not (o.Y < -0.5 and math.sqrt(o.X * o.X + o.Z * o.Z) < 1.5) then schlecht("anfang", name .. string.format(" %.1f/%.1f/%.1f", o.X, o.Y, o.Z)) end
	elseif not (o.Z > 0.3 and o.Y > 0.4 and math.abs(o.X) < breit) then schlecht("anfang", name .. string.format(" %.1f/%.1f/%.1f", o.X, o.Y, o.Z)) end
	if tief > 0.55 * math.max(1, s) then schlecht("boden", name .. string.format(" %.1f tief", tief)) end
	if steckt ~= "" then schlecht("wand", name .. " " .. steckt) end
	if sprung > 1.1 * s then schlecht("glatt", name .. string.format(" %.2f", sprung)) end
	if zone > 0.9 then schlecht("zone", name .. string.format(" %.2f", zone)) end
	if spurWeg > 2.4 then schlecht("spur", name .. string.format(" %.2f", spurWeg)) end
	if not Weg.freiHier(w.Position) then schlecht("ende", name) end
	if k1().hp < hp then schlecht("hieb", name) end
	for _, t in z.figur:GetChildren() do if t:IsA("BasePart") and t.Transparency < 1 and t.LocalTransparencyModifier == 1 then schlecht("weg", name .. " " .. t.Name) break end end
	local nr = table.find(ZK.EINSTIEGE, e)
	local gewarnt = false
	for _, x in warnungen do if x.nr == nr and warnAb - x.t >= 0.3 and warnAb - x.t < 7 then gewarnt = true end end
	if not gewarnt then schlecht("warnung", name) end
end
local zahl = 0
local raeume = { "halle", "umkl", "giess", "hof", "lager", "kraft", "pumpe", "heiz", "vorrat", "kanal", "dachw", "dacho", "fuhr", "band", "mine", "pilz" }
local wellen = { 3, 8, 16, 26, 38 }
for i = 1, 72 do
	weg()
	welle(wellen[i % #wellen + 1])
	local ort = Weg.irgendwo(raeume[i % #raeume + 1]) + V3.new(0, 2.3, 0)
	stelle(ort)
	workspace.CurrentCamera.CFrame = CFrame.lookAt(ort, ort + V3.new(0, 0, -1))
	ZZ.zmOffen = 0
	M.lauf(0.6, function() stark() stelle(ort) weg() end)
	ZZ.zmOffen = 1
	bis(function() return #zombies() > 0 end, 9, function() stark() stelle(ort) end)
	local z = zombies()[1]
	if z then
		ZZ.zmOffen = 0
		zahl += 1
		aufnehmen(z, M.jetzt())
	end
end
local function urteil(was: string, name: string)
	local l = aerger[was] or {}
	pruefe(name, #l == 0 and zahl >= 45, #l .. " von " .. zahl .. ": " .. table.concat(l, " · ", 1, math.min(4, #l)))
end
pruefe("Alle vier Arten kamen vor", (je.fenster or 0) > 3 and (je.schacht or 0) > 3 and (je.haufen or 0) > 3 and (je.gully or 0) > 3, string.format("Fenster %d, Schacht %d, Schutt %d, Gully %d", je.fenster or 0, je.schacht or 0, je.haufen or 0, je.gully or 0))
urteil("bild", "Jeder wird sofort gezeichnet")
urteil("ort", "Jeder Zombie gehört zu einem Einstieg")
urteil("anfang", "Er ist zuerst im Loch zu sehen, nicht im Boden und nicht mitten im Raum")
urteil("boden", "Nur aus dem Gully kommt einer von unten, sonst nie aus dem Boden")
urteil("wand", "Nichts Sichtbares steckt in Wand oder Boden neben dem Loch")
urteil("glatt", "Er klettert ohne Sprung")
urteil("zone", "Die Trefferzone am Kopf bleibt am gezeichneten Kopf")
urteil("spur", "Der Server lässt Treffer gelten, wo er gerade zu sehen ist")
urteil("ende", "Danach steht er auf freiem Boden")
urteil("hieb", "Beim Hereinkommen schlägt er nicht")
urteil("weg", "Danach ist jedes Teil wieder sichtbar")
urteil("warnung", "Vorher wackelt es am Einstieg")

-- ---------- Die losen Teile ----------
do
	local schlimm = {}
	for _, art in { "fenster", "schacht", "gully", "haufen" } do
		local nr, e = 0, nil :: any
		for i, x in ZK.EINSTIEGE do if x.art == art and x.raum ~= "dachw" then nr, e = i, x break end end
		local teile = {}
		for _, t in Karten.ordner:GetDescendants() do if t:GetAttribute("Ein") == nr then table.insert(teile, { t = t, cf = t.CFrame }) end end
		if #teile < 2 or not Einbruch then table.insert(schlimm, art .. " hat nichts Loses") continue end
		M.lauf(45, function() stark() weg() ZZ.zmOffen = 0 workspace.CurrentCamera.CFrame = CFrame.new(0, 500, 0) end)
		local function verschoben(): number
			local m = 0
			for _, x in teile do m = math.max(m, (x.t.CFrame.p - x.cf.p).Magnitude) end
			return m
		end
		if verschoben() > 0.001 then table.insert(schlimm, art .. " war nicht heil") end
		workspace.CurrentCamera.CFrame = CFrame.lookAt((rahmen(e) * CFrame.new(3, 5, -12)).p, e.pos)
		Zm.herein(1, e)
		M.lauf(0.3)
		local wackelt = verschoben()
		M.lauf(1.9)
		local offen = verschoben()
		local unter = 0
		for _, x in teile do unter = math.max(unter, e.pos.Y - x.t.CFrame.p.Y) end
		M.lauf(14, function() stark() weg() ZZ.zmOffen = 0 end)
		local schaut = verschoben()
		M.lauf(3, function() stark() weg() ZZ.zmOffen = 0 workspace.CurrentCamera.CFrame = CFrame.new(0, 500, 0) end)
		if not (wackelt > 0.01 and wackelt < 0.3) then table.insert(schlimm, string.format("%s wackelt %.2f", art, wackelt)) end
		if offen < 1 then table.insert(schlimm, string.format("%s fällt nur %.2f", art, offen)) end
		if unter > 0.02 then table.insert(schlimm, art .. " fällt durch den Boden") end
		if schaut < 1 then table.insert(schlimm, art .. " ist vor den Augen wieder heil") end
		if verschoben() > 0.001 then table.insert(schlimm, art .. " bleibt kaputt") end
	end
	pruefe("Bretter, Gitter, Deckel und Schutt: wackeln, fallen auf den Boden, sind später (wenn keiner hinsieht) wieder heil", #schlimm == 0, table.concat(schlimm, " · "))
end
-- ---------- Der Boss ruft, ein Rudel kommt, einer wird nachgezogen ----------
do
	local schlimm = {}
	welle(30)
	for _, raum in ZK.BOSSRAEUME do
		weg()
		M.lauf(0.6, function() weg() ZZ.zmOffen = 0 end)
		local mitte = Weg.irgendwo(raum)
		stelle(mitte + V3.new(0, 2.3, 0))
		Kampf.beiRuf({ wurzel = { Position = mitte + V3.new(0, 4, 0) } }, 1)
		bis(function() return #zombies() > 0 end, 3, stark)
		local z = zombies()[1]
		if not z then table.insert(schlimm, raum .. ": keiner kam") continue end
		local e, d = einstiegBei(z.wurzel.Position)
		if d > 5 or (e.pos - mitte).Magnitude > 125 then table.insert(schlimm, string.format("%s: %.0f vom Einstieg, %.0f vom Boss", raum, d, (e.pos - mitte).Magnitude)) end
	end
	pruefe("Ruft der Boss, kommen sie durch die nächsten Löcher, nicht aus dem Boden um ihn herum", #schlimm == 0, table.concat(schlimm, " · "))
	-- vier auf einmal durch dasselbe Loch: keiner steckt im anderen, alle zählen sofort zur Welle
	weg()
	local e = ZK.EINSTIEGE[1]
	if Zm.herein then
		for _ = 1, 4 do Zm.herein(1, e) end
		local da, eng = {}, 99
		pruefe("Wer noch hinter dem Gitter wartet, zählt schon mit", #Zm.zustand.kommen == 4)
		M.lauf(3, function()
			stark()
			ZZ.zmOffen = 0
			for _, z in zombies() do if not da[z] then da[z] = M.jetzt() end end
		end)
		local zeiten = {}
		for _, t in da do table.insert(zeiten, t) end
		table.sort(zeiten)
		for i = 2, #zeiten do eng = math.min(eng, zeiten[i] - zeiten[i - 1]) end
		pruefe("Vier durch dasselbe Loch kommen nacheinander", #zeiten == 4 and eng > 0.4, string.format("%d, mindestens %.2f s", #zeiten, eng))
	else
		pruefe("Vier durch dasselbe Loch kommen nacheinander", false, "gibt es nicht")
	end
end
fehlerZeigen("Einstiege")
print(if ok then "einstieg: alle " .. n .. " Prüfungen bestanden" else "einstieg: FEHLER")
if not ok then error("einstieg: nicht alle Prüfungen bestanden", 0) end
