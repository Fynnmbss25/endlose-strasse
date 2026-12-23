# Pflanzen und Bauteile für Winterland, Sumpf und Küste:
# blender --background --factory-startup --python natur.py -- <Ordner für glb> <Bild.png> <name,name|alle>
# Maße in Metern, y oben, Fuß bei 0. Die Werkstoffe bekommen im Spiel (natur.gd) ihre Texturen nach dem Namen.
import sys, os, math, random
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy
import autolib as A
from autolib import V
from mathutils import Matrix, Vector
from math import pi, sin, cos

A.MATS.update({
    'Rinde': ((.33, .25, .17), .95, 0, 1), 'Sumpfrinde': ((.20, .17, .13), .95, 0, 1), 'Palmblatt': ((.10, .24, .045), .7, 0, 1), 'Palmtrocken': ((.40, .28, .12), .9, 0, 1),
    'Sumpflaub': ((.10, .17, .05), .85, 0, 1), 'Moos': ((.34, .38, .27), .95, 0, 1), 'Schilf': ((.26, .32, .10), .85, 0, 1), 'Kolben': ((.18, .09, .035), .95, 0, 1),
    'Seerose': ((.08, .24, .07), .5, 0, 1), 'Bluete': ((.88, .55, .66), .6, 0, 1), 'Kokos': ((.16, .09, .04), .9, 0, 1), 'Schnee': ((.86, .90, .96), .8, 0, 1),
    'Planke': ((.36, .24, .13), .85, 0, 1), 'Rumpf': ((.20, .10, .06), .9, .2, 1), 'RumpfRot': ((.36, .07, .04), .85, .1, 1), 'Aufbau': ((.62, .58, .50), .8, 0, 1), 'Rost': ((.27, .12, .05), .95, .1, 1),
    'Metall': ((.42, .43, .45), .5, .7, 1), 'Dunkel': ((.03, .03, .035), .6, .2, 1), 'Turmweiss': ((.84, .82, .76), .8, 0, 1), 'Turmrot': ((.60, .06, .04), .75, 0, 1), 'Lampe': ((1, .92, .7), .2, 0, 1),
    'Krokodil': ((.10, .14, .06), .75, 0, 1), 'Krokobauch': ((.42, .40, .24), .8, 0, 1), 'Zahn': ((.85, .82, .70), .5, 0, 1), 'Stoff1': ((.75, .10, .07), .9, 0, 1), 'Stoff2': ((.88, .85, .76), .9, 0, 1), 'Blau': ((.05, .22, .42), .5, 0, 1),
})
A.NAMES[:] = list(A.MATS)
A.IDX.clear(); A.IDX.update({n: i for i, n in enumerate(A.NAMES)})
UP = Matrix.Rotation(pi / 2, 4, 'Z')  # Drehkörper: x-Achse zeigt nach oben


def T(x, y, z):
    return Matrix.Translation((x, y, z))


def quad(p, a, b, c, d, m):
    p.add([a, b, c, d], [[0, 1, 2, 3]], m)


def palme(seed, h, lean):
    r = random.Random(seed)
    p = A.Part('palme')
    pts, rad = [], []
    n = 14
    for i in range(n + 1):
        t = i / n
        pts.append(V(lean * t * t, h * t - .15, lean * .25 * sin(t * 2.6)))
        rad.append(.20 - .09 * t + (.10 * max(0, 1 - t * 9)) + (.012 if i % 2 else 0))
    p.tube(pts, rad, 'Rinde', 9)
    top = pts[-1]
    p.tube([top - V(0, .15, 0), top + V(0, .25, 0)], [.13, .05], 'Palmtrocken', 8)
    cnt = 17
    for i in range(cnt):
        a = 2 * pi * i / cnt + r.uniform(-.12, .12)
        lift = [.95, .45, .05][i % 3] + r.uniform(-.1, .1)
        frond(p, r, top + V(0, .15, 0), a, r.uniform(2.6, 3.3), lift, 'Palmblatt')
    for i in range(5):
        frond(p, r, top, r.uniform(0, 2 * pi), r.uniform(1.6, 2.1), -1.25, 'Palmtrocken')
    for i in range(5):
        a = 2 * pi * i / 5
        p.lathe([(-.13, .001), (-.09, .09), (0, .13), (.09, .09), (.13, .001)], 'Kokos', 8, T(top.x + cos(a) * .2, top.y - .12, top.z + sin(a) * .2) @ UP)
    return p


