--!strict
-- Was man beim eigenen Abschuss hört und sieht: ein helles „Kling“, die Bildränder glühen kurz rot auf, das Bild wird einen Augenblick kräftiger, und am
-- Gegner springen ein heißer Lichtfleck und ein zweiter Ring auf. Nur Anzeige: Was ein Treffer ist, entscheidet weiter der Server.
-- Schaden sieht anders aus (dunkleres Rot, länger, mit Richtungspfeil am Rand, Gui.schaden), darum ist die Glut hier heller und doppelt so schnell vorbei.
local Lighting = game:GetService("Lighting")
local TweenService = game:GetService("TweenService")
local Leistung = require(script.Parent.Leistung)
local Ton = require(script.Parent.Ton)
local Effekte = require(script.Parent.Effekte)

local A = {}
A.ROT, A.GOLD = Color3.fromRGB(255, 52, 34), Color3.fromRGB(255, 150, 44)
A.DAUER = 0.38
-- Mehrere Abschüsse kurz hintereinander: Jeder klingt einen Halbton höher, höchstens fünf. Nach vier Sekunden geht es wieder unten los
A.FENSTER, A.STUFEN = 4, 5
-- Zombies fallen im Dutzend: leiser, und die Ränder glühen höchstens alle 0,7 s
A.ZOMBIE_LAUT, A.RAND_PAUSE = 0.24, 0.7
A.folge = 0 -- der wievielte kurz hintereinander (für die Prüfungen)
local letzter, randAb, tonAb = -99, 0, 0
local rand: Frame? = nil
local laeuft: Tween? = nil
-- Gui.luau gibt seinen Rahmen her (derselbe Bau wie beim Schaden: nur die Ränder, die Mitte bleibt frei)
function A.rahmen(f: Frame) rand = f end

local ton: ColorCorrectionEffect? = nil
local function kraeftiger(stark: number)
	if Leistung.stufe <= 1 then return end -- auf „Niedrig“ kein zusätzlicher Filter über dem Bild
	local c = ton
	if not c or not c.Parent then
		c = Instance.new("ColorCorrectionEffect")
		c.Name = "AbschussTon"
		c.Parent = Lighting
		ton = c
	end
	local f = c :: ColorCorrectionEffect
	f.Contrast, f.Saturation, f.TintColor = 0.1 * stark, 0.22 * stark, Color3.fromRGB(255, 232, 226)
	f.Enabled = true
	local tw = TweenService:Create(f, TweenInfo.new(0.32, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Contrast = 0, Saturation = 0, TintColor = Color3.new(1, 1, 1) })
	tw.Completed:Connect(function(zustand)
		if zustand == Enum.PlaybackState.Completed then f.Enabled = false end
	end)
	tw:Play()
end

function A.los(pos: Vector3?, kopf: boolean, zombie: boolean)
	local jetzt = os.clock()
	A.folge = if jetzt - letzter <= A.FENSTER then math.min(A.folge + 1, A.STUFEN) else 0
	letzter = jetzt
	if not zombie then
		local hoehe = 2 ^ (A.folge / 12) * (if kopf then 1.19 else 1)
		Ton.ton("kling", hoehe, 0.62)
		task.delay(0.055, function() Ton.ton("kling", hoehe * 1.498, if kopf then 0.42 else 0.26) end) -- die Quinte darüber: So klingelt es, statt nur zu piepen
	elseif jetzt >= tonAb then
		tonAb = jetzt + 0.07
		Ton.ton("kling", if kopf then 1.19 else 1, if kopf then A.ZOMBIE_LAUT * 1.5 else A.ZOMBIE_LAUT)
	end
	if pos and Leistung.stufe >= 2 then
		local farbe = if kopf then A.GOLD else A.ROT
		if not zombie then Effekte.ring(pos - Vector3.new(0, 0.6, 0), farbe, if kopf then 8 else 6.5, 0.28) end
		Effekte.funken(pos, farbe, if zombie then 1 elseif kopf then 2.6 else 2)
	end
	local r = rand
	if r and jetzt >= randAb then
		randAb = jetzt + (if zombie then A.RAND_PAUSE else 0.25)
		if laeuft then laeuft:Cancel() end
		r.BackgroundColor3 = if kopf then A.GOLD:Lerp(A.ROT, 0.45) else A.ROT
		r.BackgroundTransparency = if zombie then 0.78 elseif kopf then 0.5 else 0.58
		local tw = TweenService:Create(r, TweenInfo.new(A.DAUER, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { BackgroundTransparency = 1 })
		laeuft = tw
		tw:Play()
		if not zombie then kraeftiger(if kopf then 1.3 else 1) end
	end
end

return A
