--!strict
-- Parcourslauf (31.12.): prüft und misst die Läufe im Jump and Run der Lobby (Stationen: shared/Parcours.luau, Aussehen: Parcoursbau.luau).
-- Die Figur gehört ihrem Spieler; der Server schaut zehnmal in der Sekunde nach, wo sie steht, und zählt nur, was zu Fuß möglich ist:
-- Station für Station, die Kontrollpunkte in ihrer Reihenfolge, keiner schneller als im vollen Lauf. Wer Sprünge macht, die niemand springen kann, steht wieder am
-- letzten Kontrollpunkt. Wer fällt, stellt sich auf dem eigenen Rechner sofort selbst zurück (Parcoursbild.luau); bleibt das aus, tut es der Server.
-- Nichts davon läuft über eigene Nachrichten: Was der Spieler sehen soll, steht als Merkmal an ihm (PcStart, PcPunkt, PcZeit, PcBest, PcMerk).
local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local P = require(RS.Shared.Parcours)
local Netz = require(RS.Shared.Netz)
local Lobby = require(script.Parent.Lobby)
local Spielstand: any = require(script.Parent.Spielstand)

local L = {}
local V = Vector3.new
local PI_HALB = math.pi / 2

type Lauf = {
	start: number, -- Uhrzeit des Starts (nach einer Pause so verschoben, dass jetzt − start die gelaufene Zeit ist)
	ist: number, punkt: number, punktZeit: number, -- letzte Station, letzter Kontrollpunkt und wann er kam
	zeit: number, -- letzter Wechsel der Station
	letzt: Vector3, guthaben: number, -- letzter Ort und wie weit er sich inzwischen bewegt haben darf
	tief: number?, -- seit wann er unten liegt
	weg: number?, -- seit wann seine Figur fehlt
	fertig: boolean?,
}
local laeufe: { [Player]: Lauf } = {}
local gemerkt: { [Player]: { punkt: number, zeit: number } } = {} -- vom Matchstart unterbrochen: Kontrollpunkt und gelaufene Zeit
local bereit: { [Player]: number } = {} -- stand zuletzt dann auf der Startplatte
L.laeufe, L.gemerkt = laeufe, gemerkt -- (für die Prüfungen)
L.TAKT = 0.1
L.LUFT = 44 -- so viele Studs auf einmal gehen höchstens durch (zwei Sekunden Leitungspause)
L.TOR = V(34, 0, 22) -- hierhin geht es beim Abbrechen: vor das Tor

local function uhr(): number return workspace:GetServerTimeNow() end
local function wurzel(sp: Player): BasePart?
	if not Lobby.hat(sp) then return nil end
	local f = sp.Character
	return f and f.PrimaryPart
end
local function fuesse(w: BasePart): Vector3 return w.Position - Lobby.MITTE - V(0, P.WURZEL, 0) end
local function melden(sp: Player, text: string, gut: boolean) Netz.holen("Meldung"):FireClient(sp, text, gut) end

local function zeigen(sp: Player)
	local l, g = laeufe[sp], gemerkt[sp]
	local da = l and not l.fertig
	sp:SetAttribute("PcStart", if da then (l :: Lauf).start else nil)
	sp:SetAttribute("PcPunkt", if da then (l :: Lauf).punkt else nil)
	sp:SetAttribute("PcMerk", if g and not l then g.punkt else nil)
end
local function stellen(sp: Player, l: Lauf, wohin: CFrame)
	local w, f = wurzel(sp), sp.Character
	if not w or not f then return end
	f:PivotTo(CFrame.new(Lobby.MITTE) * wohin)
	w.AssemblyLinearVelocity = Vector3.zero
	l.letzt, l.guthaben, l.tief = wohin.Position - V(0, P.WURZEL, 0), L.LUFT, nil
end
local function zurueck(sp: Player, l: Lauf)
	l.ist = P.PUNKTE[l.punkt]
	stellen(sp, l, P.stand(l.punkt))
end
local function ende(sp: Player)
	laeufe[sp] = nil
	zeigen(sp)
end

