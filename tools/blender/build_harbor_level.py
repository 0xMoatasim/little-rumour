import math
import os
import bpy

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
BLEND_DIR = os.path.join(ROOT, "art_source", "blend")
HARBOR_DIR = os.path.join(ROOT, "assets", "models", "harbor")
CHAR_DIR = os.path.join(ROOT, "assets", "models", "characters")
os.makedirs(BLEND_DIR, exist_ok=True)
os.makedirs(HARBOR_DIR, exist_ok=True)
os.makedirs(CHAR_DIR, exist_ok=True)


def clear_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def make_mat(name, rgba, rough=0.86, metal=0.0):
    m = bpy.data.materials.new(name=name)
    m.use_nodes = True
    bsdf = m.node_tree.nodes.get("Principled BSDF")
    if bsdf:
        bsdf.inputs["Base Color"].default_value = rgba
        bsdf.inputs["Roughness"].default_value = rough
        bsdf.inputs["Metallic"].default_value = metal
    return m


def assign_mat(obj, mat):
    if obj.data.materials:
        obj.data.materials[0] = mat
    else:
        obj.data.materials.append(mat)


def add_box(name, loc, scale, mat, rot=(0, 0, 0), parent=None):
    bpy.ops.mesh.primitive_cube_add(size=1.0, location=loc, rotation=rot)
    o = bpy.context.active_object
    o.name = name
    o.scale = scale
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    assign_mat(o, mat)
    if parent:
        o.parent = parent
    return o


def add_cyl(name, loc, radius, depth, mat, rot=(0, 0, 0), segs=16, parent=None):
    bpy.ops.mesh.primitive_cylinder_add(vertices=segs, radius=radius, depth=depth, location=loc, rotation=rot)
    o = bpy.context.active_object
    o.name = name
    assign_mat(o, mat)
    if parent:
        o.parent = parent
    return o


def add_sphere(name, loc, scale, mat, segs=14, rings=10, parent=None):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=segs, ring_count=rings, radius=1.0, location=loc)
    o = bpy.context.active_object
    o.name = name
    o.scale = scale
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    assign_mat(o, mat)
    if parent:
        o.parent = parent
    return o


def export_glb(filename, out_dir):
    blend_path = os.path.join(BLEND_DIR, filename.replace(".glb", ".blend"))
    bpy.ops.wm.save_as_mainfile(filepath=blend_path)
    out_path = os.path.join(out_dir, filename)
    bpy.ops.export_scene.gltf(filepath=out_path, export_format="GLB", export_apply=True, export_yup=True)
    print(f"EXPORTED: {out_path}")


