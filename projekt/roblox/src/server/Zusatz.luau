--!strict
-- Verteiler für alles, was eine Spielart über ihren Grundablauf hinaus kann (Ereignisse, Belohnungen, Sonderrunden). Jede Spielart hat dafür ihr eigenes
-- Modul; Main, Kampf und Raketen rufen nur Zu.ruf("name", …) und wissen nicht, wer antwortet. Ein Fehler im Zusatz hält nie das Match auf.
--
-- Was ein Modul haben darf (alles freiwillig):
--   start(welt)                      einmal beim Start des Servers
--   beginn()                         Match beginnt: Karte steht, noch kein Kämpfer auf dem Feld
--   los()                            alle stehen, der Kampf läuft
--   schritt(dt)                      alle 0,1 s, solange gekämpft wird
--   ende()                           das Match ist entschieden (Siegerehrung); hier keine neuen Dinge mehr
--   weg()                            alles abräumen: vor jedem Match, nach jedem Match; muss man beliebig oft rufen können
--   dazu(k) / geht(k)                Kämpfer kommt ins Match (noch nicht aufgestellt) / verlässt es
--   aufgestellt(k)                   Figur steht mit Waffe am Startpunkt
--   werte(k, w)                      Waffenwerte vor dem Austeilen ändern (nur Lauf und Sprung – Schaden und Feuerrate bleiben)
--   treffer(ziel, betrag, von, kopf, opt) → Zahl   Schaden vor Schild und Leben ändern
--   tot(opfer, taeter, kopf, direkt) Abschuss, die Figur ist schon weg (opfer.totPos)
--   teil(k, teil, pos, betrag) → true   Kugel traf ein eigenes Teil dieses Moduls
--   knall(pos, radius, schaden, von) eine Explosion
--   botPlan(k) → Plan                { ziel=, abstand= } oder { wp=, eilig= } wie Kampf.botPlan; nil = nichts Besonderes
--   punkte(team) → Zahl              Punkte des Teams über die Abschüsse hinaus (Team-Deathmatch)
--   stand(k, sp) → Tabelle           nur für diesen Spieler, kommt als s.mehr im Stand an (jede Sekunde und bei senden())
--   wiederSek(opfer) → Sekunden      andere Wartezeit bis zum Wiederkommen (nil = wie immer); wird je Tod mehrmals gefragt, muss also gleich antworten
--   nachspiel() → Sekunden           die Zeit ist um: Verlängerung (nur Team-Deathmatch und Raketenkrieg); beim zweiten Mal nil, sonst endet es nie
--   aktion(k, was, wert)             Eingabe des Spielers: Aktion:FireServer("mehr", was, wert) – alles prüfen!
--   nachreichen(sp)                  der Spieler ist neu da: laufende Dinge noch einmal nur an ihn schicken
-- Klassik dazu:      runde(nr)       vor dem Aufstellen einer Runde · rundeAus(sieger) · angebot(k, zahl) → { ids }? · karte(nr) → Nummer?
-- Raketenkrieg dazu: rkWarum(k, nr) → Grund? · rkKaufen(k, nr) → Grund? (Nummern 30 bis 59) · rkPlus(k) → Schrott je Sekunde · rkKern(s, n, k) → Schaden
--                    rkFunk(seite) · rkEinschlag(r) · rkBotKauf(k) → true, wenn er schon gekauft hat
local os = require(game:GetService("ReplicatedStorage").Shared.Uhr).os -- die Spieluhr (steht in der Pause)
local Kampf: any = require(script.Parent.Kampf)
local Regelwerk = require(script.Parent.Rundenregeln)

local Zu = {}
Zu.MODULE = { rk = "Rkmehr", kl = "Klmehr", tdm = "Tdmmehr" } :: { [string]: string }
Zu.jetzt = nil :: any -- das Modul der laufenden Spielart
Zu.fehler = 0 -- für die Prüfungen
local alle: { [string]: any } = {}
local gewarnt = -math.huge

function Zu.ruf(name: string, ...: any): any
	local m = Zu.jetzt
	local f = m and m[name]
	if not f then return nil end
	local ok, wert = pcall(f, ...)
	if ok then return wert end
	Zu.fehler += 1
	if os.clock() - gewarnt > 10 then
		gewarnt = os.clock()
		warn("[Blechduell] Zusatz " .. name .. ":", wert)
	end
	return nil
end

-- Den großen Stand nach einer Eingabe schicken: sofort, danach höchstens alle 0,4 s (gesammelt). Wer die Taste flutet, löst sonst jedes Mal einen aus
local gesendet: { [any]: number } = setmetatable({}, { __mode = "k" }) :: any
function Zu.bald(sp: any, senden: (any) -> ())
	local jetzt = os.clock()
	local ab = gesendet[sp] or 0
	if ab > jetzt then return end -- der nächste ist schon bestellt
	local rest = ab + 0.4 - jetzt
	if rest <= 0 then
		gesendet[sp] = jetzt
		senden(sp)
		return
	end
	gesendet[sp] = jetzt + rest
	os.spaeter(rest, function()
		if sp.Parent then senden(sp) end
	end)
end

function Zu.beginn(modus: string)
	Zu.weg()
	Zu.jetzt = if Regelwerk.extras() then alle[modus] else nil
	Zu.ruf("beginn")
end
function Zu.weg()
	Zu.ruf("weg")
	Zu.jetzt = nil
end

function Zu.start(welt: any)
	for modus, name in Zu.MODULE do
		local ok, m = pcall(function() return (require :: any)(script.Parent:FindFirstChild(name)) end)
		if not ok then
			warn("[Blechduell] Zusatz " .. name .. " fehlt:", m)
			continue
		end
		alle[modus] = m
		if m.start then
			local gut, f = pcall(m.start, welt)
			if not gut then warn("[Blechduell] Zusatz " .. name .. ":", f) end
		end
	end
	Kampf.zusatz = Zu.ruf
	task.spawn(function()
		local zuletzt = os.clock()
		while true do
			task.wait(0.1)
			local jetzt = os.clock()
			local dt = math.min(0.5, jetzt - zuletzt)
			zuletzt = jetzt
			if Zu.jetzt and Kampf.laeuft and not os.steht() then Zu.ruf("schritt", dt) end
		end
	end)
end

return Zu
