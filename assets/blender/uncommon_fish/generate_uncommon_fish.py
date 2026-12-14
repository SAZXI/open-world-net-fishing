"""
Uncommon Fish (10 Species) + 1 New Shadow Proxy (Shadow_Spear) — Headless Blender 5.3 Batch Generator

Applies:
  - Moderated 2.5-to-3-head stylized fantasy low-poly proportions (matching our refined Common fish
    standard: clean readable silhouettes without over-ballooned torsos or bug-eyed spheres)
  - Blender Low Poly Modelling (LPM) discipline (flat shading, single Closest-sampled 512x256 palette
    atlas + synchronized `.color_srgb` Col vertex colors, watertight beveled solid fins, front = -Y)
  - Biomechanical 4-Bone Spine Rig & Animation (Spine_Head -> Spine_Mid -> Spine_Tail -> Tail_Fin,
    >= 3 transverse edge loops per joint, C0-continuous unified body+fin skinning, normalized <= 4
    weights, strict Spine_Head = 1.0 lock on eyes/catchlights/Garfish beak/Catfish & SunCarp barbels,
    strictly horizontal BCF Swim_Loop [1..30] and archetype-guarded C-start Flop_Loop [1..24])

Target Environment & Axis Contract:
  - Blender 5.3.1 (Z-up, 1 Blender unit = 1 Roblox stud by default)
  - Blender -Y (Nose / Front) -> FBX axis_forward='-Z' -> Roblox Studio -Z (Forward / CFrame.lookAt)
  - Blender +Y (Tail / Back)  -> FBX Back              -> Roblox Studio +Z (Tail)
  - Blender +Z (Dorsal / Up)  -> FBX axis_up='Y'       -> Roblox Studio +Y (World Up)
  - Blender +X / -X (Sides)   -> Symmetric across X = 0

Outputs (strictly under assets/blender/uncommon_fish/, ZERO binaries in myrobloxgame/):
  - textures/uncommon_fish_palette.png
  - fbx/hero/Fish_<Id>.fbx              (10 Uncommon species, rigged + Swim_Loop & Flop_Loop)
  - fbx/shadow/Shadow_Spear.fbx         (ONLY 1 new shadow proxy for Garfish; reuses 4 Common proxies)
  - uncommon_fish_batch.blend           (master inspection scene)
  - uncommon_fish_manifest.json         (automated QA metrics + round-trip FBX verification)
  - renders/uncommon_fish_contact_sheet.png
  - renders/uncommon_fish_closeup_qa.png and uncommon_fish_turntable_qa.mp4

Usage:
  blender --background --factory-startup --python-exit-code 1 --python assets/blender/uncommon_fish/generate_uncommon_fish.py
"""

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

PALETTE_PNG_PATH = os.path.join(TEX_DIR, "uncommon_fish_palette.png")
BLEND_OUT_PATH = os.path.join(SCRIPT_DIR, "uncommon_fish_batch.blend")
MANIFEST_OUT_PATH = os.path.join(SCRIPT_DIR, "uncommon_fish_manifest.json")
CONTACT_SHEET_PATH = os.path.join(RENDERS_DIR, "uncommon_fish_contact_sheet.png")
CLOSE_PATH = os.path.join(RENDERS_DIR, "uncommon_fish_closeup_qa.png")
VIDEO_PATH = os.path.join(RENDERS_DIR, "uncommon_fish_turntable_qa.mp4")
UNDER_PATH = os.path.join(RENDERS_DIR, "uncommon_fish_underside_qa.png")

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

# Biomechanical BCF Swim_Loop profiles across the 5 Uncommon archetypes.
# Strictly horizontal yaw (pitch=0, roll=0) with steady head recoil, progressive amplitude,
# and cumulative phase lag for a continuous traveling S-wave.
BCF_SWIM_PROFILES: Dict[str, Dict[str, object]] = {
    "Fusiform": {
        "style": "carangiform_subcarangiform_cruiser",
        "amps_deg":   {"Spine_Head": 2.8, "Spine_Mid":  8.6, "Spine_Tail": 17.2, "Tail_Fin": 26.5},
        "phases_deg": {"Spine_Head": 0.0, "Spine_Mid": -60.0, "Spine_Tail": -125.0, "Tail_Fin": -192.0},
    },
    "Deep": {
        "style": "carangiform_compressed_disk",
        "amps_deg":   {"Spine_Head": 2.4, "Spine_Mid":  6.8, "Spine_Tail": 15.2, "Tail_Fin": 25.0},
        "phases_deg": {"Spine_Head": 0.0, "Spine_Mid": -56.0, "Spine_Tail": -120.0, "Tail_Fin": -188.0},
    },
    "Benthic": {
        "style": "subcarangiform_benthic_whiskered",
        "amps_deg":   {"Spine_Head": 2.5, "Spine_Mid":  8.2, "Spine_Tail": 17.5, "Tail_Fin": 26.8},
        "phases_deg": {"Spine_Head": 0.0, "Spine_Mid": -62.0, "Spine_Tail": -128.0, "Tail_Fin": -195.0},
    },
    "Spear": {
        "style": "anguilliform_subcarangiform_spear",
        "amps_deg":   {"Spine_Head": 2.0, "Spine_Mid": 10.5, "Spine_Tail": 19.5, "Tail_Fin": 27.5},
        "phases_deg": {"Spine_Head": 0.0, "Spine_Mid": -68.0, "Spine_Tail": -138.0, "Tail_Fin": -208.0},
    },
    "Biolum": {
        "style": "subcarangiform_mesopelagic_glider",
        "amps_deg":   {"Spine_Head": 3.2, "Spine_Mid":  9.2, "Spine_Tail": 17.2, "Tail_Fin": 25.5},
        "phases_deg": {"Spine_Head": 0.0, "Spine_Mid": -60.0, "Spine_Tail": -125.0, "Tail_Fin": -190.0},
    },
}

SPECIES_SWIM_NUANCE: Dict[str, Dict[str, float]] = {
    "Trout":      {"Spine_Head": 1.04, "Spine_Mid": 1.12, "Spine_Tail": 1.03, "Tail_Fin": 1.00},
    "Mackerel":   {"Spine_Head": 0.90, "Spine_Mid": 0.92, "Spine_Tail": 0.98, "Tail_Fin": 1.02},
    "Butterfish": {"Spine_Head": 0.92, "Spine_Mid": 0.82, "Spine_Tail": 0.96, "Tail_Fin": 1.04},
    "SunCarp":    {"Spine_Head": 0.95, "Spine_Mid": 1.02, "Spine_Tail": 1.02, "Tail_Fin": 0.98},
}

