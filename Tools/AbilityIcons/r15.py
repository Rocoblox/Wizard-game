"""A tiny R15 drawing kit for ability icons (no Blender: owner 2026-12-12).

An R15 blocky body (15 parts, Roblox proportions in studs) is posed with joint angles, turned to a 3/4 camera and
drawn as flat SVG polygons: every part is a box, its visible faces are shaded by a key light plus an optional
coloured "effect light" (so a fire spell lights the body orange), with soft rounded edges and a dark outline.

    body = Body(pose={"RightShoulder": (-90, 0, 0), ...}, root=(0, 0, 0), turn=0)
    svg, pts = body.draw(cam)      # pts: screen points of hands, feet, head... for placing effects

Joint angles are (x, y, z) degrees in the parent part's frame. Character faces +Z (towards the camera at yaw 0).
+X is the character's LEFT side, so the right arm hangs at x = -1.5.
"""
import math

import numpy as np

INK = "#16122a"
SKIN = (0.93, 0.94, 0.96)  # the plain light-grey R15 of the reference icons


def rot(ax, ay, az):
    ax, ay, az = (math.radians(a) for a in (ax, ay, az))
    cx, sx, cy, sy, cz, sz = math.cos(ax), math.sin(ax), math.cos(ay), math.sin(ay), math.cos(az), math.sin(az)
    X = np.array([[1, 0, 0], [0, cx, -sx], [0, sx, cx]])
    Y = np.array([[cy, 0, sy], [0, 1, 0], [-sy, 0, cy]])
    Z = np.array([[cz, -sz, 0], [sz, cz, 0], [0, 0, 1]])
    return Y @ X @ Z


# part: (parent, joint name, joint position in parent frame, size, box centre from the joint)
PARTS = {
    "LowerTorso": (None, "Root", (0, 0, 0), (2.0, 0.55, 1.0), (0, 0, 0)),
    "UpperTorso": ("LowerTorso", "Waist", (0, 0.25, 0), (2.0, 1.6, 1.0), (0, 0.8, 0)),
    "Head": ("UpperTorso", "Neck", (0, 1.6, 0), (1.25, 1.25, 1.25), (0, 0.68, 0)),
    "RightUpperArm": ("UpperTorso", "RightShoulder", (-1.5, 1.35, 0), (0.95, 1.2, 0.95), (0, -0.4, 0)),
    "RightLowerArm": ("RightUpperArm", "RightElbow", (0, -0.95, 0), (0.95, 1.05, 0.95), (0, -0.5, 0)),
    "RightHand": ("RightLowerArm", "RightWrist", (0, -1.0, 0), (0.95, 0.4, 0.95), (0, -0.2, 0)),
    "LeftUpperArm": ("UpperTorso", "LeftShoulder", (1.5, 1.35, 0), (0.95, 1.2, 0.95), (0, -0.4, 0)),
    "LeftLowerArm": ("LeftUpperArm", "LeftElbow", (0, -0.95, 0), (0.95, 1.05, 0.95), (0, -0.5, 0)),
    "LeftHand": ("LeftLowerArm", "LeftWrist", (0, -1.0, 0), (0.95, 0.4, 0.95), (0, -0.2, 0)),
    "RightUpperLeg": ("LowerTorso", "RightHip", (-0.5, -0.2, 0), (0.98, 1.25, 0.98), (0, -0.6, 0)),
    "RightLowerLeg": ("RightUpperLeg", "RightKnee", (0, -1.2, 0), (0.98, 1.25, 0.98), (0, -0.6, 0)),
    "RightFoot": ("RightLowerLeg", "RightAnkle", (0, -1.2, 0), (0.98, 0.38, 1.15), (0, -0.17, 0.08)),
    "LeftUpperLeg": ("LowerTorso", "LeftHip", (0.5, -0.2, 0), (0.98, 1.25, 0.98), (0, -0.6, 0)),
    "LeftLowerLeg": ("LeftUpperLeg", "LeftKnee", (0, -1.2, 0), (0.98, 1.25, 0.98), (0, -0.6, 0)),
    "LeftFoot": ("LeftLowerLeg", "LeftAnkle", (0, -1.2, 0), (0.98, 0.38, 1.15), (0, -0.17, 0.08)),
}
FACES = [  # corner indices (x,y,z bits), outward normal
    ((0, 2, 3, 1), (-1, 0, 0)), ((4, 5, 7, 6), (1, 0, 0)),
    ((0, 1, 5, 4), (0, -1, 0)), ((2, 6, 7, 3), (0, 1, 0)),
    ((0, 4, 6, 2), (0, 0, -1)), ((1, 3, 7, 5), (0, 0, 1)),
]


class Cam:
    def __init__(self, yaw=-28, pitch=12, scale=46, cx=256, cy=300):
        self.R = rot(pitch, 0, 0) @ rot(0, yaw, 0)
        self.scale, self.cx, self.cy = scale, cx, cy

    def view(self, p):
        return self.R @ np.asarray(p, float)

    def screen(self, p):
        v = self.view(p)
        return (self.cx + v[0] * self.scale, self.cy - v[1] * self.scale, v[2])


def hexc(c):
    return "#" + "".join(f"{max(0, min(255, round(x * 255))):02x}" for x in c)


def rgbf(h):
    h = h.lstrip("#")
    return np.array([int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)])


