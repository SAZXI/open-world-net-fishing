"""
Unusual Fish (9 Driftshore Species) + 1 New Shadow Proxy (Shadow_Flat) — Headless Blender 5.3 Batch Generator

Applies:
  - Moderated 2.5-to-3-head stylized fantasy low-poly proportions (matching Common & Uncommon batches)
  - Blender Low Poly Modelling (LPM) discipline (flat shading, single Closest-sampled 512x256 palette
    atlas + synchronized `.color_srgb` Col vertex colors, watertight beveled solid fins, front = -Y)
  - Canonical Driftshore Unusual Roster (FishConfig.Order 21-29):
      Tilapia, Crappie, Whitefish, Grayling, Pickerel, Shad, Flounder, Cod, Sole
  - ONLY 1 new shadow proxy: Shadow_Flat (shared by Flounder & Sole; reuses Shadow_Oval, Shadow_Disky,
    and Shadow_Spear from Common/Uncommon batches)
  - Shared 4-Bone Spine Rig (Spine_Head -> Spine_Mid -> Spine_Tail -> Tail_Fin, >= 3 edge loops per
    joint, C0-continuous unified body+fin skinning, normalized <= 4 weights, strict Spine_Head = 1.0
    lock on eyes/catchlights/Pickerel duckbill/Cod chin barbel/Flatfish ocular eyes, rotation-only
    Swim_Loop [1..30] and Flop_Loop [1..24], including dorsoventral pitch swim for Flounder & Sole)

Target Environment & Axis Contract:
  - Blender 5.3.1 (Z-up, 1 Blender unit = 1 Roblox stud by default)
  - Blender -Y (Nose / Front) -> FBX axis_forward='-Z' -> Roblox Studio -Z (Forward / CFrame.lookAt)
  - Blender +Y (Tail / Back)  -> FBX Back              -> Roblox Studio +Z (Tail)
  - Blender +Z (Dorsal / Up)  -> FBX axis_up='Y'       -> Roblox Studio +Y (World Up)
  - Blender +X / -X (Sides)   -> Symmetric across X = 0 (or horizontal flatfish width for Flounder/Sole)

Outputs (strictly under assets/blender/unusual_fish/, ZERO binaries in myrobloxgame/):
  - textures/unusual_fish_palette.png
  - fbx/hero/Fish_<Id>.fbx              (9 Unusual species, rigged + Swim_Loop & Flop_Loop)
  - fbx/shadow/Shadow_Flat.fbx          (ONLY 1 new shadow proxy for Flounder & Sole)
  - unusual_fish_batch.blend            (master inspection scene)
  - unusual_fish_manifest.json          (automated QA metrics + round-trip FBX verification)
  - renders/unusual_fish_contact_sheet.png
  - renders/unusual_fish_animation_qa.png

Usage:
  ./.agents/skills/blender-lpm-skill/scripts/bl.ps1 --script assets/blender/unusual_fish/generate_unusual_fish.py
"""

from __future__ import annotations

import argparse
import json
import math
import os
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

PALETTE_PNG_PATH = os.path.join(TEX_DIR, "unusual_fish_palette.png")
BLEND_OUT_PATH = os.path.join(SCRIPT_DIR, "unusual_fish_batch.blend")
MANIFEST_OUT_PATH = os.path.join(SCRIPT_DIR, "unusual_fish_manifest.json")
CONTACT_SHEET_PATH = os.path.join(RENDERS_DIR, "unusual_fish_contact_sheet.png")
ANIM_QA_PATH = os.path.join(RENDERS_DIR, "unusual_fish_animation_qa.png")

ATLAS_W = 512
ATLAS_H = 256
TILE_PX = 32
ATLAS_COLS = ATLAS_W // TILE_PX  # 16
ATLAS_ROWS = ATLAS_H // TILE_PX  # 8

BONE_NAMES = ("Spine_Head", "Spine_Mid", "Spine_Tail", "Tail_Fin")
FPS = 30
SWIM_FRAMES = 30  # 1.0s exact 30-frame cycle (frames 1..30)
FLOP_FRAMES = 24  # 0.8s exact 24-frame C-start cycle (frames 1..24)

HERO_TRI_HARD_CAP = 900
SHADOW_TRI_HARD_CAP = 180

# 14 longitudinal rings ensuring >= 3 evenly spaced transverse edge loops per spine joint seam
BODY_RING_TS: Tuple[float, ...] = (
    0.04, 0.10, 0.17, 0.25, 0.34,
    0.44, 0.51, 0.58,
    0.65, 0.72, 0.79, 0.86,
    0.92, 0.985,
)

# Biomechanical Swim_Loop profiles across the 4 Unusual archetypes.
# Standard fish swim strictly in horizontal yaw (axis=2); Flatfish (Flounder, Sole)
# undulate dorsoventrally in local pitch (axis=0) perpendicular to their horizontal plane.
BCF_SWIM_PROFILES: Dict[str, Dict[str, object]] = {
    "Deep": {
        "style": "carangiform_compressed_panfish",
        "axis": 2,
        "amps_deg":   {"Spine_Head": 2.6, "Spine_Mid":  7.2, "Spine_Tail": 15.5, "Tail_Fin": 24.8},
        "phases_deg": {"Spine_Head": 0.0, "Spine_Mid": -58.0, "Spine_Tail": -122.0, "Tail_Fin": -188.0},
    },
    "Cruiser": {
        "style": "subcarangiform_streamlined_cruiser",
        "axis": 2,
        "amps_deg":   {"Spine_Head": 3.2, "Spine_Mid":  8.8, "Spine_Tail": 17.2, "Tail_Fin": 26.2},
        "phases_deg": {"Spine_Head": 0.0, "Spine_Mid": -60.0, "Spine_Tail": -125.0, "Tail_Fin": -190.0},
    },
    "Ambush": {
        "style": "esocid_ambush_spear",
        "axis": 2,
        "amps_deg":   {"Spine_Head": 2.4, "Spine_Mid":  9.8, "Spine_Tail": 18.8, "Tail_Fin": 27.2},
        "phases_deg": {"Spine_Head": 0.0, "Spine_Mid": -65.0, "Spine_Tail": -132.0, "Tail_Fin": -198.0},
    },
    "Flatfish": {
        "style": "dorsoventral_flatfish_undulation",
        "axis": 0,  # Local X = dorsoventral pitch wave perpendicular to horizontal XZ body
        "amps_deg":   {"Spine_Head": 2.2, "Spine_Mid":  6.5, "Spine_Tail": 12.8, "Tail_Fin": 19.5},
        "phases_deg": {"Spine_Head": 0.0, "Spine_Mid": -62.0, "Spine_Tail": -128.0, "Tail_Fin": -194.0},
    },
}

SPECIES_SWIM_NUANCE: Dict[str, Dict[str, float]] = {
    "Crappie":  {"Spine_Head": 0.92, "Spine_Mid": 0.88, "Spine_Tail": 0.96, "Tail_Fin": 1.00},
    "Cod":      {"Spine_Head": 0.88, "Spine_Mid": 0.91, "Spine_Tail": 0.96, "Tail_Fin": 0.97},
    "Grayling": {"Spine_Head": 1.02, "Spine_Mid": 1.06, "Spine_Tail": 1.04, "Tail_Fin": 1.02},
    "Sole":     {"Spine_Head": 0.95, "Spine_Mid": 1.06, "Spine_Tail": 1.08, "Tail_Fin": 1.04},
}

FLOP_ARCHETYPE_PROFILES: Dict[str, Dict[str, Dict[str, float]]] = {
    "Deep": {
        "yaw":   {"Spine_Head": 11.0, "Spine_Mid": 24.0, "Spine_Tail": 36.0, "Tail_Fin": 46.0},
        "pitch": {"Spine_Head":  9.0, "Spine_Mid": 13.0, "Spine_Tail": 11.0, "Tail_Fin":  9.0},
        "roll":  {"Spine_Head": 32.0, "Spine_Mid": 15.0, "Spine_Tail":  8.0, "Tail_Fin":  4.0},
    },
    "Cruiser": {
        "yaw":   {"Spine_Head": 14.0, "Spine_Mid": 28.0, "Spine_Tail": 40.0, "Tail_Fin": 50.0},
        "pitch": {"Spine_Head": 13.0, "Spine_Mid": 19.0, "Spine_Tail": 15.0, "Tail_Fin": 11.0},
        "roll":  {"Spine_Head": 36.0, "Spine_Mid": 18.0, "Spine_Tail":  9.0, "Tail_Fin":  4.0},
    },
    "Ambush": {
        "yaw":   {"Spine_Head":  6.0, "Spine_Mid": 26.0, "Spine_Tail": 42.0, "Tail_Fin": 52.0},
        "pitch": {"Spine_Head":  7.0, "Spine_Mid": 16.0, "Spine_Tail": 14.0, "Tail_Fin": 10.0},
        "roll":  {"Spine_Head": 24.0, "Spine_Mid": 16.0, "Spine_Tail":  9.0, "Tail_Fin":  4.0},
    },
    "Flatfish": {
        "yaw":   {"Spine_Head":  8.0, "Spine_Mid": 16.0, "Spine_Tail": 24.0, "Tail_Fin": 32.0},
        "pitch": {"Spine_Head": 16.0, "Spine_Mid": 28.0, "Spine_Tail": 34.0, "Tail_Fin": 40.0},
        "roll":  {"Spine_Head": 30.0, "Spine_Mid": 18.0, "Spine_Tail": 10.0, "Tail_Fin":  5.0},
    },
}


# ---------------------------------------------------------------------------
# Species & Shadow Data Definitions (Verified Against FishConfig.luau)
# ---------------------------------------------------------------------------

@dataclass(frozen=True)
class SpeciesSpec:
    species_id: str
    archetype: str        # "Deep" | "Cruiser" | "Ambush" | "Flatfish"
    shadow_group: str     # "Disky" | "Oval" | "Spear" | "Flat"
    size_class: str       # Exact FishConfig.luau SizeClass ("S" | "M" | "L")
    length: float         # Total nose-to-tailtip length in studs
    body_frac: float      # Fraction of total length occupied by body (incl. duckbill if present)
    max_height: float     # Max dorsal-to-ventral height in studs (+Z in Blender)
    max_width: float      # Max left-to-right width in studs (+X/-X in Blender)
    dorsal_bias: float    # >0.5 arches higher dorsally, <0.5 deeper ventrally
    flat_belly: float     # 0..1 flattens ventral underside
    keel_sharp: float     # 0..1 sharpens dorsal/ventral crests
    nose_droop: float     # Vertical offset of nose tip (-down, +up)
    duckbill_len_frac: float  # >0 adds head-locked flattened esocid duckbill snout (Pickerel)
    is_flatfish: bool     # True for Flounder & Sole (horizontal XZ body, +Z ocular eyes, perimeter fringes)
    flatfish_shape: str   # "none" | "diamond" | "tongue"
    # Control profile points across body t in [0..1]: (t, height_mult, width_mult, z_shift_mult)
    profile: Tuple[Tuple[float, float, float, float], ...]
    # Fins
    dorsal_style: str     # "single" | "tilapia_cont" | "crappie_mirror" | "grayling_sail" | "rear_esocid" | "cod_triple" | "flatfish_fringe"
    dorsal_height: float  # Relative to max_height (or fringe width rel to max_width for flatfish)
    has_adipose: bool
    pectoral_style: str   # "sleek" | "pointed_long" | "fan_med" | "flatfish_ocular"
    pectoral_size: float  # Relative to length
    pelvic_size: float    # Relative to length (0.0 for flatfish)
    anal_style: str       # "small" | "rounded" | "crappie_mirror" | "rear_esocid" | "cod_double" | "flatfish_fringe"
    caudal_style: str     # "deep_fork" | "notched" | "broom_cut" | "flat_wide_v" | "flat_fan"
    caudal_height: float  # Relative to max_height (or tail span rel to max_width for flatfish)
    # Eyes & Special Landmarks
    eye_radius: float     # Relative to max_height (or max_width * 0.25 for flatfish)
    eye_pos: Tuple[float, float, float]
    eye_iris_style: str   # "glossy" | "gold_ring" | "cream_ring" | "dark_ring"
    barbel_style: str     # "none" | "cod_chin"
    # Pattern & 5-Role Palette
    pattern: str
    hex_dorsal: str
    hex_flank: str
    hex_belly: str
    hex_fin: str
    hex_accent: str
    hex_secondary_accent: Optional[str] = None


