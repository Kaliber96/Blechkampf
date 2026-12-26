--!strict
-- Verkauf gegen Robux, Teil des Servers: Welche Pässe aus Verkauf.luau gehören diesem Spieler? Die anderen Teile des Servers fragen nur
-- Kauf.hat(spieler, teil), zum Beispiel Kauf.hat(sp, "hut_lampe"). Mehrfach kaufbare Produkte (Feuerwerk) nimmt Kaufbeleg.luau an.
-- Ist kein Artikel eingeschaltet, fragt hier niemand etwas.
--
-- Regeln:
--   * Nur die eigene Frage an Roblox zählt, und davon nur „Owned“ (gekauft). Das Signal „gekauft“ kommt auch bei einer Gratis-Probe.
--   * Nichts davon steht im Spielstand. Die letzte Antwort gilt nur, solange der Spieler auf diesem Server ist; vor jeder Auszahlung wird neu gefragt.
--   * Keine Antwort ist nicht dasselbe wie „nein“: Dann bleibt es bei der letzten Antwort, und es wird von selbst wieder gefragt.
--   * Je Spieler läuft höchstens eine Frage zugleich; Käufe drängeln sich vor, aber nie länger als K.VORTRITT Sekunden. Hat Roblox eben erst nicht
--     geantwortet, warten die übrigen Fragen. Das Signal „gekauft“ zählt nur begrenzt oft: Fluten hilft niemandem.
--   * Verkauft wird nur, was noch fehlt: Hat jemand alle Teile eines Artikels schon über andere Pässe, geht kein Kauffenster auf.
--   * Nach einer Rückgabe zeigt Roblox „nicht gekauft“: Wer etwas hat, wird alle zehn Minuten neu gefragt, und die Teile fallen dann weg.
local MarketplaceService = game:GetService("MarketplaceService")
local PolicyService = game:GetService("PolicyService")
local RS = game:GetService("ReplicatedStorage")
local Verkauf = require(RS.Shared.Verkauf)
local Netz = require(RS.Shared.Netz)

local K = {}
K.FRISCH = 5 -- so lange gilt eine Antwort für „Alles abholen“ und mehrere Tipps hintereinander (Sekunden)
K.FRIST = 20 -- antwortet Roblox so lange nicht, gilt die Frage als gescheitert
K.WIEDER = { 5, 15, 30, 60 } -- nach einem Fehler neu fragen (danach immer der letzte Wert)
K.NACHKAUF = { 1, 3, 6, 15, 30, 60 } -- nach dem Signal „gekauft“, solange Roblox den Kauf noch nicht zeigt
K.AUSZEIT = 2 -- so lange nach einem Fehler werden die Fragen nach anderen Artikeln gar nicht erst gestellt
K.STAFFEL = 2.5 -- die Wiederholungen der einzelnen Artikel liegen so weit auseinander: Eine falsche Nummer hält die anderen nicht auf
K.RUNDGANG = 60 -- so oft wird je Spieler höchstens ein gekaufter Pass nachgeprüft …
K.RUECKGABE = 600 -- … und jeder Pass höchstens so oft
K.VORTRITT = 15 -- so lange lässt eine gewöhnliche Frage den eiligen den Vortritt
K.SIGNAL, K.SIGNALE = 1, 12 -- Signal „gekauft“: je Pass höchstens eine Frage in so vielen Sekunden, je Spieler höchstens so viele in der Minute

K.AUSFALL = "Roblox ist gerade nicht erreichbar. Es geht nichts verloren, versuch es gleich noch einmal."

