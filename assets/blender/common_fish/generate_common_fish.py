"""
Common Fish (10 Species) + 4 Silhouette-Group Shadow Proxies — Headless Blender 5.3 Batch Generator

Rebuilt from scratch applying:
  - Cute Stylized Fantasy Low-Poly Design (2-to-3-head chibi proportions, lower-set glossy eyes
    with crisp off-white catchlights, beveled solid-thickness fins, 5-role counter-shaded palettes)
  - Blender Low Poly Modelling (LPM) discipline (silhouette first, flat shading, single palette
    material with Closest sampling, zero coplanar faces, strict triangle budgets, front = -Y)
  - Biomechanical 4-Bone Spine Rig & Animation (Spine_Head -> Spine_Mid -> Spine_Tail -> Tail_Fin,
    >= 3 transverse edge loops per joint, normalized <= 4 weights, locked head/eye weights,
    strictly horizontal BCF Swim_Loop [1..30] and asymmetric C-start Flop_Loop [1..24])

Target Environment & Axis Contract:
  - Blender 5.3.1 (Z-up, 1 Blender unit = 1 Roblox stud by default)
  - Blender -Y (Nose / Front) -> FBX FrontAxis (+Z) -> Roblox Studio -Z (Forward / CFrame.lookAt)
  - Blender +Y (Tail / Back)  -> FBX Back (-Z)      -> Roblox Studio +Z (Tail)
  - Blender +Z (Dorsal / Up)  -> FBX UpAxis (+Y)    -> Roblox Studio +Y (World Up)
  - Blender +X / -X (Sides)   -> Symmetric across X = 0

Outputs (strictly under assets/blender/common_fish/, ZERO binaries in myrobloxgame/):
  - textures/common_fish_palette.png
  - fbx/hero/Fish_<Id>.fbx              (10 species, rigged + Swim_Loop & Flop_Loop)
  - fbx/shadow/Shadow_<Group>.fbx       (4 silhouette-group proxies, rigged)
  - common_fish_batch.blend             (master inspection scene)
  - common_fish_manifest.json           (automated QA metrics + round-trip FBX verification)
  - renders/common_fish_contact_sheet.png
  - renders/common_fish_animation_qa.png

Usage:
  ./.agents/skills/blender-lpm-skill/scripts/bl.ps1 --script assets/blender/common_fish/generate_common_fish.py
  blender --background --python assets/blender/common_fish/generate_common_fish.py
"""

from __future__ import annotations

import argparse
import json
import math
import os
import shutil
import sys
from dataclasses import dataclass
from typing import Callable, Dict, List, Optional, Sequence, Tuple

import bmesh
import bpy
from bpy_extras import anim_utils
from mathutils import Euler, Matrix, Vector
from mathutils.geometry import tessellate_polygon

Vec2 = Tuple[float, float]
Vec3 = Tuple[float, float, float]


# ---------------------------------------------------------------------------
# Paths & Constants
# ---------------------------------------------------------------------------

SCRIPT_DIR = os.path.dirname(os.path.abspath(__file__))
TEX_DIR = os.path.join(SCRIPT_DIR, "textures")
HERO_FBX_DIR = os.path.join(SCRIPT_DIR, "fbx", "hero")
SHADOW_FBX_DIR = os.path.join(SCRIPT_DIR, "fbx", "shadow")
RENDERS_DIR = os.path.join(SCRIPT_DIR, "renders")

PALETTE_PNG_PATH = os.path.join(TEX_DIR, "common_fish_palette.png")
BLEND_OUT_PATH = os.path.join(SCRIPT_DIR, "common_fish_batch.blend")
MANIFEST_OUT_PATH = os.path.join(SCRIPT_DIR, "common_fish_manifest.json")
CONTACT_SHEET_PATH = os.path.join(RENDERS_DIR, "common_fish_contact_sheet.png")
ANIM_QA_PATH = os.path.join(RENDERS_DIR, "common_fish_animation_qa.png")

ATLAS_W = 512
ATLAS_H = 256
TILE_PX = 32
ATLAS_COLS = ATLAS_W // TILE_PX  # 16
ATLAS_ROWS = ATLAS_H // TILE_PX  # 8

BONE_NAMES = ("Spine_Head", "Spine_Mid", "Spine_Tail", "Tail_Fin")
FPS = 30
SWIM_FRAMES = 30  # 1.0s exact 30-frame BCF cycle (frames 1..30, zero duplicate frame 31)
FLOP_FRAMES = 24  # 0.8s exact 24-frame C-start flop cycle (frames 1..24, zero duplicate frame 25)

HERO_TRI_HARD_CAP = 900
SHADOW_TRI_HARD_CAP = 180

# 14 longitudinal rings along the body (t in [0.04, 0.99]) placed so >= 3 evenly spaced
# transverse edge loops straddle every spine seam:
#   - Joint 1 (Head/Mid at y=-0.02L -> t ~ 0.54): rings 0.44, 0.51, 0.58
#   - Joint 2 (Mid/Tail at y=+0.20L -> t ~ 0.82): rings 0.72, 0.79, 0.86
#   - Joint 3 (Tail/Fin at y=+0.38L -> t ~ 1.00): rings 0.91, 0.96, 0.99 + caudal root/mid/tip
BODY_RING_TS: Tuple[float, ...] = (
    0.04, 0.10, 0.17, 0.25, 0.34,
    0.44, 0.51, 0.58,
    0.65, 0.72, 0.79, 0.86,
    0.92, 0.985,
)

# Biomechanical BCF (subcarangiform / carangiform) Swim_Loop profiles per archetype.
# Strictly horizontal yaw (pitch=0, roll=0) with steady head recoil, progressive amplitude,
# and cumulative phase lag (0 -> -60 -> -125 -> -190 deg) for a smooth traveling S-wave.
BCF_SWIM_PROFILES: Dict[str, Dict[str, object]] = {
    "Oval": {
        "style": "carangiform_cruiser",
        "amps_deg":   {"Spine_Head": 3.4, "Spine_Mid":  9.2, "Spine_Tail": 17.5, "Tail_Fin": 26.5},
        "phases_deg": {"Spine_Head": 0.0, "Spine_Mid": -60.0, "Spine_Tail": -125.0, "Tail_Fin": -190.0},
    },
    "Slender": {
        "style": "subcarangiform_darter",
        "amps_deg":   {"Spine_Head": 4.0, "Spine_Mid": 11.0, "Spine_Tail": 19.5, "Tail_Fin": 27.5},
        "phases_deg": {"Spine_Head": 0.0, "Spine_Mid": -62.0, "Spine_Tail": -128.0, "Tail_Fin": -194.0},
    },
    "Disky": {
        "style": "carangiform_stiff_torso",
        "amps_deg":   {"Spine_Head": 2.8, "Spine_Mid":  7.6, "Spine_Tail": 15.8, "Tail_Fin": 25.0},
        "phases_deg": {"Spine_Head": 0.0, "Spine_Mid": -58.0, "Spine_Tail": -122.0, "Tail_Fin": -188.0},
    },
    "Bottom": {
        "style": "subcarangiform_benthic",
        "amps_deg":   {"Spine_Head": 3.0, "Spine_Mid":  9.0, "Spine_Tail": 18.0, "Tail_Fin": 26.8},
        "phases_deg": {"Spine_Head": 0.0, "Spine_Mid": -60.0, "Spine_Tail": -125.0, "Tail_Fin": -190.0},
    },
}

SPECIES_SWIM_NUANCE: Dict[str, float] = {
    "Herring": 0.96,
    "Carp": 0.93,
    "Sunfish": 0.95,
    "Anchovy": 1.04,
    "Minnow": 1.03,
}


# ---------------------------------------------------------------------------
# Species & Archetype Data Definitions (Cute Chibi Fantasy Proportions)
# ---------------------------------------------------------------------------

@dataclass(frozen=True)
class SpeciesSpec:
    species_id: str
    group: str            # "Oval" | "Slender" | "Disky" | "Bottom"
    size_class: str       # "S" | "M"
    length: float         # Total nose-to-tailtip length in studs
    body_frac: float      # Fraction of total length occupied by body (rest is caudal fin)
    max_height: float     # Max dorsal-to-ventral height in studs
    max_width: float      # Max left-to-right width in studs
    dorsal_bias: float    # >0.5 arches higher dorsally, <0.5 deeper ventrally
    flat_belly: float     # 0..1 flattens ventral underside (high for Goby)
    keel_sharp: float     # 0..1 sharpens dorsal/ventral crests (0 = plump/rounded chibi)
    nose_droop: float     # vertical offset of nose tip (-down, +up)
    overhang_snout: float # subtle overhanging nose ridge (Anchovy)
    # Control profile points across body t in [0..1]: (t, height_mult, width_mult, z_shift_mult)
    profile: Tuple[Tuple[float, float, float, float], ...]
    # Fins
    dorsal_style: str     # "single" | "split_spiny" | "long_scallop" | "rounded_cont" | "twin_goby"
    dorsal_height: float  # relative to max_height
    has_adipose: bool
    pectoral_style: str   # "sleek" | "pointed_long" | "fan_med" | "broad_splay"
    pectoral_size: float  # relative to length
    pelvic_size: float    # relative to length
    anal_style: str       # "small" | "long_low" | "rounded"
    caudal_style: str     # "deep_fork" | "soft_fork" | "notched" | "fan_carp" | "paddle"
    caudal_height: float  # relative to max_height
    # Cute Chibi Eyes & Details
    eye_radius: float     # relative to max_height (oversized cute chibi eyes)
    eye_pos: Tuple[float, float, float]  # (t_body, width_frac, z_frac_of_half_height; negative/low = lower-set)
    eye_iris_style: str   # "glossy" | "gold_ring" | "cream_ring"
    has_barbels: bool
    # Pattern & 5-Role Palette (Dorsal Anchor, Mid Flank, Light Belly, Fin Tone, Focal Accent)
    pattern: str          # "gill_glint" | "lateral_stripe" | "vertical_bars" | "ear_spot" | "gill_flap" | "pebble_saddles" | "carp_ridge"
    hex_dorsal: str
    hex_flank: str
    hex_belly: str
    hex_fin: str
    hex_accent: str