def build_admiral():
    clear_scene()
    m_navy = make_mat("AdmiralNavy", (0.10, 0.16, 0.28, 1.0), 0.85)
    m_gold = make_mat("AdmiralGold", (0.94, 0.76, 0.22, 1.0), 0.32, 0.68)
    m_skin = make_mat("SkinWarm", (0.94, 0.78, 0.66, 1.0), 0.84)
    m_dark = make_mat("BootDark", (0.12, 0.11, 0.12, 1.0), 0.76)
    m_eye = make_mat("EyeGloss", (0.05, 0.06, 0.09, 1.0), 0.15)
    m_parrot_g = make_mat("ParrotEmerald", (0.14, 0.68, 0.36, 1.0), 0.72)
    m_parrot_r = make_mat("ParrotRed", (0.86, 0.24, 0.20, 1.0), 0.72)

    root = bpy.data.objects.new("AdmiralRoot", None)
    bpy.context.collection.objects.link(root)
    pelvis = bpy.data.objects.new("Pelvis", None)
    pelvis.location = (0, 0, 0.72)
    pelvis.parent = root
    bpy.context.collection.objects.link(pelvis)

    torso = add_box("Torso", (0, 0, 0.28), (0.52, 0.58, 0.34), m_navy, parent=pelvis)
    add_box("GoldEpauletteL", (-0.30, 0, 0.56), (0.16, 0.18, 0.06), m_gold, parent=torso)
    add_box("GoldEpauletteR", (0.30, 0, 0.56), (0.16, 0.18, 0.06), m_gold, parent=torso)
    add_box("GoldChestBraid", (0, 0.18, 0.34), (0.34, 0.04, 0.22), m_gold, parent=torso)

    # Cheeky emerald-red Parrot perched on left shoulder
    parrot = bpy.data.objects.new("ParrotPivot", None)
    parrot.location = (-0.32, 0.0, 0.68)
    parrot.parent = torso
    bpy.context.collection.objects.link(parrot)
    add_sphere("ParrotBody", (0, 0, 0.08), (0.09, 0.11, 0.14), m_parrot_g, parent=parrot)
    add_sphere("ParrotWing", (0.06, -0.02, 0.06), (0.04, 0.08, 0.10), m_parrot_r, parent=parrot)
    add_box("ParrotBeak", (0, 0.12, 0.14), (0.05, 0.08, 0.05), m_gold, parent=parrot)

    for side in (-0.13, 0.13):
        leg = bpy.data.objects.new("Leg_L" if side < 0 else "Leg_R", None)
        leg.location = (side, 0, -0.02)
        leg.parent = pelvis
        bpy.context.collection.objects.link(leg)
        add_cyl(f"Leg_{side}", (0, 0, -0.32), 0.095, 0.64, m_dark, parent=leg)
        add_box(f"Boot_{side}", (0, 0.06, -0.66), (0.15, 0.24, 0.12), m_dark, parent=leg)
    for side in (-0.34, 0.34):
        arm = bpy.data.objects.new("Arm_L" if side < 0 else "Arm_R", None)
        arm.location = (side, 0, 0.48)
        arm.parent = torso
        bpy.context.collection.objects.link(arm)
        add_cyl(f"Arm_{side}", (0, 0, -0.22), 0.08, 0.44, m_navy, parent=arm)
        add_sphere(f"Hand_{side}", (0, 0, -0.45), (0.07, 0.07, 0.07), m_skin, parent=arm)

    head = bpy.data.objects.new("HeadPivot", None)
    head.location = (0, 0, 0.56)
    head.parent = torso
    bpy.context.collection.objects.link(head)
    add_sphere("HeadMesh", (0, 0, 0.22), (0.24, 0.22, 0.24), m_skin, parent=head)
    add_sphere("EyeL", (-0.085, 0.21, 0.24), (0.032, 0.025, 0.032), m_eye, parent=head)
    add_sphere("EyeR", (0.085, 0.21, 0.24), (0.032, 0.025, 0.032), m_eye, parent=head)

    hat = bpy.data.objects.new("HatPivot", None)
    hat.location = (0, 0, 0.42)
    hat.parent = head
    bpy.context.collection.objects.link(hat)
    add_box("BicorneMain", (0, 0, 0.12), (0.72, 0.24, 0.28), m_navy, parent=hat)
    add_box("BicorneTrim", (0, 0.0, 0.26), (0.68, 0.26, 0.045), m_gold, parent=hat)
    add_sphere("BicorneCockade", (0, 0.14, 0.12), (0.06, 0.025, 0.06), m_gold, parent=hat)

    export_glb("citizen_admiral.glb", CHAR_DIR)


def build_stall_chef():
    clear_scene()
    m_apron = make_mat("ChefApron", (0.90, 0.85, 0.74, 1.0), 0.86)
    m_shirt = make_mat("ChefRed", (0.78, 0.28, 0.22, 1.0), 0.85)
    m_bamboo = make_mat("Bamboo", (0.82, 0.68, 0.42, 1.0), 0.86)
    m_skin = make_mat("SkinWarm", (0.94, 0.78, 0.66, 1.0), 0.84)
    m_dark = make_mat("PantDark", (0.18, 0.20, 0.24, 1.0), 0.86)
    m_eye = make_mat("EyeGloss", (0.05, 0.06, 0.09, 1.0), 0.15)

    root = bpy.data.objects.new("StallChefRoot", None)
    bpy.context.collection.objects.link(root)
    pelvis = bpy.data.objects.new("Pelvis", None)
    pelvis.location = (0, 0, 0.70)
    pelvis.parent = root
    bpy.context.collection.objects.link(pelvis)
    torso = add_box("Torso", (0, 0, 0.27), (0.48, 0.56, 0.32), m_shirt, parent=pelvis)
    add_box("ApronFront", (0, 0.17, 0.12), (0.40, 0.04, 0.52), m_apron, parent=torso)

    for side in (-0.12, 0.12):
        leg = bpy.data.objects.new("Leg_L" if side < 0 else "Leg_R", None)
        leg.location = (side, 0, -0.02)
        leg.parent = pelvis
        bpy.context.collection.objects.link(leg)
        add_cyl(f"Leg_{side}", (0, 0, -0.31), 0.088, 0.62, m_dark, parent=leg)
        add_box(f"Boot_{side}", (0, 0.06, -0.64), (0.14, 0.22, 0.11), m_dark, parent=leg)
    for side in (-0.31, 0.31):
        arm = bpy.data.objects.new("Arm_L" if side < 0 else "Arm_R", None)
        arm.location = (side, 0, 0.46)
        arm.parent = torso
        bpy.context.collection.objects.link(arm)
        add_cyl(f"Arm_{side}", (0, 0, -0.22), 0.075, 0.42, m_shirt, parent=arm)
        add_sphere(f"Hand_{side}", (0, 0, -0.44), (0.068, 0.068, 0.068), m_skin, parent=arm)
    # Bamboo steamer basket in right hand
    add_cyl("SteamerBasket", (0.34, 0.22, 0.05), 0.18, 0.20, m_bamboo, parent=torso)

    head = bpy.data.objects.new("HeadPivot", None)
    head.location = (0, 0, 0.56)
    head.parent = torso
    bpy.context.collection.objects.link(head)
    add_sphere("HeadMesh", (0, 0, 0.22), (0.23, 0.21, 0.23), m_skin, parent=head)
    add_sphere("EyeL", (-0.08, 0.20, 0.23), (0.032, 0.025, 0.032), m_eye, parent=head)
    add_sphere("EyeR", (0.08, 0.20, 0.23), (0.032, 0.025, 0.032), m_eye, parent=head)

    hat = bpy.data.objects.new("HatPivot", None)
    hat.location = (0, 0, 0.34)
    hat.parent = head
    bpy.context.collection.objects.link(hat)
    add_cyl("Headband", (0, 0, 0.02), 0.24, 0.08, m_shirt, parent=hat)

    export_glb("citizen_stall_chef.glb", CHAR_DIR)


