"""
model_ixmora.py - ships of the second enemy system (Ixmora) for Starfighter Defense [0.14.5].
Run:  /opt/tools/venv/bin/python tools/blender/model_ixmora.py [fighter|destroyer|flagship|all] [--preview]
Output: assets/models/ix_fighter.glb, ix_destroyer.glb, ix_flagship.glb

Own designs around one motif: the crescent ("Sichel") whose horns point forward.
  - ix_fighter (span ~7.4 m, length ~5.6 m): a single crescent blade with a small armoured core pod at the
    back-centre, horn tips carry the guns. Dark hull, cold blue-violet glow lines along the inner edge.
  - ix_destroyer (length ~24 m, span ~15 m): long spine, a big crescent claw as bow (horns forward), tall
    swept dorsal fin, triangular three-engine block. Accent/AccentPaint stay neutral (tinted blue/green/red
    in Godot - the shield colour code must remain readable).
  - ix_flagship (~100 m): wedge hull inside a huge crescent halo (horns forward); the square weak point
    (own object "WeakPoint", 7 x 7 m, pink) sits recessed in the centre of the front face.
Conventions as in ASSET_SPEC.md (nose +Y, metres, material names, empties for engines/guns).
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import blib as B  # noqa: E402  (imports bpy first)
import bmesh  # noqa: E402
from mathutils import Vector  # noqa: E402

from model_fighter import strip  # noqa: E402


def crescent(r, yc, th0, th1, steps, chord, thick, droop=0.0, z0=0.0, sharp_out=1.0, sharp_in=1.0):
    """Crescent blade lofted along an arc (centre (0, yc), radius r, angle th from -Y axis; th = 0 is the
    back-centre, |th| > 90 deg points forward). chord/thick: callables of u in [0, 1] (0 = th0, 1 = th1)
    giving the radial width and half thickness. droop: callable u -> z offset."""
    secs = []
    for i in range(steps + 1):
        u = i / steps
        th = th0 + (th1 - th0) * u
        c = Vector((r * math.sin(th), yc - r * math.cos(th), z0 + (droop(u) if droop else 0.0)))
        rd = Vector((math.sin(th), -math.cos(th), 0.0))      # radial (outward)
        w = chord(u) * 0.5
        t = thick(u)
        up = Vector((0, 0, 1))
        secs.append([c + rd * w * sharp_out, c + rd * w * 0.25 + up * t, c - rd * w * 0.35 + up * t * 0.7,
                     c - rd * w * sharp_in, c - rd * w * 0.3 - up * t * 0.6, c + rd * w * 0.3 - up * t * 0.8])
    return B.bm_loft(secs)


def arc_strip(r, yc, th0, th1, steps, z, width, thick, inset=0.0):
    """Glow line following an arc (as consecutive strips)."""
    bm = None
    for i in range(steps):
        a0 = th0 + (th1 - th0) * i / steps
        a1 = th0 + (th1 - th0) * (i + 1) / steps
        p0 = ((r - inset) * math.sin(a0), yc - (r - inset) * math.cos(a0), z(i / steps) if callable(z) else z)
        p1 = ((r - inset) * math.sin(a1), yc - (r - inset) * math.cos(a1), z((i + 1) / steps) if callable(z) else z)
        s = strip(p0, p1, width, thick)
        if bm is None:
            bm = s
        else:
            B.merge_bm(bm, s)
    return bm


def _mats_small():
    hull = B.mat("Hull", (0.25, 0.25, 0.31), 0.65, 0.32)
    dark = B.mat("HullDark", (0.035, 0.035, 0.05), 0.55, 0.45)
    accent = B.mat("Accent", (0.42, 0.36, 1.0), 0.0, 0.35, emission=(0.48, 0.42, 1.0), strength=5.0)
    glow = B.mat("Glow", (0.62, 0.66, 1.0), 0.0, 0.3, emission=(0.55, 0.62, 1.0), strength=9.0)
    glass = B.mat("Glass", (0.01, 0.01, 0.03), 0.3, 0.05, emission=(0.2, 0.24, 0.8), strength=0.35)
    return hull, dark, accent, glow, glass


# =============================================================================================
#  Fighter
# =============================================================================================
def build_fighter(preview=False):
    B.reset()
    hull, dark, accent, glow, glass = _mats_small()
    parts = []
    R, YC = 3.3, 0.25
    TH = math.radians(108.0)

    def chord(u):      # broad at the back-centre (crescent moon), tapering to needle-sharp horn tips
        return 2.35 * (1.0 - u) ** 1.25 + 0.05

    def thick(u):
        return 0.48 * (1.0 - u) ** 1.2 + 0.03

    def droop(u):      # horns bend slightly down and the blade has a gentle gull shape
        return -0.7 * u ** 2.0 + 0.18 * math.sin(u * math.pi)

    for sgn in (1, -1):
        bm = crescent(R, YC, 0.0, sgn * TH, 14, chord, thick, droop=droop)
        if sgn < 0:
            bmesh.ops.reverse_faces(bm, faces=bm.faces)
        B.inset_panels(bm, 0.14, 0.03, -0.012, frac=0.6, seed=61 + sgn)
        parts.append(B.part("blade%d" % sgn, bm, hull, bevel_w=0.015, seg=1, angle=30))
        # glow line on top along the inner (forward-facing) edge
        parts.append(B.part("blade_glow%d" % sgn, arc_strip(R, YC, 0.42 * sgn, sgn * TH * 0.9, 10,
                                                             lambda u, s=sgn: droop(0.12 + u * 0.78) + thick(0.12 + u * 0.78) * 0.6 + 0.01,
                                                             0.05, 0.03, inset=0.55), accent, wn=False))
        # dark armour scale on the outer edge near the root
        parts.append(B.part("scale%d" % sgn, crescent(R + 0.62, YC, 0.05 * sgn, sgn * 1.05, 6,
                                                      lambda u: 0.7 * (1 - u) + 0.08, lambda u: 0.2 * (1 - u) + 0.03,
                                                      droop=lambda u: 0.06 * (1 - u)), dark, bevel_w=0.01, seg=1, angle=30))

    # horn tips: gun barrels + glowing muzzle rings
    tip = []
    for sgn in (1, -1):
        th = sgn * TH * 0.985
        tx, ty = R * math.sin(th), YC - R * math.cos(th)
        tz = droop(0.985) - 0.02
        tip.append((tx, ty, tz))
        d = Vector((math.cos(th) * sgn * -0.0 + 0.0, 1.0, 0.0))
        parts.append(B.part("gun%d" % sgn, B.bm_cyl((tx, ty - 0.2, tz), (tx, ty + 0.75, tz), 0.07, 0.05, sides=8),
                            dark, wn=False))
        parts.append(B.part("muzzle%d" % sgn, B.bm_cyl((tx, ty + 0.7, tz), (tx, ty + 0.82, tz), 0.09, 0.09, sides=8),
                            accent, wn=False))

    # ---------------- core pod at the back-centre ------------------------------------------------
    pod = [  # y, half width, top, bottom, waist
        (0.55, 0.10, 0.12, -0.06, 0.0),
        (0.05, 0.40, 0.36, -0.24, 0.02),
        (-0.90, 0.66, 0.54, -0.38, 0.04),
        (-2.10, 0.74, 0.58, -0.42, 0.04),
        (-3.30, 0.62, 0.46, -0.36, 0.02),
        (-4.05, 0.42, 0.30, -0.26, 0.0),
    ]
    secs = [B.sec_y(y, B.oct_pts(w, zt, zb, zm, ts=0.48, bs=0.6)) for (y, w, zt, zb, zm) in pod]
    bmp = B.bm_loft(secs)
    B.inset_panels(bmp, 0.12, 0.03, -0.012, frac=0.7, seed=63)
    parts.append(B.part("pod", bmp, hull, bevel_w=0.025, seg=1, angle=28))
    # visor: dark glass band across the pod front with a thin steady glow line (no scanning eye)
    vis = [(0.14, 0.26, 0.33, 0.14), (-0.18, 0.44, 0.46, 0.18), (-0.62, 0.56, 0.55, 0.22)]
    secs = [B.sec_y(y, [(-w, zb), (-w * 0.8, zt), (w * 0.8, zt), (w, zb)]) for (y, w, zt, zb) in vis]
    parts.append(B.part("visor", B.bm_loft(secs), glass, bevel_w=0.01, seg=1, angle=25, smooth=50))
    parts.append(B.part("visor_line", strip((-0.36, -0.1, 0.43), (0.36, -0.1, 0.43), 0.04, 0.03, up=(0, 0.6, 1)),
                        accent, wn=False))
    # dorsal spine ridge
    parts.append(B.part("spine", B.bm_loft([B.sec_y(y, [(-w, zb), (0.0, zt), (w, zb)]) for (y, w, zt, zb) in
                                             ((-0.9, 0.10, 0.62, 0.5), (-2.3, 0.16, 0.8, 0.52), (-3.8, 0.10, 0.55, 0.38))]),
                        dark, bevel_w=0.01, seg=1, angle=30))
    # twin engines in the pod tail
    nx, nz = 0.30, -0.02
    for sgn in (1, -1):
        parts.append(B.part("nozzle%d" % sgn, B.bm_cyl((sgn * nx, -3.9, nz), (sgn * nx, -4.3, nz), 0.24, 0.2, sides=14),
                            dark, bevel_w=0.01, seg=1, angle=40))
        parts.append(B.part("eglow%d" % sgn, B.bm_cyl((sgn * nx, -4.305, nz), (sgn * nx, -4.32, nz), 0.17, 0.17, sides=14),
                            glow, wn=False))
    # small ventral fin (keel)
    parts.append(B.part("keel", B.bm_loft([B.sec_y(y, [(-0.05, zt), (0.05, zt), (0.0, zb)]) for (y, zt, zb) in
                                            ((-1.6, -0.34, -0.38), (-3.0, -0.34, -0.8), (-3.9, -0.26, -0.66))]),
                        dark, bevel_w=0.008, seg=1, angle=30))

    ship = B.join(parts, "IxFighter")
    B.empty("Engine_L", (-nx, -4.36, nz))
    B.empty("Engine_R", (nx, -4.36, nz))
    B.empty("Gun_L", (tip[1][0], tip[1][1] + 0.85, tip[1][2]))
    B.empty("Gun_R", (tip[0][0], tip[0][1] + 0.85, tip[0][2]))
    print("ix_fighter tris:", B.tri_count(ship), "dims:", tuple(round(v, 2) for v in ship.dimensions))
    B.export_glb(os.path.join(B.MODEL_DIR, "ix_fighter.glb"))
    if preview:
        B.preview(os.path.join(B.PREVIEW_DIR, "ix_fighter_front.png"), dist=11, elev=24, azim=35)
        B.preview(os.path.join(B.PREVIEW_DIR, "ix_fighter_headon.png"), dist=11, elev=8, azim=8)
        B.preview(os.path.join(B.PREVIEW_DIR, "ix_fighter_top.png"), dist=12, elev=80, azim=0)


# =============================================================================================
#  Destroyer
# =============================================================================================
def build_destroyer(preview=False):
    B.reset()
    hull = B.mat("Hull", (0.27, 0.27, 0.33), 0.62, 0.36)
    dark = B.mat("HullDark", (0.05, 0.05, 0.065), 0.5, 0.48)
    accent = B.mat("Accent", (0.85, 0.85, 0.88), 0.0, 0.35, emission=(1.0, 1.0, 1.0), strength=3.0)
    paint = B.mat("AccentPaint", (0.70, 0.70, 0.73), 0.25, 0.42)
    glow = B.mat("Glow", (0.75, 0.8, 1.0), 0.0, 0.3, emission=(0.7, 0.78, 1.0), strength=8.0)
    parts = []

    # ---------------- spine ---------------------------------------------------------------------
    spine = [  # y, half width, top, bottom, waist
        (8.6, 0.6, 0.55, -0.7, 0.0),
        (7.2, 1.6, 1.25, -1.45, 0.0),
        (3.5, 2.3, 1.85, -1.9, 0.1),
        (-1.5, 2.1, 2.0, -1.8, 0.1),
        (-6.5, 2.7, 2.1, -2.0, 0.15),
        (-10.2, 2.9, 1.9, -1.9, 0.1),
        (-11.6, 2.5, 1.6, -1.6, 0.0),
    ]
    secs = [B.sec_y(y, B.oct_pts(w, zt, zb, zm, ts=0.5, bs=0.6)) for (y, w, zt, zb, zm) in spine]
    bm = B.bm_loft(secs)
    B.inset_panels(bm, 1.0, 0.08, -0.035, frac=0.85, seed=71)
    parts.append(B.part("spine", bm, hull, bevel_w=0.06, seg=1, angle=28))

    # ---------------- bow crescent (horns forward) ----------------------------------------------
    R, YC = 7.0, 10.0
    TH = math.radians(104.0)

    def chord(u):
        return 3.4 * (1.0 - u) ** 1.15 + 0.12

    def thick(u):
        return 1.05 * (1.0 - u) ** 1.1 + 0.08

    def droop(u):
        return -0.9 * u ** 2.0 + 0.35 * math.sin(u * math.pi)

    for sgn in (1, -1):
        bmc = crescent(R, YC, 0.0, sgn * TH, 16, chord, thick, droop=droop, z0=0.2)
        if sgn < 0:
            bmesh.ops.reverse_faces(bmc, faces=bmc.faces)
        B.inset_panels(bmc, 0.8, 0.07, -0.03, frac=0.7, seed=72 + sgn)
        parts.append(B.part("bow%d" % sgn, bmc, hull, bevel_w=0.05, seg=1, angle=28))
        # tintable glow line along the inner edge (shield colour code)
        parts.append(B.part("bow_glow%d" % sgn, arc_strip(R, YC, 0.3 * sgn, sgn * TH * 0.92, 12,
                                                           lambda u: droop(0.08 + u * 0.84) + thick(0.08 + u * 0.84) * 0.62 + 0.2,
                                                           0.32, 0.1, inset=1.15), accent, wn=False))
        # painted armour plates on top of the crescent root
        parts.append(B.part("bow_plate%d" % sgn, crescent(R + 0.4, YC, 0.18 * sgn, sgn * 0.85, 6,
                                                           lambda u: 1.6 * (1 - u) + 0.3, lambda u: 0.3 * (1 - u) + 0.08,
                                                           droop=lambda u: 0.95 * (1 - u) + 0.35), paint,
                            bevel_w=0.03, seg=1, angle=30))
        # horn emitters
        th = sgn * TH * 0.99
        hx, hy = R * math.sin(th), YC - R * math.cos(th)
        hz = droop(0.99) + 0.2
        parts.append(B.part("horn%d" % sgn, B.bm_cyl((hx, hy - 0.6, hz), (hx, hy + 1.3, hz), 0.34, 0.12, sides=10),
                            dark, bevel_w=0.02, seg=1, angle=35))
        parts.append(B.part("horn_glow%d" % sgn, B.bm_cyl((hx, hy + 1.25, hz), (hx, hy + 1.45, hz), 0.16, 0.16, sides=10),
                            accent, wn=False))

    # ---------------- dorsal fin (painted, tintable) ----------------------------------------------
    fin = [(-1.0, 0.0, 1.9), (-3.0, 0.0, 4.6), (-6.0, 0.0, 5.6), (-8.6, 0.0, 4.2), (-9.8, 0.0, 2.0)]
    fsecs = []
    for y, x, z in fin:
        t = 0.35 if z > 3 else 0.5
        fsecs.append([(x - t, y, 1.8), (x, y + 0.6, z), (x + t, y, 1.8), (x, y - 0.6, 1.8)])
    parts.append(B.part("fin", B.bm_loft(fsecs), paint, bevel_w=0.04, seg=1, angle=30))
    parts.append(B.part("fin_glow", strip((0, -3.2, 4.55), (0, -7.6, 4.75), 0.18, 0.14, up=(1, 0, 0)), accent, wn=False))

    # ---------------- side armour + bridge ----------------------------------------------------------
    sk = []
    for y, xo, zt, zb in ((2.6, 2.1, 1.3, -1.2), (-2.5, 2.0, 1.5, -1.3), (-7.0, 2.6, 1.6, -1.4)):
        sk.append([(xo, y, zt), (xo + 0.5, y, zt - 0.3), (xo + 0.5, y, zb + 0.3), (xo, y, zb)])
    bmsk = B.bm_loft(sk)
    B.inset_panels(bmsk, 0.7, 0.06, -0.03, seed=74)
    parts.append(B.part("skirt", bmsk, dark, bevel_w=0.04, seg=1, angle=30, mirror=True))
    parts.append(B.part("skirt_glow", strip((2.62, 2.2, 0.15), (3.12, -6.6, 0.15), 0.12, 0.1, up=(1, 0, 0)), accent,
                        mirror=True, wn=False))
    parts.append(B.part("bridge", strip((-1.1, 5.6, 1.62), (1.1, 5.6, 1.62), 0.12, 0.16, up=(0, 0.7, 1)), accent, wn=False))
    parts.append(B.part("sensor", B.bm_uvsphere((0, 7.9, 0.15), 0.55, segs=16, rings=8), dark, wn=False))

    # ---------------- three-engine block ----------------------------------------------------------
    eng = [(0.0, 1.05), (-1.55, -0.85), (1.55, -0.85)]
    for i, (ex, ez) in enumerate(eng):
        parts.append(B.part("housing%d" % i, B.bm_cyl((ex, -9.2, ez), (ex, -11.9, ez), 1.05, 1.15, sides=12), hull,
                            bevel_w=0.05, seg=1, angle=35))
        parts.append(B.part("nozzle%d" % i, B.bm_cyl((ex, -11.9, ez), (ex, -12.7, ez), 0.95, 0.85, sides=16),
                            dark, bevel_w=0.03, seg=1, angle=40))
        parts.append(B.part("eglow%d" % i, B.bm_cyl((ex, -12.71, ez), (ex, -12.73, ez), 0.7, 0.7, sides=16),
                            glow, wn=False))
    top_faces = [(Vector((x, y, 2.0)), Vector((0, 0, 1)), 1.0) for x in (-1.4, 0.0, 1.4) for y in (-4.0, -5.5, 1.0, 2.5)]
    parts.append(B.part("greebles", B.greebles(top_faces, 16, 0.25, 0.7, seed=75, height=(0.3, 0.8)), dark, wn=False))

    # ---------------- main gun under the bow and bomb bay ----------------------------------------
    parts.append(B.part("turret", B.bm_cyl((0, 6.6, -1.5), (0, 6.6, -2.4), 1.2, 1.0, sides=14), dark,
                        bevel_w=0.05, seg=1, angle=35))
    for bx in (-0.42, 0.42):
        parts.append(B.part("barrel", B.bm_cyl((bx, 6.6, -2.0), (bx, 11.4, -2.0), 0.2, 0.16, sides=10), hull,
                            bevel_w=0.02, seg=1, angle=40))
        parts.append(B.part("muzzle", B.bm_cyl((bx, 11.2, -2.0), (bx, 11.65, -2.0), 0.26, 0.26, sides=10), dark, wn=False))
    parts.append(B.part("baydoor", B.bm_box((0, -2.2, -1.85), (2.6, 4.8, 0.3)), dark, bevel_w=0.05, seg=1))
    parts.append(B.part("baycore", B.bm_box((0, -2.2, -2.03), (1.4, 3.2, 0.1)), accent, wn=False))

    ship = B.join(parts, "IxDestroyer")
    for i, (ex, ez) in enumerate(eng):
        B.empty("Engine_%d" % (i + 1), (ex, -12.8, ez))
    B.empty("Gun_Main", (0, 11.75, -2.0))
    B.empty("BombBay", (0, -2.2, -2.15))
    print("ix_destroyer tris:", B.tri_count(ship), "dims:", tuple(round(v, 2) for v in ship.dimensions))
    B.export_glb(os.path.join(B.MODEL_DIR, "ix_destroyer.glb"))
    if preview:
        B.preview(os.path.join(B.PREVIEW_DIR, "ix_destroyer_front.png"), dist=42, elev=22, azim=35)
        B.preview(os.path.join(B.PREVIEW_DIR, "ix_destroyer_headon.png"), dist=42, elev=8, azim=10)
        B.preview(os.path.join(B.PREVIEW_DIR, "ix_destroyer_rear.png"), dist=42, elev=30, azim=150)


# =============================================================================================
#  Flagship
# =============================================================================================
WP_Y = 45.45      # weak point centre (y) - 0.45 m in front of the hull face (y = 45)
WP_Z = 0.0
WP_HALF = 3.5     # 7 x 7 m


def build_flagship(preview=False):
    B.reset()
    hull = B.mat("Hull", (0.19, 0.19, 0.24), 0.62, 0.40)
    dark = B.mat("HullDark", (0.04, 0.04, 0.055), 0.5, 0.5)
    accent = B.mat("Accent", (0.4, 0.45, 1.0), 0.0, 0.35, emission=(0.42, 0.5, 1.0), strength=4.0)
    glow = B.mat("Glow", (0.65, 0.72, 1.0), 0.0, 0.3, emission=(0.6, 0.7, 1.0), strength=8.0)
    weak = B.mat("WeakPoint", (1.0, 0.31, 0.82), 0.0, 0.25, emission=(1.0, 0.31, 0.82), strength=3.0)
    parts = []

    # ---------------- central wedge hull ----------------------------------------------------------
    core = [  # y, half width, top, bottom, waist
        (45.0, 9.0, 8.0, -8.0, 0.0),
        (38.0, 13.0, 10.5, -10.0, 0.0),
        (18.0, 15.0, 12.0, -10.5, 0.0),
        (-10.0, 14.0, 11.0, -10.0, 0.0),
        (-36.0, 12.0, 9.5, -9.0, 0.0),
        (-48.0, 10.0, 7.5, -7.5, 0.0),
    ]
    secs = [B.sec_y(y, B.oct_pts(w, zt, zb, zm, ts=0.55, bs=0.55)) for (y, w, zt, zb, zm) in core]
    bm = B.bm_loft(secs)
    B.inset_panels(bm, 22.0, 0.45, -0.18, frac=0.9, seed=81)
    parts.append(B.part("core", bm, hull, bevel_w=0.3, seg=1, angle=28))

    # ---------------- crescent halo: upright behind the face, horns pointing up ----------------------
    # (in the XZ plane, so the player - who meets the flagship head-on - sees the full sickle cradling the hull)
    R, ZC, YH = 33.0, 9.0, 18.0
    TH = math.radians(122.0)

    def chord(u):
        return 12.0 * (1.0 - u) ** 1.1 + 0.6

    def thick(u):
        return 4.2 * (1.0 - u) ** 1.0 + 0.5

    def lean(u):       # horns lean slightly forward (towards the player)
        return 7.0 * u ** 2.0

    def halo(r, th0, th1, steps, ch, tk, ln, y0):
        secs = []
        for i in range(steps + 1):
            u = i / steps
            th = th0 + (th1 - th0) * u
            c = Vector((r * math.sin(th), y0 + ln(u), ZC - r * math.cos(th)))
            rd = Vector((math.sin(th), 0.0, -math.cos(th)))
            w = ch(u) * 0.5
            t = tk(u)
            fy = Vector((0, 1, 0))
            secs.append([c + rd * w, c + rd * w * 0.25 + fy * t, c - rd * w * 0.35 + fy * t * 0.7,
                         c - rd * w, c - rd * w * 0.3 - fy * t * 0.6, c + rd * w * 0.3 - fy * t * 0.8])
        return B.bm_loft(secs)

    for sgn in (1, -1):
        bmc = halo(R, 0.0, sgn * TH, 22, chord, thick, lean, YH)
        if sgn > 0:
            bmesh.ops.reverse_faces(bmc, faces=bmc.faces)
        B.inset_panels(bmc, 16.0, 0.4, -0.15, frac=0.8, seed=82 + sgn)
        parts.append(B.part("halo%d" % sgn, bmc, hull, bevel_w=0.25, seg=1, angle=28))
        # glow line on the front of the halo, along its inner edge
        gl = None
        for i in range(16):
            u0, u1 = 0.05 + 0.88 * i / 16, 0.05 + 0.88 * (i + 1) / 16
            pts = []
            for u in (u0, u1):
                th = sgn * TH * u
                rr = R - chord(u) * 0.28
                pts.append((rr * math.sin(th), YH + lean(u) + thick(u) * 0.75 + 0.15, ZC - rr * math.cos(th)))
            st = strip(pts[0], pts[1], 0.9, 0.35, up=(0, 1, 0))
            if gl is None:
                gl = st
            else:
                B.merge_bm(gl, st)
        parts.append(B.part("halo_glow%d" % sgn, gl, accent, wn=False))
        # dark armour rim on the outer edge near the bottom
        parts.append(B.part("halo_rim%d" % sgn, halo(R + 5.5, 0.05 * sgn, sgn * 1.2, 10,
                                                      lambda u: 3.5 * (1 - u) + 0.6, lambda u: 1.8 * (1 - u) + 0.5,
                                                      lambda u: 0.0, YH - 0.5), dark, bevel_w=0.15, seg=1, angle=30))
        # horn tips: emitters pointing forward
        th = sgn * TH * 0.99
        hx, hz = R * math.sin(th), ZC - R * math.cos(th)
        hy = YH + lean(0.99)
        parts.append(B.part("horn%d" % sgn, B.bm_cyl((hx, hy - 2.0, hz), (hx, hy + 7.0, hz), 1.6, 0.55, sides=10), dark,
                            bevel_w=0.1, seg=1, angle=35))
        parts.append(B.part("horn_glow%d" % sgn, B.bm_cyl((hx, hy + 6.8, hz), (hx, hy + 7.6, hz), 0.7, 0.7, sides=10),
                            accent, wn=False))
        # struts from the hull flanks to the halo
        for k, (th_s, hz0) in enumerate(((0.62, 3.0), (1.25, 8.0))):
            tt = sgn * th_s
            px, pz = (R - 5.0) * math.sin(tt), ZC - (R - 5.0) * math.cos(tt)
            parts.append(B.part("strut%d_%d" % (sgn, k), B.bm_cyl((sgn * 13.0, YH - 1.0, hz0 * (1 if k else -1)),
                                                                  (px, YH + 0.5, pz), 1.5, 1.1, sides=8), dark,
                                bevel_w=0.08, seg=1, angle=35))
    parts.append(B.part("halo_keel", B.bm_cyl((0, YH - 3.0, -11.0), (0, YH - 1.0, ZC - R + 4.0), 2.4, 1.8, sides=8), dark,
                        bevel_w=0.1, seg=1, angle=35))

    # ---------------- front face: frame around the weak point --------------------------------------
    gate = []
    for y, x0, x1, zt, zb in ((38.0, 5.4, 12.0, 9.0, -8.5), (46.5, 5.2, 9.5, 7.2, -6.8), (48.0, 5.0, 7.5, 5.5, -5.0)):
        gate.append([(x0, y, zt), (x1, y, zt * 0.8), (x1, y, zb * 0.8), (x0, y, zb)])
    bmg = B.bm_loft(gate)
    B.inset_panels(bmg, 5.0, 0.3, -0.12, frac=1.0, seed=85)
    parts.append(B.part("gate", bmg, hull, bevel_w=0.2, seg=1, angle=28, mirror=True))
    parts.append(B.part("gate_glow", strip((5.5, 46.0, 5.2), (5.5, 46.0, -5.0), 0.45, 0.32, up=(0, 1, 0)), accent,
                        mirror=True, wn=False))
    parts.append(B.part("brow", B.bm_prism([(-5.5, 38.0), (5.5, 38.0), (5.5, 46.2), (-5.5, 46.2)], 5.2, 8.0), dark,
                        bevel_w=0.18, seg=1, angle=30))
    parts.append(B.part("chin", B.bm_prism([(-5.5, 38.0), (5.5, 38.0), (5.5, 45.6), (-5.5, 45.6)], -7.6, -5.2), dark,
                        bevel_w=0.18, seg=1, angle=30))
    fh, ft = WP_HALF, 1.1
    fy0, fy1 = WP_Y - 0.6, WP_Y + 1.6
    frame = [((0, WP_Z + fh + ft / 2), (2 * fh + 2 * ft, ft)), ((0, WP_Z - fh - ft / 2), (2 * fh + 2 * ft, ft)),
             ((fh + ft / 2, WP_Z), (ft, 2 * fh)), ((-fh - ft / 2, WP_Z), (ft, 2 * fh))]
    for (cx, cz), (sx, sz) in frame:
        parts.append(B.part("frame", B.bm_box((cx, (fy0 + fy1) / 2, cz), (sx, fy1 - fy0, sz)), dark,
                            bevel_w=0.12, seg=1, angle=30))
    parts.append(B.part("wp_back", B.bm_box((0, WP_Y - 0.9, WP_Z), (2 * fh + 0.4, 0.6, 2 * fh + 0.4)), dark, wn=False))
    parts.append(B.part("brow_glow", strip((-5.0, 46.3, 6.6), (5.0, 46.3, 6.6), 0.45, 0.4, up=(0, 1, 0)), accent, wn=False))
    parts.append(B.part("chin_glow", strip((-5.0, 45.7, -6.4), (5.0, 45.7, -6.4), 0.45, 0.4, up=(0, 1, 0)), accent, wn=False))

    # ---------------- dorsal crest + turrets ------------------------------------------------------
    crest = [(30.0, 1.5, 12.5), (10.0, 3.0, 19.0), (-16.0, 3.2, 21.0), (-34.0, 2.0, 15.0)]
    secs = [B.sec_y(y, [(-w, 10.0), (-w * 0.4, zt), (w * 0.4, zt), (w, 10.0)]) for (y, w, zt) in crest]
    parts.append(B.part("crest", B.bm_loft(secs), dark, bevel_w=0.15, seg=1, angle=30))
    parts.append(B.part("crest_glow", strip((0, 8.0, 19.3), (0, -18.0, 21.3), 0.6, 0.5, up=(1, 0, 0)), accent, wn=False))
    turrets = [(-8.0, 26.0, 11.0), (8.0, 26.0, 11.0), (-9.0, -20.0, 10.0), (9.0, -20.0, 10.0)]
    for i, (tx, ty, tz) in enumerate(turrets):
        parts.append(B.part("turret%d" % i, B.bm_cyl((tx, ty, tz - 0.4), (tx, ty, tz + 1.4), 2.1, 1.7, sides=12), dark,
                            bevel_w=0.1, seg=1, angle=35))
        for bx in (-0.6, 0.6):
            parts.append(B.part("barrel%d" % i, B.bm_cyl((tx + bx, ty + 0.5, tz + 0.7), (tx + bx, ty + 6.0, tz + 0.9),
                                                         0.32, 0.26, sides=8), hull, wn=False))

    # ---------------- engines --------------------------------------------------------------------
    eng = [(-6.0, 3.5), (6.0, 3.5), (0.0, -3.5), (-11.0, -2.0), (11.0, -2.0)]
    for i, (ex, ez) in enumerate(eng):
        parts.append(B.part("nozzle%d" % i, B.bm_cyl((ex, -47.0, ez), (ex, -51.5, ez), 3.2, 2.8, sides=18), dark,
                            bevel_w=0.12, seg=1, angle=40))
        parts.append(B.part("eglow%d" % i, B.bm_cyl((ex, -51.52, ez), (ex, -51.6, ez), 2.35, 2.35, sides=18), glow,
                            wn=False))
    gf = []
    for x in range(-10, 11, 4):
        for y in range(-42, 36, 6):
            if -36 < y < 32 and abs(x) < 4:
                continue
            gf.append((Vector((x, y, 10.8 if y > -30 else 9.8)), Vector((0, 0, 1)), 4.0))
    parts.append(B.part("greebles", B.greebles(gf, 70, 0.8, 2.0, seed=86, height=(0.25, 0.7)), dark, wn=False))

    ship = B.join(parts, "IxFlagship")
    wp = B.part("WeakPoint", B.bm_box((0, WP_Y, WP_Z), (2 * WP_HALF, 0.5, 2 * WP_HALF)), weak, bevel_w=0.08, seg=1)
    wp.name = "WeakPoint"
    wp.data.name = "WeakPoint"
    centre = Vector((0.0, WP_Y, WP_Z))
    for v in wp.data.vertices:
        v.co -= centre
    wp.location = centre
    for i, (ex, ez) in enumerate(eng):
        B.empty("Engine_%d" % (i + 1), (ex, -51.8, ez))
    B.empty("Gun_Main", (0, WP_Y + 1.8, WP_Z))
    print("ix_flagship tris:", B.tri_count(ship) + B.tri_count(wp), "dims:", tuple(round(v, 2) for v in ship.dimensions))
    B.export_glb(os.path.join(B.MODEL_DIR, "ix_flagship.glb"))
    if preview:
        B.preview(os.path.join(B.PREVIEW_DIR, "ix_flagship_front.png"), target=(0, 0, 0), dist=160, elev=22, azim=35)
        B.preview(os.path.join(B.PREVIEW_DIR, "ix_flagship_headon.png"), target=(0, 0, 0), dist=170, elev=6, azim=6)


if __name__ == "__main__":
    what = [a for a in sys.argv[1:] if not a.startswith("--")]
    what = what[0] if what else "all"
    pv = "--preview" in sys.argv
    if what in ("fighter", "all"):
        build_fighter(pv)
    if what in ("destroyer", "all"):
        build_destroyer(pv)
    if what in ("flagship", "all"):
        build_flagship(pv)
