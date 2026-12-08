"""
Asymmetric Stylized Low-Poly Starter Island Terrain Generator (v2)
Target Environment: Blender 5.3.0, Z-up, 1 Blender unit = 1 Roblox stud.

Builds collection `COL-Terrain_Base` containing:
  - GEO-ScaleRef_R15       (1.7 x 1.7 x 5.8, material MAT-ScaleRef #E04F3E, at (12, -62, 2.2))
  - GEO-Terrain_SandyCove  (world origin (0,0,0), asymmetric crescent bay + crisp raised inner shelf)
  - GEO-Terrain_Cliffs     (world origin (0,0,0), offset mountain, deep U-notch, 2-tier chute, chunky slabs, boulders)
  - GEO-Terrain_GrassCaps  (world origin (0,0,0), flush overhanging 1-segment beveled turf plates)

Anti-symmetry & anti-cylinder guarantees:
  - Zero circles, cylinders, cones, spheres, or radial/polar (cos/sin) rings around (0, 0).
  - Every contour is a hand-authored angular, asymmetric 2D (x, y) control polygon.
  - Exact 2D concave ear-clipping via mathutils.geometry.tessellate_polygon (zero black bridge faces).
  - All faces use crisp Shade Flat planar facets, strictly manifold closed shells, outward normals.
"""

from __future__ import annotations

import math
import os
import random
import sys
from typing import Dict, List, Optional, Sequence, Tuple

import bmesh
import bpy
from mathutils import Vector
from mathutils.geometry import tessellate_polygon

Vec2 = Tuple[float, float]


# ---------------------------------------------------------------------------
# Color & Material Helpers (Blender 5.3 safe — no deprecated APIs)
# ---------------------------------------------------------------------------

def hex_to_linear_rgba(hex_str: str, alpha: float = 1.0) -> Tuple[float, float, float, float]:
    s = hex_str.strip().lstrip("#")
    r_s = int(s[0:2], 16) / 255.0
    g_s = int(s[2:4], 16) / 255.0
    b_s = int(s[4:6], 16) / 255.0

    def to_lin(c: float) -> float:
        return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4

    return (to_lin(r_s), to_lin(g_s), to_lin(b_s), alpha)


def get_or_create_material(
    name: str,
    hex_color: str,
    roughness: float = 0.85,
    specular_ior: float = 0.1,
) -> bpy.types.Material:
    mat = bpy.data.materials.get(name)
    if mat is None:
        mat = bpy.data.materials.new(name=name)
    if mat.node_tree is None:
        mat.use_nodes = True

    rgba = hex_to_linear_rgba(hex_color, 1.0)
    mat.diffuse_color = rgba
    mat.roughness = roughness

    nt = mat.node_tree
    bsdf = next((n for n in nt.nodes if n.type == "BSDF_PRINCIPLED"), None)
    if bsdf is None:
        nt.nodes.clear()
        bsdf = nt.nodes.new("ShaderNodeBsdfPrincipled")
        out = nt.nodes.new("ShaderNodeOutputMaterial")
        nt.links.new(bsdf.outputs["BSDF"], out.inputs["Surface"])

    bsdf.inputs["Base Color"].default_value = rgba
    bsdf.inputs["Roughness"].default_value = roughness
    if "Specular IOR Level" in bsdf.inputs:
        bsdf.inputs["Specular IOR Level"].default_value = specular_ior

    return mat


# ---------------------------------------------------------------------------
# 2D Polygon Math Helpers (strictly Cartesian — zero polar rings around (0,0))
# ---------------------------------------------------------------------------

def signed_area_2d(pts: Sequence[Vec2]) -> float:
    n = len(pts)
    area = 0.0
    for i in range(n):
        x0, y0 = pts[i]
        x1, y1 = pts[(i + 1) % n]
        area += x0 * y1 - x1 * y0
    return 0.5 * area


def ensure_ccw(pts: Sequence[Vec2]) -> List[Vec2]:
    out = [(float(x), float(y)) for x, y in pts]
    if signed_area_2d(out) < 0.0:
        out.reverse()
    return out


def edge_outward_normal_ccw(p0: Vec2, p1: Vec2) -> Vec2:
    dx = p1[0] - p0[0]
    dy = p1[1] - p0[1]
    length = math.hypot(dx, dy)
    if length < 1e-6:
        return (0.0, -1.0)
    return (dy / length, -dx / length)


def vertex_outward_normals_ccw(pts: Sequence[Vec2], max_miter: float = 1.42) -> List[Vec2]:
    n = len(pts)
    normals: List[Vec2] = []
    for i in range(n):
        p_prev = pts[(i - 1) % n]
        p_curr = pts[i]
        p_next = pts[(i + 1) % n]
        n0 = edge_outward_normal_ccw(p_prev, p_curr)
        n1 = edge_outward_normal_ccw(p_curr, p_next)
        nx = n0[0] + n1[0]
        ny = n0[1] + n1[1]
        ln = math.hypot(nx, ny)
        if ln < 1e-5:
            normals.append(n1)
        else:
            ux, uy = nx / ln, ny / ln
            dot = max(0.35, n0[0] * ux + n0[1] * uy)
            scale = min(max_miter, 1.0 / dot)
            normals.append((ux * scale, uy * scale))
    return normals


def offset_polygon_ccw(pts: Sequence[Vec2], offset: float, max_miter: float = 1.42) -> List[Vec2]:
    ccw = ensure_ccw(pts)
    v_norms = vertex_outward_normals_ccw(ccw, max_miter=max_miter)
    return [(x + nx * offset, y + ny * offset) for (x, y), (nx, ny) in zip(ccw, v_norms)]


def point_in_polygon_2d(px: float, py: float, poly: Sequence[Vec2]) -> bool:
    inside = False
    n = len(poly)
    j = n - 1
    for i in range(n):
        xi, yi = poly[i]
        xj, yj = poly[j]
        if ((yi > py) != (yj > py)) and (
            px < (xj - xi) * (py - yi) / ((yj - yi) if abs(yj - yi) > 1e-9 else 1e-9) + xi
        ):
            inside = not inside
        j = i
    return inside


def min_dist_to_poly_edges(px: float, py: float, poly: Sequence[Vec2]) -> float:
    best = 1e9
    n = len(poly)
    for i in range(n):
        ax, ay = poly[i]
        bx, by = poly[(i + 1) % n]
        abx, aby = bx - ax, by - ay
        apx, apy = px - ax, py - ay
        denom = abx * abx + aby * aby
        t = 0.0 if denom < 1e-9 else max(0.0, min(1.0, (apx * abx + apy * aby) / denom))
        cx, cy = ax + t * abx, ay + t * aby
        d = math.hypot(px - cx, py - cy)
        if d < best:
            best = d
    return best


def signed_dist_to_poly(px: float, py: float, poly: Sequence[Vec2]) -> float:
    """Positive inside polygon, negative outside."""
    d = min_dist_to_poly_edges(px, py, poly)
    return d if point_in_polygon_2d(px, py, poly) else -d


# ---------------------------------------------------------------------------
# Exact Concave-Safe Cap Tessellation & Closed Manifold Shell Builders
# ---------------------------------------------------------------------------

def add_cap_tris_ccw(
    bm: bmesh.types.BMesh,
    ring_verts: Sequence[bmesh.types.BMVert],
    facing_up: bool,
    mat_index: int,
) -> List[bmesh.types.BMFace]:
    """
    Triangulate ANY simple (including deeply concave!) 2D polygon ring via Blender's
    exact ear-clipping `mathutils.geometry.tessellate_polygon`. Guarantees:
      - Zero triangles bridging across concavities (U-notch, curved cove bay).
      - Strictly triangles (zero quads/ngons).
      - Consistent winding (+Z if facing_up else -Z).
    """
    pts_3d = [Vector((v.co.x, v.co.y, 0.0)) for v in ring_verts]
    tri_indices = tessellate_polygon([pts_3d])
    faces: List[bmesh.types.BMFace] = []
    for i0, i1, i2 in tri_indices:
        v0, v1, v2 = ring_verts[i0], ring_verts[i1], ring_verts[i2]
        # Verify 2D signed area winding explicitly
        ax, ay = v1.co.x - v0.co.x, v1.co.y - v0.co.y
        bx, by = v2.co.x - v0.co.x, v2.co.y - v0.co.y
        cross_z = ax * by - ay * bx
        if abs(cross_z) < 1e-7:
            continue
        if facing_up:
            order = (v0, v1, v2) if cross_z > 0.0 else (v0, v2, v1)
        else:
            order = (v0, v2, v1) if cross_z > 0.0 else (v0, v1, v2)
        try:
            f = bm.faces.new(order)
            f.material_index = mat_index
            f.smooth = False
            faces.append(f)
        except ValueError:
            pass
    return faces


def ensure_shell_outward_normals(bm: bmesh.types.BMesh, faces: Sequence[bmesh.types.BMFace]) -> None:
    valid = [f for f in faces if f.is_valid]
    if not valid:
        return
    bmesh.ops.recalc_face_normals(bm, faces=valid)
    ref = valid[0].verts[0].co
    vol6 = 0.0
    for f in valid:
        vs = f.verts
        if len(vs) < 3:
            continue
        v0 = vs[0].co - ref
        for k in range(1, len(vs) - 1):
            v1 = vs[k].co - ref
            v2 = vs[k + 1].co - ref
            vol6 += v0.dot(v1.cross(v2))
    if vol6 < 0.0:
        bmesh.ops.reverse_faces(bm, faces=valid)


