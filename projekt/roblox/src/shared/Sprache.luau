--!strict
-- Englisch zusätzlich zu Deutsch (seit R-0.8). Alle Texte im Code sind deutsch; ist Englisch gewählt, ersetzt t() darin jede bekannte
-- deutsche Wendung – wie im Browser-Spiel (dort `tr`): längste Wendung zuerst, nur an Wortgrenzen. Die Tabelle steht in SprachDaten.luau.
local SD = require(script.Parent.SprachDaten)

local S = {}
S.sprache = "de"
S.SPRACHEN = { "de", "en" }

local index: { [number]: { string } }? = nil
local cache: { [string]: string } = {}
local cacheZahl = 0

local function bauen(): { [number]: { string } }
	local ix: { [number]: { string } } = {}
	for k in SD.EN do
		if k ~= "" then
			local b = string.byte(k)
			ix[b] = ix[b] or {}
			table.insert(ix[b], k)
		end
	end
	for _, l in ix do
		table.sort(l, function(a: string, b: string): boolean
			return if #a ~= #b then #a > #b else a < b
		end)
	end
	return ix
end

-- Zeichen, das an der Byte-Stelle i beginnt: Buchstabe? (ASCII oder lateinische Sonderbuchstaben wie ä, ß, é – nicht „–“, „·“, „…“)
local function buchstabeAb(s: string, i: number): boolean
	local b = string.byte(s, i)
	if not b then return false end
	if b < 128 then return (b >= 65 and b <= 90) or (b >= 97 and b <= 122) end
	if b >= 0xC3 and b <= 0xC9 then
		local c = string.byte(s, i + 1) or 0
		return not (b == 0xC3 and (c == 0x97 or c == 0xB7)) -- × und ÷ sind keine Buchstaben
	end
	return false
end

-- Zeichen, das an der Byte-Stelle i endet: Buchstabe oder Ziffer?
local function wortVor(s: string, i: number): boolean
	local b = string.byte(s, i)
	if not b then return false end
	if b < 128 then return (b >= 48 and b <= 57) or (b >= 65 and b <= 90) or (b >= 97 and b <= 122) end
	local a = i
	while a > 1 and b >= 0x80 and b < 0xC0 do
		a -= 1
		b = string.byte(s, a)
	end
	return buchstabeAb(s, a)
end

local endet: { [string]: boolean } = {}
local function endetMitBuchstabe(k: string): boolean
	local e = endet[k]
	if e == nil then
		local b = string.byte(k, #k)
		e = wortVor(k, #k) and not (b >= 48 and b <= 57)
		endet[k] = e
	end
	return e
end

local function hatBuchstaben(s: string): boolean
	return string.find(s, "[A-Za-z\128-\255]") ~= nil
end

-- 1.500 → 1,500 (nur Tausenderpunkte: Punkt zwischen Ziffer und genau drei Ziffern)
local function zahlen(s: string): string
	if not string.find(s, "%d%.%d%d%d") then return s end
	-- von hinten nach vorn, damit auch 10.000.000 ganz umgestellt wird
	local aus, n = s, 1
	while n > 0 do
		aus, n = string.gsub(aus, "(%d)%.(%d%d%d)%f[^%d.]", "%1,%2")
	end
	return aus
end

function S.uebersetzen(s: string): string
	if not hatBuchstaben(s) then return zahlen(s) end
	local ix = index or bauen()
	index = ix
	local teile: { string } = {}
	local i, n, roh = 1, #s, 1
	while i <= n do
		local l = ix[string.byte(s, i)]
		local treffer: string? = nil
		-- Wendungen, die mit einem Buchstaben oder einer Ziffer beginnen, gelten nur am Wortanfang (" nötig" darf direkt hinter einer Zahl stehen)
		local b = string.byte(s, i)
		if l and not (wortVor(s, i - 1) and ((b >= 48 and b <= 57) or buchstabeAb(s, i))) then
			for _, k in l do
				-- hinter einer Wendung, die mit einem Buchstaben endet, darf kein Buchstabe folgen ("Hut „" darf direkt vor einem Namen stehen)
				if string.sub(s, i, i + #k - 1) == k and not (buchstabeAb(s, i + #k) and endetMitBuchstabe(k)) then
					treffer = k
					break
				end
			end
		end
		if treffer then
			if roh < i then table.insert(teile, string.sub(s, roh, i - 1)) end
			table.insert(teile, SD.EN[treffer])
			i += #treffer
			roh = i
		else
			i += 1
		end
	end
	if roh == 1 then return zahlen(s) end
	if roh <= n then table.insert(teile, string.sub(s, roh)) end
	return zahlen(table.concat(teile))
end

-- Text in der gewählten Sprache
function S.t(s: string): string
	if S.sprache ~= "en" or s == "" then return s end
	local r = cache[s]
	if r then return r end
	r = S.uebersetzen(s)
	if cacheZahl > 4000 then
		cache = {}
		cacheZahl = 0
	end
	cache[s] = r
	cacheZahl += 1
	return r
end

function S.setzen(sprache: string)
	S.sprache = if sprache == "en" then "en" else "de"
end

-- Sprache aus der Roblox-Einstellung des Spielers ("de-de" → Deutsch, alles andere Englisch)
function S.ausGebiet(gebiet: string?): string
	return if type(gebiet) == "string" and string.sub(string.lower(gebiet), 1, 2) == "de" then "de" else "en"
end

return S
