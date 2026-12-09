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
  - renders/uncommon_fish_animation_qa.png

Usage:
  py .agents/skills/blender-lpm-skill/scripts/bl.py --script assets/blender/uncommon_fish/generate_uncommon_fish.py
  blender --background --python assets/blender/uncommon_fish/generate_uncommon_fish.py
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

PALETTE_PNG_PATH = os.path.join(TEX_DIR, "uncommon_fish_palette.png")
BLEND_OUT_PATH = os.path.join(SCRIPT_DIR, "uncommon_fish_batch.blend")
MANIFEST_OUT_PATH = os.path.join(SCRIPT_DIR, "uncommon_fish_manifest.json")
CONTACT_SHEET_PATH = os.path.join(RENDERS_DIR, "uncommon_fish_contact_sheet.png")
ANIM_QA_PATH = os.path.join(RENDERS_DIR, "uncommon_fish_animation_qa.png")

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

# 14 longitudinal rings along the body (t in [0.04, 0.985]) ensuring >= 3 evenly spaced
# transverse edge loops straddle every spine joint seam.
BODY_RING_TS: Tuple[float, ...] = (
    0.04, 0.10, 0.17, 0.25, 0.34,
    0.44, 0.51, 0.58,
    0.65, 0.72, 0.79, 0.86,
    0.92, 0.985,
)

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
        length=3.40,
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
        length=3.80,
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
        length=3.90,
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
        length=2.90,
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
        length=4.70,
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
    ShadowGroupSpec("Spear", "Spear", 4.65, 0.84, 0.36, 0.18, "deep_fork", 0.22, 0.18),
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

        bsdf.inputs["Roughness"].default_value = 0.58
        if "Specular IOR Level" in bsdf.inputs:
            bsdf.inputs["Specular IOR Level"].default_value = 0.32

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


