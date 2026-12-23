# Baut Waffen und Autoteile: blender --background --factory-startup --python waffen.py -- <Ordner für glb> [Bild.png]
# Maße in Metern, x links, y oben, z vorne. Waffen: Ursprung in der rechten Hand am Griff.
import sys, os, math
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy
import autolib as A
from mathutils import Matrix
from math import radians, pi

A.MATS.update({
    'Brueniert': ((.045, .047, .052), .34, .75, 1), 'Polymer': ((.028, .028, .03), .62, 0, 1), 'Silber': ((.62, .62, .64), .26, 1, 1),
    'Nussholz': ((.30, .125, .045), .42, 0, 1), 'Esche': ((.62, .42, .22), .5, 0, 1), 'Oliv': ((.13, .16, .07), .6, 0, 1),
    'Messing': ((.75, .5, .16), .3, 1, 1), 'Rot': ((.6, .03, .02), .45, 0, 1), 'Linse': ((.05, .10, .16), .05, .2, 1),
    'Guss': ((.22, .22, .235), .55, .6, 1), 'Lampe': ((.95, .93, .8), .1, 0, 1), 'Orange': ((.85, .28, .03), .5, 0, 1),
})
A.NAMES[:] = list(A.MATS)
A.IDX.clear(); A.IDX.update({n: i for i, n in enumerate(A.NAMES)})


class P(A.Part):
    def ex(self, prof, w, mat, x=0):
        self.extrude(prof, x - w / 2, x + w / 2, mat)

    def bar(self, z0, z1, y, r, mat, x=0, n=18):
        self.tube([(x, y, z0), (x, y, z1)], r, mat, n)

    def ringed(self, z0, z1, y, r, mat):  # hohle Mündung: Ring und dunkles Loch
        self.lathe([(0, r * .55), (0, r), (z1 - z0, r), (z1 - z0, r * .55), (z1 - z0 - r * 2, r * .55)], mat, 18, Matrix.Translation((0, y, z0)) @ Matrix.Rotation(-pi / 2, 4, 'Y'))

    def guard(self, z0, z1, y, h, mat='Brueniert'):  # Abzugsbügel mit Abzug
        self.tube([(0, y, z0), (0, y - h * .8, z0 + .004), (0, y - h, z0 + .014), (0, y - h, z1 - .014), (0, y - h * .7, z1 - .002), (0, y, z1)], .0032, mat, 8, up=(1, 0, 0), flat=1.8)
        zm = (z0 + z1) / 2
        self.tube([(0, y, zm), (0, y - h * .4, zm + .004), (0, y - h * .75, zm - .001)], .003, mat, 8)

    def grip(self, y, z0, z1, l, lean, w, mat):
        self.ex([(z0, y), (z1, y), (z1 - lean * .4, y - l * .45), (z1 - lean, y - l), (z0 - lean, y - l), (z0 - lean * .62, y - l * .5)], w, mat)


def glock():
    p = P('glock')
    p.ex([(-.052, .040), (-.052, .066), (-.046, .070), (.132, .070), (.136, .064), (.136, .040)], .027, 'Brueniert')
    for i in range(6):
        for s in (1, -1):
            p.rbox((.0015, .022, .003), (s * .0137, .055, -.044 + i * .0062), 'Polymer', .0004, 1)
    p.ex([(-.050, .040), (.130, .040), (.130, .024), (.052, .020), (-.040, .018)], .026, 'Polymer')
    p.grip(.026, -.044, .012, .115, .026, .030, 'Polymer')
    p.guard(.010, .062, .022, .032, 'Polymer')
    p.ringed(.130, .139, .055, .0075, 'Silber')
    p.rbox((.004, .005, .006), (0, .072, .124), 'Weiss', .001, 1)
    p.rbox((.016, .006, .007), (0, .072, -.044), 'Polymer', .001, 1)
    return p


