# Baut die fünf Autos des Spiels: blender --background --factory-startup --python autos.py -- <Art|alle> <Ordner für glb> [Bild.png]
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from autolib import *
from math import pi, sin, cos, radians

CARS = {
    'coupe': dict(L=4.75, wr=.34, z0=-2.29, z1=2.28, ww=.92, colors=dict(Leder=(.030, .026, .024), Leder2=(.10, .035, .02)),
        W=[(-2.3, .84), (-1.4, .93), (-.4, .915), (.6, .915), (1.4, .93), (2.3, .85)],
        H=[(-2.3, .87), (-1.6, .92), (-1.2, .90), (.8, .90), (1.5, .875), (2.3, .79)],
        B=[(-2.3, .36), (-1.7, .24), (1.7, .22), (2.3, .30)], crown=[(-2.3, .02), (.8, .03), (1.5, .05), (2.3, .025)],
        tuck=.07, rs=.07, mid=.66, rm=.05, rf=.10, rr=.10, bowf=.10, bowr=.05, leanf=-.10,
        belt=.895, xb=.80, xt=.60, roof=1.285, cowl=.72, wt=.12, rr_=-.72, rb=-1.42, crownr=.035,
        sides=[(0, .56, (.085, .53)), (.56, 1, (.60, .80))], doors=[(.70, -.62)], eye=(.36, 1.085, -.10), roofmat='Lack', gmat='Lack'),
    'sedan': dict(L=4.6, wr=.36, z0=-2.19, z1=2.18, ww=.90, colors=dict(Leder=(.24, .13, .065), Leder2=(.42, .33, .22), Himmel=(.5, .45, .36)),
        W=[(-2.2, .72), (-1.3, .90), (-.3, .875), (.6, .875), (1.3, .90), (2.2, .74)],
        H=[(-2.2, .80), (-1.7, .97), (-1.2, 1.02), (.8, 1.02), (1.5, .98), (2.2, .86)],
        B=[(-2.2, .40), (-1.7, .27), (1.7, .26), (2.2, .36)], crown=[(-2.2, .03), (-1.3, .05), (.8, .06), (1.5, .11), (2.2, .07)],
        tuck=.09, rs=.16, mid=.5, rm=.35, rf=.22, rr=.24, bowf=.20, bowr=.18, leanf=0,
        belt=1.01, xb=.755, xt=.60, roof=1.53, cowl=.74, wt=.28, rr_=-.80, rb=-1.32, crownr=.06,
        sides=[(0, .47, (.09, .445)), (.47, .84, (.495, .82)), (.84, 1, None)], doors=[(.70, -.22), (-.24, -1.02)], eye=(.34, 1.29, -.04), roofmat='Lack2', gmat='Lack'),
    'suv': dict(L=4.6, wr=.38, z0=-2.08, z1=2.16, ww=.94, colors=dict(Leder=(.12, .10, .075), Leder2=(.05, .045, .04), Himmel=(.42, .40, .34)),
        W=[(-2.1, .90), (0, .93), (2.2, .89)], H=[(-2.1, 1.16), (.9, 1.16), (1.3, 1.14), (2.2, 1.08)],
        B=[(-2.1, .42), (-1.6, .36), (1.6, .36), (2.2, .42)], crown=[(-2.1, .02), (.9, .03), (1.4, .05), (2.2, .03)],
        tuck=.03, rs=.05, mid=.72, rm=.04, rf=.07, rr=.05, bowf=.04, bowr=.02, leanf=0,
        belt=1.155, xb=.83, xt=.755, roof=1.80, cowl=.86, wt=.60, rr_=-1.96, rb=-2.02, crownr=.045,
        sides=[(0, .36, (.045, .345)), (.36, .66, (.38, .645)), (.66, 1, (.685, .965))], doors=[(.82, -.16), (-.18, -.92)], eye=(.38, 1.52, .12), roofmat='Lack2', gmat='Lack'),
    'pickup': dict(L=5.2, wr=.37, z0=-2.50, z1=2.48, ww=.95, colors=dict(Leder=(.20, .11, .055), Leder2=(.09, .05, .03)),
        W=[(-2.5, .92), (-.4, .93), (.6, .93), (1.5, .95), (2.5, .86)],
        H=[(-2.5, 1.06), (-.5, 1.07), (-.3, 1.10), (.9, 1.12), (1.6, 1.10), (2.5, .98)],
        B=[(-2.5, .46), (-1.7, .34), (1.7, .33), (2.5, .42)], crown=[(-2.5, .0), (-.4, .02), (.9, .04), (1.6, .10), (2.5, .06)],
        tuck=.05, rs=.11, mid=.62, rm=.16, rf=.16, rr=.04, bowf=.10, bowr=.0, leanf=0,
        belt=1.095, xb=.80, xt=.68, roof=1.70, cowl=.96, wt=.58, rr_=-.27, rb=-.33, crownr=.05,
        sides=[(0, 1, (.08, .92))], doors=[(.90, -.26)], eye=(.38, 1.45, .14), roofmat='Lack', gmat='Lack'),
    'van': dict(L=4.9, wr=.36, z0=-2.36, z1=2.34, ww=.93, colors=dict(Leder=(.16, .14, .11), Leder2=(.06, .055, .05), Himmel=(.40, .38, .32)),
        W=[(-2.4, .87), (-1, .92), (1.6, .92), (2.4, .84)], H=[(-2.4, 1.18), (1.8, 1.18), (2.4, 1.10)],
        B=[(-2.4, .36), (-1.7, .28), (1.8, .28), (2.4, .34)], crown=[(-2.4, .01), (1.9, .02), (2.4, .02)],
        tuck=.03, rs=.05, mid=.8, rm=.10, rf=.16, rr=.08, bowf=.10, bowr=.03, leanf=.05,
        belt=1.17, xb=.835, xt=.755, roof=1.98, cowl=1.97, wt=1.66, rr_=-2.18, rb=-2.27, crownr=.07,
        sides=[(0, .27, (.035, .26)), (.27, .63, None), (.63, 1, None)], doors=[(1.92, .92)], eye=(.40, 1.62, 1.16), roofmat='Lack2', gmat='Lack2'),
}
ST = 'coupe'
import autos2
CARS.update(autos2.neu(CARS))  # style: Grundform, alles andere sind eigene Maße


def mirx(p):
    return V(-p[0], p[1], p[2])


def both(fn):
    for s in (1, -1):
        fn(s)


def zmx(pos, tilt=0, yaw=0):
    """x-Achse des Drehkörpers zeigt nach vorn (+z)"""
    return Matrix.Translation(Vector(pos)) @ Matrix.Rotation(yaw, 4, 'Y') @ Matrix.Rotation(tilt, 4, 'X') @ Matrix.Rotation(-pi / 2, 4, 'Y')


