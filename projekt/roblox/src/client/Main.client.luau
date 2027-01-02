--!strict
-- Blechduell für Roblox – Teil des Spielers: Eingaben, Kamera, Anzeige. Entscheidungen (Treffer, Coins, Käufe) trifft immer der Server.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local StarterGui = game:GetService("StarterGui")
RS:WaitForChild("Shared") -- die Ordner kommen beim Start nicht alle gleichzeitig an
local Netz = require(RS.Shared.Netz)
local D: any = require(RS.Shared.Daten)
local RD: any = require(RS.Shared.RaketenDaten)
require(RS.Shared.Regelfelder) -- vor allen anderen: ergänzt die Listen der Raketen und Fähigkeiten
local Bau = require(RS.Shared.Bau)
local Hallenmass = require(RS.Shared.Hallenmass)
local Zier = require(RS.Shared.Zier)
local Neuheiten = require(RS.Shared.Neuheiten)
local Gui = require(script.Parent.Gui)
local Sprache = require(RS.Shared.Sprache)
local Waffe = require(script.Parent.Waffe)
local Zielbild = require(script.Parent.Zielbild)
local Abschussgefuehl = require(script.Parent.Abschussgefuehl)
local Leistung = require(script.Parent.Leistung)
local Einstieg = require(script.Parent.Einstieg)
local GestenLeiste = require(script.Parent.GestenLeiste)
local Ton = require(script.Parent.Ton)
local Klang = require(script.Parent.Klang)
local Hud = require(script.Parent.Hud)
local Ansage = require(script.Parent.Ansage)
local Regung = require(script.Parent.Regung)
local Abgang = require(script.Parent.Abgang)
local Aufsatz = require(script.Parent.Aufsatz)
local Besucher = require(script.Parent.Besucher)
local SkinLeben = require(script.Parent.SkinLeben)
local AuraLeben = require(script.Parent.AuraLeben)
local Leben = require(script.Parent.Leben)
local Zuschauen = require(script.Parent.Zuschauen)
local Sieger = require(script.Parent.Sieger)
local Truhenfilm = require(script.Parent.Truhenfilm)
local Buehne = require(script.Parent.Buehne)
local Boss = require(script.Parent.Boss)
local Zmbild = require(script.Parent.Zmbild)
local Zmklang = require(script.Parent.Zmklang)
local ZmOrte, Wurf, Fahrplan = require(script.Parent.ZmOrte), require(script.Parent.Wurf), require(script.Parent.Fahrplan)
local Pausenbild = require(script.Parent.Pausenbild) -- [B]
local Fernleben = require(script.Parent.Fernleben)
local Ferne = require(script.Parent.Ferne)
local Zierwerk = require(script.Parent.Zierwerk)
local RkZier = require(script.Parent.RkZier)
local Portalbild = require(script.Parent.Portalbild)
local Portalgang = require(script.Parent.Portalgang)
local Effekthalle = require(script.Parent.Effekthalle)
local Effektkampf = require(script.Parent.Effektkampf)
local Wappen = require(script.Parent.Wappen)
local Mauerwerk = require(script.Parent.Mauerwerk)
local Anbau = require(script.Parent.Anbau)
local Sprengbild = require(script.Parent.Sprengbild)
local Kartenlicht = require(script.Parent.Kartenlicht)
local ZmLicht = require(script.Parent.ZmLicht)
local Kartenstoff = require(script.Parent.Kartenstoff)
local Kleinkram = require(script.Parent.Kleinkram)
local Basenbild = require(script.Parent.Basenbild)
local Fluchtbild = require(script.Parent.Fluchtbild)
local Feldbild = require(script.Parent.Feldbild)
local Rkstimmung = require(script.Parent.Rkstimmung)
local Lenkbild = require(script.Parent.Lenkbild)
local Basismenue = require(script.Parent.Basismenue)
local Spielereibild = require(script.Parent.Spielereibild) -- kleine Dinge an den Wänden, die auf Schüsse und NUTZEN antworten
local Tdmmehrbild: any = require(script.Parent.Tdmmehrbild)
local Mehr = require(script.Parent.Mehr) -- Zusätze der Spielarten und private Runden

local spieler = Players.LocalPlayer
local SICHT = 80 -- Sichtfeld in Grad
local sprint = false
local ducken = false -- Taste gehalten (Handy: umgeschaltet)
local rutschBis, rutschSperre = 0, 0
local HUEFTE, HUEFTE_GEDUCKT = 1.0, 0.5 -- Höhe der Figur über dem Boden
local kameraTief = 0
local drehung = 0
local luftSpruenge = 0 -- Klassik: schon verbrauchte Sprünge in der Luft (Sprungfedern, Dreifachsprung)
local bodenZeit, luftZeit = 0, 0 -- zuletzt am Boden, letzter Sprung in der Luft

Gui.sprache("auto") -- Sprache zum Start: nach der Roblox-Einstellung des Spielers; was er selbst gewählt hat, kommt mit dem Spielstand

-- Roblox-eigene Anzeigen ausblenden (eigene Lebens- und Punkteanzeige)
task.spawn(function()
	for _ = 1, 20 do
		local ok = pcall(function()
			StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Health, false)
			StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, false)
			StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, false)
			StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.EmotesMenu, false)
		end)
		if ok then break end
		task.wait(0.5)
	end
end)

Buehne.puppe = Regung.puppe -- der Roboter im Menü und auf den Rangkarten atmet, winkt und jubelt wie im Spiel
Gui.start()
Gui.ton = function(name: string, tempo: number?, laut: number?): any return Waffe.ton(name, tempo, laut) end
Ansage.ton = Gui.ton
Ansage.leise = function(): boolean return Gui.menuOffen end
Ansage.waehlen = function(k: GuiObject) Gui.padWahl(k.Parent, k) end
Ansage.ehrung, Ansage.ehrungZu = Sieger.start, Sieger.zu -- Matchende: erst das Siegertreppchen, dann die Rangliste
Ansage.verdeckt = function(): boolean return Gui.lohn.schau.Visible == true end
Ansage.deckt = function(an: boolean) Gui.deckt("rangliste", an) end
Ansage.nachRangliste(function() -- das Ergebnis-Menü gleitet nach der Rangliste ins Bild
	if Gui.menuOffen then
		Gui.menuGleiten()
		Gui.padWahl(Gui.tafel.Parent, Gui.ersterKnopf())
	end
end)
Ansage.los()
Leistung.geaendert = function()
	Gui.meldung("Grafik auf „" .. Leistung.name() .. "“ gestellt, damit es flüssiger läuft. Ändern: Menü / Profil.", true)
end
Leistung.start()
ZmLicht.start() -- Lampen der Zombie-Karte: nur die nächsten leuchten
require(script.Parent.ZmSicht).start() -- und nur die Einrichtung zeichnen, die man sehen kann
Kartenlicht.start() -- Karten mit neuem Aussehen: ihr Licht über das des Servers legen und danach zurückstellen
Kartenstoff.start() -- Stoffe mit echten Bildern zeigen, sobald sie geladen sind (auf „Niedrig“ nie)
Einstieg.belegt = function(): boolean return Ansage.rang ~= nil or Sieger.laeuft() end
Einstieg.start(Gui)
Ton.start()
Klang.start() -- Nachhall je Karte, Publikum, Herzschlag
Zmklang.start() -- Stimmen, Schritte und Spuk der Zombies
GestenLeiste.start(Gui) -- Lobby: Tasten 1 bis 8, Leiste mit G
Aufsatz.start() -- Klassik: Fähigkeiten an den anderen Robotern zeigen
Besucher.start() -- vor Regung: erst laufen, dann die Beine dazu
Leben.start() -- Zuschauer, Fahnen, Vögel
SkinLeben.start() -- Skins: Muster, Flügel, Umlaufbahnen, Funken und Licht (SkinBild.luau)
AuraLeben.start() -- Auren um die Roboter (AuraBild.luau)
Regung.start() -- Roboter bewegen (nur Bild, siehe Regung.luau)
Abgang.start() -- Abschuss-Effekte: so zerfallen besiegte Roboter
-- Lobby-Feuerwerk. Wer es selbst zündet, tut das im Menü: Es geht zu, sonst sähe er sein eigenes nicht (und die Kamera schaut hin, F.blick)
require(script.Parent.Feuerwerk).start(Gui.meldung, function()
	if Gui.menuOffen then Gui.menu(false) end
end)
Boss.start()
require(script.Parent.ZmEinbruch).start() -- Zombies kommen durch Fenster, Schächte, Gullys und Schutt
Zmbild.start() -- Zombies: Zündkreise, Karte zwischen den Wellen, Meilensteine
Zmbild.eingabe = Gui.eingabe
Zmbild.bereitDruck = function() Netz.holen("Aktion"):FireServer("zmBereit") end
Zmbild.verdeckt = function(): boolean return Gui.menuOffen == true end
Pausenbild.eingabe, (Gui :: any).pausenbild = Gui.eingabe, Pausenbild
Fluchtbild.eingabe, Fluchtbild.verdeckt, ZmOrte.mehr = Gui.eingabe, Zmbild.verdeckt, Fluchtbild.fund
Zmbild.weicht = Fluchtbild.vorrang
Fluchtbild.start()
ZmOrte.start() -- [B] Kaufhinweise, Stationen, Granaten
ZmOrte.eingabe, ZmOrte.verdeckt, ZmOrte.nutzen, ZmOrte.ansage = Gui.eingabe, Zmbild.verdeckt, Gui.zmNutzen, Gui.banner
Wurf.start()
Wurf.explosion = Waffe.explosion
Wurf.feuer = Waffe.brandfeld
local wurfHinweise = 0
Wurf.hinweis = function() -- wie man es sich anders überlegt, steht bei den ersten beiden Malen da
	if wurfHinweise >= 2 then return end
	wurfHinweise += 1
	local e = Gui.eingabe()
	Gui.meldung(if e == "touch" then "Doch nicht werfen: Finger weit vom Knopf wegziehen" elseif e == "pad" then "Doch nicht werfen: L2 drücken" else "Doch nicht werfen: rechte Maustaste", true)