def pistole():
    p = P('pistole')
    p.ex([(-.055, .040), (-.057, .062), (-.050, .069), (.148, .069), (.153, .062), (.153, .042)], .025, 'Silber')
    for i in range(7):
        for s in (1, -1):
            p.rbox((.0015, .020, .0025), (s * .0127, .054, -.050 + i * .0055), 'Brueniert', .0004, 1)
    p.ex([(-.058, .040), (.150, .042), (.146, .026), (.055, .022), (-.050, .022)], .023, 'Silber')
    p.grip(.026, -.042, .010, .112, .024, .023, 'Silber')
    for s in (1, -1):
        p.ex([(-.040, .010), (.004, .010), (-.012, -.074), (-.056, -.074)], .005, 'Nussholz', s * .0135)
    p.guard(.008, .060, .024, .030, 'Silber')
    p.tube([(0, .050, -.056), (0, .064, -.066), (0, .068, -.074)], .004, 'Brueniert', 8)
    p.ringed(.148, .158, .053, .0085, 'Brueniert')
    p.rbox((.004, .006, .010), (0, .071, .140), 'Brueniert', .001, 1)
    p.rbox((.016, .007, .008), (0, .071, -.046), 'Brueniert', .001, 1)
    return p


def revolver():
    p = P('revolver')
    p.ex([(-.052, .030), (-.046, .070), (-.030, .079), (.066, .079), (.066, .016), (.050, .010), (-.010, .010)], .016, 'Silber')
    p.lathe([(0, .004), (0, .019), (.003, .0215), (.040, .0215), (.044, .019), (.044, .004)], 'Brueniert', 24, Matrix.Translation((0, .047, .008)) @ Matrix.Rotation(-pi / 2, 4, 'Y'))
    for i in range(6):
        a = i * pi / 3 + pi / 6
        p.bar(.030, .0525, .047 + math.sin(a) * .0135, .0048, 'Messing', math.cos(a) * .0135, 10)
        p.bar(.012, .040, .047 + math.sin(a + pi / 6) * .0212, .0030, 'Silber', math.cos(a + pi / 6) * .0212, 8)
    p.ringed(.064, .215, .062, .0095, 'Silber')
    p.bar(.066, .150, .040, .0055, 'Silber')
    p.ex([(.066, .071), (.213, .071), (.213, .076), (.066, .078)], .007, 'Silber')
    p.ex([(.196, .076), (.212, .076), (.204, .088), (.198, .088)], .004, 'Orange')
    p.ex([(-.046, .030), (-.004, .012), (-.018, -.020), (-.044, -.078), (-.080, -.068), (-.060, -.012), (-.062, .018)], .030, 'Nussholz')
    p.guard(.000, .052, .014, .032, 'Silber')
    p.tube([(0, .060, -.044), (0, .080, -.056), (0, .084, -.066)], .004, 'Brueniert', 8)
    return p


def uzi():
    p = P('uzi')
    p.rbox((.040, .058, .270), (0, .058, .030), 'Brueniert', .004, 2)
    p.rbox((.044, .024, .200), (0, .026, .030), 'Polymer', .004, 2)
    p.grip(.020, -.026, .026, .115, .004, .034, 'Polymer')
    p.rbox((.024, .130, .032), (0, -.140, .000), 'Brueniert', .003, 2)
    p.guard(.026, .080, .018, .034, 'Polymer')
    p.ringed(.160, .215, .055, .011, 'Brueniert')
    p.rbox((.036, .034, .060), (0, .034, .130), 'Polymer', .005, 2)
    p.rbox((.012, .012, .020), (0, .092, .020), 'Polymer', .003, 1)
    for z in (-.090, .150):
        for s in (1, -1):
            p.rbox((.004, .020, .014), (s * .011, .094, z), 'Brueniert', .001, 1)
    p.tube([(.014, .040, -.100), (.014, .040, -.260), (.014, -.030, -.270)], .005, 'Brueniert', 8)
    p.tube([(-.014, .040, -.100), (-.014, .040, -.260), (-.014, -.030, -.270)], .005, 'Brueniert', 8)
    p.rbox((.040, .016, .008), (0, -.030, -.270), 'Brueniert', .002, 1)
    return p


