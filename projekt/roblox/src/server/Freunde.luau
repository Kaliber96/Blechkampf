--!strict
-- Kleiner Dank für Matches mit Roblox-Freunden auf demselben Server: ein paar Pass-Punkte, nur dreimal am Tag.
-- Mit Absicht wenig und mit fester Grenze: Es soll Spaß machen, zusammen zu spielen, und sich nicht lohnen, dafür Freunde zu sammeln.
-- Es gibt keine Coins, keine XP und keine Kiste dafür. Ob zwei befreundet sind, sagt Roblox (IsFriendsWithAsync); antwortet es nicht, gibt es nichts.
-- Niemand erfährt, WER befreundet ist: Im Profil steht nur eine Zahl.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local R: any = require(RS.Shared.Regeln)

local B = {}
B.PUNKTE = 60 -- Pass-Punkte je Match (eine Stufe hat 1.000)
B.AM_TAG = 3
B.NEU_FRAGEN = 600 -- „nicht befreundet“ gilt so viele Sekunden: Vielleicht freunden sich zwei gerade an
B.MIN_SEK = R.MIN_SEK -- so lange muss auch der Freund mitgespielt haben

local paare: { [string]: { ja: boolean, um: number } } = {}
local function paar(a: Player, b: Player): string
	local x, y = a.UserId, b.UserId
	return string.format("%.0f/%.0f", math.min(x, y), math.max(x, y))
end
local fragt, nochmal = false, false
-- Alle Paare auf dem Server, von denen man es noch nicht (oder nicht mehr sicher) weiß, der Reihe nach fragen. Wartet nie.
-- fertig(): etwas Neues bekannt
function B.nachsehen(fertig: (() -> ())?)
	if fragt then
		nochmal = true -- inzwischen kam jemand dazu: gleich danach noch einmal
		return
	end
	fragt = true
	task.spawn(function()
		local neu = false
		local l = Players:GetPlayers()
		for i, a in l do
			for j = i + 1, #l do
				local b = l[j]
				local k = paar(a, b)
				local w = paare[k]
				if w and (w.ja or os.clock() - w.um < B.NEU_FRAGEN) or not a.Parent or not b.Parent then continue end
				local ok, ja = pcall(function(): boolean return (a :: any):IsFriendsWithAsync(b.UserId) end)
				if ok and a.Parent and b.Parent then
					paare[k] = { ja = ja == true, um = os.clock() }
					neu = neu or ja == true
				end
			end
		end
		fragt = false
		if neu and fertig then fertig() end
		if nochmal then
			nochmal = false
			B.nachsehen(fertig)
		end
	end)
end
-- Der Spieler ist gegangen: Seine Paare vergessen
function B.weg(sp: Player)
	local id = string.format("%.0f", sp.UserId)
	for k in paare do
		local a, b = string.match(k, "^(.-)/(.+)$")
		if a == id or b == id then paare[k] = nil end
	end
end
-- Wie viele Freunde von sp sind unter diesen Spielern? (nur was schon bekannt ist)
function B.zahl(sp: Player, andere: { Player }): number
	local n = 0
	for _, a in andere do
		if a ~= sp then
			local w = paare[paar(sp, a)]
			if w and w.ja then n += 1 end
		end
	end
	return n
end

-- ---------- Spielstand: p.fr = { d = Tag, n = so oft heute } ----------
local function heute(p: any): number
	return if p.fr and p.fr.d == R.tagNr(os.time()) then p.fr.n else 0
end
function B.flicken(p: any)
	if p.fr == nil then return end
	local f = p.fr
	if type(f) ~= "table" or type(f.d) ~= "number" or type(f.n) ~= "number" or f.n ~= f.n or f.n < 0 or f.d ~= f.d then p.fr = nil end
end
-- Am Ende eines gewerteten Matches: freunde = so viele Freunde haben es auch gespielt. Zurück: Pass-Punkte und die Zeile für die Tafel
function B.lohn(p: any, freunde: any, zaehlt: boolean): (number, string?)
	if not zaehlt or type(freunde) ~= "number" or freunde < 1 then return 0, nil end
	local n = heute(p) + 1
	if n > B.AM_TAG then return 0, nil end
	p.fr = { d = R.tagNr(os.time()), n = n }
	return B.PUNKTE, "Mit Freunden gespielt (" .. n .. " von " .. B.AM_TAG .. " heute)  (+" .. B.PUNKTE .. " Pass-Punkte)"
end
function B.profil(sp: Player, p: any): any
	return { da = B.zahl(sp, Players:GetPlayers()), heute = heute(p), max = B.AM_TAG, punkte = B.PUNKTE }
end

return B
