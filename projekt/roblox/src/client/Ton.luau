--!strict
-- Alles, was man hört: Geräusche, Musik, Umgebungsklang der Karten, Schritte, Knöpfe.
-- Woher ein Ton kommt (der erste Treffer gilt):
--   1. ein eigener Ton des Besitzers in ReplicatedStorage/Toene (gleicher Name, Dateien aus toene/Blechduell-Toene.zip)
--   2. „id“: ein kostenloser Ton aus dem Roblox Creator Store, Konten ProSoundEffects (Geräusche) und APMOfficial (Musik) –
--      Bibliotheken, die Roblox für alle Spiele bereitstellt. Alle Nummern am 22.12.2026 in echtem Studio geladen (IsLoaded, Länge).
--   3. „ersatz“: ein Standardton, der in jedem Roblox steckt – solange der echte noch lädt oder wenn er fehlt.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local ContentProvider = game:GetService("ContentProvider")
local D: any = require(RS.Shared.Daten)
local Netz = require(RS.Shared.Netz)
local Kartenbild = require(RS.Shared.Kartenbild)
local Regeln = require(RS.Shared.Regeln)

local T = {}

local STANDARD: { [string]: string } = {
	schuss = "rbxasset://sounds/snap.mp3", schwer = "rbxasset://sounds/collide.wav", laden = "rbxasset://sounds/switch.wav", leer = "rbxasset://sounds/clickfast.wav",
	treffer = "rbxasset://sounds/electronicpingshort.wav", knall = "rbxasset://sounds/Rocket shot.wav", tot = "rbxasset://sounds/uuhhh.mp3", knopf = "rbxasset://sounds/button.wav",
}
-- id: eine Nummer oder mehrere (dann reihum) · hoehe/laut: Tonhöhe und Lautstärke-Faktor des echten Tons
-- ersatz: { Standardton, Tonhöhe, Lautstärke-Faktor }
-- spaeter = nicht beim Start laden, sondern erst, wenn jemand ihn braucht (T.nameVorladen)
export type Eintrag = { id: { number }, hoehe: number?, laut: number?, ersatz: { any }, spaeter: boolean? }
-- Diese 35 Namen gehören zur Zip in toene/ (tools/pruefen.sh vergleicht sie)
local TOENE: { [string]: Eintrag } = {
	schuss_blaster = { id = { 9118792325 }, ersatz = { "schuss", 1.5 } },
	schuss_pistol = { id = { 9114695075 }, ersatz = { "schuss", 1.25 } },
	schuss_smg = { id = { 9114729252 }, laut = 0.9, ersatz = { "schuss", 1.6 } },
	schuss_shotgun = { id = { 9114708745 }, ersatz = { "schwer", 0.6 } },
	schuss_rifle = { id = { 9113177810 }, hoehe = 0.92, ersatz = { "schuss", 0.95 } },
	schuss_m4 = { id = { 9113176321 }, ersatz = { "schuss", 1.1 } },
	schuss_deagle = { id = { 9117400892 }, ersatz = { "schwer", 0.75 } },
	schuss_sniper = { id = { 9118174271 }, ersatz = { "schwer", 0.5 } },
	schuss_lmg = { id = { 9116335315, 9116335036 }, hoehe = 0.86, ersatz = { "schuss", 0.9 } },
	schuss_rpg = { id = { 9125698534 }, ersatz = { "schwer", 0.5 } },
	treffer = { id = { 9125362690 }, hoehe = 1.35, laut = 0.7, ersatz = { "treffer", 1.2 } },
	kopftreffer = { id = { 9126073001 }, ersatz = { "treffer", 1.6 } },
	-- eigener Abschuss: helles „Kling“ (angeschlagene Stimmgabel, gut eine Oktave höher gespielt), dazu leise die Quinte darüber
	abschuss = { id = { 9126073302 }, hoehe = 0.8, laut = 1.1, ersatz = { "treffer", 0.7 } },
	zerstoert = { id = { 9118993118 }, ersatz = { "tot", 0.8 } },
	schaden = { id = { 9120388733 }, laut = 0.8, ersatz = { "schwer", 1.4, 0.6 } },
	knall = { id = { 9116973611 }, ersatz = { "knall", 0.8 } },
	laden = { id = { 9117396164 }, ersatz = { "laden", 0.8 } },
	geladen = { id = { 9117396156 }, ersatz = { "laden", 1.3 } },
	leer = { id = { 9119717523 }, ersatz = { "leer", 1 } },
	knopf = { id = { 9119717529 }, ersatz = { "knopf", 1.2 } },
	sieg = { id = { 9125641284 }, ersatz = { "knopf", 1.6 } },
	niederlage = { id = { 9117870039 }, ersatz = { "tot", 0.6 } },
	zaehler = { id = { 9117060548 }, ersatz = { "knopf", 0.9 } },
	los = { id = { 9114402206 }, laut = 0.6, ersatz = { "knopf", 1.8 } },
	coin = { id = { 9113849492 }, ersatz = { "knopf", 1.5 } },
	level = { id = { 9125446885 }, ersatz = { "knopf", 1.7 } },
	kiste = { id = { 9116385087 }, ersatz = { "knall", 1.4, 0.6 } },
	einschlag = { id = { 9118168612, 9118168610 }, laut = 0.8, ersatz = { "leer", 0.7 } },
	sprung = { id = { 9120708843 }, laut = 0.8, ersatz = { "laden", 1.6, 0.5 } },
	landung = { id = { 9118240078 }, laut = 0.8, ersatz = { "schwer", 1.2, 0.4 } },
	schild = { id = { 9119651814 }, ersatz = { "treffer", 0.6 } },
	rk_einschlag = { id = { 9117876706, 9114224354, 9114224721 }, ersatz = { "knall", 0.6 } },
	rk_alarm = { id = { 9119164838 }, ersatz = { "treffer", 0.5 } },
	rk_bau = { id = { 9125672562 }, ersatz = { "laden", 0.6 } },
	zombie_tot = { id = { 9113636491 }, ersatz = { "tot", 1.2 } },
}
T.TON_NAMEN = TOENE
-- Töne, die es nur hier gibt (seit R-1.2). Auch für sie gilt: ein Sound gleichen Namens in ReplicatedStorage/Toene geht vor.
local NEU: { [string]: Eintrag } = {
	-- eigener Abschuss (Abschussgefuehl.luau)
	kling = { id = { 9120288772 }, hoehe = 2.4, laut = 1.1, ersatz = { "treffer", 1.5 } },
	-- ===== Anfang Block „Portale“ (Portalbild.luau, Portalgang.luau) – alle Namen beginnen mit portal_ =====
	portal_sog = { id = { 9114365483 }, hoehe = 0.9, ersatz = { "treffer", 0.45, 0.3 } }, -- gläsern, rückwärts: zieht einen hinein (Portalbild.sog legt den Höhepunkt auf den Durchgang)
	portal_knistern = { id = { 9116279561, 9114237705, 9116277954 }, ersatz = { "leer", 2, 0.25 } },
	portal_schlag = { id = { 9119661511 }, laut = 1.3, ersatz = { "schwer", 0.35, 0.6 } }, -- tiefer Schlag im Augenblick des Durchgangs
	portal_hall = { id = { 9125404340 }, hoehe = 0.85, ersatz = { "knall", 0.35, 0.25 } },
	portal_raste = { id = { 9116603883, 9117911726 }, hoehe = 0.8, ersatz = { "schwer", 0.7, 0.6 } }, -- eigene Stimme: Metall greift
	portal_aus = { id = { 9114156616, 9114159112 }, hoehe = 1.1, ersatz = { "treffer", 0.7, 0.25 } },
	portal_tunnel = { id = { 9114365483 }, hoehe = 0.65, laut = 1.1, ersatz = { "treffer", 0.35, 0.3 } },
	-- ===== Ende Block „Portale“ =====
	hover = { id = { 9119717523 }, hoehe = 1.7, laut = 0.6, ersatz = { "leer", 1.6, 0.4 } },
	kauf = { id = { 9113728625 }, ersatz = { "knopf", 1.5 } },
	aufgabe = { id = { 9125446692 }, ersatz = { "knopf", 1.6 } },
	serie = { id = { 9117885276 }, ersatz = { "treffer", 0.9 } },
	medaille = { id = { 9126073011 }, ersatz = { "treffer", 1.4 } },
	kisteWackeln = { id = { 9116524151 }, ersatz = { "schwer", 1.5, 0.5 } },
	-- je Seltenheit länger und prächtiger
	selten1 = { id = { 9113867372 }, hoehe = 0.9, ersatz = { "treffer", 0.8 } },
	selten2 = { id = { 9125446705 }, ersatz = { "treffer", 1 } },
	selten3 = { id = { 9125446879 }, ersatz = { "treffer", 1.2 } },
	selten4 = { id = { 9116395089 }, laut = 1.2, ersatz = { "treffer", 1.4 } },
	selten5 = { id = { 9125641284 }, laut = 1.2, ersatz = { "treffer", 1.7 } },
	schritt = { id = { 9118243695 }, ersatz = { "laden", 0.7, 0.4 } },
	rutschen = { id = { 9113451892 }, laut = 0.8, ersatz = { "laden", 0.5, 0.6 } },
	-- Klicks der eigenen Waffe, im Augenblick der Bewegung (Haltung.luau): Magazin rastet ein, Verschluss, Patrone, Pumpe
	magRein = { id = { 9117396156 }, hoehe = 0.86, laut = 1.1, ersatz = { "laden", 0.9 } },
	durchladen = { id = { 9117396156 }, hoehe = 1.12, ersatz = { "laden", 1.2 } },
	patrone = { id = { 9117396156 }, hoehe = 1.45, laut = 0.8, ersatz = { "laden", 1.6, 0.7 } },
	pumpe = { id = { 9117396156 }, hoehe = 0.72, laut = 1.1, ersatz = { "laden", 0.7 } },
	-- eine fremde Kugel zischt knapp am eigenen Kopf vorbei (Waffe.fremderSchuss)
	vorbei = { id = { 9118168320, 9118168273, 9118168291, 9118168585 }, laut = 0.9, ersatz = { "treffer", 2.2, 0.3 } },
	zombie_laut = { id = { 9113636490, 9113636681, 9114628818 }, ersatz = { "tot", 0.7, 0.6 } },
	-- Raketenkrieg (seit R-3.3; Raketenbild.luau). In echtem Studio gemessen: Lautstärke über die Zeit, Tonhöhe, Anteil der Bässe.
	-- Diese Töne lädt das Spiel erst, wenn ein Raketenkrieg beginnt (T.stand) – sonst zahlte jedes Handy dafür mit Datenvolumen.
	rk_start = { id = { 9118592471, 9118591402, 9118592231 }, laut = 1.7, ersatz = { "knall", 0.9 } }, -- Fauchen, das in einer halben Sekunde anschwillt
	rk_zisch = { id = { 9125698534 }, hoehe = 1.3, ersatz = { "knall", 1.5, 0.6 } }, -- kleine Raketen: kurz und hell
	rk_flug = { id = { 9114554564 }, laut = 0.9, ersatz = { "knall", 0.5, 0.3 } }, -- gleichmäßiges Brausen, läuft als Schleife mit
	rk_pfeifen = { id = { 9114447096, 9114447104 }, laut = 2.6, ersatz = { "treffer", 2, 0.3 } }, -- echter fallender Pfeifton: 3.500 auf 2.100 Hertz
	rk_klein = { id = { 9114363540, 9114363084, 9114363424, 9114363076 }, laut = 1.7, ersatz = { "knall", 1.1 } },
	rk_titan = { id = { 9126102254 }, laut = 1.3, ersatz = { "knall", 0.4 } },
	rk_druck = { id = { 9120769331 }, laut = 1.3, ersatz = { "schwer", 0.4 } }, -- Druckwelle, fast nur Bass
	rk_fern = { id = { 9125484511, 9125484367 }, laut = 1.3, ersatz = { "knall", 0.35, 0.5 } }, -- Donner aus der Ferne
	rk_truemmer = { id = { 9114221264, 9114221862 }, laut = 2.2, ersatz = { "schwer", 0.8, 0.4 } },
	rk_emp = { id = { 9117872331 }, laut = 2.6, ersatz = { "treffer", 0.4 } }, -- Strom geht aus
	rk_blitz = { id = { 9114277740, 9116274992 }, laut = 1.4, ersatz = { "treffer", 0.7, 0.6 } },
	rk_feuer = { id = { 9114554567 }, ersatz = { "knall", 0.7 } }, -- Stichflamme
	rk_brand = { id = { 9114554564 }, hoehe = 0.8, laut = 0.8, ersatz = { "knall", 0.5, 0.3 } },
	rk_abfang = { id = { 9116973348, 9116973607, 9116973852 }, laut = 1.4, ersatz = { "knall", 1.3 } },
	rk_flak = { id = { 9116973350, 9116973593 }, laut = 1.1, ersatz = { "schwer", 1.1, 0.6 } },
	rk_sirene = { id = { 9113073796, 9113073742 }, laut = 1.6, ersatz = { "treffer", 0.5, 0.4 } },
	-- Startschacht und Basis (Basenbild.luau): Die Luke fährt auf, Dampf, Zündung, Grollen beim Steigen; danach hebt der Aufzug die nächste Rakete hoch, die Luke fällt zu
	rk_luke = { id = { 9125925781, 9125925576 }, laut = 1.5, ersatz = { "laden", 0.5, 0.8 } }, -- schwere Servos, gut zwei Sekunden, drei Viertel Bass
	rk_klack = { id = { 9116642648 }, laut = 1.3, ersatz = { "schwer", 0.7, 0.6 } }, -- Stahl auf Stahl
	rk_dampf = { id = { 9119623306, 9119625292 }, ersatz = { "laden", 1.8, 0.4 } },
	rk_lift = { id = { 9114584492 }, laut = 1.4, ersatz = { "laden", 0.4, 0.5 } }, -- Stahltor, das langsam läuft
	rk_zuendung = { id = { 9120009189 }, laut = 1.5, ersatz = { "knall", 0.6, 0.8 } }, -- Schlag aus dem Bauch heraus: 90 Prozent Bass
	rk_steigen = { id = { 9125975411 }, laut = 2.4, ersatz = { "knall", 0.4, 0.4 } }, -- acht Sekunden, wird immer leiser
	rk_presse = { id = { 9125788339, 9125788063 }, laut = 1.2, ersatz = { "schwer", 0.6, 0.4 } },
	rk_turm = { id = { 9116335315, 9116335036 }, hoehe = 0.72, laut = 1.2, ersatz = { "schwer", 1.2, 0.6 } },
	rk_schrott = { id = { 9114221264, 9114221862 }, hoehe = 1.6, laut = 1.3, ersatz = { "laden", 1.5, 0.5 } }, -- eingesammelt: helles Scheppern
	-- Abschuss-Effekte (Abgang.luau): leise und kurz. In echtem Studio noch nicht geladen: frei/lobby/toene.md, darum überall mit Ersatz
	ab_glut = { id = { 9114237705, 9116279560 }, hoehe = 0.8, laut = 0.8, ersatz = { "laden", 0.6, 0.4 }, spaeter = true }, -- Knistern
	ab_konfetti = { id = { 9119623391, 9119623491 }, hoehe = 1.5, laut = 0.8, ersatz = { "leer", 1.3, 0.8 }, spaeter = true }, -- kurzer Luftstoß
	ab_blasen = { id = { 9120708843 }, hoehe = 1.7, laut = 0.7, ersatz = { "treffer", 1.5, 0.4 }, spaeter = true }, -- Plopp
	ab_gold = { id = { 9114221264, 9114221862 }, hoehe = 1.9, laut = 0.8, ersatz = { "laden", 1.7, 0.5 }, spaeter = true }, -- helles Klimpern
	ab_frost = { id = { 9114365483 }, hoehe = 1.4, laut = 0.8, ersatz = { "treffer", 1.9, 0.4 }, spaeter = true }, -- gläsernes Schimmern
	-- Lobby-Feuerwerk (Feuerwerk.luau): Aufstieg, dann Knall mit Bass, Hall aus der Ferne und Prasseln übereinander
	fw_steigen = { id = { 9125698534 }, hoehe = 1.05, laut = 0.8, ersatz = { "knall", 1.5, 0.4 }, spaeter = true },
	fw_knall = { id = { 9116973348, 9116973607, 9116973852 }, hoehe = 0.72, laut = 1.2, ersatz = { "knall", 1.1, 0.8 }, spaeter = true },
	fw_bass = { id = { 9119661511 }, laut = 0.9, ersatz = { "schwer", 0.4, 0.6 }, spaeter = true },
	fw_fern = { id = { 9125404340 }, laut = 0.8, ersatz = { "knall", 0.45, 0.4 }, spaeter = true },
	fw_prasseln = { id = { 9116279561, 9116277954 }, hoehe = 1.15, laut = 0.9, ersatz = { "leer", 1.6, 0.4 }, spaeter = true },
	-- ===== Anfang Block „Effekte überall“ (Effekthalle.luau, Effektkampf.luau) – alle Namen beginnen mit fx_ =====
	-- Neue Nummern (Konto ProSoundEffects, Länge laut Shop) sind in echtem Studio noch nicht geladen worden: Wo es ging, steht darum eine schon geprüfte
	-- Aufnahme mit in der Liste – sie springt ein, wenn die neue fehlt. Gespielt werden sie nur über Effektkasten.luau (Obergrenze, Wiederholsperren).
	fx_geraetNah = { id = { 9125540237, 9125539780 }, laut = 0.8, ersatz = { "leer", 1.5, 0.4 } }, -- kurzes Piepen, Relais
	fx_relais = { id = { 9120162271, 9119717529 }, ersatz = { "leer", 1.1, 0.5 } },
	fx_menuAuf = { id = { 9120162271, 9119717529 }, hoehe = 1.12, laut = 0.8, ersatz = { "leer", 1.3, 0.4 } },
	fx_menuZu = { id = { 9120162271, 9119717529 }, hoehe = 0.8, laut = 0.7, ersatz = { "leer", 0.9, 0.4 } },
	fx_dampf = { id = { 9119623101, 9119623338, 9119623391, 9119623491, 9119623306 }, ersatz = { "laden", 1.8, 0.3 } }, -- der letzte ist geprüft
	fx_kleid = { id = { 9119623491, 9119623391, 9119623306 }, hoehe = 1.2, ersatz = { "laden", 1.5, 0.4 } },
	fx_servo = { id = { 9118377325, 9118377474, 9118981164 }, ersatz = { "laden", 0.5, 0.3 } },
	fx_knistern = { id = { 9116279561, 9114237705, 9116277954 }, ersatz = { "leer", 2, 0.2 } },
	fx_funke = { id = { 9116279560 }, ersatz = { "leer", 2.2, 0.25 } },
	fx_blech = { id = { 9117911726, 9116603883, 9116642648 }, hoehe = 1.45, ersatz = { "schwer", 1.5, 0.35 } }, -- gegen Fass oder Kiste gelaufen
	fx_metallFern = { id = { 9116603883, 9117911726 }, hoehe = 0.72, ersatz = { "schwer", 0.5, 0.25 } },
	fx_grollen = { id = { 9125404340 }, ersatz = { "knall", 0.4, 0.25 } },
	fx_tief = { id = { 9119661511 }, ersatz = { "schwer", 0.4, 0.3 } },
	fx_sog = { id = { 9114365483 }, ersatz = { "treffer", 0.6, 0.25 } }, -- gläsern, rückwärts, schimmernd
	fx_rausch = { id = { 9125517981 }, ersatz = { "treffer", 0.45, 0.25 } },
	fx_stoss = { id = { 9114156616, 9114159112, 9114158270 }, ersatz = { "treffer", 0.5, 0.25 } },
	fx_summen = { id = { 9116389843, 9125674129 }, ersatz = { "leer", 1, 0 } }, -- Schleifen: ohne die Aufnahme bleibt es still (T.anTeil)
	fx_surren = { id = { 9112754557 }, hoehe = 2.1, ersatz = { "leer", 1, 0 } },
	fx_glas = { id = { 9113849492 }, hoehe = 1.3, laut = 0.5, ersatz = { "treffer", 2, 0.2 } },
	fx_blatt = { id = { 9118243695 }, hoehe = 1.6, laut = 0.8, ersatz = { "laden", 1.9, 0.2 } },
	-- Eigene Kugel trifft: je Stoff ein anderer Klang (alles geprüfte Aufnahmen in anderer Tonhöhe)
	fx_aufMetall = { id = { 9116642648 }, hoehe = 1.9, laut = 0.8, ersatz = { "treffer", 1.9, 0.4 } },
	fx_aufHolz = { id = { 9118240078 }, hoehe = 1.55, ersatz = { "schwer", 1.7, 0.4 } },
	fx_aufStein = { id = { 9118168612, 9118168610 }, hoehe = 0.9, laut = 0.8, ersatz = { "leer", 0.6, 0.6 } },
	fx_aufSchnee = { id = { 9118243695 }, hoehe = 0.7, ersatz = { "laden", 0.7, 0.3 } },
	fx_aufErde = { id = { 9118243695 }, hoehe = 0.88, ersatz = { "laden", 0.8, 0.3 } },
	fx_aufGlas = { id = { 9119651814 }, hoehe = 1.5, laut = 0.6, ersatz = { "treffer", 2.2, 0.3 } },
	fx_abpraller = { id = { 9118168320, 9118168291 }, hoehe = 0.75, laut = 0.9, ersatz = { "treffer", 1.7, 0.2 } },
	-- Eigene Waffe und eigener Roboter
	fx_ziehen = { id = { 9117396156 }, hoehe = 0.94, ersatz = { "laden", 1, 0.8 } },
	fx_anlegen = { id = { 9117396156 }, hoehe = 1.8, ersatz = { "laden", 1.8, 0.6 } },
	fx_knapp = { id = { 9119717523 }, hoehe = 1.25, ersatz = { "leer", 1.3, 0.8 } },
	fx_kehrt = { id = { 9125517981 }, hoehe = 1.25, ersatz = { "treffer", 0.5, 0.3 } },
	fx_kraft = { id = { 9114365483 }, hoehe = 1.2, ersatz = { "treffer", 0.9, 0.4 } },
	fx_schwer = { id = { 9117911726, 9116642648 }, hoehe = 0.8, ersatz = { "schwer", 0.8, 0.5 } },
	fx_zerfall = { id = { 9114221264, 9114221862 }, hoehe = 1.3, laut = 1.5, ersatz = { "schwer", 1.3, 0.4 } },
	fx_prasseln = { id = { 9114221862, 9114221264 }, hoehe = 0.95, laut = 1.6, ersatz = { "schwer", 1, 0.3 } },
	fx_graben = { id = { 9114221862 }, hoehe = 0.62, laut = 1.5, ersatz = { "schwer", 0.6, 0.3 } },
	-- ===== Ende Block „Effekte überall“ =====
	-- ===== Anfang Block „Krieg“ (Knallton.luau, Raketenbild.luau, Rkfinale.luau) – Granaten und Explosionen überall: kn_ · nur Raketenkrieg: rk_ =====
	-- Alle Nummern: Konto ProSoundEffects, frei für jeden Spieler. Mit * = in diesem Spiel schon geprüft; die anderen sind nach der Beschreibung im Shop gewählt und
	-- im echten Studio noch nicht gehört. kn_ lädt jeder ganz zuletzt (T.fxLaden), rk_ erst mit dem ersten Raketenkrieg.
	kn_riss = { id = { 9116973350, 9116973593 }, laut = 1.1, ersatz = { "schwer", 1.2, 0.6 } }, -- * trockener, harter Schlag obenauf
	kn_druck = { id = { 9120769331 }, laut = 1.3, ersatz = { "schwer", 0.4 } }, -- * Druckwelle, fast nur Bass
	kn_splitter = { id = { 9114221264, 9114221862 }, hoehe = 1.35, laut = 1.6, ersatz = { "schwer", 1.5, 0.35 } }, -- * Splitter und Steinchen schlagen auf
	kn_hall = { id = { 9125484511, 9125484367 }, hoehe = 1.15, laut = 1.1, ersatz = { "knall", 0.35, 0.4 } }, -- * rollt draußen nach
	kn_geroell = { id = { 9118693818, 9114221862 }, laut = 1.4, ersatz = { "schwer", 1.3, 0.3 } }, -- loses Geröll, 1,6 s (zweite *): Es rieselt von der Decke
	kn_eis = { id = { 9114863352, 9119651814 }, laut = 1.5, ersatz = { "treffer", 2, 0.4 } }, -- Eiswürfel prasseln auf den Boden, 1,8 s (zweite *)
	kn_rollen = { id = { 9113652142, 9117911726 }, hoehe = 0.72, laut = 1.1, ersatz = { "leer", 0.8, 0.4 } }, -- kleine harte Dinge hüpfen und kommen zur Ruhe, 3,4 s (zweite *)
	kn_klingeln = { id = { 9113031196 }, hoehe = 0.9, laut = 0.5, ersatz = { "treffer", 2.4, 0.1 } }, -- hoher, dünner Ton: Die Ohren klingeln
	rk_grollen = { id = { 9113169432, 9113169435, 9113169264 }, laut = 1.6, ersatz = { "knall", 0.3, 0.5 } }, -- Artillerie aus der Ferne: dumpfes Wummern, 7 bis 20 s
	rk_kette = { id = { 9114362114, 9114361853 }, laut = 1.6, ersatz = { "knall", 0.7, 0.8 } }, -- mehrere dumpfe Schläge dicht hintereinander, 2,5 s
	rk_einsturz = { id = { 9113215872 }, laut = 1.6, ersatz = { "schwer", 0.35, 0.8 } }, -- Lawine aus schweren Brocken, 6 s
	rk_aechzen = { id = { 9119388404, 9116550501 }, laut = 1.5, ersatz = { "schwer", 0.3, 0.5 } }, -- dicker Stahl biegt sich, 8 und 2,4 s
	rk_ueberlast = { id = { 9113031196 }, hoehe = 0.62, laut = 0.9, ersatz = { "treffer", 0.6, 0.3 } }, -- schwillt an und steigt: Der Reaktor geht durch
	-- ===== Ende Block „Krieg“ =====
}
T.NEU = NEU
-- Zweitnamen für dieselben Töne
local ALIAS: { [string]: string } = { klick = "knopf", levelauf = "level", countdown = "zaehler", kisteAuf = "kiste" }
-- Übliche Lautstärke für T.spiele (sonst 0,5)
local LAUT: { [string]: number } = { klick = 0.35, hover = 0.15, kauf = 0.5, countdown = 0.4, kisteWackeln = 0.45, sieg = 0.6, niederlage = 0.6, levelauf = 0.6 }

