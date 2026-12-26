import math
import os
import bpy

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
BLEND_DIR = os.path.join(ROOT, "art_source", "blend")
ALPINE_DIR = os.path.join(ROOT, "assets", "models", "alpine")
CHAR_DIR = os.path.join(ROOT, "assets", "models", "characters")
os.makedirs(BLEND_DIR, exist_ok=True)
os.makedirs(ALPINE_DIR, exist_ok=True)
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


def build_alpine_vip():
    clear_scene()
    m_burg = make_mat("VipBurgundy", (0.48, 0.12, 0.18, 1.0), 0.86)
    m_gold = make_mat("VipGold", (0.92, 0.74, 0.22, 1.0), 0.34, 0.65)
    m_green = make_mat("TyroleanGreen", (0.20, 0.38, 0.24, 1.0), 0.86)
    m_feather = make_mat("FeatherCream", (0.95, 0.90, 0.78, 1.0), 0.84)
    m_skin = make_mat("SkinWarm", (0.94, 0.78, 0.66, 1.0), 0.84)
    m_dark = make_mat("BootDark", (0.14, 0.12, 0.11, 1.0), 0.76)
    m_eye = make_mat("EyeGloss", (0.05, 0.06, 0.09, 1.0), 0.15)

    root = bpy.data.objects.new("AlpineVipRoot", None)
    bpy.context.collection.objects.link(root)
    pelvis = bpy.data.objects.new("Pelvis", None)
    pelvis.location = (0, 0, 0.72)
    pelvis.parent = root
    bpy.context.collection.objects.link(pelvis)

    torso = add_box("Torso", (0, 0, 0.28), (0.50, 0.58, 0.32), m_burg, parent=pelvis)
    for side in (-0.13, 0.13):
        leg = bpy.data.objects.new("Leg_L" if side < 0 else "Leg_R", None)
        leg.location = (side, 0, -0.02)
        leg.parent = pelvis
        bpy.context.collection.objects.link(leg)
        add_cyl(f"Leg_{side}", (0, 0, -0.32), 0.095, 0.64, m_dark, parent=leg)
        add_box(f"Boot_{side}", (0, 0.06, -0.66), (0.15, 0.24, 0.12), m_dark, parent=leg)
    for side in (-0.32, 0.32):
        arm = bpy.data.objects.new("Arm_L" if side < 0 else "Arm_R", None)
        arm.location = (side, 0, 0.48)
        arm.parent = torso
        bpy.context.collection.objects.link(arm)
        add_cyl(f"Arm_{side}", (0, 0, -0.22), 0.08, 0.44, m_burg, parent=arm)
        add_sphere(f"Hand_{side}", (0, 0, -0.45), (0.07, 0.07, 0.07), m_skin, parent=arm)

    head = bpy.data.objects.new("HeadPivot", None)
    head.location = (0, 0, 0.56)
    head.parent = torso
    bpy.context.collection.objects.link(head)
    add_sphere("HeadMesh", (0, 0, 0.22), (0.24, 0.22, 0.24), m_skin, parent=head)
    add_sphere("EyeL", (-0.085, 0.21, 0.24), (0.032, 0.025, 0.032), m_eye, parent=head)
    add_sphere("EyeR", (0.085, 0.21, 0.24), (0.032, 0.025, 0.032), m_eye, parent=head)
    bpy.ops.mesh.primitive_torus_add(major_radius=0.065, minor_radius=0.012, location=(0.085, 0.23, 0.24), rotation=(math.pi * 0.5, 0, 0))
    mono = bpy.context.active_object
    mono.name = "GoldMonocle"
    assign_mat(mono, m_gold)
    mono.parent = head

    hat = bpy.data.objects.new("HatPivot", None)
    hat.location = (0, 0, 0.40)
    hat.parent = head
    bpy.context.collection.objects.link(hat)
    add_cyl("HatBrim", (0, 0, 0.03), 0.30, 0.04, m_green, parent=hat)
    add_cyl("HatCrown", (0, 0, 0.14), 0.18, 0.22, m_green, parent=hat)
    add_box("HatFeather", (0.16, 0.0, 0.26), (0.04, 0.09, 0.28), m_feather, rot=(0, 0.4, 0.35), parent=hat)

    export_glb("citizen_alpine_vip.glb", CHAR_DIR)