SPECIES_SPECS: Tuple[SpeciesSpec, ...] = (
    # ---------------- Group 1: Oval Swimmers ----------------
    SpeciesSpec(
        species_id="Sardine",
        group="Oval",
        size_class="S",
        length=2.60,
        body_frac=0.77,
        max_height=0.66,
        max_width=0.37,
        dorsal_bias=0.50,
        flat_belly=0.08,
        keel_sharp=0.22,
        nose_droop=0.01,
        overhang_snout=0.0,
        profile=(
            (0.04, 0.36, 0.42, 0.01),
            (0.18, 0.76, 0.80, 0.00),
            (0.38, 1.00, 1.00, 0.00),
            (0.58, 0.90, 0.86, 0.00),
            (0.76, 0.62, 0.58, 0.01),
            (0.90, 0.32, 0.32, 0.01),
            (1.00, 0.21, 0.21, 0.00),
        ),
        dorsal_style="single",
        dorsal_height=0.46,
        has_adipose=False,
        pectoral_style="sleek",
        pectoral_size=0.19,
        pelvic_size=0.11,
        anal_style="small",
        caudal_style="deep_fork",
        caudal_height=1.18,
        eye_radius=0.145,
        eye_pos=(0.14, 0.88, 0.08),
        eye_iris_style="glossy",
        has_barbels=False,
        pattern="gill_glint",
        hex_dorsal="#2E5278",
        hex_flank="#A9C7DE",
        hex_belly="#F2F7FC",
        hex_fin="#7E9EB8",
        hex_accent="#4ED0E8",
    ),
    SpeciesSpec(
        species_id="Herring",
        group="Oval",
        size_class="M",
        length=3.50,
        body_frac=0.78,
        max_height=0.96,
        max_width=0.48,
        dorsal_bias=0.44,
        flat_belly=0.05,
        keel_sharp=0.38,
        nose_droop=0.02,
        overhang_snout=0.0,
        profile=(
            (0.04, 0.34, 0.40, 0.02),
            (0.18, 0.78, 0.78, -0.02),
            (0.38, 1.00, 1.00, -0.04),
            (0.58, 0.92, 0.86, -0.03),
            (0.76, 0.62, 0.56, 0.00),
            (0.90, 0.31, 0.30, 0.01),
            (1.00, 0.20, 0.20, 0.00),
        ),
        dorsal_style="single",
        dorsal_height=0.44,
        has_adipose=False,
        pectoral_style="sleek",
        pectoral_size=0.19,
        pelvic_size=0.11,
        anal_style="long_low",
        caudal_style="deep_fork",
        caudal_height=1.12,
        eye_radius=0.135,
        eye_pos=(0.13, 0.88, 0.10),
        eye_iris_style="gold_ring",
        has_barbels=False,
        pattern="gill_glint",
        hex_dorsal="#24596B",
        hex_flank="#BCD6E3",
        hex_belly="#F5FAFC",
        hex_fin="#6F96AB",
        hex_accent="#F2C45A",
    ),

    # ---------------- Group 2: Slender Darters ----------------
    SpeciesSpec(
        species_id="Minnow",
        group="Slender",
        size_class="S",
        length=2.20,
        body_frac=0.78,
        max_height=0.48,
        max_width=0.32,
        dorsal_bias=0.52,
        flat_belly=0.12,
        keel_sharp=0.06,
        nose_droop=-0.01,
        overhang_snout=0.0,
        profile=(
            (0.04, 0.42, 0.48, 0.00),
            (0.18, 0.82, 0.86, 0.01),
            (0.38, 1.00, 1.00, 0.01),
            (0.58, 0.88, 0.84, 0.00),
            (0.76, 0.58, 0.56, 0.00),
            (0.90, 0.34, 0.34, 0.00),
            (1.00, 0.24, 0.24, 0.00),
        ),
        dorsal_style="single",
        dorsal_height=0.54,
        has_adipose=False,
        pectoral_style="sleek",
        pectoral_size=0.18,
        pelvic_size=0.11,
        anal_style="small",
        caudal_style="soft_fork",
        caudal_height=1.18,
        eye_radius=0.165,
        eye_pos=(0.14, 0.90, 0.10),
        eye_iris_style="cream_ring",
        has_barbels=False,
        pattern="lateral_stripe",
        hex_dorsal="#4B693B",
        hex_flank="#B5C795",
        hex_belly="#F5F3DF",
        hex_fin="#9AB37E",
        hex_accent="#2F3A26",
    ),
    SpeciesSpec(
        species_id="Anchovy",
        group="Slender",
        size_class="S",
        length=2.45,
        body_frac=0.77,
        max_height=0.44,
        max_width=0.27,
        dorsal_bias=0.55,
        flat_belly=0.08,
        keel_sharp=0.18,
        nose_droop=0.04,
        overhang_snout=0.045,
        profile=(
            (0.04, 0.38, 0.42, 0.03),
            (0.18, 0.80, 0.80, 0.01),
            (0.38, 1.00, 1.00, 0.00),
            (0.58, 0.88, 0.84, 0.00),
            (0.76, 0.58, 0.54, 0.01),
            (0.90, 0.30, 0.28, 0.01),
            (1.00, 0.20, 0.20, 0.00),
        ),
        dorsal_style="single",
        dorsal_height=0.56,
        has_adipose=False,
        pectoral_style="sleek",
        pectoral_size=0.19,
        pelvic_size=0.10,
        anal_style="long_low",
        caudal_style="deep_fork",
        caudal_height=1.30,
        eye_radius=0.160,
        eye_pos=(0.12, 0.90, 0.12),
        eye_iris_style="glossy",
        has_barbels=False,
        pattern="lateral_stripe",
        hex_dorsal="#2C4366",
        hex_flank="#C2D5E8",
        hex_belly="#F4F8FC",
        hex_fin="#839AB8",
        hex_accent="#7FD3F7",
    ),
    SpeciesSpec(
        species_id="Smelt",
        group="Slender",
        size_class="S",
        length=2.85,
        body_frac=0.79,
        max_height=0.50,
        max_width=0.32,
        dorsal_bias=0.52,
        flat_belly=0.10,
        keel_sharp=0.14,
        nose_droop=0.00,
        overhang_snout=0.0,
        profile=(
            (0.04, 0.34, 0.40, 0.00),
            (0.18, 0.76, 0.80, 0.00),
            (0.38, 1.00, 1.00, 0.00),
            (0.58, 0.88, 0.86, 0.00),
            (0.76, 0.58, 0.54, 0.00),
            (0.90, 0.32, 0.30, 0.00),
            (1.00, 0.21, 0.21, 0.00),
        ),
        dorsal_style="single",
        dorsal_height=0.56,
        has_adipose=True,
        pectoral_style="sleek",
        pectoral_size=0.18,
        pelvic_size=0.11,
        anal_style="small",
        caudal_style="soft_fork",
        caudal_height=1.22,
        eye_radius=0.155,
        eye_pos=(0.13, 0.88, 0.10),
        eye_iris_style="cream_ring",
        has_barbels=False,
        pattern="lateral_stripe",
        hex_dorsal="#327573",
        hex_flank="#B6E0DC",
        hex_belly="#F2FCFB",
        hex_fin="#84BDB9",
        hex_accent="#5CE0CE",
    ),

    # ---------------- Group 3: Deeper / Arched / Disky ----------------
    SpeciesSpec(
        species_id="Perch",
        group="Disky",
        size_class="M",
        length=3.60,
        body_frac=0.78,
        max_height=1.18,
        max_width=0.62,
        dorsal_bias=0.58,
        flat_belly=0.14,
        keel_sharp=0.20,
        nose_droop=-0.03,
        overhang_snout=0.0,
        profile=(
            (0.04, 0.36, 0.42, -0.05),
            (0.16, 0.76, 0.80, -0.01),
            (0.34, 1.00, 1.00, 0.04),
            (0.56, 0.90, 0.88, 0.03),
            (0.76, 0.60, 0.56, 0.01),
            (0.90, 0.33, 0.32, 0.00),
            (1.00, 0.23, 0.23, 0.00),
        ),
        dorsal_style="split_spiny",
        dorsal_height=0.44,
        has_adipose=False,
        pectoral_style="fan_med",
        pectoral_size=0.20,
        pelvic_size=0.13,
        anal_style="rounded",
        caudal_style="notched",
        caudal_height=0.94,
        eye_radius=0.120,
        eye_pos=(0.13, 0.86, 0.08),
        eye_iris_style="gold_ring",
        has_barbels=False,
        pattern="vertical_bars",
        hex_dorsal="#3B5929",
        hex_flank="#E5C353",
        hex_belly="#FAF0C8",
        hex_fin="#E86A33",
        hex_accent="#283D1C",
    ),
    SpeciesSpec(
        species_id="Carp",
        group="Disky",
        size_class="M",
        length=4.20,
        body_frac=0.78,
        max_height=1.38,
        max_width=0.84,
        dorsal_bias=0.53,
        flat_belly=0.16,
        keel_sharp=0.10,
        nose_droop=-0.05,
        overhang_snout=0.0,
        profile=(
            (0.04, 0.40, 0.48, -0.06),
            (0.16, 0.80, 0.84, -0.02),
            (0.36, 1.00, 1.00, 0.03),
            (0.58, 0.90, 0.90, 0.02),
            (0.77, 0.60, 0.58, 0.00),
            (0.90, 0.35, 0.35, 0.00),
            (1.00, 0.25, 0.25, 0.00),
        ),
        dorsal_style="long_scallop",
        dorsal_height=0.36,
        has_adipose=False,
        pectoral_style="fan_med",
        pectoral_size=0.21,
        pelvic_size=0.14,
        anal_style="rounded",
        caudal_style="fan_carp",
        caudal_height=0.96,
        eye_radius=0.108,
        eye_pos=(0.12, 0.86, 0.06),
        eye_iris_style="gold_ring",
        has_barbels=True,
        pattern="carp_ridge",
        hex_dorsal="#7A4624",
        hex_flank="#D99345",
        hex_belly="#F7E2B8",
        hex_fin="#C7582C",
        hex_accent="#E8B84B",
    ),
    SpeciesSpec(
        species_id="Sunfish",
        group="Disky",
        size_class="S",
        length=2.60,
        body_frac=0.77,
        max_height=1.26,
        max_width=0.50,
        dorsal_bias=0.50,
        flat_belly=0.04,
        keel_sharp=0.22,
        nose_droop=0.00,
        overhang_snout=0.0,
        profile=(
            (0.04, 0.38, 0.42, -0.02),
            (0.16, 0.80, 0.80, 0.00),
            (0.38, 1.00, 1.00, 0.00),
            (0.60, 0.92, 0.88, 0.00),
            (0.78, 0.60, 0.54, 0.00),
            (0.91, 0.28, 0.28, 0.00),
            (1.00, 0.21, 0.21, 0.00),
        ),
        dorsal_style="rounded_cont",
        dorsal_height=0.34,
        has_adipose=False,
        pectoral_style="fan_med",
        pectoral_size=0.22,
        pelvic_size=0.14,
        anal_style="rounded",
        caudal_style="notched",
        caudal_height=0.80,
        eye_radius=0.118,
        eye_pos=(0.15, 0.86, 0.08),
        eye_iris_style="cream_ring",
        has_barbels=False,
        pattern="ear_spot",
        hex_dorsal="#357363",
        hex_flank="#F0B243",
        hex_belly="#FCE07E",
        hex_fin="#E37C34",
        hex_accent="#EB4F2E",
    ),
    SpeciesSpec(
        species_id="Bluegill",
        group="Disky",
        size_class="S",
        length=2.70,
        body_frac=0.77,
        max_height=1.32,
        max_width=0.46,
        dorsal_bias=0.52,
        flat_belly=0.05,
        keel_sharp=0.28,
        nose_droop=-0.01,
        overhang_snout=0.0,
        profile=(
            (0.04, 0.36, 0.40, -0.02),
            (0.16, 0.78, 0.78, 0.01),
            (0.36, 1.00, 1.00, 0.02),
            (0.58, 0.90, 0.86, 0.01),
            (0.78, 0.56, 0.52, 0.00),
            (0.91, 0.26, 0.26, 0.00),
            (1.00, 0.20, 0.20, 0.00),
        ),
        dorsal_style="rounded_cont",
        dorsal_height=0.36,
        has_adipose=False,
        pectoral_style="pointed_long",
        pectoral_size=0.28,
        pelvic_size=0.14,
        anal_style="rounded",
        caudal_style="notched",
        caudal_height=0.82,
        eye_radius=0.105,
        eye_pos=(0.13, 0.86, 0.10),
        eye_iris_style="cream_ring",
        has_barbels=False,
        pattern="gill_flap",
        hex_dorsal="#275473",
        hex_flank="#589DC2",
        hex_belly="#F5BE5B",
        hex_fin="#4483AB",
        hex_accent="#1B2F5E",
    ),

    # ---------------- Group 4: Bottom / Broad-Pectoral ----------------
    SpeciesSpec(
        species_id="Goby",
        group="Bottom",
        size_class="S",
        length=2.70,
        body_frac=0.76,
        max_height=0.64,
        max_width=0.72,
        dorsal_bias=0.66,
        flat_belly=0.76,
        keel_sharp=0.04,
        nose_droop=-0.05,
        overhang_snout=0.0,
        profile=(
            (0.04, 0.46, 0.58, -0.05),
            (0.16, 0.92, 1.00, 0.02),
            (0.34, 1.00, 0.94, 0.02),
            (0.54, 0.80, 0.68, 0.00),
            (0.74, 0.56, 0.44, -0.01),
            (0.90, 0.40, 0.32, -0.01),
            (1.00, 0.34, 0.26, 0.00),
        ),
        dorsal_style="twin_goby",
        dorsal_height=0.52,
        has_adipose=False,
        pectoral_style="broad_splay",
        pectoral_size=0.31,
        pelvic_size=0.14,
        anal_style="rounded",
        caudal_style="paddle",
        caudal_height=0.98,
        eye_radius=0.175,
        eye_pos=(0.14, 0.74, 0.42),  # Perched goby eyes
        eye_iris_style="gold_ring",
        has_barbels=False,
        pattern="pebble_saddles",
        hex_dorsal="#6E563B",
        hex_flank="#C7A982",
        hex_belly="#F2E6CE",
        hex_fin="#A8845B",
        hex_accent="#4A3826",
    ),
)


@dataclass(frozen=True)
class ShadowGroupSpec:
    group_id: str
    length: float
    body_frac: float
    max_width: float
    max_height: float
    caudal_style: str  # "deep_fork" | "soft_fork" | "notched" | "paddle"
    pectoral_span: float
    pectoral_chord: float


SHADOW_GROUP_SPECS: Tuple[ShadowGroupSpec, ...] = (
    ShadowGroupSpec("Oval",    3.00, 0.77, 0.54, 0.24, "deep_fork", 0.32, 0.24),
    ShadowGroupSpec("Slender", 2.65, 0.78, 0.38, 0.20, "soft_fork", 0.26, 0.20),
    ShadowGroupSpec("Disky",   3.25, 0.78, 0.78, 0.28, "notched",   0.38, 0.28),
    ShadowGroupSpec("Bottom",  2.75, 0.76, 0.78, 0.22, "paddle",    0.76, 0.38),
)


# ---------------------------------------------------------------------------
# Color & Shared Palette Swatch Atlas (`Closest` sampling + `.color_srgb`)
# ---------------------------------------------------------------------------

def hex_to_srgb_rgba(hex_str: str, alpha: float = 1.0) -> Tuple[float, float, float, float]:
    h = hex_str.strip().lstrip("#")
    if len(h) != 6:
        raise ValueError(f"Expected 6-digit hex color, got {hex_str!r}")
    return (
        int(h[0:2], 16) / 255.0,
        int(h[2:4], 16) / 255.0,
        int(h[4:6], 16) / 255.0,
        alpha,
    )


def srgb_to_linear_channel(c: float) -> float:
    return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4


class PaletteAtlas:
    """
    Shared 512x256 flat-swatch PNG atlas (16x8 grid of 32x32 px tiles).
    Every UV maps to the exact tile center with Closest interpolation so mip-bleed
    and seam artifacts cannot occur. Stores exact sRGB tuples for `.color_srgb` writing.
    """

    def __init__(self) -> None:
        self._key_to_idx: Dict[str, int] = {}
        self._idx_to_srgb: List[Tuple[float, float, float, float]] = []
        self._idx_to_hex: List[str] = []

    def register(self, key: str, hex_str: str) -> int:
        if key in self._key_to_idx:
            return self._key_to_idx[key]
        idx = len(self._idx_to_srgb)
        if idx >= ATLAS_COLS * ATLAS_ROWS:
            raise RuntimeError("PaletteAtlas exceeded 128 swatch capacity")
        self._key_to_idx[key] = idx
        self._idx_to_srgb.append(hex_to_srgb_rgba(hex_str, 1.0))
        self._idx_to_hex.append(hex_str.upper())
        return idx

    def get_uv(self, key: str) -> Tuple[float, float]:
        idx = self._key_to_idx[key]
        col = idx % ATLAS_COLS
        row = idx // ATLAS_COLS
        u = (col + 0.5) / ATLAS_COLS
        v = 1.0 - (row + 0.5) / ATLAS_ROWS
        return (u, v)

    def get_srgb_rgba(self, key: str) -> Tuple[float, float, float, float]:
        return self._idx_to_srgb[self._key_to_idx[key]]

    def build_and_save_png(self, out_path: str) -> bpy.types.Image:
        os.makedirs(os.path.dirname(out_path), exist_ok=True)
        img = bpy.data.images.new(
            name="common_fish_palette.png",
            width=ATLAS_W,
            height=ATLAS_H,
            alpha=False,
            float_buffer=False,
        )
        img.colorspace_settings.name = "sRGB"
        pixels = [0.0] * (ATLAS_W * ATLAS_H * 4)

        for i in range(ATLAS_W * ATLAS_H):
            o = i * 4
            pixels[o] = 0.08
            pixels[o + 1] = 0.12
            pixels[o + 2] = 0.16
            pixels[o + 3] = 1.0

        # Blender Image.pixels expects linear values when saving sRGB PNG (Blender encodes linear->sRGB on save)
        for idx, srgb in enumerate(self._idx_to_srgb):
            col = idx % ATLAS_COLS
            row = idx // ATLAS_COLS
            x0 = col * TILE_PX
            y0 = (ATLAS_ROWS - 1 - row) * TILE_PX
            lr = srgb_to_linear_channel(srgb[0])
            lg = srgb_to_linear_channel(srgb[1])
            lb = srgb_to_linear_channel(srgb[2])
            for dy in range(TILE_PX):
                row_off = (y0 + dy) * ATLAS_W
                for dx in range(TILE_PX):
                    o = (row_off + x0 + dx) * 4
                    pixels[o] = lr
                    pixels[o + 1] = lg
                    pixels[o + 2] = lb
                    pixels[o + 3] = 1.0

        img.pixels.foreach_set(pixels)
        img.filepath_raw = out_path
        img.file_format = "PNG"
        img.save()
        img.pack()
        return img

    def build_material(self, image: bpy.types.Image) -> bpy.types.Material:
        mat = bpy.data.materials.new(name="MAT_CommonFishPalette")
        nt = mat.node_tree
        assert nt is not None
        nt.nodes.clear()

        out_node = nt.nodes.new("ShaderNodeOutputMaterial")
        bsdf = nt.nodes.new("ShaderNodeBsdfPrincipled")
        tex = nt.nodes.new("ShaderNodeTexImage")
        tex.image = image
        tex.interpolation = "Closest"
        tex.extension = "EXTEND"

        # Cozy stylized matte-satin surface matching Roblox SmoothPlastic
        bsdf.inputs["Roughness"].default_value = 0.58
        if "Specular IOR Level" in bsdf.inputs:
            bsdf.inputs["Specular IOR Level"].default_value = 0.32

        nt.links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])
        nt.links.new(bsdf.outputs["BSDF"], out_node.inputs["Surface"])
        return mat


def register_common_swatches(atlas: PaletteAtlas) -> None:
    atlas.register("eye:pupil", "#111622")       # Deep glossy ink pupil
    atlas.register("eye:catchlight", "#FAFCFF")  # Crisp off-white catchlight
    atlas.register("eye:cream", "#F7F3E6")       # Soft warm eye rim
    atlas.register("eye:gold", "#F5C542")        # Warm gold iris ring
    atlas.register("shadow:dark", "#1C2430")
    atlas.register("shadow:fin", "#273344")

    for spec in SPECIES_SPECS:
        sid = spec.species_id
        atlas.register(f"{sid}:dorsal", spec.hex_dorsal)
        atlas.register(f"{sid}:flank", spec.hex_flank)
        atlas.register(f"{sid}:belly", spec.hex_belly)
        atlas.register(f"{sid}:fin", spec.hex_fin)
        atlas.register(f"{sid}:accent", spec.hex_accent)


# ---------------------------------------------------------------------------
# Watertight Low-Poly Geometry Helpers (Zero Single-Sided / Zero Coplanar)
# ---------------------------------------------------------------------------

def ensure_shell_outward_normals(bm: bmesh.types.BMesh, faces: Sequence[bmesh.types.BMFace]) -> float:
    """Ensure a closed watertight shell has positive signed volume (outward normals)."""
    if not faces:
        return 0.0
    bmesh.ops.recalc_face_normals(bm, faces=list(faces))
    vol = 0.0
    for f in faces:
        if len(f.verts) < 3:
            continue
        v0 = f.verts[0].co
        for i in range(1, len(f.verts) - 1):
            v1 = f.verts[i].co
            v2 = f.verts[i + 1].co
            vol += v0.dot(v1.cross(v2)) / 6.0
    if vol < 0.0:
        bmesh.ops.reverse_faces(bm, faces=list(faces))
        vol = -vol
    return vol


