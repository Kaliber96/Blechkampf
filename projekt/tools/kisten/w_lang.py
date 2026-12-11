# Pump-Schrotflinte, Scharfschützengewehr, Raketenwerfer und Jagdgewehr – Maße nach WSPEC im Spiel
# shotgun rec .056/.07/.2 rz 0 bar .021/.42 | sniper .056/.07/.34 rz .02 bar .016/.55 | rpg .07/.08/.26 rz .04 bar .05/.4 | jagd .05/.064/.3 rz .02 bar .013/.6
# Art 2 = Zielfernrohr, Art 3 = Vorderteil, das bei „langer Lauf“ (Aufsatz 1) um 9 cm nach vorn rückt (nur Raketenwerfer: Sprengkopf)
import math
from w_teile import *
from w_gewehre import guard

def scope(w, z0, z1, y, r=.022, art=2):
    """Zielfernrohr mit Glockenenden, Ringen, Türmchen (alles Art 2)"""
    zc = (z0 + z1) / 2
    w.a('dk', zcyl(0, y, z0 + .03, z1 - .03, r, 16), art)
    w.a('dk', zcone(0, y, z0, z0 + .034, r * 1.45, r, 16), art)
    w.a('dk', zcone(0, y, z1 - .034, z1, r, r * 1.3, 16), art)
    w.a('dk', zcyl(0, y, z0 - .002, z0 + .004, r * 1.2, 16), art)
    w.a('dk', rbox((0, y + r + .006, zc + .01), (.015, .016, .02), .004, 1), art)
    w.a('dk', rbox((r + .006, y, zc + .01), (.016, .015, .02), .004, 1), art)
    for z in (zc - .045, zc + .055):
        w.a('metal', rbox((0, y - r * .5, z), (.02, r * 2 + .006, .014), .004, 2), art)

def bolt(w, z, y, side=1, length=.05):
    path = [Vector((side * .026, y, z)), Vector((side * (.026 + length * .6), y - .004, z)), Vector((side * (.03 + length), y - .02, z + .006))]
    w.a('metal', tube(path, .0045, 8))
    w.a('metal', dome((side * (.03 + length), y - .02, z + .006), .011, 'x' if side > 0 else '-x', 8))

def shotgun():
    w = W()
    by = .0084
    # Gehäuse mit Ladeöffnung, Abzugsplatte
    w.a('shell', slab([(-.1, -.03), (-.1, .028), (-.092, .035), (.1, .035), (.1, -.03)], .05, .009, 3))
    w.a('body', rbox((0, -.04, .03), (.046, .02, .13), .006, 2))
    guard(w, 'body', -.03, .045, -.05, -.092, .0045)
    w.a('dk', rot(rbox((0, -.07, -.002), (.007, .028, .008), .002, 1), 'X', .3), 1)
    w.a('dk', rbox((.0252, .008, -.01), (.0024, .026, .075), .001, 1), 1)                     # Auswurf
    w.a('dk', rbox((0, -.052, -.02), (.034, .002, .06), .001, 1), 1)                          # Ladeöffnung
    # Lauf mit Schiene, Magazinrohr mit Schellen, Mündung
    w.a('metal', zcyl(0, by, -.52, -.1, .0165, 16))
    w.a('dk', rbox((0, by + .0168, -.31), (.006, .004, .42), .001, 1), 1)
    w.a('metal', zcyl(0, -.0175, -.46, -.1, .0152, 14))
    for z in (-.14, -.28, -.43):
        w.a('metal', ring(0, -.0045, z, .0275, .0135, .011, 16), 1)
    w.a('tip', zcyl(0, by, -.545, -.515, .021, 18))
    w.a('dk', ring(0, by, -.5448, .0211, .0165, .003, 18), 1)
    w.a('dk', dome((0, by + .0168, -.5), .0045, 'y', 6), 1)                                   # Perlkorn
    # Vorderschaft zum Pumpen (Holz mit Rillen)
    w.a('hand', rbox((0, -.0185, -.25), (.058, .046, .15), .015, 3))
    for k in range(7):
        w.a('dk', rbox((0, -.0185, -.31 + k * .0206), (.0592, .0336, .0042), .001, 1), 1)
    # Pistolengriff (Zweitfarbe), Schaft aus Holz
    w.a('grip', slab([(.045, -.03), (.098, -.03), (.108, -.14), (.062, -.14)], .036, .008, 3))
    w.a('stock', slab([(.098, .033), (.18, .036), (.3, .022), (.312, -.1), (.22, -.082), (.15, -.05), (.098, -.03)], .046, .012, 3))
    w.a('body', rot(rbox((0, -.04, .312), (.05, .122, .016), .005, 2), 'X', .09), 0)
    return w, {'muz': -.565, 'be': -.515, 'cell': [.0273, -.002, .03, .004, .012, .09]}

