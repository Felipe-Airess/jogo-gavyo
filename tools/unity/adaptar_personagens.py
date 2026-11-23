"""Export the Edson chapter's two existing student models for Unity.

Run with Blender 3.6 from any directory:
blender -b -t 2 --python tools/unity/adaptar_personagens.py -- [--revisar]
"""
import argparse
import bmesh
import bpy
import math
import sys
from pathlib import Path
from mathutils import Quaternion, Vector

ROOT = Path(__file__).resolve().parents[2]
SOURCE = ROOT / "godot-3d/capitulo1/assets/definitivos"
OUTPUT = ROOT / "unity-edson/Assets/Edson/Modelos"
REVIEW = ROOT / "work/unity-edson"
CHARACTERS = {
    "ProvisorioEdson": ("passa marcha/passa_marcha_leve.fbx", 1.71, (0, 2, 3, -14, 7)),
    "Miguel": ("miguel/miguel_leve.fbx", 1.76, (0, 1, 2, -11, 7)),
}
SPINE = ("Spine", "Spine1", "Spine2", "Neck", "Head")


def bone(rig, name):
    return rig.pose.bones["mixamorig:" + name]


def rotate(rig, name, degrees, axis=(1, 0, 0)):
    joint = bone(rig, name)
    basis_axis = joint.bone.matrix_local.to_3x3().inverted() @ Vector(axis)
    joint.rotation_mode = 'QUATERNION'
    joint.rotation_quaternion = Quaternion(basis_axis.normalized(), math.radians(degrees))


def skin_coordinates(mesh):
    evaluated = mesh.evaluated_get(bpy.context.evaluated_depsgraph_get())
    return [vertex.co.copy() for vertex in evaluated.data.vertices]


def align_rest(rig, mesh, angles):
    for name, angle in zip(SPINE, angles):
        rotate(rig, name, angle)
    bpy.context.view_layer.update()
    coordinates = skin_coordinates(mesh)
    bpy.context.view_layer.objects.active = rig
    bpy.ops.object.mode_set(mode='POSE')
    bpy.ops.pose.armature_apply(selected=False)
    bpy.ops.object.mode_set(mode='OBJECT')
    for vertex, coordinate in zip(mesh.data.vertices, coordinates):
        vertex.co = coordinate
    mesh.data.update()
    bpy.context.view_layer.update()


def normalize_weights(mesh, rig):
    names = {group.index: group.name for group in mesh.vertex_groups}
    deform = {b.name for b in rig.data.bones if b.use_deform}
    clamped = 0
    deviation = 0.0
    for vertex in mesh.data.vertices:
        groups = [(g.group, g.weight) for g in vertex.groups if g.weight > 1e-6 and names[g.group] in deform]
        if not groups:
            raise ValueError(f"{mesh.name}: vertex {vertex.index} has no deforming weight")
        groups.sort(key=lambda g: g[1], reverse=True)
        clamped += len(groups) > 4
        keep = groups[:4]
        total = sum(weight for _, weight in keep)
        deviation = max(deviation, abs(1 - total))
        old_indices = [g.group for g in vertex.groups]
        for index in old_indices:
            mesh.vertex_groups[index].remove([vertex.index])
        for index, weight in keep:
            mesh.vertex_groups[index].add([vertex.index], weight / total, 'REPLACE')
    print(f"{mesh.name}: {len(mesh.data.vertices)} weighted vertices, {clamped} limited to four, "
          f"maximum pre-normalization deviation {deviation:.5f}", flush=True)


def repair_source_uv(mesh):
    # The source FBX has one collapsed UV edge at the calf, shared by two triangles.
    # Separate it inside the original chart, keeping the adjoining corners together.
    data = mesh.data
    uv = data.uv_layers.active.data
    corner = Vector((.39477539, .37915039))
    loops = [loop.index for loop in data.loops if loop.vertex_index == 2303
             and (uv[loop.index].uv - corner).length < 1e-5]
    if not loops:
        raise ValueError("Source UV changed; inspect the calf seam before exporting")
    faces = [face for face in data.polygons if set(loops).intersection(face.loop_indices)]

    def area(face):
        a, b, c = (uv[index].uv for index in face.loop_indices)
        return (b-a).cross(c-a)

    original = [area(face) for face in faces]
    for offset in ((-.0003,.00045),(.0003,-.00045),(0,.00049),(0,-.00049)):
        for index in loops:
            uv[index].uv = corner + Vector(offset)
        changed = [area(face) for face in faces]
        if all(abs(new) > 1e-10 and (abs(old) <= 1e-10 or old * new > 0)
               for old, new in zip(original, changed)):
            break
    else:
        raise ValueError("Could not repair the calf UV edge without flipping a face")

    geometry = bmesh.new()
    geometry.from_mesh(data)
    bmesh.ops.delete(geometry, geom=[v for v in geometry.verts if not v.link_faces], context='VERTS')
    geometry.to_mesh(data)
    geometry.free()
    data.update()


