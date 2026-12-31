--!strict
-- Der Hubschrauber der Flucht (Zombies): Zeiten, Landeplatz, Sitze und seine Bewegung als reine Funktion der Zeit. Server und Bildschirm rechnen mit
-- denselben Zahlen: Der Server schickt nur, wann es losging; wo er gerade ist, weiß jeder Rechner in jedem Bild selbst (darum ruckelt nichts).
-- Der Weg ist eine gleichmäßige kubische B-Spline: Ort, Tempo und Beschleunigung ändern sich stetig. Dreimal derselbe Punkt am Ende heißt: sanft zum Stehen.
-- Maße im Raum des Hubschraubers: vorn −Z, rechts +X, y 0 = Unterkante der Kufen. Gebaut wird er in client/Hubbau.luau.
local H = {}

H.ORT = Vector3.new(-154.5, 36, 0) -- Mitte des Rings auf dem Landeplatz (Raum „dachw“ in ZmKarte)
H.FUNK = Vector3.new(-24, 0, 34.9) -- Funkgerät: Südwand der Start-Halle, gleich neben der Tür zum Treppenhaus
H.ANFLUG = 12 -- Sekunden vom Auftauchen bis zum Aufsetzen
H.WARTEN = 45 -- so lange steht er da
H.FILM = 11.6 -- Abflug, wie ihn alle sehen
H.VORLAUF = 1.5 -- davon laufen am Boden erst die Rotoren hoch
H.TUER = Vector3.new(-5, 0, 0.5) -- hier (im Raum des Hubschraubers) steigt man ein: vor der offenen linken Tür
H.NAH = 10

-- Sitze: Hüfte und Blickrichtung (Grad, 0 = nach vorn, 90 = nach links zur offenen Tür). Die ersten drei sitzen in der Türöffnung, die Beine hängen heraus
H.SITZE = {
	{ pos = Vector3.new(-2.15, 2.55, 0.5), blick = 90 }, { pos = Vector3.new(-2.15, 2.55, -2.3), blick = 82 }, { pos = Vector3.new(-2.15, 2.55, 3.3), blick = 98 },
	{ pos = Vector3.new(1.35, 3.3, 0.5), blick = 90 }, { pos = Vector3.new(1.35, 3.3, -2.3), blick = 90 }, { pos = Vector3.new(1.35, 3.3, 3.3), blick = 90 },
	{ pos = Vector3.new(-0.5, 3.0, 5.0), blick = 60 }, { pos = Vector3.new(1.3, 3.2, -6.6), blick = 0 },
} :: { { pos: Vector3, blick: number } }

local function V(x: number, y: number, z: number): Vector3 return Vector3.new(x, y, z) end
-- Punkte relativ zum Landeplatz. Der Anflug kommt von Osten über die ganze Karte; nach Westen fliegt er ab und dreht rechts herum nach Osten: Unten zieht die Karte vorbei
local AN = {
	p = { V(470, 118, 96), V(384, 104, 78), V(300, 90, 56), V(222, 77, 34), V(152, 65, 16), V(92, 53, 5), V(46, 41, 0), V(16, 29, 0), V(3, 18, 0), V(0, 9.5, 0), V(0, 3.4, 0), V(0, 0, 0), V(0, 0, 0), V(0, 0, 0) },
	g = { 78, 78, 80, 83, 86, 88, 90, 90, 90, 90, 90, 90, 90, 90 },
}
local AB = {
	p = { V(0, 0, 0), V(0, 0, 0), V(0, 0, 0), V(0, 3.6, 0), V(-3, 9.5, 0), V(-17, 16, 0), V(-45, 23, -5), V(-84, 32, -23), V(-114, 43, -62), V(-118, 55, -110), V(-88, 68, -152), V(-36, 81, -174), V(26, 95, -180), V(92, 110, -176) },
	g = { 90, 90, 90, 90, 90, 89, 83, 66, 38, 6, -26, -52, -70, -80 },
}
export type Bahn = { p: { Vector3 }, g: { number } }

-- Wert, Tempo und Beschleunigung der Spline zur Zeit t (Dauer T)
local function gewichte(n: number, t: number, T: number): (number, number, number, number)
	local seg = n - 3
	local x = math.clamp(t / T, 0, 1) * seg
	local i = math.min(seg - 1, math.floor(x))
	return i, x - i, seg / T, seg