-- Musik je Lage: Nummern der Reihe nach probiert (lädt eine nicht, kommt die nächste). Kein Ersatz: lieber still als falsch.
T.MUSIK = {
	lobby = { id = { 1842977007, 80257380636383 }, laut = 0.5 },
	match = { id = { 9043084382, 1846453412 }, laut = 0.3 },
	endspurt = { id = { 9038253407, 9038253327 }, laut = 0.45 },
	zombie = { id = { 1842639095, 1836325389 }, laut = 0.4 }, -- Welle läuft
	zombieruhe = { id = { 9039697788 }, laut = 0.35 }, -- zwischen den Wellen
	sieg = { id = { 1845456944, 1835278359 }, laut = 0.5 },
	niederlage = { id = { 1837115853 }, laut = 0.45 },
} :: { [string]: { id: { number }, laut: number } }
-- Umgebungsklang je Kartenwelt (Schlüssel wie in Daten.KARTEN[…].th), dazu Zombie-Nacht und Lobby
T.UMGEBUNG = {
	hall = { id = { 9112797280 }, laut = 0.22 }, neon = { id = { 9112759731 }, laut = 0.25 }, temple = { id = { 9112832311 }, laut = 0.22 },
	moon = { id = { 9119392620 }, laut = 0.25 }, ice = { id = { 9113286969 }, laut = 0.3 }, desert = { id = { 9114057128 }, laut = 0.28 },
	lava = { id = { 9119413402 }, laut = 0.28 }, port = { id = { 9112829678 }, laut = 0.28 }, sakura = { id = { 9116971178 }, laut = 0.22 },
	cave = { id = { 9112795463 }, laut = 0.28 }, roof = { id = { 9112784190 }, laut = 0.2 }, zmb = { id = { 9125440168 }, laut = 0.25 },
	lobby = { id = { 9112796599, 9112797280 }, laut = 0.14 }, -- Gießerei von innen; lädt sie nicht, kommt die bisherige Halle
} :: { [string]: { id: { number }, laut: number } }
local PORTAL_SUMMEN = 9112754557