def build(name, outdir):
    global ST
    ST = name
    d = CARS[name]
    full, name = name, d.get('style', name)
    offen, face = d.get('open'), d.get('face')
    mats = make_mats(d['colors'])
    wz = d['L'] * .29
    wr = d['wr']
    body, bv = body_solid(d, mats)
    pj = Proj(bv)
    Wf, Hf, Bf = pchip(d['W']), pchip(d['H']), pchip(d['B'])
    belt, xb, xt, roof, cowl, wt, rr, rb = (d[k] for k in ('belt', 'xb', 'xt', 'roof', 'cowl', 'wt', 'rr_', 'rb'))
    ex, ey, ez = d['eye']
    wi = xb - .045
    floor = Bf(0) + .07
    z0, z1 = d['z0'], d['z1']
    Ra = d.get('Ra') or wr + (.10 if name in ('suv', 'pickup') else .058)
    pick, van, suv, cp, sed = (name == n for n in ('pickup', 'van', 'suv', 'coupe', 'sedan'))

    # --- Ausschnitte ---------------------------------------------------------
    cuts = []
    for s in (1, -1):
        for z in (wz, -wz):
            c = Part('c')
            w = Wf(z)
            c.lathe([(w - .30, .001), (w - .30, Ra), (w + .3, Ra), (w + .3, .001)], 'Unterboden', 40, Matrix.Translation((0, wr, z)) @ (Matrix.Scale(-1, 4, (1, 0, 0)) if s < 0 else Matrix()))
            cuts.append(c)
    c = Part('c')
    foot = cowl + (.05 if van else .24)
    c.extrude([(foot, floor), (foot, belt - .22), (cowl - .02, belt + .3), (rb + .07, belt + .3), (rb + .07, floor + (.0 if suv or van or pick else .12))], -wi, wi, 'Teppich')
    cuts.append(c)
    if pick:
        c = Part('c'); c.extrude([(-.37, .5), (-.37, 1.5), (-.42, 1.5), (-.42, .5)], -1.2, 1.2, 'Unterboden'); cuts.append(c)
        c = Part('c'); c.extrude([(-.48, .66), (-.48, 1.5), (-2.45, 1.5), (-2.45, .66)], -.80, .80, 'Lack'); cuts.append(c)
    gr = d.get('gr') or {'coupe': (.62, .10, .60), 'sedan': (.42, .20, .62), 'suv': (.46, .22, .84), 'pickup': (.60, .16, .74), 'van': (0, 0, 0)}[name]
    if gr[0]:
        c = Part('c'); c.rbox((gr[0] * 2, gr[1] * 2, .5), (0, gr[2], z1 + .25 - (.07 if not sed else .16) - (.05 if cp else 0)), 'Schwarz', .03 if not sed else .12, 4); cuts.append(c)
    cut(body, cuts, mats)

    A = Part('Anbau')      # alles Feste außen
    I = Part('Innenraum')
    G = Part('Glas')

    # --- Dach und Fensterrahmen ------------------------------------------------
    cr = d['crownr']
    bbf, btf = (.10, .07) if not sed else (.13, .12)
    bbr = .03 if d.get('longroof') else {'coupe': .10, 'sedan': .14, 'suv': .015, 'pickup': .02, 'van': .03}[name]
    btr = bbr * .7
    fb = lambda s: V(xb * s, belt - .03 + .05 * (1 - s * s), cowl + bbf * (1 - s * s))
    ft = lambda s: V(xt * s, roof + cr * (1 - s * s), wt + btf * (1 - s * s))
    rbf = lambda s: V(xb * s, belt - .03 + .03 * (1 - s * s), rb - bbr * (1 - s * s))
    rtf = lambda s: V(xt * s, roof + cr * (1 - s * s), rr - btr * (1 - s * s))

    def front(u, v):
        s = 2 * u - 1
        return fb(s).lerp(ft(s), v) + V(0, .5, 1).normalized() * .025 * sin(pi * v)

    def rear(u, v):
        s = 1 - 2 * u
        return rbf(s).lerp(rtf(s), v) + V(0, .3, -1).normalized() * (.02 if not (suv or van or pick) else .006) * sin(pi * v)

    def sideL(u, v):
        p = V(xb, belt - .03, cowl + (rb - cowl) * u).lerp(V(xt, roof, wt + (rr - wt) * u), v)
        return p + V(1, 0, 0) * .022 * sin(pi * min(1, v * .9))
    sideR = lambda u, v: mirx(sideL(1 - u, v))

    def roofp(u, v):
        t, s = u, 2 * v - 1  # u: hinten -> vorne
        p = rtf(s).lerp(ft(s), t)
        k = 1.045
        x = p.x * k
        zc = (wt + rr) / 2
        z = zc + (p.z - zc) * (1 + .05 / abs(wt - rr))
        y = p.y + .022 + .02 * sin(pi * t) - .05 * abs(s)**9 - .045 * abs(2 * t - 1)**14
        return V(x, y, z)
    trim = None if 'trims' in d else {'coupe': 'Chrom', 'sedan': 'Chrom', 'suv': None, 'pickup': None, 'van': None}[name]
    gm = d['gmat']
    if not offen:
        A.grid(roofp, 26, 22, d['roofmat'], .022, 'Himmel')
    m = .055
    A.window(front, (0, 1, 0, 1), (m, 1 - m, .10, .93), (.05, .09), gm, 'Glas', trim='Chrom', n=12, glasspart=G)
    if not offen:
      A.window(rear, (0, 1, 0, 1), {'coupe': (.07, .93, .10, .92), 'sedan': (.10, .90, .14, .88), 'suv': (.10, .90, .16, .88), 'pickup': (.10, .90, .20, .88), 'van': (.14, .86, .24, .84)}[name],
             (.07, .12), gm, 'Glas', trim=trim, n=12, glasspart=G)
    v0, v1 = {'coupe': (.12, .90), 'sedan': (.12, .89), 'suv': (.10, .88), 'pickup': (.10, .88), 'van': (.14, .84)}[name]
    for u0, u1, h in d['sides'] if not offen else []:
        if h:
            r = (.03, .10) if u1 - u0 > .5 else (.018, .10)
            if cp and u0 > 0:
                v1b = .74
            else:
                v1b = v1
            A.window(sideL, (u0, u1, 0, 1), (h[0], h[1], v0, v1b), r, gm, 'Glas', trim=trim, glasspart=G)
            A.window(sideR, (1 - u1, 1 - u0, 0, 1), (1 - h[1], 1 - h[0], v0, v1b), r, gm, 'Glas', trim=trim, glasspart=G)
        else:
            A.grid(lambda a, b, u0=u0, u1=u1: sideL(u0 + (u1 - u0) * a, b), 8, 8, gm, .03, 'Himmel')
            A.grid(lambda a, b, u0=u0, u1=u1: sideR(1 - u1 + (u1 - u0) * a, b), 8, 8, gm, .03, 'Himmel')
    # Säulenkanten rund
    for s in (1, -1):
        for a, b, r in ((V(xb * s, belt - .03, cowl), V(xt * s, roof - .012, wt), .021), (V(xb * s, belt - .03, rb), V(xt * s, roof - .012, rr), .026))[:1 if offen else 2]:
            A.tube([a.lerp(b, t / 6) + V(s * (.006 + .018 * sin(pi * min(1, t / 6 * .9))), 0, .008 if a.z > 0 and b.z > a.z - 1 and b.z == wt else -.008) for t in range(7)], r, gm, 12)
            di = V(-s * .030, 0, -.022 if b.z == wt else .022)
            I.tube([a.lerp(b, t / 6) + di + V(s * .018 * sin(pi * min(1, t / 6 * .9)), 0, 0) for t in range(7)], .024, 'Himmel', 10)
        # Regenrinne
        if not offen: A.tube([V(s * (xt * 1.045 + .004), roof - .012 + .02 * sin(pi * t / 10), wt + (rr - wt) * t / 10) for t in range(11)], .008, 'Chrom' if trim else gm, 6)
        # Fensterschacht: Leiste am Fuß der Scheiben
        A.tube([V(s * (xb + .014), belt - .002, cowl + (rb - cowl) * t / 12) for t in range(13)], .012, 'Chrom' if not suv and not van else 'Schwarz', 8, flat=.7)
    # Dachhimmel ringsum abdecken
    if offen:
        A.tube([ft(s / 8) for s in range(-8, 9)], .022, 'Chrom', 10)
    for fn, dz in ((ft, -.022), (rtf, .022)) if not offen else []:
        I.tube([fn(s / 8 * .97) + V(0, -.016, dz) for s in range(-8, 9)], .024, 'Himmel', 10)
    for s in (1, -1) if not offen else []:
        I.tube([V(s * (xt - .024 + .02 * sin(pi * min(1, .9))), roof - .018, wt + (rr - wt) * t / 10) for t in range(11)], .026, 'Himmel', 10)
    A.tube([fb(s / 8) + V(0, .008, .016) for s in range(-8, 9)], .014, 'Gummi', 8)
    if not offen: A.tube([rbf(s / 8) + V(0, .008, -.012) for s in range(-8, 9)], .014, 'Gummi', 8)

    # --- Fugen, Leisten, Radläufe ------------------------------------------------
    gap = lambda kind, pts, s=1: A.strip(*pj.line(kind, pts, s, .03), .009, .001, 'Schwarz', lift=.0008)
    ytop = belt - .025
    for s in (1, -1):
        for a, b in d['doors']:
            lo = Bf(0) + .09
            if van:
                pts = [(ytop, a), (.86, a - .02), (.83, a - .30), (.70, a - .50), (.42, b + .06), (lo, b + .02), (lo, b), (ytop, b)]
                pts = [(ytop, a), (.90, a), (.86, b + .1), (.70, b + .02), (lo, b), (ytop, b)]
            else:
                zb = b if abs(b + wz) > Ra + .03 else None
                if zb is None:  # Tür läuft um den Radlauf herum
                    pts = [(ytop, a), (lo, a), (lo, -wz + Ra + .07), (wr + .22, -wz + Ra + .04), (wr + Ra + .04, b), (ytop, b)]
                else:
                    pts = [(ytop, a), (lo, a), (lo, b), (ytop, b)]
            gap('side', pts, s)
            hz = b + .13
            h = pj.side(belt - .13, hz, s)
            A.rbox((.012, .034, .15), h[0] + h[1] * .004, 'Chrom', .005)
            A.tube([h[0] + h[1] * q + V(0, 0, zz) for q, zz in ((.0, -.06), (.03, -.05), (.034, 0), (.03, .05), (.0, .06))], .0085, 'Chrom', 8)
        # Radläufe
        for z in (wz, -wz):
            P, N = [], []
            a0 = math.asin(max(-.9, min(.9, (Bf(z) + .02 - wr) / Ra)))
            for i in range(37):
                a = a0 + (pi - 2 * a0) * i / 36
                h = pj.side(wr + sin(a) * (Ra + .012), z + cos(a) * (Ra + .012), s)
                if h:
                    P.append(h[0]); N.append((h[1] + V(s, 0, 0)).normalized())
            A.strip(P, N, {'suv': .07, 'pickup': .035}.get(name, .026), {'suv': .035, 'pickup': .014}.get(name, .008), {'suv': 'Schwarz', 'sedan': 'Chrom', 'coupe': 'Chrom'}.get(name, 'Lack'))
        # Zierleisten
        ty = d['ziel'] if 'ziel' in d else d['belty'] if 'belty' in d else {'coupe': None, 'sedan': .72, 'suv': None, 'pickup': .80, 'van': 1.10}[name]
        if ty:
            segs = [(z1 - .30, z0 + .28)] if ty > wr + Ra + .03 else [(wz - Ra - .04, -wz + Ra + .04)]
            for a, b in segs:
                A.strip(*pj.line('side', [(ty, a), (ty, b)], s, .06), .026, .011, 'Chrom')
        # Schweller
        A.strip(*pj.line('side', [(Bf(0) + .055, wz - Ra - .03), (Bf(0) + .055, -wz + Ra + .03)], s, .06), .06, .012, {'coupe': 'Schwarz', 'suv': 'Schwarz', 'van': 'Schwarz'}.get(name, 'Chrom'))
        if (suv or pick) and d.get('boards', True):  # Trittbrett
            A.rbox((.16, .04, (wz - Ra) * 2 - .12), (s * (Wf(0) + .03), Bf(0) - .01, 0), 'Schwarz', .015)
            for q in range(3):
                A.rbox((.012, .006, (wz - Ra) * 2 - .2), (s * (Wf(0) + .0 + q * .035), Bf(0) + .012, 0), 'Stahl', .002, 1)
        # Außenspiegel
        mz = cowl - .16 if not van else cowl - .20
        h = pj.side(belt - .06, mz, s)
        big = suv or pick or van
        mp = h[0] + V(s * (.13 if big else .09), .20 if big else .10, .0)
        A.tube([h[0], h[0] + V(s * .05, .04, 0), mp - V(0, .05, 0)], .009, 'Chrom', 8)
        if big:
            A.rbox((.13, .19, .05), mp, 'Chrom' if pick else 'Schwarz', .022, 4)
            A.rbox((.11, .165, .004), mp - V(0, 0, .026), 'Stahl', .015, 3)
        else:
            A.lathe([(-.045, .001), (-.045, .058), (-.02, .064), (.02, .050), (.045, .020), (.05, .001)], ['Stahl', 'Chrom', 'Chrom', 'Chrom', 'Chrom'], 24, zmx(mp))
    # Haube und Heckklappe
    if not van and d.get('hood', True):
        hx = d['hood'][0] if 'hood' in d else {'coupe': .70, 'sedan': .52, 'suv': .74, 'pickup': .66}[name]
        za, zb = cowl + bbf + .07, z1 - .17
        gap('top', [(-hx, za), (-hx * .96, zb), (hx * .96, zb), (hx, za), (-hx, za)])
        for s in (1, -1):  # Scharniere und Lufteinlass vor der Scheibe
            P, N = pj.line('top', [(s * .18, cowl + bbf + .035), (s * .50, cowl + bbf * .8 + .02)], step=.04)
            A.strip(P, N, .035, .004, 'Schwarz')
    if (cp or sed) and d.get('lid', True) and not offen:
        dx = d['lid'] if 'lid' in d else .66 if cp else .50
        gap('top', [(-dx, rb - bbr - .05), (dx, rb - bbr - .05), (dx * .95, z0 + .14), (-dx * .95, z0 + .14), (-dx, rb - bbr - .05)])
    # Scheibenwischer
    for x in (-xb * .52, xb * .12) if not van else (-xb * .48, xb * .14):
        u = (x / xb + 1) / 2
        a = front(u, .04); b = front(min(.95, u + .27), .16)
        n = V(0, .5, .8)
        A.tube([a + n * .03, a.lerp(b, .5) + n * .035, b + n * .025], .006, 'Schwarz', 6)
        A.tube([front(min(.95, u + .10), .115) + n * .02, front(min(.95, u + .24), .155) + n * .02, front(min(.96, u + .38), .16) + n * .02], .007, 'Gummi', 6)

    # --- Gesicht -----------------------------------------------------------------
    zf = lambda x, y: pj.front(x, y)
    hl = d['hl'] if 'hl' in d else {'coupe': ((.70, .60, .082), (.50, .60, .082)), 'sedan': ((.56, .74, .100),), 'suv': ((.62, .84, .10),), 'pickup': ((.70, .78, .100),), 'van': ((.60, .78, .115),)}[name]
    for s in (1, -1):
        for x, y, r in hl:
            h = zf(x * s, y)
            z = (h[0].z if h else z1 - .1) + {'coupe': -.035, 'sedan': -.03, 'pickup': -.02}.get(name, .012)
            A.lathe([(-.16 if not van else -.05, r * 1.05), (-.01, r * 1.18), (.016, r * 1.16), (.024, r * 1.06), (.008, r * .97)], ['Lack', 'Chrom', 'Chrom', 'Chrom'], 32, zmx((s * x, y, z)))
            A.lathe([(.006, r * .98), (.022, r * .86), (.034, r * .6), (.040, r * .3), (.042, .001)], 'Scheinwerfer', 32, zmx((s * x, y, z)))
        # Blinker
        if 'blinker' in d and not d['blinker']:
            continue
        bx, by = d.get('blinker') or {'coupe': (.66, .41), 'sedan': (.60, .57), 'suv': (.62, .66), 'pickup': (.72, .60), 'van': (.62, .98)}[name]
        h = zf(bx * s, by)
        if h:
            A.lathe([(-.03, .046), (.008, .046), (.012, .038)], 'Chrom', 20, zmx(h[0]))
            A.lathe([(.008, .039), (.022, .028), (.026, .001)], 'Blinker', 20, zmx(h[0]))
    gx, gy, gc = gr
    bars = lambda ys, w, h, x, mat='Chrom', dz=.0: [A.strip([p + V(0, 0, dz) for p in pj.line('front', [(-x, y), (x, y)], step=.06)[0]], pj.line('front', [(-x, y), (x, y)], step=.06)[1], w, h, mat) for y in ys]
    if face:
        pass
    elif cp:
        bars([gc - .07 + i * .028 for i in range(6)], .008, .008, gx - .01, 'Stahl', -.055)
        A.rbox((.012, .19, .02), (0, gc, z1 - .03), 'Chrom', .004)
        P, N = pj.line('front', [(-gx - .01, gc + gy + .008), (gx + .01, gc + gy + .008)], step=.05); A.strip(P, N, .016, .012, 'Chrom')
        P, N = pj.line('front', [(-gx - .01, gc - gy - .008), (gx + .01, gc - gy - .008)], step=.05); A.strip(P, N, .016, .012, 'Chrom')
        for x in (-.28, .28):  # Hutzen
            h = pj.top(x, 1.15); A.rbox((.20, .035, .46), h[0] + V(0, .006, 0), 'Lack', .016, 3, (-.03, 0))
            h = pj.top(x, 1.375); A.rbox((.16, .022, .012), h[0] + V(0, .010, 0), 'Schwarz', .003)
        for x in (-.17, -.10, .10, .17):  # Rallyestreifen
            pass
        for s in (1, -1) if d.get('stripes', True) else []:
            P, N = pj.line('top', [(s * .13, z1 - .16), (s * .13, cowl + bbf + .08)], step=.06); A.strip(P, N, .15, .0012, 'Weiss')
            P, N = pj.line('top', [(s * .13, rb - bbr - .06), (s * .13, z0 + .12)], step=.06); A.strip(P, N, .15, .0012, 'Weiss')
            sp = [roofp(t / 14, (s * .13 / (xt * 1.045) + 1) / 2) for t in range(1, 14)]; A.strip([p + V(0, .0005, 0) for p in sp], V(0, 1, 0), .15, .0012, 'Weiss')
    elif sed:
        bars([gc - gy * .75 + i * gy * .25 for i in range(7)], .016, .014, gx - .035, 'Chrom', -.022)
        loop = round_poly([(0, gc + gy + .01), (gx + .01, gc + gy + .01), (gx + .01, gc - gy - .01), (0, gc - gy - .01)], [0, .13, .13, 0], 8, 3)
        loop = loop + [Vector((-p[0], p[1])) for p in loop[-2:0:-1]]
        hs = [zf(p[0], p[1]) for p in loop]
        A.strip([h[0] for h in hs], [h[1] for h in hs], .034, .02, 'Chrom', closed=True)
        P, N = pj.line('top', [(0, z1 - .12), (0, cowl + bbf + .10)], step=.07); A.strip(P, N, .020, .016, 'Chrom')
        A.rbox((.02, .05, .12), P[0] + V(0, .03, -.03), 'Chrom', .009, 3, (.25, 0))
    elif suv:
        for i in range(9):
            A.rbox((.045, gy * 2 - .05, .03), (-.38 + i * .095, gc, z1 - .035), 'Weiss', .012, 2)
        loop = [(-gx - .02, gc + gy + .02), (gx + .02, gc + gy + .02), (gx + .02, gc - gy - .02), (-gx - .02, gc - gy - .02), (-gx - .02, gc + gy + .02)]
        A.strip(*pj.line('front', loop, step=.08), .04, .018, 'Weiss')
        # Winde und Rammschutz-Rohre
        for s in (1, -1):
            A.tube([V(s * .34, .50, z1 + .02), V(s * .34, .82, z1 + .075), V(s * .30, .92, z1 + .07), V(0, .93, z1 + .08)], .02, 'Schwarz', 10)
    elif pick:
        bars([gc - .11 + i * .055 for i in range(5)], .022, .018, gx - .015, 'Chrom', -.02)
        for x in (-.4, -.2, 0, .2, .4):
            A.rbox((.012, gy * 2 - .02, .02), (x, gc, z1 - .055), 'Stahl', .003)
        loop = [(-gx, gc + gy), (gx, gc + gy), (gx, gc - gy), (-gx, gc - gy), (-gx, gc + gy)]
        A.strip(*pj.line('front', loop, step=.05), .026, .016, 'Chrom')
    else:
        h = zf(0, .88)
        A.lathe([(-.01, .150), (.012, .150), (.016, .140), (.012, .130), (-.01, .130)], 'Chrom', 40, zmx(h[0]))
        for a in (.62, -.62):
            A.rbox((.018, .25, .014), h[0] + V(math.copysign(.045, a), .01, .004), 'Chrom', .004, 2, (0, 0, -a))
        bars([.50 + i * .035 for i in range(4)], .014, .006, .34, 'Schwarz')
        # umlaufende Leiste vorn
        A.strip(*pj.line('front', [(-.80, 1.10), (.80, 1.10)], step=.05), .026, .011, 'Chrom')

    # --- Stoßstangen ---------------------------------------------------------------
    bw = Wf(z1 - .3) + .015
    for f in (1, -1):
        ze = z1 if f > 0 else z0
        W_ = (Wf(ze - f * .25) + .03)
        by = d.get('by') or {'coupe': .455, 'sedan': .46, 'suv': .52, 'pickup': .54, 'van': .43}[name]
        off = .035
        pts = round_poly([(-W_, ze - f * .34), (-W_, ze + f * off - f * .06), (0, ze + f * (off + .025)), (W_, ze + f * off - f * .06), (W_, ze - f * .34)], [0, .16, .9, .16, 0], 8, 3)
        mat = 'Schwarz' if suv else ('Weiss' if van else 'Chrom')
        if d.get('bumper', True): A.tube([(p[0], by, p[1]) for p in pts], .024, mat, 12, up=(0, 1, 0), flat=2.6 if not cp else 1.9)
        if (sed or pick) and full != 'mini':
            for x in (-.34, .34):
                A.rbox((.06, .19, .06), (x, by + .02, ze + f * (off + .03)), 'Chrom', .026, 4)
        # Kennzeichen
        py = by if f > 0 else d.get('platey') or {'coupe': .62, 'sedan': .66, 'suv': .52, 'pickup': .54, 'van': .60}[name]
        h = pj.rear(0, py) if f < 0 else None
        pz = ze + f * (off + .055) if (f > 0 or suv or pick) else h[0].z - .012
        if not d.get('bumper', True):
            pz = (pj.front(0, py) if f > 0 else pj.rear(0, py))[0].z + f * .012
        px = 0 if not (suv and f < 0) else .5
        A.rbox((.40, .10, .008), (px, py, pz), 'Schild', .003, 1)
        mx = Matrix.Translation((px, py, pz + f * .005)) @ Matrix.Rotation(0 if f > 0 else pi, 4, 'Y')
        A.text(d.get('plate') or {'coupe': 'ES·V8 71', 'sedan': 'ES·OM 58', 'suv': 'ES·4X 69', 'pickup': 'ES·PU 63', 'van': 'ES·BU 67'}[name], .085, mx, 'Schwarz', .001)

    # --- Heck ------------------------------------------------------------------------
    for s in (1, -1):
        if full == 'lambo':
            pass
        elif cp:
            for i in range(3):
                h = pj.rear(s * (.40 + i * .145) * (.92 if offen else 1), d.get('tail', .70))
                A.rbox((.125, .10, .03), h[0], 'Chrom', .012, 3); A.rbox((.105, .08, .03), h[0] - V(0, 0, .006), 'Ruecklicht', .010, 3)
        elif sed:
            tx, ty_ = d.get('tail', (.56, .72))
            h = pj.rear(s * tx, ty_)
            A.lathe([(-.08, .072), (.02, .072), (.028, .060)], 'Chrom', 28, zmx(h[0], 0, pi)); A.lathe([(.02, .062), (.045, .040), (.052, .001)], 'Ruecklicht', 28, zmx(h[0], 0, pi))
        else:
            x, y, hh = d.get('tailbox') or {'suv': (.80, .86, .20), 'pickup': (.845, .84, .20), 'van': (.74, .86, .24)}[name]
            h = pj.rear(s * x, y)
            A.rbox((.105, hh, .03), h[0], 'Chrom' if not suv else 'Schwarz', .012, 3)
            A.rbox((.085, hh * .62, .03), h[0] + V(0, -hh * .15, -.008), 'Ruecklicht', .010, 3)
            A.rbox((.085, hh * .24, .03), h[0] + V(0, hh * .33, -.008), 'Blinker', .008, 3)
        if full not in ('lambo', 'buggy'): A.tube([V(s * .45, .27, z0 + .5), V(s * .45, .26, z0 - .02)] if cp else [V(.45, .27, z0 + .5), V(.45, .26, z0 - .02)], .030, 'Stahl', 14, caps=True)
    if cp and full in ('coupe', 'cabrio'):
        A.strip(*pj.line('rear', [(-.77, .79), (.77, .79)], step=.06), .012, .008, 'Chrom')
        yh = pj.top(0, z0 + .16)[0].y
        if not offen: A.extrude([(z0 + .30, yh - .02), (z0 + .14, yh + .045), (z0 + .085, yh + .050), (z0 + .08, yh + .030), (z0 + .09, yh - .03)], -.74, .74, 'Lack', nx=10, bow=-.03)  # Abrisskante
    if (suv or van) and not offen:
        gap('rear', [(0, belt - .02), (0, .46)]) if van else None
        gap('rear', [(-.72, belt - .02), (-.72, .50), (.72, .50), (.72, belt - .02)])
        h = pj.rear(.10 if van else -.60, 1.0); A.rbox((.10, .028, .025), h[0] - V(0, 0, .012), 'Chrom', .008, 3)
        for y in (.66, 1.04):
            h = pj.rear(.73, y); A.rbox((.05, .06, .02), h[0], 'Schwarz' if suv else 'Weiss', .006)
    if pick:
        gap('rear', [(-.78, 1.02), (-.78, .62), (.78, .62), (.78, 1.02)])
        h = pj.rear(0, .93); A.rbox((.16, .035, .02), h[0], 'Chrom', .008)
        A.text('ENDLOS', .15, Matrix.Translation((0, .78, pj.rear(0, .78)[0].z)) @ Matrix.Rotation(pi, 4, 'Y'), 'Weiss', .004)
        for i in range(9):  # Holzboden mit Stahlschienen
            A.rbox((.150, .022, 1.94), (-.64 + i * .16, .672, -1.465), 'Holz', .004, 1)
        for i in range(8):
            A.rbox((.012, .010, 1.94), (-.56 + i * .16, .682, -1.465), 'Stahl', .002, 1)
        for s in (1, -1):
            w = Wf(-wz)
            A.lathe([(w - .33, .001), (w - .33, Ra + .02), (.82, Ra + .02)], 'Lack', 24, Matrix.Translation((0, wr, -wz)) @ (Matrix.Scale(-1, 4, (1, 0, 0)) if s < 0 else Matrix()), arc=(-1.0, 1.0))
            A.rbox((.09, .03, 2.02), (s * .845, 1.095, -1.46), 'Lack', .012, 3)
            for z in (-.75, -1.95):
                A.rbox((.03, .36, .05), (s * .80, .88, z), 'Lack', .008)
        A.rbox((1.60, .03, .06), (0, 1.09, -.45), 'Lack', .012, 3)
    if suv and d.get('spare', True):  # Reserverad
        wheel(A, name, wr * .92, Matrix.Translation((-.12, .92, z0 - .125)) @ Matrix.Rotation(pi / 2, 4, 'Y'))
        A.rbox((.10, .10, .10), (-.12, .92, z0 - .03), 'Schwarz', .01)
        A.tube([V(xt * .98 + .02, 1.0, cowl + .12), V(xt * 1.06 + .06, 1.25, cowl + .02), V(xt + .10, 1.92, wt + .05), V(xt + .02, 1.97, wt - .10)], .024, 'Schwarz', 10)  # Schnorchel
    if van and not d.get('bus'):
        for z in (.86, -.40) if d.get('schiebe', True) else []:  # Schiebetür
            gap('side', [(belt - .02, z), (.40, z)], -1)
        for s in (1, -1):
            for q in range(5 if d.get('schlitze', True) else 0):  # Lüftungsschlitze
                p = sideL(.88 + 0, .55 + q * .06)
                A.rbox((.012, .016, .30), (s * (p.x + .004), p.y, p.z), 'Schwarz', .004, 1, (0, 0, 0))
    h = pj.side(belt - .16, -wz - .30 if not van else -wz - .35, 1)  # Tankdeckel
    A.lathe([(-.02, .062), (.006, .060), (.010, .050), (.010, .001)], 'Lack' if cp or suv else 'Chrom', 24, Matrix.Translation(h[0]))
    if not pick:
        pass
    h = pj.top(-.70 if not van else -.76, cowl + .16) if not van and d.get('aerial', True) else None
    if h:
        A.tube([h[0], h[0] + V(-.02, .30, -.10), h[0] + V(-.05, .62, -.26)], [.005, .003, .002], 'Stahl', 6)

    autos2.extra(full, A, I, G, d, dict(pj=pj, wz=wz, wr=wr, Ra=Ra, Wf=Wf, Bf=Bf))
    interior(I, d, name, dict(wi=wi, floor=floor, foot=foot, wz=wz, wr=wr, Ra=Ra, Wf=Wf, roofp=roofp))

    # --- Zusammenbauen -------------------------------------------------------------------
    a = A.obj(mats, fix=False)
    bpy.ops.object.select_all(action='DESELECT')
    a.select_set(True); body.select_set(True)
    bpy.context.view_layer.objects.active = body
    bpy.ops.object.join()
    objs = [body, I.obj(mats), G.obj(mats)]
    # Lenkrad
    hub = V(ex, ey - .37, ez + .40)
    tilt = {'van': 1.0, 'pickup': .55}.get(name, .45)
    mxw = Matrix.Translation(hub) @ Matrix.Rotation(pi, 4, 'Y') @ Matrix.Rotation(-tilt, 4, 'X')
    S = Part('Lenkrad')
    steering(S, name)
    S.v = [mxw @ p for p in S.v]
    objs.append(S.obj(mats, mxw))
    for n, x, z in (('Rad_VL', 1, wz), ('Rad_VR', -1, wz), ('Rad_HL', 1, -wz), ('Rad_HR', -1, -wz)):
        P = Part(n)
        wR = d.get('bigwheel', wr)
        mx = Matrix.Translation((x * (Wf(z) + d.get('wx', -.135)), wR, z))
        wheel(P, name, wR, mx, x < 0, d.get('ww') if 'style' in d else None)
        objs.append(P.obj(mats, mx))
    fz = ez + .62
    dt = max(belt + .012, ey - .25)
    pts = {'P_Auge': Matrix.Translation(d['eye']),
           'P_Instr': Matrix.Translation((ex, dt - .070, fz - .040)) @ Matrix.Rotation(pi, 4, 'Y') @ Matrix.Rotation(-.35, 4, 'X'),
           'P_Radio': Matrix.Translation((-.02, dt - .135, fz - .012)) @ Matrix.Rotation(pi, 4, 'Y') @ Matrix.Rotation(-.19, 4, 'X'),
           'P_Spiegel': Matrix.Translation(MIRROR[0])}
    for n, mx in pts.items():
        e = bpy.data.objects.new(n, None)
        bpy.context.scene.collection.objects.link(e)
        e.matrix_world = C @ mx @ C.inverted()
        objs.append(e)
    for o in objs:  # hochgelegt: alles außer den Rädern
        if d.get('lift') and not o.name.startswith('Rad_'):
            o.matrix_world = Matrix.Translation((0, 0, d['lift'])) @ o.matrix_world
    bpy.context.view_layer.update()
    if outdir:
        bpy.ops.object.select_all(action='DESELECT')
        for o in objs:
            o.select_set(True)
        bpy.ops.export_scene.gltf(filepath=os.path.join(outdir, 'auto_%s.glb' % full), export_format='GLB', use_selection=True, export_yup=True, export_apply=True, export_texcoords=False)
    tri = sum(len(p.vertices) - 2 for o in objs if o.type == 'MESH' for p in o.data.polygons)
    zz = [(o.matrix_world @ v.co) for o in objs if o.type == 'MESH' for v in o.data.vertices]
    print('AUTO %s dreiecke=%d laenge %.2f..%.2f breite=%.2f hoehe=%.2f' % (full, tri, -max(p.y for p in zz), -min(p.y for p in zz), 2 * max(p.x for p in zz), max(p.z for p in zz)))
    return objs