def add_tiered_prism_shell(
    bm: bmesh.types.BMesh,
    rings_xy: Sequence[Sequence[Vec2]],
    rings_z: Sequence[float],
    mat_index: int = 0,
    top_z_offsets: Optional[Sequence[float]] = None,
    top_chamfer: Tuple[float, float] = (0.0, 0.0),
    flip_bias: int = 0,
) -> List[bmesh.types.BMFace]:
    """
    Build a strictly closed, watertight, all-triangle manifold lofted prism from bottom ring
    to top ring using exact concave-safe cap tessellation.
    `top_chamfer = (inset_xy, drop_z)` adds a crisp 1-segment beveled top rim with zero
    degenerate clamped micro-faces!
    """
    work_rings = [list(r) for r in rings_xy]
    work_zs = [float(z) for z in rings_z]
    work_offsets: List[Optional[Sequence[float]]] = [None] * len(work_rings)
    work_offsets[-1] = top_z_offsets

    ch_in, ch_dz = top_chamfer
    if ch_in > 0.0 and ch_dz > 0.0:
        top_poly = work_rings[-1]
        inset_poly = offset_polygon_ccw(top_poly, -ch_in, max_miter=1.28)
        z_outer = work_zs[-1] - ch_dz
        z_inner = work_zs[-1]
        work_zs[-1] = z_outer
        work_rings.append(inset_poly)
        work_zs.append(z_inner)
        work_offsets.append(top_z_offsets)

    num_rings = len(work_rings)
    n = len(work_rings[0])
    ring_verts: List[List[bmesh.types.BMVert]] = []
    for r_idx in range(num_rings):
        r_pts = work_rings[r_idx]
        zb = work_zs[r_idx]
        offs = work_offsets[r_idx]
        vs: List[bmesh.types.BMVert] = []
        for i in range(n):
            x, y = r_pts[i]
            z = zb + (offs[i] if offs is not None else 0.0)
            vs.append(bm.verts.new((x, y, z)))
        ring_verts.append(vs)

    faces: List[bmesh.types.BMFace] = []
    for r_idx in range(num_rings - 1):
        bot = ring_verts[r_idx]
        top = ring_verts[r_idx + 1]
        for i in range(n):
            j = (i + 1) % n
            if (i + r_idx + flip_bias) % 2 == 0:
                t_list = ((bot[i], bot[j], top[j]), (bot[i], top[j], top[i]))
            else:
                t_list = ((bot[i], bot[j], top[i]), (bot[j], top[j], top[i]))
            for tri in t_list:
                f = bm.faces.new(tri)
                f.material_index = mat_index
                f.smooth = False
                faces.append(f)

    faces.extend(add_cap_tris_ccw(bm, ring_verts[0], facing_up=False, mat_index=mat_index))
    faces.extend(add_cap_tris_ccw(bm, ring_verts[-1], facing_up=True, mat_index=mat_index))

    ensure_shell_outward_normals(bm, faces)
    return faces


def add_rock_slab(
    bm: bmesh.types.BMesh,
    p_mid: Vec2,
    tangent: Vec2,
    out_normal: Vec2,
    z_bot: float,
    z_top: float,
    half_width_bot: float,
    half_width_top: float,
    depth_in: float,
    depth_out_bot: float,
    depth_out_top: float,
    tilt_t: float,
    shoulder_slope_t: float,
    shoulder_slope_n: float,
    front_ridge_bias: float,
    front_ridge_jut: float,
    mat_index: int,
    chamfer_top: bool = False,
) -> List[bmesh.types.BMFace]:
    """
    Chunky, bold stylized low-poly cliff rock block/column oriented along (tangent, out_normal).
    5-vertex asymmetric pentagonal cross-section: flat back anchored inside cliff core, two bold
    chamfered side cheeks, and two broad crisp planar front faces meeting at an offset rib ridge.
    Produces ~22-34 clean non-degenerate tris per slab (zero cylinders/spheres/polar rings).
    """
    tx, ty = tangent
    nx, ny = out_normal
    mx, my = p_mid

    def local_to_xy(u: float, v: float) -> Vec2:
        return (mx + tx * u + nx * v, my + ty * u + ny * v)

    def make_profile(hw: float, d_in: float, d_out: float, u_shift: float, ridge_j: float) -> List[Vec2]:
        u_ridge = u_shift + front_ridge_bias * hw * 0.48
        # Bold 5-sided chiseled slab profile (2 crisp broad front planes + 2 angled side cheeks)
        pts_uv = [
            (u_shift - hw * 0.90, -d_in),            # back-left
            (u_shift - hw * 1.00, d_out * 0.62),     # front-left cheek corner
            (u_ridge,             d_out + ridge_j),  # bold asymmetric vertical rib ridge
            (u_shift + hw * 1.00, d_out * 0.56),     # front-right cheek corner
            (u_shift + hw * 0.90, -d_in),            # back-right
        ]
        return ensure_ccw([local_to_xy(u, v) for u, v in pts_uv])

    h = max(1.5, z_top - z_bot)
    if h >= 30.0:
        t_mid = 0.42
        z_mid = z_bot + h * t_mid
        hw_mid = half_width_bot * 0.66 + half_width_top * 0.34
        dout_mid = depth_out_bot * 0.60 + depth_out_top * 0.40 + 0.65
        rings = [
            make_profile(half_width_bot, depth_in, depth_out_bot, 0.0, front_ridge_jut * 1.25),
            make_profile(hw_mid, depth_in * 0.96, dout_mid, tilt_t * 0.48, front_ridge_jut * 0.95),
            make_profile(half_width_top, depth_in * 0.92, depth_out_top, tilt_t, front_ridge_jut * 0.35),
        ]
        zs = [z_bot, z_mid, z_top]
    else:
        rings = [
            make_profile(half_width_bot, depth_in, depth_out_bot, 0.0, front_ridge_jut * 1.15),
            make_profile(half_width_top, depth_in * 0.92, depth_out_top, tilt_t, front_ridge_jut * 0.35),
        ]
        zs = [z_bot, z_top]

    top_offsets: List[float] = []
    for px, py in rings[-1]:
        du = (px - mx) * tx + (py - my) * ty
        dv = (px - mx) * nx + (py - my) * ny
        dz = du * shoulder_slope_t + max(0.0, dv) * shoulder_slope_n
        dz = max(-(h - 1.2), min(2.0, dz))
        top_offsets.append(dz)

    ch = (min(1.1, half_width_top * 0.16), min(1.0, h * 0.12)) if chamfer_top else (0.0, 0.0)
    return add_tiered_prism_shell(
        bm,
        rings_xy=rings,
        rings_z=zs,
        mat_index=mat_index,
        top_z_offsets=top_offsets,
        top_chamfer=ch,
    )


def add_faceted_boulder(
    bm: bmesh.types.BMesh,
    center: Tuple[float, float, float],
    scale_xyz: Tuple[float, float, float],
    yaw_vec: Vec2,
    rng: random.Random,
    mat_index: int,
    flatten_bottom: bool = True,
    flatten_top: float = 0.0,
    min_z_clamp: float = 0.0,
) -> List[bmesh.types.BMFace]:
    """
    Watertight, manifold chiseled low-poly boulder via convex hull of skewed asymmetric
    polyhedral points (zero spheres/icospheres/cylinders). ~18-24 tris per boulder.
    """
    cx, cy, cz = center
    sx, sy, sz = scale_xyz
    ln = math.hypot(yaw_vec[0], yaw_vec[1])
    ux, uy = (1.0, 0.0) if ln < 1e-6 else (yaw_vec[0] / ln, yaw_vec[1] / ln)
    vx, vy = -uy, ux

    template = [
        # Bottom wide grounded base (4-5 asymmetric corners)
        (-0.90, -0.60, -0.50),
        (0.22, -0.94, -0.50),
        (0.96, -0.28, -0.50),
        (0.62, 0.84, -0.50),
        (-0.74, 0.72, -0.50),
        # Mid angular belt (5 skewed corners)
        (-0.98, -0.28, 0.08),
        (0.08, -0.95, 0.16),
        (0.98, -0.06, 0.02),
        (0.50, 0.90, 0.18),
        (-0.80, 0.58, 0.12),
        # Chiseled flat-topped crown (3-4 corners)
        (-0.46, -0.24, 0.58),
        (0.44, -0.32, 0.52),
        (0.24, 0.46, 0.62),
        (-0.34, 0.36, 0.48),
    ]

    verts: List[bmesh.types.BMVert] = []
    for lx, ly, lz in template:
        jx = lx + rng.uniform(-0.14, 0.14)
        jy = ly + rng.uniform(-0.14, 0.14)
        jz = lz + rng.uniform(-0.08, 0.08)
        if flatten_bottom and lz < -0.4:
            jz = -0.50
        if flatten_top > 0.0 and lz > 0.4:
            jz = 0.52 + (jz - 0.52) * (1.0 - flatten_top)
        wx = cx + (jx * sx) * ux + (jy * sy) * vx
        wy = cy + (jx * sx) * uy + (jy * sy) * vy
        wz = max(min_z_clamp, cz + jz * sz)
        verts.append(bm.verts.new((wx, wy, wz)))

    res = bmesh.ops.convex_hull(bm, input=verts, use_existing_faces=False)
    for elem in res.get("geom_unused", []) + res.get("geom_interior", []):
        if isinstance(elem, bmesh.types.BMVert) and elem.is_valid:
            bm.verts.remove(elem)

    hull_faces = [g for g in res.get("geom", []) if isinstance(g, bmesh.types.BMFace) and g.is_valid]
    tri_res = bmesh.ops.triangulate(bm, faces=hull_faces, quad_method="BEAUTY", ngon_method="EAR_CLIP")
    final_faces = [f for f in tri_res.get("faces", []) if f.is_valid]
    for f in final_faces:
        f.material_index = mat_index
        f.smooth = False
    ensure_shell_outward_normals(bm, final_faces)
    return final_faces


def add_beveled_grass_plate(
    bm: bmesh.types.BMesh,
    cliff_top_poly: Sequence[Vec2],
    z_cliff_top: float,
    thickness: float = 1.32,
    overhang: float = 0.50,
    bevel_width: float = 0.45,
    mat_index: int = 0,
    sink_into_cliff: float = 0.20,
) -> List[bmesh.types.BMFace]:
    """
    Build a flush, strictly closed, all-triangle manifold low-poly turf plate sitting on top
    of a cliff terrace:
      - `thickness`: 1.1 to 1.4 units vertical height.
      - `overhang`: 0.5 unit outward lip overhang past cliff wall top below.
      - Crisp 1-segment beveled outer edge (`width = 0.45`, `segments = 1`, built explicitly
        as an inset top chamfer ring with exact ear-clipped concave top/bottom caps so zero
        concave bridge faces and zero degenerate micro-faces can ever occur!).
      - Embedded `sink_into_cliff` into the terrace core top so there are zero floating gaps.
    """
    ccw = ensure_ccw(cliff_top_poly)
    outer_ring = offset_polygon_ccw(ccw, overhang, max_miter=1.35)
    z_bot = z_cliff_top - sink_into_cliff
    z_top = z_bot + thickness
    # 1-segment crisp 45-degree bevel of width 0.45 around outer top rim
    return add_tiered_prism_shell(
        bm,
        rings_xy=[outer_ring, outer_ring],
        rings_z=[z_bot, z_top],
        mat_index=mat_index,
        top_chamfer=(bevel_width, bevel_width),
    )