T.TON_WEIT = 140 -- so weit hört man einen Schuss (Studs)
T.EINSCHLAG_WEIT = 40 -- so weit hört man eine Kugel einschlagen
T.SCHILD_WEIT = 100 -- so weit hört man das Schild eines anderen zerspringen
T.SCHRITT_WEIT = 45 -- so weit hört man Schritte

-- ---------- Lautstärke ----------
local function gruppe(name: string, laut: number): SoundGroup
	local g = Instance.new("SoundGroup")
	g.Name = name
	g.Volume = laut
	g.Parent = SoundService
	return g
end
local musikGruppe = gruppe("Musik", 0.5)
local effektGruppe = gruppe("Effekte", 1)
-- Alles, was in der Arena selbst klingt (Schüsse, Einschläge, Schritte, die eigene Waffe): Diese Gruppe bekommt den Nachhall der Karte (Klang.luau).
-- Meldungen und Knöpfe bleiben trocken. Sie hängt in „Effekte“, der Regler im Menü gilt also auch für sie.
local kampfGruppe = gruppe("Kampf", 1)
kampfGruppe.Parent = effektGruppe
T.effekte, T.kampf = effektGruppe, kampfGruppe
-- Ohne Angabe: nur lesen. Mit Angabe (0 … 1): einstellen.
function T.musikLaut(v: number?): number
	if v then musikGruppe.Volume = math.clamp(v, 0, 1) end
	return musikGruppe.Volume