MIRROR = [(0, 1, 0)]


def wheel(P, name, r, mx, flip=False, breit=None):
    if flip:
        mx = mx @ Matrix.Rotation(pi, 4, 'Y')
    k = {'coupe': .64, 'sedan': .60, 'suv': .56, 'pickup': .58, 'van': .58}[name] * r
    w = {'coupe': .115, 'suv': .115}.get(name, .098)
    w = breit if breit and breit < .5 else w
    ws = 'Weiss' if name in ('sedan',) else 'Reifen'
    P.lathe([(-w * .82, k), (-w, k + (r - k) * .45), (-w * .92, r * .955), (-w * .72, r * .99), (-w * .5, r), (-w * .46, r * .975), (-w * .38, r * .975), (-w * .34, r), (-.012, r), (-.008, r * .975), (.008, r * .975), (.012, r),
             (w * .34, r), (w * .38, r * .975), (w * .46, r * .975), (w * .5, r), (w * .72, r * .99), (w * .92, r * .955), (w * 1.0, k + (r - k) * .66), (w * 1.0, k + (r - k) * .28), (w * .82, k)],
            ['Reifen'] * 18 + [ws, 'Reifen'], 40, mx)
    # Stollen
    for i in range(32 if name in ('suv', 'pickup') else 0):
        a = 2 * pi * i / 32
        for s in (-1, 1):
            P.rbox((w * .55, .016, r * .10), (0, 0, 0), 'Reifen', .003, 1)
            n = len(P.v)
            c = [q for q in range(n - 1, -1, -1)][:0]
            m2 = mx @ Matrix.Rotation(a + s * .05, 4, 'X') @ Matrix.Translation((s * w * .66, r * .992, 0))
            cnt = P_last(P)
            for q in range(n - cnt, n):
                P.v[q] = m2 @ P.v[q]
    P.lathe([(-w * .8, k * 1.0), (-w * .8, k * .93), (w * .55, k * .90), (w * .84, k * .95), (w * .90, k * 1.0), (w * .82, k * 1.02)], 'Felge' if name != 'suv' else 'Weiss', 40, mx)
    P.lathe([(-w * .2, k * .92), (-w * .2, .001)], 'Schwarz', 24, mx)
    P.lathe([(-w * .1, r * .42), (-w * .02, r * .42), (-w * .02, .05)], 'Stahl', 28, mx)  # Bremse
    if name == 'coupe':
        for i in range(5):
            R = mx @ Matrix.Rotation(2 * pi * i / 5, 4, 'X')
            v = [(w * .30, .02, -.034), (w * .30, .02, .034), (w * .55, k * .93, .044), (w * .55, k * .93, -.044), (w * .62, .02, -.022), (w * .62, .02, .022), (w * .80, k * .92, .030), (w * .80, k * .92, -.030)]
            P.add([R @ V(*p) for p in v], [[4, 5, 6, 7][::-1], [0, 4, 7, 3][::-1], [1, 2, 6, 5][::-1], [0, 1, 2, 3], [4, 0, 1, 5]], 'Felge')
        P.lathe([(w * .3, .062), (w * .72, .056), (w * .78, .045), (w * .78, .001)], ['Felge', 'Chrom', 'Schwarz'], 24, mx)
    elif name == 'sedan':
        P.lathe([(w * .60, k * .92), (w * .72, k * .80), (w * .66, k * .62), (w * .84, k * .50), (w * 1.02, k * .26), (w * 1.06, .001)], ['Lack', 'Chrom', 'Chrom', 'Chrom', 'Chrom'], 40, mx)
    else:
        fm = 'Weiss' if name in ('suv', 'van') else 'Lack'
        P.lathe([(w * .50, k * .92), (w * .30, k * .80), (w * .42, k * .62), (w * .58, k * .50), (w * .58, k * .34)], fm, 40, mx)
        for i in range(8):  # Löcher
            a = 2 * pi * i / 8
            P.lathe([(0, .001), (0, k * .085), (-.02, k * .085)], 'Schwarz', 12, mx @ Matrix.Translation((w * .375, cos(a) * k * .70, sin(a) * k * .70)) @ Matrix.Rotation(-.0, 4, 'Z'))
        if name == 'suv':
            P.lathe([(w * .55, k * .34), (w * .95, k * .30), (w * 1.05, k * .22), (w * 1.05, .001)], ['Schwarz', 'Schwarz', 'Stahl'], 24, mx)
        else:
            P.lathe([(w * .58, k * .50), (w * .74, k * .46), (w * .92, k * .24), (w * .95, .001)], 'Chrom', 32, mx)
    if name in ('suv', 'coupe', 'pickup'):
        for i in range(5):
            a = 2 * pi * (i + .5) / 5
            P.lathe([(w * .5, .011), (w * .68, .010), (w * .70, .001)], 'Chrom', 8, mx @ Matrix.Translation((0, cos(a) * k * .41, sin(a) * k * .41)))


