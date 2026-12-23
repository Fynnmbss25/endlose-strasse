# Zehn weitere Autos und der Bus: Maße (bauen auf den fünf Grundformen in autos.py auf) und besondere Teile
from autolib import *
from math import pi, sin, cos
import copy

toz = Matrix.Rotation(-pi / 2, 4, 'Y')


def make(base, **k):
    d = copy.deepcopy(base)
    d.update(k)
    return d


def neu(C):
    coupe, sedan, suv, pickup, van = (C[k] for k in ('coupe', 'sedan', 'suv', 'pickup', 'van'))
    out = {}
    out['lambo'] = make(coupe, style='coupe', L=4.55, wr=.345, z0=-2.20, z1=2.22, colors=dict(Leder=(.02, .02, .022), Leder2=(.05, .045, .04), Himmel=(.03, .03, .03), Felge=(.05, .05, .055)),
        W=[(-2.2, .93), (-1.32, 1.0), (-.3, .93), (.5, .92), (1.32, .97), (2.22, .84)],
        H=[(-2.2, .90), (-1.4, .92), (-.8, .84), (.6, .80), (1.32, .80), (2.22, .52)],
        B=[(-2.2, .30), (-1.7, .17), (1.7, .15), (2.22, .20)], crown=[(-2.2, .01), (.8, .015), (1.5, .02), (2.22, .015)],
        tuck=.10, rs=.03, mid=.42, rm=.03, rf=.07, rr=.05, bowf=.24, bowr=.03, leanf=0,
        belt=.80, xb=.79, xt=.50, roof=1.10, cowl=1.08, wt=.24, rr_=-.42, rb=-1.35, crownr=.02,
        sides=[(0, .70, (.10, .66)), (.70, 1, None)], doors=[(.86, -.50)], eye=(.34, .93, .02), roofmat='Lack',
        gr=(.62, .075, .33), hl=(), blinker=None, face='lambo', bumper=False, hood=(.52, .22), lid=False, trims=None, two=True, plate='ES·LB 12', ziel=None, aerial=False, sitz=.60)
    out['muscle'] = make(coupe, style='coupe', L=4.95, wr=.36, z0=-2.40, z1=2.40, colors=dict(Leder=(.02, .02, .02), Leder2=(.05, .05, .052)),
        W=[(-2.4, .86), (-1.44, .98), (-.4, .93), (.6, .92), (1.44, .95), (2.4, .88)],
        H=[(-2.4, .92), (-1.6, 1.00), (-1.1, .95), (.8, .93), (1.5, .92), (2.4, .86)], B=[(-2.4, .36), (-1.7, .24), (1.7, .22), (2.4, .30)],
        rf=.05, rr=.06, belt=.935, roof=1.335, eye=(.36, 1.125, -.10), gr=(.66, .12, .64), hl=((.70, .64, .085),), blinker=(.70, .40), stripes=False, plate='ES·MC 70', tail=.72)
    out['cabrio'] = make(coupe, style='coupe', colors=dict(Leder=(.52, .44, .33), Leder2=(.35, .06, .04), Himmel=(.35, .06, .04)), L=4.5, z0=-2.17, z1=2.16,
        W=[(-2.2, .76), (-1.3, .90), (-.4, .89), (.6, .89), (1.3, .90), (2.2, .76)], rs=.14, rf=.20, rr=.20, bowf=.18, bowr=.14,
        open=True, stripes=False, plate='ES·CA 59', hl=((.60, .62, .095),), blinker=(.60, .42), gr=(.42, .09, .58))
    out['mini'] = make(sedan, style='sedan', L=3.5, wr=.29, z0=-1.62, z1=1.64, colors=dict(Leder=(.35, .30, .24), Leder2=(.05, .10, .13), Himmel=(.5, .47, .40)),
        W=[(-1.65, .62), (-1.0, .79), (-.3, .765), (.5, .765), (1.0, .79), (1.65, .64)], H=[(-1.65, .78), (-1.3, .92), (-.9, .96), (.8, .96), (1.15, .92), (1.65, .76)],
        B=[(-1.65, .34), (-1.2, .23), (1.2, .22), (1.65, .32)], crown=[(-1.65, .03), (-1, .05), (.8, .05), (1.2, .08), (1.65, .05)],
        rs=.15, rf=.24, rr=.26, belt=.95, xb=.665, xt=.53, roof=1.455, cowl=.80, wt=.42, rr_=-.80, rb=-1.14, crownr=.07,
        sides=[(0, .56, (.09, .53)), (.56, 1, (.60, .90))], doors=[(.76, -.34)], eye=(.30, 1.22, .02),
        gr=(.30, .10, .50), hl=((.47, .67, .098),), blinker=(.50, .48), hood=(.40, .14), lid=.38, tail=(.46, .62), plate='ES·KN 57', by=.40, ziel=.62, facey=.10)
    out['kombi'] = make(sedan, style='sedan', L=4.9, z0=-2.36, z1=2.30, colors=dict(Leder=(.30, .20, .11), Leder2=(.20, .13, .07), Himmel=(.52, .48, .40)),
        W=[(-2.4, .82), (-1.4, .90), (-.3, .88), (.6, .88), (1.4, .90), (2.3, .76)], H=[(-2.4, 1.00), (-1.7, 1.02), (-1.2, 1.02), (.8, 1.02), (1.5, .98), (2.3, .86)],
        rr=.10, bowr=.06, roof=1.56, rr_=-2.02, rb=-2.18, crownr=.05, sides=[(0, .35, (.055, .335)), (.35, .63, (.37, .61)), (.63, 1, (.65, .955))],
        lid=False, plate='ES·KO 64', tail=(.68, .78), wood=True, ziel=None, longroof=True)
    out['polizei'] = make(sedan, style='sedan', colors=dict(Leder=(.04, .04, .045), Leder2=(.10, .10, .11), Himmel=(.35, .35, .36)), plate='ES·PO 110', roofmat='Weiss')
    out['monster'] = make(pickup, style='pickup', colors=dict(Leder=(.03, .03, .03), Leder2=(.10, .02, .02)), Ra=.60, lift=.55, bigwheel=.62, ww=.21, wx=.10, plate='ES·MT 99', boards=False)
    out['buggy'] = make(suv, style='suv', L=3.9, wr=.40, z0=-1.72, z1=1.80, colors=dict(Leder=(.06, .06, .06), Leder2=(.03, .03, .03)),
        W=[(-1.72, .72), (-.6, .80), (.4, .80), (1.8, .62)], H=[(-1.72, .98), (-.6, .96), (.9, .96), (1.8, .78)], B=[(-1.72, .48), (-1.1, .40), (1.1, .40), (1.8, .50)],
        belt=.955, xb=.70, xt=.62, roof=1.62, cowl=.80, wt=.58, rr_=-1.02, rb=-1.20, crownr=.0, sides=[], doors=[], eye=(.32, 1.32, .06),
        open=True, face='buggy', gr=(0, 0, 0), hl=((.38, .82, .10),), blinker=(.48, .62), bumper=False, hood=False, spare=False, two=True, wx=.10, ww=.15, boards=False, plate='ES·BG 68', tailbox=(.56, .78, .14), ziel=None, aerial=False)
    out['rettung'] = make(van, style='van', colors=dict(Leder=(.10, .12, .16), Leder2=(.05, .05, .06), Himmel=(.72, .72, .70)), plate='ES·RD 112', roofmat='Weiss', gmat='Lack', schlitze=False)
    out['eiswagen'] = make(van, style='van', colors=dict(Leder=(.55, .42, .36), Leder2=(.45, .16, .20), Himmel=(.75, .68, .58)), plate='ES·EIS 1', sides=[(0, .27, (.035, .26)), (.27, .63, (.31, .60)), (.63, 1, None)], schiebe=False, schlitze=False)
    out['taxi'] = make(sedan, style='sedan', colors=dict(Leder=(.03, .03, .032), Leder2=(.07, .07, .075), Himmel=(.45, .43, .38)), plate='ES·TX 24', roofmat='Lack')
    # Stretch-Limousine: Limousine mit 1,4 m längerem Radstand, Fahrer sitzt vorn
    k = .70
    out['limo'] = make(sedan, style='sedan', L=7.0, z0=-2.95, z1=2.90, colors=dict(Leder=(.42, .38, .32), Leder2=(.05, .05, .055), Himmel=(.45, .42, .38)),
        W=[(-2.95, .76), (-2.0, .92), (-.3, .90), (1.3, .90), (2.0, .92), (2.95, .78)], H=[(-2.95, .84), (-2.4, .98), (-1.9, 1.02), (1.5, 1.02), (2.2, .98), (2.95, .88)],
        B=[(-2.95, .40), (-2.4, .27), (2.4, .26), (2.95, .36)], crown=[(-2.95, .03), (-2, .05), (1.5, .06), (2.2, .10), (2.95, .06)],
        rs=.12, rf=.16, rr=.18, xb=.775, xt=.625, roof=1.49, cowl=.74 + k, wt=.28 + k, rr_=-1.62, rb=-2.10, eye=(.35, 1.26, -.04 + k),
        sides=[(0, .25, (.045, .235)), (.25, .43, (.265, .415)), (.43, .61, (.445, .595)), (.61, .79, (.625, .775)), (.79, .93, (.805, .915)), (.93, 1, None)],
        doors=[(1.40, .52), (-1.05, -1.80)], plate='ES·VIP 1', roofmat='Lack', gr=(.44, .20, .62))
    out['feuerwehr'] = make(van, style='van', L=6.6, wr=.42, z0=-3.10, z1=2.86, colors=dict(Leder=(.05, .05, .055), Leder2=(.04, .04, .045), Himmel=(.55, .53, .50)),
        W=[(-3.1, .98), (-1, 1.02), (2.0, 1.02), (2.86, .95)], H=[(-3.1, 1.31), (2.2, 1.31), (2.86, 1.23)], B=[(-3.1, .46), (-2.3, .38), (2.3, .38), (2.86, .44)], crown=[(-3.1, .01), (2.3, .02), (2.86, .02)],
        belt=1.30, xb=.935, xt=.875, roof=2.26, cowl=2.47, wt=2.18, rr_=-2.94, rb=-3.02, Ra=.49, ww=.24, wx=-.12,
        sides=[(0, .205, (.028, .195)), (.205, .36, (.22, .345)), (.36, 1, None)], doors=[(2.42, 1.38)], eye=(.46, 1.80, 1.66), gmat='Lack', roofmat='Weiss', schiebe=False, schlitze=False, plate='ES·FW 112', hl=((.66, .90, .115),), blinker=(.66, 1.12), by=.54)
    n = 7
    u0, u1 = .115, .985
    out['bus'] = make(van, style='van', L=10.4, wr=.48, z0=-5.08, z1=5.10, colors=dict(Leder=(.10, .13, .20), Leder2=(.04, .05, .07), Himmel=(.60, .57, .50)),
        W=[(-5.1, 1.19), (-3, 1.25), (4.2, 1.25), (5.1, 1.17)], H=[(-5.1, 1.42), (5.1, 1.42)], B=[(-5.1, .52), (-4, .46), (4.2, .46), (5.1, .50)], crown=[(-5.1, .01), (5.1, .01)],
        tuck=.02, rf=.14, belt=1.41, xb=1.18, xt=1.10, roof=2.82, cowl=4.86, wt=4.72, rr_=-4.88, rb=-4.98, crownr=.09, Ra=.56,
        sides=[(0, .115, (.02, .105))] + [(u0 + (u1 - u0) * i / n, u0 + (u1 - u0) * (i + 1) / n, (u0 + (u1 - u0) * (i + .07) / n, u0 + (u1 - u0) * (i + .93) / n)) for i in range(n)] + [(.985, 1, None)],
        doors=[], eye=(.66, 1.88, 4.02), face='bus', gr=(0, 0, 0), hl=((.92, .86, .12),), blinker=(.92, 1.16), by=.62, tailbox=(1.05, 1.02, .34), platey=.84, plate='ES·BUS 10', schiebe=False, bus=True, belty=1.22)
    return out