SPECIES_SPECS: Tuple[SpeciesSpec, ...] = (
    # ---------------- Batch 1: Deep / Compressed Panfish & Cichlid ----------------
    SpeciesSpec(
        species_id="Tilapia",
        archetype="Deep",
        shadow_group="Disky",
        size_class="M",
        length=3.50,
        body_frac=0.78,
        max_height=1.42,
        max_width=0.62,
        dorsal_bias=0.54,
        flat_belly=0.14,
        keel_sharp=0.16,
        nose_droop=-0.02,
        duckbill_len_frac=0.0,
        is_flatfish=False,
        flatfish_shape="none",
        profile=(
            (0.04, 0.44, 0.48, -0.02),
            (0.16, 0.84, 0.84, 0.00),
            (0.36, 1.00, 1.00, 0.02),
            (0.58, 0.92, 0.88, 0.01),
            (0.76, 0.62, 0.56, 0.00),
            (0.90, 0.35, 0.32, 0.00),
            (1.00, 0.26, 0.24, 0.00),
        ),
        dorsal_style="tilapia_cont",
        dorsal_height=0.36,
        has_adipose=False,
        pectoral_style="fan_med",
        pectoral_size=0.22,
        pelvic_size=0.14,
        anal_style="rounded",
        caudal_style="broom_cut",
        caudal_height=0.88,
        eye_radius=0.112,
        eye_pos=(0.14, 0.86, 0.10),
        eye_iris_style="gold_ring",
        barbel_style="none",
        pattern="tilapia_bars",
        hex_dorsal="#4A5D4E",
        hex_flank="#A8B89A",
        hex_belly="#F4EFE0",
        hex_fin="#D97F62",
        hex_accent="#364238",
        hex_secondary_accent="#F0B854",
    ),
    SpeciesSpec(
        species_id="Crappie",
        archetype="Deep",
        shadow_group="Disky",
        size_class="S",
        length=2.80,
        body_frac=0.77,
        max_height=1.34,
        max_width=0.42,
        dorsal_bias=0.52,
        flat_belly=0.06,
        keel_sharp=0.26,
        nose_droop=0.06,  # Upturned crappie mouth + subtle concave forehead dip
        duckbill_len_frac=0.0,
        is_flatfish=False,
        flatfish_shape="none",
        profile=(
            (0.04, 0.36, 0.42, 0.04),
            (0.16, 0.72, 0.76, -0.02),  # Characteristic S-curve forehead dip
            (0.36, 1.00, 1.00, 0.02),
            (0.58, 0.94, 0.88, 0.01),
            (0.76, 0.62, 0.54, 0.00),
            (0.90, 0.30, 0.28, 0.00),
            (1.00, 0.22, 0.21, 0.00),
        ),
        dorsal_style="crappie_mirror",
        dorsal_height=0.44,
        has_adipose=False,
        pectoral_style="fan_med",
        pectoral_size=0.21,
        pelvic_size=0.13,
        anal_style="crappie_mirror",
        caudal_style="notched",
        caudal_height=0.86,
        eye_radius=0.114,
        eye_pos=(0.14, 0.86, 0.06),
        eye_iris_style="gold_ring",
        barbel_style="none",
        pattern="crappie_calico",
        hex_dorsal="#2E473B",
        hex_flank="#9CB8AC",
        hex_belly="#F2F7F4",
        hex_fin="#5A7D72",
        hex_accent="#1E2B26",
        hex_secondary_accent="#E6C25C",
    ),

    # ---------------- Batch 2: Streamlined & Multi-Fin Cruisers ----------------
    SpeciesSpec(
        species_id="Whitefish",
        archetype="Cruiser",
        shadow_group="Oval",
        size_class="M",
        length=3.80,
        body_frac=0.79,
        max_height=0.90,
        max_width=0.50,
        dorsal_bias=0.54,
        flat_belly=0.12,
        keel_sharp=0.16,
        nose_droop=-0.06,  # Small downward subterminal salmonid snout
        duckbill_len_frac=0.0,
        is_flatfish=False,
        flatfish_shape="none",
        profile=(
            (0.04, 0.34, 0.40, -0.05),
            (0.18, 0.78, 0.82, 0.00),
            (0.38, 1.00, 1.00, 0.02),
            (0.58, 0.90, 0.86, 0.01),
            (0.76, 0.58, 0.54, 0.00),
            (0.90, 0.30, 0.30, 0.00),
            (1.00, 0.21, 0.21, 0.00),
        ),
        dorsal_style="single",
        dorsal_height=0.46,
        has_adipose=True,
        pectoral_style="sleek",
        pectoral_size=0.19,
        pelvic_size=0.12,
        anal_style="small",
        caudal_style="deep_fork",
        caudal_height=1.16,
        eye_radius=0.128,
        eye_pos=(0.13, 0.86, 0.10),
        eye_iris_style="cream_ring",
        barbel_style="none",
        pattern="whitefish_ice",
        hex_dorsal="#3D5B78",
        hex_flank="#D0DFEB",
        hex_belly="#F7FAFC",
        hex_fin="#8FA9C2",
        hex_accent="#A3D9E8",
        hex_secondary_accent="#243647",
    ),
    SpeciesSpec(
        species_id="Grayling",
        archetype="Cruiser",
        shadow_group="Oval",
        size_class="M",
        length=3.90,
        body_frac=0.79,
        max_height=0.86,
        max_width=0.48,
        dorsal_bias=0.52,
        flat_belly=0.10,
        keel_sharp=0.14,
        nose_droop=-0.03,
        duckbill_len_frac=0.0,
        is_flatfish=False,
        flatfish_shape="none",
        profile=(
            (0.04, 0.36, 0.42, -0.02),
            (0.18, 0.78, 0.82, 0.00),
            (0.38, 1.00, 1.00, 0.01),
            (0.58, 0.90, 0.86, 0.00),
            (0.76, 0.58, 0.54, 0.00),
            (0.90, 0.30, 0.30, 0.00),
            (1.00, 0.21, 0.21, 0.00),
        ),
        dorsal_style="grayling_sail",  # Iconic tall 6-segment sapphire sailboat dorsal!
        dorsal_height=0.92,
        has_adipose=True,
        pectoral_style="sleek",
        pectoral_size=0.20,
        pelvic_size=0.16,  # Vivid larger grayling pelvics
        anal_style="small",
        caudal_style="deep_fork",
        caudal_height=1.18,
        eye_radius=0.130,
        eye_pos=(0.13, 0.86, 0.10),
        eye_iris_style="cream_ring",
        barbel_style="none",
        pattern="grayling_sapphire",
        hex_dorsal="#3A3E6B",
        hex_flank="#9BA8D4",
        hex_belly="#F2F3FA",
        hex_fin="#5E5494",
        hex_accent="#5EE0D4",
        hex_secondary_accent="#F29B7E",
    ),
    SpeciesSpec(
        species_id="Shad",
        archetype="Cruiser",
        shadow_group="Oval",
        size_class="M",
        length=3.70,
        body_frac=0.77,
        max_height=1.12,
        max_width=0.46,
        dorsal_bias=0.44,  # Deeper silver keel belly
        flat_belly=0.04,
        keel_sharp=0.36,
        nose_droop=0.02,
        duckbill_len_frac=0.0,
        is_flatfish=False,
        flatfish_shape="none",
        profile=(
            (0.04, 0.36, 0.42, 0.02),
            (0.18, 0.80, 0.80, -0.02),
            (0.38, 1.00, 1.00, -0.04),
            (0.58, 0.90, 0.84, -0.03),
            (0.76, 0.60, 0.54, 0.00),
            (0.90, 0.29, 0.28, 0.01),
            (1.00, 0.20, 0.20, 0.00),
        ),
        dorsal_style="single",
        dorsal_height=0.42,
        has_adipose=False,
        pectoral_style="sleek",
        pectoral_size=0.20,
        pelvic_size=0.11,
        anal_style="rounded",
        caudal_style="deep_fork",
        caudal_height=1.14,
        eye_radius=0.122,
        eye_pos=(0.13, 0.86, 0.10),
        eye_iris_style="cream_ring",
        barbel_style="none",
        pattern="shad_shoulder_spot",
        hex_dorsal="#2A4D6E",
        hex_flank="#C4D9E8",
        hex_belly="#F5FAFC",
        hex_fin="#7A9DB8",
        hex_accent="#1B3047",
        hex_secondary_accent="#7FD3F0",
    ),
    SpeciesSpec(
        species_id="Cod",
        archetype="Cruiser",
        shadow_group="Oval",
        size_class="L",
        length=4.70,
        body_frac=0.81,
        max_height=1.22,
        max_width=0.82,
        dorsal_bias=0.56,
        flat_belly=0.20,
        keel_sharp=0.08,
        nose_droop=-0.04,
        duckbill_len_frac=0.0,
        is_flatfish=False,
        flatfish_shape="none",
        profile=(
            (0.04, 0.44, 0.56, -0.04),
            (0.16, 0.88, 0.94, 0.00),  # Heavy Atlantic Cod shoulders
            (0.34, 1.00, 1.00, 0.03),
            (0.54, 0.84, 0.80, 0.01),
            (0.74, 0.56, 0.52, 0.00),
            (0.90, 0.30, 0.28, 0.00),
            (1.00, 0.22, 0.22, 0.00),
        ),
        dorsal_style="cod_triple",  # Unmistakable 3 separate dorsal fins
        dorsal_height=0.38,
        has_adipose=False,
        pectoral_style="fan_med",
        pectoral_size=0.20,
        pelvic_size=0.13,
        anal_style="cod_double",    # 2 separate anal fins
        caudal_style="broom_cut",   # Squared broom-cut cod tail
        caudal_height=0.92,
        eye_radius=0.115,
        eye_pos=(0.13, 0.86, 0.14),
        eye_iris_style="gold_ring",
        barbel_style="cod_chin",    # Single Spine_Head-locked chin barbel
        pattern="cod_lateral_line",
        hex_dorsal="#5E503F",
        hex_flank="#B59E7A",
        hex_belly="#F5EEDF",
        hex_fin="#8A7356",
        hex_accent="#F7F1E3",
        hex_secondary_accent="#D4A55D",
    ),

    # ---------------- Batch 3: Elongated Esocid Ambush ----------------
    SpeciesSpec(
        species_id="Pickerel",
        archetype="Ambush",
        shadow_group="Spear",
        size_class="M",
        length=4.40,
        body_frac=0.82,
        max_height=0.66,
        max_width=0.44,
        dorsal_bias=0.52,
        flat_belly=0.14,
        keel_sharp=0.10,
        nose_droop=-0.01,
        duckbill_len_frac=0.13,  # Solid head-locked flattened duckbill snout
        is_flatfish=False,
        flatfish_shape="none",
        profile=(
            (0.04, 0.58, 0.62, 0.00),
            (0.16, 0.88, 0.90, 0.00),
            (0.36, 1.00, 1.00, 0.00),
            (0.60, 0.94, 0.92, 0.00),
            (0.78, 0.72, 0.68, 0.00),
            (0.91, 0.42, 0.40, 0.00),
            (1.00, 0.30, 0.28, 0.00),
        ),
        dorsal_style="rear_esocid",  # Set far back opposing anal fin
        dorsal_height=0.60,
        has_adipose=False,
        pectoral_style="sleek",
        pectoral_size=0.15,
        pelvic_size=0.11,
        anal_style="rear_esocid",
        caudal_style="deep_fork",
        caudal_height=1.32,
        eye_radius=0.156,
        eye_pos=(0.09, 0.86, 0.14),
        eye_iris_style="gold_ring",
        barbel_style="none",
        pattern="pickerel_chain",
        hex_dorsal="#3D5428",
        hex_flank="#B8C769",
        hex_belly="#F5F2D6",
        hex_fin="#8FA154",
        hex_accent="#233318",
    ),

    # ---------------- Batch 4: Asymmetrical Horizontal Flatfish (Shadow_Flat) ----------------
    SpeciesSpec(
        species_id="Flounder",
        archetype="Flatfish",
        shadow_group="Flat",
        size_class="M",
        length=3.80,
        body_frac=0.80,
        max_height=0.34,  # Thin vertical thickness (+Z ocular upper side, -Z blind underside)
        max_width=1.84,   # Broad rounded-diamond horizontal span in X
        dorsal_bias=0.62,
        flat_belly=0.85,
        keel_sharp=0.04,
        nose_droop=0.00,
        duckbill_len_frac=0.0,
        is_flatfish=True,
        flatfish_shape="diamond",
        profile=(
            (0.04, 0.42, 0.24, 0.00),
            (0.16, 0.78, 0.62, 0.00),
            (0.36, 1.00, 0.98, 0.00),  # Broad rounded diamond waist
            (0.54, 0.96, 1.00, 0.00),
            (0.74, 0.68, 0.64, 0.00),
            (0.90, 0.40, 0.26, 0.00),
            (1.00, 0.30, 0.16, 0.00),
        ),
        dorsal_style="flatfish_fringe",
        dorsal_height=0.16,  # Perimeter fringe width fraction of max_width
        has_adipose=False,
        pectoral_style="flatfish_ocular",
        pectoral_size=0.16,
        pelvic_size=0.0,
        anal_style="flatfish_fringe",
        caudal_style="flat_wide_v",
        caudal_height=0.46,  # Horizontal tail half-span relative to max_width
        eye_radius=0.095,
        eye_pos=(0.14, 0.18, 1.00),  # Migrated +Z ocular upper-side eyes
        eye_iris_style="gold_ring",
        barbel_style="none",
        pattern="flounder_spots",
        hex_dorsal="#7A6348",
        hex_flank="#C7AD84",
        hex_belly="#F5F0E6",
        hex_fin="#A88B63",
        hex_accent="#E87A3D",
    ),
    SpeciesSpec(
        species_id="Sole",
        archetype="Flatfish",
        shadow_group="Flat",
        size_class="M",
        length=3.90,
        body_frac=0.84,
        max_height=0.28,  # Sleeker thinner flatfish profile
        max_width=1.42,   # Graceful elongated tongue-oval horizontal span
        dorsal_bias=0.62,
        flat_belly=0.88,
        keel_sharp=0.04,
        nose_droop=0.00,
        duckbill_len_frac=0.0,
        is_flatfish=True,
        flatfish_shape="tongue",
        profile=(
            (0.04, 0.46, 0.36, 0.00),  # Smooth rounded tongue nose
            (0.16, 0.82, 0.78, 0.00),
            (0.36, 1.00, 1.00, 0.00),
            (0.58, 0.94, 0.94, 0.00),
            (0.78, 0.72, 0.70, 0.00),
            (0.91, 0.44, 0.40, 0.00),
            (1.00, 0.32, 0.24, 0.00),
        ),
        dorsal_style="flatfish_fringe",
        dorsal_height=0.18,  # Continuous ribbon fringe wrapping smoothly to rounded fan tail
        has_adipose=False,
        pectoral_style="flatfish_ocular",
        pectoral_size=0.14,
        pelvic_size=0.0,
        anal_style="flatfish_fringe",
        caudal_style="flat_fan",
        caudal_height=0.40,
        eye_radius=0.088,
        eye_pos=(0.12, 0.16, 1.00),
        eye_iris_style="cream_ring",
        barbel_style="none",
        pattern="sole_mottle",
        hex_dorsal="#5C4D42",
        hex_flank="#A8957E",
        hex_belly="#F2ECE1",
        hex_fin="#7E6C5A",
        hex_accent="#302721",
        hex_secondary_accent="#D9C39E",
    ),
)