def P_last(P):
    """Punktzahl des zuletzt angefügten runden Quaders"""
    return P_last.n


_orig = Part.rbox


def _rbox(self, *a, **k):
    n = len(self.v)
    _orig(self, *a, **k)
    P_last.n = len(self.v) - n


Part.rbox = _rbox
P_last.n = 0


def steering(S, name):
    R = .20 if name in ('van', 'pickup') else .185
    r = .0125
    ring = [V(cos(a) * R, sin(a) * R, 0) for a in [2 * pi * i / 56 for i in range(57)]]
    S.tube(ring, r, {'coupe': 'Holz', 'sedan': 'Weiss'}.get(name, 'Schwarz'), 12, up=(0, 0, 1), caps=False)
    for i in range(18):  # Griffmulden innen
        a = 2 * pi * i / 18
        S.rbox((.016, .018, .012), (cos(a) * (R - r * .7), sin(a) * (R - r * .7), -.004), 'Schwarz' if name != 'sedan' else 'Weiss', .005, 2, (0, 0, a))
    angs = {'coupe': (0, pi, -pi / 2), 'sedan': (0, pi), 'suv': (0, pi, -pi / 2), 'pickup': (pi / 6, pi - pi / 6, -pi / 2), 'van': (0.1, pi - .1)}[name]
    for a in angs:
        d = V(cos(a), sin(a), 0)
        t = V(-sin(a), cos(a), 0)
        if name == 'coupe':
            v = [d * .04 + t * .020, d * .04 - t * .020, d * (R - .006) - t * .013, d * (R - .006) + t * .013]
            z = [-.022, -.022, -.004, -.004]
            S.add([p + V(0, 0, q) for p, q in zip(v, z)] + [p + V(0, 0, q - .005) for p, q in zip(v, z)], [[0, 1, 2, 3][::-1], [4, 5, 6, 7], [0, 4, 5, 1][::-1], [1, 5, 6, 2][::-1], [2, 6, 7, 3][::-1], [3, 7, 4, 0][::-1]], 'Chrom')
            for q in (.075, .105, .135):
                S.lathe([(.0005, .001), (.0005, .0075)], 'Schwarz', 12, Matrix.Translation(d * q + V(0, 0, -.022 + (q - .04) / (R - .046) * .018)) @ Matrix.Rotation(-pi / 2, 4, 'Y'))
        else:
            S.tube([d * .03 + V(0, 0, -.026), d * .10 + V(0, 0, -.018), d * (R - .004)], [.014, .011, .010], 'Schwarz' if name != 'sedan' else 'Weiss', 10, up=(0, 0, 1), flat=.6)
    if name == 'sedan':  # Hupenring
        S.tube([V(cos(a) * .115, sin(a) * .115, -.004) for a in [pi + pi * i / 24 for i in range(25)]], .0045, 'Chrom', 8, up=(0, 0, 1))
    mz = Matrix.Rotation(-pi / 2, 4, 'Y')
    S.lathe([(-.05, .030), (-.03, .050), (-.006, .046), (.004, .036), (.006, .022), (.008, .001)], ['Schwarz', 'Schwarz', 'Schwarz', 'Chrom', 'Lack' if name != 'coupe' else 'Leder2'], 28, mz)