end
Wurf.werfer = function(id: any): Model? -- jemand hat geworfen: Sein Roboter schwingt den Arm
	local sp = if type(id) == "number" then Players:GetPlayerByUserId(id) else nil
	local figur = sp and sp.Character
	if figur then Regung.wurf(figur) end
	return figur
end
Fernleben.start() -- Vögel und Windräder in der Ferne
Ferne.start() -- Berge, Wälder und Lichter hinter den Mauern
RkZier.start() -- Bretter, Säcke und Kleinkram auf dem Raketenfeld
Zierwerk.start() -- Schatten am Boden, Vorhänge und Sprossen
Portalbild.start() -- Risse in den Portalen der Lobby
Portalgang.start() -- was beim Hindurchlaufen geschieht
Effekthalle.still = function(): boolean return Gui.menuOffen end
Effekthalle.start() -- Lobby: Geräte, Automaten, Schweißen, Statuen, Drohnen antworten mit Ton und Funken
Effektkampf.start() -- Match: Einschläge je Stoff, Waffe ziehen, Wiedereinstieg, Schild, Wracks
Wappen.start() -- Banner der Lobby
Mauerwerk.start() -- Fugen, Rohre, Risse, Ventilatoren an großen leeren Wänden
Anbau.start() -- Karten mit neuem Aussehen: Rohre, Kabel, Handläufe, Schneewehen
Sprengbild.start() -- gebrochene Wände, Trichter, Schutt (server/Sprengung.luau)
Kleinkram.start() -- „Auto“ entlastet: winzige Zierde in der Ferne ausblenden
Basenbild.start() -- Raketenkrieg: Festung, Türme, Startschacht und Lager
Rkstimmung.start() -- Raketenkrieg: Rauch, Glut, ferne Lichter, Kleinkram zum Entdecken; schaltet die Obergrenzen der Effekte an
Feldbild.start() -- Raketenkrieg: Waffenständer, Funkturm, Schrott

-- Lobby: Geräte (Arsenal, Skins, Kisten …) öffnen das Menü an der richtigen Stelle
pcall(function()
	local PPS = game:GetService("ProximityPromptService")
	PPS.PromptTriggered:Connect(function(prompt: ProximityPrompt)
		local r = prompt:GetAttribute("Reiter")
		if type(r) == "string" then Gui.menu(true, r) end
	end)
	-- Der Hinweis „Öffnen“ kommt vom Server und ist deutsch: beim Erscheinen in die Sprache des Spielers setzen
	local zuSehen: { [ProximityPrompt]: boolean } = {}
	Spielereibild.geraetDa = function(): boolean return next(zuSehen) ~= nil end -- dann gilt die Taste E dem Gerät
	local function uebersetzen(prompt: ProximityPrompt)
		local aktion, ding = prompt:GetAttribute("AktionDe"), prompt:GetAttribute("DingDe")
		if type(aktion) == "string" then prompt.ActionText = Sprache.t(aktion) end
		if type(ding) == "string" then prompt.ObjectText = Sprache.t(ding) end
	end
	PPS.PromptShown:Connect(function(prompt: ProximityPrompt)
		zuSehen[prompt] = true
		uebersetzen(prompt)
	end)
	PPS.PromptHidden:Connect(function(prompt: ProximityPrompt) zuSehen[prompt] = nil end)
	require(script.Parent.Text).beiWechsel(function()
		for prompt in zuSehen do uebersetzen(prompt) end
	end)
end)

-- Sicht: In der Lobby sieht man den eigenen Roboter von hinten (Mausrad: näher und weiter weg), im Match schaut man durch seine Augen.
local HALLE = Hallenmass.MITTE
local SICHT_HALLE = 68
local vonAussen: boolean? = nil
local function sichtSetzen(aussen: boolean, wurzel: BasePart?)
	if aussen == vonAussen then return end
	vonAussen = aussen
	if aussen then
		spieler.CameraMaxZoomDistance = 20
		spieler.CameraMinZoomDistance = Hallenmass.BLICK_WEIT -- einmal hinausziehen …
		spieler.CameraMode = Enum.CameraMode.Classic
		task.delay(0.4, function()
			if vonAussen then spieler.CameraMinZoomDistance = 6 end -- … danach darf man näher heran
		end)
		local cam = workspace.CurrentCamera
		if cam and wurzel then
			local blick = wurzel.CFrame.LookVector
			local kopf = wurzel.Position + Vector3.new(0, 2, 0)
			cam.CFrame = CFrame.lookAt(kopf - blick * Hallenmass.BLICK_WEIT + Vector3.new(0, Hallenmass.BLICK, 0), kopf) -- knapp über den eigenen Kopf hinweg: So verdeckt man kein Portal, und oben passen noch alle sieben Schilder ins Bild
		end
	else
		spieler.CameraMinZoomDistance = 0.5
		spieler.CameraMaxZoomDistance = 0.5
		spieler.CameraMode = Enum.CameraMode.LockFirstPerson
	end
end

local function imSpiel(): boolean
	return not Gui.menuOffen and not Gui.kaufOffen and not Pausenbild.steht() and Waffe.figur() ~= nil and Gui.stand ~= nil and Gui.stand.phase == "spiel" and not Gui.stand.untaetig
end

