"""Named surface finishes for the fifteen fishing nets."""

# Rim, fittings, thread, highlight and shadow in sRGB.
PALETTES = {
    "Twine": ("B76B2B", "D49448", "E4AE66", "FFE0A1", "603714"),
    "Rope": ("14658A", "C48538", "81CAD1", "FFE1A0", "173F56"),
    "Reed": ("498331", "82A73A", "B8DA68", "EEDC83", "264B24"),
    "Bamboo": ("819C25", "B5A43A", "C7DA54", "F6D47B", "465B1C"),
    "Iron": ("394852", "617480", "91A6AE", "D3D6CC", "202A31"),
    "Steel": ("356586", "668FA4", "94C5DD", "D5EFF3", "263F55"),
    "Silver": ("819DAE", "B1C4CF", "D2E5E9", "F7F2DF", "465D70"),
    "LanternNet": ("A64E1E", "CB7826", "F0A338", "FFE094", "662F19"),
    "NightNet": ("44377F", "6750A0", "A19BE7", "D7BFFF", "252047"),
    "TideNet": ("087E88", "249E9E", "55C9BF", "B0F1DA", "124A5A"),
    "BubbleNet": ("168FA4", "55B9C8", "88DDE0", "D8F9EA", "205B78"),
    "MagnetNet": ("A92E46", "76253B", "DF7780", "6BC9D7", "531B30"),
    "StormNet": ("214D9B", "456CBD", "85A9F0", "F0C363", "26396A"),
    "ChainNet": ("675039", "94734D", "C39C70", "EAC58A", "39322D"),
    "GoldenNet": ("B9750B", "DA9820", "F2BC42", "FFE18A", "78420D"),
}


def linear(v):
    v /= 255
    return v / 12.92 if v < .04045 else ((v + .055) / 1.055) ** 2.4


def color(hex_value):
    return tuple(linear(int(hex_value[i:i+2], 16)) for i in (0, 2, 4)) + (1,)


def mix(a, b, t):
    return tuple(x*(1-t)+y*t for x, y in zip(a, b))


def configure(mat, name):
    import bpy
    rim, binding, thread, accent, dark = map(color, PALETTES[name])
    roles = {
        "rim": rim, "binding": binding, "thread": thread, "accent": accent,
        "dark": dark, "seal": mix(dark, rim, .18),
        "threadShade": mix(thread, dark, .17),
        "spoke": mix(binding, thread, .45), "motif": mix(binding, thread, .55),
        "sideInlay": mix(dark, rim, .38), "sideBand": mix(binding, rim, .55),
    }
    role = mat.name.split(" | ")[-1]
    base = roles[role]
    mat.diffuse_color = base
    mat.use_nodes = True
    nodes, links = mat.node_tree.nodes, mat.node_tree.links
    nodes.clear()
    out = nodes.new("ShaderNodeOutputMaterial")
    shader = nodes.new("ShaderNodeBsdfPrincipled")
    links.new(shader.outputs["BSDF"], out.inputs["Surface"])
    shader.inputs["Base Color"].default_value = base
    metals = {"Iron", "Steel", "Silver", "ChainNet", "GoldenNet"}
    metal = name in metals or (name == "LanternNet" and role in {"rim", "binding", "accent"})
    wood = (name in {"Reed", "Bamboo"} and role in {"rim", "binding", "accent", "spoke"}
            or name == "Rope" and role in {"binding", "accent"})
    enamel = name == "MagnetNet" and role in {"rim", "binding", "accent"}
    shader.inputs["Metallic"].default_value = .72 if metal else 0
    shader.inputs["Roughness"].default_value = (.43 if name in {"Iron", "Silver"} else .34) if metal else .62 if wood else .74
    shader.inputs["Specular IOR Level"].default_value = .38 if metal else .23
    if enamel:
        shader.inputs["Metallic"].default_value = .35
        shader.inputs["Roughness"].default_value = .36
        shader.inputs["Coat Weight"].default_value = .18
        shader.inputs["Coat Roughness"].default_value = .38
    coord = nodes.new("ShaderNodeTexCoord")
    scale = nodes.new("ShaderNodeVectorMath")
    scale.operation = "MULTIPLY"
    scale.inputs[1].default_value = (2, 18, 9) if wood else (2, 8, 4) if metal else (1, 1, 1)
    links.new(coord.outputs["Object"], scale.inputs[0])
    noise = nodes.new("ShaderNodeTexNoise")
    noise.inputs["Scale"].default_value = 3 if wood else 12 if metal else 65
    noise.inputs["Detail"].default_value = 3
    links.new(scale.outputs["Vector"], noise.inputs["Vector"])
    ramp = nodes.new("ShaderNodeValToRGB")
    ramp.color_ramp.elements[0].position = .18
    ramp.color_ramp.elements[0].color = mix(base, dark, .26 if wood else .16)
    ramp.color_ramp.elements[1].position = .82
    ramp.color_ramp.elements[1].color = mix(base, accent, .16 if wood else .09)
    links.new(noise.outputs["Fac"], ramp.inputs["Fac"])
    links.new(ramp.outputs["Color"], shader.inputs["Base Color"])
    bump = nodes.new("ShaderNodeBump")
    bump.inputs["Strength"].default_value = .18 if wood else .10 if metal else .16
    bump.inputs["Distance"].default_value = .008 if wood else .003
    links.new(noise.outputs["Fac"], bump.inputs["Height"])
    links.new(bump.outputs["Normal"], shader.inputs["Normal"])
    if name in {"NightNet", "BubbleNet", "TideNet"}:
        layer = nodes.new("ShaderNodeLayerWeight")
        tint = nodes.new("ShaderNodeValToRGB")
        tint.color_ramp.elements[0].color = mix(base, accent, .32)
        tint.color_ramp.elements[1].color = mix(base, dark, .15)
        links.new(layer.outputs["Facing"], tint.inputs["Fac"])
        blend = nodes.new("ShaderNodeMixRGB")
        blend.inputs[0].default_value = .38
        links.new(ramp.outputs["Color"], blend.inputs[1])
        links.new(tint.outputs["Color"], blend.inputs[2])
        links.new(blend.outputs[0], shader.inputs["Base Color"])
        shader.inputs["Metallic"].default_value = .23
        shader.inputs["Roughness"].default_value = .4
    if name == "LanternNet" and role == "accent":
        shader.inputs["Emission Color"].default_value = accent
        shader.inputs["Emission Strength"].default_value = .22