end
function T.effektLaut(v: number?): number
	if v then effektGruppe.Volume = math.clamp(v, 0, 1) end
	return effektGruppe.Volume
end
-- Nächste Stufe für den Knopf im Menü: 100 → 75 → 50 → 25 → aus → 100
function T.leiser(v: number): number
	return if v <= 0.01 then 1 else math.max(0, math.ceil(v * 4 - 0.001) - 1) / 4
end
function T.prozent(v: number): string
	return if v <= 0.01 then "Aus" else math.floor(v * 100 + 0.5) .. " %"
end

-- ---------- Vorrat ----------
local lager = Instance.new("Folder")
lager.Name = "TonVorrat"
lager.Parent = SoundService
local function vorlage(name: string, id: string, g: SoundGroup): Sound
	local s = Instance.new("Sound")
	s.Name = name
	s.SoundId = id
	s.Volume = 0.5
	s.SoundGroup = g
	s.Parent = lager
	return s
end
local standard: { [string]: Sound } = {}
for name, id in STANDARD do standard[name] = vorlage(name, id, effektGruppe) end

T.echteAn = true -- aus: nur Ersatztöne (für die Prüfungen)
local bereit: { [number]: Sound } = {} -- geladene echte Töne
local echteVorlage: { [number]: Sound } = {}
-- Lädt echte Töne vor; erst was wirklich da ist, wird gespielt. Gibt zurück, wie viele fehlen.
function T.vorladen(ids: { number }): number
	local liste: { Instance } = {}
	local nr: { [string]: number } = {}
	for _, id in ids do
		if not bereit[id] then
			local s = echteVorlage[id] or vorlage(tostring(id), "rbxassetid://" .. id, effektGruppe)
			echteVorlage[id] = s
			nr[s.SoundId] = id
			table.insert(liste, s)
		end
	end
	if #liste == 0 then return 0 end
	pcall(function()
		ContentProvider:PreloadAsync(liste, function(adresse: string, stand: Enum.AssetFetchStatus)
			local id = nr[adresse]
			if id and stand == Enum.AssetFetchStatus.Success then bereit[id] = echteVorlage[id] end
		end)
	end)
	local fehlt = 0
	for _, id in ids do
		if not bereit[id] then
			if echteVorlage[id].IsLoaded then bereit[id] = echteVorlage[id] else fehlt += 1 end
		end
	end
	return fehlt
end
function T.istBereit(id: number): boolean return bereit[id] ~= nil end
function T.aufnahme(id: number): Sound? return bereit[id] end -- die geladene Vorlage (Zmklang.luau macht sich eigene Kopien davon)
-- Einzelne Töne schon vor ihrem Auftritt laden (die des Raketenkriegs kommen sonst erst mit dessen erstem Match, der Truhenfilm braucht ein paar davon)
function T.nameVorladen(namen: { string })
	local ids: { number } = {}
	for _, n in namen do
		local e = NEU[n]
		for _, id in if e then e.id else {} do table.insert(ids, id) end
	end
	T.vorladen(ids)
end

-- Sucht den hochgeladenen Ton (in jedem Ordner „Toene“ in ReplicatedStorage; ohne Ton-Nummer zählt er nicht)
local gefunden: { [string]: Sound } = {} -- einmal gefunden, gemerkt (sonst liefe jeder Ton über alle Ordner)
function T.eigener(name: string): Sound?
	local g = gefunden[name]
	if g and g:IsDescendantOf(RS) then return g end
	for _, o in RS:GetChildren() do
		if o.Name == "Toene" then
			local s = o:FindFirstChild(name)
			if s and s:IsA("Sound") and s.SoundId ~= "" then
				gefunden[name] = s
				return s
			end
		end
	end
	return nil
end

