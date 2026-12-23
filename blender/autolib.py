# Werkzeugkasten für die Autos. Alles in Fahrzeugmaß: x links, y oben, z vorne (Meter, Boden = 0).
import bpy, bmesh, math
import numpy as np
from mathutils import Vector, Matrix
from mathutils.bvhtree import BVHTree

MATS = {  # Name: (Farbe, Rauheit, Metall, Alpha)
    'Lack': ((0.55, 0.12, 0.08), .35, 0, 1), 'Lack2': ((.80, .77, .68), .4, 0, 1), 'Chrom': ((.78, .78, .80), .14, 1, 1),
    'Glas': ((.10, .14, .14), .05, 0, .22), 'Gummi': ((.02, .02, .022), .75, 0, 1), 'Schwarz': ((.03, .03, .033), .5, 0, 1),
    'Scheinwerfer': ((.92, .92, .88), .1, 0, 1), 'Ruecklicht': ((.45, .02, .015), .2, 0, 1), 'Blinker': ((.8, .28, .03), .2, 0, 1),
    'Leder': ((.25, .10, .05), .55, 0, 1), 'Leder2': ((.12, .05, .03), .6, 0, 1), 'Teppich': ((.07, .06, .05), .95, 0, 1),
    'Himmel': ((.45, .40, .32), .95, 0, 1), 'Armatur': ((.05, .035, .028), .65, 0, 1), 'Stahl': ((.30, .30, .31), .45, .8, 1),
    'Reifen': ((.022, .022, .024), .9, 0, 1), 'Weiss': ((.80, .78, .72), .5, 0, 1), 'Unterboden': ((.03, .028, .026), .95, 0, 1),
    'Holz': ((.22, .10, .04), .4, 0, 1), 'Felge': ((.62, .62, .64), .3, .8, 1), 'Schild': ((.85, .83, .75), .5, 0, 1),
    'Rot': ((.55, .02, .02), .4, 0, 1), 'Gelb': ((.85, .50, .02), .4, 0, 1), 'Rosa': ((.85, .30, .38), .45, 0, 1), 'Waffel': ((.62, .33, .10), .7, 0, 1),
    'Blaulicht': ((.02, .08, .75), .15, 0, 1),
}
NAMES = list(MATS)
IDX = {n: i for i, n in enumerate(NAMES)}


def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def make_mats(over):
    out = []
    for n in NAMES:
        c, r, m, a = MATS[n]
        c = over.get(n, c)
        mat = bpy.data.materials.new(n)
        mat.use_nodes = True
        b = next(k for k in mat.node_tree.nodes if k.type == 'BSDF_PRINCIPLED')
        b.inputs['Base Color'].default_value = (*c, 1)
        b.inputs['Roughness'].default_value = r
        b.inputs['Metallic'].default_value = m
        b.inputs['Alpha'].default_value = a
        if a < 1:
            mat.surface_render_method = 'BLENDED'
        out.append(mat)
    return out


def V(*a):
    return Vector(a)


def conv(p):  # Fahrzeug -> Blender
    return (p[0], -p[2], p[1])


C = Matrix(((1, 0, 0, 0), (0, 0, -1, 0), (0, 1, 0, 0), (0, 0, 0, 1)))


def pchip(keys):
    """weiche Kurve durch (z, wert), ohne Überschwingen"""
    keys = sorted(keys)
    xs = np.array([k[0] for k in keys], float)
    ys = np.array([k[1] for k in keys], float)
    h = np.diff(xs)
    d = np.diff(ys) / h
    m = np.zeros(len(xs))
    for i in range(1, len(xs) - 1):
        if d[i - 1] * d[i] > 0:
            w1, w2 = 2 * h[i] + h[i - 1], h[i] + 2 * h[i - 1]
            m[i] = (w1 + w2) / (w1 / d[i - 1] + w2 / d[i])
    m[0], m[-1] = d[0], d[-1]

    def f(x):
        x = min(max(x, xs[0]), xs[-1])
        i = min(int(np.searchsorted(xs, x, side='right')) - 1, len(h) - 1)
        t = (x - xs[i]) / h[i]
        return float((2 * t**3 - 3 * t**2 + 1) * ys[i] + (t**3 - 2 * t**2 + t) * h[i] * m[i] + (-2 * t**3 + 3 * t**2) * ys[i + 1] + (t**3 - t**2) * h[i] * m[i + 1])
    return f


