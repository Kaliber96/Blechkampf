# Ablauf des Intros: reine Rechnung (ohne Blender). Zeiten in Sekunden, 24 Bilder pro Sekunde.
# Zwei Zeitachsen: t = echte Zeit des Films (Kamera, Schnitt, Blitz), tau = Zeit der Handlung (Roboter, Kugeln, Funken).
# Zwischen t=2,85 und 3,55 läuft die Handlung in Zeitlupe (tau vergeht langsamer), danach hinkt tau hinter t her.
import math
from mathutils import Vector

FPS = 24
T_HOLD = 5.7            # Ende des Hauptteils: hier bleibt das Video stehen und wartet aufs Tippen
T_END = 6.5             # Ende des Abgangs (weiß)
NF = int(round(T_END * FPS)) + 1
F_HOLD = int(round(T_HOLD * FPS)) + 1   # Bildnummer des Standbilds (Blender zählt ab 1)
SLOW0, SLOW1, SLOWR = 2.85, 3.55, 0.3
TAU_BOOM = 3.60         # Handlung: die beiden Kugeln treffen sich in der Mitte

def sm(x):
    x = min(1.0, max(0.0, x)); return x * x * (3 - 2 * x)
def sm5(x):
    x = min(1.0, max(0.0, x)); return x * x * x * (x * (6 * x - 15) + 10)
def lerp(a, b, u): return a + (b - a) * u
def clamp(x, a, b): return max(a, min(b, x))
def out5(x):
    x = clamp(x, 0, 1); return 1 - (1 - x) ** 5

def cr(keys, t):
    """Weiche Kurve (Hermite mit Catmull-Rom-Steigung) durch (zeit, wert)-Paare"""
    if t <= keys[0][0]: return keys[0][1]
    if t >= keys[-1][0]: return keys[-1][1]
    for i in range(len(keys) - 1):
        if keys[i][0] <= t <= keys[i + 1][0]: break
    t0, v0 = keys[i]; t1, v1 = keys[i + 1]
    def m(j):
        if j <= 0: return (keys[1][1] - keys[0][1]) / (keys[1][0] - keys[0][0])
        if j >= len(keys) - 1: return (keys[-1][1] - keys[-2][1]) / (keys[-1][0] - keys[-2][0])
        return (keys[j + 1][1] - keys[j - 1][1]) / (keys[j + 1][0] - keys[j - 1][0])
    h = t1 - t0; u = (t - t0) / h; u2 = u * u; u3 = u2 * u
    return (2 * u3 - 3 * u2 + 1) * v0 + (u3 - 2 * u2 + u) * h * m(i) + (-2 * u3 + 3 * u2) * v1 + (u3 - u2) * h * m(i + 1)

def tau(t):
    if t <= SLOW0: return t
    if t >= SLOW1: return SLOW0 + (SLOW1 - SLOW0) * SLOWR + (t - SLOW1)
    return SLOW0 + (t - SLOW0) * SLOWR
def t_of_tau(ta):
    lo, hi = 0.0, 20.0
    for _ in range(50):
        mid = (lo + hi) / 2
        if tau(mid) < ta: lo = mid
        else: hi = mid
    return lo

T_BOOM = t_of_tau(TAU_BOOM)

# ---------------------------------------------------------------- Roboter
# Seite: A links (schaut nach +x), B rechts (schaut nach -x). Alles in Metern, z nach oben.
D_HOLD = 1.25  # Abstand von der Mitte im Standbild

def _dist(side, ta):
    if side == 'A': ks = [(0, 4.6), (1.9, 4.6), (2.4, 3.95), (2.9, 3.05), (3.3, 2.2), (TAU_BOOM, 1.55)]
    else: ks = [(0, 4.6), (2.0, 4.6), (2.5, 4.05), (2.95, 3.2), (3.3, 2.3), (TAU_BOOM, 1.55)]
    if ta < TAU_BOOM: return cr(ks, ta)
    u = out5((ta - TAU_BOOM) / 1.35)
    d = lerp(1.55, D_HOLD, u)
    if ta > T_HOLD_TAU:                      # Abgang: beide stürmen aufeinander zu
        e = clamp((ta - T_HOLD_TAU) / (tau(6.4) - T_HOLD_TAU), 0, 1); d = lerp(D_HOLD, 0.45, e * e * e)
    return d

T_HOLD_TAU = tau(T_HOLD)

def _lat(side, ta):
    if ta >= TAU_BOOM: return 0.0
    ks = [(0, 0), (1.9, 0), (2.4, -0.45), (2.9, 0.75), (3.3, -0.3), (TAU_BOOM, 0.0)] if side == 'A' else [(0, 0), (2.0, 0), (2.45, 0.55), (2.85, -0.45), (3.3, 0.4), (TAU_BOOM, 0.0)]
    return cr(ks, ta)

