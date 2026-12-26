-- ===== Nachlese: Funde der unabhängigen Durchsicht vom 26.12. (Spielarten-Zusätze) =====
M.studio = true
workspace:SetAttribute("TestModus", "tdm")
workspace:SetAttribute("PauseStart", 2)
workspace.CurrentCamera.ViewportSize = M.Vector2.new(1280, 720)
local Sp = game:GetService("Players")
local V3 = M.Vector3.new
local Fe, X, T, KP, P = holen("shared/Regelfelder"), holen("shared/RkZusatz"), holen("shared/TdmDaten"), holen("shared/KlPerks"), holen("shared/PerkDaten")
local stand: { [any]: any } = {}
local gesagt: { string } = {}
do
	local alt = M.meta.METH.FireClient
	M.meta.METH.FireClient = function(self: any, sp: any, a: any, b: any, ...)
		if self.Name == "Stand" then stand[sp] = a end
		return alt(self, sp, a, b, ...)
	end
end
skript("server/Main", sv)
local function s(name: string): any return geladen["server/" .. name] end
local Kampf, RKs, Karten, G, Zu, Privat, RM, TM, KM = s("Kampf"), s("Raketen"), s("Karten"), s("Rundenregeln"), s("Zusatz"), s("Privat"), s("Rkmehr"), s("Tdmmehr"), s("Klmehr")
M.karte = function() return Karten.ordner end
local function dazu(name: string, id: number, lokal: boolean): any
	local sp = M.spieler(name, id, lokal)
	Sp.PlayerAdded:Fire(sp)
	return sp
end
local ich = dazu("Eins", 3001, true)
skript("client/Main", cl)
local du = dazu("Zwei", 3002, false)
local Mehr = geladen["client/Mehr"]
do
	local A = geladen["client/Ansage"]
	local alt = A.sagen
	A.sagen = function(t: string, u: string?, ...) table.insert(gesagt, t .. " | " .. (u or "")) return alt(t, u, ...) end
end
local still = true -- niemand kämpft, alle bleiben am Leben
local pause: any = nil
local function ruhe()
	for _, k in Kampf.liste do
		if k.spieler and k.spieler ~= pause then k.stillSek = 0 end
		if still and k.lebt then
			if k.bot then k.stunBis = 1e9 end
			k.hp = math.max(k.hp, 1)
		end
		if k.bot and k.rk then k.rk.kaufAb = 1e9 end
	end
end
local function bis(b: () -> any, hoechstens: number): boolean
	local ende = M.jetzt() + hoechstens
	while not b() do
		if M.jetzt() >= ende then return false end
		M.lauf(0.05, ruhe)
	end
	return true
end
local naechste: any = nil
local altWarten = Privat.warten
local function warteraum(an: boolean)
	Privat.an = an
	Privat.warten = if an then function(): any
		local n = naechste
		naechste = nil
		return n
	end else altWarten
end
local function schluss()
	for _, k in Kampf.liste do Kampf.beiGGSieg(k) break end
	bis(function() return stand[ich].phase == "pause" end, 60)
end
local function runde(modus: string, regeln: any?): boolean
	warteraum(regeln ~= nil)
	if regeln then
		regeln.modus = modus
		naechste = { modus = modus, karte = 2, regeln = regeln }
	else
		workspace:SetAttribute("TestModus", modus)
		for _, w in Privat.welt.Z.wahl do w.modus = modus end
	end
	return bis(function() return stand[ich] and stand[ich].phase == "spiel" and stand[ich].modus == modus end, 40) and (M.lauf(1.2, ruhe) :: any or true)
end
local abgelehnt: { [string]: number } = {}
do
	local alt = M.meta.METH.FireClient
	M.meta.METH.FireClient = function(self: any, sp: any, a: any, ...)
		if self.Name == "Meldung" then abgelehnt[tostring(a)] = (abgelehnt[tostring(a)] or 0) + 1 end
		return alt(self, sp, a, ...)
	end
end
local Aktion = holen("shared/Netz").holen("Aktion").OnServerEvent
local function gegner(k: any): any
	for _, q in Kampf.liste do if q ~= k and (q.team == nil or q.team ~= k.team) then return q end end
	return nil
end
local function schutzWeg()
	bis(function() for _, q in Kampf.liste do if M.jetzt() < q.schutzBis then return false end end return true end, 10)
end

-- ---------- Team-Deathmatch: torlose Verlängerung, danach stirbt noch jemand ----------
pruefe("Team-Deathmatch läuft", runde("tdm"))
do
	local Z = Privat.welt.Z
	schutzWeg()
	for _, q in Kampf.liste do q.k = 0 end
	Z.bis = M.jetzt()
	M.lauf(0.6, ruhe)
	local gold = Z.phase == "spiel" and Z.bis > M.jetzt() + 30
	Z.bis = M.jetzt() + 1
	local k = Kampf.von(du)
	M.lauf(0.4, ruhe)
	k.schutzBis = 0
	Kampf.schaden(k, 5, gegner(k), false, nil, { fx = true })
	bis(function() return Z.phase == "ende" end, 5)
	local t0 = M.jetzt()
	M.lauf(0.6, ruhe)
	k.hum.Health = 0
	if k.lebt then k.hum.Died:Fire() end
	bis(function() return Z.phase == "pause" end, 40)
	pruefe("Stirbt nach torloser Verlängerung noch jemand, läuft die Siegerehrung trotzdem zu Ende", gold and M.jetzt() - t0 > 8, string.format("%.1f s, Verlängerung %s", M.jetzt() - t0, tostring(gold)))