def build_tugboat():
    clear_scene()
    m_red = make_mat("TugRed", (0.80, 0.22, 0.18, 1.0), 0.52)
    m_cream = make_mat("TugCream", (0.94, 0.89, 0.78, 1.0), 0.78)
    m_brass = make_mat("TugBrass", (0.92, 0.74, 0.24, 1.0), 0.30, 0.68)
    m_dark = make_mat("TugTire", (0.14, 0.16, 0.20, 1.0), 0.88)
    root = bpy.data.objects.new("TugboatRoot", None)
    bpy.context.collection.objects.link(root)
    add_box("Hull", (0, 0, 0.9), (4.2, 8.6, 1.8), m_red, parent=root)
    add_box("Deck", (0, 0, 1.9), (3.8, 7.8, 0.25), m_cream, parent=root)
    add_box("Wheelhouse", (0, -0.6, 3.0), (2.4, 2.8, 2.0), m_cream, parent=root)
    add_box("WheelRoof", (0, -0.6, 4.1), (2.7, 3.1, 0.24), m_red, parent=root)
    add_cyl("Smokestack", (0, -2.6, 3.6), 0.42, 2.2, m_dark, parent=root)
    add_cyl("Foghorn", (0.0, 0.8, 4.5), 0.26, 0.9, m_brass, rot=(math.radians(82), 0, 0), parent=root)
    export_glb("harbor_tugboat.glb", HARBOR_DIR)


def build_harbor_crane():
    clear_scene()
    m_yellow = make_mat("CraneSaffron", (0.90, 0.68, 0.16, 1.0), 0.46, 0.25)
    m_navy = make_mat("CraneNavy", (0.12, 0.18, 0.28, 1.0), 0.68, 0.30)
    m_crate = make_mat("CrateTeal", (0.16, 0.52, 0.58, 1.0), 0.82)
    root = bpy.data.objects.new("CraneRoot", None)
    bpy.context.collection.objects.link(root)
    add_box("Base", (0, 0, 1.2), (3.2, 3.2, 2.4), m_navy, parent=root)
    add_box("Mast", (0, 0, 6.2), (1.1, 1.1, 8.2), m_yellow, parent=root)
    add_box("Boom", (0, 3.6, 10.0), (0.85, 8.8, 0.85), m_yellow, parent=root)
    add_box("Cable", (0, 7.2, 7.6), (0.14, 0.14, 4.4), m_navy, parent=root)
    add_box("Crate", (0, 7.2, 4.9), (1.8, 1.8, 1.4), m_crate, parent=root)
    export_glb("harbor_crane.glb", HARBOR_DIR)


def build_lantern_archway():
    clear_scene()
    m_red = make_mat("ArchVermilion", (0.78, 0.20, 0.16, 1.0), 0.72)
    m_gold = make_mat("ArchGold", (0.94, 0.76, 0.24, 1.0), 0.35, 0.55)
    root = bpy.data.objects.new("LanternArchRoot", None)
    bpy.context.collection.objects.link(root)
    add_cyl("PillarL", (-4.4, 0, 4.0), 0.42, 8.0, m_red, parent=root)
    add_cyl("PillarR", (4.4, 0, 4.0), 0.42, 8.0, m_red, parent=root)
    add_box("CrossBeam", (0, 0, 7.2), (10.4, 0.9, 0.85), m_red, parent=root)
    add_box("TopRoof", (0, 0, 8.2), (11.8, 1.4, 0.55), m_gold, parent=root)
    export_glb("lantern_archway.glb", HARBOR_DIR)


if __name__ == "__main__":
    build_admiral()
    build_stall_chef()
    build_tugboat()
    build_harbor_crane()
    build_lantern_archway()
    print("=== ALL HARBOR BLENDER ASSETS EXPORTED ===")