def scale_to_height(rig, mesh, height):
    points = [mesh.matrix_world @ point for point in skin_coordinates(mesh)]
    minimum = min(point.z for point in points)
    maximum = max(point.z for point in points)
    factor = height / (maximum - minimum)
    rig.scale *= factor
    rig.location.z -= minimum * factor
    bpy.context.view_layer.update()


def summarize_profile(rig):
    hips = rig.matrix_world @ bone(rig, "Hips").head
    neck = rig.matrix_world @ bone(rig, "Neck").head
    head = rig.matrix_world @ bone(rig, "Head").head
    return f"neck–pelvis depth {neck.y-hips.y:+.3f} m, head–neck depth {head.y-neck.y:+.3f} m"


def add_area(name, point, energy, size):
    light = bpy.data.lights.new(name, 'AREA')
    light.energy = energy
    light.shape = 'DISK'
    light.size = size
    lamp = bpy.data.objects.new(name, light)
    bpy.context.collection.objects.link(lamp)
    lamp.location = point
    lamp.rotation_euler = (Vector((0, 0, .9)) - lamp.location).to_track_quat('-Z', 'Y').to_euler()


def render(label, angle, height, wire=False):
    scene = bpy.context.scene
    existing = set(bpy.data.objects)
    camera = bpy.data.objects.new("Review camera", bpy.data.cameras.new("Review camera"))
    scene.collection.objects.link(camera)
    scene.camera = camera
    camera.location = (angle[0], angle[1], height * .52)
    camera.rotation_euler = (Vector((0, 0, height * .51)) - camera.location).to_track_quat('-Z', 'Y').to_euler()
    camera.data.type = 'ORTHO'
    camera.data.ortho_scale = height * 1.12
    scene.render.engine = 'CYCLES'
    scene.cycles.samples = 5
    scene.cycles.use_denoising = True
    scene.render.resolution_x = 480 if label.endswith("_flexao") else 360
    scene.render.resolution_y = 485
    scene.render.resolution_percentage = 100
    scene.world = bpy.data.worlds.new("Neutral review")
    scene.world.use_nodes = True
    scene.world.node_tree.nodes['Background'].inputs['Color'].default_value = (.11,.13,.16,1)
    scene.world.node_tree.nodes['Background'].inputs['Strength'].default_value = .38
    add_area("Key", (2,-3,3), 240, 2)
    add_area("Fill", (-1.5,-1.5,2), 130, 2)
    add_area("Rim", (-1,2,2), 180, 1.5)
    mesh = next(o for o in existing if o.type == 'MESH')
    if wire:
        material = bpy.data.materials.new("Visible triangles")
        material.use_nodes = True
        nodes = material.node_tree.nodes
        edge = nodes.new('ShaderNodeWireframe')
        edge.use_pixel_size = True
        edge.inputs['Size'].default_value = .7
        mix = nodes.new('ShaderNodeMixRGB')
        mix.inputs[1].default_value = (.48,.53,.57,1)
        mix.inputs[2].default_value = (.022,.028,.036,1)
        material.node_tree.links.new(edge.outputs[0], mix.inputs[0])
        material.node_tree.links.new(mix.outputs[0], nodes['Principled BSDF'].inputs['Base Color'])
        original = mesh.data.materials[0]
        mesh.data.materials[0] = material
    scene.render.filepath = str(REVIEW / f"{label}.png")
    bpy.ops.render.render(write_still=True)
    if wire:
        mesh.data.materials[0] = original
    for obj in set(bpy.data.objects) - existing:
        bpy.data.objects.remove(obj, do_unlink=True)


def point_limb(armature, joint, direction):
    world = (armature.matrix_world @ joint.matrix).to_quaternion()
    correction = (world @ Vector((0, 1, 0))).rotation_difference(direction.normalized())
    joint.rotation_quaternion = joint.rotation_quaternion @ world.inverted() @ correction @ world
    bpy.context.view_layer.update()


