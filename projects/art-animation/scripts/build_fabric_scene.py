"""Set up genuine Blender cloth on the original, unscaled pixel artwork.

Execute in Blender with __file__ set to this script. The saved v1 source is
retained; this creates a separate fabric v2 scene. Advance frames sequentially.
"""
from pathlib import Path
import math
import bpy
from mathutils import Vector

ROOT = Path(__file__).resolve().parents[1]
CACHE = ROOT / '.cache/fabric-physics'
DEST = ROOT / 'source/characters/red-mage-fabric-v2.blend'
TEXTURES = ROOT / 'exports/characters/red-mage-pixel-rig-v1/textures'

# This baseline is the unchanged v1 mesh saved before rejected cape stretching.
with bpy.data.libraries.load(str(CACHE / 'baseline.blend')) as (source, target):
    target.scenes = list(source.scenes)
scene = target.scenes[0]
scene.name = 'Red Mage | Fabric Physics v2'
bpy.context.window.scene = scene
scene.frame_start, scene.frame_end = 1, 180
scene.render.fps = 60
scene.gravity = (0, -2.0, 0)
scene['method'] = 'Blender CLOTH modifiers, neck/band/waist pins, body collisions and WIND'
scene['status'] = 'Physics study; no stretched source pixels or cloth bone animation'
scene.frame_set(1)
rig = next(o for o in scene.objects if o.type == 'ARMATURE')
rig.animation_data_clear()
for bone in rig.pose.bones:
    bone.location = (0, 0, 0)
    bone.rotation_euler = (0, 0, 0)
rig.hide_set(True)

materials = {}
for name in ('cape', 'body', 'legs', 'head'):
    image = bpy.data.images.load(str(TEXTURES / f'{name}.png'), check_existing=False)
    image.pack()
    material = bpy.data.materials.new('Aseprite fabric ' + name)
    material.use_nodes = True
    nodes = material.node_tree.nodes
    nodes.clear()
    texture = nodes.new('ShaderNodeTexImage')
    texture.image = image
    texture.interpolation = 'Closest'
    emission = nodes.new('ShaderNodeEmission')
    output = nodes.new('ShaderNodeOutputMaterial')
    material.node_tree.links.new(texture.outputs['Color'], emission.inputs[0])
    material.node_tree.links.new(emission.outputs[0], output.inputs['Surface'])
    materials[name] = material

cloths = []
for obj in scene.objects:
    if obj.type != 'MESH':
        continue
    part = obj.get('part')
    if not part:
        continue
    if obj.data.shape_keys:
        obj.data.shape_keys.animation_data_clear()
        for key in obj.data.shape_keys.key_blocks:
            key.value = 0
    obj.modifiers.clear()
    # Native mesh shape and source pixel positions are unchanged.
    texture_name = ('legs' if part.startswith('leg_') else 'body' if part.startswith('arm_')
                    else 'head' if part == 'head_hat' else part)
    obj.data.materials.clear()
    obj.data.materials.append(materials[texture_name])
    for polygon in obj.data.polygons:
        polygon.material_index = 0
    uv = obj.data.uv_layers.new(name='Aseprite pixels')
    for loop in obj.data.loops:
        v = obj.data.vertices[loop.vertex_index].co
        uv.data[loop.index].uv = ((v.x*100+70)/128, 1-(119-v.y*100)/128)
    # Separation in depth is invisible to the orthographic sprite camera.
    obj.location.z = .10 if part == 'cape' else .13 if part == 'head_hat' else .08
    if part not in ('cape', 'head_hat', 'body', 'arm_near', 'arm_far'):
        continue
    pins = obj.vertex_groups.new(name='Fabric attachments')
    free = []
    for vertex in obj.data.vertices:
        x, y = vertex.co.x*100+70, 119-vertex.co.y*100
        if part == 'cape':
            pinned = math.hypot(x-62, y-79) < 6
        elif part == 'head_hat':
            pinned = not (x < 52 and y < 48)
        elif part.startswith('arm_'):
            pinned = True  # Tiny cutout sleeves lack enough free surface to simulate safely.
        else:
            pinned = y < 96 or x < 62 or x > 84
        if pinned:
            pins.add([vertex.index], 1, 'REPLACE')
        else:
            free.append(vertex.index)
    if not free:
        continue
    cloth = obj.modifiers.new('Fabric physics', 'CLOTH')
    settings = cloth.settings
    settings.vertex_group_mass = pins.name
    settings.quality = 10
    settings.mass = .003
    settings.gravity = (0, -2.0, 0)
    settings.air_damping = 3
    settings.tension_stiffness = 500
    settings.compression_stiffness = 500
    settings.shear_stiffness = 300
    settings.bending_stiffness = .5 if part == 'cape' else 2
    settings.tension_damping = 15
    settings.compression_damping = 15
    settings.shear_damping = 15
    settings.bending_damping = 2
    settings.pin_stiffness = 1
    collision = cloth.collision_settings
    collision.use_collision = True
    collision.distance_min = .002
    collision.collision_quality = 4
    collision.use_self_collision = part == 'cape'
    collision.self_distance_min = .002
    cloth.point_cache.frame_start, cloth.point_cache.frame_end = 1, 180
    obj['simulated_free_vertices'] = len(free)
    cloths.append(obj)

# Body volumes supply real collision surfaces without altering the sprite.
colliders = bpy.data.collections.new('Fabric body collisions')
scene.collection.children.link(colliders)
for name, location, scale in [
    ('Torso', (0, .35, -.035), (.10, .14, .075)),
    ('Head', (.05, .57, -.025), (.10, .10, .08)),
    ('Rear shin', (-.14, .09, -.025), (.055, .09, .075)),
    ('Front shin', (.12, .09, -.025), (.055, .09, .075)),
]:
    bpy.ops.mesh.primitive_uv_sphere_add(segments=16, ring_count=8, location=location)
    collider = bpy.context.object
    collider.name = 'Collision | ' + name
    collider.scale = scale
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    for collection in list(collider.users_collection):
        collection.objects.unlink(collider)
    colliders.objects.link(collider)
    collider.modifiers.new('Cloth body collider', 'COLLISION')
    collider.collision.thickness_outer = .003
    collider.hide_render = True
    collider.display_type = 'WIRE'
for obj in cloths:
    obj.modifiers[-1].collision_settings.collection = colliders

wind = bpy.data.objects.new('Wind | Cloth gust', None)
scene.collection.objects.link(wind)
wind.empty_display_type = 'SINGLE_ARROW'
bpy.context.view_layer.objects.active = wind
wind.select_set(True)
bpy.ops.object.forcefield_toggle()
assert 'WIND' in [i.identifier for i in wind.field.bl_rna.properties['type'].enum_items]
wind.field.type = 'WIND'
wind.rotation_euler = Vector((-1, .2, 1)).to_track_quat('Z', 'Y').to_euler()
wind.field.noise = .3
for frame, strength in [(1, 0), (40, 0), (65, 12), (90, 22), (120, 5), (150, 0), (180, 0)]:
    wind.field.strength = strength
    wind.field.keyframe_insert('strength', frame=frame)
scene.frame_set(1)
for screen in bpy.data.screens:
    for area in screen.areas:
        if area.type == 'VIEW_3D':
            area.spaces.active.overlay.show_overlays = False
            area.spaces.active.region_3d.view_perspective = 'CAMERA'
            area.spaces.active.shading.type = 'MATERIAL'
bpy.context.view_layer.update()
print('CLOTH surfaces:', [(o.name, o.get('simulated_free_vertices')) for o in cloths])
print('Wind and body collisions created. Advance frames sequentially from 1.')