def sniper():
    w = W()
    by = .0084
    # Gehäuse, Schiene, Chassis
    w.a('shell', slab([(-.15, -.03), (-.15, .028), (-.14, .035), (.19, .035), (.19, -.03)], .05, .008, 3))
    b, tz = picatinny(-.14, .185, .0392, .022, .008, True, .014)
    w.a('dk', b); w.a('dk', tz, 1)
    w.a('body', rbox((0, -.04, .03), (.044, .02, .23), .006, 2))
    guard(w, 'body', -.03, .05, -.05, -.092, .0045)
    w.a('dk', rot(rbox((0, -.068, -.002), (.007, .028, .008), .002, 1), 'X', .3), 1)
    w.a('dk', rbox((.0252, .008, .0), (.0024, .026, .08), .001, 1), 1)
    bolt(w, .02, .006, 1, .055)
    # Handschutz, Lauf, Mündungsbremse
    w.a('hand', slab([(-.35, -.03), (-.35, .026), (-.342, .034), (-.152, .034), (-.152, -.045), (-.342, -.045)], .052, .009, 3))
    for k in range(5):
        w.a('dk', rbox((.0262, -.006, -.33 + k * .036), (.0024, .02, .022), .001, 1), 1)
        w.a('dk', rbox((-.0262, -.006, -.33 + k * .036), (.0024, .02, .022), .001, 1), 1)
    w.a('metal', zcyl(0, by, -.66, -.15, .0155, 16))
    w.a('tip', zcyl(0, by, -.71, -.655, .0215, 16))
    for k in range(3):
        w.a('dk', rbox((0, by, -.672 - k * .015), (.045, .0056, .006), .001, 1), 1)
        w.a('dk', rbox((0, by, -.672 - k * .015), (.0056, .045, .006), .001, 1), 1)
    # Zweibein (angeklappt)
    for sx in (-1, 1):
        w.a('dk', rot(rbox((sx * .03, -.06, -.3), (.01, .02, .15), .003, 1), 'X', -.08), 1)
    # Magazin (kurz), Griff, Schaft mit Wangenauflage
    w.a('mag', slab([(-.05, -.03), (.008, -.03), (.008, -.105), (-.05, -.105)], .03, .004, 2))
    w.a('grip', slab([(.062, -.03), (.115, -.03), (.126, -.145), (.082, -.145)], .036, .009, 3))
    w.a('stock', slab([(.19, .035), (.24, .05), (.37, .045), (.378, -.085), (.31, -.1), (.255, -.06), (.19, -.04)], .05, .011, 3))
    w.a('stock', rbox((0, .056, .3), (.044, .014, .1), .005, 2))
    w.a('dk', rbox((0, -.01, .382), (.052, .1, .012), .004, 1), 1)
    scope(w, -.08, .12, .08, .022)
    return w, {'muz': -.73, 'be': -.655, 'cell': [.0273, -.002, .06, .004, .012, .15]}

