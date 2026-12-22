--!strict
-- Waffen-Lack der Meisterschaft (Stufen in Fortschritt.MEISTER): färbt eine fertige Waffe um, ohne ein Teil dazuzutun.
-- Aus der Helligkeit jedes Teils wird ein Ton zwischen `dunkel` und `hell` – so bleiben alle Kanten und Fugen zu sehen, egal wie die Waffe
-- gebaut ist. Griffe und Gummi bleiben schwarz, Leuchtstreifen behalten die Farbe des Roboters (Teamfarbe!), Glas und Rotpunkt bleiben frei.
local L = {}
local NEON = Enum.Material.Neon
local rgb = Color3.fromRGB

-- Gold spiegelt kaum und ist warm: Mit blauem Himmel darin sah es im Schatten olivgrün aus
export type Ton = { farbe: Color3, dunkel: Color3, hell: Color3, glanz: number, holz: boolean, glut: Color3? }
-- farbe = Schrift und Ränder in der Anzeige · holz = färbt auch Holz um · glut = Rillen und Schlitze leuchten
L.TOENE = {
	{ farbe = rgb(224, 146, 86), dunkel = rgb(104, 58, 30), hell = rgb(222, 146, 84), glanz = 0.06, holz = false },
	{ farbe = rgb(212, 222, 236), dunkel = rgb(112, 120, 136), hell = rgb(236, 241, 248), glanz = 0.14, holz = false },
	{ farbe = rgb(255, 206, 70), dunkel = rgb(178, 98, 10), hell = rgb(255, 190, 54), glanz = 0.03, holz = true },
	{ farbe = rgb(255, 84, 122), dunkel = rgb(104, 8, 34), hell = rgb(242, 54, 96), glanz = 0.12, holz = true },
	{ farbe = rgb(178, 122, 255), dunkel = rgb(14, 12, 22), hell = rgb(66, 54, 92), glanz = 0.2, holz = true, glut = rgb(150, 70, 255) },
	{ farbe = rgb(84, 232, 255), dunkel = rgb(20, 62, 128), hell = rgb(150, 214, 255), glanz = 0.16, holz = true, glut = rgb(60, 240, 255) },
} :: { Ton }

function L.farbe(stufe: number): Color3
	local t = L.TOENE[stufe]
	return if t then t.farbe else rgb(150, 158, 176)
end

local function helligkeit(c: Color3): number
	return 0.3 * c.R + 0.59 * c.G + 0.11 * c.B
end
local AUS = { "Rotpunkt", "Linse", "Visierglas", "Magazinfenster" } -- Glas und Zielhilfen
local RILLEN = { "rille", "schlitz", "loch", "lueftung", "kuehlring", "bremsring" }
local function rille(name: string): boolean
	local n = string.lower(name)
	for _, x in RILLEN do
		if string.find(n, x, 1, true) then return true end
	end
	return false
end

export type Teil = { t: BasePart, farbe: Color3, mat: Enum.Material, glanz: number, rille: boolean }
-- Die Teile, die Lack annehmen, mit ihrem Aussehen ohne Lack (zum späteren Umfärben)
function L.teile(modell: Instance): { Teil }
	local l: { Teil } = {}
	local rillen = 0
	for _, t in modell:GetDescendants() do
		if not t:IsA("BasePart") or t.Material == NEON or t.Transparency > 0.4 or t:GetAttribute("Haut") then continue end
		local frei = true
		for _, x in AUS do
			if string.find(t.Name, x, 1, true) == 1 then frei = false end
		end
		if not frei then continue end
		local r = rille(t.Name)
		if r then rillen += 1 end
		table.insert(l, { t = t, farbe = t.Color, mat = t.Material, glanz = t.Reflectance, rille = r })
	end
	-- Vereinfachte Waffen (andere Roboter, Grafik „Niedrig“) haben kaum Rillen: Dort glüht der Lauf
	if rillen == 0 then
		for _, x in l do
			if x.t.Name == "Lauf" or x.t.Name == "Warnring" or x.t.Name == "tip" then x.rille = true end
		end
	end
	return l
end
-- stufe 0 = ohne Lack; daempfen = Farbe für die Waffe dicht vor der Kamera (Waffe.gedaempft)
function L.faerben(teile: { Teil }, stufe: number, daempfen: ((Color3) -> Color3)?)
	local ton = L.TOENE[stufe]
	for _, x in teile do
		local farbe, mat, glanz = x.farbe, x.mat, x.glanz
		if ton then
			local h = helligkeit(x.farbe)
			if x.rille and ton.glut then
				farbe, mat, glanz = ton.glut, NEON, 0
			elseif h >= 0.16 and (ton.holz or x.mat ~= Enum.Material.Wood) then
				farbe = ton.dunkel:Lerp(ton.hell, math.clamp(0.3 + 0.7 * (h - 0.2) / 0.55, 0, 1))
				mat = Enum.Material.Metal
				glanz = ton.glanz
			end
		end
		-- Lack darf in der Hand kräftiger leuchten als blankes Blech: ganz gedämpft sah Gold aus wie Schlamm
		if daempfen and mat ~= NEON then farbe = daempfen(farbe):Lerp(farbe, if ton then 0.4 else 0) end
		x.t.Color, x.t.Material, x.t.Reflectance = farbe, mat, glanz
	end
end
-- Eine frisch gebaute Waffe lackieren
function L.auf(modell: Instance?, stufe: number)
	if modell and L.TOENE[stufe] then L.faerben(L.teile(modell), stufe) end
end

return L