def stock(p, mat, y0=.030, y1=-.010, l=.34, h=.115, w=.036, z=-.045):
    p.ex([(z, y0 + .022), (z, y0 - .020), (z - .09, y1 - .030), (z - l + .010, y1 - h + .020), (z - l, y1 - h + .028), (z - l - .004, y1 + .014), (z - l + .008, y1 + .024), (z - .10, y0 + .006)], w, mat)
    p.ex([(z - l + .002, y1 - h + .024), (z - l - .012, y1 - h + .026), (z - l - .016, y1 + .016), (z - l - .002, y1 + .018)], w * 1.02, 'Gummi')


def schrot():
    p = P('schrot')
    p.ex([(-.060, .022), (-.050, .060), (-.030, .076), (.150, .076), (.156, .070), (.156, .018), (-.010, .014)], .036, 'Brueniert')
    p.rbox((.004, .020, .070), (-.0185, .056, .060), 'Silber', .001, 1)
    p.ringed(.150, .640, .062, .0125, 'Brueniert')
    p.bar(.150, .560, .034, .0125, 'Brueniert')
    p.bar(.555, .572, .034, .0150, 'Brueniert')
    p.rbox((.012, .044, .012), (0, .048, .545), 'Brueniert', .002, 1)
    p.lathe([(0, .013), (0, .023), (.006, .025), (.164, .025), (.170, .023), (.170, .013)], 'Nussholz', 20, Matrix.Translation((0, .034, .250)) @ Matrix.Rotation(-pi / 2, 4, 'Y'))
    for i in range(10):
        p.lathe([(0, .0245), (0, .0262), (.004, .0262), (.004, .0245)], 'Nussholz', 20, Matrix.Translation((0, .034, .268 + i * .0142)) @ Matrix.Rotation(-pi / 2, 4, 'Y'))
    p.bar(.628, .634, .078, .003, 'Messing', n=8)
    p.guard(.004, .066, .017, .034)
    p.ex([(-.030, .050), (-.012, .014), (-.030, -.012), (-.075, -.030), (-.092, -.002), (-.062, .034)], .034, 'Nussholz')
    stock(p, 'Nussholz', .024, .004, .33, .120, .036, -.055)
    return p


def curved_mag(p, z, y, l, w, d, bend, mat, n=8):
    pts = []
    for i in range(n + 1):
        t = i / n
        pts.append((z + bend * t * t, y - l * t))
    a = [(q[0] - d / 2, q[1]) for q in pts]
    b = [(q[0] + d / 2, q[1]) for q in pts]
    p.ex(a + b[::-1], w, mat)
    for i in range(2, n, 2):
        for s in (1, -1):
            p.rbox((.002, .004, d * .86), (s * w / 2, pts[i][1], pts[i][0]), mat, .0008, 1)


def ak47():
    p = P('ak47')
    p.ex([(-.075, .018), (-.075, .062), (.150, .062), (.150, .018)], .034, 'Brueniert')
    p.ex([(-.072, .062), (-.066, .080), (-.050, .087), (.110, .087), (.122, .080), (.124, .062)], .032, 'Brueniert')
    for i in range(6):
        p.rbox((.033, .003, .006), (0, .087, -.030 + i * .022), 'Brueniert', .001, 1)
    p.rbox((.004, .016, .090), (-.0175, .050, .035), 'Silber', .001, 1)
    p.tube([(-.018, .058, .090), (-.040, .058, .092)], .005, 'Silber', 8)
    curved_mag(p, .098, .030, .200, .026, .058, .085, 'Brueniert')
    p.grip(.022, -.040, .000, .100, .030, .028, 'Nussholz')
    p.guard(.004, .062, .020, .034)
    p.ex([(.152, .020), (.160, .010), (.300, .016), (.312, .026), (.312, .050), (.152, .052)], .040, 'Nussholz')
    p.ex([(.160, .058), (.160, .086), (.170, .092), (.290, .088), (.298, .080), (.298, .058)], .032, 'Nussholz')
    p.rbox((.030, .046, .016), (0, .060, .320), 'Brueniert', .003, 2)
    p.bar(.300, .470, .081, .009, 'Brueniert')
    p.ringed(.150, .600, .050, .0085, 'Brueniert')
    p.ringed(.585, .625, .050, .0115, 'Brueniert')
    p.ex([(.440, .050), (.476, .050), (.470, .086), (.452, .086)], .016, 'Brueniert')
    p.ex([(.545, .050), (.575, .050), (.566, .096), (.556, .096)], .010, 'Brueniert')
    p.tube([(0, .094, .561), (0, .112, .561)], .002, 'Brueniert', 6)
    p.lathe([(0, .008), (0, .0095), (.010, .0095), (.010, .008)], 'Brueniert', 14, Matrix.Translation((0, .108, .556)) @ Matrix.Rotation(-pi / 2, 4, 'Y'))
    p.ex([(.132, .084), (.168, .088), (.150, .104), (.128, .100)], .014, 'Brueniert')
    stock(p, 'Nussholz', .040, .020, .27, .125, .034, -.072)
    return p