def populate_cliff_wall_slabs(
    bm: bmesh.types.BMesh,
    top_poly: Sequence[Vec2],
    z_bot: float,
    z_top: float,
    rng: random.Random,
    *,
    flare_out: float,
    slab_depth_in: float,
    target_slab_width: float,
    buttress_chance: float = 0.62,
    buttress_min_frac: float = 0.28,
    buttress_max_frac: float = 0.58,
    dark_ratio: float = 0.27,
    chamfer_buttress: bool = True,
    skip_edge_fn=None,
    z_bot_fn=None,
) -> None:
    """
    Clad every exterior polygon segment with BOLD, chunky, slightly tilted outward-flaring
    angular rock blocks/columns and leaning diagonal-shouldered base buttresses.
    Slab tops stay tucked at `<= 0.0` relative to `top_poly` so the grass cap's +0.50 overhang
    ALWAYS casts a crisp visible lip over the rock faces below!
    """
    ccw = ensure_ccw(top_poly)
    n = len(ccw)
    slab_counter = 0

    for i in range(n):
        p0 = ccw[i]
        p1 = ccw[(i + 1) % n]
        mid_x = 0.5 * (p0[0] + p1[0])
        mid_y = 0.5 * (p0[1] + p1[1])
        if skip_edge_fn is not None and skip_edge_fn(p0, p1, (mid_x, mid_y)):
            continue

        dx = p1[0] - p0[0]
        dy = p1[1] - p0[1]
        seg_len = math.hypot(dx, dy)
        if seg_len < 4.0:
            continue
        tx, ty = dx / seg_len, dy / seg_len
        nx, ny = edge_outward_normal_ccw(p0, p1)

        count = max(1, int(round(seg_len / target_slab_width)))
        weights = [rng.uniform(0.75, 1.30) for _ in range(count)]
        w_sum = sum(weights)
        t_cursor = 0.0

        for k in range(count):
            frac = weights[k] / w_sum
            t_mid = t_cursor + 0.5 * frac
            sub_len = seg_len * frac
            t_cursor += frac

            sx = p0[0] + dx * t_mid
            sy = p0[1] + dy * t_mid
            local_z_bot = z_bot_fn(sx, sy) if z_bot_fn is not None else z_bot
            h_total = z_top - local_z_bot
            if h_total < 3.0:
                continue

            # ~27% recessed darker tan rock slabs so vertical facets pop cleanly
            is_recessed = (slab_counter % 4 == 1)
            mat_idx = 1 if (is_recessed or rng.random() < max(0.0, dark_ratio - 0.22)) else 0
            slab_counter += 1

            hw_top = sub_len * rng.uniform(0.47, 0.55)
            hw_bot = hw_top * rng.uniform(1.14, 1.32)

            # Tucked cleanly UNDER the grass cap's +0.50 overhang lip at z_top!
            ridge_jut = rng.uniform(0.6, 1.8) if not is_recessed else rng.uniform(0.15, 0.6)
            d_out_top = (-0.95 if is_recessed else -0.30) - ridge_jut * 0.25
            d_out_bot = flare_out * rng.uniform(0.84, 1.18) + (0.0 if is_recessed else rng.uniform(1.2, 3.4))

            slab_z_top = z_top - rng.uniform(0.06, 0.22)
            add_rock_slab(
                bm,
                p_mid=(sx, sy),
                tangent=(tx, ty),
                out_normal=(nx, ny),
                z_bot=local_z_bot,
                z_top=slab_z_top,
                half_width_bot=hw_bot,
                half_width_top=hw_top,
                depth_in=slab_depth_in,
                depth_out_bot=d_out_bot,
                depth_out_top=d_out_top,
                tilt_t=rng.uniform(-1.8, 1.8),
                shoulder_slope_t=rng.uniform(-0.02, 0.02),
                shoulder_slope_n=-0.06,
                front_ridge_bias=rng.uniform(-0.62, 0.62),
                front_ridge_jut=ridge_jut,
                mat_index=mat_idx,
                chamfer_top=False,
            )

            # Leaning diagonal-shouldered chunky lower buttress rock block (grounds the island base!)
            if h_total >= 13.0 and rng.random() < buttress_chance:
                b_frac = rng.uniform(buttress_min_frac, buttress_max_frac)
                b_z_top = local_z_bot + h_total * b_frac
                b_shift = rng.uniform(-sub_len * 0.20, sub_len * 0.20)
                bx = sx + tx * b_shift + nx * (flare_out * 0.36)
                by = sy + ty * b_shift + ny * (flare_out * 0.36)
                b_hw_top = sub_len * rng.uniform(0.38, 0.54)
                b_hw_bot = b_hw_top * rng.uniform(1.18, 1.38)
                b_mat = 1 if rng.random() < (dark_ratio * 0.78) else 0
                add_rock_slab(
                    bm,
                    p_mid=(bx, by),
                    tangent=(tx, ty),
                    out_normal=(nx, ny),
                    z_bot=local_z_bot,
                    z_top=b_z_top,
                    half_width_bot=b_hw_bot,
                    half_width_top=b_hw_top,
                    depth_in=slab_depth_in * 0.90,
                    depth_out_bot=flare_out * rng.uniform(0.75, 1.15) + rng.uniform(3.2, 7.2),
                    depth_out_top=flare_out * rng.uniform(0.18, 0.42) + rng.uniform(1.0, 2.8),
                    tilt_t=rng.uniform(-2.2, 2.2),
                    shoulder_slope_t=rng.uniform(-0.32, 0.32),
                    shoulder_slope_n=rng.uniform(-0.62, -0.26),
                    front_ridge_bias=rng.uniform(-0.58, 0.58),
                    front_ridge_jut=rng.uniform(1.4, 3.0),
                    mat_index=b_mat,
                    chamfer_top=chamfer_buttress,
                )


# ---------------------------------------------------------------------------
# Hand-Authored Angular, Asymmetric Island Contours (NO oval/polar rings!)
#   Front cove opens toward -Y (down to Y = -155)
#   Left side = -X (long sweeping peninsula down to Y = -132, hook around (-58, -124))
#   Right side = +X (two shorter stepped terraces Z=17 & Z=33, ending around Y = -85)
#   Offset rear mountain = (-22, +78), summit Z = 98, deep U-notch X = -32..-12 back to Y = +89
# ---------------------------------------------------------------------------

# 1. Offset Rear Mountain Summit (Z = 98.0) — BOLD angular blocky horseshoe (zero smooth oval!)
SUMMIT_HORSESHOE_POLY: List[Vec2] = ensure_ccw([
    # Start right lip of U-notch facing -Y, wrap CCW around crisp faceted mountain crest
    (-11.5, 34.0),
    (12.5, 31.5),
    (34.0, 41.0),
    (44.0, 64.0),
    (36.5, 91.0),
    (28.0, 117.0),
    (4.0, 132.0),
    (-24.0, 139.0),
    (-54.0, 132.0),
    (-75.0, 114.0),
    (-86.0, 86.0),
    (-80.0, 58.0),
    (-67.0, 40.0),
    (-48.0, 33.5),
    (-32.5, 35.0),
    # Deep rounded U-shaped waterfall notch carved back to Y = +90 (X = -32..-12, floor Z = 85)
    (-32.2, 51.0),
    (-33.4, 68.5),
    (-32.6, 81.5),
    (-28.4, 89.0),
    (-22.0, 91.5),
    (-15.4, 88.6),
    (-11.4, 80.5),
    (-10.8, 67.5),
    (-11.6, 50.5),
])

# Solid lower core beneath the U-notch floor (Z = 0..80.5 so zero coplanar overlap with Z=83..86.4 steps!)
SUMMIT_SOLID_POLY: List[Vec2] = ensure_ccw([
    (-11.5, 34.0),
    (12.5, 31.5),
    (34.0, 41.0),
    (44.0, 64.0),
    (36.5, 91.0),
    (28.0, 117.0),
    (4.0, 132.0),
    (-24.0, 139.0),
    (-54.0, 132.0),
    (-75.0, 114.0),
    (-86.0, 86.0),
    (-80.0, 58.0),
    (-67.0, 40.0),
    (-48.0, 33.5),
    (-32.5, 35.0),
])

# 2. Secondary Stepped Rocky Shoulder on Back-Right (Z = 62.0) — crisp angular block jutting right/rear-right
BACK_RIGHT_SHOULDER_POLY: List[Vec2] = ensure_ccw([
    (14.0, 36.0),
    (44.0, 30.0),
    (68.0, 42.0),
    (81.0, 69.0),
    (73.0, 102.0),
    (52.0, 126.0),
    (24.0, 135.0),
    (6.0, 120.0),
    (24.0, 94.0),
    (28.0, 60.0),
])

# 3. Bold Projecting Rear Corner Buttress (Z = 48.0, iconic square-ish rear shelf in Bottom-Right panel!)
#    Offset asymmetrically toward rear-right/center so rear-left mountain wall drops steeply!
REAR_BUTTRESS_POLY: List[Vec2] = ensure_ccw([
    (-26.0, 124.0),
    (16.0, 118.0),
    (46.0, 128.0),
    (52.0, 154.0),
    (26.0, 171.0),
    (-14.0, 172.0),
    (-34.0, 152.0),
])

# 4. Left-Mid Mountain Terrace (Z = 36.0) — bold broad asymmetric terrace wrapping left flank (-X)
#    (Single crisp tier between summit 98 and sweeping peninsula 16 — no onion-ring cake layers!)
LEFT_MID_TERRACE_POLY: List[Vec2] = ensure_ccw([
    (-31.0, 16.0),
    (-31.0, 46.0),
    (-64.0, 98.0),
    (-62.0, 128.0),
    (-90.0, 134.0),
    (-114.0, 114.0),
    (-127.0, 82.0),
    (-129.0, 44.0),
    (-116.0, 19.0),
    (-92.0, 8.0),
    (-60.0, 6.0),
])

