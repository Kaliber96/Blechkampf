--!strict
-- Die Spieluhr. Sie läuft wie os.clock(), bleibt aber stehen, solange das Match gemeinsam angehalten ist (server/Pause.luau; am Bildschirm client/Pausenbild.luau).
-- Alles, was im Match nach einer Frist geschieht (Nachladen, Wellen, Raketen, Schutz …), nimmt sie statt der echten Uhr:
--   local os = require(RS.Shared.Uhr).os   →   os.clock() ist dann die Spieluhr, os.echt() die wirkliche
-- Server und jeder Spieler haben ihre eigene; angehalten werden sie zusammen über den Stand.
local U = {}

local echt = os.clock
local verloren, ab = 0, 0 -- so lange stand sie bisher; seitdem steht sie gerade
U.steht = false

function U.clock(): number return (if U.steht then ab else echt()) - verloren end
function U.halt()
	if U.steht then return end
	U.steht, ab = true, echt()
end
function U.weiter()
	if not U.steht then return end
	verloren += echt() - ab
	U.steht = false
end
-- Wie task.delay, aber in Spielzeit: Eine Pause dazwischen zählt nicht mit
function U.spaeter(sek: number, f: () -> ())
	local bis = U.clock() + sek
	local function sehen()
		local rest = bis - U.clock()
		if U.steht or rest > 0.004 then task.delay(math.max(rest, 0.1), sehen) else f() end
	end
	task.delay(sek, sehen)
end
U.os = { clock = U.clock, echt = echt, time = os.time, date = os.date, spaeter = U.spaeter, steht = function(): boolean return U.steht end }

return U
