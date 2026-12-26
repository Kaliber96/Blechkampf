-- ===== Private Runden: Code, Kurzspeicher, Serverwechsel =====
local Fe = holen("shared/Regelfelder")
local W = holen("server/Privatwechsel")
local Sp = game:GetService("Players")
local function warten(f: () -> ...any): ...any -- eine Funktion, die wartet, bis zum Ende laufen lassen
	local aus: any = nil
	M.task.spawn(function() aus = table.pack(f()) end)
	for _ = 1, 400 do
		if aus then break end
		M.lauf(0.3)
	end
	return table.unpack(aus or {}, 1, if aus then aus.n else 0)
end
local function dazu(name: string, id: number): any
	return M.spieler(name, id, false)
end
W.start()
local gescheitert: { [any]: string } = {}
W.gescheitert = function(sp: any, grund: string) gescheitert[sp] = grund end

-- ---------- 1) Wo sind wir? ----------
do
	pruefe("Öffentlicher Server: nicht privat", W.lage() == "oeffentlich")
	M.game._p.PrivateServerId = "ABC"
	pruefe("Kennung ohne Besitzer: private Runde", W.lage() == "privat")
	M.game._p.PrivateServerOwnerId = 77
	pruefe("Kennung mit Besitzer: gemieteter Server, keine private Runde", W.lage() == "gemietet")
	M.studio = true
	pruefe("Studio ist nie eine private Runde, auch mit Kennung (Team Test)", W.lage() == "studio")
	M.studio, M.game._p.PrivateServerId, M.game._p.PrivateServerOwnerId = false, "", 0
end

-- ---------- 2) Code ----------
do
	local gut, da, doppelt = true, {}, 0
	for _ = 1, 3000 do
		local c = W.wuerfeln()
		if not string.match(c, "^%u%d%u%d%u%d$") or string.find(c, "[AEIOUBGQSZ01]") or W.lesbar(c) ~= c then gut = false end
		if da[c] then doppelt += 1 end
		da[c] = true
	end
	pruefe("3.000 Codes: Buchstabe und Ziffer im Wechsel, keine Selbstlaute, nichts Verwechselbares", gut)
	pruefe("Codes streuen (höchstens 12 doppelte von 3.000)", doppelt <= 12, doppelt)
	pruefe("Klein, mit Leerzeichen oder Strich getippt gilt auch", W.lesbar("k7m 4r2") == "K7M4R2" and W.lesbar("K7M-4R2") == "K7M4R2")
	local dicht = true
	for _, x in { "", "K7M4R", "K7M4R22", "77M4R2", "KKM4R2", "A7M4R2", "K0M4R2", "K7M4R\0", string.rep("K7", 5000), 7, true, {}, 0 / 0 } :: { any } do
		if W.lesbar(x) ~= nil then dicht = false end
	end
	pruefe("Alles andere ist kein Code (auch Zahlen, Tabellen, 10.000 Zeichen)", dicht and W.lesbar(nil) == nil)
end

