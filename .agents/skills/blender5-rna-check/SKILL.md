---
name: blender5-rna-check
description: >-
  Use before writing Blender 5.3 bpy geometry, Slotted Action animation, or FBX
  export code, and after Blender raises AttributeError or TypeError.
---

# Blender 5.3 RNA and Enum Checks

Before writing new `bpy` geometry code, Slotted Action animation code, or FBX export code, run lightweight RNA or enum checks against the installed Blender 5.3 executable. Use headless mode with `blender --background --python-expr "..."` to inspect the relevant RNA properties, operators, and enum values before relying on them.

Immediately after any `AttributeError` or `TypeError` from Blender code, run a focused `blender --background --python-expr` check against the installed Blender 5.3 executable to verify the affected RNA property, method, argument, or enum before changing the implementation.

Keep checks small and targeted to the API being used; do not substitute assumptions from another Blender version.