def _jump(side, ta):
    h = 0.0
    if side == 'B' and 2.35 <= ta <= 3.05: u = (ta - 2.35) / 0.7; h += 1.25 * 4 * u * (1 - u)
    if side == 'A' and 3.1 <= ta <= 3.5: u = (ta - 3.1) / 0.4; h += 0.4 * 4 * u * (1 - u)
    if TAU_BOOM <= ta <= TAU_BOOM + 0.75:
        u = (ta - TAU_BOOM) / 0.75; h += (0.95 if side == 'A' else 0.75) * 4 * u * (1 - u) ** 1.0
    if ta >= T_HOLD_TAU + 0.55 and ta <= T_HOLD_TAU + 1.0:
        u = (ta - T_HOLD_TAU - 0.55) / 0.45; h += 0.18 * 4 * u * (1 - u)
    return h

def pos2(side, ta):
    d = _dist(side, ta); y = _lat(side, ta)
    return (-d, y) if side == 'A' else (d, -y)

def robot(side, t):
    """Zustand eines Roboters zur Filmzeit t"""
    ta = tau(t); x, y = pos2(side, ta); ox, oy = pos2('B' if side == 'A' else 'A', ta)
    h = _jump(side, ta)
    yaw = math.atan2(oy - y, ox - x)
    # Druckwelle: Roboter werden herumgewirbelt und fangen sich wieder
    if ta >= TAU_BOOM:
        u = (ta - TAU_BOOM) / 1.2
        yaw += (1 if side == 'A' else -1) * 1.1 * math.sin(clamp(u, 0, 1) * math.pi) * (1 - clamp(u, 0, 1))
    dt = 1 / 96
    xa, ya = pos2(side, ta - dt); xb, yb = pos2(side, ta + dt)
    vx, vy = (xb - xa) / (2 * dt), (yb - ya) / (2 * dt)
    fwd = vx * math.cos(yaw) + vy * math.sin(yaw); speed = math.hypot(vx, vy)
    lean = clamp(fwd * 0.10, -0.38, 0.38)
    if TAU_BOOM <= ta <= TAU_BOOM + 1.1: lean -= 0.55 * math.sin(clamp((ta - TAU_BOOM) / 1.1, 0, 1) * math.pi)
    if side == 'B' and 2.35 <= ta <= 3.05: lean += 0.25 * math.sin((ta - 2.35) / 0.7 * math.pi)
    tt = min(t, T_HOLD)
    bob = 0.018 * math.sin(tt * 2 * math.pi / 1.7 + (0 if side == 'A' else 1.3)) * (1.0 if ta < TAU_BOOM else 1.0)
    ph = 0.0
    # Arme schwingen mit dem Weg
    dist = 0.0
    sw = 0.75 * min(1.0, speed / 2.0) * math.sin(ta * 9.0) if speed > 0.1 else 0.0
    up = 0.0
    on = 0.45 if side == 'A' else 1.75
    if on < ta < on + 0.9: up = 0.8 * math.sin((ta - on) / 0.9 * math.pi)
    armL = sw + up; armR = -sw + up
    # Gun-Rückstoß
    rec = 0.0
    for tf, who in SHOTS:
        if who == side and ta >= tf: rec += 0.09 * math.exp(-(ta - tf) * 16)
    eye = sm((ta - on) / 0.22)
    if ta > on and ta < on + 0.5: eye *= 0.75 + 0.25 * math.sin((ta - on) * 40)
    neon = sm((ta - on - 0.05) / 0.35)
    ant = 0.22 * math.sin(ta * 7.0 + (0 if side == 'A' else 2)) * (0.3 + min(1.0, speed / 3.0)) + 0.4 * (1 if ta > TAU_BOOM and ta < TAU_BOOM + 0.8 else 0) * math.sin((ta - TAU_BOOM) * 16)
    return dict(x=x, y=y, h=h, yaw=yaw, lean=lean, bob=bob, armL=armL, armR=armR, rec=rec, eye=eye, neon=neon, ant=ant, speed=speed)

# Schüsse: (Handlungszeit, Schütze). Ziel: siehe KUGELN
SHOTS = [(2.30, 'A'), (2.90, 'B'), (3.12, 'A'), (3.38, 'B'), (TAU_BOOM - 0.30, 'A'), (TAU_BOOM - 0.30, 'B')]

def kugeln(mz):
    """Flugbahnen: mz(side, tau) → Mündung (Vektor). Rückgabe: Liste (seite, tau0, tau1, von, nach, art)"""
    L = []
    for tf, who in SHOTS:
        o = 'B' if who == 'A' else 'A'
        start = mz(who, tf)
        v = 36.0
        if tf >= TAU_BOOM - 0.31:     # die beiden letzten Kugeln treffen sich in der Mitte
            ziel = Vector((0, 0, 0.5))
            dur = (start - ziel).length / v
            L.append((who, tf, tf + dur, start, ziel, 'mitte'))
            continue
        # sonst: Gegner weicht aus – die Kugel zischt knapp vorbei und schlägt hinter ihm ein
        ox, oy = pos2(o, tf + 0.25)
        ziel = Vector((ox, oy, 0.45))
        dirv = (ziel - start).normalized()
        ende = start + dirv * 13.0
        ende.z = max(0.05, ende.z - 0.35)
        dur = (ende - start).length / v
        L.append((who, tf, tf + dur, start, ende, 'vorbei'))
    return L