def frond(p, r, o, a, l, lift, mat):
    d = V(cos(a), 0, sin(a))
    s = V(-sin(a), 0, cos(a))
    seg = 11
    P = []
    y, x, ang = 0, 0, lift
    for i in range(seg + 1):
        P.append(o + d * x + V(0, y, 0))
        x += cos(ang) * l / seg
        y += sin(ang) * l / seg
        ang -= (.19 if lift > 0 else .05)
        ang = max(ang, -1.45)
    p.tube(P, [.028 * (1 - i / (seg + 1)) + .004 for i in range(seg + 1)], mat, 4, caps=False)
    for i in range(1, seg + 1):
        for j in range(2):
            q = P[i - 1].lerp(P[i], .25 + j * .5)
            t = (P[i] - P[i - 1]).normalized()
            f = (i - .5 + j * .5) / seg
            ln = .62 * math.sin(min(1, .25 + f * 1.05) * pi * .82) + .10
            for sg in (1, -1):
                e = q + s * sg * ln * .82 + t * ln * .50 - V(0, ln * (.32 + r.uniform(0, .18)), 0)
                w = t * .055
                m = q.lerp(e, .55) + V(0, .035, 0)
                p.add([q - w * .5, q + w * .5, m + w * .7, m - w * .7, e], [[0, 1, 2, 3], [3, 2, 4]], mat)


def palme_a(): return palme(3, 7.2, 1.5)
def palme_b(): return palme(8, 9.0, 2.6)
def palme_c(): return palme(21, 5.2, -.6)


def sumpfbaum(seed, h):
    """Sumpfzypresse: breiter Wurzelfuß, flache Krone, hängendes Moos"""
    r = random.Random(seed)
    p = A.Part('sumpfbaum')
    n, rows = 16, 9
    ph = r.uniform(0, 6)
    def tr(i, j):
        t = j / rows
        a = 2 * pi * i / n
        y = h * .86 * t ** 1.5
        fl = max(0, 1 - y / 2.6)
        rr = .24 * (1 - t * .72) + .05 + .62 * fl ** 2.4 * (1 + .42 * cos(a * 6 + ph)) 
        return V(cos(a) * rr + .25 * t * sin(ph + t * 2), y - .4, sin(a) * rr)
    vs = [tr(i, j) for j in range(rows + 1) for i in range(n)]
    p.add(vs, [[j * n + i, j * n + (i + 1) % n, (j + 1) * n + (i + 1) % n, (j + 1) * n + i] for j in range(rows) for i in range(n)], 'Sumpfrinde')
    for k in range(7):  # Atemknie
        a, d = r.uniform(0, 2 * pi), r.uniform(1.1, 2.1)
        p.tube([V(cos(a) * d, -.3, sin(a) * d), V(cos(a) * d, r.uniform(.25, .6), sin(a) * d)], [.13, .04], 'Sumpfrinde', 6)
    for k in range(15):
        a = k * 2.4 + r.uniform(-.3, .3)
        y0 = h * (.42 + .52 * k / 15)
        l = (h * .30) * (1.1 - .55 * k / 15) * r.uniform(.8, 1.15)
        o = V(.25 * sin(ph), y0 - .4, 0)
        b = [o + V(cos(a) * l * t, l * (.22 * t - .10 * t * t), sin(a) * l * t) for t in (0, .35, .7, 1)]
        p.tube(b, [.075, .055, .035, .012], 'Sumpfrinde', 5, caps=False)
        for q in range(26):  # Laub in flachen Wolken um das Astende
            t = r.uniform(.35, 1.08)
            c = o + V(cos(a) * l * t, l * (.22 * t - .10 * t * t) + r.uniform(-.10, .30), sin(a) * l * t) + V(r.gauss(0, .42), 0, r.gauss(0, .42))
            u = V(r.uniform(-1, 1), r.uniform(-.25, .25), r.uniform(-1, 1)).normalized()
            w = V(-u.z, r.uniform(-.3, .3), u.x).normalized()
            sz = r.uniform(.20, .36)
            p.add([c - u * sz, c - w * sz * .42, c + u * sz, c + w * sz * .42], [[0, 1, 2, 3]], 'Sumpflaub')
        for q in range(3):  # Moosbärte
            t = r.uniform(.35, 1)
            c = o + V(cos(a) * l * t, l * (.22 * t - .10 * t * t), sin(a) * l * t)
            ln = r.uniform(.6, 1.7)
            u = V(cos(a + 1.2 * q), 0, sin(a + 1.2 * q)) * .11
            p.add([c - u, c + u, c + u * .7 - V(0, ln * .6, 0), c - u * .8 - V(0, ln * .55, 0), c - V(0, ln, 0)], [[0, 1, 2, 3], [3, 2, 4]], 'Moos')
    return p