def m4():
    p = P('m4')
    p.ex([(-.085, .030), (-.085, .072), (-.070, .078), (.135, .078), (.135, .024), (.060, .018), (-.020, .022)], .030, 'Polymer')
    p.rbox((.022, .008, .220), (0, .084, .030), 'Brueniert', .001, 1)
    for i in range(14):
        p.rbox((.024, .004, .006), (0, .090, -.070 + i * .0155), 'Brueniert', .0008, 1)
    p.ex([(.055, .025), (.125, .028), (.125, .000), (.060, -.004)], .032, 'Polymer')
    curved_mag(p, .092, .004, .150, .023, .060, .030, 'Brueniert')
    p.grip(.026, -.040, .002, .100, .030, .027, 'Polymer')
    p.guard(.004, .058, .020, .030, 'Polymer')
    p.lathe([(0, .012), (0, .024), (.008, .027), (.205, .024), (.212, .020), (.212, .010)], 'Polymer', 12, Matrix.Translation((0, .055, .137)) @ Matrix.Rotation(-pi / 2, 4, 'Y'))
    for i in range(9):
        for a in range(4):
            t = a * pi / 2 + pi / 4
            p.rbox((.006, .006, .010), (math.cos(t) * .0245, .055 + math.sin(t) * .0245, .165 + i * .019), 'Brueniert', .001, 1)
    p.ringed(.340, .500, .055, .0085, 'Brueniert')
    p.ringed(.480, .530, .055, .0115, 'Brueniert')
    p.ex([(.352, .050), (.392, .050), (.378, .108), (.366, .108)], .012, 'Brueniert')
    p.ex([(-.076, .086), (-.040, .086), (-.046, .110), (-.070, .112)], .016, 'Brueniert')
    p.bar(-.240, -.080, .055, .014, 'Brueniert')
    p.ex([(-.150, .074), (-.150, .030), (-.200, .014), (-.262, -.050), (-.280, -.050), (-.280, .076)], .034, 'Polymer')
    return p


def gewehr():
    p = P('gewehr')
    p.ex([(-.060, .026), (-.060, .056), (.340, .050), (.420, .044), (.430, .030), (.415, .020), (.180, .008), (.060, .010), (-.010, .016)], .040, 'Nussholz')
    p.ex([(-.030, .050), (-.012, .014), (-.034, -.026), (-.078, -.036), (-.094, -.006), (-.066, .034)], .036, 'Nussholz')
    stock(p, 'Nussholz', .030, .016, .33, .125, .038, -.055)
    p.bar(-.055, .180, .060, .0155, 'Brueniert')
    p.ringed(.170, .740, .060, .0095, 'Brueniert')
    p.tube([(-.010, .062, -.020), (-.045, .046, -.026), (-.052, .034, -.028)], .005, 'Silber', 8)
    p.lathe([(-.010, .001), (-.007, .007), (0, .010), (.007, .007), (.010, .001)], 'Brueniert', 12, Matrix.Translation((-.053, .032, -.028)))
    p.guard(.004, .064, .014, .034)
    R = Matrix.Rotation(-pi / 2, 4, 'Y')  # Zielfernrohr
    p.lathe([(0, .017), (0, .021), (.045, .021), (.060, .0135), (.200, .0135), (.225, .026), (.290, .026), (.290, .022)], 'Brueniert', 22, Matrix.Translation((0, .112, -.075)) @ R)
    p.lathe([(0, .0005), (.001, .0175)], 'Linse', 20, Matrix.Translation((0, .112, -.070)) @ R)
    p.lathe([(0, .0225), (.001, .0005)], 'Linse', 20, Matrix.Translation((0, .112, .208)) @ R)
    p.bar(.050, .068, .1385, .0001 + .006, 'Brueniert')
    p.rbox((.016, .020, .016), (0, .130, .060), 'Brueniert', .003, 1)
    for z in (0, .110):
        p.rbox((.018, .034, .016), (0, .088, z), 'Brueniert', .002, 1)
    return p