-- ---------- Geräusche ----------
-- Ohne eigene Aufnahme: der kurze Glockenton, den Roblox mitbringt (Spielereien: Melodien, Uhren, Glocken)
local EINGEBAUT: { [string]: any } = { fx_ping = { id = {} :: { number }, ersatz = { "treffer", 1, 0.5 } } }
local laufend = 0 -- Töne, die gerade klingen
function T.zahl(): number return laufend end -- für die Prüfungen
-- Stimmen reihum statt bei jedem Ton eine neue Kopie: Ein Schrotschuss mit acht Treffern ließ sonst neun Töne auf einmal entstehen,
-- im Gefecht lagen 60–90 davon herum. Je Name bis zu 8 Stimmen für Schüsse, 4 für alles andere; die älteste fängt von vorn an.
local stimmen: { [string]: { quelle: string, liste: { Sound }, nr: number } } = {}
local KURZ: { [string]: boolean } = { kling = true, treffer = true, kopftreffer = true, einschlag = true, schaden = true, schild = true, leer = true, magRein = true, durchladen = true, patrone = true, pumpe = true,
	fw_knall = true, fw_bass = true, kn_riss = true, kn_druck = true } -- im Finale platzen acht Sterne in anderthalb Sekunden: Je vier Sekunden gezählt, verdrängten sie ihr eigenes Prasseln und alle fx_-Töne der Halle
-- Leise Nebengeräusche zählen beim Gedränge nicht mit (sonst verdrängten Schritte die Schüsse) und fallen dort selbst weg
local NEBEN: { [string]: boolean } = { schritt = true, hover = true, zombie_laut = true, patrone = true, rk_truemmer = true, rk_flak = true, rk_fern = true,
	ab_glut = true, ab_konfetti = true, ab_blasen = true, ab_gold = true, ab_frost = true, fw_steigen = true, fw_fern = true, fw_prasseln = true,
	rk_presse = true, rk_dampf = true, rk_lift = true, rk_schrott = true,
	kn_splitter = true, kn_hall = true, kn_geroell = true, kn_rollen = true, kn_eis = true, kn_klingeln = true, rk_aechzen = true }
for name in NEU do
	if string.sub(name, 1, 7) == "portal_" then KURZ[name] = true end -- laufen beim Matchstart viele zugleich hindurch, darf das keine Schüsse verdrängen
	if string.sub(name, 1, 3) == "fx_" then NEBEN[name] = true end -- Effekte überall: verdrängen im Gefecht nie einen Schuss
end
NEBEN.fx_ping = true
T.NEBEN = NEBEN -- für die Prüfungen
-- So viele Stimmen statt der üblichen vier: Acht Heuler schlagen in zwei Sekunden ein, keiner soll den vorigen abschneiden
local STIMMEN: { [string]: number } = { rk_klein = 8, rk_zisch = 8, fw_knall = 6, knall = 6, rk_einsturz = 2, rk_grollen = 3, rk_kette = 3 }
-- Raketenkrieg (client/Rkstimmung.luau setzt T.deckel je Grafik-Stufe): Klingen schon so viele, fallen die leisen Töne der Schlacht weg, ab dem 1,3-Fachen
-- alle, ab dem 1,6-Fachen auch die ganz großen Einschläge. Immer zu hören sind nur Alarm und Sirene. Schüsse, Treffer und Menüs gehören nicht dazu
T.deckel = nil :: number?
local ZEICHEN_TON: { [string]: boolean } = { rk_alarm = true, rk_sirene = true }
local WICHTIG_TON: { [string]: boolean } = { rk_bau = true, rk_turm = true, rk_schrott = true } -- fallen nicht schon weg, weil sie leise sind
local function deckelVoll(name: string, hoerbar: number): boolean
	local d = T.deckel
	if not d or laufend < d or string.sub(name, 1, 3) ~= "rk_" or ZEICHEN_TON[name] then return false end
	if name == "rk_titan" then return laufend >= d * 1.6 end -- die ganz großen Einschläge hört man auch noch, wenn alles andere schon schweigt
	return laufend >= d * 1.3 or (hoerbar < 0.35 and not WICHTIG_TON[name])
end
local IN_DER_ARENA: { [string]: boolean } = {
	knall = true, zerstoert = true, einschlag = true, rk_einschlag = true, schild = true, laden = true, geladen = true, leer = true, sprung = true, landung = true,
	schritt = true, rutschen = true, magRein = true, durchladen = true, patrone = true, pumpe = true, zombie_tot = true, zombie_laut = true, vorbei = true,
}
local schrittPause = 0
-- Zombiemodus: Solange hier Zmklang.luau steht, kommen Stöhnen, Schritte und Tod der Zombies von dort. Leer = alles wie bisher
T.zm = nil :: any
T.schussAb, T.zeichenAb = -9, -9 -- wann zuletzt geschossen wurde und ein Zeichen klang, das man nie überhören darf: Dann treten die Zombies zurück
local ZEICHEN: { [string]: boolean } = { kling = true, rk_alarm = true, geladen = true, leer = true }
-- Töne mit Ort (Schüsse und Explosionen der anderen): Jede Stimme hängt an einem eigenen Ankerpunkt in der Welt. Roblox macht den Ton
-- dann von selbst leiser, je weiter er weg ist, und legt ihn auf das richtige Ohr – man hört, woher geschossen wird.
-- Alle Ankerpunkte sitzen an einem einzigen unsichtbaren Klotz im Nullpunkt (ein Punkt ist viel billiger als ein eigener Klotz je Ton).
local tonKlotz: Part? = nil
local function tonAnker(): Attachment
	local k = tonKlotz
	if not k or not k.Parent then
		local neu = Instance.new("Part")
		neu.Name = "TonAnker"
		neu.Anchored, neu.CanCollide, neu.CanQuery, neu.CanTouch = true, false, false, false
		neu.Transparency = 1
		neu.Size = Vector3.new(1, 1, 1)
		neu.CFrame = CFrame.new(0, 0, 0)
		neu.Parent = workspace:FindFirstChild("Effekte") or workspace
		tonKlotz = neu
		k = neu
	end
	local a = Instance.new("Attachment")
	a.Name = "Ton"
	a.Parent = k
	return a
end

T.anker = tonAnker