Wurf.darf = imSpiel -- [B]
Netz.holen("Stand").OnClientEvent:Connect(function(s: any)
	-- Töne zum Ablauf: Start des Matches, Sieg oder Niederlage (sobald das eigene Ergebnis da ist)
	local vor = Gui.stand
	if type(s) == "table" then
		if s.phase == "spiel" and (not vor or vor.phase ~= "spiel") then Waffe.ton("los", 1, 0.5) end
		-- Match zu Ende: Waffe, Munitionsanzeige und Lobby-Tempo gehören nicht mehr in die Lobby
		-- (ebenso, wenn man nach 2 Minuten Nichtstun in der Lobby wartet)
		if vor and vor.phase == "spiel" and (s.phase ~= "spiel" or (s.untaetig and not vor.untaetig)) then
			Waffe.aus()
			Gui.racheMerken(nil, nil) -- Rache gilt nur im selben Match (Bots heißen im nächsten wieder gleich)
		end
		if s.ergebnis and not (vor and vor.ergebnis) then Waffe.ton(if s.ergebnis.sieg then "sieg" else "niederlage", 1, 0.6) end
		-- Schlussminute: einmal „NOCH 1 MINUTE“, in den letzten 10 Sekunden tickt die Uhr
		local schluss = Gui.schluss(vor, s)
		if schluss == "minute" then
			Gui.banner("NOCH 1 MINUTE", Color3.fromRGB(255, 176, 64))
			Waffe.ton("zaehler", 0.8, 0.5)
		elseif schluss == "tick" then
			Waffe.ton("zaehler", 1.3, 0.4)
		end
	end
	Pausenbild.stand(s)
	Gui.standNeu(s)
	Zmbild.stand(s)
	ZmOrte.stand(s) -- [B]
	Fluchtbild.stand(s)
	Ansage.stand(vor, s)
	Leben.tafelNeu(s)
	Portalbild.stand(s)
	Klang.stand(vor, s)
	Mehr.stand(vor, s)
	if type(s) == "table" and s.phase == "ende" and vor and vor.phase == "spiel" then Leben.jubel(8, 1.2) end
	if not spieler:GetAttribute("Bereit") then spieler:SetAttribute("Bereit", true) end -- das Ladebild (src/first) darf gehen
end)
Netz.holen("Profil").OnClientEvent:Connect(function(p: any)
	local vor = Gui.profil
	if type(p) == "table" then Neuheiten.einraeumen(p.jetzt) end -- neue Teile nach der Uhr des Servers, vor allem anderen
	if type(p) == "table" then Waffe.schussFarbe = Zier.traegt(p, "s") end -- eigene Schüsse sofort in der gewählten Farbe
	-- Sprache: die gespeicherte Wahl; ohne Wahl bleibt die Sprache aus der Roblox-Einstellung
	-- Zum ersten Mal da – oder der echte Stand kam erst nach dem Ersatz-Stand an
	local erst = type(p) == "table" and (not vor or (vor.ohneSpeicher == true and p.ohneSpeicher ~= true))
	if erst and type(p.ein) == "table" then
		-- gespeicherte Lautstärke und Grafik
		Ton.musikLaut((tonumber(p.ein.mu) or 2) / 4)
		Ton.effektLaut((tonumber(p.ein.ef) or 4) / 4)
		if p.ein.gr ~= Leistung.nummer() then Leistung.setze(tonumber(p.ein.gr) or 0) end
	end
	if erst and type(p.sprache) == "string" then Gui.sprache(p.sprache) end -- leer oder unbekannt: ändert nichts
	if type(p) == "table" and vor and (tonumber(p.gesamt) or 0) > (tonumber(vor.gesamt) or 0) then Waffe.ton("level", 1, 0.6) end
	if type(p) == "table" and not vor and p.ohneSpeicher == true and not p.nachladen then
		task.delay(2, function() Gui.meldung("Dein Spielstand konnte nicht geladen werden – Fortschritt wird in dieser Runde nicht gespeichert.", false) end)
	end
	Abgang.profil(p)
	Gui.profilNeu(p)
end)
Netz.holen("Kiste").OnClientEvent:Connect(function(k: any)
	if type(k) == "table" and type(k.inhalt) == "table" then
		Gui.kisteNeu(k) -- die weiteren Töne spielt der Kisten-Film selbst (Gui.ton)
		Waffe.ton("kiste", 1.3, 0.35) -- die Kiste landet
	end
end)
Netz.holen("Meldung").OnClientEvent:Connect(function(t: any, gut: any, wo: any)
	if string.match(tostring(t), "^Welle %d+") then return end -- steht schon groß als Ansage da
	-- Gelungener Kauf bei offenem Zombie-Shop: Die Zeile dort leuchtet auf (Gui.luau), eine Meldung läge nur auf den Reitern
	Gui.meldung(tostring(t), gut ~= false)
	Waffe.ton(if gut ~= false then "knopf" else "leer", 1, 0.4)
end)
Netz.holen("Waffe").OnClientEvent:Connect(function(d: any)
	Waffe.setzen(d)
	ZmOrte.waffe(d.wi) -- [B]
	-- Blitz: jedes Leben eine neue Zufallswaffe – kurz anzeigen, welche
	if d.modus == "bz" then Gui.banner(Waffe.name(), Color3.fromRGB(127, 231, 255)) end
end)
local letzterTreffer = 0 -- Zeitpunkt der letzten Treffermeldung (Schrot: viele im selben Augenblick)
local letzterKopf = false -- war in diesem Augenblick schon ein Kopftreffer dabei?
-- Spielereien: Darf NUTZEN gerade ihnen gelten? Kaufstellen, Türen, Waffenständer, Heilen und die Geräte der Lobby gehen immer vor
local rkHinweis: (wurzel: BasePart?) -> string
local function spielFrei(): boolean
	if not Spielereibild.nah or Gui.menuOffen or Spielereibild.geraetDa() then return false end
	local s = Gui.stand
	if not s or s.phase ~= "spiel" then return true end
	if s.modus == "rk" then return Spielereibild.wurzel() ~= nil and rkHinweis(Spielereibild.wurzel()) == "" end
	if s.modus == "zm" then return not Zmbild.kannBereit() and ZmOrte.suchen() == nil end
	return not (Tdmmehrbild.handy and Tdmmehrbild.handy.Visible)
