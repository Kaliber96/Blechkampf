--!strict
-- Die Laute der Zombies: nur die Liste, gespielt werden sie von Zmklang.luau. Alle Aufnahmen stammen aus dem Roblox Creator Store vom Konto ProSoundEffects
-- (kostenlos, für jedes Spiel freigegeben); hinter jeder Nummer steht ihre Länge in Sekunden und ihr Name dort. Keine Aufnahme steht zweimal in der Liste:
-- Zusammen mit dem gemischten Stapel in Zmklang.luau hört man darum nie zweimal hintereinander denselben Laut.
-- hoehe: Tonhöhe von … bis (unter 1 = tiefer und langsamer), laut: Lautstärke, weit: so weit zu hören (Studs), rau: durch den Verzerrer,
-- rang: was bei vollen Stimmen verdrängt (0 Schritte, 1 Stöhnen, 2 nah und wichtig, 3 Schreie, 4 der Biss in den Spieler)
return {
	-- Umherlaufen: Stöhnen und Röcheln, je Art eigene Kehlen
	murren1 = { hoehe = { 0.6, 0.78 }, laut = 0.62, weit = 85, rang = 1, rau = true, -- Schlurfer: feuchtes Röcheln
		{ 9114624343, 3.0 }, -- Goblin Growl 2
		{ 9114624510, 1.9 }, -- Goblin Growl 4
		{ 9114624768, 2.8 }, -- Goblin Growl 7
		{ 9114624774, 3.9 }, -- Goblin Growl 8
		{ 9114623923, 2.7 }, -- Goblin Croak 2
		{ 9116967597, 2.1 }, -- Monster Vocals 4
		{ 9116967303, 3.0 }, -- Monster Vocals 2
		{ 9116968241, 2.7 }, -- Monster Vocals 10
	},
	murren2 = { hoehe = { 0.78, 0.98 }, laut = 0.6, weit = 80, rang = 1, rau = true, -- Krabbler: Fauchen und Schnarren
		{ 9125475729, 1.6 }, -- Creature Vocal Spider Growl Belch Hiss Snarl
		{ 9125475724, 2.3 }, -- Creature Vocal Spider Growl Belch Hiss Snarl
		{ 9125476001, 2.9 }, -- Creature Vocal Spider Growl Belch Hiss Snarl
		{ 9113989919, 1.2 }, -- Creature Vocal Spider Hiss Exhale 1
		{ 9113991846, 2.5 }, -- Creature Vocal Spider Snarl Hiss Exhale 1
		{ 9113989724, 2.0 }, -- Creature Vocal Spider Growls 1
	},
	murren3 = { hoehe = { 0.58, 0.7 }, laut = 0.85, weit = 110, rang = 1, rau = true, -- Koloss: tiefes Grollen
		{ 9114628113, 3.0 }, -- Goliath Vocal Deep Growling Voice 15
		{ 9114628344, 4.5 }, -- Goliath Vocal Deep Growling Voice 16
		{ 9114628598, 2.5 }, -- Goliath Vocal Deep Growling Voice 20
		{ 9114628620, 2.7 }, -- Goliath Vocal Deep Growling Voice 21
		{ 9114629311, 1.9 }, -- Goliath Vocal Deep Growling Voice 28
		{ 9114630281, 3.0 }, -- Goliath Vocal Deep Growling Voice 46
	},
	murren4 = { hoehe = { 0.68, 0.84 }, laut = 0.62, weit = 85, rang = 1, rau = true, -- Zünder: gequältes Winseln
		{ 9125834102, 1.2 }, -- Robot Vocal Sci-Fi Tortured Vocalizations 1
		{ 9125831963, 1.7 }, -- Robot Vocal Sci-Fi Tortured Vocalizations 2
		{ 9125832577, 1.8 }, -- Robot Vocal Sci-Fi Tortured Vocalizations 3
		{ 9118504521, 1.9 }, -- Robot Vocal Sci-Fi Tortured Vocalizations 3
		{ 9125832669, 1.1 }, -- Robot Vocal Sci-Fi Tortured Vocalizations 3
		{ 9125831238, 3.2 }, -- Robot Vocal Sci-Fi Tortured Vocalizations 2
	},
	murren8 = { hoehe = { 0.6, 0.76 }, laut = 0.65, weit = 85, rang = 1, rau = true, -- Flicker: abgehacktes Stottern
		{ 9114625192, 1.6 }, -- Goblin Stutter 2
		{ 9114625189, 2.0 }, -- Goblin Stutter 3
		{ 9114625205, 1.5 }, -- Goblin Stutter 1
		{ 9114625381, 2.0 }, -- Goblin Stutter 4
	},
	murrenboss = { hoehe = { 0.44, 0.54 }, laut = 1.1, weit = 170, rang = 2, rau = true, -- Boss: Grollen, das man durch Wände hört
		{ 9114628633, 5.2 }, -- Goliath Vocal Deep Growling Voice 19
		{ 9114629534, 4.0 }, -- Goliath Vocal Deep Growling Voice 33
		{ 9116967076, 4.7 }, -- Monster Vocals 7
		{ 9116967966, 3.0 }, -- Monster Vocals 6
	},
	-- Nah dran oder er hat einen gesehen: aggressiv
	knurren1 = { hoehe = { 0.68, 0.84 }, laut = 0.85, weit = 65, rang = 1, rau = true,
		{ 9125855512, 2.5 }, -- Robot Voice Growls Aggressive Breathy Phasey
		{ 9125855997, 1.7 }, -- Robot Voice Growls Aggressive Breathy Phasey
		{ 9125855757, 2.2 }, -- Robot Voice Growls Aggressive Breathy Phasey
		{ 9125856005, 1.6 }, -- Robot Voice Growls Aggressive Breathy Phasey
		{ 9125855756, 2.3 }, -- Robot Voice Growls Aggressive Breathy Phasey
	},
	knurren2 = { hoehe = { 0.85, 1.05 }, laut = 0.8, weit = 65, rang = 1, rau = true,
		{ 9125475751, 1.2 }, -- Creature Vocal Spider Growl Belch Hiss Snarl
		{ 9125476000, 2.4 }, -- Creature Vocal Spider Growl Belch Hiss Snarl
		{ 9113989720, 1.3 }, -- Creature Vocal Spider Growls 2
		{ 9113989715, 1.5 }, -- Creature Vocal Spider Growls 3
	},
	knurren3 = { hoehe = { 0.56, 0.68 }, laut = 1.05, weit = 90, rang = 2, rau = true,
		{ 9114628321, 2.2 }, -- Goliath Vocal Deep Growling Voice 17
		{ 9114628357, 1.2 }, -- Goliath Vocal Deep Growling Voice 18
		{ 9114628815, 2.0 }, -- Goliath Vocal Deep Growling Voice 24
		{ 9116966503, 2.6 }, -- Monster Vocals 1
	},
	knurren4 = { hoehe = { 0.66, 0.8 }, laut = 0.85, weit = 65, rang = 1, rau = true, -- Zünder: er erstickt an seiner Glut
		{ 9125830985, 1.1 }, -- Robot Vocal Sci-Fi Tortured Vocalizations 2
		{ 9125855192, 2.4 }, -- Robot Voice Growls Aggressive Breathy Phasey
		{ 9114555843, 1.3 }, -- Gasp Trouble Breathing 4
		{ 9114556046, 1.5 }, -- Gasp Trouble Breathing 7
		{ 9114556822, 2.6 }, -- Gasp Trouble Breathing 5
	},
	-- Er entdeckt den Spieler und rennt los
	schrei1 = { hoehe = { 0.7, 0.84 }, laut = 1, weit = 130, rang = 3, rau = true,
		{ 9116965959, 2.5 }, -- Monster Vocals 14
		{ 9116966011, 2.4 }, -- Monster Vocals 15
		{ 9116966168, 2.0 }, -- Monster Vocals 16
		{ 9116965705, 2.0 }, -- Monster Vocals 10
	},
	schrei2 = { hoehe = { 0.76, 0.92 }, laut = 0.85, weit = 120, rang = 3, rau = true,
		{ 9118308291, 3.1 }, -- Robot Screams Intense Screeching Blasts 2
		{ 9125826321, 1.6 }, -- Robot Screams Intense Short Screeching Blast
		{ 9118308487, 1.9 }, -- Robot Screams Pig Squeals 1
		{ 9125474878, 1.8 }, -- Creature Screech Pterodactyl Vocals Screams
	},
	schrei3 = { hoehe = { 0.54, 0.64 }, laut = 1.2, weit = 150, rang = 3, rau = true, -- Koloss: reißendes Brüllen
		{ 9118185409, 3.5 }, -- Ripping Growl 5
		{ 9118185644, 3.6 }, -- Ripping Growl 8
		{ 9118185121, 3.3 }, -- Ripping Growl 2
		{ 9118185628, 3.7 }, -- Ripping Growl 7
	},
	schrei4 = { hoehe = { 0.78, 0.92 }, laut = 0.95, weit = 120, rang = 3, rau = true, -- auch, während er zündet
		{ 9118505898, 2.2 }, -- Robot Vocal Sci-Fi Tortured Vocalizations 9
		{ 9125834005, 3.2 }, -- Robot Vocal Sci-Fi Tortured Vocalizations 1
		{ 9125830571, 3.5 }, -- Robot Vocal Sci-Fi Tortured Vocalizations 1
	},
	-- Er schlägt zu
	angriff1 = { hoehe = { 0.72, 0.86 }, laut = 1, weit = 70, rang = 3, rau = true,
		{ 9125855755, 1.9 }, -- Robot Voice Growls Aggressive Breathy Phasey
		{ 9125850053, 2.1 }, -- Robot Voice Aggressive Growls Snarl Breathy
		{ 9125849695, 2.2 }, -- Robot Voice Aggressive Growls Snarl Breathy
		{ 9125849986, 1.4 }, -- Robot Voice Aggressive Growls Snarl Breathy
	},
	angriff2 = { hoehe = { 0.75, 0.95 }, laut = 1, weit = 70, rang = 3, -- Krabbler: Kiefer schnappen zu
		{ 9125467223, 0.8 }, -- Creature Bite Pterodactyl Crunch Flying Bug
		{ 9125467338, 0.8 }, -- Creature Bite Pterodactyl Crunch Flying Bug
		{ 9125466770, 0.6 }, -- Creature Bite Pterodactyl Crunch Flying Bug
		{ 9125466525, 0.6 }, -- Creature Bite Pterodactyl Crunch Flying Bug
	},
	angriff3 = { hoehe = { 0.5, 0.6 }, laut = 1.2, weit = 100, rang = 3, rau = true,
		{ 9116302309, 1.6 }, -- Lion Roar Short Blast Attack Angry Sharp 1
		{ 9116302323, 1.5 }, -- Lion Roar Short Blast Attack Angry Sharp 2
		{ 9116302511, 1.8 }, -- Lion Roar Short Blast Attack Angry Sharp 4
	},
	-- Er trifft den Spieler: nass und hart zugleich (zwei Lagen)
	biss = { hoehe = { 0.8, 0.95 }, laut = 1.1, weit = 60, rang = 4,
		{ 9119559518, 0.9 }, -- Squishy Bone Cracks 5
		{ 9119559825, 1.3 }, -- Squishy Bone Cracks 9
		{ 9119559740, 1.8 }, -- Squishy Bone Cracks 7
		{ 9119560180, 2.2 }, -- Squishy Bone Cracks 10
	},
	hieb = { hoehe = { 0.6, 0.72 }, laut = 1.2, weit = 60, rang = 4,
		{ 9113575982, 0.8 }, -- Boxing Hits 11
		{ 9113565905, 0.9 }, -- Boxing Hits 14
		{ 9113574518, 1.0 }, -- Boxing Hits 21
		{ 9113568908, 0.9 }, -- Boxing Hits 22
	},
	-- Der Spieler trifft ihn
	fleisch = { hoehe = { 0.75, 0.95 }, laut = 0.5, weit = 70, rang = 1,
		{ 9113542856, 0.8 }, -- Bone Cracks 23
		{ 9113542208, 0.6 }, -- Bone Cracks 8
		{ 9113542109, 0.6 }, -- Bone Cracks 4
		{ 9113542765, 0.9 }, -- Bone Cracks 20
		{ 9113542951, 1.0 }, -- Bone Cracks 25
	},
	schmerz = { hoehe = { 0.5, 0.64 }, laut = 0.75, weit = 75, rang = 2, rau = true,
		{ 9113988582, 0.8 }, -- Creature Vocal Pterodactyl Pained Screams 2
		{ 9113987782, 1.0 }, -- Creature Vocal Pterodactyl Death Shriek 1
		{ 9113988191, 0.9 }, -- Creature Vocal Pterodactyl Death Shriek 2
		{ 9113988192, 0.8 }, -- Creature Vocal Pterodactyl Death Shriek 1
		{ 9113989316, 1.0 }, -- Creature Vocal Pterodactyl Pained Screams 16
	},
	kopf = { hoehe = { 0.78, 0.92 }, laut = 1, weit = 90, rang = 3, -- schwerer Kopftreffer
		{ 9114788214, 1.8 }, -- Head Explode 1
		{ 9114788263, 1.6 }, -- Head Explode 2
		{ 9114788607, 2.2 }, -- Head Impact 1
		{ 9114788747, 2.9 }, -- Head Impact 2
	},
	-- Sein Ende
	tod1 = { hoehe = { 0.6, 0.74 }, laut = 0.9, weit = 100, rang = 3, rau = true,
		{ 9116965833, 2.5 }, -- Monster Vocals 12
		{ 9116966789, 3.3 }, -- Monster Vocals 3
		{ 9116968466, 1.2 }, -- Monster Vocals 13
		{ 9117361361, 3.4 }, -- Pigs Beast-Like Screams 8
		{ 9117361668, 3.9 }, -- Pigs Beast-Like Screams 1
		{ 9116966797, 4.1 }, -- Monster Vocals 4
	},
	tod2 = { hoehe = { 0.68, 0.85 }, laut = 0.85, weit = 100, rang = 3, rau = true,
		{ 9113988323, 1.4 }, -- Creature Vocal Pterodactyl Death Shriek 5
		{ 9113988331, 1.1 }, -- Creature Vocal Pterodactyl Death Shriek 3
		{ 9113988430, 2.1 }, -- Creature Vocal Pterodactyl Death Shriek 1
		{ 9113988071, 1.2 }, -- Creature Vocal Pterodactyl Death Shriek 7
	},
	tod3 = { hoehe = { 0.5, 0.6 }, laut = 1.2, weit = 140, rang = 3, rau = true,
		{ 9113987655, 4.0 }, -- Creature Vocal Huge Groan Spider Screech 1
		{ 9125842137, 3.9 }, -- Robot Vocals Deep Guttural Grunting Growling
		{ 9125841223, 3.0 }, -- Robot Vocals Deep Guttural Grunting Growling
	},
	tod4 = { hoehe = { 0.72, 0.86 }, laut = 0.9, weit = 100, rang = 3, rau = true,
		{ 9118505599, 3.8 }, -- Robot Vocal Sci-Fi Tortured Vocalizations 7
		{ 9125826410, 3.4 }, -- Robot Screams Intense Short Screeching Blast
		{ 9125824408, 2.4 }, -- Robot Screams Intense Short Screeching Blast
	},
	fall = { hoehe = { 0.7, 0.85 }, laut = 0.6, weit = 60, rang = 1, -- der Körper schlägt auf
		{ 9113480922, 1.6 }, -- Body Fall Wet Tile 1
		{ 9119228120, 1.5 }, -- Slug Body Fall 1
		{ 9113525391, 1.6 }, -- Body Impact 1
		{ 9113525487, 1.6 }, -- Body Impact 2
	},
	-- Schritte
	schritt1 = { hoehe = { 0.66, 0.84 }, laut = 0.34, weit = 42, rang = 0, -- schleifende Füße
		{ 9113597285, 1.6 }, -- Brush Scrub Rubbing On Wood Floor 5
		{ 9113597625, 1.5 }, -- Brush Scrub Rubbing On Wood Floor 10
		{ 9118253588, 0.9 }, -- Robot Footsteps On Concrete 10
		{ 9113597177, 1.5 }, -- Brush Scrub Rubbing On Wood Floor 3
		{ 9118252696, 0.9 }, -- Robot Footsteps On Concrete 1
		{ 9113597474, 1.7 }, -- Brush Scrub Rubbing On Wood Floor 7
		{ 9118253341, 0.9 }, -- Robot Footsteps On Concrete 8
	},
	schritt2 = { hoehe = { 0.8, 1.05 }, laut = 0.34, weit = 42, rang = 0, -- Krabbler: Krallen
		{ 9113983764, 1.0 }, -- Creature Mix Swarm Of Baby Spiders 2
		{ 9113983765, 0.6 }, -- Creature Mix Swarm Of Baby Spiders 3
		{ 9113983796, 0.9 }, -- Creature Mix Swarm Of Baby Spiders 4
	},
	stampf = { hoehe = { 0.58, 0.7 }, laut = 1, weit = 75, rang = 2, -- Koloss: jeder Tritt ein Schlag
		{ 9114165461, 1.2 }, -- Dragon Footsteps 5
		{ 9114166137, 1.2 }, -- Dragon Footsteps 18
		{ 9114166974, 1.4 }, -- Dragon Footsteps 31
		{ 9118240309, 1.6 }, -- Robot Footsteps Large Metal Clunks Heavy 3
		{ 9118241445, 1.5 }, -- Robot Footsteps Large Metal Clunks Heavy 16
	},
	-- Hereinklettern: erst arbeitet er am Einstieg, dann bricht er durch
	klopfen_fenster = { hoehe = { 0.75, 0.9 }, laut = 0.95, weit = 95, rang = 2, -- Hämmern an den Brettern
		{ 9120487631, 3.7 }, -- Wall Pound 5
		{ 9120487388, 2.9 }, -- Wall Pound 3
		{ 9120486740, 2.3 }, -- Wall Pound 6
		{ 9114149636, 1.9 }, -- Door Pounds 23
	},
	klopfen_schacht = { hoehe = { 0.72, 0.88 }, laut = 0.95, weit = 95, rang = 2, -- Poltern im Blech
		{ 9114207025, 5.4 }, -- Dumpster Rumble Recorded From Inside 3
		{ 9116623602, 3.5 }, -- Metal Drum Drag 1
		{ 9114203990, 3.7 }, -- Dumpster Bangs 1
	},
	klopfen_gully = { hoehe = { 0.7, 0.86 }, laut = 0.9, weit = 90, rang = 2, -- Scharren unter dem Deckel
		{ 9118665419, 1.9 }, -- Rock Scrape Deep Grinding Impacts 9
		{ 9116816549, 1.8 }, -- Metal Scrape Dragging Drain Pipe Concrete 1
		{ 9116816810, 1.8 }, -- Metal Scrape Dragging Drain Pipe Concrete 3
	},
	klopfen_haufen = { hoehe = { 0.7, 0.85 }, laut = 0.9, weit = 90, rang = 2, -- Schutt gerät in Bewegung
		{ 9125874341, 1.6 }, -- Rock Movement Large Stone Rattling In Place
		{ 9125874628, 1.5 }, -- Rock Movement Large Stone Rattling In Place
		{ 9125873468, 1.4 }, -- Rock Movement Large Stone Rattling In Place
		{ 9125873702, 2.1 }, -- Rock Movement Large Stone Rattling In Place
	},
	rohr = { hoehe = { 0.62, 0.78 }, laut = 0.85, weit = 90, rang = 2, rau = true, -- Gurgeln aus Schacht und Gully
		{ 9117391332, 2.9 }, -- Pipe Monster 1
		{ 9117391560, 3.9 }, -- Pipe Monster 2
		{ 9117390103, 2.4 }, -- Pipe Monster 5
		{ 9117391820, 2.5 }, -- Pipe Monster 6
	},
	kratzen = { hoehe = { 0.6, 0.75 }, laut = 0.7, weit = 75, rang = 1, -- Krallen auf Holz
		{ 9118839359, 1.6 }, -- Scraping Brisk Plastic Wood 13
		{ 9118838947, 1.1 }, -- Scraping Brisk Plastic Wood 8
		{ 9118839885, 2.6 }, -- Scraping Slow Scraping Plastic Wood Quall 7
		{ 9118839752, 1.3 }, -- Scraping Slow Scraping Plastic Wood Quall 5
		{ 9118840029, 2.9 }, -- Scraping Slow Scraping Plastic Wood Quall 8
	},
	bruch_fenster = { hoehe = { 0.78, 0.92 }, laut = 1, weit = 110, rang = 3,
		{ 9120801590, 1.6 }, -- Wood Break 1
		{ 9120803389, 2.2 }, -- Wood Break 3
		{ 9120965080, 2.0 }, -- Wood Splinter 1
	},
	bruch_schacht = { hoehe = { 0.7, 0.85 }, laut = 1, weit = 110, rang = 3,
		{ 9116635464, 2.2 }, -- Metal Grate Bbq Sized Grill 2
		{ 9116700611, 3.4 }, -- Metal Impacts 18
		{ 9119632615, 2.6 }, -- Steel Door 8
	},
	bruch_gully = { hoehe = { 0.66, 0.8 }, laut = 1, weit = 110, rang = 3,
		{ 9116621800, 2.9 }, -- Metal Drum 3
		{ 9116748148, 2.5 }, -- Metal Pipe Heavy Hollow Pipe Rolls Scrapes 1
		{ 9116700296, 3.4 }, -- Metal Impacts 15
	},
	bruch_haufen = { hoehe = { 0.66, 0.8 }, laut = 1, weit = 110, rang = 3,
		{ 9118617328, 0.8 }, -- Rock Impact Large Hit Scrape 3
		{ 9125874921, 2.9 }, -- Rock Movement Large Stone Rattling In Place
		{ 9125873932, 2.4 }, -- Rock Movement Large Stone Rattling In Place
	},
	-- Im Rücken des Spielers
	nacken = { hoehe = { 0.66, 0.8 }, laut = 1.1, weit = 32, rang = 2, rau = true, -- schweres Atmen
		{ 9118484905, 1.6 }, -- Robot Vocals 1
		{ 9118484986, 1.8 }, -- Robot Vocals 2
		{ 9118485067, 1.8 }, -- Robot Vocals 3
		{ 9118485234, 2.1 }, -- Robot Vocals 4
		{ 9118485352, 1.7 }, -- Robot Vocals 5
	},
	-- Eine Welle beginnt: ferner Chor
	chor = { hoehe = { 0.56, 0.72 }, laut = 0.9, weit = 230, rang = 3,
		{ 9114037509, 7.5 }, -- Demon Scream 1
		{ 9114037935, 7.8 }, -- Demon Scream 10
		{ 9120052193, 5.5 }, -- Timber Wolves Large Pack Sustained Howling 6
		{ 9120789931, 3.7 }, -- Wolf Howl Human-Like 2
		{ 9120789865, 3.6 }, -- Wolf Howl Human-Like 3
		{ 9120789588, 3.3 }, -- Wolf Howl Human-Like 1
		{ 9114567451, 7.7 }, -- Ghastly Screams 2
		{ 9125713501, 5.8 }, -- Nightmare Yelling Bursts Of Distorted Scream
	},
	chorschlag = { hoehe = { 0.6, 0.72 }, laut = 1, weit = 260, rang = 3,
		{ 9125484367, 5.1 }, -- Deep Hits Big Reverberant Booms Rumbling Tai
		{ 9125484526, 5.6 }, -- Deep Hits Big Reverberant Booms Rumbling Tai
	},
	-- Im Gebäude, leise
	fern = { hoehe = { 0.6, 0.8 }, laut = 0.5, weit = 170, rang = 1, -- ferne Schreie
		{ 9114568265, 7.4 }, -- Ghastly Screams 18
		{ 9114569607, 4.3 }, -- Ghastly Screams 15
		{ 9114567965, 5.3 }, -- Ghastly Screams 11
		{ 9125361248, 4.3 }, -- Animal Screeches Somewhat Reverberant Growly
		{ 9116455632, 5.5 }, -- Male Screams Int Parking Garage 2
		{ 9125714014, 8.9 }, -- Nightmare Yelling Bursts Of Distorted Vocals
	},
	knarren = { hoehe = { 0.6, 0.8 }, laut = 0.42, weit = 110, rang = 1,
		{ 9120838740, 5.0 }, -- Wood Door Creak Squeak 1
		{ 9120839010, 2.0 }, -- Wood Door Creak Squeak 2
		{ 9126263691, 1.9 }, -- Wood Groan Creak Opening Wood Chest Coffin 1
		{ 9116638731, 6.9 }, -- Metal Groans Twisting Creaking Movement 4
		{ 9116638438, 8.0 }, -- Metal Groans Twisting Creaking Movement 3
	},
	droehnen = { hoehe = { 0.5, 0.65 }, laut = 0.6, weit = 190, rang = 1,
		{ 9119388187, 4.7 }, -- Spacecraft Hull Buckle 21
		{ 9119387730, 4.6 }, -- Spacecraft Hull Buckle 16
		{ 9113134455, 4.7 }, -- Apartment Bumps 2
		{ 9125404340, 3.3 }, -- Boom Impact Deep Distant Thumping Hits Boomi
	},
	fluestern = { hoehe = { 0.64, 0.8 }, laut = 0.5, weit = 60, rang = 1,
		{ 9114228524, 2.3 }, -- Eerie Whispering Eerie Reverberant Demon 2
		{ 9114228578, 2.8 }, -- Eerie Whispering Eerie Reverberant Demon 4
		{ 9114228525, 6.9 }, -- Eerie Whispering Eerie Reverberant Demon 3
	},
} :: { [string]: any }
