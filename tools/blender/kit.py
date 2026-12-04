"""Small modelling kit for landmark scripts, run headless:

    Blender --background --factory-startup --python tools/blender/<landmark>.py

Local space: metres, Z up, +X east, +Y north, origin on the ground at the footprint centre. The glTF export
turns that into the game's Y-up space (+x east, -z north); the game places and rotates the model.
"""
import json, math, os
import bpy

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))

# Wall faces of an axis-aligned block: tangent t runs along the wall so that t x up = outward normal n.
SOUTH, EAST, NORTH, WEST = ((1, 0), (0, -1)), ((0, 1), (1, 0)), ((-1, 0), (0, 1)), ((0, -1), (-1, 0))


def area(ring):
    return sum(a[0] * b[1] - b[0] * a[1] for a, b in zip(ring, ring[1:] + ring[:1])) / 2


def ccw(ring):
    return list(ring) if area(ring) > 0 else list(reversed(ring))


def edges(ring):
    """(origin, face, width) for each wall of a polygon; face = (tangent, outward normal)."""
    ring, out = ccw(ring), []
    for a, b in zip(ring, ring[1:] + ring[:1]):
        w = math.hypot(b[0] - a[0], b[1] - a[1])
        if w > 1e-6:
            t = ((b[0] - a[0]) / w, (b[1] - a[1]) / w)
            out.append((a, (t, (t[1], -t[0])), w))
    return out


def offset(ring, d):
    """Grow (d > 0) or shrink a polygon with mitred corners. Fine for modest d on simple outlines."""
    ring = ccw(ring)
    e, n, out = edges(ring), len(ring), []
    if len(e) != n:
        raise ValueError('degenerate edge in ring')
    for k in range(n):
        n1, n2 = e[k - 1][1][1], e[k][1][1]
        bx, by = n1[0] + n2[0], n1[1] + n2[1]
        L = math.hypot(bx, by) or 1.0
        bx, by = bx / L, by / L
        s = d / max(0.35, bx * n1[0] + by * n1[1])
        out.append((ring[k][0] + bx * s, ring[k][1] + by * s))
    return out


def footprint(osm_id):
    """A baked footprint in absolute campus metres (x east, y north = -z), plus its height.
    Models built from it need no placement in the game: x = 0, z = 0, rot = 0."""
    world = json.load(open(os.path.join(ROOT, 'data', 'world.json')))
    b = next(b for b in world['buildings'] if b['id'] == osm_id)
    r = b['r']
    return ccw([(r[i] / 10, -r[i + 1] / 10) for i in range(0, len(r), 2)]), b['h']


def footprints(osm_id):
    """Every baked outline sharing an OSM id (a multipolygon relation has several), with heights."""
    world = json.load(open(os.path.join(ROOT, 'data', 'world.json')))
    hr = json.load(open(os.path.join(ROOT, 'data', 'height_refs.json')))     # sourced storey counts
    return [(ccw([(b['r'][i] / 10, -b['r'][i + 1] / 10) for i in range(0, len(b['r']), 2)]),
             hr[str(osm_id)]['h'] if str(osm_id) in hr else b['h'])
            for b in world['buildings'] if b['id'] == osm_id]