def add_beveled_planar_fin(
    bm: bmesh.types.BMesh,
    outline_2d: Sequence[Vec2],
    basis_origin: Vector,
    basis_u: Vector,
    basis_v: Vector,
    basis_n: Vector,
    root_half_thick: float,
    tip_half_thick: float,
    swatch_key: str,
    bone_lock: Optional[str],
    face_swatches: Dict[bmesh.types.BMFace, str],
    face_bone_lock: Dict[bmesh.types.BMFace, Optional[str]],
    root_u_range: Optional[Tuple[float, float]] = None,
) -> List[bmesh.types.BMFace]:
    """
    Build a watertight, softly beveled solid-thickness low-poly fin (zero single-sided planes).
    Tapers thickness from `root_half_thick` near the body seam to `tip_half_thick` at the rim,
    giving crisp low-poly light-catching bevels without thin-edge z-fighting.
    """
    n_pts = len(outline_2d)
    if n_pts < 3:
        return []

    us = [p[0] for p in outline_2d]
    vs = [p[1] for p in outline_2d]
    v_min, v_max = min(vs), max(vs)
    v_span = max(1e-5, v_max - v_min)
    if root_u_range is not None:
        u_min, u_max = root_u_range
    else:
        u_min, u_max = min(us), max(us)
    u_span = max(1e-5, u_max - u_min)

    top_verts: List[bmesh.types.BMVert] = []
    bot_verts: List[bmesh.types.BMVert] = []
    for u, v in outline_2d:
        # Taper smoothly away from root (v near 0 or u near u_min)
        dist_frac = min(1.0, max(0.0, abs(v - v_min) / v_span))
        ht = root_half_thick * (1.0 - 0.65 * dist_frac) + tip_half_thick * (0.65 * dist_frac)
        ht = max(tip_half_thick, ht)
        base_pt = basis_origin + basis_u * u + basis_v * v
        top_verts.append(bm.verts.new(base_pt + basis_n * ht))
        bot_verts.append(bm.verts.new(base_pt - basis_n * ht))

    poly_2d = [Vector((p[0], p[1])) for p in outline_2d]
    tris = tessellate_polygon([poly_2d])
    created: List[bmesh.types.BMFace] = []

    def _add_tri(a: bmesh.types.BMVert, b: bmesh.types.BMVert, c: bmesh.types.BMVert) -> None:
        try:
            f = bm.faces.new((a, b, c))
            f.smooth = False
            face_swatches[f] = swatch_key
            face_bone_lock[f] = bone_lock
            created.append(f)
        except ValueError:
            pass

    for i0, i1, i2 in tris:
        _add_tri(top_verts[i0], top_verts[i1], top_verts[i2])
        _add_tri(bot_verts[i0], bot_verts[i2], bot_verts[i1])

    for i in range(n_pts):
        j = (i + 1) % n_pts
        _add_tri(top_verts[i], bot_verts[i], bot_verts[j])
        _add_tri(top_verts[i], bot_verts[j], top_verts[j])

    ensure_shell_outward_normals(bm, created)
    return created


def add_segmented_medial_fin(
    bm: bmesh.types.BMesh,
    stations: Sequence[Tuple[float, float, float]],
    root_half_thick: float,
    tip_half_thick: float,
    swatch_key: str,
    face_swatches: Dict[bmesh.types.BMFace, str],
    face_bone_lock: Dict[bmesh.types.BMFace, Optional[str]],
) -> List[bmesh.types.BMFace]:
    """
    Build a watertight, beveled, longitudinally segmented medial fin (dorsal or anal)
    from ordered `(y, z_root, z_tip)` stations along the spine.
    Every longitudinal station carries vertices at both root and tip so the fin bends
    smoothly along the spine in 100% sync with the body underneath (zero rigid plank
    drift or clipping during Swim_Loop and Flop_Loop).
    """
    n = len(stations)
    if n < 2:
        return []

    r_pos: List[bmesh.types.BMVert] = []
    r_neg: List[bmesh.types.BMVert] = []
    t_pos: List[bmesh.types.BMVert] = []
    t_neg: List[bmesh.types.BMVert] = []

    for i, (y, zr, zt) in enumerate(stations):
        # Slightly pinch leading & trailing edge thickness for crisp low-poly fin bevels
        end_scale = 0.72 if (i == 0 or i == n - 1) else 1.0
        rh = root_half_thick * end_scale
        th = tip_half_thick * end_scale
        r_pos.append(bm.verts.new(Vector((+rh, y, zr))))
        r_neg.append(bm.verts.new(Vector((-rh, y, zr))))
        t_pos.append(bm.verts.new(Vector((+th, y, zt))))
        t_neg.append(bm.verts.new(Vector((-th, y, zt))))

    created: List[bmesh.types.BMFace] = []

    def _add_tri(a: bmesh.types.BMVert, b: bmesh.types.BMVert, c: bmesh.types.BMVert) -> None:
        try:
            f = bm.faces.new((a, b, c))
            f.smooth = False
            face_swatches[f] = swatch_key
            face_bone_lock[f] = None  # Use exact body spine weights at each vertex y
            created.append(f)
        except ValueError:
            pass

    for i in range(n - 1):
        # +X side wall
        _add_tri(r_pos[i], r_pos[i + 1], t_pos[i + 1])
        _add_tri(r_pos[i], t_pos[i + 1], t_pos[i])
        # -X side wall
        _add_tri(r_neg[i], t_neg[i + 1], r_neg[i + 1])
        _add_tri(r_neg[i], t_neg[i], t_neg[i + 1])
        # Outer tip edge cap
        _add_tri(t_pos[i], t_pos[i + 1], t_neg[i + 1])
        _add_tri(t_pos[i], t_neg[i + 1], t_neg[i])
        # Inner root edge cap (embedded inside body)
        _add_tri(r_pos[i], r_neg[i + 1], r_pos[i + 1])
        _add_tri(r_pos[i], r_neg[i], r_neg[i + 1])

    # Front cap (station 0)
    _add_tri(r_pos[0], t_pos[0], t_neg[0])
    _add_tri(r_pos[0], t_neg[0], r_neg[0])
    # Back cap (station n-1)
    _add_tri(r_pos[n - 1], t_neg[n - 1], t_pos[n - 1])
    _add_tri(r_pos[n - 1], r_neg[n - 1], t_neg[n - 1])

    ensure_shell_outward_normals(bm, created)
    return created


def add_chibi_eye_with_catchlight(
    bm: bmesh.types.BMesh,
    center: Vector,
    out_normal: Vector,
    radius: float,
    iris_swatch: str,
    pupil_swatch: str,
    catchlight_swatch: str,
    face_swatches: Dict[bmesh.types.BMFace, str],
    face_bone_lock: Dict[bmesh.types.BMFace, Optional[str]],
    segments: int = 8,
) -> List[bmesh.types.BMFace]:
    """
    Cute stylized glossy eye dome + crisp raised off-white catchlight gem.
    - Embedded back ring sunk cleanly into the cheek (zero coplanar faces)
    - Oversized glossy dark pupil dome with optional subtle outer rim
    - Watertight mini catchlight gem sunk cleanly into the upper-front quadrant of the eye
      so every fish reads as lively and adorable from 3/4, side, and front views.
    All faces locked 1.0 to Spine_Head.
    """
    n_vec = out_normal.normalized()
    # Local up aligns toward +Z (dorsal); local forward aligns toward -Y (nose)
    world_up = Vector((0.0, 0.0, 1.0)) if abs(n_vec.z) < 0.92 else Vector((0.0, -1.0, 0.0))
    tan_fwd = world_up.cross(n_vec).normalized()
    # Ensure tan_fwd points roughly toward nose (-Y)
    if tan_fwd.y > 0.0:
        tan_fwd = -tan_fwd
    tan_up = n_vec.cross(tan_fwd).normalized()
    if tan_up.z < 0.0:
        tan_up = -tan_up

    r_back = radius * 1.00
    r_rim = radius * 0.94
    r_pupil = radius * 0.68
    d_back = -radius * 0.42
    d_rim = radius * 0.16
    d_pupil = radius * 0.34

    ring_back: List[bmesh.types.BMVert] = []
    ring_rim: List[bmesh.types.BMVert] = []
    ring_pupil: List[bmesh.types.BMVert] = []
    for k in range(segments):
        ang = (2.0 * math.pi * k) / segments
        ca, sa = math.cos(ang), math.sin(ang)
        rad_dir = tan_fwd * ca + tan_up * sa
        ring_back.append(bm.verts.new(center + n_vec * d_back + rad_dir * r_back))
        ring_rim.append(bm.verts.new(center + n_vec * d_rim + rad_dir * r_rim))
        ring_pupil.append(bm.verts.new(center + n_vec * d_pupil + rad_dir * r_pupil))

    v_back_c = bm.verts.new(center + n_vec * (d_back - radius * 0.14))
    v_front_c = bm.verts.new(center + n_vec * (d_pupil + radius * 0.14))

    eye_faces: List[bmesh.types.BMFace] = []

    def add_tri(a: bmesh.types.BMVert, b: bmesh.types.BMVert, c: bmesh.types.BMVert, sw: str, bucket: List[bmesh.types.BMFace]) -> None:
        try:
            f = bm.faces.new((a, b, c))
            f.smooth = False
            face_swatches[f] = sw
            face_bone_lock[f] = "Spine_Head"
            bucket.append(f)
        except ValueError:
            pass

    for k in range(segments):
        kn = (k + 1) % segments
        add_tri(v_back_c, ring_back[kn], ring_back[k], iris_swatch, eye_faces)
        add_tri(ring_back[k], ring_back[kn], ring_rim[kn], iris_swatch, eye_faces)
        add_tri(ring_back[k], ring_rim[kn], ring_rim[k], iris_swatch, eye_faces)
        add_tri(ring_rim[k], ring_rim[kn], ring_pupil[kn], iris_swatch, eye_faces)
        add_tri(ring_rim[k], ring_pupil[kn], ring_pupil[k], iris_swatch, eye_faces)
        add_tri(v_front_c, ring_pupil[k], ring_pupil[kn], pupil_swatch, eye_faces)

    ensure_shell_outward_normals(bm, eye_faces)

    # Subtle crisp off-white catchlight facet embedded in upper-front quadrant of the glossy pupil
    cl_center = center + n_vec * (d_pupil + radius * 0.05) + tan_fwd * (radius * 0.24) + tan_up * (radius * 0.26)
    cl_r = radius * 0.22
    cl_d_out = radius * 0.10
    cl_d_in = -radius * 0.15
    cl_ring = [
        bm.verts.new(cl_center + tan_fwd * cl_r),
        bm.verts.new(cl_center + tan_up * cl_r),
        bm.verts.new(cl_center - tan_fwd * cl_r),
        bm.verts.new(cl_center - tan_up * cl_r),
    ]
    cl_tip = bm.verts.new(cl_center + n_vec * cl_d_out)
    cl_back = bm.verts.new(cl_center + n_vec * cl_d_in)

    cl_faces: List[bmesh.types.BMFace] = []
    for k in range(4):
        kn = (k + 1) % 4
        add_tri(cl_tip, cl_ring[k], cl_ring[kn], catchlight_swatch, cl_faces)
        add_tri(cl_back, cl_ring[kn], cl_ring[k], catchlight_swatch, cl_faces)
    ensure_shell_outward_normals(bm, cl_faces)

    return eye_faces + cl_faces


def add_barbel_cone(
    bm: bmesh.types.BMesh,
    base: Vector,
    tip: Vector,
    r_base: float,
    r_tip: float,
    swatch_key: str,
    face_swatches: Dict[bmesh.types.BMFace, str],
    face_bone_lock: Dict[bmesh.types.BMFace, Optional[str]],
) -> List[bmesh.types.BMFace]:
    axis = tip - base
    if axis.length < 1e-5:
        return []
    a_dir = axis.normalized()
    ref = Vector((0.0, 0.0, 1.0)) if abs(a_dir.z) < 0.9 else Vector((1.0, 0.0, 0.0))
    tu = a_dir.cross(ref).normalized()
    tv = a_dir.cross(tu).normalized()

    segs = 4
    ring0: List[bmesh.types.BMVert] = []
    ring1: List[bmesh.types.BMVert] = []
    for k in range(segs):
        ang = (2.0 * math.pi * k) / segs
        d = tu * math.cos(ang) + tv * math.sin(ang)
        ring0.append(bm.verts.new(base + d * r_base))
        ring1.append(bm.verts.new(tip + d * r_tip))
    vc0 = bm.verts.new(base - a_dir * (r_base * 0.4))
    vc1 = bm.verts.new(tip + a_dir * (r_tip * 0.7))

    faces: List[bmesh.types.BMFace] = []

    def add_tri(a: bmesh.types.BMVert, b: bmesh.types.BMVert, c: bmesh.types.BMVert) -> None:
        try:
            f = bm.faces.new((a, b, c))
            f.smooth = False
            face_swatches[f] = swatch_key
            face_bone_lock[f] = "Spine_Head"
            faces.append(f)
        except ValueError:
            pass

    for k in range(segs):
        kn = (k + 1) % segs
        add_tri(vc0, ring0[kn], ring0[k])
        add_tri(ring0[k], ring0[kn], ring1[kn])
        add_tri(ring0[k], ring1[kn], ring1[k])
        add_tri(vc1, ring1[k], ring1[kn])

    ensure_shell_outward_normals(bm, faces)
    return faces


# ---------------------------------------------------------------------------
# Body Lofting (Nose at Blender -Y, Tail at +Y, 14 Longitudinal Rings)
# ---------------------------------------------------------------------------

def _body_y_bounds(length: float, body_frac: float) -> Tuple[float, float, float]:
    """
    Blender Z-up space with front = -Y:
      y_nose     = -0.45 * L  (maps to Roblox -Z)
      y_body_end = y_nose + body_frac * L
      y_tail     = +0.55 * L  (maps to Roblox +Z)
    """
    y_nose = -0.45 * length
    y_tail = 0.55 * length
    y_body_end = y_nose + body_frac * length
    return (y_nose, y_body_end, y_tail)


def _interp_profile(spec: SpeciesSpec, t: float) -> Tuple[float, float, float]:
    """Smooth Catmull/cosine interpolation of (height_mult, width_mult, z_shift_mult)."""
    pts = spec.profile
    if t <= pts[0][0]:
        return (pts[0][1], pts[0][2], pts[0][3])
    if t >= pts[-1][0]:
        return (pts[-1][1], pts[-1][2], pts[-1][3])
    for i in range(len(pts) - 1):
        t0, h0, w0, z0 = pts[i]
        t1, h1, w1, z1 = pts[i + 1]
        if t0 <= t <= t1:
            u = (t - t0) / max(1e-6, t1 - t0)
            s = u * u * (3.0 - 2.0 * u)
            return (
                h0 + (h1 - h0) * s,
                w0 + (w1 - w0) * s,
                z0 + (z1 - z0) * s,
            )
    return (pts[-1][1], pts[-1][2], pts[-1][3])


def _make_octa_ring_coords(
    y: float,
    half_w: float,
    z_top: float,
    z_bot: float,
    flat_belly: float,
    keel_sharp: float,
) -> List[Vector]:
    """
    8-vertex softly rounded low-poly cross-section (index 0..7):
      0: Dorsal ridge (0, y, z_top)
      1: Right upper flank
      2: Right mid flank
      3: Right lower flank
      4: Ventral ridge (0, y, z_bot)
      5: Left lower flank
      6: Left mid flank
      7: Left upper flank
    """
    z_mid = 0.5 * (z_top + z_bot)
    z_up = z_mid + (z_top - z_mid) * (0.64 - 0.14 * keel_sharp)
    z_lo = z_mid - (z_mid - z_bot) * (0.64 + 0.24 * flat_belly - 0.12 * keel_sharp)
    w_up = half_w * (0.74 - 0.14 * keel_sharp)
    w_lo = half_w * (0.74 + 0.18 * flat_belly - 0.14 * keel_sharp)

    return [
        Vector((0.0, y, z_top)),
        Vector((w_up, y, z_up)),
        Vector((half_w, y, z_mid)),
        Vector((w_lo, y, z_lo)),
        Vector((0.0, y, z_bot)),
        Vector((-w_lo, y, z_lo)),
        Vector((-half_w, y, z_mid)),
        Vector((-w_up, y, z_up)),
    ]


def _pick_body_swatch(spec: SpeciesSpec, band_idx: int, quad_idx: int) -> str:
    """
    Assign crisp 5-role cozy fantasy swatch per face on the 14-ring body:
      quad_idx 0,7 = dorsal top | 1,6 = upper flank | 2,5 = lower flank | 3,4 = bright belly
    """
    sid = spec.species_id
    dorsal = f"{sid}:dorsal"
    flank = f"{sid}:flank"
    belly = f"{sid}:belly"
    accent = f"{sid}:accent"

    if quad_idx in (3, 4):
        return belly

    if spec.pattern == "vertical_bars":
        # Perch: bold crisp dark olive tiger bars across back and mid-flank
        if band_idx in (4, 6, 8, 10) and quad_idx in (0, 7, 1, 6, 2, 5):
            return accent
        if quad_idx in (0, 7):
            return dorsal
        return flank

    if spec.pattern == "lateral_stripe":
        # Minnow / Anchovy / Smelt: clean accent stripe down the mid-flank
        if quad_idx in (0, 7):
            return dorsal
        if quad_idx in (1, 6) and 2 <= band_idx <= 11:
            return accent
        return flank

    if spec.pattern == "ear_spot":
        # Sunfish: crisp cheeky coral ear-flap dot right behind the eye/gill
        if band_idx == 3 and quad_idx in (1, 6):
            return accent
        if quad_idx in (0, 7):
            return dorsal
        return flank

    if spec.pattern == "gill_flap":
        # Bluegill: crisp navy gill-ear dot + warm golden-peach breast contrast
        if band_idx == 3 and quad_idx in (1, 6):
            return accent
        if quad_idx in (0, 7):
            return dorsal
        if quad_idx in (2, 5) and band_idx <= 4:
            return belly
        return flank

    if spec.pattern == "gill_glint":
        # Sardine / Herring: subtle crisp focal accent at the operculum
        if band_idx == 3 and quad_idx in (2, 5):
            return accent
        if quad_idx in (0, 7):
            return dorsal
        return flank

    if spec.pattern == "pebble_saddles":
        # Goby: cozy pebble saddles draped across the dorsal back
        if band_idx in (2, 5, 8, 11) and quad_idx in (0, 7, 1, 6):
            return accent
        if quad_idx in (0, 7):
            return dorsal
        return flank

    if spec.pattern == "carp_ridge":
        # Carp: clean rich chestnut dorsal with warm golden lateral cheek glint
        if quad_idx in (0, 7):
            return dorsal
        if band_idx in (3, 4) and quad_idx in (1, 6):
            return accent
        return flank

    return dorsal if quad_idx in (0, 7) else flank