def round_poly(pts, rad, ncorner=6, nedge=3):
    """offener Linienzug mit runden Ecken, immer gleich viele Punkte"""
    pts = [Vector(p) for p in pts]
    out = [pts[0]]
    prev = pts[0]
    for i in range(1, len(pts) - 1):
        a, b, c = pts[i - 1], pts[i], pts[i + 1]
        r = rad[i]
        d1, d2 = (a - b), (c - b)
        ra = min(r, d1.length * .49)
        rb = min(r, d2.length * .49)
        s, e = b + d1.normalized() * ra, b + d2.normalized() * rb
        for k in range(1, nedge + 1):
            out.append(prev.lerp(s, k / nedge))
        for k in range(1, ncorner + 1):
            t = k / ncorner
            out.append(s * (1 - t)**2 + b * 2 * t * (1 - t) + e * t * t)
        prev = e
    for k in range(1, nedge + 1):
        out.append(prev.lerp(pts[-1], k / nedge))
    return out


class Part:
    """sammelt Flächen; wird am Ende ein Objekt"""
    def __init__(self, name):
        self.name, self.v, self.f, self.m = name, [], [], []

    def add(self, verts, faces, mat):
        o = len(self.v)
        self.v += [Vector(p) for p in verts]
        for f in faces:
            g = []
            for i in f:
                if not g or g[-1] != i:
                    g.append(i)
            if len(g) > 2 and g[0] == g[-1]:
                g.pop()
            if len(set(g)) > 2:
                self.f.append([o + i for i in g])
                self.m.append(IDX[mat])

    def xform(self, start, mx):
        for i in range(start, len(self.v)):
            self.v[i] = mx @ self.v[i]

    def obj(self, mats, mx=None, angle=32, fix=False):
        me = bpy.data.meshes.new(self.name)
        inv = mx.inverted() if mx else Matrix()
        me.from_pydata([conv(inv @ p) for p in self.v], [], self.f)
        for m in mats:
            me.materials.append(m)
        me.polygons.foreach_set('material_index', self.m)
        if fix:
            bm = bmesh.new(); bm.from_mesh(me)
            bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
            bm.to_mesh(me); bm.free()
        me.polygons.foreach_set('use_smooth', [True] * len(me.polygons))
        me.set_sharp_from_angle(angle=math.radians(angle))
        ob = bpy.data.objects.new(self.name, me)
        bpy.context.scene.collection.objects.link(ob)
        if mx:
            ob.matrix_world = C @ mx @ C.inverted()
        return ob

    # --- Grundformen -------------------------------------------------------
    def rbox(self, size, pos, mat, r=.01, seg=3, rot=None):
        """Quader mit runden Kanten"""
        seg = min(seg, 3)
        bm = bmesh.new()
        bmesh.ops.create_cube(bm, size=1)
        for v in bm.verts:
            v.co = Vector((v.co.x * size[0], v.co.y * size[1], v.co.z * size[2]))
        r = min(r, min(size) * .49)
        if r > .0005:
            bmesh.ops.bevel(bm, geom=list(bm.edges), offset=r, segments=seg, profile=.5, affect='EDGES')
        bm.verts.index_update()
        mx = Matrix.Translation(Vector(pos))
        if rot:
            mx = mx @ (Matrix.Rotation(rot[1], 4, 'Y') @ Matrix.Rotation(rot[0], 4, 'X') @ Matrix.Rotation(rot[2] if len(rot) > 2 else 0, 4, 'Z'))
        self.add([mx @ v.co for v in bm.verts], [[v.index for v in f.verts] for f in bm.faces], mat)
        bm.free()

    def lathe(self, prof, mat, n=32, mx=None, close=False, arc=None):
        """Drehkörper um die x-Achse; prof: (x, radius)"""
        mx = mx or Matrix()
        k = len(prof)
        vs = [mx @ Vector((p[0], p[1] * math.cos(a), p[1] * math.sin(a))) for a in ([2 * math.pi * i / n for i in range(n)] if arc is None else [arc[0] + (arc[1] - arc[0]) * i / (n - 1) for i in range(n)]) for p in prof]
        fs = []
        for i in range(n if arc is None else n - 1):
            j = (i + 1) % n
            for q in range(k if close else k - 1):
                w = (q + 1) % k
                fs.append([i * k + q, j * k + q, j * k + w, i * k + w])
        mm = mat if isinstance(mat, list) else None
        if mm:
            for q in range(k if close else k - 1):
                self.add(vs, [f for a, f in enumerate(fs) if a % (k if close else k - 1) == q], mm[q])
        else:
            self.add(vs, fs, mat)

    def tube(self, pts, r, mat, n=8, up=None, flat=1.0, caps=True):
        """Rohr entlang von Punkten"""
        pts = [Vector(p) for p in pts]
        vs, fs = [], []
        side = None
        for i, p in enumerate(pts):
            t = (pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)]).normalized()
            if side is None:
                u = Vector(up) if up else (Vector((0, 1, 0)) if abs(t.y) < .9 else Vector((0, 0, 1)))
                side = t.cross(u).normalized()
            else:
                side = (side - t * side.dot(t)).normalized()
            nn = side.cross(t).normalized()
            rr = r[i] if isinstance(r, (list, tuple)) else r
            for k in range(n):
                a = 2 * math.pi * k / n
                vs.append(p + side * math.cos(a) * rr + nn * math.sin(a) * rr * flat)
        for i in range(len(pts) - 1):
            for k in range(n):
                q = (k + 1) % n
                fs.append([i * n + k, i * n + q, (i + 1) * n + q, (i + 1) * n + k])
        if caps:
            fs.append(list(range(n))[::-1])
            fs.append([(len(pts) - 1) * n + k for k in range(n)])
        self.add(vs, fs, mat)

    def strip(self, pts, nrm, w, h, mat, closed=False, lift=0.0):
        """Leiste auf einer Fläche: Breite w, Höhe h, leicht gerundet"""
        pts = [Vector(p) for p in pts]
        n = len(pts)
        vs, fs = [], []
        prof = [(-.5, 0), (-.42, .7), (-.2, 1), (.2, 1), (.42, .7), (.5, 0)] if h > .003 else [(-.5, 1), (.5, 1)]
        k = len(prof)
        for i in range(n):
            a = pts[(i - 1) % n] if closed or i > 0 else pts[0]
            b = pts[(i + 1) % n] if closed or i < n - 1 else pts[-1]
            t = (b - a).normalized()
            nn = Vector(nrm[i] if isinstance(nrm, list) else nrm).normalized()
            s = t.cross(nn).normalized()
            for x, y in prof:
                vs.append(pts[i] + s * x * w + nn * (y * h + lift))
        for i in range(n if closed else n - 1):
            j = (i + 1) % n
            for q in range(k - 1):
                fs.append([i * k + q, i * k + q + 1, j * k + q + 1, j * k + q])
        if not closed and k > 2:
            fs.append(list(range(k))[::-1])
            fs.append([(n - 1) * k + q for q in range(k)])
        self.add(vs, fs, mat)

    def extrude(self, prof, x0, x1, mat, closed=True, bow=0.0, nx=1):
        """Profil (z, y) in x-Richtung; bow wölbt es in der Mitte nach vorn"""
        k = len(prof)
        vs, fs = [], []
        for i in range(nx + 1):
            t = i / nx
            x = x0 + (x1 - x0) * t
            s = 2 * t - 1
            for z, y in prof:
                vs.append((x, y, z + bow * (1 - s * s)))
        for i in range(nx):
            for q in range(k if closed else k - 1):
                w = (q + 1) % k
                fs.append([i * k + q, i * k + w, (i + 1) * k + w, (i + 1) * k + q])
        if closed:
            fs.append(list(range(k))[::-1])
            fs.append([nx * k + q for q in range(k)])
        self.add(vs, fs, mat)

    def grid(self, fn, nu, nv, mat, thick=0.0, back=None):
        """Fläche fn(u, v), optional mit Dicke nach innen"""
        P = [[Vector(fn(i / nu, j / nv)) for j in range(nv + 1)] for i in range(nu + 1)]
        idx = lambda i, j: i * (nv + 1) + j
        vs = [p for r in P for p in r]
        fs = [[idx(i, j), idx(i + 1, j), idx(i + 1, j + 1), idx(i, j + 1)] for i in range(nu) for j in range(nv)]
        self.add(vs, fs, mat)
        if thick:
            inn = []
            for i in range(nu + 1):
                for j in range(nv + 1):
                    a = P[min(i + 1, nu)][j] - P[max(i - 1, 0)][j]
                    b = P[i][min(j + 1, nv)] - P[i][max(j - 1, 0)]
                    inn.append(P[i][j] - a.cross(b).normalized() * thick)
            self.add(inn, [f[::-1] for f in fs], back or mat)
            ring = [idx(i, 0) for i in range(nu + 1)] + [idx(nu, j) for j in range(1, nv + 1)] + [idx(i, nv) for i in range(nu - 1, -1, -1)] + [idx(0, j) for j in range(nv - 1, 0, -1)]
            m = len(ring)
            self.add([vs[i] for i in ring] + [inn[i] for i in ring], [[q, m + q, m + (q + 1) % m, (q + 1) % m] for q in range(m)], mat)

    def window(self, fn, outer, hole, r, mat, glass, thick=.03, inner='Himmel', seal=.012, trim=None, n=6, glasspart=None):
        """Fläche fn(u, v) mit Fenster. outer/hole: (u0, u1, v0, v1); r: Eckradius (u, v)"""
        u0, u1, v0, v1 = outer
        a0, a1, b0, b1 = hole
        ru, rv = r
        ip, op = [], []
        cs = [((a1 - ru, b1 - rv), 0, (u1, v1)), ((a0 + ru, b1 - rv), 90, (u0, v1)), ((a0 + ru, b0 + rv), 180, (u0, v0)), ((a1 - ru, b0 + rv), 270, (u1, v0))]
        for q in range(4):
            (cu, cv), st, corner = cs[q]
            for k in range(6):
                a = math.radians(st + 90 * k / 5)
                ip.append((cu + ru * math.cos(a), cv + rv * math.sin(a)))
                op.append(corner)
            (nu_, nv_), ns, nc = cs[(q + 1) % 4]
            e = ip[-1]
            a = math.radians(ns)
            g = (nu_ + ru * math.cos(a), nv_ + rv * math.sin(a))
            for k in range(1, n):
                t = k / n
                ip.append((e[0] + (g[0] - e[0]) * t, e[1] + (g[1] - e[1]) * t))
                op.append((corner[0] + (nc[0] - corner[0]) * t, corner[1] + (nc[1] - corner[1]) * t))
        m = len(ip)

        def nr(u, v):
            h = .004
            return (Vector(fn(u + h, v)) - Vector(fn(u - h, v))).cross(Vector(fn(u, v + h)) - Vector(fn(u, v - h))).normalized()
        mid = [((a[0] + b[0]) / 2, (a[1] + b[1]) / 2) for a, b in zip(ip, op)]
        O, M_, I = ([Vector(fn(*p)) for p in s] for s in (op, mid, ip))
        No, Nm, Ni = ([nr(*p) for p in s] for s in (op, mid, ip))
        b = lambda P, N: [p - q * thick for p, q in zip(P, N)]
        rings = O + M_ + I
        fs = [[q * m + k, q * m + (k + 1) % m, (q + 1) * m + (k + 1) % m, (q + 1) * m + k] for q in range(2) for k in range(m)]
        self.add(rings, fs, mat)
        ri = b(O, No) + b(M_, Nm) + b(I, Ni)
        self.add(ri, [f[::-1] for f in fs], inner)
        self.add(I + b(I, Ni), [[k, (k + 1) % m, m + (k + 1) % m, m + k] for k in range(m)], 'Gummi')
        self.add(O + b(O, No), [[k, m + k, m + (k + 1) % m, (k + 1) % m] for k in range(m)], mat)
        if seal:
            self.strip(I, Ni, seal * 2, .007, 'Gummi', closed=True)
        if trim:
            S = [((p[0] * .93 + o[0] * .07), (p[1] * .93 + o[1] * .07)) for p, o in zip(ip, op)]
            self.strip([p + q * .001 for p, q in zip(I, Ni)], Ni, .012, .011, trim, closed=True)
        cu, cv = (a0 + a1) / 2, (b0 + b1) / 2
        vs, gf = [], []
        for q, s in enumerate((1.0, .7, .35)):
            for p in ip:
                u, v = cu + (p[0] - cu) * s, cv + (p[1] - cv) * s
                vs.append(Vector(fn(u, v)) - nr(u, v) * thick * .4)
        vs.append(Vector(fn(cu, cv)) - nr(cu, cv) * thick * .4)
        for q in range(2):
            for k in range(m):
                gf.append([q * m + k, q * m + (k + 1) % m, (q + 1) * m + (k + 1) % m, (q + 1) * m + k])
        for k in range(m):
            gf.append([2 * m + k, 2 * m + (k + 1) % m, 3 * m])
        glasspart.add(vs, gf, glass)

    def text(self, s, size, mx, mat, depth=.002):
        cu = bpy.data.curves.new('t', 'FONT')
        cu.body, cu.size, cu.align_x, cu.align_y, cu.extrude = s, size, 'CENTER', 'CENTER', depth
        cu.resolution_u = 2
        o = bpy.data.objects.new('t', cu)
        bpy.context.scene.collection.objects.link(o)
        me = bpy.data.meshes.new_from_object(o.evaluated_get(bpy.context.evaluated_depsgraph_get()))
        self.add([mx @ v.co for v in me.vertices], [list(p.vertices) for p in me.polygons], mat)
        bpy.data.objects.remove(o)


