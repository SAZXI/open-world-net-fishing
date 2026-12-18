# Rigs and delivery

## Inspect and pose

- Identify the rest pose, hierarchy, units, axes, bone roll and actual deform bones. Check object origins and transform order before changing a rig. Preserve the original file.
- FK propagates joint rotations down the chain. IK solves toward a target within reach. Use a pole to define the bend plane and test near full extension, where the plane becomes unstable.
- Normalize skin weights and inspect bends and twists. Weight smoothing can reduce abrupt transitions. Test corrective shapes or alternate skinning where the destination supports them.
- Euler curves can wrap or encounter gimbal lock. Unwrap intended turns. For quaternion interpolation, keep signs consistent and preserve extra turns explicitly when needed.
- Retarget using rest bases and proportions. Matching joint angles alone does not preserve foot or hand contact. Reconcile targets with the destination rig's reach.

## Blender workflow

1. Set frame rate and range. Block poses, then inspect the Dope Sheet and Graph Editor for timing, tangents and overshoot.
2. Keep reusable Actions and inspect NLA influence, strip ranges and any active Action. Check the evaluated result with constraints and drivers enabled.
3. Keep an editable control rig. Bake evaluated transforms onto the export skeleton when the target cannot evaluate constraints. Verify root motion and sample density.
4. Export a copy with the intended hierarchy, axes, units and action selection. Reimport into a clean scene or inspect the destination. Compare timing, rest pose, key poses, contacts and loop seams.
5. Reduce keys only after measuring pose and contact error. Keep source and exported versions separate for revision.

## Avoid

- Applying transforms or changing bone names blindly on a bound rig. Check the effect on skinning and existing actions first.
- Exporting control bones or constraints as though the destination will evaluate them. Verify the actual exported skeleton.
- Assuming FBX import success proves correct deformation. Inspect extreme poses and the imported motion.
- Overwriting approved source actions or claiming a sampled test proves continuous-time constraints.
