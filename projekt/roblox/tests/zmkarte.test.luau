-- ===== Karte „Sperrwerk“ (nur Zombies) =====
print("== Karte Sperrwerk ==")
local V3, CFrame = M.Vector3, M.CFrame
local ZK, Weg, ZBau, ZR = holen("shared/ZmKarte"), holen("server/ZmWege"), holen("server/ZmBau"), holen("server/ZmRaeume")
local karteModell: any = nil
M.karte = function() return karteModell end
local function zahl(t: any): number local s = 0; for _ in t do s += 1 end; return s end

-- ---------- 1) Daten ----------
do
	local ebenen, start = {}, 0
	for id, r in ZK.RAEUME do
		ebenen[r.ebene] = (ebenen[r.ebene] or 0) + 1
		if r.start then start += 1 end
	end
	pruefe("Mindestens 50 Räume, auf jeder Ebene viele", zahl(ZK.RAEUME) >= 50 and ebenen[-1] >= 10 and ebenen[0] >= 15 and ebenen[1] >= 15 and ebenen[2] >= 6, zahl(ZK.RAEUME) .. " Räume: Keller " .. ebenen[-1] .. ", Erdgeschoss " .. ebenen[0] .. ", Obergeschoss " .. ebenen[1] .. ", Dach " .. ebenen[2])
	pruefe("Der Anfang ist klein: 2 bis 3 Räume", start >= 2 and start <= 3, start)
	local billig, teuer = math.huge, 0
	for _, t in ZK.TUEREN do billig, teuer = math.min(billig, t.preis), math.max(teuer, t.preis) end
	pruefe("Mindestens 15 Durchgänge zu kaufen, 750 bis 2.000", #ZK.TUEREN >= 15 and billig == 750 and teuer == 2000, #ZK.TUEREN)
end

-- ---------- 2) Aufbau ----------
local t0 = os.clock()
karteModell = M.inst("Model", "Karte")
karteModell:SetAttribute("Ebenen", true)
karteModell:SetAttribute("Breite", ZK.B)
karteModell:SetAttribute("Tiefe", ZK.T)
local bau = ZBau.bauen(karteModell)
karteModell.Parent = workspace
print(string.format("  Aufbau in der Nachbildung: %.2f s", os.clock() - t0))
do
	local teile, feste, lampen = 0, 0, 0
	for _, t in karteModell:GetDescendants() do
		if t:IsA("BasePart") then
			teile += 1
			if t.CanCollide then feste += 1 end
		elseif t:IsA("PointLight") then lampen += 1 end
	end
	print("  Teile " .. teile .. ", davon fest " .. feste .. ", Lampen " .. lampen .. ", Möbel " .. ZR.gestellt)
	pruefe("Kein Möbelstück steht vor einer Tür, einem Einstieg oder einem Kaufplatz", #ZR.verworfen == 0, table.concat(ZR.verworfen, "\n      "))
	pruefe("Jede Tür ist gebaut", zahl(bau.tueren) == #ZK.TUEREN)
end
fehlerZeigen("Aufbau")

-- ---------- 3) Räume: Größe, freie Fläche ----------
do
	local s = 0
	local zeile = {}
	for id, r in ZK.RAEUME do
		local f = Weg.frei(id)
		s += f
		table.insert(zeile, string.format("%s %d", r.n, f))
	end
	table.sort(zeile)
	print("  freie Fläche (Studs²): " .. table.concat(zeile, ", "))
	print("  zusammen " .. math.floor(Weg.frei()))
	-- Alles, was frei ist, hängt zusammen: Sonst säße jemand hinter Kisten fest
	local schlecht = {}
	for id, f in Weg.innen.flaechen() do
		local g = Weg.innen.netz(f)
		local frei = 0
		local kand = 0
		for iz = 0, f.nz - 1 do
			for ix = 0, f.nx - 1 do
				local x, z = f.x0 + (ix + 0.5) * 1.5, f.z0 + (iz + 0.5) * 1.5
				local zu = false
				for _, h in g.hind do if x > h[1] and x < h[2] and z > h[3] and z < h[4] then zu = true break end end
				if not zu then kand += 1 end
			end
		end
		if kand ~= g.frei then table.insert(schlecht, id .. " " .. (kand - g.frei) .. " Felder abgeschnitten") end
	end
	pruefe("In keinem Raum gibt es abgeschnittene Ecken", #schlecht == 0, table.concat(schlecht, ", "))
end

-- ---------- 4) Räume, Türen und Treppen als Netz ----------
-- Gegenprobe steht jeweils daneben: Dieselbe Frage an einen verschlechterten Plan muss „nein“ ergeben
type Kante = { id: string, a: string, b: string }
local kanten: { Kante } = {}
for _, l in { ZK.TUEREN, ZK.DURCHGAENGE } do for _, t in l do table.insert(kanten, { id = t.id, a = t.a, b = t.b }) end end
local function erreicht(ohne: { [string]: boolean }): { [string]: boolean }
	local da: { [string]: boolean } = {}
	for id, r in ZK.RAEUME do if r.start then da[id] = true end end
	local neu = true
	while neu do
		neu = false
		for _, k in kanten do
			if not ohne[k.id] and (da[k.a] ~= da[k.b]) then da[k.a], da[k.b], neu = true, true, true end
		end
	end
	return da
end
local function fehlt(ohne: { [string]: boolean }): { string }
	local da, l = erreicht(ohne), {}
	for id in ZK.RAEUME do if not da[id] then table.insert(l, id) end end
	for id in ZK.TREPPEN do if not da[id] then table.insert(l, id) end end
	return l
end
-- Türen, ohne die irgendein Raum nicht mehr zu erreichen wäre: Dahinter säße man in einer Sackgasse
local function sackgassen(ohne: { [string]: boolean }): { string }
	local vorher = #fehlt(ohne)
	local l = {}
	for _, k in kanten do
		if ohne[k.id] then continue end
		local o = table.clone(ohne)
		o[k.id] = true
		if #fehlt(o) > vorher then table.insert(l, k.id) end
	end
	return l
end
do
	pruefe("Jeder Raum und jede Treppe ist nach dem Kauf der Türen zu erreichen", #fehlt({}) == 0, table.concat(fehlt({}), ", "))
	local l = fehlt({ kino = true, schlafk = true })
	pruefe("Gegenprobe: ohne die zwei Zugänge zum Kino fehlt genau das", #l == 1 and l[1] == "kino", table.concat(l, ", "))
	local s = sackgassen({})
	pruefe("Kein Raum ohne zweiten Ausgang: Nimmt man irgendeine einzelne Tür weg, bleibt alles erreichbar", #s == 0, table.concat(s, ", "))
	local g = sackgassen({ schlafk = true })
	pruefe("Gegenprobe: ohne den Schutt Kino–Schlafsaal wären beide Sackgassen", #g == 2, table.concat(g, ", "))
	local zahlen: { [string]: number } = {}
	for _, k in kanten do zahlen[k.a] = (zahlen[k.a] or 0) + 1; zahlen[k.b] = (zahlen[k.b] or 0) + 1 end
	local wenig = {}
	for id in ZK.RAEUME do if (zahlen[id] or 0) < 2 then table.insert(wenig, id) end end
	pruefe("Jeder Raum hat mindestens zwei Öffnungen", #wenig == 0, table.concat(wenig, ", "))
	-- Schon am Anfang hat man die Wahl
	local anfang = 0
	local offen: { [string]: boolean } = {}
	for _, t in ZK.TUEREN do offen[t.id] = true end
	local da = erreicht(offen)
	for _, t in ZK.TUEREN do if da[t.a] ~= da[t.b] then anfang += 1 end end
	pruefe("Aus dem Anfang führen mindestens vier Türen hinaus", anfang >= 4, anfang)
	local klein = {}
	for id, r in ZK.RAEUME do if id ~= "galerie" and math.min(r.x1 - r.x0, r.z1 - r.z0) < 24 then table.insert(klein, id) end end
	pruefe("Jeder Raum ist in beide Richtungen mindestens 24 Studs weit (Platz zum Kreiseziehen; nur die Galerie ist ein offener Gang über der Gießerei)", #klein == 0, table.concat(klein, ", "))
end
do
	-- Keine Tür führt ins Nichts: Auf beiden Seiten steht man auf dem Boden des Raums, der dort versprochen ist
	local function schlechte(schieb: number): { string }
		local l = {}
		for _, liste in { ZK.TUEREN, ZK.DURCHGAENGE } do
			for _, t in liste do
				for _, s in { -1, 1 } do
					local d = if t.quer then V3.new(s * 4, 0, 0) else V3.new(0, 0, s * 4)
					local p = t.pos + d + V3.new(0, schieb + 1, 0)
					local f = Weg.flaecheVon(p)
					local id = f and f.id
					if (id ~= t.a and id ~= t.b) or not Weg.freierPlatz(p, nil, 1.5) then table.insert(l, t.id .. (if s < 0 then "-" else "+")) end
				end
			end
		end
		return l
	end
	local l = schlechte(0)
	pruefe("Keine Tür führt ins Nichts: beide Seiten sind begehbar und gehören zu den versprochenen Räumen", #l == 0, table.concat(l, ", "))
	pruefe("Gegenprobe: ein Stockwerk höher gemessen fielen viele durch", #schlechte(18) > 30, #schlechte(18))
	local ohne = {}
	for _, t in ZK.TUEREN do
		local m = bau.tueren[t.id]
		if not m or m:GetAttribute("Preis") ~= t.preis or not ZK.RAEUME[t.nach] or #ZK.RAEUME[t.nach].n < 3 then table.insert(ohne, t.id) end
	end
	pruefe("Jede Tür trägt Preis und den Namen des Raums dahinter", #ohne == 0, table.concat(ohne, ", "))
end
karteModell:Destroy()
Weg.aus()

-- ---------- 5) Der echte Server ----------
M.studio = true
workspace:SetAttribute("PauseStart", 2)
workspace:SetAttribute("TestModus", "zm")
local Sp = game:GetService("Players")
local stand: { [any]: any } = {}
do
	local alt = M.meta.METH.FireClient
	M.meta.METH.FireClient = function(self, sp, a, b, ...)
		if self.Name == "Stand" then stand[sp] = a end
		return alt(self, sp, a, b, ...)
	end
end
local ZZ: any
do
	local Zm0 = holen("server/Zombies")
	local alt = Zm0.einrichten
	Zm0.einrichten = function(o: any) ZZ = o.Z return alt(o) end
end
skript("server/Main", sv)
local Kampf, Karten, Zm, W, Bosse = geladen["server/Kampf"], geladen["server/Karten"], holen("server/Zombies"), holen("server/Wellen"), holen("server/Bosse")
local Netz = holen("shared/Netz")
M.karte = function() return Karten.ordner end
local ich = M.spieler("Ich", 1, true)
Sp.PlayerAdded:Fire(ich)
local function k1(): any return Kampf.von(ich) end
do
	local t = M.jetzt()
	while not (stand[ich] and stand[ich].phase == "spiel" and k1() and k1().wurzel) and M.jetzt() < t + 90 do M.lauf(0.3) end
	while not Zm.zustand.werte and M.jetzt() < t + 120 do M.lauf(0.3) end
end
fehlerZeigen("Start des Servers")
-- Was Teil „Kaufen“ aufstellt (Automaten, Kiste, Pfosten der Schnellbahn, Schaltpulte), kennt auch das Wegenetz: Sonst liefe ein Zombie dagegen und bliebe hängen
do
	local o = Karten.ordner and Karten.ordner:FindFirstChild("ZmMoebel")
	local n2, falsch = 0, {}
	for _, t in if o then o:GetDescendants() else {} do
		if not t:IsA("BasePart") or not t.CanCollide then continue end
		local p = t.Position
		local boden = Weg.bodenBei(p)
		if p.Y - t.Size.Y / 2 > boden + 4.5 or p.Y + t.Size.Y / 2 < boden + 1.2 then continue end
		n2 += 1
		local r = Weg.raumVon(p)
		for _, f in Weg.innen.flaechen() do
			if f.id == r then
				local drin = false
				for _, h in Weg.innen.netz(f).hind do if p.X > h[1] and p.X < h[2] and p.Z > h[3] and p.Z < h[4] then drin = true break end end
				if not drin then table.insert(falsch, string.format("%s %s bei %.0f/%.0f", tostring(r), t.Parent.Name, p.X, p.Z)) end
			end
		end
	end
	pruefe("Alles Feste zum Kaufen steht auch im Wegenetz", n2 > 60 and #falsch == 0, n2 .. " Teile, " .. #falsch .. " fehlen: " .. table.concat(falsch, ", ", 1, math.min(6, #falsch)))
end
local function leer() for _, z in table.clone(Kampf.liste) do if z.zombie then Kampf.entfernen(z) end end table.clear(Zm.zustand.bosse) end
-- Wellen anhalten: Es kommen nur eigene Zombies, und das Match endet nicht
local function halt()
	Zm.zustand.laeuft, Zm.zustand.werte.zugleich, Zm.zustand.bossOffen, ZZ.zmOffen = true, 0, {}, 5
	Zm.zustand.akkus = 3
	Kampf.aktiv(ich)
end
local function heil()
	local k = k1()
	if k.lebt then k.hp = k.maxHp; k.hum.Health = k.maxHp end
end
local HOCH = V3.new(0, 2.4, 0)
local function stelle(p: any) Kampf.versetzen(k1(), p + HOCH) end
local function warte(sek: number) local bis = M.jetzt() + sek while M.jetzt() < bis do halt() M.lauf(0.2) end end
leer() halt()
do
	local r = Weg.raumVon(k1().wurzel.Position)
	pruefe("Zombies spielt immer auf dem Sperrwerk, und man beginnt in einem Start-Raum", Karten.ordner:GetAttribute("Bild") == "Sperrwerk" and r ~= nil and ZK.RAEUME[r :: string].start == true, tostring(r))
end

-- ---------- 6) Zu bleibt zu ----------
local offenVorher: { [string]: boolean } = {}
do
	local n = 0
	for id in ZK.RAEUME do if Weg.offen(id) then offenVorher[id] = true; n += 1 end end
	pruefe("Am Anfang sind genau die Start-Räume offen", n == 3 and offenVorher.halle and offenVorher.umkl and offenVorher.pforte, n)
	local start = Weg.irgendwo("halle")
	local durch = {}
	for id in ZK.RAEUME do if not offenVorher[id] and (Weg.weg(start, Weg.irgendwo(id)) ~= nil or Weg.entfernung(start, Weg.irgendwo(id)) < 1e6) then table.insert(durch, id) end end
	pruefe("In keinen zugesperrten Raum gibt es einen Weg", #durch == 0, table.concat(durch, ", "))
end
-- Strahlen durch jede Tür: zu = alle prallen ab, offen = alle gehen durch
local function strahlen(id: string): (number, number)
	local t = ZK.TUER[id]
	local frei, alle = 0, 0
	for _, q in { -0.46, -0.3, -0.1, 0.1, 0.3, 0.46 } do
		for _, y in { 0.6, 2.4, 4.5, 7, 9.4 } do
			local seit = q * (t.breite - 1.6)
			local d = if t.quer then V3.new(3.2, 0, 0) else V3.new(0, 0, 3.2)
			local o = t.pos + V3.new(0, y, 0) + (if t.quer then V3.new(0, 0, seit) else V3.new(seit, 0, 0))
			alle += 1
			if not workspace:Raycast(o - d, d * 2, Karten.strahlKarte()) then frei += 1 end
		end
	end
	return frei, alle
end
-- Mit Lauftempo geradewegs durch die Tür (ein Schummler, dessen Rechner die Tür nicht kennt). Wo steht er am Ende?
local function durchlaufen(id: string): string?
	local t = ZK.TUER[id]
	local s = if Weg.flaecheVon(t.pos + (if t.quer then V3.new(-4, 1, 0) else V3.new(0, 1, -4))).id == t.a then 1 else -1
	local d = if t.quer then V3.new(s, 0, 0) else V3.new(0, 0, s)
	stelle(t.pos - d * 6)
	warte(1.4)
	for i = 1, 24 do
		local k = k1()
		k.wurzel.CFrame += d * 0.5
		k.wurzel.AssemblyLinearVelocity = d * 14
		M.lauf(0.036)
	end
	k1().wurzel.AssemblyLinearVelocity = V3.new()
	warte(0.8)
	local f = Weg.flaecheVon(k1().wurzel.Position)
	return f and f.id
end
do
	local undicht = {}
	for _, t in ZK.TUEREN do local frei = strahlen(t.id) if frei > 0 then table.insert(undicht, t.id .. " " .. frei) end end
	pruefe("Durch keine geschlossene Tür geht ein Schuss oder ein Blick", #undicht == 0, table.concat(undicht, ", "))
	Kampf.SCHUTZ.zaehler.mauer = 0
	local a, b = durchlaufen("kantine"), durchlaufen("werk")
	pruefe("Wer durch eine geschlossene Tür läuft, wird zurückgestellt", a == "halle" and b == "halle", tostring(a) .. ", " .. tostring(b))
end
do
	-- Zombies in zugesperrten Räumen kommen nicht heraus
	local start = Weg.irgendwo("halle")
	stelle(start)
	Zm.NACHZUG.weit, Zm.NACHZUG.fest = 1e9, 1e9
	local l = {}
	for _, id in { "kantine", "giess", "band", "werk", "training", "vorrat", "lager", "kuehl" } do
		for _ = 1, 3 do
			local p = Weg.irgendwo(id)
			local z = Zm.dazu(1, p + V3.new(0, 3.4, 0))
			z.tempo = 13
			table.insert(l, { z = z, id = id })
		end
	end
	local t = M.jetzt()
	while M.jetzt() < t + 25 do halt() heil() M.lauf(0.25) end
	local raus = {}
	for _, x in l do
		local r = x.z.wurzel and Weg.raumVon(x.z.wurzel.Position)
		if r and offenVorher[r] then table.insert(raus, x.id .. " > " .. r) end
	end
	pruefe("Zu bleibt zu: Zombies aus acht zugesperrten Räumen kommen in 25 s nicht zu den Spielern", #raus == 0, table.concat(raus, ", "))
	leer()
end

-- ---------- 7) Einstieg nur in offenen Räumen und nie vor den Augen ----------
local function einstiege(anzahl: number): (number, number, number, { [string]: boolean })
	local zu, nah, blick, raeume = 0, 0, 0, {} :: { [string]: boolean }
	local offene = Weg.offene()
	for i = 1, anzahl do
		stelle(Weg.irgendwo(offene[(i % #offene) + 1]))
		local k = k1()
		k.wurzel.CFrame = CFrame.new(k.wurzel.Position) * CFrame.Angles(0, i * 2.4, 0)
		local p = Zm.einstieg()
		local r = Weg.raumVon(p)
		raeume[r or "?"] = true
		if not r or not Weg.offen(r) then zu += 1 end
		local v = p - k.wurzel.Position
		if v.Magnitude < 14 then nah += 1 end
		if Zm.gesehen(p - V3.new(0, 3.4, 0)) and v.Magnitude < 40 then blick += 1 end
	end
	return zu, nah, blick, raeume
end
do
	local zu, nah, blick, raeume = einstiege(150)
	pruefe("Zombies steigen nur in offenen Räumen ein (drei offen)", zu == 0, zu .. " von 150, in " .. zahl(raeume) .. " Räumen")
	local falsch = 0
	for _ = 1, 40 do local b = Weg.bossort({ k1().wurzel.Position }, 3.4) if not b or not Weg.offen(Weg.raumVon(b) or "") then falsch += 1 end end
	pruefe("Auch Bosse erscheinen nur in offenen Räumen", falsch == 0, falsch)
	pruefe("… nie dichter als 14 Studs und nie im Blick eines Spielers unter 40 Studs", nah == 0 and blick == 0, nah .. " zu nah, " .. blick .. " im Blick")
end

-- ---------- 8) Türen kaufen: der Reihe nach wird alles erreichbar ----------
do
	local start = Weg.irgendwo("halle")
	local fehler, schritte = {}, 0
	while true do
		local wahl: any = nil
		for _, t in ZK.TUEREN do if not Weg.istOffen(t.id) and (Weg.offen(t.von) ~= Weg.offen(t.nach)) and (not wahl or t.preis < wahl.preis) then wahl = t end end
		if not wahl then break end
		schritte += 1
		ZBau.oeffnen(wahl.id)
		local r = if Weg.entfernung(start, Weg.irgendwo(wahl.nach)) < 1e6 then wahl.von else wahl.nach
		for _, id in { wahl.von, wahl.nach } do
			if not Weg.offen(id) or Weg.entfernung(start, Weg.irgendwo(id)) > 1e6 then table.insert(fehler, wahl.id .. ":" .. id .. ":" .. r) end
		end
	end
	local zu = {}
	for id in ZK.RAEUME do if not Weg.offen(id) then table.insert(zu, id) end end
	pruefe("Kauft man immer die billigste Tür am offenen Teil, geht nach und nach die ganze Karte auf", #fehler == 0 and #zu == 0, schritte .. " Käufe; " .. table.concat(fehler, ", ") .. table.concat(zu, ", "))
	for _, t in ZK.TUEREN do ZBau.oeffnen(t.id) end
	warte(1.5)
	local eng = {}
	for _, t in ZK.TUEREN do local frei, alle = strahlen(t.id) if frei < alle then table.insert(eng, t.id .. " " .. frei .. "/" .. alle) end end
	pruefe("Gegenprobe: Gekaufte Türen sind ganz offen", #eng == 0, table.concat(eng, ", "))
	Kampf.SCHUTZ.zaehler.zurueck = 0
	local a, b = durchlaufen("kantine"), durchlaufen("werk")
	pruefe("Gegenprobe: Durch die offene Tür läuft man ungestört", a == "kantine" and b == "werk" and Kampf.SCHUTZ.zaehler.zurueck == 0, tostring(a) .. ", " .. tostring(b) .. ", " .. Kampf.SCHUTZ.zaehler.zurueck .. " zurückgestellt")
	local z, nah, blick, raeume = einstiege(400)
	pruefe("Alles offen: Zombies steigen überall ein, nie zu nah und nie im Blick", z == 0 and nah == 0 and blick == 0 and zahl(raeume) >= 30, zahl(raeume) .. " Räume, " .. nah .. " zu nah, " .. blick .. " im Blick")
end

-- ---------- 9) Schummel-Schutz auf mehreren Ebenen ----------
do
	local k = k1()
	local z = Kampf.SCHUTZ.zaehler
	-- mit Lauftempo zu Fuß durch das ganze Haus: vom Dach in den Keller und zurück, dabei darf nichts anschlagen
	local function laufen(ziel: any, tempo: number, sek: number): boolean
		local bis = M.jetzt() + sek
		while M.jetzt() < bis do
			local p = k1().wurzel.Position
			local fuss = p - HOCH
			if (V3.new(ziel.X, 0, ziel.Z) - V3.new(p.X, 0, p.Z)).Magnitude < 3 and math.abs(fuss.Y - ziel.Y) < 3 then return true end
			local r = Weg.weg(p, ziel)
			if not r then return false end
			local f = V3.new(r.X - p.X, 0, r.Z - p.Z)
			if f.Magnitude < 0.01 then return false end
			local d = f.Unit * math.min(tempo * 0.05, f.Magnitude)
			local q = fuss + d
			local boden = Weg.bodenBei(q + V3.new(0, 1, 0))
			k1().wurzel.CFrame = CFrame.new(q.X, boden + 2.4, q.Z)
			k1().wurzel.AssemblyLinearVelocity = f.Unit * tempo
			halt()
			M.lauf(0.05)
		end
		return false
	end
	stelle(Weg.irgendwo("dachw"))
	warte(1)
	z.mauer, z.tempo, z.flug, z.zurueck = 0, 0, 0, 0
	local an = {}
	for _, id in { "kuehl", "halle", "leit", "dacho", "tunnel", "hof" } do table.insert(an, tostring(laufen(Weg.irgendwo(id), 15, 90))) end
	pruefe("Wer zu Fuß über alle Treppen läuft, wird nie zurückgestellt", not table.find(an, "false") and z.zurueck == 0 and z.flug == 0, table.concat(an, " ") .. "; zurück " .. z.zurueck .. ", Flug " .. z.flug .. ", Mauer " .. z.mauer .. ", Tempo " .. z.tempo)
	-- durch die Decke: Obergeschoss > Erdgeschoss und umgekehrt, ganz langsam (kein Tempo-Verstoß)
	local function senkrecht(raum: string, dy: number): (string?, string?)
		stelle(Weg.irgendwo(raum))
		warte(1.4)
		for i = 1, 60 do
			k1().wurzel.CFrame += V3.new(0, dy / 60, 0)
			k1().wurzel.AssemblyLinearVelocity = V3.new()
			M.lauf(0.036)
		end
		warte(1)
		return Weg.raumVon(k1().wurzel.Position), nil
	end
	local a, b, c = senkrecht("buero", -18), senkrecht("lager", 18), senkrecht("lager", -18)
	pruefe("Durch Decke oder Boden in ein anderes Stockwerk: geht nicht", a == "buero" and b == "lager" and c == "lager", tostring(a) .. ", " .. tostring(b) .. ", " .. tostring(c))
	-- schweben im Obergeschoss
	stelle(Weg.irgendwo("training"))
	warte(1)
	z.flug = 0
	local p = k1().wurzel.Position
	local t = M.jetzt()
	while M.jetzt() < t + 9 do
		k1().wurzel.CFrame = CFrame.new(p + V3.new(math.sin(M.jetzt()) * 2, 9, 0))
		k1().wurzel.AssemblyLinearVelocity = V3.new()
		M.lauf(0.05)
	end
	pruefe("Schweben fällt auch im Obergeschoss auf", z.flug > 0, z.flug)
	k = k1()
end

-- ---------- 10) Kein Hieb, kein Schuss und keine Explosion durch Decke und Boden ----------
do
	-- Stellen, an denen zwei Stockwerke übereinanderliegen
	local paare = {}
	for id, r in ZK.RAEUME do
		if r.ebene == 2 or #paare >= 200 then continue end
		for _ = 1, 6 do
			local p = Weg.irgendwo(id)
			local q = Weg.freierPlatz(p + V3.new(0, 19, 0), nil, 1)
			if q and q.Y > p.Y + 10 and (id ~= "giess" or p.Z > -33) then table.insert(paare, { p, q }) end
		end
	end
	local s, g = 0, 0
	for _, x in paare do
		for _, h in { 1.5, 4 } do
			if Kampf.sicht(x[1] + V3.new(0, h, 0), x[2] + V3.new(0, 2, 0)) or Kampf.sicht(x[2] + V3.new(0, 2, 0), x[1] + V3.new(0, h, 0)) then s += 1 end
			if not Kampf.gedeckt(x[1] + V3.new(0, h, 0), x[2] - x[1] + V3.new(0, 2 - h, 0)) then g += 1 end
		end
	end
	pruefe("Durch keine Decke sieht oder trifft man (" .. #paare .. " Stellen, hinauf und hinunter)", #paare > 60 and s == 0 and g == 0, s .. " Blicke, " .. g .. " Treffer")
	-- Der Spieler steht oben, darunter tobt alles
	local oben, unten = nil, nil
	for i = 1, 400 do
		local p = Weg.irgendwo(if i % 2 == 0 then "band" else "pforte", 3.4)
		local q = p and Weg.freierPlatz(p + V3.new(0, 19, 0), nil, 1)
		if q and Weg.raumVon(q) == "training" and Weg.freierPlatz(q + V3.new(8, 0, 0), nil, 0.8) and Kampf.sicht(q + HOCH, q + V3.new(8, 2.4, 0)) then unten, oben = p, q break end
	end
	stelle(oben)
	warte(1)
	local function verlust(p: any, art: any, sek: number): number
		leer()
		local z = Zm.dazu(art, p + V3.new(0, 3.4, 0))
		local weg = 0
		local t = M.jetzt()
		while M.jetzt() < t + sek do
			halt()
			if z.lebt and z.wurzel then z.wurzel.CFrame = CFrame.new(p + V3.new(0, 3, 0)) end
			local vor = k1().hp
			M.lauf(0.1)
			weg += math.max(0, vor - k1().hp)
			k1().schutzBis = 0
			heil()
			if not k1().lebt then break end
		end
		leer()
		return weg
	end
	local a, b = verlust(unten, 1, 5), verlust(oben + V3.new(3, 0, 0), 1, 5)
	pruefe("Ein Zombie ein Stockwerk tiefer schlägt nicht durch die Decke (Gegenprobe: daneben schon)", a == 0 and b > 0, string.format("%.0f, daneben %.0f", a, b))
	local function knall(p: any): number
		k1().schutzBis = 0
		heil()
		local vor = k1().hp
		local z = Zm.dazu(1, unten + V3.new(0, 3.4, 0))
		Kampf.explosion(p, 24, 40, z)
		local n = vor - k1().hp
		heil() leer()
		return n
	end
	a, b = knall(k1().wurzel.Position - V3.new(0, 5.5, 0)), knall(k1().wurzel.Position + V3.new(5, 0, 0))
	pruefe("Eine Explosion unter dem Boden trifft oben niemanden (Gegenprobe: daneben schon)", a == 0 and b > 0, string.format("%.0f, daneben %.0f", a, b))
	-- gemeldeter Schuss des Spielers auf einen Zombie im anderen Stockwerk
	local function schuss(p: any): number
		leer()
		stelle(oben)
		warte(1.2)
		local z = Zm.dazu(1, p + V3.new(0, 3.4, 0))
		M.lauf(1.2)
		if not z.wurzel then return -1 end
		z.wurzel.CFrame = CFrame.new(p + V3.new(0, 2.4, 0))
		z.schutzBis = 0
		local k = k1()
		k.schutzBis = 0
		local v = z.wurzel.Position - k.wurzel.Position
		k.wurzel.CFrame = CFrame.lookAt(k.wurzel.Position, k.wurzel.Position + V3.new(v.X + 0.01, 0, v.Z))
		local vor = z.hp
		k.ammo = k.werte.mag
		Netz.holen("Schuss").OnServerEvent:Fire(ich, { { pos = z.wurzel.Position, teil = z.figur:FindFirstChild("Rumpf") or z.wurzel } }, k.wi)
		return vor - z.hp
	end
	a, b = schuss(unten), schuss(oben + V3.new(8, 0, 0))
	pruefe("Ein gemeldeter Schuss durch den Boden zählt nicht (Gegenprobe: daneben schon)", a == 0 and b > 0, string.format("%.0f, daneben %.0f", a, b))
	leer()
	fehlerZeigen("Treffer durch Decken")
end

-- ---------- 10b) Oben auf Tischen, Bändern, Maschinen und dem Boxring ist niemand sicher ----------
-- (vor dem 26.12. ging der Hieb an 19 von 70 solchen Stellen auch nach 40 Sekunden ins Leere)
do
	local orte = {}
	local strahl = Karten.strahlKarte()
	for _, t in Karten.ordner:GetDescendants() do
		if not t:IsA("BasePart") or not t.CanCollide then continue end
		if t.Name ~= "Moebel" and not t:FindFirstAncestor("ZmMoebel") then continue end
		local p = t.Position
		local boden = Weg.bodenBei(p)
		local tr = workspace:Raycast(p + V3.new(0, t.Size.Y / 2 + 3, 0), V3.new(0, -(t.Size.Y / 2 + 6), 0), strahl)
		if not tr then continue end
		local h = tr.Position.Y - boden
		if h < 1.2 or h > 14 then continue end
		if workspace:Raycast(tr.Position + V3.new(0, 0.1, 0), V3.new(0, 5, 0), strahl) then continue end
		-- steht dort eine Säule (Schleuder im Prüfstand), kann niemand darin stehen: Ein Strahl, der in ihr beginnt, merkt das nicht
		local drin = false
		for _, r in { V3.new(1.5, 0, 0), V3.new(-1.5, 0, 0), V3.new(0, 0, 1.5), V3.new(0, 0, -1.5) } do
			if workspace:Raycast(tr.Position + V3.new(0, 2.5, 0) + r, r * -1, strahl) then drin = true end
		end
		if drin then continue end
		local neu = true
		for _, o in orte do if (o.p - tr.Position).Magnitude < 5 then neu = false break end end
		if neu then table.insert(orte, { p = tr.Position, h = h, n = t.Name .. "/" .. tostring(t.Parent and t.Parent.Name), r = Weg.raumVon(tr.Position) }) end
	end
	for i = #orte, 2, -1 do local j = math.random(i) orte[i], orte[j] = orte[j], orte[i] end
	local n, schlecht = 0, {}
	for _, o in orte do
		if n >= (if ALLE_ZIELE then 150 else 40) then break end
		if not o.r then continue end
		n += 1
		leer() halt() heil()
		local k = k1()
		if not k.lebt then warte(3) k = k1() end
		stelle(o.p) k.maxHp, k.hp = 1e6, 1e6 k.schutzBis = 0 k.schutzFest = 0
		for _ = 1, 3 do local z = Zm.dazu(1, Weg.irgendwo(o.r) + V3.new(0, 3.4, 0)) z.hieb = 5 z.tempo = 13 end
		local t, weg = M.jetzt(), 0
		while M.jetzt() < t + 40 and k.hp >= 1e6 do
			halt() M.lauf(0.25)
			k.stillSek = 0
			k.wurzel.AssemblyLinearVelocity = V3.new()
			if (k.wurzel.Position - o.p - HOCH).Magnitude > 2 then stelle(o.p) weg += 1 end
		end
		if weg > 20 then
			n -= 1 -- dort kann niemand stehen bleiben: Er wird zurückgestellt
		elseif k.hp >= 1e6 then
			local d = 1e9 for _, z in Kampf.liste do if z.zombie and z.wurzel then d = math.min(d, (z.wurzel.Position - k.wurzel.Position).Magnitude) end end
			table.insert(schlecht, string.format("%s %s h%.1f bei %.0f/%.0f/%.0f, nächster %.0f, versetzt %d", o.r, o.n, o.h, o.p.X, o.p.Y, o.p.Z, d, weg))
		end
	end
	leer()
	k1().maxHp, k1().hp = 120, 120
	pruefe("Wer auf etwas Hohem steht, wird trotzdem erreicht (" .. #orte .. " Stellen, " .. n .. " ausgelost)", #orte > 100 and n >= 40 and #schlecht == 0, table.concat(schlecht, " | "))
	fehlerZeigen("Oben auf Möbeln")
end

-- ---------- 11) Zombies finden den Spieler – von jedem Einstieg und aus jedem Raum, auf jeder Ebene ----------
Zm.NACHZUG.weit, Zm.NACHZUG.fest = 1e9, 1e9 -- keine Hilfe durch das Nachziehen
do
	local ziele = if ALLE_ZIELE then { "kuehl", "bahn", "heiz", "teile", "halle", "lade", "hof", "kohle", "leit", "archiv", "galerie", "funk", "lack", "dachw", "dacho" } else { "kuehl", "lade", "archiv", "dachw" }
	for _, id in ziele do
		leer()
		local p = Weg.irgendwo(id)
		stelle(p)
		halt()
		local l = {}
		local function dazu(ort: any, raum: string)
			local z = Zm.dazu(1, ort + V3.new(0, 3.4, 0))
			z.tempo = 13
			table.insert(l, { z = z, raum = raum, fest = 0 })
		end
		for _, e in ZK.EINSTIEGE do dazu(e.pos, e.raum) end
		for r in ZK.RAEUME do dazu(Weg.irgendwo(r), r) end
		local t = M.jetzt()
		local da = 0
		while M.jetzt() < t + 150 and da < #l do
			M.lauf(0.25)
			halt() heil()
			local k = k1()
			k.schutzBis = M.jetzt() + 5
			k.wurzel.AssemblyLinearVelocity = V3.new()
			if (k.wurzel.Position - p).Magnitude > 4 then stelle(p) end
			for _, x in l do
				if x.da or not x.z.wurzel then continue end
				local q = x.z.wurzel.Position
				if (q - k.wurzel.Position).Magnitude < 8 then
					x.da = M.jetzt() - t
					da += 1
				else
					if not x.p or (q - x.p).Magnitude > 2 then x.p, x.t = q, M.jetzt() end
					x.fest = math.max(x.fest, M.jetzt() - x.t)
				end
			end
		end
		local lang, fest, nicht = 0, 0, {}
		for _, x in l do
			lang, fest = math.max(lang, x.da or 0), math.max(fest, x.fest)
			if not x.da then local q = x.z.wurzel and x.z.wurzel.Position table.insert(nicht, x.raum .. (if q then string.format(" (%.0f/%.0f/%.0f)", q.X, q.Y, q.Z) else " weg")) end
		end
		pruefe(string.format("Ziel %s (Ebene %d): alle %d Zombies kommen an, keiner hängt länger als 4 s", ZK.RAEUME[id].n, ZK.RAEUME[id].ebene, #l), #nicht == 0 and fest <= 4, string.format("längster Weg %.0f s, längster Halt %.1f s %s", lang, fest, table.concat(nicht, ", ")))
	end
	leer()
	fehlerZeigen("Wege der Zombies")
end

-- ---------- 12) Bosse ----------
do
	local arten = {}
	for id in Bosse.ARTEN do table.insert(arten, id) end
	table.sort(arten)
	local zufall = 0
	for i, id in arten do
		-- Er erscheint in einem Boss-Raum, kommt über die Stockwerke zum Spieler, bleibt auf begehbarem Boden und trifft ihn auch
		local zeilen, gut = {}, true
		-- „labor“ und „buero“ stehen voll: Dort sprang der Haldentitan früher nur im Kreis und griff nie an
		for j, raum in { "kuehl", "halle", "buero", "dachw", "labor" } do
			if not ALLE_ZIELE and (i + j) % 2 == 0 and not (id == "titan" and j >= 3) then continue end
			leer()
			local p = Weg.irgendwo(raum, 3.4) or Weg.irgendwo(raum)
			stelle(p)
			halt()
			local vorher = #Zm.zustand.bosse
			Zm.bossDazu(id)
			local b = Zm.zustand.bosse[vorher + 1]
			local wo = b.wurzel and Weg.raumVon(b.wurzel.Position)
			if not wo or not table.find(ZK.BOSSRAEUME, wo) or not Weg.offen(wo) then gut = false end
			local t, da, schaden, drauss, tief = M.jetzt(), nil :: number?, 0, 0, 0
			while M.jetzt() < t + 70 do
				local vor = k1().hp
				M.lauf(0.25)
				halt()
				local k = k1()
				if k.lebt then schaden += math.max(0, vor - k.hp) end
				k.schutzBis = 0
				heil()
				if not k.lebt then
					-- mit einem Schlag erledigt (die späten Bosse schaffen das ohne Panzerung): zählt als Treffer, wenn er im selben Stockwerk steht
					schaden += vor
					if b.wurzel and k.wurzel and math.abs(b.wurzel.Position.Y - k.wurzel.Position.Y) < 12 then da = da or M.jetzt() - t end
					break
				end
				if (k.wurzel.Position - p).Magnitude > 12 then stelle(p) end
				if not b.wurzel then break end
				local q = b.wurzel.Position
				if not Weg.raumVon(q) then drauss += 1 end
				if q.Y < -19 then tief += 1 end
				if not da and (q - k.wurzel.Position).Magnitude < 24 and math.abs(q.Y - k.wurzel.Position.Y) < 9 then da = M.jetzt() - t end
				if da and schaden > 0 then break end
			end
			-- Der Spieler wechselt zwei Stockwerke weiter: Kommt er nach?
			local weiter = if raum == "dachw" or raum == "buero" then "lade" else "training"
			local nach: number? = nil
			if b.wurzel then
				p = Weg.irgendwo(weiter)
				stelle(p)
				local t2 = M.jetzt()
				while M.jetzt() < t2 + 90 and b.wurzel do -- (der Magnetkoloss ist langsam und braucht für die 300 Studs über die Treppen 45 bis 66 s)
					M.lauf(0.25)
					halt() heil()
					local k = k1()
					k.schutzBis = M.jetzt() + 5
					if (k.wurzel.Position - p).Magnitude > 12 then stelle(p) end
					local q = b.wurzel.Position
					if not Weg.raumVon(q) then drauss += 1 end
					if (q - k.wurzel.Position).Magnitude < 24 and math.abs(q.Y - k.wurzel.Position.Y) < 9 then nach = M.jetzt() - t2 break end
				end
			end
			if not da or not nach or schaden <= 0 or tief > 0 then gut = false end
			zufall += 1
			table.insert(zeilen, string.format("%s>%s %s Schaden %.0f%s", tostring(wo), raum, if da then string.format("%.0f s", da) else "NIE", schaden, (if nach then string.format(", dann %s nach %.0f s", weiter, nach) else ", dann " .. weiter .. " NIE") .. (if drauss + tief > 0 then " draußen " .. drauss .. "/" .. tief else "")))
		end
		pruefe(Bosse.ARTEN[id].n .. ": erscheint in einem offenen Boss-Raum, erreicht den Spieler auf jeder Ebene und trifft ihn", gut, table.concat(zeilen, "; "))
	end
	leer()
	fehlerZeigen("Bosse")
end

-- ---------- Bild: nur die nächsten Lampen, keine Einrichtung hinter Decken ----------
do
	local Lei, ZL, SI = holen("client/Leistung"), holen("client/ZmLicht"), holen("client/ZmSicht")
	local vorher = Lei.stufe
	local zuViele, falsch, weg0, dunkel = {}, {}, 0, {}
	for stufe, darf in { 7, 15, 27 } do
		Lei.stufe = stufe
		for id, r in ZK.RAEUME do
			workspace.CurrentCamera.CFrame = M.CFrame.new(V3.new((r.x0 + r.x1) / 2, r.y + 4.5, (r.z0 + r.z1) / 2))
			ZL.pruefen()
			SI.pruefen(true)
			if ZL.an > darf then table.insert(zuViele, id .. " " .. ZL.an) end
			if ZL.an == 0 then table.insert(dunkel, id) end
			weg0 = math.max(weg0, SI.aus)
			-- im eigenen Raum darf bis 40 Studs weit nichts fehlen
			for _, o in { Karten.ordner, Karten.ordner:FindFirstChild("Zierde") } do
				for _, t in o:GetChildren() do
					if t:IsA("BasePart") and (t.LocalTransparencyModifier or 0) > 0 then
						local p = t.Position
						if p.X > r.x0 and p.X < r.x1 and p.Z > r.z0 and p.Z < r.z1 and p.Y > r.y - 1 and p.Y < r.y + 17 and (p - workspace.CurrentCamera.CFrame.Position).Magnitude < 40 then falsch[id] = t.Name end
					end
				end
			end
		end
	end
	local f = {}
	for id, n in falsch do table.insert(f, id .. " " .. n) end
	pruefe("Lampen: nie mehr als 7 / 15 / 27 zugleich (Niedrig, Mittel, Hoch), in keinem Raum ist es ganz dunkel", #zuViele == 0 and #dunkel == 0, table.concat(zuViele, ", ") .. " " .. table.concat(dunkel, ", "))
	-- Leistung: Was steht höchstens noch da, wenn man in einem Raum steht? Und im Ruhigen kostet das Ausblenden nichts mehr (R-4.15)
	do
		local function sichtbar(): number
			local z = 0
			for _, t in Karten.ordner:GetDescendants() do if t:IsA("BasePart") and t.Transparency < 0.995 and (t.LocalTransparencyModifier or 0) < 0.995 then z += 1 end end
			return z
		end
		local meist, text = {}, {}
		for stufe, n in { "Niedrig", "Mittel", "Hoch" } do
			Lei.stufe = stufe
			meist[stufe] = 0
			for id, r in ZK.RAEUME do
				workspace.CurrentCamera.CFrame = M.CFrame.new(V3.new((r.x0 + r.x1) / 2, r.y + 4.5, (r.z0 + r.z1) / 2))
				SI.pruefen(true)
				local z = sichtbar()
				if z > meist[stufe] then meist[stufe], text[stufe] = z, id end
			end
		end
		pruefe("Sichtbare Teile der Karte: höchstens 5.600 / 7.500 / 9.400 (Niedrig, Mittel, Hoch), egal in welchem Raum", meist[1] <= 5600 and meist[2] <= 7500 and meist[3] <= 9400,
			string.format("%d %s, %d %s, %d %s", meist[1], text[1], meist[2], text[2], meist[3], text[3]))
		local ruft, alt = 0, M.meta.METH.GetDescendants
		M.meta.METH.GetDescendants = function(...) ruft += 1 return alt(...) end
		for _ = 1, 200 do SI.pruefen() ZL.pruefen() end
		M.meta.METH.GetDescendants = alt
		local vor, t = SI.teile, M.inst("Part", "Moebel")
		local r = ZK.RAEUME.bahn
		t.Position, t.Parent = V3.new((r.x0 + r.x1) / 2, r.y + 2, (r.z0 + r.z1) / 2), Karten.ordner
		workspace.CurrentCamera.CFrame = M.CFrame.new(V3.new((ZK.RAEUME.training.x0 + ZK.RAEUME.training.x1) / 2, ZK.RAEUME.training.y + 4.5, 60))
		for _ = 1, 200 do SI.pruefen() end
		local da, weg = SI.teile - vor, t.LocalTransparencyModifier
		t.Parent = nil
		for _ = 1, 20 do SI.pruefen() end
		pruefe("Ausblenden: Steht alles, wird nichts mehr durchgezählt; ein neues Teil kommt dazu und verschwindet, ein entferntes wird vergessen", ruft == 0 and da == 1 and weg == 1 and SI.teile == vor and t.LocalTransparencyModifier == 0,
			string.format("%d-mal gezählt, %d dazu, %s, danach %d", ruft, da, tostring(weg), SI.teile - vor))
		-- Teile gehen in bunter Reihe weg und kommen wieder (Zufallskiste, aufgebrochene Eingänge): Die Liste muss stimmen, nichts darf ausgeblendet hängen bleiben
		do
			SI.pruefen(true)
			local fehler, l = #M.fehler, {}
			for i, t in Karten.ordner:GetDescendants() do if t:IsA("BasePart") and (t.Name == "Zmzier" or t.Name == "Einstieg") and i % 3 == 0 then table.insert(l, { t, t.Parent, (i * 7919) % 1009 }) end end
			table.sort(l, function(x, y) return x[3] < y[3] end)
			local vorher, sicht = SI.teile, 0
			for i, x in l do
				x[1].Parent = nil
				if x[1].LocalTransparencyModifier ~= 0 then sicht += 1 end
				if i % 50 == 0 then SI.pruefen() end
			end
			local dazwischen = SI.teile
			for _, x in l do x[1].Parent = x[2] end
			SI.pruefen(true)
			local aus = 0
			for _, t in Karten.ordner:GetDescendants() do if t:IsA("BasePart") and (t.LocalTransparencyModifier or 0) > 0 then aus += 1 end end
			pruefe("Ausblenden: Hunderte Teile gehen und kommen in bunter Reihe, die Liste stimmt danach", #l > 500 and #M.fehler == fehler and sicht == 0 and dazwischen < vorher and SI.teile == vorher and aus == SI.aus,
				string.format("%d Teile, %d → %d → %d, ausgeblendet %d, gezählt %d, %s", #l, vorher, dazwischen, SI.teile, aus, SI.aus, tostring(M.fehler[fehler + 1]):sub(1, 90)))
		end
	end
	pruefe("Einrichtung anderer Stockwerke wird nicht gezeichnet, die im eigenen Raum immer", weg0 > SI.teile * 0.5 and #f == 0, "höchstens " .. weg0 .. " von " .. SI.teile .. " aus; fehlt: " .. table.concat(f, ", "))
	-- Wände, Böden, Türen und Leuchten bleiben immer da
	local zuviel = {}
	for _, t in Karten.ordner:GetDescendants() do
		if t:IsA("BasePart") and (t.LocalTransparencyModifier or 0) > 0 and not t:FindFirstAncestor("ZmMoebel") and not table.find({ "Moebel", "Kiste", "Zmzier", "Zmwand", "Einstieg", "Sockel", "Rahmen" }, t.Name) then zuviel[t.Name] = true end
	end
	pruefe("Wände, Böden, Türen und Leuchten werden nie ausgeblendet", next(zuviel) == nil, tostring(next(zuviel)))
	-- Wandschmuck ragt nirgends weit in den Raum und ist nicht fest
	local dick, zahl = {}, 0
	for _, t in Karten.ordner:GetDescendants() do
		if t:IsA("BasePart") and t.Name == "Zmwand" then
			zahl += 1
			if t.CanCollide or t.CanQuery then table.insert(dick, "fest") end
			if t.Position.Y - t.Size.Y / 2 < Weg.bodenBei(t.Position) + 11 and math.min(t.Size.X, t.Size.Z) > 0.65 then table.insert(dick, string.format("%.1f/%.1f", t.Size.X, t.Size.Z)) end
		end
	end
	pruefe("Wandschmuck liegt flach an der Wand", zahl > 500 and #dick == 0, zahl .. " Teile " .. table.concat(dick, " ", 1, math.min(5, #dick)))
	Lei.stufe = vorher
	fehlerZeigen("Bild")
end

print(if ok then "✓ zmkarte: " .. n .. " Prüfungen" else "✗ zmkarte")
if not ok then error("zmkarte rot") end