@dataclass(frozen=True)
class ShadowGroupSpec:
    group_id: str
    archetype: str
    length: float
    body_frac: float
    max_width: float
    max_height: float


# ONLY ONE NEW SHADOW PROXY (Shadow_Flat shared by Flounder & Sole); Oval/Disky/Spear reused!
SHADOW_GROUP_SPECS: Tuple[ShadowGroupSpec, ...] = (
    ShadowGroupSpec("Flat", "Flatfish", 3.85, 0.81, 1.88, 0.18),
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
            name="unusual_fish_palette.png",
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
        mat = bpy.data.materials.new(name="MAT_UnusualFishPalette")
        nt = mat.node_tree
        assert nt is not None
        nt.nodes.clear()

        out_node = nt.nodes.new("ShaderNodeOutputMaterial")
        bsdf = nt.nodes.new("ShaderNodeBsdfPrincipled")
        tex = nt.nodes.new("ShaderNodeTexImage")
        tex.image = image
        tex.interpolation = "Closest"
        tex.extension = "EXTEND"

        bsdf.inputs["Roughness"].default_value = 0.58
        if "Specular IOR Level" in bsdf.inputs:
            bsdf.inputs["Specular IOR Level"].default_value = 0.32

        nt.links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])
        nt.links.new(bsdf.outputs["BSDF"], out_node.inputs["Surface"])
        return mat


def register_unusual_swatches(atlas: PaletteAtlas) -> None:
    atlas.register("eye:pupil", "#111622")
    atlas.register("eye:catchlight", "#FAFCFF")
    atlas.register("eye:cream", "#F7F3E6")
    atlas.register("eye:gold", "#F5C542")
    atlas.register("shadow:dark", "#1C2430")
    atlas.register("shadow:fin", "#273344")

    for spec in SPECIES_SPECS:
        sid = spec.species_id
        atlas.register(f"{sid}:dorsal", spec.hex_dorsal)
        atlas.register(f"{sid}:flank", spec.hex_flank)
        atlas.register(f"{sid}:belly", spec.hex_belly)
        atlas.register(f"{sid}:fin", spec.hex_fin)
        atlas.register(f"{sid}:accent", spec.hex_accent)
        if spec.hex_secondary_accent:
            atlas.register(f"{sid}:accent2", spec.hex_secondary_accent)


# ---------------------------------------------------------------------------
# Watertight Low-Poly Geometry Helpers
# ---------------------------------------------------------------------------

def ensure_shell_outward_normals(bm: bmesh.types.BMesh, faces: Sequence[bmesh.types.BMFace]) -> float:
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
) -> List[bmesh.types.BMFace]:
    n_pts = len(outline_2d)
    if n_pts < 3:
        return []

    vs = [p[1] for p in outline_2d]
    v_min, v_max = min(vs), max(vs)
    v_span = max(1e-5, v_max - v_min)

    top_verts: List[bmesh.types.BMVert] = []
    bot_verts: List[bmesh.types.BMVert] = []
    for u, v in outline_2d:
        dist_frac = min(1.0, max(0.0, abs(v - v_min) / v_span))
        ht = max(tip_half_thick, root_half_thick * (1.0 - 0.65 * dist_frac) + tip_half_thick * (0.65 * dist_frac))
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
    tip_swatch_key: Optional[str] = None,
    spot_swatch_key: Optional[str] = None,
    spot_indices: Sequence[int] = (),
) -> List[bmesh.types.BMFace]:
    """
    Watertight, beveled, longitudinally segmented vertical medial fin (dorsal or anal)
    from ordered `(y, z_root, z_tip)` stations. Bends in 100% sync with spine weights.
    """
    n = len(stations)
    if n < 2:
        return []

    r_pos: List[bmesh.types.BMVert] = []
    r_neg: List[bmesh.types.BMVert] = []
    t_pos: List[bmesh.types.BMVert] = []
    t_neg: List[bmesh.types.BMVert] = []

    for i, (y, zr, zt) in enumerate(stations):
        end_scale = 0.72 if (i == 0 or i == n - 1) else 1.0
        rh = root_half_thick * end_scale
        th = tip_half_thick * end_scale
        r_pos.append(bm.verts.new(Vector((+rh, y, zr))))
        r_neg.append(bm.verts.new(Vector((-rh, y, zr))))
        t_pos.append(bm.verts.new(Vector((+th, y, zt))))
        t_neg.append(bm.verts.new(Vector((-th, y, zt))))

    created: List[bmesh.types.BMFace] = []
    outer_sw = tip_swatch_key if tip_swatch_key is not None else swatch_key
    spot_set = set(spot_indices)

    def _add_tri(a: bmesh.types.BMVert, b: bmesh.types.BMVert, c: bmesh.types.BMVert, sw: str) -> None:
        try:
            f = bm.faces.new((a, b, c))
            f.smooth = False
            face_swatches[f] = sw
            face_bone_lock[f] = None
            created.append(f)
        except ValueError:
            pass

    for i in range(n - 1):
        side_sw_a = spot_swatch_key if (spot_swatch_key and i in spot_set) else swatch_key
        _add_tri(r_pos[i], r_pos[i + 1], t_pos[i + 1], swatch_key)
        _add_tri(r_pos[i], t_pos[i + 1], t_pos[i], side_sw_a)
        _add_tri(r_neg[i], t_neg[i + 1], r_neg[i + 1], swatch_key)
        _add_tri(r_neg[i], t_neg[i], t_neg[i + 1], side_sw_a)
        _add_tri(t_pos[i], t_pos[i + 1], t_neg[i + 1], outer_sw)
        _add_tri(t_pos[i], t_neg[i + 1], t_neg[i], outer_sw)
        _add_tri(r_pos[i], r_neg[i + 1], r_pos[i + 1], swatch_key)
        _add_tri(r_pos[i], r_neg[i], r_neg[i + 1], swatch_key)

    _add_tri(r_pos[0], t_pos[0], t_neg[0], swatch_key)
    _add_tri(r_pos[0], t_neg[0], r_neg[0], swatch_key)
    _add_tri(r_pos[n - 1], t_neg[n - 1], t_pos[n - 1], swatch_key)
    _add_tri(r_pos[n - 1], r_neg[n - 1], t_neg[n - 1], swatch_key)

    ensure_shell_outward_normals(bm, created)
    return created