# ---------------------------------------------------------------------------
# Unterbau: gelofteter Körper mit ausgeschnittenen Radhäusern und Fahrgastraum
# ---------------------------------------------------------------------------
def body_solid(d, mats):
    L0, L1 = d['z0'], d['z1']
    W, H, B = pchip(d['W']), pchip(d['H']), pchip(d['B'])
    crown = pchip(d.get('crown', [(L0, .03), (L1, .03)]))
    tuck, rs, rl = d.get('tuck', .05), d.get('rs', .09), d.get('rl', .07)
    mid = d.get('mid', .55)
    rf, rr = d.get('rf', .16), d.get('rr', .14)
    zs = []
    n = 74
    for i in range(n + 1):
        zs.append(L0 + rr + (L1 - rf - L0 - rr) * i / n)
    q = 9
    front = [(L1 - rf + rf * math.sin(math.pi / 2 * k / q), 1 - math.cos(math.pi / 2 * k / q)) for k in range(1, q + 1)]
    rear = [(L0 + rr - rr * math.sin(math.pi / 2 * k / q), 1 - math.cos(math.pi / 2 * k / q)) for k in range(q, 0, -1)]
    st = [(z, e, rr) for z, e in rear] + [(z, 0, 0) for z in zs] + [(z, e, rf) for z, e in front]
    vs, k = [], None
    for z, e, r in st:
        w, h, b, c = W(z) - e * r * .75, H(z) - e * r * .8, B(z) + e * r * .5, crown(z)
        ym = b + (h - b) * mid
        wt = w * (1 - tuck)
        half = round_poly([(0, b), (w * .9, b), (w, ym), (wt, h), (0, h + c)], [0, rl, d.get('rm', .2), rs, 0], 7, 4)
        half[-1] = Vector((0, h + c))
        # Mitte leicht wölben (Haube)
        full = [(p[0], p[1]) for p in half] + [(-p[0], p[1]) for p in half[-2:0:-1]]
        k = len(full)
        zf = d.get('bowf', .1) if z > 0 else -d.get('bowr', .06)
        lim = abs(z) / (L1 if z > 0 else -L0)
        for x, y in full:
            bw = zf * (x / max(w, .1))**2 * max(0, (lim - .55) / .45)**2
            lean = d.get('leanf', 0) * (y - b) * max(0, (lim - .7) / .3)**2 if z > 0 else 0
            vs.append((x, y, z - bw - lean))
    fs = []
    m = len(st)
    for i in range(m - 1):
        for j in range(k):
            fs.append([i * k + j, i * k + (j + 1) % k, (i + 1) * k + (j + 1) % k, (i + 1) * k + j])
    fs.append(list(range(k)))
    fs.append([(m - 1) * k + j for j in range(k)][::-1])
    p = Part('Karosserie')
    p.add(vs, fs, 'Lack')
    # Unterseite dunkel
    for i, f in enumerate(p.f):
        if all(p.v[a].y < B(p.v[a].z) + .035 for a in f):
            p.m[i] = IDX['Unterboden']
    ob = p.obj(mats, fix=True)
    bv = BVHTree.FromPolygons([tuple(v) for v in vs], fs)
    return ob, bv