def sumpfbaum_a(): return sumpfbaum(5, 11)
def sumpfbaum_b(): return sumpfbaum(12, 14)
def sumpfbaum_c(): return sumpfbaum(31, 8.5)


def schilf():
    r = random.Random(4)
    p = A.Part('schilf')
    for i in range(46):
        a, d = r.uniform(0, 2 * pi), abs(r.gauss(0, .38))
        o = V(cos(a) * d, -.1, sin(a) * d)
        h = r.uniform(1.0, 2.1)
        ld = V(cos(a) + r.uniform(-.6, .6), 0, sin(a) + r.uniform(-.6, .6)) * r.uniform(.08, .30)
        w = V(-sin(a * 3), 0, cos(a * 3)) * .022
        m = o + ld * .35 + V(0, h * .6, 0)
        p.add([o - w, o + w, m + w * .9, m - w * .9, o + ld + V(0, h, 0)], [[0, 1, 2, 3], [3, 2, 4]], 'Schilf')
    for i in range(7):
        a, d = r.uniform(0, 2 * pi), r.uniform(0, .5)
        o, h = V(cos(a) * d, -.1, sin(a) * d), r.uniform(1.6, 2.2)
        p.tube([o, o + V(0, h, 0)], .008, 'Schilf', 4, caps=False)
        p.tube([o + V(0, h - .30, 0), o + V(0, h - .27, 0), o + V(0, h - .09, 0), o + V(0, h - .06, 0)], [.012, .032, .032, .01], 'Kolben', 7)
    return p


def seerosen():
    r = random.Random(9)
    p = A.Part('seerosen')
    for i in range(11):
        x, z, s = r.gauss(0, .75), r.gauss(0, .75), r.uniform(.18, .36)
        a0 = r.uniform(0, 2 * pi)
        vs = [V(x, .02, z)] + [V(x + cos(a0 + .25 + k * 5.8 / 12) * s, .025 + .012 * (k % 2), z + sin(a0 + .25 + k * 5.8 / 12) * s) for k in range(13)]
        p.add(vs, [[0, k + 2, k + 1] for k in range(12)], 'Seerose')
        if i % 3 == 0:
            for ring, (n, l, up) in enumerate(((9, .15, .35), (7, .11, .9))):
                for k in range(n):
                    a = 2 * pi * k / n + ring
                    d = V(cos(a), up, sin(a)).normalized()
                    w = V(-sin(a), 0, cos(a)) * .032
                    c = V(x, .04, z)
                    p.add([c, c + d * l * .55 + w, c + d * l, c + d * l * .55 - w], [[0, 1, 2, 3]], 'Bluete')
    return p


