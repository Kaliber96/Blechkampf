# Pistole, Desert Eagle und Blaster (Start-Waffe) – Maße nach WSPEC im Spiel (pistol rec .05/.06/.2 rz -.03, deagle .062/.078/.27 rz -.05)
import math
from w_teile import *
from w_gewehre import guard

def pistol():
    w = W()
    # Schlitten (Gehäuse): Oberseite bei y = .03 (= rh/2), Laufachse bei y = .0072
    w.a('shell', slab([(-.13, -.006), (-.13, .024), (-.123, .03), (.062, .03), (.07, .026), (.07, -.006)], .04, .0065, 3))
    w.a('shell', rbox((0, .0305, -.03), (.022, .0055, .18), .002, 1))                      # flache Mittelschiene oben
    # Lauf und Mündung
    w.a('metal', zcyl(0, .0072, -.152, -.128, .0078, 12))
    w.a('tip', zcyl(0, .0072, -.172, -.15, .0105, 14))
    w.a('dk', zcyl(0, .0072, -.1315, -.129, .0092, 12), 1)                                  # Öffnung im Schlitten
    # Rahmen mit Schienenabschnitt, Abzugsbügel, Abzug
    w.a('body', rbox((0, -.019, -.0275), (.034, .026, .1755), .005, 2))
    w.a('body', rbox((0, -.021, -.095), (.034, .02, .04), .005, 2))
    path = [Vector((0, y, z)) for (z, y) in ((-.07, -.03), (-.073, -.045), (-.064, -.0545), (-.04, -.0575), (-.016, -.0525), (-.0095, -.04), (-.0095, -.03))]
    w.a('body', tube(path, .0042, 8))
    w.a('dk', rot(rbox((0, -.04, -.0255), (.0075, .026, .008), .002, 1), 'X', .28), 1)       # Abzug
    # Griff (Zweitfarbe), nach hinten geneigt
    w.a('grip', slab([(.018, -.016), (.07, -.016), (.069, -.04), (.084, -.158), (.034, -.158), (.017, -.062)], .037, .008, 3))
    w.a('dk', rbox((0, -.06, .0775), (.02, .03, .004), .0015, 1), 1)                       # Griffrücken-Einlage
    # Magazin (Boden schaut unten heraus, wippt beim Nachladen)
    w.a('mag', slab([(.026, -.03), (.066, -.03), (.078, -.15), (.04, -.15)], .028, .002, 1))
    w.a('mag', rbox((0, -.1625, .0585), (.0385, .0125, .062), .004, 2))
    # Kimme, Korn, Rillen am Schlitten, Auswurffenster
    w.a('dk', rbox((0, .0345, -.118), (.006, .0075, .012), .0015, 1), 1)
    w.a('dk', rbox((-.0085, .0345, .058), (.009, .0065, .01), .0015, 1), 1)
    w.a('dk', rbox((.0085, .0345, .058), (.009, .0065, .01), .0015, 1), 1)
    for k in range(5):
        w.a('dk', rbox((0, .012, .0235 + k * .0075), (.0412, .021, .0028), .0008, 1), 1)
    w.a('dk', rbox((.0201, .018, -.02), (.0024, .0125, .048), .001, 1), 1)
    w.a('dk', rbox((-.0166, -.0155, -.0105), (.0045, .0075, .014), .0015, 1), 1)             # Verschlussfang
    w.a('dk', rbox((.0171, -.0205, -.1), (.0025, .007, .028), .001, 1), 1)                  # Schienenschlitze
    # Dornen am Griff (Rillen)
    for k in range(3):
        w.a('dk', rbox((.0188, -.082 - k * .02, .05 + k * .0045), (.002, .008, .026), .0008, 1), 1)
        w.a('dk', rbox((-.0188, -.082 - k * .02, .05 + k * .0045), (.002, .008, .026), .0008, 1), 1)
    return w, {'muz': -.19, 'be': -.15, 'cell': [.0193, -.019, -.045, .004, .011, .09]}

