--!strict
-- Private Runden: Einstellungen, eigener Server, Beitritts-Code, Warteraum, Gastgeber. Ablauf und Zahlen: entwurf.md, Teil „Private Runden“.
-- Main fragt nur diese Funktionen; solange P.an falsch ist, läuft alles wie im öffentlichen Spiel.
local P = {}
P.an = false -- dieser Server ist eine private Runde
P.welt = nil :: any -- was Main bereitstellt (siehe dort „local welt“)

function P.start(welt: any)
	P.welt = welt
end
-- Spieler ist da und sein Stand ist geladen. Falsch: Er darf nicht mitspielen (voll oder hinausgeworfen) und wird schon zurückgeschickt
function P.dazu(_sp: Player): boolean return true end
function P.geht(_sp: Player) end
-- Alle 0,25 s, solange der Warteraum offen ist (Phase „pause“ und P.an). Ergebnis: nil = weiter warten, sonst der Start { modus, karte, regeln }
function P.warten(): any return nil end
-- Die Halle steht: eigenes Tor dazustellen (in jeder Lobby, auch der öffentlichen)
function P.halle() end
-- Das Match ist vorbei, der Warteraum geht wieder auf
function P.zurueck() end
-- Teil des Standes nur für diesen Spieler (s.privat); nil im öffentlichen Spiel
function P.stand(_sp: Player): any return nil end
-- Eingabe: Aktion:FireServer("privat", was, wert) – alles prüfen!
function P.aktion(_sp: Player, _was: any, _wert: any) end

return P
