--!strict
-- BildFeldstoff (29.12.): welcher Stoff mit echtem Bild auf welches Teil des Raketenfelds kommt. Server und Rechner der Spieler fragen dieselbe Regel (shared/RkBau.luau),
-- darum passt beides zusammen. Hier wird nur der Name gewählt: Zu sehen ist zuerst das eingebaute Material, das Bild zeigt client/Kartenstoff.luau,
-- sobald es geladen ist („Niedrig“: nie). Welche Stoffe „Mittel“ weglässt, steht in shared/BildFeld.luau.
-- Höchstens neun: Erde, Kies, Beton, Bruchputz, Ziegel, Bretter, Balken, Altblech, Blech. Sandsäcke, Planen, Lack und Leuchtendes bleiben ohne Bild.
local S = {}
local M = Enum.Material

S.ERDE, S.KIES, S.BETON, S.PUTZ, S.ZIEGEL = "BD_Schlacke", "BD_Kies", "BD_Beton", "BD_Bruchputz", "BD_Ziegel"
S.BRETTER, S.BALKEN, S.ALTBLECH, S.BLECH = "BD_Bretter", "BD_Balken", "BD_BlechAlt", "BD_Blech"
S.KLEIN = 1.4 -- was kürzer ist, zeigt kein Bild: Man sähe es nicht

-- b, h, t: Maße; farbe: Verputztes ist gelblich, Beton grau
function S.fuer(stoff: Enum.Material, farbe: Color3, b: number, h: number, t: number): string?
	local lang = math.max(b, h, t)
	if lang < S.KLEIN then return nil end
	-- heller Sand: Kies (sein Bild ist hell genug, um ihn ohne Farbstich zu zeigen); dunkle, feuchte und verbrannte Erde: die körnige Erde
	if stoff == M.Sand then return if farbe.R > 0.6 then S.KIES else S.ERDE end
	if stoff == M.Brick then return S.ZIEGEL end
	-- Rost: Altblech. Lackierte Wracks (Panzer, Laster) würden damit fast schwarz: Sie bekommen glattes Blech, das ihre Farbe zeigt
	if stoff == M.CorrodedMetal then return if farbe.R - farbe.G > 0.1 then S.ALTBLECH elseif lang >= 4 then S.BLECH else nil end
	if stoff == M.WoodPlanks then
		-- schmal und lang: ein Balken oder Stamm, sonst Bretter
		local mitte = b + h + t - lang - math.min(b, h, t)
		return if mitte <= 1.9 and lang > mitte * 2 then S.BALKEN else S.BRETTER
	end
	if stoff == M.Concrete then
		if h <= 0.6 and lang < 4 then return S.KIES end -- Brocken und Schutt
		return if farbe.R - farbe.B > 0.13 then S.PUTZ else S.BETON
	end
	if stoff == M.Metal and lang >= 4 then return S.BLECH end
	return nil
end

return S