def slab(P, prof, x0, x1, mat, mx):
    n = len(P.v)
    P.extrude(prof, x0, x1, mat)
    P.xform(n, mx)


def lightbar(A, y, z, w):
    A.rbox((w * 2, .04, .22), (0, y + .03, z), 'Schwarz', .012, 2)
    for s in (1, -1):
        A.rbox((w * .72, .12, .20), (s * w * .60, y + .11, z), 'Blaulicht', .035, 3)
        A.rbox((.03, .05, .10), (s * w * .8, y, z), 'Stahl', .006, 1)
    A.rbox((w * .42, .09, .16), (0, y + .10, z), 'Chrom', .02, 3)


def extra(name, A, I, G, d, q):
    """Teile, die nur dieses Fahrzeug hat"""
    pj, wz, wr, Ra, Wf, Bf = (q[k] for k in ('pj', 'wz', 'wr', 'Ra', 'Wf', 'Bf'))
    z0, z1, xt, xb, roof, belt, cowl, rb = (d[k] for k in ('z0', 'z1', 'xt', 'xb', 'roof', 'belt', 'cowl', 'rb'))
    side = lambda pts, w, h, m, s, st=.05: A.strip(*pj.line('side', pts, s, st), w, h, m)
    if name == 'lambo':
        for s in (1, -1):
            # schmale Leuchten: Y-Form auf der flachen Nase
            P, N = pj.line('top', [(s * .74, 1.62), (s * .66, 1.98)], step=.04); A.strip(P, N, .13, .006, 'Schwarz'); A.strip(P, N, .045, .012, 'Scheinwerfer')
            P, N = pj.line('top', [(s * .70, 1.78), (s * .52, 1.93)], step=.04); A.strip(P, N, .035, .012, 'Scheinwerfer')
            h = pj.front(s * .70, .33)
            if h: A.rbox((.20, .15, .05), h[0], 'Schwarz', .02, 2, (0, -s * .3))
            # Lufteinlass vor dem Hinterrad
            side([(.62, -.56), (.66, -.84)], .20, .010, 'Schwarz', s, .03)
            side([(.72, -.50), (.77, -.88)], .03, .022, 'Lack', s, .03)
            side([(.24, wz - Ra - .02), (.22, -wz + Ra + .02)], .09, .03, 'Schwarz', s)
            # Heckleuchten
            P, N = pj.line('rear', [(s * .32, .74), (s * .78, .74)], step=.05); A.strip(P, N, .11, .006, 'Schwarz')
            for a, b in (((.40, .77), (.56, .71)), ((.58, .77), (.74, .71))):
                P, N = pj.line('rear', [(s * a[0], a[1]), (s * b[0], b[1])], step=.04); A.strip(P, N, .028, .016, 'Ruecklicht')
            # Heckflügel
            A.rbox((.035, .24, .16), (s * .52, 1.02, -1.98), 'Schwarz', .010, 2, (.25, 0))
            A.rbox((.02, .16, .34), (s * .90, 1.15, -2.06), 'Schwarz', .008, 2)
            for i in range(3):
                A.rbox((.02, .13, .30), (s * (.14 + i * .22), .27, z0 + .06), 'Schwarz', .006, 1, (-.2, 0))
            A.lathe([(-.05, .062), (.04, .062), (.045, .052), (.0, .050), (.0, .001)], ['Chrom', 'Chrom', 'Schwarz', 'Schwarz'], 24, Matrix.Translation((s * .14, .47, z0 + .0)) @ Matrix.Rotation(pi / 2, 4, 'Y'))
        A.extrude([(-1.86, 1.135), (-2.10, 1.165), (-2.22, 1.20), (-2.22, 1.185), (-2.08, 1.145)], -.89, .89, 'Lack', nx=8, bow=.04)
        for i in range(6):  # Lamellen über dem Motor
            z = -.62 - i * .145
            y = roof - .02 - (roof - belt) * ((z + .42) / (rb + .42))
            A.rbox((1.02 - i * .012, .014, .135), (0, y + .035, z), 'Schwarz', .005, 1, (.10, 0))
        P, N = pj.line('front', [(-.72, .25), (.72, .25)], step=.05); A.strip(P, N, .035, .06, 'Schwarz')  # Spoilerlippe
        h = pj.top(0, 1.98)
        A.lathe([(0, .040), (.006, .038), (.008, .001)], ['Schwarz', 'Blinker'], 20, Matrix.Translation(h[0]) @ Matrix.Rotation(pi / 2, 4, 'Z'))
        # Kanten auf der Haube
        for s in (1, -1):
            A.strip(*pj.line('top', [(s * .60, 1.20), (s * .28, 1.92)], step=.06), .02, .012, 'Lack')
    if name == 'muscle':
        # Kompressor, der durch die Haube ragt
        y = pj.top(0, 1.25)[0].y
        A.rbox((.44, .12, .56), (0, y + .05, 1.25), 'Stahl', .03, 3)
        for i in range(9):
            A.rbox((.46, .05, .014), (0, y + .10, 1.03 + i * .055), 'Chrom', .004, 1)
        A.rbox((.40, .15, .34), (0, y + .20, 1.24), 'Chrom', .05, 3, (-.05, 0))
        A.rbox((.34, .09, .02), (0, y + .205, 1.412), 'Schwarz', .02, 2, (-.05, 0))
        for s in (1, -1):
            A.strip(*pj.line('top', [(s * .40, z1 - .16), (s * .40, cowl + .20)], step=.06), .13, .0012, 'Blinker')
            A.tube([V(s * (Wf(0) - .02), .27, .80), V(s * (Wf(0) + .03), .25, .6), V(s * (Wf(0) + .03), .25, -.85), V(s * (Wf(0) + .06), .25, -.95)], .045, 'Chrom', 14)
            A.rbox((.03, .17, .14), (s * .62, pj.top(.62, z0 + .20)[0].y + .08, z0 + .20), 'Lack', .01, 2)
        yy = pj.top(0, z0 + .2)[0].y
        A.extrude([(z0 + .34, yy + .165), (z0 + .06, yy + .215), (z0 + .05, yy + .195), (z0 + .32, yy + .145)], -.86, .86, 'Lack', nx=8, bow=-.03)
    if name == 'cabrio':
        # zusammengefaltetes Verdeck und Frontscheibenrahmen
        for i in range(4):
            A.tube([V(s_ / 10 * .76, belt + .05 + i * .022, rb + .26 - i * .09 - .10 * (1 - (s_ / 10)**2)) for s_ in range(-10, 11)], .055, 'Leder2', 12, up=(0, 1, 0), flat=.8)
        for s in (1, -1):
            A.strip(*pj.line('side', [(.66, z1 - .35), (.60, z0 + .35)], s, .06), .03, .012, 'Chrom')
    if name == 'mini':
        for s in (1, -1):  # Faltdach-Streifen
            pass
        A.rbox((.66, .03, .74), (0, roof + .115, -.20), 'Schwarz', .012, 2)
        for i in range(5):
            A.rbox((.67, .018, .02), (0, roof + .132, -.50 + i * .15), 'Leder2', .008, 1)
    if name == 'kombi':
        for s in (1, -1):
            for a, b in ((wz - Ra - .06, -wz + Ra + .06), (-wz - Ra - .05, z0 + .16), (z1 - .32, wz + Ra + .05)):
                side([(.70, a), (.70, b)], .24, .008, 'Holz', s)
                for y in (.585, .815):
                    side([(y, a), (y, b)], .024, .016, 'Weiss', s)
        P, N = pj.line('rear', [(-.50, .84), (.50, .84)], step=.06); A.strip(P, N, .15, .008, 'Holz')
        for s in (1, -1):  # Dachreling
            A.tube([V(s * .50, roof + .02, .02), V(s * .50, roof + .10, -.04), V(s * .50, roof + .10, -1.80), V(s * .50, roof + .02, -1.86)], .013, 'Chrom', 8)
        A.rbox((.62, .22, .48), (.05, roof + .20, -1.05), 'Leder2', .04, 3)  # Koffer
        A.rbox((.50, .16, .38), (-.02, roof + .39, -1.02), 'Leder', .035, 3)
        for z in (-.92, -1.18):
            A.rbox((.64, .235, .03), (.05, roof + .20, z), 'Schwarz', .008, 1)
    if name == 'polizei':
        for s in (1, -1):
            side([(.70, .66), (.70, -.98)], .52, .003, 'Weiss', s)
            h = pj.side(.70, -.20, s)
            A.text('POLIZEI', .26, Matrix.Translation(h[0] + V(s * .012, 0, 0)) @ Matrix.Rotation(s * pi / 2, 4, 'Y'), 'Schwarz', .003)
            h = pj.side(.93, cowl - .28, s)
            A.lathe([(-.10, .03), (-.02, .07), (.03, .075), (.04, .06)], ['Chrom', 'Chrom', 'Scheinwerfer'], 20, Matrix.Translation(h[0] + V(s * .02, .19, .0)) @ toz)  # Suchscheinwerfer
        A.text('POLIZEI', .20, Matrix.Translation((0, pj.top(0, 1.5)[0].y + .02, 1.52)) @ Matrix.Rotation(-pi / 2, 4, 'X'), 'Weiss', .002)
        lightbar(A, roof + .085, -.20, .52)
        for s in (1, -1):  # Rammbügel
            A.tube([V(s * .30, .36, z1 + .05), V(s * .30, .80, z1 + .11)], .024, 'Schwarz', 10)
        for y in (.45, .62, .79):
            A.tube([V(-.46, y, z1 + .07), V(-.30, y, z1 + .10), V(.30, y, z1 + .10), V(.46, y, z1 + .07)], .020, 'Schwarz', 10)
    if name == 'taxi':
        for s in (1, -1):
            for i in range(26):  # Schachbrettstreifen
                z = .98 - i * .085
                side([(.78 + .05 * (i % 2), z), (.78 + .05 * (i % 2), z - .083)], .05, .003, 'Schwarz', s, .04)
            h = pj.side(.60, -.20, s)
            A.text('TAXI', .20, Matrix.Translation(h[0] + V(s * .014, 0, 0)) @ Matrix.Rotation(s * pi / 2, 4, 'Y'), 'Schwarz', .003)
        A.rbox((.62, .035, .20), (0, roof + .075, .02), 'Schwarz', .01, 2)
        A.rbox((.56, .16, .15), (0, roof + .17, .02), 'Scheinwerfer', .035, 3)
        for r in (0, pi):
            A.text('TAXI', .13, Matrix.Translation((0, roof + .17, .02)) @ Matrix.Rotation(r, 4, 'Y') @ Matrix.Translation((0, 0, .077)), 'Schwarz', .002)
    if name == 'limo':
        for s in (1, -1):
            side([(.66, z1 - .45), (.66, z0 + .45)], .035, .016, 'Chrom', s)
            side([(.30, 1.46), (.30, -1.46)], .05, .02, 'Chrom', s)
            # Standarten auf den Kotflügeln
            y = pj.top(s * .62, 2.45)[0].y
            A.tube([V(s * .62, y - .02, 2.45), V(s * .62, y + .30, 2.45)], .005, 'Chrom', 8)
            A.rbox((.004, .10, .17), (s * .62, y + .24, 2.36), 'Rot', .001, 1)
        # Fahrgastraum: Bank längs, Rückbank, Bar mit Flaschen, Trennscheibe
        fl = .33
        I.rbox((.44, .26, 1.55), (.50, fl + .16, -.62), 'Leder', .05, 3)
        I.rbox((.12, .46, 1.55), (.68, fl + .44, -.62), 'Leder', .04, 3)
        I.rbox((1.36, .26, .50), (0, fl + .16, -1.62), 'Leder', .05, 3)
        I.rbox((1.36, .52, .14), (0, fl + .46, -1.86), 'Leder', .05, 3, (-.18, 0))
        I.rbox((.30, .48, 1.05), (-.55, fl + .24, -.52), 'Holz', .02, 3)
        I.rbox((.32, .02, 1.08), (-.55, fl + .49, -.52), 'Chrom', .006, 2)
        for i in range(5):
            I.lathe([(0, .03), (.14, .03), (.19, .011), (.25, .011), (.25, .001)], 'Glas' if i % 2 else 'Holz', 12, Matrix.Translation((-.58, fl + .50, -.15 - i * .17)) @ Matrix.Rotation(pi / 2, 4, 'Z'))
        I.rbox((1.40, .42, .03), (0, fl + .34, .26), 'Leder2', .01, 2)
    if name == 'feuerwehr':
        for s in (1, -1):
            for a, b in ((z1 - .45, wz + Ra + .05), (wz - Ra - .05, -wz + Ra + .05), (-wz - Ra - .05, z0 + .16)):
                side([(1.16, a), (1.16, b)], .13, .004, 'Weiss', s)
            A.text('FEUERWEHR', .27, Matrix.Translation((s * (xb - .040), 2.02, -1.0)) @ Matrix.Rotation(s * pi / 2, 4, 'Y') @ Matrix.Rotation(-.065, 4, 'X'), 'Weiss', .006)
            for j in range(3):  # Rollläden der Gerätefächer
                zc = .04 - j * 1.02
                for i in range(11):
                    y = 1.36 + i * .046
                    A.rbox((.02, .038, .92), (s * (xb + .010 - (y - 1.30) * .058), y, zc), 'Stahl', .006, 1)
                A.rbox((.03, .035, .30), (s * (xb + .018), 1.40, zc), 'Chrom', .008, 2)
            A.tube([V(s * (xt - .05), roof + .05, 1.0), V(s * (xt - .05), roof + .14, .96), V(s * (xt - .05), roof + .14, -2.80), V(s * (xt - .05), roof + .05, -2.86)], .015, 'Chrom', 8)
            A.rbox((.14, .10, .10), (s * .62, roof + .13, -2.72), 'Blaulicht', .035, 3)
            # Leiter, zweiteilig
            for y, x0, za, zb in ((.22, .30, 1.35, -3.05), (.30, .23, .95, -2.80)):
                A.rbox((.035, .07, za - zb), (s * x0, roof + y, (za + zb) / 2), 'Stahl', .008, 2)
        for y, x0, za, zb in ((.22, .30, 1.35, -3.05), (.30, .23, .95, -2.80)):
            for i in range(int((za - zb) / .29)):
                z = za - .12 - i * .29
                A.tube([V(-x0, roof + y, z), V(x0, roof + y, z)], .013, 'Stahl', 8)
        for z in (.6, -1.9):
            A.rbox((1.1, .07, .08), (0, roof + .15, z), 'Schwarz', .01, 2)
        lightbar(A, roof + .10, 1.72, .70)
        P, N = pj.line('front', [(-.62, 1.10), (.62, 1.10)], step=.05); A.strip(P, N, .11, .006, 'Weiss')
        # Schlauchhaspel am Heck
        A.lathe([(-.36, .30), (-.33, .30), (-.33, .22), (.33, .22), (.33, .30), (.36, .30)], ['Rot', 'Rot', 'Weiss', 'Rot', 'Rot'], 28, Matrix.Translation((0, .98, z0 - .20)))
        for i in range(9):
            A.lathe([(-.034, .225), (0, .262), (.034, .225)], 'Leder2', 28, Matrix.Translation((-.29 + i * .072, .98, z0 - .20)))
        for s in (1, -1):
            A.rbox((.03, .10, .30), (s * .39, .98, z0 - .10), 'Stahl', .01, 2)
    if name == 'rettung':
        for s in (1, -1):
            for a, b in ((z1 - .40, wz + Ra + .04), (wz - Ra - .04, -wz + Ra + .04), (-wz - Ra - .04, z0 + .14)):
                side([(.86, a), (.86, b)], .20, .004, 'Rot', s)
            h = pj.side(1.05, -.30, s)
            A.text('RETTUNG', .24, Matrix.Translation((s * (xb + .03), 1.50, -.95)) @ Matrix.Rotation(s * pi / 2, 4, 'Y') @ Matrix.Rotation(-.10, 4, 'X'), 'Rot', .004)
        P, N = pj.line('front', [(-.78, .98), (.78, .98)], step=.05); A.strip(P, N, .10, .006, 'Rot')
        lightbar(A, roof + .11, 1.05, .62)
        for s in (1, -1):
            A.rbox((.16, .10, .10), (s * .50, roof + .10, -1.95), 'Blaulicht', .035, 3)
    if name == 'eiswagen':
        # Verkaufsklappe rechts, Rüschen, Eistüte auf dem Dach
        for s in (1, -1):
            for i in range(26):
                z = 1.05 - i * .13
                A.lathe([(0, .065), (.012, .062), (.014, .001)], 'Weiss' if i % 2 else 'Rosa', 14, Matrix.Translation((s * (xb + .022), 1.185, z)) @ (Matrix.Rotation(pi, 4, 'Y') if s < 0 else Matrix()))
            A.text('EIS', .42, Matrix.Translation((s * (xb - .015), 1.56, -1.48)) @ Matrix.Rotation(s * pi / 2, 4, 'Y') @ Matrix.Rotation(-.10, 4, 'X'), 'Rot', .02)
            for i in range(9):  # Markise
                n = len(A.v)
                A.rbox((.52, .018, .165), (.26, 0, 0), 'Weiss' if i % 2 else 'Rosa', .004, 1)
                A.xform(n, Matrix.Translation((s * (xt + .03), roof - .06, .72 - i * .165)) @ (Matrix.Rotation(pi, 4, 'Y') if s < 0 else Matrix()) @ Matrix.Rotation(-.42, 4, 'Z'))
            A.rbox((.24, .03, 1.42), (s * (xb + .11), 1.225, .06), 'Holz', .010, 2)
        M = Matrix.Translation((0, roof + .10, -.55)) @ Matrix.Rotation(.0, 4, 'X') @ Matrix.Rotation(pi / 2, 4, 'Z')
        A.lathe([(0, .03), (.02, .10), (.62, .30), (.64, .33), (.70, .33), (.70, .001)], 'Waffel', 28, M)
        for i in range(5):
            A.lathe([(.08 + i * .13, .125 + i * .042), (.095 + i * .13, .137 + i * .042), (.11 + i * .13, .135 + i * .042)], 'Holz', 28, M)
        for x, y, z, r, m in ((.80, 0, .15, .25, 'Rosa'), (.80, 0, -.15, .25, 'Weiss'), (1.08, 0, 0, .24, 'Leder2')):
            A.lathe([(x - r * cos(a * pi / 12), max(.001, r * sin(a * pi / 12))) for a in range(13)], m, 24, M @ Matrix.Translation((0, y, z)))
        A.lathe([(1.31, .001), (1.32, .04), (1.36, .055), (1.40, .04), (1.41, .001)], 'Rot', 16, M)
    if name == 'monster':
        for s in (1, -1):  # Flammen, Überrollbügel, Federn (Maße vor dem Anheben um 0,55)
            for i, (y, l) in enumerate(((.98, .95), (.86, .70), (.92, .50))):
                side([(y, .50), (y - .03, .50 - l * .6), (y + .04, .50 - l)], .05 - i * .008, .003, 'Gelb', s, .04)
            for z in (wz, -wz):
                A.tube([V(s * .62, .12, z), V(s * .62, .60, z - .05)], .055, 'Rot', 12)
                for k in range(6):
                    A.lathe([(-.012, .075), (.012, .075)], 'Gelb', 16, Matrix.Translation((s * .62, .18 + k * .07, z - k * .007)) @ Matrix.Rotation(pi / 2, 4, 'Z'))
                A.tube([V(s * .40, .28, z * .35), V(s * .55, .08, z)], .035, 'Chrom', 10)
            A.tube([V(s * .74, 1.08, -.55), V(s * .70, 1.92, -.60), V(s * .60, 1.98, -.60), V(0, 1.98, -.60)], .034, 'Schwarz', 12)
            A.tube([V(s * .70, 1.90, -.62), V(s * .74, 1.10, -1.75)], .030, 'Schwarz', 12)
        for z in (wz, -wz):
            A.tube([V(-.90, .07, z), V(.90, .07, z)], .065, 'Schwarz', 14)
            A.lathe([(-.16, .06), (-.10, .15), (.10, .15), (.16, .06)], 'Stahl', 18, Matrix.Translation((0, .07, z)))
        A.tube([V(0, .10, wz), V(0, .28, .2), V(0, .10, -wz)], .035, 'Stahl', 10)
        for i in range(4):
            x = -.42 + i * .28
            A.lathe([(-.06, .085), (.03, .09), (.035, .08), (.02, .075), (.03, .001)], ['Schwarz', 'Schwarz', 'Schwarz', 'Scheinwerfer'], 20, Matrix.Translation((x, 2.07, -.58)) @ toz)
    if name == 'buggy':
        for s in (1, -1):
            # Überrollkäfig
            A.tube([V(s * .70, .94, cowl + .02), V(s * .64, 1.62, .56), V(s * .62, 1.70, .42), V(s * .60, 1.71, -.55), V(s * .60, 1.66, -.72), V(s * .60, .96, -1.52)], .030, 'Weiss', 12)
            A.tube([V(s * .70, .92, -.52), V(s * .62, 1.69, -.52)], .030, 'Weiss', 12)
            A.tube([V(s * .68, 1.10, .74), V(s * .72, 1.12, .1), V(s * .68, 1.10, -.52)], .020, 'Weiss', 10)
            for z in (wz, -wz):
                h = pj.side(.60, z, s)
                A.tube([h[0] - V(s * .05, .10, 0), V(s * (Wf(z) + .10), wr, z)], .035, 'Stahl', 10)
                A.tube([h[0] + V(0, .20, 0), V(s * (Wf(z) + .03), wr + .03, z)], .028, 'Blinker', 10)
                n = len(A.v)  # Kotflügel
                A.lathe([(-.13, wr + .06), (.13, wr + .06)], 'Lack', 18, Matrix.Translation((s * (Wf(z) + .10), wr, z)), arc=(-1.05, 1.05))
                A.lathe([(-.13, wr + .05), (.13, wr + .05)], 'Schwarz', 18, Matrix.Translation((s * (Wf(z) + .10), wr, z)), arc=(-1.05, 1.05))
            A.tube([V(s * .30, .80, z0 - .02), V(s * .34, .92, z0 - .14), V(s * .34, 1.16, z0 - .18)], .034, 'Chrom', 12)
            A.lathe([(-.05, .075), (.03, .08), (.035, .07), (.03, .001)], ['Schwarz', 'Schwarz', 'Scheinwerfer'], 18, Matrix.Translation((s * .26, 1.79, .42)) @ toz)
        for z, y in ((.42, 1.70), (-.52, 1.70)):
            A.tube([V(-.61, y, z), V(.61, y, z)], .028, 'Weiss', 12)
        A.rbox((1.14, .012, .94), (0, 1.735, -.05), 'Lack2', .005, 1)
        # Motor am Heck
        A.rbox((.46, .26, .30), (0, 1.02, z0 + .16), 'Stahl', .04, 3)
        for i in range(7):
            A.rbox((.58, .012, .24), (0, .94 + i * .032, z0 + .14), 'Chrom', .003, 1)
        A.lathe([(-.05, .09), (.05, .09), (.05, .001)], 'Chrom', 20, Matrix.Translation((0, 1.21, z0 + .18)) @ Matrix.Rotation(pi / 2, 4, 'Z'))
        for s in (1, -1):
            A.tube([V(s * .44, .46, z1 - .10), V(s * .44, .60, z1 + .10), V(s * .40, .80, z1 + .12), V(0, .80, z1 + .15)], .026, 'Weiss', 12)
        A.tube([V(-.44, .60, z1 + .10), V(0, .58, z1 + .14), V(.44, .60, z1 + .10)], .024, 'Weiss', 12)
        A.tube([V(-.35, 1.0, -1.45), V(-.36, 1.9, -1.50), V(-.36, 2.5, -1.62)], [.008, .005, .003], 'Weiss', 6)
        A.extrude([(-1.62, 2.50), (-1.62, 2.30), (-1.98, 2.40)], -.365, -.355, 'Blinker')
    if name == 'bus':
        for y in (.80, .86, .92, .98, 1.04):
            A.strip(*pj.line('front', [(-.62, y), (.62, y)], step=.06), .028, .014, 'Chrom')
        A.strip(*pj.line('front', [(-1.08, 1.33), (1.08, 1.33)], step=.06), .035, .012, 'Chrom')
        for s in (1, -1):
            for y in (1.30, .74):
                for a, b in ((z1 - .5, wz + Ra + .05), (wz - Ra - .05, -wz + Ra + .05), (-wz - Ra - .05, z0 + .3)) if y < 1 else ((z1 - .5, z0 + .3),):
                    side([(y, a), (y, b)], .05, .014, 'Schwarz' if y < 1 else 'Chrom', s, .12)
            for i in range(3):  # Gepäckklappen
                a = wz - Ra - .20 - i * 1.55
                for za, zb in ((a, a - 1.40),):
                    A.strip(*pj.line('side', [(1.16, za), (.80, za), (.80, zb), (1.16, zb), (1.16, za)], s, .05), .010, .001, 'Schwarz', lift=.001)
                    h = pj.side(.88, (za + zb) / 2, s); A.rbox((.02, .03, .14), h[0], 'Chrom', .006, 2)
            h = pj.side(1.0, -3.95, s)
            for i in range(6):
                A.rbox((.012, .02, .62), (h[0].x, .84 + i * .055, -4.45), 'Schwarz', .004, 1)
            A.text('ENDLOS REISEN', .30, Matrix.Translation((s * (xt + .035), roof - .13, -.4)) @ Matrix.Rotation(s * pi / 2, 4, 'Y') @ Matrix.Rotation(-.06, 4, 'X'), 'Schwarz', .004)
        # Türen: vorne rechts
        A.strip(*pj.line('side', [(1.38, 4.55), (.62, 4.55), (.62, 3.62), (1.38, 3.62)], -1, .05), .012, .001, 'Schwarz', lift=.001)
        A.strip(*pj.line('side', [(1.38, 4.08), (.62, 4.08)], -1, .05), .012, .001, 'Schwarz', lift=.001)
        # Zielschild
        A.rbox((1.30, .20, .10), (0, roof + .02, d['wt'] + .16), 'Schwarz', .02, 2)
        A.text('ENDLOSE STRASSE', .125, Matrix.Translation((0, roof + .02, d['wt'] + .215)), 'Blinker', .002)
        A.rbox((1.5, .16, 2.0), (0, roof + .16, -3.2), 'Weiss', .05, 3)  # Klimagerät
        for z in (2.4, -.6):
            A.rbox((.7, .07, .7), (0, roof + .13, z), 'Weiss', .03, 3)
