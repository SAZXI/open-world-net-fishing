"""Smooth the cached surface for review, preserving the simulation cache."""
import sys
from pathlib import Path
import bpy


def finish(domain, source):
    group = bpy.data.node_groups.new("Liquid surface shading", "GeometryNodeTree")
    group.interface.new_socket(name="Geometry", in_out="INPUT", socket_type="NodeSocketGeometry")
    group.interface.new_socket(name="Geometry", in_out="OUTPUT", socket_type="NodeSocketGeometry")
    start = group.nodes.new("NodeGroupInput")
    smooth = group.nodes.new("GeometryNodeSetShadeSmooth")
    smooth.inputs["Shade Smooth"].default_value = True
    end = group.nodes.new("NodeGroupOutput")
    group.links.new(start.outputs["Geometry"], smooth.inputs["Mesh"])
    group.links.new(smooth.outputs["Mesh"], end.inputs["Geometry"])
    modifier = domain.modifiers.new("Smooth surface shading", "NODES")
    modifier.node_group = group
    source.hide_set(True)


if __name__ == "__main__":
    assert Path(bpy.data.filepath).name == "liquid_dam_study.blend"
    domain = bpy.data.objects["Liquid domain | baked surface"]
    assert "Smooth surface shading" not in domain.modifiers
    finish(domain, bpy.data.objects["Initial water volume | geometry flow"])
    bpy.context.preferences.filepaths.save_version = 0
    bpy.ops.wm.save_as_mainfile(filepath=bpy.data.filepath)