-- ---------- 3) Ablegen und finden ----------
local regeln = Fe.sauber({ modus = "tdm", spieler = 4, leben = 200, waffen = { sniper = true }, nurKopf = true })
local code
do
	code = warten(function() return W.anlegen("SERVER-1", regeln, 501) end)
	pruefe("Runde angelegt, Code kommt zurück", type(code) == "string" and W.lesbar(code) == code, code)
	local kennung, grund, r = warten(function() return W.finden(code, 900) end)
	pruefe("Der Code führt zu genau dieser Runde", kennung == "SERVER-1" and grund == nil and r.h == 501 and r.m == 4)
	local wieder = Fe.sauber(r.w)
	local gleich = true
	for id, v in regeln do
		if type(v) == "table" then gleich = gleich and wieder[id].sniper == true elseif wieder[id] ~= v then gleich = false end
	end
	pruefe("Die Einstellungen kommen unverändert auf dem neuen Server an", gleich)
	local groesste = 0
	for _, e in M.kurz.PrivatRunden_v1 do groesste = math.max(groesste, #tostring(e.wert.w and "" or "")) end
	local alles = Fe.normal("rk")
	alles.raketen = {}
	for i, id in Fe.VON.raketen.liste :: any do if i > 1 then alles.raketen[id] = true end end
	pruefe("Auch der größte Satz passt in den Speicher", warten(function() return W.schreiben("SERVER-G", { c = code, w = Fe.kurz(alles), h = 1, n = 0, m = 8, v = 1 }) end) == true)
	local k2, g2 = warten(function() return W.finden("C2C2C2", 900) end)
	pruefe("Unbekannter Code: „fehlt“", k2 == nil and g2 == "fehlt")
	r.n = 4
	warten(function() return W.schreiben("SERVER-1", r) end)
	local k3, g3 = warten(function() return W.finden(code, 900) end)
	local k4 = warten(function() return W.finden(code, 501) end)
	pruefe("Voll: niemand mehr hinein, nur der Gastgeber findet zurück", k3 == nil and g3 == "voll" and k4 == "SERVER-1")
	r.n, r.x = 1, { "900" }
	warten(function() return W.schreiben("SERVER-1", r) end)
	local k5, g5 = warten(function() return W.finden(code, 900) end)
	pruefe("Wer auf der Liste der Hinausgenommenen steht, kommt mit dem Code nicht zurück", k5 == nil and g5 == "raus" and warten(function() return W.finden(code, 901) end) == "SERVER-1")
end

-- ---------- 4) Vergebener Code, Ablauf, Erneuern, Löschen ----------
do
	local alt, nr = W.wuerfeln, 0
	W.wuerfeln = function() nr += 1 return if nr <= 2 then code else alt() end
	local neu = warten(function() return W.anlegen("SERVER-2", regeln, 502) end)
	W.wuerfeln = alt
	pruefe("Ist ein Code vergeben, wird neu gewürfelt; die fremde Runde bleibt", neu ~= nil and neu ~= code and nr == 3 and warten(function() return W.finden(code, 901) end) == "SERVER-1", nr)
	warten(function() return W.loeschen("SERVER-2", neu) end)
	local _, g = warten(function() return W.finden(neu, 901) end)
	pruefe("Gelöscht: Der Code gilt nicht mehr", g == "fehlt")
	M.lauf(6000)
	local ok, r = warten(function() return W.lesen("SERVER-1") end)
	pruefe("Nach 100 Minuten ist die Runde noch da", ok and r ~= nil)
	warten(function() W.erneuern("SERVER-1", code) return W.schreiben("SERVER-1", r) end)
	M.lauf(3000)
	pruefe("Erneuert: Sie lebt über die zwei Stunden hinaus", warten(function() return W.finden(code, 901) end) == "SERVER-1")
	M.lauf(4300)
	local _, g2 = warten(function() return W.finden(code, 901) end)
	pruefe("Ohne Erneuern ist sie nach zwei Stunden weg", g2 == "fehlt")
end

-- ---------- 5) Speicher gestört ----------
do
	M.kurzFehler = true
	local c = warten(function() return W.anlegen("SERVER-3", regeln, 503) end)
	local k, g = warten(function() return W.finden("K7M4R2", 1) end)
	local ok = warten(function() return W.lesen("SERVER-3") end)
	M.kurzFehler = false
	pruefe("Speicher gestört: kein Code, klare Antwort, kein Absturz", c == nil and k == nil and g == "speicher" and ok == false)
	local s = warten(function()
		M.kurzFehler = true
		M.task.delay(1.5, function() M.kurzFehler = false end)
		return W.anlegen("SERVER-4", regeln, 504)
	end)
	pruefe("Kurzer Aussetzer: Der zweite oder dritte Versuch gelingt", type(s) == "string")
end