# Archetype Flop_Loop angular amplitude guardrails (degrees) so wide disks don't pinch,
# Garfish's elongated beak stays straight, and Catfish barbels clear the cheeks.
FLOP_ARCHETYPE_PROFILES: Dict[str, Dict[str, Dict[str, float]]] = {
    "Fusiform": {
        "yaw":   {"Spine_Head": 14.0, "Spine_Mid": 28.0, "Spine_Tail": 40.0, "Tail_Fin": 50.0},
        "pitch": {"Spine_Head": 13.0, "Spine_Mid": 19.0, "Spine_Tail": 15.0, "Tail_Fin": 11.0},
        "roll":  {"Spine_Head": 36.0, "Spine_Mid": 18.0, "Spine_Tail":  9.0, "Tail_Fin":  4.0},
    },
    "Deep": {
        "yaw":   {"Spine_Head": 11.0, "Spine_Mid": 24.0, "Spine_Tail": 36.0, "Tail_Fin": 46.0},
        "pitch": {"Spine_Head":  9.0, "Spine_Mid": 12.0, "Spine_Tail": 11.0, "Tail_Fin":  9.0},
        "roll":  {"Spine_Head": 32.0, "Spine_Mid": 15.0, "Spine_Tail":  8.0, "Tail_Fin":  4.0},
    },
    "Benthic": {
        "yaw":   {"Spine_Head": 10.0, "Spine_Mid": 25.0, "Spine_Tail": 38.0, "Tail_Fin": 48.0},
        "pitch": {"Spine_Head": 10.0, "Spine_Mid": 16.0, "Spine_Tail": 14.0, "Tail_Fin": 10.0},
        "roll":  {"Spine_Head": 18.0, "Spine_Mid": 14.0, "Spine_Tail":  8.0, "Tail_Fin":  4.0},
    },
    "Spear": {
        "yaw":   {"Spine_Head":  5.0, "Spine_Mid": 26.0, "Spine_Tail": 42.0, "Tail_Fin": 52.0},
        "pitch": {"Spine_Head":  6.0, "Spine_Mid": 15.0, "Spine_Tail": 14.0, "Tail_Fin": 10.0},
        "roll":  {"Spine_Head": 22.0, "Spine_Mid": 16.0, "Spine_Tail":  9.0, "Tail_Fin":  4.0},
    },
    "Biolum": {
        "yaw":   {"Spine_Head": 12.0, "Spine_Mid": 26.0, "Spine_Tail": 38.0, "Tail_Fin": 44.0},
        "pitch": {"Spine_Head": 11.0, "Spine_Mid": 17.0, "Spine_Tail": 14.0, "Tail_Fin": 10.0},
        "roll":  {"Spine_Head": 32.0, "Spine_Mid": 16.0, "Spine_Tail":  8.0, "Tail_Fin":  4.0},
    },
}


# ---------------------------------------------------------------------------
# Species & Shadow Data Definitions (Verified Against FishConfig.luau)
# ---------------------------------------------------------------------------

@dataclass(frozen=True)
class SpeciesSpec:
    species_id: str
    archetype: str        # "Fusiform" | "Deep" | "Benthic" | "Spear" | "Biolum"
    shadow_group: str     # "Oval" | "Slender" | "Disky" | "Bottom" | "Spear"
    size_class: str       # Exact FishConfig.luau SizeClass ("M" | "L")
    length: float         # Total nose-to-tailtip length in studs
    body_frac: float      # Fraction of total length occupied by body (incl. beak if present)
    max_height: float     # Max dorsal-to-ventral height in studs
    max_width: float      # Max left-to-right width in studs
    dorsal_bias: float    # >0.5 arches higher dorsally, <0.5 deeper ventrally
    flat_belly: float     # 0..1 flattens ventral underside (high for Catfish)
    keel_sharp: float     # 0..1 sharpens dorsal/ventral crests
    nose_droop: float     # Vertical offset of nose tip (-down, +up)
    beak_len_frac: float  # >0 adds solid head-locked needle beak (Garfish)
    lower_jaw_jut: float  # >0 adds subtle protruding lower jaw (Bass)
    # Control profile points across body t in [0..1]: (t, height_mult, width_mult, z_shift_mult)
    profile: Tuple[Tuple[float, float, float, float], ...]
    # Fins
    dorsal_style: str     # "single" | "two_spaced" | "split_spiny" | "reef_crest" | "butter_cont" | "long_scallop" | "catfish_spine" | "rear_spear"
    dorsal_height: float  # Relative to max_height
    has_adipose: bool
    has_finlets: bool     # Mackerel dorsal & anal finlets ahead of tail
    pectoral_style: str   # "sleek" | "pointed_long" | "fan_med" | "catfish_spine"
    pectoral_size: float  # Relative to length
    pelvic_size: float    # Relative to length (0.0 for Butterfish!)
    anal_style: str       # "small" | "long_low" | "rounded" | "butter_cont" | "rear_spear"
    caudal_style: str     # "deep_fork" | "crescent_fork" | "soft_fork" | "notched" | "fan_carp" | "swallow_fork"
    caudal_height: float  # Relative to max_height
    # Eyes & Special Landmarks
    eye_radius: float     # Relative to max_height (moderated balanced scale)
    eye_pos: Tuple[float, float, float]  # (t_body, width_frac, z_frac_of_half_height)
    eye_iris_style: str   # "glossy" | "gold_ring" | "cream_ring" | "cyan_ring"
    barbel_style: str     # "none" | "carp_4" | "catfish_6"
    has_photophores: bool # LanternFish raised flank photophores & caudal lure patch
    # Pattern & 5-Role Palette (Dorsal Anchor, Mid Flank, Light Belly, Fin Tone, Focal / Glow Accent)
    pattern: str
    hex_dorsal: str
    hex_flank: str
    hex_belly: str
    hex_fin: str
    hex_accent: str
    hex_secondary_accent: Optional[str] = None


