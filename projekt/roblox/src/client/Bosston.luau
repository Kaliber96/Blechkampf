--!strict
-- Töne der Bosse: trägt sich in Ton.luau ein (T.NEU) und lädt die Aufnahmen erst, wenn ein Zombie-Match läuft – sonst zahlte jedes Handy dafür mit Datenvolumen.
-- Nummern aus dem Roblox Creator Store (Konto ProSoundEffects); jede hat einen Ersatz, der in jedem Roblox steckt.
local Ton = require(script.Parent.Ton)

local B = {}
B.TOENE = {
	boss_wucht = { id = { 9119661511 }, laut = 1.6, ersatz = { "knall", 0.4, 0.8 } }, -- tiefer Schlag aus dem Bauch
	boss_fern = { id = { 9125404340 }, laut = 1.3, ersatz = { "knall", 0.35, 0.5 } },
	boss_metall = { id = { 9116603883, 9117911726 }, laut = 1.4, ersatz = { "schwer", 0.5, 0.8 } }, -- schweres Eisen
	boss_funken = { id = { 9116279561, 9114237705, 9116277954, 9116279560 }, laut = 1.2, ersatz = { "treffer", 0.6, 0.4 } },
	boss_summen = { id = { 9125674129, 9116389843 }, laut = 1, ersatz = { "treffer", 0.4, 0.3 } }, -- Schleife
	boss_dampf = { id = { 9119623101, 9119623338, 9119623391, 9119623491 }, laut = 1.3, ersatz = { "laden", 1.8, 0.4 } },
	boss_servo = { id = { 9118377325, 9118377474, 9118981164 }, laut = 1.2, ersatz = { "laden", 0.5, 0.6 } },
	boss_motor = { id = { 9114554564 }, hoehe = 0.62, laut = 1.1, ersatz = { "knall", 0.5, 0.3 } }, -- Schleife: Leerlauf der Sägewalze
	boss_fluegel = { id = { 9125674114, 9116389876 }, hoehe = 2.1, laut = 0.9, ersatz = { "treffer", 0.9, 0.2 } }, -- Schleife: Schwirren
	boss_kreisch = { id = { 9114584492 }, hoehe = 2.2, laut = 1.5, ersatz = { "schwer", 1.8, 0.5 } }, -- Sägeblatt greift
	boss_kratzen = { id = { 9113451892 }, hoehe = 0.7, laut = 1.5, ersatz = { "laden", 0.5, 0.6 } },
	boss_bruell = { id = { 9113636491 }, hoehe = 0.42, laut = 1.8, ersatz = { "tot", 0.5, 0.9 } },
	boss_kehle = { id = { 9118185949, 9118185146, 9113987603 }, hoehe = 0.56, laut = 1.6, ersatz = { "tot", 0.42, 0.9 } }, -- reißendes Brüllen (Ripping Growl 10 und 1, Giant Crab Monster Roars 1)
	boss_schritt = { id = { 9118240078 }, hoehe = 0.55, laut = 1.6, ersatz = { "schwer", 0.6, 0.5 } },
	boss_fauchen = { id = { 9118592471, 9118591402 }, laut = 1.4, ersatz = { "knall", 0.9, 0.7 } },
	boss_zisch = { id = { 9125698534 }, hoehe = 1.25, laut = 0.9, ersatz = { "knall", 1.5, 0.5 } },
	boss_einschlag = { id = { 9114363540, 9114363084, 9114363424 }, laut = 1.5, ersatz = { "knall", 1.0 } },
	boss_truemmer = { id = { 9114221264, 9114221862 }, laut = 2, ersatz = { "schwer", 0.8, 0.5 } },
	boss_umpol = { id = { 9117872331 }, hoehe = 0.8, laut = 2.2, ersatz = { "treffer", 0.4 } },
	boss_presse = { id = { 9125788339, 9125788063 }, laut = 1.3, ersatz = { "schwer", 0.6, 0.5 } },
	boss_klack = { id = { 9116642648 }, laut = 1.3, ersatz = { "schwer", 0.7, 0.6 } },
} :: { [string]: any }
for name, e in B.TOENE do Ton.NEU[name] = e end
B.WEIT = 170 -- so weit hört man einen Boss

local geladen = false
function B.laden()
	if geladen then return end
	geladen = true
	local namen = {}
	for name in B.TOENE do table.insert(namen, name) end
	task.spawn(function()
		for _ = 1, 2 do -- schlechtes Netz: noch einmal versuchen
			Ton.nameVorladen(namen)
			task.wait(15)
		end
	end)
end