# 5. Sweeping Left Peninsula (Z = 16.0) — long bold arm extending to Y = -132, hooked tip around (-58, -124)
LEFT_PENINSULA_POLY: List[Vec2] = ensure_ccw([
    # Inner cove-facing edge wrapping around west side of sandy bay
    (-30.0, 2.0),
    (-52.0, 5.0),
    (-76.0, -4.0),
    (-94.0, -21.0),
    (-100.0, -48.0),
    (-96.0, -78.0),
    (-82.0, -99.0),
    (-64.0, -110.0),
    (-56.0, -116.0),
    # Hooked rocky nose reaching Y = -132
    (-61.0, -126.0),
    (-76.0, -132.0),
    (-102.0, -131.5),
    (-124.0, -118.0),
    # Bold angular sweeping outer west wall (-X)
    (-140.0, -92.0),
    (-147.0, -56.0),
    (-146.0, -18.0),
    (-138.0, 20.0),
    (-122.0, 48.0),
    (-98.0, 38.0),
    (-68.0, 22.0),
    (-33.0, 18.0),
])

# 6. Mid-Right Terrace (Z = 33.0) — crisp angular upper stepped terrace on +X
MID_RIGHT_TERRACE_POLY: List[Vec2] = ensure_ccw([
    (-4.0, 12.0),
    (28.0, 4.0),
    (64.0, -7.0),
    (102.0, -14.0),
    (128.0, -4.0),
    (138.0, 22.0),
    (132.0, 58.0),
    (116.0, 96.0),
    (88.0, 120.0),
    (54.0, 126.0),
    (42.0, 102.0),
    (52.0, 64.0),
    (32.0, 38.0),
    (-4.0, 34.0),
])

# 7. Front-Right Terrace (Z = 17.0) — distinctly shorter in -Y (ending at Y = -85!)
FRONT_RIGHT_TERRACE_POLY: List[Vec2] = ensure_ccw([
    # Inner cove-facing curve (deeply concave — handled safely by ear-clipping!)
    (-2.0, 2.0),
    (26.0, -1.0),
    (54.0, -9.0),
    (74.0, -24.0),
    (86.0, -43.0),
    (84.0, -61.0),
    (70.0, -71.0),
    (58.0, -74.0),
    # Hooked shorter right nose ending right at Y = -85
    (60.0, -82.0),
    (78.0, -85.0),
    (104.0, -83.0),
    (124.0, -68.0),
    (136.0, -44.0),
    (134.0, -16.0),
    (118.0, 2.0),
    (82.0, 6.0),
    (38.0, 14.0),
    (-2.0, 12.0),
])

# 8. Sandy Cove Base Footprint (~305 wide X by ~342 deep Y, opening toward -Y down to Y = -155)
#    Tucked cleanly INSIDE the outer flared cliff bases around the sides & rear so zero sand ring
#    pokes awkwardly out behind the rear or outer rock walls!
SAND_OUTER_POLY: List[Vec2] = ensure_ccw([
    # Broad, gently flattened asymmetric crescent front mouth (Y down to -155, matches reference Top-Left!)
    (-116.0, -141.0),
    (-88.0, -150.5),
    (-50.0, -153.8),
    (-8.0, -155.0),
    (36.0, -154.2),
    (82.0, -149.8),
    (116.0, -136.0),
    (138.0, -111.0),
    (148.0, -80.0),
    # Right side tucked cleanly behind flared right cliff base (max X ≈ +152)
    (152.0, -44.0),
    (142.0, -4.0),
    (138.0, 44.0),
    (114.0, 92.0),
    (80.0, 124.0),
    (44.0, 168.0),
    # Rear curve tucked cleanly inside flared rear buttress base (max Y ≈ +186 -> depth 341)
    (10.0, 186.0),
    (-30.0, 178.0),
    (-68.0, 144.0),
    (-106.0, 118.0),
    # Left side tucked cleanly inside flared sweeping left peninsula cliff wall (min X ≈ -153)
    (-130.0, 74.0),
    (-138.0, 22.0),
    (-153.0, -34.0),
    (-149.0, -82.0),
    (-134.0, -121.0),
])

# Raised inner beach shelf berm contour (explicit closed manifold beveled sand terrace hugging
# the inner curved cove wall at Z ≈ 2.95..3.55, stepping cleanly down to lower cove floor Z ≈ 0.6..1.8!)
INNER_BEACH_SHELF_POLY: List[Vec2] = ensure_ccw([
    # Outer edge buried cleanly underneath the inner cliff toes (around left -> back -> right)
    (-76.0, -134.0),
    (-116.0, -106.0),
    (-124.0, -56.0),
    (-118.0, -10.0),
    (-78.0, 16.0),
    (-18.0, 14.0),
    (48.0, 10.0),
    (102.0, -16.0),
    (106.0, -64.0),
    (74.0, -86.0),
    # Inner visible S-curved berm crest stepping cleanly down onto the lower cove floor!
    (44.0, -76.0),
    (47.0, -64.0),
    (56.0, -52.0),
    (56.5, -39.0),
    (45.0, -28.0),
    (25.0, -21.5),
    (3.0, -21.0),
    # Recess cove bay right in front of waterfall splash stones
    (-15.5, -16.5),
    (-33.5, -21.5),
    # Left inner S-curve berm crest hugging the sweeping left peninsula
    (-54.0, -24.5),
    (-69.0, -36.5),
    (-74.0, -54.0),
    (-71.0, -74.0),
    (-60.0, -93.0),
    (-46.5, -109.0),
    (-41.0, -123.0),
    (-52.0, -133.0),
])


# ---------------------------------------------------------------------------
# Step 2.1 — Build GEO-Terrain_SandyCove
# ---------------------------------------------------------------------------

def sand_height_at(x: float, y: float) -> float:
    """
    Smooth asymmetric elevation for the open lower sandy cove floor (Z ≈ 0.58 to 1.78).
    """
    t_bay = max(0.0, min(1.0, (y - (-155.0)) / 145.0))
    base_floor = 0.68 + 0.96 * t_bay + 0.09 * ((x + 16.0) / 145.0)
    ripple = 0.06 * math.sin(0.038 * x + 0.025 * y) + 0.04 * math.cos(0.027 * x - 0.044 * y)
    return max(0.55, min(1.78, base_floor + ripple))


def build_sandy_cove(mat_sand: bpy.types.Material, rng: random.Random) -> bpy.types.Object:
    bm = bmesh.new()

    def poly_x_span_at_y(y_val: float, poly: Sequence[Vec2]) -> Optional[Tuple[float, float]]:
        inter: List[float] = []
        n = len(poly)
        for i in range(n):
            x0, y0 = poly[i]
            x1, y1 = poly[(i + 1) % n]
            if (y0 <= y_val < y1) or (y1 <= y_val < y0):
                t = (y_val - y0) / (y1 - y0)
                inter.append(x0 + t * (x1 - x0))
        if len(inter) < 2:
            return None
        return (min(inter), max(inter))

    # --- Shell 1: Broad asymmetric crescent bay floor slab (Z = 0.0 -> 0.58..1.78) ---
    y_samples = [
        -154.5, -145.0, -132.0, -116.0, -98.0, -80.0, -62.0, -44.0,
        -26.0, -8.0, 14.0, 44.0, 82.0, 120.0, 154.0, 176.0, 185.6,
    ]
    cols = 17
    num_rows = len(y_samples)

    rows_top: List[List[bmesh.types.BMVert]] = []
    rows_bot: List[List[bmesh.types.BMVert]] = []

    for r, yv in enumerate(y_samples):
        span = poly_x_span_at_y(yv, SAND_OUTER_POLY)
        if span is None:
            span = (-38.0, 44.0) if yv < 0 else (-22.0, 20.0)
        x_min, x_max = span
        if x_max - x_min < 28.0:
            xm = 0.5 * (x_min + x_max)
            x_min, x_max = xm - 16.0, xm + 16.0

        top_r: List[bmesh.types.BMVert] = []
        bot_r: List[bmesh.types.BMVert] = []
        for c in range(cols):
            u = c / (cols - 1)
            xv = x_min + u * (x_max - x_min)
            yy = yv
            # Gentle curved arch on extreme front/back edges so NO perimeter verts are collinear!
            if r == 0:
                arch = (u - 0.5) * 2.0
                yy = -155.0 + 4.8 * (arch * arch)
            elif r == num_rows - 1:
                arch = (u - 0.5) * 2.0
                yy = 186.0 - 3.6 * (arch * arch)
            elif 0 < c < cols - 1:
                xv += rng.uniform(-2.6, 2.6)
                yy += rng.uniform(-2.2, 2.2)

            zv = sand_height_at(xv, yy)
            if r == 0:
                zv = 0.62
            top_r.append(bm.verts.new((xv, yy, zv)))
            bot_r.append(bm.verts.new((xv, yy, 0.0)))
        rows_top.append(top_r)
        rows_bot.append(bot_r)

    floor_faces: List[bmesh.types.BMFace] = []
    for r in range(num_rows - 1):
        for c in range(cols - 1):
            v00 = rows_top[r][c]
            v10 = rows_top[r][c + 1]
            v11 = rows_top[r + 1][c + 1]
            v01 = rows_top[r + 1][c]
            if (r + c) % 2 == 0:
                t_pair = ((v00, v10, v11), (v00, v11, v01))
            else:
                t_pair = ((v00, v10, v01), (v10, v11, v01))
            for tri in t_pair:
                f = bm.faces.new(tri)
                f.smooth = False
                f.material_index = 0
                floor_faces.append(f)

    # Outer perimeter skirt (CCW)
    perim_top: List[bmesh.types.BMVert] = []
    perim_bot: List[bmesh.types.BMVert] = []
    for c in range(cols - 1):
        perim_top.append(rows_top[0][c])
        perim_bot.append(rows_bot[0][c])
    for r in range(num_rows - 1):
        perim_top.append(rows_top[r][cols - 1])
        perim_bot.append(rows_bot[r][cols - 1])
    for c in range(cols - 1, 0, -1):
        perim_top.append(rows_top[num_rows - 1][c])
        perim_bot.append(rows_bot[num_rows - 1][c])
    for r in range(num_rows - 1, 0, -1):
        perim_top.append(rows_top[r][0])
        perim_bot.append(rows_bot[r][0])

    used_bot = set(perim_bot)
    for r in range(num_rows):
        for c in range(cols):
            if rows_bot[r][c] not in used_bot:
                bm.verts.remove(rows_bot[r][c])

    pn = len(perim_top)
    for i in range(pn):
        j = (i + 1) % pn
        for tri in ((perim_bot[i], perim_bot[j], perim_top[j]), (perim_bot[i], perim_top[j], perim_top[i])):
            f = bm.faces.new(tri)
            f.smooth = False
            f.material_index = 0
            floor_faces.append(f)

    # Strictly watertight bottom cap via single interior hub vertex? Wait: SAND_OUTER_POLY is convex-ish,
    # and bmesh.ops.triangulate with EAR_CLIP keeps EVERY perimeter edge guaranteed manifold (nm=0, bnd=0)!
    f_bot = bm.faces.new(list(reversed(perim_bot)))
    f_bot.smooth = False
    f_bot.material_index = 0
    tri_bot = bmesh.ops.triangulate(bm, faces=[f_bot], quad_method="BEAUTY", ngon_method="EAR_CLIP")
    for f in tri_bot.get("faces", []):
        if f.is_valid:
            f.smooth = False
            f.material_index = 0
            floor_faces.append(f)
    ensure_shell_outward_normals(bm, floor_faces)

    # --- Shell 2: Crisp beveled raised inner beach shelf (Z ≈ 2.85 to 3.55) hugging inner cove walls! ---
    # Closed manifold prism embedded at Z = 0.65 beneath lower cove floor, flaring outward 4.8 units
    # along a crisp stylized low-poly sandy berm slope so light & shadow trace the exact S-curve from Top-Left!
    shelf_crest = ensure_ccw(INNER_BEACH_SHELF_POLY)
    shelf_foot = offset_polygon_ccw(shelf_crest, 5.2, max_miter=1.28)
    shelf_mid = offset_polygon_ccw(shelf_crest, 2.2, max_miter=1.28)
    top_z_offs: List[float] = []
    for sx, sy in shelf_crest:
        # Gently slope from 2.95 near cove mouth up to 3.52 hugging inner cliffs, dipping gently at waterfall outlet
        t_in = max(0.0, min(1.0, (sy + 128.0) / 138.0))
        dz = 0.42 * t_in + 0.08 * math.sin(0.045 * sx + 0.03 * sy)
        # Dip gently right at waterfall splash outlet around (-16, -15)
        dw = math.hypot((sx + 16.0) / 18.0, (sy + 15.0) / 14.0)
        if dw < 1.0:
            dz -= (1.0 - dw) * 0.42
        top_z_offs.append(dz)

    add_tiered_prism_shell(
        bm,
        rings_xy=[shelf_foot, shelf_mid, shelf_crest],
        rings_z=[0.65, 2.55, 3.08],
        mat_index=0,
        top_z_offsets=top_z_offs,
    )

    mesh = bpy.data.meshes.new("GEO-Terrain_SandyCove")
    bm.to_mesh(mesh)
    bm.free()
    for p in mesh.polygons:
        p.use_smooth = False

    obj = bpy.data.objects.new("GEO-Terrain_SandyCove", mesh)
    obj.data.materials.append(mat_sand)
    obj.location = (0.0, 0.0, 0.0)
    obj.rotation_euler = (0.0, 0.0, 0.0)
    obj.scale = (1.0, 1.0, 1.0)
    return obj