def write_srgb_vertex_colors(
    mesh: bpy.types.Mesh,
    poly_srgb: Sequence[Tuple[float, float, float, float]],
) -> None:
    """
    Write `Col` BYTE_COLOR attribute on CORNER domain strictly via `.color_srgb`
    (avoiding double linear-gamma darkening) and activate as both active_color and render_color.
    """
    if "Col" in mesh.color_attributes:
        mesh.color_attributes.remove(mesh.color_attributes["Col"])
    col_attr = mesh.color_attributes.new(name="Col", type="BYTE_COLOR", domain="CORNER")
    col_data = col_attr.data
    for poly_idx, poly in enumerate(mesh.polygons):
        srgb = poly_srgb[poly_idx]
        for loop_idx in poly.loop_indices:
            col_data[loop_idx].color_srgb = srgb
    mesh.color_attributes.active_color = col_attr
    for idx, attr in enumerate(mesh.color_attributes):
        if attr.name == "Col":
            mesh.color_attributes.render_color_index = idx
            break


def build_hero_fish_mesh(
    spec: SpeciesSpec,
    atlas: PaletteAtlas,
    mat: bpy.types.Material,
) -> Tuple[bpy.types.Object, Dict[int, str]]:
    """
    Build a watertight, cute chibi flat-shaded hero fish mesh with nose at Blender -Y,
    tail at +Y, dorsal at +Z, 14 body rings (>=3 edge loops per bone seam), beveled fins,
    oversized lower-set glossy eyes with catchlights, palette UVs, and `.color_srgb` Col.
    """
    bm = bmesh.new()
    face_swatches: Dict[bmesh.types.BMFace, str] = {}
    face_bone_lock: Dict[bmesh.types.BMFace, Optional[str]] = {}

    L = spec.length
    H = spec.max_height
    W = spec.max_width
    y_nose, y_body_end, y_tail = _body_y_bounds(L, spec.body_frac)
    body_len = y_body_end - y_nose

    def body_at(t: float) -> Tuple[float, float, float, float]:
        hm, wm, zs = _interp_profile(spec, t)
        y = y_nose + t * body_len
        h_val = H * hm
        hw = 0.5 * W * wm
        z_center = H * zs
        z_top = z_center + h_val * spec.dorsal_bias
        z_bot = z_center - h_val * (1.0 - spec.dorsal_bias)
        return (y, hw, z_top, z_bot)

    # 1. Lofted 14-ring body shell (nose at -Y -> peduncle at +Y)
    rings: List[List[bmesh.types.BMVert]] = []
    for t in BODY_RING_TS:
        y, hw, z_top, z_bot = body_at(t)
        coords = _make_octa_ring_coords(y, hw, z_top, z_bot, spec.flat_belly, spec.keel_sharp)
        rings.append([bm.verts.new(c) for c in coords])

    # Cute soft rounded nose cap (never a needle tip)
    _, _, zt0, zb0 = body_at(0.04)
    z_nose = 0.5 * (zt0 + zb0) + spec.nose_droop * H
    v_nose = bm.verts.new(Vector((0.0, y_nose - spec.overhang_snout * L, z_nose)))

    # Clean peduncle end cap
    _, _, zt_e, zb_e = body_at(0.985)
    v_ped_end = bm.verts.new(Vector((0.0, y_body_end + 0.015 * L, 0.5 * (zt_e + zb_e))))

    body_faces: List[bmesh.types.BMFace] = []
    sid = spec.species_id
    dorsal_sw = f"{sid}:dorsal"
    flank_sw = f"{sid}:flank"
    belly_sw = f"{sid}:belly"
    fin_sw = f"{sid}:fin"
    acc_sw = f"{sid}:accent"

    def add_body_tri(
        a: bmesh.types.BMVert,
        b: bmesh.types.BMVert,
        c: bmesh.types.BMVert,
        sw: str,
        lock: Optional[str] = None,
    ) -> None:
        f = bm.faces.new((a, b, c))
        f.smooth = False
        face_swatches[f] = sw
        face_bone_lock[f] = lock
        body_faces.append(f)

    # Nose cap (locked to Spine_Head so snout never distorts)
    first_ring = rings[0]
    for q in range(8):
        qn = (q + 1) % 8
        sw = dorsal_sw if q in (0, 7) else (belly_sw if q in (3, 4) else flank_sw)
        add_body_tri(v_nose, first_ring[q], first_ring[qn], sw, lock="Spine_Head")

    # 13 bands between the 14 rings
    for r_i in range(len(rings) - 1):
        ra = rings[r_i]
        rb = rings[r_i + 1]
        # Rings ahead of j0 naturally get 1.0 Spine_Head from the continuous weight field
        for q in range(8):
            qn = (q + 1) % 8
            sw = _pick_body_swatch(spec, r_i, q)
            add_body_tri(ra[q], rb[q], rb[qn], sw, lock=None)
            add_body_tri(ra[q], rb[qn], ra[qn], sw, lock=None)

    # Peduncle cap
    last_ring = rings[-1]
    for q in range(8):
        qn = (q + 1) % 8
        sw = dorsal_sw if q in (0, 7) else (belly_sw if q in (3, 4) else flank_sw)
        add_body_tri(v_ped_end, last_ring[qn], last_ring[q], sw, lock=None)

    ensure_shell_outward_normals(bm, body_faces)

    # 2. Exaggerated Beveled Caudal (Tail) Fin (u = +Y backward, v = +Z up, n = +X right)
    # Sunk 0.04*L into peduncle so root never floats or z-fights
    tail_root_y = y_body_end - 0.04 * L
    tail_len = y_tail - tail_root_y
    ch = 0.5 * H * spec.caudal_height
    _, _, zt_c, zb_c = body_at(0.95)
    ped_half_h = max(0.06 * H, 0.42 * (zt_c - zb_c))
    tail_origin = Vector((0.0, tail_root_y, 0.5 * (zt_c + zb_c)))

    if spec.caudal_style == "deep_fork":
        caudal_outline = [
            (0.0, -ped_half_h),
            (tail_len * 0.44, -ch * 0.62),
            (tail_len * 0.96, -ch * 1.02),
            (tail_len * 1.00, -ch * 0.78),
            (tail_len * 0.56, 0.0),
            (tail_len * 1.00, ch * 0.78),
            (tail_len * 0.96, ch * 1.02),
            (tail_len * 0.44, ch * 0.62),
            (0.0, ped_half_h),
        ]
    elif spec.caudal_style == "soft_fork":
        caudal_outline = [
            (0.0, -ped_half_h),
            (tail_len * 0.50, -ch * 0.74),
            (tail_len * 0.96, -ch * 0.96),
            (tail_len * 1.00, -ch * 0.62),
            (tail_len * 0.70, 0.0),
            (tail_len * 1.00, ch * 0.62),
            (tail_len * 0.96, ch * 0.96),
            (tail_len * 0.50, ch * 0.74),
            (0.0, ped_half_h),
        ]
    elif spec.caudal_style == "notched":
        caudal_outline = [
            (0.0, -ped_half_h),
            (tail_len * 0.52, -ch * 0.80),
            (tail_len * 0.96, -ch * 0.94),
            (tail_len * 1.00, -ch * 0.48),
            (tail_len * 0.80, 0.0),
            (tail_len * 1.00, ch * 0.48),
            (tail_len * 0.96, ch * 0.94),
            (tail_len * 0.52, ch * 0.80),
            (0.0, ped_half_h),
        ]
    elif spec.caudal_style == "fan_carp":
        caudal_outline = [
            (0.0, -ped_half_h),
            (tail_len * 0.48, -ch * 0.84),
            (tail_len * 0.94, -ch * 0.96),
            (tail_len * 1.00, -ch * 0.46),
            (tail_len * 0.84, 0.0),
            (tail_len * 1.00, ch * 0.46),
            (tail_len * 0.94, ch * 0.96),
            (tail_len * 0.48, ch * 0.84),
            (0.0, ped_half_h),
        ]
    else:  # "paddle" (Goby broad rounded paddle tail)
        caudal_outline = [
            (0.0, -ped_half_h * 1.05),
            (tail_len * 0.40, -ch * 0.88),
            (tail_len * 0.84, -ch * 0.84),
            (tail_len * 1.00, -ch * 0.38),
            (tail_len * 1.00, ch * 0.38),
            (tail_len * 0.84, ch * 0.84),
            (tail_len * 0.40, ch * 0.88),
            (0.0, ped_half_h * 1.05),
        ]

    add_beveled_planar_fin(
        bm,
        caudal_outline,
        basis_origin=tail_origin,
        basis_u=Vector((0.0, 1.0, 0.0)),
        basis_v=Vector((0.0, 0.0, 1.0)),
        basis_n=Vector((1.0, 0.0, 0.0)),
        root_half_thick=max(0.024, 0.052 * W),
        tip_half_thick=max(0.011, 0.020 * W),
        swatch_key=fin_sw,
        bone_lock=None,  # Smooth continuous spine weights match peduncle 100%
        face_swatches=face_swatches,
        face_bone_lock=face_bone_lock,
    )

    # 3. Sculpted Segmented Dorsal Fin(s) (each station weighted identically to body spine at y)
    def dorsal_station(t_pos: float, extra_z: float) -> Tuple[float, float, float]:
        y_p, _, zt_p, _ = body_at(t_pos)
        zr = zt_p - 0.07 * H
        return (y_p, zr, max(zr + 0.04 * H, zt_p - 0.03 * H + extra_z))

    dh = H * spec.dorsal_height
    fin_root_t = max(0.022, 0.048 * W)
    fin_tip_t = max(0.010, 0.019 * W)

    if spec.dorsal_style == "single":
        stations = [
            dorsal_station(0.34, 0.04 * dh),
            dorsal_station(0.42, 0.94 * dh),
            dorsal_station(0.51, 0.90 * dh),
            dorsal_station(0.60, 0.62 * dh),
            dorsal_station(0.67, 0.14 * dh),
        ]
        add_segmented_medial_fin(
            bm, stations, fin_root_t, fin_tip_t, fin_sw, face_swatches, face_bone_lock,
        )
    elif spec.dorsal_style == "split_spiny":
        # Perch signature: bold spiky front crest + rounded rear dorsal (segmented to curve with spine)
        front_st = [
            dorsal_station(0.24, 0.06 * dh),
            dorsal_station(0.31, 1.02 * dh),
            dorsal_station(0.38, 0.72 * dh),
            dorsal_station(0.45, 0.96 * dh),
            dorsal_station(0.53, 0.22 * dh),
        ]
        rear_st = [
            dorsal_station(0.58, 0.08 * dh),
            dorsal_station(0.65, 0.84 * dh),
            dorsal_station(0.73, 0.74 * dh),
            dorsal_station(0.80, 0.14 * dh),
        ]
        add_segmented_medial_fin(
            bm, front_st, fin_root_t, fin_tip_t, dorsal_sw, face_swatches, face_bone_lock,
        )
        add_segmented_medial_fin(
            bm, rear_st, fin_root_t, fin_tip_t, fin_sw, face_swatches, face_bone_lock,
        )
    elif spec.dorsal_style == "long_scallop":
        # Carp: long graceful gently scalloped dorsal ridge (6 stations for silky S-wave flex)
        stations = [
            dorsal_station(0.32, 0.08 * dh),
            dorsal_station(0.40, 1.04 * dh),
            dorsal_station(0.50, 0.88 * dh),
            dorsal_station(0.61, 0.84 * dh),
            dorsal_station(0.72, 0.72 * dh),
            dorsal_station(0.82, 0.18 * dh),
        ]
        add_segmented_medial_fin(
            bm, stations, fin_root_t, fin_tip_t, fin_sw, face_swatches, face_bone_lock,
        )
    elif spec.dorsal_style == "rounded_cont":
        # Sunfish & Bluegill: continuous rounded panfish fan crest (6 stations)
        stations = [
            dorsal_station(0.28, 0.08 * dh),
            dorsal_station(0.38, 0.90 * dh),
            dorsal_station(0.49, 1.04 * dh),
            dorsal_station(0.60, 0.98 * dh),
            dorsal_station(0.71, 0.82 * dh),
            dorsal_station(0.80, 0.18 * dh),
        ]
        add_segmented_medial_fin(
            bm, stations, fin_root_t, fin_tip_t, fin_sw, face_swatches, face_bone_lock,
        )
    elif spec.dorsal_style == "twin_goby":
        # Goby: twin cute rounded dorsal sails
        d1_st = [
            dorsal_station(0.30, 0.08 * dh),
            dorsal_station(0.37, 0.98 * dh),
            dorsal_station(0.45, 0.86 * dh),
            dorsal_station(0.50, 0.12 * dh),
        ]
        d2_st = [
            dorsal_station(0.55, 0.08 * dh),
            dorsal_station(0.63, 0.90 * dh),
            dorsal_station(0.73, 0.80 * dh),
            dorsal_station(0.80, 0.14 * dh),
        ]
        add_segmented_medial_fin(
            bm, d1_st, fin_root_t, fin_tip_t, fin_sw, face_swatches, face_bone_lock,
        )
        add_segmented_medial_fin(
            bm, d2_st, fin_root_t, fin_tip_t, fin_sw, face_swatches, face_bone_lock,
        )

    # Smelt signature adipose nub fin behind the main dorsal
    if spec.has_adipose:
        ad_h = dh * 0.44
        ad_st = [
            dorsal_station(0.75, 0.08 * ad_h),
            dorsal_station(0.81, ad_h),
            dorsal_station(0.87, 0.22 * ad_h),
        ]
        add_segmented_medial_fin(
            bm, ad_st, max(0.018, 0.036 * W), max(0.010, 0.018 * W), acc_sw,
            face_swatches, face_bone_lock,
        )

    # 4. Segmented Anal Fin (ventral rear, bends in 100% lockstep with spine)
    def ventral_station(t_pos: float, extra_drop: float) -> Tuple[float, float, float]:
        y_p, _, _, zb_p = body_at(t_pos)
        zr = zb_p + 0.07 * H
        return (y_p, zr, min(zr - 0.04 * H, zb_p + 0.03 * H - extra_drop))

    if spec.anal_style == "small":
        ah = H * 0.28
        anal_st = [
            ventral_station(0.66, 0.08 * ah),
            ventral_station(0.74, 0.96 * ah),
            ventral_station(0.83, 0.18 * ah),
        ]
    elif spec.anal_style == "long_low":
        ah = H * 0.25
        anal_st = [
            ventral_station(0.58, 0.08 * ah),
            ventral_station(0.67, 0.96 * ah),
            ventral_station(0.77, 0.80 * ah),
            ventral_station(0.86, 0.16 * ah),
        ]
    else:  # "rounded"
        ah = H * 0.34
        anal_st = [
            ventral_station(0.58, 0.08 * ah),
            ventral_station(0.66, 1.00 * ah),
            ventral_station(0.76, 0.88 * ah),
            ventral_station(0.84, 0.18 * ah),
        ]

    add_segmented_medial_fin(
        bm, anal_st, max(0.020, 0.042 * W), max(0.010, 0.018 * W), fin_sw,
        face_swatches, face_bone_lock,
    )

    # 5. Paired Pectoral Fins (attached cleanly at flank surface, weighted smoothly along y so
    # roots stay 100% glued to body skin and blades flex parallel to the curving flank)
    yp, hwp, ztp, zbp = body_at(0.28)
    z_pec = zbp + 0.30 * (ztp - zbp)
    p_len = L * spec.pectoral_size

    for side in (1.0, -1.0):
        origin = Vector((side * (hwp * 0.90), yp, z_pec))
        if spec.pectoral_style == "broad_splay":
            # Goby signature wide fan-wing pectorals
            bu = Vector((side * 0.90, 0.40, -0.14)).normalized()
            bv = Vector((0.0, 0.34, 0.94)).normalized()
            bn = bu.cross(bv).normalized()
            bv = bn.cross(bu).normalized()
            chord = p_len * 0.68
            p_outline = [
                (-0.06 * p_len, -chord * 0.34),
                (p_len * 0.45, -chord * 0.68),
                (p_len * 0.92, -chord * 0.54),
                (p_len * 1.02, 0.0),
                (p_len * 0.88, chord * 0.52),
                (p_len * 0.40, chord * 0.56),
                (-0.06 * p_len, chord * 0.30),
            ]
        elif spec.pectoral_style == "pointed_long":
            # Bluegill swept pointed pectorals (angled cleanly outward so blade clears concave bends)
            bu = Vector((side * 0.68, 0.70, -0.22)).normalized()
            bv = Vector((0.0, 0.25, 0.97)).normalized()
            bn = bu.cross(bv).normalized()
            bv = bn.cross(bu).normalized()
            chord = p_len * 0.40
            p_outline = [
                (-0.06 * p_len, -chord * 0.32),
                (p_len * 0.34, -chord * 0.46),
                (p_len * 0.66, -chord * 0.44),
                (p_len * 1.02, -chord * 0.06),
                (p_len * 0.66, chord * 0.42),
                (p_len * 0.32, chord * 0.40),
                (-0.06 * p_len, chord * 0.34),
            ]
        elif spec.pectoral_style == "fan_med":
            # Rounded stylized fan pectorals
            bu = Vector((side * 0.74, 0.62, -0.24)).normalized()
            bv = Vector((0.0, 0.26, 0.96)).normalized()
            bn = bu.cross(bv).normalized()
            bv = bn.cross(bu).normalized()
            chord = p_len * 0.54
            p_outline = [
                (-0.06 * p_len, -chord * 0.30),
                (p_len * 0.46, -chord * 0.56),
                (p_len * 0.94, -chord * 0.34),
                (p_len * 1.00, chord * 0.14),
                (p_len * 0.62, chord * 0.50),
                (-0.06 * p_len, chord * 0.32),
            ]
        else:  # "sleek"
            bu = Vector((side * 0.68, 0.69, -0.24)).normalized()
            bv = Vector((0.0, 0.24, 0.97)).normalized()
            bn = bu.cross(bv).normalized()
            bv = bn.cross(bu).normalized()
            chord = p_len * 0.42
            p_outline = [
                (-0.06 * p_len, -chord * 0.28),
                (p_len * 0.50, -chord * 0.44),
                (p_len * 1.00, -chord * 0.04),
                (p_len * 0.60, chord * 0.38),
                (-0.06 * p_len, chord * 0.28),
            ]

        add_beveled_planar_fin(
            bm, p_outline, origin, bu, bv, bn,
            max(0.016, 0.034 * W), max(0.009, 0.015 * W), fin_sw, None,  # Synced to body spine field
            face_swatches, face_bone_lock,
        )

    # 6. Paired Pelvic Fins (ventral mid, angled cleanly outward/downward & synced to body spine field)
    yv, hwv, _, zbv = body_at(0.44)
    v_len = L * spec.pelvic_size
    for side in (1.0, -1.0):
        origin = Vector((side * max(0.025, hwv * 0.46), yv, zbv + 0.04 * H))
        bu = Vector((side * 0.48, 0.58, -0.66)).normalized()
        bv = Vector((side * 0.78, -0.24, 0.58)).normalized()
        bn = bu.cross(bv).normalized()
        bv = bn.cross(bu).normalized()
        chord = v_len * 0.50
        v_outline = [
            (-0.06 * v_len, -chord * 0.28),
            (v_len * 0.54, -chord * 0.50),
            (v_len * 1.00, 0.0),
            (v_len * 0.60, chord * 0.44),
            (-0.06 * v_len, chord * 0.28),
        ]
        add_beveled_planar_fin(
            bm, v_outline, origin, bu, bv, bn,
            max(0.015, 0.028 * W), max(0.009, 0.014 * W), fin_sw, None,  # Synced to body spine field
            face_swatches, face_bone_lock,
        )

    # 7. Balanced Glossy Stylized Eyes with Subtle Off-White Catchlights
    te, w_frac, z_frac = spec.eye_pos
    ye, hwe, zte, zbe = body_at(te)
    z_mid_e = 0.5 * (zte + zbe)
    z_half_e = 0.5 * (zte - zbe)
    z_eye = z_mid_e + z_half_e * z_frac
    eye_r = max(0.055, H * spec.eye_radius)

    if spec.eye_iris_style == "gold_ring":
        iris_sw = "eye:gold"
    elif spec.eye_iris_style == "cream_ring":
        iris_sw = "eye:cream"
    else:
        iris_sw = "eye:pupil"

    for side in (1.0, -1.0):
        eye_center = Vector((side * hwe * w_frac, ye, z_eye))
        if spec.group == "Bottom":
            out_n = Vector((side * 0.68, -0.34, 0.64)).normalized()
        else:
            out_n = Vector((side * 0.90, -0.40, 0.08)).normalized()
        add_chibi_eye_with_catchlight(
            bm,
            center=eye_center,
            out_normal=out_n,
            radius=eye_r,
            iris_swatch=iris_sw,
            pupil_swatch="eye:pupil",
            catchlight_swatch="eye:catchlight",
            face_swatches=face_swatches,
            face_bone_lock=face_bone_lock,
            segments=8,
        )

    # 8. Optional Carp Cute Downward Mouth Barbels
    if spec.has_barbels:
        yb_m, hwb, _, zbb = body_at(0.06)
        for side in (1.0, -1.0):
            base = Vector((side * hwb * 0.58, yb_m - 0.02 * L, zbb + 0.14 * H))
            tip = Vector((side * (hwb * 0.96 + 0.07 * L), yb_m + 0.03 * L, zbb - 0.13 * H))
            add_barbel_cone(
                bm, base, tip, 0.038, 0.015, acc_sw, face_swatches, face_bone_lock,
            )

    # 9. UV Mapping + Collect Face Colors for `.color_srgb` + Bone Locks
    uv_layer = bm.loops.layers.uv.new("UVMap")
    bm.faces.ensure_lookup_table()
    bm.verts.index_update()

    poly_srgb: List[Tuple[float, float, float, float]] = []
    vert_bone_lock: Dict[int, str] = {}

    for f in bm.faces:
        sw = face_swatches.get(f, flank_sw)
        u, v = atlas.get_uv(sw)
        poly_srgb.append(atlas.get_srgb_rgba(sw))
        f.material_index = 0
        f.smooth = False
        for loop in f.loops:
            loop[uv_layer].uv = (u, v)
        b_lock = face_bone_lock.get(f)
        if b_lock is not None:
            for vert in f.verts:
                vert_bone_lock[vert.index] = b_lock

    mesh = bpy.data.meshes.new(f"MESH_Fish_{sid}")
    bm.to_mesh(mesh)
    bm.free()
    mesh.materials.append(mat)
    mesh.update()

    # Write `Col` strictly via `.color_srgb` (zero double-gamma darkening)
    write_srgb_vertex_colors(mesh, poly_srgb)

    obj = bpy.data.objects.new(f"Fish_{sid}", mesh)
    return obj, vert_bone_lock