def deagle():
    w = W()
    # Schlitten: breit und eckig, Oberseite bei y = .039 (= rh/2), Laufachse bei y = .0094
    w.a('shell', slab([(-.185, -.008), (-.185, .03), (-.176, .039), (.07, .039), (.085, .03), (.085, -.008)], .05, .006, 3))
    w.a('shell', rbox((0, .0405, -.056), (.028, .004, .2), .002, 1))
    # Lauf (kräftig, dreieckiger Block vorn) und Mündung
    w.a('metal', zcyl(0, .0094, -.225, -.18, .0165, 16))
    w.a('metal', rbox((0, .0236, -.21), (.026, .008, .05), .002, 1))
    w.a('tip', zcyl(0, .0094, -.25, -.223, .0215, 18))
    w.a('dk', ring(0, .0094, -.2252, .0215, .0125, .003, 18), 1)
    # Rahmen mit Hammerhaube, Abzugsbügel
    w.a('body', rbox((0, -.026, -.047), (.048, .032, .228), .006, 2))
    w.a('body', rbox((0, -.022, -.172), (.048, .028, .052), .006, 2))
    path = [Vector((0, y, z)) for (z, y) in ((-.1, -.04), (-.104, -.056), (-.094, -.0665), (-.055, -.07), (-.025, -.0645), (-.019, -.05), (-.019, -.04))]
    w.a('body', tube(path, .0052, 8))
    w.a('dk', rot(rbox((0, -.05, -.054), (.0085, .03, .009), .002, 1), 'X', .28), 1)
    # Griff (breit), Magazin
    w.a('grip', slab([(.03, -.022), (.088, -.022), (.088, -.04), (.103, -.19), (.046, -.19), (.03, -.07)], .05, .01, 3))
    w.a('dk', rbox((0, -.09, .0985), (.03, .07, .004), .002, 1), 1)
    w.a('mag', slab([(.04, -.04), (.08, -.04), (.096, -.18), (.05, -.18)], .034, .002, 1))
    w.a('mag', rbox((0, -.1935, .0725), (.05, .0135, .066), .005, 2))
    # Zielhilfe: Korn und Kimme auf der Schiene, Auswurf, Rillen
    w.a('dk', rbox((0, .0455, -.165), (.008, .0085, .016), .0015, 1), 1)
    w.a('dk', rbox((0, .0445, .062), (.026, .0065, .014), .0015, 1), 1)
    for k in range(9):
        w.a('dk', rbox((0, .0412, -.17 + k * .0215), (.0275, .0016, .005), .0006, 1), 1)
    for k in range(6):
        w.a('dk', rbox((0, .017, .0325 + k * .0085), (.0512, .026, .003), .0008, 1), 1)
    w.a('dk', rbox((.0252, .02, -.03), (.0024, .0165, .07), .001, 1), 1)
    w.a('dk', rbox((.0246, -.0225, -.11), (.0026, .009, .036), .001, 1), 1)
    for k in range(3):
        w.a('dk', rbox((.0252, -.09 - k * .026, .064 + k * .005), (.002, .008, .034), .0008, 1), 1)
        w.a('dk', rbox((-.0252, -.09 - k * .026, .064 + k * .005), (.002, .008, .034), .0008, 1), 1)
    return w, {'muz': -.27, 'be': -.248, 'cell': [.0253, -.026, -.06, .004, .014, .12]}

def blaster():
    """Start-Waffe: wuchtige Strahlenpistole (Körper .09 × .1 × .34, Lauf .26 lang). Rolle gl = leuchtend rot (ohne Skin)"""
    w = W()
    by = .01
    # Körper (dunkel), Deckel (Stahl, nimmt das Muster des Skins), Seitenkasten
    w.a('body', slab([(-.17, -.04), (-.17, .03), (-.15, .05), (.1, .05), (.17, .012), (.17, -.05), (-.1, -.05)], .09, .014, 3))
    w.a('shell', slab([(-.09, .038), (-.09, .07), (-.07, .096), (.12, .096), (.152, .072), (.152, .038)], .1, .012, 3))
    w.a('grip', rbox((.058, 0, -.02), (.026, .034, .18), .008, 2))
    w.a('grip', rbox((-.058, 0, -.02), (.026, .034, .18), .008, 2))
    w.a('grip', rbox((0, -.03, -.19), (.066, .04, .08), .006, 2))
    # Kühlrippen hinten auf dem Deckel
    for i in range(4):
        w.a('shell', rbox((0, .092, .125 - i * .03), (.104, .02, .012), .003, 1), 1)
    # Lauf mit Spulenringen, Leuchtring und Mündung
    w.a('metal', zcyl(0, by, -.4, -.14, .024, 20))
    for z in (-.19, -.25, -.31):
        w.a('metal', ring(0, by, z, .0335, .022, .014, 22), 1)
    w.a('gl', ring(0, by, -.378, .0345, .0255, .008, 22))
    w.a('tip', zcyl(0, by, -.4325, -.3875, .032, 20))
    w.a('dk', zcyl(0, by, -.4385, -.4325, .02, 16), 1)
    # Griff (dunkel), Abzugsbügel, Griffboden
    w.a('grip', slab([(.05, -.04), (.115, -.04), (.115, -.14), (.052, -.15)], .05, .012, 3))
    w.a('metal', slab([(.046, -.146), (.118, -.138), (.12, -.158), (.05, -.166)], .058, .005, 2), 1)
    guard(w, 'body', -.03, .052, -.05, -.088, .0045)
    w.a('metal', rot(rbox((0, -.068, 0.012), (.007, .026, .008), .002, 1), 'X', .35), 1)
    # Visierblock mit Leuchtpunkt, seitliche Lüftungsschlitze
    w.a('grip', rbox((0, .108, -.06), (.024, .03, .09), .006, 2))
    w.a('gl', rbox((0, .126, -.105), (.008, .008, .004), .001, 1), 1)
    for sx in (-1, 1):
        w.a('dk', rbox((sx * .0505, .075, .035), (.002, .012, .02), .0006, 1), 1)
    for k in range(3):
        w.a('dk', rbox((-.0455, .07, -.07 + k * .035), (.002, .009, .03), .0006, 1), 1)
    return w, {'muz': -.5, 'be': -.3875, 'cell': [.0715, 0, -.02, .016, .016, .16], 'stripe': [0, -.03, 0, .094, .016, .3]}

GUNS = {'pistol': pistol, 'deagle': deagle, 'blaster': blaster}