# ---------------------------------------------------------------------------
# Step 2.2 — Build GEO-Terrain_Cliffs
# ---------------------------------------------------------------------------

def build_waterfall_chute(bm: bmesh.types.BMesh, rng: random.Random) -> None:
    """
    Deep rounded summit U-notch floor (X = -32..-12, back to Y = +91, floor Z ≈ 85)
    and two-tier carved waterfall rock chute across the mid catch ledge (Z = 46) down to Y ≈ -8.
    """
    # --- A. Sunken U-Notch rocky floor steps (Z = 83.2..86.5, strictly above SUMMIT_SOLID_POLY top 80.5!) ---
    u_floor_steps = [
        (93.8, 75.5, -35.0, -9.8, 86.5, 1),
        (76.8, 57.5, -35.0, -9.8, 85.4, 0),
        (58.8, 41.5, -34.6, -10.2, 84.4, 1),
        (42.8, 32.5, -33.6, -10.8, 83.2, 0),
    ]
    for yb, yf, xl, xr, zt, mi in u_floor_steps:
        p_top = ensure_ccw([(xl, yf), (xr, yf), (xr, yb), (xl, yb)])
        p_bot = offset_polygon_ccw(p_top, 1.4)
        add_tiered_prism_shell(bm, [p_bot, p_top], [zt - 8.5, zt], mat_index=mi, top_chamfer=(0.45, 0.35))

    # Carved inner vertical walls of the U-notch (Z = 82.0..97.8, matching updated horseshoe profile)
    notch_left = [(-32.4, 35.5), (-32.2, 51.0), (-33.4, 68.5), (-32.6, 81.5), (-28.4, 89.0)]
    for i in range(len(notch_left) - 1):
        p0, p1 = notch_left[i], notch_left[i + 1]
        dx, dy = p1[0] - p0[0], p1[1] - p0[1]
        ln = math.hypot(dx, dy)
        tx, ty = dx / ln, dy / ln
        nx, ny = dy / ln, -dx / ln  # inward (+X) into notch
        add_rock_slab(
            bm,
            p_mid=(0.5 * (p0[0] + p1[0]), 0.5 * (p0[1] + p1[1])),
            tangent=(tx, ty),
            out_normal=(nx, ny),
            z_bot=82.5,
            z_top=97.7,
            half_width_bot=ln * 0.55,
            half_width_top=ln * 0.49,
            depth_in=4.5,
            depth_out_bot=2.2,
            depth_out_top=-0.25,
            tilt_t=rng.uniform(-0.4, 0.4),
            shoulder_slope_t=0.0,
            shoulder_slope_n=-0.05,
            front_ridge_bias=rng.uniform(-0.35, 0.35),
            front_ridge_jut=0.6,
            mat_index=1 if i % 2 == 0 else 0,
        )

    notch_right = [(-15.4, 88.6), (-11.4, 80.5), (-10.8, 67.5), (-11.6, 50.5), (-11.5, 35.5)]
    for i in range(len(notch_right) - 1):
        p0, p1 = notch_right[i], notch_right[i + 1]
        dx, dy = p1[0] - p0[0], p1[1] - p0[1]
        ln = math.hypot(dx, dy)
        tx, ty = dx / ln, dy / ln
        nx, ny = dy / ln, -dx / ln  # inward (-X) into notch
        add_rock_slab(
            bm,
            p_mid=(0.5 * (p0[0] + p1[0]), 0.5 * (p0[1] + p1[1])),
            tangent=(tx, ty),
            out_normal=(nx, ny),
            z_bot=82.5,
            z_top=97.7,
            half_width_bot=ln * 0.55,
            half_width_top=ln * 0.49,
            depth_in=4.5,
            depth_out_bot=2.2,
            depth_out_top=-0.25,
            tilt_t=rng.uniform(-0.4, 0.4),
            shoulder_slope_t=0.0,
            shoulder_slope_n=-0.05,
            front_ridge_bias=rng.uniform(-0.35, 0.35),
            front_ridge_jut=0.6,
            mat_index=1 if i % 2 == 1 else 0,
        )

    # Rounded rear headwall of U-notch
    add_rock_slab(
        bm,
        p_mid=(-21.8, 91.6),
        tangent=(-1.0, 0.0),
        out_normal=(0.0, -1.0),
        z_bot=83.0,
        z_top=97.7,
        half_width_bot=7.4,
        half_width_top=6.4,
        depth_in=5.0,
        depth_out_bot=2.8,
        depth_out_top=-0.2,
        tilt_t=0.25,
        shoulder_slope_t=0.0,
        shoulder_slope_n=-0.06,
        front_ridge_bias=0.12,
        front_ridge_jut=0.7,
        mat_index=1,
    )

    # Small capstone pebble sitting beside rear curve of U-notch (subtle nod to reference Bottom-Right)
    add_faceted_boulder(bm, (-20.5, 99.8, 99.6), (5.0, 4.0, 2.8), (0.9, 0.3), rng, mat_index=0, flatten_top=0.35)

    # --- B. Upper Waterfall Cascade (Tier 1: Z = 83 down to Z = 46 mid catch ledge) ---
    upper_steps = [
        (-21.9, 30.8, 40.5, 9.6, 78.0, 64.0, 1),
        (-21.5, 27.8, 38.0, 10.0, 70.6, 56.0, 0),
        (-21.1, 25.0, 35.8, 10.4, 62.6, 48.0, 1),
        (-20.6, 22.2, 33.8, 10.8, 54.4, 41.0, 0),
        (-20.2, 19.6, 32.0, 11.4, 48.6, 36.0, 1),
    ]
    for xc, yf, yb, hw, zt, zb, mi in upper_steps:
        skew = rng.uniform(-0.9, 0.9)
        p_top = ensure_ccw([
            (xc - hw, yf + skew),
            (xc + hw, yf - skew * 0.6),
            (xc + hw * 1.04, yb),
            (xc - hw * 1.04, yb),
        ])
        p_bot = offset_polygon_ccw(p_top, 1.5)
        add_tiered_prism_shell(bm, [p_bot, p_top], [zb, zt], mat_index=mi, top_chamfer=(0.55, 0.45))

    # Bold projecting cheek pillars carving the recessed upper waterfall channel
    upper_cheeks = [
        (-35.2, 29.0, 42.0, 96.2, 6.8, 5.2, 0),
        (-36.2, 23.0, 40.0, 74.5, 7.2, 5.4, 1),
        (-7.4, 28.4, 42.0, 96.0, 7.0, 5.4, 0),
        (-5.8, 22.4, 40.0, 71.0, 7.4, 5.6, 1),
    ]
    for px, py, zb, zt, hwb, hwt, mi in upper_cheeks:
        add_rock_slab(
            bm,
            p_mid=(px, py),
            tangent=(1.0, 0.0),
            out_normal=(0.0, -1.0),
            z_bot=zb,
            z_top=zt,
            half_width_bot=hwb,
            half_width_top=hwt,
            depth_in=9.0,
            depth_out_bot=7.5,
            depth_out_top=3.0,
            tilt_t=rng.uniform(-0.7, 0.7),
            shoulder_slope_t=rng.uniform(-0.14, 0.14),
            shoulder_slope_n=-0.26,
            front_ridge_bias=rng.uniform(-0.4, 0.4),
            front_ridge_jut=1.8,
            mat_index=mi,
            chamfer_top=True,
        )

    # --- C. Distinct Mid-Level Rock Catch Ledge (Z = 46.0) ---
    catch_top = ensure_ccw([
        (-37.5, 10.5),
        (-21.5, 7.8),
        (-4.5, 10.2),
        (3.5, 18.5),
        (-1.0, 31.5),
        (-39.0, 32.5),
        (-44.0, 20.5),
    ])
    catch_bot = offset_polygon_ccw(catch_top, 6.8)
    add_tiered_prism_shell(bm, [catch_bot, catch_top], [0.0, 46.0], mat_index=0, top_chamfer=(0.95, 0.75))

    # Recessed dark stone pool slab on top of catch ledge so Tier 1 -> Pool -> Tier 2 reads instantly
    pool_top = ensure_ccw([(-30.5, 11.5), (-9.8, 11.2), (-9.2, 22.5), (-31.2, 22.8)])
    add_tiered_prism_shell(bm, [offset_polygon_ccw(pool_top, 0.8), pool_top], [44.5, 46.25], mat_index=1)

    # Rim guard boulders flanking left & right lips of the Z = 46 catch ledge
    add_faceted_boulder(bm, (-36.5, 14.5, 47.6), (7.2, 6.2, 5.2), (0.85, -0.35), rng, mat_index=0, flatten_top=0.25)
    add_faceted_boulder(bm, (-4.2, 13.8, 47.2), (7.4, 5.8, 4.8), (0.90, 0.30), rng, mat_index=1, flatten_top=0.25)
    add_faceted_boulder(bm, (-40.5, 24.0, 48.6), (6.5, 6.4, 5.6), (0.60, 0.70), rng, mat_index=1)

    # --- D. Lower Waterfall Cascade (Tier 2: Z = 46 down to cove back Y = -8) ---
    lower_steps = [
        (-19.2, 5.5, 14.8, 10.4, 41.2, 26.0, 1),
        (-18.5, 1.8, 11.2, 11.0, 33.8, 18.0, 0),
        (-17.8, -1.8, 7.8, 11.6, 25.4, 10.0, 1),
        (-17.0, -5.2, 4.6, 12.2, 17.2, 3.0, 0),
        (-16.4, -8.4, 1.6, 12.8, 10.0, 0.0, 1),
        (-15.8, -11.4, -1.4, 12.2, 4.8, 0.0, 0),
    ]
    for xc, yf, yb, hw, zt, zb, mi in lower_steps:
        skew = rng.uniform(-1.0, 1.0)
        p_top = ensure_ccw([
            (xc - hw, yf + skew * 0.7),
            (xc + hw, yf - skew),
            (xc + hw * 1.04, yb),
            (xc - hw * 1.04, yb),
        ])
        p_bot = offset_polygon_ccw(p_top, 2.0)
        add_tiered_prism_shell(bm, [p_bot, p_top], [zb, zt], mat_index=mi, top_chamfer=(0.55, 0.45))

    # Central chiseled stone rib slightly splitting lower cascade into 2 dynamic tracks (matches Top-Left!)
    add_rock_slab(
        bm,
        p_mid=(-21.2, 0.4),
        tangent=(1.0, 0.0),
        out_normal=(0.0, -1.0),
        z_bot=3.5,
        z_top=36.0,
        half_width_bot=2.5,
        half_width_top=1.6,
        depth_in=4.5,
        depth_out_bot=6.2,
        depth_out_top=1.6,
        tilt_t=0.45,
        shoulder_slope_t=0.1,
        shoulder_slope_n=-0.45,
        front_ridge_bias=0.22,
        front_ridge_jut=0.85,
        mat_index=0,
        chamfer_top=True,
    )

    # Lower chute side guard walls framing Tier 2 cleanly down to the beach
    lower_cheeks = [
        (-32.5, 6.2, 0.0, 42.5, 6.8, 4.8, 0),
        (-31.5, -0.8, 0.0, 30.0, 7.0, 5.0, 1),
        (-30.0, -7.2, 0.0, 19.0, 6.6, 4.8, 0),
        (-4.6, 5.8, 0.0, 40.8, 7.0, 5.0, 0),
        (-3.2, -1.0, 0.0, 28.8, 7.2, 5.2, 1),
        (-1.8, -7.4, 0.0, 17.8, 6.8, 4.8, 0),
    ]
    for px, py, zb, zt, hwb, hwt, mi in lower_cheeks:
        add_rock_slab(
            bm,
            p_mid=(px, py),
            tangent=(1.0, 0.0),
            out_normal=(0.0, -1.0),
            z_bot=zb,
            z_top=zt,
            half_width_bot=hwb,
            half_width_top=hwt,
            depth_in=8.0,
            depth_out_bot=6.8,
            depth_out_top=2.2,
            tilt_t=rng.uniform(-0.8, 0.8),
            shoulder_slope_t=rng.uniform(-0.18, 0.18),
            shoulder_slope_n=-0.35,
            front_ridge_bias=rng.uniform(-0.4, 0.4),
            front_ridge_jut=1.5,
            mat_index=mi,
            chamfer_top=True,
        )