def iglu():
    """echte Schneeblöcke, innen hohl; Eingang nach -x"""
    r = random.Random(2)
    p = A.Part('iglu')
    R = 2.6
    rows = 8
    for j in range(rows):
        e0, e1 = pi / 2 * j / rows, pi / 2 * (j + 1) / rows
        n = max(4, round(24 * cos((e0 + e1) / 2)))
        for i in range(n):
            a0 = 2 * pi * (i + (j % 2) * .5) / n
            a1 = a0 + 2 * pi / n
            am = (a0 + a1) / 2
            y = R * sin(e0)
            if abs(math.atan2(sin(am - pi), cos(am - pi))) < .30 and y < 1.55:
                continue
            g = .010
            o = r.uniform(-.03, .03)
            vs = []
            for rr in (R + o, R - .30):
                for e, a in ((e0 + g, a0 + g / max(.2, cos(e0))), (e0 + g, a1 - g / max(.2, cos(e0))), (e1 - g, a1 - g / max(.12, cos(e1))), (e1 - g, a0 + g / max(.12, cos(e1)))):
                    vs.append(V(rr * cos(e) * cos(a), rr * sin(e), rr * cos(e) * sin(a)))
            p.add(vs, [[0, 1, 2, 3], [7, 6, 5, 4], [0, 4, 5, 1], [1, 5, 6, 2], [2, 6, 7, 3], [3, 7, 4, 0]], 'Schnee')
    # dünne Schale in den Fugen, mit Loch am Eingang
    for j in range(16):
        for i in range(48):
            am, y = 2 * pi * (i + .5) / 48, R * sin(pi / 2 * j / 16)
            if abs(math.atan2(sin(am - pi), cos(am - pi))) < .34 and y < 1.6:
                continue
            f = lambda e, a: V((R - .12) * cos(e) * cos(a), (R - .12) * sin(e), (R - .12) * cos(e) * sin(a))
            q = (f(pi / 2 * j / 16, 2 * pi * i / 48), f(pi / 2 * j / 16, 2 * pi * (i + 1) / 48), f(pi / 2 * (j + 1) / 16, 2 * pi * (i + 1) / 48), f(pi / 2 * (j + 1) / 16, 2 * pi * i / 48))
            quad(p, *q, 'Schnee')
    for k in range(3):  # Tunnelbogen
        x0 = -2.25 - k * .48
        for i in range(9):
            a0, a1 = pi * i / 9 + .02, pi * (i + 1) / 9 - .02
            vs = [V(x, .55 + rr * sin(a) * 1.18, rr * cos(a)) for x in (x0, x0 - .46) for rr, a in ((1.12, a0), (1.12, a1), (.84, a1), (.84, a0))]
            p.add(vs, [[0, 1, 2, 3], [7, 6, 5, 4], [0, 4, 5, 1], [1, 5, 6, 2], [2, 6, 7, 3], [3, 7, 4, 0]], 'Schnee')
        for s in (1, -1):
            p.rbox((.46, .56, .28), (x0 - .23, .28, s * .98), 'Schnee', .02, 1)
    return p


def hull(p, prof, mat, inner=None, thick=.05):
    """Rumpf aus Spanten: prof = [(z, halbe Breite, Kiel, Bordkante)]"""
    n = 10
    def f(u, v):
        i = u * (len(prof) - 1)
        k = min(int(i), len(prof) - 2)
        t = i - k
        z, b, y0, y1 = (prof[k][q] * (1 - t) + prof[k + 1][q] * t for q in range(4))
        a = (v - .5) * 2
        s = abs(a)
        return V(math.copysign(b * min(1, s * 1.7) ** .8, a) if s > 0 else 0, y0 + (y1 - y0) * max(0, (s - .30) / .70) ** 1.25, z)
    p.grid(f, (len(prof) - 1) * 3, n * 2, mat, thick, inner)
    return f


def boot():
    p = A.Part('boot')
    hull(p, [(-1.9, .48, .10, .56), (-1.0, .66, .02, .52), (.2, .70, 0, .52), (1.2, .52, .05, .58), (1.95, .06, .26, .72)], 'Blau', 'Planke', .035)
    for z in (-1.15, -.1, .85):
        p.rbox((1.20 if z < .5 else 1.0, .035, .24), (0, .36, z), 'Planke', .01, 2)
    for s in (1, -1):
        p.tube([V(s * .25, .43, -1.4), V(s * .35, .45, .9)], .02, 'Planke', 8)
        p.rbox((.13, .015, .46), (s * .37, .45, 1.1), 'Planke', .005, 1)
    return p