class Model:
    def __init__(self, name, materials):
        """materials: {name: (r, g, b) sRGB 0..1}. Names starting with 'glass' become reflective in the game."""
        self.name, self.V, self.F, self.M = name, [], [], []
        self.sections = []
        self.mats = list(materials.items())
        self.idx = {k: i for i, (k, _) in enumerate(self.mats)}

    def box(self, x0, x1, y0, y1, z0, z1, mat, bottom=False):
        i = len(self.V)
        self.V += [(x0, y0, z0), (x1, y0, z0), (x1, y1, z0), (x0, y1, z0), (x0, y0, z1), (x1, y0, z1), (x1, y1, z1), (x0, y1, z1)]
        faces = [(0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7), (4, 5, 6, 7)] + ([(3, 2, 1, 0)] if bottom else [])
        for f in faces:
            self.F.append(tuple(i + k for k in f)); self.M.append(self.idx[mat])

    def wall_point(self, origin, face, u, d, z):
        (tx, ty), (nx, ny) = face
        return (origin[0] + tx * u + nx * d, origin[1] + ty * u + ny * d, z)

    def panel(self, origin, face, u0, u1, z0, z1, mat, d=0.04):
        """A flat quad standing d metres proud of a wall (windows, doors, signs)."""
        i = len(self.V)
        self.V += [self.wall_point(origin, face, u0, d, z0), self.wall_point(origin, face, u1, d, z0),
                   self.wall_point(origin, face, u1, d, z1), self.wall_point(origin, face, u0, d, z1)]
        self.F.append((i, i + 1, i + 2, i + 3)); self.M.append(self.idx[mat])

    def rib(self, origin, face, u0, u1, z0, z1, depth, mat):
        """A box standing proud of a wall (piers, cornices, sills, mullions). Works on walls at any angle."""
        pts = [self.wall_point(origin, face, u, d, 0)[:2] for u, d in ((u0, 0), (u1, 0), (u1, depth), (u0, depth))]
        self.prism(pts, z0, z1, mat, bottom=True)

    def prism(self, ring, z0, z1, mat, top=True, bottom=False, top_mat=None):
        """Extrude any simple polygon [(x, y), ...] between two heights."""
        ring = ccw(ring)
        i, n = len(self.V), len(ring)
        self.V += [(x, y, z0) for x, y in ring] + [(x, y, z1) for x, y in ring]
        for k in range(n):
            j = (k + 1) % n
            self.F.append((i + k, i + j, i + n + j, i + n + k)); self.M.append(self.idx[mat])
        if top:
            self.F.append(tuple(i + n + k for k in range(n))); self.M.append(self.idx[top_mat or mat])
        if bottom:
            self.F.append(tuple(i + k for k in reversed(range(n)))); self.M.append(self.idx[mat])

    def curtain(self, origin, face, u0, u1, z0, z1, glass, mullion, du=1.5, dz=3.9, d=0.06):
        """A glass curtain wall with a mullion grid."""
        self.panel(origin, face, u0, u1, z0, z1, glass, d=d)
        nu, nz = max(1, round((u1 - u0) / du)), max(1, round((z1 - z0) / dz))
        for k in range(nu + 1):
            u = u0 + (u1 - u0) * k / nu
            self.rib(origin, face, u - 0.06, u + 0.06, z0, z1, d + 0.1, mullion)
        for k in range(nz + 1):
            z = z0 + (z1 - z0) * k / nz
            self.rib(origin, face, u0, u1, max(z0, z - 0.07), min(z1, z + 0.07) if k else z0 + 0.14, d + 0.1, mullion)

    def facade(self, ring, z0, z1, bay=3.6, fh=3.9, min_len=6.0, **kw):
        """Window bays on every wall of a polygon that is at least min_len long."""
        for o, f, w in edges(ring):
            if w >= min_len:
                self.bays(o, f, w, z0, z1, max(1, round(w / bay)), max(1, round((z1 - z0) / fh)), **kw)

    def bays(self, origin, face, width, z0, z1, n, floors, glass='glass', pier=None, pier_w=0.9, pier_d=0.35,
             win_w=None, sill=0.95, win_h=1.9, floor_marks=None):
        """n window bays across `width`, `floors` storeys between z0 and z1, optional piers between bays."""
        bay, fh = width / n, (z1 - z0) / floors
        if pier:
            for k in range(n + 1):
                u = k * bay
                self.rib(origin, face, max(0, u - pier_w / 2), min(width, u + pier_w / 2), z0, z1, pier_d, pier)
        ww = win_w or (bay - pier_w - 0.5)
        for k in range(n):
            uc = (k + 0.5) * bay
            for f in range(floors):
                zb = z0 + f * fh + sill
                self.panel(origin, face, uc - ww / 2, uc + ww / 2, zb, min(zb + win_h, z0 + (f + 1) * fh - 0.25), glass)
                if floor_marks:                                   # spandrel panel under each window
                    self.panel(origin, face, uc - ww / 2, uc + ww / 2, z0 + f * fh + 0.1, zb - 0.12, floor_marks, d=0.02)

    def block_faces(self, x0, x1, y0, y1):
        """(origin, face, width) for the four walls of an axis-aligned block."""
        return {'S': ((x0, y0), SOUTH, x1 - x0), 'E': ((x1, y0), EAST, y1 - y0),
                'N': ((x1, y1), NORTH, x1 - x0), 'W': ((x0, y1), WEST, y1 - y0)}

    def begin_building(self, osm_id):
        self.sections.append((str(osm_id), len(self.V), len(self.F)))

    def finish(self):
        """Build the mesh, save models/src/<name>.blend and export models/<name>.glb. Returns stats."""
        for o in list(bpy.data.objects):
            bpy.data.objects.remove(o)
        materials = []
        for k, rgb in self.mats:
            m = bpy.data.materials.new(k)
            m.use_nodes = True
            bsdf = m.node_tree.nodes.get('Principled BSDF')
            lin = [((c + 0.055) / 1.055) ** 2.4 if c > 0.04045 else c / 12.92 for c in rgb]
            bsdf.inputs['Base Color'].default_value = (*lin, 1)
            bsdf.inputs['Roughness'].default_value = 0.06 if k.startswith('glass') else 0.9
            materials.append(m)
        sections = self.sections or [(self.name, 0, 0)]
        ends = sections[1:] + [(None, len(self.V), len(self.F))]
        tris = 0
        for (name, v, f), (_, v_end, f_end) in zip(sections, ends):
            mesh = bpy.data.meshes.new(name)
            faces = [tuple(i - v for i in face) for face in self.F[f:f_end]]
            mesh.from_pydata(self.V[v:v_end], [], faces)
            for material in materials:
                mesh.materials.append(material)
            for poly, index in zip(mesh.polygons, self.M[f:f_end]):
                poly.material_index = index
            mesh.update()
            obj = bpy.data.objects.new(name, mesh)
            bpy.context.scene.collection.objects.link(obj)
            obj.select_set(True)
            bpy.context.view_layer.objects.active = obj
            tris += sum(len(face) - 2 for face in faces)
        os.makedirs(os.path.join(ROOT, 'models', 'src'), exist_ok=True)
        glb = os.path.join(ROOT, 'models', self.name + '.glb')
        bpy.ops.export_scene.gltf(filepath=glb, export_format='GLB', use_selection=True, export_yup=True, export_apply=True)
        bpy.ops.wm.save_as_mainfile(filepath=os.path.join(ROOT, 'models', 'src', self.name + '.blend'))
        print(f'LANDMARK {self.name}: {tris} triangles, {len(self.mats)} materials, {os.path.getsize(glb) // 1024} KB')
