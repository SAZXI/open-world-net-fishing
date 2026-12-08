"""
Common Fish (10 Species) + 4 Silhouette-Group Shadow Proxies — Headless Blender 5.3 Batch Generator

Target Environment:
  - Blender 5.3.1 (Z-up, 1 Blender unit = 1 Roblox stud by default)
  - Right-handed axis contract:
      Blender +Y (Nose)   -> Roblox -Z (Forward / CFrame.lookAt)
      Blender -Y (Tail)   -> Roblox +Z (Tail offset)
      Blender +Z (Dorsal) -> Roblox +Y (World Up)
      Blender +X (Right)  -> Roblox +X (Right, det = +1, zero mirroring)

Outputs (all under assets/blender/common_fish/, strictly outside Obsidian):
  - textures/common_fish_palette.png
  - fbx/hero/Fish_<Id>.fbx             (10 species, rigged + Swim_Loop & Flop_Loop)
  - fbx/shadow/Shadow_<Group>.fbx      (4 silhouette-group proxies, rigged)
  - common_fish_batch.blend            (master inspection scene)
  - common_fish_manifest.json          (automated QA metrics & rig/action verification)
  - renders/common_fish_contact_sheet.png

Usage:
  blender --background --python assets/blender/common_fish/generate_common_fish.py
  blender --background --python assets/blender/common_fish/generate_common_fish.py -- --species Sardine Perch
  blender --background --python assets/blender/common_fish/generate_common_fish.py -- --meter-scale
"""

from __future__ import annotations

import argparse
import json
import math
import os
import shutil
import sys
import tempfile
from dataclasses import dataclass, field
from typing import Dict, List, Optional, Sequence, Tuple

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
FLOP_FRAMES = 24  # 0.8s exact 24-frame caught flop cycle (frames 1..24, zero duplicate frame 25)

# Biomechanically grounded BCF (subcarangiform / carangiform) Swim_Loop profiles per archetype:
# Cumulative local phase lags near 0 -> -60 -> -125 -> -190 deg produce a phasor-verified
# monotonic world-space traveling wave with ~54 deg caudal fin feathering lag behind the peduncle.
BCF_SWIM_PROFILES: Dict[str, Dict[str, object]] = {
    "Oval": {
        "style": "subcarangiform_cruiser",
        "amps_deg":   {"Spine_Head": 4.0, "Spine_Mid": 10.0, "Spine_Tail": 18.0, "Tail_Fin": 27.0},
        "phases_deg": {"Spine_Head": 0.0, "Spine_Mid": -60.0, "Spine_Tail": -125.0, "Tail_Fin": -190.0},
    },
    "Slender": {
        "style": "subcarangiform_flexible",
        "amps_deg":   {"Spine_Head": 4.5, "Spine_Mid": 11.5, "Spine_Tail": 20.0, "Tail_Fin": 29.0},
        "phases_deg": {"Spine_Head": 0.0, "Spine_Mid": -62.0, "Spine_Tail": -128.0, "Tail_Fin": -194.0},
    },
    "Disky": {
        "style": "carangiform_stiff_torso",
        "amps_deg":   {"Spine_Head": 3.2, "Spine_Mid":  8.0, "Spine_Tail": 16.5, "Tail_Fin": 26.0},
        "phases_deg": {"Spine_Head": 0.0, "Spine_Mid": -58.0, "Spine_Tail": -122.0, "Tail_Fin": -188.0},
    },
    "Bottom": {
        "style": "subcarangiform_benthic",
        "amps_deg":   {"Spine_Head": 3.0, "Spine_Mid":  9.5, "Spine_Tail": 18.5, "Tail_Fin": 27.5},
        "phases_deg": {"Spine_Head": 0.0, "Spine_Mid": -60.0, "Spine_Tail": -125.0, "Tail_Fin": -190.0},
    },
}

SPECIES_SWIM_NUANCE: Dict[str, float] = {
    "Herring": 0.96,
    "Carp": 0.94,
    "Anchovy": 1.04,
}


# ---------------------------------------------------------------------------
# Species & Archetype Data Definitions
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
    keel_sharp: float     # 0..1 sharpens dorsal/ventral crests (disky/keel fish)
    nose_droop: float     # vertical offset of nose tip (-down, +up)
    overhang_snout: float # subtle overhanging nose ridge (Anchovy)
    # Body profile multipliers across 7 interior rings (t = 0.08..0.92 of body):
    # Each entry: (t, height_mult, width_mult, z_shift_mult)
    profile: Tuple[Tuple[float, float, float, float], ...]
    # Fins
    dorsal_style: str     # "single" | "split_spiny" | "long_ridge" | "rounded_cont" | "twin_goby"
    dorsal_height: float  # relative to max_height
    has_adipose: bool
    pectoral_style: str   # "sleek" | "pointed_long" | "fan_med" | "broad_splay"
    pectoral_size: float  # relative to length
    pelvic_size: float    # relative to length
    anal_style: str       # "small" | "long_low" | "rounded"
    caudal_style: str     # "deep_fork" | "soft_fork" | "notched" | "paddle"
    caudal_height: float  # relative to max_height
    # Details
    eye_radius: float     # relative to max_height
    eye_pos: Tuple[float, float, float]  # (t_body, width_frac, z_frac_of_dorsal)
    eye_ring_gold: bool
    has_barbels: bool
    # Pattern & Palette (Dorsal, Flank, Belly, Fin, Accent)
    pattern: str          # "clean" | "lateral_stripe" | "vertical_bars" | "ear_spot" | "gill_flap" | "pebble_saddles" | "scale_ridge"
    hex_dorsal: str
    hex_flank: str
    hex_belly: str
    hex_fin: str
    hex_accent: str
    # Swim animation tuning
    swim_body_mult: float
    swim_tail_mult: float