end
local function spielen() if spielFrei() then Spielereibild.druck() end end
local einschlagAb = 0 -- frühestens dann klingt der nächste Einschlag in der Nähe
-- Nach dem eigenen Abschuss schaut die Kamera kurz vom Wrack aus auf den Gegner, der einen erwischt hat (statt gleich über der Karte zu kreisen)
local totBlick: { ort: Vector3, taeter: Vector3, bis: number }? = nil
Netz.holen("Effekt").OnClientEvent:Connect(function(art: any, e: any)
	Mehr.effekt(art, e)
	if art == "spielerei" then Spielereibild.gemeldet(e) end
	if art == "spur" then
		Spielereibild.spur(e)
		-- Ein Geschützturm (Raketenkrieg): Er dreht sich hin und schießt aus einem seiner Rohre; der Server kennt nur seinen Klotz
		local turm = e.bau ~= nil
		if turm then e.von = Basenbild.schuss(e.bau, e.nach[1]) or e.von end
		Regung.schuss(e.von, e.nach)
		local sf = Waffe.farbeFuer(tonumber(e.wi), e.sf) -- Schussfarbe des Schützen
		Waffe.fremderSchuss(e.von, e.nach, tonumber(e.wi), e.sil == true or e.sil == 1, sf)
		local cam = workspace.CurrentCamera
		if cam and not e.sil then
			local nah = math.clamp(1 - (cam.CFrame.Position - e.von).Magnitude / 140, 0, 1)
			-- mit Ort: Roblox macht ihn nach Entfernung leiser und legt ihn aufs richtige Ohr
			if nah > 0.05 then
				if turm then Waffe.ton("rk_turm", 0.95 + math.random() * 0.1, 0.4, e.von) else Waffe.schussTon(tonumber(e.wi), 0.35, e.von) end
			end
			-- Mündungsfeuer der anderen (nur in der Nähe, damit es nicht zu viele Lichter werden)
			if nah > 0.55 then Waffe.blitzlicht(e.von, Waffe.lichtFarbe(sf), 10) end
		end
		-- Einschlag in der Nähe (bis 40 Studs): Man hört, dass neben einem Kugeln einschlagen – auch bei Schalldämpfer.
		-- Höchstens einer je Schuss (Schrot hat viele Enden): der nächste – und höchstens acht je Sekunde, egal wie viele schießen.
		-- Trifft die Kugel einen selbst (Ende näher als 3 Studs), gibt es keinen: dafür ist der Schaden-Ton da.
		local jetztE = os.clock()
		if cam and jetztE >= einschlagAb then
			local ort: Vector3? = nil
			local nd = Waffe.EINSCHLAG_WEIT
			for _, ende in e.nach do
				local d = (cam.CFrame.Position - ende).Magnitude
				if d < nd then ort, nd = ende, d end
			end
			if ort and nd > 3 then
				if Waffe.ton("einschlag", 0.9 + math.random() * 0.2, 0.45, ort, Waffe.EINSCHLAG_WEIT) then einschlagAb = jetztE + 0.12 end
			end
		end
	elseif art == "kill" then
		if e.boss ~= true then Waffe.truemmer(e.pos, e.of, Abgang.abschuss(e)) end -- ein Boss zerfällt auf seine Weise (Bossbild.luau)
		local ichOpfer = if e.opferId ~= nil then e.opferId == spieler.UserId else e.opfer == spieler.DisplayName
		local ichTaeter = if e.taeterId ~= nil then e.taeterId == spieler.UserId else e.taeter == spieler.DisplayName
		if e.kopf and not e.zombie and type(e.taeter) == "string" then Leben.tafelMeldung(e.taeter .. "\n" .. Sprache.t("KOPFSCHUSS!"), 2.5) end
		if not ichTaeter then Klang.abschuss(false) end
		Gui.abschuss(e, if ichOpfer and not e.zombie then -1 elseif ichTaeter then 1 else 0)
		if ichOpfer and not e.zombie then Ansage.gestorben() elseif ichTaeter and not e.zombie then Ansage.abschuss() end
		if ichOpfer and not e.zombie then
			Gui.totVon(if ichTaeter or type(e.taeter) ~= "string" then nil else e.taeter, e.kopf == true, tonumber(e.sek), tostring(e.modus))
			totBlick = nil -- ein alter Blick gilt nicht für diesen Tod; der neue kommt gleich danach als eigene Meldung „blick“
			Waffe.ton("zerstoert", 1, 0.5)
			if ichTaeter or type(e.taeter) ~= "string" then Gui.racheMerken(nil, nil) else Gui.racheMerken(e.taeterId, e.taeter) end
		elseif e.zombie then
			if not Zmklang.tod(e) then Waffe.ton("zombie_tot", 1, 0.3) end -- jede Art stirbt mit eigener Stimme
		end
		if ichTaeter and not ichOpfer then
			Waffe.abschussRuck(e.kopf == true)
			Abschussgefuehl.los(if typeof(e.pos) == "Vector3" then e.pos else nil, e.kopf == true, e.zombie == true)
			Zielbild.treffer(e.kopf == true, true)
			Leben.jubel(if e.kopf then 2.6 else 1.8, if e.kopf then 1.25 else 1)
			local serie = tonumber(e.serie) or 0
			-- Im Blitz gehen Kopfgeld und Serie vor: Dann bleibt die Rache für den nächsten Abschuss desselben Gegners aufgehoben
			local andereMeldung = e.modus == "bz" and (e.kopfgeld or serie == 3 or serie == 5 or serie == 8 or serie == 12)
			local rache = not e.zombie and not andereMeldung and Gui.racheNehmen(e.opferId, if type(e.opfer) == "string" then e.opfer else nil)
			-- Serien außerhalb von Blitz (Blitz hat eigene Meldungen): die eigene Serie bei 3, 5, 8 und 12 Abschüssen ohne eigenen Tod,
			-- und „SERIE BEENDET“, wenn der Gegner selbst mindestens 3 in Folge hatte. Zombies zählen nicht.
			local ausserBlitz = not e.zombie and e.modus ~= "bz"
			local beendet = ausserBlitz and (tonumber(e.ende) or 0) >= 3
			local meilenstein = ausserBlitz and (serie == 3 or serie == 5 or serie == 8 or serie == 12)
			Klang.abschuss(true, e.kopf == true or rache or beendet or meilenstein)
			if not e.zombie then Waffe.ton("abschuss", if rache then 1.25 elseif beendet or meilenstein then 1.12 else 1, 0.3) end -- der Körper unter dem „Kling“
			if e.modus == "bz" and e.kopfgeld then
				Gui.banner("KOPFGELD +2")
				Waffe.ton("coin", 1, 0.5)
			elseif e.modus == "bz" and (serie == 3 or serie == 5 or serie == 8 or serie == 12) then
				-- Serien-Meldungen des Browser-Spiels
				Gui.banner(if serie >= 12 then "UNAUFHALTBAR!" elseif serie >= 8 then "BLITZ-GOTT!" elseif serie >= 5 then "BLITZSERIE!" else "DREIFACH!")
			else
				Gui.banner((if rache then "RACHE – " elseif beendet then "SERIE BEENDET – " elseif meilenstein then "SERIE ×" .. serie .. " – " elseif e.kopf then "KOPFSCHUSS – " else "") .. tostring(e.opfer) .. " zerstört",
					if rache then Color3.fromRGB(255, 120, 90) elseif beendet then Color3.fromRGB(255, 176, 64) elseif meilenstein or e.kopf then nil else Color3.fromRGB(240, 244, 252))
			end
		end
	elseif art == "geste" then
		-- Jemand in der Lobby macht eine Geste (die eigene läuft schon, siehe GestenLeiste.luau)
		if e.u ~= spieler.UserId then
			local wer = Players:GetPlayerByUserId(tonumber(e.u) or 0)
			if wer and wer.Character then Regung.geste(wer.Character, tostring(e.g)) end
		end
	elseif art == "lack" then
		-- Meisterschaft: Dieser Abschuss hat die nächste Stufe voll gemacht – die Waffe in der Hand bekommt sofort ihren Lack
		if e.wi == Waffe.wi then Waffe.lackieren(e.stufe) end
	elseif art == "vorlage" then
		-- Man hat den Gegner angeschossen, ein anderer hat ihn erledigt
		Gui.banner("VORLAGE – " .. tostring(e.opfer) .. " zerstört", Color3.fromRGB(127, 231, 255))
		Waffe.ton("abschuss", 0.8, 0.3)
	elseif art == "blick" then
		-- Nur an den Zerstörten selbst, nur bei einem gezielten Treffer: von wo er kam
		if typeof(e.ort) == "Vector3" and typeof(e.von) == "Vector3" then
			totBlick = { ort = e.ort, taeter = e.von, bis = os.clock() + math.clamp(if (tonumber(e.sek) or 99) > 10 then 3 else e.sek, 1, 6) + 0.5 } -- lange Wartezeit (Zombies): danach den anderen zusehen
		end
	elseif art == "treffer" then
		-- Schrot und Fächer melden jede Kugel einzeln, alle im selben Augenblick: Die Summe zählt jede mit,
		-- Ton, Zahl und Aufblitzen gibt es aber nur einmal je Augenblick (acht auf einmal hört und sieht man ohnehin nicht einzeln)
		local jetztT = os.clock()
		-- Ein Abschuss und der erste Kopftreffer des Augenblicks kommen immer durch
		local kopf = e.kopf == true
		local dicht = jetztT - letzterTreffer < 0.04 and not e.tot and (not kopf or letzterKopf)
		letzterKopf = if dicht then letzterKopf or kopf else kopf
		letzterTreffer = jetztT
		Gui.treffer(e, dicht)
		if not dicht then
			Zielbild.treffer(kopf, e.tot == true)
			if not e.tot then Waffe.aufblitzen(Waffe.getroffen, kopf) end
			if typeof(e.pos) == "Vector3" then Waffe.zahl(e.pos, tonumber(e.dmg) or 0, e.kopf == true or e.krit == true) end
			Waffe.ton(if e.kopf then "kopftreffer" else "treffer", 1, 0.45)
		end
	elseif art == "schaden" then
		-- Richtung des Treffers: Winkel zwischen Blickrichtung und Richtung zum Schützen
		local winkel: number? = nil
		local cam = workspace.CurrentCamera
		if cam and typeof(e.von) == "Vector3" then
			local zu = e.von - cam.CFrame.Position
			local blick = cam.CFrame.LookVector
			winkel = math.deg(math.atan2(zu.X * -blick.Z + zu.Z * blick.X, zu.X * blick.X + zu.Z * blick.Z))
		end
		Gui.schaden(winkel)
		Waffe.ton("schaden", 1, 0.45)
		Waffe.kick += 0.02
	elseif art == "explosion" then
		if e.fall then -- Raketenkrieg: fällt zusammen mit seinem Kern. Wann es auseinanderbricht, bestimmt das Finale (Rkfinale.luau)
			Waffe.faelltMit(e.bau)
		else
			Waffe.explosion(e.pos, e.r)
			if e.bau then Basenbild.zerstoert(e.bau) end -- Raketenkrieg: Hier stand ein Bauwerk
		end
	elseif art == "wort" then
		if typeof(e.pos) == "Vector3" then
			Waffe.wort(e.pos, tostring(e.t), e.farbe)
			-- Nur dieser eine Ton ist hier erlaubt. Ein zerspringendes Schild klingt von seiner Stelle (das hören alle in der Nähe);
			-- prallt der eigene Treffer am Startschutz ab, hört es nur der Schütze – auf jede Entfernung.
			if e.ton == "schild" then
				if e.fern == true then Waffe.ton("schild", 1, 0.5, e.pos, Waffe.SCHILD_WEIT) else Waffe.ton("schild", 1.25, 0.45) end
			end
		end
	elseif art == "granate" then
		if typeof(e.von) == "Vector3" and typeof(e.nach) == "Vector3" then Waffe.granate(e.von, e.nach, tonumber(e.sek) or 1) end
	elseif art == "blitz" then
		if typeof(e.von) == "Vector3" and typeof(e.nach) == "Vector3" then Waffe.spur(e.von, e.nach, Color3.fromRGB(159, 232, 255)) end
	elseif art == "rkStart" then
		Waffe.rakete(e)
		-- Alarm, wenn die Rakete auf die eigene Seite fliegt: einmal je Salve, und nie bei einer Tarnkappe (die soll man ja nicht bemerken)
		local st = Gui.stand
		if st and st.rk and st.rk.team ~= nil and tonumber(e.nach) == st.rk.team and not e.tarn and (tonumber(e.i) or 0) == 0 then Waffe.ton("rk_alarm", 1, 0.4) end
	elseif art == "rkWeg" then
		Waffe.raketeAbgefangen(e)
	elseif art == "rkEinschlag" then
		Waffe.raketeEinschlag(e)
	elseif art == "rkFeuer" then
		if typeof(e.pos) == "Vector3" then Waffe.brandfeld(e.pos, tonumber(e.r) or 20, tonumber(e.sek) or 10) end
	elseif art == "rkFlak" then
		Waffe.flak(e)
	elseif art == "rkBau" then
		-- Ein Bauwerk steht: Wer es selbst gekauft hat, hört es immer (Bestätigung des Kaufs, auch vom Basis-Menü aus der Ferne);
		-- alle anderen hören es von seiner Stelle (auch drüben beim Gegner – so merkt man in der Nähe, dass gebaut wird)
		if e.wer ~= nil and e.wer == spieler.UserId then
			Waffe.ton("rk_bau", 1, 0.6)
		elseif typeof(e.pos) == "Vector3" then
			Waffe.ton("rk_bau", 1, 0.6, e.pos, 150)
		end
	elseif art == "rkKern" then
		if e.alle then -- alle gegen alle: Das Match geht weiter, der Kern steht bald neu
			if typeof(e.pos) == "Vector3" then
				Waffe.kernFaellt(e.pos, true)
			end
		else
			Gui.banner("KERN VON TEAM " .. (if e.team == 0 then "ROT" else "BLAU") .. " ZERSTÖRT")
		end
		if e.alle then
			-- (schon gezeigt)
		elseif typeof(e.pos) == "Vector3" then
			Waffe.kernFaellt(e.pos)
			Basenbild.kernfall(e.pos)
		else
			Waffe.ton("rk_einschlag", 1, 0.9)
		end
	elseif art == "schrott" then
		if typeof(e.pos) == "Vector3" then Waffe.wort(e.pos, "+" .. tostring(e.n) .. " Schrott", Color3.fromRGB(255, 210, 58)) end
	elseif art == "boss" then
		Ansage.boss(if type(e) == "table" and type(e.name) == "string" then e.name else nil)
	elseif art == "stoss" then
		-- Rückstoß-Fähigkeit eines Gegners: Die eigene Figur bewegt nur der eigene Rechner
		local _, _, wurzel = Waffe.figur()
		if wurzel and typeof(e.v) == "Vector3" then wurzel.AssemblyLinearVelocity += e.v end
	end
end)