def rpg():
    w = W()
    by = .0096
    # Gehäuse (Rohr + Abzugskasten), Abschussrohr vorn, Trichter hinten
    w.a('shell', zcyl(0, by, -.09, .17, .043, 20))
    w.a('shell', rbox((0, -.03, .04), (.05, .05, .13), .01, 2))
    w.a('metal', zcyl(0, by, -.49, -.09, .0505, 22))
    w.a('metal', ring(0, by, -.3, .0545, .05, .012, 22), 1)
    w.a('metal', ring(0, by, -.2, .0545, .05, .012, 22), 1)
    w.a('metal', zcone(0, by, .17, .3, .05, .077, 22))
    w.a('dk', zcyl(0, by, .2, .3, .04, 18), 1)
    # Holzschutz um das Rohr (Handschutz), Visier
    w.a('hand', zcyl(0, by, -.27, -.115, .058, 22))
    w.a('hand', ring(0, by, -.115, .062, .05, .012, 22), 1)
    scope(w, -.07, .09, .088, .016)
    # Sprengkopf mit Ring und Spitze (rückt bei langem Lauf mit nach vorn)
    w.a('body', zcyl(0, by, -.57, -.47, .068, 22), 3)
    w.a('body', ring(0, by, -.468, .073, .06, .024, 22), 3)
    w.a('body', zcone(0, by, -.658, -.57, .008, .068, 22), 3)
    w.a('dk', ring(0, by, -.52, .0702, .066, .012, 22), 3)
    w.a('tip', zcyl(0, by, -.69, -.655, .0125, 14))
    # Griffe, Abzug
    w.a('grip', slab([(.09, -.05), (.14, -.05), (.148, -.165), (.104, -.165)], .036, .009, 3))
    w.a('grip', slab([(-.1, -.05), (-.05, -.05), (-.046, -.14), (-.094, -.14)], .036, .009, 3))
    guard(w, 'body', .02, .088, -.054, -.092, .0045)
    w.a('dk', rot(rbox((0, -.074, .05), (.007, .028, .008), .002, 1), 'X', .3), 1)
    return w, {'muz': -.705, 'be': -.655, 'cell': [.0462, 0.0, .06, .004, .016, .12], 'info': 'rpg'}

def jagd():
    w = W()
    by = .0077
    # Gehäuse, Boden, Verschluss
    w.a('shell', slab([(-.13, -.028), (-.13, .024), (-.122, .032), (.17, .032), (.17, -.028)], .044, .007, 3))
    w.a('body', rbox((0, -.036, .03), (.04, .016, .2), .005, 2))
    guard(w, 'body', -.01, .07, -.044, -.082, .004)
    w.a('dk', rot(rbox((0, -.062, .016), (.006, .026, .007), .002, 1), 'X', .3), 1)
    w.a('dk', rbox((.0222, .008, .02), (.0024, .022, .07), .001, 1), 1)
    bolt(w, .15, .008, 1, .046)
    # Lauf, Mündung
    w.a('metal', zcyl(0, by, -.69, -.13, .0125, 14))
    w.a('tip', zcyl(0, by, -.73, -.688, .0165, 14))
    w.a('dk', ring(0, by, -.7295, .0165, .0105, .003, 14), 1)
    w.a('dk', rbox((0, by + .0128, -.69), (.006, .012, .01), .0015, 1), 1)
    # Vorderschaft und Schaft aus Holz
    w.a('hand', slab([(-.41, -.036), (-.41, -.006), (-.3, -.002), (-.13, .0), (-.13, -.05), (-.3, -.048)], .046, .011, 3))
    w.a('stock', slab([(.098, -.0), (.17, .032), (.25, .034), (.31, .042), (.388, .034), (.396, -.075), (.31, -.088), (.25, -.05), (.17, -.04), (.098, -.04)], .044, .012, 3))
    # Griffkappe, Magazin (kurz)
    w.a('grip', rbox((0, -.099, .125), (.034, .01, .056), .004, 1))
    w.a('mag', slab([(-.04, -.032), (.004, -.032), (.004, -.075), (-.04, -.075)], .028, .003, 1))
    w.a('dk', rbox((0, -.01, .398), (.046, .088, .01), .004, 1), 1)
    scope(w, -.08, .12, .0725, .02)
    return w, {'muz': -.75, 'be': -.69, 'cell': [.0235, -.004, .04, .004, .012, .12]}

GUNS = {'shotgun': shotgun, 'sniper': sniper, 'rpg': rpg, 'jagd': jagd}