def head(p, z, y):  # Granate
    R = Matrix.Rotation(-pi / 2, 4, 'Y')
    p.lathe([(0, .001), (0, .017), (.055, .019), (.085, .040), (.165, .042), (.215, .030), (.275, .012), (.292, .006), (.294, .0005)], ['Guss', 'Guss', 'Oliv', 'Oliv', 'Oliv', 'Oliv', 'Guss', 'Guss'], 24, Matrix.Translation((0, y, z)) @ R)


def raketenwerfer():
    p = P('raketenwerfer')
    R = Matrix.Rotation(-pi / 2, 4, 'Y')
    p.lathe([(-.500, .034), (-.500, .056), (-.440, .040), (-.380, .024), (.330, .024), (.330, .019), (.200, .019)], 'Guss', 24, Matrix.Translation((0, .085, 0)) @ R)
    p.lathe([(-.330, .025), (-.325, .034), (-.080, .034), (-.075, .025)], 'Nussholz', 22, Matrix.Translation((0, .085, 0)) @ R)
    for z in (-.33, -.075):
        p.lathe([(0, .024), (0, .036), (.012, .036), (.012, .024)], 'Brueniert', 22, Matrix.Translation((0, .085, z - .006)) @ R)
    p.ex([(-.050, .062), (.060, .062), (.050, .036), (-.040, .036)], .024, 'Brueniert')
    p.grip(.040, -.036, .006, .118, .022, .030, 'Nussholz')
    p.guard(.006, .062, .038, .032)
    p.grip(.062, .150, .186, .105, -.006, .028, 'Nussholz')
    p.rbox((.030, .012, .050), (0, .062, .168), 'Brueniert', .002, 1)
    p.rbox((.020, .060, .070), (.044, .135, -.010), 'Brueniert', .004, 2)
    p.bar(-.060, .060, .160, .014, 'Brueniert', .044)
    p.ex([(.250, .108), (.262, .108), (.258, .150), (.252, .150)], .006, 'Brueniert')
    head(p, .322, .085)
    return p


def rakete():
    p = P('rakete')
    head(p, -.05, .042)
    p.bar(-.260, -.045, .042, .012, 'Guss')
    for a in range(4):
        t = a * pi / 2 + pi / 4
        p.rbox((.003, .030, .060), (math.cos(t) * .022, .042 + math.sin(t) * .022, -.225), 'Guss', .0005, 1, (0, 0, t - pi / 2))
    return p


def schlaeger():
    p = P('schlaeger')
    R = Matrix.Rotation(-pi / 2, 4, 'Y')
    p.lathe([(-.090, .0005), (-.090, .022), (-.080, .025), (-.070, .016), (-.040, .0125), (.150, .0135), (.330, .022), (.480, .031), (.660, .034), (.715, .032), (.735, .022), (.742, .0005)], ['Esche'] * 11, 22, R)
    p.lathe([(-.068, .0165), (-.040, .0142), (.140, .0150), (.146, .0138)], 'Schwarz', 18, R)
    p.lathe([(.420, .0282), (.422, .0292), (.440, .0302), (.442, .0292)], 'Rot', 22, R)
    return p