def sumpfboot():
    """flaches Boot mit Propeller am Heck"""
    p = A.Part('sumpfboot')
    p.extrude([(-2.2, .12), (1.7, .12), (2.35, .52), (2.35, .58), (1.7, .42), (-2.2, .42)], -1.05, 1.05, 'Metall')
    p.rbox((2.0, .02, 3.6), (0, .43, -.2), 'Dunkel', .004, 1)
    for z, y in ((.7, .72), (-.35, 1.15)):
        p.rbox((1.2, .10, .48), (0, y, z), 'Stoff1', .03, 2)
        p.rbox((1.2, .50, .09), (0, y + .30, z - .24), 'Stoff1', .03, 2, (-.12, 0))
        for s in (1, -1):
            p.tube([V(s * .5, .43, z), V(s * .5, y, z)], .025, 'Metall', 8)
    p.rbox((.7, .6, .8), (0, 1.0, -1.35), 'Dunkel', .06, 3)
    M = T(0, 1.45, -1.95) @ Matrix.Rotation(-pi / 2, 4, 'Y')
    for rr in (1.12, .75, .4):
        for x in (-.18, .18):
            p.lathe([(x - .012, rr), (x + .012, rr)], 'Metall', 32, M)
    p.lathe([(-.20, 1.10), (.20, 1.10), (.20, 1.13), (-.20, 1.13)], 'Metall', 32, M, close=True)
    for i in range(8):
        a = 2 * pi * i / 8
        for z in (-1.77, -2.13):
            p.tube([V(0, 1.45, z), V(cos(a) * 1.12, 1.45 + sin(a) * 1.12, z)], .008, 'Metall', 5)
    for a in (.6, .6 + pi):
        p.rbox((.95, .17, .03), (cos(a) * .5, 1.45 + sin(a) * .5, -1.95), 'Planke', .01, 1, None) if False else p.tube([V(0, 1.45, -1.95), V(cos(a) * 1.0, 1.45 + sin(a) * 1.0, -1.95)], .07, 'Planke', 8, flat=.3)
    for s in (1, -1):
        p.rbox((.03, .95, .5), (s * .4, 1.45, -2.45), 'Stoff1', .01, 2)
    return p


def krokodil():
    p = A.Part('krokodil')
    n = 12
    st = [(-2.1, .02, .06, .10), (-1.5, .09, .10, .16), (-.9, .17, .15, .22), (-.3, .27, .20, .27), (.3, .32, .22, .29), (.8, .27, .19, .28), (1.05, .20, .15, .28), (1.3, .21, .13, .30), (1.55, .15, .09, .26), (1.95, .10, .055, .22), (2.12, .07, .04, .21)]
    vs = []
    for z, w, hh, yc in st:
        bx = .22 * sin(max(0, -z) * 1.4)
        for i in range(n):
            a = 2 * pi * i / n
            vs.append(V(bx + cos(a) * w, yc + sin(a) * hh, z))
    f = [[j * n + i, j * n + (i + 1) % n, (j + 1) * n + (i + 1) % n, (j + 1) * n + i] for j in range(len(st) - 1) for i in range(n)]
    p.add(vs, [q for k, q in enumerate(f) if k % n < 6 or k % n == 11], 'Krokodil')
    p.add(vs, [q for k, q in enumerate(f) if not (k % n < 6 or k % n == 11)], 'Krokobauch')
    p.add(vs[-n:], [list(range(n))], 'Krokodil')
    for i in range(20):  # Rückenzacken
        z = -1.95 + i * .145
        w = np_interp(z, [s[0] for s in st], [s[1] for s in st])
        y = np_interp(z, [s[0] for s in st], [s[3] + s[2] for s in st])
        bx = .22 * sin(max(0, -z) * 1.4)
        for s in ((-1, 1) if z > -1.0 else (0,)):
            x = bx + s * w * .38
            p.add([V(x - .035, y - .03, z - .05), V(x + .035, y - .03, z - .05), V(x, y - .03, z + .07), V(x, y + .065, z - .03)], [[0, 1, 3], [1, 2, 3], [2, 0, 3]], 'Krokodil')
    for s in (1, -1):
        for z in (.62, -.55):  # Beine
            p.tube([V(s * .22, .24, z), V(s * .50, .22, z + .05), V(s * .55, .05, z + .02), V(s * .62, .03, z + .16)], [.10, .075, .055, .05], 'Krokodil', 7)
        p.lathe([(-.05, .001), (-.03, .045), (.02, .05), (.05, .001)], 'Krokodil', 10, T(s * .11, .43, 1.22) @ UP)
        p.lathe([(-.02, .001), (0, .022), (.02, .001)], 'Dunkel', 8, T(s * .155, .445, 1.24) @ UP)
        for i in range(8):
            z = 1.45 + i * .085
            w = np_interp(z, [q[0] for q in st], [q[1] for q in st])
            p.tube([V(s * w * .98, .235, z), V(s * w * 1.02, .185, z)], [.012, .002], 'Zahn', 5)
    return p