-- Mehrere Lagen übereinander: { Name, Tonhöhe, Lautstärke, Sekunden später }
B.KLAENGE = {
	auftritt = { { "boss_wucht", 0.9, 0.9 }, { "boss_truemmer", 0.8, 0.6, 0.1 }, { "boss_bruell", 1, 0.8, 1.3 }, { "boss_kehle", 0.9, 1, 1.3 }, { "boss_fern", 0.8, 0.6, 1.3 } },
	umbau = { { "boss_presse", 0.8, 0.8 }, { "boss_dampf", 0.8, 0.7, 0.25 }, { "boss_truemmer", 0.9, 0.7, 0.4 }, { "boss_bruell", 1.15, 0.8, 0.9 }, { "boss_kehle", 1.1, 0.9, 0.9 } },
	tod = { { "boss_umpol", 0.7, 0.7 }, { "boss_metall", 0.7, 0.8, 0.5 }, { "boss_bruell", 0.7, 0.7, 0.2 }, { "boss_kehle", 0.72, 1, 0.2 }, { "boss_truemmer", 0.7, 0.8, 1.5 }, { "boss_wucht", 0.7, 1, 2.1 } },
	einschlag = { { "boss_wucht", 1, 1 }, { "boss_einschlag", 0.7, 0.8 }, { "boss_metall", 0.8, 0.5, 0.04 } },
	klein = { { "boss_einschlag", 1.1, 0.6 }, { "boss_truemmer", 1.3, 0.4, 0.03 } },
	holtaus = { { "boss_servo", 0.8, 0.7 }, { "boss_presse", 1.1, 0.4, 0.2 } },
	schwung = { { "boss_fauchen", 1.2, 0.7 }, { "boss_metall", 1.1, 0.4, 0.1 } },
	absprung = { { "boss_dampf", 0.7, 0.8 }, { "boss_fauchen", 0.8, 0.6 } },
	ruf = { { "boss_bruell", 1.1, 0.9 }, { "boss_kehle", 1, 0.9 }, { "boss_klack", 0.6, 0.6, 0.1 } },
	anlauf = { { "boss_kreisch", 0.8, 0.7 }, { "boss_kratzen", 0.8, 0.6, 0.1 }, { "boss_servo", 1.4, 0.4 } },
	rasen = { { "boss_kreisch", 1.25, 0.9 }, { "boss_kehle", 1.25, 0.8 }, { "boss_fauchen", 0.8, 0.7 } },
	fest = { { "boss_metall", 0.7, 1 }, { "boss_einschlag", 0.8, 0.8 }, { "boss_kreisch", 0.6, 0.6, 0.15 }, { "boss_dampf", 0.8, 0.5, 0.7 } },
	wurf = { { "boss_zisch", 0.9, 0.7 }, { "boss_kreisch", 1.6, 0.5 } },
	kreisel = { { "boss_kreisch", 1.4, 0.9 }, { "boss_funken", 1, 0.7 }, { "boss_fauchen", 0.7, 0.6 } },
	ziehen = { { "boss_umpol", 1.2, 0.6 }, { "boss_truemmer", 0.8, 0.5, 0.2 } },
	knistern = { { "boss_funken", 1, 0.7 } },
	schirm = { { "boss_umpol", 1.5, 0.7 }, { "boss_funken", 0.8, 0.6, 0.1 } },
	umpolen = { { "boss_umpol", 0.6, 1 }, { "boss_wucht", 1.1, 0.9 }, { "boss_funken", 0.7, 0.7 } },
	stich = { { "boss_klack", 1.4, 0.5 }, { "boss_zisch", 1.6, 0.4 } },
	schwarm = { { "boss_zisch", 1.5, 0.7 }, { "boss_fluegel", 1.4, 0.7 }, { "boss_klack", 1.2, 0.5 } },
	wind = { { "boss_fauchen", 0.6, 1 }, { "boss_dampf", 0.6, 0.7 } },
	offen = { { "boss_dampf", 1.1, 0.5 }, { "boss_servo", 1.5, 0.4 } },
	pling = { { "boss_klack", 2, 0.35 } },
	-- Feuer, Dampf, Flügel, Erde
	feuer = { { "boss_fauchen", 0.7, 1 }, { "boss_dampf", 0.55, 0.8 }, { "boss_fern", 1.3, 0.4 } },
	glut = { { "boss_einschlag", 0.9, 0.5 }, { "boss_fauchen", 1.4, 0.5 } },
	atemzug = { { "boss_dampf", 0.45, 0.7 }, { "boss_servo", 0.6, 0.5 } },
	dampf = { { "boss_dampf", 0.8, 1 }, { "boss_dampf", 1.15, 0.7, 0.12 }, { "boss_fauchen", 0.9, 0.5 } },
	kochen = { { "boss_dampf", 1.5, 0.6 }, { "boss_kratzen", 1.6, 0.3 } },
	fluegelschlag = { { "boss_fauchen", 0.5, 0.7 } },
	biss = { { "boss_metall", 1.2, 0.8 }, { "boss_klack", 0.7, 0.7 } },
	drachenruf = { { "boss_bruell", 1.35, 1 }, { "boss_kehle", 1.2, 0.9 }, { "boss_kreisch", 0.55, 0.4, 0.1 }, { "boss_fern", 0.8, 0.5 } },
	erde = { { "boss_fern", 0.7, 1 }, { "boss_truemmer", 0.6, 0.8 }, { "boss_wucht", 0.7, 0.8 } },
	titanruf = { { "boss_bruell", 0.7, 1 }, { "boss_kehle", 0.75, 1 }, { "boss_fern", 0.55, 0.9 }, { "boss_presse", 0.6, 0.6, 0.2 } },
	licht = { { "boss_umpol", 0.9, 1 }, { "boss_fern", 1.1, 0.6 }, { "boss_funken", 0.6, 0.6 } },
	armab = { { "boss_metall", 0.6, 1 }, { "boss_wucht", 0.9, 0.9 }, { "boss_funken", 0.8, 0.8 }, { "boss_truemmer", 0.8, 0.8, 0.7 } },
	tritt = { { "boss_schritt", 1, 0.7 }, { "boss_presse", 1.3, 0.25 } },
} :: { [string]: { { any } } }
function B.klang(name: string, ort: Vector3, laut: number?, tempo: number?)
	for _, l in B.KLAENGE[name] or {} do
		local function spielen() Ton.ton(l[1], l[2] * (tempo or 1) * (0.96 + math.random() * 0.08), l[3] * (laut or 1), ort, B.WEIT) end
		if l[4] then task.delay(l[4], spielen) else spielen() end
	end
end

return B