type Eintrag = {
	id: string, nummer: number, platz: number,
	gehoert: boolean?, probe: boolean, um: number, -- letzte Antwort und wann sie kam
	laeuft: boolean, steht: boolean, nochmal: boolean, warten: { (boolean) -> () }, fehler: number, fehlerUm: number, uhr: number,
	kauf: number?, -- seit dem Signal „gekauft“ so oft nachgefragt
	neu: string?, -- was dem Spieler gleich zu sagen ist: "gekauft", "zurueck" oder "probe"
	wunsch: number, -- vorher zählt kein weiterer Tipp auf „Kaufen“
	signal: number, -- wann das letzte Signal „gekauft“ gezählt hat
}
type Lage = {
	art: { [string]: Eintrag }, -- je eingeschaltetem Pass
	gesperrt: boolean?, richtFehler: number, -- bezahlter Zufall gesperrt (nil = noch unbekannt); braucht nur „Pass+ für immer“
	belegt: boolean, -- gerade läuft eine Frage
	ausId: string, ausUm: number, -- zuletzt gescheitert
	offen: number, anders: boolean, -- so viele Artikel werden gerade erfragt; es hat sich etwas geändert, was das Menü zeigen muss
	schauUm: number,
	signalAb: number, signale: number, -- gezählte Signale „gekauft“ in dieser Minute
}
local lage: { [Player]: Lage } = {}

-- Spielstand.luau hängt sich hier ein: Es gibt eine neue Antwort. neu = "gekauft", "probe", "zurueck" oder nichts; id = um welchen Artikel es
-- geht (nil = mehrere zusammen)
K.geklaert = nil :: ((sp: Player, neu: string?, id: string?) -> ())?
-- Darf gerade ein Kauffenster aufgehen? Main.server.luau sagt hier nein, solange jemand kämpft oder gerade ausgeschieden ist
K.darf = nil :: ((sp: Player) -> boolean)?

local function eintrag(sp: Player, id: string?): (Lage?, Eintrag?)
	local l = lage[sp]
	return l, if l then l.art[id or "passplus"] else nil
end

-- Etwas fragen, das warten lässt; nach K.FRIST Sekunden ohne Antwort gilt es als gescheitert
local function fragen(f: () -> any): (boolean, any)
	local fertig, ok, erg = false, false, nil :: any
	task.spawn(function()
		local o, e = pcall(f)
		ok, erg, fertig = o, e, true
	end)
	local bis = os.clock() + K.FRIST
	while not fertig and os.clock() < bis do task.wait(0.05) end
	return fertig and ok, erg
end

local function melden(sp: Player, neu: string?, id: string?)
	local f = K.geklaert
	if not f then return end
	local ok, was = pcall(f, sp, neu, id)
	if not ok then warn("[Blechduell] Kauf: Auszahlung fehlgeschlagen:", was) end
end
-- „Pass+“ meldet jede Antwort (daran hängen Auszahlungen), die Teile aus dem Laden nur Änderungen, und die gesammelt: Beim Betreten kommen zehn
-- Antworten hintereinander, das Menü braucht davon ein einziges neues Profil
local function bescheid(sp: Player, l: Lage, e: Eintrag, anders: boolean)
	local neu = e.neu
	e.neu = nil
	if e.id == "passplus" or neu then
		melden(sp, neu, e.id)
	elseif anders then
		l.anders = true
	end
end

-- Käufe und alles, worauf gerade jemand wartet, kommen zuerst dran
local function eilig(e: Eintrag): boolean
	return e.kauf ~= nil or #e.warten > 0
end
local function andererEilig(l: Lage, e: Eintrag): boolean
	for _, x in l.art do
		if x ~= e and x.steht and eilig(x) then return true end
	end
	return false
end
-- Eine Frage an Roblox: die Antwort (nil = keine) und wer auf genau diese Frage gewartet hat
local function besitz(sp: Player, l: Lage, e: Eintrag): (any, { (boolean) -> () })
	e.steht = true
	local ab = os.clock()
	while l.belegt or (not eilig(e) and andererEilig(l, e) and os.clock() - ab < K.VORTRITT) do
		task.wait(0.05)
		if lage[sp] ~= l then return nil, {} end
	end
	e.steht = false
	local warten, dringend = e.warten, eilig(e)
	e.warten, e.nochmal = {}, false -- wer ab jetzt dazukommt, will eine neuere Antwort
	if not dringend and l.ausId ~= e.id and os.clock() - l.ausUm < K.AUSZEIT then return nil, warten end
	l.belegt = true
	local ok, erg = fragen(function(): any return MarketplaceService:GetPassOwnershipAsync(sp, e.nummer) end)
	l.belegt = false
	if ok and type(erg) == "table" and type(erg.Owned) == "boolean" then return erg, warten end
	l.ausId, l.ausUm = e.id, os.clock()
	return nil, warten