def build_cliffs(
    mat_tan: bpy.types.Material,
    mat_tan_dark: bpy.types.Material,
    rng: random.Random,
) -> bpy.types.Object:
    bm = bmesh.new()

    def add_core(
        poly: Sequence[Vec2],
        z_bot: float,
        z_top: float,
        flare_mid: float,
        flare_bot: float,
        mat_idx: int = 0,
    ) -> None:
        p_top = ensure_ccw(poly)
        # Inset top edge slightly so rock slabs + grass cap lip form the clean crisp silhouette
        p_inset = offset_polygon_ccw(p_top, -0.55, max_miter=1.35)
        if z_top - z_bot >= 30.0:
            p_mid = offset_polygon_ccw(p_top, flare_mid, max_miter=1.35)
            p_bot = offset_polygon_ccw(p_top, flare_bot, max_miter=1.35)
            z_mid = z_bot + (z_top - z_bot) * 0.44
            add_tiered_prism_shell(bm, [p_bot, p_mid, p_inset], [z_bot, z_mid, z_top], mat_index=mat_idx)
        else:
            p_bot = offset_polygon_ccw(p_top, flare_bot, max_miter=1.35)
            add_tiered_prism_shell(bm, [p_bot, p_inset], [z_bot, z_top], mat_index=mat_idx)

    # 1. Rear Offset Mountain Core (lower solid core up to Z=80.5 — well below U-notch floor 83.2..86.5!)
    add_core(SUMMIT_SOLID_POLY, z_bot=0.0, z_top=80.5, flare_mid=10.5, flare_bot=22.0, mat_idx=0)
    add_tiered_prism_shell(
        bm,
        rings_xy=[
            offset_polygon_ccw(SUMMIT_HORSESHOE_POLY, 1.2, max_miter=1.30),
            offset_polygon_ccw(SUMMIT_HORSESHOE_POLY, -0.45, max_miter=1.30),
        ],
        rings_z=[79.5, 98.0],
        mat_index=0,
    )

    def skip_summit_notch(p0: Vec2, p1: Vec2, mid: Vec2) -> bool:
        return (-33.5 < mid[0] < -10.5) and (mid[1] < 92.5)

    # WIDE, BOLD angular vertical rock faces on the summit (NOT narrow pleated flutes!)
    populate_cliff_wall_slabs(
        bm,
        SUMMIT_SOLID_POLY,
        z_bot=24.0,
        z_top=97.9,
        rng=rng,
        flare_out=17.5,
        slab_depth_in=9.0,
        target_slab_width=27.5,
        buttress_chance=0.68,
        buttress_min_frac=0.26,
        buttress_max_frac=0.56,
        dark_ratio=0.23,
        skip_edge_fn=skip_summit_notch,
        z_bot_fn=lambda x, y: 31.0 if (y < 64.0 and x < -34.0) else (28.0 if (x > 16.0 and y < 110.0) else 0.0),
    )

    # Iconic bare blocky tan rock outcrop jutting on front-left of summit (seen clearly in Top-Left & Top-Right!)
    outcrop_a = ensure_ccw([(-58.0, 26.5), (-37.0, 27.5), (-36.0, 44.0), (-62.0, 45.0), (-65.0, 34.5)])
    add_tiered_prism_shell(
        bm,
        [offset_polygon_ccw(outcrop_a, 5.5), outcrop_a],
        [33.0, 62.5],
        mat_index=0,
        top_chamfer=(1.4, 1.1),
    )
    outcrop_b = ensure_ccw([(-78.0, 46.0), (-60.0, 42.0), (-58.0, 64.0), (-82.0, 68.0), (-87.0, 56.0)])
    add_tiered_prism_shell(
        bm,
        [offset_polygon_ccw(outcrop_b, 4.8), outcrop_b],
        [34.0, 55.0],
        mat_index=1,
        top_chamfer=(1.3, 1.0),
    )

    # 2. Secondary Stepped Rocky Shoulder on Back-Right (Z = 62.0)
    add_core(BACK_RIGHT_SHOULDER_POLY, z_bot=0.0, z_top=62.0, flare_mid=7.0, flare_bot=15.0, mat_idx=0)
    populate_cliff_wall_slabs(
        bm,
        BACK_RIGHT_SHOULDER_POLY,
        z_bot=28.0,
        z_top=61.9,
        rng=rng,
        flare_out=12.0,
        slab_depth_in=7.5,
        target_slab_width=25.0,
        buttress_chance=0.58,
        dark_ratio=0.28,
        skip_edge_fn=lambda p0, p1, mid: point_in_polygon_2d(mid[0], mid[1], SUMMIT_SOLID_POLY),
        z_bot_fn=lambda x, y: 0.0 if y > 106.0 else 28.0,
    )

    # 3. Bold Projecting Rear Corner Buttress (Z = 48.0 — asymmetric rear silhouette from Bottom-Right!)
    add_core(REAR_BUTTRESS_POLY, z_bot=0.0, z_top=48.0, flare_mid=9.0, flare_bot=20.0, mat_idx=0)
    populate_cliff_wall_slabs(
        bm,
        REAR_BUTTRESS_POLY,
        z_bot=0.0,
        z_top=47.9,
        rng=rng,
        flare_out=17.0,
        slab_depth_in=7.5,
        target_slab_width=24.0,
        buttress_chance=0.72,
        dark_ratio=0.24,
        skip_edge_fn=lambda p0, p1, mid: mid[1] < 132.0,
    )

    # 4. Left-Mid Mountain Terrace (Z = 36.0)
    add_core(LEFT_MID_TERRACE_POLY, z_bot=0.0, z_top=36.0, flare_mid=7.0, flare_bot=16.5, mat_idx=0)
    populate_cliff_wall_slabs(
        bm,
        LEFT_MID_TERRACE_POLY,
        z_bot=0.0,
        z_top=35.9,
        rng=rng,
        flare_out=14.0,
        slab_depth_in=7.5,
        target_slab_width=22.5,
        buttress_chance=0.70,
        dark_ratio=0.23,
        skip_edge_fn=lambda p0, p1, mid: (mid[0] > -65.0 and mid[1] > 40.0) or (mid[0] > -34.0 and mid[1] > 12.0),
        z_bot_fn=lambda x, y: 12.0 if (y < 22.0 and x > -118.0) else 0.0,
    )

    # 5. Sweeping Left Peninsula (Z = 16.0 — extends to Y = -132, hooked tip around (-58, -124))
    add_core(LEFT_PENINSULA_POLY, z_bot=0.0, z_top=16.0, flare_mid=4.2, flare_bot=10.2, mat_idx=0)
    populate_cliff_wall_slabs(
        bm,
        LEFT_PENINSULA_POLY,
        z_bot=0.0,
        z_top=15.9,
        rng=rng,
        flare_out=9.4,
        slab_depth_in=6.5,
        target_slab_width=23.5,
        buttress_chance=0.60,
        buttress_min_frac=0.36,
        buttress_max_frac=0.68,
        dark_ratio=0.23,
        skip_edge_fn=lambda p0, p1, mid: mid[1] > 18.0 and mid[0] > -122.0,
    )

    # 6. Mid-Right Terrace (Z = 33.0)
    add_core(MID_RIGHT_TERRACE_POLY, z_bot=0.0, z_top=33.0, flare_mid=6.5, flare_bot=16.0, mat_idx=0)
    populate_cliff_wall_slabs(
        bm,
        MID_RIGHT_TERRACE_POLY,
        z_bot=0.0,
        z_top=32.9,
        rng=rng,
        flare_out=13.5,
        slab_depth_in=7.5,
        target_slab_width=22.5,
        buttress_chance=0.72,
        dark_ratio=0.23,
        skip_edge_fn=lambda p0, p1, mid: (mid[0] < 48.0 and mid[1] > 30.0) or (mid[0] < -2.0 and mid[1] > 6.0),
        z_bot_fn=lambda x, y: 13.0 if (y < 0.0 and x < 120.0) else 0.0,
    )

    # 7. Front-Right Terrace (Z = 17.0 — shorter in -Y, ending around Y = -85)
    add_core(FRONT_RIGHT_TERRACE_POLY, z_bot=0.0, z_top=17.0, flare_mid=5.0, flare_bot=12.0, mat_idx=0)
    populate_cliff_wall_slabs(
        bm,
        FRONT_RIGHT_TERRACE_POLY,
        z_bot=0.0,
        z_top=16.9,
        rng=rng,
        flare_out=10.5,
        slab_depth_in=6.5,
        target_slab_width=21.5,
        buttress_chance=0.66,
        buttress_min_frac=0.36,
        buttress_max_frac=0.68,
        dark_ratio=0.23,
        skip_edge_fn=lambda p0, p1, mid: mid[1] > 2.0 and mid[0] < 120.0,
    )

    # Extra sculptural relief slabs breaking up wide inner terrace front walls facing the cove
    front_accents = [
        ((-66.0, 6.0), (0.98, 0.16), (0.16, -0.98), 14.0, 35.6, 11.5, 8.8, 0),
        ((-90.0, 10.0), (0.94, -0.34), (-0.34, -0.94), 14.0, 34.8, 10.5, 7.6, 1),
        ((34.0, 3.0), (0.95, -0.30), (-0.30, -0.95), 14.0, 32.6, 11.5, 8.6, 0),
        ((66.0, -7.0), (0.96, -0.26), (-0.26, -0.96), 14.0, 32.4, 10.8, 7.8, 1),
    ]
    for pm, tang, norm, zb, zt, hwb, hwt, mi in front_accents:
        add_rock_slab(
            bm, pm, tang, norm, zb, zt, hwb, hwt,
            depth_in=6.5, depth_out_bot=11.5, depth_out_top=-0.3,
            tilt_t=rng.uniform(-1.2, 1.2), shoulder_slope_t=0.0, shoulder_slope_n=-0.08,
            front_ridge_bias=rng.uniform(-0.5, 0.5), front_ridge_jut=2.2,
            mat_index=mi, chamfer_top=False,
        )

    # 8. Deep U-Notch & Two-Tier Stepped Waterfall Chute
    build_waterfall_chute(bm, rng)

    # 9. Chunky Faceted Boulders (hooked peninsula tip, right nose, waterfall base, cliff toes)
    boulders = [
        # --- Left peninsula hooked rocky tip cluster around (-58, -124) ---
        ((-58.0, -124.0, 5.4), (11.2, 8.8, 10.8), (0.85, -0.45), 0, 0.16),
        ((-46.0, -127.5, 3.8), (8.8, 6.8, 7.6), (0.95, -0.25), 0, 0.24),
        ((-35.5, -129.2, 2.7), (6.4, 5.0, 5.2), (0.75, 0.40), 1, 0.22),
        ((-54.5, -113.5, 4.6), (8.0, 6.5, 8.4), (0.45, 0.85), 1, 0.12),
        ((-66.5, -133.5, 4.0), (9.2, 7.2, 7.6), (0.98, 0.12), 0, 0.18),
        ((-48.5, -134.5, 2.4), (5.6, 4.6, 4.4), (0.60, -0.75), 1, 0.25),
        # --- Right terrace hooked rocky nose cluster around (+58, -80) ---
        ((57.0, -80.0, 5.2), (9.8, 8.0, 10.2), (0.88, 0.38), 0, 0.18),
        ((47.0, -81.8, 3.5), (7.6, 6.0, 6.6), (0.92, -0.22), 1, 0.22),
        ((66.5, -88.2, 3.8), (8.6, 6.6, 7.4), (0.95, 0.15), 0, 0.15),
        ((58.5, -70.0, 4.4), (6.8, 5.6, 7.6), (0.35, -0.92), 1, 0.14),
        # --- Waterfall base flanking boulder clusters (Y = -8 to -24) ---
        ((-35.0, -12.0, 5.8), (9.2, 7.8, 10.6), (0.80, -0.52), 0, 0.20),
        ((-45.0, -7.2, 5.0), (8.8, 7.0, 9.0), (0.96, 0.18), 1, 0.24),
        ((-26.2, -16.2, 3.9), (6.6, 5.4, 7.0), (0.72, 0.64), 0, 0.16),
        ((-1.2, -12.2, 5.6), (9.0, 7.4, 10.0), (0.85, 0.44), 0, 0.22),
        ((9.2, -7.8, 4.6), (8.2, 6.6, 8.4), (0.92, -0.32), 1, 0.18),
        ((-6.8, -16.8, 3.6), (6.2, 5.0, 6.0), (0.65, -0.72), 1, 0.20),
        # --- Small stray splash stones on inner beach shelf (matches Top-Left!) ---
        ((-19.0, -22.8, 2.7), (5.0, 3.8, 3.4), (0.94, 0.24), 0, 0.35),
        ((15.8, -21.5, 2.9), (5.4, 4.0, 3.6), (0.86, -0.42), 0, 0.32),
        ((-31.5, -20.0, 2.6), (4.0, 3.4, 3.0), (0.50, 0.85), 1, 0.30),
        # --- Inner cove foot boulders grounding curved walls into raised beach ---
        ((-93.0, -48.0, 4.2), (7.4, 8.6, 7.4), (0.12, 0.98), 0, 0.16),
        ((-85.0, -83.0, 4.0), (7.0, 7.8, 7.0), (0.55, 0.82), 1, 0.18),
        ((-72.0, -6.5, 4.6), (8.2, 6.4, 7.8), (0.94, -0.28), 0, 0.20),
        ((79.0, -35.0, 4.2), (7.2, 8.2, 7.2), (-0.25, 0.96), 0, 0.18),
        ((48.0, -10.5, 4.4), (7.8, 6.4, 7.4), (0.92, -0.35), 1, 0.16),
        # --- Outer base toe boulders (grounds vertical outer cliff faces at Z = 0) ---
        ((-152.0, -48.0, 5.2), (9.6, 11.4, 10.4), (0.10, 0.99), 0, 0.16),
        ((-146.0, 12.0, 6.2), (10.6, 12.2, 12.4), (0.22, 0.96), 1, 0.18),
        ((-136.0, -108.0, 4.8), (10.0, 8.8, 9.6), (0.68, -0.72), 0, 0.20),
        ((141.0, -48.0, 5.2), (9.4, 10.8, 10.4), (-0.12, 0.98), 0, 0.18),
        ((145.0, 22.0, 6.6), (11.2, 12.6, 13.2), (0.15, 0.98), 0, 0.16),
        ((128.0, 88.0, 7.2), (12.0, 11.2, 14.4), (0.52, -0.84), 1, 0.18),
        ((42.0, 174.0, 6.8), (12.2, 10.4, 13.6), (0.88, 0.42), 0, 0.16),
        ((-54.0, 152.0, 7.6), (13.4, 11.2, 15.2), (0.92, -0.35), 0, 0.16),
        ((-124.0, 112.0, 6.8), (11.8, 10.8, 13.6), (0.64, 0.76), 1, 0.18),
    ]
    for pos, scl, yaw, mi, ftop in boulders:
        add_faceted_boulder(
            bm, pos, scl, yaw, rng, mat_index=mi, flatten_bottom=True, flatten_top=ftop, min_z_clamp=0.0
        )

    mesh = bpy.data.meshes.new("GEO-Terrain_Cliffs")
    bm.to_mesh(mesh)
    bm.free()
    for p in mesh.polygons:
        p.use_smooth = False

    obj = bpy.data.objects.new("GEO-Terrain_Cliffs", mesh)
    obj.data.materials.append(mat_tan)
    obj.data.materials.append(mat_tan_dark)
    obj.location = (0.0, 0.0, 0.0)
    obj.rotation_euler = (0.0, 0.0, 0.0)
    obj.scale = (1.0, 1.0, 1.0)
    return obj