class Body:
    def __init__(self, pose=None, root=(0, 0, 0), turn=(0, 0, 0), color=SKIN, scale=1.0):
        self.pose = pose or {}
        self.root = np.array(root, float)
        self.turn = turn
        self.color = np.array(color)
        self.k = scale
        self._solve()

    def _solve(self):
        self.M = {}
        for name, (parent, joint, jp, size, c) in PARTS.items():
            R = rot(*self.pose.get(joint, (0, 0, 0)))
            if parent is None:
                R0 = rot(*self.turn)
                self.M[name] = (R0 @ R, self.root.copy())
            else:
                PR, PT = self.M[parent]
                self.M[name] = (PR @ R, PT + PR @ (np.array(jp, float) * self.k))

    def world(self, part, local=(0, 0, 0)):
        """A point in a part's frame (from its joint) in world space."""
        R, T = self.M[part]
        return T + R @ (np.array(local, float) * self.k)

    def center(self, part):
        return self.world(part, PARTS[part][4])

    def draw(self, cam, light=(-0.55, 0.75, 0.55), glow=None, outline=5.0, rim=None):
        """glow = (hex colour, world direction the coloured light comes FROM, strength).
        rim = (hex colour, strength): a thin coloured edge light from behind."""
        L = cam.view(np.array(light, float))
        L /= np.linalg.norm(L)
        G = None
        if glow:
            gd = cam.view(np.array(glow[1], float))
            G = (rgbf(glow[0]), gd / np.linalg.norm(gd), glow[2])
        boxes = []
        for name, (parent, joint, jp, size, c) in PARTS.items():
            R, T = self.M[name]
            sz = np.array(size) * self.k
            cc = np.array(c) * self.k
            corners = []
            for i in range(8):
                local = cc + (np.array([(i >> 2) & 1, (i >> 1) & 1, i & 1]) - 0.5) * sz
                corners.append(cam.screen(T + R @ local))
            faces = []
            for idx, n in FACES:
                nv = cam.R @ (R @ np.array(n, float))
                if nv[2] <= 0.02:
                    continue
                lam = max(0.0, float(nv @ L))
                col = self.color * (0.66 + 0.36 * lam)
                if G is not None:
                    col = col + G[0] * G[2] * max(0.0, float(nv @ G[1]))
                if rim is not None and abs(nv[2]) < 0.55:
                    col = col + rgbf(rim[0]) * rim[1] * (1 - abs(nv[2]) / 0.55)
                pts = [corners[i][:2] for i in idx]
                faces.append((sum(corners[i][2] for i in idx) / 4, pts, hexc(np.clip(col, 0, 1)), nv))
            faces.sort(key=lambda f: f[0])
            depth = cam.view(T + R @ cc)[2]
            boxes.append((depth, name, corners, faces))
        boxes.sort(key=lambda b: b[0])
        Body._gid = getattr(Body, "_gid", 0)
        under, over, defs = [], [], []
        for depth, name, corners, faces in boxes:
            hull = convex_hull([c[:2] for c in corners])
            r = 13 if name == "Head" else 6
            # one silhouette outline for the whole body: every part's hull, thick, drawn first
            under.append(f'<polygon points="{pstr(hull)}" fill="{INK}" stroke="{INK}" '
                         f'stroke-width="{2 * r + 2 * outline:.1f}" stroke-linejoin="round"/>')
            # a faint seam so parts still read separately
            over.append(f'<polygon points="{pstr(hull)}" fill="{INK}" stroke="{INK}" stroke-opacity="0.35" '
                        f'fill-opacity="0.35" stroke-width="{2 * r + 1.5:.1f}" stroke-linejoin="round"/>')
            for _, pts, col, nv in faces:
                Body._gid += 1
                gid = f"r15g{Body._gid}"
                ys = [y for _, y in pts]
                xs = [x for x, _ in pts]
                c0 = rgbf(col)
                defs.append(f'<linearGradient id="{gid}" gradientUnits="userSpaceOnUse" x1="{min(xs):.1f}" '
                            f'y1="{min(ys):.1f}" x2="{max(xs) * 0.3 + min(xs) * 0.7:.1f}" y2="{max(ys):.1f}">'
                            f'<stop offset="0" stop-color="{hexc(np.clip(c0 * 1.07 + 0.03, 0, 1))}"/>'
                            f'<stop offset="1" stop-color="{hexc(c0 * 0.88)}"/></linearGradient>')
                over.append(f'<polygon points="{pstr(pts)}" fill="url(#{gid})" stroke="url(#{gid})" '
                            f'stroke-width="{2 * r:.1f}" stroke-linejoin="round"/>')
            if faces:
                best = max(faces, key=lambda f: float(f[3] @ L))
                cxm = sum(p[0] for p in best[1]) / 4
                cym = sum(p[1] for p in best[1]) / 4
                sh = [(cxm + (x - cxm) * 0.55 - 3, cym + (y - cym) * 0.55 - 3) for x, y in best[1]]
                over.append(f'<polygon points="{pstr(sh)}" fill="#ffffff" opacity="0.13" stroke="#ffffff" '
                            f'stroke-opacity="0.13" stroke-width="{r:.1f}" stroke-linejoin="round"/>')
        out = [f"<defs>{''.join(defs)}</defs>"] + under + over
        pts = {p: cam.screen(self.center(p))[:2] for p in PARTS}
        return "".join(out), pts


def convex_hull(pts):
    pts = sorted(set((round(x, 2), round(y, 2)) for x, y in pts))
    if len(pts) <= 2:
        return pts

    def cross(o, a, b):
        return (a[0] - o[0]) * (b[1] - o[1]) - (a[1] - o[1]) * (b[0] - o[0])

    lower, upper = [], []
    for p in pts:
        while len(lower) >= 2 and cross(lower[-2], lower[-1], p) <= 0:
            lower.pop()
        lower.append(p)
    for p in reversed(pts):
        while len(upper) >= 2 and cross(upper[-2], upper[-1], p) <= 0:
            upper.pop()
        upper.append(p)
    return lower[:-1] + upper[:-1]


def pstr(pts):
    return " ".join(f"{x:.1f},{y:.1f}" for x, y in pts)
