"""Check the portable baked bounce against the restitution model."""
import bpy
import math

scene = bpy.context.scene
results = []
for name,expected in (('Ball e 0.2',.2),('Ball e 0.8',.8)):
    ball = bpy.data.objects[name]
    heights = []
    for frame in range(1,101):
        scene.frame_set(frame)
        heights.append(ball.evaluated_get(bpy.context.evaluated_depsgraph_get()).matrix_world.translation.z)
    hit = next(i for i in range(1,99) if heights[i]<heights[i-1] and heights[i+1]>heights[i])
    top = next(i for i in range(hit+1,99) if heights[i]>=heights[i-1] and heights[i+1]<heights[i])
    effective = math.sqrt(max(0,(heights[top]-.25)/1.75))
    assert abs(effective-expected)<.1,(name,effective)
    results.append((name,hit+1,heights[top],effective))
print('IMPACT VERIFIED',results)