# ---------------------------------------------------------------------------
# Step 2.3 — Build GEO-Terrain_GrassCaps (Flush overhanging 1-seg beveled turf plates)
# ---------------------------------------------------------------------------

def build_grass_caps(mat_grass: bpy.types.Material) -> bpy.types.Object:
    bm = bmesh.new()

    # 7 distinct flat lime-green turf plates (thickness 1.25–1.40, overhang 0.50, 1-seg bevel width 0.45)
    plates = [
        (SUMMIT_HORSESHOE_POLY,    98.0, 1.40, 0.50, 0.45),
        (BACK_RIGHT_SHOULDER_POLY, 62.0, 1.30, 0.50, 0.45),
        (REAR_BUTTRESS_POLY,       48.0, 1.25, 0.50, 0.45),
        (LEFT_MID_TERRACE_POLY,    36.0, 1.35, 0.50, 0.45),
        (MID_RIGHT_TERRACE_POLY,   33.0, 1.35, 0.50, 0.45),
        (FRONT_RIGHT_TERRACE_POLY, 17.0, 1.40, 0.50, 0.45),
        (LEFT_PENINSULA_POLY,      16.0, 1.40, 0.50, 0.45),
    ]
    for poly, z_top, thick, ov, bev_w in plates:
        add_beveled_grass_plate(
            bm,
            cliff_top_poly=poly,
            z_cliff_top=z_top,
            thickness=thick,
            overhang=ov,
            bevel_width=bev_w,
            mat_index=0,
            sink_into_cliff=0.22,
        )

    mesh = bpy.data.meshes.new("GEO-Terrain_GrassCaps")
    bm.to_mesh(mesh)
    bm.free()
    for p in mesh.polygons:
        p.use_smooth = False

    obj = bpy.data.objects.new("GEO-Terrain_GrassCaps", mesh)
    obj.data.materials.append(mat_grass)
    obj.location = (0.0, 0.0, 0.0)
    obj.rotation_euler = (0.0, 0.0, 0.0)
    obj.scale = (1.0, 1.0, 1.0)
    return obj