-- Eine Sekunde und kürzer: ein Blick auf einen Läufer. dt = Zeit seit dem letzten Blick
local function blick(sp: Player, dt: number)
	local jetzt = uhr()
	local l = laeufe[sp]
	local w = wurzel(sp)
	if not w then
		bereit[sp] = nil
		if not l then return end
		if l.fertig then return ende(sp) end
		-- Beim Umziehen (neuer Skin) fehlt die Figur nur einen Augenblick. Bleibt sie weg, hat das Match begonnen: Kontrollpunkt und Zeit merken
		l.weg = l.weg or jetzt
		if jetzt - (l.weg :: number) > 0.4 then
			if l.punkt >= 2 then gemerkt[sp] = { punkt = l.punkt, zeit = (l.weg :: number) - l.start } end
			ende(sp)
		end
		return
	end
	local ort = fuesse(w)
	if not l or l.fertig then
		if l and not P.bei(P.STATIONEN[#P.STATIONEN], ort, 3) then ende(sp) end -- vom Ziel hinuntergesprungen
		if P.bei(P.STATIONEN[1], ort, 0) then
			bereit[sp] = jetzt
		elseif bereit[sp] and P.bei(P.STATIONEN[2], ort, 0.6) and ort.Y > 1 then
			if jetzt - bereit[sp] < 6 then
				laeufe[sp] = { start = bereit[sp], ist = 2, punkt = 1, punktZeit = bereit[sp], zeit = jetzt, letzt = ort, guthaben = L.LUFT }
				gemerkt[sp] = nil
				zeigen(sp)
			end
			bereit[sp] = nil
		end
		return
	end
	if l.weg then -- umgezogen: Der Ort zählt neu
		l.weg, l.letzt = nil, ort
	end
	-- Wie weit kam er seit dem letzten Blick? Zurück zum Kontrollpunkt darf er immer
	local s0 = P.STATIONEN[P.PUNKTE[l.punkt]]
	local weit = V(ort.X - l.letzt.X, 0, ort.Z - l.letzt.Z).Magnitude
	l.letzt = ort
	l.guthaben = math.min(L.LUFT, l.guthaben + (P.TEMPO * 1.3 + 9) * dt) - weit
	if weit > 6 and P.bei(s0, ort, 2) then
		l.guthaben, l.ist = L.LUFT, s0.nr
	elseif l.guthaben < 0 then
		return zurueck(sp, l)
	end
	if l.punkt == 1 and P.bei(P.STATIONEN[1], ort, 0) then -- wieder am Start: Die Zeit beginnt neu
		bereit[sp] = jetzt
		return ende(sp)
	end
	if P.gefallen(l.ist, ort.Y) or (l.punkt == 1 and ort.Y < 0.6) then
		l.tief = l.tief or jetzt
		if jetzt - (l.tief :: number) > 1.5 then
			if l.punkt == 1 then return ende(sp) end -- im ersten Abschnitt steht man schon am Boden: Der Lauf ist einfach vorbei
			zurueck(sp, l)
		end
		return
	end
	l.tief = nil
	local neu = P.weiter(l.ist, l.punkt, ort, math.min(L.LUFT, P.TEMPO * 1.5 * (jetzt - l.zeit) + 12))
	if neu ~= l.ist then l.ist, l.zeit = neu, jetzt end
	if l.ist ~= P.PUNKTE[l.punkt + 1] then return end
	if jetzt - l.punktZeit < P.MIN[l.punkt] then return zurueck(sp, l) end -- so schnell läuft niemand
	l.punkt += 1
	l.punktZeit = jetzt
	if jetzt - l.start > P.HOECHST then
		ende(sp)
		return
	end
	if l.punkt < P.ENDE then return zeigen(sp) end
	-- Im Ziel
	local ms = math.floor((jetzt - l.start) * 1000)
	l.fertig = true
	zeigen(sp)
	sp:SetAttribute("PcZeit", ms)
	local e = Spielstand.parcours(sp, ms)
	if e then
		sp:SetAttribute("PcBest", if e.vor > 0 then math.min(e.vor, ms) else ms)
		melden(sp, "Geschafft in " .. P.zeit(ms) .. (if e.coins > 0 then "  (+" .. e.coins .. " Coins)" else ""), true)
		if e.best and e.vor > 0 then melden(sp, "Neue Bestzeit im Parcours!", true) end
	end
end

-- Knöpfe des Spielers: „ab“ = abbrechen bzw. vom Ziel zurück zum Eingang, „weiter“ = nach einem Match dort weiter, wo es unterbrach, „weg“ = darauf verzichten,
-- „punkt“ = zurück zum letzten Kontrollpunkt (stellt sich der Rechner des Spielers selbst hin, hier nur zur Sicherheit)
function L.wunsch(sp: Player, was: any)
	local l, g = laeufe[sp], gemerkt[sp]
	if was == "ab" and l then
		stellen(sp, l, CFrame.new(L.TOR + V(0, P.WURZEL + 0.15, 0)) * CFrame.Angles(0, -PI_HALB, 0))
		ende(sp)
	elseif was == "punkt" and l and not l.fertig then
		zurueck(sp, l)
	elseif was == "weg" then
		gemerkt[sp] = nil
		zeigen(sp)
	elseif was == "weiter" and g and not l and wurzel(sp) then
		local jetzt = uhr()
		gemerkt[sp] = nil
		local neu: Lauf = { start = jetzt - g.zeit, ist = P.PUNKTE[g.punkt], punkt = g.punkt, punktZeit = jetzt, zeit = jetzt, letzt = Vector3.zero, guthaben = L.LUFT }
		laeufe[sp] = neu
		zurueck(sp, neu)
		zeigen(sp)
	end
end

function L.takt(dt: number)
	for _, sp in Players:GetPlayers() do
		local p = Spielstand.von(sp)
		local b = if p and p.pc.b > 0 then p.pc.b else nil
		if sp:GetAttribute("PcBest") ~= b then sp:SetAttribute("PcBest", b) end
		blick(sp, dt)
	end
end
function L.start()
	Players.PlayerRemoving:Connect(function(sp: Player)
		laeufe[sp], gemerkt[sp], bereit[sp] = nil, nil, nil
	end)
	local seit = 0
	RunService.Heartbeat:Connect(function(dt: number)
		seit += dt
		if seit < L.TAKT then return end
		local d = seit
		seit = 0
		L.takt(d)
	end)
end

return L