def build_skier():
    clear_scene()
    m_mustard = make_mat("SkierMustard", (0.88, 0.68, 0.18, 1.0), 0.85)
    m_teal = make_mat("SkierTeal", (0.16, 0.52, 0.58, 1.0), 0.86)
    m_goggle = make_mat("GoggleLens", (0.18, 0.68, 0.88, 1.0), 0.18, 0.35)
    m_skin = make_mat("SkinWarm", (0.94, 0.78, 0.66, 1.0), 0.84)
    m_dark = make_mat("PantDark", (0.16, 0.20, 0.26, 1.0), 0.86)
    m_eye = make_mat("EyeGloss", (0.05, 0.06, 0.09, 1.0), 0.15)

    root = bpy.data.objects.new("SkierRoot", None)
    bpy.context.collection.objects.link(root)
    pelvis = bpy.data.objects.new("Pelvis", None)
    pelvis.location = (0, 0, 0.70)
    pelvis.parent = root
    bpy.context.collection.objects.link(pelvis)
    torso = add_box("Torso", (0, 0, 0.27), (0.48, 0.56, 0.32), m_mustard, parent=pelvis)
    add_box("VestStripe", (0, 0.165, 0.27), (0.48, 0.04, 0.14), m_teal, parent=torso)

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
        add_cyl(f"Arm_{side}", (0, 0, -0.22), 0.075, 0.42, m_teal, parent=arm)
        add_sphere(f"Hand_{side}", (0, 0, -0.44), (0.068, 0.068, 0.068), m_skin, parent=arm)

    head = bpy.data.objects.new("HeadPivot", None)
    head.location = (0, 0, 0.56)
    head.parent = torso
    bpy.context.collection.objects.link(head)
    add_sphere("HeadMesh", (0, 0, 0.22), (0.23, 0.21, 0.23), m_skin, parent=head)
    add_sphere("EyeL", (-0.08, 0.20, 0.23), (0.032, 0.025, 0.032), m_eye, parent=head)
    add_sphere("EyeR", (0.08, 0.20, 0.23), (0.032, 0.025, 0.032), m_eye, parent=head)

    hat = bpy.data.objects.new("HatPivot", None)
    hat.location = (0, 0, 0.38)
    hat.parent = head
    bpy.context.collection.objects.link(hat)
    add_sphere("Beanie", (0, 0, 0.05), (0.24, 0.22, 0.18), m_teal, parent=hat)
    add_sphere("PomPom", (0, 0, 0.23), (0.075, 0.075, 0.075), m_mustard, parent=hat)
    add_box("Goggles", (0, 0.20, -0.02), (0.30, 0.08, 0.09), m_goggle, parent=hat)

    export_glb("citizen_skier.glb", CHAR_DIR)


def build_gondola():
    clear_scene()
    m_red = make_mat("GondolaRed", (0.76, 0.22, 0.18, 1.0), 0.36, 0.15)
    m_cream = make_mat("GondolaCream", (0.92, 0.88, 0.80, 1.0), 0.82)
    m_glass = make_mat("GondolaGlass", (0.30, 0.56, 0.72, 1.0), 0.18, 0.30)
    m_steel = make_mat("SteelArm", (0.28, 0.33, 0.38, 1.0), 0.42, 0.65)
    root = bpy.data.objects.new("GondolaRoot", None)
    bpy.context.collection.objects.link(root)
    add_box("CabinLower", (0, 0, 0.7), (2.2, 2.0, 1.2), m_red, parent=root)
    add_box("CabinUpper", (0, 0, 1.75), (2.15, 1.95, 1.0), m_glass, parent=root)
    add_box("CabinRoof", (0, 0, 2.38), (2.3, 2.1, 0.28), m_cream, parent=root)
    add_cyl("HangerArm", (0, 0, 3.15), 0.10, 1.4, m_steel, parent=root)
    export_glb("cable_car_gondola.glb", ALPINE_DIR)


def build_echo_horn():
    clear_scene()
    m_wood = make_mat("HornWood", (0.58, 0.38, 0.22, 1.0), 0.84)
    m_brass = make_mat("HornBrass", (0.90, 0.72, 0.24, 1.0), 0.30, 0.65)
    root = bpy.data.objects.new("EchoHornRoot", None)
    bpy.context.collection.objects.link(root)
    add_box("StandBase", (0, 0, 0.45), (1.2, 1.2, 0.9), m_wood, parent=root)
    add_cyl("HornTube", (0, 1.5, 1.25), 0.18, 3.4, m_wood, rot=(math.radians(72), 0, 0), parent=root)
    add_cyl("HornBell", (0, 3.2, 1.8), 0.56, 0.65, m_brass, rot=(math.radians(72), 0, 0), parent=root)
    export_glb("alpine_echo_horn.glb", ALPINE_DIR)


def build_cheese_wheel():
    clear_scene()
    m_wax = make_mat("CheeseRedWax", (0.82, 0.18, 0.16, 1.0), 0.42)
    m_label = make_mat("CheeseCream", (0.95, 0.88, 0.68, 1.0), 0.84)
    root = bpy.data.objects.new("CheeseWheelRoot", None)
    bpy.context.collection.objects.link(root)
    add_cyl("Wheel", (0, 0, 0.9), 0.95, 0.68, m_wax, rot=(0, math.pi * 0.5, 0), segs=24, parent=root)
    add_cyl("Label", (0, 0, 0.9), 0.55, 0.72, m_label, rot=(0, math.pi * 0.5, 0), segs=20, parent=root)
    export_glb("cheese_wheel.glb", ALPINE_DIR)


if __name__ == "__main__":
    build_alpine_vip()
    build_skier()
    build_gondola()
    build_echo_horn()
    build_cheese_wheel()
    print("=== ALL ALPINE BLENDER ASSETS EXPORTED ===")
