"""Unusual fish and Shadow_Flat. Steam Blender 5.3.1 headless production batch."""
from __future__ import annotations

import argparse
import json
import math
from math import cos, sin, pi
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
        "axis": 0,  # Local X = dorsoventral pitch wave perpendicular to horizontal XY body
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
    is_flatfish: bool     # True for Flounder & Sole (horizontal XY body, +Z ocular eyes, perimeter fringes)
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
        hex_dorsal="#3F6B5B",
        hex_flank="#9BC4A8",
        hex_belly="#F7F0DC",
        hex_fin="#EB826B",
        hex_accent="#5A826E",
        hex_secondary_accent="#F5C75B",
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
        hex_dorsal="#2B524E",
        hex_flank="#9AD1C8",
        hex_belly="#F3FAF7",
        hex_fin="#52918B",
        hex_accent="#1D383A",
        hex_secondary_accent="#F2C95C",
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
        hex_dorsal="#365E8A",
        hex_flank="#D5E8F5",
        hex_belly="#F8FCFF",
        hex_fin="#8BB7D9",
        hex_accent="#7AEAF2",
        hex_secondary_accent="#F5CB86",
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
        hex_dorsal="#3D427D",
        hex_flank="#A6B3E6",
        hex_belly="#F4F5FC",
        hex_fin="#6654A8",
        hex_accent="#5CF0E0",
        hex_secondary_accent="#F5A38C",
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
        hex_dorsal="#2A548A",
        hex_flank="#C4DEF0",
        hex_belly="#F5FAFD",
        hex_fin="#6A99BD",
        hex_accent="#1C3B66",
        hex_secondary_accent="#79E3DA",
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
        hex_dorsal="#63503C",
        hex_flank="#C4A67A",
        hex_belly="#F7F0DF",
        hex_fin="#967754",
        hex_accent="#FAF4E6",
        hex_secondary_accent="#F0C25B",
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
        hex_dorsal="#34592B",
        hex_flank="#B8D46A",
        hex_belly="#F7F4D9",
        hex_fin="#82A24B",
        hex_accent="#24401E",
        hex_secondary_accent="#E0A84B",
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
        hex_dorsal="#8F6A47",
        hex_flank="#D9B989",
        hex_belly="#F7F2E8",
        hex_fin="#BA9362",
        hex_accent="#F27D42",
        hex_secondary_accent="#F4BF62",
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
        hex_dorsal="#6E5846",
        hex_flank="#BFA588",
        hex_belly="#F7F2E8",
        hex_fin="#947B63",
        hex_accent="#F5EFE4",
        hex_secondary_accent="#E89674",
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
    ShadowGroupSpec("Flat", "Flatfish", 3.80, 0.86, 1.84, 0.18),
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


