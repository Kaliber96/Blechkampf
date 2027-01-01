--!strict
-- Wie ein Zombie hereinkommt: durchs Fenster, aus dem Luftschacht, aus dem Gully, aus dem Schutt in der Wand. Nur Rechnungen, für beide Seiten dieselben:
-- Der Server stellt die Figur gleich auf ihren Platz im Raum und lässt sie so lange stehen; die Spieler sehen sie den Weg dorthin klettern (client/ZmEinbruch.luau)
-- und treffen sie dort, wo sie gerade zu sehen ist (Zombies.luau legt dafür dieselben Stellen in die Spur der Figur).
local H = {}
H.WARN = 0.45 -- so lange wackelt das Gitter (knacken die Bretter …), bevor einer kommt
H.DAUER = { fenster = 0.95, schacht = 0.95, haufen = 0.95, gully = 0.9, brocken = 0.8 } :: { [string]: number }
H.ABSTAND = 0.5 -- durch dasselbe Loch kommt frühestens so viele Sekunden später der Nächste
H.WAND = 2.4 -- so weit steht er danach vor der Wand (ZmKarte)
H.TIEF = 0.62 -- tiefer in der Wand sieht man nichts mehr von ihm: Dort ist das Loch schwarz zu
H.RAND = 3.1 -- so weit neben der Mitte des Gullys steht er danach
H.DECKEL = Vector3.new(3.5, 0, 1.2).Unit -- dorthin fliegt der Deckel: Auf dieser Seite klettert keiner heraus
H.STEHT = 2.3 -- Mitte der Figur über dem Boden, bei Größe 1

local CF, Winkel = CFrame.new, CFrame.Angles
local function weich(x: number): number
	x = math.clamp(x, 0, 1)
	return x * x * (3 - 2 * x)
end
H.weich = weich

-- Lage des ganzen Körpers bei u (0 = noch draußen, 1 = er steht im Raum), gesehen von seinem Platz im Raum: -Z in den Raum, +Z zum Loch. s = Größe.
-- Zweiter Wert: So sehr kriecht er (0 bis 1, für Arme und Beine)
function H.lage(art: string, u: number, s: number): (CFrame, number)
	u = math.clamp(u, 0, 1)
	if art == "fenster" then
		-- geduckt auf die Fensterbank, dann ein Satz hinunter
		local k = math.min(1, u / 0.6)
		if u < 0.6 then
			local p = math.sin(k * math.pi)
			return CF(0, 1.9 + 0.12 * p, 4.2 - 3.4 * weich(k)) * Winkel(-0.5 * p - 0.15 * (1 - k), 0, 0.1 * math.sin(k * 9)), 0.35 * p
		end
		local w = (u - 0.6) / 0.4
		return CF(0, 1.9 * (1 - w * w), 0.8 * (1 - w)) * Winkel(-0.3 * math.sin(w * math.pi), 0, 0), 0
	elseif art == "gully" then
		-- zwei Züge nach oben, dann ein Schritt über den Rand
		local tief, rand = (2 * H.STEHT + 0.4) * s, H.RAND
		if u < 0.7 then
			local k = u / 0.7
			local zug = 0.5 * weich(k * 2) + 0.5 * weich(k * 2 - 1)
			return CF(0, -tief * (1 - zug) + 0.35 * zug, rand) * Winkel(-0.12 * math.sin(k * math.pi * 2), 0, 0.1 * math.sin(k * math.pi * 2)), 0
		end
		local w = (u - 0.7) / 0.3
		return CF(0, 0.35 * (1 - w) + 0.3 * math.sin(w * math.pi), rand * (1 - weich(w))) * Winkel(-0.25 * math.sin(w * math.pi), 0, 0), 0
	elseif art == "brocken" then
		-- er lag eingerollt im Geschoss und faltet sich auf
		local k = 1 - weich(u)
		return CF(0, -1.05 * s * k, 0) * Winkel(-1.35 * k, 0, 0.25 * math.sin(u * 22) * k), k
	end
	-- Schacht und Schutt: flach auf dem Bauch hindurch, draußen aufstehen. Im Schutt rüttelt er sich frei
	local auf = weich((u - 0.6) / 0.4)
	local k = math.min(1, u / 0.66)
	local z = (H.WAND + 0.5 + 2.1 * s) * (1 - (0.35 * k + 0.65 * weich(k))) + 1.1 * s * weich(k) * (1 - auf)
	local wackel = if art == "haufen" then math.sin(u * 30) * 0.12 else math.sin(u * 20) * 0.05
	return CF(wackel * (1 - auf) * 0.8, -1.05 * s * (1 - auf), z) * Winkel(-1.4 * (1 - auf), 0, wackel * (1 - auf)), 1 - auf
end

-- So viel schneller läuft er danach los, und so lange: Das holt die Zeit am Eingang wieder herein (verloren = Sekunden, die er stand)
function H.eile(tempo: number, verloren: number): (number, number)
	local v = math.max(tempo * 1.2, math.min(tempo * 1.5, 20))
	return v, math.min(6, verloren * tempo / (v - tempo))
end
H.NAH = 12 -- so dicht beim Ziel läuft er wieder gewöhnlich
return H