end
local function lage(b: Bahn, t: number, T: number): (Vector3, Vector3, Vector3, number)
	local i, u, takt = gewichte(#b.p, t, T)
	local a0, a1, a2, a3 = b.p[i + 1], b.p[i + 2], b.p[i + 3], b.p[i + 4]
	local w = 1 - u
	local w0, w1, w2, w3 = w * w * w / 6, (3 * u * u * u - 6 * u * u + 4) / 6, (-3 * u * u * u + 3 * u * u + 3 * u + 1) / 6, u * u * u / 6
	local ort = a0 * w0 + a1 * w1 + a2 * w2 + a3 * w3
	local v = (a0 * (-w * w / 2) + a1 * ((3 * u * u - 4 * u) / 2) + a2 * ((-3 * u * u + 2 * u + 1) / 2) + a3 * (u * u / 2)) * takt
	local a = (a0 * w + a1 * (3 * u - 2) + a2 * (1 - 3 * u) + a3 * u) * takt * takt
	local g = b.g[i + 1] * w0 + b.g[i + 2] * w1 + b.g[i + 3] * w2 + b.g[i + 4] * w3
	return ort, v, a, g
end
local function weich(x: number): number
	x = math.clamp(x, 0, 1)
	return x * x * x * (x * (x * 6 - 15) + 10)
end
H.weich = weich
local GLATT = { { -0.45, 0.12 }, { -0.3, 0.16 }, { -0.15, 0.22 }, { 0.15, 0.22 }, { 0.3, 0.16 }, { 0.45, 0.12 } }

-- Wo ist er? art = "anflug" (t ab dem Auftauchen), "steht", "abflug" (t ab Filmbeginn). Dazu ohne Neigung, für die Kamera; und wie schnell die Rotoren drehen (0 bis 1)
function H.lage(art: string, t: number): (CFrame, CFrame, number)
	if art == "steht" then
		local ruhe = CFrame.new(H.ORT) * CFrame.Angles(0, math.pi / 2, 0)
		return ruhe, ruhe, 0.55
	end
	local b, T, x = AN, H.ANFLUG, t
	if art == "abflug" then b, T, x = AB, H.FILM - H.VORLAUF, t - H.VORLAUF end
	local ort, v, _, g = lage(b, x, T)
	-- Neigung aus der geglätteten Beschleunigung: Nase tief beim Losfliegen, hoch beim Abbremsen, in die Kurve gelegt
	local a = Vector3.zero
	for _, q in GLATT do
		local _, _, a1 = lage(b, x + q[1], T)
		a += a1 * q[2]
	end
	local yaw = math.rad(g)
	local vor = Vector3.new(-math.sin(yaw), 0, -math.cos(yaw))
	local rechts = Vector3.new(math.cos(yaw), 0, -math.sin(yaw))
	local frei = weich((ort.Y - 0.6) / 7) -- am Boden steht er auf den Kufen
	local nick = -math.clamp(a:Dot(vor) * 0.0105 + v:Dot(vor) * 0.0012, -0.3, 0.32) * frei
	local roll = -math.clamp(a:Dot(rechts) * 0.0115, -0.5, 0.5) * frei
	local wieg = Vector3.new(math.sin(t * 0.9) * 0.25, math.sin(t * 1.35) * 0.3, math.sin(t * 1.1 + 1) * 0.25) * frei
	local flach = CFrame.new(H.ORT + ort) * CFrame.Angles(0, yaw, 0)
	local dreh = if art == "anflug" then 1 - 0.45 * weich((t - T + 0.4) / 2) else 0.55 + 0.45 * weich(t / (H.VORLAUF + 0.5))
	return CFrame.new(wieg) * flach * CFrame.Angles(nick + math.sin(t * 1.7) * 0.012 * frei, 0, roll + math.sin(t * 1.25) * 0.016 * frei), flach, dreh
end

-- ---------- Kamera im Film ----------
-- Erst fest neben dem Landeplatz, dann links vor der offenen Tür mit, zuletzt bleibt sie zurück und er zieht davon. Alles geht weich ineinander über.
local FEST = Vector3.new(14, 5.2, 27) -- vom Landeplatz aus, südöstlich
function H.kamera(t: number): CFrame
	local echt, flach = H.lage("abflug", t)
	local mit = weich((t - 1.7) / 2.9) -- vom Boden an seine Seite
	local weg = weich((t - 7.6) / 4.6) -- bleibt zurück
	local neben = Vector3.new(-14.5, 4.6, -4.5):Lerp(Vector3.new(-20, 7.5, 27), weg) + Vector3.new(0, 0, 3.5 * math.sin((t - 4) * 0.35)) * mit * (1 - weg)
	local steh = H.ORT + FEST + Vector3.new(0, 0.35 * t, -0.6 * t)
	local ort = steh:Lerp(flach * neben, mit)
	local ziel = (echt * Vector3.new(0, 4.2, 0)):Lerp(echt * Vector3.new(-0.6, 3.4, 0.6), mit):Lerp(echt * Vector3.new(0, 2.5, -14), weg)
	return CFrame.lookAt(ort, ziel) * CFrame.Angles(0, 0, 0.05 * math.sin(t * 0.55) * mit)
end
-- Wer schon drin sitzt und auf die anderen wartet: ruhig von schräg vorn auf die offene Tür. t = Sekunden seit dem Einsteigen
function H.warteKamera(t: number): CFrame
	local r = CFrame.new(H.ORT) * CFrame.Angles(0, math.pi / 2, 0)
	local w = math.sin(t * 0.22) * 0.32
	local ort = r * Vector3.new(-17 * math.cos(w), 5.6, -5 - 17 * math.sin(w))
	return CFrame.lookAt(ort, r * Vector3.new(-0.5, 3.3, 0.4))
end

return H