end

-- ---------- Raketenkrieg ----------
pruefe("Raketenkrieg läuft", runde("rk"))
do
	local k = Kampf.von(ich)
	k.schrott = 1e5
	RKs.ueber = true
	table.clear(abgelehnt)
	Aktion:Fire(ich, "rkKauf", 4)
	M.lauf(0.2, ruhe)
	RKs.ueber = false
	pruefe("Reparatur in der Überstunde: Der Server sagt, warum es nicht geht", abgelehnt["Nicht in der Überstunde"] == 1)

	local B = geladen["client/Rkmehrbild"]
	local s0 = stand[ich]
	local weg = table.clone(s0)
	weg.untaetig = true
	local function sagt(wort: string): boolean
		for _, t in gesagt do if string.find(string.upper(t), wort, 1, true) then return true end end
		return false
	end
	local licht = game:GetService("Lighting")
	table.clear(gesagt)
	B.stand(s0, weg)
	B.effekt("rk_wetter", { art = "sturm", in_ = 12 })
	B.effekt("rk_wetter", { art = "sturm", sek = 20 })
	for _ = 1, 30 do B.bild(0.05, workspace.CurrentCamera, nil) end
	pruefe("Wer untätig in der Lobby wartet, bekommt kein Wetter und keine Ansage", not sagt("SANDSTURM") and licht:FindFirstChild("RkWetter") == nil)
	local da = table.clone(s0)
	da.mehr = table.clone(s0.mehr)
	da.mehr.wetter = { art = "sturm", rest = 15 }
	B.stand(weg, da)
	for _ = 1, 30 do B.bild(0.05, workspace.CurrentCamera, nil) end
	pruefe("… kommt er zurück, gilt der laufende Sandsturm auch für ihn", licht:FindFirstChild("RkWetter") ~= nil)
	B.effekt("rk_wetter", { art = "sturm", aus = true })
	B.stand(da, s0)

	-- Sprungdüse: Der Schub zählt für einen Sprung, nicht für viermal hin und her
	schutzWeg()
	local d = Kampf.von(du)
	local function sprung(anzahl: number): number
		d.kommando, d.komAb, d.schutzBis = 1, 0, 0
		M.lauf(1.5, ruhe)
		-- eine Stelle mit viel Platz: Der Sprung soll fast die ganze Weite haben
		local von, ziel = d.wurzel.Position, nil
		for x = -150, 150, 15 do
			for z = -90, 90, 15 do
				if ziel or not Karten.frei(x, z, 3) or not Karten.erreichbar(x, z) then continue end
				local p0 = V3(x, 2.3, z)
				for i = 0, 15 do
					local w = i * math.pi / 8
					local p = RM.duesenZiel(p0, V3(math.sin(w), 0, math.cos(w)))
					if p and (p - p0).Magnitude > 25 and not ziel then
						Kampf.versetzen(d, p0)
						M.lauf(2, ruhe)
						von = d.wurzel.Position
						d.kommando, d.komAb, d.schutzBis = 1, 0, 0
						local z2 = RM.duesenZiel(von, V3(math.sin(w), 0, math.cos(w)))
						if z2 and RM.kommando(d, w) == "" then ziel = z2 end
					end
				end
			end
		end
		if not ziel then return -1 end
		local vor = Kampf.SCHUTZ.zaehler.tempo
		for i = 1, anzahl do
			d.wurzel.CFrame = M.CFrame.new(if i % 2 == 1 then ziel else von)
			M.lauf(0.15, ruhe)
		end
		M.lauf(1.5, ruhe)
		return Kampf.SCHUTZ.zaehler.tempo - vor
	end
	local einmal, oft = sprung(1), sprung(7)
	pruefe("Sprungdüse: ein Sprung ist frei, siebenmal hin und her fällt auf", einmal == 0 and oft > 0, einmal .. " / " .. oft)
end
schluss()

-- ---------- Klassik ----------
pruefe("Klassik läuft", runde("kl"))
do
	local k = Kampf.von(du)
	k.aura = 3
	k.figur:SetAttribute("Aura", 3)
	k.figur:SetAttribute("Ups", "koeder1")
	k.ups = { koeder = 1 }
	schutzWeg()
	Kampf.schaden(k, k.maxHp * 0.8, gegner(k), false, nil, { fx = true, fest = true })
	M.lauf(0.2)
	local m: any = nil
	for _, x in workspace:GetChildren() do if x:GetAttribute("Koeder") then m = x end end
	pruefe("Der Köder trägt Aura und Anbauten wie der echte Roboter", m ~= nil and m:GetAttribute("Aura") == 3 and m:GetAttribute("Ups") == "koeder1")
	local B = geladen["client/Klmehrbild"]
	local weg = table.clone(stand[ich])
	B.stand(weg, stand[ich])
	local vorher = B.wahl == nil or B.wahl.stand ~= nil
	weg.untaetig = true
	B.stand(stand[ich], weg)
	pruefe("Wer untätig in der Lobby wartet, sieht nichts vom Schrottring", vorher and (B.wahl == nil or B.wahl.stand == nil))
end
schluss()
fehlerZeigen("nachlese")
print(if ok then "\nNachlese: alles in Ordnung (" .. n .. " Prüfungen)" else "\nNachlese: FEHLER")
if not ok then error("Nachlese: rot", 0) end