def seat(P, xc, w, top, z, back_h, bucket=False, pleats=5, rec=.20):
    """Sitz mit genähten Pfeifen; top: Höhe der Sitzfläche, z: Vorderkante-Mitte"""
    b = .055 if w > .3 else .04
    iw = w - 2 * b
    pw = iw / pleats
    P.rbox((w - .02, .11, .50), (xc, top - .115, z + .02), 'Leder2', .03, 3, (-.09, 0))
    for i in range(pleats):
        P.rbox((pw * 1.06, .10, .47), (xc - iw / 2 + pw * (i + .5), top - .055, z + .02), 'Leder', .030, 4, (-.09, 0))
    P.rbox((w - .01, .115, .075), (xc, top - .065, z + .265), 'Leder', .036, 4, (-.09, 0))
    for s in (1, -1):
        P.rbox((b * 1.7, .13, .50), (xc + s * (w / 2 - b * .75), top - .055, z + .02), 'Leder2', .036, 4, (-.09, 0))
    R = Matrix.Translation((xc, top - .06, z - .22)) @ Matrix.Rotation(-rec, 4, 'X')

    def bb(size, pos, mat, r):
        n = len(P.v)
        P.rbox(size, pos, mat, r, 4)
        P.xform(n, R)
    bb((w - .04, back_h, .08), (0, back_h / 2, -.065), 'Leder2', .03)
    for i in range(pleats):
        bb((pw * 1.06, back_h - .13, .09), (-iw / 2 + pw * (i + .5), back_h / 2 - .02, 0), 'Leder', .032)
    bb((w - .03, .11, .105), (0, back_h - .045, -.012), 'Leder', .045)
    for s in (1, -1):
        bb((b * 1.7, back_h - .06, .13), (s * (w / 2 - b * .75), back_h / 2 - .02, .008), 'Leder2', .042)
    if bucket:
        bb((w * .62, .17, .085), (0, back_h + .06, -.02), 'Leder', .040)
    # Sitzgestell
    for s in (1, -1):
        P.rbox((.03, max(.03, top - .16 - seat.floor), .42), (xc + s * w * .36, (top - .16 + seat.floor) / 2, z), 'Stahl', .006, 1)