-- ---------- 6) Serverwechsel ----------
do
	local sp = dazu("Anna", 601)
	W.bringen(sp, "SERVER-4")
	M.lauf(0.5)
	pruefe("Wechsel geht auf genau diesen reservierten Server desselben Spiels", #M.wechsel == 1 and M.wechsel[1].platz == game.PlaceId and M.wechsel[1].optionen.ReservedServerId == "SERVER-4" and M.wechsel[1].optionen.ForcePublicServer == false)
	pruefe("Unterwegs gemerkt", W.wechselt[sp] ~= nil)
	M.lauf(3)
	pruefe("Angekommen: hier ist er weg und nichts bleibt gemerkt", sp.Parent == nil and W.wechselt[sp] == nil)
	local b = dazu("Ben", 602)
	W.bringen(b, nil)
	M.lauf(3)
	pruefe("Zurück geht es immer ins öffentliche Spiel", M.wechsel[2].optionen.ForcePublicServer == true and M.wechsel[2].optionen.ReservedServerId == "")

	local c = dazu("Cem", 603)
	M.wechselScheitert = { "Failure", "Failure" }
	W.bringen(c, "SERVER-4")
	M.lauf(12)
	pruefe("Scheitert zweimal kurz: Der dritte Versuch gelingt", c.Parent == nil and gescheitert[c] == nil and #M.wechsel == 5, #M.wechsel)
	local d = dazu("Dana", 604)
	M.wechselScheitert = { "Flooded" }
	W.bringen(d, "SERVER-4")
	M.lauf(10)
	pruefe("Andrang (Flooded): Vor 15 Sekunden kein neuer Versuch", #M.wechsel == 6 and d.Parent ~= nil, #M.wechsel)
	M.lauf(10)
	pruefe("… danach klappt es", #M.wechsel == 7 and d.Parent == nil)
	local e = dazu("Emil", 605)
	M.wechselScheitert = { "GameFull" }
	W.bringen(e, "SERVER-4")
	M.lauf(4)
	pruefe("Server voll: kein weiterer Versuch, Grund „voll“, er bleibt hier", gescheitert[e] == "voll" and #M.wechsel == 8 and e.Parent ~= nil and W.wechselt[e] == nil)
	local vor = M.wechselVersuche
	M.wechselFehler = "HTTP 500"
	W.bringen(e, "SERVER-4")
	gescheitert[e] = nil :: any
	M.lauf(15)
	M.wechselFehler = nil
	pruefe("Dienst weg: genau fünf Versuche, dann Schluss", M.wechselVersuche - vor == 5 and gescheitert[e] == "wechsel" and W.wechselt[e] == nil, M.wechselVersuche - vor)
	local f = dazu("Finn", 606)
	M.wechselScheitert = { "Failure" }
	W.bringen(f, "SERVER-4")
	M.lauf(0.4)
	M.gehen(f)
	local n = #M.wechsel
	M.lauf(5)
	pruefe("Geht er währenddessen selbst, wird nichts weiter versucht", #M.wechsel == n and W.wechselt[f] == nil)
	M.studio = true
	local g = dazu("Gabi", 607)
	W.bringen(g, "SERVER-4")
	M.lauf(12)
	M.studio = false
	pruefe("In Studio gibt es keinen Wechsel: Er bleibt und bekommt Bescheid", g.Parent ~= nil and gescheitert[g] == "wechsel")
end

-- ---------- 6b) Raten, letzter Platz, langer Wechsel ----------
do
	local r2 = Fe.sauber({ modus = "tdm", spieler = 4 })
	local c2 = warten(function() return W.anlegen("SERVER-9", r2, 700) end)
	local grund: { [string]: number } = {}
	for i = 1, 30 do
		local _, g = warten(function() return W.finden("C" .. (i % 8 + 2) .. "C9C9", 801) end)
		grund[g] = (grund[g] or 0) + 1
	end
	pruefe("Codes raten: nach fünf falschen ist zwei Minuten Schluss", grund.fehlt == 5 and grund.sperre == 25, tostring(grund.fehlt))
	local _, g1 = warten(function() return W.finden(c2, 801) end)
	pruefe("… auch der richtige Code gilt solange nicht, andere sind nicht betroffen", g1 == "sperre" and warten(function() return W.finden(c2, 802) end) == "SERVER-9")
	M.lauf(125)
	pruefe("… danach darf er wieder", warten(function() return W.finden(c2, 801) end) == "SERVER-9")
	-- anderer Server: Die Sperre steht im Kurzspeicher
	for i = 1, 5 do warten(function() return W.finden("D" .. (i + 1) .. "D9D9", 803) end) end
	M.lauf(1)
	local W2: any
	do
		local nr for i, p in knoten do if p == "server/Privatwechsel" then nr = i end end
		local f = MOD["server/Privatwechsel"]
		setfenv(f, env(nr))
		W2 = f()
	end
	local _, g3 = warten(function() return W2.finden(c2, 803) end)
	pruefe("Server wechseln hilft beim Raten nicht", g3 == "sperre", g3)
	-- letzter Platz: 3 von 4 besetzt, drei fragen nacheinander
	M.lauf(200)
	local _, r3 = warten(function() return W.lesen("SERVER-9") end)
	r3.n = 3
	warten(function() return W.schreiben("SERVER-9", r3) end)
	local ja, voll = 0, 0
	for i = 1, 3 do
		local k, g = warten(function() return W.finden(c2, 810 + i) end)
		if k then ja += 1 elseif g == "voll" then voll += 1 end
	end
	pruefe("Der letzte Platz wird nur einmal zugesagt", ja == 1 and voll == 2, ja .. " zugesagt, " .. voll .. " abgewiesen")
	pruefe("… wer ihn hat, darf noch einmal fragen, der Gastgeber immer", warten(function() return W.finden(c2, 811) end) == "SERVER-9" and warten(function() return W.finden(c2, 700) end) == "SERVER-9")
	M.lauf(65)
	pruefe("… kommt er nicht, ist der Platz nach einer Minute wieder frei", warten(function() return W.finden(c2, 812) end) == "SERVER-9")
	-- Roblox meldet „ist schon unterwegs“
	local vorW, dauert = M.wechselSek, {} :: { [any]: boolean }
	W.dauert = function(sp: any) dauert[sp] = true end
	M.wechselSek = 60
	local i1 = dazu("Ida", 611)
	local n0 = #M.wechsel
	W.bringen(i1, "SERVER-9")
	M.lauf(1)
	game:GetService("TeleportService").TeleportInitFailed:Fire(i1, M.Enum.TeleportResult.IsTeleporting, "schon unterwegs")
	pruefe("„Ist schon unterwegs“ ist kein Scheitern", gescheitert[i1] == nil and W.wechselt[i1] ~= nil)
	pruefe("Zweimal rufen schickt ihn nur einmal los", W.bringen(i1, "SERVER-4") == false and (function() M.lauf(1) return #M.wechsel == n0 + 1 end)(), #M.wechsel - n0)
	M.lauf(42)
	pruefe("Nach 40 s: „dauert länger“, aber nicht gescheitert", dauert[i1] == true and gescheitert[i1] == nil and W.wechselt[i1] ~= nil)
	M.lauf(20)
	pruefe("… und nach 60 s kommt er an", i1.Parent == nil and gescheitert[i1] == nil)
	M.wechselSek = 1e6
	local i2 = dazu("Jan", 612)
	W.bringen(i2, "SERVER-9")
	M.lauf(152)
	M.wechselSek = vorW
	pruefe("Passiert gar nichts, darf er nach 150 s selbst neu wählen", gescheitert[i2] == "wechsel" and W.wechselt[i2] == nil)
end

-- ---------- 7) Gemerkte Einstellungen ----------
do
	local Spielstand = holen("server/Spielstand")
	local neu = nil
	local sp = dazu("Hans", 608)
	warten(function() Spielstand.laden(sp) return true end)
	neu = Spielstand.von(sp)
	pruefe("Der Spielstand hat Platz für die letzten Einstellungen, am Anfang leer", type(neu.pe) == "table" and next(neu.pe) == nil)
	local gut = warten(function() return Spielstand.speichern(sp) end)
	M.ladenFehler = true
	local schlecht = warten(function() return Spielstand.speichern(sp) end)
	M.ladenFehler = false
	pruefe("Speichern sagt, ob es geklappt hat (vor dem Wechsel wichtig)", gut == true and schlecht == false, tostring(gut) .. " / " .. tostring(schlecht))
	-- Höchstlevel: XP werden zu Coins, die Tagesgrenze gilt trotzdem
	local Re = holen("shared/Regeln")
	neu.xp, neu.dly = Re.xpMax(), Re.tagNr(M.os.time())
	for _ = 1, 5 do Spielstand.erfolge(sp) Spielstand.abrechnen(sp, { modus = "gg", k = 1, d = 100, hs = 0, bs = 0, t = 1, tode = 0, sieg = false, online = true, r = 0, anteil = 0.0001 }) end
	local c0 = neu.coins
	for _ = 1, 100 do Spielstand.abrechnen(sp, { modus = "gg", k = 60, d = 6000, hs = 60, bs = 20, t = 1200, tode = 0, sieg = true, online = true, menschen = 2, r = 0, ende = true, anteil = 0.5 }) end
	pruefe("100 private Siege auf Höchstlevel an einem Tag: höchstens 400 Coins", neu.coins - c0 <= Spielstand.PRIVAT_TAG.c and neu.coins > c0, neu.coins - c0)
end

-- ---------- 8) Das Tor in der Halle ----------
do
	local Lobby, Tor = holen("server/Lobby"), holen("server/Privattor")
	pruefe("Ohne Halle baut das Tor nichts", Tor.bauen(true) == nil)
	Lobby.sofort = true
	Lobby.bauen()
	local halle = workspace:FindFirstChild("Lobby")
	-- Umriss aller festen Teile der Halle, bevor das Tor steht
	local fest = {}
	local function kasten(t: any): any
		local cf, g, c = t.CFrame, t.Size, t.Position
		return { x = c.X, y = c.Y, z = c.Z, a = (math.abs(cf.r.X) * g.X + math.abs(cf.u.X) * g.Y + math.abs(cf.b.X) * g.Z) / 2, h = (math.abs(cf.r.Y) * g.X + math.abs(cf.u.Y) * g.Y + math.abs(cf.b.Y) * g.Z) / 2,
			b = (math.abs(cf.r.Z) * g.X + math.abs(cf.u.Z) * g.Y + math.abs(cf.b.Z) * g.Z) / 2, n = t.Name }
	end
	for _, t in halle:GetDescendants() do
		if t:IsA("BasePart") and t.CanCollide and t.Name ~= "Boden" then table.insert(fest, kasten(t)) end
	end
	local m = Tor.bauen(true)
	Tor.zeigen("K7M4R2")
	local n, festN, stoss, zeichen = 0, 0, nil, {}
	for _, t in m:GetDescendants() do
		if t:IsA("BasePart") then
			n += 1
			if t.CanCollide then
				festN += 1
				local k = kasten(t)
				for _, q in fest do
					if math.abs(k.x - q.x) < k.a + q.a - 0.05 and math.abs(k.y - q.y) < k.h + q.h - 0.05 and math.abs(k.z - q.z) < k.b + q.b - 0.05 then stoss = t.Name .. " in " .. q.n end
				end
			end
		elseif t:IsA("TextLabel") and t:GetAttribute("Fest") then
			table.insert(zeichen, t.Text)
		end
	end
	pruefe("Das Tor steht frei: kein festes Teil steckt in einem der Halle", stoss == nil, stoss)
	pruefe("Es ist fest, wo es dick ist, und bleibt klein (höchstens 125 Teile, ein Licht)", festN >= 12 and n <= 125, festN .. " feste von " .. n)
	pruefe("Die Tafel zeigt den Code Zeichen für Zeichen", table.concat(zeichen) == "K7M4R2", table.concat(zeichen))
	local pr = m:FindFirstChildWhichIsA("ProximityPrompt", true)
	pruefe("Der Hinweis öffnet die Seite „privat“ und wird übersetzt, nicht von Roblox", pr ~= nil and pr:GetAttribute("Reiter") == "privat" and pr:GetAttribute("DingDe") == "PRIVATE RUNDE" and pr.AutoLocalize == false)
	pruefe("Zweimal rufen baut nur eines", Tor.bauen(true) == m)
	local PM = holen("client/Privatmenue")
	local rad = m:FindFirstChild("TorRad")
	local vor = rad:GetPivot()
	local cam = workspace.CurrentCamera
	cam.CFrame = M.CFrame.new(vor.p + M.Vector3.new(20, 0, 0))
	for _ = 1, 45 do PM.bild(1 / 30, cam, nil) end
	pruefe("Das Rad auf der Tür dreht sich beim Spieler um seine eigene Achse", rad:GetPivot().p == vor.p and rad:GetPivot().u:Dot(vor.u) < 0.99, rad:GetPivot().u:Dot(vor.u))
	Lobby.abbauen()
	PM.bild(2, cam, nil)
	pruefe("Mit der Halle geht auch das Tor; der Spieler-Teil verträgt das", m.Parent == nil and workspace:FindFirstChild("Lobby") == nil)
	Lobby.bauen()
	local o = Tor.bauen(false)
	Tor.zeigen(nil)
	local fester = 0
	for _, t in o:GetDescendants() do if t:IsA("TextLabel") and t:GetAttribute("Fest") then fester += 1 end end
	pruefe("Im öffentlichen Spiel steht kein Code auf der Tafel", o ~= m and fester == 0)
	Lobby.abbauen()
end
fehlerZeigen("Private Runden")
print(if ok then "✓ privatneu: " .. n .. " Prüfungen" else "✗ privatneu: Fehler oben")
if not ok then error("privatneu") end