# --- Autoteile: Ursprung unten in der Mitte -----------------------------------
def teil_motor():
    p = P('teil_motor')
    p.rbox((.34, .24, .44), (0, .19, 0), 'Guss', .02, 2)
    p.rbox((.26, .07, .40), (0, .035, 0), 'Brueniert', .02, 2)
    for s in (1, -1):
        p.rbox((.13, .09, .42), (s * .115, .345, 0), 'Rot', .025, 3, (0, 0, -s * .5))
        for i in range(4):
            p.tube([(s * .175, .24, -.15 + i * .10), (s * .235, .20, -.15 + i * .10), (s * .24, .13, -.13 + i * .09)], .019, 'Silber', 10)
        p.tube([(s * .24, .13, -.19), (s * .24, .13, .19)], .026, 'Silber', 12)
    p.lathe([(0, .02), (0, .12), (.05, .125), (.055, .115), (.055, .0005)], 'Chrom', 28, Matrix.Translation((0, .375, 0)) @ Matrix.Rotation(pi / 2, 4, 'Z'))
    for x, y, r in ((0, .11, .07), (-.09, .25, .045), (.10, .24, .04)):
        p.lathe([(0, .012), (0, r), (.012, r * .86), (.024, r), (.024, .012)], 'Brueniert', 24, Matrix.Translation((x, y, .222)) @ Matrix.Rotation(-pi / 2, 4, 'Y'))
    return p


def teil_vergaser():
    p = P('teil_vergaser')
    p.rbox((.16, .025, .13), (0, .0125, 0), 'Guss', .004, 2)
    p.rbox((.12, .09, .10), (0, .068, 0), 'Silber', .010, 3)
    U = Matrix.Rotation(pi / 2, 4, 'Z')
    for s in (1, -1):
        p.lathe([(0, .024), (0, .030), (.045, .034), (.045, .028), (.010, .022), (.008, .0005)], 'Silber', 22, Matrix.Translation((s * .034, .11, 0)) @ U)
    p.rbox((.05, .07, .06), (.085, .065, 0), 'Messing', .008, 2)
    p.tube([(-.06, .05, .03), (-.10, .05, .03), (-.115, .08, .03)], .006, 'Messing', 10)
    p.tube([(-.07, .075, -.02), (.07, .075, -.02)], .005, 'Brueniert', 8)
    return p


def teil_tank():
    p = P('teil_tank')
    p.rbox((.46, .20, .32), (0, .11, 0), 'Rot', .045, 3)
    for s in (1, -1):
        p.rbox((.030, .212, .332), (s * .13, .11, 0), 'Stahl', .045, 3)
    p.lathe([(0, .034), (.030, .034), (.034, .044), (.056, .044), (.060, .038), (.060, .0005)], 'Chrom', 22, Matrix.Translation((.0, .20, .06)) @ Matrix.Rotation(pi / 2, 4, 'Z'))
    return p


def teil_reifen():
    p = P('teil_reifen')
    U = Matrix.Translation((0, .11, 0)) @ Matrix.Rotation(pi / 2, 4, 'Z')
    p.lathe([(-.10, .20), (-.11, .24), (-.10, .33), (-.07, .36), (.07, .36), (.10, .33), (.11, .24), (.10, .20)], 'Reifen', 40, U)
    p.lathe([(-.09, .20), (-.02, .19), (.02, .06), (.03, .0005)], 'Felge', 28, U)
    p.lathe([(.10, .20), (.08, .19), (.03, .17), (.02, .06)], 'Felge', 28, U)
    for i in range(24):
        a = i * pi / 12
        for s in (1, -1):
            p.rbox((.045, .070, .055), (math.cos(a + s * .06) * .358, .11 + s * .045, math.sin(a + s * .06) * .358), 'Reifen', .008, 1, (0, -a, 0))
    return p


def teil_rammschutz():
    p = P('teil_rammschutz')
    p.tube([(-.52, .10, -.10), (-.48, .14, .02), (-.40, .15, .05), (.40, .15, .05), (.48, .14, .02), (.52, .10, -.10)], .034, 'Brueniert', 14)
    p.tube([(-.26, .15, .06), (-.24, .36, .06), (-.19, .42, .05), (.19, .42, .05), (.24, .36, .06), (.26, .15, .06)], .026, 'Brueniert', 14)
    for x in (-.09, .09):
        p.tube([(x, .15, .06), (x, .42, .05)], .018, 'Brueniert', 12)
    for s in (1, -1):
        p.rbox((.02, .16, .14), (s * .30, .09, -.03), 'Stahl', .004, 1)
    return p


