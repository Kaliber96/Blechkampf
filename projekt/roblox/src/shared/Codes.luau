--!strict
-- Verteilbare Codes: was es zur Auswahl gibt und wie ein Wort aussehen darf. Für alle gleich, kein Zufall, keine Kisten.
-- Hier steht nie ein echter Code: Der Quelltext ist öffentlich. Der Besitzer legt Codes im Besitzer-Menü an, sie liegen nur im Speicher
-- bei Roblox (src/server/Codelager.luau). Das hier sind nur die Bausteine dafür.
-- Der Daily-Code (Regeln.luau) ist etwas anderes: Er steht offen im Menü, gilt einen Tag und kommt von selbst. Beide gehen in dasselbe Feld.
local R: any = require(script.Parent.Regeln)
local F: any = require(script.Parent.Fortschritt)
local MD: any = require(script.Parent.ModellDaten)
local Zier: any = require(script.Parent.Zier)

-- r = Belohnung wie überall im Spiel: { k = "c", v = Coins } oder { k = "i", t = Sorte ("h" Hut, "a" Aura, "f" Schussfarbe), i = Nummer }
export type Lohn = { id: string, r: any }
local C = {}

-- Belohnungen zur Auswahl. id steht im Speicher: nie ändern, Neues hinten anhängen
C.LOHN = {
	{ id = "c500", r = { k = "c", v = 500 } },
	{ id = "c1000", r = { k = "c", v = 1000 } },
	{ id = "c2000", r = { k = "c", v = 2000 } },
	{ id = "blau", r = { k = "i", t = "f", i = 2 } }, -- Himmelblau
	{ id = "kaugummi", r = { k = "i", t = "f", i = 6 } },
	{ id = "party", r = { k = "i", t = "h", i = 8 } }, -- Partyhut
	{ id = "konfetti", r = { k = "i", t = "a", i = 6 } },
	{ id = "schnee", r = { k = "i", t = "a", i = 7 } }, -- Schneegestöber
} :: { Lohn }
C.FRISTEN = { 1, 3, 7, 14, 30 } -- Tage; der letzte Tag gilt noch ganz (bis 24 Uhr Weltzeit)
C.MENGEN = { 100, 1000, 10000, 100000 } -- höchstens so viele Einlösungen
C.KURZ, C.LANG = 4, 20 -- Länge eines Worts

function C.lohn(id: any): Lohn?
	for _, x in C.LOHN do
		if x.id == id then return x end
	end
	return nil
end
-- Was ein Teil in Coins wert ist: So viel gibt es, wenn man es schon hat
function C.wert(r: any): number
	if r.k == "c" then return r.v end
	if r.t == "h" then return MD.HUT_PREIS[r.i] or 0 end
	local z = Zier.stueck(F.ZIER_SORTE[r.t], r.i)
	return if z then z.p else 0
end
function C.hat(p: any, r: any): boolean
	if r.k ~= "i" then return false end
	if r.t == "h" then return p.huete[tostring(r.i)] == true end
	return Zier.hat(p, F.ZIER_SORTE[r.t], r.i)
end

-- Ein Wort säubern: nur A bis Z und Ziffern, groß. nil = geht nicht als Code
function C.wort(text: any): string?
	if type(text) ~= "string" or #text > 60 then return nil end
	local w = R.codeNorm(text)
	if #w < C.KURZ or #w > C.LANG or string.find(w, "[^A-Z0-9]") then return nil end
	return w
end
-- Warum ein Wort beim Anlegen nicht geht (Satz für den Besitzer), nil = es geht
function C.grund(text: any): string?
	local w = C.wort(text)
	if not w then return "Das Wort braucht " .. C.KURZ .. " bis " .. C.LANG .. " Zeichen, nur A bis Z und Ziffern." end
	if R.istDaily(w) then return "So heißt schon ein Daily-Code. Nimm ein anderes Wort." end
	return nil
end
-- Letzter Augenblick, in dem der Code gilt: heute + tage, bis Mitternacht Weltzeit
function C.ende(jetzt: number, tage: number): number
	return (R.tagNr(jetzt) + tage + 1) * 86400
end
-- Anzeige des letzten gültigen Tages: 09.01.2027
function C.datum(ende: number): string
	return (os.date("!%d.%m.%Y", ende - 1) :: any) :: string
end

return C
