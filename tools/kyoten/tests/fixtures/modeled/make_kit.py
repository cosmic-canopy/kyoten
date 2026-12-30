"""Writes a GLB of our own (no third-party file): a kit of named meshes.

    python -I make_kit.py <out.glb> [--grid N] [--gltf] [--image NAME] [--twice] [--house]

- "crate": a unit box, one primitive, material "wood";
- "barrel": two primitives, a box body (material "metal") and a thin lid (material "rim");
- "plank": a flat box, one primitive with no material (glTF's default);
- "dust": three points, one POINTS primitive with no indices, which `@kama/graphics` reads and does not draw yet, so
  kyoten says its notice with the file's path (kyoten's content-delivery-tool.md § Decided, 2026-12-22, question 39);
- with --grid N, a "ground" mesh: an N x N grid of quads, (N+1)^2 vertices, for timing a parse.
- with --gltf, writes <out>.gltf and <out>.bin beside it instead of one GLB;
- with --image NAME, and --gltf, writes NAME beside it too, a PNG, which "wood" reads as its base colour map, so the .gltf
  names a buffer and an image, each another file (kyoten's content-delivery-tool.md § Decided, 2026-12-22, question 37).
  The PNG is 32 x 32, a quarter of it a colour: white and red above, green and blue below; and each of the crate's faces
  has texture coordinates that lay it whole and upright, so a frame says which way up and round it is drawn (kyoten's
  rendering.md § Decided, 2026-12-30);
- with --house, a house in place of the kit, whose nodes are a tree: two parts of one name, `wall`; a `door` with a `handle`
  under it; one with no name holding a `Lock.01`; one whose name holds a `/`; a lamp's and a camera's, which draw nothing;
  a second scene, `Night`, a `moon` with a `socket` under it that draws nothing, and a `star` under that; and a third,
  `Dusk`, a `board` facing +z, a `Sun`, a green directional light shining along -z, a `Lantern` that draws a knob and shines a
  faint red one, a `Plan`, an orthographic camera's, and a `View`, a camera's 3 m in front of the board;
- with --twice, names the plank `crate` too, a mesh name the file holds twice, which a record cannot place.

Positions, normals and texture coordinates are float32, indices uint32. Each mesh has a node of its own name in scene 0.
"""
import json
import struct
import sys
import zlib


def quarters(side):
    # A square 8-bit RGB PNG: its signature, IHDR, one IDAT and IEND, each chunk with its CRC.
    def chunk(kind, data):
        return struct.pack(">I", len(data)) + kind + data + struct.pack(">I", zlib.crc32(kind + data) & 0xFFFFFFFF)
    ihdr = struct.pack(">IIBBBBB", side, side, 8, 2, 0, 0, 0)
    half = side // 2
    above = bytes([0]) + bytes((255, 255, 255)) * half + bytes((255, 0, 0)) * half
    below = bytes([0]) + bytes((0, 255, 0)) * half + bytes((0, 0, 255)) * half
    idat = zlib.compress(above * half + below * half)
    return b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", ihdr) + chunk(b"IDAT", idat) + chunk(b"IEND", b"")


def box(sx, sy, sz, oy=0.0):
    # 24 vertices (4 a face), 36 indices.
    faces = [
        ((1, 0, 0), [(1, -1, -1), (1, 1, -1), (1, 1, 1), (1, -1, 1)]),
        ((-1, 0, 0), [(-1, -1, 1), (-1, 1, 1), (-1, 1, -1), (-1, -1, -1)]),
        ((0, 1, 0), [(-1, 1, -1), (-1, 1, 1), (1, 1, 1), (1, 1, -1)]),
        ((0, -1, 0), [(-1, -1, 1), (-1, -1, -1), (1, -1, -1), (1, -1, 1)]),
        ((0, 0, 1), [(1, -1, 1), (1, 1, 1), (-1, 1, 1), (-1, -1, 1)]),
        ((0, 0, -1), [(-1, -1, -1), (-1, 1, -1), (1, 1, -1), (1, -1, -1)]),
    ]
    pos, nor, idx = [], [], []
    for n, quad in faces:
        base = len(pos)
        for (x, y, z) in quad:
            pos.append((x * sx / 2, y * sy / 2 + oy, z * sz / 2))
            nor.append(n)
        idx += [base, base + 1, base + 2, base, base + 2, base + 3]
    return pos, nor, idx


def upright(shape):
    # A box's texture coordinates: each face the whole picture, its top at the face's top (the top's at the far edge, the
    # bottom's at the near one), glTF's v running down.
    out = []
    pos, nor, _ = shape
    wide = [max(abs(p[k]) for p in pos) for k in range(3)]
    for (x, y, z), n in zip(pos, nor):
        x, y, z = x / wide[0], y / wide[1], z / wide[2]
        right, up = {(1, 0, 0): (-z, y), (-1, 0, 0): (z, y), (0, 1, 0): (x, -z), (0, -1, 0): (x, z), (0, 0, 1): (x, y),
                     (0, 0, -1): (-x, y)}[n]
        out.append(((right + 1) / 2, (1 - up) / 2))
    return out


