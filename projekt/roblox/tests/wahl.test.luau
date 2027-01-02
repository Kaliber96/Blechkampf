-- ===== Abstimmung mit sieben festen Portalen (wird von tests/wahl.sh hinter den Anfang von spiel.test.luau gehängt) =====
-- Wunsch des Besitzers: „dass alle Portale dauerhaft da sind.“ Geprüft am echten Server mit bis zu vier Menschen und am Spieler-Teil des Ersten.
-- „PauseStart“: Die Uhr der Pause läuft auch ohne Stimme – nur so kommt „niemand stimmt“ überhaupt bis zum Start.
workspace:SetAttribute("PauseStart", 6)
M.studio = true
local Sp = game:GetService("Players")
local D, R, ZK = holen("shared/Daten"), holen("shared/Regeln"), holen("shared/ZmKarte")
local FOLGE = { "dm", "tdm", "gg", "bz", "kl", "rk", "zm" } -- fest hingeschrieben, nicht aus R.PORTALE: Sonst prüfte sich die Liste selbst
local cam = workspace.CurrentCamera
cam.ViewportSize = M.Vector2.new(568, 320) -- das kleinste Handy
local stand: { [any]: any } = {}
local gesendet, groesse = 0, { pause = 0, spiel = 0 }
local function laenge(x: any): number -- ungefähr, was über die Leitung geht: Zeichen, 9 je Zahl, 2 je Wahrheitswert
	if type(x) == "string" then return #x + 2 elseif type(x) == "number" then return 9 elseif type(x) ~= "table" then return 2 end
	local n = 4
	for k, v in x do n += (if type(k) == "string" then #k + 2 else 0) + laenge(v) end
	return n
end
do
	local alt = M.meta.METH.FireClient
	M.meta.METH.FireClient = function(self: any, sp: any, a: any, ...)
		if self.Name == "Stand" then
			stand[sp] = a
			gesendet += 1
			if groesse[a.phase] then groesse[a.phase] = math.max(groesse[a.phase], laenge(a.wahl) + laenge(a.stimmen)) end
		end
		return alt(self, sp, a, ...)
	end
end
skript("server/Main", sv)
local Kampf, Karten, Lobby, Netz = geladen["server/Kampf"], geladen["server/Karten"], geladen["server/Lobby"], geladen["shared/Netz"]
M.karte = function() return Karten.ordner end
local nummer = 6000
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
-- Seit R-4.6 öffnet ein Portal das Menü der Spielart (Effekt „pr_portal“); erst dessen Knopf „Spielen“ stimmt ab
local portalRuf: { [any]: number } = {}
do
	local alt = M.meta.METH.FireClient
	M.meta.METH.FireClient = function(self: any, sp: any, a: any, b: any, ...)
		if self.Name == "Effekt" and a == "pr_portal" then portalRuf[sp] = b.nr end
		return alt(self, sp, a, b, ...)
	end
end
local ich = dazu("Eins", true)
M.lauf(0.5)
skript("client/Main", cl)
local Gui, Hud, Lei = geladen["client/Gui"], geladen["client/Hud"], geladen["client/Leistung"]
Lei.stufe = 1 -- schnell: hier geht es um die Abstimmung, nicht um die Pracht
local WF = geladen["client/Wahlfeld"]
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
local function phase(): string return stand[ich].phase end
local function zurLobby()
	bis(function() return phase() ~= "pause" end, 1)
	if phase() == "spiel" then
		Kampf.beiGGSieg(Kampf.liste[1])
	end
	assert(bis(function() return phase() == "pause" end, 40), "die Pause kommt nicht: " .. phase())
	lauf(0.3)
end
local function insSpiel(): string
	assert(bis(function() return phase() == "spiel" and #Kampf.liste > 0 end, 40), "das Match beginnt nicht")
	return stand[ich].modus
end
local function gehe(sp: any, nr: number)
	local wo = Lobby.portal(nr)
	if sp.Character and wo then sp.Character:PivotTo(M.CFrame.new(wo)) end
end
local function summe(l: { number }): number
	local s = 0
	for _, x in l do s += x end
	return s
end
local function abschnitt(name: string, f: () -> ())
	local gut, warum = xpcall(f, function(e) return tostring(e) .. "\n" .. debug.traceback() end)
	if not gut then pruefe("Abschnitt „" .. name .. "“ läuft durch", false, warum) end
	fehlerZeigen(name)
end
-- Was steht gerade in der Halle? Je Nummer: Ort der Trittfläche und ob die Bildschirme Spielart und Karte zeigen
local function inDerHalle(): ({ [number]: any }, number, string)
	local orte: { [number]: any } = {}
	local texte: { [string]: boolean } = {}
	local halle = workspace:FindFirstChild("Lobby")
	local felder = 0
	for _, d in halle:GetDescendants() do
		if d.Name == "PortalFeld" then
			felder += 1
			orte[d:GetAttribute("Nr")] = d.Position
		elseif d:IsA("TextLabel") then
			texte[d.Text] = true
		end
	end
	local fehlt = ""
	for _, w in stand[ich].wahl do
		if not texte[w.modusName] then fehlt ..= w.modusName .. " " end
		if not texte[w.karteName] then fehlt ..= w.karteName .. " " end
	end
	return orte, felder, fehlt
end

-- ---------- 30 Pausen hintereinander, niemand stimmt ----------
abschnitt("30 Pausen", function()
	local falsch, versetzt, leer, karten = "", "", "", ""
	local orte0: { [number]: any } = {}
	local pausen, gespielt = 0, {} :: { string }
	local zuletzt: { [string]: number } = {}
	local frueh: { [string]: number } = {}
	local karteVor: any = nil
	for nr = 1, 30 do
		local s = stand[ich]
		pausen += 1
		local t = {}
		local da: { [any]: boolean } = {}
		for i, w in s.wahl do
			t[i] = w.modus
			if w.modus ~= "rk" and w.modus ~= "zm" then
				local k = D.KARTEN[w.karte]
				if da[w.karte] then karten ..= nr .. ": doppelt " .. k.n .. "; " end
				da[w.karte] = true
				if w.karteName ~= k.n or (w.modus == "bz" and not k.big) or (w.modus == "kl" and k.big) then karten ..= nr .. ": " .. w.modus .. " auf " .. k.n .. "; " end
				if w.karteName == karteVor then karten ..= nr .. ": gleich wieder " .. k.n .. "; " end
				local key = w.modus .. w.karte
				if zuletzt[key] then frueh[w.modus] = math.min(frueh[w.modus] or 99, nr - zuletzt[key]) end
				zuletzt[key] = nr
			elseif w.karteName ~= (if w.modus == "zm" then ZK.NAME else D.RAKETENKARTE.n) or not D.KARTEN[w.karte] then
				karten ..= nr .. ": " .. w.modus .. " auf " .. w.karteName .. "; "
			end
		end
		if table.concat(t, " ") ~= table.concat(FOLGE, " ") then falsch ..= nr .. ": " .. table.concat(t, " ") .. "; " end
		local orte, felder, fehlt = inDerHalle()
		if felder ~= 7 then versetzt ..= nr .. ": " .. felder .. " Portale; " end
		for i = 1, 7 do
			local o = orte[i]
			if not o then
				versetzt ..= nr .. ": Nr. " .. i .. " fehlt; "
			elseif not orte0[i] then
				orte0[i] = o
			elseif (o - orte0[i]).Magnitude > 0.01 then
				versetzt ..= nr .. ": Nr. " .. i .. " steht woanders; "
			end
		end
		if fehlt ~= "" then leer ..= nr .. ": " .. fehlt .. "; " end
		if summe(s.stimmen) ~= 0 then falsch ..= nr .. ": alte Stimmen; " end
		gespielt[nr] = insSpiel()
		karteVor = if stand[ich].modus == "rk" or stand[ich].modus == "zm" then nil else stand[ich].karte
		zurLobby()
	end
	pruefe("Portale: In 30 Pausen hintereinander stehen immer alle sieben Spielarten da, in derselben Reihenfolge und ohne Stimmen von vorher", falsch == "" and pausen == 30, if falsch == "" then "30 Pausen" else string.sub(falsch, 1, 160))
	pruefe("Portale: Jedes steht in allen 30 Pausen auf den Hundertstel-Stud am selben Ort", versetzt == "", string.sub(versetzt, 1, 160))
	pruefe("Portale: Die Bildschirme zeigen bei jedem Portal Spielart und Karte dieser Pause", leer == "", string.sub(leer, 1, 160))
	pruefe("Portale: Jede Karte passt zur Spielart, keine steht an zwei Portalen, keine kommt gleich nach ihrem Match wieder", karten == "", string.sub(karten, 1, 200))
	local eng, t = 99, {}
	for _, m in FOLGE do
		if m ~= "rk" and m ~= "zm" then
			eng = math.min(eng, frueh[m] or 99)
			table.insert(t, m .. " " .. (frueh[m] or "nie"))
		end
	end
	pruefe("Portale: Dieselbe Karte steht am selben Portal frühestens in der 4. Pause danach wieder", eng >= 4 and falsch == "", table.concat(t, ", "))
	-- niemand hat gestimmt: am längsten nicht gespielt zuerst, also in je sieben Matches jede Spielart einmal
	local krumm = ""
	for ab = 1, 24 do
		local da = {}
		local n = 0
		for i = ab, ab + 6 do
			if not da[gespielt[i]] then n += 1 end
			da[gespielt[i]] = true
		end
		if n ~= 7 then krumm ..= ab .. ": " .. n .. " " end
	end
	pruefe("Niemand stimmt: Die Spielarten kommen gerecht reihum – in je sieben Matches hintereinander jede genau einmal", krumm == "", if krumm == "" then table.concat(gespielt, " ", 1, 14) else krumm)
	print(string.format("    (gemessen: Abstimmung in der Stand-Nachricht höchstens %d Zeichen in der Pause, %d im Match)", groesse.pause, groesse.spiel))
	pruefe("Leitung: Im Match reist die Abstimmung nicht mit", groesse.spiel < 40, groesse.spiel)
end)

-- ---------- Stimme abgeben, ändern, zählen ----------
abschnitt("Stimme ändern", function()
	local b, c = dazu("Berta"), dazu("Carl")
	bis(function() return stand[b] ~= nil and stand[c] ~= nil and b.Character ~= nil end, 3)
	tun(b, "stimme", 2)
	tun(c, "stimme", 7)
	lauf(0.4)
	local eins = table.concat(stand[ich].stimmen, "")
	tun(b, "stimme", 7) -- im Menü umgestimmt
	lauf(0.4)
	local zwei = table.concat(stand[ich].stimmen, "")
	gehe(c, 5) -- hingelaufen: Das allein ändert noch nichts, erst „Spielen“ im Menü
	lauf(0.4)
	local ruf, davor = portalRuf[c], table.concat(stand[ich].stimmen, "")
	tun(c, "stimme", 5)
	lauf(0.4)
	local drei = table.concat(stand[ich].stimmen, "")
	tun(b, "stimme", 8) -- gibt es nicht
	tun(b, "stimme", 0)
	tun(b, "stimme", 2.5)
	lauf(0.4)
	local vier = table.concat(stand[ich].stimmen, "")
	pruefe("Stimme ändern: Im Menü und durch Hinlaufen wandert sie, gezählt wird jeder einmal; Unsinn ändert nichts", eins == "0100001" and zwei == "0000002" and drei == "0000101" and vier == drei and stand[c].meineStimme == 5 and ruf == 5 and davor == zwei, eins .. " → " .. zwei .. " → " .. drei .. " → " .. vier)
	-- die Bildschirme am Portal zeigen es sofort
	local texte = {}
	for _, d in workspace:FindFirstChild("Lobby"):GetDescendants() do
		if d:IsA("TextLabel") and not d:FindFirstAncestor("Hinten") and not d:FindFirstAncestor("PortalStimmen") then texte[d.Text] = (texte[d.Text] or 0) + 1 end -- (die Rückseite zeigt dasselbe noch einmal, geprüft in zierwerk; die schwebenden Schilder kommen weiter unten dran)
	end
	pruefe("Bildschirme am Portal: zwei mit „1 Stimme“, die fünf ohne zeigen dort nichts", texte["1 Stimme"] == 2 and (texte["noch keine Stimme"] or 0) == 0 and not texte["0 Stimmen"], tostring(texte["1 Stimme"]) .. " / " .. tostring(texte["noch keine Stimme"]))
	-- an jedes der sieben Portale kann man treten
	local ja = 0
	for i = 1, 7 do
		local MM = geladen["client/Modusmenue"]
		local vor = stand[ich].meineStimme
		Gui.menu(false)
		MM.zu()
		portalRuf[ich] = nil
		gehe(ich, i)
		lauf(0.35)
		local offen = portalRuf[ich] == i and MM.offen == "wahl" and MM.nr == i and stand[ich].meineStimme == vor
		local wie = tostring(portalRuf[ich]) .. tostring(MM.offen) .. MM.nr .. tostring(Gui.menuOffen)
		MM.los()
		lauf(0.35)
		if not offen then print("   Portal", i, wie, phase()) end
		if offen and MM.offen == nil and stand[ich].meineStimme == i then ja += 1 end
	end
	pruefe("Hineinlaufen: An allen sieben Portalen geht das Menü der Spielart auf, „Spielen“ gibt die Stimme ab", ja == 7, ja .. " von 7")
	tun(b, "stimme", 7)
	tun(c, "stimme", 7)
	local modus = insSpiel()
	pruefe("Abstimmung: Die meisten Stimmen gewinnen (3 für Portal 7)", modus == "zm", modus)
	-- ---------- Später Beitritt ----------
	local d = dazu("Dora") -- mitten im Match
	lauf(1)
	zurLobby()
	tun(ich, "stimme", 3)
	tun(b, "stimme", 3)
	lauf(0.4)
	local e = dazu("Emil") -- mitten in der Pause
	bis(function() return stand[e] ~= nil and stand[e].wahl ~= nil and e.Character ~= nil end, 3)
	lauf(0.3)
	local function folge(s: any): string
		local t = {}
		for i, w in s.wahl do t[i] = w.modus .. (w.karte or 0) end
		return table.concat(t, " ")
	end
	local se, sd = stand[e], stand[d]
	pruefe("Später Beitritt: Wer mitten in der Pause (oder im Match davor) kam, sieht dieselben sieben Portale und die Stimmen von vorher", #se.wahl == 7 and folge(se) == folge(stand[ich]) and folge(sd) == folge(stand[ich]) and se.stimmen[3] == 2 and se.meineStimme == nil, folge(se) .. " | " .. table.concat(se.stimmen, ""))
	tun(e, "stimme", 7)
	lauf(0.4)
	local zaehlt = stand[ich].stimmen[7] == 1
	weg(e)
	lauf(1.2)
	pruefe("Später Beitritt: Seine Stimme zählt gleich mit, und geht er, ist sie wieder weg", zaehlt and stand[ich].stimmen[7] == 0 and stand[ich].stimmen[3] == 2, tostring(zaehlt) .. ", danach " .. table.concat(stand[ich].stimmen, ""))
	-- ---------- Gleichstand ----------
	local sieger: { [string]: number } = {}
	local fremd = ""
	for _ = 1, 10 do
		tun(ich, "stimme", 3)
		tun(b, "stimme", 3)
		tun(c, "stimme", 4)
		tun(d, "stimme", 4)
		local m = insSpiel()
		sieger[m] = (sieger[m] or 0) + 1
		if m ~= "gg" and m ~= "bz" then fremd ..= m .. " " end
		zurLobby()
	end
	pruefe("Gleichstand 2 : 2: Es gewinnt immer eins der beiden, in zehn Matches jedes mindestens einmal", fremd == "" and (sieger.gg or 0) >= 1 and (sieger.bz or 0) >= 1, "Gun Game " .. (sieger.gg or 0) .. ", Blitz " .. (sieger.bz or 0) .. fremd)
	weg(b)
	weg(c)
	weg(d)
	lauf(0.5)
end)

-- ---------- Menü, Zeile oben und Schilder am Portal ----------
abschnitt("Anzeige", function()
	if phase() ~= "pause" then zurLobby() end
	local s = table.clone(stand[ich])
	s.phase, s.wartet, s.rest, s.meineStimme, s.stimmen = "pause", false, 15, nil, { 0, 0, 0, 0, 0, 0, 0 }
	local menue = Netz.holen("Stand")
	local halle = workspace:FindFirstChild("Lobby")
	local function neuerStand(stimmen: { number }, meine: number?)
		s = table.clone(s)
		s.stimmen, s.meineStimme = stimmen, meine
		for _, f in { Gui.standNeu, if WF then WF.schilder else nil } do f(s) end
	end
	for _, bild in { { 568, 320 }, { 844, 390 }, { 1280, 720 } } do
		cam.ViewportSize = M.Vector2.new(bild[1], bild[2])
		Gui.menu(false)
		lauf(0.3)
		neuerStand({ 0, 0, 0, 0, 0, 0, 0 })
		Gui.menu(true, "abstimmung")
		neuerStand({ 0, 0, 0, 0, 0, 0, 0 })
		local feld = pg:FindFirstChild("Abstimmung", true)
		local n, kleinste, drueber, raus = 0, 999, "", ""
		local fenster = feld and feld:FindFirstAncestorOfClass("ScrollingFrame")
		local alle = {}
		for i = 1, 7 do
			local b = feld and feld:FindFirstChild("Wahl" .. i)
			if not b then continue end
			n += 1
			local p, g = b.AbsolutePosition, b.AbsoluteSize
			kleinste = math.min(kleinste, g.X, g.Y)
			for k, q in alle do
				if p.X < q[1].X + q[2].X - 0.5 and q[1].X < p.X + g.X - 0.5 and p.Y < q[1].Y + q[2].Y - 0.5 and q[1].Y < p.Y + g.Y - 0.5 then drueber ..= i .. "/" .. k .. " " end
			end
			alle[i] = { p, g }
			if fenster and (p.Y < fenster.AbsolutePosition.Y - 0.5 or p.Y + g.Y > fenster.AbsolutePosition.Y + fenster.AbsoluteSize.Y + 0.5 or p.X + g.X > fenster.AbsolutePosition.X + fenster.AbsoluteSize.X + 0.5) then raus ..= i .. " " end
			local modus, karte = b:FindFirstChild("Modus"), b:FindFirstChild("Karte")
			if not modus or modus.Text ~= s.wahl[i].modusName or karte.Text ~= s.wahl[i].karteName then drueber ..= "Text" .. i .. " " end
		end
		pruefe(string.format("Menü %d × %d: sieben Kacheln, ohne Rollen zu sehen, keine über der anderen, jede mindestens 44 Punkte groß", bild[1], bild[2]), n == 7 and drueber == "" and raus == "" and kleinste >= 44,
			string.format("%d Kacheln, kleinste Kante %.0f, überlappt: %s, draußen: %s", n, if n > 0 then kleinste else 0, drueber, raus))
	end
	-- eine neue Stimme baut nichts neu
	neuerStand({ 0, 0, 1, 0, 0, 0, 0 }, 3)
	Gui.menu(true, "abstimmung")
	neuerStand({ 0, 0, 1, 0, 0, 0, 0 }, 3) -- der erste Stand nach dem Öffnen baut die Seite einmal, wie oben
	local feld = pg:FindFirstChild("Abstimmung", true)
	local vor = feld and feld:FindFirstChild("Wahl7")
	neuerStand({ 0, 0, 1, 0, 0, 0, 3 }, 3)
	local nach = pg:FindFirstChild("Wahl7", true)
	local text7, text3 = nach and nach:FindFirstChild("Stimmen") and nach.Stimmen.Text, nil
	local eigen = pg:FindFirstChild("Wahl3", true)
	text3 = eigen and eigen:FindFirstChild("Stimmen") and eigen.Stimmen.Text
	pruefe("Menü: Neue Stimmen ändern nur Zahlen und Farben, die Knöpfe bleiben dieselben; die eigene Stimme ist weiß umrandet, ohne Stimme steht keine Zahl da", vor ~= nil and vor == nach and text7 == "3 Stimmen" and text3 == "1 Stimme" and eigen:FindFirstChildOfClass("UIStroke").Color:ToHex() == "f0f4fc" and nach:FindFirstChildOfClass("UIStroke").Color:ToHex() ~= "f0f4fc"
		and eigen.Stimmen.Visible and not pg:FindFirstChild("Wahl1", true).Stimmen.Visible, tostring(text7) .. ", " .. tostring(text3))
	-- Die eigene neue Stimme führt zurück auf die Startseite, dort steht sie groß
	neuerStand({ 0, 0, 0, 0, 1, 0, 3 }, 5)
	local karteS = pg:FindFirstChild("Startkarte", true)
	local knopfS = pg:FindFirstChild("Losspielen", true)
	pruefe("Menü: Wer abgestimmt hat, ist wieder auf der Startseite, und dort steht seine Spielart", Gui.reiter == "spielen" and karteS ~= nil and karteS.Modus.Text == s.wahl[5].modusName and knopfS ~= nil and knopfS.Text == "Abgestimmt", tostring(karteS and karteS.Modus.Text))
	-- Tippen wählt genau dieses Portal
	local bekam: { any } = {}
	if feld then
		local leitung = Netz.holen("Aktion").OnServerEvent:Connect(function(_, was: any, a: any)
			if was == "stimme" then table.insert(bekam, a) end
		end)
		for i = 1, 7 do
			lauf(0.4)
			Gui.menu(true, "abstimmung") -- nach jeder Stimme ist man wieder auf der Startseite
			local b = pg:FindFirstChild("Wahl" .. i, true)
			if b then b.Activated:Fire() end
			lauf(0.1)
			geladen["client/Modusmenue"].los()
		end
		leitung:Disconnect()
	end
	pruefe("Menü: Jede der sieben Kacheln öffnet ihre Spielart, „Spielen“ stimmt für ihr Portal", table.concat(bekam, "") == "1234567", table.concat(bekam, ""))
	lauf(0.4)
	Gui.menu(false)
	-- Schilder über den Portalen und die Zeile oben
	neuerStand({ 0, 2, 0, 0, 0, 1, 3 }, 6)
	local schilder: { [number]: string } = {}
	local schief = ""
	for _, f in halle:GetChildren() do
		if f.Name ~= "PortalFeld" then continue end
		local b = f:FindFirstChild("PortalStimmen")
		if b and b.Enabled then
			schilder[f:GetAttribute("Nr")] = b.Zahl.Text
			local o = (f.CFrame * M.CFrame.new(b.Adornee.Position)).Position - f.Position
			if math.abs(o.X) > 0.5 or math.abs(o.Z) > 0.5 or o.Y < 15 or b.AutoLocalize ~= false or b.Size.Y.Offset < 14 then schief ..= f:GetAttribute("Nr") .. " " end
		end
	end
	pruefe("Schilder: Über jedem Portal mit Stimmen steht ihre Zahl (Mindestgröße, mittig darüber), über den anderen nichts", schilder[2] == "2 Stimmen" and schilder[6] == "1 Stimme" and schilder[7] == "3 Stimmen" and not (schilder[1] or schilder[3] or schilder[4] or schilder[5]) and schief == "", tostring(schilder[2]) .. ", " .. tostring(schilder[6]) .. ", " .. tostring(schilder[7]) .. " " .. schief)
	local _, _, zeile = Hud.bandBild(s, ich.UserId)
	s.meineStimme = nil
	local _, _, ohne = Hud.bandBild(s, ich.UserId)
	s.stimmen = { 0, 0, 0, 0, 0, 0, 0 }
	local _, _, leer = Hud.bandBild(s, ich.UserId)
	pruefe("Zeile oben: nennt die beliebtesten Spielarten, die meisten Stimmen zuerst; ohne Stimmen steht dort wie bisher, was zu tun ist", string.find(zeile, s.wahl[7].modusName .. ": 3", 1, true) == 1 and string.find(ohne, "Stimm ab", 1, true) == 1 and leer == "Tritt auf ein Portal und stimm ab", zeile .. " | " .. ohne .. " | " .. leer)
	neuerStand({ 0, 0, 0, 0, 0, 0, 0 })
	local uebrig = 0
	for _, f in halle:GetChildren() do
		local b = if f.Name == "PortalFeld" then f:FindFirstChild("PortalStimmen") else nil
		if b and b.Enabled then uebrig += 1 end
	end
	pruefe("Schilder: Ist die letzte Stimme weg, geht auch das Schild", WF ~= nil and uebrig == 0, uebrig)
	menue = nil
end)
print(if ok then "Alle " .. n .. " Prüfungen bestanden" else "FEHLGESCHLAGEN (" .. n .. " Prüfungen)")
if not ok then error("FEHLER in der Abstimmung") end
