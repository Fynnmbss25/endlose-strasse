# Baut das Propellerflugzeug (Hochdecker): blender --background --factory-startup --python flugzeug.py -- <Ordner> [Bild.png]
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from autolib import *
from autos import seat, steering, light_scene, shot, zmx
from math import pi, sin, cos

d = dict(z0=-3.60, z1=3.30,
    W=[(-3.6, .07), (-2.2, .28), (-.9, .56), (.4, .60), (1.9, .58), (2.8, .47), (3.3, .38)],
    H=[(-3.6, 1.50), (-2.2, 1.50), (-.8, 1.44), (.4, 1.38), (1.9, 1.38), (2.8, 1.36), (3.3, 1.28)],
    B=[(-3.6, 1.28), (-2.2, .98), (-.8, .70), (.4, .60), (2.0, .60), (2.8, .68), (3.3, .80)],
    crown=[(-3.6, .01), (-1.2, .06), (.4, .02), (1.9, .05), (3.3, .06)], tuck=.05, rs=.12, rm=.18, rl=.16, mid=.55, rf=.14, rr=.05, bowf=.02, bowr=0)
MAIN, TAIL = 1.45, -3.02      # Räder (z)
RW, RT = .30, .13
belt, xb, xt, roof, cowl, wt, rr, rb = 1.375, .55, .47, 2.02, 1.80, 1.40, -.42, -1.10
EYE = (.25, 1.74, .74)


def wing_prof(z0, chord, y, t):
    """Tragflächenprofil als (z, y), Vorderkante bei z0"""
    top = [(0, 0), (.02, .35), (.08, .68), (.20, .95), (.35, 1.0), (.55, .82), (.78, .42), (1, .04)]
    bot = [(1, 0), (.75, -.10), (.45, -.20), (.18, -.26), (.05, -.20)]
    return [(z0 - c * chord, y + h * t) for c, h in top + bot]


def surf(P, z0, chord, y, t, x0, x1, tip, mat, nx=10, rise=0.0):
    """Fläche von x0 nach x1, zur Spitze hin schmaler (tip) und leicht ansteigend"""
    n = len(P.v)
    P.extrude(wing_prof(z0, chord, y, t), x0, x1, mat, nx=nx)
    for i in range(n, len(P.v)):
        v = P.v[i]
        k = (v.x - x0) / (x1 - x0)
        s = 1 - (1 - tip) * max(0, (k - .35) / .65)**1.3
        if k > .93:
            s *= 1 - ((k - .93) / .07)**2 * .28
        zc = z0 - chord * .35
        P.v[i] = V(v.x, y + (v.y - y) * s + rise * k, zc + (v.z - zc) * s)


def wheel(P, r, w, mx):
    P.lathe([(-w * .7, r * .5), (-w, r * .68), (-w * .9, r * .90), (-w * .5, r), (w * .5, r), (w * .9, r * .90), (w, r * .68), (w * .7, r * .5)], 'Reifen', 32, mx)
    P.lathe([(-w * .7, r * .5), (-w * .75, .001)], 'Weiss', 24, mx)
    P.lathe([(w * .7, r * .5), (w * .62, r * .3), (w * .8, r * .2), (w * .8, .001)], ['Weiss', 'Chrom', 'Chrom'], 24, mx)