def grid(n):
    pos, nor, idx = [], [], []
    for j in range(n + 1):
        for i in range(n + 1):
            pos.append((i / n - 0.5, 0.0, j / n - 0.5))
            nor.append((0.0, 1.0, 0.0))
    for j in range(n):
        for i in range(n):
            a = j * (n + 1) + i
            b, c, d = a + 1, a + n + 1, a + n + 2
            idx += [a, c, b, b, c, d]
    return pos, nor, idx


class Builder:
    def __init__(self):
        self.bin = bytearray()
        self.views, self.accessors = [], []

    def _view(self, data, target):
        while len(self.bin) % 4:
            self.bin.append(0)
        off = len(self.bin)
        self.bin += data
        self.views.append({"buffer": 0, "byteOffset": off, "byteLength": len(data), "target": target})
        return len(self.views) - 1

    def vec3(self, items):
        data = b"".join(struct.pack("<3f", *v) for v in items)
        view = self._view(data, 34962)
        mins = [min(v[k] for v in items) for k in range(3)]
        maxs = [max(v[k] for v in items) for k in range(3)]
        self.accessors.append({"bufferView": view, "componentType": 5126, "count": len(items), "type": "VEC3",
                               "min": mins, "max": maxs})
        return len(self.accessors) - 1

    def vec2(self, items):
        view = self._view(b"".join(struct.pack("<2f", *v) for v in items), 34962)
        self.accessors.append({"bufferView": view, "componentType": 5126, "count": len(items), "type": "VEC2"})
        return len(self.accessors) - 1

    def indices(self, items):
        data = struct.pack("<%dI" % len(items), *items)
        view = self._view(data, 34963)
        self.accessors.append({"bufferView": view, "componentType": 5125, "count": len(items), "type": "SCALAR"})
        return len(self.accessors) - 1

    def points(self, pos):
        return {"attributes": {"POSITION": self.vec3(pos)}, "mode": 0}

    def primitive(self, shape, material, painted=False):
        pos, nor, idx = shape
        p = {"attributes": {"POSITION": self.vec3(pos), "NORMAL": self.vec3(nor)}, "indices": self.indices(idx)}
        if painted:
            p["attributes"]["TEXCOORD_0"] = self.vec2(upright(shape))
        if material is not None:
            p["material"] = material
        return p


