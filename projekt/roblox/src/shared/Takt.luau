--!strict
-- Lange Arbeit in Häppchen: Ein Faden baut etwas Großes (die nächste Karte) und gibt an vielen Stellen kurz ab (T.punkt), sobald sein Anteil an diesem
-- Bild verbraucht ist. Wer nicht in diesem Faden läuft, merkt von T.punkt nichts. Es gibt höchstens einen Faden zugleich.
local T = {}
local faden: thread? = nil
local seit, darf = 0, 0
-- Steht an Stellen, an denen gerade nichts Halbfertiges herumliegt, das jemand anderes sehen könnte
function T.punkt()
	if faden and os.clock() - seit > darf and coroutine.running() == faden then coroutine.yield() end
end
-- Bis zum nächsten Bild warten (nur im Faden; sonst ohne Wirkung)
function T.bild()
	if faden and darf < math.huge and coroutine.running() == faden then coroutine.yield() end
end
function T.drin(): boolean return faden ~= nil and coroutine.running() == faden end
function T.neu(f: () -> ())
	faden = coroutine.create(f)
end
function T.weg()
	faden = nil
end
-- Ein Stück weiter; sek = so lange darf es dauern. Zurück: fertig?, Fehler
function T.weiter(sek: number): (boolean, string?)
	local f = faden
	if not f then return true, nil end
	seit, darf = os.clock(), sek
	local ok, warum = coroutine.resume(f)
	if not ok then
		faden = nil
		return true, tostring(warum) .. "\n" .. debug.traceback(f)
	end
	if coroutine.status(f) ~= "dead" then return false, nil end
	faden = nil
	return true, nil
end
-- Etwas Großes Stück für Stück wegräumen: Tausende Teile auf einen Schlag halten das Bild an (bei allen Spielern, denn jeder räumt mit).
-- gilt: solange true zurückkommt, geht es in Häppchen; danach verschwindet der Rest sofort
function T.abreissen(o: Instance, je: number, gilt: () -> boolean)
	task.spawn(function()
		local n = 0
		local function weg(t: Instance): boolean
			for _, k in t:GetChildren() do
				if #k:GetChildren() > 3 then
					if not weg(k) then return false end
				else
					n += 1 + #k:GetChildren()
					k:Destroy()
				end
				if n >= je then
					n = 0
					task.wait()
					if not gilt() then return false end
				end
			end
			n += 1
			t:Destroy()
			return true
		end
		if not weg(o) then o:Destroy() end
	end)
end
return T
