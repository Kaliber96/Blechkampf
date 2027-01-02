-- ===== Das Menü nach der Wahl einer Spielart =====
local Fe, SW = holen("shared/Regelfelder"), holen("shared/Spielwahl")
local Sp = game:GetService("Players")
local cam = workspace.CurrentCamera
local ALLE = { "dm", "tdm", "gg", "bz", "kl", "rk", "zm" }

-- ---------- 1) Jede Mischung, die das Menü anbietet ----------
do
	local n, hin, sauber, grob, serie = 0, "", "", "", ""
	for _, m in ALLE do
		for _, r in SW.runden(m, true) or { 0 } do
			for _, z in SW.zeiten(m) or { 0 } do
				for _, l in SW.leute(m, true) :: any do
					for _, b in if SW.botsWaehlbar(m) then { true, false } else { false } do
						local w = { runden = r, zeit = z, leute = l, bots = b }
						n += 1
						if not SW.gleich(SW.sauber(m, w, true), w) then sauber ..= m .. " " end
						local satz = SW.satz(m, w, true)
						if not SW.gleich(SW.vonSatz(satz), w) then hin ..= string.format("%s %d/%d/%d/%s ", m, r, z, l, tostring(b)) end
						if not SW.gleich(SW.vonSatz(Fe.sauber(Fe.kurz(satz))), w) then hin ..= m .. " (gekürzt) " end
						if Fe.veraendert(satz) then grob ..= m .. " " end
						if m ~= "kl" and m ~= "zm" and satz.runden ~= r then serie ..= m .. " " end
					end
				end
			end
		end
	end
	pruefe("Alle Mischungen des Menüs kommen unverändert durch den Satz für das Match und zurück", n > 1000 and hin == "" and sauber == "", n .. " Mischungen; " .. string.sub(hin .. sauber, 1, 200))
	local wunsch = SW.sauber("zm", { runden = 20, mehr = { startWelle = 20, zmPreise = 50, leben = 300, tempo = 150 } }, true)
	local satz = Fe.sauber({ modus = "zm", wellen = 20, startWelle = 20, zmPreise = 50, leben = 300, tempo = 150, spieler = 3 })
	pruefe("Zombies laufen immer ohne Ende: keine letzte Welle, keine Reiter Wellen, Kaufen, Kampf, Bewegung; auch ein gefälschter Wunsch ändert nichts",
		SW.runden("zm", true) == nil and #SW.reiter("zm") == 0 and wunsch.runden == 0 and next(wunsch.mehr) == nil and Fe.VON.wellen == nil
		and satz.startWelle == 1 and satz.zmPreise == 100 and satz.leben == 100 and satz.tempo == 100 and satz.spieler == 3 and not Fe.veraendert(satz))
	pruefe("Keine davon gilt als „geänderte Regeln“: Es gibt weiter Coins und XP", grob == "" and serie == "", string.sub(grob .. serie, 1, 100))
	local unsinn = 0
	for _, m in ALLE do
		for _, x in { 7, "viel", { runden = 99, zeit = -5, leute = 1e9, bots = "ja" }, { runden = 0 / 0, zeit = {}, leute = "8", bots = 1 }, {} } :: { any } do
			if not SW.gleich(SW.sauber(m, x, false), SW.normal(m)) then unsinn += 1 end
		end
	end
	pruefe("Aus Unsinn wird die normale Runde; fünf Runden hintereinander gibt es nur privat", unsinn == 0 and SW.sauber("dm", { runden = 5 }, false).runden == 1 and SW.sauber("dm", { runden = 5 }, true).runden == 5, unsinn)
	local a, b = { runden = 1, zeit = 180, leute = 4, bots = true }, { runden = 3, zeit = 600, leute = 8, bots = false }
	local w = SW.mehrheit("dm", { a, b, { runden = 3, zeit = 180, leute = 2, bots = true } })
	local g = SW.mehrheit("dm", { b, a })
	-- Raketenkrieg: Team oder alle gegen alle
	local function rk(...: string): any
		local l = {}
		for _, v in { ... } do table.insert(l, SW.sauber("rk", { mehr = if v == "team" then {} else { rkArt = v } }, false)) end
		return SW.mehrheit("rk", l, #l).mehr.rkArt
	end
	pruefe("Raketenkrieg: „Alle gegen alle“ gilt mit der Mehrheit; bei Gleichstand bleibt das Team-Spiel, egal wer zuerst wählte", rk("alle") == "alle" and rk("alle", "team") == nil and rk("team", "alle") == nil and rk("alle", "team", "alle") == "alle" and rk("alle", "team", "team") == nil)
	-- Seiten „Regeln“: jeder Wert jeder Spielart kommt an und zurück
	local zahl, weg, felder = 0, "", {}
	for _, m in ALLE do
		felder[m] = #(SW.MEHR and SW.MEHR[m] or {})
		for _, q in SW.MEHR and SW.MEHR[m] or {} do
			if not Fe.gilt(Fe.VON[q.id], m) then weg ..= m .. "/" .. q.id .. " gilt dort nicht; " end
			for _, v in SW.mehrWerte(m, q) do
				zahl += 1
				local x = SW.sauber(m, { mehr = { [q.id] = v } }, false)
				local satz = SW.satz(m, x, false)
				if satz[q.id] ~= v or SW.mehrWert(x, q.id) ~= v or not SW.gleich(SW.vonSatz(SW.satz(m, x, true)), SW.sauber(m, { mehr = { [q.id] = v } }, true)) then weg ..= m .. "/" .. q.id .. "=" .. tostring(v) .. "; " end
				if (v ~= Fe.VON[q.id].vorgabe and not Fe.VON[q.id].frei) ~= SW.spass(m, x) then weg ..= m .. "/" .. q.id .. "=" .. tostring(v) .. " Lohn; " end
			end
		end
	end
	local wenig = false
	for _, m in ALLE do
		if m == "zm" then
			if felder[m] ~= 0 then wenig = true end -- Zombies: immer endlos, nichts einzustellen
		elseif felder[m] < 10 or felder[m] > 16 then
			wenig = true
		end
		local je = {}
		for _, q in SW.MEHR[m] do
			je[q.seite] = (je[q.seite] or 0) + 1
			if je[q.seite] > 4 then wenig = true end
		end
	end
	pruefe("Regeln: zehn bis sechzehn Einstellungen je Spielart (Zombies: keine), jeder Wert kommt im Match an; was den Kampf ändert, kostet Coins und XP", not wenig and zahl > 200 and weg == "", zahl .. " Werte; " .. string.sub(weg, 1, 300))
	local falsch = SW.sauber("dm", { mehr = { leben = 9999, tempo = "schnell", karte = 999, haerte = 50, unsinn = {}, nurKopf = 1 } }, false)
	pruefe("Regeln: Gefälschte Werte und Regeln anderer Spielarten fallen weg", next(falsch.mehr) == nil)
	local stark, normal = SW.sauber("dm", { mehr = { leben = 300, karte = 4 } }, false), SW.normal("dm")
	local e1, e2, e3 = SW.mehrheit("dm", { stark, stark, normal }, 3), SW.mehrheit("dm", { stark, stark }, 3), SW.mehrheit("dm", { stark, stark }, 2)
	pruefe("Regeln: Was Coins kostet, gilt nur, wenn alle hier es wollen; die Karte entscheidet die Mehrheit", e1.mehr.leben == nil and e1.mehr.karte == 4 and e2.mehr.leben == nil and e3.mehr.leben == 300)
	pruefe("Wählen mehrere, gilt je Zeile die Mehrheit, bei Gleichstand wer zuerst da war", w.runden == 3 and w.zeit == 180 and w.leute == 4 and w.bots == true and SW.gleich(g, b))
end

-- ---------- Server und Spieler-Teil ----------
local stand: { [any]: any } = {}
local ruf: { [any]: any } = {}
local gemeldet: { [any]: { string } } = {}
do
	local alt = M.meta.METH.FireClient
	M.meta.METH.FireClient = function(self: any, sp: any, a: any, b: any, ...)
		if self.Name == "Stand" then stand[sp] = a end
		if self.Name == "Effekt" and (a == "pr_portal" or a == "pr_einladung") then ruf[sp] = b end
		if self.Name == "Meldung" and type(a) == "string" then
			gemeldet[sp] = gemeldet[sp] or {}
			table.insert(gemeldet[sp], a)
		end
		return alt(self, sp, a, b, ...)
	end
end
M.studio = true
skript("server/Main", sv)
local Kampf, Karten, Lobby, Netz, Privat, G = geladen["server/Kampf"], geladen["server/Karten"], geladen["server/Lobby"], geladen["shared/Netz"], geladen["server/Privat"], geladen["server/Rundenregeln"]
M.karte = function() return Karten.ordner end
local nummer = 7000
local function dazu(name: string, lokal: boolean?): any
	nummer += 1
	local sp = M.spieler(name, nummer, lokal == true)
	Sp.PlayerAdded:Fire(sp)
	return sp
end
local function weg(sp: any)
	Sp.PlayerRemoving:Fire(sp)
	sp.Parent = nil
	stand[sp] = nil
end
local ich = dazu("Eins", true)
M.lauf(0.5)
skript("client/Main", cl)
geladen["client/Leistung"].stufe = 1
local Gui, Hud, MM = geladen["client/Gui"], geladen["client/Hud"], geladen["client/Modusmenue"]
local pg = ich:WaitForChild("PlayerGui")
local function tun(sp: any, ...: any) Netz.holen("Aktion").OnServerEvent:Fire(sp, ...) end
local function lauf(sek: number)
	M.lauf(sek, function()
		for _, k in Kampf.liste do
			if k.spieler then
				k.stillSek = 0
				if k.lebt then k.hp = k.maxHp end
			else
				k.stunBis = 1e9
			end
		end
	end)
end
local function bis(b: () -> any, hoechstens: number): boolean
	local ende = M.jetzt() + hoechstens
	while not b() do
		if M.jetzt() >= ende then return false end
		lauf(0.09)
	end
	return true
end
local function sagte(sp: any, teil: string): boolean
	for _, t in gemeldet[sp] or {} do if string.find(t, teil, 1, true) then return true end end
	return false
end
local function spielt(): boolean return stand[ich].phase == "spiel" and #Kampf.liste > 0 end
local function zurLobby()
	if stand[ich].phase == "spiel" then Kampf.beiGGSieg(Kampf.von(ich) or Kampf.liste[1]) end
	assert(bis(function() return stand[ich].phase == "pause" end, 40), "die Pause kommt nicht")
	lauf(0.3)
end
local function abschnitt(name: string, f: () -> ())
	local gut, warum = xpcall(f, function(e) return tostring(e) .. "\n" .. debug.traceback() end)
	if not gut then pruefe("Abschnitt „" .. name .. "“ läuft durch", false, warum) end
	fehlerZeigen(name)
end
bis(function() return stand[ich] and stand[ich].phase == "pause" and stand[ich].wahl end, 30)
local function fensterDa(): any
	local f = pg:FindFirstChild("Modusmenue", true)
	return f and f.Visible and f or nil
end
local function knopf(name: string): any
	local f = pg:FindFirstChild("Modusmenue", true)
	return f and f:FindFirstChild(name, true)
end

-- ---------- 2) Aussehen: alle Bildgrößen, alle Spielarten, öffentlich und privat ----------
abschnitt("Aussehen", function()
	local mist, geprueft, klein, seitenZahl = "", 0, 999, 0
	for _, bild in { { 568, 320 }, { 667, 375 }, { 844, 390 }, { 1024, 768 }, { 1280, 720 } } do
		cam.ViewportSize = M.Vector2.new(bild[1], bild[2])
		lauf(0.3)
		for nr, m in ALLE do
			for _, privat in { false, true } do
				MM.zu()
				MM.privat = privat
				MM.auf(nr)
				lauf(0.3)
				seitenZahl += 1 + #SW.reiter(m)
				for seite = 1, 9 do
				local reiter = knopf("Seite_" .. seite)
				if not reiter and (seite > 1 or #SW.reiter(m) > 0) then continue end -- gibt es nur eine Seite, steht kein Reiter da
				if reiter then reiter.Activated:Fire() end
				lauf(0.1)
				local f = fensterDa()
				if not f then mist ..= bild[1] .. " " .. m .. " geht nicht auf; " continue end
				geprueft += 1
				local fp, fg = f.AbsolutePosition, f.AbsoluteSize
				if fp.X < 0 or fp.Y < 0 or fp.X + fg.X > bild[1] or fp.Y + fg.Y > bild[2] then mist ..= bild[1] .. " Fenster draußen; " end
				local alle = {}
				for _, x in f:GetDescendants() do
					if not (x:IsA("TextButton") or x:IsA("TextLabel")) or x.Name == "MausFrei" or x.Text == "" then continue end
					local p, g = x.AbsolutePosition, x.AbsoluteSize
					if p.X < fp.X - 0.5 or p.Y < fp.Y - 0.5 or p.X + g.X > fp.X + fg.X + 0.5 or p.Y + g.Y > fp.Y + fg.Y + 0.5 then mist ..= bild[1] .. " " .. m .. " " .. x.Name .. " ragt hinaus; " end
					if x:IsA("TextButton") then klein = math.min(klein, g.X, g.Y) end
					for _, q in alle do
						if p.X < q[2].X + q[3].X - 0.5 and q[2].X < p.X + g.X - 0.5 and p.Y < q[2].Y + q[3].Y - 0.5 and q[2].Y < p.Y + g.Y - 0.5 then mist ..= bild[1] .. " " .. m .. " " .. x.Name .. " auf " .. q[1] .. "; " end
					end
					table.insert(alle, { x.Name, p, g })
				end
				end
			end
		end
		-- die Eingabe des Codes, Zeichen für Zeichen
		MM.zu()
		MM.codeAuf()
		for _, c in { "K", "7", "M", "4", "R", "2" } do
			local b = knopf("Zeichen_" .. c)
			if not b then mist ..= bild[1] .. " Taste " .. c .. " fehlt; " break end
			b.Activated:Fire()
			lauf(0.05)
		end
		if MM.code ~= "K7M4R2" then mist ..= bild[1] .. " Code " .. MM.code .. "; " end
	end
	MM.zu()
	MM.privat = false
	pruefe("Fünf Bildgrößen, sieben Spielarten, öffentlich und privat: Alles liegt im Fenster, nichts übereinander", geprueft == seitenZahl and mist == "", geprueft .. " Fenster; " .. string.sub(mist, 1, 400))
	pruefe("Jeder Knopf ist mindestens 34 Punkte groß", klein >= 34, klein)
end)

-- ---------- 3) Portal, Einstellungen, Match ----------
local function nummerVon(m: string): number return table.find(ALLE, m) :: number end
abschnitt("Öffentlich", function()
	cam.ViewportSize = M.Vector2.new(1280, 720)
	ich.Character:PivotTo(M.CFrame.new(Lobby.portal(2)))
	lauf(0.4)
	pruefe("Ein Schritt ins Portal öffnet das Menü und stimmt noch nicht ab", ruf[ich] and ruf[ich].nr == 2 and fensterDa() ~= nil and MM.nr == 2 and stand[ich].meineStimme == nil)
	MM.zu()
	MM.auf(1)
	lauf(0.1)
	-- Freies Spiel: 3 Runden, 3:00, 4 Kämpfer, ohne Bots
	for _, name in { "Wahl_Runden_3", "Wahl_Zeit_1", "Wahl_Leute_3", "Wahl_Bots_2" } do
		local b = knopf(name)
		if b then b.Activated:Fire() end
		lauf(0.05)
	end
	local pg = ich:FindFirstChild("PlayerGui")
	local function sichtbar(name: string): boolean
		for _, g in pg:GetDescendants() do
			if g.Name == name and g.Visible then return true end
		end
		return false
	end
	lauf(1.2)
	local offen = sichtbar("Hud") or sichtbar("NaechstesZiel") or sichtbar("GestenKnopf")
	MM.zu()
	lauf(1.2)
	local danach = sichtbar("Hud") and sichtbar("GestenKnopf")
	pruefe("Solange das Runden-Menü offen ist, liegt nichts von der Lobby-Anzeige darüber; danach ist sie wieder da", not offen and danach, tostring(offen) .. ", danach " .. tostring(danach))
	MM.auf(1)
	lauf(0.1)
	local w = MM.gemerkt.dm
	pruefe("Die Knöpfe stellen Runden, Länge, Spielerzahl und Bots ein", w ~= nil and w.runden == 3 and w.zeit == 180 and w.leute == 4 and w.bots == false)
	knopf("Los").Activated:Fire()
	assert(bis(spielt, 40), "das Match beginnt nicht")
	local Z = Privat.welt.Z
	local bots = 0
	for _, k in Kampf.liste do if k.bot then bots += 1 end end
	pruefe("Das Match läuft mit genau diesen Einstellungen: 3 Minuten, Runde 1 von 3", math.abs(Z.bis - Z.start - 180) < 1 and stand[ich].serie and stand[ich].serie.nr == 1 and stand[ich].serie.von == 3, math.floor(Z.bis - Z.start))
	pruefe("Ohne Bots allein: Ein einziger Bot kommt dazu", bots == 1, bots)
	pruefe("Öffentlich zählt es weiter als normale Runde", G.privat == false)
	local karte1 = stand[ich].karte
	zurLobby()
	local s = stand[ich]
	pruefe("Zwischen zwei Runden steht man kurz in der Halle; Portale und Menü ruhen", s.serie ~= nil and s.rest <= 7 and (MM.auf(1) or true) and fensterDa() == nil)
	tun(ich, "stimme", 5)
	assert(bis(spielt, 20), "Runde 2 beginnt nicht")
	pruefe("Runde 2 von 3 läuft von selbst an: gleiche Spielart, andere Karte", stand[ich].serie.nr == 2 and stand[ich].modus == "dm" and stand[ich].karte ~= karte1, tostring(stand[ich].karte))
	zurLobby()
	assert(bis(spielt, 20), "Runde 3 beginnt nicht")
	zurLobby()
	pruefe("Nach der letzten Runde steht der Gesamtsieger fest, und die Abstimmung ist wieder offen", sagte(ich, "Gesamtsieg: ") and stand[ich].serie == nil and #stand[ich].wahl == 7)
	-- danach normal
	tun(ich, "stimme", nummerVon("dm"))
	assert(bis(spielt, 40), "das normale Match beginnt nicht")
	pruefe("Das nächste Match ohne Einstellungen ist wieder ganz normal", stand[ich].serie == nil and Z.bis - Z.start > 200 and #Kampf.liste == Fe.FUELLEN, #Kampf.liste)
	zurLobby()
	-- Regeln: Karte und doppeltes Leben am Portal einstellen
	MM.auf(1)
	lauf(0.1)
	for _, name in { "Seite_2", "Wahl_botStaerke_4", "Seite_3", "Wahl_karte_4", "Wahl_karte_4", "Seite_4", "Wahl_leben_4" } do
		knopf(name).Activated:Fire()
		lauf(0.05)
	end
	local gm = MM.gemerkt.dm.mehr
	pruefe("Auf der Seite „Regeln“ lassen sich Karte, Leben und Bots einstellen, der Hinweis nennt den Preis", gm.karte == 2 and gm.leben == 200 and gm.botStaerke == 3 and string.find(knopf("Hinweis").Text, "ohne Coins und XP", 1, true) ~= nil, knopf("Hinweis").Text)
	MM.gemerkt.dm.runden, MM.gemerkt.dm.zeit, MM.gemerkt.dm.leute, MM.gemerkt.dm.bots = 1, 0, 6, true
	knopf("Los").Activated:Fire()
	assert(bis(spielt, 40), "das Match mit Regeln beginnt nicht")
	pruefe("Das Match läuft auf dieser Karte mit doppeltem Leben und zählt nicht für Coins und XP", Privat.welt.Z.karte == 2 and Kampf.von(ich).maxHp >= 190 and G.privat == true and G.lohn(true) == 0 and G.lohn(false) == 0, string.format("Karte %s, Leben %d", tostring(Privat.welt.Z.karte), Kampf.von(ich).maxHp))
	zurLobby()
	pruefe("Danach ist alles wieder normal", G.privat == false and G.lohn(false) == 1)
	-- Der Reiter „Bots“: in jeder Spielart mit Bots an zweiter Stelle, mit Stärke und Anzahl
	local fehlt = {}
	for _, m in { "dm", "tdm", "gg", "bz", "kl", "rk" } do
		MM.auf(nummerVon(m))
		lauf(0.05)
		knopf("Seite_2").Activated:Fire()
		lauf(0.05)
		for _, n in { "Wahl_botStaerke_2", "Wahl_botStaerke_3", "Wahl_botStaerke_4", "Wahl_bots_2", "Wahl_bots_8" } do
			if not knopf(n) then table.insert(fehlt, m .. " " .. n) end
		end
		MM.zu()
	end
	pruefe("Jede Spielart mit Bots hat den Reiter „Bots“ mit Leicht, Mittel, Schwer und 1 bis 7 Bots", #fehlt == 0 and SW.reiter("zm")[1] ~= "Bots", table.concat(fehlt, ", "))
	MM.gemerkt.dm = nil
	MM.auf(1)
	lauf(0.05)
	for _, name in { "Seite_2", "Wahl_botStaerke_2", "Wahl_bots_6" } do
		knopf(name).Activated:Fire()
		lauf(0.05)
	end
	local bw = MM.gemerkt.dm
	pruefe("„Leicht“ und fünf Bots: Es kostet keine Coins und XP", bw.mehr.botStaerke == 1 and bw.mehr.bots == 5 and bw.leute == 6 and not SW.spass("dm", bw), SW.kurzText("dm", bw))
	knopf("Los").Activated:Fire()
	assert(bis(spielt, 40), "das Match mit fünf Bots beginnt nicht")
	lauf(1)
	local nb, stark = 0, 0
	for _, k in Kampf.liste do
		if k.bot then
			nb += 1
			stark = math.max(stark, 1 / Kampf.botWerte(k, Kampf.von(ich)).react)
		end
	end
	pruefe("Im Match sind es genau fünf, und sie brauchen mindestens 0,6 s, bis sie reagieren", nb == 5 and 1 / stark >= 0.6 and G.privat == false, string.format("%d Bots, schnellster %.2f s", nb, 1 / stark))
	zurLobby()
	MM.auf(1)
	lauf(0.05)
	knopf("Wahl_Bots_2").Activated:Fire()
	lauf(0.05)
	do -- aus der Durchsicht von R-4.13
		local s1 = SW.satz("dm", SW.sauber("dm", { mehr = { bots = 1 } }, true), true)
		local z = SW.vonSatz(s1)
		pruefe("Private Runde mit einem Bot: Alle acht Plätze bleiben für Freunde offen, und das Menü zeigt weiter „1“", s1.spieler == 8 and s1.bots == 1 and z.mehr.bots == 1 and z.leute == SW.normal("dm").leute and not string.find(SW.kurzText("dm", z) or "", "Spielerzahl", 1, true),
			s1.spieler .. " Plätze, " .. tostring(SW.kurzText("dm", z)))
		local schief = {}
		for _, modus in { "tdm", "rk" } do
			for bots = 1, 7 do
				for m = 1, 8 do
					local n = Fe.bots(SW.satz(modus, SW.sauber(modus, { mehr = { bots = bots } }, false), false), m, 0)
					if (m + n) % 2 == 1 or m + n > 8 then table.insert(schief, modus .. " " .. m .. "+" .. n) end
				end
			end
		end
		local dm = Fe.bots(SW.satz("dm", SW.sauber("dm", { mehr = { bots = 2 } }, false), false), 1, 0)
		pruefe("Feste Zahl der Bots: In Team-Spielen sind beide Seiten gleich groß, sonst kommen genau so viele", #schief == 0 and dm == 2, table.concat(schief, ", ") .. " / " .. dm)
	end
	pruefe("„Ohne Bots“ löscht die Zahl wieder", MM.gemerkt.dm.bots == false and (MM.gemerkt.dm.mehr or {}).bots == nil)
	MM.zu()
	MM.gemerkt.dm = { runden = 2, zeit = 0, leute = 6, bots = true }
	-- Zurücksetzen
	MM.auf(1)
	lauf(0.1)
	local grau = knopf("Normal").Active
	knopf("Seite_4").Activated:Fire()
	lauf(0.05)
	knopf("Wahl_heilen_3").Activated:Fire()
	lauf(0.05)
	local vor = SW.spass("dm", MM.gemerkt.dm)
	knopf("Normal").Activated:Fire()
	lauf(0.05)
	pruefe("„Zurücksetzen“ stellt alles auf normal", vor and grau == true and MM.gemerkt.dm == nil and knopf("Normal").Active == false and knopf("Hinweis").Text ~= "" and string.find(knopf("Hinweis").Text, "ohne Coins", 1, true) == nil, knopf("Hinweis").Text)
	-- Raketenkrieg: alle gegen alle, am Portal gewählt, ist eine gewöhnliche Runde
	MM.auf(nummerVon("rk"))
	lauf(0.1)
	knopf("Seite_3").Activated:Fire()
	lauf(0.05)
	knopf("Wahl_rkArt_2").Activated:Fire()
	lauf(0.05)
	pruefe("Raketenkrieg: „Alle gegen alle“ stellt acht Spieler ein und kostet nichts", MM.gemerkt.rk.mehr.rkArt == "alle" and MM.gemerkt.rk.leute == 8 and not SW.spass("rk", MM.gemerkt.rk))
	knopf("Los").Activated:Fire()
	assert(bis(spielt, 40), "der Raketenkrieg beginnt nicht")
	lauf(1.2)
	pruefe("Das Match läuft: acht Stellungen, acht Kämpfer, voller Lohn", stand[ich].alle == true and #stand[ich].rk.seiten == 8 and #Kampf.liste == 8 and G.privat == false and G.lohn(true) == 1, #Kampf.liste)
	zurLobby()
	-- Unsinn vom Spieler
	for _, x in { "viel", 9, { runden = 1e9, zeit = 1, leute = 99, bots = "nein" }, { runden = 0 / 0 } } :: { any } do tun(ich, "stimme", 1, x) end
	assert(bis(spielt, 40), "Match nach Unsinn beginnt nicht")
	pruefe("Gefälschte Einstellungen ergeben eine normale Runde", stand[ich].serie == nil and #Kampf.liste == Fe.FUELLEN)
	zurLobby()
end)

-- ---------- 4) Private Runde: Warteraum in Studio ----------
abschnitt("Privat in Studio", function()
	MM.privat = false
	MM.auf(nummerVon("tdm"), true)
	lauf(0.1)
	pruefe("Durch das Tor geht das Menü gleich auf „Privat“ auf", MM.privat and knopf("Wahl_Wer_2"):GetAttribute("Gewaehlt") == true)
	knopf("Wahl_Leute_2").Activated:Fire() -- vier
	lauf(0.05)
	knopf("Los").Activated:Fire()
	lauf(2.5)
	local p = stand[ich].privat
	pruefe("Eröffnet: Warteraum mit Code, ich bin Gastgeber, nichts startet von selbst", Privat.an and p ~= nil and p.code == "K7M4R2" and p.gast and not p.start and stand[ich].phase == "pause")
	lauf(12)
	pruefe("… auch nach 12 weiteren Sekunden nicht", stand[ich].phase == "pause")
	local b = dazu("Berta")
	bis(function() return stand[b] ~= nil and stand[b].privat ~= nil end, 4)
	pruefe("Wer dazukommt, sieht dieselbe Runde, ist aber kein Gastgeber", stand[b].privat.gast == false and #stand[b].privat.leute == 2)
	tun(b, "privat", "regeln", { modus = "zm" })
	tun(b, "privat", "los")
	tun(b, "stimme", 3)
	lauf(6)
	pruefe("Er kann weder umstellen noch starten noch abstimmen", stand[ich].privat.regeln.modus == "tdm" and stand[ich].phase == "pause" and stand[b].meineStimme == nil)
	tun(ich, "privat", "los")
	lauf(1)
	local laeuft = stand[ich].privat.start
	tun(ich, "privat", "regeln", { modus = "tdm", wahl = { runden = 2, zeit = 240, leute = 4, bots = true } })
	lauf(6)
	pruefe("Stellt der Gastgeber während des Countdowns um, hält der Start an", laeuft and not stand[ich].privat.start and stand[ich].phase == "pause" and sagte(ich, "Start angehalten"))
	-- Der Gastgeber geht: nach 10 s übernimmt der Nächste
	tun(ich, "privat", "los")
	assert(bis(spielt, 12), "die private Runde beginnt nicht")
	pruefe("Der Gastgeber startet: vier Kämpfer, vier Minuten, Runde 1 von 2, privat gewertet", #Kampf.liste == 4 and math.abs(Privat.welt.Z.bis - Privat.welt.Z.start - 240) < 1 and stand[ich].serie.von == 2 and G.privat == true, #Kampf.liste)
	zurLobby()
	assert(bis(spielt, 20), "Runde 2 beginnt nicht")
	zurLobby()
	pruefe("Nach der Serie geht der Warteraum wieder auf", Privat.an and stand[ich].privat ~= nil and stand[ich].serie == nil and not stand[ich].privat.start)
	weg(b)
	tun(ich, "privat", "heim")
	lauf(1)
	pruefe("Verlassen: Es gilt wieder die öffentliche Abstimmung", not Privat.an and stand[ich].privat == nil)
end)

-- ---------- 5) Private Runde: Eröffnen und Beitreten im echten Spiel ----------
abschnitt("Serverwechsel", function()
	M.studio = false
	local a, b = dazu("Anna"), dazu("Bela")
	bis(function() return stand[a] ~= nil and stand[b] ~= nil end, 4)
	lauf(1)
	local vorher = #M.wechsel
	M.kurzFehler = true
	tun(a, "privat", "eroeffnen", { modus = "dm", wahl = { runden = 1, zeit = 0, leute = 4, bots = true } })
	lauf(8)
	M.kurzFehler = false
	pruefe("Speicher gestört: niemand wechselt, eine klare Meldung", #M.wechsel == vorher and a.Parent ~= nil and sagte(a, "Gerade klappt es nicht"), #M.wechsel - vorher)
	lauf(3)
	tun(a, "privat", "eroeffnen", { modus = "dm", wahl = { runden = 1, zeit = 0, leute = 2, bots = true } })
	bis(function() return #M.wechsel > vorher end, 10)
	local w = M.wechsel[#M.wechsel]
	local kennung = w and w.optionen.ReservedServerId
	local eintrag, code = nil :: any, nil :: any
	for k, e in M.kurz.PrivatRunden_v1 or {} do
		if e.wert and e.wert.c then eintrag, code = e.wert, e.wert.c end
	end
	pruefe("Eröffnen: Code und Einstellungen liegen bereit, dann wechselt der Spieler auf den eigenen Server", type(kennung) == "string" and code ~= nil and eintrag.h == a.UserId and Fe.sauber(eintrag.w).spieler == 2)
	tun(b, "privat", "beitreten", "C2C2C2")
	lauf(3)
	pruefe("Ein falscher Code: Er bleibt da und bekommt es gesagt", b.Parent ~= nil and sagte(b, "Diesen Code gibt es nicht"))
	local n = #M.wechsel
	tun(b, "privat", "beitreten", code)
	bis(function() return #M.wechsel > n end, 10)
	pruefe("Mit dem richtigen Code kommt er auf denselben Server", #M.wechsel == n + 1 and M.wechsel[#M.wechsel].optionen.ReservedServerId == kennung)
	lauf(4)
	-- Derselbe Server liest beim Start die Einstellungen
	M.game._p.PrivateServerId = kennung
	Privat.start(Privat.welt)
	lauf(2)
	pruefe("Der neue Server kennt Code und Einstellungen", Privat.an and stand[ich].privat and stand[ich].privat.code == code and stand[ich].privat.max == 2, stand[ich].privat and stand[ich].privat.code)
	pruefe("Der Eröffner fehlt noch: Vorerst ist niemand Gastgeber", stand[ich].privat.gast == false)
	lauf(11)
	pruefe("Kommt er in 10 Sekunden nicht, übernimmt, wer am längsten da ist", stand[ich].privat.gast == true and sagte(ich, "Du bist jetzt Gastgeber"))
	local c = dazu("Cleo")
	bis(function() return stand[c] ~= nil and #stand[ich].privat.leute == 2 end, 4)
	n = #M.wechsel
	local d = dazu("Dilan")
	bis(function() return #M.wechsel > n end, 8)
	pruefe("Ist die Runde voll, geht der Dritte zurück ins öffentliche Spiel", #M.wechsel == n + 1 and M.wechsel[#M.wechsel].optionen.ForcePublicServer == true and sagte(d, "Diese private Runde ist voll"), string.format("%d Wechsel, %d Leute, %s", #M.wechsel - n, #stand[ich].privat.leute, table.concat(gemeldet[d] or {}, " | ")))
end)
print(if ok then "✓ modusmenue: " .. n .. " Prüfungen" else "✗ modusmenue: Fehler oben (" .. n .. " Prüfungen)")
if not ok then error("modusmenue") end
