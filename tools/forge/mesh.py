"""Small convex hard-surface modelling kit run inside Blender.

Author in Godot axes, with local +Z forward. Each glTF node is a module.
UV.x stores a paint index, UV.y stores near-field ambient occlusion.
"""

import json
import struct
from math import cos, sin, tau
from pathlib import Path

import bmesh
import numpy as np
from mathutils import Euler, Matrix
from mathutils import Vector as V
from mathutils.bvhtree import BVHTree

ROOT = Path(__file__).resolve().parents[2]
DARK, IRON, TITAN, SHELL, WHITE, RED, RUST, GLASS, TEAL, LIGHT, GOLD, SIGNAL, STRIPE, BRONZE, ARRAY, BLUE = (
    range(16)
)


class Yard:
    def __init__(self):
        self.groups = {}
        self.part("Core")

    def part(self, name):
        self.active = self.groups.setdefault(name, bmesh.new())

    def solid(self, color, rings, bevel=0.0):
        """Create a convex hull between equal profile rings, with turned edge highlights."""
        bm = self.active
        loop = [bm.verts.new(co) for ring in rings for co in ring]
        n = len(rings[0])
        sectors = [loop[:n], loop[-n:]]
        for start in range(0, len(loop) - n, n):
            for j in range(n):
                a = start + j
                b = start + (j + 1) % n
                sectors.append([loop[a], loop[b], loop[b + n], loop[a + n]])
        mid = sum((v.co for v in loop), V((0, 0, 0))) / len(loop)
        for verts in sectors:
            face = bm.faces.new(verts)
            face.material_index = color
            face.normal_update()
            if face.normal.dot(face.calc_center_median() - mid) < 0:
                face.normal_flip()
        if bevel:
            edges = {e for v in loop for e in v.link_edges}
            bmesh.ops.bevel(
                bm,
                geom=list(edges) + loop,
                offset=bevel,
                segments=1,
                material=color,
                affect="EDGES",
                clamp_overlap=True,
                loop_slide=True,
            )

    def box(self, c, center, size, bevel=0, rot=(0, 0, 0)):
        frame = Euler(rot).to_matrix() if not isinstance(rot, Matrix) else rot
        origin = V(center)
        w, h, d = V(size) * 0.5
        rings = [
            [origin + frame @ V((x, y, z)) for x, y in ((-w, -h), (w, -h), (w, h), (-w, h))] for z in (-d, d)
        ]
        self.solid(c, rings, bevel)

    def tube(self, c, a, b, r, end=None, n=10, phase=0):
        a, b = V(a), V(b)
        look = (b - a).to_track_quat("Z", "Y")
        spokes = [look @ V((cos(phase + tau * i / n), sin(phase + tau * i / n), 0)) for i in range(n)]
        self.solid(c, [[a + s * r for s in spokes], [b + s * (end or r) for s in spokes]])

    def loft(self, c, profiles, bevel=0, clip=0.28):
        """z, x, y, half-width, half-height, optional upper taper"""
        k = 1 - clip
        rings = []
        for z, x, y, w, h, *top in profiles:
            taper = top[0] if top else 1.0
            rings.append(
                [
                    (x + w * u * (taper if v == 1 else 1.0), y + h * v, z)
                    for u, v in ((-1, -k), (-k, -1), (k, -1), (1, -k), (1, k), (k, 1), (-k, 1), (-1, k))
                ]
            )
        self.solid(c, rings, bevel)

    def slab(self, c, outline, bottom, top, bevel=0):
        rings = []
        for h in (bottom, top):
            rings.append([(x, h(x, z) if callable(h) else h, z) for x, z in outline])
        self.solid(c, rings, bevel)

    def store(self, relative, ao_range=0.65, samples=16):
        data = bytearray()
        desc = {
            "asset": {"version": "2.0", "generator": "Zerolane orbital yard"},
            "scene": 0,
            "scenes": [{"nodes": []}],
            "nodes": [],
            "meshes": [],
            "bufferViews": [],
            "accessors": [],
        }

        def add(values, kind):
            buf = np.asarray(values, dtype="<f4" if kind != "SCALAR" else "<u4")
            idx = len(desc["accessors"])
            desc["bufferViews"].append({"buffer": 0, "byteOffset": len(data), "byteLength": buf.nbytes})
            data.extend(buf.tobytes())
            acc = {
                "bufferView": idx,
                "componentType": 5125 if kind == "SCALAR" else 5126,
                "type": kind,
                "count": len(buf),
            }
            if kind != "SCALAR":
                acc.update({"min": buf.min(axis=0).tolist(), "max": buf.max(axis=0).tolist()})
            desc["accessors"].append(acc)
            return idx

        groups = {k: bm for k, bm in self.groups.items() if len(bm.faces)}
        trees = {}
        for name, bm in groups.items():
            bm.normal_update()
            bm.verts.index_update()
            trees[name] = BVHTree.FromBMesh(bm)
        dirs = [
            V(
                (
                    cos(i * 2.399963) * ((1 - (1 - (i + 0.5) * 2 / samples) ** 2) ** 0.5),
                    sin(i * 2.399963) * ((1 - (1 - (i + 0.5) * 2 / samples) ** 2) ** 0.5),
                    1 - (i + 0.5) * 2 / samples,
                )
            )
            for i in range(samples)
        ]
        for name, bm in groups.items():
            coords, norms, uvs, indices = [], [], [], []
            nearby = [trees[name]]
            if "Core" in trees and name != "Core":
                nearby.append(trees["Core"])
            for f in bm.faces:
                n = f.normal
                if n.length < 0.9:
                    continue
                p = f.calc_center_median()
                points = list(f.verts)
                first = len(coords)
                # Triangulate the bevelled planar polygons after vertex sampling.
                weights = [(ray, n.dot(ray)) for ray in dirs if n.dot(ray) > 0.1]
                total = max(0.01, sum(w for ray, w in weights))

                def visibility(point, weights=weights, nearby=nearby, total=total):
                    hit = 0.0
                    for ray, w in weights:
                        dist = ao_range
                        for tree in nearby:
                            d = tree.ray_cast(point, ray, dist)[3]
                            if d is not None:
                                dist = d
                        hit += w * (1.0 - dist / ao_range)
                    return max(0.19, 1.0 - hit / total * 0.97)

                center = visibility(p + n * 0.002)
                for v in points:
                    ao = center
                    if samples and (v.co - p).length > ao_range * 0.15:
                        ao = 0.78 * visibility(v.co.lerp(p, 0.06) + n * 0.003) + 0.22 * center
                    coords.append(v.co[:])
                    norms.append(n[:])
                    uvs.append(((f.material_index + 0.5) / 16, ao))
                for j in range(1, len(points) - 1):
                    indices.extend([first, first + j, first + j + 1])
            attrs = {
                "POSITION": add(coords, "VEC3"),
                "NORMAL": add(norms, "VEC3"),
                "TEXCOORD_0": add(uvs, "VEC2"),
            }
            prim = {"attributes": attrs, "indices": add(indices, "SCALAR")}
            number = len(desc["meshes"])
            desc["scenes"][0]["nodes"].append(number)
            desc["nodes"].append({"mesh": number, "name": name})
            desc["meshes"].append({"primitives": [prim], "name": name})
            print(name, len(indices) // 3, "triangles")
            bm.free()
        desc["buffers"] = [{"byteLength": len(data)}]
        js = json.dumps(desc, separators=(",", ":")).encode()
        js += b" " * (-len(js) % 4)
        with (ROOT / relative).open("wb") as out:
            out.write(struct.pack("<4sIII4s", b"glTF", 2, 28 + len(js) + len(data), len(js), b"JSON"))
            out.write(js)
            out.write(struct.pack("<I4s", len(data), b"BIN\0"))
            out.write(data)