def build(out):
    mats = make_mats(dict(Leder=(.26, .13, .06), Leder2=(.12, .06, .03), Himmel=(.52, .47, .38)))
    body, bv = body_solid(d, mats)
    pj = Proj(bv)
    Wf, Hf, Bf = pchip(d['W']), pchip(d['H']), pchip(d['B'])
    c = Part('c')
    floor = .67
    c.extrude([(1.95, floor), (1.95, 1.16), (1.76, 1.7), (-.70, 1.7), (-.70, .84), (-.62, floor)], -.49, .49, 'Teppich')
    cuts = [c]
    for s in (1, -1):  # Lufteinlässe
        q = Part('c'); q.rbox((.22, .15, .5), (s * .20, 1.12, 3.30), 'Schwarz', .05, 3); cuts.append(q)
    cut(body, cuts, mats)
    A, I, G = Part('Anbau'), Part('Innenraum'), Part('Glas')
    # Kabine: Scheiben rundum, das Dach ist die Tragfläche
    fb = lambda s: V(xb * s, belt - .02 + .05 * (1 - s * s), cowl + .10 * (1 - s * s))
    ft = lambda s: V(xt * s, roof, wt + .05 * (1 - s * s))
    rbf = lambda s: V(xb * .86 * s, belt + .03 + .07 * (1 - s * s), rb - .04 * (1 - s * s))
    rtf = lambda s: V(xt * s, roof, rr - .03 * (1 - s * s))
    front = lambda u, v: fb(2 * u - 1).lerp(ft(2 * u - 1), v) + V(0, .5, 1).normalized() * .03 * sin(pi * v)
    rear = lambda u, v: rbf(1 - 2 * u).lerp(rtf(1 - 2 * u), v) + V(0, .5, -1).normalized() * .02 * sin(pi * v)

    def sideL(u, v):
        b = V(xb, belt - .03, cowl).lerp(V(xb * .86, belt + .02, rb), u)
        return b.lerp(V(xt, roof, wt + (rr - wt) * u), v) + V(1, 0, 0) * .02 * sin(pi * v)

    def sideR(u, v):
        p = sideL(1 - u, v); return V(-p.x, p.y, p.z)
    A.window(front, (0, 1, 0, 1), (.05, .95, .08, .96), (.05, .09), 'Lack2', 'Glas', n=12, glasspart=G)
    A.window(rear, (0, 1, 0, 1), (.10, .90, .14, .90), (.08, .10), 'Lack2', 'Glas', n=12, glasspart=G)
    for u0, u1, h0, h1 in ((0, .56, .06, .53), (.56, 1, .59, .93)):
        A.window(sideL, (u0, u1, 0, 1), (h0, h1, .10, .90), (.03, .11), 'Lack2', 'Glas', glasspart=G)
        A.window(sideR, (1 - u1, 1 - u0, 0, 1), (1 - h1, 1 - h0, .10, .90), (.03, .11), 'Lack2', 'Glas', glasspart=G)
    for s in (1, -1):
        A.tube([V(s * xb, belt - .02, cowl).lerp(V(s * xt, roof, wt), t / 6) + V(s * .02 * sin(pi * t / 6), 0, .004) for t in range(7)], .022, 'Lack2', 10)
        A.tube([V(s * xb * .86, belt + .02, rb).lerp(V(s * xt, roof, rr), t / 6) + V(s * .02 * sin(pi * t / 6), 0, -.004) for t in range(7)], .022, 'Lack2', 10)
        A.tube([V(s * (xb + .008 - .075 * t / 10), belt - .012 + .04 * t / 10, cowl + (rb - cowl) * t / 10) for t in range(11)], .013, 'Schwarz', 8)
    A.tube([fb(s / 8) + V(0, .01, .012) for s in range(-8, 9)], .014, 'Gummi', 8)
    A.tube([rbf(s / 8) + V(0, .01, -.012) for s in range(-8, 9)], .014, 'Gummi', 8)
    I.extrude([(wt + .02, roof - .012), (rr - .02, roof - .012), (rr - .02, roof + .01), (wt + .02, roof + .01)], -xt, xt, 'Himmel')
    # Tragfläche mit Streben, Klappen und Lichtern
    for s in (1, -1):
        a = len(A.v)
        surf(A, 1.62, 1.52, 2.045, .17, 0, 4.55, .72, 'Lack2', 14, .16)
        A.strip([V(x, 2.045 + .16 * x / 4.55 + .012, .30) for x in (.62, 1.4, 2.2)], V(0, 1, 0), .012, .012, 'Schwarz')
        if s < 0:
            for i in range(a, len(A.v)):
                A.v[i].x *= -1
            for i, f in enumerate(A.f):
                if f[0] >= a:
                    A.f[i] = f[::-1]
        # farbiger Streifen auf der Fläche
        A.tube([V(s * (Wf(1.05) - .02), .74, 1.05), V(s * 2.45, 2.11, .98)], .030, 'Lack', 12, flat=.5)
        A.tube([V(s * (Wf(1.05) - .02), .74, 1.05), V(s * 2.45, 2.11, .55)], .020, 'Lack', 10, flat=.5)
        A.lathe([(-.03, .03), (.05, .035), (.09, .001)], 'Ruecklicht' if s > 0 else 'Blinker', 12, Matrix.Translation((s * 4.55, 2.21, .98)) @ (Matrix.Rotation(pi, 4, 'Y') if s < 0 else Matrix()))
        # Landescheinwerfer in der Flügelvorderkante
        A.lathe([(-.06, .075), (.01, .080), (.02, .07), (.035, .05), (.04, .001)], ['Chrom', 'Chrom', 'Scheinwerfer', 'Scheinwerfer'], 20, zmx((s * 1.55, 2.09, 1.615)))
        # Fahrwerk
        A.tube([V(s * .38, .70, MAIN - .12), V(s * .78, .40, MAIN - .02), V(s * .90, RW, MAIN)], .035, 'Chrom', 12, flat=.6)
        A.tube([V(s * .86, RW, MAIN), V(s * 1.0, RW, MAIN)], .03, 'Stahl', 10)
        # Zierstreifen und Kennung am Rumpf
        A.strip(*pj.line('side', [(1.12, 3.0), (1.10, 1.6), (1.14, -.6), (1.30, -3.3)], s, .08), .16, .004, 'Lack2')
        A.strip(*pj.line('side', [(1.00, 3.0), (.98, 1.6), (1.03, -.6), (1.21, -3.2)], s, .08), .035, .004, 'Schwarz')
        h = pj.side(1.33, -1.85, s)
        A.text('D-ELOS', .24, Matrix.Translation(h[0] + V(s * .012, -.03, 0)) @ Matrix.Rotation(s * pi / 2 + s * .17, 4, 'Y'), 'Schwarz', .004)
        # Tür
        A.strip(*pj.line('side', [(1.34, 1.42), (.74, 1.42), (.74, .42), (1.34, .42)], s, .05), .010, .001, 'Schwarz', lift=.001)
        h = pj.side(1.24, .56, s); A.rbox((.02, .03, .13), h[0], 'Chrom', .006, 2)
        A.rbox((.22, .025, .30), (s * .66, .55, .95), 'Schwarz', .01, 2)  # Trittstufe
        # Auspuff
        A.tube([V(s * .30, .72, 2.75), V(s * .33, .60, 2.62), V(s * .33, .54, 2.42)], .035, 'Stahl', 12)
        # Höhenleitwerk
        n = len(A.v); f0 = len(A.f)
        surf(A, -2.78, .82, 1.43, .055, 0, 1.55, .62, 'Lack2', 8)
        if s < 0:
            for i in range(n, len(A.v)):
                A.v[i].x *= -1
            for i in range(f0, len(A.f)):
                A.f[i] = A.f[i][::-1]
    # Seitenleitwerk
    n = len(A.v)
    A.extrude([(-2.35, 1.50), (-2.85, 1.74), (-3.18, 2.42), (-3.26, 2.50), (-3.62, 2.50), (-3.74, 2.40), (-3.70, 1.32), (-3.3, 1.36)], -.035, .035, 'Lack')
    A.extrude([(-3.30, 2.38), (-3.31, 2.38), (-3.31, 1.52), (-3.30, 1.52)], -.037, .037, 'Schwarz')
    A.lathe([(-.03, .03), (.03, .035), (.06, .001)], 'Ruecklicht', 12, zmx((0, 2.44, -3.70), 0, pi))
    A.tube([V(0, 1.02, TAIL + .32), V(0, .62, TAIL + .10), V(0, RT + .14, TAIL + .02)], .030, 'Chrom', 10)
    A.rbox((.15, .03, .05), (0, RT + .14, TAIL), 'Stahl', .01, 2)
    # Nase
    A.lathe([(-.03, .10), (.02, .10)], 'Stahl', 20, zmx((0, 1.06, 3.30)))
    for y in (.90, .94, .98):
        P, N = pj.line('front', [(-.16, y - .02), (.16, y - .02)], step=.05); A.strip(P, N, .012, .006, 'Schwarz')
    for s in (1, -1):
        A.strip(*pj.line('side', [(1.26, 2.62), (.78, 2.62)], s, .05), .010, .001, 'Schwarz', lift=.001)
        A.strip(*pj.line('side', [(1.26, 1.98), (.70, 1.98)], s, .05), .010, .001, 'Schwarz', lift=.001)
        for i in range(4):
            h = pj.side(.90 + i * .05, 2.24, s); A.rbox((.016, .012, .20), h[0], 'Schwarz', .004, 1)
    A.tube([V(.12, roof + .20, .3), V(.12, roof + .55, .1)], [.006, .003], 'Stahl', 6)
    # Innenraum: Instrumentenbrett, Sitze, Boden
    ex, ey, ez = EYE
    fz = ez + .62
    dt = ey - .25
    seat.floor = floor
    I.extrude([(1.86, 1.34), (fz + .05, dt), (fz, dt - .012), (fz - .012, dt - .04), (fz + .02, dt - .06), (1.86, 1.24)], -.525, .525, 'Armatur', nx=8)
    I.extrude([(fz + .05, dt - .05), (fz + .008, dt - .055), (fz + .03, dt - .33), (fz + .10, dt - .35)], -.525, .525, 'Schwarz', nx=8)
    M = Matrix.Translation((ex, dt - .070, fz - .040)) @ Matrix.Rotation(pi, 4, 'Y') @ Matrix.Rotation(-.35, 4, 'X')
    tz = Matrix.Rotation(-pi / 2, 4, 'Y')
    n = len(I.v)
    for x, y, r in ((0, 0, .074), (-.142, -.008, .051), (.142, -.008, .051)):
        I.lathe([(-.08, r * .9), (-.05, r + .006), (.022, r + .006), (.026, r + .001), (.020, r - .003), (-.004, r - .004), (-.004, .001)], ['Armatur', 'Armatur', 'Armatur', 'Chrom', 'Schwarz', 'Schwarz'], 32, Matrix.Translation((x, y, 0)) @ tz)
    I.rbox((.42, .11, .05), (0, -.004, -.045), 'Armatur', .02, 3)
    I.xform(n, M)
    for x, y in ((-.16, .10), (-.28, .10), (-.40, .10), (-.28, .22), (-.40, .22)):  # weitere Uhren rechts
        q = Matrix.Translation((x, dt - y - .02, fz + .012 + y * .06)) @ Matrix.Rotation(pi, 4, 'Y') @ tz
        I.lathe([(-.01, .048), (.012, .046), (.014, .040), (.006, .038), (.006, .001)], ['Chrom', 'Chrom', 'Schwarz', 'Schwarz'], 24, q)
        I.rbox((.006, .034, .004), (x + .008, dt - y - .01, fz + .002 + y * .06), 'Weiss', .001, 1, (0, 0, .6 + x * 3))
    Rm = Matrix.Translation((-.02, dt - .235, fz - .004)) @ Matrix.Rotation(pi, 4, 'Y') @ Matrix.Rotation(-.08, 4, 'X')
    n = len(I.v)
    I.rbox((.20, .07, .03), (0, 0, -.010), 'Chrom', .008, 3); I.rbox((.18, .054, .03), (0, 0, -.008), 'Schwarz', .005, 2)
    I.xform(n, Rm)
    for i, m in enumerate(('Schwarz', 'Rot', 'Weiss')):  # Hebel
        I.tube([V(-.10 + i * .05, dt - .30, fz + .02), V(-.10 + i * .05, dt - .31, fz - .06)], .006, 'Chrom', 8)
        I.lathe([(-.02, .001), (-.014, .014), (.012, .016), (.018, .001)], m, 14, Matrix.Translation((-.10 + i * .05, dt - .31, fz - .07)) @ tz)
    top = ey - .70
    for s in (1, -1):
        seat(I, s * ex, .43, top, ez + .06, .56, False, 4)
    seat(I, 0, .84, top - .02, ez - .86, .50, False, 8, .16)
    for s in (1, -1):
        I.rbox((.018, belt - floor - .05, 2.44), (s * .478, (belt + floor) / 2, .56), 'Leder2', .006, 2)
        I.rbox((.05, .04, .50), (s * .47, belt - .22, ez + .1), 'Leder', .015, 3)
        for x in (.12, .0):
            I.rbox((.07, .06, .014), (s * ex + x - .06, floor + .12, fz + .30), 'Gummi', .004, 2, (.5, 0))
    I.rbox((.96, .012, 1.9), (0, floor + .006, .85), 'Gummi', .004, 1)
    # zusammenfügen
    a = A.obj(mats)
    bpy.ops.object.select_all(action='DESELECT')
    a.select_set(True); body.select_set(True)
    bpy.context.view_layer.objects.active = body
    bpy.ops.object.join()
    objs = [body, I.obj(mats), G.obj(mats)]
    hub = V(ex, ey - .37, ez + .40)
    mxw = Matrix.Translation(hub) @ Matrix.Rotation(pi, 4, 'Y') @ Matrix.Rotation(-.18, 4, 'X')
    S = Part('Lenkrad')
    steering(S, 'suv')
    S.tube([V(0, 0, -.02), V(0, .03, -.30)], .016, 'Chrom', 12)
    S.v = [mxw @ p for p in S.v]
    objs.append(S.obj(mats, mxw))
    for n, x, z, r, w in (('Rad_VL', .98, MAIN, RW, .09), ('Rad_VR', -.98, MAIN, RW, .09), ('Rad_HL', .05, TAIL, RT, .032), ('Rad_HR', -.05, TAIL, RT, .032)):
        P = Part(n); mx = Matrix.Translation((x, r, z))
        wheel(P, r, w, mx @ (Matrix.Rotation(pi, 4, 'Y') if x < 0 else Matrix()))
        objs.append(P.obj(mats, mx))
    # Propeller
    P = Part('Propeller'); mp = Matrix.Translation((0, 1.06, 3.42))
    P.lathe([(-.10, .13), (.0, .14), (.10, .115), (.20, .06), (.24, .001)], 'Chrom', 28, zmx((0, 0, 0)))
    P.lathe([(-.10, .13), (-.10, .001)], 'Schwarz', 28, zmx((0, 0, 0)))
    for k in range(2):
        rings = []
        for i in range(12):
            t = i / 11
            r = .08 + .86 * t
            ch = .055 + .075 * sin(pi * min(1, t * .85 + .12)) - .04 * max(0, t - .85) / .15
            tw = 1.05 - .75 * t
            for a_, b_ in ((-1, 0), (-.4, .16), (.4, .14), (1, 0), (.3, -.05), (-.4, -.05)):
                x, z = a_ * ch, b_ * ch
                rings.append(V((x * cos(tw) - z * sin(tw)) * (1 if k == 0 else -1), r * (1 if k == 0 else -1), x * sin(tw) + z * cos(tw)))
        m = 6
        fs = [[i * m + q, i * m + (q + 1) % m, (i + 1) * m + (q + 1) % m, (i + 1) * m + q] for i in range(11) for q in range(m)] + [[q for q in range(m)][::-1], [66 + q for q in range(m)]]
        P.add(rings, fs[:54], 'Schwarz'); P.add(rings, fs[54:], 'Gelb')
    P.v = [mp @ p for p in P.v]
    objs.append(P.obj(mats, mp, fix=True))
    pts = {'P_Auge': Matrix.Translation(EYE), 'P_Instr': M, 'P_Radio': Rm, 'P_Spiegel': Matrix.Translation((0, roof - .10, wt + .02))}
    for n, mx in pts.items():
        e = bpy.data.objects.new(n, None); bpy.context.scene.collection.objects.link(e)
        e.matrix_world = C @ mx @ C.inverted(); objs.append(e)
    bpy.ops.object.select_all(action='DESELECT')
    for o in objs:
        o.select_set(True)
    if out != '-':
        bpy.ops.export_scene.gltf(filepath=os.path.join(out, 'auto_flugzeug.glb'), export_format='GLB', use_selection=True, export_yup=True, export_apply=True, export_texcoords=False)
    print('FLUGZEUG dreiecke=%d' % sum(len(p.vertices) - 2 for o in objs if o.type == 'MESH' for p in o.data.polygons))


if __name__ == '__main__':
    av = sys.argv[sys.argv.index('--') + 1:]
    reset(); build(av[0])
    if len(av) > 1:
        light_scene()
        for i, (p, l, f) in enumerate([((6.5, 3.4, 9), (0, 1.2, 0), 46), ((-6.5, 3.6, -9), (0, 1.2, 0), 46), (EYE, (EYE[0] - .08, EYE[1] - .30, EYE[2] + 1), 85), ((11, 1.6, 0), (0, 1.3, 0), 42)]):
            shot(av[1][:-4] + '_%d.png' % i, p, l, f)