SPECIES_SPECS: Tuple[SpeciesSpec, ...] = (
    # ---------------- Group 1: Oval Swimmers ----------------
    SpeciesSpec(
        species_id="Sardine",
        group="Oval",
        size_class="S",
        length=2.60,
        body_frac=0.77,
        max_height=0.62,
        max_width=0.34,
        dorsal_bias=0.50,
        flat_belly=0.10,
        keel_sharp=0.25,
        nose_droop=0.01,
        overhang_snout=0.0,
        profile=(
            (0.08, 0.42, 0.48, 0.01),
            (0.22, 0.78, 0.82, 0.00),
            (0.40, 1.00, 1.00, 0.00),
            (0.58, 0.92, 0.88, 0.00),
            (0.75, 0.64, 0.60, 0.01),
            (0.89, 0.34, 0.34, 0.01),
            (0.98, 0.22, 0.22, 0.00),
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
        eye_pos=(0.14, 0.90, 0.12),
        eye_ring_gold=False,
        has_barbels=False,
        pattern="clean",
        hex_dorsal="#3B6285",
        hex_flank="#B8CBD9",
        hex_belly="#EEF4F8",
        hex_fin="#8EA7B8",
        hex_accent="#233A52",
        swim_body_mult=1.00,
        swim_tail_mult=1.05,
    ),
    SpeciesSpec(
        species_id="Herring",
        group="Oval",
        size_class="M",
        length=3.50,
        body_frac=0.78,
        max_height=0.92,
        max_width=0.44,
        dorsal_bias=0.44,
        flat_belly=0.05,
        keel_sharp=0.45,
        nose_droop=0.02,
        overhang_snout=0.0,
        profile=(
            (0.08, 0.40, 0.46, 0.02),
            (0.22, 0.80, 0.80, -0.02),
            (0.40, 1.00, 1.00, -0.04),
            (0.58, 0.94, 0.88, -0.03),
            (0.76, 0.64, 0.58, 0.00),
            (0.90, 0.33, 0.32, 0.01),
            (0.98, 0.21, 0.21, 0.00),
        ),
        dorsal_style="single",
        dorsal_height=0.44,
        has_adipose=False,
        pectoral_style="sleek",
        pectoral_size=0.18,
        pelvic_size=0.11,
        anal_style="long_low",
        caudal_style="deep_fork",
        caudal_height=1.12,
        eye_radius=0.135,
        eye_pos=(0.13, 0.90, 0.14),
        eye_ring_gold=True,
        has_barbels=False,
        pattern="clean",
        hex_dorsal="#2E667A",
        hex_flank="#C7D8E2",
        hex_belly="#F2F7FA",
        hex_fin="#7F9FB0",
        hex_accent="#E0B85C",
        swim_body_mult=0.95,
        swim_tail_mult=1.00,
    ),
    # ---------------- Group 2: Slender Darters ----------------
    SpeciesSpec(
        species_id="Minnow",
        group="Slender",
        size_class="S",
        length=2.20,
        body_frac=0.78,
        max_height=0.44,
        max_width=0.30,
        dorsal_bias=0.52,
        flat_belly=0.14,
        keel_sharp=0.05,
        nose_droop=-0.01,
        overhang_snout=0.0,
        profile=(
            (0.08, 0.48, 0.54, 0.00),
            (0.22, 0.84, 0.88, 0.01),
            (0.40, 1.00, 1.00, 0.01),
            (0.58, 0.88, 0.86, 0.00),
            (0.75, 0.60, 0.58, 0.00),
            (0.89, 0.36, 0.36, 0.00),
            (0.98, 0.26, 0.25, 0.00),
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
        eye_radius=0.175,
        eye_pos=(0.14, 0.92, 0.14),
        eye_ring_gold=False,
        has_barbels=False,
        pattern="lateral_stripe",
        hex_dorsal="#5E7348",
        hex_flank="#B8C29E",
        hex_belly="#EAEAD8",
        hex_fin="#9CA686",
        hex_accent="#3A4032",
        swim_body_mult=1.15,
        swim_tail_mult=1.20,
    ),
    SpeciesSpec(
        species_id="Anchovy",
        group="Slender",
        size_class="S",
        length=2.45,
        body_frac=0.77,
        max_height=0.40,
        max_width=0.25,
        dorsal_bias=0.55,
        flat_belly=0.08,
        keel_sharp=0.20,
        nose_droop=0.04,
        overhang_snout=0.045,
        profile=(
            (0.08, 0.44, 0.46, 0.03),
            (0.22, 0.82, 0.82, 0.01),
            (0.40, 1.00, 1.00, 0.00),
            (0.58, 0.90, 0.86, 0.00),
            (0.76, 0.60, 0.56, 0.01),
            (0.90, 0.32, 0.30, 0.01),
            (0.98, 0.22, 0.20, 0.00),
        ),
        dorsal_style="single",
        dorsal_height=0.56,
        has_adipose=False,
        pectoral_style="sleek",
        pectoral_size=0.19,
        pelvic_size=0.10,
        anal_style="long_low",
        caudal_style="deep_fork",
        caudal_height=1.32,
        eye_radius=0.17,
        eye_pos=(0.12, 0.92, 0.16),
        eye_ring_gold=False,
        has_barbels=False,
        pattern="lateral_stripe",
        hex_dorsal="#354C6E",
        hex_flank="#CBD7E3",
        hex_belly="#EDF2F7",
        hex_fin="#8E9EB3",
        hex_accent="#9ABFE0",
        swim_body_mult=1.18,
        swim_tail_mult=1.25,
    ),
    SpeciesSpec(
        species_id="Smelt",
        group="Slender",
        size_class="S",
        length=2.85,
        body_frac=0.79,
        max_height=0.46,
        max_width=0.29,
        dorsal_bias=0.52,
        flat_belly=0.12,
        keel_sharp=0.15,
        nose_droop=0.00,
        overhang_snout=0.0,
        profile=(
            (0.08, 0.36, 0.42, 0.01),
            (0.22, 0.76, 0.80, 0.00),
            (0.40, 1.00, 1.00, 0.00),
            (0.58, 0.92, 0.88, 0.00),
            (0.76, 0.62, 0.58, 0.00),
            (0.90, 0.34, 0.32, 0.00),
            (0.98, 0.22, 0.22, 0.00),
        ),
        dorsal_style="single",
        dorsal_height=0.56,
        has_adipose=True,
        pectoral_style="sleek",
        pectoral_size=0.17,
        pelvic_size=0.11,
        anal_style="long_low",
        caudal_style="deep_fork",
        caudal_height=1.22,
        eye_radius=0.16,
        eye_pos=(0.13, 0.90, 0.14),
        eye_ring_gold=False,
        has_barbels=False,
        pattern="lateral_stripe",
        hex_dorsal="#4E8C88",
        hex_flank="#C8E0DF",
        hex_belly="#F0F8F8",
        hex_fin="#A4C7C9",
        hex_accent="#74B5B0",
        swim_body_mult=1.12,
        swim_tail_mult=1.18,
    ),
    # ---------------- Group 3: Deeper / Arched / Disky ----------------
    SpeciesSpec(
        species_id="Perch",
        group="Disky",
        size_class="M",
        length=3.60,
        body_frac=0.79,
        max_height=1.12,
        max_width=0.58,
        dorsal_bias=0.60,
        flat_belly=0.22,
        keel_sharp=0.25,
        nose_droop=-0.04,
        overhang_snout=0.0,
        profile=(
            (0.08, 0.42, 0.50, -0.05),
            (0.22, 0.82, 0.84, 0.02),
            (0.38, 1.00, 1.00, 0.06),
            (0.56, 0.92, 0.90, 0.04),
            (0.74, 0.66, 0.62, 0.01),
            (0.89, 0.36, 0.34, 0.00),
            (0.98, 0.26, 0.24, 0.00),
        ),
        dorsal_style="split_spiny",
        dorsal_height=0.40,
        has_adipose=False,
        pectoral_style="fan_med",
        pectoral_size=0.19,
        pelvic_size=0.14,
        anal_style="rounded",
        caudal_style="notched",
        caudal_height=0.88,
        eye_radius=0.12,
        eye_pos=(0.13, 0.88, 0.10),
        eye_ring_gold=True,
        has_barbels=False,
        pattern="vertical_bars",
        hex_dorsal="#4F6B36",
        hex_flank="#D9B64E",
        hex_belly="#F2E5B6",
        hex_fin="#DF6D3B",
        hex_accent="#324422",
        swim_body_mult=0.88,
        swim_tail_mult=1.00,
    ),
    SpeciesSpec(
        species_id="Carp",
        group="Disky",
        size_class="M",
        length=4.20,
        body_frac=0.79,
        max_height=1.34,
        max_width=0.82,
        dorsal_bias=0.56,
        flat_belly=0.28,
        keel_sharp=0.15,
        nose_droop=-0.08,
        overhang_snout=0.0,
        profile=(
            (0.08, 0.46, 0.56, -0.08),
            (0.22, 0.84, 0.88, -0.01),
            (0.39, 1.00, 1.00, 0.04),
            (0.57, 0.94, 0.92, 0.02),
            (0.75, 0.68, 0.66, 0.00),
            (0.89, 0.38, 0.38, 0.00),
            (0.98, 0.28, 0.28, 0.00),
        ),
        dorsal_style="long_ridge",
        dorsal_height=0.32,
        has_adipose=False,
        pectoral_style="fan_med",
        pectoral_size=0.20,
        pelvic_size=0.14,
        anal_style="rounded",
        caudal_style="soft_fork",
        caudal_height=0.92,
        eye_radius=0.105,
        eye_pos=(0.12, 0.86, 0.08),
        eye_ring_gold=True,
        has_barbels=True,
        pattern="scale_ridge",
        hex_dorsal="#7C5332",
        hex_flank="#C88D48",
        hex_belly="#ECD3A2",
        hex_fin="#B35834",
        hex_accent="#54361F",
        swim_body_mult=0.82,
        swim_tail_mult=0.95,
    ),
    SpeciesSpec(
        species_id="Sunfish",
        group="Disky",
        size_class="S",
        length=2.60,
        body_frac=0.77,
        max_height=1.24,
        max_width=0.46,
        dorsal_bias=0.52,
        flat_belly=0.08,
        keel_sharp=0.48,
        nose_droop=-0.02,
        overhang_snout=0.0,
        profile=(
            (0.08, 0.46, 0.48, -0.02),
            (0.22, 0.88, 0.84, 0.01),
            (0.42, 1.00, 1.00, 0.02),
            (0.60, 0.94, 0.88, 0.01),
            (0.77, 0.64, 0.56, 0.00),
            (0.90, 0.32, 0.30, 0.00),
            (0.98, 0.22, 0.22, 0.00),
        ),
        dorsal_style="rounded_cont",
        dorsal_height=0.28,
        has_adipose=False,
        pectoral_style="fan_med",
        pectoral_size=0.22,
        pelvic_size=0.15,
        anal_style="rounded",
        caudal_style="notched",
        caudal_height=0.78,
        eye_radius=0.115,
        eye_pos=(0.15, 0.86, 0.10),
        eye_ring_gold=True,
        has_barbels=False,
        pattern="ear_spot",
        hex_dorsal="#4B7F6E",
        hex_flank="#E6A83E",
        hex_belly="#F7CE5B",
        hex_fin="#D97C36",
        hex_accent="#E85B2E",
        swim_body_mult=0.76,
        swim_tail_mult=0.98,
    ),
    SpeciesSpec(
        species_id="Bluegill",
        group="Disky",
        size_class="S",
        length=2.70,
        body_frac=0.77,
        max_height=1.32,
        max_width=0.42,
        dorsal_bias=0.54,
        flat_belly=0.05,
        keel_sharp=0.56,
        nose_droop=-0.02,
        overhang_snout=0.0,
        profile=(
            (0.08, 0.44, 0.46, -0.02),
            (0.23, 0.90, 0.82, 0.02),
            (0.43, 1.00, 1.00, 0.03),
            (0.62, 0.90, 0.84, 0.01),
            (0.78, 0.58, 0.52, 0.00),
            (0.90, 0.30, 0.28, 0.00),
            (0.98, 0.20, 0.20, 0.00),
        ),
        dorsal_style="rounded_cont",
        dorsal_height=0.30,
        has_adipose=False,
        pectoral_style="pointed_long",
        pectoral_size=0.28,
        pelvic_size=0.16,
        anal_style="rounded",
        caudal_style="notched",
        caudal_height=0.76,
        eye_radius=0.098,
        eye_pos=(0.13, 0.86, 0.14),
        eye_ring_gold=True,
        has_barbels=False,
        pattern="gill_flap",
        hex_dorsal="#356480",
        hex_flank="#6298B5",
        hex_belly="#F0BA58",
        hex_fin="#5286A6",
        hex_accent="#1E3566",
        swim_body_mult=0.75,
        swim_tail_mult=0.98,
    ),
    # ---------------- Group 4: Bottom / Broad-Pectoral ----------------
    SpeciesSpec(
        species_id="Goby",
        group="Bottom",
        size_class="S",
        length=2.70,
        body_frac=0.78,
        max_height=0.58,
        max_width=0.66,
        dorsal_bias=0.68,
        flat_belly=0.88,
        keel_sharp=0.00,
        nose_droop=-0.06,
        overhang_snout=0.0,
        profile=(
            (0.08, 0.56, 0.72, -0.05),
            (0.20, 0.96, 1.00, 0.02),
            (0.36, 1.00, 0.94, 0.03),
            (0.54, 0.86, 0.76, 0.01),
            (0.72, 0.64, 0.52, 0.00),
            (0.88, 0.42, 0.34, 0.00),
            (0.98, 0.32, 0.26, 0.00),
        ),
        dorsal_style="twin_goby",
        dorsal_height=0.56,
        has_adipose=False,
        pectoral_style="broad_splay",
        pectoral_size=0.31,
        pelvic_size=0.14,
        anal_style="rounded",
        caudal_style="paddle",
        caudal_height=0.98,
        eye_radius=0.185,
        eye_pos=(0.14, 0.74, 0.48),
        eye_ring_gold=True,
        has_barbels=False,
        pattern="pebble_saddles",
        hex_dorsal="#7E684C",
        hex_flank="#B89D76",
        hex_belly="#E5D7BC",
        hex_fin="#9E7F5A",
        hex_accent="#54422E",
        swim_body_mult=0.85,
        swim_tail_mult=1.10,
    ),
)


@dataclass(frozen=True)
class ShadowGroupSpec:
    group_id: str         # "Oval" | "Slender" | "Disky" | "Bottom"
    length: float
    body_frac: float
    max_width: float
    thickness: float
    caudal_style: str     # "fork" | "notch" | "paddle"
    pectoral_flare: float # 0.0 for sleek, >0 for Bottom splayed pectorals
    swim_body_mult: float
    swim_tail_mult: float


SHADOW_SPECS: Tuple[ShadowGroupSpec, ...] = (
    ShadowGroupSpec("Oval",    3.0, 0.77, 0.72, 0.24, "fork",   0.00, 1.00, 1.05),
    ShadowGroupSpec("Slender", 2.8, 0.78, 0.44, 0.20, "fork",   0.00, 1.15, 1.20),
    ShadowGroupSpec("Disky",   3.2, 0.78, 0.96, 0.26, "notch",  0.00, 0.80, 0.98),
    ShadowGroupSpec("Bottom",  2.8, 0.78, 0.82, 0.22, "paddle", 0.42, 0.85, 1.10),
)


# ---------------------------------------------------------------------------
# Color, Palette Texture & Material Helpers (Blender 5.3 Safe)
# ---------------------------------------------------------------------------

def hex_to_srgb_rgba(hex_str: str, alpha: float = 1.0) -> Tuple[float, float, float, float]:
    s = hex_str.strip().lstrip("#")
    return (
        int(s[0:2], 16) / 255.0,
        int(s[2:4], 16) / 255.0,
        int(s[4:6], 16) / 255.0,
        alpha,
    )


def srgb_to_linear_channel(c: float) -> float:
    return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4


def hex_to_linear_rgba(hex_str: str, alpha: float = 1.0) -> Tuple[float, float, float, float]:
    r, g, b, a = hex_to_srgb_rgba(hex_str, alpha)
    return (
        srgb_to_linear_channel(r),
        srgb_to_linear_channel(g),
        srgb_to_linear_channel(b),
        a,
    )


class PaletteAtlas:
    """
    Shared 512x256 swatch atlas (16 cols x 8 rows of 32x32 px tiles).
    Every swatch returns both:
      - inset UV coordinate (u, v) at tile center (zero mipmap color bleed)
      - linear RGBA tuple for vertex color attribute `Col`
    """

    def __init__(self) -> None:
        self.tile_colors: Dict[Tuple[int, int], str] = {}
        self.key_to_tile: Dict[str, Tuple[int, int]] = {}
        self._build_layout()

    def _register(self, key: str, col: int, row: int, hex_color: str) -> None:
        assert 0 <= col < ATLAS_COLS and 0 <= row < ATLAS_ROWS
        self.tile_colors[(col, row)] = hex_color
        self.key_to_tile[key] = (col, row)

    def _build_layout(self) -> None:
        # 2 species per row across rows 0..4 (8 cols per species block: 5 used + 3 spare)
        for idx, spec in enumerate(SPECIES_SPECS):
            row = idx // 2
            col0 = (idx % 2) * 8
            self._register(f"{spec.species_id}:dorsal", col0 + 0, row, spec.hex_dorsal)
            self._register(f"{spec.species_id}:flank",  col0 + 1, row, spec.hex_flank)
            self._register(f"{spec.species_id}:belly",  col0 + 2, row, spec.hex_belly)
            self._register(f"{spec.species_id}:fin",    col0 + 3, row, spec.hex_fin)
            self._register(f"{spec.species_id}:accent", col0 + 4, row, spec.hex_accent)

        # Shared utility tiles on row 5
        self._register("shared:eye_pupil",  0, 5, "#151A24")
        self._register("shared:eye_sclera", 1, 5, "#F2F5F8")
        self._register("shared:eye_gold",   2, 5, "#E6BE5A")
        self._register("shared:shadow",     3, 5, "#112233")

    def get_uv(self, key: str) -> Vec2:
        col, row = self.key_to_tile[key]
        u = (col + 0.5) / ATLAS_COLS
        v = (row + 0.5) / ATLAS_ROWS
        return (u, v)

    def get_linear_rgba(self, key: str) -> Tuple[float, float, float, float]:
        tile = self.key_to_tile[key]
        return hex_to_linear_rgba(self.tile_colors[tile], 1.0)

    def write_png_and_material(self, png_path: str) -> bpy.types.Material:
        os.makedirs(os.path.dirname(png_path), exist_ok=True)
        img_name = "TEX_CommonFishPalette"
        old = bpy.data.images.get(img_name)
        if old is not None:
            bpy.data.images.remove(old)

        img = bpy.data.images.new(name=img_name, width=ATLAS_W, height=ATLAS_H, alpha=True)
        img.colorspace_settings.name = "sRGB"

        # Fill background neutral slate
        bg = hex_to_srgb_rgba("#2B3440", 1.0)
        pixels = list(bg) * (ATLAS_W * ATLAS_H)

        for (col, row), hex_color in self.tile_colors.items():
            rgba = hex_to_srgb_rgba(hex_color, 1.0)
            x0 = col * TILE_PX
            y0 = row * TILE_PX
            for py in range(y0, y0 + TILE_PX):
                row_base = py * ATLAS_W
                for px in range(x0, x0 + TILE_PX):
                    base = (row_base + px) * 4
                    pixels[base] = rgba[0]
                    pixels[base + 1] = rgba[1]
                    pixels[base + 2] = rgba[2]
                    pixels[base + 3] = rgba[3]

        img.pixels.foreach_set(pixels)
        img.filepath_raw = png_path
        img.file_format = "PNG"
        img.save()
        # Reload from saved file so FBX COPY/embed_textures resolves clean disk path
        img.filepath = png_path
        img.reload()

        mat_name = "MAT_CommonFishPalette"
        mat = bpy.data.materials.get(mat_name)
        if mat is None:
            mat = bpy.data.materials.new(name=mat_name)
        if mat.node_tree is None:
            mat.use_nodes = True

        nt = mat.node_tree
        nt.nodes.clear()
        tex_node = nt.nodes.new("ShaderNodeTexImage")
        tex_node.image = img
        tex_node.interpolation = "Closest"
        tex_node.location = (-340, 120)

        bsdf = nt.nodes.new("ShaderNodeBsdfPrincipled")
        bsdf.location = (0, 120)
        bsdf.inputs["Roughness"].default_value = 0.72
        if "Specular IOR Level" in bsdf.inputs:
            bsdf.inputs["Specular IOR Level"].default_value = 0.22

        out = nt.nodes.new("ShaderNodeOutputMaterial")
        out.location = (300, 120)

        nt.links.new(tex_node.outputs["Color"], bsdf.inputs["Base Color"])
        nt.links.new(bsdf.outputs["BSDF"], out.inputs["Surface"])

        mat.roughness = 0.72
        return mat


# ---------------------------------------------------------------------------
# Manifold BMesh Geometry Helpers
# ---------------------------------------------------------------------------

def ensure_shell_outward_normals(bm: bmesh.types.BMesh, faces: Sequence[bmesh.types.BMFace]) -> float:
    """
    Recalculate normals on a closed manifold shell and guarantee positive signed volume
    (outward-facing winding). Returns final signed volume.
    """
    valid = [f for f in faces if f.is_valid]
    if not valid:
        return 0.0
    bmesh.ops.recalc_face_normals(bm, faces=valid)

    def signed_vol() -> float:
        ref = valid[0].verts[0].co
        v6 = 0.0
        for f in valid:
            vs = f.verts
            if len(vs) < 3:
                continue
            v0 = vs[0].co - ref
            for k in range(1, len(vs) - 1):
                v1 = vs[k].co - ref
                v2 = vs[k + 1].co - ref
                v6 += v0.dot(v1.cross(v2))
        return v6 / 6.0

    vol = signed_vol()
    if vol < 0.0:
        bmesh.ops.reverse_faces(bm, faces=valid)
        vol = -vol
    return vol


def add_solid_planar_fin(
    bm: bmesh.types.BMesh,
    poly_2d: Sequence[Vec2],
    basis_origin: Vector,
    axis_u: Vector,
    axis_v: Vector,
    axis_n: Vector,
    half_thick_root: float,
    half_thick_tip: float,
    root_v_min: float,
    tip_v_max: float,
    swatch_key: str,
    face_swatches: Dict[bmesh.types.BMFace, str],
    face_bone_lock: Dict[bmesh.types.BMFace, Optional[str]],
    bone_lock: Optional[str] = None,
) -> List[bmesh.types.BMFace]:
    """
    Build a strictly closed, watertight, all-triangle solid low-poly fin from ANY simple
    (including concave forked!) 2D polygon in (u, v) coordinates, extruded cleanly along
    +/- axis_n with linear taper from half_thick_root to half_thick_tip.
    """
    # Ensure CCW in (u, v)
    pts = [(float(u), float(v)) for u, v in poly_2d]
    area2 = 0.0
    n = len(pts)
    for i in range(n):
        x0, y0 = pts[i]
        x1, y1 = pts[(i + 1) % n]
        area2 += x0 * y1 - x1 * y0
    if area2 < 0.0:
        pts.reverse()

    span_v = max(1e-5, abs(tip_v_max - root_v_min))

    pos_verts: List[bmesh.types.BMVert] = []
    neg_verts: List[bmesh.types.BMVert] = []
    for u, v in pts:
        t_v = max(0.0, min(1.0, abs(v - root_v_min) / span_v))
        ht = half_thick_root * (1.0 - t_v) + half_thick_tip * t_v
        ht = max(0.008, ht)
        center = basis_origin + axis_u * u + axis_v * v
        pos_verts.append(bm.verts.new(center + axis_n * ht))
        neg_verts.append(bm.verts.new(center - axis_n * ht))

    pts_3d = [Vector((u, v, 0.0)) for u, v in pts]
    tri_indices = tessellate_polygon([pts_3d])
    faces: List[bmesh.types.BMFace] = []

    def add_tri(v0: bmesh.types.BMVert, v1: bmesh.types.BMVert, v2: bmesh.types.BMVert) -> None:
        try:
            f = bm.faces.new((v0, v1, v2))
            f.smooth = False
            face_swatches[f] = swatch_key
            face_bone_lock[f] = bone_lock
            faces.append(f)
        except ValueError:
            pass

    # Positive (+n) and negative (-n) faces
    for i0, i1, i2 in tri_indices:
        u0, v0 = pts[i0]
        u1, v1 = pts[i1]
        u2, v2 = pts[i2]
        cross = (u1 - u0) * (v2 - v0) - (v1 - v0) * (u2 - u0)
        if abs(cross) < 1e-8:
            continue
        if cross > 0.0:
            add_tri(pos_verts[i0], pos_verts[i1], pos_verts[i2])
            add_tri(neg_verts[i0], neg_verts[i2], neg_verts[i1])
        else:
            add_tri(pos_verts[i0], pos_verts[i2], pos_verts[i1])
            add_tri(neg_verts[i0], neg_verts[i1], neg_verts[i2])

    # Perimeter rim quads -> 2 tris each
    for i in range(n):
        j = (i + 1) % n
        add_tri(pos_verts[i], neg_verts[i], neg_verts[j])
        add_tri(pos_verts[i], neg_verts[j], pos_verts[j])

    ensure_shell_outward_normals(bm, faces)
    return faces


def add_eye_dome(
    bm: bmesh.types.BMesh,
    center: Vector,
    out_normal: Vector,
    radius: float,
    iris_swatch: str,
    pupil_swatch: str,
    face_swatches: Dict[bmesh.types.BMFace, str],
    face_bone_lock: Dict[bmesh.types.BMFace, Optional[str]],
    segments: int = 6,
) -> List[bmesh.types.BMFace]:
    """
    Closed watertight low-poly stylized eye dome: embedded back ring, iris rim, raised pupil cap.
    ~24 tris per eye, guaranteed manifold & outward normals.
    """
    n_vec = out_normal.normalized()
    ref = Vector((0.0, 0.0, 1.0)) if abs(n_vec.z) < 0.9 else Vector((0.0, 1.0, 0.0))
    tan_u = n_vec.cross(ref).normalized()
    tan_v = n_vec.cross(tan_u).normalized()

    r_back = radius * 0.98
    r_iris = radius * 0.96
    r_pupil = radius * 0.56
    d_back = -radius * 0.40
    d_iris = radius * 0.24
    d_pupil = radius * 0.42

    ring_back: List[bmesh.types.BMVert] = []
    ring_iris: List[bmesh.types.BMVert] = []
    ring_pupil: List[bmesh.types.BMVert] = []
    for k in range(segments):
        ang = (2.0 * math.pi * k) / segments
        ca, sa = math.cos(ang), math.sin(ang)
        rad_dir = tan_u * ca + tan_v * sa
        ring_back.append(bm.verts.new(center + n_vec * d_back + rad_dir * r_back))
        ring_iris.append(bm.verts.new(center + n_vec * d_iris + rad_dir * r_iris))
        ring_pupil.append(bm.verts.new(center + n_vec * d_pupil + rad_dir * r_pupil))

    v_back_c = bm.verts.new(center + n_vec * (d_back - radius * 0.15))
    v_front_c = bm.verts.new(center + n_vec * (d_pupil + radius * 0.10))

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

    for k in range(segments):
        kn = (k + 1) % segments
        # Back cap
        add_tri(v_back_c, ring_back[kn], ring_back[k], iris_swatch)
        # Side wall back -> iris
        add_tri(ring_back[k], ring_back[kn], ring_iris[kn], iris_swatch)
        add_tri(ring_back[k], ring_iris[kn], ring_iris[k], iris_swatch)
        # Iris bevel -> pupil
        add_tri(ring_iris[k], ring_iris[kn], ring_pupil[kn], iris_swatch)
        add_tri(ring_iris[k], ring_pupil[kn], ring_pupil[k], iris_swatch)
        # Pupil front cap
        add_tri(v_front_c, ring_pupil[k], ring_pupil[kn], pupil_swatch)

    ensure_shell_outward_normals(bm, faces)
    return faces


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
    """Closed 4-sided stylized Carp barbel whisker (~12 tris)."""
    axis = (tip - base).normalized()
    ref = Vector((0.0, 0.0, 1.0)) if abs(axis.z) < 0.9 else Vector((1.0, 0.0, 0.0))
    u = axis.cross(ref).normalized()
    v = axis.cross(u).normalized()

    b_ring: List[bmesh.types.BMVert] = []
    t_ring: List[bmesh.types.BMVert] = []
    for k in range(4):
        ang = (math.pi * 0.5) * k + math.pi * 0.25
        d = u * math.cos(ang) + v * math.sin(ang)
        b_ring.append(bm.verts.new(base + d * r_base))
        t_ring.append(bm.verts.new(tip + d * r_tip))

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

    for k in range(4):
        kn = (k + 1) % 4
        add_tri(b_ring[k], b_ring[kn], t_ring[kn])
        add_tri(b_ring[k], t_ring[kn], t_ring[k])
    add_tri(b_ring[0], b_ring[2], b_ring[1])
    add_tri(b_ring[0], b_ring[3], b_ring[2])
    add_tri(t_ring[0], t_ring[1], t_ring[2])
    add_tri(t_ring[0], t_ring[2], t_ring[3])

    ensure_shell_outward_normals(bm, faces)
    return faces


# ---------------------------------------------------------------------------
# Hero Fish Parametric Mesh Builder
# ---------------------------------------------------------------------------

def _body_y_bounds(length: float, body_frac: float) -> Tuple[float, float, float]:
    """
    Place total fish length L symmetrically around center-of-mass offset so origin (0,0,0)
    sits cleanly near mid-body/head junction:
      y_nose      = +0.44 * L
      y_tail_tip  = -0.56 * L
      y_peduncle  = y_nose - body_frac * L
    """
    y_nose = 0.44 * length
    y_tail_tip = -0.56 * length
    y_peduncle = y_nose - body_frac * length
    return y_nose, y_peduncle, y_tail_tip


def _interp_profile(spec: SpeciesSpec, t: float) -> Tuple[float, float, float]:
    """Interpolate (height_mult, width_mult, z_shift_mult) at body fraction t in [0, 1]."""
    pts = spec.profile
    if t <= pts[0][0]:
        return pts[0][1], pts[0][2], pts[0][3]
    if t >= pts[-1][0]:
        return pts[-1][1], pts[-1][2], pts[-1][3]
    for i in range(len(pts) - 1):
        t0, h0, w0, z0 = pts[i]
        t1, h1, w1, z1 = pts[i + 1]
        if t0 <= t <= t1:
            u = (t - t0) / max(1e-6, t1 - t0)
            return (
                h0 + (h1 - h0) * u,
                w0 + (w1 - w0) * u,
                z0 + (z1 - z0) * u,
            )
    return pts[-1][1], pts[-1][2], pts[-1][3]


def _make_octa_ring_coords(
    y: float,
    half_w: float,
    z_top: float,
    z_bot: float,
    flat_belly: float,
    keel_sharp: float,
) -> List[Vec3]:
    """
    8-vertex stylized cross-section ring (CW looking from +Y -> -Y, ordered around spine):
      0: top crest       (0, y, z_top)
      1: upper right     (+w_up, y, z_up)
      2: mid right       (+half_w, y, z_mid)
      3: lower right     (+w_lo, y, z_lo)
      4: bottom keel     (0, y, z_bot)
      5: lower left      (-w_lo, y, z_lo)
      6: mid left        (-half_w, y, z_mid)
      7: upper left      (-w_up, y, z_up)
    """
    z_mid = 0.5 * (z_top + z_bot)
    h_up = max(0.01, z_top - z_mid)
    h_lo = max(0.01, z_mid - z_bot)

    shoulder_w = half_w * (0.72 - 0.16 * keel_sharp)
    shoulder_z = z_mid + h_up * (0.64 - 0.12 * keel_sharp)

    belly_w = half_w * (0.70 + 0.22 * flat_belly - 0.16 * keel_sharp)
    belly_z = z_mid - h_lo * (0.66 + 0.28 * flat_belly - 0.10 * keel_sharp)

    return [
        (0.0,        y, z_top),
        (shoulder_w, y, shoulder_z),
        (half_w,     y, z_mid),
        (belly_w,    y, belly_z),
        (0.0,        y, z_bot),
        (-belly_w,   y, belly_z),
        (-half_w,    y, z_mid),
        (-shoulder_w, y, shoulder_z),
    ]


def _pick_body_swatch(spec: SpeciesSpec, band_idx: int, quad_idx: int) -> str:
    """
    Assign semantic swatch per longitudinal ring band (0=nose cap .. 7=peduncle)
    and octagon sector (0..7):
      quad 0 (top->upperR), 7 (upperL->top)     => Dorsal
      quad 1 (upperR->midR), 6 (midL->upperL)   => Upper Flank (or bars / lateral stripe / gill accent)
      quad 2 (midR->lowerR), 5 (lowerL->midL)   => Lower Flank (or bars / gill accent)
      quad 3 (lowerR->bot),  4 (bot->lowerL)    => Belly
    """
    sid = spec.species_id
    is_dorsal = quad_idx in (0, 7)
    is_upper_flank = quad_idx in (1, 6)
    is_lower_flank = quad_idx in (2, 5)
    is_belly = quad_idx in (3, 4)

    if spec.pattern == "lateral_stripe":
        if is_upper_flank and 1 <= band_idx <= 6:
            return f"{sid}:accent"
    elif spec.pattern == "vertical_bars":
        if (is_upper_flank or is_lower_flank) and band_idx in (2, 4, 6):
            return f"{sid}:accent"
    elif spec.pattern == "pebble_saddles":
        if (is_dorsal or is_upper_flank) and band_idx in (1, 3, 5):
            return f"{sid}:accent"
    elif spec.pattern == "ear_spot":
        if is_upper_flank and band_idx == 1:
            return f"{sid}:accent"
    elif spec.pattern == "gill_flap":
        if is_upper_flank and band_idx == 2:
            return f"{sid}:accent"
    elif spec.pattern == "scale_ridge":
        if is_dorsal and band_idx in (2, 4):
            return f"{sid}:accent"

    if is_dorsal:
        return f"{sid}:dorsal"
    if is_belly:
        return f"{sid}:belly"
    if is_lower_flank and spec.species_id in ("Sunfish", "Bluegill"):
        # Warm glowing chest/lower flank on panfish
        return f"{sid}:belly" if band_idx <= 2 else f"{sid}:flank"
    return f"{sid}:flank"


def build_hero_fish_mesh(spec: SpeciesSpec, atlas: PaletteAtlas, mat: bpy.types.Material) -> Tuple[bpy.types.Object, Dict[int, str]]:
    """
    Construct the closed watertight manifold hero mesh for one Common Fish species.
    Returns (mesh_obj, vertex_bone_lock_map) where vertex_bone_lock_map pins fin/eye
    vertices to their anatomical spine bone.
    """
    bm = bmesh.new()
    face_swatches: Dict[bmesh.types.BMFace, str] = {}
    face_bone_lock: Dict[bmesh.types.BMFace, Optional[str]] = {}

    L = spec.length
    y_nose, y_ped, y_tail_tip = _body_y_bounds(L, spec.body_frac)
    body_len = y_nose - y_ped
    H = spec.max_height
    W = spec.max_width

    # 1. Body Loft (nose tip + 7 octagon rings + peduncle cap)
    nose_z = spec.nose_droop * H
    v_nose = bm.verts.new((0.0, y_nose + spec.overhang_snout * L, nose_z))

    rings: List[List[bmesh.types.BMVert]] = []
    ring_meta: List[Tuple[float, float, float, float]] = []  # (y, half_w, z_top, z_bot)
    for t, hm, wm, zsh in spec.profile:
        y = y_nose - t * body_len
        h_loc = H * hm
        z_center = zsh * H
        z_top = z_center + h_loc * spec.dorsal_bias
        z_bot = z_center - h_loc * (1.0 - spec.dorsal_bias)
        half_w = 0.5 * W * wm
        coords = _make_octa_ring_coords(y, half_w, z_top, z_bot, spec.flat_belly, spec.keel_sharp)
        rings.append([bm.verts.new(c) for c in coords])
        ring_meta.append((y, half_w, z_top, z_bot))

    v_ped_center = bm.verts.new((0.0, y_ped - 0.015 * L, 0.0))

    body_faces: List[bmesh.types.BMFace] = []

    def add_body_tri(a: bmesh.types.BMVert, b: bmesh.types.BMVert, c: bmesh.types.BMVert, sw: str) -> None:
        f = bm.faces.new((a, b, c))
        f.smooth = False
        face_swatches[f] = sw
        face_bone_lock[f] = None
        body_faces.append(f)

    # Nose fan
    first_ring = rings[0]
    for q in range(8):
        qn = (q + 1) % 8
        sw = _pick_body_swatch(spec, 0, q)
        add_body_tri(v_nose, first_ring[qn], first_ring[q], sw)

    # Lofted ring bands
    for r_idx in range(len(rings) - 1):
        r0 = rings[r_idx]
        r1 = rings[r_idx + 1]
        for q in range(8):
            qn = (q + 1) % 8
            sw = _pick_body_swatch(spec, r_idx + 1, q)
            if (r_idx + q) % 2 == 0:
                add_body_tri(r0[q], r0[qn], r1[qn], sw)
                add_body_tri(r0[q], r1[qn], r1[q], sw)
            else:
                add_body_tri(r0[q], r0[qn], r1[q], sw)
                add_body_tri(r0[qn], r1[qn], r1[q], sw)

    # Peduncle end cap
    last_ring = rings[-1]
    for q in range(8):
        qn = (q + 1) % 8
        sw = _pick_body_swatch(spec, len(rings), q)
        add_body_tri(v_ped_center, last_ring[q], last_ring[qn], sw)

    ensure_shell_outward_normals(bm, body_faces)

    # Helper to sample body surface (y, half_w, z_top, z_bot) at fraction t
    def body_at(t: float) -> Tuple[float, float, float, float]:
        hm, wm, zsh = _interp_profile(spec, t)
        y = y_nose - t * body_len
        h_loc = H * hm
        z_c = zsh * H
        return y, 0.5 * W * wm, z_c + h_loc * spec.dorsal_bias, z_c - h_loc * (1.0 - spec.dorsal_bias)

    sid = spec.species_id
    fin_sw = f"{sid}:fin"
    acc_sw = f"{sid}:accent"
    t_root_v = max(0.024, W * 0.075)
    t_tip_v = max(0.011, W * 0.025)

    # 2. Dorsal Fin(s) (in YZ plane: u = +Y forward, v = +Z up, n = +X right)
    d_h = H * spec.dorsal_height
    if spec.dorsal_style == "single":
        y_f, _, zt_f, _ = body_at(0.36)
        y_b, _, zt_b, _ = body_at(0.60)
        z_base = min(zt_f, zt_b) - 0.05 * H
        z_peak = max(zt_f, zt_b) + d_h
        poly = [
            (y_f, z_base),
            (y_f - 0.11 * L, z_peak),
            (y_b - 0.10 * L, z_peak * 0.56 + z_base * 0.44),
            (y_b, z_base),
        ]
        add_solid_planar_fin(
            bm, poly, Vector((0, 0, 0)), Vector((0, 1, 0)), Vector((0, 0, 1)), Vector((1, 0, 0)),
            t_root_v, t_tip_v, z_base, z_peak, fin_sw, face_swatches, face_bone_lock, "Spine_Mid",
        )
    elif spec.dorsal_style == "split_spiny":
        # Perch: bold swept spiny front dorsal + softer rear dorsal
        y1f, _, z1f, _ = body_at(0.24)
        y1b, _, z1b, _ = body_at(0.52)
        zb1 = min(z1f, z1b) - 0.06 * H
        zp1 = max(z1f, z1b) + d_h
        poly1 = [
            (y1f, zb1),
            (y1f - 0.08 * L, zp1 * 0.90 + zb1 * 0.10),
            (0.5 * (y1f + y1b) - 0.02 * L, zp1),
            (y1b - 0.02 * L, zp1 * 0.68 + zb1 * 0.32),
            (y1b, zb1),
        ]
        add_solid_planar_fin(
            bm, poly1, Vector((0, 0, 0)), Vector((0, 1, 0)), Vector((0, 0, 1)), Vector((1, 0, 0)),
            t_root_v, t_tip_v, zb1, zp1, acc_sw, face_swatches, face_bone_lock, "Spine_Mid",
        )
        y2f, _, z2f, _ = body_at(0.55)
        y2b, _, z2b, _ = body_at(0.75)
        zb2 = min(z2f, z2b) - 0.05 * H
        zp2 = max(z2f, z2b) + d_h * 0.72
        poly2 = [
            (y2f, zb2),
            (y2f - 0.08 * L, zp2),
            (y2b - 0.07 * L, zp2 * 0.65 + zb2 * 0.35),
            (y2b, zb2),
        ]
        add_solid_planar_fin(
            bm, poly2, Vector((0, 0, 0)), Vector((0, 1, 0)), Vector((0, 0, 1)), Vector((1, 0, 0)),
            t_root_v * 0.9, t_tip_v, zb2, zp2, fin_sw, face_swatches, face_bone_lock, "Spine_Tail",
        )
    elif spec.dorsal_style == "long_ridge":
        # Carp: long swept continuous dorsal ridge
        yf, _, zf, _ = body_at(0.32)
        ym, _, zm, _ = body_at(0.56)
        yb, _, zb_t, _ = body_at(0.78)
        zb = min(zf, zb_t) - 0.06 * H
        zp = max(zf, zm) + d_h
        poly = [
            (yf, zb),
            (yf - 0.09 * L, zp),
            (ym - 0.03 * L, zp * 0.80 + zb * 0.20),
            (yb - 0.06 * L, zp * 0.64 + zb * 0.36),
            (yb, zb),
        ]
        add_solid_planar_fin(
            bm, poly, Vector((0, 0, 0)), Vector((0, 1, 0)), Vector((0, 0, 1)), Vector((1, 0, 0)),
            t_root_v * 1.1, t_tip_v, zb, zp, fin_sw, face_swatches, face_bone_lock, None,
        )
    elif spec.dorsal_style == "rounded_cont":
        # Sunfish & Bluegill: smooth swept-back arched panfish dorsal
        yf, _, zf, _ = body_at(0.28)
        ym, _, zm, _ = body_at(0.54)
        yb, _, zbt, _ = body_at(0.78)
        zb = min(zf, zbt) - 0.05 * H
        zp = max(zf, zm) + d_h * 0.88
        poly = [
            (yf, zb),
            (yf - 0.10 * L, zp * 0.78 + zb * 0.22),
            (ym - 0.04 * L, zp),
            (yb - 0.08 * L, zp * 0.82 + zb * 0.18),
            (yb, zb),
        ]
        add_solid_planar_fin(
            bm, poly, Vector((0, 0, 0)), Vector((0, 1, 0)), Vector((0, 0, 1)), Vector((1, 0, 0)),
            t_root_v, t_tip_v, zb, zp, fin_sw, face_swatches, face_bone_lock, None,
        )
    elif spec.dorsal_style == "twin_goby":
        # Goby: twin rounded swept benthic dorsals
        y1f, _, z1f, _ = body_at(0.28)
        y1b, _, z1b, _ = body_at(0.49)
        zb1 = min(z1f, z1b) - 0.06 * H
        zp1 = max(z1f, z1b) + d_h
        poly1 = [
            (y1f, zb1),
            (y1f - 0.07 * L, zp1 * 0.88 + zb1 * 0.12),
            (0.5 * (y1f + y1b) - 0.03 * L, zp1),
            (y1b - 0.02 * L, zp1 * 0.68 + zb1 * 0.32),
            (y1b, zb1),
        ]
        add_solid_planar_fin(
            bm, poly1, Vector((0, 0, 0)), Vector((0, 1, 0)), Vector((0, 0, 1)), Vector((1, 0, 0)),
            t_root_v, t_tip_v, zb1, zp1, fin_sw, face_swatches, face_bone_lock, "Spine_Mid",
        )
        y2f, _, z2f, _ = body_at(0.53)
        y2b, _, z2b, _ = body_at(0.77)
        zb2 = min(z2f, z2b) - 0.06 * H
        zp2 = max(z2f, z2b) + d_h * 0.84
        poly2 = [
            (y2f, zb2),
            (y2f - 0.07 * L, zp2 * 0.90 + zb2 * 0.10),
            (y2b - 0.05 * L, zp2 * 0.78 + zb2 * 0.22),
            (y2b, zb2),
        ]
        add_solid_planar_fin(
            bm, poly2, Vector((0, 0, 0)), Vector((0, 1, 0)), Vector((0, 0, 1)), Vector((1, 0, 0)),
            t_root_v * 0.9, t_tip_v, zb2, zp2, fin_sw, face_swatches, face_bone_lock, "Spine_Tail",
        )

    # Optional Adipose Fin (Smelt)
    if spec.has_adipose:
        yaf, _, zaf, _ = body_at(0.75)
        yab, _, zab, _ = body_at(0.84)
        zba = min(zaf, zab) - 0.04 * H
        zpa = max(zaf, zab) + H * 0.26
        poly_a = [
            (yaf, zba),
            (0.5 * (yaf + yab) - 0.02 * L, zpa),
            (yab - 0.02 * L, zpa * 0.70 + zba * 0.30),
            (yab, zba),
        ]
        add_solid_planar_fin(
            bm, poly_a, Vector((0, 0, 0)), Vector((0, 1, 0)), Vector((0, 0, 1)), Vector((1, 0, 0)),
            t_root_v * 0.75, t_tip_v, zba, zpa, acc_sw, face_swatches, face_bone_lock, "Spine_Tail",
        )

    # 3. Anal Fin (ventral rear)
    if spec.anal_style == "small":
        yaf, _, _, zaf = body_at(0.65)
        yab, _, _, zab = body_at(0.80)
        z_top_a = max(zaf, zab) + 0.05 * H
        z_bot_a = min(zaf, zab) - H * 0.30
        poly_an = [(yaf, z_top_a), (yab, z_top_a), (yab - 0.04 * L, z_bot_a), (yaf - 0.03 * L, z_bot_a * 0.85 + z_top_a * 0.15)]
    elif spec.anal_style == "long_low":
        yaf, _, _, zaf = body_at(0.58)
        yab, _, _, zab = body_at(0.82)
        z_top_a = max(zaf, zab) + 0.05 * H
        z_bot_a = min(zaf, zab) - H * 0.26
        poly_an = [(yaf, z_top_a), (yab, z_top_a), (yab - 0.04 * L, z_bot_a * 0.8 + z_top_a * 0.2), (yaf - 0.03 * L, z_bot_a)]
    else:  # rounded
        yaf, _, _, zaf = body_at(0.54)
        yab, _, _, zab = body_at(0.79)
        z_top_a = max(zaf, zab) + 0.05 * H
        z_bot_a = min(zaf, zab) - H * 0.34
        poly_an = [
            (yaf, z_top_a),
            (yab, z_top_a),
            (yab - 0.05 * L, z_bot_a * 0.85 + z_top_a * 0.15),
            (0.5 * (yaf + yab) - 0.02 * L, z_bot_a),
            (yaf - 0.03 * L, z_bot_a * 0.82 + z_top_a * 0.18),
        ]
    add_solid_planar_fin(
        bm, poly_an, Vector((0, 0, 0)), Vector((0, 1, 0)), Vector((0, 0, 1)), Vector((1, 0, 0)),
        t_root_v * 0.85, t_tip_v, z_top_a, z_bot_a, fin_sw, face_swatches, face_bone_lock, "Spine_Tail",
    )

    # 4. Paired Pectoral Fins (+X and -X sides)
    yp, hwp, ztp, zbp = body_at(0.24)
    p_len = L * spec.pectoral_size
    for side in (1.0, -1.0):
        if spec.pectoral_style == "broad_splay":
            # Goby signature wide horizontal paddle-like splayed pectorals!
            orig = Vector((side * hwp * 0.78, yp, zbp + (ztp - zbp) * 0.24))
            axis_u = Vector((0.0, 1.0, 0.0))  # fore-aft
            axis_v = Vector((side * 0.94, -0.32, -0.10)).normalized()  # wide lateral splay
            axis_n = axis_u.cross(axis_v).normalized()
            poly_p = [
                (0.06 * p_len, 0.0),
                (0.16 * p_len, 0.52 * p_len),
                (-0.08 * p_len, 1.00 * p_len),
                (-0.46 * p_len, 0.86 * p_len),
                (-0.56 * p_len, 0.35 * p_len),
                (-0.32 * p_len, 0.0),
            ]
        elif spec.pectoral_style == "pointed_long":
            # Bluegill signature long pointed swept-back pectorals
            orig = Vector((side * hwp * 0.78, yp, zbp + (ztp - zbp) * 0.34))
            axis_u = Vector((0.0, 1.0, 0.14)).normalized()
            axis_v = Vector((side * 0.56, -0.80, -0.22)).normalized()
            axis_n = axis_u.cross(axis_v).normalized()
            poly_p = [
                (0.05 * p_len, 0.0),
                (0.08 * p_len, 0.45 * p_len),
                (-0.06 * p_len, 1.00 * p_len),
                (-0.28 * p_len, 0.45 * p_len),
                (-0.20 * p_len, 0.0),
            ]
        elif spec.pectoral_style == "fan_med":
            orig = Vector((side * hwp * 0.78, yp, zbp + (ztp - zbp) * 0.30))
            axis_u = Vector((0.0, 1.0, 0.12)).normalized()
            axis_v = Vector((side * 0.64, -0.72, -0.26)).normalized()
            axis_n = axis_u.cross(axis_v).normalized()
            poly_p = [
                (0.06 * p_len, 0.0),
                (0.10 * p_len, 0.56 * p_len),
                (-0.10 * p_len, 1.00 * p_len),
                (-0.36 * p_len, 0.72 * p_len),
                (-0.26 * p_len, 0.0),
            ]
        else:  # sleek
            orig = Vector((side * hwp * 0.78, yp, zbp + (ztp - zbp) * 0.28))
            axis_u = Vector((0.0, 1.0, 0.10)).normalized()
            axis_v = Vector((side * 0.58, -0.76, -0.28)).normalized()
            axis_n = axis_u.cross(axis_v).normalized()
            poly_p = [
                (0.04 * p_len, 0.0),
                (0.06 * p_len, 0.50 * p_len),
                (-0.10 * p_len, 1.00 * p_len),
                (-0.30 * p_len, 0.52 * p_len),
                (-0.20 * p_len, 0.0),
            ]
        add_solid_planar_fin(
            bm, poly_p, orig, axis_u, axis_v, axis_n,
            t_root_v * 0.78, t_tip_v, 0.0, p_len, fin_sw, face_swatches, face_bone_lock, "Spine_Head",
        )

    # 5. Paired Pelvic Fins (ventral mid)
    yv, hwv, ztv, zbv = body_at(0.42)
    v_len = L * spec.pelvic_size
    for side in (1.0, -1.0):
        orig = Vector((side * hwv * 0.36, yv, zbv + 0.04 * H))
        axis_u = Vector((0.0, 1.0, 0.0))
        axis_v = Vector((side * 0.42, -0.68, -0.60)).normalized()
        axis_n = axis_u.cross(axis_v).normalized()
        poly_v = [
            (0.04 * v_len, 0.0),
            (0.02 * v_len, 0.55 * v_len),
            (-0.14 * v_len, 1.00 * v_len),
            (-0.32 * v_len, 0.45 * v_len),
            (-0.20 * v_len, 0.0),
        ]
        add_solid_planar_fin(
            bm, poly_v, orig, axis_u, axis_v, axis_n,
            t_root_v * 0.65, t_tip_v, 0.0, v_len, fin_sw, face_swatches, face_bone_lock, "Spine_Mid",
        )

    # 6. Caudal / Tail Fin (embedded cleanly into peduncle, extends to y_tail_tip)
    tail_len = max(0.25, y_ped - y_tail_tip)
    tail_root_y = y_ped + 0.04 * L
    tail_h = H * spec.caudal_height
    ped_half_h = H * spec.profile[-1][1] * 0.52

    if spec.caudal_style == "deep_fork":
        poly_c = [
            (tail_root_y, ped_half_h),
            (y_tail_tip, 0.54 * tail_h),
            (y_tail_tip + 0.14 * tail_len, 0.44 * tail_h),
            (y_ped - 0.32 * tail_len, 0.0),
            (y_tail_tip + 0.14 * tail_len, -0.44 * tail_h),
            (y_tail_tip, -0.54 * tail_h),
            (tail_root_y, -ped_half_h),
        ]
    elif spec.caudal_style == "soft_fork":
        poly_c = [
            (tail_root_y, ped_half_h),
            (y_tail_tip + 0.04 * tail_len, 0.52 * tail_h),
            (y_tail_tip, 0.38 * tail_h),
            (y_ped - 0.54 * tail_len, 0.0),
            (y_tail_tip, -0.38 * tail_h),
            (y_tail_tip + 0.04 * tail_len, -0.52 * tail_h),
            (tail_root_y, -ped_half_h),
        ]
    elif spec.caudal_style == "notched":
        poly_c = [
            (tail_root_y, ped_half_h),
            (y_tail_tip + 0.08 * tail_len, 0.50 * tail_h),
            (y_tail_tip, 0.30 * tail_h),
            (y_ped - 0.72 * tail_len, 0.0),
            (y_tail_tip, -0.30 * tail_h),
            (y_tail_tip + 0.08 * tail_len, -0.50 * tail_h),
            (tail_root_y, -ped_half_h),
        ]
    else:  # paddle (Goby rounded fan tail!)
        poly_c = [
            (tail_root_y, ped_half_h),
            (y_ped - 0.55 * tail_len, 0.48 * tail_h),
            (y_tail_tip + 0.14 * tail_len, 0.38 * tail_h),
            (y_tail_tip, 0.14 * tail_h),
            (y_tail_tip, -0.14 * tail_h),
            (y_tail_tip + 0.14 * tail_len, -0.38 * tail_h),
            (y_ped - 0.55 * tail_len, -0.48 * tail_h),
            (tail_root_y, -ped_half_h),
        ]

    # Use axis_u = +Z (vertical), axis_v = -Y (root-to-tip taper!), axis_n = +X
    poly_c_uv = [(z, tail_root_y - y) for (y, z) in poly_c]
    add_solid_planar_fin(
        bm,
        poly_c_uv,
        Vector((0.0, tail_root_y, 0.0)),
        Vector((0.0, 0.0, 1.0)),
        Vector((0.0, -1.0, 0.0)),
        Vector((1.0, 0.0, 0.0)),
        t_root_v * 1.10,
        t_tip_v,
        0.0,
        tail_root_y - y_tail_tip,
        fin_sw,
        face_swatches,
        face_bone_lock,
        "Tail_Fin",
    )

    # 7. Stylized Low-Poly Eyes
    et, ew_frac, ez_frac = spec.eye_pos
    ey, ehw, ezt, ezb = body_at(et)
    ez_mid = 0.5 * (ezt + ezb)
    ez = ez_mid + (ezt - ez_mid) * ez_frac
    e_rad = max(0.055, H * spec.eye_radius)
    iris_sw = "shared:eye_gold" if spec.eye_ring_gold else "shared:eye_sclera"
    for side in (1.0, -1.0):
        if spec.group == "Bottom":
            # Perched upwards & slightly outwards for Goby
            e_center = Vector((side * ehw * ew_frac * 0.72, ey, ezt - e_rad * 0.20))
            e_norm = Vector((side * 0.62, 0.18, 0.76)).normalized()
        else:
            e_center = Vector((side * ehw * ew_frac, ey, ez))
            e_norm = Vector((side * 0.94, 0.24, 0.18)).normalized()
        add_eye_dome(
            bm, e_center, e_norm, e_rad, iris_sw, "shared:eye_pupil",
            face_swatches, face_bone_lock, segments=6,
        )

    # 8. Optional Carp Mouth Barbels (cozy downward-swept whiskers)
    if spec.has_barbels:
        yb_m, hwb, _, zbb = body_at(0.06)
        for side in (1.0, -1.0):
            base = Vector((side * hwb * 0.62, yb_m + 0.02 * L, zbb + 0.12 * H))
            tip = Vector((side * (hwb * 0.92 + 0.06 * L), yb_m - 0.03 * L, zbb - 0.12 * H))
            add_barbel_cone(
                bm, base, tip, 0.030, 0.012, acc_sw, face_swatches, face_bone_lock,
            )

    # 9. UV Mapping + Vertex Color Attribute (`Col`)
    uv_layer = bm.loops.layers.uv.new("UVMap")
    vcol_layer = bm.loops.layers.color.new("Col")
    for f in bm.faces:
        sw = face_swatches.get(f, f"{sid}:flank")
        u, v = atlas.get_uv(sw)
        rgba = atlas.get_linear_rgba(sw)
        f.material_index = 0
        f.smooth = False
        for loop in f.loops:
            loop[uv_layer].uv = (u, v)
            loop[vcol_layer] = rgba

    # Track per-vertex bone lock before converting to bpy.types.Mesh
    bm.verts.index_update()
    vert_bone_lock: Dict[int, str] = {}
    for f, b_lock in face_bone_lock.items():
        if b_lock is not None:
            for v in f.verts:
                vert_bone_lock[v.index] = b_lock

    mesh_name = f"MESH_Fish_{sid}"
    mesh = bpy.data.meshes.new(mesh_name)
    bm.to_mesh(mesh)
    bm.free()
    mesh.materials.append(mat)
    mesh.update()

    # Ensure ByteColor attribute name matches Roblox/Blender expectations cleanly
    if "Col" in mesh.color_attributes:
        mesh.color_attributes.active_color = mesh.color_attributes["Col"]

    obj = bpy.data.objects.new(f"Fish_{sid}", mesh)
    return obj, vert_bone_lock


# ---------------------------------------------------------------------------
# Lightweight Shadow Proxy Builder (4 Silhouette Groups)
# ---------------------------------------------------------------------------

def build_shadow_proxy_mesh(
    spec: ShadowGroupSpec,
    atlas: PaletteAtlas,
    mat: bpy.types.Material,
) -> Tuple[bpy.types.Object, Dict[int, str]]:
    """
    Ultra-lightweight (~90-140 tris) flattened top-down silhouette shadow proxy,
    strictly watertight manifold, dark swatch, bound to the exact same 4-bone spine.
    """
    bm = bmesh.new()
    face_swatches: Dict[bmesh.types.BMFace, str] = {}
    face_bone_lock: Dict[bmesh.types.BMFace, Optional[str]] = {}

    L = spec.length
    y_nose, y_ped, y_tail_tip = _body_y_bounds(L, spec.body_frac)
    body_len = y_nose - y_ped
    W = spec.max_width
    T = spec.thickness

    # 5 longitudinal width rings (6-gon flattened oval cross-section)
    profile = (
        (0.10, 0.56, 0.72),
        (0.32, 1.00, 1.00),
        (0.58, 0.88, 0.94),
        (0.80, 0.52, 0.70),
        (0.96, 0.24, 0.50),
    )

    v_nose = bm.verts.new((0.0, y_nose, 0.0))
    rings: List[List[bmesh.types.BMVert]] = []
    for t, wm, tm in profile:
        y = y_nose - t * body_len
        hw = 0.5 * W * wm
        ht = 0.5 * T * tm
        pts = [
            (0.0, y, ht),
            (hw * 0.78, y, ht * 0.60),
            (hw, y, 0.0),
            (hw * 0.78, y, -ht * 0.60),
            (0.0, y, -ht),
            (-hw * 0.78, y, -ht * 0.60),
            (-hw, y, 0.0),
            (-hw * 0.78, y, ht * 0.60),
        ]
        rings.append([bm.verts.new(c) for c in pts])
    v_ped_c = bm.verts.new((0.0, y_ped - 0.02 * L, 0.0))

    body_faces: List[bmesh.types.BMFace] = []

    def add_tri(a: bmesh.types.BMVert, b: bmesh.types.BMVert, c: bmesh.types.BMVert) -> None:
        f = bm.faces.new((a, b, c))
        f.smooth = False
        face_swatches[f] = "shared:shadow"
        face_bone_lock[f] = None
        body_faces.append(f)

    for q in range(8):
        qn = (q + 1) % 8
        add_tri(v_nose, rings[0][qn], rings[0][q])
    for ri in range(len(rings) - 1):
        r0, r1 = rings[ri], rings[ri + 1]
        for q in range(8):
            qn = (q + 1) % 8
            add_tri(r0[q], r0[qn], r1[qn])
            add_tri(r0[q], r1[qn], r1[q])
    for q in range(8):
        qn = (q + 1) % 8
        add_tri(v_ped_c, rings[-1][q], rings[-1][qn])

    ensure_shell_outward_normals(bm, body_faces)

    # Flattened horizontal shadow tail (readable from top-down camera!)
    tail_root_y = y_ped + 0.04 * L
    tail_len = max(0.25, y_ped - y_tail_tip)
    tail_w = W * 0.92
    if spec.caudal_style == "fork":
        poly_t = [
            (0.14 * W, 0.0),
            (0.50 * tail_w, tail_len),
            (0.0, tail_len * 0.45),
            (-0.50 * tail_w, tail_len),
            (-0.14 * W, 0.0),
        ]
    elif spec.caudal_style == "notch":
        poly_t = [
            (0.16 * W, 0.0),
            (0.48 * tail_w, tail_len * 0.95),
            (0.0, tail_len * 0.72),
            (-0.48 * tail_w, tail_len * 0.95),
            (-0.16 * W, 0.0),
        ]
    else:  # paddle
        poly_t = [
            (0.18 * W, 0.0),
            (0.46 * tail_w, tail_len * 0.65),
            (0.24 * tail_w, tail_len),
            (-0.24 * tail_w, tail_len),
            (-0.46 * tail_w, tail_len * 0.65),
            (-0.18 * W, 0.0),
        ]
    add_solid_planar_fin(
        bm, poly_t,
        Vector((0.0, tail_root_y, 0.0)),
        Vector((1.0, 0.0, 0.0)),
        Vector((0.0, -1.0, 0.0)),
        Vector((0.0, 0.0, 1.0)),
        T * 0.30, T * 0.14, 0.0, tail_len,
        "shared:shadow", face_swatches, face_bone_lock, "Tail_Fin",
    )

    # Optional splayed pectoral wings for Bottom shadow proxy
    if spec.pectoral_flare > 0.0:
        yp = y_nose - 0.26 * body_len
        plen = L * spec.pectoral_flare * 0.62
        for side in (1.0, -1.0):
            poly_p = [
                (0.08 * plen, 0.0),
                (0.12 * plen, 0.60 * plen),
                (-0.24 * plen, 1.00 * plen),
                (-0.48 * plen, 0.55 * plen),
                (-0.26 * plen, 0.0),
            ]
            add_solid_planar_fin(
                bm, poly_p,
                Vector((side * W * 0.36, yp, 0.0)),
                Vector((0.0, 1.0, 0.0)),
                Vector((side * 0.84, -0.54, 0.0)).normalized(),
                Vector((0.0, 0.0, 1.0)),
                T * 0.25, T * 0.12, 0.0, plen,
                "shared:shadow", face_swatches, face_bone_lock, "Spine_Head",
            )

    uv_layer = bm.loops.layers.uv.new("UVMap")
    vcol_layer = bm.loops.layers.color.new("Col")
    u, v = atlas.get_uv("shared:shadow")
    rgba = atlas.get_linear_rgba("shared:shadow")
    for f in bm.faces:
        f.material_index = 0
        f.smooth = False
        for loop in f.loops:
            loop[uv_layer].uv = (u, v)
            loop[vcol_layer] = rgba

    bm.verts.index_update()
    vert_bone_lock: Dict[int, str] = {}
    for f, b_lock in face_bone_lock.items():
        if b_lock is not None:
            for vert in f.verts:
                vert_bone_lock[vert.index] = b_lock

    mesh = bpy.data.meshes.new(f"MESH_Shadow_{spec.group_id}")
    bm.to_mesh(mesh)
    bm.free()
    mesh.materials.append(mat)
    mesh.update()
    if "Col" in mesh.color_attributes:
        mesh.color_attributes.active_color = mesh.color_attributes["Col"]

    obj = bpy.data.objects.new(f"Shadow_{spec.group_id}", mesh)
    return obj, vert_bone_lock


# ---------------------------------------------------------------------------
# Automated Mesh Hygiene & Outward Normal Verification
# ---------------------------------------------------------------------------

def verify_mesh_hygiene(obj: bpy.types.Object, tri_cap: int) -> Dict[str, object]:
    mesh = obj.data
    assert isinstance(mesh, bpy.types.Mesh)

    bm = bmesh.new()
    bm.from_mesh(mesh)
    bm.edges.ensure_lookup_table()
    bm.faces.ensure_lookup_table()
    bm.verts.ensure_lookup_table()

    tri_count = sum(max(1, len(f.verts) - 2) for f in bm.faces)
    non_tri_faces = sum(1 for f in bm.faces if len(f.verts) != 3)
    non_manifold_edges = sum(1 for e in bm.edges if not e.is_manifold)
    zero_area_faces = sum(1 for f in bm.faces if f.calc_area() < 1e-7)

    # Check total signed volume across all closed shells (must be > 0 for outward normals)
    vol6 = 0.0
    for f in bm.faces:
        vs = f.verts
        if len(vs) == 3:
            vol6 += vs[0].co.dot(vs[1].co.cross(vs[2].co))
    signed_volume = vol6 / 6.0

    xs = [v.co.x for v in bm.verts]
    ys = [v.co.y for v in bm.verts]
    zs = [v.co.z for v in bm.verts]
    dims = (
        round(max(xs) - min(xs), 4),
        round(max(ys) - min(ys), 4),
        round(max(zs) - min(zs), 4),
    )
    bm.free()

    assert non_tri_faces == 0, f"{obj.name}: expected all triangles, found {non_tri_faces} non-tris"
    assert non_manifold_edges == 0, f"{obj.name}: found {non_manifold_edges} non-manifold edges"
    assert zero_area_faces == 0, f"{obj.name}: found {zero_area_faces} degenerate zero-area faces"
    assert signed_volume > 0.0, f"{obj.name}: negative signed volume ({signed_volume:.6f}) -> inverted normals!"
    assert tri_count <= tri_cap, f"{obj.name}: tri_count {tri_count} exceeds cap {tri_cap}"

    return {
        "triangles": tri_count,
        "vertices": len(mesh.vertices),
        "non_manifold_edges": non_manifold_edges,
        "zero_area_faces": zero_area_faces,
        "signed_volume": round(signed_volume, 6),
        "dimensions_xyz_studs": list(dims),
        "has_uv": len(mesh.uv_layers) > 0,
        "has_vcol": "Col" in mesh.color_attributes,
    }


# ---------------------------------------------------------------------------
# 4-Bone Horizontal Spine Rig, Deterministic Skinning & Rotation-Only Actions
# ---------------------------------------------------------------------------

def _spine_joint_ys(length: float) -> Tuple[float, float, float, float, float]:
    """
    5 joint Y positions along the fish spine (head -> tail tip):
      j0 = +0.26 * L  (Spine_Head head)
      j1 = +0.02 * L  (Spine_Head tail / Spine_Mid head)
      j2 = -0.20 * L  (Spine_Mid tail  / Spine_Tail head)
      j3 = -0.38 * L  (Spine_Tail tail / Tail_Fin head)
      j4 = -0.54 * L  (Tail_Fin tail)
    """
    return (0.26 * length, 0.02 * length, -0.20 * length, -0.38 * length, -0.54 * length)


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
        # Align local +Z strictly to world +Z (dorsal up), so local Z = yaw, local Y = roll
        eb.align_roll(Vector((0.0, 0.0, 1.0)))
        if parent_name is not None:
            eb.parent = created[parent_name]
            eb.use_connect = True
        created[bname] = eb

    bpy.ops.object.mode_set(mode="OBJECT")

    # Strict 4-bone hierarchy guarantee (zero stray/helper bones like Bone.001)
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
    Deterministic smooth longitudinal Gaussian weights along the 4-bone spine.
    Locked fin/eye vertices weight cleanly to their parent bone to prevent fin shearing.
    """
    j0, j1, j2, j3, j4 = _spine_joint_ys(length)
    bone_centers = {
        "Spine_Head": 0.5 * (j0 + j1) + 0.08 * length,
        "Spine_Mid":  0.5 * (j1 + j2),
        "Spine_Tail": 0.5 * (j2 + j3),
        "Tail_Fin":   0.5 * (j3 + j4),
    }
    sigma = 0.165 * length

    vgroups: Dict[str, bpy.types.VertexGroup] = {}
    for bname in BONE_NAMES:
        vgroups[bname] = mesh_obj.vertex_groups.new(name=bname)

    mesh = mesh_obj.data
    assert isinstance(mesh, bpy.types.Mesh)

    for v in mesh.vertices:
        locked = vert_bone_lock.get(v.index)
        if locked is not None and locked in vgroups:
            # Blend Tail_Fin base gently with Spine_Tail so caudal root never pinches
            if locked == "Tail_Fin" and v.co.y > j3 - 0.04 * length:
                t_blend = max(0.0, min(1.0, (j3 + 0.04 * length - v.co.y) / (0.08 * length)))
                w_tail_fin = 0.35 + 0.65 * t_blend
                vgroups["Tail_Fin"].add([v.index], w_tail_fin, "REPLACE")
                vgroups["Spine_Tail"].add([v.index], 1.0 - w_tail_fin, "REPLACE")
            else:
                vgroups[locked].add([v.index], 1.0, "REPLACE")
            continue

        y = v.co.y
        if y >= j0:
            vgroups["Spine_Head"].add([v.index], 1.0, "REPLACE")
            continue
        if y <= j4:
            vgroups["Tail_Fin"].add([v.index], 1.0, "REPLACE")
            continue

        raw: List[Tuple[str, float]] = []
        for bname in BONE_NAMES:
            dy = y - bone_centers[bname]
            w = math.exp(-0.5 * (dy / sigma) ** 2)
            raw.append((bname, w))

        total = sum(w for _, w in raw)
        if total <= 1e-9:
            vgroups["Spine_Mid"].add([v.index], 1.0, "REPLACE")
        else:
            for bname, w in raw:
                wn = w / total
                if wn >= 0.01:
                    vgroups[bname].add([v.index], wn, "REPLACE")

    # Normalize vertex weights strictly to 1.0
    bpy.context.view_layer.objects.active = mesh_obj
    mesh_obj.parent = arm_obj
    mod = mesh_obj.modifiers.new(name="Armature", type="ARMATURE")
    mod.object = arm_obj
    mod.use_vertex_groups = True


def reset_pose_to_identity(arm_obj: bpy.types.Object) -> None:
    """Reset every pose bone to exact CFrame.identity transform (zero pos/rot, unit scale)."""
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
    """Return ONLY the FCurves belonging to the specific Blender 5.3 ActionSlot."""
    bag = anim_utils.action_get_channelbag_for_slot(action, slot)
    if bag is not None:
        return list(bag.fcurves)
    return []


def _apply_analytic_hermite_bezier(
    action: bpy.types.Action,
    slot,
    frames: Sequence[int],
    deriv_fn,
) -> Tuple[int, int]:
    """
    Set exact cubic Hermite-to-Bezier ALIGNED handles on every keyframe in `slot` using
    the exact analytic frame-derivative deriv_fn(bone_name, axis_idx, frame).
    Guarantees strictly rotation-only curves, smooth BEZIER interpolation, and seamless
    velocity wrap from the final frame back to frame 1 with zero duplicate tail frame.
    """
    fcurves = _get_slot_fcurves(action, slot)
    curve_count = 0
    kf_count = 0
    n_frames = len(frames)

    for fc in fcurves:
        assert "rotation" in fc.data_path, f"Non-rotation curve detected in {action.name}: {fc.data_path}"
        q0 = fc.data_path.find('"')
        q1 = fc.data_path.find('"', q0 + 1)
        bname = fc.data_path[q0 + 1 : q1]
        axis_idx = fc.array_index

        kps = fc.keyframe_points
        assert len(kps) == n_frames, f"{action.name}: expected {n_frames} keys, got {len(kps)}"
        kf_count = len(kps)

        for i, frame in enumerate(frames):
            kp = kps[i]
            y_i = kp.co.y
            slope = deriv_fn(bname, axis_idx, float(frame))
            dt_prev = float(frames[i] - frames[i - 1]) if i > 0 else 1.0
            dt_next = float(frames[i + 1] - frames[i]) if i < n_frames - 1 else 1.0
            dx_l = dt_prev / 3.0
            dx_r = dt_next / 3.0

            kp.interpolation = "BEZIER"
            kp.handle_left_type = "FREE"
            kp.handle_right_type = "FREE"
            kp.handle_left = Vector((kp.co.x - dx_l, y_i - slope * dx_l))
            kp.handle_right = Vector((kp.co.x + dx_r, y_i + slope * dx_r))
            kp.handle_left_type = "ALIGNED"
            kp.handle_right_type = "ALIGNED"

        fc.update()
        curve_count += 1

    # Remove any auto-generated Action_Group_* clutter if present
    bag = anim_utils.action_get_channelbag_for_slot(action, slot)
    if bag is not None and hasattr(bag, "groups"):
        for grp in list(bag.groups):
            if grp.name.startswith("Action_Group"):
                bag.groups.remove(grp)

    return curve_count, kf_count


def _get_or_create_shared_action(act_name: str, arm_obj: bpy.types.Object):
    """
    Maintain ONLY two clean shared Slotted Action data-blocks (`Swim_Loop` and `Flop_Loop`)
    across the entire master scene—zero `.001`..`.013` duplicate actions and zero stray slots.
    """
    act = bpy.data.actions.get(act_name)
    if act is None:
        act = bpy.data.actions.new(name=act_name)
    act.use_fake_user = False

    # Reuse or create one clean slot named strictly after this armature
    slot = None
    for s in act.slots:
        if s.name_display == arm_obj.name:
            slot = s
            break
    if slot is None:
        slot = act.slots.new(id_type="OBJECT", name=arm_obj.name)
    return act, slot


def create_rotation_only_actions(
    arm_obj: bpy.types.Object,
    group_id: str,
    species_nuance: float = 1.0,
) -> Dict[str, Dict[str, object]]:
    """
    Create strictly rotation-only, seamless exact-frame animations on two clean shared
    Slotted Actions (`Swim_Loop` and `Flop_Loop`):
      - `Swim_Loop` (exact frames 1..30 = 1.0s, zero duplicate frame 31): biomechanically
        grounded BCF horizontal yaw-only traveling S-wave tuned per silhouette archetype.
      - `Flop_Loop` (exact frames 1..24 = 0.8s, zero duplicate frame 25): energetic
        asymmetric double-snap 3-axis caught struggle (tight C-curve yaw whip + strong
        dorsal/ventral arch pitch + heavy side-to-side flank roll).
    Pushes both onto NLA tracks with NOTHING extrapolation and resets all pose bones to
    exact CFrame.identity at frame 0.
    """
    if arm_obj.animation_data is None:
        arm_obj.animation_data_create()
    anim_data = arm_obj.animation_data

    # Clear any pre-existing NLA tracks so re-runs never accumulate stale strips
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

    # Sample every 2 frames plus final frame 30 (phase 348 deg -> wraps cleanly to frame 1 = 0 deg)
    swim_key_frames = list(range(1, SWIM_FRAMES, 2)) + [SWIM_FRAMES]  # [1, 3, ..., 29, 30]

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
    strip_swim.action_frame_end = float(SWIM_FRAMES)  # Exact 1..30
    strip_swim.extrapolation = "NOTHING"
    if hasattr(strip_swim, "action_slot"):
        strip_swim.action_slot = slot_swim

    anim_data.action = None
    bpy.context.scene.frame_set(0)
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

    # ---- 2. Flop_Loop (exact frames 1..24 = 0.8s, zero duplicate frame 25) ----
    # Tight-phase C-curve lateral whip + pronounced dorsal/ventral arch + heavy flank-to-flank roll.
    omega_flop = (2.0 * math.pi) / float(FLOP_FRAMES)
    flop_key_frames = list(range(1, FLOP_FRAMES, 2)) + [FLOP_FRAMES]  # [1, 3, ..., 23, 24]

    flop_yaws = {
        "Spine_Head": math.radians(14.0),
        "Spine_Mid":  math.radians(26.0),
        "Spine_Tail": math.radians(38.0),
        "Tail_Fin":   math.radians(48.0),
    }
    # Tight phase lag -> whole fish curls sharply into a C-shape and snaps back (opposite of S-wave)
    flop_yaw_phases = {
        "Spine_Head": 0.0,
        "Spine_Mid":  math.radians(-10.0),
        "Spine_Tail": math.radians(-22.0),
        "Tail_Fin":   math.radians(-34.0),
    }
    flop_pitches = {
        "Spine_Head": math.radians(12.0),
        "Spine_Mid":  math.radians(18.0),
        "Spine_Tail": math.radians(14.0),
        "Tail_Fin":   math.radians(10.0),
    }
    flop_arch_phases = {
        "Spine_Head": 0.0,
        "Spine_Mid":  math.radians(-10.0),
        "Spine_Tail": math.radians(-22.0),
        "Tail_Fin":   math.radians(-34.0),
    }
    flop_rolls = {
        "Spine_Head": math.radians(36.0),
        "Spine_Mid":  math.radians(16.0),
        "Spine_Tail": math.radians(8.0),
        "Tail_Fin":   0.0,
    }
    flop_roll_phases = {
        "Spine_Head": 0.0,
        "Spine_Mid":  math.radians(-12.0),
        "Spine_Tail": math.radians(-24.0),
        "Tail_Fin":   0.0,
    }

    # Exact Fourier waveforms + exact analytic derivatives for zero-hitch continuous looping
    # Peak of 0.56*sin(p) + 0.36*sin(2p - 0.55) + 0.16*cos(3p + 0.30) is ~0.92 -> normalize by 0.92
    def _flop_yaw_val(p: float) -> float:
        return (0.56 * math.sin(p) + 0.36 * math.sin(2.0 * p - 0.55) + 0.16 * math.cos(3.0 * p + 0.30)) / 0.92

    def _flop_yaw_dp(p: float) -> float:
        return (0.56 * math.cos(p) + 0.72 * math.cos(2.0 * p - 0.55) - 0.48 * math.sin(3.0 * p + 0.30)) / 0.92

    def _flop_arch_val(p: float) -> float:
        return (0.64 * math.sin(2.0 * p - 0.35) + 0.36 * math.cos(p + 0.25)) / 0.95

    def _flop_arch_dp(p: float) -> float:
        return (1.28 * math.cos(2.0 * p - 0.35) - 0.36 * math.sin(p + 0.25)) / 0.95

    def _flop_roll_val(p: float) -> float:
        return (0.72 * math.sin(p + 0.25) + 0.28 * math.sin(2.0 * p - 0.75)) / 0.94

    def _flop_roll_dp(p: float) -> float:
        return (0.72 * math.cos(p + 0.25) + 0.56 * math.cos(2.0 * p - 0.75)) / 0.94

    def eval_flop_frame(bname: str, frame: float) -> Vec3:
        phi = omega_flop * (frame - 1.0)
        pitch = flop_pitches[bname] * _flop_arch_val(phi + flop_arch_phases[bname])
        roll = flop_rolls[bname] * _flop_roll_val(phi + flop_roll_phases[bname])
        yaw = flop_yaws[bname] * _flop_yaw_val(phi + flop_yaw_phases[bname])
        return (pitch, roll, yaw)

    def deriv_flop_frame(bname: str, axis_idx: int, frame: float) -> float:
        phi = omega_flop * (frame - 1.0)
        if axis_idx == 0:
            return flop_pitches[bname] * omega_flop * _flop_arch_dp(phi + flop_arch_phases[bname])
        if axis_idx == 1:
            return flop_rolls[bname] * omega_flop * _flop_roll_dp(phi + flop_roll_phases[bname])
        return flop_yaws[bname] * omega_flop * _flop_yaw_dp(phi + flop_yaw_phases[bname])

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
    strip_flop.action_frame_end = float(FLOP_FRAMES)  # Exact 1..24 (zero duplicate frame 25)
    strip_flop.extrapolation = "NOTHING"
    if hasattr(strip_flop, "action_slot"):
        strip_flop.action_slot = slot_flop

    anim_data.action = None
    bpy.context.scene.frame_set(0)
    reset_pose_to_identity(arm_obj)

    info_flop: Dict[str, object] = {
        "frames": FLOP_FRAMES,
        "frame_range": [1, FLOP_FRAMES],
        "duration_sec": round(FLOP_FRAMES / FPS, 3),
        "keyframes_per_curve": flop_kfs,
        "interpolation": "BEZIER",
        "rotation_only_curves": flop_curves,
    }
    return {"Swim_Loop": info_swim, "Flop_Loop": info_flop}


# ---------------------------------------------------------------------------
# Transform Application & Roblox-Ready FBX Export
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


# ---------------------------------------------------------------------------
# Headless Contact Sheet Layout & Workbench Render
# ---------------------------------------------------------------------------

def render_contact_sheet(
    hero_pairs: Sequence[Tuple[SpeciesSpec, bpy.types.Object, bpy.types.Object]],
    shadow_pairs: Sequence[Tuple[ShadowGroupSpec, bpy.types.Object, bpy.types.Object]],
    out_path: str,
) -> None:
    """
    Create a clean orthographic inspection board showing:
      - Rows 1..2 (top):    Side-profile views of all 10 hero fish (facing right)
      - Rows 3..4 (bottom): Top-down silhouettes of all 10 hero fish + 4 shadow proxies
    Renders fast & reliably in headless mode using BLENDER_WORKBENCH + TEXTURE mode.
    """
    os.makedirs(os.path.dirname(out_path), exist_ok=True)

    # First lay out master scene objects cleanly by group in world space (for .blend inspection)
    # and build temporary display copies on the XY presentation board for orthographic top-down camera!
    board_col = bpy.data.collections.new("COL_ContactSheet_Temp")
    bpy.context.scene.collection.children.link(board_col)

    # Hide master objects temporarily during contact-sheet render
    hidden: List[bpy.types.Object] = []
    for _, arm, msh in hero_pairs:
        arm.hide_render = True
        msh.hide_render = True
        hidden.extend((arm, msh))
    for _, arm, msh in shadow_pairs:
        arm.hide_render = True
        msh.hide_render = True
        hidden.extend((arm, msh))

    def place_copy(src_mesh: bpy.types.Object, loc: Vec3, rot_euler: Vec3, label: str) -> None:
        cp = src_mesh.copy()
        cp.data = src_mesh.data
        cp.modifiers.clear()
        cp.parent = None
        cp.location = Vector(loc)
        cp.rotation_euler = Euler(rot_euler, "XYZ")
        cp.hide_render = False
        board_col.objects.link(cp)

        # Crisp flat 3D text label beneath each fish
        txt_data = bpy.data.curves.new(name=f"TXT_{label}", type="FONT")
        txt_data.body = label
        txt_data.align_x = "CENTER"
        txt_data.size = 0.42
        txt_obj = bpy.data.objects.new(f"Label_{label}", txt_data)
        txt_obj.location = Vector((loc[0], loc[1] - 1.35, 0.05))
        txt_mat = bpy.data.materials.get("MAT_LabelText")
        if txt_mat is None:
            txt_mat = bpy.data.materials.new("MAT_LabelText")
            txt_mat.diffuse_color = (0.94, 0.96, 0.99, 1.0)
        txt_data.materials.append(txt_mat)
        board_col.objects.link(txt_obj)

    col_spacing = 5.2
    row_spacing = 3.8

    # Side profiles: rotate fish so +Y (nose) -> +X (right on board) and +Z (dorsal) -> +Y (up on board)
    # Euler(pi/2, 0, -pi/2) maps:
    #   +Y -> +X (nose right)
    #   +Z -> +Y (dorsal up)
    #   +X -> -Z (flank facing +Z camera cleanly — wait: use Euler(pi/2, 0, -pi/2) => let's verify:
    #     Rz(-90): (x,y,z) -> (y,-x,z); Rx(+90): (y,-x,z) -> (y,-z,-x) -> +Z maps to -Y!
    #   So Rx(-90) then Rz(-90): wait in XYZ Euler = Rz * Ry * Rx:
    #     Rx(+90): (x, y, z) -> (x, -z, y)
    #     Rz(-90): (x, -z, y) -> (-z, -x, y) — no.
    #   Let's construct the exact matrix! Desired basis in world board coords (camera looks down -Z):
    #     fish +Y (nose)   -> board +X (right)
    #     fish +Z (dorsal) -> board +Y (up)
    #     fish +X (right)  -> board +Z (toward camera)
    #   Matrix columns = images of (fish X, fish Y, fish Z):
    #     col0 = (0, 0, 1), col1 = (1, 0, 0), col2 = (0, 1, 0)  -> det = +1!
    side_mat = Matrix((
        (0.0, 1.0, 0.0),
        (0.0, 0.0, 1.0),
        (1.0, 0.0, 0.0),
    ))
    side_euler = side_mat.to_euler("XYZ")

    # Top-down view: fish +Y (nose) -> board +X (right), fish +X (right) -> board -Y, fish +Z -> board +Z
    top_mat = Matrix((
        (0.0,  1.0, 0.0),
        (-1.0, 0.0, 0.0),
        (0.0,  0.0, 1.0),
    ))
    top_euler = top_mat.to_euler("XYZ")

    # Rows 0..1: 10 Hero fish Side Profiles (5 per row)
    for idx, (spec, _, msh) in enumerate(hero_pairs):
        c = idx % 5
        r = idx // 5
        x = (c - 2.0) * col_spacing
        y = (1.6 - r) * row_spacing
        place_copy(msh, (x, y, 0.0), tuple(side_euler), f"{spec.species_id} ({spec.group})")

    # Rows 2..3: 10 Hero fish Top-Down Silhouettes (5 per row)
    for idx, (spec, _, msh) in enumerate(hero_pairs):
        c = idx % 5
        r = idx // 5
        x = (c - 2.0) * col_spacing
        y = (-0.6 - r) * row_spacing
        place_copy(msh, (x, y, 0.0), tuple(top_euler), f"{spec.species_id} Top")

    # Row 4 (bottom): 4 Shadow Proxies Top-Down
    for idx, (sspec, _, msh) in enumerate(shadow_pairs):
        x = (idx - 1.5) * col_spacing
        y = -2.8 * row_spacing
        place_copy(msh, (x, y, 0.0), tuple(top_euler), f"Shadow_{sspec.group_id}")

    # Subtle dark slate backdrop plane
    bpy.ops.mesh.primitive_plane_add(size=1.0, location=(0.0, -2.6, -2.5))
    bg = bpy.context.active_object
    bg.scale = (34.0, 26.0, 1.0)
    bg_mat = bpy.data.materials.new("MAT_ContactBackdrop")
    bg_mat.diffuse_color = (0.09, 0.13, 0.19, 1.0)
    bg.data.materials.append(bg_mat)
    for col in list(bg.users_collection):
        col.objects.unlink(bg)
    board_col.objects.link(bg)

    # Orthographic camera overhead looking straight down -Z
    cam_data = bpy.data.cameras.new("CAM_ContactSheet")
    cam_data.type = "ORTHO"
    cam_data.ortho_scale = 28.5
    cam_obj = bpy.data.objects.new("CAM_ContactSheet", cam_data)
    cam_obj.location = Vector((0.0, -2.6, 16.0))
    cam_obj.rotation_euler = Euler((0.0, 0.0, 0.0), "XYZ")
    board_col.objects.link(cam_obj)

    scene = bpy.context.scene
    scene.camera = cam_obj
    scene.render.engine = "BLENDER_WORKBENCH"
    scene.display.shading.light = "STUDIO"
    scene.display.shading.color_type = "TEXTURE"
    scene.display.shading.show_backface_culling = True
    scene.render.resolution_x = 1920
    scene.render.resolution_y = 1320
    scene.render.resolution_percentage = 100
    scene.render.image_settings.file_format = "PNG"
    scene.render.filepath = out_path

    bpy.ops.render.render(write_still=True)

    # Remove temporary contact sheet collection & restore master visibility
    for obj in list(board_col.objects):
        bpy.data.objects.remove(obj, do_unlink=True)
    bpy.data.collections.remove(board_col)
    for obj in hidden:
        obj.hide_render = False


def render_animation_qa_strip(fbx_path: str, out_path: str) -> None:
    """
    Re-import an exported hero FBX from a temporary copy (so zero .fbm folders pollute
    fbx/hero/) and render a labeled 6-frame visual deformation strip comparing:
      - Row 1: Swim_Loop Top-Down (frames 1, 6, 11, 16, 21, 26)
      - Row 2: Flop_Loop Top-Down (frames 1, 5, 9, 13, 17, 21)
      - Row 3: Flop_Loop 3/4 View (frames 1, 5, 9, 13, 17, 21)
    """
    os.makedirs(os.path.dirname(out_path), exist_ok=True)
    with tempfile.TemporaryDirectory() as tmp_dir:
        tmp_fbx = os.path.join(tmp_dir, os.path.basename(fbx_path))
        shutil.copy2(fbx_path, tmp_fbx)

        bpy.ops.wm.read_factory_settings(use_empty=True)
        bpy.ops.import_scene.fbx(filepath=tmp_fbx)

        arm = next(o for o in bpy.data.objects if o.type == "ARMATURE")
        msh = next(o for o in bpy.data.objects if o.type == "MESH")
        swim_act = next(a for a in bpy.data.actions if "Swim_Loop" in a.name)
        flop_act = next(a for a in bpy.data.actions if "Flop_Loop" in a.name)

        strip_col = bpy.data.collections.new("COL_AnimQA")
        bpy.context.scene.collection.children.link(strip_col)

        txt_mat = bpy.data.materials.new("MAT_AnimQALabel")
        txt_mat.diffuse_color = (0.94, 0.96, 0.99, 1.0)

        def add_label(text: str, loc: Vec3, size: float = 0.42, align_x: str = "CENTER") -> None:
            td = bpy.data.curves.new(name=f"TXT_{text}", type="FONT")
            td.body = text
            td.align_x = align_x
            td.size = size
            td.materials.append(txt_mat)
            to = bpy.data.objects.new(f"Lbl_{text}", td)
            to.location = Vector(loc)
            strip_col.objects.link(to)

        def bake_snapshot(act, frame: int, loc: Vector, rot_e: Euler, caption: str) -> None:
            arm.animation_data.action = act
            if hasattr(arm.animation_data, "action_slot") and len(act.slots) > 0:
                arm.animation_data.action_slot = act.slots[0]
            bpy.context.scene.frame_set(frame)
            depsgraph = bpy.context.evaluated_depsgraph_get()
            eval_obj = msh.evaluated_get(depsgraph)
            eval_mesh = bpy.data.meshes.new_from_object(eval_obj)
            snap = bpy.data.objects.new(f"Snap_{act.name}_{frame}", eval_mesh)
            snap.location = loc
            snap.rotation_euler = rot_e
            strip_col.objects.link(snap)
            add_label(caption, (loc.x, loc.y - 1.55, 0.05), size=0.36)

        top_e = Matrix(((0.0, 1.0, 0.0), (-1.0, 0.0, 0.0), (0.0, 0.0, 1.0))).to_euler("XYZ")
        side34_e = Euler((math.radians(62.0), 0.0, math.radians(-90.0)), "XYZ")

        add_label("Swim_Loop — Top-Down (1..30 BCF S-Wave)", (0.0, 6.2, 0.05), size=0.52)
        for idx, fr in enumerate((1, 6, 11, 16, 21, 26)):
            x = (idx - 2.5) * 4.2
            bake_snapshot(swim_act, fr, Vector((x, 4.4, 0.0)), top_e, f"f{fr}")

        add_label("Flop_Loop — Top-Down (1..24 C-Curve Whip)", (0.0, 1.7, 0.05), size=0.52)
        for idx, fr in enumerate((1, 5, 9, 13, 17, 21)):
            x = (idx - 2.5) * 4.2
            bake_snapshot(flop_act, fr, Vector((x, -0.1, 0.0)), top_e, f"f{fr}")

        add_label("Flop_Loop — 3/4 View (Arch Pitch + Flank Roll)", (0.0, -2.9, 0.05), size=0.52)
        for idx, fr in enumerate((1, 5, 9, 13, 17, 21)):
            x = (idx - 2.5) * 4.2
            bake_snapshot(flop_act, fr, Vector((x, -4.7, 0.0)), side34_e, f"f{fr}")

        arm.hide_render = True
        msh.hide_render = True

        bpy.ops.mesh.primitive_plane_add(size=1.0, location=(0.0, -0.2, -3.5))
        bg = bpy.context.active_object
        bg.scale = (34.0, 20.0, 1.0)
        bg_mat = bpy.data.materials.new("MAT_AnimQABackdrop")
        bg_mat.diffuse_color = (0.09, 0.13, 0.19, 1.0)
        bg.data.materials.append(bg_mat)

        cam_d = bpy.data.cameras.new("CAM_AnimQA")
        cam_d.type = "ORTHO"
        cam_d.ortho_scale = 27.5
        cam_o = bpy.data.objects.new("CAM_AnimQA", cam_d)
        cam_o.location = Vector((0.0, -0.2, 16.0))
        strip_col.objects.link(cam_o)

        scene = bpy.context.scene
        scene.camera = cam_o
        scene.render.engine = "BLENDER_WORKBENCH"
        scene.display.shading.light = "STUDIO"
        scene.display.shading.color_type = "TEXTURE"
        scene.render.resolution_x = 1920
        scene.render.resolution_y = 1152
        scene.render.resolution_percentage = 100
        scene.render.image_settings.file_format = "PNG"
        scene.render.filepath = out_path
        bpy.ops.render.render(write_still=True)


# ---------------------------------------------------------------------------
# Master Scene Layout (for .blend Inspection)
# ---------------------------------------------------------------------------

def layout_master_blend(
    hero_pairs: Sequence[Tuple[SpeciesSpec, bpy.types.Object, bpy.types.Object]],
    shadow_pairs: Sequence[Tuple[ShadowGroupSpec, bpy.types.Object, bpy.types.Object]],
) -> None:
    """Space fish cleanly by silhouette group in the saved .blend inspection file."""
    group_rows = {"Oval": 0, "Slender": 1, "Disky": 2, "Bottom": 3}
    group_counts = {"Oval": 0, "Slender": 0, "Disky": 0, "Bottom": 0}
    for spec, arm, _ in hero_pairs:
        r = group_rows[spec.group]
        c = group_counts[spec.group]
        group_counts[spec.group] += 1
        arm.location = Vector((c * 4.5, -r * 5.2, 0.0))

    for idx, (_, arm, _) in enumerate(shadow_pairs):
        arm.location = Vector((idx * 4.5, -4.5 * 5.2, 0.0))


# ---------------------------------------------------------------------------
# Main Pipeline
# ---------------------------------------------------------------------------

def parse_args() -> argparse.Namespace:
    argv = sys.argv
    if "--" in argv:
        argv = argv[argv.index("--") + 1 :]
    else:
        argv = []

    parser = argparse.ArgumentParser(description="Generate 10 Common Fish + 4 Shadow Proxies in headless Blender.")
    parser.add_argument("--species", nargs="*", default=None, help="Optional subset of species Ids to build.")
    parser.add_argument("--meter-scale", action="store_true", help="Export FBX scaled at 0.28 m/stud instead of 1.0 BU/stud.")
    parser.add_argument("--skip-render", action="store_true", help="Skip contact-sheet PNG render.")
    return parser.parse_args(argv)


def main() -> None:
    args = parse_args()
    global_scale = 0.28 if args.meter_scale else 1.0

    # Clean empty scene
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    scene.render.fps = FPS
    scene.unit_settings.system = "NONE"

    atlas = PaletteAtlas()
    mat = atlas.write_png_and_material(PALETTE_PNG_PATH)

    selected_specs = SPECIES_SPECS
    if args.species:
        wanted = set(args.species)
        selected_specs = tuple(s for s in SPECIES_SPECS if s.species_id in wanted)
        if not selected_specs:
            raise ValueError(f"No matching species found for {args.species}")

    col_hero = bpy.data.collections.new("COL_CommonFish_Hero")
    col_shadow = bpy.data.collections.new("COL_CommonFish_Shadows")
    scene.collection.children.link(col_hero)
    scene.collection.children.link(col_shadow)

    manifest: Dict[str, object] = {
        "blender_version": bpy.app.version_string,
        "scale_mode": "0.28 m/stud" if args.meter_scale else "1.0 BU/stud",
        "axes_contract": {
            "blender_forward": "+Y",
            "blender_up": "+Z",
            "roblox_forward": "-Z",
            "roblox_up": "+Y",
            "fbx_axis_forward": "-Z",
            "fbx_axis_up": "Y",
        },
        "bone_hierarchy": list(BONE_NAMES),
        "palette_texture": os.path.relpath(PALETTE_PNG_PATH, SCRIPT_DIR).replace("\\", "/"),
        "hero_fish": [],
        "shadow_proxies": [],
    }

    hero_pairs: List[Tuple[SpeciesSpec, bpy.types.Object, bpy.types.Object]] = []
    for spec in selected_specs:
        mesh_obj, v_lock = build_hero_fish_mesh(spec, atlas, mat)
        col_hero.objects.link(mesh_obj)
        apply_all_transforms([mesh_obj])
        qa = verify_mesh_hygiene(mesh_obj, tri_cap=900)

        arm_obj = build_fish_armature(f"FishRig_{spec.species_id}", spec.length, col_hero)
        apply_all_transforms([arm_obj])
        bind_spine_weights(mesh_obj, arm_obj, spec.length, v_lock)
        nuance = SPECIES_SWIM_NUANCE.get(spec.species_id, 1.0)
        actions_info = create_rotation_only_actions(arm_obj, spec.group, species_nuance=nuance)
        rest_identity = verify_pose_identity(arm_obj)
        assert rest_identity, f"{spec.species_id}: rest pose failed identity check"

        fbx_path = os.path.join(HERO_FBX_DIR, f"Fish_{spec.species_id}.fbx")
        export_rigged_fbx(arm_obj, mesh_obj, fbx_path, global_scale=global_scale)

        hero_pairs.append((spec, arm_obj, mesh_obj))
        manifest["hero_fish"].append({
            "id": spec.species_id,
            "group": spec.group,
            "size_class": spec.size_class,
            "target_length_studs": spec.length,
            "fbx": os.path.relpath(fbx_path, SCRIPT_DIR).replace("\\", "/"),
            "fbx_bytes": os.path.getsize(fbx_path),
            "bones": [b.name for b in arm_obj.data.bones],
            "rest_pose_identity": rest_identity,
            "actions": actions_info,
            "qa": qa,
        })
        print(
            f"[OK] Hero {spec.species_id:8s} ({spec.group:7s}) | "
            f"{qa['triangles']:3d} tris | dims={qa['dimensions_xyz_studs']} | "
            f"fbx={os.path.getsize(fbx_path)} B"
        )

    shadow_pairs: List[Tuple[ShadowGroupSpec, bpy.types.Object, bpy.types.Object]] = []
    for sspec in SHADOW_SPECS:
        mesh_obj, v_lock = build_shadow_proxy_mesh(sspec, atlas, mat)
        col_shadow.objects.link(mesh_obj)
        apply_all_transforms([mesh_obj])
        qa = verify_mesh_hygiene(mesh_obj, tri_cap=180)

        arm_obj = build_fish_armature(f"ShadowRig_{sspec.group_id}", sspec.length, col_shadow)
        apply_all_transforms([arm_obj])
        bind_spine_weights(mesh_obj, arm_obj, sspec.length, v_lock)
        actions_info = create_rotation_only_actions(arm_obj, sspec.group_id, species_nuance=1.0)
        rest_identity = verify_pose_identity(arm_obj)
        assert rest_identity, f"Shadow_{sspec.group_id}: rest pose failed identity check"

        fbx_path = os.path.join(SHADOW_FBX_DIR, f"Shadow_{sspec.group_id}.fbx")
        export_rigged_fbx(arm_obj, mesh_obj, fbx_path, global_scale=global_scale)

        shadow_pairs.append((sspec, arm_obj, mesh_obj))
        manifest["shadow_proxies"].append({
            "group": sspec.group_id,
            "target_length_studs": sspec.length,
            "fbx": os.path.relpath(fbx_path, SCRIPT_DIR).replace("\\", "/"),
            "fbx_bytes": os.path.getsize(fbx_path),
            "bones": [b.name for b in arm_obj.data.bones],
            "rest_pose_identity": rest_identity,
            "actions": actions_info,
            "qa": qa,
        })
        print(
            f"[OK] Shadow_{sspec.group_id:7s}       | "
            f"{qa['triangles']:3d} tris | dims={qa['dimensions_xyz_studs']} | "
            f"fbx={os.path.getsize(fbx_path)} B"
        )

    if not args.skip_render and len(hero_pairs) > 0:
        render_contact_sheet(hero_pairs, shadow_pairs, CONTACT_SHEET_PATH)
        manifest["contact_sheet"] = os.path.relpath(CONTACT_SHEET_PATH, SCRIPT_DIR).replace("\\", "/")
        print(f"[OK] Contact sheet rendered -> {CONTACT_SHEET_PATH}")

    # Purge any stray/unlinked actions so the master .blend holds strictly Swim_Loop + Flop_Loop
    for act in list(bpy.data.actions):
        if act.name not in ("Swim_Loop", "Flop_Loop") or act.users == 0:
            bpy.data.actions.remove(act)
    assert sorted(a.name for a in bpy.data.actions) == ["Flop_Loop", "Swim_Loop"], (
        f"Unexpected actions in master blend: {[a.name for a in bpy.data.actions]}"
    )

    # Configure clean .blend preview: 1..30 timeline, Swim_Loop active & Flop_Loop track muted
    # so pressing Play in Blender previews Swim_Loop cleanly without NLA overlap (FBXs already
    # exported with both NLA tracks unmuted). Disable .blend1 backup clutter.
    scene.frame_start = 1
    scene.frame_end = SWIM_FRAMES
    scene.frame_current = 1
    for _, arm, _ in hero_pairs:
        for tr in arm.animation_data.nla_tracks:
            tr.mute = (tr.name == "Flop_Loop")
    for _, arm, _ in shadow_pairs:
        for tr in arm.animation_data.nla_tracks:
            tr.mute = (tr.name == "Flop_Loop")

    layout_master_blend(hero_pairs, shadow_pairs)
    bpy.context.preferences.filepaths.save_version = 0
    bpy.ops.wm.save_as_mainfile(filepath=BLEND_OUT_PATH)
    manifest["master_blend"] = os.path.relpath(BLEND_OUT_PATH, SCRIPT_DIR).replace("\\", "/")
    manifest["master_blend_actions"] = sorted(a.name for a in bpy.data.actions)

    # Render animation QA strip from the freshly exported Perch FBX (in an isolated temp dir)
    perch_fbx = os.path.join(HERO_FBX_DIR, "Fish_Perch.fbx")
    if not args.skip_render and os.path.exists(perch_fbx):
        render_animation_qa_strip(perch_fbx, ANIM_QA_PATH)
        manifest["animation_qa_strip"] = os.path.relpath(ANIM_QA_PATH, SCRIPT_DIR).replace("\\", "/")
        print(f"[OK] Animation QA strip rendered -> {ANIM_QA_PATH}")

    with open(MANIFEST_OUT_PATH, "w", encoding="utf-8") as f:
        json.dump(manifest, f, indent=2)
    print(f"[OK] Manifest written -> {MANIFEST_OUT_PATH}")
    print(f"[OK] Master blend saved -> {BLEND_OUT_PATH}")


if __name__ == "__main__":
    main()