def add_segmented_horizontal_fringe(
    bm: bmesh.types.BMesh,
    stations: Sequence[Tuple[float, float, float, float]],
    root_half_thick: float,
    tip_half_thick: float,
    top_swatch: str,
    bot_swatch: str,
    rim_swatch: str,
    face_swatches: Dict[bmesh.types.BMFace, str],
    face_bone_lock: Dict[bmesh.types.BMFace, Optional[str]],
) -> List[bmesh.types.BMFace]:
    """
    Watertight, beveled, longitudinally segmented horizontal perimeter fringe fin
    for flatfish (Flounder & Sole) from ordered `(y, x_root, x_tip, z_mid)` stations.
    Undulates cleanly with the continuous 4-bone dorsoventral spine weight field.
    """
    n = len(stations)
    if n < 2:
        return []

    r_top: List[bmesh.types.BMVert] = []
    r_bot: List[bmesh.types.BMVert] = []
    t_top: List[bmesh.types.BMVert] = []
    t_bot: List[bmesh.types.BMVert] = []

    for i, (y, xr, xt, zm) in enumerate(stations):
        end_scale = 0.72 if (i == 0 or i == n - 1) else 1.0
        rh = root_half_thick * end_scale
        th = tip_half_thick * end_scale
        r_top.append(bm.verts.new(Vector((xr, y, zm + rh))))
        r_bot.append(bm.verts.new(Vector((xr, y, zm - rh))))
        t_top.append(bm.verts.new(Vector((xt, y, zm + th))))
        t_bot.append(bm.verts.new(Vector((xt, y, zm - th))))

    created: List[bmesh.types.BMFace] = []

    def _add_tri(a: bmesh.types.BMVert, b: bmesh.types.BMVert, c: bmesh.types.BMVert, sw: str) -> None:
        try:
            f = bm.faces.new((a, b, c))
            f.smooth = False
            face_swatches[f] = sw
            face_bone_lock[f] = None
            created.append(f)
        except ValueError:
            pass

    for i in range(n - 1):
        # Upper ocular face (+Z)
        _add_tri(r_top[i], r_top[i + 1], t_top[i + 1], top_swatch)
        _add_tri(r_top[i], t_top[i + 1], t_top[i], top_swatch)
        # Lower blind face (-Z)
        _add_tri(r_bot[i], t_bot[i + 1], r_bot[i + 1], bot_swatch)
        _add_tri(r_bot[i], t_bot[i], t_bot[i + 1], bot_swatch)
        # Outer rim edge
        _add_tri(t_top[i], t_top[i + 1], t_bot[i + 1], rim_swatch)
        _add_tri(t_top[i], t_bot[i + 1], t_bot[i], rim_swatch)
        # Inner root edge (embedded in body)
        _add_tri(r_top[i], r_bot[i + 1], r_top[i + 1], top_swatch)
        _add_tri(r_top[i], r_bot[i], r_bot[i + 1], top_swatch)

    _add_tri(r_top[0], t_top[0], t_bot[0], rim_swatch)
    _add_tri(r_top[0], t_bot[0], r_bot[0], rim_swatch)
    _add_tri(r_top[n - 1], t_bot[n - 1], t_top[n - 1], rim_swatch)
    _add_tri(r_top[n - 1], r_bot[n - 1], t_bot[n - 1], rim_swatch)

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
    n_vec = out_normal.normalized()
    world_up = Vector((0.0, 0.0, 1.0)) if abs(n_vec.z) < 0.92 else Vector((0.0, -1.0, 0.0))
    tan_fwd = world_up.cross(n_vec).normalized()
    if tan_fwd.y > 0.0:
        tan_fwd = -tan_fwd
    tan_up = n_vec.cross(tan_fwd).normalized()
    if abs(n_vec.z) < 0.92 and tan_up.z < 0.0:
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

    cl_center = center + n_vec * (d_pupil + radius * 0.05) + tan_fwd * (radius * 0.24) + tan_up * (radius * 0.24)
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