def interior(P, d, name, q):
    wi, floor, foot, wz, wr, Ra, Wf, roofp = (q[k] for k in ('wi', 'floor', 'foot', 'wz', 'wr', 'Ra', 'Wf', 'roofp'))
    pick, van, suv, cp, sed = (name == n for n in ('pickup', 'van', 'suv', 'coupe', 'sedan'))
    belt, cowl, rb, wt, rr, roof, xt = (d[k] for k in ('belt', 'cowl', 'rb', 'wt', 'rr_', 'roof', 'xt'))
    ex, ey, ez = d['eye']
    fz = ez + .62
    dt = max(belt + .012, ey - .25)
    seat.floor = floor
    # Radkästen innen
    for z in (wz, -wz) if not pick else (wz,):
        for s in (1, -1):
            w = Wf(z)
            P.lathe([(w - .335, .001), (w - .335, Ra + .02), (wi + .02, Ra + .02)], 'Teppich', 30, Matrix.Translation((0, wr, z)) @ (Matrix.Scale(-1, 4, (1, 0, 0)) if s < 0 else Matrix()), arc=(-1.62, 1.62))
    # Armaturenbrett
    ce = cowl + (.075 if not van else -.02)
    face = {'coupe': 'Holz', 'sedan': 'Lack', 'suv': 'Lack', 'pickup': 'Lack', 'van': 'Lack'}[name]
    ww = wi + .012
    P.extrude([(ce, belt - .025), (fz + .06, dt), (fz + .02, dt - .002), (fz - .004, dt - .012), (fz - .016, dt - .030), (fz - .012, dt - .048), (fz + .012, dt - .056), (fz + .05, dt - .056), (ce, belt - .10)], -ww, ww, 'Armatur', nx=14, bow=0)
    n0 = len(P.v)
    P.extrude([(ce + .08, belt - .03), (ce + .08, belt - .10), (ce - .06, belt - .10), (ce - .06, belt - .03)], -ww * .92, ww * .92, 'Armatur', bow=.05, nx=14)
    P.extrude([(fz + .06, dt - .05), (fz + .004, dt - .054), (fz + .020, dt - .215), (fz + .034, dt - .230), (fz + .08, dt - .232)], -ww, ww, face, nx=14)
    P.extrude([(fz + .034, dt - .228), (fz + .05, dt - .27), (fz + .20, dt - .34), (foot - .02, dt - .40), (foot - .02, dt - .20), (fz + .08, dt - .20)], -ww, ww, 'Armatur')
    P.tube([V(-ww, dt - .058, fz - .004), V(ww, dt - .058, fz - .004)], .005, 'Chrom', 8)
    P.tube([V(-ww, dt - .222, fz + .016), V(ww, dt - .222, fz + .016)], .005, 'Chrom', 8)
    # Instrumententräger
    M = Matrix.Translation((ex, dt - .070, fz - .040)) @ Matrix.Rotation(pi, 4, 'Y') @ Matrix.Rotation(-.35, 4, 'X')

    def L(fn):
        n = len(P.v); fn(); P.xform(n, M)
    toz = Matrix.Rotation(-pi / 2, 4, 'Y')
    pods = ((0, 0, .074), (-.142, -.008, .051), (.142, -.008, .051))
    if cp or suv:
        for x, y, r in pods:
            L(lambda: P.lathe([(-.10, r * .9), (-.05, r + .006), (.022, r + .006), (.026, r + .001), (.020, r - .003), (-.004, r - .004), (-.004, .001)], ['Armatur', 'Armatur', 'Armatur', 'Chrom' if cp else 'Schwarz', 'Schwarz', 'Schwarz'], 36, Matrix.Translation((x, y, 0)) @ toz))
        L(lambda: P.rbox((.40, .10, .05), (0, -.004, -.04), 'Armatur', .02, 3))
    else:
        L(lambda: P.rbox((.45, .165, .06), (0, 0, -.036), 'Lack' if pick or van else 'Chrom', .028, 4))
        L(lambda: P.rbox((.43, .147, .06), (0, 0, -.033), 'Schwarz', .024, 4))
        L(lambda: P.rbox((.47, .016, .085), (0, .086, -.012), 'Armatur', .007, 3, (.12, 0)))
    # Radio, Knöpfe, Handschuhfach, Lüftung
    Rm = Matrix.Translation((-.02, dt - .135, fz - .012)) @ Matrix.Rotation(pi, 4, 'Y') @ Matrix.Rotation(-.19, 4, 'X')

    def K(fn):
        n = len(P.v); fn(); P.xform(n, Rm)
    K(lambda: P.rbox((.215, .082, .03), (0, 0, -.012), 'Chrom', .008, 3))
    K(lambda: P.rbox((.195, .064, .03), (0, 0, -.010), 'Schwarz', .005, 2))
    for x in (-.084, .084):
        K(lambda: P.lathe([(.0, .017), (.016, .015), (.020, .011), (.020, .001)], ['Chrom', 'Schwarz', 'Schwarz'], 20, Matrix.Translation((x, 0, .004)) @ toz))
    for i in range(5):
        K(lambda: P.rbox((.021, .012, .014), (-.05 + i * .025, -.021, .006), 'Chrom', .003, 2))
    gx = -(wi * .60) if not van else -(wi * .58)
    P.rbox((.42, .108, .012), (gx, dt - .135, fz + .006), face, .010, 3, (.095, 0))
    P.rbox((.44, .126, .004), (gx, dt - .135, fz + .010), 'Schwarz', .002, 1, (.095, 0))
    P.lathe([(0, .013), (.012, .012), (.014, .001)], 'Chrom', 16, Matrix.Translation((gx, dt - .098, fz - .002)) @ Matrix.Rotation(pi / 2, 4, 'Y'))
    P.text({'coupe': 'Endlos GT', 'sedan': 'Endlos', 'suv': '4 x 4', 'pickup': 'Endlos', 'van': 'Endlos'}[name], .036, Matrix.Translation((gx - .11, dt - .165, fz - .002)) @ Matrix.Rotation(pi, 4, 'Y'), 'Chrom', .001)
    for i in range(4):
        P.lathe([(0, .012), (.014, .010), (.016, .001)], ['Chrom', 'Schwarz'], 14, Matrix.Translation((.115 - i * .034 if i < 1 else .115, dt - .085 - i * .035, fz + .006 + i * .003)) @ Matrix.Rotation(pi / 2, 4, 'Y'))
    for x in (wi - .075, -wi + .075):  # Düsen
        P.lathe([(-.01, .040), (.012, .040), (.014, .034), (.004, .032), (.004, .001)], ['Chrom', 'Chrom', 'Schwarz', 'Schwarz'], 24, Matrix.Translation((x, dt - .125, fz + .008)) @ Matrix.Rotation(pi / 2, 4, 'Y'))
        for i in range(3):
            P.rbox((.058, .003, .010), (x, dt - .140 + i * .015, fz - .001), 'Schwarz', .001, 1, (.5, 0))
    # Säule, Hebel, Pedale, Tunnel, Schaltung
    hub = V(ex, ey - .37, ez + .40)
    tl = {'van': 1.0, 'pickup': .55}.get(name, .45)
    ax = V(0, sin(tl), -cos(tl))
    P.tube([hub - ax * .035, hub - ax * .12, hub - ax * .34], [.034, .040, .042], 'Armatur', 20)
    P.tube([hub - ax * .07 + V(.03, 0, 0), hub - ax * .06 + V(.10, .02, 0), hub - ax * .055 + V(.155, .03, 0)], [.006, .005, .009], 'Chrom', 8)
    fzp = min(foot - .10, fz + .28)
    for x, w, h in ((ex + .13, .06, .055), (ex + .02, .075, .055), (ex - .12, .055, .15)):
        P.rbox((w, h, .012), (x, floor + .13, fzp), 'Gummi', .004, 2, (.6, 0))
        P.tube([V(x, floor + .14, fzp + .01), V(x, floor + .30, fzp + .09)], .007, 'Stahl', 6)
    if not van:
        n = 0
        P.extrude([(foot, floor), (foot, floor + .19), (ez + .2, floor + .13), (rb + .5 if not pick else rb + .08, floor + .11), (rb + .5 if not pick else rb + .08, floor)], -.13, .13, 'Teppich')
    gb = V(-.0 if not van else .0, floor + (.13 if not van else 0), ez + .34)
    kn = V(.03, ey - .56 if cp else ey - .50, ez + .24)
    P.tube([gb, gb.lerp(kn, .6) + V(0, 0, .03), kn], .007, 'Chrom', 10)
    n = len(P.v); P.lathe([(-.026, .001), (-.022, .014), (0, .025), (.018, .020), (.026, .001)], 'Schwarz' if not cp else 'Holz', 18, Matrix.Translation(kn) @ Matrix.Rotation(pi / 2, 4, 'Z'))
    P.lathe([(0, .075), (.045, .035), (.06, .012)], 'Gummi', 20, Matrix.Translation(gb) @ Matrix.Rotation(pi / 2, 4, 'Z'))
    # Fußmatten
    for s in (1, -1):
        P.rbox((.42, .012, .50), (s * ex, floor + .008, min(ez + .55, foot - .30)), 'Gummi', .005, 1)
        for i in range(8):
            P.rbox((.36, .006, .012), (s * ex, floor + .016, min(ez + .55, foot - .30) - .2 + i * .057), 'Gummi', .002, 1)
    # Türverkleidung
    zr = rb + .09
    for s in (1, -1):
        x = s * (wi - .008)
        lo = floor + .02
        P.rbox((.022, belt - .05 - lo, foot - zr), (x, (belt - .05 + lo) / 2, (foot + zr) / 2), 'Leder2' if not van else 'Himmel', .006, 2)
        P.rbox((.050, .040, cowl - .02 - zr), (s * (wi + .006), belt - .024, (cowl - .02 + zr) / 2), 'Lack' if not cp else 'Armatur', .014, 4)
        for a, b in d['doors']:
            a, b = min(a, cowl - .06) - .05, max(b, zr) + .04
            c, l = (a + b) / 2, a - b
            P.rbox((.022, .17, l), (s * (wi - .024), belt - .155, c), 'Leder', .010, 3)
            m = int(l / .075)
            for i in range(m):  # Pfeifen im unteren Feld
                P.rbox((.020, belt - .32 - lo - .06, l / m * .98), (s * (wi - .024), (belt - .32 + lo) / 2, b + l / m * (i + .5)), 'Leder', .009, 3)
            P.tube([V(s * (wi - .036), belt - .247, a), V(s * (wi - .036), belt - .247, b)], .005, 'Chrom', 6)
            az = c - .02
            P.rbox((.075, .045, min(.36, l * .5)), (s * (wi - .055), belt - .275, az), 'Leder2', .020, 4)
            P.tube([V(s * (wi - .035), belt - .150, a - .10), V(s * (wi - .055), belt - .146, a - .13), V(s * (wi - .055), belt - .146, a - .22)], .0065, 'Chrom', 8)
            P.lathe([(0, .026), (.010, .024), (.012, .001)], 'Chrom', 18, Matrix.Translation((s * (wi - .036), belt - .20, a - .30)) @ Matrix.Rotation(0 if s < 0 else pi, 4, 'Y'))
            P.tube([V(s * (wi - .050), belt - .20, a - .30), V(s * (wi - .060), belt - .135, a - .26)], .006, 'Chrom', 8)
            P.lathe([(-.018, .001), (-.016, .010), (.0, .012), (.018, .009), (.020, .001)], 'Schwarz', 12, Matrix.Translation((s * (wi - .072), belt - .135, a - .26)))
        # Sonnenblenden, Haltegriff
        if d.get('open'):
            continue
        P.rbox((xt * .74, .016, .15), (s * xt * .47, roof - .018, wt - .085), 'Himmel', .007, 3, (.10, 0))
        P.tube([V(s * xt * .12, roof - .012, wt - .02), V(s * xt * .80, roof - .012, wt - .02)], .004, 'Chrom', 6)
    if not d.get('open'): P.lathe([(0, .055), (.012, .052), (.020, .03), (.022, .001)], ['Chrom', 'Weiss', 'Weiss'], 24, Matrix.Translation((0, roof + d['crownr'] + .012, (wt + rr) / 2 if not van else ez - .06)) @ Matrix.Rotation(-pi / 2, 4, 'Z'))
    # Innenspiegel
    mp = V(0, min(roof - .060, ey + .15), wt + (.02 if not cp else .0))
    MIRROR[0] = tuple(mp)
    # Sitze
    top = ey - d.get('sitz', .70)
    zs = ez + .06
    if cp:
        for s in (1, -1):
            seat(P, s * ex, .50, top, zs, .56, True, 5)
        if not d.get('two'):
            seat(P, 0, wi * 1.60, top - .02, ez - .80, .42, False, 13, .35)
    elif sed or pick:
        for s in (1, -1):
            seat(P, s * (wi * .485), wi * .955, top, zs, .56 if sed else .54, False, 8)
        if sed:
            seat(P, 0, wi * 1.70, top, ez - .84, .54, False, 15, .28)
    else:
        for s in (1, -1):
            seat(P, s * ex, .52, top, zs, .58, True, 5)
        if suv and not d.get('two'):
            seat(P, 0, 1.12, top - .02, ez - .84, .54, False, 11, .18)
    if (cp or sed) and not d.get('longroof'):  # Hutablage
        P.extrude([(rb + .06, belt - .015), (rb + .42, belt - .015), (rb + .44, belt - .03), (rb + .44, belt - .16), (rb + .06, belt - .16)], -wi, wi, 'Teppich')
        for s in (1, -1):
            P.lathe([(0, .075), (.010, .070), (.012, .001)], ['Chrom', 'Schwarz'], 24, Matrix.Translation((s * .42, belt - .014, rb + .24)) @ Matrix.Rotation(pi / 2, 4, 'Z'))
    if (suv or van) and not d.get('two'):  # Ladefläche
        zb = -.98 if suv else ez - .61
        n = 11
        for i in range(n):
            P.rbox((wi * 2 / n * .97, .02, zb - rb - .12), (-wi + wi * 2 / n * (i + .5), floor + (.03 if van else .16), (zb + rb + .1) / 2), 'Holz', .004, 1)
        if suv:
            P.rbox((wi * 2, .14, .02), (0, floor + .09, zb), 'Teppich', .003, 1)
    if d.get('bus'):
        for i in range(8):  # Sitzreihen, Haltestangen, Gepäckablage
            z = 2.55 - i * .92
            for s in (1, -1):
                seat(P, s * .68, .82, top + .04, z, .62, False, 4)
        for s in (1, -1):
            P.rbox((.30, .025, 7.6), (s * (wi - .20), roof - .30, -.8), 'Stahl', .01, 1)
            P.tube([V(s * .30, roof - .16, 3.2), V(s * .30, roof - .16, -4.6)], .016, 'Chrom', 10)
            P.tube([V(s * .30, floor + .03, 3.1), V(s * .30, roof - .02, 3.1)], .018, 'Chrom', 10)
    elif van:
        for s in (1, -1):  # Spanten im Laderaum
            for i in range(5):
                z = .45 - i * .62
                P.tube([V(s * (wi - .02), floor, z), V(s * (wi - .025), belt, z), V(s * (xt - .045), roof - .05, z)], .022, 'Himmel', 8)
        P.rbox((wi * 2, .74, .02), (0, floor + .39, .58), 'Himmel', .006, 2)  # Trennwand
        P.tube([V(-wi, floor + .78, .58), V(wi, floor + .78, .58)], .016, 'Stahl', 10)
        # Motorkasten zwischen den Sitzen
        P.rbox((.24, .34, .60), (0, floor + .17, ez - .05), 'Teppich', .04, 4)