def relaxed_fingers(armature, side, lateral):
    wrist = bone(armature, side + "Hand").bone.head_local
    index = bone(armature, side + "HandIndex1").bone.head_local
    middle = bone(armature, side + "HandMiddle1").bone.head_local
    pinky = bone(armature, side + "HandPinky1").bone.head_local
    palm = (middle - wrist).cross(index - pinky).normalized()
    if palm.x * lateral > 0:
        palm.negate()
    for digit, amount in (("Index", .79), ("Middle", 1), ("Ring", 1.13), ("Pinky", 1.18)):
        for segment, degrees in enumerate((9, 15, 8), start=1):
            joint = bone(armature, f"{side}Hand{digit}{segment}")
            local_palm = joint.bone.matrix_local.to_quaternion().inverted() @ palm
            axis = Vector((0, 1, 0)).cross(local_palm).normalized()
            joint.rotation_mode = 'QUATERNION'
            joint.rotation_quaternion = Quaternion(axis, math.radians(degrees * amount))
            yield joint


def relaxed_arm(armature, side, lateral, swing):
    upper = bone(armature, side + "Arm")
    forearm = bone(armature, side + "ForeArm")
    pitch = math.radians(-4 + 15 * swing)
    elbow = math.radians(15 + 4 * swing)
    point_limb(armature, upper, Vector((lateral * .19, -math.sin(pitch), -math.cos(pitch))))
    pitch += elbow
    point_limb(armature, forearm, Vector((lateral * .05, -math.sin(pitch), -math.cos(pitch))))
    wrist = bone(armature, side + "Hand")
    wrist.rotation_quaternion = Quaternion().slerp(wrist.rotation_quaternion, .16)
    return (upper, forearm, wrist, *relaxed_fingers(armature, side, lateral))


def retarget_walk(armature, mesh, source, review):
    existing = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=str(source))
    imported = set(bpy.data.objects) - existing
    source_rig = next(obj for obj in imported if obj.type == 'ARMATURE')
    source_data = source_rig.animation_data
    source_data.use_nla = False
    action = next(action for action in bpy.data.actions if action.name.startswith("Walk"))
    source_data.action = action

    aliases = {"Spine1": "Chest", "Spine2": "UpperChest"}
    for side in ("Left", "Right"):
        for old, new in (("UpLeg","UpperLeg"),("Leg","LowerLeg"),("Arm","UpperArm"),
                          ("ForeArm","LowerArm"),("ToeBase","Toes")):
            aliases[side+old] = side+new
    pairs = {}
    for target in armature.pose.bones:
        name = target.name.split(':')[-1]
        origin = source_rig.pose.bones.get(aliases.get(name, name))
        if origin is None:
            continue
        from_rest = (source_rig.matrix_world @ origin.bone.matrix_local).to_quaternion()
        to_rest = (armature.matrix_world @ target.bone.matrix_local).to_quaternion()
        pairs[name] = (origin, target, to_rest.inverted() @ from_rest)

    if len(pairs) < 22:
        raise ValueError("Incomplete mapping from the chapter's Walk clip")
    for obj in imported:
        obj.hide_render = True
    hips_source, hips, basis = pairs["Hips"]
    end = round(action.frame_range[1])
    scene = bpy.context.scene
    scene.render.fps = 24
    scene.frame_start, scene.frame_end = 0, end
    scene.frame_set(0)
    initial = hips_source.location.copy()
    movement_scale = source_rig.matrix_world.to_scale().x / armature.matrix_world.to_scale().x
    world_to_hips = (armature.matrix_world @ hips.bone.matrix_local).to_3x3().inverted()

    curve_limits = {"Hips": .70, "Spine": .46, "Spine1": .40, "Spine2": .42,
                    "Neck": .56, "Head": .80}
    flexion_axes = {
        name: (armature.matrix_world @ pairs[name][1].bone.matrix_local).to_quaternion().inverted()
        @ Vector((1,0,0)) for name in curve_limits
    }
    for frame in range(end + 1):
        scene.frame_set(frame)
        for name, (origin, target, axes) in pairs.items():
            target.rotation_mode = 'QUATERNION'
            rotation = axes @ origin.matrix_basis.to_quaternion() @ axes.inverted()
            if name in flexion_axes:
                axis = flexion_axes[name]
                projection = axis * Vector((rotation.x, rotation.y, rotation.z)).dot(axis)
                twist = Quaternion((rotation.w, *projection)).normalized()
                natural_pitch = Quaternion().slerp(twist, curve_limits[name])
                rotation = rotation @ twist.inverted() @ natural_pitch
            if name in ("LeftShoulder", "RightShoulder"):
                rotation = Quaternion().slerp(rotation, .16)
            target.rotation_quaternion = rotation
            target.keyframe_insert('rotation_quaternion', frame=frame, group=target.name)
        hips.location = basis @ (hips_source.location - initial) * movement_scale
        bpy.context.view_layer.update()
        # The source Walk starts with the left leg forward, so the right arm leads.
        phase = math.cos(math.tau * frame / end)
        for side, lateral in (("Left", 1), ("Right", -1)):
            for joint in relaxed_arm(armature, side, lateral, -lateral * phase):
                joint.keyframe_insert('rotation_quaternion', frame=frame, group=joint.name)
        bpy.context.view_layer.update()
        bottom = min((mesh.matrix_world @ point).z for point in skin_coordinates(mesh))
        # The upper body retains its rest correction. Recenter the source clip on the
        # target sole height; the old Godot skeleton contains a base hip translation.
        hips.location += world_to_hips @ Vector((0,0,-bottom))
        hips.keyframe_insert('location', frame=frame, group=hips.name)

    walk = armature.animation_data.action
    walk.name = "Caminhar"
    for obj in imported:
        bpy.data.objects.remove(obj, do_unlink=True)
    for clip in list(bpy.data.actions):
        if clip != walk:
            bpy.data.actions.remove(clip)
    if review:
        for frame in (0, 8, 16, 24):
            scene.frame_set(frame)
            render(f"Edson_Caminhar_{frame:02}", (2,-2), 1.71)
    scene.frame_set(0)