def teil_licht():
    p = P('teil_licht')
    p.rbox((.72, .09, .07), (0, .085, 0), 'Schwarz', .015, 3)
    for i in range(4):
        x = -.255 + i * .17
        p.lathe([(0, .030), (0, .058), (.030, .062), (.050, .062), (.052, .054)], 'Brueniert', 24, Matrix.Translation((x, .085, .015)) @ Matrix.Rotation(-pi / 2, 4, 'Y'))
        p.lathe([(0, .054), (.008, .035), (.011, .0005)], 'Lampe', 24, Matrix.Translation((x, .085, .060)) @ Matrix.Rotation(-pi / 2, 4, 'Y'))
    for s in (1, -1):
        p.rbox((.05, .05, .04), (s * .28, .025, 0), 'Stahl', .004, 1)
    return p


def teil_traeger():
    p = P('teil_traeger')
    for s in (1, -1):
        p.tube([(s * .36, .05, -.42), (s * .36, .05, .42)], .016, 'Brueniert', 12)
        p.tube([(s * .36, .13, -.42), (s * .36, .13, .42)], .012, 'Brueniert', 12)
        p.tube([(-.36, .13, s * .42), (.36, .13, s * .42)], .012, 'Brueniert', 12)
        for z in (-.42, 0, .42):
            p.tube([(s * .36, 0, z), (s * .36, .13, z)], .012, 'Brueniert', 10)
    for i in range(7):
        p.rbox((.70, .012, .05), (0, .055, -.36 + i * .12), 'Stahl', .003, 1)
    return p


GUNS = [glock, pistole, revolver, uzi, schrot, ak47, m4, gewehr, raketenwerfer, schlaeger]
PARTS = [rakete, teil_motor, teil_vergaser, teil_tank, teil_reifen, teil_rammschutz, teil_licht, teil_traeger]


def build(fn, bevel):
    ob = fn().obj(MATS, fix=True)
    if bevel:
        md = ob.modifiers.new('b', 'BEVEL')
        md.width, md.segments, md.limit_method, md.angle_limit = bevel, 2, 'ANGLE', radians(40)
        md.harden_normals = False
    return ob


if __name__ == '__main__':
    av = sys.argv[sys.argv.index('--') + 1:]
    A.reset()
    MATS = A.make_mats({})
    obs = []
    for fn in GUNS + PARTS:
        ob = build(fn, .0012 if fn in GUNS else 0)
        obs.append(ob)
        for o in bpy.context.scene.objects:
            o.select_set(o == ob)
        bpy.context.view_layer.objects.active = ob
        bpy.ops.export_scene.gltf(filepath=os.path.join(av[0], '%s_%s.glb' % ('waffe' if fn in GUNS else 'ding', fn.__name__)), export_format='GLB', use_selection=True, export_yup=True, export_apply=True, export_texcoords=False)
    if len(av) > 1:
        import autos
        autos.light_scene()
        # Seitenansicht: z nach rechts. Waffen links im Raster, Teile rechts
        for i, ob in enumerate(obs):
            g = i < len(GUNS)
            k = i if g else i - len(GUNS)
            s = 1.0 if (not g or k > 3) else 2.2
            tr = (0, 2.25 - (k % 5) * .42, -1.5 + (k // 5) * 1.15) if g else (0, 2.05 - (k % 4) * .55, 1.0 + (k // 4) * .95)
            ry = 0 if g else -.7
            M = Matrix.Translation(tr) @ Matrix.Rotation(ry, 4, 'Y') @ Matrix.Scale(s, 4)
            ob.matrix_world = A.C @ M @ A.C.inverted()
        bpy.context.scene.render.resolution_x, bpy.context.scene.render.resolution_y = 1800, 1050
        autos.shot(av[1], (-7.5, 1.9, .3), (0, 1.32, .3), 36)