# ---------------------------------------------------------------------------
# Lightweight Shadow Proxy Builder (4 Silhouette Groups, Nose = -Y)
# ---------------------------------------------------------------------------

def build_shadow_proxy_mesh(
    gspec: ShadowGroupSpec,
    atlas: PaletteAtlas,
    mat: bpy.types.Material,
) -> Tuple[bpy.types.Object, Dict[int, str]]:
    """
    Flattened top-down dark silhouette proxy (~110-160 tris) matching the chibi species group,
    bound to the exact same 4-bone FishRig with nose at Blender -Y.
    """
    bm = bmesh.new()
    face_swatches: Dict[bmesh.types.BMFace, str] = {}
    face_bone_lock: Dict[bmesh.types.BMFace, Optional[str]] = {}

    L = gspec.length
    W = gspec.max_width
    H = gspec.max_height
    y_nose, y_body_end, y_tail = _body_y_bounds(L, gspec.body_frac)
    body_len = y_body_end - y_nose

    # 8 rings along body so shadow proxy bends smoothly across all 4 spine joints
    if gspec.group_id == "Bottom":
        profile = (
            (0.06, 0.72), (0.18, 1.00), (0.34, 0.94), (0.50, 0.76),
            (0.66, 0.56), (0.80, 0.42), (0.91, 0.34), (0.985, 0.28),
        )
    elif gspec.group_id == "Disky":
        profile = (
            (0.06, 0.52), (0.18, 0.88), (0.36, 1.00), (0.54, 0.94),
            (0.70, 0.72), (0.82, 0.46), (0.92, 0.30), (0.985, 0.22),
        )
    elif gspec.group_id == "Slender":
        profile = (
            (0.06, 0.54), (0.18, 0.88), (0.36, 1.00), (0.54, 0.88),
            (0.70, 0.66), (0.82, 0.44), (0.92, 0.30), (0.985, 0.22),
        )
    else:  # Oval
        profile = (
            (0.06, 0.54), (0.18, 0.88), (0.36, 1.00), (0.54, 0.90),
            (0.70, 0.66), (0.82, 0.44), (0.92, 0.30), (0.985, 0.22),
        )

    rings: List[List[bmesh.types.BMVert]] = []
    for t, wm in profile:
        y = y_nose + t * body_len
        hw = 0.5 * W * wm
        hh = 0.5 * H * (0.45 + 0.55 * wm)
        rings.append([
            bm.verts.new(Vector((0.0, y, hh))),
            bm.verts.new(Vector((hw, y, 0.0))),
            bm.verts.new(Vector((0.0, y, -hh))),
            bm.verts.new(Vector((-hw, y, 0.0))),
        ])

    v_nose = bm.verts.new(Vector((0.0, y_nose, 0.0)))
    v_end = bm.verts.new(Vector((0.0, y_body_end + 0.015 * L, 0.0)))
    body_faces: List[bmesh.types.BMFace] = []

    def add_tri(a: bmesh.types.BMVert, b: bmesh.types.BMVert, c: bmesh.types.BMVert, lock: Optional[str] = None) -> None:
        f = bm.faces.new((a, b, c))
        f.smooth = False
        face_swatches[f] = "shadow:dark"
        face_bone_lock[f] = lock
        body_faces.append(f)

    for q in range(4):
        qn = (q + 1) % 4
        add_tri(v_nose, rings[0][q], rings[0][qn], lock="Spine_Head")
    for r_i in range(len(rings) - 1):
        ra, rb = rings[r_i], rings[r_i + 1]
        for q in range(4):
            qn = (q + 1) % 4
            add_tri(ra[q], rb[q], rb[qn])
            add_tri(ra[q], rb[qn], ra[qn])
    for q in range(4):
        qn = (q + 1) % 4
        add_tri(v_end, rings[-1][qn], rings[-1][q])

    ensure_shell_outward_normals(bm, body_faces)

    # Top-down visible horizontal tail silhouette (sunk into peduncle)
    tail_root_y = y_body_end - 0.04 * L
    tail_len = y_tail - tail_root_y
    half_span = 0.52 * W if gspec.caudal_style != "paddle" else 0.44 * W
    ped_w = 0.14 * W

    if gspec.caudal_style == "deep_fork":
        tail_outline = [
            (0.0, -ped_w), (tail_len * 0.96, -half_span),
            (tail_len * 0.56, 0.0), (tail_len * 0.96, half_span), (0.0, ped_w),
        ]
    elif gspec.caudal_style == "soft_fork":
        tail_outline = [
            (0.0, -ped_w), (tail_len * 0.96, -half_span * 0.92),
            (tail_len * 0.72, 0.0), (tail_len * 0.96, half_span * 0.92), (0.0, ped_w),
        ]
    elif gspec.caudal_style == "notched":
        tail_outline = [
            (0.0, -ped_w), (tail_len * 0.94, -half_span * 0.90),
            (tail_len * 0.80, 0.0), (tail_len * 0.94, half_span * 0.90), (0.0, ped_w),
        ]
    else:  # paddle
        tail_outline = [
            (0.0, -ped_w), (tail_len * 0.48, -half_span * 0.95),
            (tail_len * 0.96, -half_span * 0.74), (tail_len * 1.00, 0.0),
            (tail_len * 0.96, half_span * 0.74), (tail_len * 0.48, half_span * 0.95), (0.0, ped_w),
        ]

    add_beveled_planar_fin(
        bm,
        tail_outline,
        basis_origin=Vector((0.0, tail_root_y, 0.0)),
        basis_u=Vector((0.0, 1.0, 0.0)),
        basis_v=Vector((1.0, 0.0, 0.0)),
        basis_n=Vector((0.0, 0.0, 1.0)),
        root_half_thick=0.040,
        tip_half_thick=0.022,
        swatch_key="shadow:fin",
        bone_lock=None,  # Synced to continuous spine weight field
        face_swatches=face_swatches,
        face_bone_lock=face_bone_lock,
    )

    # Top-down visible horizontal pectoral wing fins
    yp = y_nose + 0.28 * body_len
    span = gspec.pectoral_span
    chord = gspec.pectoral_chord
    for side in (1.0, -1.0):
        origin = Vector((side * (0.34 * W), yp, -0.02))
        p_outline = [
            (0.0, -chord * 0.42),
            (span * 0.56, chord * 0.04),
            (span * 1.00, chord * 0.56),
            (span * 0.44, chord * 0.68),
            (0.0, chord * 0.36),
        ]
        add_beveled_planar_fin(
            bm,
            p_outline,
            basis_origin=origin,
            basis_u=Vector((side, 0.0, 0.0)),
            basis_v=Vector((0.0, 1.0, 0.0)),
            basis_n=Vector((0.0, 0.0, 1.0)),
            root_half_thick=0.032,
            tip_half_thick=0.018,
            swatch_key="shadow:fin",
            bone_lock=None,  # Synced to continuous spine weight field
            face_swatches=face_swatches,
            face_bone_lock=face_bone_lock,
        )

    uv_layer = bm.loops.layers.uv.new("UVMap")
    bm.faces.ensure_lookup_table()
    bm.verts.index_update()

    poly_srgb: List[Tuple[float, float, float, float]] = []
    vert_bone_lock: Dict[int, str] = {}
    for f in bm.faces:
        sw = face_swatches.get(f, "shadow:dark")
        u, v = atlas.get_uv(sw)
        poly_srgb.append(atlas.get_srgb_rgba(sw))
        f.material_index = 0
        f.smooth = False
        for loop in f.loops:
            loop[uv_layer].uv = (u, v)
        b_lock = face_bone_lock.get(f)
        if b_lock is not None:
            for vert in f.verts:
                vert_bone_lock[vert.index] = b_lock

    mesh = bpy.data.meshes.new(f"MESH_Shadow_{gspec.group_id}")
    bm.to_mesh(mesh)
    bm.free()
    mesh.materials.append(mat)
    mesh.update()
    write_srgb_vertex_colors(mesh, poly_srgb)

    obj = bpy.data.objects.new(f"Shadow_{gspec.group_id}", mesh)
    return obj, vert_bone_lock


# ---------------------------------------------------------------------------
# Automated Mesh & Skinning QA Gate
# ---------------------------------------------------------------------------

