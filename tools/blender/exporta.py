import bpy, sys
args=sys.argv[sys.argv.index("--")+1:]
bpy.ops.wm.open_mainfile(filepath=args[0])
bpy.ops.export_scene.fbx(filepath=args[1],use_selection=False,object_types={'ARMATURE','MESH'},add_leaf_bones=False,bake_anim=False,
 path_mode='COPY',embed_textures=True,mesh_smooth_type='FACE',use_armature_deform_only=False,apply_unit_scale=True,global_scale=1.0)
print("EXPORTADO")