-- ---------- Eingaben ----------
local function menueUmschalten()
	if Gui.kaufOffen then Gui.kaufkarte.fensterZu() end
	Gui.menu(not Gui.menuOffen)
	Waffe.feuert = false
	Waffe.zielt = false
end

-- Ducken; wer dabei sprintet und läuft, rutscht 0,6 s mit 1,6-fachem Tempo (danach 1,15 s Pause) – wie im Browser-Spiel
local function duckenAn(an: boolean)
	if an and not ducken then
		local _, hum, wurzel = Waffe.figur()
		local jetzt = os.clock()
		if hum and wurzel and sprint and jetzt > rutschSperre and hum.FloorMaterial ~= Enum.Material.Air then
			local v = wurzel.AssemblyLinearVelocity
			if Vector3.new(v.X, 0, v.Z).Magnitude > 16.9 * 0.95 then
				rutschBis = jetzt + 0.6
				rutschSperre = jetzt + 1.15
				Ton.spiele("rutschen")
			end
		end
	end
	ducken = an
end

local zielTaste, duckTaste = false, false -- gerade gehalten (Maus, Tastatur, Controller; am Handy sind es Umschalter)
-- Controller: Der linke Stick lässt sich beim Laufen kaum gedrückt halten – einmal drücken sprintet, bis man stehen bleibt oder noch einmal drückt
local padSprint, padStill = false, 0
-- Maus im Zielfernrohr langsamer, passend zur Vergrößerung (am Handy macht das ziehenAnwenden). Sonst springt das Bild 4-mal so weit wie ohne.
local mausTempo = 1
local function mausSetzen(tempo: number)
	if math.abs(tempo - mausTempo) < 0.005 then return end
	mausTempo = tempo
	UIS.MouseDeltaSensitivity = tempo
end
UIS.InputBegan:Connect(function(ein: InputObject, verarbeitet: boolean)
	local t, k = ein.UserInputType, ein.KeyCode
	-- Fenster „Sprache wählen“: B oder Esc schließt nur dieses Fenster, das Menü dahinter bleibt
	if Gui.modusmenue and Gui.modusmenue.offen then -- Fenster nach der Modus-Wahl: B oder Esc schließt es, alles andere gehört ihm (auch das M eines Codes)
		if k == Enum.KeyCode.ButtonB or k == Enum.KeyCode.Escape then Gui.modusmenue.zu() end
		return
	end
	if not verarbeitet and not UIS:GetFocusedTextBox() and Pausenbild.taste(k) then return end -- P: gemeinsame Pause
	if Fahrplan.taste(k) then return end -- Zombies: der Fahrplan der Schnellbahn ist offen
	if Gui.sprachwahl.offen and (k == Enum.KeyCode.ButtonB or k == Enum.KeyCode.Escape) then
		Gui.sprachwahl.zu()
		return
	end
	if Gui.faehigkeiten and Gui.faehigkeiten.offen and (k == Enum.KeyCode.ButtonB or k == Enum.KeyCode.Escape) then -- ebenso das Nachschlagewerk
		Gui.faehigkeiten.zu()
		return
	end
	if Lenkbild.taste(ein) then -- Er lenkt gerade seine Rakete: Alle Tasten gehören ihr
		-- Nur was er hält, wird gemerkt: Ist die Kamera zurück und die Taste noch unten, zielt, rennt oder duckt er sofort
		if not verarbeitet then
			if t == Enum.UserInputType.MouseButton2 or k == Enum.KeyCode.ButtonL2 then
				zielTaste = true
			elseif k == Enum.KeyCode.LeftShift then
				sprint = true
			elseif k == Enum.KeyCode.C or k == Enum.KeyCode.LeftControl then
				duckTaste = true
			end
		end
		return
	end
	-- „verarbeitet“ ist auch jede Taste, die im Chat landet: Ein „m“ im Satz soll kein Menü öffnen
	local menueTaste = k == Enum.KeyCode.M or k == Enum.KeyCode.DPadUp
	if not menueTaste and not verarbeitet and t == Enum.UserInputType.Keyboard then
		-- Roblox benennt Tasten nach ihrem Platz auf der englischen Tastatur. Auf einer französischen liegt das M woanders: Dort zählt, was auf der Taste steht
		local da, aufdruck = pcall(function(): string return UIS:GetStringForKeyCode(k) end)
		menueTaste = da and aufdruck == "M"
	end
	if menueTaste and not verarbeitet then -- Steuerkreuz hoch: im Menü wählt es einen Knopf (verarbeitet), im Spiel öffnet es das Menü
		if not UIS:GetFocusedTextBox() then menueUmschalten() end
		return
	end
	if (k == Enum.KeyCode.Tab or k == Enum.KeyCode.DPadLeft) and not verarbeitet and not UIS:GetFocusedTextBox() then -- Controller: Steuerkreuz links halten
		Gui.tafelZeigen(true)
		Gui.tafelNeu()
		return
	end
	-- Controller: B schließt das Menü, wie in jedem anderen Spiel (nicht über einem Kisten-Film oder der Belohnung – die haben ihren eigenen Knopf)
	if k == Enum.KeyCode.ButtonB and Gui.kaufOffen then return end -- dieses B schließt das Kauffenster von Roblox
	if k == Enum.KeyCode.ButtonB and Gui.menuOffen then
		if not Gui.filmOffen and not (Gui.lohn and Gui.lohn.schau and Gui.lohn.schau.Visible) and not Gui.zurueck() then Gui.menu(false) end -- von einer Unterseite erst eine Ebene zurück
		return
	end
	if (k == Enum.KeyCode.ButtonL1 or k == Enum.KeyCode.ButtonR1) and Gui.menuOffen then -- im Menü: voriger und nächster Hauptpunkt
		Gui.blaettern(if k == Enum.KeyCode.ButtonL1 then -1 else 1)
		return
	end
	if verarbeitet or UIS:GetFocusedTextBox() then return end
	if not Gui.menuOffen and Fluchtbild.taste(k) then return end -- vor der Minimap: beide hören auf das Steuerkreuz
	if not Gui.menuOffen and Mehr.taste(k) then return end
	if k == Enum.KeyCode.B or k == Enum.KeyCode.DPadDown then
		if Gui.stand and Gui.stand.modus == "rk" and Gui.stand.phase == "spiel" then
			-- Raketenkrieg: Basis-Menü auf und zu
			Basismenue.zeigen(not Basismenue.offen)
			Waffe.feuert = false
		end
		return
	end
	if k == Enum.KeyCode.E or k == Enum.KeyCode.ButtonY then
		if imSpiel() and Gui.stand.modus == "rk" then Netz.holen("Aktion"):FireServer("rkBenutzen") end
		if imSpiel() and Gui.stand.modus == "zm" and ZmOrte.druck() then return end -- [B] steht man vor etwas, gilt die Taste dem Kauf
		if Zmbild.kannBereit() and Zmbild.bereitDruck then Zmbild.bereitDruck(); return end -- Zombies: gleich weiter mit der nächsten Welle
		spielen() -- zuletzt: Nur wenn es sonst nichts zu benutzen gibt
		return
	end
	-- Gehaltene Tasten gelten auch, wenn man sie vor dem Wiederkommen, beim Nachladen oder im Menü gedrückt hat (jedes Bild geprüft).
	-- Nur Feuern nicht: Sonst verlöre man beim Wiederkommen ungewollt den Startschutz.
	if t == Enum.UserInputType.MouseButton2 or k == Enum.KeyCode.ButtonL2 then
		zielTaste = true
	elseif k == Enum.KeyCode.LeftShift then
		sprint = true
	elseif k == Enum.KeyCode.ButtonL3 then
		padSprint = not padSprint
		padStill = os.clock()
		sprint = padSprint
	elseif k == Enum.KeyCode.C or k == Enum.KeyCode.LeftControl or k == Enum.KeyCode.ButtonB then
		duckTaste = true
	end
	if not imSpiel() then
		if (t == Enum.UserInputType.Touch or t == Enum.UserInputType.MouseButton1) and not Gui.menuOffen then Spielereibild.tippen(ein.Position) end -- Lobby: auf eine Spielerei tippen
		return
	end
	if t == Enum.UserInputType.MouseButton1 or k == Enum.KeyCode.ButtonR2 then
		Waffe.feuert = true
	elseif t == Enum.UserInputType.MouseButton2 or k == Enum.KeyCode.ButtonL2 then
		if Wurf.zielt then Wurf.abbrechen() else Waffe.zielt = not Waffe.laedt and not Wurf.wirft() end -- [B] mit der Granate in der Hand heißt Zielen: doch nicht werfen
	elseif (k == Enum.KeyCode.G or k == Enum.KeyCode.ButtonR1) and Gui.stand.modus == "zm" then -- [B] halten zielt, loslassen wirft
		Wurf.halten()
	elseif k == Enum.KeyCode.R or k == Enum.KeyCode.ButtonX then
		Wurf.abbrechen() -- [B]
		Waffe.nachladen()
	elseif k == Enum.KeyCode.C or k == Enum.KeyCode.LeftControl or k == Enum.KeyCode.ButtonB then
		duckenAn(true)
	end
end)