class PaletteAtlas:
    """
    Shared 512x256 flat-swatch PNG atlas (16x8 grid of 32x32 px tiles).
    Exact tile-center UVs with Closest interpolation prevent mip-bleed and seam artifacts.
    Stores exact sRGB tuples for `.color_srgb` writing.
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
            lr, lg, lb, _ = srgb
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
        img.reload()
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

        bsdf.inputs["Roughness"].default_value = 1.0
        if "Specular IOR Level" in bsdf.inputs:
            bsdf.inputs["Specular IOR Level"].default_value = 0.0

        nt.links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])
        nt.links.new(bsdf.outputs["BSDF"], out_node.inputs["Surface"])
        return mat


def register_unusual_swatches(atlas: PaletteAtlas) -> None:
    atlas.register("eye:pupil", "#111622")
    atlas.register("eye:catchlight", "#FAFCFF")
    atlas.register("eye:cream", "#F7F3E6")
    atlas.register("eye:gold", "#F5C542")
    atlas.register("eye:cyan", "#8EF4FF")
    atlas.register("shadow:dark", "#1C2430")
    atlas.register("shadow:fin", "#273344")

    for spec in SPECIES_SPECS:
        sid = spec.species_id
        tint = {"Tilapia":"B87D62","Crappie":"A87967","Whitefish":"C79386","Grayling":"BC8486",
                "Shad":"BF8979","Pickerel":"A47947","Cod":"9A6046"}.get(sid,"AD795B")
        atlas.register(f"{sid}:lip", "#"+tint)
        atlas.register(f"{sid}:dorsal", spec.hex_dorsal)
        atlas.register(f"{sid}:flank", spec.hex_flank)
        atlas.register(f"{sid}:belly", spec.hex_belly)
        atlas.register(f"{sid}:fin", spec.hex_fin)
        atlas.register(f"{sid}:accent", spec.hex_accent)
        if spec.hex_secondary_accent:
            atlas.register(f"{sid}:accent2", spec.hex_secondary_accent)


# ---------------------------------------------------------------------------
# Watertight Low-Poly Geometry Helpers (Zero Single-Sided / Zero Coplanar)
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


class UnusualHero:
    """Longitudinal coordinates and part offsets are fractions of body length."""
    def __init__(self, spec):
        self.spec = spec
        self.name = spec.species_id
        self.length = spec.length
        self.height = spec.max_height / (2 * spec.length)
        self.width = spec.max_width / (2 * spec.length)
        self.points, self.faces, self.colors = [], [], []
        self.lock = {}
        self.predator = spec.archetype == "Ambush"
        self.flat = spec.is_flatfish
        self.build_torso()
        for side in (-1, 1):
            self.build_eyes(side)
            self.build_species_landmarks(side)
        self.build_fins()

    def point(self, xyz, rigid=False):
        index = len(self.points)
        self.points.append(tuple(self.length * value for value in xyz))
        if rigid:
            self.lock[index] = "Spine_Head"
        return index

    def face(self, indices, color):
        self.faces.append(indices)
        self.colors.append(color if ":" in color else f"{self.name}:{color}")

    def bridge(self, first, second, colors):
        for i in range(len(first)):
            self.face([first[i-1], first[i], second[i], second[i-1]], colors[i])


    def build_head_and_mouth(self):
        # Stations store longitudinal position, height, width and vertical offset.
        if self.flat:
            return [(-.45,.22,.115,0),(-.435,.45,.24,0),(-.397,.67,.42,0),(-.322,.84,.65,0)]
        if self.predator:
            return [(-.446,.103,.28,-.14),(-.427,.172,.58,-.14),
                    (-.345,.30,.72,-.10),(-.263,.68,.925,0)]
        lift = {"Crappie":.092,"Whitefish":-.115,"Cod":-.085}.get(self.name,-.025)
        brow = .535 if self.name=="Crappie" else .638
        return [(-.446,.204,.23,lift),(-.429,.401,.52,lift),
                (-.392,brow,.774,lift*.44),(-.316,.845,.963,.015)]

    def smile(self):
        # Curved closed lip with the back bevel nested into the muzzle.
        rise = .115 if self.name=="Crappie" else .086
        prev = None
        for t in (-1,-.54,0,.54,1):
            x = t*self.width*(.5 if self.predator else .42)
            y = -.448+(.013 if self.predator else .016)*t*t
            z = self.height*(self.profile[0][3]+(.49 if self.predator else 1)*(-.115+rise*t*t))
            d = (.0017 if self.predator else .0033)*(1-.56*t*t)
            rim = [self.point((x,y+dy,z+dz),True) for dy,dz in
                   ((-.002,0),(.002,d),(.011,0),(.002,-d))]
            if prev:
                self.bridge(prev,rim,["lip","lip","belly","belly"])
            else:
                self.face(rim,"lip")
            prev = rim
        self.face(prev,"lip")

    def build_operculum(self, i, level):
        arc = 1-level*level
        return .027*arc-.009*level,(1.008,1.044,.995)[i-4]

    def build_torso(self):
        self.profile = self.build_head_and_mouth()
        collar = (-.208,-.184,-.163) if self.predator else (-.239,-.213,-.19)
        for y in (*collar,-.08,-.02,.04,.145,.2,.255,.34,.38,.42):
            t = (y+.45-self.spec.duckbill_len_frac)/(.83-self.spec.duckbill_len_frac)
            h,w,z = _interp_profile(self.spec,t)
            if y>=.34:
                h,w = {.34:(.26,.238),.38:(.185,.167),.42:(.229,.187)}[y]
            self.profile.append((y,h,w,z))
        assert len(self.profile)==16
        previous = None
        for i,(y,h,w,z) in enumerate(self.profile):
            ring = []
            for j in range(12):
                a = j*pi/6
                level = cos(a)
                shift,swell = self.build_operculum(i,level) if 4<=i<=6 else (0,1)
                if self.name=="Cod" and 4<=i<=13:
                    line = .09+.165*math.exp(-((y+.12)/.18)**2)
                    if j in (2,10):
                        level = line+.083
                    elif j in (3,9):
                        level = line
                if self.flat:
                    swell *= .812
                elif i<=5:
                    swell *= 1-.067*level
                x = self.width*w*sin(a)*swell
                ridge = .032 if j==0 and 5<=i<=12 else 0
                ring.append(self.point((x,y+shift,self.height*(z+h*(level+ridge))),i<=4))
            # Each entry paints the complete quad between two radial rails.
            half = ["dorsal","flank","flank","flank","belly","belly"]
            if i==6:
                half[1:4] = ["flank","accent2" if self.name=="Shad" else "flank","belly"]
            if self.name=="Tilapia" and i in (7,9,11,13):
                half[1:3] = ["accent"]*2
            if self.name=="Cod" and 6<=i<=13:
                half[2] = "accent"
                if i in (7,10,12):
                    half[1] = "fin"
            if self.name=="Whitefish" and 6<=i<=12:
                half[2] = "accent"
            if self.flat:
                half = ["flank","flank","dorsal","belly","belly","belly"]
            if previous:
                self.bridge(previous,ring,[half[0],*half,*half[:0:-1]])
            else:
                self.face(ring,"belly" if self.flat else "flank")
            previous = ring
        self.face(previous,"belly")
        if not self.flat:
            self.smile()

    def bead(self, center, radii, color, rigid=False):
        tips = []
        for axis in range(3):
            for sign in (-1,1):
                pt = list(center)
                pt[axis] += sign*radii[axis]
                tips.append(self.point(pt,rigid))
        for pole in tips[:2]:
            rim = [tips[i] for i in (2,4,3,5)]
            for i in range(4):
                self.face([pole,rim[i-1],rim[i]],color)


    def build_eyes(self, sign):
        y,h,w,z = self.profile[3]
        radius = min(.039,max(.029,self.height*.222))
        angle = math.radians(12)
        if self.flat:
            radius = .027
            origin = Vector((sign*.043,y+sign*.012,self.height*.802))
            normal = Vector((0,-.14,1)).normalized()
            tangent = Vector((0,1,.14)).normalized()
            up = Vector((1,0,0))
        else:
            if self.predator:
                radius = .021
            origin = Vector((sign*self.width*w*.99,y,self.height*(z-.082)))
            normal = Vector((sign*cos(angle),-sin(angle),0))
            tangent = Vector((sign*sin(angle),cos(angle),0))
            up = Vector((0,0,1))
        def rim(scale, depth):
            return [self.point(origin+radius*(scale*(cos(i*pi/4)*tangent+
                    sin(i*pi/4)*up)+depth*normal),True) for i in range(8)]
        socket,lip,iris = rim(1.16,-.225),rim(1,.119),rim(.782,.236)
        trim = "accent2" if self.name in ("Tilapia","Crappie","Grayling","Cod","Sole") else "eye:gold"
        self.face(socket,"flank")
        self.bridge(socket,lip,["fin" if self.flat else "flank"]*8)
        self.bridge(lip,iris,[trim]*8)
        pupil = self.point(origin+radius*.46*normal,True)
        for i in range(8):
            self.face([iris[i-1],iris[i],pupil],"eye:pupil")
        self.bead(origin+radius*(normal*.377-tangent*.31+up*.29),
                  (radius*.188,radius*.194,radius*.19),"eye:catchlight",True)

    def build_species_landmarks(self, side):
        if self.name=="Cod" and side==1:
            last = None
            for y,z,r in ((-.398,-.064,.009),(-.402,-.105,.007),(-.391,-.134,.005)):
                ring = [self.point((r*cos(i*pi/2),y+r*sin(i*pi/2),z),True) for i in range(4)]
                if last:
                    self.bridge(last,ring,["accent2" if z<-.12 else "belly"]*4)
                else:
                    self.face(ring,"belly")
                last = ring
            tip = self.point((0,-.378,-.145),True)
            for i in range(4):
                self.face([last[i-1],last[i],tip],"accent2")
        if self.flat:
            for k in (7,8,9,10):
                y,h,w,z = self.profile[k]
                sole = self.name=="Sole"
                shift = .58 if sole else (.31 if k%2 else .5)
                spot = .012 if sole else .021
                self.bead((side*self.width*w*shift,y+.013*side,self.height*h*(.66 if sole else (.87 if k%2 else .755))),
                          (spot,spot*1.15,.007),"accent2" if sole and k%2 else "accent")
        if self.name=="Shad":
            self.bead((side*self.width*.923,-.136,.027),(.009,.024,.025),"accent")
        if self.name=="Pickerel":
            self.bead((side*.039,-.259,-.029),(.008,.009,.022),"accent",True)
        if self.name in ("Crappie","Cod","Pickerel"):
            # Offset diamond facets follow the side rail without dividing forehead quads.
            count = {"Cod":2,"Crappie":4,"Pickerel":4}[self.name]
            for k in range(count):
                y = -.123+k*(.092 if self.predator else .079)
                h,w,z = _interp_profile(self.spec,(y+.45-self.spec.duckbill_len_frac)/(.83-self.spec.duckbill_len_frac))
                level = (.31,.56,.23,.46)[k%4]
                size = .016
                if self.predator:
                    level,size = .116,.045
                if self.name=="Cod":
                    level = .48+.12*k
                x = self.width*w*(.984-.55*level**2)
                self.bead((side*x,y,self.height*(z+h*level)),(.008,size,.017),
                          "fin" if self.name=="Cod" else "accent")

    def blade(self, rows, edge="fin", base="fin", sail=False):
        # Closed lenticular stations along each curved fin.
        prev = None
        for i,(y,root,tip,d) in enumerate(rows):
            x = .006*sin(pi*i/(len(rows)-1))
            mid = root+(tip-root)*(.69 if sail else .57)
            ring = [self.point(pt) for pt in ((x,y,root),(x+d,y,mid),(x,y,tip),(x-d,y,mid))]
            if prev:
                trim = "accent2" if sail and i in (1,6,12) else edge
                self.bridge(prev,ring,[base,base,trim,trim])
            else:
                self.face(ring,base)
            prev = ring
        self.face(prev,edge)

    def pectoral(self, side, sweep=42, droop=15):
        # Sweep measured back from the transverse axis.
        a,b = map(math.radians,(sweep,droop))
        span = self.spec.pectoral_size*.669
        start = -.122 if self.predator else -.15
        prev = None
        for t,chord,d in ((0,.017,.011),(.24,.034,.014),(.55,.031,.01),
                          (.84,.019,.006),(1,.004,.002)):
            x = side*(self.width*.835+span*cos(a)*t+.012*sin(pi*t))
            y = start+span*sin(a)*t
            z = -.294*self.height-span*math.tan(b)*t-.005*sin(pi*t)
            ring = [self.point(pt) for pt in ((x,y-chord*.4,z+chord),(x+side*d,y,z),
                                              (x,y+chord*.4,z-chord),(x-side*d,y,z))]
            if prev:
                self.bridge(prev,ring,["fin" if t<1 else self.trim]*4)
            else:
                self.face(ring,"fin")
            prev = ring
        self.face(prev,self.trim)

    def build_fins(self):
        if self.flat:
            self.build_flat_fins()
            return
        self.trim = {"Whitefish":"accent","Grayling":"accent2","Cod":"accent",
                     "Pickerel":"accent2","Shad":"accent2"}.get(self.name,"fin")
        h = self.height
        for side in (-1,1):
            self.pectoral(side)
        ribbon = self.name=="Grayling"
        self.blade([(-.081,-.69*h,-.94*h,.012),(-.026,-.72*h,-1.22*h,.015),
                    (.032,-.84*h,(-1.37 if ribbon else -1.17)*h,.009),
                    (.102 if ribbon else .067,-.93*h,-1.04*h,.003)],self.trim)

        def crest(rows, sign=1, edge=None, base="fin", sail=False):
            self.blade([(y,root*h*sign,tip*h*sign,.005+.01*sin(i*pi/(len(rows)-1)))
                        for i,(y,root,tip) in enumerate(rows)],edge or self.trim,base,sail)

        if self.name=="Tilapia":
            crest([(-.242,.69,.92),(-.19,.73,1.26),(-.13,.75,1.19),(-.074,.71,1.34),
                   (-.014,.65,1.21),(.043,.54,1.29),(.104,.47,1.12),(.162,.39,1.23),
                   (.207,.31,1.06),(.25,.23,1.09),(.294,.18,.51)],base="accent")
        elif self.name=="Crappie":
            for sign in (-1,1):
                crest([(-.053,.73,1),(.039,.62,1.34),(.084,.52,1.24),
                       (.152,.39,1.46),(.219,.28,1.17),(.271,.21,.5)],sign,"flank")
        elif self.name=="Grayling":
            # Six lobes, each formed by a crest and a shallow valley.
            crest([(-.183,.73,1.03),(-.137,.77,2.06),(-.105,.74,1.96),
                   (-.072,.71,2.45),(-.041,.69,2.34),(-.009,.66,2.76),
                   (.022,.61,2.59),(.055,.55,2.91),(.091,.48,2.72),
                   (.131,.41,2.83),(.16,.35,2.52),(.19,.31,2.59),(.215,.26,.73)],
                  edge="accent",sail=True)
        elif self.name=="Cod":
            crest([(-.229,.69,.91),(-.178,.74,1.42),(-.139,.72,1.29),(-.091,.61,.95)])
            crest([(-.054,.57,.93),(.012,.48,1.24),(.069,.39,1.09),(.119,.32,.63)])
            crest([(.152,.28,.56),(.217,.21,.91),(.265,.17,.75),(.307,.14,.36)])
            crest([(-.021,.55,.91),(.043,.45,1.14),(.097,.33,.94),(.134,.28,.54)],-1)
            crest([(.159,.27,.55),(.213,.21,.82),(.272,.18,.68),(.318,.12,.35)],-1)
        elif self.predator:
            for sign in (-1,1):
                crest([(.143,.54,.83),(.208,.39,1.34),(.251,.31,1.47),
                       (.288,.24,1.29),(.326,.18,.59)],sign)
        else:
            crest([(-.114,.71,.97),(-.069,.69,1.42),(-.029,.62,1.33),
                   (.009,.53,1.56),(.053,.47,1.28),(.096,.4,.78)])
        if self.spec.has_adipose:
            crest([(.224,.23,.46),(.265,.19,.764),(.305,.15,.41)])
        if self.name not in ("Crappie","Pickerel","Cod"):
            crest([(.087,.42,.76),(.142,.32,1.02),(.19,.26,.91),(.23,.21,.96),(.279,.17,.48)],-1)
        self.build_tail()

    def build_tail(self):
        span = self.height*self.spec.caudal_height
        if self.spec.caudal_style=="broom_cut":
            end = .83 if self.name=="Cod" else .39
            self.blade([(y,-r*span,r*span,d) for y,r,d in (
                (.327,.156,.009),(.388,.39,.016),(.458,.861,.018),
                (.511,1,.013),(.542,.93,.008),(.55,end,.003))],self.trim)
            return
        notch = self.name=="Crappie"
        for sign in (-1,1):
            r = sign*span
            rows = [(.33,-.043,.19,.009),(.391,-.037,.37,.014),
                    (.477 if notch else .434,-.018,.657,.013),(.498,.27,.884,.011),
                    (.532,.43,.992,.006),(.55,.61 if notch else .887,1,.0026)]
            if self.predator:
                rows.pop(3)
            self.blade([(y,a*r,b*r,d) for y,a,b,d in rows],self.trim)

    def build_flat_fins(self):
        def ribbon(rows):
            prev = None
            for y,inner,outer,d in rows:
                mid = inner+.53*(outer-inner)
                ring = [self.point((x,y,z)) for x,z in
                        ((inner,0),(mid,d),(outer,0),(mid,-d*.75))]
                if prev:
                    self.bridge(prev,ring,["belly","dorsal","fin","belly"])
                else:
                    self.face(ring,"belly")
                prev = ring
            self.face(prev,"belly")

        diamond = self.spec.flatfish_shape=="diamond"
        stations = (-.415,-.367,-.302,-.241,-.176,-.112,-.046,.017,.074,.133,.192,.248,.31,.372)
        outline = (.33,.571,.639,.835,.862,1,.939,.974,.826,.813,.585,.51,.281,.164) if diamond else (
                   .332,.612,.708,.897,.931,1,.961,.982,.89,.902,.722,.653,.412,.219)
        for side in (-1,1):
            w = side*self.width
            ribbon([(y,w*span*.534,w*span,.004+.01*sin(i*pi/13))
                    for i,(y,span) in enumerate(zip(stations,outline))])
            if diamond:
                ribbon([(y,w*a,w*b,d) for y,a,b,d in (
                    (.327,-.02,.138,.007),(.386,-.024,.266,.01),(.459,-.018,.43,.012),
                    (.509,-.01,.456,.01),(.541,.09,.371,.007),(.55,.167,.263,.003))])
        if not diamond:
            ribbon([(y,-self.width*r,self.width*r,d) for y,r,d in (
                (.32,.115,.006),(.376,.18,.009),(.431,.339,.013),(.476,.412,.011),
                (.512,.387,.009),(.539,.26,.006),(.55,.111,.003))])

    def build(self, atlas, material):
        mesh = bpy.data.meshes.new(self.name)
        mesh.from_pydata(self.points,[],self.faces)
        mesh.update()
        bm = bmesh.new()
        bm.from_mesh(mesh)
        remaining = set(bm.faces)
        while remaining:
            shell = [remaining.pop()]
            for face in shell:
                for edge in face.edges:
                    for linked in edge.link_faces:
                        if linked in remaining:
                            remaining.remove(linked)
                            shell.append(linked)
            ensure_shell_outward_normals(bm, shell)
        assert all(e.is_manifold and e.is_contiguous for e in bm.edges)
        assert all(v.is_manifold for v in bm.verts)
        assert all(f.calc_area()>1e-9 for f in bm.faces)
        bm.to_mesh(mesh)
        bm.free()
        obj = bpy.data.objects.new("Fish_"+self.name, mesh)
        mesh.materials.append(material)
        uv = mesh.uv_layers.new(name="UVMap")
        write_srgb_vertex_colors(mesh, [atlas.get_srgb_rgba(key) for key in self.colors])
        for poly,key in zip(mesh.polygons,self.colors,strict=True):
            poly.use_smooth = False
            for loop in poly.loop_indices:
                uv.data[loop].uv = atlas.get_uv(key)
        for seam in (-.02,.2,.38):
            assert sum(abs(y-seam)<.061 for y,*_ in self.profile) >= 3
        return obj

def build_hero_fish_mesh(spec, atlas, mat):
    hero = UnusualHero(spec)
    return hero.build(atlas, mat), hero.lock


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
        (.045,.27), (.136,.568), (.283,.876), (.44,1.00),
        (.50,.963), (.56,.899), (.696,.64), (.756,.496),
        (.816,.36), (.935,.202), (.965,.171), (.995,.157),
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
    half_span = 0.241 * W
    ped_w = 0.11 * W
    tail_outline = [
        (0.0, -ped_w),
        (tail_len * 0.46, -half_span * 0.76),
        (tail_len * 0.88, -half_span * 0.96),
        (tail_len * 1.00, -half_span * 0.36),
        (tail_len * 0.92, 0.0),
        (tail_len * 1.00, half_span * 0.36),
        (tail_len * 0.88, half_span * 0.96),
        (tail_len * 0.46, half_span * 0.76),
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

def world_points(obj):
    bpy.context.view_layer.update()
    evaluated = obj.evaluated_get(bpy.context.evaluated_depsgraph_get())
    mesh = evaluated.to_mesh()
    try:
        return [evaluated.matrix_world @ v.co for v in mesh.vertices]
    finally:
        evaluated.to_mesh_clear()


def validate_skin(obj, locks, atlas, pixels):
    for index in locks:
        groups = obj.data.vertices[index].groups
        assert len(groups)==1 and groups[0].group==0 and groups[0].weight==1
    mesh = obj.data
    attr = mesh.color_attributes["Col"]
    assert attr.domain=="CORNER" and attr.data_type=="BYTE_COLOR"
    centers = {atlas.get_uv(key) for key in atlas._key_to_idx}
    for uv,col in zip(mesh.uv_layers.active.data,attr.data,strict=True):
        assert tuple(uv.uv) in centers
        start = 4*(int(uv.uv.y*256)*512+int(uv.uv.x*512))
        assert max(abs(pixels[start+i]-col.color_srgb[i]) for i in range(3))<.0001
    return {"head_locked_vertices":len(locks),"atlas_matches_col":True}


def verify_mesh_hygiene(obj: bpy.types.Object, tri_cap: int) -> Dict[str, object]:
    mesh = obj.data
    assert isinstance(mesh, bpy.types.Mesh)

    bm = bmesh.new()
    bm.from_mesh(mesh)
    bmesh.ops.triangulate(bm, faces=bm.faces[:])
    # Preserve the source quads for the wireframe inspection.

    non_manifold = sum(1 for e in bm.edges if not e.is_manifold)
    loose_verts = sum(1 for v in bm.verts if len(v.link_edges) == 0)
    zero_area = sum(1 for f in bm.faces if f.calc_area() < 1e-7)
    tri_count = len(bm.faces)
    vert_count = len(bm.verts)
    # Check each disconnected shell so a large torso cannot mask an inverted fin.
    pending = set(bm.faces)
    volumes = []
    while pending:
        stack = [pending.pop()]
        volume = 0.0
        while stack:
            face = stack.pop()
            a, b, c = (v.co for v in face.verts)
            volume += a.dot(b.cross(c))/6
            for edge in face.edges:
                for adjacent in edge.link_faces:
                    if adjacent in pending:
                        pending.remove(adjacent)
                        stack.append(adjacent)
        volumes.append(volume)
    assert min(volumes)>0 and all(e.is_contiguous for e in bm.edges), obj.name
    signed_vol = bm.calc_volume(signed=True)
    bm.free()

    points = world_points(obj)
    xs,ys,zs = zip(*points)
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
    if tri_count >= tri_cap:
        raise RuntimeError(f"{obj.name}: tri count {tri_count} exceeds cap {tri_cap}")
    if max_influences > 4:
        raise RuntimeError(f"{obj.name}: vertex exceeds max 4 bone influences ({max_influences})")
    if unnormalized_verts != 0:
        raise RuntimeError(f"{obj.name}: {unnormalized_verts} unnormalized vertices")

    return {
        "evaluated_world_bounds": {"min":list(map(min,(xs,ys,zs))),"max":list(map(max,(xs,ys,zs)))},
        "triangles": tri_count,
        "vertices": vert_count,
        "non_manifold_edges": non_manifold,
        "loose_vertices": loose_verts,
        "zero_area_faces": zero_area,
        "positive_volume_shells": len(volumes),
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

    # Bound the complete Bezier segment, including subframes between baked keys.
    limits = (flop_pitches, flop_rolls, flop_yaws)
    for curve in _get_slot_fcurves(act_flop,slot_flop):
        bone = curve.data_path.split('"')[1]
        limit = limits[curve.array_index][bone] * .999999
        for key in curve.keyframe_points:
            for coordinate in (key.co,key.handle_left,key.handle_right):
                coordinate.y = max(-limit,min(limit,coordinate.y))
        curve.update()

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
        use_triangles=True,
        colors_type="SRGB",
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


def check_motion(scene, arm, obj, act, rest, clip):
    arm.animation_data.action = act
    arm.animation_data.action_slot = act.slots[0]
    head = arm.pose.bones["Spine_Head"]
    group = obj.vertex_groups["Spine_Head"].index
    locked = [v.index for v in obj.data.vertices if len(v.groups)==1 and v.groups[0].group==group]
    assert locked and min(range(len(rest)),key=lambda i:rest[i].y) in locked
    peak, residual, bend = 0,0,0
    frames = 30 if clip=="Swim_Loop" else 24
    for frame in range(1,frames+1):
        scene.frame_set(frame)
        points = world_points(obj)
        transform = arm.matrix_world @ head.matrix @ head.bone.matrix_local.inverted() @ arm.matrix_world.inverted()
        error = max((points[i]-transform @ rest[i]).length for i in locked)
        flex = max((p-transform @ q).length for p,q in zip(points,rest,strict=True))
        assert math.isfinite(flex) and error<.0001, (clip,frame,error)
        residual = max(residual,error)
        bend = max(bend,max(b.matrix_basis.to_quaternion().angle for b in arm.pose.bones))
        if flex>peak:
            peak, peak_frame = flex,frame
    assert peak>.001 and bend>.01
    return dict(frames_evaluated=frames,peak_frame=peak_frame,peak_deformation=peak,
                max_joint_rotation_deg=math.degrees(bend),max_rigid_head_error=residual,
                rigid_vertices_checked=len(locked))


def verify_fbx_roundtrip(fbx_path: str) -> Dict[str, object]:
    temp_scene = bpy.data.scenes.new("QA_Roundtrip_Verify")
    prev_scene = bpy.context.window.scene if bpy.context.window else bpy.context.scene
    bpy.context.window.scene = temp_scene

    pre_objs = set(bpy.data.objects)
    pre_acts = set(bpy.data.actions)

    temp_scene.render.fps = FPS
    bpy.ops.import_scene.fbx(filepath=fbx_path, anim_offset=1.0)

    new_objs = [o for o in bpy.data.objects if o not in pre_objs]
    new_acts = [a for a in bpy.data.actions if a not in pre_acts]

    arms = [o for o in new_objs if o.type == "ARMATURE"]
    meshes = [o for o in new_objs if o.type == "MESH"]
    assert len(arms) == 1 and len(meshes) == 1, f"{fbx_path}: expected 1 arm & 1 mesh, got {len(arms)}/{len(meshes)}"
    arm = arms[0]
    mobj = meshes[0]

    bones = [b.name for b in arm.data.bones]
    assert bones == list(BONE_NAMES), f"{fbx_path}: round-trip bone mismatch {bones}"

    arm.animation_data.action = None
    for track in arm.animation_data.nla_tracks:
        track.mute = True
    temp_scene.frame_set(0)
    for bone in arm.pose.bones:
        bone.matrix_basis = Matrix.Identity(4)
    rest = world_points(mobj)
    assert verify_pose_identity(arm)
    assert [b.parent.name if b.parent else None for b in arm.data.bones]==[None,*BONE_NAMES[:-1]]
    head_y = (arm.matrix_world @ arm.data.bones["Spine_Head"].head_local).y
    tail_y = (arm.matrix_world @ arm.data.bones["Tail_Fin"].tail_local).y
    assert head_y < tail_y, f"{fbx_path}: expected Spine_Head (-Y / Roblox -Z) < Tail_Fin (+Y / Roblox +Z)"

    ys = [p.y for p in rest]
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
                if vals and (max(map(abs,vals))) > 1e-4:
                    loc_nonzero += 1
        fr = [round(act.frame_range[0], 2), round(act.frame_range[1], 2)]
        key_name = "Swim_Loop" if "Swim_Loop" in act.name else ("Flop_Loop" if "Flop_Loop" in act.name else act.name)
        assert fr==[1,30 if key_name=="Swim_Loop" else 24] and rot_cnt>=12, (key_name,fr)
        action_summary[key_name] = {
            "motion": check_motion(temp_scene,arm,mobj,act,rest,key_name),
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
        "roblox_min_z":nose_y_min, "roblox_max_z":tail_y_max,
        "rest_pose_identity":True,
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
    scene.view_settings.exposure = .79

    world = bpy.data.worlds.new(f"World_{scene.name}")
    world.color = (0.19, 0.24, 0.30)
    scene.world = world


def setup_camera(scene, width, height):
    _configure_workbench_scene(scene,width,height)
    shading = scene.display.shading
    shading.show_specular_highlight = False
    shading.show_cavity = False
    shading.show_shadows = False
    shading.color_type = "MATERIAL"
    scene.display.render_aa = "8"
    scene.world.color = (.028,.047,.083)
    camera = bpy.data.cameras.new("Orthographic QA")
    cam = bpy.data.objects.new("Orthographic QA",camera)
    scene.collection.objects.link(cam)
    scene.camera = cam
    camera.type = "ORTHO"
    camera.ortho_scale = width/100
    cam.location = (20,0,0)
    cam.rotation_euler = Vector((-1,0,0)).to_track_quat("-Z","Y").to_euler()
    return cam


def qa_material(name, color):
    mat = bpy.data.materials.new(name)
    mat.diffuse_color = color
    return mat


def render_sheet(pairs, path):
    original = bpy.context.scene
    scene = bpy.data.scenes.new("Neutral daylight")
    bpy.context.window.scene = scene
    width,height = (2048,1024)
    cam = setup_camera(scene,width,height)
    white = qa_material("Label",(.88,.96,1,1))
    swatches = {}

    def label(text,y,z,size=.159):
        font = bpy.data.curves.new(text,"FONT")
        font.body, font.size = text,size
        font.materials.append(white)
        obj = bpy.data.objects.new(text,font)
        scene.collection.objects.link(obj)
        obj.rotation_euler = cam.rotation_euler
        obj.location = (5,y,z)

    for offset in (-5.12,5.12):
        for title,x in zip(("FRONT 3/4","PROFILE","DORSAL"),(-4.91,-1.43,1.92)):
            label(title,offset+x,4.87,.136)

    flats = [entry for entry in pairs if entry[2].name in ("Fish_Flounder","Fish_Sole")]
    for index,(_,_,source) in enumerate(pairs+flats):
        name = source.name.removeprefix("Fish_")
        offset = (-1 if index%2==0 else 1)*width/400
        z = 3.83-1.62*(index//2)
        detail = index>=len(pairs)
        if detail:
            label(name+" / OCULAR",offset-4.91,z+.49,.15)
            label(name+" / BLIND",offset+.19,z+.49,.15)
        else:
            label(name,offset-4.91,z+.527,.157)
        mesh = source.data.copy()
        mesh.materials.clear()
        for poly in mesh.polygons:
            color = tuple(mesh.color_attributes["Col"].data[poly.loop_start].color)
            if color not in swatches:
                swatches[color] = qa_material("Swatch",color)
            mat = swatches[color]
            if mat.name not in mesh.materials:
                mesh.materials.append(mat)
            poly.material_index = mesh.materials.find(mat.name)
        hero = (43,49) if name in ("Flounder","Sole","Shadow_Flat") else (51,12)
        views = [(0,90),(0,-90)] if detail else [hero,(0,0),(0,90)]
        for column,(angle,tilt) in enumerate(views):
            display_mesh = mesh
            show = bpy.data.objects.new(name,display_mesh)
            scene.collection.objects.link(show)
            rotation = Matrix.Rotation(math.radians(tilt),3,"Y") @ Matrix.Rotation(math.radians(angle),3,"Z")
            show.rotation_euler = rotation.to_euler()
            points = [rotation @ v.co for v in display_mesh.vertices]
            low,high = [Vector([op(p[i] for p in points) for i in range(3)]) for op in (min,max)]
            x = ([-2.54,2.54] if detail else [-3.35,0,3.35])[column]
            scale = min((4.73 if detail else 3.09)/(high.y-low.y),1.31/(high.z-low.z))
            show.scale = (scale,)*3
            show.location = Vector((0,offset+x,z-.11))-(low+high)*scale/2
    scene.render.filepath = path
    bpy.ops.render.render(write_still=True)
    bpy.context.window.scene = original
    bpy.data.scenes.remove(scene)


def layout_master_blend(
    hero_pairs: Sequence[Tuple[SpeciesSpec, bpy.types.Object, bpy.types.Object]],
    shadow_pairs: Sequence[Tuple[ShadowGroupSpec, bpy.types.Object, bpy.types.Object]],
) -> None:
    for idx, (_spec, arm_obj, _mesh_obj) in enumerate(hero_pairs):
        col = idx % 5
        row = idx // 5
        arm_obj.location = Vector(((col - 2.0) * 5.6, row * 6.0, 0.0))
    for s_idx, (_gspec, arm_obj, _mesh_obj) in enumerate(shadow_pairs):
        arm_obj.location = Vector((s_idx * 5.6, -6.0, 0.0))


# ---------------------------------------------------------------------------
# Main Batch Driver
# ---------------------------------------------------------------------------

def parse_args() -> argparse.Namespace:
    argv = sys.argv
    if "--" in argv:
        argv = argv[argv.index("--") + 1:]
    else:
        argv = []
    parser = argparse.ArgumentParser(description="Generate 9 Unusual Fish + Shadow_Flat (Blender 5.3)")
    parser.add_argument("--species", nargs="*", help="Optional subset of species IDs to build")
    parser.add_argument("--meter-scale", action="store_true", help="Export at 0.28 m/stud instead of 1.0 BU/stud")
    parser.add_argument("--no-render", action="store_true", help="Skip contact sheet")
    return parser.parse_args(argv)


def main() -> None:
    args = parse_args()
    global_scale = 0.28 if args.meter_scale else 1.0

    assert bpy.app.background and bpy.app.version == (5,3,1) and not bpy.data.filepath
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.object.delete()
    bpy.context.preferences.filepaths.save_version = 0
    bpy.context.preferences.filepaths.file_preview_type = "NONE"
    os.makedirs(RENDERS_DIR,exist_ok=True)
    scene = bpy.context.scene
    scene.frame_set(0)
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
    pixels = palette_img.pixels[:]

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
            "proportions": "coastal_fantasy_2.4_to_2.8_head",
            "eyes": "layered_iris_and_catchlight",
            "shading": "flat_shaded_single_palette_closest",
            "vcol_space": "color_srgb_byte_color",
            "body_rings": 16, "radial_segments": 12,
            "edge_loops_per_joint": ">=3",
            "reused_shadows": ["Shadow_Oval", "Shadow_Disky", "Shadow_Spear"],
            "new_shadows_only": ["Shadow_Flat"],
        },
        "bone_hierarchy": list(BONE_NAMES),
        "palette_texture": "textures/unusual_fish_palette.png",
        "hero_fish": [],
        "shadow_proxies": [],
    }

    pending_exports = []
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
        assert 700 <= qa["triangles"] <= 880, (mesh_obj.name, qa["triangles"])
        pending_exports.append((arm_obj,mesh_obj,fbx_out))
        qa.update(validate_skin(mesh_obj,vert_lock,atlas,pixels))

        hero_pairs.append((spec, arm_obj, mesh_obj))
        manifest["hero_fish"].append({  # type: ignore[union-attr]
            "id": spec.species_id,
            "archetype": spec.archetype,
            "shadow_group": spec.shadow_group,
            "shadow_model": "Shadow_"+spec.shadow_group,
            "size_class": spec.size_class,
            "target_length_studs": spec.length,
            "fbx": f"fbx/hero/Fish_{spec.species_id}.fbx",
            "fbx_bytes": 0,
            "bones": list(BONE_NAMES),
            "rest_pose_identity": verify_pose_identity(arm_obj),
            "actions": actions_info,
            "qa": qa,
        })
        print(
            f"[HERO OK] {spec.species_id:11s} ({spec.archetype:8s}/{spec.shadow_group:7s}) "
            f"tris={qa['triangles']:3d} dims={qa['dimensions_xyz_studs']} "
            f"y={qa['blender_y_bounds']}",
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
        assert 115 <= sqa["triangles"] <= 145, (smesh.name, sqa["triangles"])
        pending_exports.append((sarm,smesh,sfbx))
        sqa.update(validate_skin(smesh,slock,atlas,pixels))

        shadow_pairs.append((gspec, sarm, smesh))
        manifest["shadow_proxies"].append({  # type: ignore[union-attr]
            "id": f"Shadow_{gspec.group_id}",
            "group": gspec.group_id,
            "target_length_studs": gspec.length,
            "fbx": f"fbx/shadow/Shadow_{gspec.group_id}.fbx",
            "fbx_bytes": 0,
            "bones": list(BONE_NAMES),
            "rest_pose_identity": verify_pose_identity(sarm),
            "actions": sactions,
            "qa": sqa,
        })
        print(
            f"[SHAD OK] Shadow_{gspec.group_id:7s} "
            f"tris={sqa['triangles']:3d} dims={sqa['dimensions_xyz_studs']} "
            f"y={sqa['blender_y_bounds']}",
            flush=True,
        )

    for item in manifest["hero_fish"]:
        if item["id"]=="Flounder":
            assert abs(item["qa"]["dimensions_xyz_studs"][0]-sqa["dimensions_xyz_studs"][0])<.0001
    items = manifest["hero_fish"]+manifest["shadow_proxies"]
    for item,(arm,mesh,path) in zip(items,pending_exports,strict=True):
        assert abs(item["target_length_studs"]-item["qa"]["dimensions_xyz_studs"][1])<.0001
        export_rigged_fbx(arm,mesh,path,global_scale)
        item["fbx_bytes"] = os.path.getsize(path)
    pairs = hero_pairs + shadow_pairs
    for spec,rig,obj in pairs:
        for track in rig.animation_data.nla_tracks:
            track.mute = track.name=="Flop_Loop"
    scene.frame_set(0)
    layout_master_blend(hero_pairs,shadow_pairs)
    bpy.ops.wm.save_as_mainfile(filepath=BLEND_OUT_PATH)
    for item in manifest["hero_fish"]+manifest["shadow_proxies"]:
        assert item["rest_pose_identity"] and item["fbx_bytes"]>0
        assert abs(item["target_length_studs"]-item["qa"]["dimensions_xyz_studs"][1])<.0001
        path = os.path.join(SCRIPT_DIR,item["fbx"])
        item["fbx_roundtrip"] = verify_fbx_roundtrip(path)
        print("Round-trip passed",item["id"],item["fbx_roundtrip"]["roblox_min_z"],item["qa"]["positive_volume_shells"],item["qa"]["max_bone_influences"],flush=True)

    outputs = [BLEND_OUT_PATH,PALETTE_PNG_PATH]
    if not args.no_render and hero_pairs:
        render_sheet(pairs,CONTACT_SHEET_PATH)
        outputs.append(CONTACT_SHEET_PATH)
    for path in outputs:
        assert os.path.getsize(path)>0, path
    manifest["outputs"] = [os.path.relpath(p,SCRIPT_DIR).replace(os.sep,"/") for p in outputs]
    with open(MANIFEST_OUT_PATH, "w", encoding="utf-8") as fp:
        json.dump(manifest, fp, indent=2)

    print(
        "##JSON##" + json.dumps({
            "hero_count": len(hero_pairs),
            "shadow_count": len(shadow_pairs),
            "all_passed": True,
            "manifest": MANIFEST_OUT_PATH,
            "contact_sheet": CONTACT_SHEET_PATH,
            "outputs": manifest["outputs"],
        }),
        flush=True,
    )


if __name__ == "__main__":
    main()