-- name: aus TOENE, NEU oder ALIAS. tempo wirkt nicht auf eigene Töne des Besitzers (sie haben ihre Tonhöhe schon).
-- ort: Stelle in der Welt, von der der Ton kommt; weit: so weit ist er zu hören (sonst T.TON_WEIT). Ohne ort klingt er überall gleich (eigene Töne).
-- klangweg: eigene Gruppe (Knallton.luau: nah hart, fern dumpf); ohne Angabe Kampf oder Effekte wie immer.
-- Gibt zurück, was gespielt wurde (für Tests).
function T.ton(name0: string, tempo: number?, laut: number?, ort: Vector3?, weit: number?, klangweg: SoundGroup?): Sound?
	local name = ALIAS[name0] or name0
	local e = TOENE[name] or NEU[name] or EINGEBAUT[name]
	if not e then return nil end
	local schuss = string.sub(name, 1, 7) == "schuss_" or name == "rk_turm"
	local neben = NEBEN[name] == true
	-- Wie laut kommt er beim Spieler an? (Mit Ort rechnet Roblox das beim Abspielen selbst; hier nur, um unhörbare Töne zu sparen.)
	local hoerbar = laut or 0.5
	local reich = weit or T.TON_WEIT
	if ort then
		local cam = workspace.CurrentCamera
		local nah = if cam then math.clamp(1 - (cam.CFrame.Position - ort).Magnitude / reich, 0, 1) else 0.5
		if nah <= 0.05 then return nil end
		hoerbar *= nah
	end
	-- Im dichten Gefecht (viele Schüsse gleichzeitig) fallen leise (ferne) Schüsse weg: man hört sie ohnehin nicht, sie kosten aber Leistung
	-- (Schwelle 0,15: Schüsse der anderen kommen mit 0,35 an – nahe bleiben also hörbar, erst ab etwa 80 Studs fallen sie weg.)
	if laufend >= 16 and (neben or (schuss and hoerbar < 0.15)) then return nil end
	if deckelVoll(name, hoerbar) then return nil end
	if name == "rutschen" then schrittPause = os.clock() + 0.6 end
	if schuss and hoerbar > 0.12 then T.schussAb = os.clock() elseif ZEICHEN[name] then T.zeichenAb = os.clock() end

	local fach = if ort then name .. "@" else name -- Töne mit Ort haben eigene Stimmen (sie hängen an Ankerpunkten, die anderen am Tondienst)
	local hoechstens = STIMMEN[name] or (if schuss then 8 else 4)
	local v = stimmen[fach]
	local nr = (if v then v.nr else 0) % hoechstens + 1
	local s: Sound? = T.eigener(name)
	local quelle: string
	local t, l = 1, laut or 0.5
	if s then
		l *= 2 -- die Dateien sind leiser ausgesteuert als die Roblox-Standardtöne
		quelle = s.SoundId
	else
		if T.echteAn then
			-- die nächste Aufnahme, die schon geladen ist; der Ersatzton nur, wenn noch keine da ist
			for i = 0, #e.id - 1 do
				local b = bereit[e.id[(nr - 1 + i) % #e.id + 1]]
				if b then
					s = b
					break
				end
			end
		end
		if s then
			t = (e.hoehe or 1) * (tempo or 1)
			l *= e.laut or 1
			quelle = "echt"
		else
			s = standard[e.ersatz[1]]
			t = e.ersatz[2] * (tempo or 1)
			l *= e.ersatz[3] or 1
			quelle = "ersatz"
		end
	end
	if not v or v.quelle ~= quelle then
		-- anderer Ursprung (der echte Ton ist fertig geladen, ein eigener dazugekommen): alte Stimmen weg
		if v then
			for _, alt in v.liste do
				local anker = alt.Parent
				alt:Destroy()
				if anker and anker:IsA("Attachment") then anker:Destroy() end
			end
		end
		v = { quelle = quelle, liste = {}, nr = 0 }
		stimmen[fach] = v
		nr = 1
	end
	local v1 = v :: { quelle: string, liste: { Sound }, nr: number }
	v1.nr = nr
	local k = v1.liste[nr]
	if not k or not k.Parent or (ort ~= nil and not k.Parent.Parent) then
		if k then k:Destroy() end
		k = (s :: Sound):Clone()
		k.Name = name
		if ort then
			k.RollOffMode = Enum.RollOffMode.Linear -- gleichmäßig leiser bis zur Hörweite, wie bisher von Hand gerechnet
			k.RollOffMinDistance = 6
			k.Parent = tonAnker()
		else
			k.Parent = SoundService
		end
		v1.liste[nr] = k
	end
	if ort then
		local anker = k.Parent
		if anker and anker:IsA("Attachment") then anker.Position = ort end -- der Klotz liegt im Nullpunkt: Lage am Klotz = Lage in der Welt
		k.RollOffMaxDistance = reich
	end
	local weg = klangweg or (if ort or schuss or IN_DER_ARENA[name] then kampfGruppe else effektGruppe)
	if k.SoundGroup ~= weg then k.SoundGroup = weg end
	k.PlaybackSpeed = t
	k.Volume = math.clamp(l, 0, 3)
	k.TimePosition = 0
	k:Play()
	if not neben then
		-- Wie lange zählt der Ton als „läuft“? Kurze Klicks (Treffer, Einschlag) nur kurz – sonst hielten sie den Zähler im Gefecht
		-- dauernd über der Grenze, und genau dann fielen die fernen Schüsse weg.
		local dauer = if schuss then 1.6 elseif KURZ[name] then 0.6 else 4
		laufend += 1
		task.delay(dauer, function() laufend -= 1 end)
	end
	return k
end

-- Ton an einem bewegten Teil (Rakete, Brandfeld): Er fliegt mit, wird mit der Entfernung leiser und verschwindet mit dem Teil. Kein Ersatzton –
-- solange die Aufnahme noch lädt, bleibt es still (ein falscher Ton flöge sonst sekundenlang mit).
-- Gibt den Ton zurück, dazu seine Grund-Tonhöhe und Grund-Lautstärke: Der Aufrufer darf beides laufend ändern (fallendes Pfeifen).
function T.anTeil(name: string, teil: Instance, laut: number, weit: number, schleife: boolean?, tempo: number?): (Sound?, number, number)
	local e = TOENE[name] or NEU[name]
	local v: Sound? = if e then T.eigener(name) else nil
	local t, l = 1, laut * 2
	if e and not v and T.echteAn then
		local ab = math.random(#e.id)
		for i = 0, #e.id - 1 do
			v = bereit[e.id[(ab + i - 1) % #e.id + 1]]
			if v then break end
		end
		t, l = (e.hoehe or 1) * (tempo or 1), laut * (e.laut or 1)
	end
	if not v then return nil, 1, 0 end
	local s = v:Clone()
	s.Name = name
	s.SoundGroup = kampfGruppe
	s.RollOffMode = Enum.RollOffMode.Linear
	s.RollOffMinDistance = 8
	s.RollOffMaxDistance = weit
	s.Looped = schleife == true
	s.PlaybackSpeed = t
	s.Volume = math.clamp(l, 0, 3)
	s.Parent = teil
	s:Play()
	return s, t, l
end

-- Einfacher Aufruf für alle anderen Teile des Spiels: Ton.spiele("kauf"), Ton.spiele("medaille"), Ton.spiele("kisteAuf", ort)
-- Fast jeder Menü-Knopf meldet seinen Klick doppelt: hier von selbst (knopfTon) und noch einmal in seiner Aktion (W.klang). Zu hören ist nur der erste.
local klickAb = -1
function T.spiele(name: string, wo: (Vector3 | BasePart)?): Sound?
	if name == "klick" then
		local jetzt = os.clock()
		if jetzt - klickAb < 0.05 then return nil end
		klickAb = jetzt
	end
	local ort: Vector3? = nil
	if typeof(wo) == "Vector3" then ort = wo :: Vector3 elseif wo then ort = (wo :: BasePart).Position end
	return T.ton(name, 1, LAUT[name] or 0.5, ort)
end

-- ---------- Musik und Umgebungsklang ----------
-- Eine Spur spielt immer nur ein Stück; wechselt die Lage, wird weich übergeblendet. Das alte Stück wird danach weggeräumt.
type Spur = { name: string?, sound: Sound?, gruppe: SoundGroup, liste: { [string]: { id: { number }, laut: number } }, blende: number }
local musik: Spur = { name = nil, sound = nil, gruppe = musikGruppe, liste = T.MUSIK, blende = 2.5 }
local umgebung: Spur = { name = nil, sound = nil, gruppe = effektGruppe, liste = T.UMGEBUNG, blende = 3 }
local EINMAL: { [string]: boolean } = { sieg = true } -- kurze Stücke, laufen nur einmal durch

local function ausblenden(s: Sound, sek: number)
	TweenService:Create(s, TweenInfo.new(sek), { Volume = 0 }):Play()
	task.delay(sek + 0.1, function() s:Destroy() end)
end
local function auflegen(sp: Spur, name: string, nr: number)
	local e = sp.liste[name]
	local id = e.id[nr]
	if not id then return end
	local s = Instance.new("Sound")
	s.Name = "Stueck_" .. name
	s.SoundId = "rbxassetid://" .. id
	s.Looped = not EINMAL[name]
	s.Volume = 0
	s.SoundGroup = sp.gruppe
	s.Parent = SoundService
	sp.sound = s
	s:Play()
	TweenService:Create(s, TweenInfo.new(sp.blende), { Volume = e.laut }):Play()
	-- Lädt das Stück nicht, kommt das nächste der Liste
	task.delay(12, function()
		if sp.sound == s and not s.IsLoaded then
			s:Destroy()
			sp.sound = nil
			auflegen(sp, name, nr + 1)
		end
	end)
end
local function wechseln(sp: Spur, name: string?)
	if sp.name == name then return end
	sp.name = name
	local alt = sp.sound
	sp.sound = nil
	if alt then ausblenden(alt, sp.blende) end
	if name and sp.liste[name] then auflegen(sp, name, 1) end
end
function T.musikJetzt(): (string?, Sound?) return musik.name, musik.sound end
function T.umgebungJetzt(): (string?, Sound?) return umgebung.name, umgebung.sound end

local weltVon: { [string]: string } = {}
for _, k in D.KARTEN do weltVon[k.n] = k.th end
weltVon[D.RAKETENKARTE.n] = D.RAKETENKARTE.th

-- Welche Musik und welcher Umgebungsklang passen zum Stand des Servers?
function T.lageAus(s: any): (string, string)
	if s.phase == "spiel" then
		if s.modus == "zm" then return if (s.zombies or 0) > 0 then "zombie" else "zombieruhe", "zmb" end
		-- Klassik hat nur eine Uhr je Runde, kein Match-Ende nach Uhr
		local schluss = (not s.ohneUhr and s.modus ~= "kl" and (s.rest or 999) <= 30) or (type(s.mehr) == "table" and s.mehr.schluss == true)
		return if schluss then "endspurt" else "match", weltVon[s.karte] or "hall"
	elseif s.phase == "ende" then
		local welt = if s.modus == "zm" then "zmb" else weltVon[s.karte] or "hall"
		if s.ergebnis then return if s.ergebnis.sieg then "sieg" else "niederlage", welt end
		return musik.name or "match", welt
	end
	return "lobby", "lobby"
end

-- Portale in der Lobby summen leise (Töne hängen an ihren Scheiben und verschwinden mit der Lobby). Sieben zugleich wären ein Brei: Zu hören sind nur
-- die zwei nächsten. Ein- und ausgeblendet wird über die Reichweite – Lautstärke und Tonhöhe gehören dem Portal selbst (Portalbild.luau).
local portale: { Sound } = {}
local laut: { [Sound]: boolean } = {}
T.SUMMEN = 2 -- so viele Portale summen höchstens zugleich
T.SUMMWEIT = 40 -- so weit hört man eines
-- Ist dieses Portal gerade dran? nil: kennt dieses Modul nicht. So entscheidet nur eine Stelle, welche zwei summen (Portalbild.luau fragt hier nach)
function T.summt(s: Sound): boolean? return if table.find(portale, s) then laut[s] == true else nil end
local function portaleSummen(an: boolean)
	for i = #portale, 1, -1 do
		local s = portale[i]
		if not an or not s.Parent or not s:IsDescendantOf(workspace) then
			laut[s] = nil
			s:Destroy()
			table.remove(portale, i)
		end
	end
	if not an then return end
	local lobby = workspace:FindFirstChild("Lobby")
	if not lobby then return end
	-- Die Halle kommt stückweise an: Bei jedem Stand wird nachgerüstet, was noch nicht summt. (Nur die Kinder der Lobby, dort stehen die Scheiben; sind alle da, ist Ruhe)
	if #portale >= #Regeln.PORTALE then return end
	for _, t in lobby:GetChildren() do
		if t.Name == "PortalScheibe" and t:IsA("BasePart") and not t:FindFirstChild("PortalSummen") then
			local s = Instance.new("Sound")
			s.Name = "PortalSummen"
			s.SoundId = "rbxassetid://" .. PORTAL_SUMMEN
			s.Looped = true
			s.Volume = 0.25
			s.PlaybackSpeed = 0.8 + #portale % 4 * 0.09 -- Nachbarn klingen verschieden, keines pfeift
			s.RollOffMode = Enum.RollOffMode.Linear
			s.RollOffMinDistance = 8
			s.RollOffMaxDistance = 8.1 -- noch stumm: T.summenNah holt die nächsten dazu
			s.SoundGroup = effektGruppe
			s.Parent = t
			table.insert(portale, s)
		end
	end
end

-- Die nächsten zwei Portale summen, die anderen schweigen. Ein Wechsel erst, wenn ein anderes deutlich näher ist (sonst pendelt es genau dazwischen)
function T.summenNah(ohr: Vector3)
	if #portale == 0 then return end
	type Nah = { s: Sound, weit: number }
	local l: { Nah } = {}
	for _, s in portale do
		local t = s.Parent
		if t and t:IsA("BasePart") then table.insert(l, { s = s, weit = (t.Position - ohr).Magnitude - (if laut[s] then 4 else 0) }) end
	end
	table.sort(l, function(a: Nah, b: Nah) return a.weit < b.weit end)
	for i, x in l do
		local an = i <= T.SUMMEN and x.weit < T.SUMMWEIT + 10
		if an == (laut[x.s] == true) then continue end
		laut[x.s] = if an then true else nil
		if an then x.s:Play() end
		local w = TweenService:Create(x.s, TweenInfo.new(0.6), { RollOffMaxDistance = if an then T.SUMMWEIT else 8.1 })
		if not an then
			w.Completed:Connect(function()
				if not laut[x.s] then x.s:Stop() end
			end)
		end
		w:Play()
	end
end

local rkGeladen = false
-- [B] Zombies: Diese Töne brauchen die Orte zum Kaufen und die Granaten (ZmOrte.luau, Wurf.luau); geladen erst, wenn ein Zombie-Match beginnt
T.ZM_TOENE = { "rk_klack", "rk_luke", "rk_dampf", "rk_truemmer", "rk_emp", "rk_blitz", "rk_flak", "rk_zisch", "rk_druck", "rk_feuer" }
local zmGeladen = false
function T.stand(s: any)
	if type(s) ~= "table" then return end
	if s.modus == "rk" and not rkGeladen then
		rkGeladen = true
		local ids: { number } = {}
		for name, e in NEU do
			if string.sub(name, 1, 3) == "rk_" then
				for _, id in e.id do table.insert(ids, id) end
			end
		end
		task.spawn(function()
			for _ = 1, 3 do -- schlechtes Netz: noch zweimal versuchen
				if T.vorladen(ids) == 0 then break end
				task.wait(15)
			end
		end)
	end
	if s.modus == "zm" and not zmGeladen and not rkGeladen then -- [B]
		zmGeladen = true
		local ids: { number } = {}
		for _, name in T.ZM_TOENE do
			for _, id in NEU[name].id do table.insert(ids, id) end
		end
		task.spawn(T.vorladen, ids)
	end
	local m, u = T.lageAus(s)
	wechseln(musik, m)
	wechseln(umgebung, u)
	portaleSummen(s.phase == "pause")
	-- (Die Klicks zu „3 – 2 – 1“ kommen aus Ansage.herunterzaehlen, zusammen mit der Zahl: hier noch einmal klänge jeder doppelt)
end

-- ---------- Schritte ----------
type Laeufer = { figur: Model, wurzel: BasePart, hum: Humanoid, zombie: boolean, ort: Vector3, weg: number, laut: number, regung: number }
local laeufer: { [Model]: Laeufer } = {}
local suchAb, taktAb, letzterTakt = 0, 0, 0
-- Auf Blech klingt derselbe Tritt heller, auf Schnee, Sand und Gras dumpfer und leiser: { Tonhöhe, Lautstärke }
local WEICH, BLECH, HOLZ = { 0.76, 0.75 }, { 1.2, 1.05 }, { 0.9, 1.1 }
T.BODEN = {
	[Enum.Material.Snow] = WEICH, [Enum.Material.Sand] = WEICH, [Enum.Material.Grass] = WEICH, [Enum.Material.LeafyGrass] = WEICH, [Enum.Material.Ground] = WEICH,
	[Enum.Material.Mud] = WEICH, [Enum.Material.Leather] = WEICH, [Enum.Material.Carpet] = WEICH, -- Leather = Stoff (Säcke, Planen, Polster), Carpet = Teppich und Fell
	[Enum.Material.Metal] = BLECH, [Enum.Material.DiamondPlate] = BLECH, [Enum.Material.CorrodedMetal] = BLECH, [Enum.Material.Foil] = BLECH,
	[Enum.Material.Wood] = HOLZ, [Enum.Material.WoodPlanks] = HOLZ,
} :: { [Enum.Material]: { number } }
-- Karten mit neuem Aussehen (shared/Kartenbild.luau) dürfen den Klang ihrer Stoffe selbst angeben
function T.klang(stoff: Enum.Material): { number }
	local karte = workspace:FindFirstChild("Karte")
	local bild = Kartenbild.fuer(if karte then karte:GetAttribute("Bild") :: string? else nil)
	return bild and bild.schritt and bild.schritt[stoff] or T.BODEN[stoff] or { 1, 1 }
end
-- Der Klang kommt vom neuen Stoff, die Lautstärke vom alten: Wie weit man Gegner hört, gehört zum Spiel. Derselbe Stoff kann auf einer Karte vorher zweierlei gewesen
-- sein (eine Holzkiste, die Blech war, neben echtem Holz), darum steht der alte Name am Block selbst
function T.klangAuf(block: BasePart?, stoff: Enum.Material): { number }
	local k = T.klang(stoff)
	if not block then return k end -- Karte wie bisher, oder nichts gefunden
	local alt = block:GetAttribute(Kartenbild.TRITT) :: string?
	return { k[1], (T.BODEN[if alt then (Enum.Material :: any)[alt] else stoff] or { 1, 1 })[2] }
end
local unten = RaycastParams.new()
unten.FilterType = Enum.RaycastFilterType.Exclude
-- Auf welchem Block steht die Figur? Nur auf Karten mit neuem Aussehen gefragt
function T.unterMir(figur: Model, p: Vector3): BasePart?
	local karte = workspace:FindFirstChild("Karte")
	if not karte or not karte:GetAttribute("Bild") then return nil end
	unten.FilterDescendantsInstances = { figur }
	local r = workspace:Raycast(p, Vector3.new(0, -9, 0), unten)
	return if r then r.Instance :: BasePart else nil
end
local boden = { 1, 1 } -- worauf der Spieler gerade steht; die anderen laufen fast immer auf demselben Boden
local SCHRITT = 5.6 -- Studs je Schritt: 3 je Sekunde beim Gehen, 4 im Sprint
local function eigenerSchritt(tempo: number)
	if os.clock() < schrittPause then return end
	T.ton("schritt", boden[1] * (0.94 + math.random() * 0.12), 0.12 * boden[2] * (if tempo < 11 then 0.4 else 1)) -- geduckt schleicht man
end
-- Mit der Waffe in der Hand gibt sie den Takt vor (Haltung.luau): Der Schritt klingt genau dann, wenn sie im Bild absinkt.
-- Solange zählt dieses Modul die eigenen Schritte nicht selbst.
local taktBis = 0
function T.takt() taktBis = os.clock() + 0.25 end
function T.tritt(tempo: number) eigenerSchritt(tempo) end

-- Ein Roboter, den Regung.luau bewegt, setzt genau jetzt einen Fuß auf: Schritt und Bild gehören zusammen (sonst zählt „schritte“ den Weg)
function T.fuss(figur: Model, tempo: number, ort: Vector3)
	local f = laeufer[figur]
	if not f or f.hum.Health <= 0 then return end
	local jetzt = os.clock()
	f.regung = jetzt + 0.6
	if tempo < 3 then return end
	if figur == Players.LocalPlayer.Character then
		if jetzt >= taktBis then eigenerSchritt(tempo) end
	else
		T.ton("schritt", boden[1] * (0.94 + math.random() * 0.12), 0.4 * boden[2] * (if tempo < 11 then 0.4 else 1), ort, T.SCHRITT_WEIT)
	end
end

local function figurenSuchen()
	local da: { [Model]: boolean } = {}
	for _, m in workspace:GetChildren() do
		if m:IsA("Model") then
			local hum = m:FindFirstChildOfClass("Humanoid")
			local w = m.PrimaryPart
			if hum and w then
				da[m] = true
				if not laeufer[m] and m:GetAttribute("Boss") == nil then -- Bosse klingen anders (Bosston.luau)
					laeufer[m] = { figur = m, wurzel = w, hum = hum, zombie = m:GetAttribute("Zombie") == true, ort = w.Position, weg = 0, laut = os.clock() + 1 + math.random() * 5, regung = 0 }
				end
			end
		end
	end
	for m in laeufer do
		if not da[m] then laeufer[m] = nil end
	end
end

-- Zwanzigmal je Sekunde: Wer ist wie weit gegangen? (Weg statt Tempo: gilt auch für die Figuren der anderen)
local function schritte()
	local jetzt = os.clock()
	if jetzt < taktAb then return end
	local dt = math.max(jetzt - letzterTakt, 0.01)
	letzterTakt = jetzt
	taktAb = jetzt + 0.05
	if jetzt >= suchAb then
		suchAb = jetzt + 0.5
		figurenSuchen()
		local kamera = workspace.CurrentCamera
		if kamera then T.summenNah(kamera.CFrame.Position) end
	end
	local cam = workspace.CurrentCamera
	if not cam then return end
	local ohr = cam.CFrame.Position
	local ich = Players.LocalPlayer.Character
	for m, f in laeufer do
		local p = f.wurzel.Position
		local d = p - f.ort
		f.ort = p
		local eigen = m == ich
		if not eigen and (p - ohr).Magnitude > T.SCHRITT_WEIT then continue end
		local flach = Vector3.new(d.X, 0, d.Z).Magnitude
		local tempo = flach / dt
		if eigen and f.hum.FloorMaterial ~= Enum.Material.Air then boden = T.klangAuf(T.unterMir(m, p), f.hum.FloorMaterial) end
		local amBoden = if eigen then f.hum.FloorMaterial ~= Enum.Material.Air else math.abs(d.Y) / dt < 8
		-- flach > 8: versetzt (Neustart), kein Schritt
		if tempo > 3 and flach < 8 and amBoden and f.hum.Health > 0 then
			f.weg = if jetzt < f.regung then 0 else f.weg + flach -- seine Tritte meldet gerade Regung.luau
			if f.weg >= SCHRITT then
				f.weg = 0
				if eigen then
					if jetzt >= taktBis then eigenerSchritt(tempo) end
				elseif f.zombie and T.zm then
					T.zm.schritt(m, p - Vector3.new(0, 2, 0), tempo)
				else
					local hoehe = boden[1] * (if f.zombie then 0.75 else 1) * (0.94 + math.random() * 0.12)
					T.ton("schritt", hoehe, 0.4 * boden[2] * (if tempo < 11 then 0.4 else 1), p - Vector3.new(0, 2, 0), T.SCHRITT_WEIT)
				end
			end
		end
		if f.zombie and jetzt >= f.laut then
			f.laut = jetzt + 4 + math.random() * 6
			if f.hum.Health > 0 and not T.zm then T.ton("zombie_laut", 0.85 + math.random() * 0.3, 0.45, p, T.SCHRITT_WEIT) end
		end
	end
end

-- ---------- Knöpfe ----------
-- Jeder Knopf im Bildschirm-Menü klickt und tickt leise beim Darüberfahren – auch die anderer Module. Ausgenommen: die Kampf-Knöpfe
-- am Handy (unter „Hud“) und unsichtbare Flächen, die nur die Maus freigeben (Modal).
local hoverAb = 0
local function knopfTon(o: Instance)
	if not (o:IsA("TextButton") or o:IsA("ImageButton")) then return end
	local b = o :: GuiButton
	if b.Modal or b:FindFirstAncestor("Hud") then return end
	-- Viele Knöpfe bauen beim Drücken das Menü neu und verschwinden dabei samt ihrer Verbindungen. Loslassen (Maus, Finger) kommt davor,
	-- darum klickt es dort; Activated allein bleibt für Tastatur und Controller.
	local losgelassen = -1
	b.MouseButton1Up:Connect(function()
		losgelassen = os.clock()
		T.spiele("klick")
	end)
	b.Activated:Connect(function()
		if os.clock() - losgelassen > 0.2 then T.spiele("klick") end
	end)
	b.MouseEnter:Connect(function()
		local jetzt = os.clock()
		if jetzt < hoverAb then return end
		hoverAb = jetzt + 0.05
		T.spiele("hover")
	end)
end

-- ---------- Start ----------
-- Töne für die Effekte überall: zuletzt, wenn alles Wichtige da ist (fehlt einer, springt sein Ersatz ein)
function T.fxLaden()
	local ids: { number }, schon: { [number]: boolean } = {}, {}
	for name, e in NEU do
		if string.sub(name, 1, 3) == "fx_" or string.sub(name, 1, 3) == "kn_" then
			for _, id in e.id do
				if not schon[id] then
					schon[id] = true
					table.insert(ids, id)
				end
			end
		end
	end
	T.vorladen(ids)
end
function T.start()
	task.spawn(function()
		-- in Häppchen, das Wichtigste zuerst: Schüsse und Treffer, dann der Rest
		local dran: { number }, danach: { number } = {}, {}
		for name, e in TOENE do
			for _, id in e.id do table.insert(if string.sub(name, 1, 7) == "schuss_" or KURZ[name] then dran else danach, id) end
		end
		for name, e in NEU do
			if string.sub(name, 1, 3) == "rk_" or e.spaeter then continue end -- erst im Raketenkrieg (T.stand) oder auf Zuruf
			if string.sub(name, 1, 3) == "fx_" or string.sub(name, 1, 3) == "kn_" then continue end -- zuletzt (unten)
			for _, id in e.id do table.insert(if KURZ[name] then dran else danach, id) end
		end
		local fehlt = T.vorladen(dran) + T.vorladen(danach)
		T.fxLaden()
		if fehlt > 0 then
			-- schlechtes Netz beim Start: später noch einmal versuchen, bis dahin gelten die Ersatztöne
			task.wait(30)
			T.vorladen(dran)
			T.vorladen(danach)
		end
	end)
	Netz.holen("Stand").OnClientEvent:Connect(T.stand)
	-- Gekauft: Coins oder Juwelen werden weniger
	local coins, juwelen = nil :: number?, nil :: number?
	Netz.holen("Profil").OnClientEvent:Connect(function(p: any)
		if type(p) ~= "table" then return end
		local c, j = tonumber(p.coins), tonumber(p.gems)
		if (c and coins and c < coins) or (j and juwelen and j < juwelen) then T.spiele("kauf") end
		coins, juwelen = c, j
	end)
	local pg = Players.LocalPlayer:WaitForChild("PlayerGui")
	for _, o in pg:GetDescendants() do knopfTon(o) end
	pg.DescendantAdded:Connect(knopfTon)
	RunService:BindToRenderStep("BlechduellTon", Enum.RenderPriority.Last.Value, schritte)
end

return T