UIS.InputEnded:Connect(function(ein: InputObject)
	local t, k = ein.UserInputType, ein.KeyCode
	if t == Enum.UserInputType.MouseButton1 or k == Enum.KeyCode.ButtonR2 then
		Waffe.feuert = false
	elseif k == Enum.KeyCode.G or k == Enum.KeyCode.ButtonR1 then
		Wurf.lassen() -- [B]
	elseif t == Enum.UserInputType.MouseButton2 or k == Enum.KeyCode.ButtonL2 then
		zielTaste = false
		Waffe.zielt = false
	elseif k == Enum.KeyCode.LeftShift then
		sprint = false
	elseif k == Enum.KeyCode.C or k == Enum.KeyCode.LeftControl or k == Enum.KeyCode.ButtonB then
		duckTaste = false
		duckenAn(false)
	elseif k == Enum.KeyCode.Tab or k == Enum.KeyCode.DPadLeft then
		Gui.tafelZeigen(false)
	end
end)

-- Fenster gewechselt (Alt+Tab): Das Loslassen gehaltener Tasten kommt nicht mehr an, sonst schösse und liefe die Figur von allein weiter.
-- Am Handy sind Zielen, Ducken und Sprint Umschalter, die bleiben; FEUER lässt Gui.touchKnoepfe los.
UIS.WindowFocusReleased:Connect(function()
	if Gui.touch then return end
	Waffe.feuert, Waffe.zielt = false, false
	zielTaste, duckTaste = false, false
	sprint = padSprint
	duckenAn(false)
	Gui.tafelZeigen(false)
	Wurf.abbrechen() -- die Granate bleibt in der Hand
end)

-- Handy: Zielen durch Ziehen auf dem Feuerknopf – gesammelte Wege des Fingers seit dem letzten Bild, in Pixeln
local ziehX, ziehY = 0, 0
local ZIEH = math.rad(0.42) -- Drehung je Pixel bei normalem Sichtfeld (beim Zielen mit Vergrößerung entsprechend weniger)
local function ziehenAnwenden(cam: Camera)
	if ziehX == 0 and ziehY == 0 then return end
	local dx, dy = ziehX, ziehY
	ziehX, ziehY = 0, 0
	if not imSpiel() then return end
	local f = ZIEH * math.clamp(cam.FieldOfView / SICHT, 0.2, 1)
	local v = cam.CFrame.LookVector
	local seit = math.atan2(-v.X, -v.Z) - dx * f
	local hoch = math.clamp(math.asin(math.clamp(v.Y, -1, 1)) - dy * f * 0.75, math.rad(-79), math.rad(79))
	local p = cam.CFrame.Position
	cam.CFrame = CFrame.lookAt(p, p + Vector3.new(-math.sin(seit) * math.cos(hoch), math.sin(hoch), -math.cos(seit) * math.cos(hoch)))
end

local sprungTon = 0
local inLuft = false
-- Klassik: zusätzliche Sprünge in der Luft (Sprungfedern, Dreifachsprung)
UIS.JumpRequest:Connect(function()
	local _, hum, wurzel = Waffe.figur()
	local w = Waffe.w
	if not hum or not wurzel or not w or not imSpiel() then return end
	if hum.FloorMaterial ~= Enum.Material.Air then
		if os.clock() - sprungTon > 0.35 then
			sprungTon = os.clock()
			Waffe.ton("sprung", 1, 0.3)
		end
		return
	end
	if luftSpruenge >= (w.spruenge or 1) - 1 then return end
	-- Roblox meldet die gehaltene Sprungtaste immer wieder: erst kurz nach dem Absprung und mit Abstand zum letzten Luftsprung zählt sie neu
	local jetzt = os.clock()
	if jetzt - bodenZeit < 0.22 or jetzt - luftZeit < 0.3 then return end
	luftZeit = jetzt
	luftSpruenge += 1
	local v = wurzel.AssemblyLinearVelocity
	wurzel.AssemblyLinearVelocity = Vector3.new(v.X, math.sqrt(2 * workspace.Gravity * hum.JumpHeight), v.Z)
	Waffe.ton("sprung", 1, 0.3)
end)

if UIS.TouchEnabled and not UIS.MouseEnabled then
	Gui.touchKnoepfe({
		feuer = function(an: boolean) Waffe.feuert = an and imSpiel() end,
		ziehen = function(dx: number, dy: number)
			ziehX += dx
			ziehY += dy
		end,
		zielen = function()
			if Wurf.zielt then Wurf.abbrechen() else Waffe.zielt = not Waffe.zielt and imSpiel() and not Wurf.wirft() end -- [B]
		end,
		laden = function()
			Wurf.abbrechen() -- [B]
			Waffe.nachladen()
		end,
		ducken = function() duckenAn(not ducken) end,
		sprint = function(): boolean
			sprint = not sprint
			return sprint
		end,
		tafel = function()
			Gui.tafelZeigen(not Gui.tafel.Visible)
			Gui.tafelNeu()
		end,
		menue = menueUmschalten,
		basis = function()
			Basismenue.zeigen(not Basismenue.offen)
			Waffe.feuert = false
		end,
		nutzen = function()
			if not imSpiel() then return end
			if Gui.stand.modus == "zm" and ZmOrte.druck() then return end -- [B]
			if Gui.stand.modus == "rk" then Netz.holen("Aktion"):FireServer("rkBenutzen") end
			spielen()
		end,
		granate = function(an: boolean, abbruch: boolean?) -- [B]
			if an then Wurf.halten() elseif abbruch then Wurf.abbrechen() else Wurf.lassen() end
		end,
		granateWeg = function(fort: boolean) Wurf.wegziehen(fort) end, -- [B] Finger weit vom Knopf: Loslassen bricht ab
	})
	ZmOrte.granatenKnopf = Hud.teile.granate
end

-- ---------- Jedes Bild ----------
-- Blick beim Einstieg ins Match und nach jedem Wiederkommen: waagerecht und dorthin, wo am meisten freie Sicht ist, am liebsten zur Mitte der Karte.
-- Ohne das schaut man noch so schräg nach unten wie in der Halle (oder zum eigenen Wrack) und oft direkt an eine Wand.
local freiParams = RaycastParams.new()
freiParams.FilterType = Enum.RaycastFilterType.Include
local function blickFrei(cam: Camera, wurzel: BasePart)
	local karte = workspace:FindFirstChild("Karte")
	if not karte then return end
	freiParams.FilterDescendantsInstances = { karte }
	local kopf = wurzel.Position + Vector3.new(0, 1.5, 0)
	-- Die Figur kommt knapp über dem Boden an und sinkt noch: Gemessen wird dort, wo die Augen gleich sind. Sonst schaut man über eine halbhohe Kiste hinweg und steht dann davor
	local boden = workspace:Raycast(kopf, Vector3.new(0, -8, 0), freiParams)
	local auge = if boden then Vector3.new(kopf.X, math.min(kopf.Y, boden.Position.Y + 3.8), kopf.Z) else kopf
	local mitte = Vector3.new(-kopf.X, 0, -kopf.Z)
	mitte = if mitte.Magnitude > 1 then mitte.Unit else Vector3.new(0, 0, -1)
	local zug = if Gui.stand and Gui.stand.modus == "zm" then 0 else 0.45 -- die Zombie-Karte besteht aus Räumen: Dort führt der Zug zur Mitte vor eine Wand
	local bester, wert = mitte, -1
	for i = 0, 15 do
		local w = i / 16 * math.pi * 2
		local r = Vector3.new(math.cos(w), 0, math.sin(w))
		local t = workspace:Raycast(auge, r * 80, freiParams)
		local v = (if t then (t.Position - auge).Magnitude else 80) * (1 + zug * r:Dot(mitte))
		if v > wert then bester, wert = r, v end
	end
	cam.CFrame = CFrame.lookAt(kopf, kopf + bester)