SPECIES_SPECS: Tuple[SpeciesSpec, ...] = (
    # ---------------- Batch 1: Fusiform Cruisers ----------------
    SpeciesSpec(
        species_id="Mullet",
        archetype="Fusiform",
        shadow_group="Oval",
        size_class="M",
        length=3.20,
        body_frac=0.78,
        max_height=0.88,
        max_width=0.52,
        dorsal_bias=0.50,
        flat_belly=0.14,
        keel_sharp=0.16,
        nose_droop=0.02,
        beak_len_frac=0.0,
        lower_jaw_jut=0.0,
        profile=(
            (0.04, 0.42, 0.56, 0.01),  # Broad slightly flattened mullet snout
            (0.18, 0.80, 0.86, 0.00),
            (0.38, 1.00, 1.00, 0.00),
            (0.58, 0.90, 0.86, 0.00),
            (0.76, 0.62, 0.56, 0.00),
            (0.90, 0.34, 0.32, 0.00),
            (1.00, 0.24, 0.24, 0.00),
        ),
        dorsal_style="two_spaced",
        dorsal_height=0.44,
        has_adipose=False,
        has_finlets=False,
        pectoral_style="sleek",
        pectoral_size=0.20,
        pelvic_size=0.12,
        anal_style="small",
        caudal_style="deep_fork",
        caudal_height=1.12,
        eye_radius=0.132,
        eye_pos=(0.13, 0.86, 0.10),
        eye_iris_style="gold_ring",
        barbel_style="none",
        has_photophores=False,
        pattern="mullet_sheen",
        hex_dorsal="#2F586E",
        hex_flank="#A8C4D4",
        hex_belly="#F0F6FA",
        hex_fin="#7494A6",
        hex_accent="#E6C46A",
    ),
    SpeciesSpec(
        species_id="Trout",
        archetype="Fusiform",
        shadow_group="Slender",
        size_class="M",
        length=3.60,
        body_frac=0.80,
        max_height=0.84,
        max_width=0.46,
        dorsal_bias=0.52,
        flat_belly=0.10,
        keel_sharp=0.12,
        nose_droop=-0.01,
        beak_len_frac=0.0,
        lower_jaw_jut=0.0,
        profile=(
            (0.04, 0.38, 0.44, 0.00),
            (0.18, 0.78, 0.82, 0.01),
            (0.38, 1.00, 1.00, 0.01),
            (0.58, 0.90, 0.88, 0.00),
            (0.76, 0.62, 0.58, 0.00),
            (0.90, 0.36, 0.34, 0.00),
            (1.00, 0.28, 0.26, 0.00),
        ),
        dorsal_style="single",
        dorsal_height=0.46,
        has_adipose=True,
        has_finlets=False,
        pectoral_style="sleek",
        pectoral_size=0.19,
        pelvic_size=0.12,
        anal_style="small",
        caudal_style="notched",
        caudal_height=1.02,
        eye_radius=0.130,
        eye_pos=(0.13, 0.87, 0.10),
        eye_iris_style="cream_ring",
        barbel_style="none",
        has_photophores=False,
        pattern="trout_rainbow",
        hex_dorsal="#345E4C",
        hex_flank="#8FB8A4",
        hex_belly="#F2EDE0",
        hex_fin="#7C9C86",
        hex_accent="#E87684",
        hex_secondary_accent="#223B2F",
    ),
    SpeciesSpec(
        species_id="Mackerel",
        archetype="Fusiform",
        shadow_group="Oval",
        size_class="M",
        length=3.70,
        body_frac=0.79,
        max_height=0.78,
        max_width=0.46,
        dorsal_bias=0.50,
        flat_belly=0.06,
        keel_sharp=0.22,
        nose_droop=0.00,
        beak_len_frac=0.0,
        lower_jaw_jut=0.0,
        profile=(
            (0.04, 0.32, 0.38, 0.00),
            (0.18, 0.78, 0.82, 0.00),
            (0.36, 1.00, 1.00, 0.00),
            (0.56, 0.88, 0.86, 0.00),
            (0.75, 0.56, 0.54, 0.00),
            (0.90, 0.26, 0.26, 0.00),  # Crisp narrow thunniform peduncle
            (1.00, 0.18, 0.18, 0.00),
        ),
        dorsal_style="single",
        dorsal_height=0.48,
        has_adipose=False,
        has_finlets=True,
        pectoral_style="sleek",
        pectoral_size=0.19,
        pelvic_size=0.11,
        anal_style="small",
        caudal_style="crescent_fork",
        caudal_height=1.28,
        eye_radius=0.134,
        eye_pos=(0.13, 0.87, 0.08),
        eye_iris_style="cream_ring",
        barbel_style="none",
        has_photophores=False,
        pattern="mackerel_tiger",
        hex_dorsal="#1C4B75",
        hex_flank="#7DB8CC",
        hex_belly="#F0F7FC",
        hex_fin="#4E7E99",
        hex_accent="#143252",
    ),

    # ---------------- Batch 2: Deep / Compressed Reef & Panfish ----------------
    SpeciesSpec(
        species_id="Bass",
        archetype="Deep",
        shadow_group="Disky",
        size_class="M",
        length=3.80,
        body_frac=0.79,
        max_height=1.22,
        max_width=0.68,
        dorsal_bias=0.55,
        flat_belly=0.14,
        keel_sharp=0.14,
        nose_droop=-0.02,
        beak_len_frac=0.0,
        lower_jaw_jut=0.042,
        profile=(
            (0.04, 0.42, 0.50, -0.04),
            (0.16, 0.80, 0.84, -0.01),
            (0.36, 1.00, 1.00, 0.03),
            (0.58, 0.90, 0.88, 0.02),
            (0.76, 0.62, 0.58, 0.01),
            (0.90, 0.36, 0.34, 0.00),
            (1.00, 0.26, 0.25, 0.00),
        ),
        dorsal_style="split_spiny",
        dorsal_height=0.40,
        has_adipose=False,
        has_finlets=False,
        pectoral_style="fan_med",
        pectoral_size=0.20,
        pelvic_size=0.13,
        anal_style="rounded",
        caudal_style="notched",
        caudal_height=0.94,
        eye_radius=0.116,
        eye_pos=(0.13, 0.86, 0.12),
        eye_iris_style="gold_ring",
        barbel_style="none",
        has_photophores=False,
        pattern="bass_blotch",
        hex_dorsal="#2C4D2A",
        hex_flank="#6E9454",
        hex_belly="#EDEAD0",
        hex_fin="#537340",
        hex_accent="#1E331D",
    ),
    SpeciesSpec(
        species_id="Snapper",
        archetype="Deep",
        shadow_group="Disky",
        size_class="L",
        length=4.10,
        body_frac=0.78,
        max_height=1.42,
        max_width=0.62,
        dorsal_bias=0.58,
        flat_belly=0.10,
        keel_sharp=0.24,
        nose_droop=-0.07,
        beak_len_frac=0.0,
        lower_jaw_jut=0.0,
        profile=(
            (0.04, 0.38, 0.44, -0.09),  # Sloped reef-snapper forehead
            (0.16, 0.82, 0.82, -0.01),
            (0.34, 1.00, 1.00, 0.05),
            (0.56, 0.92, 0.88, 0.03),
            (0.76, 0.60, 0.54, 0.00),
            (0.90, 0.32, 0.30, 0.00),
            (1.00, 0.23, 0.22, 0.00),
        ),
        dorsal_style="reef_crest",
        dorsal_height=0.38,
        has_adipose=False,
        has_finlets=False,
        pectoral_style="pointed_long",
        pectoral_size=0.24,
        pelvic_size=0.13,
        anal_style="rounded",
        caudal_style="notched",
        caudal_height=0.92,
        eye_radius=0.112,
        eye_pos=(0.14, 0.86, 0.14),
        eye_iris_style="gold_ring",
        barbel_style="none",
        has_photophores=False,
        pattern="snapper_rim",
        hex_dorsal="#A6383E",
        hex_flank="#E37868",
        hex_belly="#FCE3D4",
        hex_fin="#CC474B",
        hex_accent="#F5C25B",
    ),
    SpeciesSpec(
        species_id="Butterfish",
        archetype="Deep",
        shadow_group="Disky",
        size_class="M",
        length=2.80,
        body_frac=0.74,
        max_height=1.40,
        max_width=0.42,
        dorsal_bias=0.50,
        flat_belly=0.04,
        keel_sharp=0.30,
        nose_droop=0.00,
        beak_len_frac=0.0,
        lower_jaw_jut=0.0,
        profile=(
            (0.04, 0.44, 0.44, 0.00),  # Blunt cute oval-disc snout
            (0.16, 0.86, 0.84, 0.00),
            (0.38, 1.00, 1.00, 0.00),
            (0.60, 0.92, 0.88, 0.00),
            (0.78, 0.58, 0.52, 0.00),
            (0.91, 0.25, 0.24, 0.00),
            (1.00, 0.17, 0.17, 0.00),
        ),
        dorsal_style="butter_cont",
        dorsal_height=0.28,
        has_adipose=False,
        has_finlets=False,
        pectoral_style="pointed_long",
        pectoral_size=0.30,
        pelvic_size=0.0,  # Anatomically accurate: Butterfish have ZERO pelvic fins
        anal_style="butter_cont",
        caudal_style="swallow_fork",
        caudal_height=0.96,
        eye_radius=0.112,
        eye_pos=(0.13, 0.86, 0.08),
        eye_iris_style="cream_ring",
        barbel_style="none",
        has_photophores=False,
        pattern="butter_glint",
        hex_dorsal="#4A6B8C",
        hex_flank="#CEDEEB",
        hex_belly="#FAF8EE",
        hex_fin="#9AB5CC",
        hex_accent="#F5D678",
    ),
    SpeciesSpec(
        species_id="SunCarp",
        archetype="Deep",
        shadow_group="Disky",
        size_class="L",
        length=4.30,
        body_frac=0.77,
        max_height=1.42,
        max_width=0.84,
        dorsal_bias=0.54,
        flat_belly=0.16,
        keel_sharp=0.08,
        nose_droop=-0.05,
        beak_len_frac=0.0,
        lower_jaw_jut=0.0,
        profile=(
            (0.04, 0.42, 0.50, -0.06),
            (0.16, 0.82, 0.86, -0.02),
            (0.36, 1.00, 1.00, 0.03),
            (0.58, 0.90, 0.90, 0.02),
            (0.77, 0.60, 0.58, 0.00),
            (0.90, 0.35, 0.34, 0.00),
            (1.00, 0.25, 0.25, 0.00),
        ),
        dorsal_style="long_scallop",
        dorsal_height=0.38,
        has_adipose=False,
        has_finlets=False,
        pectoral_style="fan_med",
        pectoral_size=0.22,
        pelvic_size=0.14,
        anal_style="rounded",
        caudal_style="fan_carp",
        caudal_height=1.00,
        eye_radius=0.106,
        eye_pos=(0.12, 0.86, 0.06),
        eye_iris_style="gold_ring",
        barbel_style="carp_4",
        has_photophores=False,
        pattern="suncarp_crest",
        hex_dorsal="#B85324",
        hex_flank="#F2A238",
        hex_belly="#FCE8A8",
        hex_fin="#E36F2D",
        hex_accent="#FFE066",
    ),

    # ---------------- Batch 3: Benthic Whiskered ----------------
    SpeciesSpec(
        species_id="Catfish",
        archetype="Benthic",
        shadow_group="Bottom",
        size_class="L",
        length=4.40,
        body_frac=0.79,
        max_height=0.92,
        max_width=0.98,
        dorsal_bias=0.66,
        flat_belly=0.78,
        keel_sharp=0.05,
        nose_droop=-0.06,
        beak_len_frac=0.0,
        lower_jaw_jut=0.0,
        profile=(
            (0.04, 0.44, 0.72, -0.06),  # Broad flattened whiskered catfish head
            (0.16, 0.88, 1.00, 0.01),
            (0.34, 1.00, 0.94, 0.02),
            (0.54, 0.82, 0.70, 0.00),
            (0.74, 0.56, 0.44, -0.01),
            (0.90, 0.36, 0.30, -0.01),
            (1.00, 0.26, 0.22, 0.00),
        ),
        dorsal_style="catfish_spine",
        dorsal_height=0.56,
        has_adipose=True,
        has_finlets=False,
        pectoral_style="catfish_spine",
        pectoral_size=0.24,
        pelvic_size=0.13,
        anal_style="long_low",
        caudal_style="deep_fork",
        caudal_height=1.10,
        eye_radius=0.125,
        eye_pos=(0.13, 0.78, 0.28),
        eye_iris_style="gold_ring",
        barbel_style="catfish_6",
        has_photophores=False,
        pattern="catfish_mottle",
        hex_dorsal="#3E4A59",
        hex_flank="#7A8A99",
        hex_belly="#DCE2E6",
        hex_fin="#586675",
        hex_accent="#C99D68",
    ),

    # ---------------- Batch 4: Elongated Surface Spear ----------------
    SpeciesSpec(
        species_id="Garfish",
        archetype="Spear",
        shadow_group="Spear",
        size_class="M",
        length=4.50,
        body_frac=0.84,
        max_height=0.46,
        max_width=0.34,
        dorsal_bias=0.52,
        flat_belly=0.12,
        keel_sharp=0.14,
        nose_droop=0.00,
        beak_len_frac=0.22,  # Solid head-locked tapered needle beak
        lower_jaw_jut=0.0,
        profile=(
            (0.04, 0.56, 0.58, 0.00),
            (0.16, 0.88, 0.88, 0.00),
            (0.36, 1.00, 1.00, 0.00),
            (0.60, 0.94, 0.92, 0.00),
            (0.80, 0.72, 0.68, 0.00),
            (0.92, 0.44, 0.42, 0.00),
            (1.00, 0.30, 0.30, 0.00),
        ),
        dorsal_style="rear_spear",
        dorsal_height=0.68,
        has_adipose=False,
        has_finlets=False,
        pectoral_style="sleek",
        pectoral_size=0.13,
        pelvic_size=0.09,
        anal_style="rear_spear",
        caudal_style="deep_fork",
        caudal_height=1.55,
        eye_radius=0.178,
        eye_pos=(0.08, 0.88, 0.10),
        eye_iris_style="cream_ring",
        barbel_style="none",
        has_photophores=False,
        pattern="garfish_band",
        hex_dorsal="#1F5E66",
        hex_flank="#8CC9C4",
        hex_belly="#EFFAF9",
        hex_fin="#5DA19E",
        hex_accent="#4EF0D8",
        hex_secondary_accent="#153B40",
    ),

    # ---------------- Batch 5: Nocturnal Bioluminescent ----------------
    SpeciesSpec(
        species_id="LanternFish",
        archetype="Biolum",
        shadow_group="Slender",
        size_class="M",
        length=3.10,
        body_frac=0.77,
        max_height=0.80,
        max_width=0.46,
        dorsal_bias=0.50,
        flat_belly=0.08,
        keel_sharp=0.12,
        nose_droop=-0.02,
        beak_len_frac=0.0,
        lower_jaw_jut=0.0,
        profile=(
            (0.04, 0.50, 0.54, -0.01),  # Rounded blunt mesopelagic snout
            (0.16, 0.90, 0.90, 0.00),
            (0.36, 1.00, 1.00, 0.00),
            (0.56, 0.86, 0.84, 0.00),
            (0.75, 0.56, 0.54, 0.00),
            (0.90, 0.30, 0.30, 0.00),
            (1.00, 0.22, 0.22, 0.00),
        ),
        dorsal_style="single",
        dorsal_height=0.50,
        has_adipose=True,
        has_finlets=False,
        pectoral_style="sleek",
        pectoral_size=0.22,
        pelvic_size=0.12,
        anal_style="long_low",
        caudal_style="deep_fork",
        caudal_height=1.18,
        eye_radius=0.172,  # Slightly larger deep-sea glossy eyes (still tasteful)
        eye_pos=(0.13, 0.88, 0.06),
        eye_iris_style="cyan_ring",
        barbel_style="none",
        has_photophores=True,
        pattern="lantern_glow",
        hex_dorsal="#1F2B52",
        hex_flank="#46629E",
        hex_belly="#BBD0F2",
        hex_fin="#354C82",
        hex_accent="#7BF5FF",
        hex_secondary_accent="#FFD166",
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
    caudal_style: str
    pectoral_span: float
    pectoral_chord: float


# ONLY ONE NEW SHADOW PROXY (Shadow_Spear for Garfish); Oval/Slender/Disky/Bottom are reused from Common batch!
SHADOW_GROUP_SPECS: Tuple[ShadowGroupSpec, ...] = (
    ShadowGroupSpec("Spear", "Spear", 4.50, 0.84, 0.36, 0.18, "deep_fork", 0.22, 0.18),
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
            name="uncommon_fish_palette.png",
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
        mat = bpy.data.materials.new(name="MAT_UncommonFishPalette")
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


def register_uncommon_swatches(atlas: PaletteAtlas) -> None:
    atlas.register("eye:pupil", "#111622")
    atlas.register("eye:catchlight", "#FAFCFF")
    atlas.register("eye:cream", "#F7F3E6")
    atlas.register("eye:gold", "#F5C542")
    atlas.register("eye:cyan", "#8EF4FF")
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


class UncommonHero:
    """Longitudinal coordinates and part offsets are fractions of body length."""
    def __init__(self, spec):
        self.spec = spec
        self.name = spec.species_id
        self.length = spec.length
        self.height = spec.max_height / (2 * spec.length)
        self.width = spec.max_width / (2 * spec.length)
        self.points, self.faces, self.colors = [], [], []
        self.lock = {}
        self.gar = self.name == "Garfish"
        self.cat = self.name == "Catfish"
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
        # The two compressed front sections form a beveled lip and inset bite line.
        if self.gar:
            return [(-.45,.096,.135,0),(-.35,.156,.19,0),(-.235,.215,.32,0),
                    (-.194,.69,.83,.02)]
        muzzle = .76 if self.cat else .49
        jaw = -.27 if self.name=="SunCarp" else (-.04 if self.name=="Bass" else -.14)
        return [(-.45,.13,muzzle*.48,jaw),(-.432,.36,muzzle,jaw*.91),
                (-.397,.54,.76 if self.cat else .68,-.045),(-.34,.76,.875,.035)]

    def build_operculum(self, index, level):
        # Arch the free edge around the cheek and tuck the next ring under its rim.
        arc = 1-level**2
        return (.043*arc-.014*level, (1.0,1.078,.951)[index-4])

    def build_torso(self):
        self.profile = self.build_head_and_mouth()
        shoulder = (-.158,-.14,-.124) if self.gar else (-.287,-.261,-.244)
        for y in (*shoulder,-.156 if not self.gar else -.106,-.08,-.02,.04,.105,.15,.2,.25,.34,.38,.42):
            t = (y+.45-self.spec.beak_len_frac)/(.83-self.spec.beak_len_frac)
            h,w,z = _interp_profile(self.spec,t)
            if y >= .34:
                h,w = { .34:(.226,.24), .38:(.18,.18), .42:(.217,.14)}[y]
            self.profile.append((y,h,w,z))
        previous = None
        for i,(y,h,w,z) in enumerate(self.profile):
            ring = []
            for j in range(12):
                a = j*pi/6
                level = cos(a)
                shift, swell = 0,1
                if i in (4,5,6):
                    shift,swell = self.build_operculum(i,level)
                if i in (0,1,2) and j in (3,9):
                    swell = .90
                if not self.gar and i<=2 and j in (4,8):
                    level = -.19 if self.name=="Bass" else -.119
                    swell = 1.12
                if not self.gar and i==2 and j in (3,9):
                    level = .083
                if i in (4,5,6) and self.gar:
                    shift *= .48
                if i == 0 and level > 0 and self.name=="Bass":
                    shift = .017*level
                if self.cat and level < 0:
                    level *= .8
                if self.name=="Mackerel" and 7<=i<=14:
                    shift = .015*sin(4*level+i)
                x = self.width*w*sin(a)*swell
                ridge = .04 if j==0 and 5<=i<=14 else 0
                ring.append(self.point((x,y+shift,self.height*(z+h*(level+ridge))),i<=3))
            color = ["dorsal","dorsal","flank","flank","flank","belly",
                     "belly","belly","belly","flank","flank","dorsal"]
            if i in (1,2):
                color[4] = color[8] = "eye:pupil"
            if i == 6:
                for j in (2,3,4,8,9,10):
                    color[j] = "dorsal"
            if i == 5:
                color[4] = color[8] = "belly"
            if self.name=="Mackerel" and i in (7,9,11,13,15):
                for j in (0,1,2,10,11):
                    color[j] = "accent"
            if self.name=="Trout" and 7<=i<=15:
                color[3] = color[9] = "accent"
            if self.name=="Bass" and i in (7,8,10,12,14,15):
                color[3] = color[9] = "accent"
            if self.name=="Butterfish" and 6<i<15:
                color[2] = color[10] = "accent"
            if self.gar and i in (1,2):
                color[2] = color[10] = "accent"
            if previous:
                self.bridge(previous,ring,color)
            else:
                self.face(ring,"accent" if self.gar else "fin")
            previous = ring
        self.face(previous,"fin")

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
        radius = min(.036,max(.025,self.height*.211))
        if self.gar:
            radius = .018
        if self.spec.has_photophores:
            radius = .033
        y, h, w, z = self.profile[3]
        origin = Vector((sign*self.width*w*.951,y,self.height*(z+.129)))
        normal = Vector((sign,-.225,.14)).normalized()
        tangent = Vector((sign*.225,1,0)).normalized()
        up = normal.cross(tangent)*sign

        def rim(scale, depth):
            return [self.point(origin + radius*(scale*(cos(i*pi/4)*tangent+
                    sin(i*pi/4)*up)+depth*normal),True) for i in range(8)]

        socket = rim(1.08,-.09)
        lip = rim(.96,.087)
        iris = rim(.755,.225)
        trim = {"Mullet":"accent","Snapper":"accent","LanternFish":"eye:cyan"}.get(self.name,"eye:cream")
        self.face(socket,"eye:pupil")
        self.bridge(socket,lip,["dorsal"]*8)
        self.bridge(lip,iris,[trim]*8)
        pupil = self.point(origin+radius*.385*normal,True)
        for i in range(8):
            self.face([iris[i-1],iris[i],pupil],"eye:pupil")
        self.bead(origin+radius*(normal*.335-tangent*.26+up*.32),
                  (radius*.16,radius*.225,radius*.225),"eye:catchlight",True)

    def whisker(self, side, start, bend, tip):
        path = [Vector((side*x,y,z)) for x,y,z in (start,bend,tip)]
        direction = (path[-1]-path[0]).normalized()
        across = direction.cross(Vector((0,1,0))).normalized()
        along = direction.cross(across)
        rings = []
        for center,radius in zip(path,(.0065,.0043)):
            rings.append([self.point(center+radius*(across*cos(i*2*pi/3)+along*sin(i*2*pi/3)),True)
                          for i in range(3)])
        self.face(rings[0],"accent")
        self.bridge(*rings,["accent"]*3)
        end = self.point(path[-1],True)
        for i in range(3):
            self.face([rings[1][i-1],rings[1][i],end],"accent")

    def build_species_landmarks(self, side):
        if self.spec.barbel_style!="none":
            w = self.width
            self.whisker(side,(w*.43,-.43,-.024),(.105,-.41,-.052),(.145,-.313,-.09))
            self.whisker(side,(w*.25,-.432,-.036),(.051,-.427,-.095),(.072,-.386,-.131))
            if self.cat:
                self.whisker(side,(w*.6,-.401,-.013),(.173,-.36,-.009),(.228,-.195,-.058))
        if self.spec.has_photophores:
            for index in (6,9,10,11,13):
                y,h,w,z = self.profile[index]
                self.bead((side*self.width*w*.975,y+.01,self.height*(z-.245*h)),
                          (.012,.019,.019),"accent")
            if side>0:
                self.bead((0,.358,0),(.035,.035,.032),"accent2")
        if self.name=="Trout":
            for index in (6,7,8,9,10,11):
                y,h,w,z = self.profile[index]
                level = .69 if index%2 else .54
                self.bead((side*self.width*w*(.805 if index%2 else .85),y,self.height*(z+level*h)),
                          (.007,.009,.009),"accent2")

    def blade(self, rows, edge="dorsal", side=0):
        """Four-sided lens sections with varying chord, rake and camber."""
        previous = None
        for i,(y,root,tip,thickness) in enumerate(rows):
            mid = root+(tip-root)*.59
            t = i/(len(rows)-1)
            x = .006*sin(pi*t)
            rake = 0
            if side:
                spread = .18 if self.cat else (.065 if self.gar else .115)
                x = side*(self.width*.68+spread*sin(t*1.45))
                rake = (.052 if self.cat else .037)*sin(pi*t)
                if self.name=="Butterfish":
                    rake = .046*sin(pi*t)
                    x += side*.037*t
            ring = [self.point(p) for p in ((x,y+rake,root),(x+thickness,y,mid),
                                           (x,y-rake,tip),(x-thickness,y,mid))]
            if previous:
                shade = edge if i%2 else "fin"
                self.bridge(previous,ring,["fin","fin",shade,shade])
            else:
                self.face(ring,"fin")
            previous = ring
        self.face(previous,"fin")

    def build_fins(self):
        h = self.height
        start = -.103 if self.gar else -.214
        length = self.spec.pectoral_size
        for side in (-1,1):
            self.blade([(start+t*length,lo*h,hi*h,d) for t,lo,hi,d in (
                (0,-.32,-.015,.011),(.29,-.6,-.12,.017),(.71,-.79,-.39,.012),
                (1,-.57,-.505,.003))],"dorsal",side)
        if self.spec.pelvic_size:
            self.blade([(-.06,-.68*h,-.97*h,.01),(.01,-.72*h,-1.23*h,.012),
                        (.075,-.92*h,-1.04*h,.004)])

        def crest(rows, direction=1, trim="dorsal"):
            self.blade([(y,lo*h*direction,hi*h*direction,.014 if 0<i<len(rows)-1 else .005)
                        for i,(y,lo,hi) in enumerate(rows)],trim)

        styles = {
            "two_spaced":[(-.2,.76,.99),(-.135,.79,1.93),(-.065,.8,1.2),(-.04,.77,.95)],
            "single":[(-.13,.77,1.04),(-.046,.76,1.92),(.012,.68,1.72),(.105,.47,.85)],
            "split_spiny":[(-.24,.74,.95),(-.175,.78,1.55),(-.14,.81,1.33),
                           (-.085,.8,1.8),(-.046,.74,1.36),(.008,.69,1.57),(.047,.67,.91)],
            "reef_crest":[(-.26,.74,.96),(-.183,.8,1.64),(-.132,.8,1.43),
                          (-.065,.74,1.72),(.005,.72,1.39),(.113,.46,1.29),(.212,.27,.69)],
            "butter_cont":[(-.21,.74,.95),(-.101,.83,1.31),(.045,.67,1.23),
                           (.16,.36,1.04),(.246,.18,.65),(.312,.15,.26)],
            "long_scallop":[(-.224,.8,1),(-.152,.87,1.71),(-.069,.8,1.38),
                            (.004,.76,1.42),(.094,.48,1.16),(.167,.38,1.12),(.25,.23,.52)],
            "catfish_spine":[(-.205,.8,1),(-.144,.83,2.08),(-.09,.8,1.69),(-.014,.69,.91)],
            "rear_spear":[(.143,.37,.75),(.221,.23,1.92),(.28,.18,1.32),(.34,.11,.46)]
        }
        trim = "accent" if self.name in ("Snapper","SunCarp","LanternFish","Garfish") else "dorsal"
        crest(styles[self.spec.dorsal_style],1,trim)
        if self.name in ("Bass","Mullet"):
            crest([(.062,.52,.85),(.133,.42,1.38),(.194,.32,1.12),(.235,.24,.52)])
        if self.spec.has_adipose:
            crest([(.194,.32,.62),(.239,.2,.94),(.306,.14,.5)],1,trim)
        if self.gar:
            crest(styles["rear_spear"],-1)
        elif self.name=="Butterfish":
            crest([(-.07,.71,1.14),(.061,.55,1.24),(.16,.32,.95),(.293,.16,.36)],-1)
        else:
            crest([(.057,.56,.85),(.153,.37,1.15),(.244,.24,.78),(.273,.18,.43)],-1)
        if self.spec.has_finlets:
            for direction in (-1,1):
                for y in (.263,.307,.351):
                    crest([(y,.12,.32),(y+.031,.21,.65-(y-.26)*2)],direction,"accent")
        self.build_tail()

    def build_tail(self):
        style = self.spec.caudal_style
        tip = self.height*self.spec.caudal_height
        if style=="fan_carp":
            self.blade([(.322,-.025,.025,.009),(.395,-.078,.078,.015),
                        (.484,-tip,tip,.018),(.535,-.92*tip,.92*tip,.011),
                        (.55,-.4*tip,.4*tip,.006)],"accent")
            return
        fork = {"notched":.481,"swallow_fork":.424,"crescent_fork":.427}.get(style,.445)
        trim = "accent" if self.name in ("Snapper","LanternFish","Garfish","Butterfish") else "dorsal"
        for sign in (-1,1):
            span = sign*tip
            self.blade([(.334,-.004*sign,.18*span,.008),(.39,-.003*sign,.36*span,.013),
                        (fork,.02*span,.64*span,.012),(.51,.35*span,.96*span,.009),
                        (.55,(.56 if style=="notched" else .865)*span,span,.003)],trim)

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
            for loop in poly.loop_indices:
                uv.data[loop].uv = atlas.get_uv(key)
        for seam in (-.02,.2,.38):
            assert sum(abs(y-seam)<.061 for y,*_ in self.profile) >= 3
        return obj

def build_hero_fish_mesh(spec, atlas, mat):
    hero = UncommonHero(spec)
    return hero.build(atlas, mat), hero.lock


def build_shadow_spear_mesh(
    gspec: ShadowGroupSpec,
    atlas: PaletteAtlas,
    mat: bpy.types.Material,
) -> Tuple[bpy.types.Object, Dict[int, str]]:
    """
    Flattened top-down dark needle-spear silhouette (~112-136 tris) for Garfish,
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

    # 9 rings: sharp spear beak front (t=0.06..0.24) transitioning into sleek cylindrical body
    profile = (
        (0.08, 0.22), (0.18, 0.36), (0.28, 0.72), (0.40, 1.00),
        (0.55, 0.96), (0.70, 0.82), (0.82, 0.62), (0.91, 0.42), (0.985, 0.28),
    )

    rings: List[List[bmesh.types.BMVert]] = []
    for t, wm in profile:
        y = y_nose + t * body_len
        hw = 0.5 * W * wm
        hh = 0.5 * H * (0.40 + 0.60 * wm)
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
        lock_head = "Spine_Head" if r_i < 2 else None
        for q in range(4):
            qn = (q + 1) % 4
            add_tri(ra[q], rb[q], rb[qn], lock=lock_head)
            add_tri(ra[q], rb[qn], ra[qn], lock=lock_head)
    for q in range(4):
        qn = (q + 1) % 4
        add_tri(v_end, rings[-1][qn], rings[-1][q])

    ensure_shell_outward_normals(bm, body_faces)

    # Top-down visible horizontal forked tail silhouette
    tail_root_y = y_body_end - 0.04 * L
    tail_len = y_tail - tail_root_y
    half_span = 0.62 * W
    ped_w = 0.16 * W
    tail_outline = [
        (0.0, -ped_w), (tail_len, -half_span),
        (tail_len * 0.54, 0.0), (tail_len, half_span), (0.0, ped_w),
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

    # Compact sleek pectoral nubs behind beak
    yp = y_nose + 0.36 * body_len
    span = gspec.pectoral_span
    chord = gspec.pectoral_chord
    for side in (1.0, -1.0):
        origin = Vector((side * (0.34 * W), yp, -0.015))
        p_outline = [
            (0.0, -chord * 0.40),
            (span * 0.56, chord * 0.04),
            (span * 1.00, chord * 0.54),
            (span * 0.44, chord * 0.66),
            (0.0, chord * 0.34),
        ]
        add_beveled_planar_fin(
            bm,
            p_outline,
            basis_origin=origin,
            basis_u=Vector((side, 0.0, 0.0)),
            basis_v=Vector((0.0, 1.0, 0.0)),
            basis_n=Vector((0.0, 0.0, 1.0)),
            root_half_thick=0.028,
            tip_half_thick=0.015,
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

    # ---- 1. BCF Swim_Loop (exact frames 1..30 = 1.0s @ 30 FPS) ----
    profile = BCF_SWIM_PROFILES.get(archetype, BCF_SWIM_PROFILES["Fusiform"])
    amps_deg: Dict[str, float] = profile["amps_deg"]  # type: ignore[assignment]
    phases_deg: Dict[str, float] = profile["phases_deg"]  # type: ignore[assignment]
    nuance_map = SPECIES_SWIM_NUANCE.get(species_id or "", {})

    swim_amps = {b: math.radians(amps_deg[b] * nuance_map.get(b, 1.0)) for b in BONE_NAMES}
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

    fprof = FLOP_ARCHETYPE_PROFILES.get(archetype, FLOP_ARCHETYPE_PROFILES["Fusiform"])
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


def render_sheet(pairs, path, close=False, underside=False):
    original = bpy.context.scene
    scene = bpy.data.scenes.new("Neutral daylight")
    bpy.context.window.scene = scene
    width,height = (1536,768) if close else (2048,1024)
    cam = setup_camera(scene,width,height)
    ink = qa_material("Wire",(.004,.009,.019,1))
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

    if close:
        order = ["Garfish","Catfish","LanternFish","Snapper","Butterfish","SunCarp"]
        pairs = sorted((p for p in pairs if p[2].name[5:] in order),key=lambda p:order.index(p[2].name[5:]))
    else:
        for offset in (-5.12,5.12):
            for title,x in zip(("THREE-QUARTER","PROFILE","DORSAL" if not underside else "UNDERSIDE"),(-4.91,-1.43,1.92)):
                label(title,offset+x,4.87,.136)

    for index,(_,_,source) in enumerate(pairs):
        name = source.name.removeprefix("Fish_")
        offset = (-1 if index%2==0 else 1)*width/400
        z = 2.51-2.52*(index//2) if close else 3.83-1.62*(index//2)
        label(name,offset-(3.72 if close else 4.91),z+(.982 if close else .527),.188 if close else .157)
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
        views = [(36,14),(18,9)] if close else [(39,18),(0,0),(0,-90 if underside else 90)]
        for column,(angle,tilt) in enumerate(views):
            display_mesh = mesh
            if close and column==0:
                # Crop only a presentation copy. The adjacent wire panel shows the full fish.
                display_mesh = mesh.copy()
                bm = bmesh.new()
                bm.from_mesh(display_mesh)
                bmesh.ops.bisect_plane(bm,geom=[*bm.verts,*bm.edges,*bm.faces],
                    plane_co=(0,.116*source.dimensions.y,0),plane_no=(0,1,0),clear_outer=True)
                bm.to_mesh(display_mesh)
                bm.free()
            show = bpy.data.objects.new(name,display_mesh)
            scene.collection.objects.link(show)
            rotation = Matrix.Rotation(math.radians(tilt),3,"Y") @ Matrix.Rotation(math.radians(angle),3,"Z")
            show.rotation_euler = rotation.to_euler()
            points = [rotation @ v.co for v in display_mesh.vertices]
            low,high = [Vector([op(p[i] for p in points) for i in range(3)]) for op in (min,max)]
            x = ([-1.9,1.9] if close else [-3.35,0,3.35])[column]
            scale = min((3.56 if close else 3.09)/(high.y-low.y),(2.09 if close else 1.31)/(high.z-low.z))
            show.scale = (scale,)*3
            show.location = Vector((0,offset+x,z-.11))-(low+high)*scale/2
            if close and column==1:
                wire = show.modifiers.new("Quad edges","WIREFRAME")
                wire.use_replace = False
                wire.use_even_offset = True
                wire.thickness = .006/scale
                wire.material_offset = len(mesh.materials)
                mesh.materials.append(ink)
    scene.render.filepath = path
    bpy.ops.render.render(write_still=True)
    bpy.context.window.scene = original
    bpy.data.scenes.remove(scene)


def turntable(pairs):
    scene = bpy.context.scene
    cam = setup_camera(scene,1280,720)
    cam.data.ortho_scale = 13.4
    scene.display.shading.color_type = "VERTEX"
    scene.display.render_aa = "8"
    scene.render.fps = 24
    scene.frame_start,scene.frame_end = 1,96
    scene.render.image_settings.media_type = "VIDEO"
    scene.render.ffmpeg.format = "MPEG4"
    scene.render.ffmpeg.codec = "H264"
    scene.render.filepath = VIDEO_PATH
    for _,rig,obj in pairs:
        obj.hide_render = obj.name not in ("Fish_Catfish","Fish_Garfish")
        if obj.hide_render:
            continue
        rig.location = (0,0,1.46 if obj.name=="Fish_Garfish" else -1.46)
        rig.rotation_mode = "XYZ"
        for frame in range(1,97):
            phase = 2*math.pi*(frame-1)/96
            rig.rotation_euler = (Matrix.Rotation(.26*math.cos(phase),3,"Y") @
                                  Matrix.Rotation(phase,3,"Z")).to_euler()
            rig.keyframe_insert(data_path="rotation_euler",frame=frame)
        for track in rig.animation_data.nla_tracks:
            track.mute = False
            strip = track.strips[0]
            swim = track.name=="Swim_Loop"
            if not swim:
                strip.frame_end = 97
                strip.frame_start = 49
            strip.repeat = 2
            strip.scale = 24/(strip.action_frame_end-strip.action_frame_start)
            assert abs(strip.frame_end-(49 if swim else 97))<.001, (track.name,strip.frame_start,strip.frame_end)
    for frame in (1,13,25,48,49,61,73,96):
        scene.frame_set(frame)
        for _,rig,obj in pairs:
            if not obj.hide_render:
                assert max(b.matrix_basis.to_quaternion().angle for b in rig.pose.bones)>.01
    bpy.ops.render.render(animation=True)
    numbered = VIDEO_PATH[:-4]+"0001-0096.mp4"
    if os.path.isfile(numbered):
        os.replace(numbered,VIDEO_PATH)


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
    parser = argparse.ArgumentParser(description="Generate 10 Uncommon Fish + Shadow_Spear (Blender 5.3)")
    parser.add_argument("--species", nargs="*", help="Optional subset of species IDs to build")
    parser.add_argument("--meter-scale", action="store_true", help="Export at 0.28 m/stud instead of 1.0 BU/stud")
    parser.add_argument("--no-render", action="store_true", help="Skip contact sheet & animation QA renders")
    parser.add_argument("--preview", action="store_true", help="Render sheets only")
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

    hero_col = bpy.data.collections.new("HeroUncommonFish")
    shadow_col = bpy.data.collections.new("ShadowProxies")
    scene.collection.children.link(hero_col)
    scene.collection.children.link(shadow_col)

    atlas = PaletteAtlas()
    register_uncommon_swatches(atlas)
    palette_img = atlas.build_and_save_png(PALETTE_PNG_PATH)
    shared_mat = atlas.build_material(palette_img)
    pixels = palette_img.pixels[:]

    selected_specs = SPECIES_SPECS
    if args.species:
        wanted = set(args.species)
        selected_specs = tuple(s for s in SPECIES_SPECS if s.species_id in wanted)

    manifest: Dict[str, object] = {
        "batch": "Uncommon_Fish_Batch_2",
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
            "eyes": "balanced_matte_with_subtle_catchlight",
            "shading": "flat_shaded_single_palette_closest",
            "vcol_space": "color_srgb_byte_color",
            "body_rings": 18,
            "edge_loops_per_joint": ">=3",
            "reused_common_shadows": ["Shadow_Oval", "Shadow_Slender", "Shadow_Disky", "Shadow_Bottom"],
            "new_shadows_only": ["Shadow_Spear"],
        },
        "bone_hierarchy": list(BONE_NAMES),
        "palette_texture": "textures/uncommon_fish_palette.png",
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
            "fbx_bytes": os.path.getsize(fbx_out),
            "bones": list(BONE_NAMES),
            "rest_pose_identity": verify_pose_identity(arm_obj),
            "actions": actions_info,
            "qa": qa,
        })
        print(
            f"[HERO OK] {spec.species_id:11s} ({spec.archetype:8s}/{spec.shadow_group:7s}) "
            f"tris={qa['triangles']:3d} dims={qa['dimensions_xyz_studs']} "
            f"y={qa['blender_y_bounds']} fbx={os.path.getsize(fbx_out)}B",
            flush=True,
        )

    shadow_pairs: List[Tuple[ShadowGroupSpec, bpy.types.Object, bpy.types.Object]] = []
    for gspec in SHADOW_GROUP_SPECS:
        smesh, slock = build_shadow_spear_mesh(gspec, atlas, shared_mat)
        shadow_col.objects.link(smesh)

        sarm = build_fish_armature(f"FishRig_Shadow_{gspec.group_id}", gspec.length, shadow_col)
        apply_all_transforms([sarm, smesh])
        bind_spine_weights(smesh, sarm, gspec.length, slock)

        sactions = create_rotation_only_actions(sarm, gspec.archetype, None)
        sqa = verify_mesh_hygiene(smesh, SHADOW_TRI_HARD_CAP)

        sfbx = os.path.join(SHADOW_FBX_DIR, f"Shadow_{gspec.group_id}.fbx")
        export_rigged_fbx(sarm, smesh, sfbx, global_scale)
        sqa.update(validate_skin(smesh,slock,atlas,pixels))

        shadow_pairs.append((gspec, sarm, smesh))
        manifest["shadow_proxies"].append({  # type: ignore[union-attr]
            "id": f"Shadow_{gspec.group_id}",
            "group": gspec.group_id,
            "target_length_studs": gspec.length,
            "fbx": f"fbx/shadow/Shadow_{gspec.group_id}.fbx",
            "fbx_bytes": os.path.getsize(sfbx),
            "bones": list(BONE_NAMES),
            "rest_pose_identity": verify_pose_identity(sarm),
            "actions": sactions,
            "qa": sqa,
        })
        print(
            f"[SHAD OK] Shadow_{gspec.group_id:7s} "
            f"tris={sqa['triangles']:3d} dims={sqa['dimensions_xyz_studs']} "
            f"y={sqa['blender_y_bounds']} fbx={os.path.getsize(sfbx)}B",
            flush=True,
        )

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
        print("Round-trip passed",item["id"],flush=True)

    outputs = [BLEND_OUT_PATH,PALETTE_PNG_PATH]
    if not args.no_render and hero_pairs:
        render_sheet(pairs,CONTACT_SHEET_PATH)
        render_sheet(hero_pairs,CLOSE_PATH,close=True)
        render_sheet(pairs,UNDER_PATH,underside=True)
        outputs.extend([CONTACT_SHEET_PATH,CLOSE_PATH,UNDER_PATH])
        if not args.preview:
            turntable(pairs)
            outputs.append(VIDEO_PATH)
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