# ---------------------------------------------------------------------------
# Step 1 — Scene Reset & R15 Scale Anchor
# ---------------------------------------------------------------------------

def build_scale_ref_r15(mat_scale: bpy.types.Material) -> bpy.types.Object:
    """
    Create `GEO-ScaleRef_R15` (1.7 x 1.7 x 5.8 units, MAT-ScaleRef #E04F3E)
    standing flush on the cove sand with world location (12, -62, 2.2).
    """
    x_pos, y_pos, z_loc = 12.0, -62.0, 2.2
    sand_z = sand_height_at(x_pos, y_pos)
    z_local_bot = sand_z - z_loc
    z_local_top = z_local_bot + 5.8
    hx, hy = 0.85, 0.85

    bm = bmesh.new()
    bot = [
        bm.verts.new((-hx, -hy, z_local_bot)),
        bm.verts.new((hx, -hy, z_local_bot)),
        bm.verts.new((hx, hy, z_local_bot)),
        bm.verts.new((-hx, hy, z_local_bot)),
    ]
    top = [
        bm.verts.new((-hx, -hy, z_local_top)),
        bm.verts.new((hx, -hy, z_local_top)),
        bm.verts.new((hx, hy, z_local_top)),
        bm.verts.new((-hx, hy, z_local_top)),
    ]
    faces: List[bmesh.types.BMFace] = []
    faces.extend(add_cap_tris_ccw(bm, bot, facing_up=False, mat_index=0))
    faces.extend(add_cap_tris_ccw(bm, top, facing_up=True, mat_index=0))
    for i in range(4):
        j = (i + 1) % 4
        for tri in ((bot[i], bot[j], top[j]), (bot[i], top[j], top[i])):
            f = bm.faces.new(tri)
            f.smooth = False
            f.material_index = 0
            faces.append(f)
    ensure_shell_outward_normals(bm, faces)

    mesh = bpy.data.meshes.new("GEO-ScaleRef_R15")
    bm.to_mesh(mesh)
    bm.free()
    for p in mesh.polygons:
        p.use_smooth = False

    obj = bpy.data.objects.new("GEO-ScaleRef_R15", mesh)
    obj.data.materials.append(mat_scale)
    obj.location = (x_pos, y_pos, z_loc)
    obj.rotation_euler = (0.0, 0.0, 0.0)
    obj.scale = (1.0, 1.0, 1.0)
    return obj


def reset_scene_and_get_collection(col_name: str = "COL-Terrain_Base") -> bpy.types.Collection:
    scene = bpy.context.scene
    for obj in list(bpy.data.objects):
        bpy.data.objects.remove(obj, do_unlink=True)
    for mesh in list(bpy.data.meshes):
        if mesh.users == 0:
            bpy.data.meshes.remove(mesh)
    for cam in list(bpy.data.cameras):
        if cam.users == 0:
            bpy.data.cameras.remove(cam)
    for lgt in list(bpy.data.lights):
        if lgt.users == 0:
            bpy.data.lights.remove(lgt)
    for col in list(bpy.data.collections):
        bpy.data.collections.remove(col)

    scene.unit_settings.system = "METRIC"
    scene.unit_settings.scale_length = 1.0

    col = bpy.data.collections.new(col_name)
    scene.collection.children.link(col)
    return col


# ---------------------------------------------------------------------------
# Diagnostics / Scene Info Reporter
# ---------------------------------------------------------------------------

def report_mesh_health(obj: bpy.types.Object) -> Dict[str, object]:
    bm = bmesh.new()
    bm.from_mesh(obj.data)
    bm.edges.ensure_lookup_table()
    bm.verts.ensure_lookup_table()
    bm.faces.ensure_lookup_table()

    tris = sum(1 for f in bm.faces if len(f.verts) == 3)
    quads = sum(1 for f in bm.faces if len(f.verts) == 4)
    ngons = sum(1 for f in bm.faces if len(f.verts) > 4)
    total_tris = sum(len(f.verts) - 2 for f in bm.faces)
    non_manifold = sum(1 for e in bm.edges if not e.is_manifold)
    boundary = sum(1 for e in bm.edges if e.is_boundary)
    loose_verts = sum(1 for v in bm.verts if len(v.link_edges) == 0)
    zero_area = sum(1 for f in bm.faces if f.calc_area() < 1e-6)

    # Check material ratio for cliff dark facet variation
    mat_counts: Dict[int, int] = {}
    for f in bm.faces:
        mat_counts[f.material_index] = mat_counts.get(f.material_index, 0) + 1
    bm.free()

    world_corners = [obj.matrix_world @ Vector(c) for c in obj.bound_box]
    xs = [c.x for c in world_corners]
    ys = [c.y for c in world_corners]
    zs = [c.z for c in world_corners]
    return {
        "name": obj.name,
        "location": tuple(round(v, 3) for v in obj.location),
        "rotation": tuple(round(math.degrees(v), 3) for v in obj.rotation_euler),
        "scale": tuple(round(v, 3) for v in obj.scale),
        "bbox_min": (round(min(xs), 2), round(min(ys), 2), round(min(zs), 2)),
        "bbox_max": (round(max(xs), 2), round(max(ys), 2), round(max(zs), 2)),
        "size": (round(max(xs) - min(xs), 2), round(max(ys) - min(ys), 2), round(max(zs) - min(zs), 2)),
        "tris": tris,
        "quads": quads,
        "ngons": ngons,
        "total_tris": total_tris,
        "non_manifold": non_manifold,
        "boundary": boundary,
        "loose_verts": loose_verts,
        "zero_area": zero_area,
        "mat_counts": mat_counts,
        "materials": [m.name for m in obj.data.materials if m is not None],
    }


def build_all(seed: int = 20261207) -> List[bpy.types.Object]:
    rng = random.Random(seed)
    col = reset_scene_and_get_collection("COL-Terrain_Base")

    # Step 3 — Stylized Flat-Shaded Principled BSDF Materials (Roughness=0.85, Specular IOR Level=0.1)
    mat_cliff_tan = get_or_create_material("MAT-Cliff_Tan", "#C6A47E", 0.85, 0.1)
    mat_cliff_dark = get_or_create_material("MAT-Cliff_Tan_Dark", "#B18D66", 0.85, 0.1)
    mat_grass = get_or_create_material("MAT-Grass_Lime", "#7FA84B", 0.85, 0.1)
    mat_sand = get_or_create_material("MAT-Sand_Warm", "#E2C799", 0.85, 0.1)
    mat_scale = get_or_create_material("MAT-ScaleRef", "#E04F3E", 0.85, 0.1)

    obj_scale = build_scale_ref_r15(mat_scale)
    obj_sand = build_sandy_cove(mat_sand, rng)
    obj_cliffs = build_cliffs(mat_cliff_tan, mat_cliff_dark, rng)
    obj_grass = build_grass_caps(mat_grass)

    objs = [obj_scale, obj_sand, obj_cliffs, obj_grass]
    for o in objs:
        col.objects.link(o)

    bpy.context.view_layer.update()

    print("=== SCENE INFO REPORT ===")
    print(f"Blender version: {bpy.app.version_string}")
    print(f"Collection: {col.name} ({len(col.objects)} objects)")
    grand_tris = 0
    for o in objs:
        info = report_mesh_health(o)
        grand_tris += int(info["total_tris"])
        extra = ""
        if len(info["materials"]) > 1:
            mc = info["mat_counts"]
            tot = sum(mc.values())
            dark_pct = 100.0 * mc.get(1, 0) / max(1, tot)
            extra = f" | dark_facets={dark_pct:.1f}%"
        print(
            f"  {info['name']:24s} | loc={info['location']} rot={info['rotation']} scale={info['scale']} "
            f"| size={info['size']} | min={info['bbox_min']} max={info['bbox_max']} "
            f"| tris={info['total_tris']} (q={info['quads']} n={info['ngons']}) "
            f"| nm={info['non_manifold']} bnd={info['boundary']} loose={info['loose_verts']} zero={info['zero_area']} "
            f"| mats={info['materials']}{extra}"
        )
    print(f"TOTAL TRIANGLES: {grand_tris}")
    print(f"Sand height under R15 (12, -62): {sand_height_at(12.0, -62.0):.3f}")
    return objs


def main() -> None:
    build_all()
    argv = sys.argv
    if "--" in argv:
        extra = argv[argv.index("--") + 1 :]
        if "--save" in extra:
            idx = extra.index("--save")
            if idx + 1 < len(extra):
                out_path = os.path.abspath(extra[idx + 1])
                os.makedirs(os.path.dirname(out_path), exist_ok=True)
                bpy.ops.wm.save_as_mainfile(filepath=out_path)
                print(f"SAVED BLEND: {out_path}")


if __name__ == "__main__":
    main()