end
local letzteFigur: Model? = nil
local totParams = RaycastParams.new()
totParams.FilterType = Enum.RaycastFilterType.Include
local function totKamera(cam: Camera, dt: number, b: { ort: Vector3, taeter: Vector3, bis: number }): boolean
	local zu = Vector3.new(b.taeter.X - b.ort.X, 0, b.taeter.Z - b.ort.Z)
	if zu.Magnitude < 2 then return false end -- der Gegner stand auf einem: kein sinnvoller Blick
	local fuss = b.ort + Vector3.new(0, 2, 0)
	local wunsch = fuss - zu.Unit * 11 + Vector3.new(0, 6, 0)
	-- Nicht hinter einer Wand oder unter einer Decke landen: vom Wrack aus zur Kamera tasten und davor bleiben.
	-- Getastet wird nur gegen die Karte – ein Roboter, der durchs Bild läuft, schiebt die Kamera nicht hin und her.
	local karte = workspace:FindFirstChild("Karte")
	totParams.FilterDescendantsInstances = if karte then { karte } else {}
	local weg = wunsch - fuss
	local treffer = if karte then workspace:Raycast(fuss, weg, totParams) else nil
	if treffer then wunsch = fuss + weg.Unit * math.max(0.5, (treffer.Position - fuss).Magnitude - 0.8) end
	cam.CameraType = Enum.CameraType.Scriptable
	cam.FieldOfView = SICHT
	cam.CFrame = cam.CFrame:Lerp(CFrame.lookAt(wunsch, b.taeter + Vector3.new(0, 1.5, 0)), 1 - math.exp(-dt * 7))
	return true
end
local hinweisAb = 0
-- Raketenkrieg: Was macht die Taste E hier? (Waffenständer in der Nähe, sonst Heilen am eigenen Kern)
function rkHinweis(wurzel: BasePart?): string
	local s = Gui.stand
	if not s or s.modus ~= "rk" or s.phase ~= "spiel" or not s.rk or not wurzel then return "" end
	local m = D.RAKETENKARTE
	local nah = RD.STAENDER_NAH / D.MASS
	-- Welche Taste ist gemeint? Tastatur E, Controller Y, Handy der Knopf NUTZEN
	local taste = ({ tastatur = "E", pad = "Y", touch = "NUTZEN" })[Gui.eingabe()]
	for _, q in RD.STAENDER do
		local pos = Vector3.new(q.x / D.MASS - m.w / 2, 0, q.y / D.MASS - m.h / 2)
		if Vector3.new(wurzel.Position.X - pos.X, 0, wurzel.Position.Z - pos.Z).Magnitude < nah then
			local W = RD.STAENDER_WAFFEN[q.k + 1]
			if Waffe.wi == W.wi + 1 then return "Diese Waffe hast du schon" end
			if (tonumber(s.rk.schrott) or 0) < W.p then return "Zu wenig Schrott" end
			return taste .. ": " .. D.WAFFEN[W.wi + 1].n .. " kaufen – " .. W.p .. " Schrott"
		end
	end
	if s.rk.heilen == "" then return taste .. ": Heilen – " .. s.rk.heilPreis .. " Schrott" end
	return ""