# ---------------------------------------------------------------- Kamera
A0 = Vector((-4.6, 0, 0)); B0 = Vector((4.6, 0, 0))

def kamera(t, rob):
    """Liefert (Position, Ziel, Brennweite, Rollwinkel, Blendenzahl) zur Filmzeit t. rob(side,t) → Zustand."""
    ra, rb = rob('A', t), rob('B', t)
    pa = Vector((ra['x'], ra['y'], ra['h'])); pb = Vector((rb['x'], rb['y'], rb['h']))
    roll = 0.0; fs = 4.0
    if t < 1.35:                       # 1) Anschalten von A: Kamera schwenkt von hinten um A herum
        u = sm(t / 1.35) ** 1.15; th = math.radians(lerp(165, -38, u)); r = lerp(3.3, 1.9, u)
        pos = Vector((pa.x + r * math.cos(th), pa.y + r * math.sin(th), lerp(0.16, 0.5, u)))
        tgt = Vector((pa.x + lerp(0.6, 0.1, u), pa.y, lerp(0.30, 0.52, u))); lens = lerp(24, 44, u); fs = 2.0; roll = math.radians(lerp(-5, 2, u))
    elif t < 2.15:                     # 2) Schwenk (Wischer) hinüber zu B
        u = sm5((t - 1.35) / 0.8)
        pos = Vector((lerp(-2.7, 2.0, u), lerp(-1.15, -1.1, u), lerp(0.5, 0.48, u)))
        tgt = pa.lerp(pb, sm5(clamp(((t - 1.35) / 0.8) ** 1.4, 0, 1))) + Vector((0, 0, 0.45)); lens = lerp(44, 34, u); fs = 2.2; roll = math.radians(lerp(2, -3, u))
        if u > 0.99 or True: pass
    elif t < 4.05:                     # 3) Der Zweikampf: breit von der Seite, in der Zeitlupe um B herum
        mid = (pa + pb) * 0.5
        w = sm5((t - 2.15) / 0.6)                       # von der Nahaufnahme von B zurück ins Breite
        u = sm((t - SLOW0) / (SLOW1 - SLOW0 + 0.45))    # Umkreisung in der Zeitlupe
        wide = Vector((mid.x * 0.6, -6.9 + 0.8 * sm((t - 2.15) / 1.9), 0.9))
        phi = math.radians(lerp(-90, -150, u)); R = lerp(8.2, 3.6, u)
        orb = Vector((pb.x + R * math.cos(phi), pb.y + R * math.sin(phi), lerp(0.95, 0.38, u)))
        close_b = Vector((2.0, -1.1, 0.48))
        pos = close_b.lerp(wide.lerp(orb, u), w)
        tgt = (pb + Vector((0, 0, 0.45))).lerp(mid.lerp(pb, u * 0.7) + Vector((0, 0, 0.5)), w)
        lens = lerp(34, lerp(32, 42, u), w); fs = lerp(2.2, 5.6, w); roll = math.radians(lerp(-3, -4 * u + 1.5, w))
    else:                              # 4) Knall, dann zurück zum Standbild
        a = t - 4.05
        start = Vector((-0.25, -3.0, 0.28)); hero = Vector((0, -3.6, 0.4))
        push = Vector((0, 0.5 * sm(a / 0.35), 0))
        e = sm5((t - 4.35) / (T_HOLD - 4.35))
        pos = (start + push).lerp(hero, e) if t < T_HOLD else hero
        tg0 = Vector((0, 0, 0.5)); tg1 = Vector((0, 0, 0.6))
        tgt = tg0.lerp(tg1, e); lens = lerp(22, 32, e); fs = lerp(3.2, 6.0, e)
        roll = math.radians(lerp(5 * math.exp(-a * 3), 0, e))
        if t >= T_HOLD:
            e2 = sm5((t - T_HOLD) / (6.4 - T_HOLD)); e2 = e2 * e2
            pos = hero.lerp(Vector((0, -1.6, 0.5)), e2); tgt = tg1.lerp(Vector((0, 0, 0.55)), e2); lens = lerp(32, 22, e2); roll = 0
    # Handkamera: leichtes Zittern, das nach dem Knall stärker ist (und im Standbild nur noch minimal)
    sh = 0.012 + 0.07 * math.exp(-max(0, t - T_BOOM) * 3.2) * (1 if t >= T_BOOM else 0)
    if t >= T_HOLD: sh = 0.006
    pos = pos + Vector((math.sin(t * 7.3) * sh, math.sin(t * 5.1 + 1) * sh, math.sin(t * 6.1 + 2) * sh * .6))
    return pos, tgt, lens, roll, fs

# ---------------------------------------------------------------- Blitz und Einblenden (Nachbearbeitung)
def blitz(t):
    f = 0.0
    tb = T_BOOM + 0.03
    if t >= T_BOOM - 0.04: f = max(f, math.exp(-(t - tb) * 11.0) if t > tb else sm((t - (T_BOOM - 0.04)) / 0.07))
    if t >= 6.18: f = max(f, sm((t - 6.18) / 0.27))
    return clamp(f, 0, 1)
def schwarz(t):
    return 1.0 - sm((t - 0.1) / 0.55)