end

-- Besitz neu erfragen. weiter(ok) wird gerufen, sobald eine Antwort da ist, die nach diesem Aufruf angefragt wurde. id: ohne = „Pass+“
function K.pruefen(sp: Player, weiter: ((boolean) -> ())?, id: string?)
	local l0, e0 = eintrag(sp, id)
	if not l0 or not e0 then
		if weiter then weiter(false) end
		return
	end
	local l, e = l0 :: Lage, e0 :: Eintrag
	if weiter then table.insert(e.warten, weiter) end
	if e.laeuft then
		e.nochmal = true
		return
	end
	e.laeuft = true
	e.uhr += 1 -- ein wartender Wecker ist damit überholt
	l.offen += 1
	task.spawn(function()
		repeat
			local erg, warten = besitz(sp, l, e)
			if lage[sp] ~= l then return end -- inzwischen gegangen
			if erg then
				local vorher, warProbe = e.gehoert, e.probe
				e.gehoert, e.probe, e.um, e.fehler = erg.Owned, not erg.Owned and erg.Active == true, os.clock(), 0
				if erg.Owned then
					if e.kauf then e.neu = "gekauft" end
					e.kauf = nil
				else
					if e.probe and not warProbe and e.kauf then e.neu = "probe" end
					if vorher == true and e.id ~= "passplus" then e.neu = "zurueck" end
				end
				-- (e.kauf == 0: eben erst bezahlt, Roblox zeigt es noch nicht. Aus dem Kaufknopf wird sofort „wird geprüft“)
				bescheid(sp, l, e, vorher ~= e.gehoert or warProbe ~= e.probe or e.kauf == 0)
			else
				e.fehler += 1
				e.fehlerUm = os.clock()
				if e.fehler == 2 then bescheid(sp, l, e, e.gehoert == nil) end -- die Seite zeigt jetzt „gerade nicht erreichbar“
			end
			for _, f in warten do task.spawn(f, erg ~= nil) end
		until not e.nochmal
		e.laeuft = false
		-- Wann wird von selbst wieder gefragt?
		local warte: number? = nil
		if e.kauf then
			local n = e.kauf + 1
			warte = K.NACHKAUF[n]
			e.kauf = if warte then n else nil
			if not warte then bescheid(sp, l, e, true) end
		end
		if e.fehler > 0 then warte = K.WIEDER[math.min(e.fehler, #K.WIEDER)] + (if e.kauf then 0 else e.platz * K.STAFFEL) end
		if warte then
			local uhr = e.uhr
			task.delay(warte, function()
				if lage[sp] == l and e.uhr == uhr then K.pruefen(sp, nil, e.id) end
			end)
		end
		l.offen -= 1
		if l.offen == 0 and l.anders then
			l.anders = false
			melden(sp)
		end
	end)
end

-- Richtlinie von Roblox: Sie ändert sich im Lauf eines Besuchs nicht, darum genügt eine Antwort
local function richtlinie(sp: Player, l: Lage)
	while lage[sp] == l and l.gesperrt == nil do
		local ok, erg = fragen(function(): any return PolicyService:GetPolicyInfoForPlayerAsync(sp) end)
		if lage[sp] ~= l then return end
		if ok and type(erg) == "table" and type(erg.ArePaidRandomItemsRestricted) == "boolean" then
			l.gesperrt = erg.ArePaidRandomItemsRestricted
			melden(sp, nil, "passplus")
			return
		end
		l.richtFehler += 1
		if l.richtFehler == 2 then melden(sp, nil, "passplus") end
		task.wait(K.WIEDER[math.min(l.richtFehler, #K.WIEDER)])
	end
end

-- Der Spieler ist da (sein Spielstand auch): jeden eingeschalteten Pass einmal erfragen
function K.da(sp: Player)
	if not Verkauf.verkauft() or lage[sp] or not sp.Parent then return end
	local l: Lage = { art = {}, gesperrt = nil, richtFehler = 0, belegt = false, ausId = "", ausUm = -1e9, offen = 0, anders = false, schauUm = -1e9, signalAb = -1e9, signale = 0 }
	lage[sp] = l
	local platz = 0
	for _, a in Verkauf.ARTIKEL do
		if not Verkauf.an(a.id) or (a.art ~= "pass" and a.art ~= "produkt") then continue end
		-- (Produkte stehen nur wegen der Sperre gegen Doppeltipps hier, nach ihrem Besitz fragt niemand)
		l.art[a.id] = { id = a.id, nummer = a.nummer, platz = if a.id == "passplus" then 0 else platz, gehoert = nil, probe = false, um = -1e9, laeuft = false, steht = false, nochmal = false, warten = {}, fehler = 0, fehlerUm = -1e9, uhr = 0, kauf = nil, neu = nil, wunsch = -1e9, signal = -1e9 }
		platz += 1
	end
	if Verkauf.an() then
		task.spawn(richtlinie, sp, l)
		K.pruefen(sp)
	end
	for _, a in Verkauf.ARTIKEL do
		if a.art == "pass" and a.id ~= "passplus" and l.art[a.id] then K.pruefen(sp, nil, a.id) end
	end
end
function K.weg(sp: Player)
	lage[sp] = nil
end

-- Gehört ihm dieses Teil (Kennung aus Kaufteile.luau)? Über den einzelnen Pass oder über einen Satz. Gilt, solange Roblox nichts anderes sagt
function K.hat(sp: Player, teil: string): boolean
	local l = lage[sp]
	if not l then return false end
	for id, e in l.art do
		local a = Verkauf.artikel(id)
		if e.gehoert == true and a and table.find(a.teile, teil) then return true end
	end
	return false
end
-- Steht fest, dass es ihm nicht gehört? (nach jedem Pass mit diesem Teil gefragt und jedes Mal „nein“)
function K.sicherNicht(sp: Player, teil: string): boolean
	local l = lage[sp]
	local gefragt = false
	for _, a in Verkauf.ARTIKEL do
		if not table.find(a.teile, teil) then continue end
		local e = l and l.art[a.id]
		if not e or e.gehoert ~= false or e.kauf then return false end
		gefragt = true
	end
	return gefragt
end

-- Letzte Antwort: true, false oder nil (noch keine). id: ohne = „Pass+“
function K.gehoert(sp: Player, id: string?): boolean?
	local _, e = eintrag(sp, id)
	return if e then e.gehoert else nil
end
-- Das Signal „gekauft“ ist da, aber Roblox zeigt den Kauf noch nicht
function K.wartet(sp: Player, id: string?): boolean
	local _, e = eintrag(sp, id)
	return e ~= nil and e.kauf ~= nil and not e.probe
end
function K.gesperrt(sp: Player): boolean?
	local l = lage[sp]
	return if l then l.gesperrt else nil
end
function K.frisch(sp: Player, sek: number?, id: string?): boolean
	local _, e = eintrag(sp, id)
	return e ~= nil and os.clock() - e.um < (sek or K.FRISCH)
end

-- weiter(ok) mit einer frischen Antwort; ok = false: Roblox antwortet gerade nicht. Ist die letzte Antwort frisch, geht es sofort weiter
function K.fuer(sp: Player, weiter: (boolean) -> (), id: string?)
	local _, e = eintrag(sp, id)
	if not e then return weiter(false) end
	if not e.laeuft then
		if K.frisch(sp, nil, id) then return weiter(true) end
		if os.clock() - e.fehlerUm < 2 then return weiter(false) end
	end
	K.pruefen(sp, weiter, id)
end

-- Neu fragen, wenn die letzte Antwort älter als sek ist (Pass-Seite geöffnet, Saisonwechsel). Läuft schon eine Frage oder ein Wecker, bleibt es dabei
function K.auffrischen(sp: Player, sek: number, id: string?)
	local _, e = eintrag(sp, id)
	if e and not e.laeuft and e.fehler == 0 and not K.frisch(sp, sek, id) then K.pruefen(sp, nil, id) end
end
-- Laden geöffnet: alles neu erfragen, was ihm bisher nicht gehört (Kauf auf der Webseite). Höchstens einmal in K.RUNDGANG Sekunden
function K.ladenSchau(sp: Player)
	local l = lage[sp]
	if not l or os.clock() - l.schauUm < K.RUNDGANG then return end
	l.schauUm = os.clock()
	for _, a in Verkauf.ARTIKEL do
		local e = l.art[a.id]
		if e and a.art == "pass" and a.id ~= "passplus" and e.gehoert ~= true then K.auffrischen(sp, 30, a.id) end
	end
end

-- Hat er alle Teile dieses Artikels schon, egal über welche Pässe? "da" = ja, "bald" = ja, sobald Roblox einen eben bezahlten Kauf zeigt
local function alleTeile(l: Lage, a: Verkauf.Artikel): string?
	if #a.teile == 0 then return nil end
	local bald = false
	for _, t in a.teile do
		local da, kommt = false, false
		for id, e in l.art do
			local x = Verkauf.artikel(id)
			if x and table.find(x.teile, t) then
				if e.gehoert == true then da = true elseif e.kauf and not e.probe then kommt = true end
			end
		end
		if not da and not kommt then return nil end
		bald = bald or not da
	end
	return if bald then "bald" else "da"
end
-- Andere Pässe, in denen eines dieser Teile auch steckt
local function verwandte(l: Lage, a: Verkauf.Artikel): { Eintrag }
	local r = {}
	for id, e in l.art do
		local x = Verkauf.artikel(id)
		if id == a.id or not x then continue end
		for _, t in a.teile do
			if table.find(x.teile, t) then
				table.insert(r, e)
				break
			end
		end
	end
	return r
end

-- Zustand für die Karte: "gehoert", "prueft", "aus" (Roblox antwortet nicht), "gesperrt" (nur Pass+), "kaufen"; nil = Verkauf aus
function K.stand(sp: Player, id: string?): any
	if not Verkauf.an(id) then return nil end
	local plus = id == nil or id == "passplus"
	local l, e = eintrag(sp, id)
	if not l or not e then return { s = "prueft" } end
	if e.gehoert == true then return { s = "gehoert" } end
	if e.kauf and not e.probe then return { s = "prueft" } end
	local alle = if plus then nil else alleTeile(l, Verkauf.artikel(id) :: Verkauf.Artikel)
	if alle then return { s = if alle == "da" then "gehoert" else "prueft" } end
	if plus and l.gesperrt == true then return { s = "gesperrt" } end
	if e.gehoert == nil then return { s = if e.fehler >= 2 then "aus" else "prueft" } end
	if plus and l.gesperrt == nil then return { s = if l.richtFehler >= 2 then "aus" else "prueft" } end
	return { s = "kaufen", probe = if e.probe then true else nil }
end

-- Der Spieler möchte kaufen. Erst prüfen (Richtlinie, gehört er ihm schon?), dann darf sein Rechner das Fenster von Roblox öffnen
function K.wunsch(sp: Player, sagen: (string, boolean) -> (), id0: string?)
	local id = id0 or "passplus"
	local plus = id == "passplus"
	local l, e = eintrag(sp, id)
	if not l or not e or not Verkauf.an(id) or os.clock() < e.wunsch then return end
	if not Verkauf.angeboten(id) then return sagen("Das wird gerade nicht verkauft.", false) end
	local function kampf(): boolean
		local darf = K.darf
		return not plus and darf ~= nil and not darf(sp)
	end
	if kampf() then return end -- der Knopf ist im Kampf gar nicht da: Wer trotzdem fragt, bekommt keine Antwort
	e.wunsch = math.huge -- solange die Frage läuft, zählt kein weiterer Tipp
	local a = Verkauf.artikel(id) :: Verkauf.Artikel
	local andere = if plus then {} else verwandte(l, a)
	local function weiter(ok: boolean)
		if lage[sp] ~= l then return end
		e.wunsch = os.clock() + 2
		local alle = if plus then nil else alleTeile(l, a)
		-- Weiß der Server von einem verwandten Pass noch gar nichts, könnte er die Teile schon haben: lieber kein Fenster. Antwortet Roblox nur bei
		-- diesem einen nie (falsche Nummer in Verkauf.luau), hält er die anderen nicht auf
		local offen = false
		for _, x in andere do
			if x.gehoert == nil and x.fehler < 2 then offen = true end
		end
		if (ok and e.gehoert) or alle == "da" then
			sagen(if plus then "Pass+ gehört dir schon für immer." else "Das gehört dir schon.", true)
		elseif alle == "bald" then
			sagen("Wird gerade geprüft …", false)
		elseif not ok or offen or (plus and l.gesperrt == nil) then
			sagen(K.AUSFALL, false)
		elseif plus and l.gesperrt then
			sagen("Für dein Konto nicht verfügbar. Mit Coins oder Juwelen geht es weiter für eine Saison.", false)
		elseif not kampf() then
			Netz.holen("Effekt"):FireClient(sp, "kauf", { id = id })
		end
	end
	-- Erst die Pässe mit denselben Teilen, wenn die letzte Antwort fehlt oder älter als eine Minute ist, zuletzt dieser selbst
	local nr = 0
	local function naechster(_: boolean?)
		if lage[sp] ~= l then return end
		nr += 1
		local x = andere[nr]
		if not x then return K.fuer(sp, weiter, id) end
		if x.gehoert == true or K.frisch(sp, 60, x.id) then return naechster() end
		K.fuer(sp, naechster, x.id)
	end
	naechster()
end
-- Dasselbe für ein mehrfach kaufbares Produkt: Hier gibt es keinen Besitz zu prüfen (ob noch Platz im Vorrat ist, weiß Ladenstand.luau)
function K.wunschProdukt(sp: Player, id: string)
	local _, e = eintrag(sp, id)
	local darf = K.darf
	if not e or not Verkauf.angeboten(id) or os.clock() < e.wunsch or (darf and not darf(sp)) then return end
	e.wunsch = os.clock() + 2
	Netz.holen("Effekt"):FireClient(sp, "kauf", { id = id })
end

function K.start()
	for _, t in Verkauf.fehler do warn("[Blechduell] Verkauf.luau:", t) end
	if not Verkauf.verkauft() then return end
	-- Kommt nach jedem Kauf aus dem Spiel heraus, auch mitten im Match (Roblox' eigener Laden im Spielmenü)
	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(sp: any, nummer: any, gekauft: any)
		if gekauft ~= true then return end
		local id = Verkauf.vonNummer("pass", nummer)
		local _, e = eintrag(sp, id)
		local l = lage[sp]
		if not id or not e or not l then return end -- fremder Pass, oder der Spielstand lädt noch: Danach wird ohnehin gefragt
		-- Ein gefälschtes Signal verschenkt nichts, darf aber auch nicht Hunderte Fragen auslösen. Ein echtes geht dabei nicht verloren: Die
		-- Wiederholungen aus K.NACHKAUF laufen weiter
		local jetzt = os.clock()
		if jetzt - e.signal < K.SIGNAL and (e.kauf or e.laeuft or e.gehoert) then return end
		if jetzt - l.signalAb >= 60 then l.signalAb, l.signale = jetzt, 0 end
		if l.signale >= K.SIGNALE then return end
		l.signale += 1
		e.signal = jetzt
		e.kauf = 0
		K.pruefen(sp, nil, id)
	end)
	if not Verkauf.laden() then return end
	-- Rückgaben: je Runde und Spieler der eine gekaufte Pass, dessen Antwort am ältesten ist
	task.spawn(function()
		while true do
			task.wait(K.RUNDGANG)
			for sp, l in table.clone(lage) do
				local alt: Eintrag? = nil
				for _, e in l.art do
					if e.id ~= "passplus" and e.gehoert == true and not e.laeuft and e.fehler == 0 and os.clock() - e.um >= K.RUECKGABE and (not alt or e.um < (alt :: Eintrag).um) then alt = e end
				end
				if alt then K.pruefen(sp, nil, alt.id) end
			end
		end
	end)
end

return K