def np_interp(x, xs, ys):
    return float(A.np.interp(x, xs, ys))


def leuchtturm():
    p = A.Part('leuchtturm')
    h, n = 17.0, 32
    R = lambda y: 2.55 - 1.05 * (y / h) ** .85
    ring = lambda prof, mats: p.lathe([(y, r) for r, y in prof], mats, n, UP)
    ring([(3.0, -1), (3.0, .5), (2.7, .8), (2.6, .8)], 'Metall')
    bands = 6
    for i in range(bands):
        y0, y1 = .7 + (h - .7) * i / bands, .7 + (h - .7) * (i + 1) / bands
        ring([(R(y0), y0), (R((y0 + y1) / 2), (y0 + y1) / 2), (R(y1), y1)], 'Turmrot' if i % 2 else 'Turmweiss')
    for i in range(5):  # Fenster
        a, y = pi + i * 1.1, 4.0 + i * 2.5
        n0 = len(p.v)
        p.rbox((.14, 1.0, .62), (R(y) - .02, y, 0), 'Turmweiss', .02, 2)
        p.rbox((.16, .80, .42), (R(y) + .0, y, 0), 'Dunkel', .02, 2)
        p.xform(n0, Matrix.Rotation(a, 4, 'Y'))
    n0 = len(p.v)  # Tür (Eingang ist außen aufgesetzt)
    p.rbox((.5, 2.5, 1.5), (R(1.5) + .02, 1.5, 0), 'Turmweiss', .03, 2)
    p.rbox((.52, 2.1, 1.1), (R(1.5) + .05, 1.45, 0), 'Planke', .02, 2)
    p.xform(n0, Matrix.Rotation(pi, 4, 'Y'))
    ring([(R(h), h), (2.35, h + .25), (2.35, h + .42), (.001, h + .42)], 'Dunkel')
    for i in range(20):
        a = 2 * pi * i / 20
        p.tube([V(cos(a) * 2.25, h + .4, sin(a) * 2.25), V(cos(a) * 2.25, h + 1.45, sin(a) * 2.25)], .025, 'Dunkel', 6)
    for y in (.95, 1.45):
        p.lathe([(h + y - .025, 2.23), (h + y + .025, 2.23), (h + y + .025, 2.28), (h + y - .025, 2.28)], 'Dunkel', n, UP, close=True)
    ring([(1.25, h + .4), (1.25, h + 1.0)], 'Turmrot')
    for i in range(10):
        a = 2 * pi * i / 10
        p.tube([V(cos(a) * 1.2, h + 1.0, sin(a) * 1.2), V(cos(a) * 1.2, h + 2.7, sin(a) * 1.2)], .035, 'Dunkel', 6)
    ring([(.001, h + 1.25), (.42, h + 1.3), (.55, h + 1.85), (.42, h + 2.4), (.001, h + 2.45)], 'Lampe')
    ring([(1.5, h + 2.65), (1.5, h + 2.78), (.9, h + 3.4), (.12, h + 3.75), (.05, h + 4.6), (.001, h + 4.6)], 'Turmrot')
    return p