def export_model(name, source, height, angles, review, walk_source=None):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.fbx(filepath=str(SOURCE / source))
    rig = next(obj for obj in bpy.context.scene.objects if obj.type == 'ARMATURE')
    mesh = next(obj for obj in bpy.context.scene.objects if obj.type == 'MESH')
    rig.name, mesh.name = "Armature", name + "_Malha"
    folder = OUTPUT / name
    folder.mkdir(exist_ok=True, parents=True)
    scale_to_height(rig, mesh, height)
    print(f"{name} before: {summarize_profile(rig)}", flush=True)
    if review:
        render(name + "_01_antes_perfil", (3,0), height)
    align_rest(rig, mesh, angles)
    if name == "ProvisorioEdson":
        repair_source_uv(mesh)
    normalize_weights(mesh, rig)
    print(f"{name} after: {summarize_profile(rig)}", flush=True)
    print(f"{name}: {sum(len(p.vertices)-2 for p in mesh.data.polygons)} triangles", flush=True)
    if review:
        render(name + "_02_depois_perfil", (3,0), height)
        render(name + "_03_depois_frente", (0,-3), height)
        render(name + "_04_depois_costas_wire", (-1,3), height, wire=True)
        rotate(rig, "LeftArm", -35, (0,1,0))
        rotate(rig, "LeftForeArm", 85, (0,0,1))
        rotate(rig, "LeftUpLeg", 62)
        rotate(rig, "LeftLeg", -95)
        render(name + "_05_flexao", (2,-2), height)
        for joint in rig.pose.bones:
            joint.matrix_basis.identity()
        bpy.context.view_layer.update()
    if walk_source:
        retarget_walk(rig, mesh, walk_source, review)
    bpy.ops.export_scene.fbx(filepath=str(folder / f"{name}.fbx"),
                             object_types={'ARMATURE','MESH'}, add_leaf_bones=False,
                             bake_anim=bool(walk_source), bake_anim_use_nla_strips=False,
                             bake_anim_use_all_actions=bool(walk_source), path_mode='COPY', embed_textures=False)


if __name__ == "__main__":
    REVIEW.mkdir(parents=True, exist_ok=True)
    parser = argparse.ArgumentParser()
    parser.add_argument("--revisar", action="store_true")
    parser.add_argument("--caminhada", type=Path, help="GLB with the Walk clip exported from Godot")
    args = parser.parse_args(sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else [])
    for character, model in CHARACTERS.items():
        export_model(character, *model, review=args.revisar,
                     walk_source=args.caminhada if character == "ProvisorioEdson" else None)
