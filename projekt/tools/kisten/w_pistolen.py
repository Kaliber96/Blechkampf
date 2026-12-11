# Pistole, Desert Eagle und Blaster (Start-Waffe) – Maße nach WSPEC im Spiel (pistol rec .05/.06/.2 rz -.03, deagle .062/.078/.27 rz -.05)
import math
from w_teile import *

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
    w.a('grip', slab([(-.016, -.016), (.07, -.016), (.067, -.04), (.064, -.158), (.003, -.158), (-.009, -.062)], .037, .008, 3))
    w.a('dk', rbox((0, -.052, .0715), (.02, .02, .004), .0015, 1), 1)                       # Griffrücken-Einlage
    # Magazin (Boden schaut unten heraus, wippt beim Nachladen)
    w.a('mag', slab([(.004, -.03), (.058, -.03), (.056, -.15), (.006, -.15)], .028, .002, 1))
    w.a('mag', rbox((0, -.1625, .0315), (.0385, .0125, .066), .004, 2))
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
    for k in range(4):
        w.a('dk', rbox((.0188, -.07 - k * .018, .033 + k * .0028), (.002, .008, .042), .0008, 1), 1)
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
    w.a('grip', slab([(-.024, -.022), (.085, -.022), (.083, -.04), (.082, -.19), (.0, -.19), (-.012, -.07)], .05, .01, 3))
    w.a('dk', rbox((0, -.06, .0855), (.03, .05, .004), .002, 1), 1)
    w.a('mag', slab([(.002, -.04), (.07, -.04), (.07, -.18), (.004, -.18)], .034, .002, 1))
    w.a('mag', rbox((0, -.1935, .0365), (.05, .0135, .08), .005, 2))
    # Zielhilfe: Korn und Kimme auf der Schiene, Auswurf, Rillen
    w.a('dk', rbox((0, .0455, -.165), (.008, .0085, .016), .0015, 1), 1)
    w.a('dk', rbox((0, .0445, .062), (.026, .0065, .014), .0015, 1), 1)
    for k in range(9):
        w.a('dk', rbox((0, .0412, -.17 + k * .0215), (.0275, .0016, .005), .0006, 1), 1)
    for k in range(6):
        w.a('dk', rbox((0, .017, .0325 + k * .0085), (.0512, .026, .003), .0008, 1), 1)
    w.a('dk', rbox((.0252, .02, -.03), (.0024, .0165, .07), .001, 1), 1)
    w.a('dk', rbox((.0246, -.0225, -.11), (.0026, .009, .036), .001, 1), 1)
    for k in range(4):
        w.a('dk', rbox((.0252, -.07 - k * .02, .034 + k * .003), (.002, .008, .06), .0008, 1), 1)
    return w, {'muz': -.27, 'be': -.248, 'cell': [.0253, -.026, -.06, .004, .014, .12]}

GUNS = {'pistol': pistol, 'deagle': deagle}