def schiff():
    """gestrandeter Frachter, Bug zeigt nach +z"""
    p = A.Part('schiff')
    prof = [(-13, 2.5, 1.4, 5.2), (-10, 3.3, .3, 4.9), (-4, 3.6, 0, 4.6), (3, 3.5, 0, 4.7), (8, 2.6, .2, 5.4), (11, 1.4, .8, 6.2), (13, .12, 2.4, 6.9)]
    hull(p, prof, 'Rumpf', 'Rost', .12)
    f = hull(A.Part('x'), prof, 'Rumpf')
    for s in (.03, .97):  # Farbstreifen und Reling
        pts = [f(i / 24, s) for i in range(25)]
        p.tube(pts, .16, 'RumpfRot', 6)
        p.tube([q + V(0, 1.0, 0) for q in pts], .035, 'Rost', 5)
        for q in pts[::2]:
            p.tube([q, q + V(0, 1.0, 0)], .03, 'Rost', 5)
    def deck(u, v):
        q0, q1 = f(u, .04), f(u, .96)
        return q0.lerp(q1, v) - V(0, .55, 0)
    p.grid(deck, 20, 2, 'Rost', .08)
    p.rbox((.02, .02, .02), (0, 0, 0), 'Rost', .004, 1)
    p.rbox((5.2, 2.6, 5.0), (0, 5.5, -9.0), 'Aufbau', .10, 2)
    p.rbox((4.2, 2.3, 3.4), (0, 7.9, -9.0), 'Aufbau', .10, 2)
    for i in range(5):
        p.rbox((.62, .8, .10), (-1.6 + i * .8, 8.2, -7.28), 'Dunkel', .03, 2)
    for s in (1, -1):
        for i in range(3):
            p.lathe([(0, .30), (.05, .30), (.05, .001)], ['Metall', 'Dunkel'], 14, T(s * 2.6, 5.7, -10.4 + i * 1.4) @ (Matrix.Rotation(pi, 4, 'Y') if s < 0 else Matrix()))
    p.tube([V(0, 9.0, -10.2), V(0, 11.8, -10.6)], [.75, .62], 'RumpfRot', 18)
    p.tube([V(0, 11.0, -10.47), V(0, 11.5, -10.55)], [.69, .67], 'Aufbau', 18)
    p.tube([V(0, 4, 2.0), V(.3, 11.5, 2.2)], [.22, .13], 'Rost', 8)
    p.tube([V(.1, 6, 2.1), V(2.2, 8.6, 7.4)], [.13, .08], 'Rost', 7)
    p.tube([V(.3, 11.3, 2.2), V(2.2, 8.6, 7.4)], .025, 'Dunkel', 4)
    for z in (-1.8, 5.2):  # Luken
        p.rbox((3.4, .55, 2.8), (0, 4.45, z), 'RumpfRot', .06, 2)
    for x, y, z in ((3.45, 2.2, 1), (-3.35, 1.8, -5.5)):  # Loch im Rumpf
        p.rbox((.35, 1.7, 2.3), (x, y, z), 'Dunkel', .3, 3)
    return p


def schirm():
    p = A.Part('schirm')
    p.tube([V(0, -.2, 0), V(0, 2.35, 0)], .025, 'Planke', 8)
    n = 10
    for i in range(n):
        a0, a1 = 2 * pi * i / n, 2 * pi * (i + 1) / n
        P = lambda r, y, a: V(cos(a) * r, y, sin(a) * r)
        m = 'Stoff1' if i % 2 else 'Stoff2'
        p.add([V(0, 2.42, 0), P(.8, 2.25, a1), P(.8, 2.25, a0), P(1.5, 1.88, a1), P(1.5, 1.88, a0), P(1.5, 1.74, a1), P(1.5, 1.74, a0)], [[0, 1, 2], [2, 1, 3, 4], [4, 3, 5, 6]], m)
    return p


def liege():
    p = A.Part('liege')
    for s in (1, -1):
        p.tube([V(s * .32, .32, -.95), V(s * .32, .32, .35), V(s * .32, .85, .95)], .022, 'Planke', 7)
        for z in (-.75, .25):
            p.tube([V(s * .32, 0, z), V(s * .32, .32, z)], .02, 'Planke', 6)
    for i in range(9):
        p.rbox((.62, .018, .13), (0, .345, -.88 + i * .145), 'Stoff1' if i % 2 else 'Stoff2', .004, 1)
    for i in range(5):
        p.rbox((.62, .018, .13), (0, .42 + i * .098, .43 + i * .112), 'Stoff2' if i % 2 else 'Stoff1', .004, 1, (-.72, 0))
    return p