def cut(ob, cutters, mats):
    """ausschneiden; cutters: Liste von Part"""
    for c in cutters:
        co = c.obj(mats, fix=True)
        md = ob.modifiers.new('b', 'BOOLEAN')
        md.operation, md.solver, md.object = 'DIFFERENCE', 'EXACT', co
        md.material_mode = 'INDEX'
        dg = bpy.context.evaluated_depsgraph_get()
        me = bpy.data.meshes.new_from_object(ob.evaluated_get(dg))
        ob.modifiers.clear()
        ob.data = me
        bpy.data.objects.remove(co)
    me = ob.data
    me.polygons.foreach_set('use_smooth', [True] * len(me.polygons))
    me.set_sharp_from_angle(angle=math.radians(30))


class Proj:
    """Punkte auf der Karosserie finden"""
    def __init__(self, bv):
        self.bv = bv

    def _r(self, o, d):
        h = self.bv.ray_cast(Vector(o), Vector(d))
        if h[0] is None:
            return None
        n = h[1] if h[1].dot(Vector(d)) < 0 else -h[1]
        return h[0], n

    def side(self, y, z, s=1):
        return self._r((s * 3, y, z), (-s, 0, 0))

    def top(self, x, z):
        return self._r((x, 4, z), (0, -1, 0))

    def front(self, x, y):
        return self._r((x, y, 5), (0, 0, -1))

    def rear(self, x, y):
        return self._r((x, y, -5), (0, 0, 1))

    def line(self, kind, pts, s=1, step=.05):
        """Linienzug (2D) auf die Fläche projizieren"""
        P, N = [], []
        for a, b in zip(pts, pts[1:]):
            n = max(1, int(math.dist(a, b) / step))
            for i in range(n + (b is pts[-1])):
                t = i / n
                p = (a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t)
                h = self.side(p[0], p[1], s) if kind == 'side' else getattr(self, kind)(*p)
                if h:
                    P.append(h[0]); N.append(h[1])
        return P, N