def add_tapered_barbel(
    bm: bmesh.types.BMesh,
    base: Vector,
    tip: Vector,
    r_base: float,
    r_tip: float,
    swatch_key: str,
    face_swatches: Dict[bmesh.types.BMFace, str],
    face_bone_lock: Dict[bmesh.types.BMFace, Optional[str]],
    bone_lock: Optional[str] = "Spine_Head",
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
    vc0 = bm.verts.new(base - a_dir * (r_base * 0.45))
    vc1 = bm.verts.new(tip + a_dir * (r_tip * 0.75))

    faces: List[bmesh.types.BMFace] = []

    def add_tri(a: bmesh.types.BMVert, b: bmesh.types.BMVert, c: bmesh.types.BMVert) -> None:
        try:
            f = bm.faces.new((a, b, c))
            f.smooth = False
            face_swatches[f] = swatch_key
            face_bone_lock[f] = bone_lock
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


def add_pickerel_duckbill(
    bm: bmesh.types.BMesh,
    y_tip: float,
    y_root: float,
    z_center: float,
    root_half_w: float,
    root_half_h: float,
    dorsal_sw: str,
    flank_sw: str,
    belly_sw: str,
    face_swatches: Dict[bmesh.types.BMFace, str],
    face_bone_lock: Dict[bmesh.types.BMFace, Optional[str]],
) -> List[bmesh.types.BMFace]:
    """
    Watertight flattened esocid duckbill snout embedded cleanly into Pickerel's head
    and locked 1.0 to Spine_Head so it stays crisp and rigid during Swim_Loop & Flop_Loop.
    """
    y_mid = y_tip + 0.50 * (y_root - y_tip)
    y_front = y_tip + 0.14 * (y_root - y_tip)

    def _bill_ring(y: float, hw: float, hh: float) -> List[bmesh.types.BMVert]:
        return [
            bm.verts.new(Vector((0.0, y, z_center + hh * 0.72))),
            bm.verts.new(Vector((hw, y, z_center + hh * 0.25))),
            bm.verts.new(Vector((hw * 0.92, y, z_center - hh * 0.42))),
            bm.verts.new(Vector((0.0, y, z_center - hh * 0.78))),
            bm.verts.new(Vector((-hw * 0.92, y, z_center - hh * 0.42))),
            bm.verts.new(Vector((-hw, y, z_center + hh * 0.25))),
        ]

    r_front = _bill_ring(y_front, root_half_w * 0.52, root_half_h * 0.34)
    r_mid = _bill_ring(y_mid, root_half_w * 0.80, root_half_h * 0.62)
    r_root = _bill_ring(y_root, root_half_w, root_half_h)

    v_tip = bm.verts.new(Vector((0.0, y_tip, z_center - root_half_h * 0.05)))
    v_back = bm.verts.new(Vector((0.0, y_root + 0.05, z_center)))

    faces: List[bmesh.types.BMFace] = []

    def add_tri(a: bmesh.types.BMVert, b: bmesh.types.BMVert, c: bmesh.types.BMVert, sw: str) -> None:
        try:
            f = bm.faces.new((a, b, c))
            f.smooth = False
            face_swatches[f] = sw
            face_bone_lock[f] = "Spine_Head"
            faces.append(f)
        except ValueError:
            pass

    for k in range(6):
        kn = (k + 1) % 6
        sw_band = dorsal_sw if k in (0, 5) else (belly_sw if k in (2, 3) else flank_sw)
        add_tri(v_tip, r_front[k], r_front[kn], sw_band)
        add_tri(r_front[k], r_mid[k], r_mid[kn], sw_band)
        add_tri(r_front[k], r_mid[kn], r_front[kn], sw_band)
        add_tri(r_mid[k], r_root[k], r_root[kn], sw_band)
        add_tri(r_mid[k], r_root[kn], r_mid[kn], sw_band)
        add_tri(v_back, r_root[kn], r_root[k], sw_band)

    ensure_shell_outward_normals(bm, faces)
    return faces


def add_flatfish_spot_gem(
    bm: bmesh.types.BMesh,
    center: Vector,
    radius: float,
    swatch_key: str,
    face_swatches: Dict[bmesh.types.BMFace, str],
    face_bone_lock: Dict[bmesh.types.BMFace, Optional[str]],
) -> List[bmesh.types.BMFace]:
    """Low-relief watertight ocellated spot disc sunk cleanly onto the +Z ocular side."""
    ring = [
        bm.verts.new(center + Vector((radius, 0.0, 0.0))),
        bm.verts.new(center + Vector((0.0, radius, 0.0))),
        bm.verts.new(center + Vector((-radius, 0.0, 0.0))),
        bm.verts.new(center + Vector((0.0, -radius, 0.0))),
    ]
    v_top = bm.verts.new(center + Vector((0.0, 0.0, radius * 0.24)))
    v_bot = bm.verts.new(center + Vector((0.0, 0.0, -radius * 0.35)))
    faces: List[bmesh.types.BMFace] = []
    for k in range(4):
        kn = (k + 1) % 4
        for tri in ((v_top, ring[k], ring[kn]), (v_bot, ring[kn], ring[k])):
            try:
                f = bm.faces.new(tri)
                f.smooth = False
                face_swatches[f] = swatch_key
                face_bone_lock[f] = None
                faces.append(f)
            except ValueError:
                pass
    ensure_shell_outward_normals(bm, faces)
    return faces


# ---------------------------------------------------------------------------
# Body Lofting (Nose at Blender -Y, Tail at +Y, 14 Longitudinal Rings)
# ---------------------------------------------------------------------------

def _body_y_bounds(length: float, body_frac: float) -> Tuple[float, float, float]:
    y_nose = -0.45 * length
    y_tail = 0.55 * length
    y_body_end = y_nose + body_frac * length
    return (y_nose, y_body_end, y_tail)


def _interp_profile(spec: SpeciesSpec, t: float) -> Tuple[float, float, float]:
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
    is_flatfish: bool = False,
) -> List[Vector]:
    z_mid = 0.5 * (z_top + z_bot)
    if is_flatfish:
        # Wide flattened diamond/oval horizontal cross-section: gently arched +Z ocular dome,
        # very flat -Z blind underside, tapered crisp lateral edges where perimeter fringes attach.
        z_up = z_mid + (z_top - z_mid) * 0.72
        z_lo = z_mid - (z_mid - z_bot) * 0.86
        w_up = half_w * 0.64
        w_lo = half_w * 0.70
    else:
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
    For horizontal flatfish (Flounder/Sole):
      quad_idx 0,7,1,6 = +Z ocular upper side | quad_idx 2,5,3,4 = pure pale -Z blind underside
    """
    sid = spec.species_id
    dorsal = f"{sid}:dorsal"
    flank = f"{sid}:flank"
    belly = f"{sid}:belly"
    accent = f"{sid}:accent"
    accent2 = f"{sid}:accent2" if spec.hex_secondary_accent else accent

    if spec.is_flatfish:
        if quad_idx in (2, 3, 4, 5):
            return belly  # Pure pale blind underside
        if spec.pattern == "flounder_spots":
            if quad_idx in (0, 7) and band_idx in (3, 7, 10):
                return dorsal
            if quad_idx in (1, 6) and band_idx in (4, 8):
                return accent
            return dorsal if quad_idx in (0, 7) else flank
        if spec.pattern == "sole_mottle":
            if band_idx in (2, 5, 8, 11) and quad_idx in (0, 7):
                return dorsal
            if band_idx in (4, 9) and quad_idx in (1, 6):
                return accent
            return flank if quad_idx in (1, 6) else dorsal

    if quad_idx in (3, 4):
        return belly

    if spec.pattern == "tilapia_bars":
        if band_idx in (3, 5, 7, 9, 11) and quad_idx in (0, 7, 1, 6):
            return accent
        if band_idx == 2 and quad_idx in (2, 5):
            return accent2
        return dorsal if quad_idx in (0, 7) else flank

    if spec.pattern == "crappie_calico":
        # Crisp dappled calico speckles across upper flanks & back
        if ((band_idx + quad_idx) % 3 == 0) and band_idx >= 2 and quad_idx in (0, 7, 1, 6):
            return accent
        return dorsal if quad_idx in (0, 7) else flank

    if spec.pattern == "whitefish_ice":
        if quad_idx in (0, 7):
            return dorsal
        if quad_idx in (1, 6) and 2 <= band_idx <= 10:
            return accent
        return flank

    if spec.pattern == "grayling_sapphire":
        if quad_idx in (0, 7):
            return dorsal
        if quad_idx in (1, 6) and band_idx in (3, 5, 7, 9):
            return accent
        return flank

    if spec.pattern == "shad_shoulder_spot":
        # Signature dark shoulder spot behind gill cover + silvery-aqua lateral glint
        if band_idx == 3 and quad_idx in (1, 6):
            return accent
        if quad_idx in (0, 7):
            return dorsal
        if quad_idx in (1, 6) and 5 <= band_idx <= 10:
            return accent2
        return flank

    if spec.pattern == "cod_lateral_line":
        # Signature pale curved lateral line across mid-flank
        if quad_idx in (0, 7):
            return dorsal
        if quad_idx in (1, 6) and band_idx in (2, 3, 4, 5):
            return accent
        if quad_idx in (2, 5) and band_idx in (6, 7, 8, 9, 10):
            return accent
        return flank

    if spec.pattern == "pickerel_chain":
        # Bold dark teardrop bar under eye (band 1) + interlocking chain-link flank pattern
        if band_idx == 1 and quad_idx in (2, 5):
            return accent
        if quad_idx in (1, 6) and band_idx in (3, 5, 7, 9, 11):
            return accent
        if quad_idx in (2, 5) and band_idx in (4, 6, 8, 10):
            return accent
        return dorsal if quad_idx in (0, 7) else flank

    return dorsal if quad_idx in (0, 7) else flank


def write_srgb_vertex_colors(
    mesh: bpy.types.Mesh,
    poly_srgb: Sequence[Tuple[float, float, float, float]],
) -> None:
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
    bm = bmesh.new()
    face_swatches: Dict[bmesh.types.BMFace, str] = {}
    face_bone_lock: Dict[bmesh.types.BMFace, Optional[str]] = {}

    L = spec.length
    H = spec.max_height
    W = spec.max_width
    y_nose, y_body_end, y_tail = _body_y_bounds(L, spec.body_frac)

    bill_len = spec.duckbill_len_frac * L
    y_torso_start = y_nose + bill_len
    torso_len = y_body_end - y_torso_start

    def body_at(t: float) -> Tuple[float, float, float, float]:
        hm, wm, zs = _interp_profile(spec, t)
        y = y_torso_start + t * torso_len
        h_val = H * hm
        hw = 0.5 * W * wm
        z_center = H * zs
        z_top = z_center + h_val * spec.dorsal_bias
        z_bot = z_center - h_val * (1.0 - spec.dorsal_bias)
        return (y, hw, z_top, z_bot)

    sid = spec.species_id
    dorsal_sw = f"{sid}:dorsal"
    flank_sw = f"{sid}:flank"
    belly_sw = f"{sid}:belly"
    fin_sw = f"{sid}:fin"
    acc_sw = f"{sid}:accent"
    acc2_sw = f"{sid}:accent2" if spec.hex_secondary_accent else acc_sw

    # 1. Lofted 14-ring body shell
    rings: List[List[bmesh.types.BMVert]] = []
    for t in BODY_RING_TS:
        y, hw, z_top, z_bot = body_at(t)
        coords = _make_octa_ring_coords(y, hw, z_top, z_bot, spec.flat_belly, spec.keel_sharp, spec.is_flatfish)
        rings.append([bm.verts.new(c) for c in coords])

    _, hw0, zt0, zb0 = body_at(0.04)
    z_nose = 0.5 * (zt0 + zb0) + spec.nose_droop * H
    v_nose = bm.verts.new(Vector((0.0, y_torso_start, z_nose)))

    _, _, zt_e, zb_e = body_at(0.985)
    v_ped_end = bm.verts.new(Vector((0.0, y_body_end + 0.015 * L, 0.5 * (zt_e + zb_e))))

    body_faces: List[bmesh.types.BMFace] = []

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

    first_ring = rings[0]
    for q in range(8):
        qn = (q + 1) % 8
        if spec.is_flatfish:
            sw = dorsal_sw if q in (0, 7, 1, 6) else belly_sw
        else:
            sw = dorsal_sw if q in (0, 7) else (belly_sw if q in (3, 4) else flank_sw)
        add_body_tri(v_nose, first_ring[q], first_ring[qn], sw, lock="Spine_Head")

    for r_i in range(len(rings) - 1):
        ra = rings[r_i]
        rb = rings[r_i + 1]
        for q in range(8):
            qn = (q + 1) % 8
            sw = _pick_body_swatch(spec, r_i, q)
            add_body_tri(ra[q], rb[q], rb[qn], sw, lock=None)
            add_body_tri(ra[q], rb[qn], ra[qn], sw, lock=None)

    last_ring = rings[-1]
    for q in range(8):
        qn = (q + 1) % 8
        if spec.is_flatfish:
            sw = dorsal_sw if q in (0, 7, 1, 6) else belly_sw
        else:
            sw = dorsal_sw if q in (0, 7) else (belly_sw if q in (3, 4) else flank_sw)
        add_body_tri(v_ped_end, last_ring[qn], last_ring[q], sw, lock=None)

    ensure_shell_outward_normals(bm, body_faces)

    # Optional Pickerel flattened esocid duckbill snout (locked 1.0 to Spine_Head)
    if bill_len > 0.0:
        add_pickerel_duckbill(
            bm,
            y_tip=y_nose,
            y_root=y_torso_start + 0.06 * torso_len,
            z_center=z_nose,
            root_half_w=hw0 * 0.90,
            root_half_h=0.46 * (zt0 - zb0),
            dorsal_sw=dorsal_sw,
            flank_sw=flank_sw,
            belly_sw=belly_sw,
            face_swatches=face_swatches,
            face_bone_lock=face_bone_lock,
        )

    # 2. Caudal (Tail) Fin — horizontal plane for flatfish, vertical plane for standard fish
    tail_root_y = y_body_end - 0.04 * L
    tail_len = y_tail - tail_root_y
    _, hwc, zt_c, zb_c = body_at(0.95)
    z_tail_mid = 0.5 * (zt_c + zb_c)

    if spec.is_flatfish:
        half_span = 0.5 * W * spec.caudal_height
        ped_w = max(0.08 * W, hwc * 0.85)
        if spec.caudal_style == "flat_wide_v":
            tail_outline = [
                (0.0, -ped_w),
                (tail_len * 0.48, -half_span * 0.84),
                (tail_len * 0.96, -half_span),
                (tail_len * 1.00, -half_span * 0.42),
                (tail_len * 0.88, 0.0),
                (tail_len * 1.00, half_span * 0.42),
                (tail_len * 0.96, half_span),
                (tail_len * 0.48, half_span * 0.84),
                (0.0, ped_w),
            ]
        else:  # "flat_fan" (Sole rounded ribbon fan tail)
            tail_outline = [
                (0.0, -ped_w * 1.05),
                (tail_len * 0.42, -half_span * 0.92),
                (tail_len * 0.84, -half_span * 0.78),
                (tail_len * 1.00, -half_span * 0.30),
                (tail_len * 1.00, half_span * 0.30),
                (tail_len * 0.84, half_span * 0.78),
                (tail_len * 0.42, half_span * 0.92),
                (0.0, ped_w * 1.05),
            ]
        add_beveled_planar_fin(
            bm,
            tail_outline,
            basis_origin=Vector((0.0, tail_root_y, z_tail_mid)),
            basis_u=Vector((0.0, 1.0, 0.0)),
            basis_v=Vector((1.0, 0.0, 0.0)),
            basis_n=Vector((0.0, 0.0, 1.0)),
            root_half_thick=max(0.026, 0.14 * H),
            tip_half_thick=max(0.012, 0.06 * H),
            swatch_key=fin_sw,
            bone_lock=None,
            face_swatches=face_swatches,
            face_bone_lock=face_bone_lock,
        )
    else:
        ch = 0.5 * H * spec.caudal_height
        ped_half_h = max(0.06 * H, 0.42 * (zt_c - zb_c))
        tail_origin = Vector((0.0, tail_root_y, z_tail_mid))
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
        elif spec.caudal_style == "broom_cut":
            caudal_outline = [
                (0.0, -ped_half_h),
                (tail_len * 0.48, -ch * 0.80),
                (tail_len * 0.96, -ch * 0.94),
                (tail_len * 1.00, -ch * 0.36),
                (tail_len * 0.96, 0.0),
                (tail_len * 1.00, ch * 0.36),
                (tail_len * 0.96, ch * 0.94),
                (tail_len * 0.48, ch * 0.80),
                (0.0, ped_half_h),
            ]
        else:  # "notched"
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
            bone_lock=None,
            face_swatches=face_swatches,
            face_bone_lock=face_bone_lock,
        )

    # 3. Dorsal / Anal / Perimeter Fins
    if spec.is_flatfish:
        # Continuous segmented horizontal perimeter dorsal & anal fringes along +X and -X
        fringe_w = W * spec.dorsal_height
        t_stops = (0.14, 0.28, 0.42, 0.56, 0.70, 0.84, 0.95)
        w_mults = (0.28, 0.82, 1.00, 0.96, 0.80, 0.56, 0.22)
        rim_sw = acc2_sw if spec.species_id == "Sole" else fin_sw
        for side in (1.0, -1.0):
            st_list: List[Tuple[float, float, float, float]] = []
            for tp, wm in zip(t_stops, w_mults):
                yp, hwp, ztp, zbp = body_at(tp)
                zm = 0.5 * (ztp + zbp)
                xr = side * max(0.02, hwp - 0.08 * W)
                xt = side * (hwp + fringe_w * wm)
                st_list.append((yp, xr, xt, zm))
            add_segmented_horizontal_fringe(
                bm, st_list,
                root_half_thick=max(0.022, 0.12 * H),
                tip_half_thick=max(0.010, 0.045 * H),
                top_swatch=fin_sw,
                bot_swatch=belly_sw,
                rim_swatch=rim_sw,
                face_swatches=face_swatches,
                face_bone_lock=face_bone_lock,
            )

        # Single small ocular-side pectoral fin on +Z upper surface
        yp, hwp, ztp, _ = body_at(0.32)
        p_len = L * spec.pectoral_size
        p_origin = Vector((hwp * 0.28, yp, ztp - 0.02))
        p_outline = [
            (-0.04 * p_len, -p_len * 0.20),
            (p_len * 0.50, -p_len * 0.34),
            (p_len * 1.00, 0.0),
            (p_len * 0.56, p_len * 0.30),
            (-0.04 * p_len, p_len * 0.20),
        ]
        add_beveled_planar_fin(
            bm, p_outline, p_origin,
            basis_u=Vector((0.36, 0.88, 0.30)).normalized(),
            basis_v=Vector((0.92, -0.34, -0.18)).normalized(),
            basis_n=Vector((-0.05, -0.34, 0.94)).normalized(),
            root_half_thick=0.016,
            tip_half_thick=0.008,
            swatch_key=acc_sw if spec.species_id == "Sole" else fin_sw,
            bone_lock=None,
            face_swatches=face_swatches,
            face_bone_lock=face_bone_lock,
        )

        # Migrated pair of glossy catchlight eyes on the +Z ocular upper side (locked Spine_Head = 1.0)
        te, x_frac, _ = spec.eye_pos
        ye1, hwe1, zte1, _ = body_at(te)
        ye2, hwe2, zte2, _ = body_at(te + 0.05)
        eye_r = max(0.068, W * spec.eye_radius)
        iris_sw = "eye:gold" if spec.eye_iris_style == "gold_ring" else "eye:cream"
        eye_coords = (
            (Vector((+hwe1 * x_frac * 0.45, ye1, zte1 + eye_r * 0.14)), Vector((0.18, -0.22, 0.96))),
            (Vector((+hwe2 * x_frac * 1.45, ye2, zte2 + eye_r * 0.06)), Vector((0.36, -0.18, 0.91))),
        )
        for ec, en in eye_coords:
            add_chibi_eye_with_catchlight(
                bm, center=ec, out_normal=en, radius=eye_r,
                iris_swatch=iris_sw, pupil_swatch="eye:pupil", catchlight_swatch="eye:catchlight",
                face_swatches=face_swatches, face_bone_lock=face_bone_lock, segments=8,
            )

        # Raised tangerine ocellated spot gems on Flounder's ocular +Z upper side
        if spec.species_id == "Flounder":
            spot_specs = (
                (0.32, +0.34, 0.095),
                (0.46, -0.36, 0.105),
                (0.56, +0.40, 0.098),
                (0.68, -0.26, 0.088),
                (0.40, +0.04, 0.092),
            )
            for ts, xf, sr in spot_specs:
                ys, hws, zts, _ = body_at(ts)
                # Slightly lower dome z off-centerline
                z_surf = zts * (1.0 - 0.35 * abs(xf))
                add_flatfish_spot_gem(
                    bm, Vector((xf * hws, ys, z_surf + 0.008)), sr, acc_sw,
                    face_swatches, face_bone_lock,
                )
    else:
        # Standard vertical fish fins
        def dorsal_station(t_pos: float, extra_z: float) -> Tuple[float, float, float]:
            y_p, _, zt_p, _ = body_at(t_pos)
            zr = zt_p - 0.07 * H
            return (y_p, zr, max(zr + 0.04 * H, zt_p - 0.03 * H + extra_z))

        def ventral_station(t_pos: float, extra_drop: float) -> Tuple[float, float, float]:
            y_p, _, _, zb_p = body_at(t_pos)
            zr = zb_p + 0.07 * H
            return (y_p, zr, min(zr - 0.04 * H, zb_p + 0.03 * H - extra_drop))

        dh = H * spec.dorsal_height
        fin_root_t = max(0.022, 0.048 * W)
        fin_tip_t = max(0.010, 0.019 * W)

        if spec.dorsal_style == "single":
            stations = [
                dorsal_station(0.34, 0.04 * dh),
                dorsal_station(0.42, 0.96 * dh),
                dorsal_station(0.51, 0.88 * dh),
                dorsal_station(0.60, 0.56 * dh),
                dorsal_station(0.66, 0.14 * dh),
            ]
            add_segmented_medial_fin(
                bm, stations, fin_root_t, fin_tip_t, fin_sw, face_swatches, face_bone_lock,
            )
        elif spec.dorsal_style == "tilapia_cont":
            stations = [
                dorsal_station(0.24, 0.10 * dh),
                dorsal_station(0.35, 0.92 * dh),
                dorsal_station(0.48, 0.96 * dh),
                dorsal_station(0.62, 1.04 * dh),
                dorsal_station(0.75, 0.88 * dh),
                dorsal_station(0.83, 0.18 * dh),
            ]
            add_segmented_medial_fin(
                bm, stations, fin_root_t, fin_tip_t, dorsal_sw, face_swatches, face_bone_lock,
                tip_swatch_key=fin_sw,
            )
        elif spec.dorsal_style == "crappie_mirror":
            # Tall rear-shifted sail mirroring the deep crappie anal fin
            stations = [
                dorsal_station(0.42, 0.12 * dh),
                dorsal_station(0.51, 0.96 * dh),
                dorsal_station(0.61, 1.06 * dh),
                dorsal_station(0.72, 0.86 * dh),
                dorsal_station(0.81, 0.18 * dh),
            ]
            add_segmented_medial_fin(
                bm, stations, fin_root_t, fin_tip_t, fin_sw, face_swatches, face_bone_lock,
                spot_swatch_key=acc_sw, spot_indices=(1, 2),
            )
        elif spec.dorsal_style == "grayling_sail":
            # Enormous 6-segment sapphire sailboat dorsal with aqua spots & rose rim!
            stations = [
                dorsal_station(0.26, 0.12 * dh),
                dorsal_station(0.35, 0.88 * dh),
                dorsal_station(0.45, 1.04 * dh),
                dorsal_station(0.55, 1.02 * dh),
                dorsal_station(0.65, 0.86 * dh),
                dorsal_station(0.74, 0.22 * dh),
            ]
            add_segmented_medial_fin(
                bm, stations, fin_root_t, fin_tip_t, fin_sw, face_swatches, face_bone_lock,
                tip_swatch_key=acc2_sw, spot_swatch_key=acc_sw, spot_indices=(1, 3),
            )
        elif spec.dorsal_style == "rear_esocid":
            # Pickerel rear-set dorsal fin opposing the anal fin
            stations = [
                dorsal_station(0.66, 0.08 * dh),
                dorsal_station(0.73, 1.02 * dh),
                dorsal_station(0.82, 0.78 * dh),
                dorsal_station(0.89, 0.18 * dh),
            ]
            add_segmented_medial_fin(
                bm, stations, fin_root_t, fin_tip_t, fin_sw, face_swatches, face_bone_lock,
            )
        elif spec.dorsal_style == "cod_triple":
            # Unmistakable Atlantic Cod THREE separate rounded dorsal fins
            d1 = [dorsal_station(0.26, 0.08 * dh), dorsal_station(0.33, 1.04 * dh), dorsal_station(0.40, 0.76 * dh), dorsal_station(0.44, 0.12 * dh)]
            d2 = [dorsal_station(0.48, 0.08 * dh), dorsal_station(0.55, 0.94 * dh), dorsal_station(0.63, 0.74 * dh), dorsal_station(0.67, 0.12 * dh)]
            d3 = [dorsal_station(0.71, 0.08 * dh), dorsal_station(0.78, 0.84 * dh), dorsal_station(0.86, 0.16 * dh)]
            add_segmented_medial_fin(bm, d1, fin_root_t, fin_tip_t, dorsal_sw, face_swatches, face_bone_lock)
            add_segmented_medial_fin(bm, d2, fin_root_t, fin_tip_t, fin_sw, face_swatches, face_bone_lock)
            add_segmented_medial_fin(bm, d3, fin_root_t, fin_tip_t, fin_sw, face_swatches, face_bone_lock)

        if spec.has_adipose:
            ad_h = min(H * 0.24, dh * 0.40)
            ad_st = [
                dorsal_station(0.77, 0.08 * ad_h),
                dorsal_station(0.82, ad_h),
                dorsal_station(0.87, 0.22 * ad_h),
            ]
            add_segmented_medial_fin(
                bm, ad_st, max(0.018, 0.036 * W), max(0.010, 0.018 * W), fin_sw,
                face_swatches, face_bone_lock,
            )

        # Anal Fin(s)
        if spec.anal_style == "cod_double":
            ah = H * 0.32
            a1 = [ventral_station(0.50, 0.08 * ah), ventral_station(0.58, 0.96 * ah), ventral_station(0.66, 0.16 * ah)]
            a2 = [ventral_station(0.71, 0.08 * ah), ventral_station(0.78, 0.86 * ah), ventral_station(0.86, 0.16 * ah)]
            add_segmented_medial_fin(bm, a1, max(0.020, 0.042 * W), max(0.010, 0.018 * W), fin_sw, face_swatches, face_bone_lock)
            add_segmented_medial_fin(bm, a2, max(0.020, 0.042 * W), max(0.010, 0.018 * W), fin_sw, face_swatches, face_bone_lock)
        elif spec.anal_style == "crappie_mirror":
            ah = H * 0.42
            anal_st = [
                ventral_station(0.44, 0.12 * ah),
                ventral_station(0.54, 1.02 * ah),
                ventral_station(0.66, 0.92 * ah),
                ventral_station(0.78, 0.68 * ah),
                ventral_station(0.84, 0.16 * ah),
            ]
            add_segmented_medial_fin(
                bm, anal_st, max(0.020, 0.042 * W), max(0.010, 0.018 * W), fin_sw,
                face_swatches, face_bone_lock, spot_swatch_key=acc_sw, spot_indices=(1, 2),
            )
        elif spec.anal_style == "rear_esocid":
            ah = H * 0.56
            anal_st = [
                ventral_station(0.67, 0.08 * ah),
                ventral_station(0.74, 1.02 * ah),
                ventral_station(0.82, 0.74 * ah),
                ventral_station(0.89, 0.18 * ah),
            ]
            add_segmented_medial_fin(bm, anal_st, max(0.020, 0.042 * W), max(0.010, 0.018 * W), fin_sw, face_swatches, face_bone_lock)
        elif spec.anal_style == "rounded":
            ah = H * 0.34
            anal_st = [
                ventral_station(0.58, 0.08 * ah),
                ventral_station(0.66, 1.00 * ah),
                ventral_station(0.76, 0.86 * ah),
                ventral_station(0.84, 0.18 * ah),
            ]
            add_segmented_medial_fin(bm, anal_st, max(0.020, 0.042 * W), max(0.010, 0.018 * W), fin_sw, face_swatches, face_bone_lock)
        else:  # "small"
            ah = H * 0.28
            anal_st = [
                ventral_station(0.65, 0.08 * ah),
                ventral_station(0.73, 0.96 * ah),
                ventral_station(0.82, 0.18 * ah),
            ]
            add_segmented_medial_fin(bm, anal_st, max(0.020, 0.042 * W), max(0.010, 0.018 * W), fin_sw, face_swatches, face_bone_lock)

        # Paired Pectoral Fins
        t_pec = 0.23 if spec.archetype == "Ambush" else 0.27
        yp, hwp, ztp, zbp = body_at(t_pec)
        z_pec = zbp + 0.30 * (ztp - zbp)
        p_len = L * spec.pectoral_size
        for side in (1.0, -1.0):
            origin = Vector((side * (hwp * 0.88), yp, z_pec))
            if spec.pectoral_style == "fan_med":
                bu = Vector((side * 0.74, 0.62, -0.24)).normalized()
                bv = Vector((0.0, 0.26, 0.96)).normalized()
                bn = bu.cross(bv).normalized()
                bv = bn.cross(bu).normalized()
                chord = p_len * 0.52
                p_outline = [
                    (-0.06 * p_len, -chord * 0.30),
                    (p_len * 0.46, -chord * 0.54),
                    (p_len * 0.94, -chord * 0.32),
                    (p_len * 1.00, chord * 0.14),
                    (p_len * 0.62, chord * 0.48),
                    (-0.06 * p_len, chord * 0.32),
                ]
            else:
                bu = Vector((side * 0.68, 0.69, -0.24)).normalized()
                bv = Vector((0.0, 0.24, 0.97)).normalized()
                bn = bu.cross(bv).normalized()
                bv = bn.cross(bu).normalized()
                chord = p_len * 0.40
                p_outline = [
                    (-0.06 * p_len, -chord * 0.28),
                    (p_len * 0.50, -chord * 0.42),
                    (p_len * 1.00, -chord * 0.04),
                    (p_len * 0.60, chord * 0.38),
                    (-0.06 * p_len, chord * 0.28),
                ]
            add_beveled_planar_fin(
                bm, p_outline, origin, bu, bv, bn,
                max(0.016, 0.034 * W), max(0.009, 0.015 * W), fin_sw, None,
                face_swatches, face_bone_lock,
            )

        # Paired Pelvic Fins
        if spec.pelvic_size > 0.0:
            t_pel = 0.50 if spec.archetype == "Ambush" else 0.44
            yv, hwv, _, zbv = body_at(t_pel)
            v_len = L * spec.pelvic_size
            pel_sw = acc2_sw if spec.species_id == "Grayling" else fin_sw
            for side in (1.0, -1.0):
                origin = Vector((side * max(0.025, hwv * 0.46), yv, zbv + 0.04 * H))
                bu = Vector((side * 0.48, 0.58, -0.66)).normalized()
                bv = Vector((side * 0.78, -0.24, 0.58)).normalized()
                bn = bu.cross(bv).normalized()
                bv = bn.cross(bu).normalized()
                chord = v_len * 0.48
                v_outline = [
                    (-0.06 * v_len, -chord * 0.28),
                    (v_len * 0.54, -chord * 0.48),
                    (v_len * 1.00, 0.0),
                    (v_len * 0.60, chord * 0.42),
                    (-0.06 * v_len, chord * 0.28),
                ]
                add_beveled_planar_fin(
                    bm, v_outline, origin, bu, bv, bn,
                    max(0.015, 0.028 * W), max(0.009, 0.014 * W), pel_sw, None,
                    face_swatches, face_bone_lock,
                )

        # Balanced Glossy Stylized Eyes (Spine_Head = 1.0)
        te, w_frac, z_frac = spec.eye_pos
        ye, hwe, zte, zbe = body_at(te)
        z_mid_e = 0.5 * (zte + zbe)
        z_half_e = 0.5 * (zte - zbe)
        z_eye = z_mid_e + z_half_e * z_frac
        eye_r = max(0.056, H * spec.eye_radius)
        iris_sw = "eye:gold" if spec.eye_iris_style == "gold_ring" else "eye:cream"
        for side in (1.0, -1.0):
            eye_center = Vector((side * hwe * w_frac, ye, z_eye))
            out_n = Vector((side * 0.90, -0.40, 0.08)).normalized()
            add_chibi_eye_with_catchlight(
                bm, center=eye_center, out_normal=out_n, radius=eye_r,
                iris_swatch=iris_sw, pupil_swatch="eye:pupil", catchlight_swatch="eye:catchlight",
                face_swatches=face_swatches, face_bone_lock=face_bone_lock, segments=8,
            )

        # Single Atlantic Cod Chin Barbel (Spine_Head = 1.0)
        if spec.barbel_style == "cod_chin":
            yb_c, _, _, zbb_c = body_at(0.07)
            base_c = Vector((0.0, yb_c - 0.01 * L, zbb_c + 0.06 * H))
            tip_c = Vector((0.0, yb_c - 0.03 * L, zbb_c - 0.16 * H))
            add_tapered_barbel(bm, base_c, tip_c, 0.042, 0.016, acc2_sw, face_swatches, face_bone_lock)

    # 4. UV Mapping + `.color_srgb` Vertex Colors + Bone Locks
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

    write_srgb_vertex_colors(mesh, poly_srgb)

    obj = bpy.data.objects.new(f"Fish_{sid}", mesh)
    return obj, vert_bone_lock


# ---------------------------------------------------------------------------
# Lightweight Shadow Proxy Builder — ONLY Shadow_Flat (for Flounder & Sole)
# ---------------------------------------------------------------------------

def build_shadow_flat_mesh(
    gspec: ShadowGroupSpec,
    atlas: PaletteAtlas,
    mat: bpy.types.Material,
) -> Tuple[bpy.types.Object, Dict[int, str]]:
    """
    Broad flattened horizontal diamond-oval silhouette (~116-132 tris, < 180 cap)
    shared by Flounder and Sole, bound to the exact same 4-bone FishRig.
    """
    bm = bmesh.new()
    face_swatches: Dict[bmesh.types.BMFace, str] = {}
    face_bone_lock: Dict[bmesh.types.BMFace, Optional[str]] = {}

    L = gspec.length
    W = gspec.max_width
    H = gspec.max_height
    y_nose, y_body_end, y_tail = _body_y_bounds(L, gspec.body_frac)
    body_len = y_body_end - y_nose

    profile = (
        (0.06, 0.30), (0.16, 0.66), (0.30, 0.94), (0.46, 1.00),
        (0.62, 0.90), (0.76, 0.66), (0.88, 0.38), (0.985, 0.22),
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

    # Wide horizontal rounded/notched flatfish tail silhouette
    tail_root_y = y_body_end - 0.05 * L
    tail_len = y_tail - tail_root_y
    half_span = 0.28 * W
    ped_w = 0.11 * W
    tail_outline = [
        (0.0, -ped_w),
        (tail_len * 0.46, -half_span * 0.88),
        (tail_len * 0.94, -half_span * 0.96),
        (tail_len * 1.00, -half_span * 0.36),
        (tail_len * 0.92, 0.0),
        (tail_len * 1.00, half_span * 0.36),
        (tail_len * 0.94, half_span * 0.96),
        (tail_len * 0.46, half_span * 0.88),
        (0.0, ped_w),
    ]
    add_beveled_planar_fin(
        bm,
        tail_outline,
        basis_origin=Vector((0.0, tail_root_y, 0.0)),
        basis_u=Vector((0.0, 1.0, 0.0)),
        basis_v=Vector((1.0, 0.0, 0.0)),
        basis_n=Vector((0.0, 0.0, 1.0)),
        root_half_thick=0.036,
        tip_half_thick=0.018,
        swatch_key="shadow:fin",
        bone_lock=None,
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
        "roblox_z_bounds_expected": [round(min(ys), 4), round(max(ys), 4)],
        "has_uv": len(mesh.uv_layers) > 0,
        "has_vcol": "Col" in mesh.color_attributes,
        "max_bone_influences": max_influences,
        "unnormalized_vertices": unnormalized_verts,
    }


# ---------------------------------------------------------------------------
# Shared 4-Bone Spine Armature & Biomechanical Actions (Blender 5.3 Slotted)
# ---------------------------------------------------------------------------

def _spine_joint_ys(length: float) -> Tuple[float, float, float, float, float]:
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
    deriv_fn: Callable[[str, int, float], float],
) -> Tuple[int, int]:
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
        raise RuntimeError(f"{action.name}: expected {len(BONE_NAMES) * 3} rotation curves, got {rot_curves}")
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
    u = t % period
    n = len(samples)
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
    archetype: str,
    species_id: Optional[str] = None,
) -> Dict[str, Dict[str, object]]:
    if arm_obj.animation_data is None:
        arm_obj.animation_data_create()
    anim_data = arm_obj.animation_data

    for tr in list(anim_data.nla_tracks):
        anim_data.nla_tracks.remove(tr)

    for pb in arm_obj.pose.bones:
        pb.rotation_mode = "XYZ"

    # ---- 1. Swim_Loop (exact frames 1..30 = 1.0s @ 30 FPS) ----
    profile = BCF_SWIM_PROFILES.get(archetype, BCF_SWIM_PROFILES["Cruiser"])
    swim_axis: int = int(profile["axis"])  # type: ignore[arg-type]
    amps_deg: Dict[str, float] = profile["amps_deg"]  # type: ignore[assignment]
    phases_deg: Dict[str, float] = profile["phases_deg"]  # type: ignore[assignment]
    nuance_map = SPECIES_SWIM_NUANCE.get(species_id or "", {})

    swim_amps = {b: math.radians(amps_deg[b] * nuance_map.get(b, 1.0)) for b in BONE_NAMES}
    swim_phases = {b: math.radians(phases_deg[b]) for b in BONE_NAMES}
    omega_swim = (2.0 * math.pi) / float(SWIM_FRAMES)
    swim_key_frames = list(range(1, SWIM_FRAMES, 2)) + [SWIM_FRAMES]

    def eval_swim_frame(bname: str, frame: float) -> Vec3:
        phi = omega_swim * (frame - 1.0)
        ang = swim_amps[bname] * math.sin(phi + swim_phases[bname])
        if swim_axis == 0:
            return (ang, 0.0, 0.0)
        return (0.0, 0.0, ang)

    def deriv_swim_frame(bname: str, axis_idx: int, frame: float) -> float:
        if axis_idx != swim_axis:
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

    swim_curves, swim_kfs = _apply_analytic_hermite_bezier(act_swim, slot_swim, deriv_swim_frame)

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
        "swim_axis": "pitch_X" if swim_axis == 0 else "yaw_Z",
        "keyframes_per_curve": swim_kfs,
        "interpolation": "BEZIER",
        "rotation_only_curves": swim_curves,
    }

    # ---- 2. C-Start Flop_Loop (exact frames 1..24 = 0.8s @ 30 FPS) ----
    P_FLOP = float(FLOP_FRAMES)
    yaw_knots = (
        (0.0,  0.32),
        (4.0,  0.88),
        (9.5, -1.00),
        (16.0, 0.72),
        (20.5, -0.34),
    )
    pitch_knots = (
        (0.0,  -0.25),
        (4.5,  -0.78),
        (9.5,   1.00),
        (15.5, -0.62),
        (20.5,  0.48),
    )
    roll_knots = (
        (0.0,   0.45),
        (4.5,   0.92),
        (10.0, -1.00),
        (16.5,  0.76),
        (21.0, -0.22),
    )

    fprof = FLOP_ARCHETYPE_PROFILES.get(archetype, FLOP_ARCHETYPE_PROFILES["Cruiser"])
    flop_yaws = {b: math.radians(fprof["yaw"][b]) for b in BONE_NAMES}
    flop_pitches = {b: math.radians(fprof["pitch"][b]) for b in BONE_NAMES}
    flop_rolls = {b: math.radians(fprof["roll"][b]) for b in BONE_NAMES}
    flop_lag_frames = {"Spine_Head": 0.0, "Spine_Mid": 0.5, "Spine_Tail": 1.6, "Tail_Fin": 2.8}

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

    flop_curves, flop_kfs = _apply_analytic_hermite_bezier(act_flop, slot_flop, deriv_flop_frame)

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
        "style": f"c_start_{archetype.lower()}",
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
    assert head_y < tail_y, f"{fbx_path}: expected Spine_Head (-Y / Roblox -Z) < Tail_Fin (+Y / Roblox +Z)"

    ys = [(mobj.matrix_world @ v.co).y for v in mobj.data.vertices]
    nose_y_min = round(min(ys), 4)
    tail_y_max = round(max(ys), 4)
    assert nose_y_min < 0.0 and tail_y_max > 0.0, f"{fbx_path}: bounds not straddling pivot ({nose_y_min}, {tail_y_max})"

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
    world.color = (0.19, 0.24, 0.30)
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
    os.makedirs(os.path.dirname(out_path), exist_ok=True)
    sheet_scene = bpy.data.scenes.new("ContactSheetScene")
    _configure_workbench_scene(sheet_scene, 2400, 2250)

    label_mat = bpy.data.materials.new("MAT_SheetLabel")
    label_mat.diffuse_color = (0.94, 0.96, 0.99, 1.0)

    col_spacing = 5.8
    row_spacing = 4.0

    def place_clone(mesh_obj: bpy.types.Object, loc: Vector, rot: Euler) -> bpy.types.Object:
        c = bpy.data.objects.new(f"SHEET_{mesh_obj.name}", mesh_obj.data)
        c.location = loc
        c.rotation_euler = rot
        sheet_scene.collection.objects.link(c)
        return c

    rot_3q = Euler((math.radians(12.0), math.radians(-8.0), math.radians(58.0)), "XYZ")
    rot_flat_3q = Euler((math.radians(48.0), math.radians(-18.0), math.radians(62.0)), "XYZ")
    rot_side = Euler((0.0, 0.0, math.radians(90.0)), "XYZ")
    rot_top = Euler((math.radians(90.0), math.radians(-90.0), 0.0), "XYZ")

    for idx, (spec, _, mesh_obj) in enumerate(hero_pairs):
        col = idx % 5
        sub_row = idx // 5
        x = (col - 2.0) * col_spacing

        # Rows 0-1: 3/4 Beauty views (tilted higher for horizontal flatfish so ocular eyes & spots shine)
        z_3q = (3.0 - sub_row) * row_spacing
        place_clone(mesh_obj, Vector((x, 0.0, z_3q)), rot_flat_3q if spec.is_flatfish else rot_3q)
        _add_label(sheet_scene, f"{spec.species_id} 3/4", Vector((x, -1.8, z_3q - 1.55)), 0.36, label_mat)

        # Rows 2-3: Side profile views
        z_side = (1.0 - sub_row) * row_spacing
        place_clone(mesh_obj, Vector((x, 0.0, z_side)), rot_side)
        _add_label(sheet_scene, f"{spec.species_id} ({spec.size_class}/{spec.shadow_group})", Vector((x, -1.8, z_side - 1.55)), 0.32, label_mat)

        # Rows 4-5: Top-down views
        z_top = (-1.0 - sub_row) * row_spacing
        place_clone(mesh_obj, Vector((x, 0.0, z_top)), rot_top)
        _add_label(sheet_scene, f"{spec.species_id} Top", Vector((x, -1.8, z_top - 1.45)), 0.34, label_mat)

    # Row 6: Shadow_Flat (3 views: Top-Down, Side, 3/4)
    if shadow_pairs:
        gspec, _, smesh = shadow_pairs[0]
        z_shad = -3.05 * row_spacing
        place_clone(smesh, Vector((-6.5, 0.0, z_shad)), rot_top)
        _add_label(sheet_scene, f"Shadow_{gspec.group_id} (Top — NEW)", Vector((-6.5, -1.8, z_shad - 1.45)), 0.38, label_mat)
        place_clone(smesh, Vector((0.0, 0.0, z_shad)), rot_side)
        _add_label(sheet_scene, f"Shadow_{gspec.group_id} (Side)", Vector((0.0, -1.8, z_shad - 1.45)), 0.38, label_mat)
        place_clone(smesh, Vector((6.5, 0.0, z_shad)), rot_flat_3q)
        _add_label(sheet_scene, f"Shadow_{gspec.group_id} (3/4)", Vector((6.5, -1.8, z_shad - 1.45)), 0.38, label_mat)

    cam_data = bpy.data.cameras.new("SheetCam")
    cam_data.type = "ORTHO"
    cam_data.ortho_scale = 31.5
    cam_obj = bpy.data.objects.new("SheetCam", cam_data)
    cam_obj.location = Vector((0.0, -26.0, -0.15))
    cam_obj.rotation_euler = Euler((math.pi / 2.0, 0.0, 0.0), "XYZ")
    sheet_scene.collection.objects.link(cam_obj)
    sheet_scene.camera = cam_obj

    sheet_scene.render.filepath = out_path
    prev_scene = bpy.context.window.scene if bpy.context.window else bpy.context.scene
    bpy.context.window.scene = sheet_scene
    bpy.ops.render.render(write_still=True)
    bpy.context.window.scene = prev_scene
    bpy.data.scenes.remove(sheet_scene)


def render_animation_qa_strip(fbx_paths: Sequence[Tuple[str, str, bool]], out_path: str) -> None:
    """
    Re-import Grayling (tall sailboat dorsal) and Flounder (dorsoventral flatfish) FBXs:
      - Row 1: Grayling Swim_Loop (Top-Down)
      - Row 2: Grayling Flop_Loop (3/4 View)
      - Row 3: Flounder Swim_Loop (Side/3/4 elevated view clearly showing dorsoventral pitch wave!)
      - Row 4: Flounder Flop_Loop (3/4 elevated view)
    """
    os.makedirs(os.path.dirname(out_path), exist_ok=True)
    qa_scene = bpy.data.scenes.new("AnimQAScene")
    _configure_workbench_scene(qa_scene, 2400, 1750)

    label_mat = bpy.data.materials.new("MAT_AnimQALabel")
    label_mat.diffuse_color = (0.94, 0.96, 0.99, 1.0)

    prev_scene = bpy.context.window.scene if bpy.context.window else bpy.context.scene
    bpy.context.window.scene = qa_scene

    swim_frames = (1, 6, 11, 16, 21, 26)
    flop_frames = (1, 5, 9, 13, 17, 21)
    col_step = 5.2

    rot_top = Euler((math.radians(90.0), math.radians(-90.0), 0.0), "XYZ")
    rot_3q = Euler((math.radians(16.0), math.radians(-10.0), math.radians(60.0)), "XYZ")
    rot_flat_swim = Euler((math.radians(24.0), math.radians(-6.0), math.radians(82.0)), "XYZ")
    rot_flat_flop = Euler((math.radians(38.0), math.radians(-14.0), math.radians(62.0)), "XYZ")

    row_zs = (6.0, 2.0, -2.2, -6.2)
    temp_objs_all: List[bpy.types.Object] = []
    temp_acts_all: List[bpy.types.Action] = []

    for pair_idx, (sp_label, fbx_path, is_flat) in enumerate(fbx_paths[:2]):
        pre_objs = set(bpy.data.objects)
        pre_acts = set(bpy.data.actions)
        bpy.ops.import_scene.fbx(filepath=fbx_path)
        new_objs = [o for o in bpy.data.objects if o not in pre_objs]
        new_acts = [a for a in bpy.data.actions if a not in pre_acts]
        temp_objs_all.extend(new_objs)
        temp_acts_all.extend(new_acts)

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
            _add_label(qa_scene, label, loc + Vector((0.0, -1.8, -1.55)), 0.34, label_mat)

        z_swim = row_zs[pair_idx * 2]
        z_flop = row_zs[pair_idx * 2 + 1]

        _assign_act(swim_act)
        for i, f in enumerate(swim_frames):
            x = (i - 2.5) * col_step
            _bake_snapshot(f, Vector((x, 0.0, z_swim)), rot_flat_swim if is_flat else rot_top, f"{sp_label} Swim f{f}")

        _assign_act(flop_act)
        for i, f in enumerate(flop_frames):
            x = (i - 2.5) * col_step
            _bake_snapshot(f, Vector((x, 0.0, z_flop)), rot_flat_flop if is_flat else rot_3q, f"{sp_label} Flop f{f}")

        arm.hide_render = True
        mobj.hide_render = True

    cam_data = bpy.data.cameras.new("AnimQACam")
    cam_data.type = "ORTHO"
    cam_data.ortho_scale = 33.0
    cam_obj = bpy.data.objects.new("AnimQACam", cam_data)
    cam_obj.location = Vector((0.0, -24.0, -0.1))
    cam_obj.rotation_euler = Euler((math.pi / 2.0, 0.0, 0.0), "XYZ")
    qa_scene.collection.objects.link(cam_obj)
    qa_scene.camera = cam_obj

    qa_scene.render.filepath = out_path
    bpy.ops.render.render(write_still=True)

    for o in temp_objs_all:
        bpy.data.objects.remove(o, do_unlink=True)
    for a in temp_acts_all:
        if a.users == 0:
            bpy.data.actions.remove(a)
    bpy.context.window.scene = prev_scene
    bpy.data.scenes.remove(qa_scene)


def layout_master_blend(
    hero_pairs: Sequence[Tuple[SpeciesSpec, bpy.types.Object, bpy.types.Object]],
    shadow_pairs: Sequence[Tuple[ShadowGroupSpec, bpy.types.Object, bpy.types.Object]],
) -> None:
    for idx, (_spec, arm_obj, _mesh_obj) in enumerate(hero_pairs):
        col = idx % 5
        row = idx // 5
        arm_obj.location = Vector(((col - 2.0) * 5.8, row * 6.0, 0.0))
    for s_idx, (_gspec, arm_obj, _mesh_obj) in enumerate(shadow_pairs):
        arm_obj.location = Vector((s_idx * 5.8, -6.0, 0.0))


# ---------------------------------------------------------------------------
# Main Batch Driver
# ---------------------------------------------------------------------------

def parse_args() -> argparse.Namespace:
    argv = sys.argv
    if "--" in argv:
        argv = argv[argv.index("--") + 1:]
    else:
        argv = []
    parser = argparse.ArgumentParser(description="Generate 9 Unusual Driftshore Fish + Shadow_Flat (Blender 5.3)")
    parser.add_argument("--species", nargs="*", help="Optional subset of species IDs to build")
    parser.add_argument("--meter-scale", action="store_true", help="Export at 0.28 m/stud instead of 1.0 BU/stud")
    parser.add_argument("--no-render", action="store_true", help="Skip contact sheet & animation QA renders")
    return parser.parse_args(argv)


def main() -> None:
    args = parse_args()
    global_scale = 0.28 if args.meter_scale else 1.0

    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    scene.render.fps = FPS
    scene.frame_start = 1
    scene.frame_end = SWIM_FRAMES

    hero_col = bpy.data.collections.new("HeroUnusualFish")
    shadow_col = bpy.data.collections.new("ShadowProxies")
    scene.collection.children.link(hero_col)
    scene.collection.children.link(shadow_col)

    atlas = PaletteAtlas()
    register_unusual_swatches(atlas)
    palette_img = atlas.build_and_save_png(PALETTE_PNG_PATH)
    shared_mat = atlas.build_material(palette_img)

    selected_specs = SPECIES_SPECS
    if args.species:
        wanted = set(args.species)
        selected_specs = tuple(s for s in SPECIES_SPECS if s.species_id in wanted)

    manifest: Dict[str, object] = {
        "batch": "Unusual_Fish_Batch_3",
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
            "proportions": "moderated_2.5_to_3_head_stylized",
            "eyes": "balanced_glossy_with_subtle_catchlight",
            "shading": "flat_shaded_single_palette_closest",
            "vcol_space": "color_srgb_byte_color",
            "body_rings": len(BODY_RING_TS),
            "edge_loops_per_joint": ">=3",
            "reused_shadows": ["Shadow_Oval", "Shadow_Disky", "Shadow_Spear"],
            "new_shadows_only": ["Shadow_Flat"],
        },
        "bone_hierarchy": list(BONE_NAMES),
        "palette_texture": "textures/unusual_fish_palette.png",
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

        actions_info = create_rotation_only_actions(arm_obj, spec.archetype, spec.species_id)
        qa = verify_mesh_hygiene(mesh_obj, HERO_TRI_HARD_CAP)

        fbx_out = os.path.join(HERO_FBX_DIR, f"Fish_{spec.species_id}.fbx")
        export_rigged_fbx(arm_obj, mesh_obj, fbx_out, global_scale)
        rt_qa = verify_fbx_roundtrip(fbx_out)

        hero_pairs.append((spec, arm_obj, mesh_obj))
        manifest["hero_fish"].append({  # type: ignore[union-attr]
            "id": spec.species_id,
            "archetype": spec.archetype,
            "shadow_group": spec.shadow_group,
            "size_class": spec.size_class,
            "is_flatfish": spec.is_flatfish,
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
            f"[HERO OK] {spec.species_id:10s} ({spec.archetype:8s}/{spec.shadow_group:5s}) "
            f"tris={qa['triangles']:3d} dims={qa['dimensions_xyz_studs']} "
            f"y={qa['blender_y_bounds']} fbx={os.path.getsize(fbx_out)}B",
            flush=True,
        )

    shadow_pairs: List[Tuple[ShadowGroupSpec, bpy.types.Object, bpy.types.Object]] = []
    for gspec in SHADOW_GROUP_SPECS:
        smesh, slock = build_shadow_flat_mesh(gspec, atlas, shared_mat)
        shadow_col.objects.link(smesh)

        sarm = build_fish_armature(f"FishRig_Shadow_{gspec.group_id}", gspec.length, shadow_col)
        apply_all_transforms([sarm, smesh])
        bind_spine_weights(smesh, sarm, gspec.length, slock)

        sactions = create_rotation_only_actions(sarm, gspec.archetype, None)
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
            f"[SHAD OK] Shadow_{gspec.group_id:5s} "
            f"tris={sqa['triangles']:3d} dims={sqa['dimensions_xyz_studs']} "
            f"y={sqa['blender_y_bounds']} fbx={os.path.getsize(sfbx)}B",
            flush=True,
        )

    if not args.no_render and len(hero_pairs) > 0:
        render_contact_sheet(hero_pairs, shadow_pairs, CONTACT_SHEET_PATH)
        print(f"[RENDER] {CONTACT_SHEET_PATH}", flush=True)
        qa_targets: List[Tuple[str, str, bool]] = []
        for target_id, is_flat in (("Grayling", False), ("Flounder", True)):
            if any(s.species_id == target_id for s, _, _ in hero_pairs):
                qa_targets.append((target_id, os.path.join(HERO_FBX_DIR, f"Fish_{target_id}.fbx"), is_flat))
        if not qa_targets:
            first_spec = hero_pairs[0][0]
            qa_targets.append((first_spec.species_id, os.path.join(HERO_FBX_DIR, f"Fish_{first_spec.species_id}.fbx"), first_spec.is_flatfish))
        render_animation_qa_strip(qa_targets, ANIM_QA_PATH)
        print(f"[RENDER] {ANIM_QA_PATH}", flush=True)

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