def schneemobil():
    p = A.Part('schneemobil')
    p.extrude([(-1.3, .42), (-1.2, .72), (-.2, .74), (.1, .86), (.75, .92), (1.25, .60), (1.30, .40), (.9, .30), (-1.0, .30)], -.30, .30, 'Stoff1')
    p.rbox((.38, .14, 1.05), (0, .82, -.62), 'Dunkel', .05, 3)
    p.extrude([(-1.25, .05), (-1.42, .20), (-1.25, .36), (.35, .36), (.52, .20), (.30, .05)], -.22, .22, 'Dunkel')
    p.extrude([(.62, .90), (.42, 1.30), (.45, 1.31), (.68, .92)], -.25, .25, 'Glas') if 'Glas' in A.IDX else None
    p.tube([V(-.36, 1.12, .12), V(0, 1.08, .28), V(.36, 1.12, .12)], .02, 'Dunkel', 8)
    p.tube([V(0, .8, .45), V(0, 1.08, .28)], .025, 'Dunkel', 8)
    for s in (1, -1):
        p.extrude([(.45, .03), (1.45, .03), (1.68, .20), (1.66, .22), (1.44, .06), (.45, .06)], s * .48 - .07, s * .48 + .07, 'Metall')
        p.tube([V(s * .48, .06, 1.0), V(s * .26, .48, .85)], .025, 'Metall', 7)
        p.lathe([(0, .07), (.02, .001)], 'Lampe', 14, T(s * .14, .70, 1.17) @ Matrix.Rotation(-pi / 2, 4, 'Y'))
    return p


ALL = [palme_a, palme_b, palme_c, sumpfbaum_a, sumpfbaum_b, sumpfbaum_c, schilf, seerosen, iglu, boot, sumpfboot, krokodil, leuchtturm, schiff, schirm, liege, schneemobil]
SMOOTH = {'krokodil': 60, 'schiff': 40}

if __name__ == '__main__':
    out, pic, want = sys.argv[sys.argv.index('--') + 1:][:3]
    A.reset()
    M = A.make_mats({})
    obs = []
    for fn in ALL:
        nm = fn.__name__
        if want != 'alle' and nm not in want.split(','):
            continue
        ob = fn().obj(M, angle=SMOOTH.get(nm, 32), fix=nm not in ('palme_a', 'palme_b', 'palme_c', 'sumpfbaum_a', 'sumpfbaum_b', 'sumpfbaum_c', 'schilf', 'seerosen', 'schirm'))
        obs.append(ob)
        for o in bpy.context.scene.objects:
            o.select_set(o == ob)
        bpy.context.view_layer.objects.active = ob
        ob.data.calc_loop_triangles()
        print('NATUR', nm, len(ob.data.loop_triangles), [round(q, 1) for q in ob.dimensions])
        bpy.ops.export_scene.gltf(filepath=os.path.join(out, 'nat_%s.glb' % nm), export_format='GLB', use_selection=True, export_yup=True, export_apply=True, export_texcoords=False)
    if pic != '-':
        import autos
        autos.light_scene()
        x = 0
        big = max(max(o.dimensions) for o in obs)
        w = 0
        for ob in obs:
            d = max(ob.dimensions.x, ob.dimensions.y)
            ob.matrix_world = A.C @ T(w + d / 2, .02, 0) @ Matrix.Rotation(.6, 4, 'Y') @ A.C.inverted()
            w += d * 1.05 + .3
        bpy.context.scene.render.resolution_x, bpy.context.scene.render.resolution_y = 1600, 700
        h = max(o.dimensions.z for o in obs)
        autos.shot(pic, (w / 2, h * .75 + 1, -max(w * 1.05, h * 2.6)), (w / 2, h * .45, 0), 52)
