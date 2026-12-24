-- Erzeugt von tools/raketen.py aus Blechduell.html – nicht von Hand ändern. Längen in Spiel-Einheiten (16 = 1 Stud).
local RK = {}
RK.RAKETEN = {  {id="spatz",n="Spatz",p=150,dmg=260,r=230,T=6,hp=1,d="Billig und schnell"},  {id="hammer",n="Hammer",p=450,dmg=800,r=300,T=9,hp=3,d="Schwerer Sprengkopf"},  {id="schwarm",n="Schwarm",p=500,dmg=150,r=170,T=7,hp=1,k=6,d="6 kleine Raketen – überlastet die Abwehr"},  {id="emp",n="EMP",p=350,dmg=0,r=520,T=6,hp=2,d="Legt Türme, Abwehr und Schild 12 s lahm"},  {id="titan",n="Titan",p=1500,dmg=2200,r=450,T=13,hp=6,d="Riesige Sprengkraft – großer Alarm"},  {id="tarn",n="Tarnkappe",p=500,dmg=600,r=250,T=7,hp=2,st=1,lo=0.55,d="Kein Alarm beim Gegner, Abwehr sieht sie spät"},  {id="robo",n="Robo-Kapsel",p=550,dmg=100,r=140,T=8,hp=3,rb=3,d="Landet in der Basis: 3 Kampfroboter greifen an"},  {id="inferno",n="Inferno",p=600,dmg=220,r=340,T=8,hp=3,fire=10,d="Setzt die Basis 10 s in Brand"},  {id="magnet",n="Magnet",p=400,dmg=120,r=260,T=7,hp=3,mg=0.5,d="Klaut je Gegner 50 % Schrott (bis 500)"},  {id="heuler",n="Heuler",p=150,dmg=45,r=110,T=7,hp=1,k=8,streu=330,abst=0.3,sp=22,lohn=5,kl=1,d="8 kleine Pfeif-Raketen – wenig Schaden, viel Krach"}}
RK.BAUWERKE = {  {id="tur",n="Geschützturm",p=250,hp=300,max=3,w=76,h=150,d="Schießt auf Gegner in der Nähe"},  {id="flak",n="Raketenabwehr",p=300,hp=380,max=2,w=84,h=170,d="Schießt anfliegende Raketen ab"},  {id="shd",n="Schildgenerator",p=450,hp=350,max=1,w=70,h=160,d="Schild um den Kern, lädt sich wieder auf"},  {id="mine",n="Schrottpresse",p=250,hp=320,max=2,w=84,h=140,d="+3 Schrott pro Sekunde"},  {id="rep",n="Reparatur",p=350,d="Kern +500 Leben (alle 30 s)"}}
RK.STUFEN = {   {p={400,700},hp={300,400,500}},   {p={450,750},hp={380,480,580}},   {p={400,700},hp={350,450,550}},   {p={350,550},hp={320,420,520}}}
RK.STAENDER_WAFFEN = {{wi=3,p=150,c="#5fd46a"},{wi=2,p=200,c="#5fd46a"},{wi=4,p=300,c="#3ab0ff"},{wi=5,p=300,c="#3ab0ff"},{wi=7,p=400,c="#b46bff"},{wi=8,p=450,c="#ffb02e"}}
RK.STAENDER_NAH = 95
RK.FEUER = {core=55,b=16,p=12,bot=25,tick=0.5}
RK.MAGNET_MAX = 500
RK.FUNKTURM = {r=320,T=7,inc=3,bonus=100,back=0.08,h=240}
RK.HEILEN = {p=1,min=20,cd=10,r=95}
RK.BAUWERK_SCHROTT = {150,60}
RK.EINKOMMEN = 5
RK.START = 300
RK.WIEDER = 5
RK.ZEIT = 720
RK.ENDSPURT = 240
RK.KERNBREITE = 220
RK.EMP = 12
RK.REPARATUR_PAUSE = 30
RK.REPARATUR = 500
RK.SCHROTT_MAX = 9999
RK.KERN_TEAM = 2500 -- mal 2 (Zweier-Teams) oder mal 3 (Dreier-Teams)
RK.KERN_ALLEIN = 4000
RK.TURM_TAKT = {0.5,0.38,0.3}
RK.TURM_WEIT = {650,650,820}
RK.TURM_SCHADEN = 6
RK.TURM_KUGELN_AUF_BAUTEN = 0.6
RK.ABWEHR_TAKT = {2.2,1.8,1.5}
RK.ABWEHR_TREFFER = {0.5,0.58,0.66}
RK.ABWEHR_WEIT = 1900 -- mal Kartenmaß
RK.ABWEHR_AB = 0.5 -- ab der Hälfte der Flugbahn
RK.TARN_AB = {0.8, 0.62} -- Tarnkappe sichtbar ab (ohne Radar, mit Radar)
RK.SCHILD = {600,900,1200}
RK.SCHILD_LADEN = {30,40,52}
RK.SCHILD_PAUSE = 6
RK.PRESSE = {3,5,7}
RK.ABSCHUSS = 50
RK.ABFANGEN = 40
RK.KERN_ZERSTOERT = {300, 5} -- Schrott, Punkte
RK.HAUFEN = {100, 140, 45, 85} -- Wert in der Mitte (von, bis), sonst (von, bis)
RK.HAUFEN_TAKT = {5, 9}
RK.HAUFEN_ZAHL = 6
RK.BAUTEN_ANTEIL = 0.4 -- Raketenschaden an Bauwerken
RK.STREUUNG = {70, 0, 190} -- Spatz, sonst, Schwarm
RK.ABSTAND = 0.22 -- Sekunden zwischen den Raketen eines Schwarms
RK.FLUG = {steig = 0.16, hoch = 520, bogen = 0.32, bogenMin = 650, bogenMax = 1600}
RK.KARTENMASS = 1.75
RK.BASEN = {{x=500,y=475,f=0.5187,slots={{830,544},{727,725},{805,331},{531,811},{614,157},{284,735}},silo={250,332},sp={{729,442},{588,689},{663,568}}},{x=6500,y=3900,f=-2.6229,slots={{6170,3831},{6273,3650},{6195,4044},{6469,3564},{6386,4218},{6716,3640}},silo={6750,4043},sp={{6271,3933},{6412,3686},{6337,3807}}},{x=6500,y=475,f=2.6229,slots={{6273,725},{6170,544},{6469,811},{6195,331},{6716,735},{6386,157}},silo={6750,332},sp={{6412,689},{6271,442},{6337,568}}},{x=500,y=3900,f=-0.5187,slots={{727,3650},{830,3831},{531,3564},{805,4044},{284,3640},{614,4218}},silo={250,4043},sp={{588,3686},{729,3933},{663,3807}}}}
RK.STAENDER = {{k=0,x=880,y=840},{k=0,x=6120,y=840},{k=0,x=880,y=3535},{k=0,x=6120,y=3535},{k=1,x=640,y=2188},{k=1,x=6360,y=2188},{k=2,x=2275,y=1240},{k=2,x=4725,y=1240},{k=2,x=2275,y=3135},{k=2,x=4725,y=3135},{k=3,x=3500,y=1250},{k=3,x=3500,y=3125},{k=5,x=3500,y=1790},{k=5,x=3500,y=2585},{k=4,x=3150,y=2188},{k=4,x=3850,y=2188}}
RK.SCHROTT = {{1250,375},{5750,375},{1250,4000},{5750,4000},{2063,413},{4938,413},{2063,3963},{4938,3963},{3063,413},{3938,413},{3063,3963},{3938,3963},{1413,1125},{5588,1125},{1413,3250},{5588,3250},{1950,1563},{5050,1563},{1950,2813},{5050,2813},{3025,2125},{3975,2125},{3025,2250},{3975,2250},{875,1400},{6125,1400},{875,2975},{6125,2975},{413,1825},{6588,1825},{413,2550},{6588,2550},{1663,2025},{5338,2025},{1663,2350},{5338,2350},{3200,1100},{3800,1100},{3200,3275},{3800,3275},{2613,750},{4388,750},{2613,3625},{4388,3625}}
return RK