def verify_mesh_hygiene(obj: bpy.types.Object, tri_cap: int) -> Dict[str, object]:
    mesh = obj.data
    assert isinstance(mesh, bpy.types.Mesh)

    bm = bmesh.new()
    bm.from_mesh(mesh)
    bmesh.ops.triangulate(bm, faces=bm.faces[:])
    bm.to_mesh(mesh)

    non_manifold = sum(1 for e in bm.edges if not e.is_manifold)
    loose_verts = sum(1 for v in bm.verts if len(v.link_edges) == 0)
    zero_area = sum(1 for f in bm.faces if f.calc_area() < 1e-7)
    tri_count = len(bm.faces)
    vert_count = len(bm.verts)
    signed_vol = bm.calc_volume(signed=True)
    bm.free()

    xs = [v.co.x for v in mesh.vertices]
    ys = [v.co.y for v in mesh.vertices]
    zs = [v.co.z for v in mesh.vertices]
    dims = (round(max(xs) - min(xs), 4), round(max(ys) - min(ys), 4), round(max(zs) - min(zs), 4))

    # Verify strict weight normalization & max 4 influences per vertex
    max_influences = 0
    unnormalized_verts = 0
    for v in mesh.vertices:
        n_inf = len(v.groups)
        if n_inf > max_influences:
            max_influences = n_inf
        w_sum = sum(g.weight for g in v.groups)
        if n_inf == 0 or abs(w_sum - 1.0) > 1e-3:
            unnormalized_verts += 1

    if non_manifold != 0:
        raise RuntimeError(f"{obj.name}: non-manifold edges detected ({non_manifold})")
    if loose_verts != 0:
        raise RuntimeError(f"{obj.name}: loose vertices detected ({loose_verts})")
    if zero_area != 0:
        raise RuntimeError(f"{obj.name}: zero-area degenerate faces detected ({zero_area})")
    if signed_vol <= 0.0:
        raise RuntimeError(f"{obj.name}: inverted/non-positive signed volume ({signed_vol:.5f})")
    if tri_count > tri_cap:
        raise RuntimeError(f"{obj.name}: tri count {tri_count} exceeds cap {tri_cap}")
    if max_influences > 4:
        raise RuntimeError(f"{obj.name}: vertex exceeds max 4 bone influences ({max_influences})")
    if unnormalized_verts != 0:
        raise RuntimeError(f"{obj.name}: {unnormalized_verts} unnormalized vertices")

    return {
        "triangles": tri_count,
        "vertices": vert_count,
        "non_manifold_edges": non_manifold,
        "loose_vertices": loose_verts,
        "zero_area_faces": zero_area,
        "signed_volume": round(signed_vol, 6),
        "dimensions_xyz_studs": list(dims),
        "blender_y_bounds": [round(min(ys), 4), round(max(ys), 4)],
        "roblox_z_bounds_expected": [round(min(ys), 4), round(max(ys), 4)],  # Nose at -Z, Tail at +Z
        "has_uv": len(mesh.uv_layers) > 0,
        "has_vcol": "Col" in mesh.color_attributes,
        "max_bone_influences": max_influences,
        "unnormalized_vertices": unnormalized_verts,
    }


# ---------------------------------------------------------------------------
# Shared 4-Bone Spine Armature & Biomechanical Actions (Blender 5.3 Slotted)
# ---------------------------------------------------------------------------

def _spine_joint_ys(length: float) -> Tuple[float, float, float, float, float]:
    """
    5 joint Y positions along the fish spine in Blender space (nose = -Y -> tail = +Y):
      j0 = -0.26 * L  (Spine_Head head)
      j1 = -0.02 * L  (Spine_Head tail / Spine_Mid head)
      j2 = +0.20 * L  (Spine_Mid tail  / Spine_Tail head)
      j3 = +0.38 * L  (Spine_Tail tail / Tail_Fin head)
      j4 = +0.55 * L  (Tail_Fin tail)
    """
    return (-0.26 * length, -0.02 * length, 0.20 * length, 0.38 * length, 0.55 * length)


def build_fish_armature(rig_name: str, length: float, collection: bpy.types.Collection) -> bpy.types.Object:
    arm_data = bpy.data.armatures.new(f"ARM_{rig_name}")
    arm_obj = bpy.data.objects.new(rig_name, arm_data)
    collection.objects.link(arm_obj)

    bpy.context.view_layer.objects.active = arm_obj
    bpy.ops.object.mode_set(mode="EDIT")

    j0, j1, j2, j3, j4 = _spine_joint_ys(length)
    spans = (
        ("Spine_Head", None,         j0, j1),
        ("Spine_Mid",  "Spine_Head", j1, j2),
        ("Spine_Tail", "Spine_Mid",  j2, j3),
        ("Tail_Fin",   "Spine_Tail", j3, j4),
    )

    ebones = arm_data.edit_bones
    created: Dict[str, bpy.types.EditBone] = {}
    for bname, parent_name, y_head, y_tail in spans:
        eb = ebones.new(bname)
        eb.head = Vector((0.0, y_head, 0.0))
        eb.tail = Vector((0.0, y_tail, 0.0))
        eb.use_deform = True
        # Align local +Z strictly to world +Z (dorsal up):
        # local +Z = yaw axis, local +Y = bone/roll axis, local +X = pitch axis
        eb.align_roll(Vector((0.0, 0.0, 1.0)))
        if parent_name is not None:
            eb.parent = created[parent_name]
            eb.use_connect = True
        created[bname] = eb

    bpy.ops.object.mode_set(mode="OBJECT")

    bone_list = [b.name for b in arm_data.bones]
    assert bone_list == list(BONE_NAMES), f"{rig_name}: unexpected bones {bone_list}"
    return arm_obj


def bind_spine_weights(
    mesh_obj: bpy.types.Object,
    arm_obj: bpy.types.Object,
    length: float,
    vert_bone_lock: Dict[int, str],
) -> None:
    """
    Continuous, C0-smooth longitudinal spine weight field along -Y -> +Y shared
    identically by the body torso AND all fins (dorsal, anal, caudal, pectoral, pelvic),
    so every fin moves in 100% lockstep with the underlying body without drifting or clipping.
    Only rigid facial details (eyes, catchlights, barbels, nose tip, y <= j0) lock 1.0 to Spine_Head.
    """
    j0, j1, j2, j3, j4 = _spine_joint_ys(length)
    bone_centers = {
        "Spine_Head": 0.5 * (j0 + j1) - 0.08 * length,
        "Spine_Mid":  0.5 * (j1 + j2),
        "Spine_Tail": 0.5 * (j2 + j3),
        "Tail_Fin":   0.5 * (j3 + j4),
    }
    sigma = 0.155 * length

    def _smoothstep(edge0: float, edge1: float, x: float) -> float:
        t = max(0.0, min(1.0, (x - edge0) / max(1e-6, edge1 - edge0)))
        return t * t * (3.0 - 2.0 * t)

    vgroups: Dict[str, bpy.types.VertexGroup] = {}
    for bname in BONE_NAMES:
        vgroups[bname] = mesh_obj.vertex_groups.new(name=bname)

    mesh = mesh_obj.data
    assert isinstance(mesh, bpy.types.Mesh)

    for v in mesh.vertices:
        locked = vert_bone_lock.get(v.index)
        if locked is not None and locked in vgroups:
            vgroups[locked].add([v.index], 1.0, "REPLACE")
            continue

        y = v.co.y
        if y <= j0:
            vgroups["Spine_Head"].add([v.index], 1.0, "REPLACE")
            continue
        if y >= j4:
            vgroups["Tail_Fin"].add([v.index], 1.0, "REPLACE")
            continue

        # Smooth ramp from 100% Spine_Head at y <= j0 so there is zero weight jump at the shoulder
        body_ramp = _smoothstep(j0, j0 + 0.14 * length, y)
        tail_ramp = _smoothstep(j4 - 0.10 * length, j4, y)

        raw: Dict[str, float] = {}
        for bname in BONE_NAMES:
            dy = y - bone_centers[bname]
            w = math.exp(-0.5 * (dy / sigma) ** 2)
            if bname != "Spine_Head":
                w *= body_ramp
            if bname != "Tail_Fin":
                w *= (1.0 - tail_ramp)
            raw[bname] = w

        total = sum(raw.values())
        if total <= 1e-9:
            vgroups["Spine_Mid"].add([v.index], 1.0, "REPLACE")
        else:
            for bname, w in raw.items():
                wn = w / total
                if wn >= 0.005:
                    vgroups[bname].add([v.index], wn, "REPLACE")

    # Parent and run strict weight hygiene operators (Auto Normalize, Limit 4, Clean 0.001, Normalize All)
    bpy.context.scene.tool_settings.use_auto_normalize = True
    bpy.ops.object.select_all(action="DESELECT")
    mesh_obj.select_set(True)
    bpy.context.view_layer.objects.active = mesh_obj
    bpy.ops.object.vertex_group_limit_total(group_select_mode="ALL", limit=4)
    bpy.ops.object.vertex_group_clean(group_select_mode="ALL", limit=0.001, keep_single=True)
    bpy.ops.object.vertex_group_normalize_all(group_select_mode="ALL", lock_active=False)
    bpy.ops.object.select_all(action="DESELECT")

    mesh_obj.parent = arm_obj
    mod = mesh_obj.modifiers.new(name="Armature", type="ARMATURE")
    mod.object = arm_obj
    mod.use_vertex_groups = True


def reset_pose_to_identity(arm_obj: bpy.types.Object) -> None:
    bpy.context.scene.frame_set(0)
    for pb in arm_obj.pose.bones:
        pb.rotation_mode = "XYZ"
        pb.location = Vector((0.0, 0.0, 0.0))
        pb.rotation_euler = Euler((0.0, 0.0, 0.0), "XYZ")
        pb.rotation_quaternion = (1.0, 0.0, 0.0, 0.0)
        pb.scale = Vector((1.0, 1.0, 1.0))
    bpy.context.view_layer.update()


def verify_pose_identity(arm_obj: bpy.types.Object) -> bool:
    ident = Matrix.Identity(4)
    for pb in arm_obj.pose.bones:
        diff = sum(abs(pb.matrix_basis[r][c] - ident[r][c]) for r in range(4) for c in range(4))
        if diff > 1e-5:
            return False
    return True


def _get_slot_fcurves(action: bpy.types.Action, slot) -> List[bpy.types.FCurve]:
    bag = anim_utils.action_get_channelbag_for_slot(action, slot)
    if bag is not None:
        return list(bag.fcurves)
    return []


def _apply_analytic_hermite_bezier(
    action: bpy.types.Action,
    slot,
    key_frames: Sequence[int],
    deriv_fn: Callable[[str, int, float], float],
) -> Tuple[int, int]:
    """
    Assign exact cubic Hermite BEZIER handles using analytical derivatives so every
    curve loops seamlessly without kinks, drift, or duplicate end frames.
    """
    fcurves = _get_slot_fcurves(action, slot)
    rot_curves = 0
    min_kfs = 9999

    for fc in fcurves:
        dp = fc.data_path
        if "rotation_euler" not in dp:
            raise RuntimeError(f"Non-rotation curve found in {action.name}: {dp}")
        bname = dp.split('"')[1]
        axis_idx = fc.array_index
        rot_curves += 1

        kps = fc.keyframe_points
        n = len(kps)
        min_kfs = min(min_kfs, n)
        for i in range(n):
            kp = kps[i]
            kp.interpolation = "BEZIER"
            kp.handle_left_type = "FREE"
            kp.handle_right_type = "FREE"

            f_cur = kp.co.x
            v_cur = kp.co.y
            slope = deriv_fn(bname, axis_idx, f_cur)

            dt_l = (f_cur - kps[i - 1].co.x) if i > 0 else (kps[1].co.x - f_cur)
            dt_r = (kps[i + 1].co.x - f_cur) if i < n - 1 else (f_cur - kps[i - 1].co.x)
            kp.handle_left = Vector((f_cur - dt_l / 3.0, v_cur - slope * (dt_l / 3.0)))
            kp.handle_right = Vector((f_cur + dt_r / 3.0, v_cur + slope * (dt_r / 3.0)))

        fc.update()

    if rot_curves != len(BONE_NAMES) * 3:
        raise RuntimeError(f"{action.name}: expected {len(BONE_NAMES)*3} rotation curves, got {rot_curves}")
    return rot_curves, (0 if min_kfs == 9999 else min_kfs)


def _get_or_create_shared_action(act_name: str, arm_obj: bpy.types.Object):
    act = bpy.data.actions.get(act_name)
    if act is None:
        act = bpy.data.actions.new(name=act_name)
        act.use_fake_user = True
    slot = None
    for s in act.slots:
        if s.name_display == arm_obj.name:
            slot = s
            break
    if slot is None:
        slot = act.slots.new(id_type="OBJECT", name=arm_obj.name)
    return act, slot


