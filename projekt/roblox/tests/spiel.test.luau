
-- ===== Ablauf-Test: Server und Spieler-Teil laufen in der Nachbildung mehrere Matches lang =====
local game, workspace = M.game, M.workspace
local geladen = {}
local knoten = {}
local function modul(pfad: string, eltern: any)
	local i = M.inst("ModuleScript", string.match(pfad, "[^/]+$"))
	i.Parent = eltern
	knoten[i] = pfad
	return i
end
local env
local function req(i: any)
	local pfad = knoten[i]
	assert(pfad, "require: unbekanntes Modul " .. tostring(i))
	if geladen[pfad] == nil then
		local f = MOD[pfad]
		setfenv(f, env(i))
		geladen[pfad] = f()
	end
	return geladen[pfad]
end
env = function(skript: any)
	return setmetatable({
		game = game, workspace = workspace, script = skript, require = req, Instance = M.Instance, Vector3 = M.Vector3, CFrame = M.CFrame,
		Color3 = M.Color3, UDim2 = M.UDim2, UDim = M.UDim, Vector2 = M.Vector2, TweenInfo = M.TweenInfo, ColorSequence = M.ColorSequence, NumberSequence = M.NumberSequence, NumberSequenceKeypoint = M.NumberSequenceKeypoint, ColorSequenceKeypoint = M.ColorSequenceKeypoint, Path2DControlPoint = M.Path2DControlPoint, NumberRange = M.NumberRange, PhysicalProperties = M.PhysicalProperties,
		Random = M.Random, RaycastParams = M.RaycastParams, OverlapParams = M.OverlapParams, Region3 = M.Region3, Enum = M.Enum, task = M.task, warn = M.warn, typeof = M.typeof,
		os = setmetatable({ clock = M.os.clock, time = M.os.time }, { __index = os }),
	}, { __index = _G })
end
local RS = game:GetService("ReplicatedStorage")
local sh = M.inst("Folder", "Shared")
sh.Parent = RS
for _, n in { "Uhr", "Takt", "Lochform", "Daten", "PerkDaten", "RaketenDaten", "FortschrittDaten", "ModellDaten", "SprachDaten", "Sprache", "StoffDaten", "InnenDaten", "Bildart", "BildPolar", "BildNeon", "BildRost", "BildStadt", "BildSperr", "BildHoehe", "BildTempel", "BildWueste", "BildEis", "BildLava", "BildFeldstoff", "BildFeld", "BildLobby", "Kartenbild", "RkFeld", "RkAlle", "RkBau", "RkRaum", "RkZusatz", "RkWaren", "KlPerks", "Regelfelder", "Regelnamen", "Spielwahl", "TdmDaten", "Regeln", "ZmLaden", "ZmMoebel", "ZmWaren", "ZmPlan", "ZmFormen", "ZmKarte", "ZmHerein", "Spielerei", "ZombieBau", "Hallenmass", "Parcours", "Portalmass", "Passmonat", "Fortschritt", "Gesten", "Ziele", "WaffenBau", "Lack", "SkinWerk", "SkinForm", "SkinTeil1", "SkinTeil2", "SkinTeil3", "SkinTeil4", "SkinKauf", "SkinBild", "HutBau", "Zier", "AbgangBahn", "Kaufteile", "Verkauf", "Neuheiten", "Codes", "AuraWerk", "AuraTeil1", "AuraTeil2", "AuraTeil3", "AuraTeil4", "AuraTeil6", "AuraTeil7", "AuraTeil5", "AuraKauf", "AuraBau", "AuraBild", "Form", "Bau", "BossWerk", "Bossform1", "Bossform2", "Bossform3", "Bossform4", "Hubschrauber", "BossBau", "Netz", "Truhen", "Truhenkasten", "Truhenform1", "Truhenform2", "Truhenform3", "Truhenform4", "Truhenform5", "Truhenbau" } do modul("shared/" .. n, sh) end
-- Die Tabellen der übrigen Sprachen (Ordner Shared/Sprachen) sind nur in tests/sprachen.sh dabei; ohne sie zeigt das Spiel Englisch
for pfad in MOD do
	if string.find(pfad, "^shared/Sprachen/") then
		if not sh:FindFirstChild("Sprachen") then M.inst("Folder", "Sprachen").Parent = sh end
		modul(pfad, sh:FindFirstChild("Sprachen"))
	end
end
local sv = M.inst("Folder", "Server")
sv.Parent = game:GetService("ServerScriptService")
for _, n in { "Pause", "Natur", "Raum", "Horizont", "Weltding", "Innenzeug", "Innenbild1", "Innenbild2", "Innenbild3", "Innenform", "Innen", "Kulisse", "Fassade", "Detail", "Hallenzeug", "Hallenbau", "Hallenkoloss", "Hallenzier", "Halle", "Portalbau", "Huelle", "ZmWege", "ZmRaeume", "ZmBau", "RkWege", "Spielereien", "Sprengung", "Karten", "Rundenregeln", "Lernen", "Spielweise", "Besitzer", "Kauf", "Kaufbeleg", "Ladenstand", "Codelager", "Freunde", "Ladenpruefung", "Spielstand", "Bossweg", "Bosstaten", "Bosse", "Kampf", "Wellen", "Zombies", "ZmKauf", "Granaten", "Raketen", "RkKauf", "Zusatz", "Rkmehr", "Klmehr", "Tdmmehr", "Privatwechsel", "Privattor", "Privat", "Bestenliste", "Lobby", "ZmZiele", "Fluchtboss", "Flucht", "Parcoursbau", "Parcourslauf" } do modul("server/" .. n, sv) end
local cl = M.inst("Folder", "Client")
cl.Parent = game:GetService("StarterPlayer")
for _, n in { "Leistungstest", "Abschussgefuehl", "Hauszier", "Sprengbild", "Pausenbild", "Fahrplan", "Mehr", "Minikarte", "Punktetafel", "Rkmehrbild", "Klmehrbild", "Tdmgestalt", "Tdmmehrbild", "Wurfhand", "Wurfziel", "Regelwahl", "Modusmenue", "Privatmenue", "Faehigkeiten", "Hauptmenue", "Text", "Leistung", "RkZier", "Kartenstoff", "Kartenlicht", "ZmLicht", "ZmSicht", "ZmEinbruch", "Weichfleck", "Laubwerk", "Anbauneon", "Anbaurost", "Anbaustadt", "Anbauteile", "Anbauhoehe", "Anbautempel", "Anbauwueste", "Anbaueis", "Anbaulava", "Anbau", "Leben", "Portalstoff", "Portalwelt", "Portalwirbel", "Portalmotiv", "Portalkrone", "Portalriss", "Portalbild", "Portalgang", "Wahlfeld", "Ton", "Klang", "Zmlaute", "Zmklang", "Glas", "Vollbild", "HudBild", "Hud", "Ansage", "Werk", "Buehne", "Seiten", "Lohn", "Kiste", "Truhenhilfe", "Truhenszene1", "Truhenszene2", "Truhenszene3", "Truhenszene4", "Truhenszene5", "Truhenfilm", "Goldschild", "Rang", "PerkBild", "Warenkarte", "ZmOrte", "Wurf", "Sprachwahl", "Besitzerseiten", "Besitzermenue", "Kauffenster", "Kaufkarte", "Kaufbild", "Laden", "Gui", "Effekte", "Haltung", "Zielbild", "Knallbild", "Knallton", "Rkfinale", "Rkknall", "Raketenbild", "Rkregung", "Basenbild", "Feldbild", "Kaufbau", "Lenkbild", "Basismenue", "Waffe", "Einstieg", "Regung", "Abgang", "Feuerwerk", "Aufsatz", "Besucher", "SkinLeben", "AuraLeben", "Zuschauen", "Bosston", "Bossflaeche", "Bosseffekt", "Bosshilfe", "Bossregung1", "Bossregung2", "Bossregung3", "Bossbild", "Boss", "Zmbild", "Fernleben", "Gelaende", "Feldland", "Ferne", "GraffitiForm", "GraffitiSchrift", "GraffitiBau", "GraffitiPinsel", "GraffitiBilder1", "GraffitiBilder2", "GraffitiBilder3", "Graffiti", "Wappen", "Wandbau", "Wandpolar", "Wandneon", "Wandrost", "Wandstadt", "Wandhoehe", "Wandtempel", "Wandwueste", "Wandeis", "Wandlava", "Mauerwerk", "Bodenlicht", "Mittelbild", "Zierwerk", "Sieger", "GestenLeiste", "Gestenhaltung", "Gesteneffekt", "Gestenwerk", "Gestenbild", "Kleinkram", "Effektkasten", "Spielereibild", "Effekthalle", "Effektkampf", "Rkstimmung", "ZmAusbau", "Bossregung4", "Hubbau", "Fluchtbild", "Parcoursbild" } do modul("client/" .. n, cl) end
-- Stoffe mit echten Bildern stehen in default.project.json, nicht in einem Skript: hier so hinstellen, wie Rojo es tut
for name in req(sh:FindFirstChild("StoffDaten")).VARIANTEN do
	M.inst("MaterialVariant", name).Parent = game:GetService("MaterialService")
end
local function skript(pfad: string, eltern: any)
	local s = M.inst("Script", "Main")
	s.Parent = eltern
	local f = MOD[pfad]
	setfenv(f, env(s))
	M.task.spawn(f)
end

local ok, n = true, 0
-- So viele Skins zeigt die Seite „Skins“ gerade: Pass-Skins, die erst noch kommen, stehen dort nicht
local function sichtbareSkins(wer: any): number
	local PF, zahl = geladen["shared/Fortschritt"], 0
	for i, s in geladen["shared/Daten"].SKINS do if not s.ps or PF.passGezeigt(i - 1, geladen["server/Spielstand"].von(wer).bp.s) then zahl += 1 end end
	return zahl
end
local function pruefe(name: string, b: any, mehr: any?)
	n += 1
	LETZTE_PRUEFUNG = name
	if not b then
		ok = false
		print("  ✗ " .. name .. (if mehr ~= nil then "  → " .. tostring(mehr) else ""))
	else
		print("  ✓ " .. name .. (if mehr ~= nil then "  (" .. tostring(mehr) .. ")" else ""))
	end
end
local verbotenGezeigt = 0
local function fehlerZeigen(wo: string)
	-- Was echtes Roblox ablehnt (falsche Eigenschaft, gesperrt, falscher Wert), auch wenn das Spiel den Fehler mit pcall schluckt: Dann fehlt dort still etwas
	if #M.verboten > verbotenGezeigt then
		ok = false
		print("  ✗ Das lehnt echtes Roblox ab, bei: " .. wo .. " (" .. (#M.verboten - verbotenGezeigt) .. ")")
		local gesehen: { [string]: boolean } = {}
		for i = verbotenGezeigt + 1, #M.verboten do
			if not gesehen[M.verboten[i]] then
				gesehen[M.verboten[i]] = true
				print("      " .. M.verboten[i])
			end
		end
		verbotenGezeigt = #M.verboten
	end
	if #M.fehler > 0 then
		ok = false
		print("  ✗ Laufzeitfehler bei: " .. wo .. " (" .. #M.fehler .. ")")
		local gesehen = {}
		for _, f in M.fehler do
			local kurz = string.sub(f, 1, 700)
			if not gesehen[kurz] then
				gesehen[kurz] = true
				print("      " .. kurz)
			end
		end
		table.clear(M.fehler)
	end
end

-- 1) Server starten, Spieler kommt dazu
M.workspace:SetAttribute("PauseStart", 180) -- die Pause vor dem ersten Match ist im Spiel 8 s; die Prüfungen davor brauchen rund 145 s, seit Laden und neue Lobby zusammen drin sind (mit Abstand wählen: 30 s waren einmal auf 0,1 s knapp)
-- Der Raketenkrieg dauert 6 Minuten (tests/modi.test.luau prüft das am laufenden Match). Hier bekommt er 12: Die Einzelprüfungen brauchen allein
-- fast 6 Minuten Spielzeit, danach sollen noch die Bots bauen und schießen.
local rkEcht
do
	local Re = req(sh:FindFirstChild("Regeln"))
	rkEcht = Re.RAK.ZEIT
	Re.RAK.ZEIT = 720
end
skript("server/Main", sv)
fehlerZeigen("Server-Start")
pruefe("Raketenkrieg: Die Spielzeit steht auf 6 Minuten", rkEcht == 360, rkEcht)
local ich = M.spieler("Tester", 1001, true)
game:GetService("Players").PlayerAdded:Fire(ich)
local zweiter = M.spieler("Gast", 1002)
game:GetService("Players").PlayerAdded:Fire(zweiter)
M.lauf(1)
fehlerZeigen("Spieler dazu")
local Kampf, Spielstand, Karten = geladen["server/Kampf"], geladen["server/Spielstand"], geladen["server/Karten"]
M.karte = function() return Karten.ordner end -- die Blöcke der Karte sind in der Nachbildung feste Wände
pruefe("Spielstand des Spielers geladen", Spielstand.von(ich) ~= nil)
-- Die ersten Schritte haben ihre eigene Prüfung (3b2); hier gelten sie als geschafft, damit ihre Coins nicht in die Preis-Prüfungen fallen
for _, s in geladen["shared/Fortschritt"].SCHRITTE do Spielstand.von(ich).ew[s.id] = true end

-- 2) Spieler-Teil starten
local standLetzt: any, profilLetzt: any = nil, nil
local Netz = geladen["shared/Netz"]
local kameraWert = "" -- was die Probe gesehen hat
local kameraProbe = false -- eigene Figur während der Siegerehrung (Match „dm“)
local portalePassen: any = nil -- prüft, ob die Portale zu den Aufgaben passen
local portalFehler, portalZahl, phaseVorher = {} :: { string }, 0, ""
local endeStand: any, endeZahl, endeAb = nil, 0, 0 -- Endmeldung mit dem Treppchen (Siegerehrung), wie oft und wann sie kam
Netz.holen("Stand").OnClientEvent:Connect(function(s)
	if standLetzt == nil or standLetzt.phase ~= s.phase then M.phaseSeit = M.jetzt() end
	standLetzt = s
	if portalePassen and s.phase == "pause" and phaseVorher == "ende" then
		portalZahl += 1
		local fest, sieben = M.portalFest(s)
		-- „TestModus“ (nur in Studio) legt gewollt alle sieben Portale auf eine Spielart
		local gezwungen = M.portalZwang and sieben == string.rep(M.portalZwang .. ", ", 6) .. M.portalZwang
		if not fest and not gezwungen then pruefe("Portale: Auch nach dem Match stehen alle sieben in fester Reihenfolge da", false, sieben) end
		local gut, text = portalePassen(s)
		if not gut then table.insert(portalFehler, text) end
	end
	phaseVorher = s.phase
	if s.podest then endeStand, endeZahl, endeAb = s, endeZahl + 1, M.jetzt() end
end)
Netz.holen("Profil").OnClientEvent:Connect(function(p) profilLetzt = p end)
modul("first/Ladetexte", game:GetService("ReplicatedFirst"))
skript("first/Ladebild", game:GetService("ReplicatedFirst"))
do
	local lb = ich:WaitForChild("PlayerGui"):FindFirstChild("Ladebild")
	pruefe("Ladebild: steht sofort da, das von Roblox ist weg", lb ~= nil and lb:FindFirstChild("Grund") ~= nil and M.ladebildWeg == true)
end
skript("client/Main", cl)
fehlerZeigen("Spieler-Teil Start")
-- Inszenierung mitzählen: Startkarten, „LOS!“, Zahlen 3-2-1 und Ranglisten aller Matches (geprüft wird am Ende)
local AnsageC, HudC = geladen["client/Ansage"], geladen["client/Hud"]
local insz = { karten = 0, los = 0, zahlen = {} :: { [string]: number }, rang = 0, rangChat = 0, danach = 0, sagen = {} :: { [string]: number }, falsch = "" }
do
	local start0, zahl0, rang0, sagen0 = AnsageC.start, AnsageC.zahl, AnsageC.rangliste, AnsageC.sagen
	AnsageC.start = function(s: any, uid: number, los: boolean)
		start0(s, uid, los)
		insz.karten += 1
		if AnsageC.karteTexte.modus.Text ~= s.modusName or not string.find(AnsageC.karteTexte.ziel.Text, "Dein Ziel: ", 1, true) or not AnsageC.karte.Visible then insz.falsch ..= tostring(s.modus) .. " " end
	end
	AnsageC.zahl = function(t: string, farbe: any, leicht: boolean?)
		zahl0(t, farbe, leicht)
		if t == "LOS!" then insz.los += 1 elseif not leicht then insz.zahlen[t] = (insz.zahlen[t] or 0) + 1 end
	end
	AnsageC.rangliste = function(s: any, uid: number)
		rang0(s, uid)
		insz.rang += 1
		if M.coreGui.Chat == false then insz.rangChat += 1 end
	end
	AnsageC.sagen = function(t: string, ...)
		insz.sagen[t] = (insz.sagen[t] or 0) + 1
		sagen0(t, ...)
	end
	AnsageC.nachRangliste(function() insz.danach += 1 end)
end
-- Die Gesten-Leiste öffnet nur in der Lobby, die Prüfungen am Ende laufen aber oft mitten in einem Match. So lange „tun“ läuft, steht ein Stellvertreter
-- des eigenen Roboters neben dem Boden der Halle (im Match ist sie abgebaut: Dann reicht ein leerer Boden). Der echte bleibt, wo er ist
insz.inDerHalle = function(tun: () -> ())
	local echter, halle = ich.Character, workspace:FindFirstChild("Lobby")
	local leer = if halle then nil else M.inst("Model", "Lobby")
	if leer then
		M.inst("Part", "Boden").Parent = leer
		leer.Parent = workspace
	end
	local da = M.inst("Model", "Stellvertreter")
	da.PrimaryPart = M.inst("Part", "HumanoidRootPart")
	da.PrimaryPart.Position = (halle or leer).Boden.Position + M.Vector3.new(0, 5, 0)
	ich.Character = da
	tun()
	ich.Character = echter
	if leer then leer:Destroy() end
end
M.lauf(1)
fehlerZeigen("Spieler-Teil erste Sekunde")
M.lauf(1.5)
pruefe("Ladebild: geht, sobald der Spieler-Teil bereit ist", ich:GetAttribute("Bereit") == true and ich:WaitForChild("PlayerGui"):FindFirstChild("Ladebild") == nil)
pruefe("Spieler-Teil bekommt Spielstand und Profil", standLetzt ~= nil and profilLetzt ~= nil)
do
	-- JEDE Spielart mit offener Aufgabe hat ihr Portal; geprüft gleich nach dem Beitritt und nach jedem Match
	local function passt(s: any, wer: { any }?): (boolean, string)
		-- Es zählen die Aufgaben aller, die da sind
		local da: { [string]: boolean } = {}
		local t = {}
		for _, w in s.wahl do
			table.insert(t, w.modus)
			da[w.modus] = true
		end
		local gut = true
		for _, sp in wer or game:GetService("Players"):GetPlayers() do
			for a in Spielstand.aufgabenArten(sp) do gut = gut and da[a] == true end
		end
		return gut, table.concat(t, ", ")
	end
	local gut, text = passt(standLetzt)
	pruefe("Portale: Jede Spielart mit offener Aufgabe ist dabei (nach dem Beitritt)", gut, text)
	portalePassen = passt
	-- Das Schild dazu schwebt über der Mitte des Portals und oberhalb seines Bildschirms (die Scheibe ist gekippt: ein einfacher Versatz landete daneben am Boden)
	local da, schief = 0, ""
	local arten, best, falsch = Spielstand.aufgabenArten(ich), 0, "" -- 2 = von heute, 1 = von dieser Woche
	for _, w in arten do best = math.max(best, w) end
	for _, feld in M.workspace:FindFirstChild("Lobby"):GetChildren() do
		local b = if feld.Name == "PortalFeld" then feld:FindFirstChild("PasstZurAufgabe") else nil
		if feld.Name == "PortalFeld" then
			local m = standLetzt.wahl[feld:GetAttribute("Nr")].modus
			if (b ~= nil and b.Enabled ~= false) ~= (best > 0 and arten[m] == best) then falsch ..= m .. " " end
		end
		if b and b.Enabled ~= false then
			da += 1
			local o = (feld.CFrame * M.CFrame.new(b.Adornee.Position)).Position - feld.Position
			if math.abs(o.X) > 0.5 or math.abs(o.Z) > 0.5 or o.Y < 34 or o.Y > 40 then schief = string.format("%.1f/%.1f/%.1f", o.X, o.Y, o.Z) end
		end
	end
	pruefe("Portale: Das Schild hängt an genau den Portalen, deren Spielart eine Aufgabe von heute voranbringt (gibt es keine: eine der Woche)", falsch == "", if falsch == "" then da .. " Schilder" else "falsch: " .. falsch)
	local braucht = next(arten) ~= nil
	pruefe("Portale: Das Schild „Passt zu deiner Aufgabe“ schwebt über der Mitte des passenden Portals", schief == "" and (da > 0 or not braucht), da .. " Schilder " .. schief)
end
M.portalFest = function(s: any): (boolean, string)
	-- immer dieselben sieben an denselben Plätzen, dahinter eine erlaubte Karte, keine Karte an zwei Portalen
	local Da = geladen["shared/Daten"]
	local t, da, gut = {}, {}, true
	for i, w in s.wahl do
		t[i] = w.modus
		if w.modus == "rk" then
			gut = gut and w.karteName == Da.RAKETENKARTE.n
		elseif w.modus == "zm" then
			gut = gut and w.karteName == geladen["shared/ZmKarte"].NAME and Da.KARTEN[w.karte] ~= nil
		else
			local k = Da.KARTEN[w.karte]
			gut = gut and k ~= nil and w.karteName == k.n and not da[w.karte] and not (k.big and w.modus == "kl") and (w.modus ~= "bz" or k.big == true)
			da[w.karte] = true
		end
	end
	local text = table.concat(t, ", ")
	return gut and text == "dm, tdm, gg, bz, kl, rk, zm", text
end
do
	local ok, text = M.portalFest(standLetzt)
	pruefe("Portale: Alle sieben Spielarten in fester Reihenfolge, jede mit einer erlaubten Karte, keine Karte doppelt (nach dem Beitritt)", ok, text)
end
pruefe("Phase am Anfang: Pause mit 7 Vorschlägen", standLetzt and standLetzt.phase == "pause" and #standLetzt.wahl == 7, standLetzt and standLetzt.phase)

-- 2b) Lobby: Spieler steht in der Halle, Abstimmen per Portal, Zeit läuft erst nach der ersten Stimme (im echten Spiel; hier gilt PauseStart)
local LobbyM = geladen["server/Lobby"]
pruefe("Lobby: Halle steht und der Spieler hat dort einen Roboter", LobbyM.da() and LobbyM.hat(ich) and LobbyM.hat(zweiter) and ich.Character ~= nil)
local lp = ich.Character and ich.Character.PrimaryPart
pruefe("Lobby: Roboter steht in der Halle (weit weg von den Karten)", lp ~= nil and (lp.Position - LobbyM.MITTE).Magnitude < LobbyM.RADIUS, lp and (lp.Position - LobbyM.MITTE).Magnitude)
local p2 = LobbyM.portal(2)
do
	local da, eng = 0, math.huge
	for i = 1, 7 do
		if LobbyM.portal(i) then da += 1 end
		for k = 1, i - 1 do
			if LobbyM.portal(i) and LobbyM.portal(k) then eng = math.min(eng, (LobbyM.portal(i) - LobbyM.portal(k)).Magnitude) end
		end
	end
	pruefe("Lobby: sieben Portale, und keine zwei Trittflächen berühren sich (Umkreis je 8,2)", da == 7 and LobbyM.portal(8) == nil and eng > 16.4, da .. string.format(", engster Abstand %.1f", eng))
end
-- Seit R-4.6 öffnet ein Portal nur das Menü der Spielart; erst dessen Knopf „Los“ stimmt ab
do
local portalRuf: number? = nil
local fireVorher = M.meta.METH.FireClient
M.meta.METH.FireClient = function(self, sp, a, b, ...)
	if self.Name == "Effekt" and a == "pr_portal" and sp == ich then portalRuf = b.nr end
	return fireVorher(self, sp, a, b, ...)
end
if ich.Character and p2 then ich.Character:PivotTo(M.CFrame.new(p2)) end
M.lauf(1.2)
pruefe("Lobby: Portal betreten öffnet das Menü für Vorschlag 2, stimmt aber noch nicht ab", portalRuf == 2 and standLetzt ~= nil and not standLetzt.meineStimme, tostring(portalRuf) .. ", Stimme " .. tostring(standLetzt and standLetzt.meineStimme))
local p3 = LobbyM.portal(3)
if ich.Character and p3 then ich.Character:PivotTo(M.CFrame.new(p3)) end
M.lauf(1.2)
pruefe("Lobby: anderes Portal öffnet das Menü für Vorschlag 3", portalRuf == 3, tostring(portalRuf))
M.meta.METH.FireClient = fireVorher
end
pruefe("Lobby: Stand sagt, dass die Pause ohne Wartezeit läuft (Test-Attribut)", standLetzt ~= nil and not standLetzt.wartet and standLetzt.rest > 5, standLetzt and standLetzt.rest)
-- Reset im Esc-Menü (Figur stirbt in der Lobby): sie wird nach kurzer Pause neu aufgestellt
local alteLobbyFigur = ich.Character
local lobbyHum = alteLobbyFigur and alteLobbyFigur:FindFirstChildOfClass("Humanoid")
if lobbyHum then lobbyHum.Health = 0 end
M.lauf(3)
local neueLobbyFigur = ich.Character
local neuHum = neueLobbyFigur and neueLobbyFigur:FindFirstChildOfClass("Humanoid")
pruefe("Lobby: nach „Reset“ steht eine neue, lebende Figur in der Halle", neueLobbyFigur ~= nil and neueLobbyFigur ~= alteLobbyFigur and neuHum ~= nil and neuHum.Health > 0 and LobbyM.hat(ich))
do -- Sicht: in der Halle von außen (man sieht den eigenen Roboter), Mauszeiger sichtbar
	M.lauf(0.6)
	local cam = workspace.CurrentCamera
	pruefe("Lobby: Kamera hinter dem eigenen Roboter, Mausrad 6 bis 20 Studs, Mauszeiger sichtbar",
		ich.CameraMode == M.Enum.CameraMode.Classic and ich.CameraMinZoomDistance == 6 and ich.CameraMaxZoomDistance == 20 and game:GetService("UserInputService").MouseIconEnabled == true,
		string.format("%s %s–%s", tostring(ich.CameraMode), tostring(ich.CameraMinZoomDistance), tostring(ich.CameraMaxZoomDistance)))
	-- Halle: eingerichtet, aber nichts davon steht im Weg oder fängt Klicks ab
	local halle = workspace:FindFirstChild("Lobby")
	local n, fest, statuen, podeste, leben, frei = 0, 0, 0, 0, halle and halle:FindFirstChild("Leben"), true
	local pc = 0 -- der Schrott-Parcours hat seine eigene Grenze (Teile je Stufe: parcours.sh)
	for _, m in (halle and halle:GetChildren() or {}) do if m.Name == "PcStation" then pc += 1 + #m:GetDescendants() end end
	for _, t in (halle and halle:GetDescendants() or {}) do
		n += 1
		if t.Name == "SchauSockel" then podeste += 1 end
		if t.Name == "Statue" and t:GetAttribute("Skin") then statuen += 1 end
		if t:IsA("BasePart") and t.CanCollide ~= false and t.Name ~= "Boden" then -- (die Nachbildung kennt den Vorgabewert nicht: nil heißt fest)
			fest += 1
			-- um den Platz zwischen Koloss und Portalen (Mitte bei 0/−4) muss man rundum laufen können
			local d = M.Vector3.new(t.Position.X - LobbyM.MITTE.X, 0, t.Position.Z - LobbyM.MITTE.Z + 4).Magnitude
			local oben = t.Position.Y - LobbyM.MITTE.Y + t.Size.Y / 2
			if d < 36 and oben > 1.5 and math.max(t.Size.X, t.Size.Z) < 30 then frei = false end
		end
	end
	pruefe("Lobby: eingerichtet (Kojen, 3 Schau-Podeste, 4 Denkmäler mit Skin, bewegte Teile), höchstens 7.600 Dinge und 1.600 im Parcours, Rundweg frei",
		n - pc > 3500 and n - pc <= 7600 and pc <= 1600 and podeste == 3 and statuen == 4 and leben ~= nil and #leben:GetChildren() >= 9 and frei,
		string.format("%d Dinge und %d im Parcours, %d fest, %d Podeste, %d Denkmäler, %d bewegt, frei %s", n - pc, pc, fest, podeste, statuen, leben and #leben:GetChildren() or 0, tostring(frei)))
end
pruefe("Lobby: kein Fadenkreuz, solange man dort nicht schießen kann", geladen["client/Gui"].kreuz.Visible == false)
fehlerZeigen("Lobby")

-- 3) Menü: jeden Reiter öffnen, kaufen, Code einlösen
local Gui = geladen["client/Gui"]
local reiterGut = true
for _, r in { "spielen", "arsenal", "skins", "aufgaben", "pass", "kisten", "fortschritt", "code" } do
	Gui.menu(true, r)
	M.lauf(0.2)
	fehlerZeigen("Menü-Reiter " .. r)
	if Gui.reiter ~= r then reiterGut = false end
end
pruefe("Menü: alle acht Reiter lassen sich öffnen", reiterGut)
-- alle Knöpfe in jedem Reiter einmal drücken (kaufen, ausrüsten, auswählen)
local pg = ich:WaitForChild("PlayerGui")
local gedrueckt = 0
for _, r in { "arsenal", "skins", "aufgaben", "pass", "kisten", "fortschritt", "code", "spielen" } do
	Gui.menu(true, r)
	M.lauf(0.1)
	for _, k in pg:GetDescendants() do
		if k.ClassName == "TextButton" and not rawget(k, "_weg") and not k:GetAttribute("Fest") then
			Gui.klickZeit = -1 -- der Test drückt alle Knöpfe im selben Augenblick: Doppeltipp-Schutz hier aussetzen
			k.Activated:Fire()
			gedrueckt += 1
		end
	end
	M.lauf(0.2)
	fehlerZeigen("Knöpfe im Reiter " .. r)
end
pruefe("Menü: Knöpfe gedrückt ohne Fehler", gedrueckt > 20, gedrueckt)
local Aktion = Netz.holen("Aktion")
local R, D = geladen["shared/Regeln"], geladen["shared/Daten"]
local p = Spielstand.von(ich)
local coinsVor = p.coins
Aktion:FireServer("code", R.dailyCode(R.tagNr(M.os.time())))
M.lauf(0.2)
pruefe("Daily-Code unter Level 25 abgelehnt", p.coins == coinsVor, p.coins)
p.xp = 0
for l = 1, 24 do p.xp += R.xpBedarf(l) end
Aktion:FireServer("code", "  " .. string.lower(R.dailyCode(R.tagNr(M.os.time()))) .. " ")
M.lauf(0.2)
pruefe("Daily-Code ab Level 25 gibt 1500 Coins", p.coins == coinsVor + 1500, p.coins - coinsVor)
Aktion:FireServer("code", R.dailyCode(R.tagNr(M.os.time())))
M.lauf(0.2)
pruefe("Daily-Code nur einmal am Tag", p.coins == coinsVor + 1500)

-- 3b) Fortschritt (R-0.6): Aufgaben, Blech-Pass, Kisten, Angebote, Level-Meilensteine, Prestige
do
	local F = geladen["shared/Fortschritt"]
	local FD = F.D
	local TAG = 86400
	local zeit0 = M.jetzt()
	local merk = { xp = p.xp, pr = p.pr, skin = p.skin }
	local function tu(...)
		Aktion:FireServer(...) -- kommt in der Nachbildung sofort an: Die Prüfungen verbrauchen keine Spielzeit (sonst liefe schon ein Match nebenher)
	end
	local function leer(tab: any): boolean
		return next(tab) == nil
	end
	local kisteDa: any = nil
	Netz.holen("Kiste").OnClientEvent:Connect(function(k) kisteDa = k end)
	local tag = R.tagNr(M.os.time())
	-- Aufgaben
	Spielstand.senden(ich)
	local nTag, nWoche = 0, 0
	for _, a in profilLetzt.aufgaben do
		if a.woche then nWoche += 1 else nTag += 1 end
	end
	pruefe("Aufgaben: 3 für den Tag und 3 für die Woche kommen beim Spieler an", nTag == 3 and nWoche == 3 and #p.bpq.ids == 3, nTag .. " + " .. nWoche)
	local ohne = true
	for _, t0 in { 0, 1, 2, 3, 4, 5, 6, 7, 30, 99, 200 } do
		M.zeitPlus = t0 * TAG
		Spielstand.senden(ich)
		for _, i in p.bpq.ids do
			if FD.TAGES[i + 1].k == "hardWins" then ohne = false end
		end
		for _, i in p.bpw.ids do
			if FD.WOCHEN[i + 1].k == "hardWins" then ohne = false end
		end
		local doppelt = p.bpq.ids[1] == p.bpq.ids[2] or p.bpq.ids[2] == p.bpq.ids[3] or p.bpq.ids[1] == p.bpq.ids[3]
		if doppelt then ohne = false end
	end
	pruefe("Aufgaben: an 11 Probetagen keine unlösbare und keine doppelte", ohne)
	M.zeitPlus = 0
	Spielstand.senden(ich)
	local q = FD.TAGES[p.bpq.ids[1] + 1]
	local qw = FD.WOCHEN[p.bpw.ids[1] + 1]
	local vor = { c = p.coins, g = p.gems, tok = p.bp.tok, kb = p.boxes.b + p.boxes.g + p.boxes.m }
	p.st[q.k] = (p.st[q.k] or 0) + q.v
	local e1 = Spielstand.abrechnen(ich, { modus = "dm", k = 0, d = 0, t = 5, online = false })
	local lohn = (q.c or 0)
	pruefe("Tagesaufgabe erledigt: Belohnung und Pass-Punkte kommen einmal", p.bpq.done[tostring(p.bpq.ids[1])] == true and p.coins - vor.c >= lohn and p.coins - vor.c < lohn + 200 and p.bp.tok - vor.tok >= q.tk and #e1.aufgaben >= 1,
		(p.coins - vor.c) .. " Coins (Aufgabe " .. lohn .. "), " .. (p.bp.tok - vor.tok) .. " Punkte (Aufgabe " .. q.tk .. ")")
	local c2, tok2 = p.coins, p.bp.tok
	local e2 = Spielstand.abrechnen(ich, { modus = "dm", k = 0, d = 0, t = 5, online = false })
	pruefe("Dieselbe Aufgabe zahlt kein zweites Mal", #e2.aufgaben == 0 and p.coins - c2 < 50 and p.bp.tok - tok2 < q.tk, (p.coins - c2) .. " Coins")
	pruefe("Ein Match von 5 Sekunden zählt nicht (keine Coins, kein Match-Zähler)", e2.zaehlt == false and e2.coins == 0)
	Spielstand.senden(ich)
	pruefe("Aufgabe steht beim Spieler als erledigt", profilLetzt.aufgaben[1].fertig == true and profilLetzt.aufgaben[1].ist == q.v)
	p.st[qw.k] = (p.st[qw.k] or 0) + qw.v
	local e3 = Spielstand.abrechnen(ich, { modus = "dm", k = 0, d = 0, t = 5, online = false })
	pruefe("Wochenaufgabe erledigt und ausgezahlt", p.bpw.done[tostring(p.bpw.ids[1])] == true and #e3.aufgaben >= 1, e3.aufgaben[1])
	-- neuer Tag: neue Tagesaufgaben bei 0, Wochenaufgaben bleiben; neue Woche: auch die neu
	M.zeitPlus = TAG
	Spielstand.senden(ich)
	pruefe("Neuer Tag: Tagesaufgaben neu und bei 0, Wochenaufgabe bleibt erledigt", p.bpq.d == tag + 1 and leer(p.bpq.done) and profilLetzt.aufgaben[1].ist == 0 and p.bpw.done[tostring(p.bpw.ids[1])] == true)
	M.zeitPlus = 7 * TAG
	Spielstand.senden(ich)
	pruefe("Neue Woche: Wochenaufgaben neu", leer(p.bpw.done) and p.bpw.w == F.wocheNr(tag + 7))
	M.zeitPlus = 0
	Spielstand.senden(ich)
	-- Blech-Pass
	local P0 = FD.PASS
	p.bp.tok, p.bp.cf, p.bp.cp, p.bp.own = 0, {}, {}, false
	p.coins, p.gems = 100, 0
	tu("passStufe", "coin")
	tu("passStufe", "gem")
	tu("passPlus", "coin")
	tu("passPlus", "gem")
	pruefe("Pass: ohne Geld kein Kauf", p.bp.tok == 0 and p.bp.own == false and p.coins == 100)
	p.coins = P0.stufePreis + P0.preis + 500
	tu("passStufe", "coin")
	pruefe("Pass: Stufe kaufen kostet 6.000 Coins", P0.stufePreis == 6000 and F.passStufe(p.bp.tok) == 1 and p.coins == P0.preis + 500, p.coins)
	tu("pass", "f", 2)
	tu("pass", "p", 1)
	pruefe("Pass: Stufe 2 und die Pass+-Reihe sind noch zu", leer(p.bp.cf) and leer(p.bp.cp) and p.coins == P0.preis + 500)
	tu("pass", "f", 1)
	local r1 = F.passLohn("f", 1)
	pruefe("Pass: Stufe 1 abholen gibt die Belohnung aus dem Spiel", p.bp.cf["1"] == true and r1.k == "c" and p.coins == P0.preis + 500 + r1.v, F.lohnText(r1))
	tu("pass", "f", 1)
	pruefe("Pass: dieselbe Stufe nicht zweimal", p.coins == P0.preis + 500 + r1.v)
	local cVor = p.coins
	tu("passPlus", "coin")
	pruefe("Pass+: kostet 34.000 Coins", P0.preis == 34000 and p.bp.own == true and p.coins == cVor - P0.preis, p.coins)
	p.gems = P0.juwelen
	tu("passPlus", "gem")
	pruefe("Pass+: kein zweiter Kauf in derselben Saison", p.gems == P0.juwelen)
	p.gems = P0.stufeJuwelen
	tu("passStufe", "gem")
	pruefe("Pass: Stufe kaufen kostet 30 Juwelen", F.passStufe(p.bp.tok) == 2 and p.gems == 0)
	p.bp.tok, p.gems = 3 * P0.punkte + 950, P0.stufeJuwelen
	tu("passStufe", "gem")
	pruefe("Pass: Beim Kauf einer Stufe bleiben die schon gesammelten Punkte", p.bp.tok == 4 * P0.punkte + 950, p.bp.tok)
	p.bp.tok = 5 * P0.punkte + 400
	Spielstand.senden(ich)
	pruefe("Pass: Stand beim Spieler (Stufe 5, Pass+)", profilLetzt.pass.stufe == 5 and profilLetzt.pass.own == true and profilLetzt.pass.tok == 5400)
	tu("pass", "f", 0)
	local alle = true
	for n = 1, 5 do
		if not p.bp.cf[tostring(n)] or not p.bp.cp[tostring(n)] then alle = false end
	end
	pruefe("Pass: „Alles abholen“ holt beide Reihen bis Stufe 5, nichts darüber", alle and p.bp.cf["6"] == nil and p.bp.cp["6"] == nil)
	-- jede der 100 Belohnungen lässt sich gutschreiben und als Text zeigen
	local gutA, gutB = true, 0
	for n = 1, P0.stufen do
		for _, spur in { "f", "p" } do
			local r = F.passLohn(spur, n, nil, "2027-01")
			if not r or type(F.lohnText(r)) ~= "string" or #F.lohnText(r) < 3 or (r.k ~= "c" and r.k ~= "gem" and r.k ~= "box" and r.k ~= "tok" and not (spur == "p" and n == P0.stufen and r.k == "i" and r.t == "s" and r.i == F.PASS_SKIN)) then gutA = false end
			if r and r.statt then gutB += 1 end
		end
	end
	pruefe("Pass: alle 100 Belohnungen sind Coins, Juwelen, Kisten oder Punkte, nur die letzte im Pass+ ist der mythische Skin", gutA, gutB .. " davon Ersatz (2.000 Coins, im Pass+ 700) für Teile, die es hier nicht gibt")
	p.bp.tok = P0.stufen * P0.punkte
	p.coins = P0.stufePreis
	tu("passStufe", "coin")
	pruefe("Pass: über Stufe 50 geht nichts", p.coins == P0.stufePreis and F.passStufe(p.bp.tok + 5000) == 50)
	-- Neuer Monat: Was in beiden Reihen noch offen war, wird gutgeschrieben (hier alles außer Stufe 1 frei)
	local soll = { c = 0, g = 0, k = 0 }
	for n = 1, P0.stufen do
		for _, spur in { "f", "p" } do
			local r = F.passLohn(spur, n, nil, "2027-01")
			if spur == "f" and n == 1 then continue end
			if r.k == "c" then soll.c += r.v elseif r.k == "gem" then soll.g += r.v elseif r.k == "box" then soll.k += (r.n or 1) end
		end
	end
	p.bp.own, p.bp.cf, p.bp.cp = true, { ["1"] = true }, {}
	p.coins, p.gems = 10, 5
	local kV0 = p.boxes.b + p.boxes.g + p.boxes.m + p.boxes.t
	M.zeitPlus = 31 * TAG
	Spielstand.senden(ich)
	pruefe("Neue Saison: Offene Pass-Belohnungen werden gutgeschrieben und gemeldet", p.coins == 10 + soll.c and p.gems == 5 + soll.g and p.boxes.b + p.boxes.g + p.boxes.m + p.boxes.t == kV0 + soll.k and type(profilLetzt.neuSaison) == "string",
		(p.coins - 10) .. " von " .. soll.c .. " Coins, " .. (p.gems - 5) .. " von " .. soll.g .. " Juwelen, Kisten " .. (p.boxes.b + p.boxes.g + p.boxes.m + p.boxes.t - kV0) .. " von " .. soll.k)
	local cN = p.coins
	Spielstand.senden(ich)
	pruefe("Neue Saison: genau einmal", p.coins == cN)
	pruefe("Neue Saison (neuer Monat): Pass beginnt bei 0, Pass+ ist weg", p.bp.tok == 0 and p.bp.own == false and leer(p.bp.cf) and profilLetzt.pass.s == "2027-01", profilLetzt.pass.s)
	M.zeitPlus = 0
	Spielstand.senden(ich)
	-- Kisten
	for _, art in F.KISTEN_ARTEN do
		p.boxes[art] = 1
		kisteDa = nil
		local cV, gV, tV, sV, hV = p.coins, p.gems, p.bp.tok, 0, 0
		for _ in p.skins do sV += 1 end
		for _ in p.huete do hV += 1 end
		local zV, zN = 0, 0 -- Auren und Schussfarben
		for _, l in { p.auren, p.schuesse } do for _ in l do zV += 1 end end
		tu("kiste", art)
		local sN, hN = 0, 0
		for _ in p.skins do sN += 1 end
		for _ in p.huete do hN += 1 end
		for _, l in { p.auren, p.schuesse } do for _ in l do zN += 1 end end
		local etwas = (p.coins - cV) + (p.gems - gV) + (p.bp.tok - tV) + (sN - sV) + (hN - hV) + (zN - zV)
		pruefe("Kiste „" .. FD.KISTEN[art].n .. "“: geöffnet, Inhalt gutgeschrieben und beim Spieler gezeigt",
			p.boxes[art] == 0 and kisteDa ~= nil and kisteDa.art == art and #kisteDa.inhalt >= 1 and etwas > 0 and Gui.kisteLetzte == kisteDa,
			kisteDa and (#kisteDa.inhalt .. " Zeilen: " .. kisteDa.inhalt[1].text))
		if art == "t" or art == "d" then
			local leg, juw, myth = false, false, 0
			for _, x in kisteDa.inhalt do
				if x.art == "i" and x.selten == "l" then leg = true end
				if x.selten == "m" then myth += 1 end
			end
			juw = p.gems > gV
			local teile = (sN - sV) + (hN - hV) + (zN - zV)
			pruefe(FD.KISTEN[art].n .. ": ein legendäres Teil (Skin, Hut, Aura oder Schussfarbe) und Juwelen sind dabei und gehören ihm" .. (if art == "d" then ", dazu genau eine mythische Aura" else ""),
				leg and juw and teile >= (if art == "d" then 2 else 1) and myth == (if art == "d" then 1 else 0), (p.gems - gV) .. " Juwelen, " .. teile .. " neue Teile, davon " .. (sN - sV) .. " Skins")
		end
		kisteDa = nil
		tu("kiste", art)
		pruefe("Kiste „" .. FD.KISTEN[art].n .. "“: ohne Kiste lässt sich nichts öffnen", kisteDa == nil and p.boxes[art] == 0)
	end
	M.lauf(0.6) -- der Server nimmt höchstens 20 Bitten je Sekunde an (Vorrat 40)
	Gui.menu(true, "kisten")
	fehlerZeigen("Reiter Kisten mit geöffneter Kiste")
	-- Hüte aus Kisten: Wer alle Skins hat, bekommt keinen Skin mehr, aber Hüte (dazu Auren und Schussfarben) – der Hut gehört einem dann und lässt sich ohne Coins aufsetzen
	do
		local skinsVor, hueteVor, hutVor, coinsVor, kgVor = p.skins, p.huete, p.hut, p.coins, p.kg
		local MD = geladen["shared/ModellDaten"]
		local alleSkins = {}
		for i0 in D.SKINS do alleSkins[tostring(i0 - 1)] = true end
		p.skins, p.huete, p.hut, p.kg = alleSkins, {}, 0, 0
		local hutNr: number? = nil
		local zeile = ""
		local namen: { [string]: boolean } = {}
		local skinDabei = false
		for _ = 1, 40 do
			p.boxes.m = 1
			kisteDa = nil
			-- direkt beim Server (nicht über die Leitung): bis zu 40 Kisten auf einmal würden sonst den Schutz vor Anfrage-Fluten auslösen
			Spielstand.aktion(ich, "kiste", "m")
			for _, x in (kisteDa and kisteDa.inhalt or {}) do
				if x.art == "i" and string.sub(x.text, 1, 5) == "Skin " then skinDabei = true end
				if x.art == "i" and string.sub(x.text, 1, 4) == "Hut " then
					zeile = x.text
					namen[x.text] = true
				end
			end
			for k in p.huete do hutNr = tonumber(k) end
			if hutNr then break end
		end
		p.coins = 0
		if hutNr then tu("hut", hutNr) end
		pruefe("Hut aus der Kiste: gehört dem Spieler, steht im Kisten-Film beim Namen und lässt sich ohne Coins aufsetzen",
			hutNr ~= nil and p.hut == hutNr and p.coins == 0 and not skinDabei and namen["Hut „" .. MD.HUETE[hutNr].n .. "“"] == true, zeile)
		-- Die Sammlung zählt die Hüte aus der Kiste mit: vorher (alle Skins, kein Hut) fehlten genau die Hüte, jetzt so viele weniger, wie Hüte dazukamen
		local hueteJetzt = 0
		for _ in p.huete do hueteJetzt += 1 end
		local function hatS(i: number): boolean return p.skins[tostring(i)] == true end
		local FS = geladen["shared/Fortschritt"]
		local ohneHut, alleTeile = FS.sammlung(hatS, function(_: number): boolean return false end)
		local mitHut = FS.sammlung(hatS, function(i: number): boolean return p.huete[tostring(i)] == true end)
		pruefe("Sammlung: Hüte aus der Kiste zählen mit (je Hut genau 1 mehr)", hueteJetzt >= 1 and mitHut - ohneHut == hueteJetzt and alleTeile - ohneHut == #MD.HUETE and #MD.HUETE >= 27,
			ohneHut .. " → " .. mitHut .. " von " .. alleTeile .. " mit " .. hueteJetzt .. " Hut/Hüten")
		p.skins, p.huete, p.hut, p.coins, p.kg = skinsVor, hueteVor, hutVor, coinsVor, kgVor
		kisteDa = nil
	end
	-- 2000 Kisten je Art: Anteile bleiben im Rahmen des Spiels (Plätze, Coins je Platz). Mit 400 lag die Blechkiste einmal durch Zufall über der Grenze (Startwert 1511)
	for _, art in F.KISTEN_ARTEN do
		local T = FD.KISTEN[art]
		local gut, teile = true, 0
		for _ = 1, 2000 do
			local coins = 0
			local inhalt = F.kiste(art, function() return false end)
			for _, r in inhalt do
				if r.k == "c" then coins += r.v end
				if r.k == "i" then
					teile += 1
					if D.SKINS[r.i + 1] == nil or D.SKINS[r.i + 1].bp then gut = false end
				end
			end
			if coins > T.drops * T.coin[2] or #inhalt < 1 then gut = false end
		end
		local erwartet = T.drops * T.item + (if art == "t" then 1 elseif art == "d" then 2 else 0)
		pruefe("2000 × " .. T.n .. ": Coins im Rahmen, keine Prestige-Skins, Teile je Kiste passen", gut and teile / 2000 > erwartet * 0.6 and teile / 2000 < erwartet * 1.3,
			string.format("%.2f Teile je Kiste (erwartet etwa %.2f)", teile / 2000, erwartet))
	end
	p.coins, p.gems, p.boxes.t = FD.TITAN.coin + 7, FD.TITAN.gem + 3, 0
	local PAUSE = geladen["shared/Truhen"].SPERRE + 0.1 -- so lange nimmt der Server keinen zweiten Kauf derselben Kiste an, auch nicht mit dem anderen Geld
	tu("titan", "coin")
	M.lauf(PAUSE)
	tu("titan", "gem")
	pruefe("Titan-Kiste kaufen: 50.000 Coins oder 250 Juwelen", FD.TITAN.coin == 50000 and p.boxes.t == 2 and p.coins == 7 and p.gems == 3)
	M.lauf(PAUSE)
	tu("titan", "coin")
	M.lauf(PAUSE)
	tu("titan", "gem")
	pruefe("Titan-Kiste: ohne Geld kein Kauf", p.boxes.t == 2 and p.coins == 7 and p.gems == 3)
	-- Angebote
	Spielstand.senden(ich)
	local an = profilLetzt.angebote
	pruefe("Angebote: 3 verschiedene am Tag", #an == 3 and an[1].id ~= an[2].id and an[2].id ~= an[3].id and an[1].id ~= an[3].id, an[1].n .. ", " .. an[2].n .. ", " .. an[3].n)
	local o = an[1]
	local feld = if o.cost[1] == "gem" then "gems" else "coins"
	p.coins, p.gems = 0, 0
	tu("angebot", o.id)
	pruefe("Angebot: ohne Geld kein Kauf", p.offB.l[o.id] == nil)
	p[feld] = o.cost[2] * 2
	local kV, tV = p.boxes.b + p.boxes.g + p.boxes.m, p.bp.tok
	local andere = if feld == "gems" then "coins" else "gems"
	tu("angebot", o.id)
	local bekommen = (p.boxes.b + p.boxes.g + p.boxes.m - kV) + (p.bp.tok - tV) + p[andere]
	pruefe("Angebot „" .. o.n .. "“: Preis abgezogen, Inhalt bekommen", p[feld] == o.cost[2] and bekommen > 0 and profilLetzt.angebote[1].gekauft == true, o.d)
	tu("angebot", o.id)
	pruefe("Angebot: nur einmal am Tag", p[feld] == o.cost[2])
	tu("angebot", "gibtsnicht")
	M.zeitPlus = TAG
	Spielstand.senden(ich)
	local frei = true
	for _, x in profilLetzt.angebote do
		if x.gekauft then frei = false end
	end
	pruefe("Angebote: am nächsten Tag wieder frei", frei)
	M.zeitPlus = 0
	-- Skin-Preise wie im Spiel
	local si = 0
	for i = 1, 43 do
		if not p.skins[tostring(i)] and F.skinPreis(i) > 0 then si = i break end
	end
	p.coins = F.skinPreis(si) - 1
	tu("skin", si)
	local nicht = p.skins[tostring(si)] == nil
	p.coins = F.skinPreis(si)
	tu("skin", si)
	pruefe("Skin kostet den Preis aus dem Spiel", nicht and p.skins[tostring(si)] == true and p.coins == 0 and p.skin == si, D.SKINS[si + 1].n .. ": " .. F.skinPreis(si) .. " Coins")
	-- Level-Meilensteine: Level 10 gibt eine Große Kiste, jedes 5. Level einen Skin
	p.pr = 0
	p.xp = 0
	for l = 1, 9 do p.xp += R.xpBedarf(l) end
	p.xp -= 1
	local gV, sV = p.boxes.g, 0
	for _ in p.skins do sV += 1 end
	local e4 = Spielstand.abrechnen(ich, { modus = "dm", k = 4, d = 400, hs = 1, bs = 2, t = 200, sieg = true, online = false })
	local sN = 0
	for _ in p.skins do sN += 1 end
	pruefe("Level 10: Große Kiste und ein geschenkter Skin", e4.levelNach >= 10 and e4.levelVor == 9 and p.boxes.g >= gV + 1 and sN == sV + 1 and #e4.extras >= 2, table.concat(e4.extras, " | "))
	pruefe("Gewertetes Match: Coins, Pass-Punkte und Medaille im Ergebnis", e4.zaehlt and e4.coins > 0 and e4.punkte == math.floor(e4.xp * P0.anteil + 0.5) and e4.medaille >= 1 and e4.medaille <= 4,
		e4.xp .. " XP, " .. e4.coins .. " Coins, " .. e4.punkte .. " Pass-Punkte, Medaille " .. FD.MEDAILLE.name[e4.medaille])
	-- Prestige
	p.xp = R.xpMax() - 1
	p.pr, p.prw = 0, {}
	tu("prestige")
	pruefe("Prestige: unter Level 100 nicht möglich", p.pr == 0 and p.xp == R.xpMax() - 1 and profilLetzt.prestigeGeht == false)
	p.xp = R.xpMax()
	Spielstand.senden(ich)
	pruefe("Prestige: auf Level 100 angeboten", profilLetzt.prestigeGeht == true and profilLetzt.level == 100)
	Gui.menu(true, "fortschritt")
	fehlerZeigen("Reiter Profil mit Prestige-Angebot")
	local jV, mV = p.gems, p.boxes.m
	local rangPlus = if F.rangNr(101) > F.rangNr(100) then FD.RANG_JUWELEN else 0
	tu("prestige")
	local ps = F.prestigeSkin(1)
	pruefe("Prestige 1: zurück auf Level 1, 50 Juwelen, Mega-Kiste und Prestige-Skin", p.pr == 1 and p.xp == 0 and p.gems == jV + 50 + rangPlus and p.boxes.m == mV + 1 and p.skins[tostring(ps)] == true and Spielstand.level(ich) == 101,
		"Skin " .. D.SKINS[ps + 1].n .. ", Gesamtlevel " .. Spielstand.level(ich))
	pruefe("Prestige: Rang und Anzeige hängen am Gesamtlevel", profilLetzt.gesamt == 101 and profilLetzt.level == 1 and profilLetzt.pr == 1 and profilLetzt.rang == R.rang(101).n, profilLetzt.rang)
	tu("skin", ps)
	tu("skin", F.prestigeSkin(2))
	pruefe("Prestige-Skin: der eigene lässt sich wählen, ein fremder nicht kaufen", p.skin == ps and p.skins[tostring(F.prestigeSkin(2))] == nil)
	-- dieselbe Stufe noch einmal (z. B. nach einem Fehler im Stand): keine zweite Belohnung
	p.pr, p.xp = 0, R.xpMax()
	jV, mV = p.gems, p.boxes.m
	tu("prestige")
	pruefe("Prestige: Belohnung einer Stufe nur einmal", p.pr == 1 and p.gems == jV + rangPlus and p.boxes.m == mV)
	p.pr, p.xp = 9, R.xpMax()
	jV = p.gems
	local rang10 = if F.rangNr(1001) > F.rangNr(1000) then FD.RANG_JUWELEN else 0
	tu("prestige")
	pruefe("Prestige 10: 200 Juwelen", p.pr == 10 and p.gems == jV + 200 + rang10, p.gems - jV)
	p.xp = R.xpMax()
	tu("prestige")
	pruefe("Prestige: nach Stufe 10 ist Schluss", p.pr == 10 and p.xp == R.xpMax() and profilLetzt.prestigeGeht == false)
	-- Die Rückfrage gilt nur, solange die Seite offen ist: Wer einmal tippt, weggeht und wiederkommt, wird wieder zuerst gefragt
	do
		local function prestigeKnopf(): any
			for _, o in ich:WaitForChild("PlayerGui"):GetDescendants() do
				if o:IsA("TextButton") and (o.Text == "Prestige starten" or o.Text == "Wirklich? Nochmal") then return o end
			end
			return nil
		end
		for _, weg in { "Menü zu", "andere Seite" } do
			p.pr, p.xp = 0, R.xpMax()
			Spielstand.senden(ich)
			Gui.menu(true, "fortschritt")
			M.lauf(0.4)
			prestigeKnopf().Activated:Fire()
			M.lauf(0.4)
			local gefragt = prestigeKnopf().Text == "Wirklich? Nochmal"
			if weg == "Menü zu" then Gui.menu(false) else Gui.menu(true, "spielen") end
			M.lauf(0.4)
			Gui.menu(true, "fortschritt")
			M.lauf(0.4)
			local wieder = prestigeKnopf().Text
			prestigeKnopf().Activated:Fire()
			M.lauf(0.4)
			pruefe("Prestige-Rückfrage verfällt: " .. weg, gefragt and wieder == "Prestige starten" and p.pr == 0, wieder .. ", Prestige " .. p.pr)
			Gui.menu(false)
			M.lauf(0.4)
		end
		p.pr, p.xp = 10, R.xpMax()
		Spielstand.senden(ich)
	end
	-- XP über Level 100 werden zu Coins
	local cV2 = p.coins
	local b5 = F.belohnung({ modus = "dm", k = 4, d = 400, t = 200, sieg = true, online = false })
	local e5 = Spielstand.abrechnen(ich, { modus = "dm", k = 4, d = 400, t = 200, sieg = true, online = false })
	pruefe("Auf Level 100: XP werden zu Coins statt verloren zu gehen", p.xp == R.xpMax() and e5.coins == F.matchCoins(b5.coins, 100) + F.ueberlauf(b5.xp, b5.cf) + (if e5.spielart then e5.spielart.c else 0) and F.ueberlauf(b5.xp, b5.cf) > 0 and p.coins - cV2 >= e5.coins, e5.coins .. " Coins, davon " .. F.ueberlauf(b5.xp, b5.cf) .. " aus XP")
	-- jeden Knopf der neuen Reiter einmal drücken, mit vollem Stand
	p.coins, p.gems = 500000, 2000
	p.boxes = { b = 2, g = 2, m = 2, t = 2 }
	p.bp.tok = 12 * P0.punkte
	Spielstand.senden(ich)
	local dr = 0
	-- die Leiste links, die Reiter über der Seite, „Zurück“ und „×“ führen nur weg
	local function fuehrtWeg(k: any): boolean
		return string.sub(k.Name, 1, 8) == "Bereich_" or string.sub(k.Name, 1, 6) == "Seite_" or k.Name == "Zurueck" or k.Name == "Zu"
	end
	local kistenVor = p.boxes.b + p.boxes.g + p.boxes.m
	kisteDa = nil
	for _, r in { "aufgaben", "pass", "kisten", "kistenkauf", "tagesshop", "skins", "erfolge", "einstellungen", "fortschritt" } do
		Gui.menu(true, r)
		-- nach jedem Druck baut sich die Seite neu: deshalb jedes Mal frisch suchen und den i-ten Knopf der Seite nehmen (ohne Reiter-Leiste)
		for i = 1, 60 do
			local nr, ziel = 0, nil
			if Gui.reiter ~= r then Gui.menu(true, r) end -- manche Knöpfe führen auf eine andere Seite
			for _, k in pg:GetDescendants() do
				if k.ClassName == "TextButton" and not rawget(k, "_weg") and not fuehrtWeg(k) and not k:GetAttribute("Fest") then
					nr += 1
					if nr == i then ziel = k end
				end
			end
			if not ziel then break end
			Gui.klickZeit = -1 -- Doppeltipp-Schutz des Menüs (0,3 s) hier aussetzen, sonst dauert der Durchgang länger als die Pause
			ziel.Activated:Fire()
			M.lauf(0.06) -- ein Mensch klickt nicht schneller (der Server begrenzt Aktionen auf 20 je Sekunde)
			if Gui.kaufFrage then -- teurer Kauf: Der zweite Tipp bestätigt
				for _, k in pg:GetDescendants() do
					if k.ClassName == "TextButton" and not rawget(k, "_weg") and k.Text == "Wirklich? Nochmal" then ziel = k end
				end
				Gui.klickZeit = -1
				ziel.Activated:Fire()
				M.lauf(0.06)
			end
			dr += 1
		end
		fehlerZeigen("Knöpfe im Reiter " .. r .. " (voller Stand)")
	end
	pruefe("Neue Reiter: Knöpfe gedrückt ohne Fehler, Käufe kommen an", dr > 40 and p.bp.own == true and p.coins < 500000 and kisteDa ~= nil and Gui.kisteLetzte == kisteDa and not leer(p.bp.cf),
		dr .. " Knöpfe, Pass+ " .. tostring(p.bp.own) .. ", Coins " .. p.coins .. ", Kisten vorher " .. kistenVor .. ", Blechkisten jetzt " .. p.boxes.b)
	-- Blech-Pass: Schiene mit Bildern – Bereites leuchtet und lässt sich dort abholen, Geholtes und Späteres nicht
	do
		p.bp.tok, p.bp.own, p.bp.cf, p.bp.cp = 6 * P0.punkte + 500, false, { ["1"] = true, ["2"] = true }, {}
		Spielstand.senden(ich)
		Gui.menu(true, "pass")
		local function such(name: string): any
			for _, o in pg:GetDescendants() do
				if o.Name == name and not rawget(o, "_weg") then return o end
			end
			return nil
		end
		local function sagt(o: any, was: string): boolean
			for _, x in o and o:GetDescendants() or {} do
				if x.ClassName == "TextLabel" and (x:GetAttribute("TextDe") or x.Text) == was then return true end
			end
			return false
		end
		local da = such("PassSchiene") ~= nil and sagt(such("Lohn_f3"), "Abholen") and sagt(such("Lohn_f8"), "ab Stufe 8") and sagt(such("Lohn_p5"), "mit Pass+") and such("Lohn_f" .. P0.stufen) ~= nil and such("Lohn_f1") == nil
		M.lauf(0.3)
		local c0 = p.coins
		Gui.klickZeit = -1
		such("Lohn_f3").Activated:Fire()
		M.lauf(0.1)
		local geholt = p.bp.cf["3"] ~= nil and p.coins > c0 and sagt(such("Lohn_f3"), "Geholt")
		local c1 = p.coins
		such("Lohn_f8").Activated:Fire()
		such("Lohn_p5").Activated:Fire()
		M.lauf(0.1)
		pruefe("Blech-Pass als Schiene: Bereites holt ein Klick ab, Späteres und Pass+ ohne Freischaltung nicht, die letzte Stufe ist immer zu sehen", da and geholt and p.coins == c1 and p.bp.cf["8"] == nil and p.bp.cp["5"] == nil,
			tostring(da) .. " / " .. tostring(geholt) .. " / " .. c0 .. " → " .. p.coins)
		-- Stufe 40, nur vorne ist noch etwas offen: Die Schiene beginnt dort und bleibt beim Abholen stehen, solange im gezeigten Stück etwas offen ist.
		-- Ist alles abgeholt, zeigt sie den Bereich um Stufe 40 (bis R-1.5 blieb sie bei Stufe 1 hängen, bis man das Menü schloss)
		do
			local tok0, cf0 = p.bp.tok, p.bp.cf
			p.bp.tok, p.bp.cf = 40 * P0.punkte, {}
			for i = 1, 40 do
				if i ~= 1 and i ~= 5 then p.bp.cf[tostring(i)] = true end
			end
			Gui.menu(false)
			Spielstand.senden(ich)
			M.lauf(0.1)
			Gui.menu(true, "pass")
			local function zeigt(a: number, b: number): boolean return such("Lohn_f" .. a) ~= nil and such("Lohn_f" .. b) ~= nil end
			local function holen1(name: string)
				M.lauf(0.3)
				Gui.klickZeit = -1
				such(name).Activated:Fire()
				M.lauf(0.1)
			end
			local vorne = zeigt(1, 5) and such("Lohn_f40") == nil
			holen1("Lohn_f1")
			local bleibt = p.bp.cf["1"] ~= nil and zeigt(1, 5) and such("Lohn_f40") == nil
			holen1("Lohn_f5")
			local weiter = p.bp.cf["5"] ~= nil and zeigt(39, 40) and zeigt(41, P0.stufen) and such("Lohn_f1") == nil
			-- Stufe 16, offen sind 1, 15 und 16: Auch die letzte gezeigte Stufe hält die Schiene fest (bis R-1.6 sprang sie nach 15 auf 16)
			p.bp.tok, p.bp.cf = 16 * P0.punkte, {}
			for i = 2, 14 do p.bp.cf[tostring(i)] = true end
			Gui.menu(false)
			Spielstand.senden(ich)
			M.lauf(0.1)
			Gui.menu(true, "pass")
			holen1("Lohn_f1")
			holen1("Lohn_f15")
			local fest15 = p.bp.cf["15"] ~= nil and zeigt(1, 16)
			holen1("Lohn_f16")
			pruefe("Blech-Pass als Schiene: Sie rutscht auch nicht weg, wenn nur noch die letzte gezeigte Stufe offen ist", fest15 and p.bp.cf["16"] ~= nil and zeigt(1, 16), tostring(fest15))
			pruefe("Blech-Pass als Schiene: Auf Stufe 40 bleibt sie beim Abholen stehen; ist alles abgeholt, zeigt sie den Bereich um Stufe 40", vorne and bleibt and weiter, tostring(vorne) .. " / " .. tostring(bleibt) .. " / " .. tostring(weiter))
			p.bp.tok, p.bp.cf = tok0, cf0
			Gui.menu(false)
			Spielstand.senden(ich)
			M.lauf(0.1)
			Gui.menu(true, "pass")
		end
		fehlerZeigen("Blech-Pass als Schiene")
		p.bp.own = true
	end
	-- alter Spielstand aus R-0.5 (ohne die neuen Felder) wird ergänzt, nichts geht verloren
	M.lager["u1003"] = { v = 1, coins = 777, gems = 4, xp = 1234, wf = { blaster = true }, auf = {}, wp = { 1, 0, 0, 0, 0, 0, 0 }, weste = {}, helm = {}, skins = { ["0"] = true, ["3"] = true }, skin = 3,
		st = { kills = 9, wins = 2, matches = 5, hs = 1, dmg = 900, zmK = 0, zmBest = 0, bestS = 3, tode = 4 }, ach = {}, dly = -1 }
	local alt = M.spieler("Altstand", 1003)
	game:GetService("Players").PlayerAdded:Fire(alt)
	M.lauf(0.06)
	fehlerZeigen("Alter Spielstand")
	local pa = Spielstand.von(alt)
	pruefe("Alter Spielstand: Coins, XP, Skins bleiben; Kisten, Pass, Aufgaben, Prestige kommen dazu",
		pa ~= nil and pa.coins == 777 and pa.xp == 1234 and pa.skins["3"] == true and pa.st.kills == 9 and pa.boxes.b == 0 and pa.pr == 0 and pa.bp.tok == 0 and #pa.bpq.ids == 3 and #pa.bpw.ids == 3)
	game:GetService("Players").PlayerRemoving:Fire(alt)
	alt.Parent = nil
	M.lauf(0.06)
	fehlerZeigen("Alter Spielstand geht")
	-- kaputte Felder im Stand werden repariert
	M.lager["u1004"] = { coins = 50, xp = 0, boxes = { b = -3, g = "x" }, bp = "kaputt", bpq = { d = "x" }, pr = 99, offB = 5 }
	local kap = M.spieler("Kaputt", 1004)
	game:GetService("Players").PlayerAdded:Fire(kap)
	M.lauf(0.06)
	fehlerZeigen("Kaputter Spielstand")
	local pk = Spielstand.von(kap)
	pruefe("Kaputter Spielstand wird repariert", pk ~= nil and pk.boxes.b == 0 and pk.boxes.g == 0 and pk.pr == 10 and pk.bp.tok == 0 and type(pk.offB.l) == "table", pk and pk.pr)
	game:GetService("Players").PlayerRemoving:Fire(kap)
	kap.Parent = nil
	M.lauf(0.06)
	-- Inhalte kaputt (Texte statt Zahlen, NaN, fremder Skin): nichts davon darf später Rechenfehler auslösen
	M.lager["u1005"] = { coins = 50, xp = 0, skin = 7, st = { kills = 0 / 0, matches = "x", wins = math.huge }, bpq = { d = 5, ids = { "x", 2 }, b = { matches = "x" }, done = {} },
		bpw = { w = 1, ids = { 1 }, b = { matches = 0 / 0 }, done = {} } }
	local kap2 = M.spieler("Kaputt2", 1005)
	game:GetService("Players").PlayerAdded:Fire(kap2)
	M.lauf(0.06)
	local p2 = Spielstand.von(kap2)
	local sauber = p2 ~= nil and p2.skin == 0 and p2.st.kills == 0 and p2.st.matches == 0 and p2.st.wins == 0 and type(p2.bpq.ids[1]) ~= "string" and type(p2.bpw.b.matches) == "number" and p2.bpw.b.matches == p2.bpw.b.matches
	local aok = pcall(function()
		Spielstand.senden(kap2)
		Spielstand.abrechnen(kap2, { modus = "dm", k = 3, d = 1, hs = 0, bs = 0, t = 120, tode = 1, sieg = false, online = false, r = 0 })
	end)
	pruefe("Kaputte Inhalte im Stand (Text/NaN/fremder Skin) werden bereinigt und lösen keinen Fehler aus", sauber and aok, tostring(p2 and p2.skin) .. "/" .. tostring(aok))
	fehlerZeigen("Kaputte Inhalte")
	game:GetService("Players").PlayerRemoving:Fire(kap2)
	kap2.Parent = nil
	M.lauf(0.06)
	-- Ladefehler: Spiel läuft weiter, es wird nichts gespeichert, der Spieler bekommt eine Warnung
	M.ladenFehler = true
	local schreibVor = M.lagerSchreiben or 0
	local kap3 = M.spieler("Kaputt3", 1006)
	game:GetService("Players").PlayerAdded:Fire(kap3)
	M.lauf(6)
	M.ladenFehler = false
	local p3 = Spielstand.von(kap3)
	game:GetService("Players").PlayerRemoving:Fire(kap3)
	kap3.Parent = nil
	M.lauf(0.06)
	pruefe("Ladefehler: Spieler bekommt trotzdem einen Stand, nichts wird gespeichert", p3 ~= nil and (M.lagerSchreiben or 0) == schreibVor and M.lager["u1006"] == nil, tostring(M.lagerSchreiben) .. "/" .. tostring(schreibVor))
	-- Sitzungssperre: Immer nur ein Server schreibt den Stand eines Spielers
	do
		local Sp = game:GetService("Players")
		local function kommt(name: string, id: number, warte: number): any
			local s = M.spieler(name, id)
			Sp.PlayerAdded:Fire(s)
			M.lauf(warte)
			return s
		end
		local function geht(s: any)
			Sp.PlayerRemoving:Fire(s)
			s.Parent = nil
			M.lauf(0.06)
		end
		-- a) Laden trägt diesen Server ein, Speichern erneuert, Gehen gibt frei
		M.lager["u1010"] = { coins = 100, xp = 0 }
		local a = kommt("Sperre1", 1010, 0.06)
		local eingetragen = M.lager["u1010"].sitz ~= nil and M.lager["u1010"].sitz.id == Spielstand.SITZ
		Spielstand.von(a).coins = 150
		Spielstand.speichern(a)
		local gespeichert = M.lager["u1010"].coins == 150 and M.lager["u1010"].sitz.id == Spielstand.SITZ
		-- b) Ein anderer Server hat übernommen und weitergespielt: Dieser Server darf dessen Stand nicht überschreiben
		M.lager["u1010"].sitz = { id = "anderer-server", t = M.os.time() }
		M.lager["u1010"].coins = 999
		Spielstand.von(a).coins = 5
		Spielstand.speichern(a)
		local geschuetzt = M.lager["u1010"].coins == 999 and M.lager["u1010"].sitz.id == "anderer-server"
		geht(a)
		local auchBeimGehen = M.lager["u1010"].coins == 999 and M.lager["u1010"].sitz ~= nil
		pruefe("Sitzungssperre: Laden trägt den Server ein, Speichern erneuert; hat ein anderer Server übernommen, wird dessen Stand nicht überschrieben (auch nicht beim Gehen)",
			eingetragen and gespeichert and geschuetzt and auchBeimGehen, tostring(eingetragen) .. " " .. tostring(gespeichert) .. " " .. tostring(geschuetzt) .. " " .. tostring(auchBeimGehen))
		-- c) Gehen gibt den Eintrag frei
		M.lager["u1011"] = { coins = 20, xp = 0 }
		local b = kommt("Sperre2", 1011, 0.06)
		Spielstand.von(b).coins = 70
		geht(b)
		pruefe("Sitzungssperre: Beim Gehen wird gespeichert und der Eintrag gelöscht", M.lager["u1011"].coins == 70 and M.lager["u1011"].sitz == nil, tostring(M.lager["u1011"].coins))
		-- d) Der alte Server speichert noch: warten, bis er freigibt – dann mit seinem letzten Stand weiter
		-- (im Spiel 6 Versuche im Abstand von 3 s; hier 0,2 s, damit die Prüfung in die Pause vor dem ersten Match passt)
		local wartenAlt = Spielstand.SPERRE.warten
		Spielstand.SPERRE.warten = 0.2
		M.lager["u1012"] = { coins = 10, xp = 0, sitz = { id = "alter-server", t = M.os.time() } }
		local c = kommt("Sperre3", 1012, 0.3)
		local wartet = Spielstand.von(c) == nil
		M.lager["u1012"] = { coins = 444, xp = 0 } -- der alte Server hat fertig gespeichert und freigegeben
		M.lauf(0.4)
		local pc = Spielstand.von(c)
		pruefe("Sitzungssperre: Hält der alte Server den Stand noch, wartet das Laden und nimmt dann dessen letzten Stand", wartet and pc ~= nil and pc.coins == 444 and M.lager["u1012"].sitz.id == Spielstand.SITZ, tostring(wartet) .. " / " .. tostring(pc and pc.coins))
		geht(c)
		-- e) Der alte Server meldet sich nie (abgestürzt): nach 6 Versuchen übernehmen; ein veralteter Eintrag (über 5 min) hält gar nicht auf
		M.lager["u1013"] = { coins = 33, xp = 0, sitz = { id = "toter-server", t = M.os.time() } }
		local d = kommt("Sperre4", 1013, 0.9)
		local nochNicht = Spielstand.von(d) == nil
		M.lauf(0.6)
		local pd = Spielstand.von(d)
		M.lager["u1014"] = { coins = 44, xp = 0, sitz = { id = "uralter-server", t = M.os.time() - 600 } }
		local e = kommt("Sperre5", 1014, 0.06)
		local pe = Spielstand.von(e)
		pruefe("Sitzungssperre: Abgestürzter Server – nach sechs Versuchen (im Spiel 18 s) wird übernommen; ein Eintrag, der älter als 5 min ist, hält nicht auf",
			nochNicht and pd ~= nil and pd.coins == 33 and M.lager["u1013"].sitz.id == Spielstand.SITZ and pe ~= nil and pe.coins == 44, tostring(nochNicht) .. " / " .. tostring(pd and pd.coins) .. " / " .. tostring(pe and pe.coins))
		geht(d)
		geht(e)
		-- f) Der Eintrag ist wieder frei, aber der Stand wurde inzwischen woanders neu geladen (höhere Sitzungsnummer) und dort gespeichert:
		-- ein verspätetes Speichern von hier darf ihn nicht überschreiben, und der Spieler bekommt Bescheid
		M.lager["u1015"] = { coins = 10, xp = 0 }
		local f = kommt("Sperre6", 1015, 0.06)
		local nrHier = M.lager["u1015"].sn
		M.lager["u1015"] = { coins = 777, xp = 0, sn = nrHier + 1 }
		Spielstand.von(f).coins = 1
		local meldVor = M.gesendet.Meldung or 0
		Spielstand.speichern(f)
		local bescheid = (M.gesendet.Meldung or 0) > meldVor
		Spielstand.speichern(f)
		pruefe("Sitzungssperre: Wurde der Stand inzwischen woanders neu geladen (Eintrag schon wieder frei), überschreibt ein verspätetes Speichern ihn nicht; der Spieler bekommt Bescheid",
			nrHier == 1 and M.lager["u1015"].coins == 777 and M.lager["u1015"].sitz == nil and bescheid, tostring(nrHier) .. " / " .. tostring(M.lager["u1015"].coins) .. " / " .. tostring(bescheid))
		geht(f)
		-- g) Nach dem Speichern zum Abschied schreibt für diese Sitzung nichts mehr (ein verspäteter Versuch trüge den Server sonst wieder ein)
		M.lager["u1017"] = { coins = 10, xp = 0 }
		local g = kommt("Sperre7", 1017, 0.06)
		Spielstand.von(g).coins = 60
		Spielstand.speichern(g, true)
		Spielstand.von(g).coins = 61
		Spielstand.speichern(g)
		pruefe("Sitzungssperre: Nach dem Speichern zum Abschied trägt ein späteres Speichern den Server nicht wieder ein", M.lager["u1017"].coins == 60 and M.lager["u1017"].sitz == nil, tostring(M.lager["u1017"].coins))
		geht(g)
		Spielstand.SPERRE.warten = wartenAlt
		fehlerZeigen("Sitzungssperre")
	end
	-- zurück auf einen normalen Stand für die Matches
	p.xp, p.pr, p.skin = merk.xp, merk.pr, merk.skin
	p.bp.tok, p.bp.cf, p.bp.cp = 0, {}, {}
	p.st.matches = 0
	Spielstand.senden(ich)
	Gui.menu(true, "code")
	fehlerZeigen("Fortschritt-Prüfungen Ende")
	pruefe("Fortschritt-Prüfungen laufen in der Pause vor dem ersten Match", M.jetzt() - zeit0 < 60 and standLetzt.phase == "pause", string.format("%.2f s", M.jetzt() - zeit0))
	-- Teure Käufe fragen nach wie das Prestige: Titan-Kiste, Pass+, Pass-Stufe – zwei Tipps, eine Kiste
	do
		local vor = { pr = p.pr, xp = p.xp, coins = p.coins, gems = p.gems, t = p.boxes.t, tok = p.bp.tok, own = p.bp.own }
		local function knopf(t: string): any
			for _, o in ich:WaitForChild("PlayerGui"):GetDescendants() do
				if o:IsA("TextButton") and not rawget(o, "_weg") and (o:GetAttribute("TextDe") or o.Text) == t then return o end
			end
			return nil
		end
		local function tippe(o: any)
			Gui.klickZeit = -1
			if o then o.Activated:Fire() end
			M.lauf(0.06)
		end
		local FRAGE, PP = "Wirklich? Nochmal", FD.PASS
		local schlecht = ""
		for _, k in {
			{ "Titan-Kiste, Juwelen", "kistenkauf", FD.TITAN.gem .. " Juwelen", function() return p.boxes.t end, "gems", FD.TITAN.gem },
			{ "Titan-Kiste, Coins", "kistenkauf", Gui.zahl(FD.TITAN.coin) .. " Coins", function() return p.boxes.t end, "coins", FD.TITAN.coin },
			{ "Drachentruhe, Juwelen", "kistenkauf", F.DRACHE.gem .. " Juwelen", function() return p.boxes.d end, "gems", F.DRACHE.gem },
			{ "Drachentruhe, Coins", "kistenkauf", Gui.zahl(F.DRACHE.coin) .. " Coins", function() return p.boxes.d end, "coins", F.DRACHE.coin },
			{ "Pass-Stufe, Coins", "pass", Gui.zahl(PP.stufePreis) .. " Coins", function() return F.passStufe(p.bp.tok) end, "coins", PP.stufePreis },
			{ "Pass-Stufe, Juwelen", "pass", PP.stufeJuwelen .. " Juwelen", function() return F.passStufe(p.bp.tok) end, "gems", PP.stufeJuwelen },
			{ "Pass+, Coins", "pass", Gui.zahl(PP.preis) .. " Coins", function() return if p.bp.own then 1 else 0 end, "coins", PP.preis },
			{ "Pass+, Juwelen", "pass", PP.juwelen .. " Juwelen", function() return if p.bp.own then 1 else 0 end, "gems", PP.juwelen },
		} :: { any } do
			local name, seite, preis, ist, geld, was = table.unpack(k)
			p.coins, p.gems, p.boxes.t, p.boxes.d, p.bp.tok, p.bp.own = 500000, 5000, 0, 0, 0, false
			Spielstand.senden(ich)
			Gui.menu(true, seite)
			M.lauf(0.06)
			local g0 = p[geld]
			tippe(knopf(preis))
			local nachEins, gefragt = ist(), knopf(FRAGE) ~= nil
			-- Seite wechseln: Die Rückfrage verfällt, der nächste Tipp fragt wieder
			Gui.menu(true, "spielen")
			M.lauf(0.06)
			Gui.menu(true, seite)
			M.lauf(0.06)
			local verfallen = knopf(FRAGE) == nil
			tippe(knopf(preis))
			local nochNicht = ist()
			tippe(knopf(FRAGE))
			local nachZwei, weg = ist(), g0 - p[geld]
			if not (nachEins == 0 and gefragt and verfallen and nochNicht == 0 and nachZwei == 1 and weg == was and knopf(FRAGE) == nil) then
				schlecht ..= string.format("%s: nach 1 Tipp %d, gefragt %s, verfallen %s, am Ende %d, %d bezahlt; ", name, nachEins, tostring(gefragt), tostring(verfallen), nachZwei, weg)
			end
		end
		pruefe("Teure Käufe: Titan-Kiste, Drachentruhe, Pass+ und Pass-Stufe fragen erst nach, der zweite Tipp kauft genau einmal, beim Seitenwechsel verfällt die Frage", schlecht == "", schlecht)
		-- Fadenkreuz: Gegner außer Reichweite färbt alle vier Striche grau, danach wieder weiß
		local function striche(): string
			local l = {}
			for _, f in ich:WaitForChild("PlayerGui"):GetDescendants() do
				if f.ClassName == "Frame" and f.Size.X.Scale == 0 and f.Size.Y.Scale == 0 and f.Size.X.Offset + f.Size.Y.Offset == 11 and f.Size.X.Offset * f.Size.Y.Offset == 18 then table.insert(l, tostring(math.floor(f.BackgroundColor3.R * 255 + 0.5))) end
			end
			return table.concat(l, " ")
		end
		local weiss, grau = striche(), ""
		if Gui.kreuzFern then
			Gui.kreuzFern(true)
			grau = striche()
			Gui.kreuzFern(false)
		end
		pruefe("Fadenkreuz: Alle vier Striche werden grau und wieder weiß", grau == "128 128 128 128" and weiss == striche() and weiss ~= grau, weiss .. " → " .. grau)
		-- Zu wenig Geld: keine Rückfrage, der Server sagt gleich, was fehlt
		p.coins, p.gems, p.boxes.t = 10, 1, 0
		Spielstand.senden(ich)
		Gui.menu(true, "kistenkauf")
		M.lauf(0.06)
		local meldVor = M.gesendet.Meldung or 0
		tippe(knopf(FD.TITAN.gem .. " Juwelen"))
		pruefe("Teure Käufe: Reicht das Geld nicht, kommt gleich die Meldung statt einer Rückfrage", knopf(FRAGE) == nil and p.boxes.t == 0 and (M.gesendet.Meldung or 0) > meldVor)
		Gui.menu(true, "code")
		p.pr, p.xp, p.coins, p.gems, p.boxes.t, p.bp.tok, p.bp.own = vor.pr, vor.xp, vor.coins, vor.gems, vor.t, vor.tok, vor.own
		Spielstand.senden(ich)
		M.lauf(0.06)
	end
end
-- 3c) Aussehen (R-0.7): Blender-Modelle, Hüte, Rückfall auf Klötze – verbraucht keine Spielzeit
do
	local Bau, MD, HutBau = geladen["shared/Bau"], geladen["shared/ModellDaten"], geladen["shared/HutBau"]
	local zeit0 = M.jetzt()
	local function teileVon(m: any): { any }
		local l = {}
		for _, t in m:GetDescendants() do
			if t:IsA("BasePart") then table.insert(l, t) end
		end
		return l
	end
	local function roboter(o: any): any
		o.name, o.farbe = o.name or "Probe", o.farbe or M.Color3.fromRGB(200, 60, 60)
		return Bau.roboter(o)
	end
	-- Ohne Modelle: alle 27 Hüte aus Grundformen
	local nHut, formen, hutOk, hutFehler = 0, 0, true, ""
	for i in MD.HUETE do
		nHut += 1
		local f = roboter({ hut = i })
		local hut = f:FindFirstChild("Hut")
		local l = if hut then teileVon(hut) else {}
		formen += #l
		local plan = HutBau.plan(i)
		if not hut or not plan or #l ~= #plan.formen or #l > 14 or #l == 0 or hut:GetAttribute("Blender") then hutOk, hutFehler = false, "Hut " .. i end
		for _, t in l do
			if t.CanCollide ~= false or t.CanQuery ~= false or t.Massless ~= true then hutOk, hutFehler = false, "Hut " .. i .. " stört" end
		end
		f:Destroy()
	end
	pruefe("Hüte: alle lassen sich ohne Blender-Modell aus Grundformen bauen", nHut >= 27 and hutOk and formen > 250 and formen <= nHut * 14, nHut .. " Hüte, " .. formen .. " Formen " .. hutFehler)
	local ohne, zombie = roboter({ hut = 0 }), roboter({ hut = 7, zombie = true })
	pruefe("Hüte: ohne Hut und bei Zombies sitzt keiner auf", ohne:FindFirstChild("Hut") == nil and zombie:FindFirstChild("Hut") == nil)
	Bau.hut(ohne, 11)
	local da = ohne:FindFirstChild("Hut") ~= nil
	Bau.hut(ohne, 12)
	local einer = #ohne:GetChildren()
	Bau.hut(ohne, 12)
	pruefe("Hüte: wechseln ersetzt den alten, abnehmen entfernt ihn", da and einer == #ohne:GetChildren() and (function() Bau.hut(ohne, 0) return ohne:FindFirstChild("Hut") == nil end)())
	local klein, gross = roboter({ hut = 11 }), roboter({ hut = 11, mass = 2 })
	local t1, t2 = teileVon(klein.Hut)[1], teileVon(gross.Hut)[1]
	pruefe("Hüte: wachsen mit dem Roboter mit (doppelte Größe = doppelter Hut)", math.abs(t2.Size.X - 2 * t1.Size.X) < 1e-6 and math.abs((t2.Position.Y - gross.PrimaryPart.Position.Y) - 2 * (t1.Position.Y - klein.PrimaryPart.Position.Y)) < 1e-6)
	local kern = roboter({})
	pruefe("Roboter: Trefferzonen Kopf und Rumpf sind geblieben, Zierteile zählen nicht als Treffer", kern.Head.CanQuery ~= false and kern.Rumpf.CanQuery ~= false and kern.Tornister.CanQuery == false and kern.Brustlicht.CanQuery == false and kern.Hals.CanCollide == false)
	-- Alle Waffen ohne Modell: Mündung vorn
	local wOk = true
	for i in D.WAFFEN do
		local w = Bau.waffe(i)
		local mu = w.PrimaryPart:FindFirstChild("Muendung")
		if not mu or mu.Position.Z >= 0 or w:FindFirstChild("Blender") then wOk = false end
		w:Destroy()
	end
	pruefe("Waffen: alle " .. #D.WAFFEN .. " bauen sich ohne Blender-Modell aus Klötzen, Mündung vorn", wOk)
	-- Mit Modellen: Ordner wie in Roblox Studio (ReplicatedStorage → Modelle → Waffen / Huete / Roboter)
	local ordner = M.inst("Folder", "Modelle")
	ordner.Parent = RS
	local unter: any = {}
	for _, n in { "Waffen", "Huete", "Roboter" } do
		unter[n] = M.inst("Folder", n)
		unter[n].Parent = ordner
	end
	local function netz(eltern: any, name: string, size: any, pos: any)
		local t = M.inst("MeshPart", name)
		t.Size, t.CFrame, t.Anchored, t.CanCollide = size, M.CFrame.new(pos), true, true
		t.Parent = eltern
		return t
	end
	local function kasten(m: any)
		local c, g = m:GetBoundingBox()
		return c.Position, g
	end
	-- Hut „Krone“: absichtlich zehnmal zu groß und weit weg vom Ursprung, wie es beim Einfügen passieren kann
	local krone = M.inst("Model", MD.HUETE[7].datei)
	netz(krone, "t1", M.Vector3.new(13.72, 7.36, 15.39), M.Vector3.new(500, 80, -40))
	netz(krone, "T2", M.Vector3.new(2, 2, 2), M.Vector3.new(500, 80, -40))
	krone.Parent = unter.Huete
	local f = roboter({ hut = 7, akzent = M.Color3.fromRGB(1, 2, 3) })
	local hut = f:FindFirstChild("Hut")
	local hm, hg = kasten(hut)
	local soll = f.PrimaryPart.Position + M.Vector3.new(0, 2, 0) + M.Vector3.new(MD.HUETE[7].m[1], MD.HUETE[7].m[2], MD.HUETE[7].m[3])
	pruefe("Blender-Hut: wird benutzt, auf die richtige Größe gebracht und auf den Kopf gesetzt", hut:GetAttribute("Blender") == true and math.abs(math.max(hg.X, hg.Y, hg.Z) - 1.539) < 0.01 and (hm - soll).Magnitude < 0.01,
		string.format("größte Kante %.3f, daneben %.4f", math.max(hg.X, hg.Y, hg.Z), (hm - soll).Magnitude))
	local h1, h2 = hut:FindFirstChild("t1"), hut:FindFirstChild("T2")
	pruefe("Blender-Hut: Farben je Teil (Gold, Edelstein leuchtet), nichts stößt an", h1.Color:ToHex() == "ff9f11" and h2.Material == M.Enum.Material.Neon and h2.Color:ToHex() == "ff0b24"
		and h1.CanCollide == false and h1.CanQuery == false and h1.Anchored == false and h1:FindFirstChildOfClass("WeldConstraint") ~= nil, h1.Color:ToHex())
	pruefe("Blender-Hut: die Vorlage im Ordner bleibt unverändert", krone.t1.Size.X == 13.72 and krone.t1.Anchored == true and krone.Parent == unter.Huete)
	local f2 = roboter({ hut = 7, mass = 2 })
	local _, hg2 = kasten(f2.Hut)
	pruefe("Blender-Hut: wächst mit dem Roboter mit", math.abs(math.max(hg2.X, hg2.Y, hg2.Z) - 2 * 1.539) < 0.02)
	local f3 = roboter({ hut = 8 })
	pruefe("Blender-Hut: fehlt das Modell eines Huts, kommt dieser eine aus Grundformen", f3.Hut:GetAttribute("Blender") == nil and #teileVon(f3.Hut) == #HutBau.plan(8).formen)
	-- Waffe „ak“
	local akNr = 0
	for i, w in D.WAFFEN do
		if w.m == "ak" then akNr = i end
	end
	local ak = M.inst("Model", "ak")
	netz(ak, "shell", M.Vector3.new(2, 8, 21.385), M.Vector3.new(-90, 5, 7))
	netz(ak, "stock", M.Vector3.new(1, 1, 1), M.Vector3.new(-90, 5, 7))
	netz(ak, "gl", M.Vector3.new(1, 1, 1), M.Vector3.new(-90, 5, 7))
	ak.Parent = unter.Waffen
	local w = Bau.waffe(akNr, M.Color3.fromRGB(9, 8, 7))
	local md = MD.WAFFEN.ak
	local wm, wg = kasten(w.Blender)
	local mu = w.PrimaryPart.Muendung.Position
	pruefe("Blender-Waffe: ersetzt die Klötze, richtige Länge, Griff sitzt im Ursprung", w:FindFirstChild("Gehaeuse") == nil and w.PrimaryPart.Transparency == 1 and math.abs(wg.Z - 4.277) < 0.01
		and (wm - M.Vector3.new(md.m[1] - md.griff[1], md.m[2] - md.griff[2], md.m[3] - md.griff[3])).Magnitude < 0.01, string.format("Länge %.3f", wg.Z))
	pruefe("Blender-Waffe: Mündung liegt vorn an der Laufspitze", math.abs(mu.Z - (md.muz[3] - md.griff[3])) < 1e-6 and mu.Z < -2.5 and math.abs(mu.Y - (md.muz[2] - md.griff[2])) < 1e-6, mu.Z)
	pruefe("Blender-Waffe: Holz am Kolben, Leuchtteil in der Akzentfarbe", w.Blender.stock.Material == M.Enum.Material.Wood and w.Blender.gl.Material == M.Enum.Material.Neon and w.Blender.gl.Color:ToHex() == "090807")
	local traeger = roboter({ waffe = akNr })
	traeger:PivotTo(M.CFrame.new(M.Vector3.new(30, 2.3, -20)))
	pruefe("Blender-Waffe: hängt am Roboter und zieht mit um", traeger.Waffe:FindFirstChild("Blender") ~= nil and (traeger.Waffe.PrimaryPart.Position - M.Vector3.new(31.04, 1.95, -20.75)).Magnitude < 0.01)
	-- Zweiter Ordner „Modelle“ (so kommt er an, wenn man seine gespeicherten Modelle in eine neue Spieldatei einfügt)
	local zweiter = M.inst("Folder", "Modelle")
	local zw = M.inst("Folder", "Waffen")
	zw.Parent = zweiter
	local pistole = M.inst("Model", "pistol")
	netz(pistole, "body", M.Vector3.new(1, 5, 6.8), M.Vector3.new(0, 0, 0))
	pistole.Parent = zw
	zweiter.Parent = RS
	local pNr = 0
	for i, x in D.WAFFEN do
		if x.m == "pistol" then pNr = i end
	end
	pruefe("Blender-Modelle: Auch ein zweiter Ordner „Modelle“ wird gefunden", Bau.waffe(pNr):FindFirstChild("Blender") ~= nil and Bau.waffe(akNr):FindFirstChild("Blender") ~= nil)
	zweiter:Destroy()
	-- Roboterteil „Antennenkugel“ ersetzt den Klotz; ein altes Modell „Schweber“ wird nicht mehr benutzt (Roboter stehen seit R-1.8 immer auf Beinen)
	local schweb = M.inst("Model", "Schweber")
	netz(schweb, "ac", M.Vector3.new(46.06, 3.64, 46.06), M.Vector3.new(7, 7, 7))
	schweb.Parent = unter.Roboter
	local kugel = M.inst("Model", "Antennenkugel")
	netz(kugel, "ac", M.Vector3.new(5.62, 10.72, 5.62), M.Vector3.new(7, 7, 7))
	kugel.Parent = unter.Roboter
	local r1 = roboter({ akzent = M.Color3.fromRGB(4, 5, 6) })
	local sm, sg = kasten(r1.AntennenkugelBlender)
	pruefe("Blender-Roboterteil: ersetzt den Klotz an derselben Stelle (Klotz bleibt unsichtbar)", r1.Antennenkugel.Transparency == 1 and math.abs(sg.X - 0.281) < 0.01 and (sm - r1.Antennenkugel.Position).Magnitude < 0.01
		and r1.AntennenkugelBlender.ac.Material == M.Enum.Material.Neon and r1.AntennenkugelBlender.ac.Color:ToHex() == "040506")
	pruefe("Blender-Roboterteil: Der alte Schwebesockel ersetzt die Beine nicht mehr", r1:FindFirstChild("SchweberBlender") == nil and r1:GetAttribute("Bauart") == "beine" and r1:FindFirstChild("StiefelL") ~= nil)
	-- Kaputtes Modell: leerer Behälter → Klötze und eine Meldung, kein Absturz
	local wVor = #M.warnungen
	local leer = M.inst("Model", "m4")
	leer.Parent = unter.Waffen
	local m4 = 0
	for i, x in D.WAFFEN do
		if x.m == "m4" then m4 = i end
	end
	local w2 = Bau.waffe(m4)
	Bau.waffe(m4)
	pruefe("Blender-Modell ohne Inhalt: Das Spiel nimmt die Klötze und meldet es genau einmal", w2:FindFirstChild("Gehaeuse") ~= nil and w2.PrimaryPart:FindFirstChild("Muendung") ~= nil and #M.warnungen == wVor + 1, M.warnungen[#M.warnungen])
	for _ = wVor + 1, #M.warnungen do table.remove(M.warnungen) end
	-- Die Matches unten laufen mit Blender-Hut und Blender-Waffe (ak) weiter; das leere Modell kommt weg
	leer:Destroy()
	schweb:Destroy()
	kugel:Destroy()

	-- Hüte kaufen und tragen
	local function tu(...) Aktion:FireServer(...) end
	p.coins, p.huete, p.hut = 9999, {}, 0
	tu("hut", 7)
	pruefe("Hut: zu teuer wird nicht gekauft (Krone 10.000 Coins)", p.coins == 9999 and p.huete["7"] == nil and p.hut == 0 and MD.HUT_PREIS[7] == 10000)
	p.coins = 10500
	tu("hut", 7)
	pruefe("Hut: gekauft, bezahlt und aufgesetzt", p.coins == 500 and p.huete["7"] == true and p.hut == 7)
	tu("hut", 0)
	local ab = p.hut == 0
	tu("hut", 7)
	pruefe("Hut: abnehmen und wieder aufsetzen kostet nichts", ab and p.hut == 7 and p.coins == 500)
	for _, x in { 99, -1, "7", {}, 28, 0 / 0 } do tu("hut", x) end
	pruefe("Hut: Unsinn vom Spieler ändert nichts", p.hut == 7 and p.coins == 500, tostring(p.hut) .. " / " .. tostring(p.coins))
	local alle = true
	for i = 1, 27 do
		if type(MD.HUT_PREIS[i]) ~= "number" or MD.HUT_PREIS[i] < 100 or not geladen["shared/PerkDaten"].SELTEN[MD.HUT_SELTEN[i]] then alle = false end
	end
	pruefe("Hut: alle 27 haben Preis und Seltenheit aus dem Browser-Spiel", alle and MD.HUT_PREIS[1] == 120 and MD.HUT_PREIS[20] == 12000 and MD.HUT_SELTEN[7] == "l")
	Spielstand.senden(ich)
	Gui.menu(true, "skins")
	local zeilen, gewaehlt = 0, 0
	for _, t in pg:GetDescendants() do
		if t:IsA("TextLabel") and (t.Text == "Krone" or t.Text == "Mini-Rakete" or t.Text == "Ohne Hut") then zeilen += 1 end
		if t:IsA("TextButton") and t.Text == "10.000 Coins" then gewaehlt += 1 end
	end
	pruefe("Hut: Der Reiter „Skins“ zeigt die Hüte, die gekaufte Krone hat keinen Preis mehr", zeilen == 3 and gewaehlt == 0, zeilen .. " Zeilen")
	Gui.menu(true, "code")
	fehlerZeigen("Aussehen-Prüfungen")
	pruefe("Aussehen-Prüfungen laufen in der Pause vor dem ersten Match", M.jetzt() - zeit0 < 2 and standLetzt.phase == "pause", string.format("%.2f s", M.jetzt() - zeit0))
end
-- Neue Sachen in der Lobby: Die eigene Figur trägt sie gleich, an derselben Stelle – auch nach „Reset“
do
	local p = Spielstand.von(ich)
	local alt = { coins = p.coins, skin = p.skin, hut = p.hut, s5 = p.skins["5"] }
	p.coins, p.skin = 99999, 0
	local ort = M.CFrame.lookAt(LobbyM.MITTE + M.Vector3.new(9, 3.7, 21), LobbyM.MITTE + M.Vector3.new(40, 3.7, 21))
	local f0 = ich.Character
	f0:PivotTo(ort)
	Aktion:FireServer("skin", 5)
	Aktion:FireServer("hut", 12)
	M.lauf(0.6)
	local f1 = ich.Character
	local an = f1 ~= f0 and f1:GetAttribute("Skin") == 5 and f1:GetAttribute("HutNr") == 12
	local da = f1.PrimaryPart.Position
	local gleich = (da - ort.Position).Magnitude < 0.6 and f1.PrimaryPart.CFrame.LookVector:Dot(ort.LookVector) > 0.99
	pruefe("Lobby: Ein neuer Skin und Hut sitzen sofort am eigenen Roboter, er bleibt stehen, wo er war", an and gleich and p.skin == 5 and p.hut == 12,
		tostring(f1:GetAttribute("Skin")) .. " / " .. tostring(f1:GetAttribute("HutNr")) .. ", " .. string.format("%.1f Studs", (da - ort.Position).Magnitude))
	f1:FindFirstChildOfClass("Humanoid").Died:Fire()
	M.lauf(1.8)
	local f2 = ich.Character
	pruefe("Lobby: Auch nach „Reset“ trägt die Figur die neuen Sachen", f2 ~= f1 and f2:GetAttribute("Skin") == 5 and f2:GetAttribute("HutNr") == 12, tostring(f2:GetAttribute("Skin")) .. " / " .. tostring(f2:GetAttribute("HutNr")))
	-- Startpunkte: nie in einem Denkmal
	local nah = 1e9
	for _, t in workspace.Lobby:GetDescendants() do
		if t.Name == "StatuePodest" then
			for _ = 1, 3000 do nah = math.min(nah, ((LobbyM.startpunkt() - t.Position) * M.Vector3.new(1, 0, 1)).Magnitude - 4.5) end
		end
	end
	pruefe("Lobby: Niemand startet in einem Denkmal", nah > 1.2 and nah < 1e8, string.format("nächster Rand %.1f Studs", nah))
	p.coins, p.skin, p.hut, p.skins["5"] = alt.coins, alt.skin, alt.hut, alt.s5
	p.huete["12"] = nil
	-- Explosionen beim Zuschauen stauen keinen Rückstoß auf
	local WC = geladen["client/Waffe"]
	local figur0 = WC.figur
	local cam0 = workspace.CurrentCamera.CFrame.Position
	WC.ruhe()
	WC.figur = function() return nil end
	for _ = 1, 30 do WC.explosion(cam0, 6) end
	local ohne = WC.kick
	WC.figur = function() return f2, nil, f2.PrimaryPart end
	for _ = 1, 30 do WC.explosion(cam0, 6) end
	local mitF = WC.kick
	WC.figur = figur0
	WC.ruhe()
	pruefe("Explosionen: Beim Zuschauen staut sich kein Rückstoß auf, mit eigener Figur ist er gedeckelt", ohne == 0 and mitF > 0.04 and mitF <= 0.1501 and WC.kick == 0, string.format("%.2f / %.2f", ohne, mitF))
	Spielstand.senden(ich)
	fehlerZeigen("Neue Sachen in der Lobby")
end
-- SCHUSSFARBE-LEITUNG: Spielstand → eigene Farbe, Ereignis „spur“ mit sf → Farbe des Schützen samt Licht
do
	local Zi = req(sh:FindFirstChild("Zier"))
	local Netz2 = req(sh:FindFirstChild("Netz"))
	local W2, E2 = nil :: any, nil :: any
	for i, pfad in knoten do
		if pfad == "client/Waffe" then W2 = req(i) elseif pfad == "client/Effekte" then E2 = req(i) end
	end
	local effekte = workspace:FindFirstChild("Effekte")
	local function farben(): string
		local l = {}
		for _, t in effekte:GetChildren() do
			if t.Name == "Spur" and t.Transparency < 1 then table.insert(l, t.Color:ToHex()) end
		end
		return table.concat(l, " ")
	end
	local function ruhe() for _ = 1, 60 do E2.bild(1 / 60) end end
	local ort = workspace.CurrentCamera.CFrame.Position + M.Vector3.new(12, 0, 0)
	local function feuern(sf: any): (string, string)
		ruhe()
		for _, t in effekte:GetChildren() do if t.Name == "Blitzlicht" then t.Licht.Color = M.Color3.new(0, 0, 0) end end -- Schwarz: seitdem nicht benutzt
		Netz2.holen("Effekt").OnClientEvent:Fire("spur", { von = ort, nach = { ort + M.Vector3.new(0, 0, 40) }, wi = 1, sf = sf })
		local licht = "-"
		for _, t in effekte:GetChildren() do if t.Name == "Blitzlicht" and t.Licht.Color:ToHex() ~= "000000" then licht = t.Licht.Color:ToHex() end end
		return farben(), licht
	end
	local a, la = feuern(2)
	local b, lb = feuern(nil)
	local schlimm = ""
	for _, x in { "2", -1, 999, 0 / 0, 0, {} } :: { any } do
		local c, lc = feuern(x)
		if c ~= b or lc ~= lb then schlimm ..= tostring(x) .. " " end
	end
	pruefe("Leitung: sf im Ereignis „spur“ färbt fremden Schuss und Licht, Unsinn und fehlendes sf nicht", a == Zi.SCHUESSE[2].f[1]:ToHex() and la ~= lb and lb == "ffd68c" and b == "ff7c62" and schlimm == "" and #M.fehler == 0, a .. " " .. la .. " / " .. b .. " " .. lb .. " / " .. schlimm .. " / " .. tostring(M.fehler[1]))
	local getragen = W2.schussFarbe -- der Knopf-Test kann vorher eine Farbe aus einer Kiste angelegt haben
	local alt = table.clone(profilLetzt)
	local neu = table.clone(profilLetzt)
	neu.schuesse, neu.schuss = {}, 0
	Netz2.holen("Profil").OnClientEvent:Fire(neu)
	local vor = W2.schussFarbe
	neu = table.clone(profilLetzt)
	neu.schuesse, neu.schuss = { ["5"] = true }, 5
	Netz2.holen("Profil").OnClientEvent:Fire(neu)
	local fuenf = W2.schussFarbe
	neu = table.clone(profilLetzt)
	neu.schuesse, neu.schuss = { ["5"] = true }, 6 -- nicht gekauft
	Netz2.holen("Profil").OnClientEvent:Fire(neu)
	local nichts = W2.schussFarbe
	Netz2.holen("Profil").OnClientEvent:Fire(alt)
	pruefe("Leitung: Der eigene Spielstand stellt die Schussfarbe ein, nicht Gekauftes zählt nicht", vor == 0 and fuenf == 5 and nichts == 0 and W2.schussFarbe == getragen and #M.fehler == 0, tostring(vor) .. " " .. tostring(fuenf) .. " " .. tostring(nichts) .. " " .. tostring(M.fehler[1]))
end
-- Auren und Schussfarben: kaufen in der Lobby, sofort am eigenen Roboter zu sehen, farbig für die anderen (Zier.luau; ausführlich in spielstand.test.luau)
do
	local Zi = req(sh:FindFirstChild("Zier"))
	local p = Spielstand.von(ich)
	local alt = { coins = p.coins, skin = p.skin, auren = p.auren, aura = p.aura, schuesse = p.schuesse, schuss = p.schuss, s5 = p.skins["5"] }
	p.coins, p.skin, p.auren, p.aura, p.schuesse, p.schuss = Zi.AUREN[29].p + Zi.SCHUESSE[21].p, 0, {}, 0, {}, 0
	local f0 = ich.Character
	Aktion:FireServer("zier", "a", 29)
	Aktion:FireServer("zier", "s", 21)
	local bezahlt = p.coins == 0 and Zi.traegt(p, "a") == 29 and Zi.traegt(p, "s") == 21 and profilLetzt.aura == 29 and profilLetzt.schuss == 21
	Aktion:FireServer("zier", "a", 30) -- dafür fehlen die Coins
	Aktion:FireServer("zier", "a", 28.5)
	Aktion:FireServer("zier", "a", "28")
	local sofort = ich.Character == f0 and f0:GetAttribute("Aura") == 29 and p.coins == 0
	pruefe("Aura: gekauft, bezahlt und sofort am eigenen Roboter in der Lobby, ohne dass er neu gebaut wird; Unsinn und zu wenig Coins ändern nichts", bezahlt and sofort, tostring(bezahlt) .. " / " .. tostring(f0:GetAttribute("Aura")) .. ", " .. p.coins .. " Coins")
	-- Neuer Skin: neue Figur, dieselbe Aura; danach „Reset“
	p.coins = 99999
	Aktion:FireServer("skin", 5)
	M.lauf(0.6)
	local f1 = ich.Character
	f1:FindFirstChildOfClass("Humanoid").Died:Fire()
	M.lauf(1.8)
	local f2 = ich.Character
	local nachReset = f2:GetAttribute("Aura")
	Aktion:FireServer("zier", "a", 0)
	pruefe("Aura: Sie bleibt bei neuem Skin und nach „Reset“; ablegen geht sofort", f1 ~= f0 and f1:GetAttribute("Skin") == 5 and f1:GetAttribute("Aura") == 29 and f2 ~= f1 and nachReset == 29 and ich.Character == f2 and f2:GetAttribute("Skin") == 5 and p.aura == 0 and p.auren["29"] == true and f2:GetAttribute("Aura") == nil,
		tostring(f1:GetAttribute("Aura")) .. " / " .. tostring(nachReset) .. " → " .. tostring(f2:GetAttribute("Aura")))
	for name, v in alt do
		if name ~= "s5" then p[name] = v end
	end
	p.skins["5"] = alt.s5
	Spielstand.senden(ich)
	fehlerZeigen("Auren und Schussfarben in der Lobby")
end
-- 3d) Ton und Sprache (R-0.8) – verbraucht keine Spielzeit
local Sprache = geladen["shared/Sprache"]
local WaffeC = geladen["client/Waffe"]
-- Wörter, die in einem englischen Text nichts zu suchen haben
local DEUTSCH = {}
for w in string.gmatch("der das und oder mit ohne ist sind nicht ein eine einen einem du dein deine dir auf aus noch nur wird gibt beim zum zur vom im als wer jeder jedes alle hast kein keine schon nach jetzt dann je bis ab mehr gegen wieder statt dem den sie wie zu vor heute von es für gekauft gewonnen neue neuer um uhr gemeinsam wellen geben taste ins angelegt schuss keine deines deinem am montag beste bester basis kiste kisten stufe treffer abschuss waffe waffen spiel schaden leben runde welle ziel farbe punkte hut ohne", "%S+") do DEUTSCH[w] = true end
local function deutschIn(text: string): string?
	local s = string.gsub(text, "<[^>]*>", "")
	if string.find(s, "\195[\164\182\188\159\132\150\156]") then return "Umlaut" end
	for w in string.gmatch(s, "[A-Za-z\128-\255]+") do
		if DEUTSCH[string.lower(w)] then return w end
	end
	if string.find(s, "%d%.%d%d%d%f[%D]") then return "Tausenderpunkt" end
	return nil
end
local enFunde, enTexte, enZahl = {} :: { [string]: string }, {} :: { [string]: boolean }, 0
local function englischSehen(wo: string)
	Gui.sprache("en")
	for _, wurzel in { pg, workspace } do
		for _, o in wurzel:GetDescendants() do
			if (o.ClassName == "TextLabel" or o.ClassName == "TextButton") and not rawget(o, "_weg") and not o:GetAttribute("Fest") and o.Text ~= "" and not enTexte[o.Text] then
				enTexte[o.Text] = true
				enZahl += 1
				-- Schwebende Wörter in der Welt leben nur 1 s und können noch aus der deutschen Sekunde davor stammen: zählt, ob es sie auf Englisch gibt
				local anker = o.Parent and o.Parent.Parent
				local schwebt = wurzel == workspace and anker ~= nil and anker.Parent ~= nil and anker.Parent.Name == "Effekte"
				local w = deutschIn(if schwebt then Sprache.t(o.Text) else o.Text)
				if w then enFunde[o.Text] = wo .. ", " .. w end
			end
		end
	end
	Gui.sprache("de")
end
local function enBericht(name: string)
	local l = {}
	for text, wo in enFunde do table.insert(l, string.format("%q [%s]", string.sub(text, 1, 160), wo)) end
	table.sort(l)
	pruefe(name, #l == 0, if #l == 0 then enZahl .. " verschiedene Texte geprüft" else #l .. " von " .. enZahl .. ":\n      " .. table.concat(l, "\n      ", 1, math.min(#l, 40)))
	table.clear(enFunde)
end
do
	local zeit0 = M.jetzt()
	-- Töne: jeder Name hat einen Ersatzton, der spielt, solange die echten nicht geladen sind (hier: echte ausgeschaltet)
	local Ton = geladen["client/Ton"]
	Ton.echteAn = false
	local namen, stumm = 0, {}
	for name in WaffeC.TON_NAMEN do
		namen += 1
		local s = WaffeC.ton(name)
		if not s or s.Name ~= name or string.sub(s.SoundId, 1, 11) ~= "rbxasset://" or not (s.PlaybackSpeed > 0.3 and s.PlaybackSpeed < 2.5) then table.insert(stumm, name) end
	end
	pruefe("Ton: alle 35 Geräusche haben einen Ersatzton", namen == 35 and #stumm == 0, namen .. " Namen" .. (if #stumm > 0 then ", stumm: " .. table.concat(stumm, ", ") else ""))
	pruefe("Ton: unbekannter Name spielt nichts und stört nicht", WaffeC.ton("gibtsnicht") == nil)
	local jeWaffe, hoehen = 0, {}
	for i, w in D.WAFFEN do
		local s = WaffeC.schussTon(i, 0.5)
		if s and string.sub(s.Name, 1, 7) == "schuss_" and WaffeC.TON_NAMEN[s.Name] then jeWaffe += 1 end
		if s then hoehen[w.m] = s.PlaybackSpeed end
	end
	pruefe("Ton: jede der " .. #D.WAFFEN .. " Waffen hat ihr Schussgeräusch, schwere klingen tiefer", jeWaffe == #D.WAFFEN and hoehen.sniper < hoehen.pistol * 0.6 and hoehen.shotgun < hoehen.smg * 0.6,
		string.format("Sniper %.2f, Pistole %.2f", hoehen.sniper or 0, hoehen.pistol or 0))
	-- Hochgeladene Töne gehen vor: Ordner „Toene“ mit einem echten und einem leeren Ton
	local ordner = M.inst("Folder", "Toene")
	ordner.Parent = RS
	local echt = M.inst("Sound", "schuss_sniper")
	echt.SoundId = "rbxassetid://123"
	echt.Parent = ordner
	local leer = M.inst("Sound", "treffer")
	leer.SoundId = ""
	leer.Parent = ordner
	local sniper = 0
	for i, w in D.WAFFEN do
		if w.m == "sniper" then sniper = i end
	end
	local s1, s2, s3 = WaffeC.schussTon(sniper, 0.5), WaffeC.ton("treffer"), WaffeC.schussTon(1, 0.5)
	pruefe("Ton: hochgeladener Ton wird benutzt (Tempo 1), Ton ohne Nummer nicht", s1 and s1.SoundId == "rbxassetid://123" and s1.PlaybackSpeed == 1 and s2 and string.sub(s2.SoundId, 1, 11) == "rbxasset://" and s3 and string.sub(s3.SoundId, 1, 11) == "rbxasset://",
		s1 and s1.SoundId)
	Ton.echteAn = true
	-- Ereignisse lösen den passenden Ton aus
	local Effekt = Netz.holen("Effekt")
	local function tonBei(f: () -> ()): string
		table.clear(M.gespielt)
		f()
		local l = {}
		for _, g in M.gespielt do table.insert(l, g.name) end
		return table.concat(l, ",")
	end
	local v0 = workspace.CurrentCamera.CFrame.Position + M.Vector3.new(0, -5, 60) -- in Hörweite: Nach dem Truhenfilm steht die Kamera beim eigenen Roboter in der Lobby
	local faelle = {
		{ "treffer", tonBei(function() Effekt.OnClientEvent:Fire("treffer", { dmg = 10 }) end) },
		{ "kopftreffer", tonBei(function() Effekt.OnClientEvent:Fire("treffer", { dmg = 10, kopf = true }) end) },
		{ "schaden", tonBei(function() Effekt.OnClientEvent:Fire("schaden", {}) end) },
		{ "kling,abschuss", tonBei(function() Effekt.OnClientEvent:Fire("kill", { taeter = ich.DisplayName, opfer = "Bot", pos = v0 }) end) },
		{ "zerstoert", tonBei(function() Effekt.OnClientEvent:Fire("kill", { taeter = "Bot", opfer = ich.DisplayName, pos = v0 }) end) },
		{ "knall,kn_riss", tonBei(function() Effekt.OnClientEvent:Fire("explosion", { pos = v0, r = 6 }) end) },
		{ "rk_einschlag", tonBei(function() Effekt.OnClientEvent:Fire("rkEinschlag", { id = 999, pos = v0, r = 18 }) end) },
		{ "rk_bau", tonBei(function() Effekt.OnClientEvent:Fire("rkBau", { pos = workspace.CurrentCamera.CFrame.Position + M.Vector3.new(0, 0, 20), team = 0 }) end) },
		{ "schuss_sniper", tonBei(function() Effekt.OnClientEvent:Fire("spur", { von = workspace.CurrentCamera.CFrame.Position, nach = { workspace.CurrentCamera.CFrame.Position + M.Vector3.new(0, 0, 90) }, wi = sniper }) end) },
		{ "kiste", tonBei(function() Netz.holen("Kiste").OnClientEvent:Fire({ art = "b", name = "Blechkiste", inhalt = {} }) end) },
	}
	Gui.kisteLetzte = nil
	Gui.menu(false) -- schließt den Truhenfilm der Blechkiste: Sonst stünde die Kamera für die nächsten Prüfungen in der Truhenkammer
	local falsch = {}
	for _, f in faelle do
		if f[2] ~= f[1] then table.insert(falsch, f[1] .. "→" .. (if f[2] == "" then "nichts" else f[2])) end
	end
	fehlerZeigen("Ton-Ereignisse")
	pruefe("Ton: Treffer, Kopftreffer, Schaden, Abschuss, Zerstörung, Explosion, Raketeneinschlag, fremder Schuss und Kiste spielen den passenden Ton", #falsch == 0, if #falsch > 0 then table.concat(falsch, "  ") else #faelle .. " Ereignisse")
	-- Töne mit Ort: Schüsse und Explosionen der anderen hängen an einem Punkt in der Welt (Roblox macht sie nach Entfernung leiser und legt
	-- sie aufs richtige Ohr – man hört, woher geschossen wird). Der eigene Schuss bleibt ohne Ort.
	do
		M.lauf(4.2) -- die vielen Töne der Prüfungen davor ausklingen lassen: Im dichten Gefecht (16 Töne zugleich) fallen leise ferne Schüsse mit Absicht weg
		local camPos = workspace.CurrentCamera.CFrame.Position
		local ort1, ort2 = camPos + M.Vector3.new(30, 0, 0), camPos + M.Vector3.new(-90, 0, 40)
		local a: any, b: any = WaffeC.schussTon(1, 0.35, ort1), WaffeC.schussTon(1, 0.35, ort2)
		local eigen: any = WaffeC.schussTon(1, 0.5)
		local pa: any, pb: any = a and a.Parent, b and b.Parent
		local amOrt = pa ~= nil and pb ~= nil and pa:IsA("Attachment") and pb:IsA("Attachment") and pa ~= pb
			and (pa.WorldPosition - ort1).Magnitude < 0.01 and (pb.WorldPosition - ort2).Magnitude < 0.01
		pruefe("Ton mit Ort: fremder Schuss klingt von der Stelle des Schützen (nah und fern gleich eingestellt, Hörweite 140 Studs)",
			amOrt and a.Volume == b.Volume and a.RollOffMaxDistance == 140 and b.RollOffMaxDistance == 140 and a.RollOffMode == M.Enum.RollOffMode.Linear,
			if amOrt then string.format("Lautstärke %.2f / %.2f", a.Volume, b.Volume) else "hängt nicht an einem Punkt in der Welt")
		pruefe("Ton mit Ort: der eigene Schuss bleibt ohne Ort (überall gleich laut)", eigen ~= nil and eigen.Parent ~= nil and not eigen.Parent:IsA("Attachment"))
		pruefe("Ton mit Ort: weiter weg als die Hörweite spielt nichts", WaffeC.schussTon(1, 0.35, camPos + M.Vector3.new(150, 0, 0)) == nil and WaffeC.ton("knall", 1, 0.9, camPos + M.Vector3.new(170, 0, 0), 160) == nil)
		-- 10 fremde Schüsse derselben Waffe an 10 Stellen: Es bleiben höchstens 8 Punkte (die Stimmen wandern mit).
		-- In zwei Schüben mit Pause: Ab 16 Tönen zugleich lässt das Spiel leise ferne Schüsse mit Absicht weg (nebenher läuft noch der Kistenfilm).
		local klotz: any = pa and pa.Parent
		local letzter: any = nil
		local gehoert = 0
		for nr = 1, 10 do
			if nr == 6 then M.lauf(1.7) end
			letzter = WaffeC.schussTon(1, 0.35, camPos + M.Vector3.new(nr, 0, 20))
			if letzter then gehoert += 1 end
		end
		local punkte, mitTon = 0, 0
		if klotz then
			for _, kind in klotz:GetChildren() do
				if kind:IsA("Attachment") then
					punkte += 1
					local t = kind:FindFirstChildOfClass("Sound")
					if t and t.Name == a.Name then mitTon += 1 end
				end
			end
		end
		pruefe("Ton mit Ort: 10 fremde Schüsse einer Waffe brauchen höchstens 8 Punkte, der letzte klingt von seiner Stelle", gehoert == 10 and mitTon == 8
			and letzter ~= nil and (letzter.Parent.WorldPosition - (camPos + M.Vector3.new(10, 0, 20))).Magnitude < 0.01, mitTon .. " Punkte für diese Waffe, " .. punkte .. " insgesamt" .. (if letzter then string.format(", letzter %.1f Studs daneben", (letzter.Parent.WorldPosition - (camPos + M.Vector3.new(10, 0, 20))).Magnitude) else ", letzter fehlt"))
		-- Dichtes Gefecht (16 Töne zugleich): Ein naher fremder Schuss (10 Studs) bleibt hörbar, nur ein ferner (120 Studs) fällt weg
		for _ = 1, 16 do WaffeC.schussTon(1, 0.5) end
		local dichtNah: any = WaffeC.schussTon(1, 0.35, camPos + M.Vector3.new(10, 0, 0))
		local dichtFern: any = WaffeC.schussTon(1, 0.35, camPos + M.Vector3.new(120, 0, 0))
		pruefe("Ton mit Ort: im dichten Gefecht bleibt der nahe Schuss hörbar, der ferne fällt weg", WaffeC.tonZahl() >= 16 and dichtNah ~= nil and dichtFern == nil, WaffeC.tonZahl() .. " Töne zugleich")
		-- über die Leitung: Schuss eines anderen 40 Studs links, Explosion 60 Studs rechts
		M.lauf(1.7) -- die Schüsse von eben ausklingen lassen
		table.clear(M.gespielt)
		local links, rechts = camPos + M.Vector3.new(-40, 0, 0), camPos + M.Vector3.new(60, 0, 0)
		Effekt.OnClientEvent:Fire("spur", { von = links, nach = { links + M.Vector3.new(0, 0, 5) }, wi = 1 })
		Effekt.OnClientEvent:Fire("explosion", { pos = rechts, r = 6 })
		local beiLinks, beiRechts = false, false
		if klotz then
			for _, kind in klotz:GetChildren() do
				if kind:IsA("Attachment") and kind:FindFirstChildOfClass("Sound") then
					if (kind.WorldPosition - links).Magnitude < 0.01 and string.sub(kind:FindFirstChildOfClass("Sound").Name, 1, 7) == "schuss_" then beiLinks = true end
					if (kind.WorldPosition - rechts).Magnitude < 0.01 and kind:FindFirstChildOfClass("Sound").Name == "knall" then beiRechts = true end
				end
			end
		end
		pruefe("Ton mit Ort: Schuss und Explosion eines anderen kommen im Spiel von ihrer Stelle (die Explosion mit Knall und trockenem Riss)", beiLinks and beiRechts and #M.gespielt == 3, "Schuss " .. tostring(beiLinks) .. ", Explosion " .. tostring(beiRechts) .. ", gespielt " .. #M.gespielt)
		-- Einschlag: Schlägt die Kugel eines anderen nah ein (bis 40 Studs), klingt dort der Einschlag-Ton – weiter weg nicht, bei Schrot nur einer, auch mit Schalldämpfer
		M.lauf(1.7)
		local vorbeiZahl = 0 -- so oft zischte die Kugel dabei am eigenen Kopf vorbei
		local function einschlaege(nach: { any }, sil: boolean?): (number, boolean, string)
			vorbeiZahl = 0
			M.lauf(0.2) -- Einschläge sind gedrosselt (höchstens acht je Sekunde)
			table.clear(M.gespielt)
			Effekt.OnClientEvent:Fire("spur", { von = camPos + M.Vector3.new(-80, 0, 0), nach = nach, wi = 1, sil = sil })
			local zahl, amOrtE, namenE = 0, false, {}
			for _, g in M.gespielt do
				if g.name == "vorbei" then vorbeiZahl += 1 else table.insert(namenE, g.name) end
				if g.name == "einschlag" then zahl += 1 end
			end
			if klotz then
				for _, kind in klotz:GetChildren() do
					local t = kind:IsA("Attachment") and kind:FindFirstChildOfClass("Sound")
					if t and t.Name == "einschlag" and (kind.WorldPosition - nach[1]).Magnitude < 0.01 and t.RollOffMaxDistance == 40 then amOrtE = true end
				end
			end
			return zahl, amOrtE, table.concat(namenE, ",")
		end
		local nahOrt = camPos + M.Vector3.new(6, 0, 3)
		local z1, ort1E, n1 = einschlaege({ nahOrt })
		local v1 = vorbeiZahl
		local z2, _, n2 = einschlaege({ camPos + M.Vector3.new(0, 0, 55) })
		local v2 = vorbeiZahl
		pruefe("Kugel knapp am Kopf vorbei: zischt genau einmal, bei 30 Studs Abstand nicht", v1 == 1 and v2 == 0, v1 .. " / " .. v2)
		local schrotEnden = {}
		for nr = 1, 8 do schrotEnden[nr] = nahOrt + M.Vector3.new(nr, 0, 0) end
		local z3 = einschlaege(schrotEnden)
		local z4, _, n4 = einschlaege({ nahOrt }, true)
		pruefe("Einschlag: nah (9 Studs) klingt er von seiner Stelle, fern (55 Studs) nicht, bei Schrot nur einer, mit Schalldämpfer hört man nur ihn",
			z1 == 1 and ort1E and z2 == 0 and z3 == 1 and z4 == 1 and n4 == "einschlag", z1 .. " / " .. z2 .. " / " .. z3 .. " / " .. z4 .. "  (" .. n1 .. " | " .. n2 .. " | " .. n4 .. ")")
		-- Trifft die Kugel einen selbst, klingt kein Einschlag (dafür gibt es den Schaden-Ton); zehn Schüsse im selben Augenblick ergeben einen Einschlag;
		-- und mitten im eigenen Dauerfeuer mit Treffern (viele Töne zugleich) hört man den Einschlag weiterhin
		local z5 = einschlaege({ camPos + M.Vector3.new(0, -1, 1) })
		M.lauf(0.2)
		table.clear(M.gespielt)
		for _ = 1, 10 do Effekt.OnClientEvent:Fire("spur", { von = camPos + M.Vector3.new(-80, 0, 0), nach = { nahOrt }, wi = 1, sil = true }) end
		local z6 = 0
		for _, g in M.gespielt do
			if g.name == "einschlag" then z6 += 1 end
		end
		M.lauf(0.2)
		for _ = 1, 3 do
			for _ = 1, 7 do
				WaffeC.schussTon(4, 0.5)
				WaffeC.ton("treffer", 1, 0.45)
			end
			M.lauf(0.33)
		end
		local toeneImFeuer = WaffeC.tonZahl()
		local z7 = einschlaege({ nahOrt }, true)
		pruefe("Einschlag: nicht bei Treffern auf einen selbst, zehn im selben Augenblick klingen wie einer, im eigenen Dauerfeuer bleibt er hörbar",
			z5 == 0 and z6 == 1 and z7 == 1 and toeneImFeuer >= 16, z5 .. " / " .. z6 .. " / " .. z7 .. ", dabei liefen " .. toeneImFeuer .. " Töne")
		-- Ein Einschlag am Rand der Hörweite (39 Studs: zu leise, klingt nicht) verbraucht den Takt nicht – der nahe im selben Augenblick klingt
		M.lauf(0.3)
		local vorRand = #M.gespielt
		Effekt.OnClientEvent:Fire("spur", { von = camPos + M.Vector3.new(-80, 0, 0), nach = { camPos + M.Vector3.new(0, 0, 39) }, wi = 1, sil = true })
		Effekt.OnClientEvent:Fire("spur", { von = camPos + M.Vector3.new(-80, 0, 0), nach = { nahOrt }, wi = 1, sil = true })
		local z8 = 0
		for i = vorRand + 1, #M.gespielt do
			if M.gespielt[i].name == "einschlag" then z8 += 1 end
		end
		pruefe("Einschlag: Einer am Rand der Hörweite (zu leise) verbraucht den Takt nicht – der nahe gleich danach klingt", z8 == 1, z8)
		M.lauf(1.7)
	end
	-- Schild-Ton: Ein zerspringendes Schild klingt von seiner Stelle (nah ja, außer Hörweite nein), der eigene Treffer am Startschutz überall; andere Töne löst die Meldung nie aus
	do
		local camPos = workspace.CurrentCamera.CFrame.Position
		M.lauf(1.7)
		local function wortTon(e: any): (number, number)
			table.clear(M.gespielt)
			Effekt.OnClientEvent:Fire("wort", e)
			local schild = 0
			for _, g in M.gespielt do
				if g.name == "schild" then schild += 1 end
			end
			return schild, #M.gespielt
		end
		local nahS = wortTon({ pos = camPos + M.Vector3.new(20, 0, 0), t = "Schild", ton = "schild", fern = true })
		local fernS = wortTon({ pos = camPos + M.Vector3.new(150, 0, 0), t = "Schild", ton = "schild", fern = true })
		local eigenS = wortTon({ pos = camPos + M.Vector3.new(150, 0, 0), t = "Geschützt", ton = "schild" })
		local _, fremdS = wortTon({ pos = camPos + M.Vector3.new(5, 0, 0), t = "Ausgewichen", ton = "knall" })
		local _, ohneS = wortTon({ pos = camPos + M.Vector3.new(5, 0, 0), t = "Ausgewichen" })
		pruefe("Schild-Ton: Schild eines anderen nah (20 Studs) ja, fern (150) nein; eigener Treffer am Startschutz auch auf 150 Studs; kein anderer Ton über diese Meldung",
			nahS == 1 and fernS == 0 and eigenS == 1 and fremdS == 0 and ohneS == 0, nahS .. " / " .. fernS .. " / " .. eigenS .. " / " .. fremdS .. " / " .. ohneS)
	end
	-- Schrot: acht Treffermeldungen im selben Augenblick klingen wie eine (die Summe zählt alle), ein Kopftreffer darunter kommt trotzdem durch
	M.lauf(0.1)
	local schrot = tonBei(function()
		for _ = 1, 8 do Effekt.OnClientEvent:Fire("treffer", { dmg = 10 }) end
	end)
	M.lauf(0.1)
	local schrotKopf = tonBei(function()
		for nr = 1, 8 do Effekt.OnClientEvent:Fire("treffer", { dmg = 10, kopf = nr == 3 or nr == 5 }) end
	end)
	M.lauf(0.1)
	local einzeln = tonBei(function()
		Effekt.OnClientEvent:Fire("treffer", { dmg = 10 })
		M.lauf(0.1)
		Effekt.OnClientEvent:Fire("treffer", { dmg = 10 })
	end)
	pruefe("Ton: acht Schrot-Treffer im selben Augenblick klingen einmal, ein Kopftreffer darunter zusätzlich einmal, Treffer nacheinander jeder für sich",
		schrot == "treffer" and schrotKopf == "treffer,kopftreffer" and einzeln == "treffer,treffer", schrot .. " | " .. schrotKopf .. " | " .. einzeln)
	ordner.Parent = nil
	table.clear(M.gespielt)

	-- Sprache: Regeln des Übersetzers
	pruefe("Sprache: Start nach Roblox-Einstellung (de-de → Deutsch, sonst Englisch)", Sprache.sprache == "de" and Sprache.ausGebiet("de-de") == "de" and Sprache.ausGebiet("de-at") == "de" and Sprache.ausGebiet("en-us") == "en" and Sprache.ausGebiet(nil) == "en")
	pruefe("Sprache: auf Deutsch bleibt jeder Text, wie er ist", Sprache.t("Nachladen …") == "Nachladen …" and Sprache.t("1.500 Coins") == "1.500 Coins")
	Sprache.setzen("en")
	local u = Sprache.t
	pruefe("Sprache: Englisch ersetzt ganze Wendungen, Zahlen bekommen Kommas", u("Nachladen …") == "Reloading …" and u("Öffnen") == "Open" and u("12.500") == "12,500" and u("1.5") == "1.5" and u("Welle 3") == "Wave 3", u("Nachladen …") .. " | " .. u("12.500") .. " | " .. u("Welle 3"))
	pruefe("Sprache: nur an Wortgrenzen (kein Ersetzen mitten im Wort), Namen bleiben", u("Öffnener") == "Öffnener" and u("xÖffnen") == "xÖffnen" and u("Tester") == "Tester" and u("") == "", u("Öffnener") .. " | " .. u("xÖffnen"))
	pruefe("Sprache: längste Wendung gewinnt", u("Zu wenig Coins (500 nötig).") == "Not enough coins (500 needed).", u("Zu wenig Coins (500 nötig)."))
	pruefe("Sprache: Hinweis nach dem eigenen Abschuss ist englisch, der Name bleibt",
		u("ZERSTÖRT von Rosti · Kopfschuss – weiter in 3") == "DESTROYED by Rosti · headshot – back in 3" and u("ZERSTÖRT – weiter in 1") == "DESTROYED – back in 1" and u("weiter in der nächsten Runde") == "back in the next round"
			and u("weiter mit der nächsten Welle") == "back with the next wave" and u("gleich geht es weiter") == "back in a moment" and u("ZERSTÖRT – gleich geht es weiter") == "DESTROYED – back in a moment",
		u("ZERSTÖRT von Rosti · Kopfschuss") .. " | " .. u("weiter in 3") .. " | " .. u("weiter in der nächsten Runde") .. " | " .. u("weiter mit der nächsten Welle"))
	pruefe("Sprache: „NOCH 1 MINUTE“ ist englisch", u("NOCH 1 MINUTE") == "1 MINUTE LEFT", u("NOCH 1 MINUTE"))
	pruefe("Sprache: Serien im Banner sind englisch, Name und Zahl bleiben", u("SERIE ×5 – Rosti zerstört") == "STREAK ×5 – Rosti destroyed" and u("SERIE BEENDET – Rosti zerstört") == "STREAK ENDED – Rosti destroyed",
		u("SERIE ×5 – Rosti zerstört") .. " | " .. u("SERIE BEENDET – Rosti zerstört"))
	pruefe("Sprache: „RACHE“ und „VORLAGE“ im Banner sind englisch, der Name bleibt", u("RACHE – Rosti zerstört") == "REVENGE – Rosti destroyed" and u("VORLAGE – Rosti zerstört") == "ASSIST – Rosti destroyed",
		u("RACHE – Rosti zerstört") .. " | " .. u("VORLAGE – Rosti zerstört"))
	-- Hinweis nach dem eigenen Abschuss in den übrigen Spielarten (direkt an der Anzeige, ohne Match): Blitz zeigt gleich „1“,
	-- Zombies und Klassik nennen Welle und Runde, eine alte Meldung (vor mehr als 1,5 s) gilt nicht für diesen Tod
	do
		Sprache.setzen("de")
		local standEcht, figurEcht = Gui.stand, Gui.figurZeit
		local function zeile(stand: any, wer: string?, sek: number?, alt: boolean?): string
			Gui.stand = stand
			Gui.figurZeit = M.jetzt() + (if alt then 5 else 0)
			Gui.totVon(wer, false, sek, stand.modus)
			Gui.tot()
			return Gui.totText.Text
		end
		local bz = zeile({ phase = "spiel", modus = "bz" }, "Rosti", 1.1)
		local zm = zeile({ phase = "spiel", modus = "zm" }, "Läufer", nil)
		local kl = zeile({ phase = "spiel", modus = "kl", klPhase = "kampf" }, nil, nil)
		local alt = zeile({ phase = "spiel", modus = "dm" }, "Rosti", 3, true)
		Gui.stand = { phase = "ende", modus = "dm" }
		Gui.tot()
		local weg = Gui.totText.Text
		-- Wenig Leben: Das Bild pulsiert rot ab einem Viertel; aus bei mehr Leben, bei null und sobald man zerstört ist
		local function rot(hp: number): boolean
			Gui.leben(hp, 100)
			return Gui.knappBild.BackgroundTransparency < 1
		end
		Gui.stand = { phase = "spiel", modus = "dm" }
		local r100, r25, r26, r10 = rot(100), rot(25), rot(26), rot(10)
		Gui.tot()
		local rTot = Gui.knappBild.BackgroundTransparency < 1
		local r8, r0 = rot(8), rot(0)
		-- Endet das Match bei wenig Leben, hört das Pulsieren auf (Ergebnis-Bild, Lobby)
		local r12 = rot(12)
		Gui.stand = { phase = "ende", modus = "dm" }
		local rEnde = rot(12) -- gleiches Leben, nur das Match ist vorbei
		local rLobby = rot(11)
		pruefe("Wenig Leben: rotes Pulsieren ab einem Viertel (25 von 100), aus bei 26, bei 0, sobald man zerstört ist und wenn das Match endet",
			not r100 and r25 and not r26 and r10 and not rTot and r8 and not r0 and r12 and not rEnde and not rLobby,
			string.format("100:%s 25:%s 26:%s 10:%s zerstört:%s 8:%s 0:%s 12:%s Matchende:%s Lobby:%s", tostring(r100), tostring(r25), tostring(r26), tostring(r10), tostring(rTot), tostring(r8),
				tostring(r0), tostring(r12), tostring(rEnde), tostring(rLobby)))
		Gui.leben(100, 100)
		Gui.stand, Gui.figurZeit = standEcht, figurEcht
		pruefe("Nach dem eigenen Abschuss: Blitz zeigt gleich „weiter in 1“, Zombies und Klassik nennen Welle und Runde, eine alte Meldung gilt nicht, am Matchende ist der Hinweis weg",
			bz == "ZERSTÖRT von Rosti – weiter in 1" and zm == "ZERSTÖRT von Läufer – weiter mit der nächsten Welle" and kl == "ZERSTÖRT – weiter in der nächsten Runde"
				and alt == "ZERSTÖRT – gleich geht es weiter" and weg == "", bz .. " | " .. zm .. " | " .. kl .. " | " .. alt .. " | '" .. weg .. "'")
		Sprache.setzen("en")
	end
	local luecken = {}
	for _, w in D.WAFFEN do
		if deutschIn(u(w.n)) then table.insert(luecken, w.n) end
	end
	for _, k in D.KARTEN do
		if deutschIn(u(k.n)) then table.insert(luecken, k.n) end
	end
	for _, h in geladen["shared/ModellDaten"].HUETE do
		if deutschIn(u(h.n)) then table.insert(luecken, h.n) end
	end
	pruefe("Sprache: Namen aller Waffen, Karten und Hüte sind auf Englisch ohne deutsche Reste", #luecken == 0, if #luecken > 0 then table.concat(luecken, ", ") else (#D.WAFFEN + #D.KARTEN + 27) .. " Namen")
	Sprache.setzen("de")

	-- Sprache im Menü: jeder Reiter auf Englisch ohne deutschen Rest, zurück auf Deutsch steht wieder genau der alte Text
	local function texte(): string
		local l = {}
		for _, o in pg:GetDescendants() do
			if (o.ClassName == "TextLabel" or o.ClassName == "TextButton") and not rawget(o, "_weg") then table.insert(l, o.Text) end
		end
		return table.concat(l, "\n")
	end
	local zurueck, anders = true, 0
	for _, r in { "spielen", "arsenal", "skins", "aufgaben", "pass", "kisten", "fortschritt", "code" } do
		Gui.menu(true, r)
		local vor = texte()
		englischSehen("Reiter " .. r)
		Gui.sprache("en")
		if texte() ~= vor then anders += 1 end
		Gui.sprache("de")
		if texte() ~= vor then zurueck = false end
	end
	fehlerZeigen("Sprache im Menü")
	enBericht("Sprache: alle acht Reiter des Menüs auf Englisch ohne deutschen Text")
	pruefe("Sprache: Englisch ändert jeden Reiter, Deutsch stellt genau den alten Text wieder her", anders == 8 and zurueck, anders .. " von 8 geändert")
	local merkmale = 0
	for _, o in pg:GetDescendants() do
		if o:GetAttribute("TextDe") ~= nil then merkmale += 1 end
	end
	pruefe("Sprache: nach dem Zurückschalten bleibt nichts Gemerktes an den Texten hängen", merkmale == 0, merkmale)
	-- Daily-Code: das Code-Wort wird nie übersetzt
	local datVor = Gui.profil.dailyDa
	Gui.profil.dailyDa = false
	Gui.menu(true, "code")
	Gui.sprache("en")
	Gui.profil.dailyDa = datVor
	local wort, zeile = tostring(profilLetzt.daily), nil
	for _, o in pg:GetDescendants() do
		if o.ClassName == "TextLabel" and not rawget(o, "_weg") and string.find(o.Text, "Daily code today", 1, true) then zeile = o.Text end
	end
	local feldText = nil
	for _, o in pg:GetDescendants() do
		if o.ClassName == "TextBox" and not rawget(o, "_weg") then feldText = o.Text end
	end
	pruefe("Daily-Code: steht schon im Feld, ein Tipp auf „Einlösen“ reicht", feldText == wort, feldText)
	pruefe("Sprache: Daily-Code-Zeile ist englisch, das Code-Wort bleibt unverändert", zeile ~= nil and string.find(zeile, wort, 1, true) ~= nil and not deutschIn((string.gsub(zeile :: string, wort, "", 1))), zeile)
	-- Das Feld unter „Mehr“ öffnet das Fenster mit allen Sprachen; die Wahl gilt sofort, und der Server merkt sie sich (ausführlich: tests/sprachen.test.luau)
	local wahlF: any = nil
	for _, o in pg:GetDescendants() do
		if o.Name == "Sprachwahl" and not rawget(o, "_weg") then wahlF = o end
	end
	local function feldS(): any -- jedes Mal frisch: Die Seite wird beim Wechsel neu gebaut
		Gui.menu(true, "mehr")
		for _, o in pg:GetDescendants() do
			if o.Name == "Mehr_sprache" and not rawget(o, "_weg") then return o end
		end
		return nil
	end
	local function heisst(): string
		local f = feldS()
		return if f then f:FindFirstChild("Eingestellt").Text else "fehlt"
	end
	pruefe("Sprache: Das Feld unter „Mehr“ zeigt die gewählte Sprache", heisst() == "English", heisst())
	if feldS() and wahlF then
		local function druck(b: any)
			Gui.klickZeit = -1
			b.Activated:Fire()
			M.lauf(0.05)
		end
		local raster = wahlF:FindFirstChild("Raster", true)
		druck(feldS())
		local auf = wahlF.Visible
		druck(raster:FindFirstChild("Sprache_de"))
		local a, sa, zuA = heisst(), p.sprache, not wahlF.Visible
		druck(feldS())
		druck(raster:FindFirstChild("Sprache_en"))
		local b, sb = heisst(), p.sprache
		druck(feldS())
		druck(raster:FindFirstChild("Sprache_de"))
		pruefe("Sprache: Das Feld öffnet die Auswahl, die Wahl gilt sofort und der Server merkt sie sich", auf and zuA and a == "Deutsch" and sa == "de" and b == "English" and sb == "en" and heisst() == "Deutsch" and p.sprache == "de" and Sprache.sprache == "de",
			tostring(auf) .. "/" .. tostring(zuA) .. " " .. a .. "/" .. tostring(sa) .. " → " .. b .. "/" .. tostring(sb))
	end
	for _, unsinn in { "xx", "DE", "", 5, true } :: { any } do Aktion:FireServer("sprache", unsinn) end
	M.lauf(0.05)
	pruefe("Sprache: Unsinn als Sprache wird nicht gespeichert", p.sprache == "de", tostring(p.sprache))
	Gui.sprache("de")
	Gui.menu(true, "code")
	fehlerZeigen("Ton und Sprache")
	pruefe("Ton- und Sprach-Prüfungen laufen in der Pause vor dem ersten Match", M.jetzt() - zeit0 < 20 and standLetzt.phase == "pause", string.format("%.2f s, seit Beginn %.2f s von 180 s Pause", M.jetzt() - zeit0, M.jetzt()))
end
-- 3e) Ton.luau: echte Töne aus dem Creator Store, Musik je Lage, Schritte, Knöpfe, Regler
do
	local Ton = geladen["client/Ton"]
	local cam = workspace.CurrentCamera
	local Tondienst = game:GetService("SoundService")
	local function gezaehlt(name: string, ab: number): number
		local z = 0
		for i = ab + 1, #M.gespielt do
			if M.gespielt[i].name == name then z += 1 end
		end
		return z
	end
	-- Jeder Name spielt seinen echten Ton (geladen beim Start), auch die Zweitnamen
	-- (Schritte, Hover und Zombies zuerst: ab 16 Tönen zugleich fallen sie mit Absicht weg)
	M.lauf(4.1) -- ausklingen lassen
	-- Die Raketentöne lädt das Spiel erst, wenn der Raketenkrieg kommt: Bis dahin klingt der Ersatzton, danach der echte
	-- (Nebengeräusche zuerst: Sie fallen im Gedränge weg)
	-- (Teilt sich ein Raketenton die Aufnahme mit einem Ton, der von Anfang an geladen ist, klingt er gleich echt.)
	local rkErsatz, rkZahl, rkStumm = 0, 0, {}
	local schonDa = {}
	for _, liste in { Ton.TON_NAMEN, Ton.NEU } do
		for name, e in liste do
			if string.sub(name, 1, 3) == "rk_" then continue end
			for _, id in e.id do schonDa[id] = true end
		end
	end
	-- (Der Truhenfilm borgt sich ein paar Raketentöne: Die lädt das Menü mit den Kisten vor, sie klingen dann gleich echt.)
	local geborgt = 0
	for _, st in geladen["shared/Truhen"].STUFEN do
		for _, l in st.toene do
			for _, k in l do
				local e = if string.sub(k.ton, 1, 3) == "rk_" then Ton.NEU[k.ton] else nil
				if e then
					geborgt += 1
					for _, id in e.id do schonDa[id] = true end
				end
			end
		end
	end
	for _, leise in { true, false } do
		for name, e in Ton.NEU do
			if string.sub(name, 1, 3) == "rk_" and (Ton.NEBEN[name] == true) == leise then
				rkZahl += 1
				local s = Ton.ton(name)
				local id = s and tonumber(string.match(s.SoundId, "^rbxassetid://(%d+)$"))
				if s and (not table.find(e.id, id) or schonDa[id]) then rkErsatz += 1 end
				if not s then table.insert(rkStumm, name) end
			end
		end
	end
	pruefe("Ton.luau: Raketentöne sind vor dem ersten Raketenkrieg nicht geladen, aber jeder hat einen Ersatzton", geborgt > 0 and rkZahl >= 16 and rkErsatz == rkZahl and #rkStumm == 0, rkErsatz .. " von " .. rkZahl .. " mit Ersatzton oder schon geladener Aufnahme, stumm: " .. #rkStumm .. " " .. table.concat(rkStumm, ", "))
	-- Abschuss-Effekte und Feuerwerk (Feld „spaeter“): erst auf Zuruf geladen, vorher klingt der Ersatzton
	local spaet, spaetNamen, spaetStumm = 0, {} :: { string }, ""
	M.lauf(4.1) -- die Raketentöne ausklingen lassen: Im Gedränge fielen leise Töne weg
	for name, e in Ton.NEU do
		if e.spaeter then
			spaet += 1
			table.insert(spaetNamen, name)
			if not Ton.ton(name) then spaetStumm ..= name .. " " end
			M.lauf(1.5)
		end
	end
	pruefe("Ton.luau: Effekt- und Feuerwerkstöne klingen auch, bevor sie geladen sind", spaet == 10 and spaetStumm == "", spaet .. " Namen " .. spaetStumm)
	M.task.spawn(Ton.nameVorladen, spaetNamen) -- wartet auf das Laden
	Ton.stand({ phase = "pause", modus = "rk", rest = 60 })
	M.lauf(4.1) -- laden und die Probe ausklingen lassen
	-- Töne der Zusätze (Team-Deathmatch „tdm_“, Klassik „kl_“) lädt erst das erste Match der Spielart: hier von Hand, danach müssen auch sie echt klingen
	local zusatzNamen: { string } = {}
	for name in Ton.NEU do if string.sub(name, 1, 4) == "tdm_" or string.sub(name, 1, 3) == "kl_" then table.insert(zusatzNamen, name) end end
	M.task.spawn(Ton.nameVorladen, zusatzNamen) -- (wartet auf das Netz)
	M.lauf(4.1)
	local anzahl, falsch = 0, {}
	local fxZahl = 0 -- Effekte überall (Effekthalle.luau, Effektkampf.luau)
	for name in Ton.NEU do if string.sub(name, 1, 3) == "fx_" then fxZahl += 1 end end
	local knZahl = 0 -- Explosionen überall (Knallton.luau)
	for name in Ton.NEU do if string.sub(name, 1, 3) == "kn_" then knZahl += 1 end end
	local neben = {}
	for name in Ton.NEBEN do neben[name] = Ton.NEU[name] end
	for _, liste in { neben, Ton.TON_NAMEN, Ton.NEU } do
		for name, e in liste do
			if liste ~= neben and neben[name] then continue end
			anzahl += 1
			local s = Ton.ton(name)
			local nr = s and tonumber(string.match(s.SoundId, "^rbxassetid://(%d+)$"))
			if not nr or not table.find(e.id, nr) or not e.ersatz[1] then table.insert(falsch, name) end
		end
	end
	local bossZahl = 0 -- Töne der Bosse stehen in Bosston.luau
	for _ in geladen["client/Bosston"].TOENE do bossZahl += 1 end
	local gedraenge = Ton.zahl() >= 16 and Ton.ton("schritt") == nil and Ton.ton("treffer") ~= nil
	pruefe("Ton.luau: im Gedränge (ab 16 Tönen) fallen Schritte weg, Treffer nicht", gedraenge, Ton.zahl())
	pruefe("Ton.luau: jeder Name spielt seinen echten Ton aus dem Creator Store", anzahl == 62 + rkZahl + fxZahl + knZahl + spaet + #zusatzNamen + bossZahl and fxZahl == 36 and knZahl == 8 and #falsch == 0, anzahl .. " Namen" .. (if #falsch > 0 then ", falsch: " .. table.concat(falsch, ", ") else ""))
	local fehlt = {}
	M.lauf(4.1) -- ausklingen lassen
	for _, name in { "klick", "hover", "kauf", "levelauf", "aufgabe", "countdown", "los", "sieg", "niederlage", "kisteWackeln", "kisteAuf", "selten1", "selten2", "selten3", "selten4", "selten5", "serie", "medaille" } do
		M.lauf(0.03)
		if not Ton.spiele(name) then table.insert(fehlt, name) end
	end
	pruefe("Ton.luau: Ton.spiele kennt alle zugesagten Namen", #fehlt == 0 and Ton.spiele("quatsch") == nil, table.concat(fehlt, ", "))
	-- Lädt eine Nummer nicht, spielt der Ersatz; kommt sie doch noch, spielt sie
	Ton.NEU.probe = { id = { 111 }, ersatz = { "knopf", 1 } }
	M.tonKaputt["rbxassetid://111"] = true
	local f1, f2, s1, s2 = 0, 0, "", ""
	M.task.spawn(function()
		f1 = Ton.vorladen({ 111 })
		s1 = Ton.ton("probe").SoundId
		M.tonKaputt["rbxassetid://111"] = nil
		f2 = Ton.vorladen({ 111 })
		s2 = Ton.ton("probe").SoundId
	end)
	M.lauf(0.3)
	Ton.NEU.probe = nil
	pruefe("Ton.luau: Ein Ton, der nicht lädt, wird ersetzt – lädt er später doch, gilt er", f1 == 1 and s1 == "rbxasset://sounds/button.wav" and f2 == 0 and s2 == "rbxassetid://111", s1 .. " → " .. s2)
	-- Welche Musik, welche Umgebung?
	local function lage(s: any): string
		local a, b = Ton.lageAus(s)
		return a .. "/" .. b
	end
	local soll = {
		{ { phase = "pause" }, "lobby/lobby" },
		{ { phase = "spiel", modus = "dm", karte = "Lavagrube", rest = 200 }, "match/lava" },
		{ { phase = "spiel", modus = "tdm", karte = "Containerhafen", rest = 30 }, "endspurt/port" },
		{ { phase = "spiel", modus = "gg", karte = "Gletscher", rest = 0, ohneUhr = true }, "match/ice" },
		{ { phase = "spiel", modus = "kl", karte = "Mondbasis", rest = 12 }, "match/moon" },
		{ { phase = "spiel", modus = "zm", karte = "Werkhalle", rest = 0, zombies = 4, ohneUhr = true }, "zombie/zmb" },
		{ { phase = "spiel", modus = "zm", karte = "Werkhalle", rest = 0, zombies = 0, ohneUhr = true }, "zombieruhe/zmb" },
		{ { phase = "ende", modus = "dm", karte = "Dachgarten", ergebnis = { sieg = true } }, "sieg/roof" },
		{ { phase = "ende", modus = "dm", karte = "Dachgarten", ergebnis = { sieg = false } }, "niederlage/roof" },
	}
	local daneben = {}
	for _, x in soll do
		if lage(x[1]) ~= x[2] then table.insert(daneben, x[2] .. " statt " .. lage(x[1])) end
	end
	local ohneKlang = {}
	for _, k in D.KARTEN do
		if not Ton.UMGEBUNG[k.th] then table.insert(ohneKlang, k.n) end
	end
	pruefe("Ton.luau: Musik und Umgebungsklang passen zur Lage, jede Kartenwelt hat ihren Klang", #daneben == 0 and #ohneKlang == 0, table.concat(daneben, "; ") .. table.concat(ohneKlang, ", "))
	-- Überblenden: beim Wechsel läuft das alte Stück aus, danach bleibt genau eines übrig
	local function stuecke(gruppe: string): number
		local z = 0
		for _, s in Tondienst:GetChildren() do
			if s:IsA("Sound") and s.SoundGroup and s.SoundGroup.Name == gruppe and (gruppe == "Musik" or s.Looped) then z += 1 end
		end
		return z
	end
	local m1 = Ton.musikJetzt()
	Ton.stand({ phase = "spiel", modus = "dm", karte = "Lavagrube", rest = 200, wartet = false })
	local m2, sm = Ton.musikJetzt()
	local u2 = Ton.umgebungJetzt()
	local beide = stuecke("Musik")
	Ton.stand(standLetzt)
	local m3 = Ton.musikJetzt()
	M.lauf(3.2)
	pruefe("Ton.luau: Musik wechselt mit weichem Übergang, danach spielt genau ein Stück (und ein Umgebungsklang)", m1 == "lobby" and m2 == "match" and u2 == "lava" and sm.Looped and beide == 2 and m3 == "lobby" and stuecke("Musik") == 1 and stuecke("Effekte") == 1,
		string.format("%s → %s (%s) → %s, beim Wechsel %d, danach %d + %d", tostring(m1), tostring(m2), tostring(u2), tostring(m3), beide, stuecke("Musik"), stuecke("Effekte")))
	local halle = workspace:FindFirstChild("Lobby")
	-- Sieben Portale könnten summen, zu hören sind höchstens zwei: von jeder Stelle der Halle aus die nächsten
	local summer: { any } = {}
	for _, s in halle:GetDescendants() do
		if s:IsA("Sound") and s.Name == "PortalSummen" then table.insert(summer, s) end
	end
	local camVor = cam.CFrame
	local meiste, richtig = 0, 0
	for i = 1, 7 do
		local wo = LobbyM.portal(i) + M.Vector3.new(0, 5, 0)
		cam.CFrame = M.CFrame.lookAt(wo, LobbyM.MITTE + M.Vector3.new(0, 5.1, 0))
		M.lauf(1.8)
		local an, nah, weit = 0, nil, math.huge
		for _, s in summer do
			local d = (s.Parent.Position - wo).Magnitude
			if d < weit then nah, weit = s, d end
			if s.IsPlaying and s.RollOffMaxDistance > 9 then an += 1 end
		end
		meiste = math.max(meiste, an)
		if nah and nah.IsPlaying and nah.RollOffMaxDistance > 30 then richtig += 1 end
	end
	cam.CFrame = camVor
	pruefe("Ton.luau: Alle sieben Portale können summen, zu hören sind höchstens zwei zugleich, und immer das, vor dem man steht", #summer == 7 and meiste >= 1 and meiste <= 2 and richtig == 7, #summer .. " Töne, höchstens " .. meiste .. " zugleich, richtig " .. richtig .. " von 7")
	-- Schritte: im Stehen keine, beim Gehen etwa drei je Sekunde, im Sprint mehr; andere hört man von ihrer Stelle
	local figur, camAlt = ich.Character, cam.CFrame
	local hum = figur:FindFirstChildOfClass("Humanoid")
	local wAlt = hum.WalkSpeed
	M.lauf(0.6)
	local ab = #M.gespielt
	M.lauf(0.6)
	local stehend = gezaehlt("schritt", ab)
	local wurzel = figur.PrimaryPart
	local function gehen(tempo: number): number
		wurzel.CFrame = M.CFrame.new(LobbyM.MITTE + M.Vector3.new(-12, 3, 26))
		M.lauf(0.1)
		hum.WalkSpeed = tempo
		hum:Move(M.Vector3.new(1, 0, 0))
		local a0 = #M.gespielt
		M.lauf(1)
		hum:Move(M.Vector3.new(0, 0, 0))
		return gezaehlt("schritt", a0)
	end
	local geht, rennt = gehen(16.9), gehen(23)
	hum.WalkSpeed = wAlt
	local fremd = zweiter.Character.PrimaryPart
	cam.CFrame = M.CFrame.new(fremd.Position + M.Vector3.new(0, 0, 15))
	local fremdTon: any = nil
	do
		local h2 = zweiter.Character:FindFirstChildOfClass("Humanoid")
		h2:Move(M.Vector3.new(0, 0, 1))
		M.lauf(0.6, function() cam.CFrame = M.CFrame.new(fremd.Position + M.Vector3.new(0, 0, 15)) end)
		h2:Move(M.Vector3.new(0, 0, 0))
		local klotz = (workspace:FindFirstChild("Effekte") or workspace):FindFirstChild("TonAnker")
		for _, a in klotz:GetChildren() do
			local s = a:FindFirstChildOfClass("Sound")
			if s and s.Name == "schritt" and (a.WorldPosition - fremd.Position).Magnitude < 12 then fremdTon = s end
		end
	end
	cam.CFrame = camAlt
	pruefe("Ton.luau: Schritte – im Stehen still, gehend etwa 3 je Sekunde, im Sprint mehr, fremde von ihrer Stelle", stehend == 0 and geht >= 2 and geht <= 3 and rennt > geht and fremdTon ~= nil and fremdTon.RollOffMaxDistance == Ton.SCHRITT_WEIT,
		string.format("%d / %d / %d, fremd %s", stehend, geht, rennt, tostring(fremdTon ~= nil)))
	-- Knöpfe klicken von selbst, die Kampf-Knöpfe unter „Hud“ und die Mausfreigabe nicht
	local function klicks(b: any): number
		local a0 = #M.gespielt
		b.Activated:Fire()
		return gezaehlt("knopf", a0)
	end
	local schirm = pg:FindFirstChild("Blechduell")
	local function neuerKnopf(eltern: any, modal: boolean?): any
		local b = M.inst("TextButton", "Probe")
		b.Modal = modal == true
		b.Parent = eltern
		return b
	end
	local b1, b2, b3 = neuerKnopf(schirm), neuerKnopf(schirm:FindFirstChild("Hud")), neuerKnopf(schirm, true)
	local k1, k2, k3 = klicks(b1), klicks(b2), klicks(b3)
	M.lauf(0.3)
	local mausAb = #M.gespielt
	b1.MouseButton1Up:Fire()
	b1.Activated:Fire()
	local k4 = gezaehlt("knopf", mausAb) -- Maus: Loslassen und Auslösen ergeben zusammen einen Klick
	local h0 = #M.gespielt
	b1.MouseEnter:Fire()
	local hoverN = gezaehlt("hover", h0)
	b1:Destroy() b2:Destroy() b3:Destroy()
	pruefe("Ton.luau: neue Menü-Knöpfe klicken von selbst, Kampf-Knöpfe und unsichtbare Flächen nicht", k1 == 1 and k2 == 0 and k3 == 0 and k4 == 1 and hoverN == 1, k1 .. " / " .. k2 .. " / " .. k3 .. ", Hover " .. hoverN)
	-- Echte Menü-Knöpfe rufen in ihrer Aktion selbst W.klang("klick"): Zusammen mit dem Knopf-Ton von Ton.luau darf es trotzdem nur einmal klicken
	do
		local doppelt, geprueft = "", 0
		geladen["client/Gui"].menu(true, "mehr")
		for _, art in { "Maus", "Tastatur" } do
			for _, name in { "Mehr_sprache", "Zu" } do -- „Zu“ gehört zum Fenster, das „Sprache“ öffnet
				local b: any = nil
				for _, o in pg:GetDescendants() do
					if o.ClassName == "TextButton" and o.Name == name and not rawget(o, "_weg") and (name == "Mehr_sprache" or o:FindFirstAncestor("Sprachwahl")) then b = o end
				end
				if not b then continue end
				M.lauf(0.4)
				geladen["client/Gui"].klickZeit = -1
				local ab0 = #M.gespielt
				if art == "Maus" then b.MouseButton1Up:Fire() end
				b.Activated:Fire()
				local kl = gezaehlt("knopf", ab0)
				geprueft += 1
				if kl ~= 1 then doppelt ..= art .. " " .. name .. ": " .. kl .. " Klicks; " end
			end
		end
		pruefe("Ton.luau: Ein Druck auf einen echten Menü-Knopf klickt genau einmal", doppelt == "" and geprueft == 4, doppelt .. geprueft .. " geprüft")
		M.lauf(0.1)
	end
	-- Klang.luau: Nachhall je Karte, Publikum, Herzschlag, Schritte je Boden
	do
		local Klang, LebenM = geladen["client/Klang"], geladen["client/Leben"]
		local ohneRaum = {}
		for _, k in D.KARTEN do
			if not Klang.RAUM[k.th] then table.insert(ohneRaum, k.n) end
		end
		local gEffekte = Tondienst:FindFirstChild("Effekte")
		local gKampf = gEffekte:FindFirstChild("Kampf")
		local eHall, eRegler = 0, 0
		for _, x in gKampf:GetChildren() do
			if x.ClassName == "ReverbSoundEffect" then eHall += 1 elseif x.ClassName == "EqualizerSoundEffect" and x.Name ~= "Taub" then eRegler += 1 end -- „Taub“: Knallton.luau, nur kurz nach einem großen Knall an
		end
		local tSchuss, tKnopf = WaffeC.schussTon(1, 0.5), Ton.spiele("klick")
		pruefe("Klang: Jede Kartenwelt hat ihren Nachhall, die Höhle den längsten – er liegt nur auf den Tönen der Arena, nicht auf den Knöpfen",
			#ohneRaum == 0 and Klang.RAUM.cave[1] > Klang.RAUM.roof[1] * 3 and eHall == 1 and eRegler == 1 and tSchuss.SoundGroup == gKampf and tKnopf.SoundGroup == gEffekte,
			table.concat(ohneRaum, ", ") .. eHall .. " Hall, " .. eRegler .. " Regler")
		local echte = LebenM.dinge
		local dmStand = { phase = "spiel", modus = "dm", karte = "Lavagrube", rest = 200 }
		-- ohne Zuschauer bleibt es still
		LebenM.dinge = {}
		Klang.stand(nil, dmStand)
		M.lauf(0.3)
		local leer = Klang.menge or Klang.abschuss(true)
		for i = 1, 10 do
			table.insert(LebenM.dinge, { art = "fan", basis = M.CFrame.new(cam.CFrame.Position + M.Vector3.new(40 + i, 5, 0)), teile = {}, lage = {}, ph = 0, tempo = 1 })
		end
		-- Der echte Server meldet nebenher weiter „Pause“; fällt das genau in diese 0,3 s, wäre das Publikum weg. Darum den gestellten Stand halten.
		M.lauf(0.3, function() Klang.stand(nil, dmStand) end)
		local da = Klang.menge
		local j0 = #M.gespielt
		local erster, nochmal, fremder = Klang.abschuss(true), Klang.abschuss(true), Klang.abschuss(false)
		local klingt = gezaehlt("Jubel", j0)
		local ort: any = nil
		for _, a in (workspace:FindFirstChild("Effekte") or workspace):FindFirstChild("TonAnker"):GetChildren() do
			if a.Name == "Jubel" then ort = a.WorldPosition end
		end
		local wild = Klang.erregung
		M.lauf(4)
		local ruhig = Klang.erregung
		pruefe("Klang: Das Publikum jubelt beim eigenen Abschuss von der nächsten Tribüne, einmal statt dauernd, und beruhigt sich wieder; ohne Zuschauer bleibt es still",
			not leer and da and erster and not nochmal and not fremder and klingt == 1 and ort ~= nil and (ort - cam.CFrame.Position).Magnitude < 45 and wild > 0.9 and ruhig < 0.2,
			string.format("%d Jubel, Stimmung %.2f → %.2f", klingt, wild, ruhig))
		-- (der echte Server meldet nebenher weiter „Pause“: der gestellte Stand gilt nur bis zur nächsten Meldung)
		Klang.stand(nil, dmStand)
		M.lauf(0.15, function() Klang.stand(nil, dmStand) end)
		local e0 = #M.gespielt
		Klang.stand(dmStand, { phase = "ende", modus = "dm", karte = "Lavagrube", ergebnis = { sieg = true } })
		local amEnde = gezaehlt("Jubel", e0)
		local ueberall = game:GetService("SoundService"):FindFirstChild("Jubel") ~= nil -- die Kamera springt gleich zur Siegerehrung: Ein Jubel an der Tribüne wäre dort nicht zu hören
		Klang.stand(nil, { phase = "spiel", modus = "zm", karte = "Lavagrube", zombies = 3 })
		M.lauf(0.3)
		local beiZombies = Klang.menge or Klang.abschuss(true)
		pruefe("Klang: Am Ende eines Matches jubelt die Menge einmal und ist auch bei der Siegerehrung zu hören, bei Zombies ist niemand auf den Rängen", amEnde == 1 and ueberall and not beiZombies, amEnde .. " / " .. tostring(beiZombies))
		-- Herzschlag: erst unter 30 % Leben, nie in der Lobby
		local regler = gKampf:FindFirstChildOfClass("EqualizerSoundEffect")
		local hpAlt = hum.Health
		hum.Health = hum.MaxHealth * 0.5
		M.lauf(0.6, function() Klang.welt = "lava" end)
		local halb = Klang.herz
		hum.Health = hum.MaxHealth * 0.1
		M.lauf(0.6, function() Klang.welt = "lava" end)
		local knapp, dumpf = Klang.herz, regler.Enabled and regler.HighGain or 0
		Klang.stand(nil, standLetzt)
		M.lauf(1.2)
		local inLobby = Klang.herz
		hum.Health = hpAlt
		LebenM.dinge = echte
		pruefe("Klang: Unter 30 % Leben pocht das Herz und die Arena klingt dumpf, bei halbem Leben und in der Lobby nicht",
			halb < 0.01 and knapp > 0.6 and dumpf < -8 and inLobby < 0.05, string.format("%.2f / %.2f (%.0f dB) / %.2f", halb, knapp, dumpf, inLobby))
		-- Der Tritt klingt je Boden anders (die Nachbildung kennt nur Plastik: dem geben wir die Werte des Bodens)
		local plastik = M.Enum.Material.Plastic
		local function tritt(b: any): (number, number)
			Ton.BODEN[plastik] = b
			M.lauf(0.7)
			Ton.tritt(17)
			Ton.BODEN[plastik] = nil
			local g = M.gespielt[#M.gespielt]
			return g.tempo, g.laut
		end
		local tSchnee, lSchnee = tritt(Ton.BODEN[M.Enum.Material.Snow])
		local tBlech, lBlech = tritt(Ton.BODEN[M.Enum.Material.DiamondPlate])
		pruefe("Klang: Schritte klingen auf Blech heller und lauter als auf Schnee, Sand und Gras", tBlech > tSchnee * 1.3 and lBlech > lSchnee and Ton.BODEN[M.Enum.Material.Sand][1] < 1 and Ton.BODEN[M.Enum.Material.Grass][1] < 1,
			string.format("Tonhöhe %.2f / %.2f", tSchnee, tBlech))
		fehlerZeigen("Klang")
	end
	-- Gesten in der Lobby: Der Server lässt nur durch, was das Level hergibt, nur in der Lobby und nicht im Dauerfeuer
	do
		local Gesten, GL, Lob = geladen["shared/Gesten"], geladen["client/GestenLeiste"], geladen["server/Lobby"]
		local da: { string } = {}
		local lausch = Netz.holen("Effekt").OnClientEvent:Connect(function(art: any, e: any) if art == "geste" then table.insert(da, tostring(e.g)) end end)
		local sp = Spielstand.von(ich)
		local xp0, pr0 = sp.xp, sp.pr
		local function schick(nr: any): number
			local n = #da
			M.lauf(0.7)
			Aktion:FireServer("geste", nr)
			M.lauf(0.05)
			return #da - n
		end
		local lobby = Lob.hat(ich)
		sp.xp, sp.pr = 0, 0
		local winkt, zuFrueh = schick(1), schick(8) + schick(#Gesten.LISTE)
		local murks = schick(0) + schick(#Gesten.LISTE + 1) + schick(2.5e9) + schick(99) + schick(-1) + schick("salto") + schick(0 / 0) + schick(nil)
		sp.pr = 1
		local nachPrestige = schick(8)
		local vieleNeu = schick(9) + schick(#Gesten.LISTE) -- die neuen hinter der achten nimmt der Server genauso
		M.lauf(0.7)
		local n0 = #da
		for _ = 1, 10 do Aktion:FireServer("geste", 1) end
		M.lauf(0.05)
		local flut = #da - n0
		local hat0 = Lob.hat
		Lob.hat = function() return false end
		local imMatch = schick(1)
		Lob.hat = hat0
		pruefe("Gesten: In der Lobby sehen alle die Geste; zu hohes Level, Unsinn, Dauerfeuer und das Match bleiben ohne Wirkung; nach dem Prestige ist alles offen",
			lobby and winkt == 1 and zuFrueh == 0 and murks == 0 and nachPrestige == 1 and flut == 1 and imMatch == 0 and vieleNeu == 2 and da[1] == "winken" and da[2] == "salto" and da[3] == Gesten.LISTE[9].id,
			string.format("Lobby %s, %d/%d/%d/%d/%d/%d", tostring(lobby), winkt, zuFrueh, murks, nachPrestige, flut, imMatch))
		-- Siegertreppchen: Es gilt die letzte Geste, aber nur, was das Level hergibt
		sp.pr = 1
		schick(8)
		local gemerkt = Spielstand.geste(ich)
		sp.pr = 0
		local zuHoch = Spielstand.geste(ich)
		Aktion:FireServer("einstellung", "geste", 0.5)
		local krumm = Spielstand.geste(ich)
		pruefe("Gesten: Die letzte kommt auch aufs Siegertreppchen; was das Level nicht hergibt oder keinen Sinn ergibt, wird zum Tanz", gemerkt == "salto" and zuHoch == "tanz" and krumm == "tanz", gemerkt .. " / " .. zuHoch .. " / " .. krumm)
		sp.xp, sp.pr = xp0, pr0
		-- Leiste: Knopf nur in der Lobby und nicht über dem Menü
		local knopf = pg:FindFirstChild("Gesten") and pg.Gesten:FindFirstChild("GestenKnopf")
		local menuVor, filmVor = Gui.menuOffen, Gui.filmOffen
		Gui.menu(false)
		Gui.filmOffen = false
		if Gui.lohn and Gui.lohn.schau then Gui.lohn.schau.Visible = false end
		M.lauf(0.5)
		local inHalle, sicht = GL.inLobby(), knopf ~= nil and knopf.Visible
		GL.zeigen(true)
		local offen = GL.offen
		local function bilderDrin(): number
			local n = 0
			for _, x in pg.Gesten:GetDescendants() do if x.ClassName == "ViewportFrame" then n += 1 end end
			return n
		end
		M.lauf(0.6)
		local bilderAuf = bilderDrin()
		Gui.menu(true)
		M.lauf(0.5)
		local zu, weg = not GL.offen, knopf ~= nil and not knopf.Visible
		local bilderZu = bilderDrin()
		pruefe("Gesten: Jede Kachel zeigt ihren Roboter, bei geschlossener Leiste bleibt keiner im Speicher", bilderAuf == 8 and bilderZu == 0, bilderAuf .. " offen, " .. bilderZu .. " zu")
		Gui.menu(menuVor)
		Gui.filmOffen = filmVor
		pruefe("Gesten: Knopf und Leiste gibt es in der Lobby, das Menü schließt beide", inHalle and sicht and offen and zu and weg, tostring(inHalle) .. tostring(sicht) .. tostring(offen) .. tostring(zu) .. tostring(weg))
		lausch:Disconnect()
		fehlerZeigen("Gesten")
	end
	-- Kasse nur, wenn Coins weniger werden
	local Profil = Netz.holen("Profil")
	local a0 = #M.gespielt
	local mehr, weniger = table.clone(profilLetzt), table.clone(profilLetzt)
	local echtesProfil = profilLetzt
	mehr.coins += 100
	Profil.OnClientEvent:Fire(mehr)
	local beiMehr = gezaehlt("kauf", a0)
	Profil.OnClientEvent:Fire(weniger)
	local beiWeniger = gezaehlt("kauf", a0)
	Profil.OnClientEvent:Fire(echtesProfil)
	pruefe("Ton.luau: die Kasse klingelt beim Ausgeben, nicht beim Verdienen", beiMehr == 0 and beiWeniger == 1, beiMehr .. " / " .. beiWeniger)
	-- Regler im Menü unter „Einstellungen“
	Ton.musikLaut(1)
	Ton.effektLaut(0.25)
	Gui.menu(true, "einstellungen")
	local function druecken(anfang: string)
		for _, x in pg:GetDescendants() do
			if x.ClassName == "TextLabel" and string.sub(x.Text, 1, #anfang) == anfang then
				for _, y in x.Parent:GetDescendants() do
					if y.ClassName == "TextButton" then
						Gui.klickZeit = -1
						y.Activated:Fire()
						return
					end
				end
			end
		end
	end
	druecken("Musik: ")
	druecken("Effekte: ")
	local mv, ev = Ton.musikLaut(), Ton.effektLaut()
	pruefe("Ton.luau: Regler im Menü stellen Musik und Effekte getrennt (100 → 75 %, 25 % → Aus → 100 %)", mv == 0.75 and ev == 0 and Tondienst:FindFirstChild("Musik").Volume == 0.75 and Tondienst:FindFirstChild("Effekte").Volume == 0
		and Ton.prozent(ev) == "Aus" and Ton.leiser(0) == 1 and Ton.leiser(0.5) == 0.25, mv .. " / " .. ev)
	Ton.musikLaut(0.5)
	Ton.effektLaut(1)
	Gui.menu(true, "code")
	table.clear(M.gespielt) -- die Probe-Töne sollen in den Match-Zählungen unten nicht mitzählen
	fehlerZeigen("Ton.luau")
	pruefe("Ton.luau: Prüfungen laufen in der Pause vor dem ersten Match", standLetzt.phase == "pause", string.format("seit Beginn %.2f s von 180 s Pause", M.jetzt()))
end
-- Unsinn vom Spieler darf den Server nicht stören
for _, x in { { "waffeKaufen", 99 }, { "waffeKaufen", "x" }, { "aufsatz", "nix", 3 }, { "aufsatz", nil, nil }, { "skin", -1 }, { "skin", 1e9 }, { "weste", 2.5 }, { "helm", {} }, { "code", {} }, { "stimme", 8 }, { "stimme", 0 }, { "stimme", 1.5 }, { "stimme", "x" }, { "kiste", "x" }, { "kiste", 5 }, { "titan", {} }, { "angebot", 3 }, { "pass", "f", "x" }, { "pass", "q", 1 }, { "pass", "f", -3 }, { "pass", "f", 1e9 }, { "passPlus", 1 }, { "passStufe" }, { "prestige", {} }, { "sprache", "xx" }, { "sprache", {} }, { "sprache", 1 }, { "zmKauf", 0 / 0 }, { 5 }, { "gibtsnicht" } } do
	Aktion:FireServer(x[1], x[2], x[3])
end
local Schuss = Netz.holen("Schuss")
Schuss:FireServer(nil)
Schuss:FireServer("x", 5)
Schuss:FireServer({ { teil = 5, pos = "x" } })
Schuss:FireServer(M.Vector3.new(0, 0, 0), { {} })
M.lauf(0.3)
fehlerZeigen("Unsinn-Nachrichten vom Spieler")
Gui.menu(nil)

-- 4) Matches: jede Spielart einmal, Spieler zielt und schießt
local UIS = game:GetService("UserInputService")
local SCHUTZ_NACH: { number }? = nil
local GAST_STILL = false
local extra = { tdm = false, zuschauen = nil :: any, boss = nil :: any }
local cam = workspace.CurrentCamera
-- Wie Roblox in der Ich-Sicht: Die Figur dreht sich mit der Kamera (der Server prüft die Blickrichtung des Schützen)
M.ichSicht = function()
	-- Der Gast steht im Match nur herum. Damit er nicht nach 2 Minuten als untätig gilt, schaut er sich um (dafür gibt es eine eigene Prüfung).
	local gast = zweiter.Character and zweiter.Character.PrimaryPart
	if gast and not GAST_STILL then
		local w = math.floor(M.jetzt() / 10) * 0.7
		gast.CFrame = M.CFrame.lookAt(gast.Position, gast.Position + M.Vector3.new(math.cos(w), 0, math.sin(w)))
	end
	local c = ich.Character
	local w = c and c.PrimaryPart
	if not w then return end
	local l = cam.CFrame.LookVector
	local flach = M.Vector3.new(l.X, 0, l.Z)
	if flach.Magnitude < 0.05 then
		-- Blick fast senkrecht (Gegner direkt unter oder über einem): Roblox dreht die Figur trotzdem mit – die Richtung steckt dann
		-- in der Rechts-Achse der Kamera. Ohne das behielte die Figur ihre alte Richtung, und der Schummel-Schutz hielte Streukugeln für Schüsse nach hinten.
		local r = cam.CFrame.RightVector
		flach = M.Vector3.new(0, 1, 0):Cross(M.Vector3.new(r.X, 0, r.Z))
		if flach.Magnitude < 0.05 then return end
	end
	local pos = w.Position
	w.CFrame = M.CFrame.lookAt(pos, pos + flach)
end
local gespielt = {}
local zielHalt: boolean? = nil -- Zieltaste gehalten, nachgeladen, zielt wieder?
local function taste(an: boolean, typ: any, key: any)
	(if an then UIS.InputBegan else UIS.InputEnded):Fire({ UserInputType = typ or M.Enum.UserInputType.Keyboard, KeyCode = key or M.Enum.KeyCode.Unknown }, false)
end
local zielDy = 0 -- Zielhöhe über der Gegnermitte (Kopfschuss-Prüfung zielt höher)
local function zielen()
	local k = Kampf.von(ich)
	if not k or not k.lebt or not k.wurzel then return end
	local auge = k.wurzel.Position + M.Vector3.new(0, 1.5, 0)
	local best, bd = nil, 1e9
	for _, f in Kampf.liste do
		if f ~= k and f.lebt and f.wurzel and Kampf.feind(k, f) then
			local d = (f.wurzel.Position - auge).Magnitude
			if d < bd then best, bd = f, d end
		end
	end
	if best then
		cam.CFrame = M.CFrame.lookAt(auge, best.wurzel.Position + M.Vector3.new(0, zielDy, 0))
		-- wie ein echter Spieler auf den Gegner zulaufen (um Hindernisse herum), bis er nah ist und freie Sicht hat
		local weg = Kampf.wegZu(k, best.wurzel.Position)
		local sieht = Kampf.sicht(auge, best.wurzel.Position)
		k.hum:Move(if bd > 22 or not sieht then M.Vector3.new(weg.X, 0, weg.Z) else M.Vector3.zero)
	else
		-- Niemand da (Pause zwischen zwei Wellen): Die Kamera sitzt trotzdem im Kopf und läuft mit. Bliebe sie stehen, kämen die Schüsse von dort,
		-- wo er vorhin war, und der Schummel-Schutz hielte sie für Schüsse nach hinten
		cam.CFrame = M.CFrame.lookAt(auge, auge + cam.CFrame.LookVector)
	end
end
local abschuesse, matches, schadenSumme = 0, 0, 0
local enRunde = 0

-- Blitz: ein Treffer reicht, Zufallswaffe je Leben, Kopfgeld, nur große Karten
local function blitz(k: any)
	local karteGross = false
	for _, kk in D.KARTEN do
		if kk.n == standLetzt.karte and kk.big then karteGross = true end
	end
	pruefe("Blitz: läuft auf einer großen Karte", karteGross, standLetzt.karte)
	pruefe("Blitz: Ziel 25 Punkte, 3 Minuten", standLetzt.ziel == 25 and standLetzt.rest <= 181 and standLetzt.rest > 150, standLetzt.ziel .. " / " .. standLetzt.rest .. " s")
	-- Waffe je Leben: 160 Leben hintereinander, nie der Blaster, nie zweimal dieselbe, alle 8 kommen vor
	local gesehen, doppelt, falsch, letzte, mitAufsatz = {}, 0, 0, 0, 0
	local basisMag = {}
	for _ = 1, 160 do
		Kampf.aufstellen(k, k.wurzel.Position)
		if k.wi == letzte then doppelt += 1 end
		if not table.find(Kampf.BZ_WAFFEN, k.wi) then falsch += 1 end
		letzte = k.wi
		gesehen[k.wi] = true
		basisMag[k.wi] = R.waffe(k.wi)
		local b = basisMag[k.wi]
		if k.werte.inacc ~= b.inacc or k.werte.mag ~= b.mag or k.werte.rate ~= b.rate or k.werte.spd ~= b.spd or k.werte.reload ~= b.reload or k.werte.sil ~= b.sil or k.werte.range ~= b.range or k.werte.dmg ~= b.dmg then mitAufsatz += 1 end
	end
	local arten = 0
	for _ in gesehen do arten += 1 end
	pruefe("Blitz: jedes Leben eine Zufallswaffe (6 Waffen, kein Blaster, nie zweimal dieselbe)", falsch == 0 and doppelt == 0 and arten == 6, arten .. " Waffen in 160 Leben, " .. doppelt .. " doppelt")
	pruefe("Blitz: Waffen kommen oft mit zufälligen Aufsätzen", mitAufsatz >= 60, mitAufsatz .. " von 160")
	pruefe("Blitz: Startschutz 1,3 s", math.abs((k.schutzBis - M.jetzt()) - 1.3) < 0.05, k.schutzBis - M.jetzt())
	M.lauf(0.1)
	pruefe("Blitz: Spieler sieht den Namen der neuen Waffe", Gui.bannerText.Text == D.WAFFEN[k.wi].n, Gui.bannerText.Text)
	-- ein Treffer reicht
	local gegner = {}
	for _, f in Kampf.liste do
		if f ~= k and not f.zombie then table.insert(gegner, f) end
	end
	local a, b = gegner[1], gegner[2]
	if not a or not b then
		pruefe("Blitz: zwei Gegner da", false)
		return
	end
	local function bereit(f: any)
		-- Fiel er gerade erst, läuft seine echte Rückkehr noch: abwarten. Sonst käme sie mitten in die Messung unten (Startwert 1104: „nach 0,12 s wieder da“)
		local geduld = M.jetzt() + 3
		while not f.lebt and M.jetzt() < geduld do M.lauf(0.05) end
		if not f.lebt then Kampf.aufstellen(f, M.Vector3.new(0, 3, 0)) end
		f.schutzBis = 0
	end
	for _, f in Kampf.liste do f.punkte = 0 end
	bereit(a)
	a.hp = 100
	Kampf.schaden(a, 1, k, false)
	pruefe("Blitz: ein Treffer reicht (1 Schaden zerstört den Gegner)", not a.lebt and k.punkte == 1, "Punkte " .. k.punkte)
	-- Startschutz hält auch im Blitz
	Kampf.aufstellen(a, M.Vector3.new(0, 3, 0))
	Kampf.schaden(a, 50, k, false)
	pruefe("Blitz: im Startschutz zählt kein Treffer", a.lebt and k.punkte == 1)
	-- Kopfgeld: alleiniger Anführer mit mindestens 3 Punkten gibt 2 Punkte
	a.schutzBis = 0
	a.punkte, b.punkte, k.punkte = 5, 2, 1
	local aKennung = if a.spieler then a.spieler.UserId else nil -- Spieler werden an der Kennung erkannt, Bots am Namen
	Gui.racheMerken(aKennung, tostring(a.name))
	Kampf.schaden(a, 1, k, false)
	M.lauf(0.05)
	pruefe("Blitz: Zeigt das Banner das Kopfgeld, bleibt die Rache für den nächsten Abschuss aufgehoben", Gui.racheNehmen(aKennung, tostring(a.name)), tostring(aKennung) .. " / " .. tostring(a.name))
	pruefe("Blitz: Kopfgeld – Anführer erwischt gibt 2 Punkte und die Meldung „KOPFGELD +2“", k.punkte == 3 and Gui.bannerText.Text == "KOPFGELD +2", k.punkte .. " / " .. Gui.bannerText.Text)
	-- kein Kopfgeld, wenn das Opfer nicht allein führt
	bereit(b)
	b.punkte, a.punkte, k.punkte = 5, 5, 0
	Kampf.schaden(b, 1, k, false)
	pruefe("Blitz: kein Kopfgeld, wenn zwei gleichauf führen", k.punkte == 1, k.punkte)
	-- Rückkehr nach 1,1 s
	local tTot, tDa: number? = M.jetzt(), nil
	for _ = 1, 60 do
		M.lauf(0.05, function()
			if b.lebt and not tDa then tDa = M.jetzt() - tTot end
		end)
		if tDa then break end
	end
	pruefe("Blitz: nach 1,1 s wieder da (nicht früher)", tDa ~= nil and tDa >= 1.05 and tDa <= 1.45, tDa)
	for _, f in Kampf.liste do f.punkte = 0 end
	k.hp = k.maxHp
	fehlerZeigen("Blitz-Regeln")
end

-- Klassik (R-0.4): jede Wirkung einzeln, mit den echten Wegen (Fähigkeit setzen → aufstellen → Schaden)
local granaten = 0
-- Die Einzelprüfungen setzen die Zahlen auf dem Server mitten im Match auf null (im Spiel tut er das nie). Die laufende XP-Anzeige geht mit, auch „schon mitgemacht“ im
-- Raketenkrieg: Sonst zählte sie die Einsatzzeit, obwohl der Spieler nach dem Zurücksetzen für den Server noch nichts getan hat
M.vorschauAngleichen = function(k: any)
	local live = geladen["client/Lohn"].live
	if live then
		live.k, live.d, live.bs, live.hs = k.k, k.d, k.bs, k.hs
		live.dabei, live.rkWo = nil, nil
	end
end
local function klassik(k: any)
	local P = R.PERKS
	local Waffe = geladen["client/Waffe"]
	local alt = Waffe.granate
	Waffe.granate = function(...)
		granaten += 1
		return alt(...)
	end
	-- Die Uhr oben zeigt in Klassik die Zeit der Runde (vorher stand dort „Welle 1“ – Klassik hat keine Wellen);
	-- in den letzten 10 Sekunden der Runde wird sie rot, ticken tut sie nicht (das gilt nur für die Match-Uhr)
	do
		-- Den echten Stand vorher merken: Der Empfänger oben (standLetzt = s) hört die gestellten Stände mit.
		local echt = standLetzt
		local s1 = table.clone(echt)
		s1.klPhase, s1.rest = "kampf", 95
		Netz.holen("Stand").OnClientEvent:Fire(s1)
		local text1, farbe1 = Gui.uhrText.Text, Gui.uhrText.TextColor3
		local s2 = table.clone(s1)
		s2.rest = 8
		Netz.holen("Stand").OnClientEvent:Fire(s2)
		local farbe2 = Gui.uhrText.TextColor3
		local s3 = table.clone(s1)
		s3.klPhase, s3.rest = "wahl", 20
		Netz.holen("Stand").OnClientEvent:Fire(s3)
		local text3 = Gui.uhrText.Text
		Netz.holen("Stand").OnClientEvent:Fire(echt)
		pruefe("Klassik: Die Uhr oben zeigt die Zeit der Runde (nicht „Welle“), rot in den letzten 10 Sekunden, „Pause“ während der Wahl",
			text1 == "1:35" and farbe2 ~= farbe1 and text3 == "Pause" and Gui.schluss(s1, s2) == nil and standLetzt == echt,
			text1 .. " | rot " .. tostring(farbe2 ~= farbe1) .. " | Wahl '" .. text3 .. "' | echter Stand zurück " .. tostring(standLetzt == echt))
	end
	local gross = false
	for _, kk in D.KARTEN do
		if kk.n == standLetzt.karte and kk.big then gross = true end
	end
	local nurBlaster = true
	for _, f in Kampf.liste do
		if f.wi ~= 1 then nurBlaster = false end
	end
	pruefe("Klassik: Runde 1, normal große Karte, alle mit dem Blaster, Ziel 5 Rundensiege", standLetzt.runde == 1 and not gross and nurBlaster and standLetzt.ziel == 5, standLetzt.karte)
	local bots = {}
	for _, f in Kampf.liste do
		if f.bot then table.insert(bots, f) end
	end
	local a, b, c = bots[1], bots[2], bots[3]
	if not a or not b or not c then
		pruefe("Klassik: drei Bots da", false)
		return
	end
	-- R-2.9: Wer später dazukommt, bekommt so viele Fähigkeiten wie die anderen im Mittel haben (vorher keine: 100 Leben gegen voll Ausgebaute)
	do
		local Sp = game:GetService("Players")
		local alte = {}
		for i, f in Kampf.liste do
			alte[f] = f.ups
			f.ups = { [P.LISTE[1].id] = 1, [P.LISTE[2].id] = 1, [P.LISTE[3].id] = if i % 2 == 0 then 1 else 2 } -- 3 oder 4 je Kopf
		end
		local spaet = M.spieler("Nachzuegler", 1060)
		local text = nil
		local merk = Netz.holen("Meldung").OnClientEvent:Connect(function(t) if string.find(tostring(t), "Aufholen", 1, true) then text = t end end)
		Sp.PlayerAdded:Fire(spaet)
		M.lauf(0.1)
		local n = Kampf.von(spaet)
		local summe = 0
		for _, x in n and n.ups or {} do summe += x end
		merk:Disconnect()
		Sp.PlayerRemoving:Fire(spaet)
		spaet.Parent = nil
		M.lauf(0.1)
		for f, u in alte do f.ups = u end
		pruefe("Klassik: Wer mitten im Match dazukommt, holt mit so vielen Fähigkeiten auf, wie die anderen im Mittel haben", summe == 3, summe .. " Fähigkeiten, Meldung: " .. tostring(text))
	end
	-- Niemand soll dazwischenfunken: alle gelähmt (gelähmte Bots denken und schießen nicht)
	local function ruhe()
		for _, f in Kampf.liste do f.stunBis = M.jetzt() + 999 end
	end
	local function mit(f: any, ups: any, pos: any?)
		f.ups = ups
		Kampf.aufstellen(f, pos or (f.wurzel and f.wurzel.Position) or f.totPos or M.Vector3.new(0, 3, 0))
		f.schutzBis = 0
		f.stunBis = M.jetzt() + 999
	end
	ruhe()
	-- Schild
	mit(a, {})
	mit(b, { shield = 1 })
	local hp = b.hp
	Kampf.schaden(b, 10, a, false, nil, { salve = 7 })
	Kampf.schaden(b, 10, a, false, nil, { salve = 7 })
	pruefe("Schild: hält den ganzen ersten Schuss ab", b.hp == hp and b.schildDa == false, b.hp)
	Kampf.schaden(b, 10, a, false, nil, { salve = 8 })
	pruefe("Schild: der nächste Schuss trifft, Schild lädt 6,5 s", b.hp == hp - 10 and math.abs(b.schildAb - M.jetzt() - 6.5) < 0.01, b.schildAb - M.jetzt())
	b.schildAb = 0
	M.lauf(0.3)
	pruefe("Schild: ist nach der Ladezeit wieder da (Anzeige an der Figur)", b.schildDa == true and b.figur:GetAttribute("Schild") == true)
	mit(b, { shield = 2 })
	Kampf.schaden(b, 10, a, false, nil, { salve = 9 })
	pruefe("Schild Stufe 2: lädt in 5 s", math.abs(b.schildAb - M.jetzt() - 5) < 0.01, b.schildAb - M.jetzt())
	-- Ausweichen
	mit(b, { dodge = 2 })
	pruefe("Ausweichchip: 8 % je Stufe", math.abs(b.werte.p.dodge - 0.16) < 1e-9, b.werte.p.dodge)
	b.werte.p.dodge = 1
	hp = b.hp
	Kampf.schaden(b, 10, a, false)
	local ausgewichen = b.hp == hp
	Kampf.schaden(b, 10, a, false, nil, { fest = true })
	pruefe("Ausweichen: Treffer verpufft, Kettenblitz trifft trotzdem", ausgewichen and b.hp == hp - 10, b.hp)
	-- Schwachstelle und Letztes Aufbäumen
	mit(b, {})
	mit(a, { crit = 2, lastst = 1 })
	pruefe("Schwachstelle: 15 % je Stufe", math.abs(a.werte.p.crit - 0.3) < 1e-9)
	a.werte.p.crit = 1
	hp = b.hp
	Kampf.schaden(b, 10, a, false)
	local nachKrit = b.hp
	a.werte.p.crit = 0
	a.hp = a.maxHp * 0.2
	Kampf.schaden(b, 10, a, false)
	pruefe("Schwachstelle doppelt, Letztes Aufbäumen +35 % unter 30 % Leben", nachKrit == hp - 20 and math.abs(nachKrit - b.hp - 13.5) < 1e-6, (hp - nachKrit) .. " / " .. (nachKrit - b.hp))
	-- Phönix
	mit(a, {})
	mit(b, { phoenix = 1 })
	Kampf.schaden(b, 9999, a, false)
	local steht = b.lebt and math.abs(b.hp - 40) < 1e-6
	Kampf.schaden(b, 9999, a, false)
	pruefe("Phönix: einmal mit 40 % wieder aufstehen, beim zweiten Mal nicht", steht and not b.lebt, tostring(steht))
	-- Stacheln und Vampirkern
	mit(b, { thorns = 1 })
	mit(a, { leech = 1 })
	a.hp = 50
	Kampf.schaden(b, 10, a, false)
	pruefe("Stachelpanzer wirft 20 % zurück, Vampirkern heilt 10 %", math.abs(a.hp - (50 - 2 + 1)) < 1e-6 and math.abs(b.hp - 90) < 1e-6, a.hp)
	-- Gift, Frost, Lähmung, Rückstoß
	mit(a, { poison = 1, slow = 1, knock = 1 })
	mit(b, {})
	b.stunBis = 0
	Kampf.tempo(b)
	local tempoVor = b.hum.WalkSpeed
	local vVor = b.wurzel.AssemblyLinearVelocity
	Kampf.schaden(b, 10, a, false, nil, { fx = true })
	local stoss = (b.wurzel.AssemblyLinearVelocity - vVor).Magnitude
	pruefe("Frostmunition: Gegner 1,5 s um 40 % langsamer", math.abs(b.hum.WalkSpeed - tempoVor * 0.6) < 1e-6 and b.figur:GetAttribute("Tempo") == 0.6 and math.abs(b.langsamBis - M.jetzt() - 1.5) < 0.01, b.hum.WalkSpeed)
	pruefe("Rückstoß: Treffer schleudert den Gegner weg (17,5 Studs/s)", math.abs(stoss - 17.5) < 0.01, stoss)
	b.stunBis = M.jetzt() + 999
	hp = b.hp
	M.lauf(1.2)
	pruefe("Säurekugeln: ätzen nach (1,5 Schaden je halbe Sekunde)", b.gift ~= nil and math.abs((hp - b.hp) - 3) < 1e-6, hp - b.hp)
	M.lauf(2.5)
	pruefe("Säurekugeln: nach 3 s vorbei, insgesamt 7,5 Schaden", b.gift == nil and math.abs((hp - b.hp) - 7.5) < 1e-6, hp - b.hp)
	mit(a, { stun = 1 })
	a.werte.p.stun = 1
	mit(b, {})
	b.stunBis = 0
	Kampf.schaden(b, 5, a, false, nil, { fx = true })
	pruefe("Schockkugeln: Gegner 0,6 s gelähmt", math.abs(b.stunBis - M.jetzt() - 0.6) < 0.01 and b.hum.WalkSpeed == 0 and b.figur:GetAttribute("Tempo") == 0, b.hum.WalkSpeed)
	-- Sanitäter und Adrenalin
	mit(a, { medkit = 1, adren = 2 })
	mit(b, {})
	a.hp = 40
	Kampf.schaden(b, 9999, a, false)
	pruefe("Sanitäter +30 Leben, Adrenalin 6 s (Stufe 2) schneller", a.hp == 70 and math.abs(a.adrenBis - M.jetzt() - 6) < 0.01 and a.figur:GetAttribute("Feuer") == 1.3, a.hp)
	-- Letzter Knall
	mit(b, { dbomb = 1 })
	-- Der Nachbar steht frei daneben – nicht hinter einer Wand, die die Explosion abhält (das hing früher vom Zufall ab, wo b gerade stand)
	local neben = b.wurzel.Position + M.Vector3.new(2, 0, 0)
	for _, r in { M.Vector3.new(2, 0, 0), M.Vector3.new(-2, 0, 0), M.Vector3.new(0, 0, 2), M.Vector3.new(0, 0, -2) } do
		if not workspace:Raycast(b.wurzel.Position + M.Vector3.new(0, 0.5, 0), r, Karten.strahlKarte()) and not M.blockiert(b.wurzel.Position.X + r.X, b.wurzel.Position.Z + r.Z) then
			neben = b.wurzel.Position + r
			break
		end
	end
	mit(c, {}, neben)
	hp = c.hp
	Kampf.schaden(b, 9999, a, false)
	pruefe("Letzter Knall: Explosion trifft, wer danebensteht", c.hp < hp - 20, hp - c.hp)
	-- Vorlage: Wer einen Gegner trifft, den dann ein anderer erledigt, bekommt „VORLAGE“ – nicht beim eigenen Abschuss, nicht nach mehr als 6 s,
	-- nicht für Treffer aus dem vorigen Leben des Gegners
	do
		local function fall(vorher: (() -> ())?, selbst: boolean?, niemand: boolean?): string
			mit(b, {})
			mit(c, {})
			if not k.lebt then Kampf.aufstellen(k, k.totPos or M.Vector3.new(0, 3, 0)) end
			Kampf.schaden(b, 10, k, false, nil, { fx = true })
			if vorher then vorher() end
			Gui.bannerText.Text = ""
			if niemand then
				Kampf.tot(b, nil, false) -- Absturz, verschwundene Figur: niemand hat ihn erledigt
			else
				Kampf.schaden(b, 9999, if selbst then k else c, false)
			end
			M.lauf(0.05)
			return Gui.bannerText.Text
		end
		local v1 = fall()
		local v2 = fall(nil, true)
		local v3 = fall(function() b.helfer[k] -= 7 end)
		local v4 = fall(function() mit(b, {}) end)
		local soll = "VORLAGE – " .. tostring(b.name) .. " zerstört"
		pruefe("Vorlage: angeschossen, ein anderer erledigt ihn → Meldung; nicht beim eigenen Abschuss, nicht nach 6 s, nicht aus dem vorigen Leben",
			v1 == soll and string.find(v2, "VORLAGE", 1, true) == nil and v3 == "" and v4 == "", v1 .. " | " .. v2 .. " | " .. v3 .. " | " .. v4)
		local v5 = fall(nil, nil, true)
		pruefe("Vorlage: nicht, wenn der Gegner ohne fremdes Zutun fällt (Absturz, Figur weg)", v5 == "", v5)
		mit(b, {})
		mit(c, {})
	end
	-- Richtung des Treffers: Bei Turm, Mine, Feuer und Gift erfährt der Getroffene nicht, wo der Besitzer steht – nur, woher der Schaden kommt
	do
		if not k.lebt then Kampf.aufstellen(k, k.totPos or M.Vector3.new(0, 3, 0)) end
		k.schutzBis = 0
		mit(c, {})
		local orte: { any } = {}
		local blicke = 0
		local lausch = Netz.holen("Effekt").OnClientEvent:Connect(function(art: any, e: any)
			if art == "schaden" and type(e) == "table" then table.insert(orte, if e.von == nil then "nichts" else e.von) end
			if art == "blick" then blicke += 1 end
		end)
		local turm = c.wurzel.Position + M.Vector3.new(40, 9, -25)
		local hier = k.wurzel.Position
		local function nah(x: any, soll: any): boolean
			return x ~= nil and x ~= "nichts" and (x - soll).Magnitude < 0.01
		end
		k.hp = k.maxHp
		Kampf.schaden(k, 2, c, false, nil, { quelle = turm }) -- Turm
		Kampf.schaden(k, 2, c, false, nil, { neben = true, quelle = false }) -- Gift
		local knall = hier + M.Vector3.new(0.4, 0, 0)
		Kampf.explosion(knall, 20, 2, c, nil, nil, true) -- Mine, Granate
		Kampf.schaden(k, 2, c, false, nil, { fx = true }) -- Kugel: Richtung zum Schützen wie bisher
		local schuetze = c.wurzel.Position
		pruefe("Richtung des Treffers: Turm zeigt zum Turm, Mine zur Explosion, Gift ohne Richtung, Kugel zum Schützen – der Ort des Besitzers bleibt geheim",
			#orte == 4 and nah(orte[1], turm) and orte[2] == "nichts" and nah(orte[3], knall) and nah(orte[4], schuetze) and (turm - schuetze).Magnitude > 5 and (knall - schuetze).Magnitude > 1,
			#orte .. " Meldungen: " .. tostring(orte[1]) .. " | " .. tostring(orte[2]) .. " | " .. tostring(orte[3]) .. " | " .. tostring(orte[4]) .. " (Turm " .. tostring(turm) .. ", Schütze " .. tostring(schuetze) .. ")")
		-- Kettenblitz: Der erste Getroffene steht 0,6 Studs neben k, der Blitz springt auf k über. Die Prüfung stellt selbst her, dass k der
		-- Nächste ist: Die Bots stehen für diesen einen Aufruf 2000 Studs weg (ohne Spielzeit dazwischen, der Schummel-Schutz merkt nichts).
		local erster = hier + M.Vector3.new(0.6, 0, 0)
		local weg: { { f: any, ort: any } } = {}
		for _, f in Kampf.liste do
			if f ~= k and f ~= c and f.bot and f.lebt and f.wurzel then
				table.insert(weg, { f = f, ort = f.wurzel.Position })
				f.wurzel.Position = f.wurzel.Position + M.Vector3.new(2000, 0, 0)
			end
		end
		local vorK = #orte
		Kampf.kette(c, { totPos = erster }, 2)
		for _, w in weg do
			w.f.wurzel.Position = w.ort
		end
		pruefe("Richtung des Treffers: Beim Kettenblitz zeigt der Strich zum Ort, von dem der Blitz überspringt – nicht zum Schützen",
			#orte == vorK + 1 and nah(orte[vorK + 1], erster) and (erster - schuetze).Magnitude > 1,
			(#orte - vorK) .. " Meldungen: " .. tostring(orte[vorK + 1]) .. " (erster " .. tostring(erster) .. ", Schütze " .. tostring(schuetze) .. ")")
		-- Sprenggeschoss: Die Kugel trifft, die Sprengwirkung desselben Treffers erledigt ihn → gilt als gezielt (Blick auf den Schützen)
		k.hp = 1
		local vorBlick = blicke
		Kampf.explosion(k.wurzel.Position + M.Vector3.new(0.4, 0, 0), 20, 50, c, nil, k)
		M.lauf(0.05)
		lausch:Disconnect()
		pruefe("Sprenggeschoss: Erledigt die Sprengwirkung des eigenen Volltreffers den Gegner, schaut dessen Kamera auf den Schützen", not k.lebt and blicke == vorBlick + 1,
			"lebt " .. tostring(k.lebt) .. ", Blick-Meldungen " .. (blicke - vorBlick))
		Kampf.aufstellen(k, k.totPos or M.Vector3.new(0, 3, 0))
		k.schutzBis = 0
		mit(c, {})
	end
	-- Bot: Der Gegner, dem er nachlief, fällt, während der Bot einen anderen im Blick hat → vergessen (auch der Weg zu seiner letzten Stelle)
	do
		mit(a, {})
		mit(b, {})
		mit(c, {})
		local ki: any = a.ki
		-- Die Prüfung stellt selbst her, wen der Bot sieht: Die anderen Bots stehen so lange außer Sichtweite (160 Studs). Sie bleiben am
		-- Leben – sonst wäre die Klassik-Runde zu Ende. Spieler lassen sich nicht wegstellen (der Schummel-Schutz hielte sie für zu schnell):
		-- Sie gelten in Teil b für einen Augenblick als gefallen.
		local geparkt: { { f: any, ort: any } } = {}
		local function parken(f: any)
			if f.bot and f.lebt and f.wurzel then
				table.insert(geparkt, { f = f, ort = f.wurzel.Position })
				f.wurzel.Position = f.wurzel.Position + M.Vector3.new(2000, 0, 0)
			end
		end
		for _, f in Kampf.liste do
			if f ~= a and f ~= b and f ~= c then parken(f) end
		end
		-- a) Bot sieht c, hatte b verloren; b fällt
		local frei = a.wurzel.Position
		for _, v in { M.Vector3.new(6, 0, 0), M.Vector3.new(-6, 0, 0), M.Vector3.new(0, 0, 6), M.Vector3.new(0, 0, -6) } do
			if not M.blockiert(frei.X + v.X, frei.Z + v.Z) and Kampf.sicht(frei + M.Vector3.new(0, 1.2, 0), frei + v + M.Vector3.new(0, 1.2, 0)) then
				mit(c, {}, frei + v)
				break
			end
		end
		ki.ziel, ki.blickWer, ki.blickWeg, ki.nachBis = nil, b, M.jetzt(), nil
		local stelleB = frei + M.Vector3.new(0, 0, 40)
		ki.wp, ki.wpBis = stelleB, M.jetzt() + 7
		b.lebt = false
		a.stunBis = 0
		local feind = Kampf.feind(a, c)
		M.lauf(0.25)
		local siehtC, vergessen = ki.ziel == c, ki.blickWer == nil and ki.wp ~= stelleB
		-- b) Bot sieht niemanden, sein Wegpunkt ist die letzte Stelle des Gefallenen
		a.stunBis = M.jetzt() + 999
		local fern = M.Vector3.new(frei.X, frei.Y, frei.Z)
		parken(c)
		local spielerAus: { any } = {}
		for _, f in Kampf.liste do
			if not f.bot and f.lebt then
				table.insert(spielerAus, f)
				f.lebt = false
			end
		end
		-- jetzt ist niemand mehr zu sehen
		ki.ziel, ki.blickWer, ki.blickWeg, ki.nachBis = nil, b, M.jetzt(), nil
		ki.zuletzt = fern + M.Vector3.new(30, 0, 0)
		ki.wp, ki.wpBis = ki.zuletzt, M.jetzt() + 7
		local alt = ki.wp
		a.stunBis = 0
		M.lauf(0.25)
		a.stunBis = M.jetzt() + 999
		local wegNeu = ki.wp ~= alt and ki.zuletzt == nil
		local niemand = ki.ziel == nil
		-- c) Er sah den Gegner bis eben, sein Wegpunkt ist aber eine ältere Stelle (die letzte Stelle wird bei jedem Blick neu gesetzt)
		a.stunBis = M.jetzt() + 999
		ki.ziel, ki.blickWer, ki.blickWeg, ki.nachBis = b, nil, nil, nil
		ki.zuletzt = fern + M.Vector3.new(30, 0, 0)
		local aelter = fern + M.Vector3.new(18, 0, 12)
		ki.wp, ki.wpBis = aelter, M.jetzt() + 7
		a.stunBis = 0
		M.lauf(0.25)
		a.stunBis = M.jetzt() + 999
		wegNeu = wegNeu and ki.wp ~= aelter and ki.zuletzt == nil
		b.lebt = true
		for _, f in spielerAus do f.lebt = true end
		for _, g in geparkt do
			if g.f.wurzel then g.f.wurzel.Position = g.ort end
		end
		pruefe("Bot: Fällt der Gegner, dem er nachlief, vergisst er ihn – auch mit anderem Gegner im Blick, und er läuft nicht mehr zu dessen letzter Stelle",
			feind and siehtC and vergessen and niemand and wegNeu,
			"Feind " .. tostring(feind) .. ", sieht c " .. tostring(siehtC) .. ", vergessen " .. tostring(vergessen) .. ", danach niemand im Blick " .. tostring(niemand) .. ", neuer Wegpunkt " .. tostring(wegNeu))
		mit(a, {})
		mit(b, {})
		mit(c, {})
	end
	-- Kanonenkugel: jeder 6. Schuss dreifach
	mit(a, { bigshot = 1 })
	local faktoren = {}
	for i = 1, 12 do
		local _, mal = Kampf.salve(a)
		faktoren[i] = mal
	end
	pruefe("Kanonenkugel: jeder 6. Schuss dreifach", faktoren[6] == 3 and faktoren[12] == 3 and faktoren[5] == 1 and faktoren[7] == 1)
	-- Koloss und Winzling: Größe und Leben der Figur
	mit(a, { giant = 1 })
	mit(b, { tiny = 1 })
	pruefe("Koloss ist größer (155 Leben), Winzling kleiner (80 Leben)", math.abs(a.wurzel.Size.X - 2.6 * 29 / 22) < 1e-6 and a.maxHp == 155 and math.abs(b.wurzel.Size.X - 2.6 * 17 / 22) < 1e-6 and b.maxHp == 80, a.wurzel.Size.X .. " / " .. b.wurzel.Size.X)
	-- Minenleger (beim Spieler): erste Mine nach 3 s, scharf nach 0,8 s, geht bei Gegnern hoch
	mit(a, {})
	mit(b, {})
	mit(c, {})
	mit(k, { mines = 1, gren = 1 })
	k.hp = 1e6
	-- ein Gegner steht 8 Studs daneben in Sicht (Ziel für die Granaten, aber außerhalb der Minen), die anderen weit weg
	local neben = k.wurzel.Position + M.Vector3.new(8, 0, 0)
	for _, v in { M.Vector3.new(8, 0, 0), M.Vector3.new(-8, 0, 0), M.Vector3.new(0, 0, 8), M.Vector3.new(0, 0, -8) } do
		if Kampf.sicht(k.wurzel.Position, k.wurzel.Position + v) then
			neben = k.wurzel.Position + v
			break
		end
	end
	local function weg()
		mit(a, {}, neben)
		for i, f in { b, c } do mit(f, {}, k.wurzel.Position + M.Vector3.new(0, 60 + i * 6, 0)) end
		for _, f in { a, b, c } do
			f.wurzel.Anchored = true
			f.hp = 1e6
		end
	end
	weg()
	M.lauf(2.4)
	local frueh = #Kampf.minen
	M.lauf(1.2)
	pruefe("Minenleger: erste Mine nach 3 s", frueh == 0 and #Kampf.minen == 1 and Kampf.minen[1].teil.Parent ~= nil, frueh .. " → " .. #Kampf.minen)
	pruefe("Granatwerfer: wirft von selbst (erste Granate nach 2,5 s)", granaten >= 1, granaten)
	if #Kampf.minen >= 1 then
		local m = Kampf.minen[1]
		local teil = m.teil
		M.lauf(1)
		mit(b, {}, m.pos + M.Vector3.new(1, 2.2, 0))
		b.hp = 100
		M.lauf(0.3)
		pruefe("Mine: geht hoch, wenn ein Gegner draufläuft (bis 38 Schaden), und ist dann weg", b.hp < 100 and b.hp >= 62 and table.find(Kampf.minen, m) == nil and teil.Parent == nil, 100 - b.hp)
	end
	weg()
	M.lauf(30)
	local eigene = 0
	for _, m in Kampf.minen do
		if m.von == k then eigene += 1 end
	end
	pruefe("Minen: höchstens 4 gleichzeitig, Granaten kommen weiter", eigene <= 4 and eigene >= 3 and granaten >= 4, eigene .. " Minen, " .. granaten .. " Granaten")
	-- Spieler: Sprünge in der Luft und Raketenstiefel
	mit(k, { jump = 1, boots = 2 })
	k.stunBis = 0
	Kampf.tempo(k)
	M.lauf(0.2)
	local hum, wurzel = k.hum, k.wurzel
	pruefe("Sprungfedern: Spieler hat 2 Sprünge und springt höher", Waffe.w.spruenge == 2 and math.abs(hum.JumpHeight - 3.85 * 1.15 ^ 2) < 1e-6, hum.JumpHeight)
	-- Beitritt mitten im Match: Der Spieler fragt mit "stand" nach – die Waffe muss dann erneut kommen (das erste Mal war sein Skript noch nicht da)
	local wVor = M.gesendet["Waffe"] or 0
	Waffe.w = nil
	Aktion:FireServer("stand")
	pruefe("Beitritt im Match: \"stand\" schickt die Waffe erneut, Schießen geht sofort", (M.gesendet["Waffe"] or 0) == wVor + 1 and Waffe.w ~= nil and Waffe.w.mag == k.werte.mag, tostring(M.gesendet["Waffe"]))
	-- Der Server schickt die Aufsätze mit; in Klassik und nach einer Waffe ohne Aufsätze bleibt kein alter Stand liegen
	do
		local post: { any }, echtF = {}, M.meta.METH.FireClient
		M.meta.METH.FireClient = function(s: any, wer: any, d: any, ...)
			if wer == ich and type(d) == "table" and d.wi and d.w then table.insert(post, d) end
			return echtF(s, wer, d, ...)
		end
		local wiAlt, attAlt, werteAlt, ammoAlt = k.wi, k.att, k.werte, k.ammo
		Kampf.waffeSetzen(k, 5, { 1, 0, 3, 2 })
		Kampf.waffeSetzen(k, 1)
		local mit3, ohne3 = post[1] and post[1].att, post[2] and post[2].att
		k.att = { 1, 1, 1, 1 }
		Kampf.klWaffe(k)
		local klassik, wert = k.att, post[3]
		Kampf.waffeSetzen(k, wiAlt, attAlt)
		k.werte, k.ammo = werteAlt, ammoAlt
		Kampf.waffeSenden(k)
		M.meta.METH.FireClient = echtF
		pruefe("Aufsätze: Der Server schickt sie mit der Waffe; ohne Aufsätze und in Klassik ist nichts dabei", mit3 ~= nil and table.concat(mit3, " ") == "1 0 3 2" and ohne3 == nil and klassik == nil and wert ~= nil and wert.att == nil, if mit3 then table.concat(mit3, " ") else "nichts geschickt")
	end
	-- Menü bleibt unberührt, solange sich nur die Restzeit ändert (der Server schickt jede Sekunde einen Stand)
	local st = Gui.stand
	if st then
		Gui.menu(true, "spielen")
		local function knoepfe(): { any }
			local l = {}
			for _, t in pg:GetDescendants() do
				if t:IsA("TextButton") and t.Name ~= "MausFrei" then table.insert(l, t) end
			end
			return l
		end
		local pause = {}
		for kk, vv in st do pause[kk] = vv end
		pause.phase, pause.rest, pause.meineStimme, pause.stimmen = "pause", 12, nil, { 1, 0, 0, 0, 0, 0, 0 }
		pause.wahl = {}
		for ii, mm in geladen["shared/Regeln"].PORTALE do pause.wahl[ii] = { modus = mm, modusName = "Art " .. ii, karteName = "Halle", text = "Test" } end
		Gui.standNeu(pause)
		Gui.menu(true, "spielen")
		Gui.standNeu(pause)
		local vor = knoepfe()
		local kopie = {}
		for kk, vv in pause do kopie[kk] = vv end
		kopie.rest = 11
		Gui.standNeu(kopie)
		local nach = knoepfe()
		local gleich = #vor == #nach
		for ii, t in vor do
			if nach[ii] ~= t then gleich = false; break end
		end
		pruefe("Menü: Nur die Restzeit ändert sich → Knöpfe bleiben dieselben (kein Neuzeichnen, keine verlorenen Klicks)", gleich and #vor >= 7, #vor .. " / " .. #nach)
		Gui.standNeu(st)
		Gui.menu(false)
	end
	taste(true, nil, M.Enum.KeyCode.LeftShift)
	M.lauf(0.2)
	pruefe("Raketenstiefel: Sprint 1,95-fach statt 1,3-fach", math.abs(hum.WalkSpeed - 16.9 * (1.3 + 0.65)) < 1e-6, hum.WalkSpeed / 16.9)
	taste(false, nil, M.Enum.KeyCode.LeftShift)
	hum.Jump = true
	M.lauf(0.06)
	wurzel.AssemblyLinearVelocity = M.Vector3.new(0, -5, 0)
	UIS.JumpRequest:Fire() -- die noch gehaltene Taste direkt nach dem Absprung zählt nicht
	local zuFrueh = wurzel.AssemblyLinearVelocity.Y
	M.lauf(0.3)
	wurzel.AssemblyLinearVelocity = M.Vector3.new(0, -5, 0)
	UIS.JumpRequest:Fire()
	local hoch = wurzel.AssemblyLinearVelocity.Y
	M.lauf(0.35)
	wurzel.AssemblyLinearVelocity = M.Vector3.new(0, -5, 0)
	UIS.JumpRequest:Fire()
	pruefe("Doppelsprung: ein Sprung in der Luft, kein zweiter, gehaltene Taste zählt nicht doppelt", zuFrueh == -5 and hoch > 20 and wurzel.AssemblyLinearVelocity.Y == -5, zuFrueh .. " / " .. hoch)
	M.lauf(0.4)
	fehlerZeigen("Klassik-Fähigkeiten")
	-- Aufräumen: alle wieder ohne Fähigkeiten und mit vollem Leben, Minen weg
	Kampf.minenWeg()
	for _, f in table.clone(Kampf.liste) do
		f.wahlFort = if f.bot and f.t > 0 then true else nil -- ein Bot, der bei den Proben fiel, hat für diese Runde schon gewählt
		f.ups = {}
		Kampf.aufstellen(f, (f.wurzel and f.wurzel.Position) or f.totPos or M.Vector3.new(0, 3, 0))
		f.k, f.d, f.t, f.serie, f.bs = 0, 0, 0, 0, 0
		-- der Zähler der laufenden XP-Anzeige geht mit auf null (im Spiel setzt der Server nie mitten im Match zurück)
		local live = geladen["client/Lohn"].live
		if f.spieler == ich and live then live.k, live.d, live.bs = 0, 0, 0 end
	end
	Waffe.granate = alt
	M.lauf(0.2)
	M.vorschauAngleichen(k)
end

-- Raketenkrieg (R-0.5): Preise, Schaden und Zeiten wie im Browser-Spiel
local rkStarts = 0
local function raketen(k: any): boolean
	local RKs = geladen["server/Raketen"]
	local RD = geladen["shared/RaketenDaten"]
	local Waffe = geladen["client/Waffe"]
	local E = 1 / D.MASS
	local V3 = M.Vector3
	-- Stufe der Basis (Rkmehr.luau): wächst mit den Ausgaben des Teams, +1 Schrott pro Sekunde je Stufe
	local function stufeMehr(f: any): number
		local zu = geladen["server/Rkmehr"].zustand()
		return if zu then zu.seiten[f.team + 1].stufe - 1 else 0
	end
	local function ruhe()
		for _, f in Kampf.liste do
			if f ~= k then f.stunBis = M.jetzt() + 9999 end
			if f.rk then f.rk.kaufAb = M.jetzt() + 9999 end
		end
	end
	ruhe()
	M.lauf(0.3)
	local my, es = RKs.seiten[k.team + 1], RKs.seiten[2 - k.team]
	local bots, freund, feind = 0, nil, nil
	local nurBlaster, start300, teamA, teamB = true, true, 0, 0
	for _, f in Kampf.liste do
		if f.wi ~= 1 then nurBlaster = false end
		if f.schrott < 300 or f.schrott > 320 then start300 = false end
		if f.team == 0 then teamA += 1 else teamB += 1 end
		if f.bot then
			bots += 1
			if f.team == k.team then freund = f else feind = f end
		end
	end
	if not feind or not freund then return false end
	pruefe("Raketenkrieg: Karte Raketenfeld, 3 gegen 3, alle mit dem Blaster und 300 Schrott", standLetzt.karte == "Raketenfeld" and teamA == 3 and teamB == 3 and nurBlaster and start300 and bots == 4, teamA .. " gegen " .. teamB .. " auf " .. tostring(standLetzt.karte) .. ", Bots " .. bots .. ", Blaster " .. tostring(nurBlaster) .. ", Schrott " .. k.schrott .. "/" .. feind.schrott)
	pruefe("Raketenkrieg: zwei Kerne mit je 7.500 Leben, Spielzeit wie eingestellt (hier 12 Minuten)", my and es and my.hp == 7500 and es.hp == 7500 and standLetzt.rest > 700 and standLetzt.rest <= 721, standLetzt.rest) -- die Uhr rundet auf: 720,0000001 s zeigt einen Augenblick lang 721
	if not my or not es or not feind or not freund then return false end
	local hier = k.wurzel.Position
	pruefe("Raketenkrieg: Start in der eigenen Basis", V3.new(hier.X - my.pos.X, 0, hier.Z - my.pos.Z).Magnitude < 18 and M.blockiert(hier.X, hier.Z) == false, math.floor(V3.new(hier.X - my.pos.X, 0, hier.Z - my.pos.Z).Magnitude) .. " Studs vom Kern")
	local function zahl(s: any, art: number): number
		local n = 0
		for _, q in s.slots do
			if q.b and q.b.art == art then n += 1 end
		end
		return n
	end
	-- Die Regeln hier gelten für den vollen Schaden: Der Tester hält seinen Zielpunkt genau auf den Kern (gelenkt wird in tests/lenken.test.luau)
	local function genauDrauf()
		local salve = RKs.lenkt[k]
		if not salve then return end
		RKs.lenkt[k] = nil
		salve.lenk.k, salve.lenk.ziel = nil, es.pos
		for _, r in RKs.raketen do
			if r.salve == salve then r.p1 = es.pos + r.neben end
		end
	end
	local function kauf(was: number)
		local vorher: { [any]: boolean } = {}
		for _, r in RKs.raketen do vorher[r] = true end
		Aktion:FireServer("rkKauf", was)
		genauDrauf()
		-- Hat ihn gerade ein Bot erwischt, fliegt seine Rakete von allein und wirkt nur zu 60 % (Regeln.luau, RK_LENK.allein). Hier zählt die volle Wirkung
		for _, r in RKs.raketen do
			if not vorher[r] and r.eigner == k and r.salve.wirkung < 1 then
				r.salve.wirkung = 1
				r.p1 = es.pos + r.neben
			end
		end
	end
	-- warten, bis keine Rakete mehr fliegt und kein Brandfeld mehr brennt (sonst fällt ein Nachzügler in die nächste Messung)
	local function landen()
		local n = 0
		while (#RKs.raketen > 0 or #RKs.schuesse > 0 or #RKs.feuer > 0) and n < 300 do
			M.lauf(0.1)
			n += 1
		end
	end
	-- Einkommen: 5 Schrott pro Sekunde
	local s0, t0 = k.schrott, M.jetzt()
	M.lauf(10)
	pruefe("Einkommen: 5 Schrott pro Sekunde", math.abs((k.schrott - s0) - 5 * (M.jetzt() - t0)) <= 2, (k.schrott - s0) .. " in " .. (M.jetzt() - t0) .. " s")
	pruefe("Anzeige: Schrott und beide Kerne stehen auf dem Bildschirm", string.find(Gui.schrottText.Text, "Schrott", 1, true) ~= nil and standLetzt.rk ~= nil and standLetzt.rk.seiten[1].hp == 7500 and standLetzt.rk.team == k.team, Gui.schrottText.Text)
	-- Bauen
	k.schrott = 100
	kauf(0)
	pruefe("Zu wenig Schrott: kein Bauwerk", zahl(my, 1) == 0 and k.schrott == 100)
	k.schrott = 5000
	local bauVor = #M.gespielt
	kauf(0)
	local turm = my.slots[1].b
	local bauTon = 0
	for i = bauVor + 1, #M.gespielt do
		if M.gespielt[i].name == "rk_bau" then bauTon += 1 end
	end
	pruefe("Bauen hört man: Wer selbst kauft, hört einen Ton, sobald das Bauwerk steht (egal, wo die Kamera gerade ist)", bauTon == 1, bauTon)
	pruefe("Geschützturm: 250 Schrott, 300 Leben, steht vorn und ist ein festes Hindernis", k.schrott == 4750 and turm ~= nil and turm.art == 1 and turm.hp == 300 and M.blockiert(turm.pos.X, turm.pos.Z) and Karten.geradeFrei(turm.pos + V3.new(-12, 0, 0), turm.pos + V3.new(12, 0, 0)) == false, k.schrott)
	kauf(1)
	kauf(2)
	kauf(3)
	kauf(3)
	pruefe("Abwehr 300, Schild 450, zwei Pressen je 250: zusammen 1.250", k.schrott == 3500 and zahl(my, 2) == 1 and zahl(my, 3) == 1 and zahl(my, 4) == 2, k.schrott)
	pruefe("Schrottpressen: +3 Schrott pro Sekunde je Presse – nur für den Besitzer", RKs.einkommen(k) == 11 and RKs.einkommen(freund) == 5, RKs.einkommen(k))
	kauf(3)
	pruefe("Höchstens 2 Pressen", zahl(my, 4) == 2 and k.schrott == 3500 and RKs.warum(k, 3) == "voll")
	kauf(2)
	pruefe("Höchstens 1 Schildgenerator", zahl(my, 3) == 1 and RKs.warum(k, 2) == "voll")
	kauf(0)
	pruefe("Sechs Bauplätze: danach ist kein Platz mehr", zahl(my, 1) == 2 and RKs.warum(k, 1) == "platz" and k.schrott == 3250, RKs.warum(k, 1))
	-- Ausbau
	pruefe("Ausbau geht nur, wenn das Bauwerk steht", RKs.warum(feind, 20) == "keins")
	kauf(23)
	local presse = nil
	for _, q in my.slots do
		if q.b and q.b.art == 4 then presse = q.b end
	end
	pruefe("Presse Stufe 2: 350 Schrott, +5 je Presse, 420 Leben", k.schrott == 2900 and RKs.einkommen(k) == 15 and presse.mhp == 420 and presse.hp == 420, RKs.einkommen(k))
	kauf(23)
	kauf(23)
	pruefe("Presse Stufe 3: 550 Schrott, +7 je Presse, dann ist Schluss", k.schrott == 2350 and RKs.einkommen(k) == 19 + stufeMehr(k) and RKs.warum(k, 23) == "voll", k.schrott .. ", Einkommen " .. RKs.einkommen(k))
	-- Schild
	my.shPause = 0
	my.sh = 0
	M.lauf(10)
	pruefe("Schild: lädt 30 pro Sekunde", my.sh >= 270 and my.sh <= 310, my.sh)
	M.lauf(12)
	pruefe("Schild: voll bei 600", my.sh == 600, my.sh)
	RKs.kernSchaden(my, 500, feind)
	pruefe("Schild fängt Schaden am Kern ab", my.sh == 100 and my.hp == 7500, my.sh)
	RKs.kernSchaden(my, 300, feind)
	pruefe("Was der Schild nicht schafft, trifft den Kern; je 100 Schaden 1 Punkt", my.sh == 0 and my.hp == 7300 and feind.punkte == 2, my.hp .. " / " .. feind.punkte)
	M.lauf(4)
	pruefe("Schild: nach einem Treffer 6 s Pause", my.sh == 0, my.sh)
	M.lauf(3)
	pruefe("Schild: lädt danach wieder", my.sh > 0, my.sh)
	-- Reparatur
	local vorRep = k.schrott
	kauf(4)
	pruefe("Reparatur: 350 Schrott, Kern +500 (höchstens voll)", my.hp == 7500 and vorRep - k.schrott >= 350 - 20 and vorRep - k.schrott <= 350, vorRep - k.schrott)
	my.hp = 6000
	kauf(4)
	pruefe("Reparatur: erst nach 30 s wieder", my.hp == 6000 and RKs.warum(k, 4) == "warte")
	my.hp = 7500
	-- Raketen
	local gezeichnet = 0
	for _ in Waffe.raketen do gezeichnet += 1 end
	k.schrott, k.punkte = 5000, 0
	local explosionAlt = Kampf.explosion
	local knallFremd: { any } = {}
	Kampf.explosion = function(...)
		table.insert(knallFremd, select(7, ...) == true)
		return explosionAlt(...)
	end
	kauf(5)
	local r1 = RKs.raketen[1]
	M.lauf(0.2)
	local jetztGez = 0
	for _ in Waffe.raketen do jetztGez += 1 end
	pruefe("Spatz: 150 Schrott, startet am eigenen Silo, fliegt zum Kern des Gegners, beim Spieler zu sehen", k.schrott >= 4850 and k.schrott <= 4860 and r1 ~= nil and r1.nach == es.i and (r1.p0 - my.silo).Magnitude < 0.01 and V3.new(r1.p1.X - es.pos.X, 0, r1.p1.Z - es.pos.Z).Magnitude <= 70 * E + 0.01 and jetztGez == gezeichnet + 1, k.schrott)
	M.lauf(3)
	local hoch = R.rkOrt(r1.p0, r1.p1, r1.T, r1.t)
	pruefe("Flugbahn: erst senkrecht hoch, dann im Bogen", hoch.Y > 520 * E, math.floor(hoch.Y) .. " Studs hoch nach 3 s")
	M.lauf(3.3 + RKs.VORLAUF)
	gezeichnet = 0
	for _ in Waffe.raketen do gezeichnet += 1 end
	pruefe("Spatz: Einschlag 6 s nach dem Abheben, 260 Schaden am Kern, 2 Punkte", es.hp == 7240 and #RKs.raketen == 0 and k.punkte == 2 and gezeichnet == 0, es.hp)
	Kampf.explosion = explosionAlt
	local alleFremd = #knallFremd > 0
	for _, f in knallFremd do
		if not f then alleFremd = false end
	end
	pruefe("Rakete: Die Explosion beim Einschlag gilt als fremde Quelle – der Richtungsstrich der Getroffenen zeigt zum Einschlag, nicht zum Besitzer",
		alleFremd, #knallFremd .. " Explosionen: " .. table.concat((function() local t = {} for _, f in knallFremd do table.insert(t, tostring(f)) end return t end)(), ","))
	-- Abwehr: mit sicherem Treffer fängt sie den Spatz ab, die Tarnkappe sieht sie zu spät, der Schwarm überlastet sie
	feind.schrott = 9999
	RKs.kaufen(feind, 1)
	local trefferAlt = RD.ABWEHR_TREFFER
	RD.ABWEHR_TREFFER = { 1, 1, 1 }
	landen()
	es.hp = 7500
	kauf(5)
	M.lauf(6.5 + RKs.VORLAUF)
	pruefe("Raketenabwehr: fängt den Spatz ab (Treffer hier fest auf 100 % gestellt)", es.hp == 7500 and #RKs.raketen == 0 and zahl(es, 2) == 1, es.hp)
	kauf(10)
	M.lauf(7.5 + RKs.VORLAUF)
	pruefe("Tarnkappe: Abwehr sieht sie erst im letzten Fünftel – 600 Schaden kommen an", es.hp == 6900, es.hp)
	landen()
	es.hp = 7500
	kauf(7)
	M.lauf(0.2)
	local schwarm = #RKs.raketen
	M.lauf(9 + RKs.VORLAUF)
	pruefe("Schwarm: 6 Raketen, die Abwehr schafft nicht alle", schwarm == 6 and es.hp <= 7500 - 3 * 75 and es.hp >= 7500 - 6 * 150, schwarm .. " Raketen, Kern " .. es.hp)
	-- Heuler (seit R-3.3, nur in Roblox): acht kleine Raketen, die vor dem Aufschlag pfeifen
	do (function()
		landen()
		es.hp, es.sh, k.schrott = 7500, 0, 1000
		RD.ABWEHR_TREFFER = { 0, 0, 0 }
		local netz, alleAlt = Netz.holen("Effekt"), nil
		local gesendet: { [string]: number }, abTon, abText = {}, #M.gespielt, 0
		local starts: { any } = {}
		alleAlt = netz.OnClientEvent:Connect(function(art: string, e: any)
			gesendet[art] = (gesendet[art] or 0) + 1
			if art == "rkStart" then table.insert(starts, e) end
		end)
		local texte: { string } = {}
		local horch = Netz.holen("Meldung").OnClientEvent:Connect(function(t: string) table.insert(texte, t) end)
		local sVor = k.schrott
		kauf(14)
		local acht, preis = #RKs.raketen, sVor - k.schrott
		local einschlaege, letzt, takt = 0, 7500, {}
		local groesster, ab = 0, M.jetzt()
		for _ = 1, 400 do
			M.lauf(0.03)
			if es.hp < letzt then
				groesster = math.max(groesster, letzt - es.hp)
				letzt = es.hp
			end
			local n = gesendet.rkEinschlag or 0
			if n > einschlaege then
				einschlaege = n
				table.insert(takt, M.jetzt() - ab)
			end
			if #RKs.raketen == 0 then break end
		end
		alleAlt:Disconnect()
		horch:Disconnect()
		local gestaffelt = #takt == 8
		for i = 2, #takt do
			if math.abs(takt[i] - takt[i - 1] - 0.3) > 0.07 then gestaffelt = false end
		end
		pruefe("Heuler: 150 Schrott, acht kleine Raketen, die 7 s nach dem Abheben im Abstand von 0,3 s einschlagen", acht == 8 and preis >= 140 and preis <= 150 and gestaffelt and math.abs((takt[1] or 0) - 7 - RKs.VORLAUF) < 0.15, string.format("%d Raketen, %d Schrott, erster nach %.2f s", acht, preis, takt[1] or 0))
		pruefe("Heuler: wenig Schaden – jede höchstens 45, alle acht zusammen höchstens 360", groesster <= 45.01 and 7500 - es.hp <= 360.01 and es.hp < 7500, string.format("größter Treffer %.1f, zusammen %.0f", groesster, 7500 - es.hp))
		local meldungen = 0
		for _, t in texte do
			if string.find(t, "Heuler trifft: ", 1, true) or string.find(t, "Heuler abgefangen", 1, true) then meldungen += 1 end
		end
		pruefe("Heuler: eine Meldung für die ganze Salve, nicht acht", meldungen == 1, meldungen .. " Meldungen: " .. table.concat(texte, " | "))
		pruefe("Raketen: Jeder Einschlag wird nur einmal gezeichnet (früher kam zum Einschlag noch eine zweite Explosion)", (gesendet.rkEinschlag or 0) == 8 and (gesendet.explosion or 0) == 0, (gesendet.rkEinschlag or 0) .. " Einschläge, " .. (gesendet.explosion or 0) .. " zusätzliche Explosionen")
		local pfiffe = 0
		for i = abTon + 1, #M.gespielt do
			if M.gespielt[i].name == "rk_pfeifen" then pfiffe += 1 end
		end
		pruefe("Heuler: Jede der acht Raketen pfeift einmal", pfiffe == 8, pfiffe)
		-- Zwölf Salven auf einmal: Von jeder fallen zwei Raketen dicht am Kern, keine Salve geht ganz daneben
		landen()
		es.hp = 7500
		local schlecht, wenigste, salven = 0, 99, {}
		for _ = 1, 12 do
			k.schrott = 1000
			local vor = {}
			for _, r in RKs.raketen do vor[r] = true end
			RKs.kaufen(k, 14)
			genauDrauf()
			local nah, zahl8 = 0, 0
			for _, r in RKs.raketen do
				if not vor[r] then
					zahl8 += 1
					if V3.new(r.p1.X - es.pos.X, 0, r.p1.Z - es.pos.Z).Magnitude <= RD.KERNBREITE * E / 2 + 1.6 then nah += 1 end
				end
			end
			wenigste = math.min(wenigste, nah)
			if nah < 2 or zahl8 ~= 8 then schlecht += 1 end
		end
		M.lauf(11)
		landen()
		pruefe("Heuler: Keine Salve geht ganz daneben – mindestens zwei der acht fallen dicht am Kern", schlecht == 0 and 7500 - es.hp >= 12 * 80, string.format("12 Salven, mindestens %d dicht am Kern, zusammen %.0f Schaden", wenigste, 7500 - es.hp))
		es.hp = 7500
		-- Alarm: einmal je Salve, bei der Tarnkappe nie
		local function alarme(was: number): number
			feind.schrott = 3000
			local vor = #M.gespielt
			RKs.kaufen(feind, was)
			M.lauf(3)
			local n = 0
			for i = vor + 1, #M.gespielt do
				if M.gespielt[i].name == "rk_alarm" then n += 1 end
			end
			landen()
			my.hp = 7500
			return n
		end
		local salve, tarn, einzeln = alarme(14), alarme(10), alarme(5)
		pruefe("Raketen-Alarm: einmal für eine ganze Salve, einmal für den Spatz, nie für die Tarnkappe", salve == 1 and tarn == 0 and einzeln == 1, string.format("Heuler %d, Tarnkappe %d, Spatz %d", salve, tarn, einzeln))
		-- Die Abwehr nimmt zuerst die großen Raketen: Sonst wären acht Heuler für 150 Schrott der perfekte Schutz für jeden Titan
		RD.ABWEHR_TREFFER = { 0, 0, 0 }
		if zahl(es, 2) == 0 then
			feind.schrott = 2000
			RKs.kaufen(feind, 1)
		end
		k.schrott = 2000
		kauf(14)
		M.lauf(1.5)
		kauf(5)
		local spatz: any, kleine = nil, 0
		for _, r in RKs.raketen do
			if r.art == 1 then spatz = r else kleine += 1 end
		end
		local abwehr: any = nil
		for _, q in es.slots do
			if q.b and q.b.art == 2 then abwehr = q.b end
		end
		-- Die Abwehr schweigt, bis der Spatz in Reichweite ist und mindestens ein Heuler näher ist als er. Wen nimmt sie?
		local naeher, zuerst = 0, nil
		for _ = 1, 260 do
			abwehr.warte = 99
			M.lauf(0.03)
			if spatz.tot then break end
			local function weg(r: any): number
				local o = R.rkOrt(r.p0, r.p1, r.T, r.t)
				return V3.new(o.X - abwehr.pos.X, 0, o.Z - abwehr.pos.Z).Magnitude
			end
			if spatz.t / spatz.T > 0.88 then
				for _, r in RKs.raketen do
					if r ~= spatz and not r.tot and r.t > 0 and weg(r) < weg(spatz) then naeher += 1 end
				end
				local vor = #RKs.schuesse
				abwehr.warte = 0
				for _ = 1, 12 do
					M.lauf(0.02)
					if #RKs.schuesse > vor then
						zuerst = RKs.schuesse[#RKs.schuesse]
						break
					end
				end
				break
			end
		end
		pruefe("Raketenabwehr: Eine große Rakete geht vor, auch wenn kleine näher sind", kleine == 8 and naeher >= 1 and zuerst ~= nil and zuerst.rid == spatz.id,
			kleine .. " Heuler, " .. naeher .. " davon näher, geschossen auf " .. (if not zuerst then "niemanden" elseif zuerst.rid == spatz.id then "den Spatz" else "einen Heuler"))
		es.emp = 0
		-- Abgeschossen: 5 Schrott je Stück, für Aufgaben zählt je Salve nur die erste
		landen()
		feind.schrott = 2000
		RKs.kaufen(feind, 14)
		M.lauf(2.6)
		local zaehlVor, sVor3, weg = k.rkAbgefangen or 0, k.schrott, 0
		for _, r in table.clone(RKs.raketen) do
			if weg < 3 and r.t > 0 then
				local hoehe = R.rkOrt(r.p0, r.p1, r.T, r.t)
				local tAlt = r.t
				if hoehe.Y > 950 * E then r.t = 0.3 end -- tief genug zum Treffen
				k.letzterSchuss += 1 -- jeder Treffer ein eigener Schuss
				RKs.treffer(k, nil, R.rkOrt(r.p0, r.p1, r.T, r.t), 20, { rak = r.id })
				if r.tot then weg += 1 else r.t = tAlt end
			end
		end
		pruefe("Raketenkrieg: Der Text der Spielart sagt, dass alle mit dem Blaster kämpfen", string.find(Gui.stand.modusText or "", "alle mit dem Blaster", 1, true) ~= nil, Gui.stand.modusText)
		pruefe("Heuler abschießen: 5 Schrott je Stück, für Aufgaben zählt je Salve nur einer", weg == 3 and k.schrott - sVor3 == 15 and (k.rkAbgefangen or 0) - zaehlVor == 1, string.format("%d abgeschossen, %d Schrott, gezählt %d", weg, k.schrott - sVor3, (k.rkAbgefangen or 0) - zaehlVor))
		landen()
		my.hp = 7500
		pruefe("Heuler: Das Basis-Menü weiß, ob man sie kaufen kann (Nummer 14)", RKs.stand(k) ~= nil and (function()
			k.schrott = 10
			local arm = RKs.warum(k, 14)
			k.schrott = 500
			return arm == "geld" and RKs.warum(k, 14) == ""
		end)())
	end)() end
	-- EMP
	landen()
	es.hp, es.sh = 7500, 0
	RD.ABWEHR_TREFFER = { 0, 0, 0 }
	kauf(8)
	M.lauf(6.3 + RKs.VORLAUF)
	pruefe("EMP: kein Schaden, Abwehr des Gegners liegt 12 s lahm", es.hp == 7500 and es.emp > 11 and es.emp <= 12, es.emp)
	RD.ABWEHR_TREFFER = { 1, 1, 1 }
	kauf(5)
	M.lauf(6.4 + RKs.VORLAUF)
	pruefe("EMP: solange trifft auch ein Spatz", es.hp == 7240, es.hp)
	RD.ABWEHR_TREFFER = { 0, 0, 0 }
	-- Titan, Magnet, Inferno
	landen()
	es.hp, es.emp = 7500, 0
	k.schrott = 9000
	kauf(9)
	M.lauf(13.3 + RKs.VORLAUF)
	pruefe("Titan: 1.900 Schrott, 13 s Flug, 1.600 Schaden", es.hp == 5900 and k.schrott >= 7100 and k.schrott < 7600, es.hp .. " / " .. k.schrott)
	landen()
	es.hp = 7500
	for _, f in Kampf.liste do
		if f.team == es.i then f.schrott = 1200 end
	end
	k.schrott = 1000
	kauf(13)
	M.lauf(7.3 + RKs.VORLAUF)
	local geklaut = 0
	for _, f in Kampf.liste do
		if f.team == es.i then geklaut += 1200 - f.schrott end
	end
	pruefe("Magnet: klaut jedem Gegner die Hälfte (höchstens 500) – 3 Gegner, 1.500 Schrott", es.hp == 7380 and geklaut >= 1500 - 3 * 45 and geklaut <= 1500 and k.schrott >= 1000 - 400 + 1500, geklaut .. " geklaut, ich " .. k.schrott)
	landen()
	es.hp = 7500
	local flak = nil
	feind.schrott = 2000
	if zahl(es, 2) == 0 then RKs.kaufen(feind, 1) end
	for _, q in es.slots do
		if q.b and q.b.art == 2 then flak = q.b end
	end
	es.emp = 0
	local flakVor = flak.hp
	kauf(12)
	M.lauf(8.3 + RKs.VORLAUF)
	local nachEinschlag = es.hp
	local flakTief = flak.hp -- ein Bot darf sie danach wieder reparieren
	for _ = 1, 44 do
		M.lauf(0.25)
		flakTief = math.min(flakTief, flak.hp)
	end
	pruefe("Inferno: 220 beim Einschlag, dann 10 s Brand mit 55 pro Sekunde am Kern", nachEinschlag <= 7280 and nachEinschlag >= 7280 - 30 and es.hp <= 7280 - 520 and es.hp >= 7280 - 550, nachEinschlag .. " → " .. es.hp)
	pruefe("Inferno: Bauwerke im Brandfeld nehmen 16 pro Sekunde, Raketen 40 % ihres Schadens", flakTief < flakVor - 150 and flakTief > 0, flakVor .. " → " .. flakTief)
	-- Verteidiger am Brandfeld (Runden 23 und 24). Früher endete die Flucht 2,5 Studs vor dem Rand, und der Wachpunkt im Feuer zog den Bot
	-- sofort zurück – er kippte bis zu 10 s am Rand hin und her (Raketenfeld, Basis). Ein nachgebauter Bot (nicht in der Kämpferliste, damit
	-- niemand sonst ihn lenkt), Brandfeld mitten auf der gegnerischen Basis. Echte Schrotthaufen kommen solange beiseite – sonst fängt
	-- der nächste Haufen den Plan ab, und die Prüfung sähe den Wachpunkt gar nicht.
	do
		landen()
		local rf = RD.RAKETEN[8].r * E
		local brand = { pos = es.pos, r = rf, t = 0, T = 60, takt = 99, von = my.i, eigner = nil }
		table.insert(RKs.feuer, brand)
		local echteHaufen = RKs.haufen
		RKs.haufen = {}
		local function an(w: number, r: number): any
			local a = es.f + w
			return V3.new(es.pos.X + math.cos(a) * r, 0, es.pos.Z + math.sin(a) * r)
		end
		local function weit(p: any): number
			return V3.new(p.X - es.pos.X, 0, p.Z - es.pos.Z).Magnitude
		end
		local bot: any = { team = es.i, bot = true, stufe = 2, wurzel = { Position = an(0, rf + 2) + V3.new(0, 3.2, 0) },
			rk = { rolle = "def", rolleBis = M.jetzt() + 999, wp = an(0, rf - 5), wpEnde = M.jetzt() + 999 } }
		local function stelle(p: any)
			bot.wurzel.Position = V3.new(p.X, 3.2, p.Z)
		end
		-- a) Flucht: 2 und 3,5 Studs vor dem Rand flieht er; kurz vor dem Fluchtpunkt (5,9 Studs, dort gilt er als angekommen) endet sie
		--    spätestens nach 1,5 s – früher stand er dort, bis das Feuer aus war.
		local p1 = RKs.botPlan(bot)
		stelle(an(0, rf + 3.5))
		local p2 = RKs.botPlan(bot)
		stelle(an(0, rf + 5.9))
		M.lauf(1.6)
		local p3 = RKs.botPlan(bot)
		pruefe("Brandfeld: Ein Bot flieht bis 6 Studs vor den Rand, und die Flucht endet auch kurz vor dem Fluchtpunkt (nach höchstens 1,5 s)",
			p1 and p1.eilig and p2 and p2.eilig and p3 and not p3.eilig,
			"2 Studs vor dem Rand: " .. (if p1 and p1.eilig then "Flucht" else "keine Flucht") .. ", 3,5 Studs: " .. (if p2 and p2.eilig then "Flucht" else "keine Flucht")
				.. ", 5,9 Studs nach 1,6 s: " .. (if p3 and p3.eilig then "flieht noch" else "Flucht vorbei"))
		-- b) Brennt die Basis, wartet der Verteidiger draußen. Gemessen mit einem Läufer, der jedem Plan 3 s lang geradeaus folgt
		--    (2 Studs je Denkschritt): Er darf nicht mehr ins Feuer geraten. Der alte Wachpunkt liegt außerhalb, aber gegenüber –
		--    der gerade Weg dorthin führt quer durchs Feuer. Dazu: Brennt fast alles (35 Studs), wartet er auch weiter draußen.
		local function laufen(von: any, wp: any, n: number, r: number): (number, number)
			bot.rk.flucht, bot.rk.wp, bot.rk.wacheBis, bot.rk.wpEnde = nil, wp, nil, M.jetzt() + 999
			local pos, rein, falsch = von, 0, 0
			for _ = 1, n do
				stelle(pos)
				local p = RKs.botPlan(bot)
				if not p or not p.wp or weit(p.wp) < r + 2.5 then falsch += 1 end
				if p and p.wp then
					local h = V3.new(p.wp.X - pos.X, 0, p.wp.Z - pos.Z)
					if h.Magnitude > 0.01 then pos = pos + h.Unit * math.min(2, h.Magnitude) end
				end
				if weit(pos) < r + 2.5 then rein += 1 end
				M.lauf(0.12)
			end
			return rein, falsch
		end
		local rein1, falsch1 = laufen(an(-1, rf + 6), an(1, rf + 5), 25, rf)
		local rein2, falsch2 = laufen(an(0, rf + 6.5), an(0, rf - 5), 10, rf)
		brand.r = 35
		local rein3, falsch3 = 0, 0
		for _ = 1, 40 do -- der neue Wachpunkt wird gewürfelt: einmal reicht nicht
			local a, b = laufen(an(0, 35 + 6.5), an(0, 20), 5, 35)
			rein3, falsch3 = rein3 + a, falsch3 + b
		end
		brand.r = rf
		pruefe("Brandfeld: Brennt die Basis, wartet ein Verteidiger draußen – kein Weg quer durchs Feuer, kein Wachpunkt darin",
			rein1 + rein2 + rein3 == 0 and falsch1 + falsch2 + falsch3 == 0,
			string.format("Wachpunkt gegenüber: %d Schritte im Feuer, %d Pläne hinein; Wachpunkt im Feuer: %d / %d; fast alles brennt: %d / %d", rein1, falsch1, rein2, falsch2, rein3, falsch3))
		-- c) Schrott im Feuer: Ein Haufen im Feuer wird nicht gewählt, und ein schon gewählter wird aufgegeben
		local haufen = { pos = an(0, rf - 3), v = 50, modell = { Destroy = function() end } }
		table.insert(RKs.haufen, haufen)
		stelle(an(0, rf + 6.5))
		bot.rk.wp, bot.rk.haufen = an(0, rf + 6.5), nil
		local h1 = RKs.botPlan(bot)
		bot.rk.haufen = haufen
		local h2 = RKs.botPlan(bot)
		local function zumHaufen(p: any): boolean
			return p ~= nil and p.wp ~= nil and V3.new(p.wp.X - haufen.pos.X, 0, p.wp.Z - haufen.pos.Z).Magnitude < 1
		end
		pruefe("Brandfeld: Ein Schrotthaufen im Feuer lockt den Bot nicht hinein (auch kein schon gewählter)", h1 ~= nil and h2 ~= nil and not zumHaufen(h1) and not zumHaufen(h2),
			"neu gewählt: " .. (if zumHaufen(h1) then "Haufen im Feuer" else "nicht") .. ", gemerkt: " .. (if zumHaufen(h2) then "Haufen im Feuer" else "aufgegeben"))
		-- Ein Eindringling mitten im Feuer oder dahinter: Der Verteidiger wartet davor. Früher lief er hinein, floh, lief wieder hinein.
		do
			RKs.haufen = {}
			bot.rk.flucht, bot.rk.haufen, bot.rk.gefahrBis = nil, nil, nil
			local rein, plaene = 0, 0
			for _, w in { 0, math.pi } do
				local pos = an(0, rf + 7)
				local feindOrt = an(w, if w == 0 then rf * 0.4 else rf + 6)
				local fremd: any = { lebt = true, team = my.i, wurzel = { Position = V3.new(feindOrt.X, 3.2, feindOrt.Z) } }
				for _ = 1, 40 do
					stelle(pos)
					table.insert(Kampf.liste, fremd)
					local p = RKs.botPlan(bot)
					table.remove(Kampf.liste, table.find(Kampf.liste, fremd))
					plaene += 1
					if p and p.wp then
						local h = V3.new(p.wp.X - pos.X, 0, p.wp.Z - pos.Z)
						if h.Magnitude > 0.01 then pos = pos + h.Unit * math.min(2, h.Magnitude) end
					end
					if weit(pos) < rf + 2.5 then rein += 1 end
					M.lauf(0.12)
				end
			end
			pruefe("Brandfeld: Ein Eindringling im Feuer oder dahinter lockt den Verteidiger nicht hinein", rein == 0, rein .. " von " .. plaene .. " Schritten im Feuer")
		end
		-- aufräumen: Brandfeld weg, echte Haufen zurück (samt denen, die inzwischen aufgetaucht sind)
		local i = table.find(RKs.feuer, brand)
		if i then table.remove(RKs.feuer, i) end
		for _, q in RKs.haufen do
			if q ~= haufen then table.insert(echteHaufen, q) end
		end
		RKs.haufen = echteHaufen
	end
	RD.ABWEHR_TREFFER = trefferAlt
	pruefe("Robo-Kapsel: in der Roblox-Fassung noch nicht zu kaufen", RKs.warum(k, 11) == "aus")
	-- Belohnungen
	local sVor, pVor = k.schrott, k.punkte
	RKs.bauSchaden(flak, 9999, k)
	pruefe("Bauwerk mit der Waffe zerstört: 150 Schrott, 2 Punkte, Bauplatz wieder frei", k.schrott - sVor >= 150 and k.schrott - sVor <= 160 and k.punkte == pVor + 2 and zahl(es, 2) == 0 and M.blockiert(flak.pos.X, flak.pos.Z) == false, k.schrott - sVor)
	-- Mit der Waffe auf den Kern: Schaden nur beim Gegner
	-- Freie Schussbahn zum Kern? (Bots der Basis laufen dort herum und fangen sonst jeden Schuss ab – Startwert 1003)
	local function bahnFrei(p: any, s: any): boolean
		local rp = M.RaycastParams.new()
		rp.FilterDescendantsInstances = { k.figur }
		local von = V3.new(p.X, 3.2 + 1.5, p.Z)
		local tr = workspace:Raycast(von, s.pos + V3.new(0, 4, 0) - von, rp)
		return tr ~= nil and tr.Instance ~= nil and tr.Instance.Name == "Kern"
	end
	local function vorKern(s: any, weit: number): any
		local winkel = { 0, 0.5, -0.5, 1, -1, 1.6, -1.6, 2.4, -2.4, 3.1 }
		for durchgang = 1, 2 do -- zuerst ein Platz mit freier Schussbahn, sonst irgendein freier Platz
			for _, w in winkel do
				local p = s.pos + V3.new(math.cos(s.f + w), 0, math.sin(s.f + w)) * weit
				if Karten.frei(p.X, p.Z, 2) and not M.blockiert(p.X, p.Z) and (durchgang == 2 or bahnFrei(p, s)) then return V3.new(p.X, 3.2, p.Z) end
			end
		end
		return s.pos + V3.new(math.cos(s.f), 0, math.sin(s.f)) * weit + V3.new(0, 3.2, 0)
	end
	local function schiessenAuf(s: any)
		Kampf.aufstellen(k, vorKern(s, 15))
		k.schutzBis = 0
		Gui.menu(nil)
		M.lauf(0.2)
		for _ = 1, 20 do
			-- Der Spieler steht mitten in der Basis des Gegners: Wird er dabei zerstört, stellt der Test ihn wieder hin
			if not k.lebt then
				Kampf.aufstellen(k, vorKern(s, 15))
				k.schutzBis = 0
				M.lauf(0.2)
			end
			k.hp = k.maxHp
			cam.CFrame = M.CFrame.lookAt(k.wurzel.Position + V3.new(0, 1.5, 0), s.pos + V3.new(0, 4, 0))
			taste(true, M.Enum.UserInputType.MouseButton1)
			M.lauf(0.1)
		end
		taste(false, M.Enum.UserInputType.MouseButton1)
	end
	landen()
	es.hp, es.sh = 7500, 0
	schiessenAuf(es)
	-- Läuft doch ein Bot in die Schusslinie, kommt kein Schuss am Kern an: dann bis zu viermal neu versuchen (neuer Platz mit freier Bahn)
	for _ = 1, 4 do
		if es.hp < 7500 then break end
		schiessenAuf(es)
	end
	local kratzer = (7500 - es.hp) / (18 * 0.4)
	pruefe("Blaster auf den Kern des Gegners: 40 % vom Waffenschaden (7,2 je Schuss)", es.hp < 7500 and math.abs(kratzer - math.floor(kratzer + 0.5)) < 0.001, 7500 - es.hp)
	my.hp, my.sh, my.shPause = 7500, 0, 99
	schiessenAuf(my)
	pruefe("Der eigene Kern nimmt keinen Schaden", my.hp == 7500, my.hp)
	my.shPause = 0
	-- Rakete abschießen
	feind.schrott = 2000
	RD.ABWEHR_TREFFER = { 0, 0, 0 } -- die eigene Abwehr soll hier nicht dazwischenfunken
	RKs.kaufen(feind, 5)
	local rr = RKs.raketen[1]
	local sVor2 = k.schrott
	local getroffen, hoehe = false, 0
	for _ = 1, 80 do
		M.lauf(0.1)
		if not rr or rr.tot then break end
		local pos = R.rkOrt(rr.p0, rr.p1, rr.T, rr.t)
		local auge = k.wurzel.Position + V3.new(0, 1.45, 0)
		if rr.t > 0 and pos.Y <= 950 * E and (pos - auge).Magnitude < k.werte.reichweite and Kampf.sicht(auge, pos) and M.jetzt() - k.letzterSchuss > 0.5 and k.ammo > 0 then
			hoehe = pos.Y
			sVor2 = k.schrott
			cam.CFrame = M.CFrame.lookAt(auge, pos) -- hinschauen wie ein echter Spieler (der Server prüft die Blickrichtung)
			M.ichSicht()
			Netz.holen("Schuss"):FireServer({ { pos = pos, rak = rr.id } })
			getroffen = true
			break
		end
	end
	M.lauf(0.2)
	RD.ABWEHR_TREFFER = trefferAlt
	pruefe("Tief fliegende Rakete abschießen: 40 Schrott, kein Schaden am Kern", getroffen and rr.tot and #RKs.raketen == 0 and k.schrott - sVor2 >= 40 and k.schrott - sVor2 <= 40 + 12 and my.hp == 7500, "getroffen=" .. tostring(getroffen) .. " in " .. math.floor(hoehe) .. " Studs Höhe, Schrott +" .. (k.schrott - sVor2))
	M.lauf(3)
	-- Heilen am eigenen Kern (Taste E)
	Kampf.aufstellen(k, vorKern(my, 9))
	Gui.menu(nil)
	k.hp = 40
	k.hum.Health = 40
	k.schrott = 500
	M.lauf(1.4)
	pruefe("Hinweis am eigenen Kern: E heilt für 60 Schrott", Gui.hinweisText.Text == "E: Heilen – 60 Schrott", Gui.hinweisText.Text)
	local vorHeil = k.schrott
	taste(true, nil, M.Enum.KeyCode.E)
	M.lauf(0.2)
	pruefe("Heilen: 1 Schrott je fehlendem Lebenspunkt", k.hp == 100 and vorHeil - k.schrott >= 60 - 8 and vorHeil - k.schrott <= 60, vorHeil - k.schrott)
	k.hp = 95
	pruefe("Heilen: danach 10 s Pause, mindestens 20 Schrott", RKs.heilGrund(k) == "warte" and R.rkHeilPreis(5) == 20)
	-- Waffenständer (Taste E)
	local st, sd = nil, 1e9
	for _, q in RKs.staender do
		local d = (q.pos - my.pos).Magnitude
		if d < sd then st, sd = q, d end
	end
	Kampf.aufstellen(k, st.pos + V3.new(2, 3.2, 0))
	Gui.menu(nil)
	k.schrott = 500
	M.lauf(0.6)
	local name = D.WAFFEN[st.wi].n
	pruefe("Waffenständer in der Basis: Hinweis mit Waffe und Preis", st.p == 150 and Gui.hinweisText.Text == "E: " .. name .. " kaufen – 150 Schrott", Gui.hinweisText.Text)
	local vorKauf = k.schrott
	taste(true, nil, M.Enum.KeyCode.E)
	M.lauf(0.3)
	pruefe("Waffenständer: Waffe gekauft und in der Hand (auch beim Spieler)", k.wi == st.wi and vorKauf - k.schrott >= 150 - 12 and vorKauf - k.schrott <= 150 and Waffe.wi == st.wi, name .. ", Schrott -" .. (vorKauf - k.schrott) .. ", wi " .. k.wi .. "/" .. tostring(Waffe.wi))
	local tode = k.t
	local wrackOrt, feindOrt = k.wurzel.Position, feind.wurzel.Position
	local blicke, killMitOrt = 0, false
	local lausch = Netz.holen("Effekt").OnClientEvent:Connect(function(art: any, e: any)
		if art == "blick" then blicke += 1 end
		if art == "kill" and type(e) == "table" and e.von ~= nil then killMitOrt = true end
	end)
	Kampf.tot(k, feind, false, true) -- gezielter Treffer
	pruefe("Abschuss: 50 Schrott für den Gegner", feind.schrott >= 2000 - 150 + 50 and feind.schrott <= 2000 - 150 + 50 + 110, feind.schrott)
	-- Nach dem eigenen Abschuss: wer es war und ein Countdown, der mit dem Wiederkommen des Servers übereinstimmt (Raketenkrieg: 5 s)
	M.lauf(0.5)
	local tod1 = Gui.totText.Text
	local balken = Gui.totTafel:FindFirstChild("Rest")
	local tafel1, rest1 = Gui.totTafel.Visible, if balken.Visible then balken.Size.X.Scale else -1
	-- Die Kamera schaut vom Wrack aus auf den Gegner (nicht über die Karte)
	do
		local cf = workspace.CurrentCamera.CFrame
		local zuFeind = feindOrt + M.Vector3.new(0, 1.5, 0) - cf.Position
		local blickPasst = zuFeind.Magnitude > 0.1 and cf.LookVector:Dot(zuFeind.Unit) > 0.9
		local abstand = (cf.Position - wrackOrt).Magnitude
		local weit = M.Vector3.new(feindOrt.X - wrackOrt.X, 0, feindOrt.Z - wrackOrt.Z).Magnitude
		pruefe("Nach dem eigenen Abschuss: Die Kamera bleibt beim Wrack (höchstens 16 Studs) und schaut auf den Gegner", weit < 2 or (blickPasst and abstand < 16),
			string.format("Abstand zum Wrack %.1f, Blick zum Gegner %.2f, Gegner %.0f Studs weit", abstand, if zuFeind.Magnitude > 0.1 then cf.LookVector:Dot(zuFeind.Unit) else 0, weit))
	end
	-- Rache: Der Abschuss von eben ist gemerkt (Bots am Namen)
	local racheGemerkt = Gui.racheNehmen(nil, tostring(feind.name))
	-- Endet das Match, während man zerstört ist, verschwindet der Hinweis (kein stehender Countdown im Ergebnis-Bild)
	local standJetzt: any = Gui.stand
	local phaseJetzt = standJetzt.phase
	standJetzt.phase = "ende"
	Gui.tot()
	local leerNachEnde = Gui.totText.Text == "" and not Gui.totTafel.Visible
	standJetzt.phase = phaseJetzt
	M.lauf(2)
	local tod2 = Gui.totText.Text
	M.lauf(2)
	local nochTot = not k.lebt
	local tod3 = Gui.totText.Text
	local rest3 = balken.Size.X.Scale
	M.lauf(1)
	pruefe("Nach dem eigenen Abschuss: Der Text steht auf einer Glastafel, ihr Balken läuft ab, mit der neuen Figur ist sie weg",
		tafel1 and rest1 > 0.8 and rest1 < 0.95 and rest3 > 0.02 and rest3 < 0.2 and not Gui.totTafel.Visible and Gui.totTafel.BackgroundTransparency < 0.9 and (Gui.totText.TextStrokeTransparency or 1) <= 0.5, -- (klares Glas: dunkler Umriss um die Schrift)
		string.format("%s, %.2f → %.2f, danach %s", tostring(tafel1), rest1, rest3, tostring(Gui.totTafel.Visible)))
	pruefe("Nach dem eigenen Abschuss: Anzeige nennt den Gegner und zählt 5 … 3 … 1 herunter; mit der neuen Figur ist sie weg",
		tod1 == "ZERSTÖRT von " .. tostring(feind.name) .. " – weiter in 5" and tod2 == "ZERSTÖRT von " .. tostring(feind.name) .. " – weiter in 3"
			and tod3 == "ZERSTÖRT von " .. tostring(feind.name) .. " – weiter in 1" and k.lebt and string.find(Gui.totText.Text, "ZERSTÖRT", 1, true) == nil,
		tod1 .. " | " .. tod2 .. " | " .. tod3 .. " | danach: '" .. Gui.totText.Text .. "'")
	pruefe("Nach dem eigenen Abschuss: Endet das Match währenddessen, ist der Hinweis weg", leerNachEnde)
	-- „in der eigenen Basis“ heißt: an einem der Startplätze der eigenen Seite (höchstens 1,5 Studs je Richtung daneben, dazu etwas Luft)
	local zumPlatz = 1e9
	for _, sp in my.sp do
		zumPlatz = math.min(zumPlatz, V3.new(k.wurzel.Position.X - sp.X, 0, k.wurzel.Position.Z - sp.Z).Magnitude)
	end
	pruefe("Nach 5 s wieder da: in der eigenen Basis, mit dem Blaster", nochTot and k.lebt and k.t == tode + 1 and k.wi == 1 and zumPlatz < 3,
		string.format("wi=%d, vorher tot %s, lebt %s, Tode %d (soll %d), Abstand zum Startplatz %.1f", k.wi, tostring(nochTot), tostring(k.lebt), k.t, tode + 1, zumPlatz))
	-- Mittelbarer Abschuss (Turm, Mine, Brandfeld – kein gezielter Treffer): kein Blick, die Kamera kreist wie früher über der Karte.
	-- Der Ort des Gegners steht in keiner Meldung an alle, der Blick kommt als eigene Meldung nur an den Zerstörten.
	do
		local blickeDirekt = blicke
		local wrack2 = k.wurzel.Position
		Kampf.tot(k, feind, false)
		M.lauf(0.5)
		local camFern = (workspace.CurrentCamera.CFrame.Position - wrack2).Magnitude
		-- Seit R-4.14 folgt die Kamera dann einem aus dem eigenen Team (nie einem Gegner); ohne Mitspieler kreist sie über der Karte
		local ZuC, folgtFreund = geladen["client/Zuschauen"], false
		for _, m in workspace:GetChildren() do
			if ZuC.aktiv and m:IsA("Model") and m:GetAttribute("Nr") == ZuC.nr and m:GetAttribute("Seite") == k.team then folgtFreund = true end
		end
		M.lauf(5.2)
		lausch:Disconnect()
		pruefe("Blick auf den Gegner: nur bei gezieltem Treffer und nur als eigene Meldung an den Zerstörten; bei Turm oder Mine folgt die Kamera dem eigenen Team oder kreist über der Karte",
			blickeDirekt == 1 and blicke == 1 and not killMitOrt and (folgtFreund or not ZuC.aktiv and camFern > 30) and k.lebt,
			string.format("Blick-Meldungen %d / %d, Ort in der Meldung an alle: %s, Kamera %.0f Studs vom Wrack, folgt dem eigenen Team: %s, wieder da: %s", blickeDirekt, blicke, tostring(killMitOrt), camFern, tostring(folgtFreund), tostring(k.lebt)))
	end
	-- Geschützturm schießt auf Gegner in der Nähe
	local ziel = nil
	for _, w in { 0, 0.8, -0.8, 1.6, -1.6, 2.4, 3.1 } do
		local p = turm.pos + V3.new(math.cos(my.f + w), 0, math.sin(my.f + w)) * 12
		if Karten.frei(p.X, p.Z, 2) and Kampf.sicht(turm.pos + V3.new(0, turm.hoch + 0.4, 0) + V3.new(p.X - turm.pos.X, 0, p.Z - turm.pos.Z).Unit * (RD.BAUWERKE[1].w * E * 0.75), V3.new(p.X, 4.4, p.Z)) then
			ziel = V3.new(p.X, 3.2, p.Z)
			break
		end
	end
	Kampf.aufstellen(feind, ziel or (turm.pos + V3.new(12, 3.2, 0)))
	feind.stunBis = M.jetzt() + 9999
	M.lauf(1)
	pruefe("Geschützturm: lässt den Startschutz in Ruhe", feind.hp == 100, feind.hp)
	feind.schutzBis = 0
	M.lauf(2.1)
	pruefe("Geschützturm: 6 Schaden alle 0,5 s auf Gegner in Sicht", feind.hp <= 100 - 18 and feind.hp >= 100 - 60 and (100 - feind.hp) % 6 == 0, feind.hp)
	my.emp = 5
	local hpVor = feind.hp
	M.lauf(2)
	pruefe("Geschützturm: schweigt, solange die Basis unter EMP steht", feind.hp == hpVor, feind.hp)
	my.emp = 0
	-- Funkturm in der Kartenmitte
	local mitte = nil
	for r = 3, 18 do
		for w = 0, 7 do
			local p = V3.new(math.cos(w * 0.8) * r, 3.2, math.sin(w * 0.8) * r)
			if not mitte and Karten.frei(p.X, p.Z, 2) and not M.blockiert(p.X, p.Z) then mitte = p end
		end
	end
	Kampf.aufstellen(feind, es.sp[1] + V3.new(0, 3.2, 0))
	feind.stunBis = M.jetzt() + 9999
	Kampf.aufstellen(k, mitte or V3.new(8, 3.2, 8))
	local sVor3 = k.schrott
	M.lauf(6)
	local frueh = RKs.funk.o
	M.lauf(1.6)
	local fm = RKs.funk.modell
	pruefe("Funkturm: Alle Spieler erfahren, wer ihn hält und wie weit er eingenommen ist (sonst bliebe der Mast grau)", fm:GetAttribute("Haelt") == k.team and fm:GetAttribute("Nimmt") == k.team and fm:GetAttribute("Stand") == 1, string.format("hält %s, nimmt %s, Stand %s", tostring(fm:GetAttribute("Haelt")), tostring(fm:GetAttribute("Nimmt")), tostring(fm:GetAttribute("Stand"))))
	pruefe("Funkturm: allein im Kreis nach 7 s eingenommen, 100 Schrott sofort, +3 pro Sekunde fürs ganze Team", frueh == -1 and RKs.funk.o == k.team and k.schrott - sVor3 >= 100 + 7 * 19 and RKs.einkommen(freund) == 8 + stufeMehr(freund) and RKs.einkommen(feind) == 5 + stufeMehr(feind), "Schrott +" .. (k.schrott - sVor3))
	-- Rache: Wer einen zuletzt zerstört hat und dann selbst erwischt wird, steht als „RACHE“ im Banner – beim zweiten Mal ist es ein gewöhnlicher Abschuss
	do
		local function bisDa()
			local n = 0
			while not feind.lebt and n < 40 do
				M.lauf(0.2)
				n += 1
			end
		end
		bisDa()
		Gui.racheMerken(nil, tostring(feind.name))
		k.serie, feind.serie = 0, 0 -- hier geht es um die Rache, nicht um Serien (die prüft der Block danach)
		local function tonSeit(ab: number): number
			local tempo = 0
			for i = ab + 1, #M.gespielt do
				if M.gespielt[i].name == "abschuss" then tempo = M.gespielt[i].tempo end
			end
			return tempo
		end
		local toeneVor = #M.gespielt
		Gui.bannerText.Text = ""
		Kampf.tot(feind, k, false)
		M.lauf(0.2)
		local rache1, tempo1 = Gui.bannerText.Text, tonSeit(toeneVor)
		bisDa()
		toeneVor = #M.gespielt
		Gui.bannerText.Text = ""
		Kampf.tot(feind, k, false)
		M.lauf(0.2)
		local rache2, tempo2 = Gui.bannerText.Text, tonSeit(toeneVor)
		pruefe("Rache: Der Gegner, der einen zuletzt zerstört hat, wird gemerkt; erwischt man ihn, steht „RACHE“ im Banner – genau einmal und mit hellerem Ton",
			racheGemerkt and rache1 == "RACHE – " .. tostring(feind.name) .. " zerstört" and rache2 == tostring(feind.name) .. " zerstört" and tempo2 > 0 and tempo1 > tempo2 * 1.2,
			string.format("%s | %s | %s | Ton %.2f gegen %.2f", tostring(racheGemerkt), rache1, rache2, tempo1, tempo2))
		-- Serien außerhalb von Blitz: eigene Serie bei 3, 5, 8, 12; „SERIE BEENDET“, wenn der Gegner mindestens 3 in Folge hatte
		local name = tostring(feind.name)
		local function abschuss(meine: number, seine: number, kopf: boolean): (string, number)
			bisDa()
			k.serie, feind.serie = meine, seine
			local ab = #M.gespielt
			Gui.bannerText.Text = ""
			Kampf.tot(feind, k, kopf)
			M.lauf(0.2)
			return Gui.bannerText.Text, tonSeit(ab)
		end
		local s3, t3 = abschuss(2, 0, false)
		local s4, t4 = abschuss(3, 2, false)
		local s5 = abschuss(4, 0, true)
		local e1 = abschuss(0, 3, false)
		local e2 = abschuss(4, 6, true)
		local k1 = abschuss(0, 0, true)
		-- Zombies zählen nicht (im Zombie-Modus wächst die Zahl mit jedem Zombie), Blitz behält seine eigenen Meldungen
		local function nachricht(e: any): string
			Gui.bannerText.Text = ""
			e.taeter, e.taeterId, e.pos, e.tf, e.of = k.name, k.spieler.UserId, M.Vector3.new(0, 3, 0), Kampf.akzent(k), Kampf.akzent(k)
			Netz.holen("Effekt").OnClientEvent:Fire("kill", e)
			M.lauf(0.05)
			return Gui.bannerText.Text
		end
		-- Abschuss nach dem eigenen Tod (Mine, Turm, Letzter Knall): zählt nicht in die Serie
		bisDa()
		k.serie, feind.serie = 2, 0
		k.lebt = false
		Kampf.tot(feind, k, false)
		k.lebt = true
		local serieNachTod = k.serie
		M.lauf(0.2)
		local z3 = nachricht({ opfer = "Läufer", zombie = true, serie = 3, modus = "zm" })
		local b3 = nachricht({ opfer = "Rosti", serie = 3, ende = 5, modus = "bz" })
		k.serie, feind.serie = 0, 0
		pruefe("Serie: nach 3, 5, 8 und 12 Abschüssen in Folge steht „SERIE ×N“ im Banner (heller Ton), dazwischen nicht; wer die Serie eines Gegners beendet, liest „SERIE BEENDET“; Zombies und Blitz bleiben wie bisher",
			s3 == "SERIE ×3 – " .. name .. " zerstört" and s4 == name .. " zerstört" and s5 == "SERIE ×5 – " .. name .. " zerstört" and e1 == "SERIE BEENDET – " .. name .. " zerstört"
				and e2 == "SERIE BEENDET – " .. name .. " zerstört" and k1 == "KOPFSCHUSS – " .. name .. " zerstört" and z3 == "Läufer zerstört" and b3 == "DREIFACH!" and t4 > 0 and t3 > t4 * 1.08,
			string.format("%s | %s | %s | %s | %s | %s | %s | %s | Ton %.2f gegen %.2f", s3, s4, s5, e1, e2, k1, z3, b3, t3, t4))
		pruefe("Serie: Ein Abschuss nach dem eigenen Tod (Mine, Turm, Letzter Knall) zählt nicht in die Serie", serieNachTod == 2, serieNachTod)
	end
	-- Schlussminute: einmal „NOCH 1 MINUTE“, in den letzten 10 Sekunden tickt die Uhr und wird rot
	do
		local function st(rest: number, extra: any?): any
			local t: any = { phase = "spiel", modus = "dm", rest = rest }
			for kk, v in extra or {} do t[kk] = v end
			return t
		end
		local regel = Gui.schluss(st(61), st(60)) == "minute" and Gui.schluss(st(60), st(59)) == nil and Gui.schluss(st(60), st(60)) == nil
			and Gui.schluss(st(12), st(11)) == nil and Gui.schluss(st(11), st(10)) == "tick" and Gui.schluss(st(2), st(1)) == "tick" and Gui.schluss(st(1), st(0)) == nil
			and Gui.schluss(st(10), st(10)) == nil and Gui.schluss(st(61), st(60, { modus = "kl" })) == nil and Gui.schluss(st(11), st(10, { ohneUhr = true })) == nil
			and Gui.schluss(st(61, { phase = "pause" }), st(60)) == nil and Gui.schluss(nil, st(60)) == nil and Gui.schluss(st(200), st(40)) == nil
		-- am echten Stand (Raketenkrieg): Meldung, Töne, rote Uhr
		local echt: any = Gui.stand
		local function schicken(rest: number)
			local s2 = table.clone(echt)
			s2.rest = rest
			Netz.holen("Stand").OnClientEvent:Fire(s2)
		end
		local function ticks(ab: number): number
			local n = 0
			for i = ab + 1, #M.gespielt do
				if M.gespielt[i].name == "zaehler" then n += 1 end
			end
			return n
		end
		schicken(61)
		Gui.bannerText.Text = ""
		local ab = #M.gespielt
		schicken(60)
		local minute, tonMinute = Gui.bannerText.Text, ticks(ab)
		Gui.bannerText.Text = ""
		schicken(59)
		schicken(59)
		local still = Gui.bannerText.Text == "" and ticks(ab) == tonMinute
		schicken(11)
		local weiss = Gui.uhrText.TextColor3
		ab = #M.gespielt
		for r = 10, 0, -1 do
			schicken(r)
			schicken(r) -- der Stand kommt zweimal je Sekunde: trotzdem nur ein Tick
		end
		local zehn = ticks(ab)
		schicken(5)
		local rot = Gui.uhrText.TextColor3
		Netz.holen("Stand").OnClientEvent:Fire(echt)
		local wiederWeiss = Gui.uhrText.TextColor3
		Gui.bannerText.Text = ""
		pruefe("Schlussminute: einmal „NOCH 1 MINUTE“ mit Ton, in den letzten 10 Sekunden genau ein Tick je Sekunde und die Uhr in Rot; nicht bei Zombies und nicht in Klassik",
			regel and minute == "NOCH 1 MINUTE" and tonMinute == 1 and still and zehn == 10 and rot ~= weiss and wiederWeiss == weiss,
			string.format("Regel %s | '%s' | Ton %d | danach still %s | Ticks %d | Uhr rot %s, danach wieder weiß %s", tostring(regel), minute, tonMinute, tostring(still), zehn, tostring(rot ~= weiss), tostring(wiederWeiss == weiss)))
	end
	-- Endspurt
	local bisAlt = RKs.bis
	RKs.bis = M.jetzt() + 100
	local s4 = freund.schrott
	M.lauf(5)
	pruefe("Endspurt (letztes Drittel): doppelter Schrott", RKs.endspurt() and math.abs((freund.schrott - s4) - 80 - 10 * stufeMehr(freund)) <= 6, freund.schrott - s4)
	RKs.bis = bisAlt
	pruefe("Vor dem Endspurt: einfacher Schrott", RKs.endspurt() == false)
	-- Schrotthaufen
	local h = RKs.haufen[1]
	if h then
		local sVor5 = k.schrott
		Kampf.aufstellen(k, h.pos + V3.new(0, 3.2, 0))
		M.lauf(0.3)
		pruefe("Schrotthaufen: einsammeln gibt seinen Wert (45–85, an den leeren Basen 100–140)", table.find(RKs.haufen, h) == nil and k.schrott - sVor5 >= h.v and h.v >= 45 and h.v <= 140, h.v)
	else
		pruefe("Schrotthaufen: tauchen auf", false, #RKs.haufen)
	end
	-- Basis-Menü (Taste B): Knopf drücken kauft
	Kampf.aufstellen(k, vorKern(my, 9))
	Gui.menu(nil)
	k.schrott = 2000
	M.lauf(1.2)
	taste(true, nil, M.Enum.KeyCode.B)
	M.lauf(0.3)
	local offen = geladen["client/Basismenue"].offen and not Gui.menuOffen
	local knopf, anz = nil, 0
	geladen["client/Basismenue"].zeigen(true, 1) -- Raketen (es merkt sich das zuletzt gewählte Abteil)
	for _, x in pg:FindFirstChild("Abteil1", true):GetDescendants() do
		if x.ClassName == "TextButton" and not rawget(x, "_weg") and x:FindFirstChild("Schrott") then
			anz += 1
			if x.Schrott.Zahl.Text == tostring(RD.RAKETEN[2].p) then knopf = x end
		end
	end
	local vorStart = #RKs.raketen
	local vorKlick = k.schrott
	if knopf then knopf.Activated:Fire() end -- die Kachel wählt nur
	local nurGewaehlt = #RKs.raketen == vorStart
	pg:FindFirstChild("Auswahl", true).Kaufen.Activated:Fire() -- der große Knopf kauft
	M.lauf(0.3)
	pruefe("Basis-Menü (Taste B): Liste mit Preisen, die Kachel wählt, der große Knopf startet die Rakete", offen and anz >= 8 and knopf ~= nil and nurGewaehlt and #RKs.raketen == vorStart + 1 and vorKlick - k.schrott >= 450 - 15 and vorKlick - k.schrott <= 450, anz .. " Knöpfe mit Preis")
	pruefe("Basis-Menü: Nach dem Start einer Rakete geht es zu, denn jetzt wird gelenkt", not geladen["client/Basismenue"].offen and geladen["client/Lenkbild"].an)
	taste(true, nil, M.Enum.KeyCode.F)
	M.lauf(0.5)
	taste(true, nil, M.Enum.KeyCode.B)
	M.lauf(0.2)
	local auf = geladen["client/Basismenue"].offen
	taste(true, nil, M.Enum.KeyCode.B)
	M.lauf(0.2)
	pruefe("Basis-Menü: Taste B schließt es wieder", auf and not geladen["client/Basismenue"].offen and not Gui.menuOffen)
	M.lauf(9.5)
	-- Zeit um: die Basis mit mehr Leben (in Prozent) gewinnt, bei Gleichstand unentschieden
	local a, b = RKs.seiten[1], RKs.seiten[2]
	local ha, hb = a.hp, b.hp
	a.hp, b.hp = 5000, 4000
	local s1 = RKs.zeitUm()
	a.hp, b.hp = 3000, 3000
	local s2 = RKs.zeitUm()
	a.hp, b.hp = ha, hb
	RKs.vorbei, RKs.siegerTeam = false, nil
	pruefe("Zeit um: mehr Leben im Kern gewinnt, Gleichstand ist unentschieden", s1 == 0 and s2 == nil)
	fehlerZeigen("Raketenkrieg-Regeln")
	-- ---------- Raketenkrieg: Beitritt, Farben der Meldungen, Reparatur-Uhr ----------
	do
		landen()
		RKs.aufbauen(3, RKs.bis, RKs.zeit) -- Kerne ganz, Bauplätze leer
		my, es = RKs.seiten[k.team + 1], RKs.seiten[2 - k.team]
		RD.ABWEHR_TREFFER = { 0, 0, 0 }
		-- Beitritt mitten im Match: Wer mit „stand“ nachfragt, bekommt nachgereicht, was gerade fliegt und brennt
		feind.schrott = 5000
		RKs.kaufen(feind, 12) -- Inferno: 8 s Flug, danach 10 s Brand
		M.lauf(5)
		RKs.kaufen(feind, 9) -- Titan: 13 s Flug
		M.lauf(5)
		local titan = RKs.raketen[1]
		local post = {}
		local horcher = Netz.holen("Effekt").OnClientEvent:Connect(function(art, e)
			if art == "rkStart" or art == "rkFeuer" then post[art] = e end
		end)
		Aktion:FireServer("stand")
		M.lauf(0.05)
		horcher:Disconnect()
		local flug, brand = post.rkStart, post.rkFeuer
		pruefe("Beitritt im Raketenkrieg: Was gerade fliegt und brennt, wird nachgereicht (Titan mit seinem Flugstand, Brandfeld mit dem Rest seiner Zeit)",
			titan ~= nil and #RKs.feuer == 1 and flug ~= nil and flug.id == titan.id and math.abs(flug.t - 4.2) < 0.3 and brand ~= nil and brand.sek > 6 and brand.sek < 9.5,
			"Rakete " .. (if flug then string.format("bei %.1f von %.0f s", flug.t, flug.T) else "fehlt") .. ", Brandfeld " .. (if brand then string.format("noch %.1f s", brand.sek) else "fehlt"))
		landen()
		my.hp = 7500
		-- Farbe und Ton der Meldungen: Was gut für mich ist, ist golden, Gefahr ist rot
		local farbe: { [string]: boolean } = {}
		local h2 = Netz.holen("Meldung").OnClientEvent:Connect(function(t, gut) farbe[t] = gut ~= false end)
		es.sh = 0
		k.schrott = 5000
		RKs.kaufen(k, 6) -- Hammer
		RKs.kaufen(k, 8) -- EMP
		RKs.kaufen(feind, 6)
		landen()
		h2:Disconnect()
		local falsch, gesehen = {}, 0
		for t, gut in farbe do
			local soll = if string.find(t, "gestartet!", 1, true) or string.find(t, " trifft: ", 1, true) then true elseif string.find(t, "ALARM", 1, true) then false else nil
			if soll ~= nil then
				gesehen += 1
				if soll ~= gut then table.insert(falsch, t .. (if gut then " (golden)" else " (rot)")) end
			end
		end
		pruefe("Meldungen im Raketenkrieg: eigener Start und eigener Treffer golden, Raketen-Alarm rot", gesehen >= 5 and #falsch == 0, gesehen .. " Meldungen; falsch: " .. table.concat(falsch, ", "))
		-- Sperrzeit der Reparatur: Die Uhr im Basis-Menü läuft mit
		my.hp, my.rep = 7500, 30
		geladen["client/Basismenue"].zeigen(true, 4) -- Versorgung
		for i, z in geladen["client/Basismenue"].ABTEILE[4].zeilen do if z.id == "rep" then geladen["client/Basismenue"].waehlen(i) end end -- im großen Feld steht die Uhr
		M.lauf(1.2)
		local function uhr(): number?
			for _, x in pg:GetDescendants() do
				if x.ClassName == "TextLabel" and not rawget(x, "_weg") and type(x.Text) == "string" then
					local n = string.match(x.Text, "wieder in (%d+) s")
					if n then return tonumber(n) end
				end
			end
			return nil
		end
		local u1 = uhr()
		M.lauf(10)
		local u2 = uhr()
		pruefe("Basis-Menü: „Reparatur (wieder in … s)“ zählt mit", u1 ~= nil and u2 ~= nil and u1 - u2 >= 9 and u1 - u2 <= 11 and math.abs(u2 - my.rep) <= 2, tostring(u1) .. " → " .. tostring(u2) .. " s, auf dem Server noch " .. math.ceil(my.rep) .. " s")
		Gui.menu(nil)
		my.rep = 0
		-- Kein Zeichen statt eines Worts: weder in der Schrott-Anzeige noch auf den Preisschildern der Waffenständer
		cam.CFrame = M.CFrame.lookAt(RKs.staender[1].pos + V3.new(9, 6, 9), RKs.staender[1].pos)
		for _ = 1, 40 do
			geladen["client/Basenbild"].bild(0.03)
			M.lauf(0.03)
		end
		local raeder, schilder = 0, 0
		for _, wurzel in { pg, workspace } do
			for _, x in wurzel:GetDescendants() do
				if x.ClassName == "TextLabel" and type(x.Text) == "string" then
					if string.find(x.Text, "⚙", 1, true) then raeder += 1 end
					if x.Parent and x.Parent.Name == "Preisschild" then schilder += 1 end
				end
			end
		end
		pruefe("Raketenkrieg: nirgends ein Zahnrad-Zeichen (Schrott-Anzeige, Preisschilder der Waffenständer)", raeder == 0 and schilder >= 2, raeder .. " Zahnräder, " .. schilder .. " Zeilen auf Preisschildern")
	end
	-- Aufräumen: Basen neu, alle zurück an den Start
	RKs.aufbauen(3, bisAlt, RKs.zeit)
	for _, f in table.clone(Kampf.liste) do
		RKs.dazu(f)
		f.stunBis = 0
		Kampf.aufstellen(f, RKs.startpunkt(f))
		f.k, f.d, f.t, f.serie, f.bs, f.punkte, f.rkSchaden, f.rkPunkte = 0, 0, 0, 0, 0, 0, 0, 0
		-- der Zähler der laufenden XP-Anzeige geht mit auf null (im Spiel setzt der Server nie mitten im Match zurück)
		local live = geladen["client/Lohn"].live
		if f.spieler == ich and live then live.k, live.d, live.bs = 0, 0, 0 end
	end
	local altR = Waffe.rakete
	Waffe.rakete = function(...)
		rkStarts += 1
		return altR(...)
	end
	M.lauf(0.3)
	M.vorschauAngleichen(k)
	fehlerZeigen("Raketenkrieg-Neustart")
	return true
end

-- Spielgefühl (R-0.2): Startschutz, Ducken, Rutschen, Rückstoß, Kopfschuss, Richtungsanzeige
local gefuehlFertig = false
local function gefuehl(k: any)
	local Waffe = geladen["client/Waffe"]
	local function lebender(): any
		for _ = 1, 40 do
			for _, f in Kampf.liste do
				if f ~= k and f.lebt and f.wurzel and Kampf.feind(k, f) then return f end
			end
			M.lauf(0.25)
		end
		return nil
	end
	local feind: any = lebender()
	if not feind then
		pruefe("Spielgefühl: ein Gegner ist da", false)
		return
	end
	-- 1) Startschutz: sichtbares Schild, Schaden zählt nicht, Anzeige beim Spieler, weg nach 1,6 s
	Kampf.aufstellen(k, k.wurzel.Position)
	M.lauf(0.1)
	pruefe("Aussehen im Match: Der Spieler trägt seinen gekauften Hut (Blender-Krone)", k.figur:FindFirstChild("Hut") ~= nil and k.figur.Hut:GetAttribute("Blender") == true)
	pruefe("Startschutz: Schild an der Figur sichtbar", k.figur:FindFirstChild("Startschutz") ~= nil and k.figur:FindFirstChild("Startschutz").Visible == true)
	local hp = k.hp
	Kampf.schaden(k, 30, feind, false)
	pruefe("Startschutz: Treffer zählen nicht", k.hp == hp, k.hp)
	pruefe("Startschutz: Anzeige beim Spieler", string.find(Gui.zustandText.Text, "STARTSCHUTZ", 1, true) ~= nil, Gui.zustandText.Text)
	-- Treffer auf einen geschützten Gegner: kein Schaden, aber der Schütze sieht „Geschützt“ und hört das Schild – einmal, nicht je Kugel
	do
		-- Die Liste der gespielten Töne hier nie leeren: Am Ende prüft der Test, welche Töne in allen Matches zu hören waren
		local function schildToene(f: () -> ()): number
			local ab = #M.gespielt
			f()
			local zahl = 0
			for nr = ab + 1, #M.gespielt do
				if M.gespielt[nr].name == "schild" then zahl += 1 end
			end
			return zahl
		end
		local andererBot: any = nil
		for _, f in Kampf.liste do
			if f ~= k and f ~= feind and f.lebt and Kampf.feind(f, feind) then andererBot = f break end
		end
		local hpF = feind.hp
		feind.schutzBis, feind.schutzWort = M.jetzt() + 5, nil
		local ortF = feind.wurzel.Position
		local acht = schildToene(function()
			for _ = 1, 8 do Kampf.schaden(feind, 10, k, false, ortF, { fx = true }) end
		end)
		M.lauf(0.6)
		feind.schutzBis = M.jetzt() + 5
		local spaeter = schildToene(function() Kampf.schaden(feind, 10, k, false, ortF, { fx = true }) end)
		M.lauf(0.6)
		feind.schutzBis = M.jetzt() + 5
		local fremd = schildToene(function()
			if andererBot then Kampf.schaden(feind, 10, andererBot, false, ortF, { fx = true }) end
			Kampf.schaden(feind, 10, k, false, ortF, { neben = true })
			Kampf.schaden(feind, 10, k, false, ortF) -- Explosion oder Kettenblitz: nicht gezielt, keine Meldung
		end)
		pruefe("Startschutz: Treffer auf einen geschützten Gegner – kein Schaden, der Schütze sieht und hört es einmal (nicht je Kugel), fremde Schüsse melden nichts",
			feind.hp == hpF and acht == 1 and spaeter == 1 and fremd == 0, "Leben " .. feind.hp .. "/" .. hpF .. ", Töne " .. acht .. " / " .. spaeter .. " / " .. fremd .. (if andererBot then "" else " (kein zweiter Bot)"))
		feind.schutzBis, feind.schutzWort = 0, nil
	end
	M.lauf(1.7)
	pruefe("Startschutz: nach 1,6 s ist das Schild weg", k.figur == nil or k.figur:FindFirstChild("Startschutz") == nil)
	-- wer schießt, verliert den Schutz sofort
	Kampf.aufstellen(k, k.wurzel.Position)
	M.lauf(0.1)
	zielen()
	k.hum:Move(M.Vector3.zero)
	taste(true, M.Enum.UserInputType.MouseButton1)
	M.lauf(0.4)
	taste(false, M.Enum.UserInputType.MouseButton1)
	pruefe("Startschutz: endet beim ersten Schuss", k.schutzBis == 0 and k.figur:FindFirstChild("Startschutz") == nil, k.schutzBis)
	fehlerZeigen("Startschutz")

	-- Für die übrigen Prüfungen bekommt der Spieler viele Lebenspunkte und steht still
	k = Kampf.von(ich)
	if not k.lebt then
		Kampf.aufstellen(k, k.wurzel and k.wurzel.Position or M.Vector3.new(0, 3, 0))
	end
	k.hp = 1e6
	local hum = k.hum
	local spd: number = Waffe.w.spd
	M.lauf(0.6)
	local normal: number = hum.WalkSpeed
	pruefe("Tempo normal: 16,9 Studs/s mal Waffenwert", math.abs(normal - 16.9 * spd) < 0.01, normal)
	-- 2) Ducken
	local wAlt = k.wi
	local ak = 1
	for i, w in D.WAFFEN do
		if w.id == "ak47" then ak = i end
	end
	Kampf.waffeSetzen(k, ak) -- eine Waffe, die streut (der Blaster streut im Stand gar nicht)
	M.lauf(0.3)
	spd = Waffe.w.spd
	normal = hum.WalkSpeed
	local streuVor = Waffe.streuung()
	taste(true, nil, M.Enum.KeyCode.C)
	M.lauf(0.8)
	pruefe("Ducken: Tempo 0,55-fach", math.abs(hum.WalkSpeed - normal * 0.55) < 0.01, hum.WalkSpeed)
	pruefe("Ducken: Figur sinkt ab (Hüfthöhe 0,5 statt 1,0)", math.abs(hum.HipHeight - 0.5) < 0.03, hum.HipHeight)
	pruefe("Ducken: Kamera 0,9 tiefer", math.abs(hum.CameraOffset.Y + 0.9) < 0.03, hum.CameraOffset.Y)
	pruefe("Ducken: Anzeige „geduckt“", Gui.zustandText.Text == "geduckt", Gui.zustandText.Text)
	local streuDuck = Waffe.streuung()
	local soll = if Waffe.w.sg then 0.85 else 0.7
	pruefe("Ducken: Schüsse streuen weniger (0,7-fach, Schrot 0,85-fach)", streuVor > 0 and math.abs(streuDuck / streuVor - soll) < 0.02, streuDuck / streuVor)
	taste(false, nil, M.Enum.KeyCode.C)
	M.lauf(0.8)
	pruefe("Aufstehen: Tempo, Hüfte und Kamera wieder normal", math.abs(hum.WalkSpeed - normal) < 0.01 and math.abs(hum.HipHeight - 1) < 0.03 and math.abs(hum.CameraOffset.Y) < 0.03, hum.WalkSpeed)
	-- 2b) Zielen über das Visier: weicher Übergang, Visierpunkt genau in der Bildmitte, Zoom, Fadenkreuz weg
	do
		local cam: any = M.workspace.CurrentCamera
		Waffe.feuert = false -- kein Rückstoß vom vorigen Schießen im Bild
		Waffe.zielt = true
		M.lauf(0.1)
		local mitten = Waffe.adsT
		M.lauf(0.9)
		-- Trifft gerade ein Bot die Testfigur, zuckt die Waffe kurz (das soll sie). Darum erst messen, wenn 0,4 s lang niemand getroffen hat
		local hp, ruhig = k.hp, 0
		for _ = 1, 100 do
			if ruhig >= 0.4 then break end
			M.lauf(0.05)
			ruhig = if k.hp < hp then 0 else ruhig + 0.05
			hp = k.hp
		end
		local griff: any = Waffe.modell and Waffe.modell.PrimaryPart
		local za: any = griff and griff:FindFirstChild("Ziel")
		pruefe("Zielen: Übergang ist weich (nach 0,1 s noch nicht oben, nach 1 s ganz oben)", mitten > 0 and mitten < 0.95 and Waffe.adsT == 1, mitten .. " → " .. Waffe.adsT)
		pruefe("Zielen: Waffe hat einen Anhang „Ziel“ (Rotpunkt)", za ~= nil and za:GetAttribute("Art") == 1)
		if za then
			local zw = griff.CFrame * za.Position
			local d = zw - cam.CFrame.Position
			local seit, hoch, vor = d:Dot(cam.CFrame.RightVector), d:Dot(cam.CFrame.UpVector), d:Dot(cam.CFrame.LookVector)
			pruefe("Zielen: Visierpunkt liegt genau in der Bildmitte (Abweichung unter 5 cm, Rückstoß und Wackeln bleiben erlaubt)", math.abs(seit) < 0.05 and math.abs(hoch) < 0.05 and vor > 0.8 and vor < 1.6, string.format("%.3f / %.3f / %.2f", seit, hoch, vor))
		end
		pruefe("Zielen: Gewehr zoomt (Sichtfeld unter 60)", cam.FieldOfView < 60, cam.FieldOfView)
		Waffe.zielt = false
		M.lauf(0.9)
		pruefe("Zielen: loslassen bringt die Waffe zurück an die Hüfte", Waffe.adsT == 0 and cam.FieldOfView > 65, Waffe.adsT .. " / " .. cam.FieldOfView)
		pruefe("Fadenkreuz: im Match wieder da", Gui.kreuz.Visible == true)
		-- Aufsatz Zielfernrohr: vergrößert auch auf dem Sturmgewehr (45 Grad statt 52), danach wieder wie vorher
		Kampf.waffeSetzen(k, ak, { 3, 0, 0, 0 })
		M.lauf(0.3)
		Waffe.zielt = true
		M.lauf(1.2)
		local mitFernrohr = cam.FieldOfView
		Waffe.zielt = false
		Kampf.waffeSetzen(k, ak)
		M.lauf(0.9)
		pruefe("Zielen: Das Zielfernrohr aus dem Arsenal vergrößert auf 45 Grad, ohne Aufsatz ist alles wie vorher", math.abs(mitFernrohr - 45) < 1 and Waffe.w.zoom == nil and cam.FieldOfView > 65, string.format("%.1f, danach %.1f", mitFernrohr, cam.FieldOfView))
		-- Verstecken (Menü, Zielfernrohr): Die Waffe bleibt in der Kamera hängen und wird nur weit weg geparkt; beim Zeigen steht sie wieder vor der Kamera
		griff = Waffe.modell and Waffe.modell.PrimaryPart -- der Wechsel des Aufsatzes hat die Waffe neu gebaut
		if griff then
			Waffe.bild(0.016, true, false)
			local weg = (griff.Position - cam.CFrame.Position).Magnitude
			local haengt = Waffe.modell.Parent == cam
			Waffe.bild(0.016, true, true)
			local da = (griff.Position - cam.CFrame.Position).Magnitude
			pruefe("Waffe verstecken: bleibt eingehängt, steht weit weg (über 5000 Studs) und ist beim Zeigen wieder vor der Kamera (unter 4 Studs)", haengt and weg > 5000 and da < 4, string.format("%.0f / %.2f", weg, da))
		end
	end
	-- 3) Sprinten und Rutschen
	taste(true, nil, M.Enum.KeyCode.LeftShift)
	M.lauf(0.2)
	pruefe("Sprint: Tempo 1,3-fach", math.abs(hum.WalkSpeed - normal * 1.3) < 0.01, hum.WalkSpeed)
	local r = k.wurzel
	feind = lebender() or feind -- der erste Gegner kann inzwischen ausgefallen sein
	local weg = if feind.wurzel then Kampf.wegZu(k, feind.wurzel.Position) else M.Vector3.new(1, 0, 0)
	local t1 = M.jetzt()
	-- Wie ein Spieler um die Ecken lenken (jeden Schritt neu), nicht stur geradeaus: Sonst läuft die Figur gegen eine Mauer,
	-- ist dort zu langsam – und wer nicht wirklich in Fahrt ist, rutscht nicht (so will es die Regel).
	local function lenken()
		if not (feind.lebt and feind.wurzel) then feind = lebender() or feind end
		if feind.wurzel then
			local w = Kampf.wegZu(k, feind.wurzel.Position)
			if M.Vector3.new(w.X, 0, w.Z).Magnitude > 0.5 then weg = w end
		end
		hum:Move(M.Vector3.new(weg.X, 0, weg.Z))
	end
	local function fahrtJetzt(): number
		return M.Vector3.new(r.AssemblyLinearVelocity.X, 0, r.AssemblyLinearVelocity.Z).Magnitude
	end
	M.lauf(0.5, lenken)
	local anlauf = 0
	while fahrtJetzt() < normal * 1.3 * 0.97 and anlauf < 60 do
		M.lauf(0.05, lenken)
		anlauf += 1
	end
	local fahrt = fahrtJetzt()
	taste(true, nil, M.Enum.KeyCode.C)
	M.lauf(0.1, lenken)
	local rutschTempo = hum.WalkSpeed
	M.lauf(0.7, lenken)
	local danach = hum.WalkSpeed
	pruefe("Rutschen: Ducken im Sprint gibt 1,6-faches Tempo", math.abs(rutschTempo - normal * 1.6) < 0.01, rutschTempo .. string.format(" (Fahrt beim Ducken %.1f)", fahrt))
	pruefe("Rutschen: nach 0,6 s vorbei, dann geduckt (0,55-fach)", math.abs(danach - normal * 0.55) < 0.01, danach)
	-- gleich nochmal: 1,15 s Pause, also kein zweites Rutschen
	taste(false, nil, M.Enum.KeyCode.C)
	M.lauf(0.15, lenken)
	taste(true, nil, M.Enum.KeyCode.C)
	M.lauf(0.1, lenken)
	pruefe("Rutschen: Pause von 1,15 s – direkt danach kein zweites Mal", math.abs(hum.WalkSpeed - normal * 0.55) < 0.01, hum.WalkSpeed .. " nach " .. (M.jetzt() - t1) .. " s")
	taste(false, nil, M.Enum.KeyCode.C)
	taste(false, nil, M.Enum.KeyCode.LeftShift)
	hum:Move(M.Vector3.zero)
	M.lauf(0.5)
	fehlerZeigen("Ducken und Rutschen")
	local _ = r

	-- 4) Rückstoß: Bildrütteln nur bei schweren Waffen (rec über 1,4)
	local function schuss(wi: number): (number, number)
		Kampf.waffeSetzen(k, wi)
		k.ammo = k.werte.mag
		k.ladenBis, k.letzterSchuss = 0, 0
		k.hp = 1e6
		M.lauf(2.5, function() k.hp = 1e6 end) -- länger als die Pause zwischen zwei Schüssen der langsamsten Waffe; Bots dürfen ihn dabei nicht erledigen (Saat 1186)
		k.hp = 1e6
		Waffe.ruetteln, Waffe.kick = 0, 0
		zielen()
		hum:Move(M.Vector3.zero)
		local kickMax, ruettelMax = 0, 0
		taste(true, M.Enum.UserInputType.MouseButton1)
		M.lauf(0.25, function()
			kickMax = math.max(kickMax, Waffe.kick)
			ruettelMax = math.max(ruettelMax, Waffe.ruetteln)
		end)
		taste(false, M.Enum.UserInputType.MouseButton1)
		return kickMax, ruettelMax
	end
	local leicht, schwer = nil, nil
	for i, w in D.WAFFEN do
		local rec = R.waffe(i).rec
		if not w.gg and rec <= 1.4 and not leicht then leicht = i end
		if not w.gg and rec > 1.4 and (not schwer or rec > R.waffe(schwer).rec) then schwer = i end
	end
	if leicht and schwer then
		local alt = k.wi
		local kl, rl = schuss(leicht)
		local ks, rs = schuss(schwer)
		pruefe("Rückstoß: leichte Waffe (" .. D.WAFFEN[leicht].n .. ") ruckt, rüttelt das Bild aber nicht", kl > 0 and rl == 0, "Ruck " .. kl .. ", Rütteln " .. rl)
		pruefe("Rückstoß: schwere Waffe (" .. D.WAFFEN[schwer].n .. ") rüttelt das Bild (höchstens 18)", ks > 0 and rs > 0 and rs <= 18, "Ruck " .. ks .. ", Rütteln " .. rs)
		M.lauf(1.2)
		pruefe("Rückstoß: Rütteln klingt in gut 1 s ab", Waffe.ruetteln < 0.2, Waffe.ruetteln)
		Kampf.waffeSetzen(k, alt)
		k.ammo = k.werte.mag
	else
		pruefe("Rückstoß: leichte und schwere Waffe gefunden", false)
	end
	fehlerZeigen("Rückstoß")

	-- 5) Kopfschuss: 1,35-facher Schaden, Meldung, Zahl über dem Gegner
	local function ziel(): any
		if not k.wurzel then return nil end
		for _, f in Kampf.liste do
			-- in Sicht und sicher in Reichweite der Waffe (der Server zählt Treffer nur bis zur Reichweite)
			if f ~= k and f.lebt and f.wurzel and Kampf.feind(k, f) and (f.wurzel.Position - k.wurzel.Position).Magnitude < math.min(40, k.werte.reichweite - 4)
				and Kampf.sicht(k.wurzel.Position + M.Vector3.new(0, 1.5, 0), f.wurzel.Position) then return f end
		end
		return nil
	end
	Kampf.waffeSetzen(k, ak)
	local z, warten = ziel(), 0
	while not z and warten < 120 do
		k.hp = 1e6
		M.lauf(0.5, zielen)
		z = ziel()
		warten += 1
	end
	if z then
		hum:Move(M.Vector3.zero)
		z.schutzBis = 0
		z.hp, z.maxHp = 1e6, 1e6
		Kampf.waffeSetzen(k, ak)
		M.lauf(0.3)
		local abstand = (z.wurzel.Position - k.wurzel.Position).Magnitude
		local zahlen = 0
		local eff = workspace:FindFirstChild("Effekte")
		-- Bewegung der Roboter (Regung.luau) läuft im echten Ablauf mit: Der Gegner im Blick bewegt sich, und bei „kill“ zerfällt er in eigene Teile
		do
			local Regung = geladen["client/Regung"]
			local gerechnet = 0
			M.lauf(0.6, function()
				zielen()
				-- zielen() schaut auf den nächsten Gegner, geprüft wird aber z: Wer hinter der Kamera steht, wird zu Recht nicht bewegt
				if k.wurzel and z.wurzel then cam.CFrame = M.CFrame.lookAt(k.wurzel.Position + M.Vector3.new(0, 1.5, 0), z.wurzel.Position) end
				gerechnet += Regung.gerechnet
			end)
			local fig = z.figur
			local an = fig ~= nil and Regung.von(fig) ~= nil and Regung.von(k.figur) ~= nil
			local motor = fig and fig:FindFirstChild("Kuppel") and fig.Kuppel:FindFirstChild("G_Kopf")
			local brockenVor, wrackVor = 0, #Regung.vorrat
			for _, t in eff:GetChildren() do if t.ClassName == "Part" and t.Name == "Part" then brockenVor += 1 end end
			Netz.holen("Effekt").OnClientEvent:Fire("kill", { pos = z.wurzel.Position, opfer = z.name, taeter = "Niemand", taeterId = -1, opferId = -2, zombie = true, modus = "tdm", of = z.farbe })
			local brocken = 0
			for _, t in eff:GetChildren() do if t.ClassName == "Part" and t.Name == "Part" then brocken += 1 end end
			local fliegt = 0
			for _, w in Regung.vorrat do if not w.frei then fliegt += 1 end end
			pruefe("Regung im Ablauf: Gegner ist angemeldet und bewegt sich, beim Abschuss zerfällt er in eigene Teile statt in lose Brocken", an and gerechnet > 5 and motor ~= nil and motor.Transform ~= nil and fliegt >= 4 and brocken == brockenVor,
				string.format("%d Figuren-Bilder in 0,6 s, %d Teile fliegen (Vorrat vorher %d), Brocken %d → %d, angemeldet %s, Hals %s, gedreht %s", gerechnet, fliegt, wrackVor, brockenVor, brocken,
					tostring(an), tostring(motor ~= nil), tostring(motor ~= nil and motor.Transform ~= nil)))
			z.hp = 1e6
		end
		-- Treffer des Spielers mitschreiben: lag der Treffpunkt unter Kopfhöhe (Mitte + 0,7), und hat der Server ihn trotzdem als Kopfschuss gezählt?
		local tiefTreffer, tiefAlsKopf = 0, 0
		local schadenEcht = Kampf.schaden
		Kampf.schaden = function(opfer: any, betrag: number, von: any, kopf: boolean?, pos: Vector3?, o: any?)
			if von == k and pos and opfer.wurzel and pos.Y < opfer.wurzel.Position.Y + 0.7 then
				tiefTreffer += 1
				if kopf then tiefAlsKopf += 1 end
			end
			return schadenEcht(opfer, betrag, von, kopf, pos, o)
		end
		local function messen(teil: string, dy: number?): (number, boolean)
			M.zielTeil = teil
			zielDy = dy or (if teil == "Head" then 1.4 else 0)
			k.ammo = k.werte.mag
			k.ladenBis, k.letzterSchuss = 0, 0
			M.lauf(0.4)
			Gui.bannerText.Text = ""
			Gui.summeText.Text = ""
			local vor = k.d
			k.hp = 1e6
			cam.CFrame = M.CFrame.lookAt(k.wurzel.Position + M.Vector3.new(0, 1.5, 0), z.wurzel.Position + M.Vector3.new(0, zielDy, 0))
			taste(true, M.Enum.UserInputType.MouseButton1)
			local n = 0
			-- Bei „Kopf“ weiterschießen, bis ein Treffer wirklich als Kopfschuss gezählt wurde (die ersten Schüsse können beim Zielen noch tiefer liegen)
			local brauchtKopf = teil == "Head" and dy == nil
			-- Bei „Kopf behauptet, tief gezielt“ zählt der Treffpunkt, den der Server sieht: Auf große Entfernung streut die Waffe,
			-- ein tief gezielter Schuss kann dann echt in Kopfhöhe landen (das ist ein ehrlicher Kopfschuss). Also so lange schießen,
			-- bis mindestens ein Treffer wirklich unter Kopfhöhe lag, und nur diese Treffer bewerten.
			local brauchtTief = teil == "Head" and dy ~= nil
			tiefTreffer, tiefAlsKopf = 0, 0
			while (k.d == vor or (brauchtKopf and string.sub(Gui.summeText.Text, -1) ~= "!") or (brauchtTief and tiefTreffer == 0)) and n < 400 do
				-- wie im Match: zum nächsten Gegner laufen, bis er nah ist und frei steht, und auf ihn zielen
				for _, f in Kampf.liste do
					if f ~= k and f.lebt and Kampf.feind(k, f) then
						f.schutzBis = 0
						f.hp, f.maxHp = 1e6, 1e6
					end
				end
				k.hp = 1e6
				M.lauf(0.05, zielen)
				n += 1
			end
			local z2 = ziel()
			if z2 then z = z2 end
			abstand = if z.wurzel then (z.wurzel.Position - k.wurzel.Position).Magnitude else abstand
			taste(false, M.Enum.UserInputType.MouseButton1)
			M.lauf(0.1)
			if eff then
				for _, e in eff:GetChildren() do
					local bb = e:FindFirstChildOfClass("BillboardGui")
					if bb and bb.Enabled ~= false then zahlen += 1 end -- unsichtbare liegen im Vorrat und zählen nicht
				end
			end
			-- Kopf erkannt: Meldung oder „!“ an der Summe neben dem Fadenkreuz (die Meldung kann auch von einem Abschuss unter Bots kommen)
			return k.d - vor, string.find(Gui.bannerText.Text, "KOPFSCHUSS", 1, true) ~= nil or string.sub(Gui.summeText.Text, -1) == "!"
		end
		local dRumpf, bRumpf = messen("Rumpf")
		messen("Head", -1) -- Spieler behauptet „Kopf“, zielt aber unter die Körpermitte
		local tiefN, tiefKopf = tiefTreffer, tiefAlsKopf
		local dKopf, bKopf = messen("Head")
		Kampf.schaden = schadenEcht
		M.zielTeil = nil
		zielDy = 0
		local sollR = R.schaden(k.werte, abstand, false, z.werte.kopf, z.werte.ruestung)
		local sollK = R.schaden(k.werte, abstand, true, z.werte.kopf, z.werte.ruestung)
		pruefe("Treffer am Rumpf: Schaden kommt an, keine Kopfschuss-Meldung", dRumpf > 0 and not bRumpf, dRumpf)
		pruefe("Kopfschuss: mehr Schaden als am Rumpf (Regel: " .. string.format("%.1f", sollK) .. " statt " .. string.format("%.1f", sollR) .. ")", dKopf > 0 and sollK > sollR, dKopf)
		pruefe("Kopfschuss: Behauptet der Spieler „Kopf“, trifft aber unterhalb der Körpermitte, zählt der Server keinen Kopfschuss", tiefN > 0 and tiefKopf == 0, tiefN .. " Treffer unter Kopfhöhe, davon als Kopfschuss gezählt: " .. tiefKopf)
		pruefe("Kopfschuss: Meldung „KOPFSCHUSS“ erscheint", bKopf, Gui.bannerText.Text)
		pruefe("Treffer: Summe neben dem Fadenkreuz mit „!“ bei Kopfschuss", string.sub(Gui.summeText.Text, -1) == "!", Gui.summeText.Text)
		pruefe("Treffer: Schadenszahlen schweben über dem Gegner", zahlen > 0, zahlen)
		for _, f in Kampf.liste do
			if f ~= k and not f.zombie and f.maxHp > 1000 then
				f.maxHp = 100
				f.hp = 100
			end
		end
		hum:Move(M.Vector3.zero)
		Kampf.waffeSetzen(k, wAlt)
		k.ammo = k.werte.mag
	else
		pruefe("Kopfschuss: Gegner in Sicht gefunden", false)
	end
	fehlerZeigen("Kopfschuss")

	-- 6) Richtungsanzeige: Treffer von hinten zeigt nach unten (180°), von vorn nach oben (0°)
	k = Kampf.von(ich)
	feind = lebender() or feind
	if k.lebt and feind.lebt then
		k.schutzBis = 0
		k.hp = 1e6
		local auge = k.wurzel.Position + M.Vector3.new(0, 1.5, 0)
		local alt = feind.wurzel.Position
		local function von(dx: number, dz: number): number
			cam.CFrame = M.CFrame.lookAt(auge, auge + M.Vector3.new(0, 0, -10))
			feind.wurzel.Position = k.wurzel.Position + M.Vector3.new(dx, 0, dz)
			Kampf.schaden(k, 5, feind, false)
			return (Gui.woher.Rotation % 360 + 360) % 360 -- sofort ablesen, bevor ein anderer Gegner trifft
		end
		-- Verstärker „Panzer“ und Schildfeld (Team-Deathmatch) fangen Treffer ganz ab, dann zeigt sich zu Recht kein Bogen: hier ohne sie messen
		local zusatz = Kampf.zusatz
		Kampf.zusatz = function() return nil end
		local vorn, hinten, rechts = von(0, -10), von(0, 10), von(10, 0)
		Kampf.zusatz = zusatz
		feind.wurzel.Position = alt
		pruefe("Richtungsanzeige: vorn 0°, rechts 90°, hinten 180°", (vorn < 2 or vorn > 358) and math.abs(rechts - 90) < 2 and math.abs(hinten - 180) < 2, vorn .. " / " .. rechts .. " / " .. hinten)
	end
	k.hp = k.maxHp
	fehlerZeigen("Richtungsanzeige")

	-- 7) Schummel-Schutz: Tempo, Blickrichtung und Garbe prüft der Server nach
	k = Kampf.von(ich)
	local Z = Kampf.SCHUTZ.zaehler
	pruefe("Schummel-Schutz: im bisherigen Ablauf (Laufen, Sprinten, Rutschen, Schießen) kein Fehlalarm", Z.ort == 0 and Z.tempo == 0 and Z.zurueck == 0 and Z.blick == 0 and Z.garbe == 0 and Z.flug == 0,
		Z.tempo .. " Tempo, " .. Z.zurueck .. " zurückgestellt, " .. Z.blick .. " Blick, " .. Z.garbe .. " Garbe, " .. Z.flug .. " Flug, " .. Z.ort .. " Treffer daneben, " .. Z.takt .. " Schüsse vor der Zeit")
	if k.lebt then
		local V3 = M.Vector3
		k.schutzBis = 0
		taste(false, M.Enum.UserInputType.MouseButton1)
		k.hum:Move(V3.zero)
		M.lauf(0.3)
		local function frisch()
			k.hp, k.ammo, k.letzterSchuss, k.stunBis, k.schussSperre = 1e6, 5, 0, 0, 0
		end
		-- Blick: Figur schaut nach -Z
		local auge = k.wurzel.Position + V3.new(0, 1.45, 0)
		cam.CFrame = M.CFrame.lookAt(auge, auge + V3.new(0, 0, -10))
		M.ichSicht()
		local wAlt = k.wi
		local flinte = 1
		for i, wa in D.WAFFEN do
			if wa.d and wa.d.sg == 1 and not wa.gg then flinte = i break end
		end
		Kampf.waffeSetzen(k, flinte)
		-- vor der Eichung (noch keine fünf passenden Schüsse) wird kein Schuss nach hinten verworfen
		k.blickGut = 0
		frisch()
		Schuss:FireServer({ { pos = auge + V3.new(0, 0, 30) } })
		local ungeeicht = Z.blick == 0
		for _ = 1, 5 do
			frisch()
			Schuss:FireServer({ { pos = auge + V3.new(0, 0, -30) } })
		end
		local geeicht = k.blickGut >= 5 and Z.blick == 0
		frisch()
		Schuss:FireServer({ { pos = auge + V3.new(0, 0, 30) } }) -- genau nach hinten: ein einzelner Ausreißer geht durch (schnelle Drehung, Netz)
		local ausreisser = Z.blick
		frisch()
		Schuss:FireServer({ { pos = auge + V3.new(0, 0, 30) } }) -- gleich noch einer: zählt nicht
		local hinten = Z.blick
		frisch()
		Schuss:FireServer({ { pos = auge + V3.new(28, 0, -10) } }) -- schräg nach vorn: erlaubt
		local seitlich = Z.blick
		frisch()
		Schuss:FireServer({ { pos = auge + V3.new(0.5, 0, 1.5) } }) -- direkt am Körper: zu nah zum Urteilen, bleibt erlaubt
		local nah = Z.blick
		pruefe("Schummel-Schutz: Schüsse nach hinten (gegen die Blickrichtung der Figur) zählen nicht – erst nach fünf passenden Schüssen, ein einzelner Ausreißer geht durch, seitlich und ganz nah bleibt erlaubt",
			ungeeicht and geeicht and ausreisser == 0 and hinten == 1 and seitlich == 1 and nah == 1, tostring(ungeeicht) .. " " .. tostring(geeicht) .. " " .. ausreisser .. "/" .. hinten .. "/" .. seitlich .. "/" .. nah)
		-- Garbe: zwei Kugeln einer Schrotladung, die 90° auseinander liegen
		frisch()
		Schuss:FireServer({ { pos = auge + V3.new(0, 0, -30) }, { pos = auge + V3.new(2, 0.5, -30) }, { pos = auge + V3.new(30, 0, -4) } })
		local garbe = Z.garbe
		pruefe("Schummel-Schutz: Kugeln außerhalb des Streukegels der Waffe zählen nicht, die im Kegel schon", garbe == 1 and Z.blick == 1, garbe .. " verworfen")
		Kampf.waffeSetzen(k, wAlt)
		-- Tempo: 167 Studs je Sekunde (zehnmal Lauftempo) – der Server sperrt Schüsse und stellt die Figur zurück
		local start = k.wurzel.Position
		M.lauf(1.5) -- stehen: Guthaben ist voll
		local ohne = Z.tempo
		M.lauf(2.5, function()
			k.hp = 1e6
			if k.wurzel then k.wurzel.Position += V3.new(5, 0, 0) end
		end)
		local gesperrt = k.schussSperre > M.jetzt()
		k.hp, k.ammo, k.letzterSchuss, k.stunBis = 1e6, 5, 0, 0
		local mun = k.ammo
		Schuss:FireServer({ { pos = k.wurzel.Position + V3.new(0, 1.45, -30) } })
		local weit = (k.wurzel.Position - start).Magnitude
		pruefe("Schummel-Schutz: zu schnelle Figur wird zurückgestellt und schießt 1 s lang nicht (im Stehen kein Alarm)",
			-- (steht auf dem Weg ein Haus, stellt ihn schon der Mauer-Schutz zurück)
			ohne == 0 and Z.tempo + Z.mauer >= 3 and Z.zurueck >= 1 and gesperrt and k.ammo == mun and weit < 260,
			Z.tempo .. " Verstöße, " .. Z.mauer .. "-mal in einer Mauer, " .. Z.zurueck .. "-mal zurückgestellt, " .. math.floor(weit) .. " statt 416 Studs weit")
		-- Sprung quer über die Karte (Teleport): sofort zurück
		k.wurzel.Position = start
		k.pruefFigur = nil
		M.lauf(1)
		local zVor = Z.zurueck
		k.wurzel.Position = start + V3.new(0, 0, 300)
		M.lauf(0.3)
		pruefe("Schummel-Schutz: Sprung über 300 Studs wird sofort zurückgenommen", Z.zurueck == zVor + 1 and (k.wurzel.Position - start).Magnitude < 5, math.floor((k.wurzel.Position - start).Magnitude) .. " Studs vom Start")
		k.schussSperre, k.verstoesse = 0, 0
		-- Pause (Klassik: Auswahl zwischen zwei Runden): Die Prüfung ruht, der Sieger der Runde läuft mit seiner Figur weiter.
		-- Danach darf es weder einen Verstoß noch ein Zurückstellen geben.
		k.wurzel.Position = start
		k.pruefFigur = nil
		M.lauf(0.5)
		local tVor, zVor2, lief = Z.tempo, Z.zurueck, Kampf.laeuft
		Kampf.laeuft = false
		M.lauf(3)
		local fern = Karten.startpunkt() -- irgendwo weit weg, aber auf der Karte
		for _ = 1, 200 do
			if (fern - start).Magnitude > 60 then break end
			fern = Karten.startpunkt()
		end
		fern = V3.new(fern.X, start.Y, fern.Z)
		k.wurzel.Position = fern
		Kampf.laeuft = lief
		M.lauf(0.5)
		pruefe("Schummel-Schutz: nach einer Pause (Klassik zwischen den Runden) gilt der Weg aus der Pause nicht als Schummeln", Z.tempo == tVor and Z.zurueck == zVor2 and (k.wurzel.Position - fern).Magnitude < 5 and k.schussSperre <= M.jetzt(),
			(Z.tempo - tVor) .. " Verstöße, " .. (Z.zurueck - zVor2) .. "-mal zurückgestellt, " .. math.floor((k.wurzel.Position - fern).Magnitude) .. " Studs daneben")
		k.wurzel.Position = start
		k.pruefFigur = nil
		M.lauf(0.3)
		k.schussSperre, k.verstoesse = 0, 0
		-- R-2.9: Durch die Wand ins massive Haus (von dort träfe man alle und wäre selbst nicht zu treffen) – sofort zurück, 1 s Schießsperre
		do
			local m = Karten.aktuell
			local haus: any, nah = nil, 1e9
			for _, p in m.parts do
				local mitte = V3.new(p[1] + p[3] / 2 - m.w / 2, start.Y, p[2] + p[4] / 2 - m.h / 2)
				if not p[7] and p[5] == 0 and p[6] > 6 and math.min(p[3], p[4]) > 4 and (mitte - start).Magnitude < nah then haus, nah = mitte, (mitte - start).Magnitude end
			end
			local mVor, zVor3 = Z.mauer, Z.zurueck
			k.wurzel.Position = haus
			M.lauf(0.12)
			local zurueck = (k.wurzel.Position - start).Magnitude
			pruefe("Schummel-Schutz: Wer im festen Mauerwerk steht, ist sofort wieder draußen und schießt 1 s lang nicht", Z.mauer > mVor and zurueck < 1 and k.schussSperre > M.jetzt(), string.format("Haus %.0f Studs weg, danach %.1f Studs vom Start", nah, zurueck))
			-- Die Karte wechselt, und auch die letzte gute Stelle liegt jetzt in einer Wand: niemand wird dort eingemauert, er darf heraus
			k.wurzel.Position, k.gutPos, k.pruefPos, k.gutKarte = haus, haus, haus, nil
			local mVor2 = Z.mauer
			M.lauf(0.4)
			local stille = Z.mauer == mVor2
			k.wurzel.Position, k.pruefPos = start, start
			M.lauf(0.12)
			pruefe("Schummel-Schutz: Liegt nach einem Kartenwechsel auch die letzte gute Stelle in einer Wand, wird niemand eingemauert", stille and Z.mauer == mVor2 and (k.wurzel.Position - start).Magnitude < 1, (Z.mauer - mVor2) .. " Rücksetzungen")
			-- R-3.1: Ohne Kartenwechsel gilt das nicht. Wer sich in der Wand einrichten will (gleich nach dem Aufstellen, oder über den Flug-Schutz,
			-- für den auch der Boden im Haus „Boden“ ist), kommt an eine freie Stelle.
			local function inWand(): boolean return Karten.imMauerwerk(k.wurzel.Position) end
			k.pruefFigur, k.startOrt, k.startZeit = nil, start, M.jetzt()
			k.wurzel.Position = haus
			M.lauf(0.2)
			local gleich = not inWand() and (k.wurzel.Position - start).Magnitude < 1
			k.wurzel.Position, k.gutPos, k.pruefPos, k.gutKarte = haus, haus, haus, Karten.ordner
			M.lauf(0.2)
			local beide = not inWand() and not Karten.imMauerwerk(k.gutPos)
			k.wurzel.Position, k.pruefPos, k.gutPos, k.gutKarte = start, start, start, Karten.ordner
			M.lauf(0.12)
			local fVor = Z.flug
			k.flugFigur, k.flugBoden = k.figur, haus
			for _ = 1, 12 do
				k.wurzel.Position = start + V3.new(0, 40, 0)
				k.flugBoden = if Z.flug == fVor then haus else k.flugBoden
				M.lauf(0.03)
				if Z.flug > fVor then break end
			end
			local geflogen = Z.flug > fVor and not inWand() and not Karten.imMauerwerk(k.gutPos)
			pruefe("Schummel-Schutz: Niemand richtet sich in einer Wand ein – nicht gleich nach dem Aufstellen, nicht mit einer Stelle in der Wand als letzter guter, nicht über den Flug-Schutz", gleich and beide and geflogen, tostring(gleich) .. " " .. tostring(beide) .. " " .. tostring(geflogen))
			k.startOrt = nil
			k.wurzel.Position, k.pruefPos, k.gutPos = start, start, start
			k.pruefFigur, k.flugFigur = nil, nil
			M.lauf(0.3)
			-- Dauertempo: Sprinten und Rutschen im Wechsel (1,46-fach) bleibt frei, das 2-Fache fällt auf. Vorher füllte sich der Vorrat mit dem Höchsttempo: 2,3-fach fiel nie auf
			local function laufen(faktor: number): number
				-- im Kreis mit 5 Studs Radius auf einem freien Platz
				local m2 = Karten.startpunkt()
				for _ = 1, 400 do
					if Karten.frei(m2.X, m2.Z, 7) then break end
					m2 = Karten.startpunkt()
				end
				k.wurzel.Position = V3.new(m2.X + 5, start.Y, m2.Z)
				k.pruefFigur = nil
				k.schussSperre, k.verstoesse = 0, 0
				M.lauf(0.3)
				local t0, z0 = M.jetzt(), Z.tempo
				M.lauf(20, function()
					k.hp = 1e6
					local w = (M.jetzt() - t0) * 16.9 * k.werte.spd * faktor / 5
					if k.wurzel then k.wurzel.Position = V3.new(m2.X + math.cos(w) * 5, start.Y, m2.Z + math.sin(w) * 5) end
				end)
				return Z.tempo - z0
			end
			local ehrlich, schnell = laufen(1.46), laufen(2.3)
			pruefe("Schummel-Schutz: 20 s Sprinten und Rutschen im Wechsel lösen nichts aus, dauerhaft 2,3-faches Tempo schon", ehrlich == 0 and schnell > 0, ehrlich .. " / " .. schnell .. " Verstöße")
			k.wurzel.Position = start
			k.pruefFigur = nil
			M.lauf(0.3)
			k.schussSperre, k.verstoesse = 0, 0
		end
		-- R-2.9: Kopftreffer auf Springende, Augenhöhe, Waffenwechsel mitten im Schuss (Gun Game)
		do
			local ziel: any = nil
			for _ = 1, 40 do -- manchmal sind gerade alle Gegner zerstört (Startwert 1041): auf den nächsten warten
				for _, f in Kampf.liste do
					if f ~= k and f.bot and f.lebt and Kampf.feind(k, f) then ziel = f end
				end
				if ziel then break end
				M.lauf(0.25)
			end
			local schaden0, expl0 = Kampf.schaden, Kampf.explosion
			local rufe, explosionen = {}, 0
			Kampf.schaden = function(z: any, d: number, von: any, kopf: any, ...) table.insert(rufe, { z = z, kopf = kopf }) end
			Kampf.explosion = function() explosionen += 1 end
			local wAlt2 = k.wi
			Kampf.waffeSetzen(k, 1)
			local stelle = k.wurzel.Position + V3.new(0, 0, -10)
			local vorher = ziel.wurzel.Position -- dorthin kommt er danach zurück: Stand der Schütze nah an der Mauer, blieb der Bot sonst dahinter stehen (Startwert 1482)
			local hoehe = k.wurzel.Position.Y
			ziel.stunBis = M.jetzt() + 99
			-- alle Kartenteile zwischen den beiden zählen hier nicht: eigener, leerer Strahl-Ordner
			local ord0, strahl0 = Karten.ordner, Karten.strahlKarte
			local leer = M.Instance.new("Model")
			leer.Parent = M.workspace
			local par = M.RaycastParams.new()
			par.FilterType = M.Enum.RaycastFilterType.Include
			par.FilterDescendantsInstances = { leer }
			Karten.strahlKarte = function() return par end
			local karte0 = M.karte
			M.karte = function() return leer end -- die Wände der Nachbildung kommen so lange nur aus diesem Ordner
			local function schuss(pos: any, teil: any)
				table.clear(rufe)
				k.hp, k.ammo, k.letzterSchuss, k.stunBis, k.schussSperre, k.ladenBis = 1e6, 5, 0, 0, 0, 0
				local a = k.wurzel.Position
				k.wurzel.CFrame = M.CFrame.lookAt(a, V3.new(pos.X, a.Y, pos.Z))
				Schuss:FireServer({ { pos = pos, teil = teil } })
			end
			local kopfTeil = ziel.figur:FindFirstChild("Head")
			-- Der Schütze sah ihn am Boden, für den Server ist er schon 1,6 Studs höher (Sprung)
			ziel.spur, ziel.spurFigur = { { t = M.jetzt() - 0.12, p = stelle }, { t = M.jetzt() - 0.05, p = stelle + V3.new(0, 0.8, 0) } }, ziel.figur
			ziel.wurzel.Position = stelle + V3.new(0, 1.6, 0)
			schuss(stelle + V3.new(0, 1.5, 0), kopfTeil)
			local sprung = rufe[1] and rufe[1].kopf
			-- Gegenprobe: in den Bauch, als „Kopf“ gemeldet
			schuss(stelle + V3.new(0, 0.3, 0), kopfTeil)
			local bauch = rufe[1] and rufe[1].kopf
			pruefe("Kopftreffer: zählt auch bei einem Springenden, den der Server schon höher sieht – ein Bauchtreffer nie", sprung == true and bauch == false, tostring(sprung) .. " / " .. tostring(bauch))
			-- Deckung knapp unter Augenhöhe
			ziel.spur = nil
			ziel.wurzel.Position = stelle
			local kante = M.Instance.new("Part")
			kante.Size = V3.new(4, 4, 0.5)
			kante.CanCollide, kante.CanQuery, kante.Anchored = true, true, true
			local auge = 1.5 + (k.wurzel.Size.Y - 2) / 2
			kante.Position = V3.new(stelle.X, hoehe + (auge + 1.45) / 2 - 0.02 - 2, stelle.Z + 5)
			kante.Parent = leer
			schuss(V3.new(stelle.X, hoehe + auge, stelle.Z), kopfTeil)
			local ueber = #rufe
			kante.Parent = nil
			kante.Position += V3.new(0, 0.6, 0)
			kante.Parent = leer
			schuss(V3.new(stelle.X, hoehe + auge, stelle.Z), kopfTeil)
			pruefe("Augenhöhe: Ein Schuss knapp über die Deckung zählt wie auf dem Bildschirm, einer durch die Deckung nicht", ueber == 1 and #rufe == 0, ueber .. " / " .. #rufe .. string.format(" (Auge %.2f über der Mitte)", auge))
			-- R-3.1: Dünne Wand (1 Stud): Ein Treffpunkt auf der anderen Seite zählt nicht, obwohl er nur 1,2 Studs hinter ihrer Vorderseite liegt
			local function wandHin(gr: any, pos: any) -- (die Nachbildung merkt sich Wände beim Einhängen)
				kante.Parent = nil
				kante.Size, kante.Position = gr, pos
				kante.Parent = leer
			end
			wandHin(V3.new(8, 12, 1), V3.new(stelle.X, hoehe, stelle.Z + 1.7))
			ziel.wurzel.Position = stelle
			schuss(stelle + V3.new(0, 0, 1), ziel.figur:FindFirstChild("Torso") or kopfTeil)
			local durch = #rufe
			schuss(stelle + V3.new(0, 0, 2.1), ziel.figur:FindFirstChild("Torso") or kopfTeil) -- 0,1 Studs tief in der Wand: Von dort träfe ein Strahl die Wand nicht mehr
			durch += #rufe
			-- Ehrlicher Treffer: Der Gegner stand eben noch frei, jetzt ist er 4 Studs weiter hinter der Deckung
			wandHin(V3.new(1, 12, 6), V3.new(stelle.X + 2, hoehe, stelle.Z))
			ziel.spur, ziel.spurFigur = { { t = M.jetzt() - 0.2, p = stelle }, { t = M.jetzt() - 0.02, p = stelle + V3.new(3.6, 0, 0) } }, ziel.figur
			ziel.wurzel.Position = stelle + V3.new(4, 0, 0)
			schuss(stelle + V3.new(0, 0, 0.6), ziel.figur:FindFirstChild("Torso") or kopfTeil)
			local ehrlich2 = #rufe
			-- Gegenprobe: Dieselbe Deckung, aber er war nie davor
			ziel.spur = { { t = M.jetzt() - 0.2, p = stelle + V3.new(4, 0, 0) } }
			schuss(stelle + V3.new(1, 0, 0.6), ziel.figur:FindFirstChild("Torso") or kopfTeil)
			pruefe("Treffer: Durch eine dünne Wand zählt keiner; wer eben noch frei stand und jetzt hinter der Deckung ist, wird getroffen, wer nie davor war, nicht",
				durch == 0 and ehrlich2 == 1 and #rufe == 0, durch .. " / " .. ehrlich2 .. " / " .. #rufe)
			ziel.spur = nil
			ziel.wurzel.Position = stelle
			kante:Destroy()
			-- Gun Game: Nach dem Abschuss hält man schon die Panzerfaust – der Schuss war aber noch mit der alten Waffe
			Kampf.schaden = function() Kampf.waffeSetzen(k, 10) end
			schuss(stelle, ziel.figur:FindFirstChild("Torso") or kopfTeil)
			local gewechselt = k.wi == 10
			pruefe("Gun Game: Der Waffenwechsel nach dem Abschuss löst keine Explosion der neuen Waffe aus", gewechselt and explosionen == 0, tostring(gewechselt) .. ", " .. explosionen .. " Explosionen")
			Kampf.schaden, Kampf.explosion = schaden0, expl0
			Karten.strahlKarte, M.karte = strahl0, karte0
			leer:Destroy()
			ziel.wurzel.Position = vorher
			ziel.stunBis = 0
			Kampf.waffeSetzen(k, wAlt2)
		end
		k.pruefFigur = nil
		M.lauf(0.3)
		k.schussSperre, k.verstoesse, k.blickFehlZeit = 0, 0, nil
		k.hp = k.maxHp
		k.ammo = k.werte.mag
	end
	SCHUTZ_NACH = { Z.tempo, Z.zurueck, Z.blick, Z.garbe, Z.flug }
	-- Ab hier wäre jeder Alarm ein Fehlalarm: gleich festhalten, wo, wann und nach welcher Prüfung (derselbe Startwert spielt nicht immer genau denselben Lauf ab)
	SCHUTZ_ALARME = ""
	Kampf.SCHUTZ.zaehler = setmetatable({}, { __index = Z, __newindex = function(_: any, art: any, wert: any)
		Z[art] = wert
		if art == "takt" or #SCHUTZ_ALARME > 3000 then return end
		local k: any = Kampf.von(ich)
		local function ort(p: any): string return if p then string.format("(%.1f %.1f %.1f)", p.X, p.Y, p.Z) else "–" end
		SCHUTZ_ALARME ..= "\n      " .. art .. " bei " .. string.format("%.2f", M.jetzt()) .. " s nach „" .. string.sub(tostring(LETZTE_PRUEFUNG), 1, 60) .. "“, Spielart " .. tostring(Kampf.modus)
			.. (if k and k.wurzel then ", Stelle " .. ort(k.wurzel.Position) .. ", gut " .. ort(k.gutPos) .. ", Boden " .. ort(k.flugBoden) .. ", aufgestellt " .. ort(k.startOrt) .. string.format(" vor %.2f s", M.jetzt() - (k.startZeit or 0)) else "")
			.. " | " .. string.gsub(debug.traceback(), "%s+", " ")
	end }) :: any
	fehlerZeigen("Schummel-Schutz")
end
-- Team-Punkte bleiben am Team, Untätige warten in der Lobby (im Team-Deathmatch, zu Beginn)
local function teamUndUntaetige()
	local Sp = game:GetService("Players")
	M.lauf(1.1)
	local dritter = M.spieler("Dritter", 1030)
	Sp.PlayerAdded:Fire(dritter)
	M.lauf(1.1)
	local d = Kampf.von(dritter)
	if not d then
		pruefe("Team-Deathmatch: dritter Spieler steigt ein", false)
		return
	end
	local team = d.team
	local function ruhe(sek: number) -- solange zerstört niemand jemanden (wer schießt, verlöre seinen Schutz sonst)
		M.lauf(sek, function()
			for _, f in Kampf.liste do f.schutzBis, f.hp = M.jetzt() + 1, f.maxHp end
		end)
	end
	ruhe(0.1)
	d.k = 4
	ruhe(1.1)
	local vorher = standLetzt.teams[team + 1]
	Sp.PlayerRemoving:Fire(dritter)
	dritter.Parent = nil
	ruhe(1.1)
	pruefe("Team-Deathmatch: Geht ein Spieler, bleiben seine Abschüsse beim Team", vorher >= 4 and standLetzt.teams[team + 1] == vorher, vorher .. " → " .. standLetzt.teams[team + 1])
	-- R-2.9: Acht Menschen, dann gehen drei aus demselben Team: Bots gleichen aus. Vorher spielten 4 gegen 2, denn aufgefüllt wurde nur bis 6 Kämpfer
	do
		local gaeste = {}
		for i = 1, 6 do
			local g = M.spieler("Gast" .. i, 1040 + i)
			Sp.PlayerAdded:Fire(g)
			table.insert(gaeste, g)
		end
		ruhe(1.1)
		local function zaehlen(): (number, number, number, number)
			local m0, m1, a0, a1 = 0, 0, 0, 0
			for _, f in Kampf.liste do
				if f.team == 0 then a0 += 1 else a1 += 1 end
				if f.spieler then
					if f.team == 0 then m0 += 1 else m1 += 1 end
				end
			end
			return m0, m1, a0, a1
		end
		local m0, m1, a0, a1 = zaehlen()
		local voll = m0 == 4 and m1 == 4 and a0 == 5 and a1 == 5 -- dazu in jedem Team ein Bot: Alle acht sind unter Level 5
		local weg = 0
		for _, g in gaeste do
			local f = Kampf.von(g)
			if f and f.team == 0 and weg < 3 then
				weg += 1
				Sp.PlayerRemoving:Fire(g)
				g.Parent = nil
			end
		end
		ruhe(1.1)
		local n0, n1, b0, b1 = zaehlen()
		pruefe("Teams: Acht Menschen verteilen sich 4 gegen 4; gehen drei aus einem Team, füllen Bots es wieder auf", voll and weg == 3 and n0 == 1 and n1 == 4 and b0 == 4 and b1 == 4,
			string.format("%d:%d Menschen, %d:%d Kämpfer → %d:%d Menschen, %d:%d Kämpfer", m0, m1, a0, a1, n0, n1, b0, b1))
		for _, g in gaeste do
			if g.Parent then
				Sp.PlayerRemoving:Fire(g)
				g.Parent = nil
			end
		end
		ruhe(1.1)
	end
	-- Untätig: Der Gast tut 2 Minuten nichts (die Zeit davor wird vorgestellt)
	GAST_STILL = true
	-- Punkte aus der Sendezone zählen hier nicht mit: Sie öffnet auch in diesen zehn Sekunden, und ein stehender Bot kann darin stehen
	-- Die Anzeige kommt bis zu 1 s nach den Zonenpunkten an: So lange ist die Differenz zu klein, nie zu groß. Darum zählt der größte Wert aus 1,25 s.
	-- (Startwert 1493, 29.12.: Der Ausgangswert fiel genau in diese Lücke, 21 statt 22, und die Prüfung war grundlos rot.)
	-- Belegt mit Startwert 1513 (Zone 0 → 1, Anzeige hinkte einmal nach); möglich wäre auch ein Abschuss trotz „ruhe“. Darum stehen ausgeteilter Schaden und Zonenpunkte seit dem Ausgangswert mit im Text.
	local luecken = 0
	local function spur(): (number, number)
		local tode, lage = 0, req(sv:FindFirstChild("Tdmmehr")).lage()
		for _, f in Kampf.liste do tode += f.d end
		return tode, if lage then lage.zonenpunkte[1] + lage.zonenpunkte[2] else 0
	end
	local function punkte(): number
		local viel, wenig = -1, math.huge
		for _ = 1, 6 do
			local lage = req(sv:FindFirstChild("Tdmmehr")).lage()
			local n = standLetzt.teams[1] + standLetzt.teams[2] - (if lage then lage.zonenpunkte[1] + lage.zonenpunkte[2] else 0)
			viel, wenig = math.max(viel, n), math.min(wenig, n)
			ruhe(0.25)
		end
		if wenig < viel then luecken += 1 end
		return viel
	end
	local g = Kampf.von(zweiter)
	g.k, g.d = 3, 250
	ruhe(1.1)
	local gt, anzahl = g.team, #Kampf.liste
	local summe = punkte()
	local tode0, zone0 = spur()
	g.stillSek = 118.5
	ruhe(0.6)
	local nochDa = Kampf.von(zweiter) == g
	ruhe(3)
	local bots = 0
	for _, f in Kampf.liste do
		if f.bot then bots += 1 end
	end
	local danach = punkte()
	local tode1, zone1 = spur() -- der Gast bringt 250 Schaden mit, sein Bot keine
	pruefe("Untätig: Nach 2 Minuten ohne Regung wartet der Spieler in der Lobby, ein Bot übernimmt, die Punkte bleiben, kein Kick",
		nochDa and Kampf.von(zweiter) == nil and LobbyM.da() and LobbyM.hat(zweiter) and zweiter.Parent ~= nil and #Kampf.liste == anzahl and bots == 5 and danach == summe,
		#Kampf.liste .. " Kämpfer (vorher " .. anzahl .. "), " .. bots .. " Bots, Punkte " .. summe .. " → " .. danach .. ", Anzeige hinkte " .. luecken .. "-mal nach, Schaden " .. tode0 - 250 .. " → " .. tode1 .. ", Zone " .. zone0 .. " → " .. zone1)
	ruhe(5)
	local bleibt = Kampf.von(zweiter) == nil
	local w = zweiter.Character.PrimaryPart
	w.CFrame = w.CFrame + M.Vector3.new(2.5, 0, 0)
	ruhe(1.5)
	danach = punkte()
	local neu = Kampf.von(zweiter)
	pruefe("Untätig: Sobald er sich in der Lobby bewegt, spielt er mit seinem alten Stand weiter; die Halle verschwindet, Punkte zählen nicht doppelt",
		bleibt and neu ~= nil and neu.lebt and neu.team == gt and neu.k == 3 and neu.d == 250 and not LobbyM.hat(zweiter) and not LobbyM.da() and #Kampf.liste == anzahl and danach == summe,
		(if neu then neu.k .. " Abschüsse, Team " .. tostring(neu.team) .. " (vorher " .. tostring(gt) .. ")" else "nicht im Match") .. ", Punkte " .. danach)
	-- Untätig in der Lobby und dann gehen: Das Erspielte wird genau einmal gutgeschrieben (hier nur mitgezählt, nicht gebucht)
	if neu then
		neu.k, neu.stillSek = 3, 121
		ruhe(2)
		local weg = Kampf.von(zweiter) == nil
		local echt, rufe = Spielstand.abrechnen, {}
		Spielstand.abrechnen = function(sp: any, e: any) table.insert(rufe, { sp = sp, k = e.k, sieg = e.sieg, t = e.t }) return nil end
		Spielstand.vorGehen(zweiter)
		Spielstand.vorGehen(zweiter)
		Spielstand.abrechnen = echt
		pruefe("Untätig: Wer aus der Lobby heraus geht, bekommt das Erspielte noch – genau einmal, ohne Sieg", weg and #rufe == 1 and rufe[1].sp == zweiter and rufe[1].k == 3 and rufe[1].sieg == false and rufe[1].t > 0, #rufe .. " Gutschriften")
		local w2 = zweiter.Character.PrimaryPart
		w2.CFrame = w2.CFrame + M.Vector3.new(2.5, 0, 0)
		ruhe(1.5)
	end
	-- Absturz oder „Reset“: Wer zuletzt getroffen hat, bekommt den Abschuss; ohne Treffer zählt er für niemanden
	do
		local a, b = Kampf.von(ich), nil
		for _, f in Kampf.liste do
			if a and f.lebt and Kampf.feind(a, f) then b = f end
		end
		if a and b then
			local v0 = a.k
			b.helfer = { [a] = M.jetzt() - 7 }
			b.wurzel.CFrame = M.CFrame.new(0, -60, 0)
			M.lauf(0.3)
			local zuAlt = a.k == v0 and not b.lebt
			M.lauf(4.5)
			local lebtWieder = b.lebt
			b.helfer = { [a] = M.jetzt() - 1 }
			b.wurzel.CFrame = M.CFrame.new(0, -60, 0)
			M.lauf(0.3)
			pruefe("Absturz oder Reset: Der letzte Treffer (höchstens 6 s her) bekommt den Abschuss, ein älterer nicht", zuAlt and lebtWieder and a.k == v0 + 1, v0 .. " → " .. a.k)
		else
			pruefe("Absturz oder Reset: Gegner gefunden", false)
		end
	end
	GAST_STILL = false
	extra.tdm = true
	fehlerZeigen("Team-Punkte und Untätige")
end

-- Festhängen: Läufer (Bot oder Zombie), die laufen wollen, aber sich 4 s lang kaum vom Fleck bewegen. Nachgesehen wird in jedem Bild
-- (festBild). Bis 23.12. nur alle 2 s: Dann zählte auch, wer zwischen zwei Blicken gekämpft hatte oder gefallen und an fast derselben
-- Stelle wieder aufgestellt worden war (im Raketenkrieg gibt es je Basis nur drei Startpunkte).
local festMerk: { [any]: any } = {}
local festFaelle, laufSekunden = 0, 0
local stehMerk: { [any]: any } = {}
local stehFaelle = 0
local wacheImBlock, wacheGesehen, wacheStand = 0, 0, 0
local wacheMerk: { [any]: any } = {}
local FEST_ZEIGEN = true
-- Will er laufen? Nicht mitzählen: Bots im Gefecht (weichen absichtlich auf der Stelle aus) und Zombies, die schon am Ziel stehen
local function willLaufen(f: any): boolean
	local l = f.hum._p._lauf
	if not l or l.X * l.X + l.Z * l.Z <= 0.01 or (f.bot and f.ki.ziel) then return false end
	for _, g in Kampf.liste do
		if g ~= f and g.lebt and g.wurzel and Kampf.feind(f, g) and (g.wurzel.Position - f.wurzel.Position).Magnitude < 6 then return false end
	end
	return true
end
local function festBild()
	local jetzt = M.jetzt()
	for _, f in Kampf.liste do
		if (f.bot or f.zombie) and f.lebt and f.wurzel and f.hum then
			local m = festMerk[f]
			local will = willLaufen(f)
			-- neues Leben (andere Figur) oder eine Lücke seit dem letzten Blick: von vorn
			if m and (m.figur ~= f.figur or jetzt - m.zuletzt > 0.1) then m = nil end
			if m and will then laufSekunden += jetzt - m.zuletzt end
			if not m or not will or (f.wurzel.Position - m.pos).Magnitude > 2.5 then
				festMerk[f] = { pos = f.wurzel.Position, seit = jetzt, gezaehlt = false, figur = f.figur, zuletzt = jetzt }
			else
				m.zuletzt = jetzt
				if jetzt - m.seit > 4 and not m.gezaehlt then
					m.gezaehlt = true
					festFaelle += 1
					if FEST_ZEIGEN then
						local l, wp = f.hum._p._lauf, f.ki.wp
						print("      fest:", if f.zombie then "Zombie" else "Bot", standLetzt.modus, standLetzt.karte, "bei", math.floor(f.wurzel.Position.X), math.floor(f.wurzel.Position.Z),
							"lauf", l.X, l.Z, "wp", wp and math.floor(wp.X), wp and math.floor(wp.Z), "blockiert", M.blockiert(f.wurzel.Position.X, f.wurzel.Position.Z), "geradeFrei", wp and Karten.geradeFrei(f.wurzel.Position, wp))
						-- die Blöcke rund um die Stelle (damit sich die Ursache ohne zweiten Lauf finden lässt)
						local P0 = f.wurzel.Position
						local nah = {}
						for _, w in M.waende() do
							if w.fest and P0.X > w.x0 - 3 and P0.X < w.x1 + 3 and P0.Z > w.z0 - 3 and P0.Z < w.z1 + 3 and w.y1 > 0.3 and w.y0 < 8 then
								table.insert(nah, string.format("%s[x %.1f..%.1f z %.1f..%.1f y %.1f..%.1f]", tostring(w.i.Name), w.x0, w.x1, w.z0, w.z1, w.y0, w.y1))
							end
						end
						if FEST_SPUR then
							-- Spur: die nächsten 1,5 s Ort, Laufrichtung und Wegpunkt (zeigt Hin-und-her-Laufen)
							M.task.spawn(function()
								for _ = 1, 12 do
									M.task.wait(0.12)
									if not (f.lebt and f.wurzel) then break end
									local q, ll, w2 = f.wurzel.Position, f.hum._p._lauf, f.ki.wp
									print(string.format("          Spur %.2f / %.2f   lauf %.2f / %.2f   wp %s   Ziel %s", q.X, q.Z, ll.X, ll.Z, if w2 then string.format("%.0f / %.0f", w2.X, w2.Z) else "-", tostring(f.ki.ziel ~= nil)))
								end
							end)
						end
						local probe = M.schritt(P0, l.X * 0.39, l.Z * 0.39, false)
						print(string.format("        genau %.2f / %.2f / %.2f, Tempo %.0f, Seite %s, Leben %.0f, Kampf läuft %s, Schritt ginge %.2f weit, Größe %.2f, Blöcke: %s", P0.X, P0.Y, P0.Z, f.hum.WalkSpeed, tostring(f.ki.seite),
							f.hum.Health, tostring(Kampf.laeuft), (probe - P0).Magnitude, tonumber(f.werte and f.werte.groesse) or 1, table.concat(nah, " ")))
					end
				end
			end
		end
	end
end
local function festPruefen()
	for _, f in Kampf.liste do
		if (f.bot or f.zombie) and f.lebt and f.wurzel and f.hum then
			local will = willLaufen(f)
			-- Raketenkrieg: Der Wachpunkt eines Verteidigers liegt immer auf freiem Boden (sonst bleibt er davor für immer stehen)
			-- (gezählt wird nur, wer gerade wirklich zu seinem Wachpunkt unterwegs ist – nicht, wer kämpft, Schrott holt oder einkauft)
			if f.bot and f.rk and f.rk.rolle == "def" and f.rk.wp and Kampf.laeuft and not f.ki.ziel and f.ki.wp == f.rk.wp then
				wacheGesehen += 1
				-- (Wird gerade auf dem Punkt gebaut, darf er einen Augenblick lang verbaut sein: Es zählt erst, wenn derselbe Punkt beim nächsten Nachsehen noch gilt.)
				local e = Karten.endpunkt(f.rk.wp)
				-- (Steht er schon genau dort, ist es kein Weg mehr: Brennt die Basis, wartet er, wo er ist, auch dicht an einer Wand.)
				local da = M.Vector3.new(f.wurzel.Position.X - f.rk.wp.X, 0, f.wurzel.Position.Z - f.rk.wp.Z).Magnitude < 0.5
				if not da and (not e or M.Vector3.new(e.X - f.rk.wp.X, 0, e.Z - f.rk.wp.Z).Magnitude > 1.2) then
					if wacheMerk[f] == f.rk.wp then
						wacheImBlock += 1
						print(string.format("      Wachpunkt im Hindernis: Bot bei %.1f / %.1f, Punkt %.1f / %.1f", f.wurzel.Position.X, f.wurzel.Position.Z, f.rk.wp.X, f.rk.wp.Z))
					end
					wacheMerk[f] = f.rk.wp
				else
					wacheMerk[f] = nil
				end
				if not will then wacheStand += 1 end
			else
				wacheMerk[f] = nil
			end
			-- Stehen ohne Grund: ein Bot ohne Gegner im Blick, der nicht schießt und nicht betäubt ist, bleibt stehen, obwohl sein Wegpunkt
			-- noch mehr als 4 Studs entfernt ist (z. B. „am Ziel“ gemeldet, obwohl erst der nächste Abzweig erreicht war)
			if f.bot and Kampf.laeuft then
				local wp = f.ki.wp
				local steht = not will and not f.ki.ziel and wp ~= nil and M.Vector3.new(wp.X - f.wurzel.Position.X, 0, wp.Z - f.wurzel.Position.Z).Magnitude > 4
					and M.jetzt() - (f.letzterSchuss or 0) > 3 and M.jetzt() > (f.stunBis or 0) and M.jetzt() > (f.schutzBis or 0)
				local sm = stehMerk[f]
				if not steht or not sm or (f.wurzel.Position - sm.pos).Magnitude > 0.3 then
					stehMerk[f] = { pos = f.wurzel.Position, seit = M.jetzt(), gezaehlt = false }
				elseif M.jetzt() - sm.seit > 4 and not sm.gezaehlt then
					sm.gezaehlt = true
					stehFaelle += 1
					if FEST_ZEIGEN then
						print(string.format("      steht: Bot %s %s bei %.1f / %.1f, Wegpunkt %.0f / %.0f (%.1f Studs weg), geradeFrei %s", tostring(standLetzt.modus), tostring(standLetzt.karte),
							f.wurzel.Position.X, f.wurzel.Position.Z, wp.X, wp.Z, (wp - f.wurzel.Position).Magnitude, tostring(Karten.geradeFrei(f.wurzel.Position, wp))))
					end
				end
			end
		end
	end
end

-- Boss: die ersten neun Wellen im Schnelldurchlauf, dann Welle 10 mit dem Schrottkönig
local function bossWelle()
	local function zaeh()
		for _, f in Kampf.liste do
			if f.spieler and f.lebt then f.hp = 1e6 end
		end
	end
	local boss, hoechstens = nil, 0
	while not boss and hoechstens < 320 and standLetzt.phase == "spiel" do
		M.lauf(0.5, zaeh)
		for _, f in Kampf.liste do if f.spieler then Netz.holen("Aktion").OnServerEvent:Fire(f.spieler, "zmBereit") end end
		hoechstens += 0.5
		for _, f in table.clone(Kampf.liste) do
			if f.art == "koenig" then boss = f elseif f.zombie and f.lebt then Kampf.tot(f, nil, false) end
		end
	end
	if not boss then
		pruefe("Boss: kommt mit Welle 10", false, "Welle " .. tostring(standLetzt.runde))
		return
	end
	M.lauf(1.1, zaeh) -- bis der Stand der neuen Welle da ist
	local welle = standLetzt.runde
	boss.hp, boss.maxHp = 1e5, 1e5
	local warnungen, balken = 0, false
	local zu = Netz.holen("Effekt").OnClientEvent:Connect(function(art) if art == "bossflaeche" then warnungen += 1 end end)
	M.lauf(25, function()
		zaeh()
		zielen()
		festBild()
		festPruefen()
		local g = ich.PlayerGui:FindFirstChild("Boss")
		if g and g.Enabled then balken = true end
	end)
	zu.Disconnect()
	local st, attr = standLetzt.boss, workspace:GetAttribute("BossLeben")
	englischSehen("Boss-Welle")
	pruefe("Boss: kommt mit Welle 10, Balken oben und Angaben für die Anzeige stimmen, er stampft oder springt", welle == 10 and balken and st ~= nil and st.name == "Schrottkönig" and st.max == 1e5 and st.leben <= st.max and attr ~= nil and warnungen >= 1,
		"Welle " .. welle .. ", " .. warnungen .. " Warnflächen, Leben " .. tostring(st and st.leben) .. " / " .. tostring(st and st.max))
	local a, b = Kampf.von(ich), Kampf.von(zweiter)
	local pa, pb = a.punkte, b.punkte
	Kampf.tot(boss, nil, false)
	M.lauf(1.2)
	pruefe("Boss: besiegt gibt jedem 1.000 Punkte, der Balken verschwindet", a.punkte - pa >= 1000 and b.punkte - pb >= 1000 and workspace:GetAttribute("BossLeben") == nil and not ich.PlayerGui:FindFirstChild("Boss").Enabled and standLetzt.boss == nil,
		"+" .. (a.punkte - pa) .. " und +" .. (b.punkte - pb))
	for _, f in Kampf.liste do
		if f.spieler and f.lebt then f.hp = f.maxHp end -- ab hier sind die Spieler wieder verwundbar
	end
	extra.boss = true
	fehlerZeigen("Boss")
end
for _ = 1, 20 do
	local offen = 0
	for _, m in { "dm", "tdm", "gg", "bz", "kl", "rk", "zm" } do
		if not gespielt[m] then offen += 1 end
	end
	if offen == 0 then break end
	matches += 1
	-- warten bis Pause, dann für die gewünschte Spielart stimmen (falls sie zur Wahl steht)
	local sicher = 0
	while standLetzt.phase ~= "pause" and sicher < 400 do
		M.lauf(1)
		sicher += 1
	end
	-- für eine Spielart stimmen, die noch nicht dran war (alle sieben stehen immer zur Wahl)
	local nr = nil
	for i, w in standLetzt.wahl do
		if not gespielt[w.modus] then nr = i end
	end
	pruefe("Abstimmung zeigt Spielart und Karte", standLetzt.wahl[1].modus ~= nil and standLetzt.wahl[1].karte ~= nil)
	if nr then
		Aktion:FireServer("stimme", nr)
	end
	sicher = 0
	workspace.CurrentCamera.CFrame = M.CFrame.lookAt(M.Vector3.new(4000, 14, 9), M.Vector3.new(4000, 2, 0)) -- in der Halle schaut man schräg nach unten
	while standLetzt.phase ~= "spiel" and sicher < 60 do
		M.lauf(1)
		sicher += 1
	end
	fehlerZeigen("Match-Start")
	local echt = standLetzt.modus
	gespielt[echt] = true
	local k = Kampf.von(ich)
	do
		-- Umfallen, Klettern, Schwimmen …: Der Server schaltet es beim Bauen ab (1-mal), das gilt aber nicht auf dem Rechner des Spielers. Er muss es selbst tun (2-mal).
		M.lauf(0.1)
		local h: any = ich.Character and ich.Character:FindFirstChildOfClass("Humanoid")
		local z, oft, an = 0, 99, false
		for _, e in (h and rawget(h, "_zust") or {}) do
			z += 1
			oft = math.min(oft, e.n)
			if e.an then an = true end
		end
		if matches == 1 or oft < 2 then
			pruefe("Die eigene Figur kann nicht umfallen, klettern oder schwimmen (vom eigenen Rechner abgeschaltet)", z == 6 and oft >= 2 and not an, z .. " Zustände, " .. oft .. "-mal eingestellt")
		end
	end
	pruefe("Match läuft (" .. tostring(echt) .. "), Spieler hat einen Roboter", standLetzt.phase == "spiel" and k ~= nil and ich.Character ~= nil, #Kampf.liste .. " Kämpfer")
	pruefe("Lobby: mit Matchstart abgebaut (Halle weg, Spieler nicht mehr dort)", not LobbyM.da() and not LobbyM.hat(ich) and not LobbyM.hat(zweiter))
	M.lauf(0.3)
	pruefe("Match: wieder Sicht aus den Augen (Kamera sitzt im Kopf, Mausrad ohne Wirkung)",
		ich.CameraMode == M.Enum.CameraMode.LockFirstPerson and ich.CameraMinZoomDistance == 0.5 and ich.CameraMaxZoomDistance == 0.5, tostring(ich.CameraMode))
	do -- Einstieg: Blick waagerecht und ins Freie, nicht auf den Boden oder an eine Wand
		local cam, karte = workspace.CurrentCamera, workspace:FindFirstChild("Karte")
		local v = cam.CFrame.LookVector
		local par = { FilterType = M.Enum.RaycastFilterType.Include, FilterDescendantsInstances = { karte } }
		local function frei(r: any): number
			local t = workspace:Raycast(ich.Character.PrimaryPart.Position + M.Vector3.new(0, 1.5, 0), r * 80, par)
			return if t then t.Distance else 80
		end
		local meins, bestes = frei(M.Vector3.new(v.X, 0, v.Z).Unit), 0
		for i = 0, 15 do bestes = math.max(bestes, frei(M.Vector3.new(math.cos(i / 8 * math.pi), 0, math.sin(i / 8 * math.pi)))) end
		pruefe("Match: Beim Einstieg schaut man geradeaus ins Freie (nicht auf den Boden, nicht an die Wand)", math.abs(v.Y) < 0.12 and meins >= bestes * 0.3, string.format("Neigung %.2f, frei %.0f von höchstens %.0f Studs", v.Y, meins, bestes))
	end
	-- Dauerfeuer, zwischendurch Zielen, Sprinten, Nachladen, Tafel, Zombie-Laden
	taste(true, M.Enum.UserInputType.MouseButton1)
	local t0, xpVor, matchesVor = M.jetzt(), p.xp, p.st.matches
	if (echt == "dm" or echt == "tdm") and not gefuehlFertig then -- nicht in Blitz (ein Treffer reicht) oder Gun Game (Waffe wechselt)
		gefuehlFertig = true
		taste(false, M.Enum.UserInputType.MouseButton1)
		gefuehl(k)
		taste(true, M.Enum.UserInputType.MouseButton1)
		k = Kampf.von(ich)
	end
	if echt == "bz" then
		taste(false, M.Enum.UserInputType.MouseButton1)
		blitz(k)
		taste(true, M.Enum.UserInputType.MouseButton1)
	end
	if echt == "tdm" then
		taste(false, M.Enum.UserInputType.MouseButton1)
		teamUndUntaetige()
		taste(true, M.Enum.UserInputType.MouseButton1)
		k = Kampf.von(ich)
	end
	if echt == "zm" then
		bossWelle()
		k = Kampf.von(ich)
		t0 = M.jetzt()
	end
	-- Klassik: Runden beobachten
	local kl = { runden = {} :: { any }, karten = {} :: { [string]: boolean }, mehr = 0, wahlen = 0, falschAnzahl = 0, gewaehlt = 0, letzteRunde = 0, lebend = 99, meinePunkte = 0, grossKarte = 0, gleicheKarte = 0, letzteKarte = "", erste = nil :: any, zeitAus = false }
	if echt == "kl" then
		taste(false, M.Enum.UserInputType.MouseButton1)
		klassik(k)
		taste(true, M.Enum.UserInputType.MouseButton1)
		k = Kampf.von(ich)
		t0 = M.jetzt()
	end
	-- Raketenkrieg: erst die Regeln einzeln, dann ein ganzes Match mit Bots beobachten
	local rk = { bauten = { 0, 0 }, grund = { false, false }, min = { 1e9, 1e9 }, fertig = false, erzwungen = false, vorher = nil :: any, n = 0, fall = nil :: any }
	if echt == "rk" then
		taste(false, M.Enum.UserInputType.MouseButton1)
		rk.fertig = raketen(k)
		taste(true, M.Enum.UserInputType.MouseButton1)
		k = Kampf.von(ich)
		t0 = M.jetzt()
	end
	local function rkSehen()
		local RKs = geladen["server/Raketen"]
		-- Die Basen auf dem Bildschirm (im Spiel in jedem Bild; hier reicht jedes vierte, bis ein Kern fällt)
		local BB = geladen["client/Basenbild"]
		rk.n += 1
		if rk.fall or rk.n % 4 == 0 then BB.bild(if rk.fall then 0.03 else 0.12) end
		-- Ein Kern fällt: 4,6 s lang zeigt die Kamera allen die Explosion, dann erst kommt die Siegerehrung
		if RKs.vorbei and standLetzt.modus == "rk" and (RKs.seiten[1].raus or RKs.seiten[2].raus) then
			local f = rk.fall
			if not f then
				f = { ab = RKs.vorbeiAb, bilder = 0, sieht = 0, stuecke = 0, ruinen = 0, schuesse = 0 }
				rk.fall = f
			end
			if standLetzt.phase == "spiel" then
				local ort = (if RKs.seiten[1].raus then RKs.seiten[1] else RKs.seiten[2]).pos
				local c = workspace.CurrentCamera.CFrame
				f.bilder += 1
				if BB.faehrt() and (c.Position - ort).Magnitude < 50 and (ort - c.Position).Unit:Dot(c.LookVector) > 0.8 then f.sieht += 1 end
				f.stuecke, f.ruinen = math.max(f.stuecke, BB.brockenZahl()), math.max(f.ruinen, BB.ruinenZahl())
			elseif not f.ende then
				-- (die Zeit, zu der die Phase wechselte: Zielt der Testspieler gerade, schaut 0,5 s lang niemand hierher, und das Zusehen schien bis 3,4 s zu dauern)
				f.ende, f.danach = M.phaseSeit, RKs.siegerTeam
			end
		end
		if standLetzt.modus ~= "rk" or standLetzt.phase ~= "spiel" or not RKs.an then return end
		for i, s in RKs.seiten do
			local n, art = 0, {}
			for _, q in s.slots do
				if q.b then
					n += 1
					art[q.b.art] = true
				end
			end
			rk.bauten[i] = math.max(rk.bauten[i], n)
			if art[1] and art[2] and art[4] then rk.grund[i] = true end
			if not s.raus then rk.min[i] = math.min(rk.min[i], s.hp) end
		end
		-- Fällt bis kurz vor Schluss kein Kern, bringt der Test einen zu Fall (so sind beide Enden geprüft: hier der Kern, oben die Zeit)
		local f = Kampf.von(ich)
		if not rk.erzwungen and not RKs.vorbei and RKs.rest() < 25 and f then
			rk.erzwungen = true
			local es = RKs.seiten[2 - f.team]
			rk.vorher = { schrott = f.schrott, punkte = f.punkte, bauten = 0, team = f.team }
			for _, q in es.slots do
				if q.b then rk.vorher.bauten += 1 end
			end
			RKs.kernSchaden(es, 1e6, f)
			rk.nachher = { schrott = f.schrott, punkte = f.punkte, raus = es.raus, bauten = 0, kern = es.modell.Parent }
			for _, q in es.slots do
				if q.b then rk.nachher.bauten += 1 end
			end
		end
	end
	local function klSehen()
		local s = standLetzt
		if s.modus ~= "kl" or s.phase ~= "spiel" then return end
		if s.runde ~= kl.letzteRunde then
			kl.letzteRunde = s.runde
			kl.lebend = 99
			if s.karte == kl.letzteKarte then kl.gleicheKarte += 1 end
			kl.letzteKarte = s.karte
			for _, kk in D.KARTEN do
				if kk.n == s.karte and kk.big then kl.grossKarte += 1 end
			end
			kl.wahlOffen = true
			local selbst = Kampf.von(ich)
			kl.meinePunkte = if selbst then selbst.punkte else 0 -- Rundensiege vor dieser Runde
		end
		if s.klPhase == "vorbei" then
			-- wer am Ende der Runde noch steht: Ist die Zeit um, sind das mehrere – in der letzten Runde bekommen sie keine Karten mehr
			kl.stehen = {}
			for _, f in Kampf.liste do
				if f.lebt then kl.stehen[f] = true end
			end
		end
		if s.klPhase == "kampf" then
			local n = 0
			for _, f in Kampf.liste do
				if f.lebt then n += 1 end
				if f.lebt and f.figur and f.figur:GetAttribute("Ups") then kl.ups = f.figur:GetAttribute("Ups") end
			end
			if n > kl.lebend then kl.mehr += 1 end
			kl.lebend = n
		end
		if Gui.eigeneText.Text ~= "" then kl.anzeige = Gui.eigeneText.Text end
		local f = Kampf.von(ich)
		-- Zuschauen: in Runde 2 scheidet der Spieler gleich aus und sieht den anderen zu
		local zs, Zu = extra.zuschauen, geladen["client/Zuschauen"]
		if s.klPhase == "kampf" and s.runde == 2 and f then
			if not zs then
				extra.zuschauen = { ab = M.jetzt() + 1 }
			elseif not zs.tot and M.jetzt() >= zs.ab then
				zs.tot, zs.uhr = M.jetzt(), os.clock()
				for _, q in Kampf.liste do q.schutzBis = M.jetzt() + 8 end
				Kampf.tot(f, nil, false)
			elseif zs.tot and not zs.fertig and (M.jetzt() - zs.tot <= 0.5 or os.clock() - zs.uhr <= 1) then
				-- Auf einem schnellen Rechner vergehen in der einen echten Sekunde mehr als acht Spiel-Sekunden: Bis dahin darf die Runde nicht zu Ende sein
				for _, q in Kampf.liste do q.schutzBis = M.jetzt() + 8 end
			elseif zs.tot and not zs.fertig then -- gleich nach dem Tod zählt ein Klick noch als Schuss (Zuschauen.luau: SCHUSSPAUSE)
				zs.fertig = true
				local function wer(): any
					for _, q in Kampf.liste do
						if q.id == Zu.nr then return q end
					end
					return nil
				end
				local a = wer()
				zs.erster = Zu.aktiv and a ~= nil and a.lebt and a ~= f and (cam.CFrame.Position - a.wurzel.Position).Magnitude < 14 and Zu.name == a.name and ich.PlayerGui.Zuschauen.Enabled and Gui.lohn.leiste.Visible == false
				taste(true, M.Enum.UserInputType.MouseButton1)
				local b = wer()
				taste(true, M.Enum.UserInputType.MouseButton2)
				local c = wer()
				zs.wechsel = b ~= nil and b ~= a and b ~= f and c == a
				zs.text = (if a then a.name else "niemand") .. " → " .. (if b then b.name else "niemand") .. " → " .. (if c then c.name else "niemand")
			end
		end
		if zs and zs.fertig and f and f.lebt and Zu.aktiv then zs.haengt = true end
		if not s.klWahl or not kl.wahlSeit then kl.wahlSeit = M.jetzt() end -- die Karten nehmen erst 1 s nach dem Aufgehen einen Druck an (mitten in der Runde; sonst nach 0,6 s)
		if s.klWahl and kl.wahlOffen and f and M.jetzt() - kl.wahlSeit > 1.2 then
			kl.wahlOffen = false
			kl.wahlen += 1
			if s.klPhase == "kampf" then kl.frueh = (kl.frueh or 0) + 1 end
			-- Sieger der Runde: 3 Karten nach dem Ende der Runde, sonst 4. Wer mitten in der Runde gefallen ist, hat seine 4 schon – auch wenn er danach noch
			-- gewinnt (das gibt es nur hier: Eine Prüfung in Runde 1 lässt den Test-Spieler fallen und stellt ihn wieder auf)
			local soll = if s.klPhase == "wahl" and f.punkte > kl.meinePunkte then 3 else 4
			if #s.klWahl ~= soll then kl.falschAnzahl += 1 end
			if not kl.erste then
				-- beim ersten Mal über die Karte auf dem Bildschirm wählen
				kl.erste = { id = s.klWahl[2].id, sichtbar = Gui.wahlFenster.Visible, karten = #Gui.wahlKarten(), bild = Gui.wahlKarten()[2]:FindFirstChild("Bild") ~= nil and Gui.wahlKarten()[2]:FindFirstChild("Bild"):FindFirstChild("PerkBild") ~= nil, titel = Gui.wahlKarten()[2]:FindFirstChild("Titel").Text, name = s.klWahl[2].n }
				Gui.wahlKarten()[2].Activated:Fire()
			else
				Aktion:FireServer("perk", 1)
			end
		end
	end
	local messVor, sendVor = table.clone(M.zaehler), table.clone(M.gesendet)
	local schritt = 0
	local function zielenBild()
		zielen()
		festBild()
	end
	while standLetzt.phase == "spiel" and M.jetzt() - t0 < (if echt == "zm" then 240 elseif echt == "kl" then 3000 elseif echt == "rk" then 760 else 520) do
		-- Zombies: Der Test-Spieler steht still; damit er mehrere Wellen sieht, hat er 150 s lang riesige Lebenspunkte
		M.lauf(2, function()
			if echt == "rk" then rkSehen() end -- vor zielen(): Das dreht die Kamera
			zielen()
			festBild()
			if echt == "kl" then klSehen() end
			if echt == "zm" and M.jetzt() - t0 >= 150 then
				local f = Kampf.von(ich)
				if f and f.hp > 1000 then f.hp = 100 end
			end
			if echt == "zm" and M.jetzt() - t0 < 150 then
				for _, f in Kampf.liste do
					if f.spieler == ich and f.lebt then f.hp = 1e6 end
				end
			end
		end)
		-- Englisch im laufenden Match: alle 20 s die Anzeige ansehen, dazu die Menüs der Spielart (kostet keine Spielzeit)
		Kampf.aktiv(ich) -- der Test-Spieler steht still; ein Mensch sieht sich um – sonst käme er nach 2 Minuten als untätig in die Lobby
		enRunde += 1
		if enRunde % 10 == 3 and standLetzt.phase == "spiel" then
			englischSehen("Match " .. tostring(echt))
			if not Gui.menuOffen then
				for _, r in { "spielen", if echt == "rk" then "rkshop" else "spielen" } do
					Gui.menu(true, r)
					englischSehen("Match " .. tostring(echt) .. ", Menü " .. r)
				end
				Gui.menu(false)
				kl.wahlSeit = M.jetzt() -- nach dem Menü nehmen die Karten wieder erst nach 0,6 s einen Druck an
			end
		end
		schritt += 1
		if schritt % 7 == 0 then
			taste(true, M.Enum.UserInputType.MouseButton2)
			M.lauf(0.5, zielenBild)
			-- Zieltaste halten und nachladen: Danach zielt er von selbst weiter
			local kz = Kampf.von(ich)
			if zielHalt == nil and kz and kz.lebt and WaffeC.w and WaffeC.zielt and not WaffeC.laedt and WaffeC.w.reload < 3 then
				local wz = WaffeC.w
				WaffeC.ammo = math.min(WaffeC.ammo, wz.mag - 1)
				WaffeC.nachladen()
				local lud = WaffeC.laedt and not WaffeC.zielt
				M.lauf(wz.reload + 0.4, zielenBild)
				if kz.lebt and Kampf.von(ich) == kz and WaffeC.w == wz and not WaffeC.laedt and standLetzt.phase == "spiel" then zielHalt = lud and WaffeC.zielt end
			end
			taste(false, M.Enum.UserInputType.MouseButton2)
			if WaffeC.zielt then zielHalt = false end
		end
		if schritt % 11 == 0 then
			taste(true, nil, M.Enum.KeyCode.R)
			taste(true, nil, M.Enum.KeyCode.Tab)
			M.lauf(0.3, festBild)
			taste(false, nil, M.Enum.KeyCode.Tab)
		end
		if echt == "zm" and schritt % 13 == 0 then
			taste(true, nil, M.Enum.KeyCode.B)
			M.lauf(0.2, festBild)
			for i = 1, 8 do Aktion:FireServer("zmOrt", "platz:" .. i) end
			Gui.menu(nil)
			taste(true, M.Enum.UserInputType.MouseButton1)
		end
		festPruefen()
		if #M.fehler > 0 then break end
	end
	taste(false, M.Enum.UserInputType.MouseButton1)
	fehlerZeigen("Match " .. tostring(echt))
	local dauer = M.jetzt() - t0
	local kk = Kampf.von(ich)
	-- Messung (keine Prüfung, nur zum Vergleichen): Wie viele Teile baut das Spiel je Minute neu, wie viele Nachrichten schickt der Server?
	do
		local min = math.max(dauer, 1) / 60
		local function top(nun: { [string]: number }, vor: { [string]: number }, n: number): (number, string)
			local l, summe = {}, 0
			for name, v in nun do
				local d = v - (vor[name] or 0)
				if d > 0 then
					table.insert(l, { name = name, d = d })
					summe += d
				end
			end
			table.sort(l, function(x, y) return if x.d ~= y.d then x.d > y.d else x.name < y.name end)
			local t = {}
			for i = 1, math.min(n, #l) do table.insert(t, l[i].name .. " " .. math.floor(l[i].d / min + 0.5)) end
			return math.floor(summe / min + 0.5), table.concat(t, ", ")
		end
		local teile, teileText = top(M.zaehler, messVor, 8)
		local post, postText = top(M.gesendet, sendVor, 6)
		print(string.format("    Messung %s (%d s): %d neue Teile je Minute (%s) · %d Nachrichten je Minute (%s)", tostring(echt), math.floor(dauer), teile, teileText, post, postText))
	end
	local zeile = "Abschüsse " .. (if kk then kk.k else "?") .. ", Tode " .. (if kk then kk.t else "?") .. ", Dauer " .. math.floor(M.jetzt() - t0) .. " s"
	if echt == "zm" then
		pruefe("Zombies: Wellen kommen, Spieler trifft", (standLetzt.runde or 0) >= 2 and kk and kk.k > 0, "Welle " .. tostring(standLetzt.runde) .. ", " .. zeile)
		-- Zombies enden erst, wenn alle Menschen am Boden sind: weiterlaufen ohne zu schießen
		sicher = 0
		while standLetzt.phase == "spiel" and sicher < 900 do
			Kampf.aktiv(ich) -- auch hier sieht er sich um: Hält der Gast lange durch, käme er sonst als untätig in die Lobby, und dort folgt in der Nachbildung keine Kamera der Figur (rot mit 450 s Matchdauer)
			-- Zwei Untätige und ein einziger schwacher Zombie: Bis der eine fällt, ist der andere wieder da, ohne Ende (28.12., Startwert 1241; im echten Spiel
			-- warten beide nach 2 Minuten in der Lobby). Nach vier Minuten halten sie darum nichts mehr aus – enden muss das Match weiter von selbst.
			if sicher >= 240 then
				for _, f in Kampf.liste do
					if f.spieler and f.lebt then f.hp = math.min(f.hp, 5) end
				end
			end
			M.lauf(1)
			sicher += 1
		end
		fehlerZeigen("Zombies bis zum Ende")
		dauer = M.jetzt() - t0
	else
		print("    " .. zeile)
		if echt == "kl" then
			local beste, bester = 0, nil
			for _, e in standLetzt.tafel do
				if e.punkte > beste then beste, bester = e.punkte, e.name end
			end
			pruefe("Klassik: endet, sobald jemand 5 Runden gewonnen hat", beste == 5 and standLetzt.sieger == bester, tostring(bester) .. " mit " .. beste .. " nach " .. kl.letzteRunde .. " Runden, " .. math.floor(dauer) .. " s")
			local zs = extra.zuschauen or {}
			pruefe("Klassik: Wer raus ist, sieht einem lebenden Roboter zu (Kamera folgt, Name steht da), Klick wechselt, Rechtsklick zurück", zs.erster and zs.wechsel, zs.text)
			pruefe("Klassik: Die Fähigkeiten stehen als Merkmal an der Figur (für die Aufsätze)", kl.wahlen < 2 or (type(kl.ups) == "string" and string.find(kl.ups, "%a+%d") ~= nil), kl.ups)
			pruefe("Klassik: mit dem eigenen Roboter endet das Zuschauen", not zs.haengt and not geladen["client/Zuschauen"].aktiv)
			pruefe("Klassik: in einer Runde steht niemand wieder auf", kl.mehr == 0, kl.mehr)
			pruefe("Klassik: jede Runde eine andere, normal große Karte", kl.gleicheKarte == 0 and kl.grossKarte == 0 and kl.letzteRunde >= 5, kl.letzteRunde .. " Runden")
			pruefe("Klassik: nach jeder Runde Karten zur Wahl – 3 für den Sieger, 4 für die anderen", kl.wahlen >= kl.letzteRunde - 1 and kl.wahlen >= 4 and kl.falschAnzahl == 0 and (kl.frueh or 0) >= 1, kl.wahlen .. " Wahlen, davon " .. (kl.frueh or 0) .. " noch während der Runde, " .. kl.falschAnzahl .. " falsch")
			local e1 = kl.erste
			pruefe("Klassik: Karten erscheinen auf dem Bildschirm und lassen sich antippen", e1 ~= nil and e1.sichtbar and e1.karten >= 3 and e1.titel == e1.name and kk ~= nil and (kk.ups[e1.id] or 0) >= 1 and e1.bild, e1 and (e1.name .. " sichtbar=" .. tostring(e1.sichtbar) .. " karten=" .. e1.karten .. " titel=" .. tostring(e1.titel) .. " stufe=" .. tostring(kk and kk.ups[e1.id])))
			local summe, passt, wer = 0, true, ""
			for _, f in Kampf.liste do
				local n = 0
				for _, st in f.ups do n += st end
				if f == kk then summe = n end
				-- jeder hat je Runde vor der letzten genau eine Fähigkeit bekommen (auch der Gast, der nie tippt). In der letzten wählen nur noch die
				-- Gefallenen: Bots immer, der Test-Spieler, wenn seine Zeit reichte, der Gast nie, der Sieger auch nicht
				local vorher = kl.letzteRunde - 1
				local soll = if f == kk then kl.wahlen elseif f.bot and not (kl.stehen or {})[f] then vorher + 1 else vorher
				soll += f.klPlus or 0 -- Goldkarte (2 Stufen) und zweite Karte vor der Entscheidungsrunde
				if f.wahlFort then soll -= 1 end -- in Runde 1 schon gewählt, beim Aufräumen nach den Proben geleert
				if n ~= soll or kl.wahlen < vorher then
					passt = false
					wer = wer .. " · " .. f.name .. " hat " .. n .. " statt " .. soll
				end
			end
			pruefe("Klassik: jeder bekommt je Runde eine Fähigkeit (Bots wählen selbst, ohne Tippen gilt nach 30 s die erste Karte)", passt and (kk == nil or summe == kl.wahlen + (kk.klPlus or 0)), summe .. " Fähigkeiten nach " .. kl.wahlen .. " Wahlen" .. wer)
			pruefe("Klassik: eigene Fähigkeiten stehen in der Anzeige", e1 ~= nil and string.find(kl.anzeige or "", e1.name, 1, true) ~= nil, kl.anzeige)
		end
		if echt == "rk" then
			local RKs = geladen["server/Raketen"]
			local name = if RKs.siegerTeam == 0 then "Team Rot" elseif RKs.siegerTeam == 1 then "Team Blau" else "Unentschieden"
			pruefe("Raketenkrieg: Einzelprüfungen sind durchgelaufen", rk.fertig)
			-- (In beiden Teams spielt hier ein echter Spieler mit: Dann geben die Bots nichts aus. Wie sie ohne ihn bauen und schießen, prüft rkkauf)
			local menschen = { 0, 0 }
			for _, q in Kampf.liste do if q.spieler and q.team then menschen[q.team + 1] += 1 end end
			pruefe("Raketenkrieg: in beiden Teams ist ein echter Spieler", menschen[1] >= 1 and menschen[2] >= 1, menschen[1] .. " und " .. menschen[2])
			pruefe("Raketenkrieg: Bots bauen nichts, solange ein echter Spieler im Team ist", rk.bauten[1] == 0 and rk.bauten[2] == 0, rk.bauten[1] .. " und " .. rk.bauten[2] .. " Bauwerke")
			pruefe("Raketenkrieg: Bots starten dann auch keine Raketen, die Kerne nehmen trotzdem Schaden", rkStarts == 0 and (rk.min[1] < 7500 or rk.min[2] < 7500), rkStarts .. " Raketen, Kerne zuletzt " .. math.floor(rk.min[1]) .. " und " .. math.floor(rk.min[2]))
			pruefe("Raketenkrieg: endet mit einem Sieger-Team", RKs.vorbei and standLetzt.sieger == name and dauer < 740, name .. " nach " .. math.floor(dauer) .. " s")
			local f = rk.fall
			if f then
				local dauerF = (f.ende or M.jetzt()) - f.ab
				pruefe("Kern zerstört: Alle sehen 4,6 s lang zu, wie er explodiert und als Ruine brennt; erst dann ist das Match zu Ende", dauerF >= 4.4 and dauerF <= 5.2 and f.bilder > 60 and f.sieht >= f.bilder * 0.9 and f.ruinen == 1 and f.stuecke >= 12,
					string.format("%.2f s (Fall %.2f, Stand kam %.2f, seit Match-Beginn %.1f), %d von %d Bildern mit Blick auf den Kern, %d Stücke, %d Ruine", dauerF, f.ab, f.ende or -1, f.ab - t0, f.sieht, f.bilder, f.stuecke, f.ruinen))
			end
			if rk.erzwungen then
				local v, nn = rk.vorher, rk.nachher
				pruefe("Kern zerstört: 300 Schrott und 5 Punkte, alle Bauwerke der Seite weg, das andere Team gewinnt", nn.raus and nn.bauten == 0 and nn.kern == nil and nn.schrott - v.schrott == 300 and nn.punkte - v.punkte >= 5 and RKs.siegerTeam == v.team, "+" .. (nn.schrott - v.schrott) .. " Schrott, +" .. (nn.punkte - v.punkte) .. " Punkte")
			else
				pruefe("Kern zerstört: das andere Team gewinnt", (RKs.seiten[1].raus and RKs.siegerTeam == 1) or (RKs.seiten[2].raus and RKs.siegerTeam == 0), name)
			end
		end
		if echt == "bz" then
			local beste = 0
			for _, e in standLetzt.tafel do beste = math.max(beste, e.punkte) end
			pruefe("Blitz: endet bei 25 Punkten oder nach 3 Minuten", beste >= 25 or dauer >= 178, beste .. " Punkte, " .. math.floor(dauer) .. " s")
		end
	end
	abschuesse += if kk then kk.k else 0
	schadenSumme += if kk then kk.d else 0
	pruefe("Match endet von selbst", standLetzt.phase == "ende", standLetzt.phase)
	-- Gewertet wird wie im Browser-Spiel erst ab 60 s Spielzeit mit Beteiligung, ein zu Ende gespieltes Match schon ab 20 s (ohne Wände enden Matches hier manchmal früher)
	-- (im Raketenkrieg zählt auch ein Ziel der Spielart: Rakete gestartet oder abgefangen, Bauwerk zerstört, 50 Schaden am Kern –
	-- sonst wurde diese Prüfung rot, wenn der Spieler dort ohne Abschuss und mit wenig Schaden blieb)
	local rkZiel = kk ~= nil and echt == "rk" and ((kk.rkGestartet or 0) + (kk.rkAbgefangen or 0) + (kk.rkBauten or 0) > 0 or (kk.rkSchaden or 0) >= 50)
	local mitgemacht = kk ~= nil and (kk.k > 0 or kk.d >= 100 or rkZiel or (echt == "zm" and (standLetzt.runde or 0) > 1))
	local soll = if not mitgemacht or dauer < 18 then 0 elseif dauer > 24 then 1 else nil
	pruefe("Ergebnis: XP passen zur Leistung", (p.xp > xpVor) == (kk ~= nil and (kk.k > 0 or kk.d >= 6 or (echt == "zm" and (standLetzt.runde or 0) > 1))), "+" .. (p.xp - xpVor) .. " XP")
	pruefe("Match zählt nur ab 20 s (zu Ende gespielt) mit Beteiligung", soll == nil or p.st.matches == matchesVor + soll, "Dauer " .. math.floor(dauer) .. " s, gezählt: " .. (p.st.matches - matchesVor))
	-- Siegerehrung: Die Endmeldung – und nur sie – nennt Aussehen und Waffe derer, die auf dem Treppchen stehen
	do
		local e = endeStand
		local falsch = if not e or e.phase ~= "ende" or e.modus ~= echt or standLetzt.rest < 12 and standLetzt.podest then "keine oder zu viele Endmeldungen " else ""
		local team = echt == "tdm" or echt == "rk"
		local soll: { any } = {}
		for _, z in if e then e.tafel else {} do
			if #soll < (if echt == "zm" then 8 else 3) and (not team or e.siegerTeam == nil or z.team == e.siegerTeam) then table.insert(soll, z) end
		end
		if e then
			for _, z in e.podest do
				local da = false
				for _, g in geladen["shared/Gesten"].LISTE do da = da or g.id == z.g end
				if not da then falsch ..= "ohne Geste " end
			end
		end
		if e and #e.podest ~= #soll then falsch ..= #e.podest .. " statt " .. #soll .. " " end
		if e and not team and echt ~= "zm" and e.podest[1] and soll[1] then
			local erster = nil
			for _, z in e.tafel do if z.id == e.podest[1].id then erster = z.name end end
			if erster ~= e.sieger then falsch ..= "oben steht " .. tostring(erster) .. ", gewonnen hat " .. tostring(e.sieger) .. " " end
		end
		for i, b in if e then e.podest else {} do
			local da = false
			for _, z in soll do if z.id == b.id then da = true end end
			if not da and i > 1 then falsch ..= "Platz " .. i .. " gehört nicht dorthin " end
			for _, x in Kampf.liste do
				if x.id == b.id and b.lack ~= (if x.spieler then Spielstand.lack(x.spieler, D.WAFFEN[x.wi].id) else nil) then falsch ..= x.name .. " ohne seinen Lack " end
				if x.id == b.id and (x.skin ~= b.skin or x.hut ~= b.hut or x.wi ~= b.wi or x.arm ~= b.arm or x.zombie) then falsch ..= x.name .. " sieht anders aus " end
			end
		end
		pruefe("Siegerehrung: Die Endmeldung nennt die richtigen Sieger mit Skin, Hut und Waffe", falsch == "", (if e then #e.podest else 0) .. " auf dem Treppchen " .. falsch)
		local SiegerC = geladen["client/Sieger"]
		local cam = workspace.CurrentCamera
		local mal = endeZahl
		M.lauf(math.max(0.03, endeAb + 3.6 - M.jetzt())) -- das Ende fällt irgendwo in die 2 s davor
		local steht = 0
		for _, m in workspace:GetChildren() do
			if m.ClassName == "Model" and m.Name == "Sieger" then steht += 1 end
		end
		local nah = (cam.CFrame.Position - SiegerC.ORT).Magnitude
		pruefe("Siegerehrung: läuft im echten Ablauf mit so vielen Robotern, die Kamera ist dort, Menü und Anzeige sind weg", SiegerC.laeuft() and steht == #soll and nah < 30 and Gui.menuOffen and pg.Blechduell.Enabled == false and AnsageC.rang == nil, steht .. " Roboter, Kamera " .. math.floor(nah) .. " Studs entfernt")
		englischSehen("Siegerehrung " .. tostring(echt))
		fehlerZeigen("Siegerehrung " .. tostring(echt))
		-- Im letzten Match wird übersprungen: Das prüft den Knopf im echten Ablauf, und die Prüfungen danach (Belohnung) brauchen die Zeit bis zum nächsten Matchstart
		local arten = 0
		for _ in gespielt do arten += 1 end
		local letztes = arten == 7
		-- Wer in diesem Augenblick eine Figur hat (gleich nach dem Ende übersprungen, untätig in der Lobby), bekommt danach seine gewöhnliche Kamera wieder
		local figur: any = nil
		if echt == "dm" then
			figur = geladen["shared/Bau"].roboter({ name = "Tester", farbe = M.Color3.fromRGB(90, 90, 200) })
			figur:PivotTo(M.CFrame.new(4000, 4, 0))
			figur.Parent = workspace
			ich.Character = figur
			M.lauf(0.3)
			kameraProbe = cam.CameraType == M.Enum.CameraType.Scriptable and (cam.CFrame.Position - SiegerC.ORT).Magnitude < 30
		end
		if letztes then
			SiegerC.weiter()
			M.lauf(0.7)
		else
			M.lauf(endeAb + 7.8 - M.jetzt())
		end
		if figur then
			kameraWert = string.format("vorher %s, %s, folgt der Figur %s, Blickfeld %.1f", tostring(kameraProbe), tostring(cam.CameraType), tostring(cam.CameraSubject == figur:FindFirstChildOfClass("Humanoid")), cam.FieldOfView)
			-- Das Blickfeld gleitet nach der Ehrung (6,6 s) in rund 0,4 s auf 68 Grad
			kameraProbe = kameraProbe and cam.CameraType == M.Enum.CameraType.Custom and cam.CameraSubject == figur:FindFirstChildOfClass("Humanoid") and math.abs(cam.FieldOfView - 68) < 1.5 -- in der Halle sieht man den eigenen Roboter von außen (SICHT_HALLE)
			cam.CFrame = M.CFrame.new(4000, 6, 0) -- die Nachbildung hat keine Roblox-Kamera, die der Figur folgt
			ich.Character = nil
			figur:Destroy()
		end
		local rest = 0
		for _, m in workspace:GetChildren() do
			if m.Name == "Sieger" or m.Name == "Siegerbuehne" then rest += 1 end
		end
		pruefe("Siegerehrung: danach steht die Rangliste da, die Kamera ist zurück, nichts bleibt übrig", AnsageC.rang ~= nil and rest == 0 and not SiegerC.laeuft() and pg.Blechduell.Enabled == true and (cam.CFrame.Position - SiegerC.ORT).Magnitude > 1000 and endeZahl == mal, rest .. " Reste, Endmeldung " .. (endeZahl - mal) .. "-mal wiederholt")
	end
	englischSehen("Ergebnis " .. tostring(echt))
	fehlerZeigen("Ergebnis-Anzeige " .. tostring(echt))
end
local anzahl = 0
for _ in gespielt do anzahl += 1 end
pruefe("Spielgefühl-Prüfungen sind gelaufen", gefuehlFertig)
pruefe("Siegerehrung: Hat man eine eigene Figur, folgt ihr danach wieder die gewöhnliche Kamera (Blickfeld der Halle: 68 Grad)", kameraProbe, kameraWert)
pruefe("Prüfungen zu Team-Punkten, Untätigen und Boss sind gelaufen", extra.tdm and extra.boss)
pruefe("Echte Matches bringen Fortschritt: Match-Zähler, Pass-Punkte, Ergebnis mit Medaille", p.st.matches > 0 and p.bp.tok > 0, p.st.matches .. " gewertete Matches, " .. p.bp.tok .. " Pass-Punkte")
do
	local l = {}
	for t, z in insz.sagen do table.insert(l, t .. " " .. z) end
	table.sort(l)
	pruefe("Matchstart: jedes Match zeigt 3-2-1, „LOS!“ und die Startkarte mit Spielart und Ziel", insz.karten >= matches and insz.los == insz.karten and insz.falsch == "" and (insz.zahlen["1"] or 0) >= matches and (insz.zahlen["2"] or 0) >= matches and (insz.zahlen["3"] or 0) >= matches,
		matches .. " Matches, " .. insz.karten .. " Karten, " .. insz.los .. "× LOS!, 3/2/1: " .. (insz.zahlen["3"] or 0) .. "/" .. (insz.zahlen["2"] or 0) .. "/" .. (insz.zahlen["1"] or 0) .. ", falsch: '" .. insz.falsch .. "'")
	pruefe("Matchende: jedes Match zeigt die Rangliste (Chat dabei weg), danach kommt genau einmal die Belohnung dran", insz.rang >= matches and insz.rangChat == insz.rang and insz.danach == insz.rang - (if AnsageC.rang then 1 else 0),
		insz.rang .. " Ranglisten, " .. insz.danach .. "× danach")
	pruefe("Ansagen: in echten Matches kommen Zombie-Wellen, Runden in Klassik und die Führung vor", (insz.sagen["WELLE 1"] or 0) > 0 and (insz.sagen["RUNDE 2"] or 0) + (insz.sagen["ENTSCHEIDENDE RUNDE"] or 0) > 0 and ((insz.sagen["DU FÜHRST"] or 0) + (insz.sagen["DEIN TEAM FÜHRT"] or 0)) > 0, table.concat(l, ", "))
end
pruefe("Alle sieben Spielarten gespielt", anzahl == 7, anzahl .. " Spielarten in " .. matches .. " Matches")
pruefe("Zielen: Wer die Taste hält, zielt nach dem Nachladen von selbst weiter; Loslassen beendet es", zielHalt == true, tostring(zielHalt))
-- Kurze Wörter und zusammengesetzte Zeilen, die bis R-2.3 auf Englisch deutsch blieben
do
	Gui.sprache("en")
	local falsch = ""
	for de, en in {
		["KOPFSCHUSS"] = "HEADSHOT", ["KOPFSCHUSS!"] = "HEADSHOT!", ["Tagesgeschenk"] = "Daily gift", ["erst bauen"] = "build first",
		["Noch 1.234 XP – bringt 1.008 Coins"] = "Need 1,234 XP – gives you 1,008 Coins", ["Platz 1  ·  ENDSPURT"] = "Place 1  ·  FINAL SPRINT",
		["Es fehlen 121 Schrott"] = "Missing: 121 scrap", ["Kern: 12 m daneben"] = "Core: 12 m off",
		["Hammer fliegt allein weiter, 60 % Wirkung"] = "Hammer flies on by itself, 60% effect", ["Reparatur  (wieder in 5 s)"] = "Repair  (again in 5 s)",
	} do
		local r = Sprache.t(de)
		if string.lower(r) ~= string.lower(en) then falsch ..= "[" .. r .. "] " end
	end
	for _, de in { "EMP! Abwehr liegt 5 s lahm", "Den Daily-Code gibt es ab Level 5. Er bringt jeden Tag 200 Coins.", "Du hast schon alle Skins und Hüte: In Kisten stecken jetzt Coins, Pass-Punkte und Juwelen." } do
		local r = Sprache.t(de)
		if deutschIn(r) or string.find(r, "lahm") then falsch ..= "[" .. r .. "] " end
	end
	Gui.sprache("de")
	pruefe("Englisch: auch kurze Wörter und zusammengesetzte Zeilen sind übersetzt", falsch == "", falsch)
end
enBericht("Sprache: Anzeige, Menüs und Ergebnis aller Matches auf Englisch ohne deutschen Text")
pruefe("Sprache: nach den Matches steht das Spiel wieder auf Deutsch", Sprache.sprache == "de")
do
	local zahl = {}
	for _, g in M.gespielt do zahl[g.name] = (zahl[g.name] or 0) + 1 end
	local fehlt = {}
	for _, n in { "los", "treffer", "abschuss", "zerstoert", "schaden", "laden", "geladen", "knall", "rk_einschlag", "schuss_blaster" } do
		if not zahl[n] then table.insert(fehlt, n) end
	end
	pruefe("Ton: in den Matches zu hören – Start, Treffer, Abschuss, eigene Zerstörung, Schaden, Nachladen, Explosion, Raketeneinschlag", #fehlt == 0,
		if #fehlt > 0 then "fehlt: " .. table.concat(fehlt, ", ") else string.format("%d× Start, %d× Treffer, %d× Abschuss", zahl.los, zahl.treffer, zahl.abschuss))
	pruefe("Ton: jedes Match endet mit Sieg- oder Niederlagen-Ton", (zahl.sieg or 0) + (zahl.niederlage or 0) >= matches, (zahl.sieg or 0) .. " Siege, " .. (zahl.niederlage or 0) .. " Niederlagen in " .. matches .. " Matches")
end
pruefe("Spieler trifft und erzielt Abschüsse (Schaden kommt beim Server an)", abschuesse > 0 and schadenSumme > 0, abschuesse .. " Abschüsse, " .. math.floor(schadenSumme) .. " Schaden")
pruefe("Raketenkrieg: Wachpunkte der Verteidiger liegen auf freiem Boden (auch wenn dort gebaut wird, höchstens einen Augenblick lang nicht), und dort halten sie auch einmal an", wacheImBlock == 0 and (wacheGesehen < 40 or wacheStand > 0),
	wacheImBlock .. " von " .. wacheGesehen .. " dauerhaft im Hindernis, " .. wacheStand .. "-mal stehend gesehen")
pruefe("Bots bleiben nicht grundlos stehen (kein Gegner im Blick, Wegpunkt noch weit, 4 s auf der Stelle)", stehFaelle == 0, stehFaelle .. " Fälle")
pruefe("Bots und Zombies hängen kaum fest (höchstens 1 Fall je 100 Lauf-Sekunden)", festFaelle <= math.max(2, laufSekunden / 100), festFaelle .. " Fälle in " .. math.floor(laufSekunden) .. " Lauf-Sekunden")

-- 5) Aufräumen: keine Figuren-Leichen, Spieler geht, Spielstand wird gespeichert
portalePassen = nil -- ab hier steht der Spieler nur noch da: In Matches nebenher gilt er als untätig, und dann zählen seine Aufgaben für die Portale nicht
local schreibVor = M.lagerSchreiben or 0
game:GetService("Players").PlayerRemoving:Fire(zweiter)
zweiter.Parent = nil
M.lauf(2)
fehlerZeigen("Spieler geht")
pruefe("Spielstand beim Gehen gespeichert", (M.lagerSchreiben or 0) > schreibVor and M.lager["u1002"] ~= nil)
pruefe("Gegangener Spieler ist kein Kämpfer mehr", Kampf.von(zweiter) == nil)
local modelle = 0
for _, k in workspace:GetChildren() do
	if k.ClassName == "Model" and k:FindFirstChild("HumanoidRootPart") then modelle += 1 end
end
pruefe("Keine übrig gebliebenen Roboter in der Welt", modelle <= #Kampf.liste + 1, modelle .. " Roboter, " .. #Kampf.liste .. " Kämpfer")
if M.schliessen then
	-- Der letzte Spieler geht, sein Speichern dauert 1 s; gleich danach schließt der Server: Er muss auf dieses Speichern warten
	local Sp = game:GetService("Players")
	M.lager["u1016"] = { coins = 10, xp = 0 }
	local letzter = M.spieler("Letzter", 1016)
	Sp.PlayerAdded:Fire(letzter)
	M.lauf(0.06)
	local pl = Spielstand.von(letzter)
	if pl then pl.coins = 321 end
	M.lagerWarten = { u1016 = 1 }
	Sp.PlayerRemoving:Fire(letzter)
	letzter.Parent = nil
	local zu = false
	M.task.spawn(function()
		M.schliessen()
		zu = true
	end)
	M.lauf(0.4)
	local wartetNoch = not zu and M.lager["u1016"].coins == 10 and Spielstand.unterwegs() >= 1
	M.lauf(1.2)
	M.lagerWarten = nil
	fehlerZeigen("Server schließt")
	pruefe("Server schließt, während das Speichern des zuletzt gegangenen Spielers noch läuft: Er wartet, bis es fertig ist",
		pl ~= nil and wartetNoch and zu and M.lager["u1016"].coins == 321 and M.lager["u1016"].sitz == nil and Spielstand.unterwegs() == 0,
		tostring(wartetNoch) .. " / " .. tostring(zu) .. " / " .. tostring(M.lager["u1016"].coins))
	pruefe("Beim Schließen des Servers gespeichert", M.lager["u1001"] ~= nil and M.lager["u1001"].xp == p.xp)
end
-- gespeicherter Stand wird beim Wiederkommen geladen
local wieder = M.spieler("Tester", 1001)
game:GetService("Players").PlayerAdded:Fire(wieder)
M.lauf(1)
fehlerZeigen("Wiederkommen")
pruefe("Wiederkommen lädt den gespeicherten Stand", Spielstand.von(wieder) and Spielstand.von(wieder).xp == p.xp)
pruefe("Wiederkommen: die gewählte Sprache ist noch da", Spielstand.von(wieder) and Spielstand.von(wieder).sprache == "de", Spielstand.von(wieder) and Spielstand.von(wieder).sprache)
do
	local w = Spielstand.von(wieder)
	pruefe("Wiederkommen: Kisten, Pass, Prestige und Aufgaben sind noch da", w and w.boxes.b == p.boxes.b and w.boxes.t == p.boxes.t and w.bp.tok == p.bp.tok and w.bp.own == p.bp.own and w.pr == p.pr and w.gems == p.gems and w.bpq.d == p.bpq.d,
		w and (w.boxes.b .. " Blechkisten, " .. w.bp.tok .. " Pass-Punkte"))
end

-- 6) Alle Karten bauen, Start- und Randpunkte liegen im Feld
local kartenOk, teile, zierTeile, welten = true, 0, 0, {} :: { [string]: boolean }
local berge = 0
-- In der Nachbildung haben Server und Spieler dieselbe Lighting. Was der Spieler-Teil dort hinter einem offenen Fenster ablegt (Glas.luau: Unschärfe
-- und Farbton), gehört nicht zur Karte: so lange herausnehmen
insz.fenster = {}
for _, name in { "FensterUnscharf", "FensterTon", "AbschussTon", "Kernblitz" } do
	local e = game:GetService("Lighting"):FindFirstChild(name)
	if e then
		e.Parent = nil
		table.insert(insz.fenster, e)
	end
end
for i = 1, #D.KARTEN do
	-- Spieler und Server teilen sich hier ein Lighting: Der Farbton und die Unschärfe hinter offenen Fenstern (Glas.luau) gehören nicht zur Karte
	local fensterDinge = {}
	for _, n in { "FensterTon", "FensterUnscharf", "AbschussTon", "Kernblitz" } do
		local d: any = game:GetService("Lighting"):FindFirstChild(n)
		if d then
			d.Parent = nil
			table.insert(fensterDinge, d)
		end
	end
	local gut, f = pcall(function()
		Karten.bauen(i)
		local m = Karten.aktuell
		for _ = 1, 20 do
			for _, pt in { Karten.startpunkt(), Karten.startpunkt(0), Karten.startpunkt(1), Karten.randpunkt() } do
				assert(math.abs(pt.X) <= m.w / 2 + 1 and math.abs(pt.Z) <= m.h / 2 + 1, "Punkt außerhalb der Karte " .. m.n)
			end
		end
		teile += #Karten.nurKarte()[1]:GetDescendants()
		-- Licht je Welt (R-0.7): genau ein Satz Effekte, Zierde stört niemanden
		local L = game:GetService("Lighting")
		local sm = Karten.STIMMUNG[m.th]
		assert(sm, "Welt ohne Stimmung: " .. tostring(m.th))
		for _, k in { "ColorCorrectionEffect", "BloomEffect", "SunRaysEffect", "Atmosphere" } do
			local nEff = 0
			for _, e in L:GetChildren() do
				if e.ClassName == k then nEff += 1 end
			end
			assert(nEff == 1, k .. " " .. nEff .. "-mal auf Karte " .. m.n)
		end
		assert(L:FindFirstChildOfClass("BloomEffect").Intensity == sm.bloom and L:FindFirstChildOfClass("ColorCorrectionEffect").Saturation == sm.satt, "Stimmung nicht gesetzt: " .. m.n)
		-- In echtem Studio gesehen (22.12.): ab 18 Uhr ist die Sonne weg (alles schwarz), und unter Schwelle 1,2 überstrahlen helle Wände
		assert(L:FindFirstChildOfClass("BloomEffect").Threshold >= 2, "helle Wände oder Roboter überstrahlen auf " .. m.n)
		assert(D.WELTEN[m.th].night or (L.ClockTime > 6.3 and L.ClockTime < 17.9), "Sonne unter dem Horizont (" .. tostring(L.ClockTime) .. " Uhr) auf " .. m.n)
		assert((L.EnvironmentSpecularScale or 0) > 0.5, "Metall spiegelt nicht auf " .. m.n)
		-- Natürliches Tageslicht (R-1.9): Schatten fast grau, Farbstich nur ein Hauch, genau eine Wolkendecke (nachts aus)
		local wolken = 0
		for _, e in M.workspace.Terrain:GetChildren() do
			if e.ClassName == "Clouds" then
				wolken += 1
				assert(e.Enabled == not D.WELTEN[m.th].night, "Wolken falsch auf " .. m.n)
			end
		end
		assert(wolken == 1, "Wolken " .. wolken .. "-mal auf " .. m.n)
		-- Nachtwelten: Lichtschein rund um den Horizont, weit außerhalb des Spielfelds; am Tag keiner
		local glut, baender = Karten.nurKarte()[1]:FindFirstChild("Horizontglut", true), 0
		-- Karten mit eigenem Aussehen (shared/Kartenbild.luau) können aus der Nacht einen Tag machen (Großstadt, Werkhalle): dann auf jeder Stufe, und ohne den Nachtschein
		local bild = req(sh:FindFirstChild("Kartenbild")).fuer(m.n)
		local uhrFlach: number? = bild and bild.licht.flach["Lighting.ClockTime"]
		local uhrHoch: number? = bild and (if bild.sonne then bild.sonne.uhr else bild.licht.hoch["Lighting.ClockTime"])
		local tagsueber = uhrFlach ~= nil and uhrFlach > 6.3 and uhrFlach < 17.9
		assert(not D.WELTEN[m.th].night or tagsueber == (uhrHoch ~= nil and uhrHoch > 6.3 and uhrHoch < 17.9), "Tag auf der einen, Nacht auf der anderen Stufe: " .. m.n)
		assert((glut ~= nil) == (D.WELTEN[m.th].night == true and not tagsueber), "Horizontglut falsch auf " .. m.n)
		for _, e in if glut then glut:GetChildren() else {} do
			if e.ClassName == "Beam" then
				baender += 1
				local u, o = e.Attachment0.CFrame, e.Attachment1.CFrame
				assert(math.sqrt(u.Position.X ^ 2 + u.Position.Z ^ 2) > math.max(m.w, m.h), "Glut im Spielfeld auf " .. m.n)
				assert(u.RightVector.Y > 0.99 and o.Position.Y > u.Position.Y + 300, "Glut liegt quer auf " .. m.n)
				assert(math.abs(u.UpVector.X * u.Position.X + u.UpVector.Z * u.Position.Z) < 1, "Glutband steht hochkant auf " .. m.n)
			end
		end
		assert(glut == nil or baender == 24, "Glut mit " .. baender .. " Bändern auf " .. m.n)
		if not D.WELTEN[m.th].night then
			local _, satt = L.OutdoorAmbient:ToHSV()
			local _, stich = L:FindFirstChildOfClass("ColorCorrectionEffect").TintColor:ToHSV()
			assert(satt < 0.2 and stich < 0.12, string.format("Schatten oder Bild gefärbt auf %s (%.2f / %.2f)", m.n, satt, stich))
			assert(L.OutdoorAmbient.G > L.Ambient.G, "draußen dunkler als drinnen auf " .. m.n)
		end
		-- (die eigene Farbe: Zeigt der Rechner des Spielers gerade ein Stoffbild, steht in Color die dafür aufgehellte)
		local boden = req(sh:FindFirstChild("Kartenbild")).roh(Karten.nurKarte()[1]:FindFirstChild("Boden"))
		if not bild then
			assert(not D.WELTEN[m.th].night or math.max(boden.R, boden.G, boden.B) >= 0.45, "Boden nachts zu dunkel auf " .. m.n)
		elseif D.WELTEN[m.th].night and not tagsueber then
			-- Eine Karte mit eigenem Aussehen bringt ihr eigenes Licht mit: Es zählt, wie hell der Boden darin aussieht (Farbe mal Grundlicht mal Belichtung, als Helligkeit
			-- für das Auge). Maß ist der dunkelste Nachtboden bis R-4.1, das satte Blau der Neonkarten, im Licht des Servers. Gegen den alten Boden derselben Karte misst tests/kartenbild
			local function hell(f: any, a: any, e: number): number return (0.21 * f.R * a.R + 0.72 * f.G * a.G + 0.07 * f.B * a.B) * 2 ^ e end
			local mindestens = hell(M.Color3.new(0.26, 0.23, 0.45), L.Ambient, L.ExposureCompensation)
			for stufe, w in { hoch = bild.licht.hoch, flach = bild.licht.flach } do
				local a, e = w["Lighting.Ambient"] or L.Ambient, w["Lighting.ExposureCompensation"] or L.ExposureCompensation
				assert(hell(boden, a, e) >= mindestens, string.format("Boden nachts zu dunkel auf %s (%s, %.2f statt %.2f)", m.n, stufe, hell(boden, a, e), mindestens))
				assert(hell(M.Color3.new(boden.R * 0.4, boden.G * 0.4, boden.B * 0.4), a, e) < mindestens, "Gegenprobe: ein viel dunklerer Boden fiele nicht auf, " .. m.n)
			end
		end
		local z = Karten.nurKarte()[1]:FindFirstChild("Zierde")
		assert(z and z:FindFirstChild("Luft") and z.Luft:FindFirstChild("Treiben"), "Zierde fehlt: " .. m.n)
		for _, t in z:GetDescendants() do
			if t:IsA("BasePart") then
				assert(t.CanCollide == false and t.CanQuery == false, "Zierteil stört: " .. t.Name .. " auf " .. m.n)
				zierTeile += 1
				if t.Name == "Berg" then
					-- Berge stehen als Quader auf der Ecke: Kein Punkt des Spielfeldrands (am Boden und in Mauerhöhe) darf in einem stecken
					for ui = -40, 40 do
						for _, r in { { ui / 40 * m.w / 2, m.h / 2 }, { ui / 40 * m.w / 2, -m.h / 2 }, { m.w / 2, ui / 40 * m.h / 2 }, { -m.w / 2, ui / 40 * m.h / 2 } } do
							for _, y in { 0.5, 12 } do
								local q = t.CFrame:PointToObjectSpace(M.Vector3.new(r[1], y, r[2]))
								assert(math.abs(q.X) > t.Size.X / 2 or math.abs(q.Y) > t.Size.Y / 2 or math.abs(q.Z) > t.Size.Z / 2, "Berg ragt ins Spielfeld auf Karte " .. m.n)
							end
						end
					end
					berge += 1
				end
			end
		end
		welten[m.th] = true
	end)
	for _, d in fensterDinge do d.Parent = game:GetService("Lighting") end
	if not gut then
		kartenOk = false
		print("      Karte " .. i .. ": " .. tostring(f))
	end
end
fehlerZeigen("Karten bauen")
pruefe("Alle " .. #D.KARTEN .. " Karten lassen sich bauen", kartenOk, teile .. " Bauteile zusammen")
local nWelten = 0
for _ in welten do nWelten += 1 end
pruefe("Jede Karte hat Licht und Stimmung ihrer Welt, Zierde stößt nirgends an", kartenOk and zierTeile > 0, nWelten .. " Welten, " .. zierTeile .. " Zierteile")
pruefe("Kein Berg hinter den Mauern ragt ins Spielfeld", kartenOk and berge > 100, berge .. " Berge auf allen Karten geprüft")
for _, e in insz.fenster do e.Parent = game:GetService("Lighting") end

-- 7) Wegenetz: Auf jeder Karte läuft ein Läufer von Punkt zu Punkt – gegen die echten Blöcke der Karte, nicht gegen das Netz
local laeufe, angekommen, ohneWeg, schlecht = 0, 0, 0, {}
local punkte, abgeschnitten, abKarten = 0, 0, {}
local seitenPunkte, notPunkte = 0, 0
for i = 1, #D.KARTEN do
	Karten.bauen(i)
	-- Kein Start- oder Randpunkt in einer abgeschlossenen Ecke (Haus ohne Tür): Von jedem muss ein Weg zum ersten Startpunkt führen.
	-- Sonst startet dort ein Bot, findet nie heraus und läuft an der Wand hin und her.
	local anker = Karten.feld(Karten.startpunkt())
	local ab = 0
	for nr = 1, 400 do
		local p = if nr <= 300 then Karten.startpunkt() else Karten.randpunkt()
		punkte += 1
		if not Karten.wegpunkt(anker, p) then ab += 1 end
	end
	abgeschnitten += ab
	if ab > 0 then table.insert(abKarten, D.KARTEN[i].n .. " " .. ab) end
	-- Team-Seiten: Auf jeder Seite der Karte findet sich ein Startpunkt (sonst fiele das Spiel auf den Notpunkt in der Kartenmitte zurück)
	for seite = 0, 1 do
		for _ = 1, 60 do
			local sp0 = Karten.startpunkt(seite)
			seitenPunkte += 1
			if sp0.X == 0 and sp0.Z == 0 then notPunkte += 1 end
		end
	end
	for _ = 1, 12 do
		local a, b = Karten.startpunkt(), Karten.startpunkt()
		laeufe += 1
		local punkt, laenge = Karten.wegpunkt(Karten.feld(b), a)
		if not punkt then
			ohneWeg += 1
		else
			local pos = a
			local zeit, grenze = 0, math.max(laenge, (b - a).Magnitude) / 17 * 1.6 + 4
			local da = false
			while zeit < grenze do
				local flach = M.Vector3.new(b.X - pos.X, 0, b.Z - pos.Z)
				if flach.Magnitude < 3 then
					da = true
					break
				end
				local ziel = if Karten.geradeFrei(pos, b) then b else (Karten.wegpunkt(Karten.feld(b), pos))
				if not ziel then break end
				local r = M.Vector3.new(ziel.X - pos.X, 0, ziel.Z - pos.Z)
				if r.Magnitude > 0.01 then
					r = r.Unit * (17 * 0.05)
					pos = M.schritt(pos, r.X, r.Z, false)
				end
				zeit += 0.05
			end
			if da then angekommen += 1 else table.insert(schlecht, D.KARTEN[i].n .. string.format(" (von %.0f/%.0f nach %.0f/%.0f, steckt bei %.0f/%.0f)", a.X, a.Z, b.X, b.Z, pos.X, pos.Z)) end
		end
	end
end
fehlerZeigen("Wegenetz")
pruefe("Wegenetz: Kein Start- oder Randpunkt liegt in einer abgeschlossenen Ecke (von jedem führt ein Weg zu den anderen)", abgeschnitten == 0 and punkte == #D.KARTEN * 400,
	abgeschnitten .. " von " .. punkte .. " Punkten abgeschnitten" .. (if #abKarten > 0 then ": " .. table.concat(abKarten, ", ") else ""))
pruefe("Wegenetz: Auf beiden Team-Seiten jeder Karte gibt es Startpunkte (nie der Notpunkt in der Mitte)", notPunkte == 0 and seitenPunkte == #D.KARTEN * 120, notPunkte .. " von " .. seitenPunkte)
pruefe("Wegenetz: Läufer kommen auf allen 20 Karten um die Hindernisse ans Ziel", angekommen == laeufe and ohneWeg == 0,
	angekommen .. " von " .. laeufe .. " angekommen, " .. ohneWeg .. " ohne Weg" .. (if #schlecht > 0 then ", nicht angekommen auf: " .. table.concat(schlecht, ", ") else ""))

-- Kisten-Animation (am Ende, weil sie Spielzeit braucht: die Pause vor dem ersten Match ist nur 8 s lang)
do
	local film = Gui.kistenFilm
	local p = Spielstand.von(ich)
	local function tu(...) Aktion:FireServer(...) end
	for _, d in film:GetDescendants() do
		if d.ClassName == "TextButton" and d.Text == "Weiter" and not rawget(d, "_weg") then d.Activated:Fire() end
	end
	local vorher = Gui.kisteLetzte
	p.boxes.t = 1
	Gui.kistenTempo = 0.05 -- Test-Tempo (gilt für den ganzen Film, darum schon vor dem Öffnen)
	tu("kiste", "t")
	M.lauf(0.02)
	local K = Gui.kisteLetzte
	pruefe("Kisten-Animation: frisch geöffnete Titan-Kiste kommt beim Spieler an", K ~= vorher and K ~= nil and K.art == "t", K and (K.name .. ", " .. #K.inhalt .. " Gewinne"))
	local function zaehle(): number
		local n = 0
		for _, d in film:GetDescendants() do
			if d.Name == "Gewinn" and not rawget(d, "_weg") then n += 1 end
		end
		return n
	end
	local function knopfMit(t: string): any
		for _, d in film:GetDescendants() do
			if d.ClassName == "TextButton" and d.Text == t and not rawget(d, "_weg") then return d end
		end
		return nil
	end
	local sicht = film ~= nil and film.Visible
	local frueh = zaehle()
	M.lauf(2)
	fehlerZeigen("Kisten-Animation läuft")
	local alle = zaehle()
	local weiter = knopfMit("Weiter")
	pruefe("Kisten-Animation: erscheint beim Öffnen, zeigt erst Wackeln, dann jeden Gewinn einzeln, am Ende „Weiter“", sicht and frueh == 0 and alle == #K.inhalt and weiter ~= nil, "sichtbar " .. tostring(sicht) .. ", früh " .. frueh .. ", am Ende " .. alle .. " von " .. #K.inhalt)
	if weiter then weiter.Activated:Fire() end
	pruefe("Kisten-Animation: „Weiter“ schließt sie", not film.Visible and zaehle() == 0)
	p.boxes.m = 1
	tu("kiste", "m")
	M.lauf(0.02)
	local ueb = knopfMit("")
	if ueb then ueb.Activated:Fire() end
	M.lauf(1)
	fehlerZeigen("Kisten-Animation überspringen")
	pruefe("Kisten-Animation: Tippen überspringt, alle Gewinne und „Weiter“ sind sofort da", film.Visible and zaehle() == #Gui.kisteLetzte.inhalt and knopfMit("Weiter") ~= nil, zaehle() .. " von " .. #Gui.kisteLetzte.inhalt)
	local w2 = knopfMit("Weiter")
	if w2 then w2.Activated:Fire() end
	-- Kleiner Bildschirm (Handy quer, 640×360): alle Gewinn-Karten samt „Weiter“ müssen ins Bild passen
	local kam: any = M.workspace.CurrentCamera
	kam.ViewportSize = M.Vector2.new(640, 360)
	p.boxes.t = 1
	tu("kiste", "t")
	M.lauf(0.02)
	Gui.kistenTempo = 0.05
	M.lauf(2)
	local zelle: any = nil
	for _, d in film:GetDescendants() do
		if d.Name == "Zelle" and not rawget(d, "_weg") then zelle = d break end
	end
	local nn = #Gui.kisteLetzte.inhalt
	if zelle then
		local sp = zelle.Parent:GetAttribute("Spalten") or 2
		local zl = math.ceil(nn / sp)
		local oben = zelle.Parent.Position.a[3] * 360
		local unten = oben + zl * (zelle.Size.a[2] + 8) - 8
		pruefe("Kisten-Animation auf kleinem Bildschirm (640×360): Karten, Glücksleiste und „Weiter“ passen ins Bild", unten <= 0.96 * 360 - 34 - 26 + 1 and zelle.Size.a[1] * sp + 8 <= 640 and zelle.Size.a[2] >= 24 and zaehle() == nn and knopfMit("Weiter") ~= nil,
			"Unterkante " .. math.floor(unten) .. " px von " .. math.floor(0.96 * 360 - 34) .. ", Zelle " .. zelle.Size.a[1] .. "×" .. zelle.Size.a[2] .. ", " .. zaehle() .. " von " .. nn)
	else
		pruefe("Kisten-Animation auf kleinem Bildschirm: Gewinne erscheinen", false, "keine Zelle")
	end
	local w3 = knopfMit("Weiter")
	if w3 then w3.Activated:Fire() end
	kam.ViewportSize = M.Vector2.new(1280, 720)
	-- Kisten kaufen (R-1.1): Preis, Fünferpack, zu wenig Coins, Unsinn; „kaufen und öffnen“ in einem Zug
	local FF = geladen["shared/Fortschritt"]
	p.coins, p.boxes.b, p.boxes.g, p.boxes.m, p.boxes.t = 10000, 0, 0, 0, 0
	tu("kisteKauf", "b", 1)
	local c1, b1 = p.coins, p.boxes.b
	tu("kisteKauf", "g", 5)
	local c2, g2 = p.coins, p.boxes.g
	for _, x in { "t", "x", 7, {}, true } do tu("kisteKauf", x, 1) end
	tu("kisteKauf", "m", 2)
	tu("kisteKauf", "m", -5)
	local c3 = p.coins
	p.coins = 399
	tu("kisteKauf", "b", 1)
	pruefe("Kisten kaufen: Blechkiste 400 Coins, Fünferpack Große Kiste 5.400 statt 6.000, Titan und Unsinn abgelehnt, ohne Coins kein Kauf",
		c1 == 9600 and b1 == 1 and c2 == 9600 - 5400 and g2 == 5 and FF.kistenPreis("m", 5) == 18000 and p.boxes.t == 0 and c3 == c2 and p.boxes.m == 0 and p.coins == 399 and p.boxes.b == 1,
		c1 .. " / " .. c2 .. " / " .. c3 .. " / " .. p.coins .. ", Kisten b" .. p.boxes.b .. " g" .. p.boxes.g .. " m" .. p.boxes.m .. " t" .. p.boxes.t)
	-- Glücksleiste: füllt sich je Kiste, bei voller Leiste kommt ein episches oder legendäres Teil dazu
	M.lauf(0.4)
	p.coins, p.kg = 5000, 0
	p.boxes.b, p.boxes.g, p.boxes.m = 0, 0, 0
	local letzte = Gui.kisteLetzte
	for _, x in { "t", "x", 7, {} } do tu("kisteJetzt", x) end
	tu("kisteJetzt", "b")
	M.lauf(0.02)
	local K1 = Gui.kisteLetzte
	local ok1 = K1 ~= letzte and K1.art == "b" and p.coins >= 4600 and p.boxes.b == 0 and p.kg == 1 and K1.glueckVor == 0 and K1.glueck == 1 and K1.glueckVoll == 40 and K1.bonus == false and K1.preis == 400
	p.kg = 37
	p.boxes.g = 2
	local skinsVor = 0
	for _ in p.skins do skinsVor += 1 end
	tu("kiste", "g")
	M.lauf(0.02)
	local K2 = Gui.kisteLetzte
	local bonusZeile: any = nil
	for _, x in K2.inhalt do
		if x.bonus then bonusZeile = x end
	end
	pruefe("Glücksleiste: „kaufen und öffnen“ zählt +1, Große Kiste +3; volle Leiste gibt ein episches oder legendäres Teil dazu (oder 2.000 Coins) und beginnt neu",
		ok1 and K2.bonus == true and p.kg == 0 and K2.glueck == 0 and K2.glueckVor == 37 and K2.rest == 1 and bonusZeile ~= nil and (bonusZeile.selten == "e" or bonusZeile.selten == "l" or bonusZeile.text == "2000 Coins"),
		"erste: " .. tostring(ok1) .. ", Leiste " .. tostring(p.kg) .. ", Bonus " .. tostring(bonusZeile and bonusZeile.text))
	Gui.kistenTempo = 0.05
	M.lauf(2)
	fehlerZeigen("Kisten-Film mit Glücksbonus")
	local nochmal: any = nil
	for _, d in film:GetDescendants() do
		if d.Name == "Nochmal" and not rawget(d, "_weg") then nochmal = d end
	end
	local leisteDa = false
	for _, d in film:GetDescendants() do
		if d.Name == "Gluecksleiste" and not rawget(d, "_weg") then leisteDa = true end
	end
	pruefe("Kisten-Film: zeigt alle Gewinne samt Bonus, die Glücksleiste und „Nochmal öffnen“, solange Kisten da sind", zaehle() == #K2.inhalt and leisteDa and nochmal ~= nil and nochmal.Text == "Nochmal öffnen (1)", zaehle() .. " von " .. #K2.inhalt)
	if nochmal then
		Gui.klickZeit = -1
		nochmal.Activated:Fire()
		M.lauf(0.02)
	end
	pruefe("Kisten-Film: „Nochmal öffnen“ öffnet sofort die nächste Kiste", Gui.kisteLetzte ~= K2 and p.boxes.g == 0 and film.Visible, tostring(p.boxes.g))
	M.lauf(2)
	local w4 = knopfMit("Weiter")
	if w4 then
		Gui.klickZeit = -1
		w4.Activated:Fire()
	end
	-- Beschädigter Stand: die Leiste bleibt eine Zahl im gültigen Bereich
	local ok3 = FF.glueckTeil(function() return true end) == nil and type(FF.glueckTeil(function() return false end)) == "number"
	pruefe("Glücksleiste: ohne freie epische/legendäre Teile gibt es keins (dann Coins), sonst immer eines", ok3)
	Gui.kistenTempo = 1
end

-- Ergebnis-Bildschirm: Hinweis, wofür die Coins reichen, mit Knopf zu den Kisten
do
	local sAlt, pAlt = Gui.stand, Gui.profil
	local s2 = table.clone(sAlt)
	s2.phase, s2.wartet, s2.rest, s2.sieger = "ende", true, 10, "Tester" -- (in der Pause danach sagt es die eine Karte der Startseite)
	s2.wahl, s2.stimmen = sAlt.wahl or {}, sAlt.stimmen or {}
	s2.ergebnis = { teile = { { "Abschüsse", 120 } }, zaehlt = true, xp = 120, coins = 80, punkte = 3, levelVor = 1, levelNach = 1 }
	Gui.stand = s2
	local function hinweis(coins: number, kisten: number): (string, any)
		local p2 = table.clone(pAlt)
		p2.coins = coins
		p2.boxes = { b = kisten, g = 0, m = 0, t = 0 }
		p2.geschenk = nil -- das Tagesgeschenk hat seine eigene Prüfung weiter unten
		p2.sammler = nil -- die Sammler-Stufen ebenso
		Gui.profil = p2
		Gui.menu(true, "spielen")
		for _, d in pg:GetDescendants() do
			if d.Name == "KistenHinweis" and not rawget(d, "_weg") then
				local kopf, knopfH = "", nil
				for _, x in d:GetDescendants() do
					if x.ClassName == "TextLabel" and kopf == "" then kopf = x:GetAttribute("TextDe") or x.Text end
					if x.ClassName == "TextButton" then knopfH = x end
				end
				return kopf, knopfH
			end
		end
		return "", nil
	end
	local arm = hinweis(100, 0)
	local reich = hinweis(1500, 0)
	local function marke(): string
		for _, d in pg:GetDescendants() do
			if d.Name == "Hinweis" and d.Parent.Name == "Bereich_kisten" and d.Visible and not rawget(d, "_weg") then return d.Text end
		end
		return ""
	end
	local markeLeer = marke()
	local voll, knopfH = hinweis(1500, 2)
	local markeZwei = marke()
	if knopfH then
		Gui.klickZeit = -1
		knopfH.Activated:Fire()
	end
	local dort = Gui.reiter == "kisten"
	Gui.stand, Gui.profil = sAlt, pAlt
	Gui.menu(true, "spielen")
	fehlerZeigen("Kisten-Hinweis")
	pruefe("Ergebnis-Bildschirm: zeigt, wie viele Coins zur Blechkiste fehlen, welche Kiste man sich leisten kann und ungeöffnete Kisten – der Knopf führt zu den Kisten",
		string.find(arm, "fehlen noch Coins: 300", 1, true) ~= nil and string.find(reich, geladen["shared/Fortschritt"].D.KISTEN.g.n, 1, true) ~= nil and string.find(voll, "Ungeöffnete Kisten: 2", 1, true) ~= nil and dort,
		arm .. " | " .. reich .. " | " .. voll)
	pruefe("Menü: Der Hauptpunkt „Kisten“ trägt eine Marke mit der Zahl der ungeöffneten Kisten (ohne Kisten keine Marke)", markeLeer == "" and markeZwei == "2", "„" .. markeLeer .. "“ / „" .. markeZwei .. "“")
end

-- Fortschritt spürbar (Lohn, Seiten, Buehne, Kiste, Rang): Sofort-Punkte, Vorschau ohne Doppelzählung, Belohnung am Matchende, Kacheln, Film
do
	local Lohn, ZZ, FF = geladen["client/Lohn"], geladen["shared/Ziele"], geladen["shared/Fortschritt"]
	local Buehne, Werk, Rang = geladen["client/Buehne"], geladen["client/Werk"], geladen["client/Rang"]
	local Leistung0 = geladen["client/Leistung"]
	local RR = geladen["shared/Regeln"]
	local sAlt, pAlt = Gui.stand, Gui.profil
	local function alle(wurzel: any, name: string?, klasse: string?): { any }
		local l = {}
		for _, d in wurzel:GetDescendants() do
			if not rawget(d, "_weg") and (name == nil or d.Name == name) and (klasse == nil or d.ClassName == klasse) then table.insert(l, d) end
		end
		return l
	end
	local function hat(wurzel: any, t: string): any
		for _, d in alle(wurzel) do
			if (d.ClassName == "TextLabel" or d.ClassName == "TextButton") and string.find(d:GetAttribute("TextDe") or d.Text, t, 1, true) then return d end
		end
		return nil
	end
	local function druecke(k: any)
		Gui.klickZeit = -1
		k.Activated:Fire()
	end
	-- 0) Echte Matches aus dem Ablauf: Vorschau gegen Gutschrift
	do
		local gut, n0, was = 0, 0, {}
		for _, v in Lohn.verlauf do
			if v.xp then
				n0 += 1
				if v.vorschau <= v.xp * 1.05 + 12 then gut += 1 end
				table.insert(was, v.modus .. " " .. v.vorschau .. "/" .. v.xp)
			end
		end
		pruefe("Lohn: In den gespielten Matches lag die laufende Vorschau nie über der Gutschrift des Servers (der Sieg-Bonus kommt erst am Ende dazu)", n0 > 0 and gut == n0, gut .. " von " .. n0 .. ": " .. table.concat(was, ", "))
	end
	-- 1) Sofort-Punkte und Vorschau
	Gui.menu(false)
	local function platz(k: number, punkte: number): any
		return { uid = ich.UserId, name = "Tester", farbe = M.Color3.new(1, 1, 1), k = k, t = 0, punkte = punkte, stufe = 1 }
	end
	local spiel = { phase = "spiel", modus = "dm", modusName = "Deathmatch", runde = 0, rest = 100, tafel = { platz(0, 0) } }
	local pause = { phase = "pause", modus = "dm", rest = 10, tafel = {} }
	local p1 = table.clone(pAlt)
	p1.xp, p1.pr, p1.prestigeGeht = 200, 0, false
	p1.level, p1.cur, p1.need = RR.level(200)
	p1.gesamt = p1.level
	p1.aufgaben = { { n = FF.D.TAGES[8].n, v = 10, ist = 7, lohn = "35 Coins", fertig = false, woche = false } }
	Gui.profil = p1
	ich:SetAttribute("Mitspieler", nil) -- vom Match davor mit mehreren Menschen; hier zählt die Tafel
	ich:SetAttribute("Menschen", nil)
	Lohn.stand(pause, spiel)
	table.clear(Lohn.letzte)
	local ab = { taeterId = ich.UserId, taeter = "Tester", opferId = 5, opfer = "Bot", kopf = true, serie = 1 }
	Gui.abschuss(ab)
	local erste = table.concat(Lohn.letzte, " | ")
	Gui.abschuss({ taeterId = 77, taeter = "X", opferId = 5, opfer = "Bot", serie = 9 })
	Gui.abschuss({ taeterId = 77, taeter = "X", opferId = ich.UserId, opfer = "Tester", serie = 9 })
	local fremd = #Lohn.letzte
	Gui.abschuss({ taeterId = ich.UserId, taeter = "Tester", opferId = 5, opfer = "Bot", serie = 2 })
	Gui.abschuss({ taeterId = ich.UserId, taeter = "Tester", opferId = 5, opfer = "Bot", serie = 3 })
	Gui.treffer({ dmg = 120 })
	Gui.treffer({ dmg = 0 / 0 })
	pruefe("Lohn: Abschuss und Kopfschuss zeigen sofort +25 XP und +15 XP, die dritte Serie +20 XP, volle 100 Schaden +8 XP; fremde Abschüsse und der eigene Tod zeigen nichts",
		erste == "+25 XP Abschuss | +15 XP Kopfschuss" and fremd == 2 and Lohn.letzte[#Lohn.letzte - 1] == "+20 XP Serie ×3" and Lohn.letzte[#Lohn.letzte] == "+8 XP Schaden", erste .. " … " .. tostring(Lohn.letzte[#Lohn.letzte - 1]) .. " | " .. tostring(Lohn.letzte[#Lohn.letzte]))
	local soll = FF.belohnung({ modus = "dm", k = 3, hs = 1, d = 120, bs = 3, r = 0, t = 0, online = false }).xp -- in der Tafel steht nur ein echter Spieler
	pruefe("Lohn: Die Vorschau ist genau die Rechnung des Servers (3 Abschüsse, 1 Kopfschuss, Serie 3, 120 Schaden)", Lohn.vorschauXp() == soll and soll >= 120, Lohn.vorschauXp() .. " / " .. soll)
	pruefe("Lohn: Die Aufgabe „10 Abschüsse“ meldet sich mitten im Match", hat(Lohn.tafel, "10/10") ~= nil or hat(Lohn.tafel, "8/10") ~= nil, Lohn.tafelKopf:GetAttribute("TextDe") or Lohn.tafelKopf.Text)
	Lohn.stand(spiel, spiel)
	local balkenVor = Lohn.xpText:GetAttribute("TextDe") or Lohn.xpText.Text
	local kl = table.clone(spiel)
	kl.modus, kl.tafel = "kl", { platz(0, 1) }
	Lohn.live.modus = "kl"
	Lohn.stand(spiel, kl)
	local runde = Lohn.letzte[#Lohn.letzte]
	Lohn.live.modus, Lohn.live.r = "dm", 0
	pruefe("Lohn: Rundensieg in Klassik gibt sofort +49 XP", runde == "+49 XP Rundensieg", runde)
	-- 2) Abrechnung kommt: Vorschau weg, nichts zählt doppelt
	local erg = { teile = { { "Abschüsse ×3", 75 }, { "Kopfschüsse ×1", 15 }, { "Beste Serie: 3", 20 }, { "Schaden 120", 10 } }, xp = 120, coins = 64, zaehlt = true, medaille = 3, punkte = 60, levelVor = p1.level, levelNach = p1.level + 1, sieg = true, k = 3, t = 0, aufgaben = {}, extras = {} }
	local p2 = table.clone(p1)
	p2.xp = 320
	p2.level, p2.cur, p2.need = RR.level(320)
	p2.gesamt = p2.level
	erg.levelVor, erg.levelNach = p1.level, p2.level
	Gui.profilNeu(p2)
	pruefe("Lohn: Nach der Gutschrift ist die Vorschau 0, der Balken zeigt nur den Stand des Servers (nichts doppelt)",
		Lohn.vorschauXp() == 0 and string.find(balkenVor, "+" .. soll .. " XP", 1, true) ~= nil and string.find(Lohn.xpText:GetAttribute("TextDe") or Lohn.xpText.Text, FF.punkte(p2.cur) .. " / " .. FF.punkte(p2.need), 1, true) ~= nil and Lohn.lvLinks.Text == tostring(p2.level),
		balkenVor .. " → " .. Lohn.xpText.Text)
	-- 3) Belohnung am Matchende
	local ende = { phase = "ende", modus = "dm", modusName = "Deathmatch", rest = 12, tafel = {}, mitte = { 100, 60 }, ergebnis = erg }
	Gui.stand = ende
	Lohn.tempo = 0.25
	Lohn.stand(spiel, ende)
	local schau = Lohn.schau
	-- Hier läuft keine Rangliste (die kommt nur im echten Ablauf): Die Belohnung wartet erst und kommt nach 11,5 s trotzdem
	local gewartet = not schau.Visible
	for _ = 1, 60 do
		if schau.Visible then break end
		M.lauf(0.2)
		Gui.stand = ende
	end
	pruefe("Lohn: Ohne Meldung der Rangliste kommt die Belohnung nach höchstens 12 s trotzdem", gewartet and schau.Visible)
	local da = schau.Visible
	local gesehen: { [string]: boolean } = {}
	for _ = 1, 160 do
		M.lauf(0.02)
		Gui.stand = ende
		for _, x in { "Aufstieg", "Neues", "Scheibe", "Posten", "Konfetti" } do
			if #alle(schau, x) > 0 then gesehen[x] = true end
		end
		if hat(schau, "Glock") then gesehen.Glock = true end
		if Lohn.fertig then break end
	end
	fehlerZeigen("Belohnung am Matchende")
	local fast = alle(schau, "Fast")[1]
	pruefe("Lohn: Matchende zeigt Posten, Medaille, Level-Aufstieg mit Strahlen/Konfetti und der neuen Waffe (Glock ab Level 3), dann „Nächstes Match“",
		da and Lohn.fertig and gesehen.Posten and gesehen.Scheibe and gesehen.Aufstieg and gesehen.Konfetti and gesehen.Neues and gesehen.Glock and hat(schau, "Nächstes Match") ~= nil and hat(schau, "+120 XP") ~= nil and hat(schau, "64 Coins") ~= nil and fast ~= nil and #fast.Text > 5,
		"Level " .. erg.levelVor .. " → " .. erg.levelNach .. ", Hinweis: " .. tostring(fast and (fast:GetAttribute("TextDe") or fast.Text)))
	pruefe("Lohn: Klänge für Medaille und Aufstieg wurden verlangt", (Werk.gespielt.medaille or 0) >= 1 and (Werk.gespielt.levelauf or 0) >= 1)
	local w = hat(schau, "Nächstes Match")
	if w then druecke(w) end
	pruefe("Lohn: „Nächstes Match“ schließt die Tafel und zeigt die Abstimmung", not schau.Visible and Gui.menuOffen and Gui.reiter == "spielen" and M.coreGui.Chat == false,
		tostring(schau.Visible) .. " / " .. tostring(Gui.menuOffen) .. " / " .. tostring(Gui.reiter) .. " / Chat " .. tostring(M.coreGui.Chat))
	-- Überspringen und Aufräumen
	Lohn.tempo = 1
	Gui.stand = ende
	local ohneAufstieg = table.clone(erg)
	ohneAufstieg.levelNach = ohneAufstieg.levelVor
	Lohn.zeigen(ohneAufstieg)
	M.lauf(0.05)
	druecke(alle(schau, "BelohnungTipp")[1])
	M.lauf(0.3)
	pruefe("Lohn: Ein Tipp überspringt die Zählung, alles steht sofort da", Lohn.fertig and hat(schau, "+120 XP") ~= nil and hat(schau, "Nächstes Match") ~= nil)
	Lohn.stand(ende, spiel)
	pruefe("Lohn: Beginnt das nächste Match, ist die Tafel weg", not schau.Visible)
	Lohn.stand(spiel, pause)
	local halb = { phase = "pause", modus = "dm", rest = 18, tafel = {}, ergebnis = erg }
	Gui.stand = halb
	Lohn.zeigen(ohneAufstieg)
	M.lauf(0.05)
	druecke(alle(schau, "BelohnungTipp")[1])
	local zuNach = -1
	for i = 1, 40 do
		M.lauf(0.25)
		Gui.stand = halb
		if not schau.Visible then
			zuNach = i * 0.25
			break
		end
	end
	pruefe("Lohn: In der Pause geht die Tafel von selbst zu – die Abstimmung bleibt frei", zuNach > 0 and zuNach <= 6.5, zuNach .. " s")
	fehlerZeigen("Belohnung schließen")
	-- 4) Menü mit Bildern
	Gui.stand = sAlt
	local ps = Spielstand.von(ich)
	local MDD = geladen["shared/ModellDaten"]
	local waffen = 0
	for _, x in D.WAFFEN do
		if not x.gg then waffen += 1 end
	end
	local coins0, xp0, pr0, wf0, wp0 = ps.coins, ps.xp, ps.pr, table.clone(ps.wf), table.clone(ps.wp)
	-- Meisterschaft leeren: Je nach Saat hat die Testperson vorher 5 Glock-Abschüsse, dann trägt die Vorschau schon einen Lack („w2|…|l1“)
	local mw0 = ps.mw
	ps.mw = {}
	ps.pr, ps.xp, ps.coins, ps.wf = 0, RR.xpBedarf(1) + RR.xpBedarf(2) + 1, 100000, { blaster = true }
	ps.wp[1] = 1
	Spielstand.senden(ich)
	Gui.menu(true, "arsenal")
	M.lauf(0.4)
	if not Gui.menuOffen then -- genau jetzt begann ein Match, das schließt das Menü
		Gui.menu(true, "arsenal")
		M.lauf(0.4)
	end
	fehlerZeigen("Arsenal mit Bildern")
	local tafel = Gui.seiten.tafel
	local function kachel(name: string): any
		for _, k in alle(pg, "Kachel") do
			for _, x in k:GetChildren() do
				if x.ClassName == "TextLabel" and (x:GetAttribute("TextDe") or x.Text) == name then return k end
			end
		end
		return nil
	end
	local kacheln, bilder = #alle(pg, "Kachel"), #alle(pg, nil, "ViewportFrame")
	local kMp5, kGlock = kachel("MP5"), kachel("Glock")
	druecke(kMp5)
	local gesperrt = hat(tafel, "ab Level 8") ~= nil and hat(kMp5, "ab Level 8") ~= nil and #alle(kMp5, "Wert_schloss") == 1
	druecke(kGlock)
	local nurSchau = ps.wf.glock == nil and ps.coins == 100000 and Gui.seiten.buehne.schluessel() == "w2" and #alle(tafel, nil, "TextButton") == 1 and #alle(tafel, "Wert1") == 1
	local kauf = alle(tafel, "Kaufen")[1]
	druecke(kauf)
	M.lauf(0.05)
	pruefe("Menü: Arsenal zeigt je Waffe eine Kachel mit 3D-Bild, gesperrte mit „ab Level 8“", kacheln == waffen and bilder >= waffen + 1 and gesperrt, kacheln .. " Kacheln, " .. bilder .. " Bilder")
	pruefe("Menü: Kachel antippen zeigt nur die Vorschau mit Vergleichsbalken, erst der Knopf kauft", nurSchau and ps.wf.glock == true and ps.coins == 100000 - 2500, tostring(nurSchau) .. ", Coins " .. ps.coins)
	-- Seltenheit, Preis und Hinweis im Arsenal
	do
		local FARB, NAMEN = geladen["client/Werk"].seltenFarbe, geladen["client/Werk"].seltenName
		local SOLL = { blaster = "c", glock = "c", mp5 = "u", pump = "u", ak47 = "r", m4 = "r", deagle = "e", sniper = "e", lmg = "l" }
		local auf0 = ps.auf
		ps.auf = {}
		ps.wf, ps.xp = { blaster = true, glock = true }, RR.xpBedarf(1)
		Spielstand.senden(ich)
		local falsch, ohnePreis, gezaehlt = "", "", 0
		for _, touch in { false, true } do
			local touch0 = Gui.touch
			Gui.touch = touch
			Gui.menu(true, "arsenal")
			M.lauf(0.4)
			for _, x in D.WAFFEN do
				local k = kachel(x.n)
				if not k then continue end
				local ra = SOLL[x.id]
				local schild, f = hat(k, NAMEN(ra)), k:GetAttribute("Farbe")
				if not schild or not f or f.R ~= FARB(ra).R or f.G ~= FARB(ra).G or f.B ~= FARB(ra).B then falsch ..= x.id .. " " end
				if x.lv > 2 and not ps.wf[x.id] then
					gezaehlt += 1
					if not hat(k, "ab Level " .. x.lv) or not hat(k, Gui.zahl(x.p) .. " Coins") then ohnePreis ..= x.id .. " " end
				end
			end
			Gui.touch = touch0
		end
		druecke(kachel("AK-47"))
		local tafelGut = hat(tafel, NAMEN("r")) ~= nil and hat(tafel, "ab Level 18 · " .. Gui.zahl(D.WAFFEN[5].p) .. " Coins") ~= nil
		pruefe("Seltenheit: Jede Waffe trägt Farbe und Wort wie bei den Skins (Kachel und Vorschau)", falsch == "" and hat(tafel, NAMEN("r")) ~= nil, falsch)
		pruefe("Arsenal: Gesperrte Waffen nennen Level und Preis (Kachel und Vorschau)", ohnePreis == "" and gezaehlt >= 7 and tafelGut, ohnePreis .. gezaehlt)
		-- Aufsätze, Westen, Helm: Zeile mit Bild, Wort und bei Gesperrtem dem Preis
		local function zeile(name: string): any
			for _, l in alle(pg, nil, "TextLabel") do
				if (l:GetAttribute("TextDe") or l.Text) == name and l.Parent and l.Parent:IsA("Frame") then return l.Parent end
			end
			return nil
		end
		local schlecht = ""
		local function pruef(name: string, ra: string, lv: number, preis: number)
			local z = zeile(name)
			if not z or not hat(z, NAMEN(ra)) then
				schlecht ..= name .. " ohne " .. NAMEN(ra) .. "; "
			elseif lv > 2 and not (hat(z, "ab Level " .. lv) and hat(z, Gui.zahl(preis) .. " Coins")) then
				schlecht ..= name .. " ohne Preis; "
			end
		end
		for _, platz in D.AUFSATZ_PLATZ do
			for i = 1, 3 do pruef(D.AUFSATZ[platz][i + 1].n, ({ "c", "u", "r" })[i], D.AUFSATZ[platz][i + 1].lv, RR.aufsatzPreis(ps.wp[1], platz, i)) end
		end
		for i = 1, 3 do pruef(D.WESTE[i + 1].n, ({ "u", "r", "e" })[i], D.WESTE[i + 1].lv, D.WESTE[i + 1].p) end
		pruef(D.HELM[2].n, "r", D.HELM[2].lv, D.HELM[2].p)
		pruefe("Seltenheit und Preis auch bei allen 12 Aufsätzen, 3 Westen und dem Helm", schlecht == "", schlecht)
		pruefe("Arsenal: Eine Zeile sagt, wo die eigene Waffe zählt", hat(pg, "Deine Waffe zählt in Deathmatch, Team-Deathmatch und Zombies. Weste und Helm auch im Raketenkrieg.") ~= nil and #alle(pg, "Kachel") == waffen)
		ps.auf = auf0
	end
	Gui.menu(true, "skins")
	M.lauf(1.2)
	fehlerZeigen("Skins mit Bildern")
	local aktiv = Buehne.aktiv()
	local sk = kachel("Krone")
	local hutVor = ps.hut
	if sk then druecke(sk) end
	pruefe("Menü: Skins und Hüte als Kacheln (" .. sichtbareSkins(ich) .. " + " .. #MDD.HUETE .. " + „Ohne Hut“), höchstens " .. Buehne.hoechstens() .. " Bilder gleichzeitig; Antippen probiert den Hut nur an",
		#alle(pg, "Kachel") == sichtbareSkins(ich) + #MDD.HUETE + 1 and aktiv > 5 and aktiv <= Buehne.hoechstens() and ps.hut == hutVor and string.find(Gui.seiten.buehne.schluessel(), "|7|", 1, true) ~= nil and #MDD.HUETE >= 27, #alle(pg, "Kachel") .. " Kacheln, " .. aktiv .. " Bilder, Bühne " .. Gui.seiten.buehne.schluessel())
	local nahK = Gui.seiten.buehne.schluessel()
	local bo = kachel(D.SKINS[2].n)
	if bo then druecke(bo) end
	local fernK = Gui.seiten.buehne.schluessel()
	-- „Niedrig“: Auch dort bekommt jede sichtbare Kachel ihr Bild, nicht nur die ersten zehn
	do
		local stufe0 = Leistung0.stufe
		Leistung0.stufe = 1
		Gui.menu(true, "arsenal")
		M.lauf(0.2)
		Gui.menu(true, "skins")
		M.lauf(3)
		local n, imFenster, leer = Buehne.aktiv(), 0, 0
		for _, k in alle(pg, "Kachel") do
			local f: any = k:FindFirstAncestorOfClass("ScrollingFrame")
			local y = k.AbsolutePosition.Y - f.AbsolutePosition.Y
			if y + k.AbsoluteSize.Y > 0 and y < f.AbsoluteSize.Y then
				imFenster += 1
				if #alle(k, nil, "ViewportFrame") == 0 then leer += 1 end
			end
		end
		Leistung0.stufe = stufe0
		pruefe("Menü auf „Niedrig“: sichtbare Skin-Kacheln bleiben nicht leer", imFenster >= 12 and leer == 0 and n >= imFenster and n <= 26, imFenster .. " Kacheln im Fenster, " .. leer .. " davon leer, " .. n .. " Bilder")
		Gui.menu(true, "skins")
		M.lauf(0.6)
		-- Dunkle Skins spiegeln im Menü nicht den grauen Himmel, und Schwarz bleibt erkennbar
		local m = M.inst("Model", "Probe")
		local lackName = next(geladen["shared/SkinBild"].LACK)
		local t1, t2 = M.inst("Part", lackName), M.inst("Part", lackName)
		t1.Material, t1.Reflectance, t1.Color = M.Enum.Material.SmoothPlastic, 0.5, M.Color3.fromRGB(12, 10, 24)
		t2.Material, t2.Reflectance, t2.Color = M.Enum.Material.Metal, 0.4, M.Color3.fromRGB(200, 160, 40)
		t1.Parent, t2.Parent = m, m
		Buehne.menueLack(m)
		local _, _, v = t1.Color:ToHSV()
		pruefe("Menü: dunkle Skins sind hell genug und spiegeln keinen grauen Himmel", t1.Reflectance == 0 and v > 0.3 and t2.Reflectance > 0 and t2.Reflectance < 0.4, string.format("%.2f hell, Glanz %.2f / %.2f", v, t1.Reflectance, t2.Reflectance))
		m:Destroy()
		-- Kopfzeile: Coins und Juwelen als Bild mit Zahl
		local g = alle(pg, "Geld")[1]
		pruefe("Menü: Oben stehen Level, Münze und Juwel als Bild mit Zahl", g ~= nil and #alle(g, "Wert_c") == 1 and #alle(g, "Wert_gem") == 1 and hat(g, Werk.zahl and Werk.zahl(ps.coins) or FF.punkte(ps.coins)) ~= nil)
		-- Handy quer: Bild der Waffe bekommt Platz, die Balken weichen
		local kamH: any = M.workspace.CurrentCamera
		local gross = kamH.ViewportSize
		kamH.ViewportSize = M.Vector2.new(740, 340)
		Gui.menu(true, "arsenal")
		M.lauf(0.2)
		local ta = Gui.seiten.tafel
		local info = alle(ta, "Info")[1]
		local klein = info and info.Size.a[4] or 999
		local balken = #alle(ta, "Wert1")
		kamH.ViewportSize = gross
		Gui.menu(true, "skins")
		Gui.menu(true, "arsenal")
		M.lauf(0.2)
		info = alle(Gui.seiten.tafel, "Info")[1]
		pruefe("Handy quer: Neben der Waffe stehen nur Name und Knopf, das Bild hat Platz", klein <= 60 and balken == 0 and info ~= nil and info.Size.a[4] == 142 and #alle(Gui.seiten.tafel, "Wert1") == 1, klein .. " px, " .. balken .. " Balken")
		Gui.menu(true, "skins")
		M.lauf(0.3)
	end
	pruefe("Menü: Hut antippen holt die Kamera an den Kopf, Skin antippen zeigt wieder den ganzen Roboter", string.sub(nahK, -4) == "|nah" and bo ~= nil and string.find(fernK, "|1|7|", 1, true) ~= nil and string.sub(fernK, -4) ~= "|nah", nahK .. " → " .. fernK)
	Gui.stand = pause
	Gui.menu(false)
	pruefe("Menü zu: alle 3D-Bilder sind weggeräumt, der Chat ist wieder da", Buehne.aktiv() == 0 and #alle(tafel, nil, "Model") == 0 and Werk.chatAn == true, Buehne.aktiv() .. " Bilder")
	Gui.stand = sAlt
	Gui.menu(true, "kistenkauf")
	local summen, zeilen = {}, 0
	for _, art in { "b", "g", "m", "t", "d" } do
		local z = alle(pg, "Chancen_" .. art)[1]
		local s = 0
		if z then
			for _, ra in ZZ.FOLGE do
				local f = alle(z, "Chance_" .. ra)[1]
				local v = f and f:GetAttribute("Prozent") or -1
				s += v
				if f and hat(f, ZZ.prozent(v)) then zeilen += 1 end
			end
		end
		table.insert(summen, s)
	end
	pruefe("Kisten: Vor dem Öffnen steht je Kiste für alle fünf Seltenheiten die Chance in Prozent, zusammen 100 %", zeilen == 25 and math.abs(summen[5] - 100) < 1e-6 and math.abs(summen[1] - 100) < 1e-6 and math.abs(summen[2] - 100) < 1e-6 and math.abs(summen[3] - 100) < 1e-6 and math.abs(summen[4] - 100) < 1e-6,
		table.concat(summen, " / "))
	-- Auf der Startseite steht genau eine Karte: erst was bereitliegt, dann die Aufgabe, dann die nächste Freischaltung, zuletzt der nächste Kauf
	do
		local bereit0, aufgabe0, frei0, kauf0 = ZZ.bereit, ZZ.aufgabe, ZZ.freischaltung, ZZ.kauf
		ZZ.kauf = function(_: any): any return { titel = "Probe", text = "Noch 5 Coins", anteil = 0.5 } end
		local folge, ab = "", false
		for stufe = 0, 3 do
			if stufe >= 1 then ZZ.bereit = function(_: any): any return { geschenk = false, kisten = 0, pass = 0, sammler = false, code = false, alle = 0 } end else ZZ.bereit = function(_: any): any return { geschenk = true, kisten = 1, pass = 0, sammler = false, code = false, alle = 2 } end end
			if stufe >= 2 then ZZ.aufgabe = function(_: any): any return nil end end
			if stufe >= 3 then ZZ.freischaltung = function(_: any): any return nil end end
			Gui.menu(false)
			Gui.menu(true, "spielen")
			for nr = 1, 4 do
				for _, k in alle(pg, "Ziel" .. nr) do
					folge ..= nr
					if nr == 1 then ab = hat(k, "ab Level") ~= nil end
				end
			end
		end
		ZZ.bereit, ZZ.aufgabe, ZZ.freischaltung, ZZ.kauf = bereit0, aufgabe0, frei0, kauf0
		Gui.menu(false)
		Gui.menu(true, "spielen")
		pruefe("Start: genau eine Karte – bereit, sonst die Aufgabe, sonst „Als Nächstes“ mit Level, sonst der nächste Kauf – und der eigene Roboter in 3D", folge == "3214" and ab and string.sub(Gui.seiten.buehne.schluessel(), 1, 1) == "r", folge .. " " .. Gui.seiten.buehne.schluessel())
	end
	-- 5) Kisten-Film: großer Fund, „NEU!“, Doppelte, Anlegen
	local film = Gui.kistenFilm
	local function filmLauf(inhalt: { any }, versuch: number?): any
		local was: any = {}
		local figur, vorWellen = game:GetService("Players").LocalPlayer.Character, M.teilchen.Truhe_welle or 0
		Gui.kistenTempo = 0.3
		Gui.kisteNeu({ art = "b", name = "Blechkiste", inhalt = inhalt, rest = 0, coins = 0, preis = 400, glueckVor = 1, glueck = 2, glueckVoll = 40, bonus = false })
		for _ = 1, 200 do
			M.lauf(0.02)
			if hat(film, "NEU!") then was.neu = true end
			if hat(film, "Doppelt: +150 Coins") then was.doppelt = true end
			if #alle(film, "Schau") > 0 then was.schau = true end
			if #alle(film, "Buehne3D") > 0 then was.dreht = true end
			if #alle(film, "Wert_c") > 0 then was.muenze = true end
			if #alle(film, "Weiter") > 0 then break end
		end
		-- Begann genau jetzt ein Match, hat das Spiel den Film geschlossen. Und kam mitten im Film eine neue Figur (gefallen, neu eingestiegen), endet er
		-- mit Absicht früher und zeigt gleich die Karten (Truhenfilm.bild). Beides sagt nichts über den Film: noch einmal von vorn
		local neu = game:GetService("Players").LocalPlayer.Character ~= figur
		if (not film.Visible or neu) and (versuch or 1) < 4 then
			print("    (Kisten-Film noch einmal: " .. (if neu then "neue Figur" else "Match begann") .. ", bis dahin " .. (M.teilchen.Truhe_welle or 0) - vorWellen .. " Druckwellen)")
			return filmLauf(inhalt, (versuch or 1) + 1)
		end
		was.wellen = (M.teilchen.Truhe_welle or 0) - vorWellen
		was.anlegen = #alle(film, "Anlegen") > 0
		return was
	end
	ps.skins["5"] = true
	local name5 = FF.lohnText({ k = "i", t = "s", i = 5 })
	local a = filmLauf({ { text = "50 Coins", art = "c" }, { text = name5, art = "i", selten = FF.skinSelten(5) } })
	local kn = alle(film, "Anlegen")[1]
	if kn then druecke(kn) end
	M.lauf(0.05)
	pruefe("Kisten-Film: Der beste Fund dreht sich groß mit „NEU!“, „Anlegen“ zieht ihn gleich an", a.neu and a.schau and a.dreht and a.muenze and a.anlegen and ps.skin == 5 and not film.Visible, name5)
	local b = filmLauf({ { text = name5, art = "i", selten = "l", doppelt = 150 } })
	pruefe("Kisten-Film: Ein Doppeltes sagt „Doppelt: +150 Coins“; ein legendärer Fund wird größer gefeiert als ein gewöhnlicher", b.doppelt and not b.neu and a.wellen >= 1 and b.wellen > a.wellen, a.wellen .. " → " .. b.wellen .. " Druckwellen")
	Gui.kistenTempo = 0.05
	filmLauf({ { text = "50 Coins", art = "c" } })
	pruefe("Kisten-Film: Ohne Skin oder Hut gibt es keine große Schau und kein „Anlegen“", #alle(film, "Anlegen") == 0 and #alle(film, "Gewinn") == 1 and #alle(film, "Weiter") == 1)
	local offenVor = Gui.filmOffen
	druecke(alle(film, "Weiter")[1])
	pruefe("Kisten-Film: G.filmOffen ist an, solange er läuft, danach aus", offenVor == true and Gui.filmOffen == false)
	-- Flaches Fenster (810×359): Karten groß und in der Mitte des Lichtkegels (48 % der Höhe)
	local kam2: any = M.workspace.CurrentCamera
	kam2.ViewportSize = M.Vector2.new(810, 359)
	filmLauf({ { text = "50 Coins", art = "c" }, { text = "2 Pass-Punkte", art = "tok" } })
	local z1 = alle(film, "Zelle")[1]
	local mitteY = if z1 then z1.Parent.Position.a[3] + z1.Size.a[2] / 2 / 359 else -1
	pruefe("Kisten-Film im flachen Fenster (810×359): Karten mindestens 100 px hoch und in der Bildmitte", z1 ~= nil and z1.Size.a[2] >= 100 and math.abs(mitteY - 0.48) < 0.05, string.format("Mitte bei %.0f %%, Karte %s px hoch", mitteY * 100, tostring(z1 and z1.Size.a[2])))
	kam2.ViewportSize = M.Vector2.new(1280, 720)
	if alle(film, "Weiter")[1] then druecke(alle(film, "Weiter")[1]) end
	Gui.kistenTempo = 1
	fehlerZeigen("Kisten-Film mit großem Fund")
	-- Eine geöffnete Seite bleibt offen, wenn aus dem Matchende die Pause wird
	do
		local jetztS = Gui.stand
		local ende2, pause2 = table.clone(jetztS), table.clone(jetztS)
		ende2.ergebnis, ende2.podest, pause2.ergebnis, pause2.podest = nil, nil, nil, nil -- hier geht es nur um das Menü, nicht um Ehrung und Belohnung
		ende2.phase, ende2.rest, pause2.phase, pause2.rest = "ende", 3, "pause", 20
		Gui.standNeu(ende2)
		Gui.menu(true, "pass")
		Gui.standNeu(pause2)
		local blieb = Gui.menuOffen and Gui.reiter == "pass"
		Gui.standNeu(ende2)
		local spielen = Gui.reiter == "spielen"
		Gui.standNeu(jetztS)
		pruefe("Menü: Beim Wechsel zur Pause bleibt die geöffnete Seite stehen", blieb and spielen, tostring(blieb) .. " / " .. tostring(spielen))
		Gui.menu(true, "spielen")
	end
	-- 6) Level und Rang bei den anderen
	local gast = M.spieler("Rangtest", 1077)
	local figur = M.inst("Model", "Rangtest")
	local wurzel = M.inst("Part", "HumanoidRootPart")
	wurzel.Parent = figur
	M.inst("Humanoid", "Humanoid").Parent = figur
	figur.Parent = workspace
	gast.Character = figur
	M.lauf(1.1)
	local ohne = figur:FindFirstChild("Rangschild") == nil and Rang.zusatz(1077) == ""
	gast:SetAttribute("Level", 12)
	M.lauf(1.1)
	local schild = figur:FindFirstChild("Rangschild")
	pruefe("Rang: Ohne Level-Merkmal bleibt alles wie bisher, mit Merkmal steht Level und Rang über dem Roboter und in der Punktetafel",
		ohne and schild ~= nil and string.find(schild.Rang.Text, "12  " .. RR.rang(12).n, 1, true) ~= nil and string.find(Rang.zusatz(1077), "Lv 12", 1, true) ~= nil and string.find(Rang.zusatz(ich.UserId), "Lv ", 1, true) ~= nil, schild and schild.Rang.Text)
	fehlerZeigen("Rangschild")
	gast.Parent = nil
	figur:Destroy()
	ps.coins, ps.xp, ps.pr, ps.wf, ps.wp = coins0, xp0, pr0, wf0, wp0
	ps.mw = mw0
	Spielstand.senden(ich)
	Gui.stand = sAlt
	Gui.menu(true, "spielen")
end

-- Kaufknöpfe: Rot leuchtet nur, was man bezahlen kann. Und kein Text verspricht etwas, das es nicht gibt (Fund der Durchsicht „Wirtschaft“)
do
	local We = geladen["client/Werk"]
	local pg: any = game:GetService("Players").LocalPlayer.PlayerGui
	local pAlt = Gui.profil
	local pz = table.clone(pAlt)
	pz.level, pz.gesamt, pz.wp, pz.wf, pz.auf, pz.weste, pz.helm = 60, 60, { 2, 0, 0, 0, 0, 0, 0 }, table.clone(pAlt.wf), {}, {}, {}
	pz.wf.glock = true
	local function zahlAus(t: string): (number?, string?)
		local n, was = string.match(t, "^([%d%.]+) (%a+)$")
		if not n or (was ~= "Coins" and was ~= "Juwelen") then return nil, nil end
		return tonumber((string.gsub(n, "%.", ""))), was
	end
	local function lauf(coins: number, gems: number): (number, number, string, string)
		pz.coins, pz.gems = coins, gems
		local rot, grau, falsch, texte = 0, 0, "", ""
		for _, r in { "arsenal", "kistenkauf", "tagesshop" } do
			Gui.menu(false)
			Gui.profil = pz
			Gui.menu(true, r)
			for _, x in pg:GetDescendants() do
				if (x.ClassName == "TextButton" or x.ClassName == "TextLabel") and not rawget(x, "_weg") then
					local t = x:GetAttribute("TextDe") or x.Text
					texte ..= t .. "|"
					local n, was = zahlAus(t)
					if n and x.ClassName == "TextButton" and x.BackgroundTransparency < 1 then
						local c = x.BackgroundColor3
						local an = math.abs(c.R - We.AKZENT.R) + math.abs(c.G - We.AKZENT.G) + math.abs(c.B - We.AKZENT.B) < 1e-6
						if an then rot += 1 else grau += 1 end
						if an ~= ((if was == "Coins" then coins else gems) >= n) then falsch ..= t .. " " end
					end
				end
			end
		end
		return rot, grau, falsch, texte
	end
	local r1, g1, f1, t1 = lauf(900, 100) -- 900 statt 5.200: Seit die Aufsätze sich nach der Waffe richten, reichen 5.200 fast überall
	local r2, g2, f2 = lauf(9000000, 9000)
	pruefe("Kaufknöpfe in Arsenal und Kisten: rot, wenn das Geld reicht, sonst grau (mit 900 Coins und mit 9 Millionen)",
		f1 == "" and f2 == "" and r1 > 0 and g1 >= 14 and r2 >= 20 and g2 == 0, r1 .. " rot, " .. g1 .. " grau / " .. r2 .. " rot, " .. g2 .. " grau " .. string.sub(f1 .. f2, 1, 200))
	-- Sammlung voll: Die Titan-Kiste gibt dann kein legendäres Teil mehr
	pz.skins, pz.huete = {}, {}
	for i = 0, 120 do pz.skins[tostring(i)], pz.huete[tostring(i)] = true, true end
	pz.auren, pz.schuesse = table.clone(pz.skins), table.clone(pz.skins) -- seit 24.12. gehören auch Auren und Schussfarben zur Sammlung
	local _, _, _, tVoll = lauf(5200, 100)
	pruefe("Texte versprechen nur, was es gibt: keine Minikarte, kein Laserpunkt; bei voller Sammlung kein „legendäres Teil“ in der Titan-Kiste",
		string.find(t1, "Schalldämpfer") ~= nil and string.find(t1, "inikarte") == nil and string.find(t1, "aserpunkt") == nil and string.find(t1, "ein legendäres Teil und Juwelen sicher") ~= nil
			and string.find(tVoll, "ein legendäres Teil und Juwelen sicher") == nil and string.find(tVoll, "10 Plätze: Coins, Pass-Punkte und viele Juwelen", 1, true) ~= nil, tostring(string.find(tVoll, "Sammlung vollständig") ~= nil))
	Gui.menu(false)
	Gui.profil = pAlt
	fehlerZeigen("Kaufknöpfe")
end

-- Auren und Schussfarben im Menü (Seiten, Buehne, Werk): Umschalter, Kacheln nach Seltenheit, Anprobieren, Knöpfe, Vorschau, nichts läuft nach dem Schließen weiter
do
(function() -- eigene Funktion: Eine Luau-Funktion darf höchstens 200 locals haben
	local Zi, Bu, We, Se, AB, Le = geladen["shared/Zier"], geladen["client/Buehne"], geladen["client/Werk"], geladen["client/Seiten"], geladen["shared/AuraBild"], geladen["client/Leistung"]
	local function alle(wurzel: any, name: string?, klasse: string?): { any }
		local l = {}
		for _, d in wurzel:GetDescendants() do
			if not rawget(d, "_weg") and (name == nil or d.Name == name) and (klasse == nil or d.ClassName == klasse) then table.insert(l, d) end
		end
		return l
	end
	local function worte(k: any): string
		local t = {}
		for _, x in alle(k) do
			if x.ClassName == "TextLabel" or x.ClassName == "TextButton" then table.insert(t, x:GetAttribute("TextDe") or x.Text) end
		end
		return table.concat(t, "|")
	end
	local function druecke(k: any)
		Gui.klickZeit = -1
		k.Activated:Fire()
	end
	local function gleich(a: any, b: any): boolean return math.abs(a.R - b.R) + math.abs(a.G - b.G) + math.abs(a.B - b.B) < 1e-6 end
	local function seite(id: string): any return alle(pg, "Seite_" .. id)[1] end
	local function kachel(name: string): any
		for _, k in alle(pg, "Kachel") do
			for _, x in k:GetChildren() do
				if x.ClassName == "TextLabel" and (x:GetAttribute("TextDe") or x.Text) == name then return k end
			end
		end
		return nil
	end
	local function knopfText(): string
		local b = alle(Gui.seiten.tafel, "Kaufen")[1]
		return if b then b:GetAttribute("TextDe") or b.Text else "–"
	end
	-- Der Server spielt hier nicht mit: Was ein Knopf schickt, wird nur notiert, und kein Stand und kein Profil funkt dazwischen
	-- Im Hintergrund läuft das Spiel weiter: Endet dort gerade ein Match, kommen Rangliste und Belohnung erst nach und nach – und liegen dann (wie gewollt)
	-- über dem Menü, wo keine Bild-Schleife mehr läuft (Startwerte 1069, 1077, 1083, 1091). Also abwarten, bis wieder ein Match läuft, höchstens 60 s
	local geduldA = M.jetzt() + 60
	while standLetzt.phase ~= "spiel" and M.jetzt() < geduldA do M.lauf(0.5) end
	local leitungen = { { Netz.holen("Aktion"), "OnServerEvent" }, { Netz.holen("Stand"), "OnClientEvent" }, { Netz.holen("Profil"), "OnClientEvent" } }
	local vorher, gesendet = {}, {} :: { any }
	for i, l in leitungen do
		local s = l[1][l[2]]
		vorher[i] = s.h
		s.h = if i == 1 then { function(_, ...) table.insert(gesendet, { ... }) end } else {}
	end
	-- Die Seiten sind die der Lobby, nicht die eines laufenden Matches
	local lobA = table.clone(standLetzt)
	lobA.phase, lobA.wahl, lobA.stimmen, lobA.ergebnis, lobA.podest, lobA.untaetig = "pause", lobA.wahl or {}, lobA.stimmen or {}, nil, nil, nil
	AnsageC.rangZu()
	Gui.lohn.zu()
	Gui.standNeu(lobA)
	local function zuletzt(): string
		local e = gesendet[#gesendet]
		return if e then tostring(e[1]) .. "/" .. tostring(e[2]) .. "/" .. tostring(e[3]) .. (if #e > 3 then "/mehr" else "") else "nichts"
	end
	-- Aura-Maler zum Mitzählen: Im Menü malt AuraBild.malen die Aura als Bilder auf zwei Flächen, eine hinter und eine vor dem Roboter
	local rufe = {} :: { any }
	local malen0 = AB.malen
	AB.malen = function(figur: any, hinten: any, vorn: any, nr: number, menge: number): any
		local a = { figur = figur, hinten = hinten, vorn = vorn, nr = nr, menge = menge, n = 0, t = -1, ab = -1, dt = -1, fort = false, kam = nil :: any, gr = nil :: any }
		table.insert(rufe, a)
		return { bilder = 0, weg = function() a.fort = true end, bild = function(t: number, dt: number, kam: any, gr: any)
			a.n += 1
			a.t, a.ab, a.dt, a.kam, a.gr = t, t - M.jetzt(), dt, kam, gr
		end }
	end
	local pAlt, stAlt, stufe0, gesehen0 = Gui.profil, Gui.stand, Le.stufe, table.clone(Se.gesehen or {})
	Le.stufe = 3
	Se.gesehen = {}
	local pz = table.clone(pAlt)
	pz.coins, pz.auren, pz.aura, pz.schuesse, pz.schuss = 2500, {}, 0, {}, 0
	Gui.menu(false)
	M.lauf(0.1)
	Gui.profil = pz

	-- 1) Umschalter
	Gui.menu(true, "arsenal")
	local REITER = { "arsenal", "skins", "huete", "auren", "schuesse", "effekte" } -- „Waffen“ gehört seit dem Umbau dazu
	local waffenAn = seite("arsenal") ~= nil and gleich(seite("arsenal").BackgroundColor3, We.AKZENT) and seite("skins") ~= nil
	Gui.menu(true, "skins")
	local gut, hoch = true, 0
	for _, id in REITER do
		local b = seite(id)
		if not b or math.abs(b.Size.X.Scale - 1 / #REITER) > 1e-6 then gut = false else hoch = b.Parent.Size.Y.Offset end
	end
	local function an(id: string): boolean
		local n = 0
		for _, x in REITER do
			if seite(x) and gleich(seite(x).BackgroundColor3, We.AKZENT) then n += 1 end
		end
		return n == 1 and gleich(seite(id).BackgroundColor3, We.AKZENT) and gleich(seite(id).TextColor3, We.WEISS)
	end
	local reiterS = alle(pg, "Bereich_ausruestung")[1]
	local neuDa = gut and #alle(seite("auren"), "Neu") == 1 and #alle(seite("schuesse"), "Neu") == 1 and #alle(seite("skins"), "Neu") == 0
	local anSkins, skinKacheln = gut and an("skins"), #alle(pg, "Kachel")
	-- „Hüte“: dieselbe Seite, sie rollt zur Überschrift
	local gerollt, beiHueten, handS, handH = {}, true, "", ""
	for i, von in { "skins", "auren" } do -- einmal auf derselben Seite, einmal von „Auren“ aus, wo weit unten gerollt war
		local kopfH, rolle = nil, nil
		local function kopfSuchen()
			for _, l in alle(pg, nil, "TextLabel") do
				if string.find(l:GetAttribute("TextDe") or l.Text, "Hüte –", 1, true) == 1 then kopfH, rolle = l, l.Parent end
			end
		end
		kopfSuchen()
		if not gut or not kopfH then break end
		if von == "auren" then
			druecke(seite("auren"))
			rolle.CanvasPosition = M.Vector2.new(0, 500)
		end
		druecke(seite("huete"))
		kopfSuchen()
		rolle.AbsolutePosition, kopfH.AbsolutePosition = M.Vector2.new(rolle.AbsolutePosition.X, 130), M.Vector2.new(0, 1930) -- nur die Höhe von Hand: Steht das Fenster links außen, sind die rechten Kacheln „nicht zu sehen“
		M.lauf(0.03)
		kopfH.AbsolutePosition = M.Vector2.new(0, 130) -- so weit ist die Überschrift jetzt gerollt
		M.lauf(0.15)
		gerollt[i] = rolle.CanvasPosition.Y
		beiHueten = beiHueten and an("huete") and Gui.reiter == "skins" and #alle(pg, "Kachel") == skinKacheln
		-- von Hand zurück nach oben und wieder hinunter: der Umschalter geht mit
		rolle.CanvasPosition, kopfH.AbsolutePosition = M.Vector2.new(0, 0), M.Vector2.new(0, 1930)
		M.lauf(0.1)
		handS ..= if an("skins") then "x" else "-"
		rolle.CanvasPosition, kopfH.AbsolutePosition = M.Vector2.new(0, 1790), M.Vector2.new(0, 140)
		M.lauf(0.1)
		handH ..= if an("huete") then "x" else "-"
	end
	Gui.menu(true, "arsenal")
	Gui.menu(true, "skins") -- neu geöffnet: wieder oben bei den Skins
	pruefe("Umschalter: sechs gleich breite Knöpfe über den Seiten der Ausrüstung (32 bis 42 px hoch, der aktive in der Akzentfarbe mit weißer Schrift); „Hüte“ rollt zur Überschrift, die Kacheln bleiben",
		waffenAn and gut and hoch >= 32 and hoch <= 42 and anSkins and beiHueten and gerollt[1] == 1800 and gerollt[2] == 1800 and handS == "xx" and handH == "xx" and an("skins") and skinKacheln == sichtbareSkins(ich) + #geladen["shared/ModellDaten"].HUETE + 1,
		hoch .. " px, gerollt " .. tostring(gerollt[1]) .. " und " .. tostring(gerollt[2]) .. ", von Hand " .. handS .. handH .. ", " .. skinKacheln .. " Kacheln")

	-- 2) Seite Auren
	if gut then druecke(seite("auren")) end
	M.lauf(0.6)
	fehlerZeigen("Seite Auren")
	local function kachelnPruefen(sorte: string): (number, string)
		local falsch, folge = "", {} :: { any }
		local l = Zi.SORTEN[sorte].liste
		for nr, st in l do
			local k = kachel(st.n)
			local s = k and alle(k, "Seltenheit")[1]
			local rand = k and k:FindFirstChild("Rand")
			local preis = geladen["shared/Fortschritt"].punkte(st.p) .. " Coins"
			if not s or not gleich(s.BackgroundColor3, We.seltenFarbe(st.r)) or (s:GetAttribute("TextDe") or s.Text) ~= We.seltenName(st.r) or not rand or not (gleich(rand.Color, We.seltenFarbe(st.r)) or st.r == "m" and gleich(rand.Color, M.Color3.new(1, 1, 1)) and rand:FindFirstChild("Lauf") ~= nil) or not k:FindFirstChild("SeltenGrund") or not string.find(worte(k), preis, 1, true) then falsch ..= st.n .. " " end
			if k then table.insert(folge, { k.LayoutOrder, table.find(We.SELTEN, st.r) * 1e6 + st.p }) end
		end
		table.sort(folge, function(a, b) return a[1] < b[1] end)
		for i = 2, #folge do
			if folge[i][2] < folge[i - 1][2] then falsch ..= "Reihenfolge " end
		end
		return #alle(pg, "Kachel"), falsch
	end
	local nA, falschA = kachelnPruefen("a")
	local legende = alle(pg, "Seltenheiten")[1]
	pruefe("Auren: eine Kachel je Aura und „Ohne Aura“ nach Seltenheit und Preis, jede mit Grund, Rand und Schild ihrer Seltenheit; Farb-Erklärung mit „Mythisch“, ohne Prestige",
		nA == #Zi.AUREN + 1 and falschA == "" and #Zi.AUREN >= 36 and kachel("Ohne Aura") ~= nil and legende ~= nil and #legende:GetChildren() == 7, nA .. " Kacheln " .. falschA .. (if legende then #legende:GetChildren() else 0))
	pruefe("Auren: Links bleibt „Ausrüstung“ hervorgehoben, am Umschalter „Auren“; die Marke „NEU“ ist dort weg, bei „Schüsse“ noch da",
		neuDa and Gui.reiter == "auren" and gut and an("auren") and reiterS ~= nil and gleich(reiterS.BackgroundColor3, We.AKZENT) and #alle(seite("auren"), "Neu") == 0 and #alle(seite("schuesse"), "Neu") == 1)
	-- Kachelbilder: kleiner Roboter, die Aura bewegt sich dahinter und davor (jede in einem anderen Augenblick), ganz hinten der Lichtschein in ihren Farben
	local klein, falschB = 0, ""
	for _, a in rufe do
		klein += 1
		local rahmen = a.hinten.Parent
		-- Bewegt wird nur, was im Fenster liegt (die Reihe gleich darunter ist schon gemalt, steht aber noch still)
		local k = rahmen:FindFirstAncestor("Kachel")
		local roll = k and k:FindFirstAncestorOfClass("ScrollingFrame")
		local y = if roll then k.AbsolutePosition.Y - roll.AbsolutePosition.Y else 0
		local still = roll ~= nil and (y + k.AbsoluteSize.Y <= 0 or y >= roll.AbsoluteSize.Y)
		if not still and (a.n < 2 or math.abs(a.ab - a.nr * 1.37) > 1e-6 or a.dt <= 0 or a.dt > 0.2) or still and a.n > 1 or a.menge ~= 0.5 or not a.figur.PrimaryPart or not still and not a.kam or rahmen ~= a.vorn.Parent or rahmen.Name ~= "AuraKachel" or rahmen.ClipsDescendants ~= true or not (a.hinten.ZIndex < rahmen:FindFirstChildOfClass("ViewportFrame").ZIndex and rahmen:FindFirstChildOfClass("ViewportFrame").ZIndex < a.vorn.ZIndex) then falschB ..= a.nr .. " " end
	end
	-- Gemalt wird, was man sieht (und ein kleines Stück darüber hinaus), nicht alle 36
	local zuSehen, naheBei = 0, 0
	do
		local roll: any = nil
		for _, k in alle(pg, "Kachel") do
			roll = roll or k:FindFirstAncestorOfClass("ScrollingFrame")
			local y, h = k.AbsolutePosition.Y - roll.AbsolutePosition.Y, k.AbsoluteSize.Y
			if k ~= kachel("Ohne Aura") then
				if y + h > 0 and y < roll.AbsoluteSize.Y then zuSehen += 1 end
				if y + h > -120 and y < roll.AbsoluteSize.Y + 120 then naheBei += 1 end
			end
		end
	end
	local kF = kachel("Feuerkreis")
	pruefe("Auren: Kachelbilder zeigen einen kleinen Roboter, dessen Aura sich bewegt (je Aura ein anderer Augenblick, nichts ragt aus der Kachel), und einen Lichtschein dahinter",
		zuSehen >= 8 and klein >= zuSehen and klein <= naheBei and falschB == "" and kF ~= nil and #alle(kF, "Schein") == 1 and #alle(kF, nil, "ViewportFrame") <= 1, klein .. " Bilder, " .. zuSehen .. " zu sehen " .. falschB)

	-- 3) Antippen probiert nur an, erst der Knopf kauft
	table.clear(rufe)
	table.clear(gesendet)
	if kF then druecke(kF) end
	local gross = rufe[#rufe]
	local n1 = if gross then gross.n else 0
	M.lauf(0.3)
	local tafel = Gui.seiten.tafel
	local nurAn = #gesendet == 0 and string.find(Gui.seiten.buehne.schluessel(), "|a13", 1, true) ~= nil and string.find(worte(tafel), Zi.AUREN[13].d, 1, true) ~= nil and string.find(worte(tafel), "Feuerkreis", 1, true) ~= nil
	local lebt = gross ~= nil and gross.nr == 13 and gross.menge == 1 and gross.n >= n1 + 8 and gross.dt > 0.02 and gross.dt < 0.05
	local schildV = alle(tafel, "Seltenheit")[1]
	local textKauf = knopfText()
	if alle(tafel, "Kaufen")[1] then druecke(alle(tafel, "Kaufen")[1]) end
	pruefe("Auren: Antippen probiert nur an (eigener Roboter mit der Aura, Name, Schild, Satz), erst „Kaufen · 2.200 Coins“ schickt die Aktion „zier“ an den Server",
		nurAn and schildV ~= nil and gleich(schildV.BackgroundColor3, We.seltenFarbe("r")) and textKauf == "Kaufen · 2.200 Coins" and #gesendet == 1 and zuletzt() == "zier/a/13", textKauf .. " → " .. zuletzt() .. ", " .. #gesendet .. " Aktion")
	pruefe("Auren: In der großen Vorschau bewegt sich die Aura in jedem Bild", lebt, gross and (n1 .. " → " .. gross.n .. " Bilder, dt " .. string.format("%.3f", gross.dt)) or "keine Aura")
	-- Die Aura liegt hinter und vor dem Roboter, ein Hauch ihres Lichts fällt auf ihn
	local vpG = alle(tafel, "Buehne3D")[1]
	local ton = Zi.AUREN[13].f[1]
	local grau = M.Color3.fromRGB(190, 194, 208)
	pruefe("Auren: Die große Aura liegt hinter und vor dem Roboter, und ihr Licht färbt ihn ein wenig", gross ~= nil and gross.hinten.Name == "AuraHinten" and gross.vorn.Name == "AuraVorn" and gross.hinten.ZIndex < vpG.ZIndex and vpG.ZIndex < gross.vorn.ZIndex and gleich(vpG.Ambient, grau:Lerp(ton, 0.3)))
	-- Kamera: Auf dem hohen, schmalen Bild (290×385) ist alles zu sehen, was die Aura nach oben und zur Seite braucht (AuraBau.platz)
	local vp = Gui.seiten.buehne.rahmen
	M.lauf(0.6)
	vp.AbsoluteSize = M.Vector2.new(290, 385)
	M.lauf(0.1)
	local oben, seitlich = geladen["shared/AuraBau"].platz(Zi.AUREN[13].n)
	local mitte = M.Vector3.new(0, (oben - 0.3) / 2, 0)
	local weg = vp.CurrentCamera.CFrame.Position - mitte
	local halb = weg.Magnitude * math.tan(math.rad(13))
	vp.AbsoluteSize = nil
	pruefe("Auren: Die Kamera geht so weit weg, dass die ganze Aura ins Bild passt", halb * 290 / 385 >= seitlich - 1e-6 and mitte.Y + halb >= oben and mitte.Y - halb <= 0, string.format("%.1f Studs weg, zur Seite %.1f, hoch bis %.1f", weg.Magnitude, halb * 290 / 385, mitte.Y + halb))
	-- zu wenig Geld, gekauft, angelegt, abgelegt
	pz.coins = 900
	Gui.profilNeu(pz)
	local arm = knopfText()
	local vorArm = #gesendet
	if alle(tafel, "Kaufen")[1] then druecke(alle(tafel, "Kaufen")[1]) end
	local armStill = #gesendet == vorArm
	pz.coins, pz.auren, pz.aura = 300, { ["13"] = true }, 13
	Gui.profilNeu(pz)
	local traegt, kGekauft = knopfText(), worte(kachel("Feuerkreis") or tafel)
	druecke(alle(tafel, "Kaufen")[1])
	local ab = zuletzt()
	pz.aura = 0
	Gui.profilNeu(pz)
	local besitzt, kBesitz = knopfText(), worte(kachel("Feuerkreis") or tafel)
	druecke(alle(tafel, "Kaufen")[1])
	local wieder = zuletzt()
	pruefe("Auren: Mit 900 Coins steht „Noch 1.300 Coins“ da und nichts passiert; gekauft heißt der Knopf „Ablegen“ (Nummer 0), abgelegt „Anlegen“ (Nummer 13)",
		arm == "Noch 1.300 Coins" and armStill and traegt == "Ablegen" and ab == "zier/a/0" and string.find(kGekauft, "Ausgewählt", 1, true) ~= nil and besitzt == "Anlegen" and wieder == "zier/a/13" and string.find(kBesitz, "gehört dir", 1, true) ~= nil,
		arm .. ", " .. traegt .. " → " .. ab .. ", " .. besitzt .. " → " .. wieder)
	-- „Ohne Aura“ nimmt die Aura weg
	local letzte = nil :: any
	for _, a in rufe do if a.menge == 1 then letzte = a end end
	if kachel("Ohne Aura") then druecke(kachel("Ohne Aura")) end
	pruefe("Auren: „Ohne Aura“ zeigt den Roboter ohne Aura", letzte ~= nil and letzte.fort and string.find(Gui.seiten.buehne.schluessel(), "|a", 1, true) == nil and knopfText() == "Ausgewählt", Gui.seiten.buehne.schluessel())

	-- 4) Seite Schüsse
	if kachel("Feuerkreis") then druecke(kachel("Feuerkreis")) end
	pz.coins = 1000
	Gui.profil = pz
	if gut then druecke(seite("schuesse")) end
	M.lauf(0.2)
	fehlerZeigen("Seite Schüsse")
	local nS, falschS = kachelnPruefen("s")
	local ohneBild = ""
	for _, k in alle(pg, "Kachel") do
		if #alle(k, "Schuss") ~= 1 or (#alle(k, "Lage1") == 0 and #alle(k, "Zacke") == 0 and #alle(k, "Band") < 10 and #alle(k, "Perle") ~= 5) then ohneBild ..= worte(k) .. " " end
	end
	pruefe("Schussfarben: eine Kachel je Farbe und die ohne, nach Seltenheit, jede mit gezeichnetem Schuss; Marke „NEU“ weg, 3D-Bühne leer", nS == #Zi.SCHUESSE + 1 and falschS == "" and ohneBild == "" and #Zi.SCHUESSE >= 21 and gut and an("schuesse") and #alle(seite("schuesse"), "Neu") == 0 and Gui.seiten.buehne.schluessel() == "",
		nS .. " Kacheln " .. falschS .. ohneBild)
	table.clear(gesendet)
	local kE = kachel("Kirschrot")
	if kE then druecke(kE) end
	local kaufS, stumm = knopfText(), #gesendet == 0
	if alle(tafel, "Kaufen")[1] then druecke(alle(tafel, "Kaufen")[1]) end
	pruefe("Schussfarben: Antippen kauft nicht, „Kaufen · 200 Coins“ schickt genau eine Aktion „zier“ mit Sorte „s“", stumm and kaufS == "Kaufen · 200 Coins" and #gesendet == 1 and zuletzt() == "zier/s/1", kaufS .. " → " .. zuletzt())
	-- Vorschau: Der Strich saust in 0,9 s nach rechts und blitzt beim Einschlag auf; in den Kacheln steht er
	local strich, blitz = alle(tafel, "Strich")[1], alle(tafel, "Einschlag")[1]
	local wegAuf, blitze, sprung, dauer, letzterStart, vorX, still0 = 0, 0, 0, {}, nil, nil, nil
	local kS = kE and alle(kE, "Strich")[1]
	if kS then still0 = kS.Position end
	M.lauf(2.8, function()
		if not strich or not blitz then return end
		local x = strich.Position.X.Scale
		if vorX and strich.Visible then
			if x > vorX then wegAuf += 1 elseif x < vorX then
				sprung += 1
				if letzterStart then table.insert(dauer, M.jetzt() - letzterStart) end
				letzterStart = M.jetzt()
			end
		end
		if blitz.BackgroundTransparency < 0.3 then blitze += 1 end
		vorX = x
	end)
	pruefe("Schussfarben: In der Vorschau saust der Schuss alle 0,9 s von links nach rechts und blitzt beim Einschlag auf, in der Kachel steht er still",
		wegAuf >= 25 and sprung == 3 and blitze >= 3 and dauer[1] ~= nil and math.abs(dauer[1] - 0.9) < 0.07 and kS ~= nil and kS.Position == still0, wegAuf .. " Schritte nach rechts, " .. sprung .. " neue Schüsse, alle " .. string.format("%.2f s", dauer[1] or 0))
	-- jede Sonderbewegung einmal in groß (Regenbogen, Blitz, dunkler Kern, Komet …)
	local arten, artenSoll = 0, 0
	for _, st in Zi.SCHUESSE do
		if st.art then artenSoll += 1 end
		if st.art and kachel(st.n) then
			druecke(kachel(st.n))
			M.lauf(0.1)
			if #alle(tafel, "Schuss") == 1 then arten += 1 end
		end
	end
	fehlerZeigen("Vorschau der Schussfarben")
	local schwarz = kachel("Schwarze Materie")
	local kern = schwarz and alle(schwarz, "Lage4")[1]
	pruefe("Schussfarben: Jede besondere Art läuft ohne Fehler; „Blitzschlag“ ist gezackt, „Schwarze Materie“ hat einen hellen Rand, „Disco“ mehrere Striche", arten == artenSoll and arten >= 16 and kachel("Blitzschlag") ~= nil and #alle(kachel("Blitzschlag"), "Zacke") >= 5 and kern ~= nil and kern:FindFirstChildOfClass("UIStroke") ~= nil and #alle(kachel("Disco"), "Strich") == 5, arten .. " Arten")

	-- Englisch: Jeder neue Name und Satz hat seine Übersetzung (diese vier Namen heißen gleich)
	local Spr = geladen["shared/Sprache"]
	local deutsch, SELBE = "", { Supernova = true, Orange = true, Plasma = true, Disco = true }
	for _, l in { Zi.AUREN, Zi.SCHUESSE } do
		for _, st in l do
			if not SELBE[st.n] and Spr.uebersetzen(st.n) == st.n or Spr.uebersetzen(st.d) == st.d then deutsch ..= st.n .. " " end
		end
	end
	for _, t in { "Auren", "Schüsse", "NEU", "Ablegen", "Ohne Aura", "Normaler Schuss", "Auren – antippen zum Anprobieren", "Schussfarben – antippen zum Ansehen" } do
		if Spr.uebersetzen(t) == t then deutsch ..= t .. " " end
	end
	pruefe("Auren und Schussfarben: Alle Namen, Sätze und Knöpfe gibt es auch auf Englisch", deutsch == "" and Spr.uebersetzen("Kaufen · 2.200 Coins") == "Buy · 2,200 Coins" and Spr.uebersetzen("Noch 1.300 Coins") == "Need 1,300 Coins", deutsch .. Spr.uebersetzen("Kaufen · 2.200 Coins") .. ", " .. Spr.uebersetzen("Noch 1.300 Coins"))

	-- 5) Handy quer (705×338): Umschalter niedrig, Bild behält Platz
	local kamH: any = M.workspace.CurrentCamera
	local grossB = kamH.ViewportSize
	kamH.ViewportSize = M.Vector2.new(705, 338)
	Gui.menu(true, "auren")
	local lh = seite("auren") and seite("auren").Parent.Size.Y.Offset or 99
	local info = alle(tafel, "Info")[1]
	local ih = info and info.Size.Y.Offset or 999
	Gui.menu(true, "schuesse")
	local kH = kachel("Kirschrot")
	local sH = kH and alle(kH, "Strich")[1]
	local breit = sH and sH.Size.X.Offset or 999
	kamH.ViewportSize = grossB
	pruefe("Handy (705×338): Umschalter 32 bis 36 px hoch (groß genug für einen Finger), der Text unter der Vorschau höchstens 95 px, der Schuss passt in die schmale Kachel", lh >= 32 and lh <= 36 and ih <= 95 and breit <= 60, lh .. " px, " .. ih .. " px, Strich " .. breit .. " px")

	-- 6) Menü zu: keine Schleife bleibt liegen
	Gui.menu(true, "schuesse")
	M.lauf(0.1)
	local liefS = Bu.schleifen
	Gui.menu(true, "auren")
	if kachel("Feuerkreis") then druecke(kachel("Feuerkreis")) end
	M.lauf(0.1)
	local lief, auraN = Bu.schleifen, nil :: any
	for _, a in rufe do if a.menge == 1 then auraN = a end end -- die große Vorschau
	Gui.menu(false)
	M.lauf(0.1)
	local rest, nVor = Bu.schleifen, auraN and auraN.n or 0
	M.lauf(0.3)
	pruefe("Menü zu: Keine Bild-Schleife läuft weiter, Aura und Schuss sind weggeräumt", liefS == 1 and lief == 2 and rest == 0 and auraN ~= nil and auraN.n == nVor and nVor > 0 and #alle(tafel, "Schuss") == 0 and seite("auren") ~= nil and Bu.aktiv() == 0,
		liefS .. " / " .. lief .. " Schleifen offen, " .. rest .. " danach")

	-- 7) Eine kaputte Aura nimmt das Menü nicht mit: Sie fehlt, alle anderen laufen weiter, gemeldet wird sie einmal
	do
		local zaehlend, vorW, vorF = AB.malen, #M.warnungen, #M.fehler
		AB.malen = function(figur: any, hinten: any, vorn: any, nr: number, menge: number): any
			if nr == 2 then
				M.inst("Frame", "Halb").Parent = hinten
				error("Probe: kaputt beim Malen")
			end
			local a = zaehlend(figur, hinten, vorn, nr, menge)
			if nr == 3 then a.bild = function() error("Probe: kaputt beim Bewegen") end end
			return a
		end
		Le.stufe = 1 -- baut die Kacheln neu
		Gui.menu(true, "auren")
		M.lauf(0.2)
		Gui.menu(false)
		M.lauf(0.1)
		Le.stufe = 3
		table.clear(rufe)
		Gui.menu(true, "auren")
		local n2 = kachel(Zi.AUREN[2].n)
		for _, nr in { 2, 3, 5 } do
			if kachel(Zi.AUREN[nr].n) then druecke(kachel(Zi.AUREN[nr].n)) end
			M.lauf(0.4)
		end
		local gross: any = nil
		for _, a in rufe do if a.nr == 5 and a.menge == 1 then gross = a end end
		local n5 = gross and gross.n or 0
		M.lauf(0.4)
		local halb = #alle(pg, "Halb")
		local warn, fehl = #M.warnungen - vorW, #M.fehler - vorF
		pruefe("Menü: Eine kaputte Aura fehlt allein – Kacheln, Vorschau und die anderen Auren laufen weiter, gemeldet wird sie einmal", n2 ~= nil and gross ~= nil and gross.n > n5 and n5 > 0 and halb == 0 and warn == 2 and fehl == 0 and Bu.schleifen >= 1,
			string.format("%d Meldungen, %d Fehler, %d halbe Bilder, Vorschau %d → %d Bilder", warn, fehl, halb, n5, gross and gross.n or 0))
		for _ = 1, warn do table.remove(M.warnungen) end
		Gui.menu(false)
		M.lauf(0.1)
		AB.malen = zaehlend
	end
	fehlerZeigen("Auren und Schussfarben im Menü")

	AB.malen, Le.stufe = malen0, stufe0
	Se.gesehen = gesehen0
	for i, l in leitungen do l[1][l[2]].h = vorher[i] end
	Gui.profil, Gui.stand = pAlt, stAlt
	Gui.menu(true, "spielen")
end)()
end

-- Tagesgeschenk: jeden Tag eine Kiste gratis, sieben Tage in Folge = Mega-Kiste, ein Tag Pause = von vorn
do
	local FF = geladen["shared/Fortschritt"]
	local p = Spielstand.von(ich)
	local TAG = 86400
	local function tu(...) Aktion:FireServer(...) end
	local a, b, c, d, e, f = FF.tagesKiste(-1, 0, 100), FF.tagesKiste(100, 1, 100), FF.tagesKiste(100, 1, 101), FF.tagesKiste(100, 6, 101), FF.tagesKiste(100, 7, 101), FF.tagesKiste(100, 5, 103)
	pruefe("Tagesgeschenk-Regeln: erster Tag Blechkiste, am selben Tag nichts mehr, Folgetag zählt weiter, Tag 7 Mega-Kiste, danach wieder Tag 1, jeder verpasste Tag kostet eine Stufe",
		a.da and a.tag == 1 and a.art == "b" and not b.da and b.tag == 1 and c.da and c.tag == 2 and d.da and d.tag == 7 and d.art == "m" and e.da and e.tag == 1 and f.da and f.tag == 4
		and FF.tagesKiste(100, 5, 102).tag == 5 and FF.tagesKiste(100, 5, 120).tag == 1 and FF.tagesKiste(100, 7, 102).tag == 1
		and not FF.tagesKiste(105, 3, 100).da and FF.tagesKiste(100, 0 / 0, 101).tag == 1,
		a.tag .. "/" .. b.tag .. "/" .. c.tag .. "/" .. d.tag .. d.art .. "/" .. e.tag .. "/" .. f.tag)
	local zeitAlt = M.zeitPlus or 0
	p.gt.d, p.gt.s = -1, 0
	p.sm = #FF.SAMMLER -- Sammler-Stufen erst weiter unten (sonst zählt eine abholbare Stufe in der Marke mit)
	p.boxes.b, p.boxes.g, p.boxes.m, p.boxes.t = 0, 0, 0, 0
	tu("sprache", "de") -- frisches Profil holen
	M.lauf(0.02)
	Gui.menu(true, "kisten")
	local pg = Gui.kistenFilm.Parent
	local function teil(name: string): any
		for _, x in pg:GetDescendants() do
			if x.Name == name and not rawget(x, "_weg") then return x end
		end
		return nil
	end
	local function knopfIn(z: any): any
		if not z then return nil end
		for _, x in z:GetDescendants() do
			if x.ClassName == "TextButton" then return x end
		end
		return nil
	end
	local function marke(): string
		for _, x in pg:GetDescendants() do
			if x.Name == "Hinweis" and x.Parent.Name == "Bereich_kisten" and x.Visible and not rawget(x, "_weg") then return x.Text end
		end
		return ""
	end
	-- Sammlung: fünf Felder (je Seltenheit), die Zahlen stimmen mit dem Besitz überein
	local sammlFelder, sammlHat, sammlAlle = 0, 0, 0
	local passSkin = p.skins[tostring(FF.PASS_SKIN)] == true -- wer ihn hat, sieht ein sechstes Feld „Mythisch“
	for _, ra in { "c", "u", "r", "e", "l", "m" } do
		local z = teil("Selten_" .. ra)
		if z then
			sammlFelder += 1
			for _, x in z:GetDescendants() do
				if x.ClassName == "TextLabel" then
					local t: string = x:GetAttribute("TextDe") or x.Text
					local a1, b1 = string.match(t, "(%d+) / (%d+)")
					sammlHat += tonumber(a1) or 0
					sammlAlle += tonumber(b1) or 0
				end
			end
		end
	end
	local echtHat, echtAlle = 0, 0
	for i0, sk in geladen["shared/Daten"].SKINS do
		if i0 > 1 and not sk.bp and FF.skinSelten(i0 - 1) ~= "" and not (sk.ps and not p.skins[tostring(i0 - 1)]) then -- der Skin aus dem Pass+ zählt erst, wenn man ihn hat
			echtAlle += 1
			if p.skins[tostring(i0 - 1)] then echtHat += 1 end
		end
	end
	for i in geladen["shared/ModellDaten"].HUETE do -- seit 20.12. zählen die Hüte mit
		echtAlle += 1
		if p.huete[tostring(i)] then echtHat += 1 end
	end
	for sorte, x in geladen["shared/Zier"].SORTEN do -- seit 24.12. auch Auren (ohne mythische) und Schussfarben
		for i, st in x.liste do
			if st.r ~= "m" and sorte ~= "e" then -- Abschuss-Effekte gibt es nicht in Kisten: Sie zählen nicht zur Sammlung
				echtAlle += 1
				if p[x.besitz][tostring(i)] then echtHat += 1 end
			end
		end
	end
	local felder = 0
	for i = 1, #FF.TAGESKISTE do
		if teil("Tag" .. i) then felder += 1 end
	end
	local kn = knopfIn(teil("GeschenkZeile"))
	local vorher = Gui.profil.geschenk and Gui.profil.geschenk.da == true and marke() == "1" and kn ~= nil and (kn:GetAttribute("TextDe") or kn.Text) == "Abholen"
	if kn then
		Gui.klickZeit = -1
		kn.Activated:Fire()
	end
	M.lauf(0.05)
	local kn2 = knopfIn(teil("GeschenkZeile"))
	local nachher = p.boxes.b == 1 and p.gt.s == 1 and Gui.profil.geschenk.da == false and marke() == "1" and kn2 ~= nil and kn2.Active == false
	tu("geschenk") -- zweiter Versuch am selben Tag
	M.lauf(0.02)
	local einmal = p.boxes.b == 1
	M.zeitPlus = zeitAlt + TAG
	tu("geschenk")
	M.lauf(0.02)
	local zweiterTag = p.boxes.b == 2 and p.gt.s == 2
	p.gt.s = 6
	M.zeitPlus = zeitAlt + 2 * TAG
	tu("geschenk")
	M.lauf(0.02)
	local siebter = p.boxes.m == 1 and p.gt.s == 7
	M.zeitPlus = zeitAlt + 3 * TAG
	tu("geschenk")
	M.lauf(0.02)
	local neuRunde = p.boxes.b == 3 and p.gt.s == 1
	p.gt.s = 4
	M.zeitPlus = zeitAlt + 6 * TAG
	tu("geschenk")
	M.lauf(0.02)
	local pause = p.boxes.b == 3 and p.boxes.g == 1 and p.gt.s == 3 -- Stufe 5 wäre dran gewesen, zwei Tage verpasst
	M.zeitPlus = zeitAlt
	p.boxes.b, p.boxes.g, p.boxes.m = 0, 0, 0
	-- Sammler-Stufen: Regeln, dann am echten Spielstand – ohne genug Skins nichts, mit genug genau einmal je Stufe, der Reihe nach
	local s1, s2, s3, s4 = FF.sammlerStufe(3, 40, 0), FF.sammlerStufe(4, 40, 0), FF.sammlerStufe(40, 40, 4), FF.sammlerStufe(40, 40, 5)
	local sRegel = s1 ~= nil and s1.ab == 4 and not s1.da and s2 ~= nil and s2.da and s2.art == "b" and s3 ~= nil and s3.nr == 5 and s3.ab == 40 and s3.da and s3.art == "t" and s4 == nil
		and FF.sammlerStufe(0, 0, 0) == nil and (FF.sammlerStufe(5, 40, 0 / 0) :: any).nr == 1
	local skinsAlt, hueteAlt, hutAlt = table.clone(p.skins), table.clone(p.huete), p.hut
	-- sammelbar: zuerst die Hüte, dann die Skins – so hängen die ersten Stufen an den Hüten (sie zählen seit 20.12. mit, beim Server wie in der Anzeige)
	local sammelbar: { { t: string, i: number } } = {}
	for i in geladen["shared/ModellDaten"].HUETE do table.insert(sammelbar, { t = "h", i = i }) end
	table.sort(sammelbar, function(a, b) return a.i < b.i end)
	local hutTeile = #sammelbar
	for i0, sk in geladen["shared/Daten"].SKINS do
		if i0 > 1 and not sk.bp and not sk.ps and FF.skinSelten(i0 - 1) ~= "" then table.insert(sammelbar, { t = "s", i = i0 - 1 }) end
	end
	for _, x in FF.ZIER_TEILE do table.insert(sammelbar, { t = x.t, i = x.i }) end -- seit 24.12. auch Auren und Schussfarben
	local aurenAlt, schuesseAlt = p.auren, p.schuesse
	local function besitz(n: number)
		p.auren, p.schuesse = {}, {}
		table.clear(p.skins)
		table.clear(p.huete)
		p.hut = 0
		p.skins["0"] = true
		for k = 1, n do
			local x = sammelbar[k]
			if x.t == "h" then p.huete[tostring(x.i)] = true elseif x.t == "a" then p.auren[tostring(x.i)] = true elseif x.t == "f" then p.schuesse[tostring(x.i)] = true else p.skins[tostring(x.i)] = true end
		end
	end
	local ab1 = (FF.sammlerStufe(0, #sammelbar, 0) :: any).ab
	local ab2 = (FF.sammlerStufe(0, #sammelbar, 1) :: any).ab
	p.sm = 0
	besitz(ab1 - 1)
	tu("sammler")
	M.lauf(0.02)
	local zuFrueh = p.sm == 0 and p.boxes.b == 0
	besitz(ab1)
	tu("sprache", "de")
	M.lauf(0.02)
	Gui.menu(true, "kisten")
	local knS = knopfIn(teil("SammlerZeile"))
	local sVor = marke() == "1" and knS ~= nil and (knS:GetAttribute("TextDe") or knS.Text) == "Abholen"
	if knS then
		Gui.klickZeit = -1
		knS.Activated:Fire()
	end
	M.lauf(0.05)
	local knS2 = knopfIn(teil("SammlerZeile"))
	local sNach = p.sm == 1 and p.boxes.b == 1 and marke() == "1" and knS2 ~= nil and knS2.Active == false -- Marke 1 = die neue Blechkiste
	tu("sammler") -- Stufe 2 braucht mehr Skins
	M.lauf(0.02)
	local sEinmal = p.sm == 1 and p.boxes.b == 1 and p.boxes.g == 0
	besitz(#sammelbar)
	for _ = 1, #FF.SAMMLER + 2 do
		tu("sammler")
		M.lauf(0.02)
	end
	local sAlle = p.sm == #FF.SAMMLER and p.boxes.b == 1 and p.boxes.g == 1 and p.boxes.m == 2 and p.boxes.t == 1 and ab2 > ab1
	Gui.menu(true, "kisten")
	local knS3 = knopfIn(teil("SammlerZeile"))
	local sFertig = knS3 ~= nil and knS3.Active == false and (knS3:GetAttribute("TextDe") or knS3.Text) == "Fertig"
	table.clear(p.skins)
	for k, v in skinsAlt do p.skins[k] = v end
	table.clear(p.huete)
	for k, v in hueteAlt do p.huete[k] = v end
	p.hut, p.auren, p.schuesse = hutAlt, aurenAlt, schuesseAlt
	p.boxes.b, p.boxes.g, p.boxes.m, p.boxes.t = 0, 0, 0, 0
	p.sm = 0
	tu("sprache", "de")
	M.lauf(0.02)
	Gui.menu(true, "spielen")
	fehlerZeigen("Tagesgeschenk")
	pruefe("Sammler-Stufen: Regeln (10 %, 25 %, 50 %, 75 %, 100 % der Skins, Hüte, Auren und Schussfarben), zu früh gibt es nichts, „Abholen“ gibt jede Stufe genau einmal und der Reihe nach",
		sRegel and zuFrueh and sVor and sNach and sEinmal and sAlle and sFertig and hutTeile == #geladen["shared/ModellDaten"].HUETE and hutTeile >= 27 and ab1 <= hutTeile,
		"Regel " .. tostring(sRegel) .. ", zu früh " .. tostring(zuFrueh) .. ", vorher " .. tostring(sVor) .. ", nachher " .. tostring(sNach) .. ", einmal " .. tostring(sEinmal) .. ", alle " .. tostring(sAlle) .. ", fertig " .. tostring(sFertig)
			.. " (Stufe 1 ab " .. ab1 .. " von " .. #sammelbar .. " Teilen, davon " .. hutTeile .. " Hüte)")
	pruefe("Tagesgeschenk im Menü: sieben Felder, „Abholen“ gibt die Kiste genau einmal am Tag, der Reiter „Kisten“ zeigt es mit einer Marke an",
		felder == #FF.TAGESKISTE and vorher and nachher and einmal, felder .. " Felder, vorher " .. tostring(vorher) .. ", nachher " .. tostring(nachher) .. ", einmal " .. tostring(einmal))
	pruefe("Kisten-Seite: Die Sammlung zeigt je Seltenheit, wie viele Teile (Skins, Hüte, Auren, Schussfarben) man hat – die Summe stimmt mit dem Besitz überein",
		sammlFelder == (if passSkin then 6 else 5) and sammlHat == echtHat and sammlAlle == echtAlle and echtAlle > 0, sammlFelder .. " Felder, " .. sammlHat .. " von " .. sammlAlle .. " (Besitz " .. echtHat .. " von " .. echtAlle .. ")")
	pruefe("Tagesgeschenk-Serie auf dem Server: Tag 2 zählt weiter, Tag 7 gibt die Mega-Kiste, danach Tag 1, zwei verpasste Tage kosten zwei Stufen",
		zweiterTag and siebter and neuRunde and pause, tostring(zweiterTag) .. " " .. tostring(siebter) .. " " .. tostring(neuRunde) .. " " .. tostring(pause))
end

-- Sanfter Umbau (Klassik zwischen zwei Runden): Wände stehen sofort, die Zierde kommt in Häppchen nach.
-- Steht am Ende, weil er Spielzeit braucht (die Kisten-Prüfungen davor müssen in die Lobby-Pause passen).
do
	-- Der Server räumt beim Wechsel in die Pause selbst die Karte weg; passiert das mitten im Versuch, wird er wiederholt
	-- was gibt es wie oft (Name des Elternteils, Name, Klasse)? Damit eine Abweichung auch sagt, was zu viel ist
	-- Läuft gerade ein Raketenkrieg, bauen dessen Bots in diesen 2,5 s weiter (Ordner „Basen“): Das gehört zum Match, nicht zur Karte (Startwert 1063)
	local function teile(k: any): { any }
		local l, basen = {}, k:FindFirstChild("Basen")
		for _, d in k:GetDescendants() do
			if not basen or (d ~= basen and not d:IsDescendantOf(basen)) then table.insert(l, d) end
		end
		return l
	end
	local function bestand(k: any): { [string]: number }
		local l = {}
		for _, d in teile(k) do
			local s = d.Parent.Name .. "/" .. d.Name .. " (" .. d.ClassName .. ")"
			l[s] = (l[s] or 0) + 1
		end
		return l
	end
	local function unterschied(a: { [string]: number }, b: { [string]: number }): string
		local l = {}
		for s, n in b do if n ~= (a[s] or 0) then table.insert(l, string.format("%+d %s", n - (a[s] or 0), s)) end end
		for s, n in a do if not b[s] then table.insert(l, string.format("%+d %s", -n, s)) end end
		return if #l > 0 then ", Unterschied: " .. table.concat(l, ", ", 1, math.min(6, #l)) else ""
	end
	local function versuch(): (boolean?, string)
		Karten.bauen(2)
		local ganz = #teile(Karten.nurKarte()[1])
		local ganzWas = bestand(Karten.nurKarte()[1])
		local zierGanz = #Karten.nurKarte()[1]:FindFirstChild("Zierde"):GetChildren()
		Karten.bauen(2, nil, true)
		local k = Karten.nurKarte()[1]
		local zier = k:FindFirstChild("Zierde")
		local sofort, zierSofort = #teile(k), #zier:GetChildren()
		local waende = k:FindFirstChild("Boden") ~= nil and k:FindFirstChild("Mauer") ~= nil and k:FindFirstChild("Wand") ~= nil
		local punkt = Karten.startpunkt() -- Startpunkte und Wegenetz gehen sofort
		M.lauf(0.1)
		local mitte = #zier:GetChildren()
		M.lauf(2.4)
		if Karten.nurKarte()[1] ~= k then return nil, "" end
		local danach, zierDanach = #teile(k), #zier:GetChildren()
		local anders = unterschied(ganzWas, bestand(k))
		-- mitten im Nachladen abbauen und neu bauen: nichts bleibt hängen, die neue Karte wird trotzdem ganz
		Karten.bauen(3, nil, true)
		M.lauf(0.05)
		Karten.bauen(2, nil, true)
		local k2 = Karten.nurKarte()[1]
		M.lauf(2.5)
		if Karten.nurKarte()[1] ~= k2 then return nil, "" end
		return waende and punkt ~= nil and zierSofort == 0 and sofort < ganz * 0.6 and mitte > 0 and mitte < zierGanz and zierDanach == zierGanz and danach == ganz
			and #k2:FindFirstChild("Zierde"):GetChildren() == zierGanz,
			sofort .. " Teile sofort, " .. mitte .. " Zierteile nach 0,1 s, am Ende " .. danach .. " von " .. ganz .. anders
	end
	local gut: boolean?, was = nil, ""
	-- Der Versuch stellt mitten im Match eine kleine Karte hin. Stand man gerade am Rand einer großen, ist der Boden unter den Füßen weg, und der Flug-Schutz
	-- meldet sich zu Recht (Startwert 1052: x = -147, die kleine Bodenplatte endet bei -142,5). Im Spiel stellt der Server vorher alle neu auf.
	Kampf.SCHUTZ.an = false
	for _ = 1, 4 do
		gut, was = versuch()
		if gut ~= nil then break end
	end
	Kampf.SCHUTZ.an = true
	fehlerZeigen("Sanfter Umbau")
	pruefe("Klassik-Umbau: Boden, Mauern und Wände stehen sofort, die Zierde kommt in Häppchen nach und ist am Ende vollständig", gut == true, was)
end

do
	local Z = Kampf.SCHUTZ.zaehler
	pruefe("Schummel-Schutz: auch im restlichen Ablauf (alle Spielarten) kein Fehlalarm",
		SCHUTZ_NACH ~= nil and Z.ort == 0 and Z.tempo == SCHUTZ_NACH[1] and Z.zurueck == SCHUTZ_NACH[2] and Z.blick == SCHUTZ_NACH[3] and Z.garbe == SCHUTZ_NACH[4] and Z.flug == SCHUTZ_NACH[5],
		Z.tempo .. " Tempo, " .. Z.zurueck .. " zurückgestellt, " .. Z.blick .. " Blick, " .. Z.garbe .. " Garbe, " .. Z.flug .. " Flug, " .. Z.ort .. " Treffer daneben (Schüsse vor der Zeit: " .. Z.takt .. ")" .. SCHUTZ_ALARME)
end

-- Vollbild: Handys mit Aussparung und Wischleiste (Vollbild.luau) – das Fadenkreuz steht, wo die Kugel hinfliegt, und kein Rand bleibt frei
do
	local V, pgui = geladen["client/Vollbild"], ich:WaitForChild("PlayerGui")
	local function geraet(links: number, oben: number, rechts: number, unten: number)
		local b, h = 844, 390
		for _, x in { { "VollbildGanz", 0, 0, b, h }, { "VollbildSicher", links, oben, b - links - rechts, h - oben - unten } } do
			local mass = pgui:FindFirstChild(x[1] :: string):FindFirstChild("Mass")
			mass.AbsolutePosition, mass.AbsoluteSize = M.Vector2.new(x[2], x[3]), M.Vector2.new(x[4], x[5])
		end
		V.messen()
	end
	local function alle(name: string): { any }
		local l = {}
		for _, o in pgui:GetDescendants() do if o.Name == name and not rawget(o, "_weg") then table.insert(l, o) end end
		return l
	end
	-- wo eine Anzeige auf dem Glas des Geräts wirklich liegt (Mitte und Rand), wenn ihr Bild den sicheren Bereich füllt
	local function mitte(f: any): (number, number)
		local gb, gh = 844 - V.links - V.rechts, 390 - V.oben - V.unten
		return V.links + f.Position.X.Scale * gb + f.Position.X.Offset, V.oben + f.Position.Y.Scale * gh + f.Position.Y.Offset
	end
	local kreuz = nil
	for _, o in pgui.BlechduellKreuz:GetChildren() do -- eigene Oberfläche: Das Fadenkreuz bewegt sich beim Schießen in jedem Bild
		if o.ClassName == "Frame" and o.Size.X.Offset == 60 and o.Size.Y.Offset == 60 and o.Name ~= "NachladeRing" then kreuz = o end
	end
	local daneben, luecke = {}, {}
	for _, fall in { { 59, 0, 0, 21 }, { 0, 0, 59, 21 }, { 47, 10, 47, 21 }, { 0, 0, 0, 0 } } do
		geraet(fall[1], fall[2], fall[3], fall[4])
		local wo = table.concat(fall, "/")
		for name, l in { Fadenkreuz = { kreuz }, NachladeRing = alle("NachladeRing"), Woher = alle("Woher") } do
			if #l == 0 then table.insert(daneben, name .. " fehlt") end
			for _, f in l do
				local x, y = mitte(f)
				if math.abs(x - 422) > 0.6 or math.abs(y - 195) > 0.6 then table.insert(daneben, string.format("%s bei %s: %.1f/%.1f statt 422/195", name, wo, x, y)) end
			end
		end
		-- die roten Ränder bei wenig Leben liegen auf dem Rand des Geräts
		for _, f in alle("WenigLeben") do
			local gb, gh = 844 - V.links - V.rechts, 390 - V.oben - V.unten
			local ort = f.Position or M.UDim2.new(0, 0, 0, 0)
			local x0, y0 = V.links + ort.X.Offset, V.oben + ort.Y.Offset
			local x1, y1 = x0 + f.Size.X.Scale * gb + f.Size.X.Offset, y0 + f.Size.Y.Scale * gh + f.Size.Y.Offset
			if x0 ~= 0 or y0 ~= 0 or math.abs(x1 - 844) > 0.6 or math.abs(y1 - 390) > 0.6 then table.insert(luecke, string.format("Rand bei %s: %.0f/%.0f bis %.0f/%.0f", wo, x0, y0, x1, y1)) end
		end
	end
	geraet(0, 0, 0, 0)
	pruefe("Handy mit Aussparung: Fadenkreuz, Nachlade-Ring und Treffer-Bögen stehen in der Mitte des Geräts, dorthin fliegt die Kugel", kreuz ~= nil and #daneben == 0, table.concat(daneben, "; "))
	-- das Abblenden: Der Saum deckt die Aussparung mit ab und blendet mit
	local blende = geladen["client/Ansage"].blende
	local saum = blende:FindFirstChild("Saum")
	local vorher = blende.BackgroundTransparency
	for _, d in { 0.6, 0, 1 } do
		blende.BackgroundTransparency = d
		M.lauf(0.05)
		-- (verglichen wird mit dem, was die Fläche jetzt zeigt: Wechselt das Spiel gerade die Karte, blendet es selbst dazwischen – Startwert 1069)
		if not saum or saum.Transparency ~= blende.BackgroundTransparency then table.insert(luecke, string.format("Saum %s statt %s", tostring(saum and saum.Transparency), tostring(blende.BackgroundTransparency))) end
	end
	blende.BackgroundTransparency = vorher
	for _, n in { "Blechduell", "BlechduellBlende" } do
		if pgui:FindFirstChild(n).ClipToDeviceSafeArea ~= false then table.insert(luecke, n .. " wird am sicheren Bereich abgeschnitten") end
	end
	pruefe("Handy mit Aussparung: Rote Ränder und Abblenden reichen bis an den Rand des Geräts, der Saum blendet mit", #luecke == 0 and saum ~= nil and saum.Thickness >= 60 and #alle("WenigLeben") == 1, #alle("WenigLeben") .. " roter Rand; " .. table.concat(luecke, "; "))
	fehlerZeigen("Vollbild")
end
-- Anzeige und Inszenierung (Hud.luau, Ansage.luau): Rechnungen, Aufbau, Zeichen und Anordnung am Handy
do
	local ROT = HudC.ROT
	local function tafelMit(werte: { number }, ichNr: number, extra: any?): any
		local s: any = { phase = "spiel", modus = "dm", modusName = "Deathmatch", karte = "Test", ziel = 20, stufen = 17, rest = 200, teams = { 3, 5 }, tafel = {}, runde = 1, zombies = 0 }
		for i, w in werte do s.tafel[i] = { name = if i == ichNr then ich.DisplayName else "Bot" .. i, k = w, t = i, punkte = w, stufe = w, team = (i - 1) % 2, farbe = M.Color3.fromRGB(200, 100, 50), lebt = true, uid = if i == ichNr then ich.UserId else nil } end
		for k, v in extra or {} do s[k] = v end
		return s
	end
	-- Punkteband
	local l1, r1, u1 = HudC.bandBild(tafelMit({ 9, 7, 2 }, 2), ich.UserId)
	local l2, r2, u2 = HudC.bandBild(tafelMit({ 9, 7, 2 }, 2, { modus = "tdm", ziel = 30 }), ich.UserId)
	local l3, r3, u3 = HudC.bandBild(tafelMit({ 9 }, 1, { modus = "zm", zombies = 12 }), ich.UserId)
	pruefe("Punkteband: links man selbst, rechts der Beste der anderen, darunter Platz und Ziel; im Team Rot gegen Blau; bei Zombies die Zahl der Übrigen",
		l1.name == "Du" and l1.wert == "7" and r1.name == "Bot1" and r1.wert == "9" and u1 == "Platz 2 von 3  ·  Ziel: 20" and l2.name == "Rot" and l2.wert == "3" and r2.wert == "5" and u2 == "Platz 2 von 3  ·  Ziel: 30" and l3 == nil and r3 == nil and u3 == "Zombies übrig: 12",
		u1 .. " | " .. u2 .. " | " .. u3)
	-- Leben: der helle Balken bleibt bei Schaden stehen (Tween), der farbige springt sofort
	HudC.ruestung(0.82)
	local pgui = ich:WaitForChild("PlayerGui")
	local function such(name: string): any
		for _, o in pgui:GetDescendants() do
			if o.Name == name and not rawget(o, "_weg") then return o end
		end
		return nil
	end
	local leben = such("Leben")
	local weste = leben:FindFirstChild("Ruestung").Text
	local hell = leben:FindFirstChild("Weste1").BackgroundTransparency == 0 and leben:FindFirstChild("Weste2").BackgroundTransparency == 0 and leben:FindFirstChild("Weste3").BackgroundTransparency > 0
	HudC.leben(100, 100)
	local balken = leben:FindFirstChild("Spur"):FindFirstChild("Balken")
	local voll = balken.BackgroundColor3
	HudC.leben(20, 100)
	pruefe("Leben: Balkenlänge und Farbe folgen dem Stand, die Weste steht daneben (schwere Weste = zwei Kästchen, −18 %)", balken.Size.X.Scale == 0.2 and balken.BackgroundColor3 == ROT and voll == HudC.GRUEN and weste == "Weste −18 %" and hell, weste)
	-- Nachlade-Ring
	HudC.laden(0.5)
	local halb = HudC.ladeStriche()
	HudC.laden(nil)
	pruefe("Nachladen: der Ring ist bei der Hälfte halb voll und danach weg", halb == 8 and HudC.ladeStriche() == -1 and such("NachladeRing").Visible == false, halb)
	-- Abschuss-Liste: aus dem Vorrat, keine neuen Beschriftungen; Namen mit „<“ zerlegen die Schrift nicht
	local vorher = M.zaehler.TextLabel
	for i = 1, 12 do HudC.abschuss({ taeter = "A<b>" .. i, opfer = "B", kopf = i % 2 == 0 }, 0) end
	local zl = HudC.feedZeilen()
	pruefe("Abschuss-Liste: zwölf Abschüsse ohne eine neue Beschriftung, höchstens so viele Zeilen wie Platz", M.zaehler.TextLabel == vorher and #zl == HudC.teile.feedZeilen and string.find(zl[1].Text, "A&lt;b>", 1, true) ~= nil, #zl .. " Zeilen")
	do
		local dunkel = ""
		for _, c in { M.Color3.fromRGB(0, 0, 0), M.Color3.fromRGB(28, 26, 30), M.Color3.fromRGB(60, 10, 90), M.Color3.fromRGB(0, 0, 255), M.Color3.fromRGB(110, 60, 20) } do
			local h = HudC.lesbar(c)
			if 0.3 * h.R + 0.59 * h.G + 0.11 * h.B < 0.54 then dunkel ..= c:ToHex() .. " " end
		end
		local gelb = M.Color3.fromRGB(255, 194, 58)
		HudC.abschuss({ taeter = "Dunkel", opfer = "B", tf = M.Color3.fromRGB(10, 10, 12) }, 0)
		local zt = HudC.feedZeilen()
		local steht = false
		for _, z in zt do if string.find(z.Text, "Dunkel", 1, true) and not string.find(z.Text, "#0a0a0c", 1, true) then steht = true end end
		pruefe("Namen in dunkler Roboter-Farbe werden für die Anzeige aufgehellt, helle bleiben, wie sie sind", dunkel == "" and HudC.lesbar(gelb) == gelb and steht, dunkel)
	end
	-- Schadensrichtung: vier Treffer hintereinander nehmen vier verschiedene Bögen
	local bogen, versch = {}, 0
	for i = 1, 4 do
		HudC.richtung(i * 40)
		if not bogen[HudC.woher] then versch += 1 end
		bogen[HudC.woher] = true
	end
	pruefe("Schadensrichtung: mehrere Schützen sind gleichzeitig zu sehen", versch == 4 and HudC.woher.Rotation == 160, versch)
	-- Führung, Ende
	local A = AnsageC
	pruefe("Führung: allein vorn, gleichauf, dahinter; im Team zählt das Team; bei Zombies keine",
		A.fuehrung(tafelMit({ 5, 3 }, 1), ich.UserId) == 1 and A.fuehrung(tafelMit({ 5, 5 }, 2), ich.UserId) == 0 and A.fuehrung(tafelMit({ 5, 3 }, 2), ich.UserId) == -1
			and A.fuehrung(tafelMit({ 5, 3 }, 1, { modus = "tdm" }), ich.UserId) == -1 and A.fuehrung(tafelMit({ 5, 3 }, 2, { modus = "tdm" }), ich.UserId) == 1 and A.fuehrung(tafelMit({ 5 }, 1, { modus = "zm" }), ich.UserId) == nil)
	local ziele, fehlt = {}, ""
	for _, m in { "dm", "tdm", "gg", "bz", "kl", "rk", "zm" } do
		local z = A.ziel(tafelMit({ 1 }, 1, { modus = m }), 0)
		if string.sub(z, 1, 11) ~= "Dein Ziel: " or #z > 90 or ziele[z] then fehlt ..= m .. " " end
		ziele[z] = true
	end
	pruefe("Startkarte: jede Spielart hat ihren eigenen kurzen Satz zum Ziel", fehlt == "", fehlt)
	local e1 = A.endeBild(tafelMit({ 20, 7, 2 }, 1, { sieger = ich.DisplayName }), ich.UserId)
	local e2 = A.endeBild(tafelMit({ 20, 7, 2 }, 2, { sieger = "Bot1", ergebnis = { sieg = false } }), ich.UserId)
	local e3 = A.endeBild(tafelMit({ 20, 7 }, 2, { modus = "tdm", sieger = "Team Blau", siegerTeam = 1 }), ich.UserId)
	local e4 = A.endeBild(tafelMit({ 20, 7 }, 2, { modus = "tdm", sieger = "Unentschieden" }), ich.UserId)
	local e5 = A.endeBild(tafelMit({ 20 }, 1, { modus = "zm", runde = 6, sieger = "Welle 6 erreicht" }), ich.UserId)
	pruefe("Matchende: Sieg, Niederlage, Team-Sieg, Unentschieden und Zombies zeigen den richtigen Titel",
		e1.titel == "SIEG!" and e2.titel == "NIEDERLAGE" and e2.unter == "Bot1 gewinnt  ·  Platz 2 von 3" and e3.titel == "SIEG!" and e4.titel == "UNENTSCHIEDEN" and e5.titel == "WELLE 6 ERREICHT", e2.unter .. " | " .. e3.unter)
	-- Rangliste mit acht Spielern, man selbst auf Platz 7
	-- Endet gerade zufällig ein echtes Match, ist schon eine offen: erst wegräumen, sonst zählt deren Belohnung mit
	local schonOffen = A.rang ~= nil
	A.rangZu()
	M.lauf(0.5)
	-- … und auch, wenn es genau in dieser halben Sekunde endet (Startwert 961: zwei Belohnungen statt einer gezählt)
	if A.rang then
		schonOffen = true
		A.rangZu()
	end
	local dran = insz.danach
	A.rangliste(tafelMit({ 20, 12, 9, 7, 6, 5, 4, 1 }, 7, { phase = "ende", sieger = "Bot1" }), ich.UserId)
	local blatt = A.rang and A.rang:FindFirstChild("Blatt")
	local alle, eigenerHell = 0, false
	for i = 1, 8 do
		local o = blatt and blatt:FindFirstChild((if i <= 3 then "Podest" else "Rang") .. i)
		if o then alle += 1 end
		if i == 7 and o then eigenerHell = o:FindFirstChildOfClass("UIStroke") ~= nil and o:FindFirstChildOfClass("UIStroke").Thickness == 2 end
	end
	local warten = A.rang ~= nil and insz.danach == dran
	A.rangZu()
	local danachEins, zu = insz.danach == dran + 1, A.rang == nil
	M.lauf(0.1)
	local rangStand = string.format("eigener hell %s, wartet %s, Belohnungen %d → %d, noch offen %s", tostring(eigenerHell), tostring(warten), dran, insz.danach, tostring(not zu))
	pruefe("Rangliste: drei auf dem Podest, fünf darunter, eigener Platz hervorgehoben; erst nach dem Ausblenden kommt die Belohnung", alle == 8 and eigenerHell and warten and danachEins and zu, alle .. " Plätze, " .. rangStand .. (if schonOffen then ", vorher war eine echte offen" else ""))
	-- Bilder der Fähigkeiten: jede hat ihr eigenes kleines Modell, keins passt nicht ins Bild, keins ist gleich
	do
		local PB = geladen["client/PerkBild"]
		local PD0 = Kampf.PERKS or geladen["shared/PerkDaten"]
		local fehlen, gross, gleich, kleinste, groesste = "", "", "", 999, 0
		local gesehen: { [string]: string } = {}
		for _, u in PD0.LISTE do
			local kasten = M.Instance.new("Frame")
			local vp = PB.bild(kasten, u.id)
			local n, form = 0, ""
			for _, x in vp and vp:GetDescendants() or {} do
				if x.ClassName == "Part" or x.ClassName == "WedgePart" then
					n += 1
					form ..= string.format("%.1f/%.1f/%.1f;", x.Position.X, x.Position.Y, x.Size.X)
					if math.abs(x.Position.X) > 3 or math.abs(x.Position.Y) > 3 then gross ..= u.id .. " " end
				end
			end
			if not vp or n < 6 then fehlen ..= u.id .. " " end
			if gesehen[form] then gleich ..= u.id .. " " end
			gesehen[form] = u.id
			kleinste, groesste = math.min(kleinste, n), math.max(groesste, n)
		end
		pruefe("Fähigkeiten: Alle 50 haben ein eigenes Bild aus mindestens 6 Teilen, das in den Rahmen passt", #PD0.LISTE == 50 and fehlen == "" and gross == "" and gleich == "" and groesste <= 90,
			kleinste .. "–" .. groesste .. " Teile" .. (if fehlen ~= "" then ", fehlt: " .. fehlen else "") .. (if gross ~= "" then ", zu groß: " .. gross else "") .. (if gleich ~= "" then ", gleich: " .. gleich else ""))
	end
	-- Bilder für Aufsätze, Westen, Helm, Münzen und Geschenk: Alles, was ein Level bringt, und jede Zeile im Arsenal hat eins
	do
		local PB, Zi, DD = geladen["client/PerkBild"], geladen["shared/Ziele"], geladen["shared/Daten"]
		local Bu = geladen["client/Buehne"]
		local fehlen, gross, gleich, zahl = "", "", "", 0
		local gesehen: { [string]: boolean } = {}
		local function sehen(nr: number, was: string)
			local vp = M.Instance.new("Frame")
			local blick = Bu.teil and Bu.teil(vp, nr)
			local n, form = 0, ""
			for _, x in vp:GetDescendants() do
				if x.ClassName == "Part" then
					n += 1
					form ..= string.format("%.1f/%.1f/%.1f;", x.Position.X, x.Position.Y, x.Size.X)
					if math.abs(x.Position.X) > 2.7 or math.abs(x.Position.Y) > 2.7 then gross ..= was .. " " end
				end
			end
			if not blick or n < 5 then fehlen ..= was .. " " end
			if gesehen[form] then gleich ..= was .. " " end
			gesehen[form] = true
			zahl += 1
		end
		for pn, platz in DD.AUFSATZ_PLATZ do
			for st0, a in DD.AUFSATZ[platz] do sehen(Zi.bildNr("aufsatz", st0 - 1, platz), a.n) end
		end
		for st0 = 2, #DD.WESTE do sehen(Zi.bildNr("weste", st0 - 1), DD.WESTE[st0].n) end
		for st0 = 2, #DD.HELM do sehen(Zi.bildNr("helm", st0 - 1), DD.HELM[st0].n) end
		sehen(Zi.MUENZEN, "Münzen")
		sehen(Zi.GESCHENK, "Geschenk")
		sehen(Zi.ABZEICHEN, "Abzeichen")
		local ohne = ""
		for lv = 2, 100 do
			for _, x in Zi.levelPreise({ pr = 0 }, lv) do
				local leer = not x.bild
				if x.bild and x.bild[1] == "p" and not PB.TEILE[x.bild[2]] then -- Gesten (ab 901) zeichnet Gestenbild.luau
					local vp = M.Instance.new("Frame")
					leer = not (Bu.teil and Bu.teil(vp, x.bild[2])) or #vp:GetDescendants() < 10
					vp:Destroy()
				end
				if leer then ohne ..= lv .. ":" .. x.n .. " " end
			end
		end
		pruefe("Belohnungs-Bilder: Jeder Aufsatz, jede Weste, Helm, Münzen, Geschenk und Abzeichen hat ein eigenes Bild; kein Level der Level-Straße ohne Bild", zahl == 23 and fehlen == "" and gross == "" and gleich == "" and ohne == "",
			zahl .. " Bilder" .. (if fehlen ~= "" then ", fehlt: " .. fehlen else "") .. (if gross ~= "" then ", zu groß: " .. gross else "") .. (if gleich ~= "" then ", gleich: " .. gleich else "") .. (if ohne ~= "" then ", ohne Bild: " .. ohne else ""))
	end
	-- Mehrfach-Abschüsse
	local merk = insz.sagen["DOPPELSCHLAG"] or 0
	A.gestorben()
	A.abschuss()
	local eins = (insz.sagen["DOPPELSCHLAG"] or 0) - merk
	A.abschuss()
	pruefe("Serie: der zweite Abschuss kurz danach ist ein „DOPPELSCHLAG“, der erste allein nicht", eins == 0 and (insz.sagen["DOPPELSCHLAG"] or 0) == merk + 1)
	-- Blende: bleibt nie im Schwarzen hängen
	A.zu(0)
	local zu = A.blende.BackgroundTransparency == 0
	M.lauf(3)
	pruefe("Blende: geht nach höchstens 2,5 s von selbst wieder auf", zu and A.blende.BackgroundTransparency == 1)
	-- Chat: weg, solange irgendein Fenster offen ist
	local wart = 0
	while standLetzt.phase == "ende" and wart < 60 do M.lauf(0.5) wart += 1 end -- am Matchende bleibt das Menü offen (und der Chat zu)
	Gui.menu(false)
	Gui.lohn.zu()
	HudC.chat("menue", false)
	local an1 = M.coreGui.Chat
	HudC.chat("menue", true)
	HudC.chat("rangliste", true)
	HudC.chat("menue", false)
	local an2 = M.coreGui.Chat
	HudC.chat("rangliste", false)
	pruefe("Chat: hinter Menü und Rangliste ausgeblendet, danach wieder da", an1 == true and an2 == false and M.coreGui.Chat == true)
	local tcs = game:GetService("TextChatService")
	local e = tcs.OnIncomingMessage({ Text = "Gib /? ein, um Befehle zu sehen" })
	pruefe("Chat: Roblox’ Begrüßung bleibt leer, Nachrichten von Spielern gehen durch", e ~= nil and e.Text == " " and tcs.OnIncomingMessage({ Text = "wie geht /?", TextSource = {} }) == nil and tcs.OnIncomingMessage({ Text = "Hallo" }) == nil)
	-- Zeichen, die in den Roblox-Schriften fehlen (leeres Kästchen) oder auf dunklem Grund unlesbar sind – in keinem Text im Code (Kommentare zählen nicht)
	-- (steht in tests/lauf.sh, dort sind die Quelltexte da)
	-- Anordnung am Handy: Knöpfe mindestens 44 px, nichts überlappt, nichts ragt hinaus
	local camM = workspace.CurrentCamera
	local gefeuert, gezogen = nil :: boolean?, 0
	Gui.menu(false)
	Gui.touchKnoepfe({ feuer = function(x: boolean) gefeuert = x end, ziehen = function(dx: number) gezogen += dx end, zielen = function() end, laden = function() end, ducken = function() end,
		sprint = function() return true end, tafel = function() end, menue = function() end, basis = function() end, nutzen = function() end })
	local KNOEPFE = { "feuer", "zielen", "laden", "ducken", "sprint", "nutzen", "menue", "tafel", "basis" }
	local function eck(name: string, b: number, h: number): { number }
		local o = HudC.teile[name]
		local w, hh = o.Size.X.Scale * b + o.Size.X.Offset, o.Size.Y.Scale * h + o.Size.Y.Offset
		local ax, ay = if o.AnchorPoint then o.AnchorPoint.X else 0, if o.AnchorPoint then o.AnchorPoint.Y else 0
		local x, y = o.Position.X.Scale * b + o.Position.X.Offset - ax * w, o.Position.Y.Scale * h + o.Position.Y.Offset - ay * hh
		return { x, y, x + w, y + hh }
	end
	local maengel = {}
	for _, g in { { 812, 375, true }, { 844, 390, true }, { 667, 375, true }, { 1024, 768, true }, { 810, 444, false }, { 1280, 720, false } } do
		local b, h, touch = g[1] :: number, g[2] :: number, g[3] :: boolean
		HudC.anordnen(b, h, touch)
		-- XP-Balken: der sichtbare Strich (8 px, 16 px über der Unterkante des Rahmens) liegt frei
		do
			local x, l, m = eck("xp", b, h), eck("leben", b, h), eck("muni", b, h)
			local oben, unten = x[4] - 16, x[4] - 8
			if oben < 0 or unten > h then table.insert(maengel, b .. ": XP-Balken ragt hinaus") end
			for _, q in { l, m } do
				if x[1] < q[3] and x[3] > q[1] and oben < q[4] and unten > q[2] then table.insert(maengel, b .. ": XP-Balken liegt über einer Karte") end
			end
		end
		local namen = { "leben", "muni", "band", "feed", "schrott", "eHinweis", "banner", "hinweis", "zerstoert" }
		if touch then for _, k in KNOEPFE do table.insert(namen, k) end end
		local e: { [string]: { number } } = {}
		for _, k in namen do e[k] = eck(k, b, h) end
		if not touch then -- mit der Maus so breit wie der Text: der längste deutsche (20 Zeichen Name, Kopfschuss) misst rund 640 px
			local z, halb = e.zerstoert, if h < 500 then 270 else 320
			z[1], z[3] = z[1] - halb, z[3] + halb
		end
		if touch then
			-- Sprungknopf von Roblox
			local gr = if math.min(b, h) <= 500 then 70 else 120
			e.sprung = if gr == 70 then { b - 95, h - 90, b - 25, h - 20 } else { b - 170, h - 210, b - 50, h - 90 }
			table.insert(namen, "sprung")
		end
		for i, a in namen do
			local x = e[a]
			if x[1] < 0 or x[2] < 0 or x[3] > b or x[4] > h then table.insert(maengel, b .. ": " .. a .. " ragt hinaus") end
			if table.find(KNOEPFE, a) and (x[3] - x[1] < 44 or x[4] - x[2] < 44) then table.insert(maengel, b .. ": " .. a .. " zu klein") end
			for j = i + 1, #namen do
				local y = e[namen[j]]
				local nieZugleich = a == "hinweis" and namen[j] == "zerstoert" -- „Nachladen …“ gibt es nur mit Figur
				-- Ist neben den Knöpfen kein Platz, steht „ZERSTÖRT …“ mit Absicht in der Zeile des Punktebands; „Platz 3 von 6“ macht so lange Platz (Hud.zeile)
				nieZugleich = nieZugleich or a == "band" and namen[j] == "zerstoert" and HudC.texteEng
				if not nieZugleich and x[1] < y[3] and y[1] < x[3] and x[2] < y[4] and y[2] < x[4] then table.insert(maengel, b .. ": " .. a .. " auf " .. namen[j]) end
			end
		end
	end
	pruefe("Anordnung (812×375, 844×390, 667×375, 1024×768 mit Finger; 810×444 und 1280×720 mit Maus): nichts überlappt, nichts ragt hinaus, Knöpfe mindestens 44 px", #maengel == 0, table.concat(maengel, ", "))
	-- Feuerknopf: halten schießt, ziehen dreht weiter, ein zweiter Finger stört nicht
	local T = M.Enum.UserInputType.Touch
	local f1, f2 = { UserInputType = T, Position = { X = 100, Y = 100 }, KeyCode = M.Enum.KeyCode.Unknown }, { UserInputType = T, Position = { X = 300, Y = 50 }, KeyCode = M.Enum.KeyCode.Unknown }
	HudC.teile.feuer.InputBegan:Fire(f1)
	local an = gefeuert
	f1.Position = { X = 130, Y = 100 }
	UIS.InputChanged:Fire(f1)
	f2.Position = { X = 500, Y = 50 }
	UIS.InputChanged:Fire(f2)
	UIS.InputEnded:Fire(f2, false)
	local nochAn = gefeuert
	UIS.InputEnded:Fire(f1, false)
	pruefe("Handy: Der Feuerknopf schießt beim Halten, Ziehen zielt weiter, ein zweiter Finger beendet das Feuer nicht", an == true and gezogen == 30 and nochAn == true and gefeuert == false, tostring(gezogen))
	-- R-3.3: Glas-Tasten und das kleine Handy (Bildschirm 705×338, gemessen an einem Samsung Galaxy A06 in Studio)
	do
	(function() -- eigene Funktion: Eine Luau-Funktion darf höchstens 200 locals haben
		local GlasC: any = geladen["client/Glas"]
		local undurch, text = {}, {}
		for _, k in KNOEPFE do
			local o = HudC.teile[k]
			if o.BackgroundTransparency < 0.75 then table.insert(undurch, k) end
			if o.Text ~= "" or not o:FindFirstChild("Symbol") then table.insert(text, k) end
		end
		pruefe("Handy-Tasten: klares Glas mit gezeichnetem Symbol, man sieht das Spiel hindurch", #undurch == 0 and #text == 0, "zu dicht: " .. table.concat(undurch, ",") .. " | ohne Symbol: " .. table.concat(text, ","))
		local hell = ""
		if GlasC and Gui.touchStand then
			local z, d, s = HudC.teile.zielen, HudC.teile.ducken, HudC.teile.sprint
			Gui.touchStand(true, false)
			hell ..= (if GlasC.istAn(z) and not GlasC.istAn(d) then "Z" else "-")
			Gui.touchStand(false, true)
			hell ..= (if GlasC.istAn(d) and not GlasC.istAn(z) then "D" else "-")
			Gui.touchStand(false, false)
			hell ..= (if not GlasC.istAn(d) and not GlasC.istAn(z) then "A" else "-")
			s.Activated:Fire()
			hell ..= (if GlasC.istAn(s) then "S" else "-")
			GlasC.an(s, false)
		end
		pruefe("Handy-Tasten: Zielen, Ducken und Sprint leuchten weiß, solange sie eingeschaltet sind", hell == "ZDAS", hell)
		local b, h = 705, 338
		local bild0 = camM.ViewportSize
		camM.ViewportSize = M.Vector2.new(b, h)
		HudC.anordnen(b, h, true)
		if Gui.menuPlatz then Gui.menuPlatz() end
		-- Abschuss-Liste: Fette Schrift in Größe 12 braucht im Mittel rund 7,3 px je Zeichen. Passt die Zeile, steht auch das Opfer da
		HudC.abschuss({ taeter = "Schraubinator3000", opfer = "DonnerblechXXL", kopf = true, tf = M.Color3.fromRGB(255, 90, 80), of = M.Color3.fromRGB(110, 170, 255) }, 0)
		local zeile = ""
		for _, q in HudC.feedZeilen() do if string.find(q.Text, "Schraub", 1, true) then zeile = q.Text end end
		local nackt = string.gsub(zeile, "<[^>]+>", "")
		-- zwischen den Namen halten Leerzeichen (2,8 px in Größe 12) den Platz für das Waffenbild frei
		local ohneLuecke, luecke = string.gsub(nackt, " ", "")
		local breit, platz = (utf8.len(ohneLuecke) :: number) * 6.4 + luecke * 2.8 + 20, HudC.teile.feed.Size.X.Offset
		pruefe("Kleines Handy: In der Abschuss-Liste stehen immer beide Namen", breit <= platz and string.find(nackt, "Schraub", 1, true) ~= nil and string.find(nackt, "Donner", 1, true) ~= nil, nackt .. " = " .. math.floor(breit) .. " von " .. platz .. " px")
		-- Punkteband: für den Namen des Gegners bleiben mindestens 50 px in einer Zeile
		HudC.band(tafelMit({ 9, 7, 2 }, 2), ich.UserId)
		local seite: any = such("Rechts")
		local nam = seite and seite:FindFirstChild("Name")
		local nb = if nam then nam.Size.X.Scale * seite.Size.X.Offset + nam.Size.X.Offset else 0
		pruefe("Kleines Handy: Im Punkteband ist Platz für den Namen des Gegners, in einer Zeile", nb >= 50 and nam.Size.Y.Offset > 0 and nam.Size.Y.Offset <= 18, math.floor(nb) .. " px, Zeile " .. tostring(nam and nam.Size.Y.Offset))
		-- Menü: mindestens ein Viertel mehr Inhalt als bis R-3.2 (dort 338 × 0,86 − 12 − 112 = 166,7 px)
		Gui.menu(true, "spielen")
		M.lauf(0.4)
		local menue: any = such("Menue")
		local hoch = menue.Size.Y.Scale * h + menue.Size.Y.Offset
		local oben = h * 0.5 + menue.Position.Y.Offset - hoch / 2
		local inh: any = nil
		for _, o in menue:GetDescendants() do if o:IsA("ScrollingFrame") and o.Name == "Inhalt" then inh = o end end
		pruefe("Kleines Handy: Das Menü zeigt mindestens 25 % mehr Inhalt und ragt nicht hinaus", Gui.seiteHoch >= 166.7 * 1.25 and oben >= 0 and oben + hoch <= h, string.format("%.0f px Inhalt (bis R-3.2: 167), oben %.0f", Gui.seiteHoch, oben))
		pruefe("Kleines Handy: Die Abstimmung hat die ganze Breite, der Name der Karte bleibt lesbar", inh ~= nil and inh.Size.X.Scale == 1, tostring(inh and inh.Size.X.Scale))
		-- Meldungen: im offenen Menü oben in der Titelzeile; in der Lobby macht die Karte „Als Nächstes“ Platz
		local mOrt = HudC.teile.meldungen.Position.Y.Offset
		pruefe("Kleines Handy: Meldungen liegen bei offenem Menü in der Titelzeile, nicht über der Abstimmung", mOrt <= 10, mOrt)
		Gui.menu(false)
		local lob = table.clone(standLetzt)
		lob.phase, lob.wahl, lob.stimmen, lob.ergebnis, lob.podest, lob.untaetig = "pause", lob.wahl or {}, lob.stimmen or {}, nil, nil, nil
		local echt = standLetzt
		for _, o in HudC.teile.meldungen:GetChildren() do if o:IsA("TextLabel") then o:Destroy() end end
		Gui.standNeu(lob)
		Gui.menu(false)
		local GLC: any = geladen["client/GestenLeiste"]
		GLC.zeigen(false)
		local karteZ: any = such("LobbyZiel")
		local frei = karteZ.Visible
		Gui.meldung("Portal: Team-Deathmatch auf Containerhafen, 1 Stimme")
		local dabei = karteZ.Visible
		-- Warten, bis alle Meldungen verschwunden sind (in der Zeit können neue kommen); solange eine da ist, darf die Karte nie zu sehen sein
		local wieder, stoert = false, 0
		for _ = 1, 120 do
			M.lauf(0.3)
			Gui.standNeu(lob)
			local da = false
			for _, o in HudC.teile.meldungen:GetChildren() do if o:IsA("TextLabel") then da = true end end
			if da and karteZ.Visible then stoert += 1 end
			if not da then
				wieder = karteZ.Visible
				break
			end
		end
		-- Die Leiste geht nur in der Halle auf und nur bei geschlossenem Menü. In den 9 Sekunden lief die Uhr des Servers weiter: Vielleicht hat eine neue Pause
		-- das Menü geöffnet, oder es läuft ein Match und die Halle ist abgebaut – dann stellt der Test ein Stück Boden hin.
		-- Ist der eigene Roboter gerade zerstört (bei Zombies und in der Klassik bis zur nächsten Welle oder Runde), steht so lange eine einfache Figur da.
		Gui.menu(false)
		local halle: any, figurEcht: any, ersatz: any = nil, ich.Character, nil
		if not (figurEcht and figurEcht.PrimaryPart) then
			ersatz = M.inst("Model", "Ersatz")
			local rumpf = M.inst("Part", "HumanoidRootPart")
			local lobby = workspace:FindFirstChild("Lobby")
			local boden = lobby and lobby:FindFirstChild("Boden")
			rumpf.Position = (if boden then boden.Position else M.Vector3.zero) + M.Vector3.new(0, 5, 0)
			rumpf.Parent = ersatz
			ersatz.PrimaryPart = rumpf
			ich.Character = ersatz
		end
		if not GLC.inLobby() then
			halle = M.inst("Model", "Lobby")
			local b = M.inst("Part", "Boden")
			b.Position = ich.Character.PrimaryPart.Position - M.Vector3.new(0, 3, 0)
			b.Parent = halle
			halle.Parent = workspace
		end
		GLC.zeigen(true)
		local gestenAuf, beiGesten = GLC.offen, karteZ.Visible
		GLC.zeigen(false)
		if halle then halle:Destroy() end
		if ersatz then
			ich.Character = figurEcht
			ersatz:Destroy()
		end
		pruefe("Kleines Handy: Solange eine Meldung oder die Gesten-Leiste da ist, liegt keine Karte darunter; danach kommt sie wieder", frei == true and dabei == false and wieder == true and stoert == 0 and gestenAuf == true and beiGesten == false,
			tostring(frei) .. " / " .. tostring(dabei) .. " / " .. tostring(wieder) .. " / " .. tostring(beiGesten) .. ", Leiste offen: " .. tostring(gestenAuf))
		camM.ViewportSize = bild0
		HudC.anordnen(1280, 720, true)
		if Gui.menuPlatz then Gui.menuPlatz() end
		Gui.standNeu(echt)
		Gui.menu(false)
	end)()
	end
	-- Magazin als Striche: ein Strich je Schuss, große Magazine zusammengefasst; der letzte Schuss bleibt sichtbar
	do
		local w = {}
		if HudC.magazin then
			for _, q in { { 30, 30 }, { 15, 30 }, { 1, 30 }, { 0, 30 }, { 100, 100 }, { 50, 100 }, { 1, 100 }, { 1, 1 } } do
				HudC.munition(q[1], q[2], "Test")
				local v, n = HudC.magazin()
				table.insert(w, v .. "/" .. n)
			end
			HudC.keineWaffe()
		end
		local s = table.concat(w, " ")
		pruefe("Munition: Die Striche zeigen den Rest im Magazin", s == "30/30 15/30 1/30 0/30 30/30 15/30 1/30 1/1", s)
	end
	-- R-2.9: In der Lobby keine Kampfknöpfe und kein Lebensbalken, im Match schon
	do
		local echt = standLetzt
		local lob = table.clone(echt)
		lob.phase, lob.wahl, lob.stimmen, lob.ergebnis, lob.podest, lob.untaetig = "pause", lob.wahl or {}, lob.stimmen or {}, nil, nil, nil
		Gui.standNeu(lob)
		local weg = not HudC.teile.feuer.Visible and not HudC.teile.sprint.Visible and HudC.teile.menue.Visible and not HudC.teile.leben.Visible
		local sp = table.clone(lob)
		sp.phase, sp.modus = "spiel", "zm"
		sp.tafel = { { uid = ich.UserId, name = "Ich", punkte = 1250, k = 0, t = 0, d = 0 } }
		sp.runde, sp.zombies, sp.ziel, sp.teams, sp.rk = 1, 3, 0, { 0, 0 }, nil
		sp.klWahl, sp.klPhase = nil, nil -- der echte Stand kann mitten in einer Klassik-Wahl stehen; dort fehlen die Knöpfe mit Absicht (Prüfung unten)
		Gui.standNeu(sp)
		local da = HudC.teile.feuer.Visible and HudC.teile.sprint.Visible and HudC.teile.leben.Visible
		local shop = HudC.teile.schrott.Text
		pruefe("Handy: Kampfknöpfe und Lebensbalken nur im Match, in der Lobby ist das Bild frei", weg and da, tostring(weg) .. " / " .. tostring(da))
		pruefe("Zombies: Die eigenen Punkte stehen links in der Anzeige, vom Kaufmenü ist nichts mehr zu lesen (seit R-4.6 kauft man nur auf der Karte)", string.find(shop, "1.250 Punkte", 1, true) ~= nil and string.find(shop, "SHOP", 1, true) == nil, shop)
		-- Klassik mit offenen Karten: keine Kampfknöpfe dahinter; ohne Karten sind sie wieder da
		local mitKarten = table.clone(sp)
		mitKarten.modus, mitKarten.klPhase = "kl", "kampf"
		mitKarten.klWahl = { { id = R.PERKS.LISTE[1].id, n = "Name", d = "Text", farbe = "#ffffff", selten = "Selten", stufe = 1, max = 3 } }
		Gui.standNeu(mitKarten)
		local hinter = Gui.wahlFenster.Visible and not HudC.teile.feuer.Visible and not HudC.teile.sprint.Visible
		Gui.standNeu(sp)
		pruefe("Klassik am Handy: Solange die Fähigkeiten-Karten offen sind, liegen keine Kampfknöpfe dahinter", hinter and not Gui.wahlFenster.Visible and HudC.teile.feuer.Visible, tostring(hinter) .. " / " .. tostring(HudC.teile.feuer.Visible))
		Gui.standNeu(lob)
		Gui.menu(false)
		-- Klassik-Karten auf kleinem Bild: 92 statt 150 px (Größen und Überlappung: tests/faehigkeiten.sh), Texte passen sich an
		local klein0 = HudC.klein
		HudC.klein = true
		Gui.klWahl({ { id = R.PERKS.LISTE[1].id, n = "Name", d = "Text", farbe = "#ffffff", selten = "Selten", stufe = 1, max = 3 } }, 20)
		local karte = Gui.wahlKarten()[1]
		local bild, titel = karte and karte:FindFirstChild("Bild"), karte and karte:FindFirstChild("Titel")
		pruefe("Klassik-Karten am Handy: kleineres Bild, Name und Text schrumpfen statt abgeschnitten zu werden", bild ~= nil and bild.Size.a[2] == 92 and titel.TextScaled == true and karte:FindFirstChild("Text").TextScaled == true, bild and tostring(bild.Size.a[2]))
		Gui.klWahl(nil)
		HudC.klein = klein0
		Gui.standNeu(echt)
		Gui.menu(false)
	end
	Gui.touch = false
	for _, k in KNOEPFE do HudC.teile[k].Visible = false end
	-- R-2.9: Tasten, die im Chat landen („verarbeitet“), öffnen weder Menü noch Punktetafel; am Controller schließt B das Menü
	do
		local K = M.Enum.KeyCode
		local function druck(key: any, verarbeitet: boolean)
			UIS.InputBegan:Fire({ UserInputType = M.Enum.UserInputType.Keyboard, KeyCode = key }, verarbeitet)
			UIS.InputEnded:Fire({ UserInputType = M.Enum.UserInputType.Keyboard, KeyCode = key }, verarbeitet)
		end
		Gui.menu(false)
		local frei = Gui.menuOffen == false
		druck(K.M, true)
		local chatZu = not Gui.menuOffen
		UIS.InputBegan:Fire({ UserInputType = M.Enum.UserInputType.Keyboard, KeyCode = K.Tab }, true)
		local tafelZu = not Gui.tafel.Visible
		druck(K.M, false)
		local auf = Gui.menuOffen
		druck(K.ButtonB, false)
		local bZu = not Gui.menuOffen
		pruefe("Tasten: Ein „m“ oder Tab im Chat öffnet nichts, M sonst schon; am Controller schließt B das Menü", frei and chatZu and tafelZu and auf and bZu, tostring(frei) .. " " .. tostring(chatZu) .. " " .. tostring(tafelZu) .. " " .. tostring(auf) .. " " .. tostring(bZu))
		-- Der Hinweis an den Geräten der Lobby kommt vom Server und ist deutsch
		local S = geladen["shared/Sprache"]
		local pr = M.Instance.new("ProximityPrompt")
		pr.ActionText, pr.ObjectText = "Öffnen", "ARSENAL"
		pr:SetAttribute("AktionDe", "Öffnen")
		pr:SetAttribute("DingDe", "ARSENAL")
		local s0 = S.sprache
		S.setzen("en")
		game:GetService("ProximityPromptService").PromptShown:Fire(pr)
		local en = pr.ActionText .. " " .. pr.ObjectText
		S.setzen("de")
		game:GetService("ProximityPromptService").PromptShown:Fire(pr)
		pruefe("Lobby-Geräte: Der Hinweis „Öffnen“ erscheint in der Sprache des Spielers", en == "Open ARMORY" and pr.ActionText .. " " .. pr.ObjectText == "Öffnen ARSENAL", en)
		S.setzen(s0)
	end
	-- Controller: beim Öffnen des Menüs ist der Reiter gewählt, beim Schließen nichts
	UIS.GetLastInputType = nil
	local GS = game:GetService("GuiService")
	local eingabe0 = Gui.eingabe
	Gui.eingabe = function() return "pad" end
	local wahlVorher, phaseVorher = Gui.stand.klWahl, Gui.stand.phase
	Gui.stand.klWahl = nil -- offene Klassik-Karten würden nach dem Schließen mit Absicht wieder gewählt (nächste Prüfung)
	Gui.klWahl(nil)
	Gui.menu(false)
	Gui.menu(true, "arsenal")
	local gewaehlt = GS.SelectedObject
	Gui.menu(false)
	local danachLeer = GS.SelectedObject == nil
	if phaseVorher ~= "ende" then
		Gui.stand.phase = "spiel"
		Gui.stand.klWahl = { { id = R.PERKS.LISTE[1].id, n = "Name", d = "Text", farbe = "#ffffff", selten = "Selten", stufe = 1, max = 3 } }
		Gui.menu(true, "arsenal")
		local verdeckt = not Gui.wahlFenster.Visible
		Gui.menu(false)
		pruefe("Controller: Sind noch Fähigkeiten-Karten offen, ist nach dem Schließen des Menüs wieder die erste Karte gewählt", verdeckt and Gui.wahlFenster.Visible and GS.SelectedObject ~= nil and GS.SelectedObject == Gui.wahlKarten()[1], tostring(verdeckt) .. " / " .. tostring(GS.SelectedObject and GS.SelectedObject.Name))
		Gui.klWahl(nil)
	end
	Gui.stand.klWahl, Gui.stand.phase = wahlVorher, phaseVorher
	Gui.eingabe = eingabe0
	pruefe("Controller: Im geöffneten Menü ist gleich der offene Reiter gewählt, beim Schließen ist die Auswahl weg", gewaehlt ~= nil and gewaehlt == Gui.ersterKnopf() and (danachLeer or Gui.menuOffen), tostring(gewaehlt and gewaehlt.Text))
	-- Controller: Die Seite wird neu gezeichnet (neuer Kontostand), während ein Knopf darauf gewählt ist: Gewählt bleibt der Knopf an derselben Stelle.
	-- Bis R-1.5 sprang die Auswahl jedes Mal hinauf zum Reiter
	do
		Gui.eingabe = function() return "pad" end
		Gui.menu(true, "arsenal")
		local menue = Gui.ersterKnopf()
		while menue and menue.Name ~= "Menue" do menue = menue.Parent end
		local function knoepfe(): { any }
			local l = {}
			for _, o in menue and menue:GetDescendants() or {} do
				if o.ClassName == "ScrollingFrame" then
					for _, b in o:GetDescendants() do
						if b:IsA("GuiButton") and not table.find(l, b) then table.insert(l, b) end
					end
				end
			end
			return l
		end
		local vor = knoepfe()
		local nr = math.min(4, #vor)
		local alt = vor[nr]
		GS.SelectedObject = alt
		Gui.profilNeu(Gui.profil)
		local jetzt = GS.SelectedObject
		local neuGebaut = alt ~= nil and rawget(alt, "_weg") == true
		local gleich = jetzt ~= nil and not rawget(jetzt, "_weg") and jetzt:IsDescendantOf(menue) and table.find(knoepfe(), jetzt) == nr and jetzt ~= Gui.ersterKnopf()
		-- ist der Reiter selbst gewählt, bleibt er es
		GS.SelectedObject = Gui.ersterKnopf()
		Gui.profilNeu(Gui.profil)
		local reiterBleibt = GS.SelectedObject == Gui.ersterKnopf()
		Gui.menu(false)
		Gui.eingabe = eingabe0
		pruefe("Controller: Wird die Seite neu gezeichnet, bleibt der Knopf an derselben Stelle gewählt (Arsenal), ein gewählter Reiter auch", neuGebaut and gleich and reiterBleibt,
			"Knopf " .. nr .. " von " .. #vor .. ": " .. tostring(neuGebaut) .. " / " .. tostring(gleich) .. " / " .. tostring(reiterBleibt))
	end
	fehlerZeigen("Anzeige und Inszenierung")
	-- Lebendige Anzeige: Kopf des eigenen Roboters, Waffenbild und Patronen, Führung und Schlussuhr, Bilder in der Abschuss-Liste
	;(function() -- eigene Funktion: Eine Luau-Funktion darf höchstens 200 locals haben
		local Lei, Tw = geladen["client/Leistung"], game:GetService("TweenService")
		local stufeVor = Lei.stufe
		Lei.stufe = 3
		HudC.anordnen(1280, 720, false)
		local function rahmen(eltern: any, name: string): { any }
			local l = {}
			for _, o in eltern and eltern:GetDescendants() or {} do
				if o.Name == name then table.insert(l, o) end
			end
			return l
		end
		-- zählt, was die Anzeige in dieser Zeit setzt, bewegt und neu anlegt
		local meta: any = getmetatable(leben)
		local function zaehlen(tun: () -> ()): (number, number, number, number)
			local setzt, bewegt, endlos, neu = 0, 0, 0, 0
			local altSetzen, altTween, altNeu = meta.__newindex, Tw.Create, M.Instance.new
			meta.__newindex = function(o: any, k: any, v: any)
				setzt += 1
				altSetzen(o, k, v)
			end
			rawset(Tw, "Create", function(t: any, o: any, info: any, ziel: any)
				bewegt += 1
				if (info.a[4] or 0) < 0 then endlos += 1 end
				return altTween(t, o, info, ziel)
			end)
			local vor = 0
			for _, n in M.zaehler do vor += n end
			local gut, was = pcall(tun)
			for _, n in M.zaehler do neu += n end
			neu -= vor
			meta.__newindex = altSetzen
			rawset(Tw, "Create", nil)
			if not gut then error(was) end
			return setzt, bewegt, endlos, neu
		end
		-- Kopf
		local kopf = leben:FindFirstChild("Kopf"):FindFirstChild("Symbol")
		local function huelle(): string
			local t = ""
			for _, f in kopf:GetChildren() do if f.ClassName == "Frame" then t ..= f.BackgroundColor3:ToHex() .. (if f.Visible then "+" else "-") end end
			return t
		end
		HudC.ruestung(1)
		HudC.leben(100, 100)
		HudC.band(tafelMit({ 3, 2 }, 1), ich.UserId)
		local a = huelle()
		local blau = tafelMit({ 3, 2 }, 1)
		blau.tafel[1].farbe = M.Color3.fromRGB(40, 90, 255)
		HudC.band(blau, ich.UserId)
		local b = huelle()
		HudC.ruestung(1, R.KOPF - 0.4)
		local c = huelle()
		HudC.ruestung(1, R.KOPF)
		pruefe("Kopf neben dem Lebensbalken: hat die Farbe des eigenen Roboters und trägt einen Helm, wenn man einen trägt", a ~= b and b ~= c and huelle() == b)
		local rand = leben:FindFirstChildOfClass("UIStroke")
		local dickVoll = rand.Thickness
		local _, _, endlos = zaehlen(function() HudC.leben(18, 100) end)
		local _, bewegtRuhig = zaehlen(function() for _ = 1, 60 do HudC.leben(18, 100) end end)
		pruefe("Wenig Leben: dicker Rand (auch ohne Farbe zu sehen), danach steht alles still – keine Bewegung ohne Ende", rand.Thickness > dickVoll and endlos == 0 and bewegtRuhig == 0, endlos .. " endlose Bewegungen")
		HudC.leben(100, 100)
		-- Waffe und Patronen
		local karte = such("MunitionKarte")
		local formen, mangel, wenigste = {}, "", 99
		for _, w in D.WAFFEN do
			HudC.munition(w.d.mag, w.d.mag, w.n, w.m)
			local bild = karte:FindFirstChild("Waffe")
			local form, zahl = "", 0
			for _, t in bild and bild.Visible and bild:GetChildren() or {} do
				if t.Visible then
					zahl += 1
					form ..= string.format("%.1f/%.1f/%.1f;", t.Position.X.Offset, t.Position.Y.Offset, t.Size.X.Offset)
					if math.abs(t.Position.X.Offset) > bild.Size.X.Offset / 2 or math.abs(t.Position.Y.Offset) > bild.Size.Y.Offset / 2 then mangel ..= w.n .. " ragt hinaus " end
				end
			end
			if zahl < 7 or formen[form] then mangel ..= w.n .. " " end
			formen[form] = true
			wenigste = math.min(wenigste, zahl)
		end
		pruefe("Munition: Jede der elf Waffen hat ihr eigenes gezeichnetes Bild in der Tafel", mangel == "", wenigste .. " Teile und mehr " .. mangel)
		local w1 = D.WAFFEN[1]
		local kRand = karte:FindFirstChildOfClass("UIStroke")
		HudC.munition(10, 10, w1.n, w1.m)
		local dick10 = kRand.Thickness
		HudC.munition(2, 10, w1.n, w1.m)
		local dick2 = kRand.Thickness
		HudC.munition(0, 10, w1.n, w1.m)
		local leer = HudC.magazin()
		HudC.laden(0.5)
		local halb = HudC.magazin()
		HudC.laden(nil)
		pruefe("Munition: wenig ist auch ohne Farbe zu sehen, beim Nachladen füllen sich die Patronen mit", dick2 > dick10 and leer == 0 and halb == 5 and HudC.magazin() == leer, leer .. " → " .. halb)
		HudC.munition(25, 25, "M4A1", "m4")
		local proSchuss, _, _, neuSchuss = zaehlen(function() for i = 24, 15, -1 do HudC.munition(i, 25, "M4A1", "m4") end end)
		local ruhe = zaehlen(function() for _ = 1, 60 do HudC.munition(15, 25, "M4A1", "m4") end end)
		pruefe("Dauerfeuer: höchstens zehn Änderungen je Schuss und nichts Neues, ohne Schuss gar keine", proSchuss <= 100 and neuSchuss == 0 and ruhe == 0, proSchuss / 10 .. " je Schuss, " .. ruhe .. " in Ruhe")
		-- Punkteband
		local function vorn(): string
			local t = ""
			for _, n in { "Links", "Rechts" } do
				local p = such(n):FindFirstChild("Vorn")
				t ..= if not p then "?" elseif not p.Visible then "-" elseif p.BackgroundColor3 == HudC.AKZENT then "!" else "+"
			end
			return t
		end
		local folge = {}
		for _, x in { { 3, 1 }, { 2, 2 }, { 1, 4 }, { 19, 18 }, { 20, 18 } } do
			local s = tafelMit({ x[1], x[2] }, 1)
			HudC.band(s, ich.UserId)
			table.insert(folge, vorn())
		end
		pruefe("Punkteband: Wer führt, dessen Zahl steht auf einer Platte; fehlt nur noch ein Punkt, wird sie rot; bei Gleichstand keine", table.concat(folge, " ") == "+- -- -+ !- +-", table.concat(folge, " "))
		local s0 = tafelMit({ 5, 3 }, 1)
		HudC.band(s0, ich.UserId)
		local still = zaehlen(function() for _ = 1, 20 do HudC.band(s0, ich.UserId) end end)
		local uhren = {}
		for _, r in { 200, 30, 12, 5 } do
			s0.rest = r
			HudC.band(s0, ich.UserId)
			local k = such("Mitte")
			local strich = k and k:FindFirstChild("Rest")
			table.insert(uhren, if strich and strich.Visible then math.floor(strich.Size.X.Scale * 100 + 0.5) else 0)
		end
		s0.rest = 200
		HudC.band(s0, ich.UserId)
		pruefe("Punkteband: Kommt derselbe Stand noch einmal, wird nichts neu gesetzt", still == 0, still .. " Änderungen bei 20 Ständen")
		pruefe("Schlussuhr: in den letzten 30 Sekunden brennt ein Strich unter der Uhr ab", uhren[1] == 0 and uhren[2] > uhren[3] and uhren[3] > uhren[4] and uhren[4] > 0, table.concat(uhren, " "))
		-- Abschuss-Liste
		local wieVielte = 0
		local function melden(wi: number, kopf: boolean, ichWert: number): any
			wieVielte += 1
			HudC.abschuss({ taeter = "Nr" .. wieVielte .. "x", opfer = "Zwei", wi = wi, kopf = kopf }, ichWert)
			for _, z in HudC.feedZeilen() do
				if string.find(z.Text, "Nr" .. wieVielte .. "x", 1, true) then return z end
			end
			return nil
		end
		local r1 = melden(5, false, 0)
		local bild1, k1 = rahmen(r1, "Waffe")[1], rahmen(r1, "Kopftreffer")[1]
		local r2 = melden(8, true, 1)
		local bild2, k2 = rahmen(r2, "Waffe")[1], rahmen(r2, "Kopftreffer")[1]
		pruefe("Abschuss-Liste: zwischen den Namen das Bild der Waffe, bei Kopftreffern dazu ein durchschossener Kopf; der eigene Abschuss hat einen dicken Rand",
			bild1 ~= nil and bild1.Visible and bild2 ~= nil and not (k1 and k1.Visible) and k2 ~= nil and k2.Visible and not string.find(r1.Text, "///", 1, true) and r2:FindFirstChildOfClass("UIStroke").Thickness > r1:FindFirstChildOfClass("UIStroke").Thickness)
		for i = 1, 12 do melden(i % 11 + 1, true, 1) end
		local _, _, _, neuListe = zaehlen(function() for i = 1, 12 do melden(i % 11 + 1, i % 2 == 0, 1) end end)
		-- „Niedrig“: gleiche Zeichen, aber nichts springt
		Lei.stufe = 1
		local _, bewegt1 = zaehlen(function()
			melden(3, true, 1)
			HudC.munition(14, 25, "M4A1", "m4")
			HudC.band(tafelMit({ 6, 3 }, 1, { rest = 9 }), ich.UserId)
			HudC.band(tafelMit({ 7, 3 }, 1, { rest = 8 }), ich.UserId)
		end)
		Lei.stufe = 3
		local _, bewegt3 = zaehlen(function() HudC.band(tafelMit({ 8, 3 }, 1, { rest = 7 }), ich.UserId) end)
		pruefe("Anzeige: Abschuss-Meldungen legen nichts Neues an; auf „Niedrig“ springt und zuckt nichts, sonst schon", neuListe == 0 and bewegt1 == 0 and bewegt3 >= 2, neuListe .. " neu, Niedrig " .. bewegt1 .. ", sonst " .. bewegt3)
		-- XP-Balken: Rangabzeichen in der Farbe des Rangs
		local Lo, profilVor = Gui.lohn, Gui.profil
		local ringe = {}
		for _, lv in { 1, 22 } do
			local xp = 0
			for i = 1, lv - 1 do xp += R.xpBedarf(i) end
			local p = {}
			for k, v in profilVor do p[k] = v end
			p.xp = math.ceil(xp)
			p.level, p.cur, p.need = R.level(p.xp)
			Gui.profil = p
			Lo.profil(nil, p)
			local platte = Lo.lvLinks.Parent:FindFirstChild("Platte")
			table.insert(ringe, if platte then platte.BackgroundColor3:ToHex() else "fehlt")
		end
		Gui.profil = profilVor
		Lo.profil(nil, profilVor)
		pruefe("XP-Balken: Das Level steht in einem Abzeichen in der Farbe des Rangs", ringe[1] ~= "fehlt" and ringe[1] ~= ringe[2], table.concat(ringe, " / "))
		-- schmalstes Handy: beide Tafeln unten ganz im Bild
		HudC.anordnen(568, 320, true)
		local l = eck("leben", 568, 320)
		pruefe("Schmalstes Handy (568×320): Die Lebenstafel ragt links nicht hinaus", l[1] >= 0, math.floor(l[1]) .. " px")
		HudC.anordnen(1280, 720, false)
		Lei.stufe = stufeVor
	end)()
end

-- 3D-Bilder im Menü (Buehne.luau): Nach der Belohnung schwenkt der Roboter auf der Startseite weiter; eine Aura mit Fehler fehlt nur selbst, das Menü läuft weiter
do
(function() -- eigene Funktion: Eine Luau-Funktion darf höchstens 200 locals haben
	local Bu, AB, Le, Lo = geladen["client/Buehne"], geladen["shared/AuraBild"], geladen["client/Leistung"], Gui.lohn
	-- Kein Stand und kein Profil vom Server funkt dazwischen
	local leitungen, vorher = { { Netz.holen("Stand"), "OnClientEvent" }, { Netz.holen("Profil"), "OnClientEvent" } }, {}
	for i, l in leitungen do
		local s = l[1][l[2]]
		vorher[i] = s.h
		s.h = {}
	end
	local stufe0 = Le.stufe
	Le.stufe = 3
	local lob = table.clone(standLetzt)
	lob.phase, lob.wahl, lob.stimmen, lob.ergebnis, lob.podest, lob.untaetig = "pause", lob.wahl or {}, lob.stimmen or {}, nil, nil, nil
	AnsageC.rangZu()
	Lo.zu()
	Gui.standNeu(lob)

	-- 1) Belohnung über der Startseite: In der Pause schließt sie sich von selbst
	Gui.menu(true, "spielen")
	M.lauf(0.5)
	local vp = Gui.seiten.buehne.rahmen
	local function schwenkt(): boolean
		local vor = vp.CurrentCamera.CFrame.Position
		M.lauf(0.4)
		return (vp.CurrentCamera.CFrame.Position - vor).Magnitude > 0.01
	end
	local davor = schwenkt()
	Lo.zeigen({ teile = { { "Abschüsse ×1", 25 } }, xp = 25, coins = 0, zaehlt = true, levelVor = 1, levelNach = 1, aufgaben = {}, extras = {} })
	M.lauf(0.5)
	local dabei = Lo.schau.Visible and schwenkt()
	local wart = 0
	while Lo.schau.Visible and wart < 60 do
		M.lauf(0.5)
		wart += 1
	end
	local danach = not Lo.schau.Visible and Gui.menuOffen and schwenkt()
	pruefe("Startseite: Der Roboter schwenkt weiter, nachdem sich die Belohnung von selbst geschlossen hat; dahinter rechnet er nicht", davor and not dabei and danach,
		"vorher " .. tostring(davor) .. ", dahinter " .. tostring(dabei) .. ", nach " .. wart * 0.5 .. " s " .. tostring(danach))
	Gui.menu(false)
	M.lauf(0.5)
	Bu.abraeumen()

	-- 2) Aura 4 lässt sich nicht malen, Aura 5 nicht bewegen: erst in den Kacheln, dann auf der großen Bühne (2 und 3 hat die Prüfung weiter oben schon gemeldet)
	local malen0 = AB.malen
	local bilder = {} :: { [number]: number }
	AB.malen = function(_, hinten: any, _, nr: number)
		local schicht = M.inst("Frame", "Schicht")
		schicht.Parent = hinten
		if nr == 4 then error("Probe: nicht zu malen") end
		return { bild = function()
			if nr == 5 then error("Probe: nicht zu bewegen") end
			bilder[nr] = (bilder[nr] or 0) + 1
		end, weg = function() schicht:Destroy() end }
	end
	local warnVor = #M.warnungen
	local wand = M.inst("ScreenGui", "Probewand")
	wand.Parent = pg
	local function seite(art: string, nummern: { number }): { any }
		local l = {}
		for _, nr in nummern do
			local k = M.inst("Frame", "Kasten" .. nr)
			k.Parent = wand
			Bu.bild(k, art, nr)
			table.insert(l, k)
		end
		return l
	end
	local function mitBild(l: { any }): number
		local n = 0
		for _, k in l do
			if k:FindFirstChildOfClass("ViewportFrame") or k:FindFirstChild("AuraKachel") then n += 1 end
		end
		return n
	end
	local function schichten(k: any): number
		local n = 0
		for _, x in k:GetDescendants() do if x.Name == "Schicht" then n += 1 end end
		return n
	end
	local a = seite("a", { 1, 2, 3, 4, 5, 6 })
	M.lauf(1)
	local z1 = bilder[6] or 0
	M.lauf(1)
	local kacheln, laeuft = mitBild(a), z1 > 0 and (bilder[6] or 0) > z1 and (bilder[1] or 0) > 0
	local nurRoboter = schichten(a[4]) == 0 and schichten(a[5]) == 0 and schichten(a[1]) == 1
	for _, k in a do k:Destroy() end
	M.lauf(0.5)
	local s = seite("h", { 1, 2, 3 }) -- die nächste Seite: Hüte
	M.lauf(1)
	local danachBilder = mitBild(s)
	for _, k in s do k:Destroy() end
	M.lauf(0.5)
	pruefe("Auren im Menü: Lässt sich eine nicht malen oder bewegen, zeigt nur ihre Kachel den Roboter ohne Aura; die anderen bewegen sich, und die nächste Seite bekommt ihre Bilder",
		kacheln == 6 and laeuft and nurRoboter and danachBilder == 3 and Bu.schleifen == 0, kacheln .. " von 6 Kacheln mit Bild, die anderen " .. (if laeuft then "bewegen sich" else "stehen") .. ", danach " .. danachBilder .. " von 3, " .. Bu.schleifen .. " Schleifen übrig")
	local gross = Bu.buehne(wand, 2, 0.45)
	local wie = ""
	for _, nr in { 4, 5, 6 } do
		local gut = pcall(gross.setze, "r", 0, { skin = 0, hut = 0, waffe = 1, aura = nr })
		M.lauf(0.3)
		local w = gross.winkel()
		M.lauf(0.3)
		wie ..= nr .. (if gut and gross.winkel() > w then " dreht, " else " steht, ") .. schichten(wand) .. " Schichten; "
	end
	wand:Destroy()
	M.lauf(0.3)
	pruefe("Auren im Menü: Auch auf der großen Bühne dreht sich der Roboter weiter, nur die Aura fehlt", wie == "4 dreht, 0 Schichten; 5 dreht, 0 Schichten; 6 dreht, 1 Schichten; ", wie)
	local meldungen = {} :: { [string]: number }
	for i = warnVor + 1, #M.warnungen do
		local nr = string.match(M.warnungen[i], "Aura (%d+) im Menü")
		if nr then meldungen[nr] = (meldungen[nr] or 0) + 1 end
	end
	pruefe("Auren im Menü: Jede kaputte Aura steht genau einmal im Protokoll", meldungen["4"] == 1 and meldungen["5"] == 1 and meldungen["6"] == nil, tostring(meldungen["4"]) .. " / " .. tostring(meldungen["5"]))
	for _ = warnVor + 1, #M.warnungen do table.remove(M.warnungen) end -- gewollte Meldungen, nicht die des Spiels

	AB.malen = malen0
	Bu.abraeumen()
	Le.stufe = stufe0
	for i, l in leitungen do l[1][l[2]].h = vorher[i] end
	Gui.standNeu(standLetzt)
	Gui.menu(false)
	fehlerZeigen("3D-Bilder im Menü")
end)()
end

-- Lesbare Schrift auf Glas: Rot nur mit dunklem Umriss (winzige Zeilen gleich weiß), dunkle Schrift auf grünen Marken, Gesten-Kacheln aus Glas, weißes „DU“ auf dem Treppchen
do
(function() -- eigene Funktion: Eine Luau-Funktion darf höchstens 200 locals haben
	local FF, GL, Zu, We, A, Lo = geladen["shared/Fortschritt"], geladen["client/GestenLeiste"], geladen["client/Zuschauen"], geladen["client/Werk"], AnsageC, Gui.lohn
	-- Kontrast zweier Farben: 1 = gleich, 21 = Schwarz auf Weiß; ab 4,5 liest sich auch kleine Schrift gut
	local function hell(c: any): number
		local function k(v: number): number return if v <= 0.04045 then v / 12.92 else ((v + 0.055) / 1.055) ^ 2.4 end
		return 0.2126 * k(c.R) + 0.7152 * k(c.G) + 0.0722 * k(c.B)
	end
	local function kontrast(a: any, b: any): number
		local x, y = hell(a), hell(b)
		return (math.max(x, y) + 0.05) / (math.min(x, y) + 0.05)
	end
	local function weiss(o: any): boolean return o ~= nil and o.TextColor3.R > 0.9 and o.TextColor3.G > 0.9 and o.TextColor3.B > 0.9 end
	local function worte(o: any): string return o:GetAttribute("TextDe") or o.Text or "" end
	-- Kein Stand und kein Profil vom Server funkt dazwischen
	local leitungen, vorher = { { Netz.holen("Stand"), "OnClientEvent" }, { Netz.holen("Profil"), "OnClientEvent" } }, {}
	for i, l in leitungen do
		local s = l[1][l[2]]
		vorher[i] = s.h
		s.h = {}
	end
	-- Fester Zustand: Pause und ein Profil mit wartenden Belohnungen, in dem die eigene Waffe kurz vor dem Rubin-Lack steht
	local pEcht, live0 = Gui.profil, Lo.live
	local lob = table.clone(standLetzt)
	lob.phase, lob.wahl, lob.stimmen, lob.ergebnis, lob.podest, lob.untaetig = "pause", lob.wahl or {}, lob.stimmen or {}, nil, nil, nil
	Gui.standNeu(lob)
	A.rangZu()
	local pz = table.clone(pEcht)
	local waffe, rubin = pz.wp[1], FF.MEISTER[4].ab
	pz.mw, pz.pass = table.clone(pz.mw or {}), table.clone(pz.pass)
	pz.mw[D.WAFFEN[waffe].id], pz.pass.stufe, pz.pass.cf = rubin - 1, 3, {}
	Gui.profil = pz

	-- 1) Alles Rote im Menü, in der Punktetafel, bei der Fähigkeiten-Wahl, beim Zuschauen und in der Einblendung links
	local ohne, mit, zahl = {}, {} :: { [string]: boolean }, 0
	local function suchen()
		for _, o in pg:GetDescendants() do
			if (o.ClassName == "TextLabel" or o.ClassName == "TextButton") and not rawget(o, "_weg") and o.TextColor3 and string.find(o.Text or "", "%S") and (o.TextTransparency or 0) < 1 then
				local c, t = o.TextColor3, worte(o)
				if c.R > 0.85 and c.G < 0.4 and c.B < 0.5 then
					if (o.TextStrokeTransparency or 1) > 0.65 then
						if not table.find(ohne, t) then table.insert(ohne, t) end
					elseif not mit[t] then
						mit[t] = true
						zahl += 1
					end
				end
			end
		end
	end
	for _, id in { "spielen", "arsenal", "skins", "huete", "auren", "schuesse", "aufgaben", "pass", "kisten", "fortschritt", "code" } do
		Gui.menu(true, id)
		suchen()
	end
	local marken, blass = 0, ""
	for _, o in pg:GetDescendants() do
		if o.Name == "Hinweis" and o.ClassName == "TextLabel" and o.Visible and not rawget(o, "_weg") and (o.BackgroundTransparency or 0) < 0.5 then
			marken += 1
			local k = kontrast(o.TextColor3, o.BackgroundColor3)
			if k < 4.5 then blass ..= string.format("%.1f ", k) end
		end
	end
	Gui.menu(false)
	Gui.tafel.Visible = true
	Gui.tafelNeu()
	suchen()
	Gui.tafel.Visible = false
	Gui.klWahl({ { id = R.PERKS.LISTE[1].id, n = "Name", d = "Text", farbe = "#3ab0ff", selten = "Selten", stufe = 1, max = 3 } }, 20)
	suchen()
	local stufe: any = nil
	for _, o in Gui.wahlKarten()[1]:GetDescendants() do
		if o.ClassName == "TextLabel" and worte(o) == "Stufe 1 von 3" then stufe = o end
	end
	local stufeWeiss = weiss(stufe)
	Gui.klWahl(nil)
	-- Zuschauen: einem Stellvertreter ein Bild lang folgen
	local kam0, art0 = cam.CFrame, cam.CameraType
	local puppe = M.inst("Model", "Puppe")
	puppe:SetAttribute("Nr", 99)
	M.inst("Humanoid", "Humanoid").Parent = puppe
	M.inst("Part", "HumanoidRootPart").Parent = puppe
	puppe.Parent = workspace
	Zu.bild(cam, 0.02, { phase = "spiel", modus = "kl", klPhase = "kampf" })
	suchen()
	local kopfWeiss = pg:FindFirstChild("Zuschauen") ~= nil and weiss(pg.Zuschauen.Karte:FindFirstChild("Kopf"))
	Zu.aus()
	puppe:Destroy()
	cam.CFrame, cam.CameraType = kam0, art0
	-- Einblendung links im Match: „LEVEL … geschafft!“ und der Rubin-Lack (vorher warten, bis keine andere mehr da ist)
	for _ = 1, 30 do
		if not Lo.tafel.Visible then break end
		M.lauf(0.5)
	end
	-- Ein neues Match beginnt: Je nach Zufall hat ein früherer Teil im selben Match schon ein höheres Level gefeiert, und jedes wird nur einmal gemeldet
	Lo.stand({ phase = "pause" }, { phase = "spiel", modus = "dm" })
	pz.level, pz.cur, pz.need, pz.xp = 1, 0, 100, 0
	Gui.profil = pz
	Lo.live = { modus = "dm", k = 60, hs = 0, d = 0, bs = 0, r = 0, seit = M.jetzt() - 300, serie = 0 }
	Lo.kill({ taeterId = ich.UserId, opferId = 5, wi = waffe, mz = rubin })
	local links = {}
	for _ = 1, 40 do -- (offene Tagesaufgaben melden sich je nach Zufall vorher: so lange warten, bis beide Zeilen da waren)
		M.lauf(0.5)
		suchen()
		if Lo.tafel.Visible and not table.find(links, worte(Lo.tafelKopf)) then table.insert(links, worte(Lo.tafelKopf)) end
		local bisher = table.concat(links, " ")
		if string.find(bisher, "LEVEL", 1, true) and string.find(bisher, "Rubin", 1, true) then break end
	end
	Lo.live = live0
	local text = table.concat(links, " | ")
	-- „Mythisch“ steht bisher nirgends in Rot auf Glas (nur weiß auf rotem Schild); sobald eine Kiste so etwas enthält, gilt die Regel auch dafür
	local probe = We.text(M.inst("Frame", "Probe"), "Mythisch", M.UDim2.new(), M.UDim2.new(), 20, We.seltenFarbe("m"))
	if (probe.TextStrokeTransparency or 1) > 0.65 then table.insert(ohne, "Mythisch") end
	pruefe("Rote Schrift auf Glas (Überschriften, Punktetafel, Fähigkeiten-Wahl, Rubin-Lack, „LEVEL … geschafft“) hat überall einen dunklen Umriss",
		#ohne == 0 and zahl >= 12 and string.find(text, "LEVEL", 1, true) ~= nil and string.find(text, "Rubin", 1, true) ~= nil,
		zahl .. " mit, " .. #ohne .. " ohne" .. (if #ohne > 0 then ": " .. table.concat(ohne, ", ", 1, math.min(#ohne, 8)) else "") .. "; Einblendung: " .. text)
	pruefe("Winzige Zeilen („Stufe 1 von 3“, „DU SCHAUST ZU“) sind weiß statt rot", stufeWeiss and kopfWeiss, tostring(stufeWeiss) .. " / " .. tostring(kopfWeiss))
	pruefe("Grüne Marken an den Reitern tragen dunkle Schrift", marken > 0 and blass == "", marken .. " Marken" .. (if blass ~= "" then ", Kontrast nur " .. blass else ""))

	-- 2) Gesten-Leiste offen: Nummer und Name jeder Kachel vor dem Boden der Halle (Glas, dessen Verlauf nach unten dunkler wird, darauf der helle Schleier der Kachel)
	local auf, gesperrt, kacheln = 99, 99, 0
	insz.inDerHalle(function()
		GL.zeigen(true)
		local leiste = pg.Gesten.GestenLeiste
		for i = 1, 8 do
			local b = leiste:FindFirstChild("Geste" .. i)
			local zu = false
			for _, x in b:GetChildren() do
				if x.ClassName == "TextLabel" and x.Visible and x.BackgroundTransparency < 0.5 then zu = true end -- das Schild „Level …“
			end
			for _, x in b:GetChildren() do
				if x.ClassName == "TextLabel" and x.BackgroundTransparency == 1 then
					local tief = (b.Position.Y.Offset + x.Position.Y.Offset + x.Size.Y.Offset / 2) / leiste.Size.Y.Offset
					local v, g = M.Color3.new(1, 1, 1):Lerp(M.Color3.fromRGB(58, 62, 74), tief), leiste.BackgroundColor3
					local glas = M.Color3.new(g.R * v.R, g.G * v.G, g.B * v.B):Lerp(M.Color3.fromRGB(56, 103, 131), leiste.BackgroundTransparency)
					local grund = b.BackgroundColor3:Lerp(glas, b.BackgroundTransparency)
					grund = grund:Lerp(x.TextStrokeColor3 or grund, 1 - (x.TextStrokeTransparency or 1)) -- klares Glas: Die Schrift steht vor ihrem eigenen dunklen Umriss
					local k = kontrast(x.TextColor3, grund)
					if zu then gesperrt = math.min(gesperrt, k) else auf = math.min(auf, k) end
				end
			end
			kacheln += 1
		end
		GL.zeigen(false)
	end)
	pruefe("Gesten-Leiste: Nummer und Name sind auf jeder Kachel lesbar", kacheln == 8 and auf >= 4.5 and auf < 99 and gesperrt >= 3, string.format("Kontrast frei %.1f, gesperrt %s", auf, if gesperrt < 99 then string.format("%.1f", gesperrt) else "keine"))

	-- 3) Treppchen der Rangliste
	local du = ""
	for platz = 1, 3 do
		local s: any = { phase = "ende", modus = "dm", modusName = "Deathmatch", karte = "Test", ziel = 20, stufen = 17, rest = 0, teams = { 0, 0 }, tafel = {}, runde = 1, zombies = 0, sieger = "Bot" }
		for i = 1, 4 do
			s.tafel[i] = { name = "Bot" .. i, k = 9 - i, t = i, punkte = 9, stufe = 1, team = 0, farbe = M.Color3.fromRGB(200, 100, 50), lebt = true, uid = if i == platz then ich.UserId else nil }
		end
		A.rangliste(s, ich.UserId)
		du ..= if A.rang and weiss(A.rang:FindFirstChild("Du", true)) then "weiß " else "nicht weiß "
		A.rangZu()
		M.lauf(0.1)
	end
	pruefe("Rangliste: Das „DU“ auf dem Treppchen ist weiß (Rot ging im Gold, Silber und Bronze unter)", du == "weiß weiß weiß ", du)
	Gui.profil = pEcht
	for i, l in leitungen do l[1][l[2]].h = vorher[i] end
	Gui.standNeu(standLetzt)
	Gui.menu(false)
	fehlerZeigen("Lesbare Schrift")
end)()
end

-- Das Spiel fängt Fehler beim Denken je Figur ab (die Figur setzt dann nur einen Denkschritt aus) und meldet sie als Warnung.
-- Ohne diese Prüfung blieb so ein Fehler unbemerkt: Der Lauf war grün, die Warnung stand nur weiter unten im Protokoll.
do
	local denkFehler, erster = 0, ""
	for _, w in M.warnungen do
		if string.find(w, "[Blechduell] Bot:", 1, true) or string.find(w, "[Blechduell] Zombie:", 1, true) then
			denkFehler += 1
			if erster == "" then erster = string.sub(w, 1, 160) end
		end
	end
	pruefe("Bots und Zombies denken im ganzen Ablauf ohne Laufzeitfehler", denkFehler == 0, if denkFehler > 0 then denkFehler .. " Fehler, der erste: " .. erster else "0 Fehler")
end

pruefe("Portale: Nach jedem Match ist jede Spielart mit offener Aufgabe dabei", portalZahl > 0 and #portalFehler == 0, portalZahl .. " Abstimmungen" .. (if #portalFehler > 0 then ", falsch: " .. table.concat(portalFehler, " | ") else ""))

if #M.warnungen > 0 then
	print("  Warnungen des Spiels: " .. #M.warnungen)
	local g = {}
	for _, w in M.warnungen do
		if not g[w] then
			g[w] = true
			print("      " .. string.sub(w, 1, 200))
		end
	end
end
print(if ok then "Alle " .. n .. " Ablauf-Prüfungen bestanden (simulierte Spielzeit " .. math.floor(M.jetzt()) .. " s)" else "FEHLER im Ablauf-Test")
if not ok then
	print(string.rep(" ", 9000)) -- sonst gehen beim Abbruch die letzten Zeilen verloren (sie stehen noch im Zwischenspeicher)
	error("Ablauf-Test fehlgeschlagen")
end