def light_scene():
    sc = bpy.context.scene
    w = bpy.data.worlds.new('w'); sc.world = w; w.use_nodes = True
    w.node_tree.nodes['Background'].inputs[0].default_value = (.55, .68, .85, 1); w.node_tree.nodes['Background'].inputs[1].default_value = .8
    l = bpy.data.lights.new('s', 'SUN'); l.energy = 3.2; l.angle = .02
    o = bpy.data.objects.new('s', l); o.rotation_euler = (.75, .25, -.5); sc.collection.objects.link(o)
    me = bpy.data.meshes.new('b'); me.from_pydata([(-60, -60, 0), (60, -60, 0), (60, 60, 0), (-60, 60, 0)], [], [[0, 1, 2, 3]])
    m = bpy.data.materials.new('b'); m.use_nodes = True
    next(k for k in m.node_tree.nodes if k.type == 'BSDF_PRINCIPLED').inputs['Base Color'].default_value = (.32, .27, .21, 1)
    me.materials.append(m)
    sc.collection.objects.link(bpy.data.objects.new('b', me))
    sc.render.engine = 'BLENDER_EEVEE'
    sc.render.resolution_x, sc.render.resolution_y = 800, 450
    sc.view_settings.view_transform = 'AgX'


def shot(path, pos, look, fov=30):
    sc = bpy.context.scene
    c = bpy.data.cameras.new('c'); c.angle = radians(fov); c.clip_start = .03
    o = bpy.data.objects.new('c', c); sc.collection.objects.link(o)
    a, b = Vector(conv(pos)), Vector(conv(look))
    o.location = a; o.rotation_euler = (b - a).to_track_quat('-Z', 'Y').to_euler()
    sc.camera = o; sc.render.filepath = path
    bpy.ops.render.render(write_still=True)