end
-- Atmung, Rückstoß und Rütteln liegen nur für ein Bild auf der Kamera: Roblox baut die Kamera jedes Bild aus der
-- Blickrichtung des letzten Bildes neu, ohne diesen Rücksetzer würden sich die kleinen Versätze aufsummieren.
local blickBasis: CFrame? = nil
local blickEnde: CFrame? = nil
local ehrung = false -- im letzten Bild gehörte die Kamera der Siegerehrung
RunService:BindToRenderStep("BlechduellVor", Enum.RenderPriority.Camera.Value - 1, function()
	local c0 = workspace.CurrentCamera
	if c0 and blickBasis and c0.CFrame == blickEnde then c0.CFrame = blickBasis end -- nur zurück, wenn niemand sonst die Kamera gesetzt hat
	blickBasis = nil
	blickEnde = nil
	if c0 then ziehenAnwenden(c0) end -- vor der Roblox-Kamera: sie übernimmt die Blickrichtung und dreht von dort weiter
end)
-- Leistungstest (Besitzer-Menü): Das Modul wird erst geholt, wenn der Server ihn startet
local messen: any = nil
spieler:GetAttributeChangedSignal("Messen"):Connect(function()
	if spieler:GetAttribute("Messen") ~= nil then
		messen = require(script.Parent.Leistungstest) :: any
		messen.start(function() Netz.holen("Aktion"):FireServer("besitzer", "messen", "aus") end)
	elseif messen then
		messen.abbrechen()
		messen = nil
	end
end)
RunService:BindToRenderStep("Blechduell", Enum.RenderPriority.Camera.Value + 1, function(dt: number)
	local cam = workspace.CurrentCamera
	if not cam then return end
	Pausenbild.bild()
	if Pausenbild.steht() then dt = 1e-4 end -- alles bleibt stehen, wo es ist
	blickBasis = nil
	local c, hum, wurzel0 = Waffe.figur()
	local aktiv = imSpiel() and not Basenbild.faehrt() and not Lenkbild.an and not Fluchtbild.sitzt() -- Ein Kern fällt: Die Kamera zeigt ihn, geschossen wird nicht mehr
	local rk = Gui.stand and Gui.stand.rk
	local meine = if rk and rk.team ~= nil then rk.seiten[rk.team + 1] else nil
	Waffe.raketenBild(if rk then rk.team else nil, meine ~= nil and meine.bau[2].n > 0 and meine.bau[2].lv >= 3) -- Radar: Raketenabwehr auf Stufe 3
	if os.clock() >= hinweisAb then
		hinweisAb = os.clock() + 0.3
		Gui.rkHinweis(if aktiv then rkHinweis(wurzel0) else "")
		local spiel = aktiv and spielFrei()
		if spiel ~= Gui.spielNah then Gui.spielNutzen(spiel) end -- Handy: der Knopf NUTZEN
		if spiel and Gui.eingabe() ~= "touch" then Gui.rkHinweis(if Gui.eingabe() == "pad" then "Y: NUTZEN" else "E: NUTZEN") end
		if not Gui.stand or Gui.stand.modus ~= "rk" or Gui.stand.phase == "pause" then Waffe.raketenWeg() end
	end
	if c and hum then
		Zuschauen.lebt(c)
		if c ~= letzteFigur then
			letzteFigur = c
			totBlick = nil
			Waffe.ruhe() -- kein Rückstoß aus dem letzten Leben
			Bau.zustaende(hum) -- nicht umfallen, nicht klettern: gilt nur, wenn es der eigene Rechner einstellt
			cam.CameraType = Enum.CameraType.Custom
			cam.CameraSubject = hum
			if wurzel0 and (wurzel0.Position - HALLE).Magnitude >= 400 then blickFrei(cam, wurzel0) end
		end
		local w = Waffe.w
		if wurzel0 then sichtSetzen((wurzel0.Position - HALLE).Magnitude < 400, wurzel0) end
		local fernrohr = false
		if w then
			local art = D.WAFFEN[Waffe.wi]
			-- Zielfernrohr-Bild erst, wenn die Waffe fast oben ist (weicher Übergang); sonst Blick über das Visier mit leichtem Zoom je Waffenart
			fernrohr = Waffe.zielt and art ~= nil and (art.m == "sniper" or art.m == "jagd") and Waffe.adsT > 0.8
			local zoom = 58
			if art then
				if art.m == "sniper" then zoom = 22 elseif art.m == "jagd" then zoom = 30 elseif art.m == "lmg" or art.m == "ak" or art.m == "m4" then zoom = 52 elseif art.m == "pistol" or art.m == "deagle" or art.m == "shotgun" then zoom = 60 end
			end
			if w.zoom and not (art and (art.m == "sniper" or art.m == "jagd")) then zoom = w.zoom end -- Aufsatz Zielfernrohr
			local ziel = SICHT + Waffe.sichtPlus + (zoom - SICHT - Waffe.sichtPlus) * Waffe.adsT -- Sprint und Rutschen: etwas weiter
			local offen = ziel - cam.FieldOfView
			if math.abs(offen) > 0.02 then cam.FieldOfView += offen * (1 - math.exp(-16 * dt)) elseif offen ~= 0 then cam.FieldOfView = ziel end -- sonst schliche es sich ewig heran und änderte sich in jedem Bild
			-- Tempo: Zielen 0,6-fach, Sprint 1,3-fach, geduckt 0,55-fach, Rutschen 1,6-fach
			local jetzt = os.clock()
			local rutscht = jetzt < rutschBis
			if aktiv and zielTaste and not Waffe.laedt and not Wurf.wirft() then Waffe.zielt = true end -- nach dem Nachladen und dem Waffenwechsel zielt er weiter
			if aktiv and duckTaste then ducken = true end
			local geduckt = ducken and aktiv
			Waffe.duckt = geduckt and not rutscht
			Waffe.rutscht = rutscht and aktiv
			if padSprint then
				if hum.MoveDirection.Magnitude > 0.1 then padStill = jetzt end
				if jetzt - padStill > 0.35 then padSprint, sprint = false, false end
			end
			Waffe.sprintet = sprint
			mausSetzen(if aktiv and art ~= nil and (art.m == "sniper" or art.m == "jagd") then math.clamp(cam.FieldOfView / SICHT, 0.2, 1) else 1)
			-- Klassik: Raketenstiefel machen den Sprint schneller; Frost, Adrenalin und Lähmung meldet der Server an der Figur ("Tempo")
			local stiefel = if w.p then w.p.boots else 0
			local tempo = if rutscht then 1.6 elseif geduckt then 0.55 elseif Waffe.zielt then 0.6 elseif sprint and not Waffe.feuert then 1.3 + stiefel else 1
			local c1: any = c
			local gehen = 16.9 * w.spd * tempo * (tonumber(c1:GetAttribute("Tempo")) or 1)
			if math.abs(hum.WalkSpeed - gehen) > 0.001 then hum.WalkSpeed = gehen end
			if hum.FloorMaterial ~= Enum.Material.Air then
				if inLuft and jetzt - bodenZeit > 0.3 then Waffe.ton("landung", 1, 0.35) end
				inLuft = false
				luftSpruenge = 0
				bodenZeit = jetzt
			else
				inLuft = true
			end
			-- Geduckt sinkt die Figur ab (kleineres Ziel) und die Kamera geht tiefer
			-- Größenfaktor der Figur (Klassik-Fähigkeiten, Zombies): beim ersten Bild aus der Hüfthöhe vom Server ablesen
			local grA = c:GetAttribute("HuefteS")
			local gr: number = if type(grA) == "number" then grA else math.clamp(hum.HipHeight / HUEFTE, 0.4, 3)
			if type(grA) ~= "number" then c:SetAttribute("HuefteS", gr) end
			local ziehHuefte = (if geduckt then HUEFTE_GEDUCKT else HUEFTE) * gr
			if math.abs(hum.HipHeight - ziehHuefte) > 0.005 then hum.HipHeight += (ziehHuefte - hum.HipHeight) * math.min(1, dt * 12) end
			local tief0, tiefZiel = kameraTief, if geduckt then -0.9 else 0
			kameraTief = if math.abs(tiefZiel - kameraTief) < 0.002 then tiefZiel else kameraTief + (tiefZiel - kameraTief) * math.min(1, dt * 12)
			if kameraTief ~= tief0 or hum.CameraOffset.Y ~= kameraTief then hum.CameraOffset = Vector3.new(0, kameraTief, 0) end
			local c2: any = c
			Gui.figurZeit = os.clock()
			Gui.zustand(c2:FindFirstChild("Startschutz") ~= nil, geduckt, c2:GetAttribute("Schild") == true)
			if Gui.touch then Gui.touchStand(Waffe.zielt, geduckt) end
			Gui.ladezeit = w.reload
			Hud.ruestung(w.ruestung, w.kopf)
			Gui.munition(Waffe.ammo, w.mag, Waffe.laedt, Waffe.name(), Waffe.zusatz, art and art.m)
			Gui.streuung(math.clamp(Waffe.streuung() * 220, 2, 60) + Waffe.rueckstoss * 14) -- springt bei jedem Schuss auf und zieht sich gleich wieder zusammen
		end
		if not w then
			-- keine Waffe (Lobby): Anzeige weg, Sichtfeld zurück auf Normal
			Gui.keineWaffe()
			mausSetzen(1)
			cam.FieldOfView += ((if vonAussen then SICHT_HALLE else SICHT) - cam.FieldOfView) * math.min(1, dt * 10)
		end
		-- Fadenkreuz nur, wenn man auch schießen kann (nicht in der Lobby, nicht im Menü)
		Gui.zielen(Waffe.adsT, fernrohr and aktiv, aktiv and w ~= nil)
		Gui.leben(hum.Health, hum.MaxHealth)
		local zeiger = Gui.menuOffen or Gui.kaufOffen or vonAussen == true or Pausenbild.steht() or Basismenue.maus == true
		if UIS.MouseIconEnabled ~= zeiger then UIS.MouseIconEnabled = zeiger end
		blickBasis = cam.CFrame
		-- Durchs Fernrohr: sanftes Schwanken, damit das Bild nicht wie festgeschraubt wirkt (Ducken beruhigt)
		if fernrohr then
			local zeit = os.clock()
			local ruhig = if ducken then 0.4 else 1
			cam.CFrame *= CFrame.Angles((math.sin(zeit * 1.7) * 0.0018 + math.sin(zeit * 0.73) * 0.0009) * ruhig, (math.sin(zeit * 1.1) * 0.0022 + math.sin(zeit * 0.47) * 0.0011) * ruhig, 0)
		end
		local schussBlick = cam.CFrame -- dorthin fliegt die Kugel: mit dem Schwanken des Fernrohrs, aber ohne Rückstoß und Rütteln
		Wurf.blick = schussBlick.LookVector -- [B]
		cam.CFrame *= Waffe.kameraZusatz(dt) -- Ruck beim Schuss, Rütteln, Nicken bei der Landung (Waffe.luau)
		blickEnde = cam.CFrame
		-- Erst jetzt die Waffe: Sie hängt an der Kamera, wie sie in diesem Bild wirklich steht (das Visier bleibt so in der Bildmitte)
		Waffe.bild(dt, aktiv, not fernrohr, schussBlick)
		Gui.kreuzFern(Waffe.zuFern)
		Zielbild.fernrohr(fernrohr and aktiv, dt, schussBlick)
		Zielbild.bild(if not aktiv or not w then 0 elseif Waffe.rutscht then 1.6 elseif Waffe.sichtPlus > 3 then 1 else 0)
	else
		-- Kein Roboter (Pause, zerstört): Die Kamera kreist über der Karte
		letzteFigur = nil
		mausSetzen(1)
		if padSprint then padSprint, sprint = false, false end
		if UIS.TouchEnabled and not UIS.MouseEnabled then ducken = false end -- das neue Leben beginnt nicht geduckt
		Gui.tot()
		Waffe.bild(dt, false, false)
		Gui.zielfernrohr(false)
		Zielbild.fernrohr(false, dt, cam.CFrame)
		Zielbild.bild(0)
		UIS.MouseIconEnabled = Gui.kaufOffen or Pausenbild.steht() or not Zuschauen.filmt
		drehung += dt * 0.12
		local s = Gui.stand
		local tb = totBlick
		if tb and (os.clock() >= tb.bis or not s or s.phase ~= "spiel") then
			totBlick = nil
			tb = nil
		end
		-- Erst der Blick auf den, der einen erwischt hat; danach oder auf Wunsch sofort den anderen zusehen
		if tb and not Zuschauen.will and totKamera(cam, dt, tb) then
			Zuschauen.warten(s)
		elseif not Zuschauen.bild(cam, dt, s) then
			local breite = if s then math.max(s.mitte[1], s.mitte[2]) else 100
			local radius = breite * 0.55
			cam.CameraType = Enum.CameraType.Scriptable
			cam.FieldOfView = SICHT
			cam.CFrame = CFrame.lookAt(Vector3.new(math.cos(drehung) * radius, breite * 0.42 + 12, math.sin(drehung) * radius), Vector3.new(0, 4, 0))
		end
	end
	Mehr.bild(dt, cam, wurzel0)
	Zuschauen.film(Gui.stand)
	-- Siegerehrung am Matchende: Solange sie läuft, gilt ihre Kamera. Danach stellt der Ablauf oben sie im nächsten Bild wieder auf die eigene Figur (falls es eine gibt).
	local jetztEhrung = Sieger.bild(cam, dt)
	if jetztEhrung then Basenbild.fallAus() elseif Basenbild.kamera(cam) then jetztEhrung = true end
	if Fluchtbild.bild(dt, cam) and not jetztEhrung then -- Zombies: im Hubschrauber
		jetztEhrung = true
		Waffe.feuert = false
	end
	if messen and not jetztEhrung and messen.bild(cam, dt, Gui.stand) then -- Leistungstest: eine feste Fahrt über die Karte
		jetztEhrung = true
		Waffe.feuert = false
	end
	if jetztEhrung then Lenkbild.schluss(nil) elseif Lenkbild.kamera(cam, dt) then Waffe.feuert = false end
	if ehrung and not jetztEhrung then letzteFigur = nil end
	ehrung = jetztEhrung
	-- Öffnungsfilm einer Truhe: Ehrung und Kernfall gehen vor. Er merkt sich die Kamera selbst und gibt sie genau so zurück (Truhenfilm.zu).
	if jetztEhrung then Truhenfilm.abgeben() else Truhenfilm.bild(cam, dt) end
end)

Lenkbild.start(Gui)
Basismenue.start(Gui)
Mehr.start(Gui)
Waffe.nachSchuss = Spielereibild.schuss
Spielereibild.start()
require(script.Parent.Parcoursbild).start(Gui) -- Jump and Run in der Lobby
Netz.holen("Aktion"):FireServer("stand")