def main():
    args = sys.argv[1:]
    out = args[0]
    n = int(args[args.index("--grid") + 1]) if "--grid" in args else 0
    as_gltf = "--gltf" in args
    twice = "--twice" in args
    image = args[args.index("--image") + 1] if "--image" in args else ""
    b = Builder()
    materials = [
        {"name": "wood", "pbrMetallicRoughness": {"baseColorFactor": [0.6, 0.4, 0.2, 1.0], "metallicFactor": 0.0,
                                                  "roughnessFactor": 0.8}},
        {"name": "metal", "pbrMetallicRoughness": {"baseColorFactor": [0.5, 0.5, 0.55, 1.0], "metallicFactor": 1.0,
                                                   "roughnessFactor": 0.3}},
        {"name": "rim", "pbrMetallicRoughness": {"baseColorFactor": [0.8, 0.1, 0.1, 1.0], "metallicFactor": 0.5,
                                                 "roughnessFactor": 0.5}},
    ]
    meshes = [
        {"name": "crate", "primitives": [b.primitive(box(1, 1, 1), 0, painted=as_gltf and bool(image))]},
        {"name": "barrel", "primitives": [b.primitive(box(0.8, 1.2, 0.8), 1), b.primitive(box(0.9, 0.1, 0.9, 0.65), 2)]},
        {"name": "plank", "primitives": [b.primitive(box(2, 0.1, 0.3), None)]},
        {"name": "dust", "primitives": [b.points([(0.0, 0.0, 0.0), (1.0, 0.0, 0.0), (0.0, 1.0, 0.0)])]},
    ]
    if twice:
        meshes[2]["name"] = "crate"
    if "--house" in args:
        b = Builder()
        meshes = [
            {"name": "post", "primitives": [b.primitive(box(0.1, 1.2, 0.1), 0)]},
            {"name": "door", "primitives": [b.primitive(box(0.5, 0.9, 0.05), 2)]},
            {"name": "knob", "primitives": [b.primitive(box(0.1, 0.1, 0.1), 1)]},
            {"name": "slab", "primitives": [b.primitive(box(1.8, 0.1, 0.4), 0)]},
        ]
    if n:
        meshes.append({"name": "ground", "primitives": [b.primitive(grid(n), 0)]})
    while len(b.bin) % 4:
        b.bin.append(0)
    nodes = [{"name": m["name"], "mesh": i, "translation": [i * 2.0, 0.0, 0.0]} for i, m in enumerate(meshes)]
    doc = {
        "asset": {"version": "2.0", "generator": "kyoten .scratch/s97/glb/make_kit.py"},
        "scene": 0,
        "scenes": [{"nodes": list(range(len(nodes)))}],
        "nodes": nodes,
        "meshes": meshes,
        "materials": materials,
        "accessors": b.accessors,
        "bufferViews": b.views,
        "buffers": [{"byteLength": len(b.bin)}],
    }
    if "--house" in args:
        doc["extensionsUsed"] = ["KHR_lights_punctual"]
        doc["extensions"] = {"KHR_lights_punctual": {"lights": [
            {"type": "point", "intensity": 40.0},
            {"type": "directional", "color": [0.0, 1.0, 0.0], "intensity": 4.0},
            {"type": "directional", "color": [1.0, 0.0, 0.0], "intensity": 0.25}]}}
        doc["cameras"] = [{"type": "perspective", "perspective": {"yfov": 0.8, "znear": 0.1}},
                          {"type": "orthographic", "orthographic": {"xmag": 2.0, "ymag": 1.0, "znear": 0.1, "zfar": 10.0}}]
        doc["nodes"] = [
            {"name": "wall", "mesh": 0, "translation": [-0.8, 0.0, 0.0]},
            {"name": "wall", "mesh": 0, "translation": [0.8, 0.0, 0.0]},
            {"name": "door", "mesh": 1, "translation": [0.0, -0.15, 0.0], "children": [3]},
            {"name": "handle", "mesh": 2, "translation": [0.2, 0.0, 0.1]},
            {"translation": [0.0, 0.7, 0.0], "children": [5]},
            {"name": "Lock.01", "mesh": 2, "translation": [0.0, 0.1, 0.0]},
            {"name": "roof/top", "mesh": 3, "translation": [0.0, 0.65, 0.0]},
            {"name": "Lamp", "translation": [0.0, 0.5, 0.0], "extensions": {"KHR_lights_punctual": {"light": 0}}},
            {"name": "Eye", "translation": [0.0, 0.0, 2.0], "camera": 0},
            {"name": "moon", "mesh": 2, "translation": [0.0, 1.0, 0.0], "children": [10]},
            {"name": "socket", "translation": [0.0, 1.0, 0.0], "children": [11]},
            {"name": "star", "mesh": 2, "translation": [0.0, 1.0, 0.0]},
            {"name": "board", "mesh": 3, "rotation": [0.70710678, 0.0, 0.0, 0.70710678]},
            {"name": "Sun", "translation": [0.0, 0.0, 5.0], "extensions": {"KHR_lights_punctual": {"light": 1}}},
            {"name": "Lantern", "mesh": 2, "translation": [0.0, -0.6, 0.0], "extensions": {"KHR_lights_punctual": {"light": 2}}},
            {"name": "Plan", "translation": [0.0, 4.0, 0.0], "camera": 1},
            {"name": "View", "translation": [0.0, 0.0, 3.0], "camera": 0},
        ]
        doc["scenes"] = [{"name": "Day", "nodes": [0, 1, 2, 4, 6, 7, 8]}, {"name": "Night", "nodes": [9]},
                         {"name": "Dusk", "nodes": [12, 13, 14, 15, 16]}]
    if as_gltf:
        stem = out[:-5] if out.endswith(".gltf") else out
        name = stem.replace("\\", "/").split("/")[-1] + ".bin"
        doc["buffers"][0]["uri"] = name
        if image:
            doc["images"] = [{"uri": image}]
            doc["textures"] = [{"source": 0}]
            materials[0]["pbrMetallicRoughness"]["baseColorTexture"] = {"index": 0}
            folder = stem.replace("\\", "/").rsplit("/", 1)[0] if "/" in stem.replace("\\", "/") else "."
            open(folder + "/" + image, "wb").write(quarters(32))
        open(stem + ".gltf", "wb").write(json.dumps(doc, indent=1).encode() + b"\n")
        open(stem + ".bin", "wb").write(bytes(b.bin))
        return
    js = json.dumps(doc, separators=(",", ":")).encode()
    while len(js) % 4:
        js += b" "
    total = 12 + 8 + len(js) + 8 + len(b.bin)
    glb = struct.pack("<4sII", b"glTF", 2, total) + struct.pack("<I4s", len(js), b"JSON") + js
    glb += struct.pack("<I4s", len(b.bin), b"BIN\x00") + bytes(b.bin)
    open(out, "wb").write(glb)


if __name__ == "__main__":
    main()