def _eval_periodic_catmull(
    samples: Sequence[Tuple[float, float]],
    period: float,
    t: float,
) -> Tuple[float, float]:
    """
    Evaluate a C1 periodic cubic Hermite spline defined by (t_i, val_i) knots on [0, period).
    Returns (value, derivative_wrt_t). Guarantees seamless wrap and crisp asymmetric timing.
    """
    u = t % period
    n = len(samples)
    # Find segment [i, i+1]
    seg_i = n - 1
    for i in range(n):
        t0 = samples[i][0]
        t1 = samples[(i + 1) % n][0]
        if i < n - 1:
            if t0 <= u < t1:
                seg_i = i
                break
        else:
            if u >= t0 or u < t1:
                seg_i = i
                break

    def _knot(k: int) -> Tuple[float, float]:
        idx = k % n
        wrap = (k // n) * period
        return (samples[idx][0] + wrap, samples[idx][1])

    tm1, vm1 = _knot(seg_i - 1)
    t0, v0 = _knot(seg_i)
    t1, v1 = _knot(seg_i + 1)
    t2, v2 = _knot(seg_i + 2)

    if seg_i == n - 1 and u < samples[0][0]:
        u += period

    dt = max(1e-6, t1 - t0)
    m0 = (v1 - vm1) / max(1e-6, t1 - tm1)
    m1 = (v2 - v0) / max(1e-6, t2 - t0)

    s = (u - t0) / dt
    s2 = s * s
    s3 = s2 * s

    h00 = 2.0 * s3 - 3.0 * s2 + 1.0
    h10 = s3 - 2.0 * s2 + s
    h01 = -2.0 * s3 + 3.0 * s2
    h11 = s3 - s2

    val = h00 * v0 + h10 * dt * m0 + h01 * v1 + h11 * dt * m1

    dh00 = (6.0 * s2 - 6.0 * s) / dt
    dh10 = 3.0 * s2 - 4.0 * s + 1.0
    dh01 = (-6.0 * s2 + 6.0 * s) / dt
    dh11 = 3.0 * s2 - 2.0 * s

    dval = dh00 * v0 + dh10 * m0 + dh01 * v1 + dh11 * m1
    return (val, dval)


def create_rotation_only_actions(
    arm_obj: bpy.types.Object,
    group_id: str,
    species_nuance: float = 1.0,
) -> Dict[str, Dict[str, object]]:
    """
    Build strictly rotation-only, seamless exact-frame animations on two shared Slotted Actions:
      1. `Swim_Loop` (frames 1..30 = 1.0s @ 30 FPS): horizontal yaw-only BCF traveling S-wave.
      2. `Flop_Loop` (frames 1..24 = 0.8s @ 30 FPS): biomechanical C-start struggle:
         compressed anticipation coil (f1-5) -> explosive asymmetric multi-axis snap (f6-12) ->
         asymmetric counter-rebound & recoil (f13-24) with trailing Spine_Tail & Tail_Fin whip.
    """
    if arm_obj.animation_data is None:
        arm_obj.animation_data_create()
    anim_data = arm_obj.animation_data

    for tr in list(anim_data.nla_tracks):
        anim_data.nla_tracks.remove(tr)

    for pb in arm_obj.pose.bones:
        pb.rotation_mode = "XYZ"

    # ---- 1. BCF Swim_Loop (exact frames 1..30, zero duplicate frame 31) ----
    profile = BCF_SWIM_PROFILES.get(group_id, BCF_SWIM_PROFILES["Oval"])
    amps_deg: Dict[str, float] = profile["amps_deg"]  # type: ignore[assignment]
    phases_deg: Dict[str, float] = profile["phases_deg"]  # type: ignore[assignment]

    swim_amps = {b: math.radians(amps_deg[b] * species_nuance) for b in BONE_NAMES}
    swim_phases = {b: math.radians(phases_deg[b]) for b in BONE_NAMES}
    omega_swim = (2.0 * math.pi) / float(SWIM_FRAMES)
    swim_key_frames = list(range(1, SWIM_FRAMES, 2)) + [SWIM_FRAMES]

    def eval_swim_frame(bname: str, frame: float) -> Vec3:
        phi = omega_swim * (frame - 1.0)
        yaw = swim_amps[bname] * math.sin(phi + swim_phases[bname])
        return (0.0, 0.0, yaw)

    def deriv_swim_frame(bname: str, axis_idx: int, frame: float) -> float:
        if axis_idx != 2:
            return 0.0
        phi = omega_swim * (frame - 1.0)
        return swim_amps[bname] * omega_swim * math.cos(phi + swim_phases[bname])

    reset_pose_to_identity(arm_obj)
    act_swim, slot_swim = _get_or_create_shared_action("Swim_Loop", arm_obj)
    anim_data.action = act_swim
    anim_data.action_slot = slot_swim

    for frame in swim_key_frames:
        for bname in BONE_NAMES:
            pb = arm_obj.pose.bones[bname]
            rx, ry, rz = eval_swim_frame(bname, float(frame))
            pb.rotation_euler = Euler((rx, ry, rz), "XYZ")
            pb.keyframe_insert(data_path="rotation_euler", frame=frame)

    swim_curves, swim_kfs = _apply_analytic_hermite_bezier(
        act_swim, slot_swim, swim_key_frames, deriv_swim_frame
    )

    track_swim = anim_data.nla_tracks.new()
    track_swim.name = "Swim_Loop"
    strip_swim = track_swim.strips.new("Swim_Loop", start=1, action=act_swim)
    strip_swim.action_frame_start = 1.0
    strip_swim.action_frame_end = float(SWIM_FRAMES)
    strip_swim.extrapolation = "NOTHING"
    if hasattr(strip_swim, "action_slot"):
        strip_swim.action_slot = slot_swim

    anim_data.action = None
    reset_pose_to_identity(arm_obj)

    info_swim: Dict[str, object] = {
        "frames": SWIM_FRAMES,
        "frame_range": [1, SWIM_FRAMES],
        "duration_sec": round(SWIM_FRAMES / FPS, 3),
        "archetype_bcf_profile": profile["style"],
        "keyframes_per_curve": swim_kfs,
        "interpolation": "BEZIER",
        "rotation_only_curves": swim_curves,
    }

    # ---- 2. C-Start Flop_Loop (exact frames 1..24 = 0.8s, rotation-only) ----
    # Periodic knots on u in [0, 24):
    #   u=0..4  : Short taut anticipation coil to +side (C-curl windup)
    #   u=4..10 : Explosive asymmetric snap across center to -side (peak slap at u=9.5)
    #   u=10..17: Secondary asymmetric counter-rebound to +side (peak at u=16, ~72% energy)
    #   u=17..24: Quick drop & recoil setting up the next anticipation coil
    P_FLOP = float(FLOP_FRAMES)
    yaw_knots = (
        (0.0,  0.32),   # Starting coil
        (4.0,  0.88),   # Tight anticipation C-coil peak
        (9.5, -1.00),   # Explosive asymmetric primary C-snap
        (16.0, 0.72),   # Secondary counter-slap
        (20.5, -0.34),  # Quick recoil dip
    )
    pitch_knots = (
        (0.0,  -0.25),  # Tucked ventral anticipation
        (4.5,  -0.78),  # Deep dorsal-ventral coil compression
        (9.5,   1.00),  # Explosive upward arch during snap
        (15.5, -0.62),  # Slap rebound tuck
        (20.5,  0.48),  # Mini recovery arch
    )
    roll_knots = (
        (0.0,   0.45),  # Resting slightly on right flank
        (4.5,   0.92),  # Rolled hard into coil
        (10.0, -1.00),  # Slapped over onto opposite flank
        (16.5,  0.76),  # Asymmetric counter-tilt
        (21.0, -0.22),  # Settling back toward coil
    )

    flop_yaws = {
        "Spine_Head": math.radians(15.0),
        "Spine_Mid":  math.radians(28.0),
        "Spine_Tail": math.radians(40.0),
        "Tail_Fin":   math.radians(50.0),
    }
    flop_pitches = {
        "Spine_Head": math.radians(13.0),
        "Spine_Mid":  math.radians(20.0),
        "Spine_Tail": math.radians(15.0),
        "Tail_Fin":   math.radians(11.0),
    }
    flop_rolls = {
        "Spine_Head": math.radians(40.0),
        "Spine_Mid":  math.radians(18.0),
        "Spine_Tail": math.radians(9.0),
        "Tail_Fin":   math.radians(4.0),
    }
    # Overlapping tail follow-through lags (in frames behind Spine_Head/Spine_Mid)
    flop_lag_frames = {
        "Spine_Head": 0.0,
        "Spine_Mid":  0.5,
        "Spine_Tail": 1.6,
        "Tail_Fin":   2.8,
    }

    flop_key_frames = list(range(1, FLOP_FRAMES, 2)) + [FLOP_FRAMES]

    def eval_flop_frame(bname: str, frame: float) -> Vec3:
        u = (frame - 1.0) - flop_lag_frames[bname]
        p_val, _ = _eval_periodic_catmull(pitch_knots, P_FLOP, u)
        r_val, _ = _eval_periodic_catmull(roll_knots, P_FLOP, u)
        y_val, _ = _eval_periodic_catmull(yaw_knots, P_FLOP, u)
        return (
            flop_pitches[bname] * p_val,
            flop_rolls[bname] * r_val,
            flop_yaws[bname] * y_val,
        )

    def deriv_flop_frame(bname: str, axis_idx: int, frame: float) -> float:
        u = (frame - 1.0) - flop_lag_frames[bname]
        if axis_idx == 0:
            _, dp = _eval_periodic_catmull(pitch_knots, P_FLOP, u)
            return flop_pitches[bname] * dp
        if axis_idx == 1:
            _, dr = _eval_periodic_catmull(roll_knots, P_FLOP, u)
            return flop_rolls[bname] * dr
        _, dy = _eval_periodic_catmull(yaw_knots, P_FLOP, u)
        return flop_yaws[bname] * dy

    reset_pose_to_identity(arm_obj)
    act_flop, slot_flop = _get_or_create_shared_action("Flop_Loop", arm_obj)
    anim_data.action = act_flop
    anim_data.action_slot = slot_flop

    for frame in flop_key_frames:
        for bname in BONE_NAMES:
            pb = arm_obj.pose.bones[bname]
            rx, ry, rz = eval_flop_frame(bname, float(frame))
            pb.rotation_euler = Euler((rx, ry, rz), "XYZ")
            pb.keyframe_insert(data_path="rotation_euler", frame=frame)

    flop_curves, flop_kfs = _apply_analytic_hermite_bezier(
        act_flop, slot_flop, flop_key_frames, deriv_flop_frame
    )

    track_flop = anim_data.nla_tracks.new()
    track_flop.name = "Flop_Loop"
    strip_flop = track_flop.strips.new("Flop_Loop", start=1, action=act_flop)
    strip_flop.action_frame_start = 1.0
    strip_flop.action_frame_end = float(FLOP_FRAMES)
    strip_flop.extrapolation = "NOTHING"
    if hasattr(strip_flop, "action_slot"):
        strip_flop.action_slot = slot_flop

    anim_data.action = None
    reset_pose_to_identity(arm_obj)

    info_flop: Dict[str, object] = {
        "frames": FLOP_FRAMES,
        "frame_range": [1, FLOP_FRAMES],
        "duration_sec": round(FLOP_FRAMES / FPS, 3),
        "style": "c_start_asymmetric_struggle",
        "keyframes_per_curve": flop_kfs,
        "interpolation": "BEZIER",
        "rotation_only_curves": flop_curves,
    }
    return {"Swim_Loop": info_swim, "Flop_Loop": info_flop}


# ---------------------------------------------------------------------------
# Transform Application, Roblox FBX Export & Round-Trip Verification
# ---------------------------------------------------------------------------

def apply_all_transforms(objs: Sequence[bpy.types.Object]) -> None:
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    bpy.ops.object.select_all(action="DESELECT")


def export_rigged_fbx(
    arm_obj: bpy.types.Object,
    mesh_obj: bpy.types.Object,
    out_path: str,
    global_scale: float,
) -> None:
    os.makedirs(os.path.dirname(out_path), exist_ok=True)
    reset_pose_to_identity(arm_obj)
    assert verify_pose_identity(arm_obj), f"{arm_obj.name}: pose bones not at identity before export!"

    bpy.ops.object.select_all(action="DESELECT")
    arm_obj.select_set(True)
    mesh_obj.select_set(True)
    bpy.context.view_layer.objects.active = arm_obj

    bpy.ops.export_scene.fbx(
        filepath=out_path,
        use_selection=True,
        global_scale=global_scale,
        apply_unit_scale=True,
        apply_scale_options="FBX_SCALE_ALL",
        axis_forward="-Z",
        axis_up="Y",
        object_types={"ARMATURE", "MESH"},
        use_mesh_modifiers=False,
        mesh_smooth_type="FACE",
        use_tspace=False,
        add_leaf_bones=False,
        use_armature_deform_only=True,
        primary_bone_axis="Y",
        secondary_bone_axis="X",
        bake_anim=True,
        bake_anim_use_all_bones=True,
        bake_anim_use_nla_strips=True,
        bake_anim_use_all_actions=False,
        bake_anim_force_startend_keying=True,
        bake_anim_step=1.0,
        bake_anim_simplify_factor=0.0,
        path_mode="COPY",
        embed_textures=True,
    )
    bpy.ops.object.select_all(action="DESELECT")


def verify_fbx_roundtrip(fbx_path: str) -> Dict[str, object]:
    """
    Re-import an exported FBX into an isolated temp scene and assert:
      - Exactly 4 bones (`Spine_Head`, `Spine_Mid`, `Spine_Tail`, `Tail_Fin`)
      - Nose at -Y in Blender (mapping to Roblox -Z) and Tail at +Y (Roblox +Z)
      - 2 baked actions (`Swim_Loop` and `Flop_Loop`) with rotation tracks only
        (0 non-zero bone translation tracks; verified pose curve ranges)
    """
    temp_scene = bpy.data.scenes.new("QA_Roundtrip_Verify")
    prev_scene = bpy.context.window.scene if bpy.context.window else bpy.context.scene
    bpy.context.window.scene = temp_scene

    pre_objs = set(bpy.data.objects)
    pre_acts = set(bpy.data.actions)

    bpy.ops.import_scene.fbx(filepath=fbx_path)

    new_objs = [o for o in bpy.data.objects if o not in pre_objs]
    new_acts = [a for a in bpy.data.actions if a not in pre_acts]

    arms = [o for o in new_objs if o.type == "ARMATURE"]
    meshes = [o for o in new_objs if o.type == "MESH"]
    assert len(arms) == 1 and len(meshes) == 1, f"{fbx_path}: expected 1 arm & 1 mesh, got {len(arms)}/{len(meshes)}"
    arm = arms[0]
    mobj = meshes[0]

    bones = [b.name for b in arm.data.bones]
    assert bones == list(BONE_NAMES), f"{fbx_path}: round-trip bone mismatch {bones}"

    head_y = (arm.matrix_world @ arm.data.bones["Spine_Head"].head_local).y
    tail_y = (arm.matrix_world @ arm.data.bones["Tail_Fin"].tail_local).y
    assert head_y < tail_y, f"{fbx_path}: expected Spine_Head (-Y / Roblox -Z) < Tail_Fin (+Y / Roblox +Z), got {head_y:.3f} vs {tail_y:.3f}"

    ys = [(mobj.matrix_world @ v.co).y for v in mobj.data.vertices]
    nose_y_min = round(min(ys), 4)
    tail_y_max = round(max(ys), 4)
    assert nose_y_min < 0.0 and tail_y_max > 0.0, f"{fbx_path}: bounds not straddling pivot ({nose_y_min}, {tail_y_max})"

    # Inspect imported actions
    action_summary: Dict[str, Dict[str, object]] = {}
    for act in new_acts:
        act_fcurves: List[bpy.types.FCurve] = []
        if hasattr(act, "slots") and len(act.slots) > 0:
            for sl in act.slots:
                act_fcurves.extend(_get_slot_fcurves(act, sl))
        rot_cnt = 0
        loc_nonzero = 0
        for fc in act_fcurves:
            if "pose.bones" not in fc.data_path:
                continue
            if "rotation" in fc.data_path:
                rot_cnt += 1
            elif "location" in fc.data_path:
                vals = [kp.co.y for kp in fc.keyframe_points]
                if vals and (max(vals) - min(vals)) > 1e-4:
                    loc_nonzero += 1
        fr = [round(act.frame_range[0], 2), round(act.frame_range[1], 2)]
        key_name = "Swim_Loop" if "Swim_Loop" in act.name else ("Flop_Loop" if "Flop_Loop" in act.name else act.name)
        action_summary[key_name] = {
            "frame_range": fr,
            "bone_rot_curves": rot_cnt,
            "bone_loc_nonzero": loc_nonzero,
        }
        assert loc_nonzero == 0, f"{fbx_path}: {act.name} has non-zero bone translation curves ({loc_nonzero})"

    # Clean up temp objects/actions/scene
    for o in new_objs:
        bpy.data.objects.remove(o, do_unlink=True)
    for a in new_acts:
        if a.users == 0:
            bpy.data.actions.remove(a)
    bpy.context.window.scene = prev_scene
    bpy.data.scenes.remove(temp_scene)

    assert "Swim_Loop" in action_summary and "Flop_Loop" in action_summary, (
        f"{fbx_path}: missing Swim_Loop or Flop_Loop in round-trip import: {list(action_summary.keys())}"
    )
    return {
        "bones": bones,
        "head_y": round(head_y, 4),
        "tail_y": round(tail_y, 4),
        "nose_to_tail_y": [nose_y_min, tail_y_max],
        "roblox_nose_is_neg_z": True,
        "actions": action_summary,
    }


# ---------------------------------------------------------------------------
# Headless Contact Sheet & Animation QA Strip Renders
# ---------------------------------------------------------------------------

def _configure_workbench_scene(scene: bpy.types.Scene, width: int, height: int) -> None:
    scene.render.engine = "BLENDER_WORKBENCH"
    scene.render.resolution_x = width
    scene.render.resolution_y = height
    scene.render.resolution_percentage = 100
    scene.render.image_settings.file_format = "PNG"
    scene.render.film_transparent = False
    scene.display.shading.light = "STUDIO"
    scene.display.shading.studio_light = "Default"
    scene.display.shading.color_type = "TEXTURE"
    scene.display.shading.show_shadows = False
    scene.display.shading.show_cavity = True
    scene.display.shading.cavity_type = "WORLD"
    scene.display.shading.cavity_ridge_factor = 0.25
    scene.display.shading.cavity_valley_factor = 0.25
    scene.view_settings.view_transform = "Standard"
    scene.view_settings.look = "None"
    scene.view_settings.exposure = 0.0

    world = bpy.data.worlds.new(f"World_{scene.name}")
    world.color = (0.19, 0.24, 0.30)  # Clean warm-slate studio backdrop
    scene.world = world


def _add_label(
    scene: bpy.types.Scene,
    text: str,
    loc: Vector,
    size: float = 0.44,
    mat: Optional[bpy.types.Material] = None,
) -> bpy.types.Object:
    font_curve = bpy.data.curves.new(type="FONT", name=f"LBL_{text}")
    font_curve.body = text
    font_curve.size = size
    font_curve.align_x = "CENTER"
    font_curve.align_y = "CENTER"
    lbl = bpy.data.objects.new(f"LBL_{text}", font_curve)
    lbl.location = loc
    lbl.rotation_euler = Euler((math.pi / 2.0, 0.0, 0.0), "XYZ")
    if mat is not None:
        lbl.data.materials.append(mat)
    scene.collection.objects.link(lbl)
    return lbl


def render_contact_sheet(
    hero_pairs: Sequence[Tuple[SpeciesSpec, bpy.types.Object, bpy.types.Object]],
    shadow_pairs: Sequence[Tuple[ShadowGroupSpec, bpy.types.Object, bpy.types.Object]],
    out_path: str,
) -> None:
    """
    Render a crisp multi-view studio contact sheet:
      - Rows 1 & 2: 3/4 Chibi Beauty Views (10 species — shows plump form, eyes & catchlights)
      - Rows 3 & 4: Side Profile Views (10 species — shows dorsal/caudal silhouette)
      - Rows 5 & 6: Top-Down Views (10 species) + Row 7: 4 Shadow Proxies
    """
    os.makedirs(os.path.dirname(out_path), exist_ok=True)
    sheet_scene = bpy.data.scenes.new("ContactSheetScene")
    _configure_workbench_scene(sheet_scene, 2400, 2200)

    label_mat = bpy.data.materials.new("MAT_SheetLabel")
    label_mat.diffuse_color = (0.94, 0.96, 0.99, 1.0)

    col_spacing = 5.4
    row_spacing = 3.9

    def place_clone(
        mesh_obj: bpy.types.Object,
        loc: Vector,
        rot: Euler,
        scale_factor: float = 1.0,
    ) -> bpy.types.Object:
        c = bpy.data.objects.new(f"SHEET_{mesh_obj.name}", mesh_obj.data)
        c.location = loc
        c.rotation_euler = rot
        c.scale = Vector((scale_factor, scale_factor, scale_factor))
        sheet_scene.collection.objects.link(c)
        return c

    # Nose is at -Y, tail at +Y, dorsal at +Z, camera is on -Y looking toward +Y.
    # - Side view facing RIGHT (+X): Euler((0, 0, +90 deg), 'XYZ') -> -Y maps to +X, +Z stays +Z.
    # - 3/4 beauty view facing front-right toward camera: Euler((+12 deg, -8 deg, +58 deg), 'XYZ').
    # - True Top-Down view (dorsal +Z facing camera -Y, nose -Y pointing right +X):
    #   Euler((+90 deg, -90 deg, 0), 'XYZ'): Rx(+90) sends +Z -> -Y & -Y -> -Z; Ry(-90) sends -Z -> +X.
    rot_3q = Euler((math.radians(12.0), math.radians(-8.0), math.radians(58.0)), "XYZ")
    rot_side = Euler((0.0, 0.0, math.radians(90.0)), "XYZ")
    rot_top = Euler((math.radians(90.0), math.radians(-90.0), 0.0), "XYZ")

    for idx, (spec, _, mesh_obj) in enumerate(hero_pairs):
        col = idx % 5
        sub_row = idx // 5
        x = (col - 2.0) * col_spacing

        # Rows 0-1: 3/4 Beauty views
        z_3q = (3.0 - sub_row) * row_spacing
        place_clone(mesh_obj, Vector((x, 0.0, z_3q)), rot_3q)
        _add_label(sheet_scene, f"{spec.species_id} 3/4", Vector((x, -1.6, z_3q - 1.55)), 0.36, label_mat)

        # Rows 2-3: Side profile views
        z_side = (1.0 - sub_row) * row_spacing
        place_clone(mesh_obj, Vector((x, 0.0, z_side)), rot_side)
        _add_label(sheet_scene, f"{spec.species_id} ({spec.group})", Vector((x, -1.6, z_side - 1.55)), 0.36, label_mat)

        # Rows 4-5: Top-down views
        z_top = (-1.0 - sub_row) * row_spacing
        place_clone(mesh_obj, Vector((x, 0.0, z_top)), rot_top)
        _add_label(sheet_scene, f"{spec.species_id} Top", Vector((x, -1.6, z_top - 1.45)), 0.34, label_mat)

    # Row 6: 4 Shadow Proxies (top-down silhouettes)
    z_shad = -3.05 * row_spacing
    for s_idx, (gspec, _, smesh) in enumerate(shadow_pairs):
        x = (s_idx - 1.5) * 6.2
        place_clone(smesh, Vector((x, 0.0, z_shad)), rot_top)
        _add_label(sheet_scene, f"Shadow_{gspec.group_id}", Vector((x, -1.6, z_shad - 1.45)), 0.38, label_mat)

    cam_data = bpy.data.cameras.new("SheetCam")
    cam_data.type = "ORTHO"
    cam_data.ortho_scale = 29.5
    cam_obj = bpy.data.objects.new("SheetCam", cam_data)
    cam_obj.location = Vector((0.0, -24.0, -0.15))
    cam_obj.rotation_euler = Euler((math.pi / 2.0, 0.0, 0.0), "XYZ")
    sheet_scene.collection.objects.link(cam_obj)
    sheet_scene.camera = cam_obj

    sheet_scene.render.filepath = out_path
    prev_scene = bpy.context.window.scene if bpy.context.window else bpy.context.scene
    bpy.context.window.scene = sheet_scene
    bpy.ops.render.render(write_still=True)
    bpy.context.window.scene = prev_scene
    bpy.data.scenes.remove(sheet_scene)


def render_animation_qa_strip(fbx_path: str, out_path: str) -> None:
    """
    Re-import a finished hero FBX (Perch) and render a 2-row animation QA strip:
      - Row 1 (Top-Down): `Swim_Loop` across 6 frames [1, 6, 11, 16, 21, 26] (clean horizontal S-wave)
      - Row 2 (3/4 View): `Flop_Loop` across 6 frames [1, 5, 9, 13, 17, 21] (coil -> C-snap -> rebound)
    """
    os.makedirs(os.path.dirname(out_path), exist_ok=True)
    qa_scene = bpy.data.scenes.new("AnimQAScene")
    _configure_workbench_scene(qa_scene, 2400, 1000)

    label_mat = bpy.data.materials.new("MAT_AnimQALabel")
    label_mat.diffuse_color = (0.94, 0.96, 0.99, 1.0)

    prev_scene = bpy.context.window.scene if bpy.context.window else bpy.context.scene
    bpy.context.window.scene = qa_scene

    pre_objs = set(bpy.data.objects)
    pre_acts = set(bpy.data.actions)
    bpy.ops.import_scene.fbx(filepath=fbx_path)
    new_objs = [o for o in bpy.data.objects if o not in pre_objs]
    new_acts = [a for a in bpy.data.actions if a not in pre_acts]

    arm = [o for o in new_objs if o.type == "ARMATURE"][0]
    mobj = [o for o in new_objs if o.type == "MESH"][0]

    swim_act = next(a for a in new_acts if "Swim_Loop" in a.name)
    flop_act = next(a for a in new_acts if "Flop_Loop" in a.name)

    def _assign_act(act: bpy.types.Action) -> None:
        if arm.animation_data is None:
            arm.animation_data_create()
        arm.animation_data.action = act
        if hasattr(act, "slots") and len(act.slots) > 0:
            arm.animation_data.action_slot = act.slots[0]

    def _bake_snapshot(frame: int, loc: Vector, rot: Euler, label: str) -> None:
        qa_scene.frame_set(frame)
        deps = bpy.context.evaluated_depsgraph_get()
        eval_obj = mobj.evaluated_get(deps)
        snap_mesh = bpy.data.meshes.new_from_object(eval_obj)
        snap_obj = bpy.data.objects.new(f"SNAP_{label}", snap_mesh)
        snap_obj.location = loc
        snap_obj.rotation_euler = rot
        qa_scene.collection.objects.link(snap_obj)
        _add_label(qa_scene, label, loc + Vector((0.0, -1.6, -1.55)), 0.36, label_mat)

    swim_frames = (1, 6, 11, 16, 21, 26)
    flop_frames = (1, 5, 9, 13, 17, 21)
    col_step = 4.6

    rot_top = Euler((math.radians(90.0), math.radians(-90.0), 0.0), "XYZ")
    rot_3q = Euler((math.radians(16.0), math.radians(-10.0), math.radians(60.0)), "XYZ")

    _assign_act(swim_act)
    for i, f in enumerate(swim_frames):
        x = (i - 2.5) * col_step
        _bake_snapshot(f, Vector((x, 0.0, 2.2)), rot_top, f"Swim f{f}")

    _assign_act(flop_act)
    for i, f in enumerate(flop_frames):
        x = (i - 2.5) * col_step
        _bake_snapshot(f, Vector((x, 0.0, -2.1)), rot_3q, f"Flop f{f}")

    # Hide live imported rig so only clean snapshots render
    arm.hide_render = True
    mobj.hide_render = True

    cam_data = bpy.data.cameras.new("AnimQACam")
    cam_data.type = "ORTHO"
    cam_data.ortho_scale = 29.0
    cam_obj = bpy.data.objects.new("AnimQACam", cam_data)
    cam_obj.location = Vector((0.0, -20.0, 0.0))
    cam_obj.rotation_euler = Euler((math.pi / 2.0, 0.0, 0.0), "XYZ")
    qa_scene.collection.objects.link(cam_obj)
    qa_scene.camera = cam_obj

    qa_scene.render.filepath = out_path
    bpy.ops.render.render(write_still=True)

    # Clean up temp imported objects/actions/scene
    for o in new_objs:
        bpy.data.objects.remove(o, do_unlink=True)
    for a in new_acts:
        if a.users == 0:
            bpy.data.actions.remove(a)
    bpy.context.window.scene = prev_scene
    bpy.data.scenes.remove(qa_scene)


def layout_master_blend(
    hero_pairs: Sequence[Tuple[SpeciesSpec, bpy.types.Object, bpy.types.Object]],
    shadow_pairs: Sequence[Tuple[ShadowGroupSpec, bpy.types.Object, bpy.types.Object]],
) -> None:
    """Arrange all 10 hero fish and 4 shadow proxies neatly in the saved .blend scene."""
    for idx, (_spec, arm_obj, _mesh_obj) in enumerate(hero_pairs):
        col = idx % 5
        row = idx // 5
        arm_obj.location = Vector(((col - 2.0) * 5.0, row * 5.5, 0.0))
    for s_idx, (_gspec, arm_obj, _mesh_obj) in enumerate(shadow_pairs):
        arm_obj.location = Vector(((s_idx - 1.5) * 5.5, -5.5, 0.0))


# ---------------------------------------------------------------------------
# Main Batch Driver
# ---------------------------------------------------------------------------

def parse_args() -> argparse.Namespace:
    argv = sys.argv
    if "--" in argv:
        argv = argv[argv.index("--") + 1:]
    else:
        argv = []
    parser = argparse.ArgumentParser(description="Generate 10 Common Fish + 4 Shadow Proxies (Blender 5.3)")
    parser.add_argument("--species", nargs="*", help="Optional subset of species IDs to build")
    parser.add_argument("--meter-scale", action="store_true", help="Export at 0.28 m/stud instead of 1.0 BU/stud")
    parser.add_argument("--no-render", action="store_true", help="Skip contact sheet & animation QA renders")
    return parser.parse_args(argv)


def main() -> None:
    args = parse_args()
    global_scale = 0.28 if args.meter_scale else 1.0

    # Clean factory startup
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    scene.render.fps = FPS
    scene.frame_start = 1
    scene.frame_end = SWIM_FRAMES

    hero_col = bpy.data.collections.new("HeroCommonFish")
    shadow_col = bpy.data.collections.new("ShadowProxies")
    scene.collection.children.link(hero_col)
    scene.collection.children.link(shadow_col)

    # Build shared palette PNG atlas & single material
    atlas = PaletteAtlas()
    register_common_swatches(atlas)
    palette_img = atlas.build_and_save_png(PALETTE_PNG_PATH)
    shared_mat = atlas.build_material(palette_img)

    selected_specs = SPECIES_SPECS
    if args.species:
        wanted = set(args.species)
        selected_specs = tuple(s for s in SPECIES_SPECS if s.species_id in wanted)

    manifest: Dict[str, object] = {
        "blender_version": bpy.app.version_string,
        "scale_mode": "0.28 m/stud" if args.meter_scale else "1.0 BU/stud",
        "axes_contract": {
            "blender_forward_nose": "-Y",
            "blender_back_tail": "+Y",
            "blender_up_dorsal": "+Z",
            "fbx_axis_forward": "-Z",
            "fbx_axis_up": "Y",
            "roblox_forward_nose": "-Z",
            "roblox_back_tail": "+Z",
            "roblox_up_dorsal": "+Y",
        },
        "design_standards": {
            "proportions": "balanced_stylized_sleek",
            "eyes": "balanced_glossy_with_subtle_catchlight",
            "shading": "flat_shaded_single_palette_closest",
            "vcol_space": "color_srgb_byte_color",
            "body_rings": len(BODY_RING_TS),
            "edge_loops_per_joint": ">=3",
        },
        "bone_hierarchy": list(BONE_NAMES),
        "palette_texture": "textures/common_fish_palette.png",
        "hero_fish": [],
        "shadow_proxies": [],
    }

    hero_pairs: List[Tuple[SpeciesSpec, bpy.types.Object, bpy.types.Object]] = []
    for spec in selected_specs:
        mesh_obj, vert_lock = build_hero_fish_mesh(spec, atlas, shared_mat)
        hero_col.objects.link(mesh_obj)

        arm_obj = build_fish_armature(f"FishRig_{spec.species_id}", spec.length, hero_col)
        apply_all_transforms([arm_obj, mesh_obj])
        bind_spine_weights(mesh_obj, arm_obj, spec.length, vert_lock)

        nuance = SPECIES_SWIM_NUANCE.get(spec.species_id, 1.0)
        actions_info = create_rotation_only_actions(arm_obj, spec.group, nuance)
        qa = verify_mesh_hygiene(mesh_obj, HERO_TRI_HARD_CAP)

        fbx_out = os.path.join(HERO_FBX_DIR, f"Fish_{spec.species_id}.fbx")
        export_rigged_fbx(arm_obj, mesh_obj, fbx_out, global_scale)
        rt_qa = verify_fbx_roundtrip(fbx_out)

        hero_pairs.append((spec, arm_obj, mesh_obj))
        manifest["hero_fish"].append({  # type: ignore[union-attr]
            "id": spec.species_id,
            "group": spec.group,
            "size_class": spec.size_class,
            "target_length_studs": spec.length,
            "fbx": f"fbx/hero/Fish_{spec.species_id}.fbx",
            "fbx_bytes": os.path.getsize(fbx_out),
            "bones": list(BONE_NAMES),
            "rest_pose_identity": verify_pose_identity(arm_obj),
            "actions": actions_info,
            "qa": qa,
            "fbx_roundtrip": rt_qa,
        })
        print(
            f"[HERO OK] {spec.species_id:8s} ({spec.group:7s}) "
            f"tris={qa['triangles']:3d} dims={qa['dimensions_xyz_studs']} "
            f"y={qa['blender_y_bounds']} fbx={os.path.getsize(fbx_out)}B",
            flush=True,
        )

    shadow_pairs: List[Tuple[ShadowGroupSpec, bpy.types.Object, bpy.types.Object]] = []
    for gspec in SHADOW_GROUP_SPECS:
        smesh, slock = build_shadow_proxy_mesh(gspec, atlas, shared_mat)
        shadow_col.objects.link(smesh)

        sarm = build_fish_armature(f"FishRig_Shadow_{gspec.group_id}", gspec.length, shadow_col)
        apply_all_transforms([sarm, smesh])
        bind_spine_weights(smesh, sarm, gspec.length, slock)

        sactions = create_rotation_only_actions(sarm, gspec.group_id, 1.0)
        sqa = verify_mesh_hygiene(smesh, SHADOW_TRI_HARD_CAP)

        sfbx = os.path.join(SHADOW_FBX_DIR, f"Shadow_{gspec.group_id}.fbx")
        export_rigged_fbx(sarm, smesh, sfbx, global_scale)
        srt_qa = verify_fbx_roundtrip(sfbx)

        shadow_pairs.append((gspec, sarm, smesh))
        manifest["shadow_proxies"].append({  # type: ignore[union-attr]
            "id": f"Shadow_{gspec.group_id}",
            "group": gspec.group_id,
            "fbx": f"fbx/shadow/Shadow_{gspec.group_id}.fbx",
            "fbx_bytes": os.path.getsize(sfbx),
            "bones": list(BONE_NAMES),
            "rest_pose_identity": verify_pose_identity(sarm),
            "actions": sactions,
            "qa": sqa,
            "fbx_roundtrip": srt_qa,
        })
        print(
            f"[SHAD OK] Shadow_{gspec.group_id:7s} "
            f"tris={sqa['triangles']:3d} dims={sqa['dimensions_xyz_studs']} "
            f"y={sqa['blender_y_bounds']} fbx={os.path.getsize(sfbx)}B",
            flush=True,
        )

    if not args.no_render and len(hero_pairs) > 0:
        render_contact_sheet(hero_pairs, shadow_pairs, CONTACT_SHEET_PATH)
        print(f"[RENDER] {CONTACT_SHEET_PATH}", flush=True)
        # Render Swim_Loop vs Flop_Loop animation QA strip on Perch (bold colors & fins)
        qa_species = next((s.species_id for s, _, _ in hero_pairs if s.species_id == "Perch"), hero_pairs[0][0].species_id)
        qa_fbx = os.path.join(HERO_FBX_DIR, f"Fish_{qa_species}.fbx")
        render_animation_qa_strip(qa_fbx, ANIM_QA_PATH)
        print(f"[RENDER] {ANIM_QA_PATH}", flush=True)

    # Save neatly laid-out master .blend and QA manifest
    layout_master_blend(hero_pairs, shadow_pairs)
    bpy.ops.wm.save_as_mainfile(filepath=BLEND_OUT_PATH)
    with open(MANIFEST_OUT_PATH, "w", encoding="utf-8") as fp:
        json.dump(manifest, fp, indent=2)

    print(
        "##JSON##" + json.dumps({
            "hero_count": len(hero_pairs),
            "shadow_count": len(shadow_pairs),
            "all_passed": True,
            "manifest": MANIFEST_OUT_PATH,
            "contact_sheet": CONTACT_SHEET_PATH,
            "anim_qa": ANIM_QA_PATH,
        }),
        flush=True,
    )


if __name__ == "__main__":
    main()