if __name__ == '__main__':
    av = sys.argv[sys.argv.index('--') + 1:]
    name, out = av[0], av[1]
    pic = av[2] if len(av) > 2 else ''
    reset()
    build(name, '' if out == '-' else out)
    if pic:
        light_scene()
        ex, ey, ez = CARS[name]['eye']
        tmp = []
        for i, (p, l, f) in enumerate([((4.6, 1.9, 6.4), (0, .72, 0), 36), ((-4.8, 2.2, -6.2), (0, .72, 0), 36), ((ex, ey, ez), (ex - .1, ey - .32, ez + 1), 85), ((8.6, .95, 0), (0, .8, 0), 34)]):
            f_ = pic[:-4] + '_%d.png' % i
            shot(f_, p, l, f); tmp.append(f_)
        big = np.zeros((900, 1600, 4), np.float32)
        for i, f_ in enumerate(tmp):
            im = bpy.data.images.load(f_)
            a = np.array(im.pixels[:], np.float32).reshape(450, 800, 4)
            big[(450 if i < 2 else 0):(900 if i < 2 else 450), (i % 2) * 800:(i % 2) * 800 + 800] = a
            os.remove(f_)
        im = bpy.data.images.new('m', 1600, 900); im.pixels = big.ravel(); im.filepath_raw = pic; im.file_format = 'PNG'; im.save()