def add_segmented_medial_fin(
    bm: bmesh.types.BMesh,
    stations: Sequence[Tuple[float, float, float]],
    root_half_thick: float,
    tip_half_thick: float,
    swatch_key: str,
    face_swatches: Dict[bmesh.types.BMFace, str],
    face_bone_lock: Dict[bmesh.types.BMFace, Optional[str]],
    tip_swatch_key: Optional[str] = None,
) -> List[bmesh.types.BMFace]:
    """
    Watertight, beveled, longitudinally segmented medial fin (dorsal or anal)
    from ordered `(y, z_root, z_tip)` stations. Every longitudinal station bends
    in 100% sync with the continuous body spine weight field underneath.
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
        _add_tri(r_pos[i], r_pos[i + 1], t_pos[i + 1], swatch_key)
        _add_tri(r_pos[i], t_pos[i + 1], t_pos[i], swatch_key)
        _add_tri(r_neg[i], t_neg[i + 1], r_neg[i + 1], swatch_key)
        _add_tri(r_neg[i], t_neg[i], t_neg[i + 1], swatch_key)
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


def add_garfish_beak(
    bm: bmesh.types.BMesh,
    y_tip: float,
    y_root: float,
    z_center: float,
    root_half_w: float,
    root_half_h: float,
    dorsal_sw: str,
    belly_sw: str,
    tip_sw: str,
    face_swatches: Dict[bmesh.types.BMFace, str],
    face_bone_lock: Dict[bmesh.types.BMFace, Optional[str]],
) -> List[bmesh.types.BMFace]:
    """
    Watertight, 6-sided tapered solid needle-beak embedded cleanly into the Garfish snout
    and locked 1.0 to Spine_Head so it never warps or bends during Swim_Loop or Flop_Loop.
    """
    y_mid = y_tip + 0.55 * (y_root - y_tip)
    y_front = y_tip + 0.14 * (y_root - y_tip)

    def _hex_ring(y: float, hw: float, hh: float) -> List[bmesh.types.BMVert]:
        return [
            bm.verts.new(Vector((0.0, y, z_center + hh))),
            bm.verts.new(Vector((hw, y, z_center + hh * 0.30))),
            bm.verts.new(Vector((hw * 0.88, y, z_center - hh * 0.48))),
            bm.verts.new(Vector((0.0, y, z_center - hh * 0.88))),
            bm.verts.new(Vector((-hw * 0.88, y, z_center - hh * 0.48))),
            bm.verts.new(Vector((-hw, y, z_center + hh * 0.30))),
        ]

    r_front = _hex_ring(y_front, root_half_w * 0.24, root_half_h * 0.24)
    r_mid = _hex_ring(y_mid, root_half_w * 0.62, root_half_h * 0.58)
    r_root = _hex_ring(y_root, root_half_w, root_half_h)

    v_tip = bm.verts.new(Vector((0.0, y_tip, z_center)))
    v_back = bm.verts.new(Vector((0.0, y_root + 0.04, z_center)))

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
        sw_band = dorsal_sw if k in (0, 5) else (belly_sw if k in (2, 3) else dorsal_sw)
        add_tri(v_tip, r_front[k], r_front[kn], tip_sw)
        add_tri(r_front[k], r_mid[k], r_mid[kn], sw_band)
        add_tri(r_front[k], r_mid[kn], r_front[kn], sw_band)
        add_tri(r_mid[k], r_root[k], r_root[kn], sw_band)
        add_tri(r_mid[k], r_root[kn], r_mid[kn], sw_band)
        add_tri(v_back, r_root[kn], r_root[k], sw_band)

    ensure_shell_outward_normals(bm, faces)
    return faces


def add_photophore_gem(
    bm: bmesh.types.BMesh,
    center: Vector,
    out_normal: Vector,
    radius: float,
    swatch_key: str,
    face_swatches: Dict[bmesh.types.BMFace, str],
    face_bone_lock: Dict[bmesh.types.BMFace, Optional[str]],
    bone_lock: Optional[str] = None,
) -> List[bmesh.types.BMFace]:
    """Tiny watertight low-poly bioluminescent bead sunk cleanly into the flank."""
    n_vec = out_normal.normalized()
    ref = Vector((0.0, 0.0, 1.0)) if abs(n_vec.z) < 0.9 else Vector((0.0, -1.0, 0.0))
    tu = ref.cross(n_vec).normalized()
    tv = n_vec.cross(tu).normalized()

    ring = [
        bm.verts.new(center + tu * radius),
        bm.verts.new(center + tv * radius),
        bm.verts.new(center - tu * radius),
        bm.verts.new(center - tv * radius),
    ]
    v_out = bm.verts.new(center + n_vec * (radius * 0.70))
    v_in = bm.verts.new(center - n_vec * (radius * 0.65))

    faces: List[bmesh.types.BMFace] = []
    for k in range(4):
        kn = (k + 1) % 4
        for tri in ((v_out, ring[k], ring[kn]), (v_in, ring[kn], ring[k])):
            try:
                f = bm.faces.new(tri)
                f.smooth = False
                face_swatches[f] = swatch_key
                face_bone_lock[f] = bone_lock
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
) -> List[Vector]:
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
    accent2 = f"{sid}:accent2" if spec.hex_secondary_accent else accent

    if quad_idx in (3, 4):
        return belly

    if spec.pattern == "mackerel_tiger":
        # Wavy crisp dark navy tiger bars across the upper dorsal saddle
        if band_idx in (3, 5, 7, 9, 11) and quad_idx in (0, 7, 1, 6):
            return accent
        return dorsal if quad_idx in (0, 7) else flank

    if spec.pattern == "trout_rainbow":
        # Classic rosy rainbow lateral band + subtle dark forest speckles along back
        if quad_idx in (0, 7):
            return accent2 if band_idx in (3, 6, 9) else dorsal
        if quad_idx in (1, 6) and 2 <= band_idx <= 10:
            return accent
        return flank

    if spec.pattern == "mullet_sheen":
        # Clean coastal silver-slate with golden operculum glint
        if band_idx == 2 and quad_idx in (2, 5):
            return accent
        return dorsal if quad_idx in (0, 7) else flank

    if spec.pattern == "bass_blotch":
        # Bold largemouth lateral blotched stripe across mid-flank
        if quad_idx in (0, 7):
            return dorsal
        if quad_idx in (1, 6) and band_idx in (3, 4, 6, 7, 9, 10):
            return accent
        return flank

    if spec.pattern == "snapper_rim":
        # Warm crimson dorsal + coral flank + subtle gold gill-cheek flash
        if quad_idx in (0, 7):
            return dorsal
        if band_idx == 2 and quad_idx in (2, 5):
            return accent
        return flank

    if spec.pattern == "butter_glint":
        # Silvery oval flank with warm butter-gold dorsal shoulder sheen
        if quad_idx in (0, 7) and band_idx in (3, 4, 5, 6):
            return accent
        return dorsal if quad_idx in (0, 7) else flank

    if spec.pattern == "suncarp_crest":
        # Sunlit golden koi saddle patches + warm dorsal glow
        if quad_idx in (0, 7) and band_idx in (2, 3, 7, 8):
            return accent
        if quad_idx in (0, 7):
            return dorsal
        if band_idx in (4, 5) and quad_idx in (1, 6):
            return dorsal
        return flank

    if spec.pattern == "catfish_mottle":
        # Slate benthic back with warm sandy lateral glint
        if quad_idx in (0, 7):
            return dorsal
        if band_idx in (4, 8) and quad_idx in (1, 6):
            return dorsal
        return flank

    if spec.pattern == "garfish_band":
        # Sleek turquoise-teal top with bright aqua-mint mid-lateral flash
        if quad_idx in (0, 7):
            return dorsal
        if quad_idx in (1, 6) and 2 <= band_idx <= 11:
            return accent
        return flank

    if spec.pattern == "lantern_glow":
        # Deep sapphire-indigo upper body + glowing gold caudal light-organ patch near peduncle
        if band_idx in (10, 11) and quad_idx in (0, 7):
            return accent2
        if quad_idx in (0, 7):
            return dorsal
        return flank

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

    # For Garfish, reserve front `beak_len_frac * L` for the solid head-locked needle beak
    beak_len = spec.beak_len_frac * L
    y_torso_start = y_nose + beak_len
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
        coords = _make_octa_ring_coords(y, hw, z_top, z_bot, spec.flat_belly, spec.keel_sharp)
        rings.append([bm.verts.new(c) for c in coords])

    _, hw0, zt0, zb0 = body_at(0.04)
    z_nose = 0.5 * (zt0 + zb0) + spec.nose_droop * H
    v_nose = bm.verts.new(Vector((0.0, y_torso_start - spec.lower_jaw_jut * L, z_nose)))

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
        sw = dorsal_sw if q in (0, 7) else (belly_sw if q in (3, 4) else flank_sw)
        add_body_tri(v_ped_end, last_ring[qn], last_ring[q], sw, lock=None)

    ensure_shell_outward_normals(bm, body_faces)

    # Optional Garfish elongated solid tapered beak (locked 1.0 to Spine_Head)
    if beak_len > 0.0:
        add_garfish_beak(
            bm,
            y_tip=y_nose,
            y_root=y_torso_start + 0.06 * torso_len,
            z_center=z_nose,
            root_half_w=hw0 * 0.85,
            root_half_h=0.42 * (zt0 - zb0),
            dorsal_sw=dorsal_sw,
            belly_sw=belly_sw,
            tip_sw=acc2_sw,
            face_swatches=face_swatches,
            face_bone_lock=face_bone_lock,
        )

    # Optional Bass subtle protruding lower jaw chin lip (locked 1.0 to Spine_Head)
    if spec.lower_jaw_jut > 0.0:
        y_jaw_front = y_torso_start - spec.lower_jaw_jut * L * 1.15
        y_jaw_back = y_torso_start + 0.08 * torso_len
        jaw_origin = Vector((0.0, y_jaw_back, zb0 + 0.18 * (zt0 - zb0)))
        jaw_len = y_jaw_back - y_jaw_front
        jaw_outline = [
            (0.0, -hw0 * 0.65),
            (jaw_len * 0.88, -hw0 * 0.42),
            (jaw_len, 0.0),
            (jaw_len * 0.88, hw0 * 0.42),
            (0.0, hw0 * 0.65),
        ]
        add_beveled_planar_fin(
            bm,
            jaw_outline,
            basis_origin=jaw_origin,
            basis_u=Vector((0.0, -1.0, 0.08)).normalized(),
            basis_v=Vector((1.0, 0.0, 0.0)),
            basis_n=Vector((0.0, 0.08, 1.0)).normalized(),
            root_half_thick=0.055 * H,
            tip_half_thick=0.028 * H,
            swatch_key=belly_sw,
            bone_lock="Spine_Head",
            face_swatches=face_swatches,
            face_bone_lock=face_bone_lock,
        )

    # 2. Beveled Caudal (Tail) Fin
    tail_root_y = y_body_end - 0.04 * L
    tail_len = y_tail - tail_root_y
    ch = 0.5 * H * spec.caudal_height
    _, _, zt_c, zb_c = body_at(0.95)
    ped_half_h = max(0.06 * H, 0.42 * (zt_c - zb_c))
    tail_origin = Vector((0.0, tail_root_y, 0.5 * (zt_c + zb_c)))

    if spec.caudal_style == "crescent_fork":
        caudal_outline = [
            (0.0, -ped_half_h),
            (tail_len * 0.42, -ch * 0.66),
            (tail_len * 0.98, -ch * 1.06),
            (tail_len * 1.00, -ch * 0.84),
            (tail_len * 0.48, 0.0),
            (tail_len * 1.00, ch * 0.84),
            (tail_len * 0.98, ch * 1.06),
            (tail_len * 0.42, ch * 0.66),
            (0.0, ped_half_h),
        ]
    elif spec.caudal_style == "swallow_fork":
        caudal_outline = [
            (0.0, -ped_half_h),
            (tail_len * 0.46, -ch * 0.56),
            (tail_len * 1.00, -ch * 1.04),
            (tail_len * 0.92, -ch * 0.72),
            (tail_len * 0.44, 0.0),
            (tail_len * 0.92, ch * 0.72),
            (tail_len * 1.00, ch * 1.04),
            (tail_len * 0.46, ch * 0.56),
            (0.0, ped_half_h),
        ]
    elif spec.caudal_style == "deep_fork":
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
    else:  # "notched" / "soft_fork"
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

    # 3. Sculpted Segmented Dorsal Fin(s) (100% spine-synced)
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
            dorsal_station(0.42, 0.96 * dh),
            dorsal_station(0.51, 0.88 * dh),
            dorsal_station(0.60, 0.58 * dh),
            dorsal_station(0.66, 0.14 * dh),
        ]
        add_segmented_medial_fin(
            bm, stations, fin_root_t, fin_tip_t, fin_sw, face_swatches, face_bone_lock,
        )
    elif spec.dorsal_style == "two_spaced":
        # Mullet signature: two clearly spaced dorsal sails
        d1_st = [
            dorsal_station(0.32, 0.06 * dh),
            dorsal_station(0.38, 0.96 * dh),
            dorsal_station(0.44, 0.68 * dh),
            dorsal_station(0.48, 0.12 * dh),
        ]
        d2_st = [
            dorsal_station(0.60, 0.06 * dh),
            dorsal_station(0.66, 0.88 * dh),
            dorsal_station(0.73, 0.62 * dh),
            dorsal_station(0.78, 0.12 * dh),
        ]
        add_segmented_medial_fin(
            bm, d1_st, fin_root_t, fin_tip_t, dorsal_sw, face_swatches, face_bone_lock,
        )
        add_segmented_medial_fin(
            bm, d2_st, fin_root_t, fin_tip_t, fin_sw, face_swatches, face_bone_lock,
        )
    elif spec.dorsal_style == "split_spiny":
        # Bass signature: spiny front dorsal + taller soft rear dorsal
        front_st = [
            dorsal_station(0.28, 0.06 * dh),
            dorsal_station(0.35, 0.96 * dh),
            dorsal_station(0.43, 0.84 * dh),
            dorsal_station(0.51, 0.24 * dh),
        ]
        rear_st = [
            dorsal_station(0.56, 0.10 * dh),
            dorsal_station(0.64, 0.98 * dh),
            dorsal_station(0.73, 0.82 * dh),
            dorsal_station(0.80, 0.16 * dh),
        ]
        add_segmented_medial_fin(
            bm, front_st, fin_root_t, fin_tip_t, dorsal_sw, face_swatches, face_bone_lock,
        )
        add_segmented_medial_fin(
            bm, rear_st, fin_root_t, fin_tip_t, fin_sw, face_swatches, face_bone_lock,
        )
    elif spec.dorsal_style == "reef_crest":
        # Snapper: continuous crested reef dorsal with golden-rimmed edge
        stations = [
            dorsal_station(0.26, 0.10 * dh),
            dorsal_station(0.36, 1.04 * dh),
            dorsal_station(0.48, 0.92 * dh),
            dorsal_station(0.60, 0.86 * dh),
            dorsal_station(0.72, 0.78 * dh),
            dorsal_station(0.81, 0.18 * dh),
        ]
        add_segmented_medial_fin(
            bm, stations, fin_root_t, fin_tip_t, fin_sw, face_swatches, face_bone_lock,
            tip_swatch_key=acc_sw,
        )
    elif spec.dorsal_style == "butter_cont":
        # Butterfish: smooth sweeping low-crested oval ribbon fin
        stations = [
            dorsal_station(0.30, 0.10 * dh),
            dorsal_station(0.38, 1.02 * dh),
            dorsal_station(0.50, 0.74 * dh),
            dorsal_station(0.64, 0.60 * dh),
            dorsal_station(0.78, 0.44 * dh),
            dorsal_station(0.86, 0.12 * dh),
        ]
        add_segmented_medial_fin(
            bm, stations, fin_root_t, fin_tip_t, fin_sw, face_swatches, face_bone_lock,
            tip_swatch_key=acc_sw,
        )
    elif spec.dorsal_style == "long_scallop":
        # SunCarp: majestic sunlit scalloped koi dorsal ridge
        stations = [
            dorsal_station(0.30, 0.10 * dh),
            dorsal_station(0.39, 1.06 * dh),
            dorsal_station(0.50, 0.90 * dh),
            dorsal_station(0.61, 0.86 * dh),
            dorsal_station(0.72, 0.74 * dh),
            dorsal_station(0.82, 0.20 * dh),
        ]
        add_segmented_medial_fin(
            bm, stations, fin_root_t, fin_tip_t, fin_sw, face_swatches, face_bone_lock,
            tip_swatch_key=acc_sw,
        )
    elif spec.dorsal_style == "catfish_spine":
        # Catfish: stout swept forward dorsal spine sail
        stations = [
            dorsal_station(0.28, 0.08 * dh),
            dorsal_station(0.34, 1.04 * dh),
            dorsal_station(0.42, 0.78 * dh),
            dorsal_station(0.49, 0.14 * dh),
        ]
        add_segmented_medial_fin(
            bm, stations, fin_root_t * 1.15, fin_tip_t, dorsal_sw, face_swatches, face_bone_lock,
        )
    elif spec.dorsal_style == "rear_spear":
        # Garfish signature: dorsal fin set far back near the caudal peduncle
        stations = [
            dorsal_station(0.68, 0.08 * dh),
            dorsal_station(0.74, 1.02 * dh),
            dorsal_station(0.82, 0.72 * dh),
            dorsal_station(0.90, 0.18 * dh),
        ]
        add_segmented_medial_fin(
            bm, stations, fin_root_t, fin_tip_t, fin_sw, face_swatches, face_bone_lock,
        )

    # Signature rear adipose fin nub (Trout, Catfish, LanternFish)
    if spec.has_adipose:
        ad_h = dh * 0.42
        ad_st = [
            dorsal_station(0.74, 0.08 * ad_h),
            dorsal_station(0.80, ad_h),
            dorsal_station(0.86, 0.22 * ad_h),
        ]
        add_segmented_medial_fin(
            bm, ad_st, max(0.018, 0.036 * W), max(0.010, 0.018 * W),
            acc_sw if spec.species_id == "LanternFish" else fin_sw,
            face_swatches, face_bone_lock,
        )

    # 4. Segmented Anal Fin
    def ventral_station(t_pos: float, extra_drop: float) -> Tuple[float, float, float]:
        y_p, _, _, zb_p = body_at(t_pos)
        zr = zb_p + 0.07 * H
        return (y_p, zr, min(zr - 0.04 * H, zb_p + 0.03 * H - extra_drop))

    if spec.anal_style == "small":
        ah = H * 0.28
        anal_st = [
            ventral_station(0.65, 0.08 * ah),
            ventral_station(0.73, 0.96 * ah),
            ventral_station(0.82, 0.18 * ah),
        ]
    elif spec.anal_style == "long_low":
        ah = H * 0.28
        anal_st = [
            ventral_station(0.56, 0.08 * ah),
            ventral_station(0.66, 0.96 * ah),
            ventral_station(0.76, 0.82 * ah),
            ventral_station(0.86, 0.16 * ah),
        ]
    elif spec.anal_style == "butter_cont":
        ah = H * 0.28
        anal_st = [
            ventral_station(0.38, 0.10 * ah),
            ventral_station(0.46, 1.00 * ah),
            ventral_station(0.60, 0.72 * ah),
            ventral_station(0.74, 0.54 * ah),
            ventral_station(0.86, 0.14 * ah),
        ]
    elif spec.anal_style == "rear_spear":
        # Garfish opposing rear-set anal fin directly beneath dorsal
        ah = H * 0.64
        anal_st = [
            ventral_station(0.67, 0.08 * ah),
            ventral_station(0.74, 1.02 * ah),
            ventral_station(0.82, 0.70 * ah),
            ventral_station(0.90, 0.18 * ah),
        ]
    else:  # "rounded"
        ah = H * 0.34
        anal_st = [
            ventral_station(0.58, 0.08 * ah),
            ventral_station(0.66, 1.00 * ah),
            ventral_station(0.76, 0.86 * ah),
            ventral_station(0.84, 0.18 * ah),
        ]

    add_segmented_medial_fin(
        bm, anal_st, max(0.020, 0.042 * W), max(0.010, 0.018 * W), fin_sw,
        face_swatches, face_bone_lock,
    )

    # Optional Mackerel signature dorsal & anal finlets ahead of peduncle
    if spec.has_finlets:
        fl_h = H * 0.16
        for t_fl in (0.71, 0.78, 0.85):
            fl_st = [
                dorsal_station(t_fl - 0.022, 0.06 * fl_h),
                dorsal_station(t_fl + 0.005, fl_h),
                dorsal_station(t_fl + 0.026, 0.18 * fl_h),
            ]
            add_segmented_medial_fin(
                bm, fl_st, 0.016, 0.009, dorsal_sw, face_swatches, face_bone_lock,
            )
        for t_fl in (0.76, 0.84):
            fl_st = [
                ventral_station(t_fl - 0.022, 0.06 * fl_h),
                ventral_station(t_fl + 0.005, fl_h),
                ventral_station(t_fl + 0.026, 0.18 * fl_h),
            ]
            add_segmented_medial_fin(
                bm, fl_st, 0.016, 0.009, fin_sw, face_swatches, face_bone_lock,
            )

    # 5. Paired Pectoral Fins
    t_pec = 0.22 if spec.archetype == "Spear" else 0.27
    yp, hwp, ztp, zbp = body_at(t_pec)
    z_pec = zbp + (0.24 if spec.archetype == "Benthic" else 0.30) * (ztp - zbp)
    p_len = L * spec.pectoral_size

    for side in (1.0, -1.0):
        origin = Vector((side * (hwp * 0.88), yp, z_pec))
        if spec.pectoral_style == "catfish_spine":
            bu = Vector((side * 0.86, 0.48, -0.16)).normalized()
            bv = Vector((0.0, 0.32, 0.95)).normalized()
            bn = bu.cross(bv).normalized()
            bv = bn.cross(bu).normalized()
            chord = p_len * 0.46
            p_outline = [
                (-0.06 * p_len, -chord * 0.32),
                (p_len * 0.50, -chord * 0.46),
                (p_len * 1.02, -chord * 0.10),
                (p_len * 0.64, chord * 0.44),
                (-0.06 * p_len, chord * 0.30),
            ]
        elif spec.pectoral_style == "pointed_long":
            bu = Vector((side * 0.66, 0.72, -0.20)).normalized()
            bv = Vector((0.0, 0.25, 0.97)).normalized()
            bn = bu.cross(bv).normalized()
            bv = bn.cross(bu).normalized()
            chord = p_len * 0.38
            p_outline = [
                (-0.06 * p_len, -chord * 0.30),
                (p_len * 0.34, -chord * 0.44),
                (p_len * 0.68, -chord * 0.40),
                (p_len * 1.04, -chord * 0.05),
                (p_len * 0.64, chord * 0.40),
                (p_len * 0.30, chord * 0.38),
                (-0.06 * p_len, chord * 0.32),
            ]
        elif spec.pectoral_style == "fan_med":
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
        else:  # "sleek"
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

    # 6. Paired Pelvic Fins (skipped cleanly when pelvic_size == 0.0, e.g. Butterfish)
    if spec.pelvic_size > 0.0:
        t_pel = 0.52 if spec.archetype == "Spear" else 0.44
        yv, hwv, _, zbv = body_at(t_pel)
        v_len = L * spec.pelvic_size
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
                max(0.015, 0.028 * W), max(0.009, 0.014 * W), fin_sw, None,
                face_swatches, face_bone_lock,
            )

    # 7. Balanced Glossy Stylized Eyes with Crisp Off-White Catchlights (Spine_Head = 1.0)
    te, w_frac, z_frac = spec.eye_pos
    ye, hwe, zte, zbe = body_at(te)
    z_mid_e = 0.5 * (zte + zbe)
    z_half_e = 0.5 * (zte - zbe)
    z_eye = z_mid_e + z_half_e * z_frac
    eye_r = max(0.056, H * spec.eye_radius)

    if spec.eye_iris_style == "gold_ring":
        iris_sw = "eye:gold"
    elif spec.eye_iris_style == "cream_ring":
        iris_sw = "eye:cream"
    elif spec.eye_iris_style == "cyan_ring":
        iris_sw = "eye:cyan"
    else:
        iris_sw = "eye:pupil"

    for side in (1.0, -1.0):
        eye_center = Vector((side * hwe * w_frac, ye, z_eye))
        if spec.archetype == "Benthic":
            out_n = Vector((side * 0.78, -0.34, 0.52)).normalized()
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

    # 8. Head-Locked Barbels (SunCarp: 4 koi barbels; Catfish: 6 tapered whiskers)
    if spec.barbel_style == "carp_4":
        yb_m, hwb, _, zbb = body_at(0.06)
        for side in (1.0, -1.0):
            # Main downward pair
            base1 = Vector((side * hwb * 0.56, yb_m - 0.015 * L, zbb + 0.14 * H))
            tip1 = Vector((side * (hwb * 0.96 + 0.075 * L), yb_m + 0.03 * L, zbb - 0.14 * H))
            add_tapered_barbel(bm, base1, tip1, 0.036, 0.014, acc_sw, face_swatches, face_bone_lock)
            # Shorter front pair
            base2 = Vector((side * hwb * 0.36, yb_m - 0.035 * L, zbb + 0.16 * H))
            tip2 = Vector((side * (hwb * 0.72 + 0.045 * L), yb_m - 0.055 * L, zbb - 0.05 * H))
            add_tapered_barbel(bm, base2, tip2, 0.028, 0.012, acc_sw, face_swatches, face_bone_lock)
    elif spec.barbel_style == "catfish_6":
        yb_m, hwb, ztb, zbb = body_at(0.06)
        for side in (1.0, -1.0):
            # Pair 1: Long sweeping maxillary whiskers
            b_long = Vector((side * hwb * 0.76, yb_m - 0.01 * L, zbb + 0.24 * H))
            t_long = Vector((side * (hwb * 1.48 + 0.13 * L), yb_m + 0.08 * L, zbb - 0.06 * H))
            add_tapered_barbel(bm, b_long, t_long, 0.044, 0.014, acc_sw, face_swatches, face_bone_lock)
            # Pair 2: Forward-angled upper whisker pair
            b_up = Vector((side * hwb * 0.44, yb_m - 0.03 * L, zbb + 0.42 * H))
            t_up = Vector((side * (hwb * 0.96 + 0.07 * L), yb_m - 0.10 * L, zbb + 0.28 * H))
            add_tapered_barbel(bm, b_up, t_up, 0.032, 0.012, acc_sw, face_swatches, face_bone_lock)
            # Pair 3: Short lower chin sensory barbels
            b_chin = Vector((side * hwb * 0.34, yb_m + 0.01 * L, zbb + 0.08 * H))
            t_chin = Vector((side * (hwb * 0.66 + 0.04 * L), yb_m - 0.03 * L, zbb - 0.14 * H))
            add_tapered_barbel(bm, b_chin, t_chin, 0.028, 0.011, acc_sw, face_swatches, face_bone_lock)

    # 9. LanternFish Raised Low-Poly Bioluminescent Photophore Beads + Caudal Light Lure
    if spec.has_photophores:
        for t_ph in (0.30, 0.45, 0.60, 0.74):
            y_ph, hw_ph, zt_ph, zb_ph = body_at(t_ph)
            z_ph = zb_ph + 0.26 * (zt_ph - zb_ph)
            for side in (1.0, -1.0):
                c_ph = Vector((side * hw_ph * 0.88, y_ph, z_ph))
                n_ph = Vector((side * 0.92, 0.0, -0.34)).normalized()
                add_photophore_gem(
                    bm, c_ph, n_ph, radius=0.042, swatch_key=acc_sw,
                    face_swatches=face_swatches, face_bone_lock=face_bone_lock, bone_lock=None,
                )
        # Warm golden caudal light-organ bead on dorsal peduncle
        y_lu, _, zt_lu, _ = body_at(0.89)
        add_photophore_gem(
            bm, Vector((0.0, y_lu, zt_lu + 0.012)), Vector((0.0, 0.0, 1.0)), radius=0.055,
            swatch_key=acc2_sw, face_swatches=face_swatches, face_bone_lock=face_bone_lock, bone_lock=None,
        )

    # 10. UV Mapping + Collect Face Colors for `.color_srgb` + Bone Locks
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
# Lightweight Shadow Proxy Builder — ONLY Shadow_Spear (for Garfish)
# ---------------------------------------------------------------------------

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
        (0.0, -ped_w), (tail_len * 0.96, -half_span),
        (tail_len * 0.54, 0.0), (tail_len * 0.96, half_span), (0.0, ped_w),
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
    rot_side = Euler((0.0, 0.0, math.radians(90.0)), "XYZ")
    rot_top = Euler((math.radians(90.0), math.radians(-90.0), 0.0), "XYZ")

    for idx, (spec, _, mesh_obj) in enumerate(hero_pairs):
        col = idx % 5
        sub_row = idx // 5
        x = (col - 2.0) * col_spacing

        # Rows 0-1: 3/4 Beauty views
        z_3q = (3.0 - sub_row) * row_spacing
        place_clone(mesh_obj, Vector((x, 0.0, z_3q)), rot_3q)
        _add_label(sheet_scene, f"{spec.species_id} 3/4", Vector((x, -1.8, z_3q - 1.55)), 0.36, label_mat)

        # Rows 2-3: Side profile views
        z_side = (1.0 - sub_row) * row_spacing
        place_clone(mesh_obj, Vector((x, 0.0, z_side)), rot_side)
        _add_label(sheet_scene, f"{spec.species_id} ({spec.size_class}/{spec.shadow_group})", Vector((x, -1.8, z_side - 1.55)), 0.32, label_mat)

        # Rows 4-5: Top-down views
        z_top = (-1.0 - sub_row) * row_spacing
        place_clone(mesh_obj, Vector((x, 0.0, z_top)), rot_top)
        _add_label(sheet_scene, f"{spec.species_id} Top", Vector((x, -1.8, z_top - 1.45)), 0.34, label_mat)

    # Row 6: Shadow_Spear (3 views: Top-Down, Side, 3/4) so the sole new proxy is easy to inspect
    if shadow_pairs:
        gspec, _, smesh = shadow_pairs[0]
        z_shad = -3.05 * row_spacing
        place_clone(smesh, Vector((-6.5, 0.0, z_shad)), rot_top)
        _add_label(sheet_scene, f"Shadow_{gspec.group_id} (Top — NEW)", Vector((-6.5, -1.8, z_shad - 1.35)), 0.38, label_mat)
        place_clone(smesh, Vector((0.0, 0.0, z_shad)), rot_side)
        _add_label(sheet_scene, f"Shadow_{gspec.group_id} (Side)", Vector((0.0, -1.8, z_shad - 1.35)), 0.38, label_mat)
        place_clone(smesh, Vector((6.5, 0.0, z_shad)), rot_3q)
        _add_label(sheet_scene, f"Shadow_{gspec.group_id} (3/4)", Vector((6.5, -1.8, z_shad - 1.35)), 0.38, label_mat)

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


def render_animation_qa_strip(fbx_paths: Sequence[Tuple[str, str]], out_path: str) -> None:
    """
    Re-import two hero FBXs (e.g., Catfish & Garfish) to verify both whiskered benthic
    and needle-beak spear kinematics across Swim_Loop and Flop_Loop:
      - Row 1 (Top-Down): `Catfish` Swim_Loop [1, 6, 11, 16, 21, 26]
      - Row 2 (3/4 View): `Catfish` Flop_Loop [1, 5, 9, 13, 17, 21]
      - Row 3 (Top-Down): `Garfish` Swim_Loop [1, 6, 11, 16, 21, 26]
      - Row 4 (3/4 View): `Garfish` Flop_Loop [1, 5, 9, 13, 17, 21]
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

    row_zs = (6.0, 2.0, -2.2, -6.2)
    temp_objs_all: List[bpy.types.Object] = []
    temp_acts_all: List[bpy.types.Action] = []

    for pair_idx, (sp_label, fbx_path) in enumerate(fbx_paths[:2]):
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
            _bake_snapshot(f, Vector((x, 0.0, z_swim)), rot_top, f"{sp_label} Swim f{f}")

        _assign_act(flop_act)
        for i, f in enumerate(flop_frames):
            x = (i - 2.5) * col_step
            _bake_snapshot(f, Vector((x, 0.0, z_flop)), rot_3q, f"{sp_label} Flop f{f}")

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
    return parser.parse_args(argv)


def main() -> None:
    args = parse_args()
    global_scale = 0.28 if args.meter_scale else 1.0

    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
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
            "eyes": "balanced_glossy_with_subtle_catchlight",
            "shading": "flat_shaded_single_palette_closest",
            "vcol_space": "color_srgb_byte_color",
            "body_rings": len(BODY_RING_TS),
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
        rt_qa = verify_fbx_roundtrip(fbx_out)

        hero_pairs.append((spec, arm_obj, mesh_obj))
        manifest["hero_fish"].append({  # type: ignore[union-attr]
            "id": spec.species_id,
            "archetype": spec.archetype,
            "shadow_group": spec.shadow_group,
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
        qa_targets: List[Tuple[str, str]] = []
        for target_id in ("Catfish", "Garfish"):
            if any(s.species_id == target_id for s, _, _ in hero_pairs):
                qa_targets.append((target_id, os.path.join(HERO_FBX_DIR, f"Fish_{target_id}.fbx")))
        if not qa_targets:
            first_id = hero_pairs[0][0].species_id
            qa_targets.append((first_id, os.path.join(HERO_FBX_DIR, f"Fish_{first_id}.fbx")))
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
