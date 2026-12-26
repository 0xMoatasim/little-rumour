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


def build_base_character(name, coat_rgba, pants_rgba, hat_builder, prop_builder=None):
    clear_scene()
    m_coat = make_mat(f"{name}_Coat", coat_rgba, 0.85)
    m_pants = make_mat(f"{name}_Pants", pants_rgba, 0.86)
    m_skin = make_mat("SkinWarm", (0.94, 0.78, 0.66, 1.0), 0.84)
    m_boot = make_mat("BootDark", (0.12, 0.12, 0.14, 1.0), 0.78)
    m_eye = make_mat("EyeGloss", (0.05, 0.06, 0.09, 1.0), 0.15)

    root = bpy.data.objects.new(f"{name}Root", None)
    bpy.context.collection.objects.link(root)
    pelvis = bpy.data.objects.new("Pelvis", None)
    pelvis.location = (0, 0, 0.70)
    pelvis.parent = root
    bpy.context.collection.objects.link(pelvis)

    torso = add_box("Torso", (0, 0, 0.27), (0.48, 0.56, 0.32), m_coat, parent=pelvis)
    for side in (-0.12, 0.12):
        leg = bpy.data.objects.new("Leg_L" if side < 0 else "Leg_R", None)
        leg.location = (side, 0, -0.02)
        leg.parent = pelvis
        bpy.context.collection.objects.link(leg)
        add_cyl(f"Leg_{side}", (0, 0, -0.31), 0.088, 0.62, m_pants, parent=leg)
        add_box(f"Boot_{side}", (0, 0.06, -0.64), (0.14, 0.22, 0.11), m_boot, parent=leg)
    for side in (-0.31, 0.31):
        arm = bpy.data.objects.new("Arm_L" if side < 0 else "Arm_R", None)
        arm.location = (side, 0, 0.46)
        arm.parent = torso
        bpy.context.collection.objects.link(arm)
        add_cyl(f"Arm_{side}", (0, 0, -0.22), 0.075, 0.42, m_coat, parent=arm)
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
    hat_builder(hat)
    if prop_builder:
        prop_builder(torso)
    export_glb(f"{name}.glb", CHAR_DIR)


def build_all_harbor_characters():
    # 1) harbor_admiral.glb (bicorne + gold epaulettes + emerald-red Parrot)
    def adm_hat(h):
        add_box("Bicorne", (0, 0, 0.14), (0.72, 0.24, 0.28), make_mat("AdmNavy", (0.09, 0.14, 0.26, 1.0)), parent=h)
        add_box("Trim", (0, 0, 0.28), (0.68, 0.26, 0.045), make_mat("AdmGold", (0.95, 0.77, 0.22, 1.0), 0.32, 0.65), parent=h)
    def adm_prop(t):
        mg = make_mat("ParrotGreen", (0.14, 0.70, 0.38, 1.0), 0.72)
        mr = make_mat("ParrotRed", (0.86, 0.22, 0.20, 1.0), 0.72)
        add_box("EpL", (-0.30, 0, 0.56), (0.16, 0.18, 0.06), make_mat("AdmG2", (0.95, 0.77, 0.22, 1.0), 0.32, 0.65), parent=t)
        add_box("EpR", (0.30, 0, 0.56), (0.16, 0.18, 0.06), make_mat("AdmG3", (0.95, 0.77, 0.22, 1.0), 0.32, 0.65), parent=t)
        add_sphere("ParrotBody", (-0.32, 0.0, 0.74), (0.09, 0.11, 0.14), mg, parent=t)
        add_sphere("ParrotWing", (-0.25, -0.02, 0.72), (0.04, 0.08, 0.10), mr, parent=t)
    build_base_character("harbor_admiral", (0.09, 0.15, 0.28, 1.0), (0.10, 0.14, 0.22, 1.0), adm_hat, adm_prop)

    # 2) harbor_noodle_chef.glb (white headband + apron + steaming bamboo tray)
    build_base_character(
        "harbor_noodle_chef", (0.80, 0.26, 0.20, 1.0), (0.18, 0.20, 0.24, 1.0),
        lambda h: add_cyl("Headband", (0, 0, 0.02), 0.24, 0.08, make_mat("BandW", (0.94, 0.90, 0.82, 1.0)), parent=h),
        lambda t: add_cyl("Steamer", (0.36, 0.22, 0.05), 0.19, 0.22, make_mat("Bamboo", (0.82, 0.66, 0.40, 1.0)), parent=t),
    )

    # 3) harbor_fisherman.glb (yellow rain slicker + sou'wester hat + fish bucket)
    build_base_character(
        "harbor_fisherman", (0.92, 0.72, 0.14, 1.0), (0.20, 0.28, 0.36, 1.0),
        lambda h: add_cyl("Souwester", (0, 0, 0.08), 0.34, 0.14, make_mat("HatY", (0.92, 0.70, 0.12, 1.0)), parent=h),
        lambda t: add_cyl("FishBucket", (0.36, 0.05, -0.08), 0.14, 0.28, make_mat("BucketT", (0.28, 0.48, 0.60, 1.0)), parent=t),
    )

    # 4) harbor_dockworker.glb (knit beanie + orange cargo vest + crate)
    build_base_character(
        "harbor_dockworker", (0.86, 0.38, 0.14, 1.0), (0.16, 0.22, 0.30, 1.0),
        lambda h: add_sphere("Beanie", (0, 0, 0.06), (0.24, 0.22, 0.18), make_mat("BeanieN", (0.16, 0.24, 0.38, 1.0)), parent=h),
        lambda t: add_box("Crate", (0.0, 0.28, 0.08), (0.38, 0.30, 0.28), make_mat("CrateW", (0.58, 0.40, 0.24, 1.0)), parent=t),
    )

    # 5) harbor_lantern_vendor.glb (teal tunic + bamboo pole with mini glowing lantern)
    build_base_character(
        "harbor_lantern_vendor", (0.12, 0.48, 0.52, 1.0), (0.18, 0.20, 0.26, 1.0),
        lambda h: add_cyl("ConicalHat", (0, 0, 0.12), 0.36, 0.18, make_mat("Straw", (0.84, 0.72, 0.44, 1.0)), parent=h),
        lambda t: (
            add_cyl("Pole", (0.34, 0.0, 0.35), 0.03, 1.2, make_mat("BambooP", (0.58, 0.42, 0.24, 1.0)), parent=t),
            add_sphere("MiniLantern", (0.34, 0.18, 0.72), (0.12, 0.12, 0.16), make_mat("LanG", (0.98, 0.72, 0.20, 1.0), 0.35), parent=t),
        ),
    )

    # 6) harbor_night_shopper.glb (plum evening jacket + glowing handheld lantern)
    build_base_character(
        "harbor_night_shopper", (0.44, 0.22, 0.46, 1.0), (0.14, 0.16, 0.22, 1.0),
        lambda h: add_sphere("HairBun", (0, -0.06, 0.12), (0.16, 0.16, 0.16), make_mat("HairD", (0.16, 0.11, 0.09, 1.0)), parent=h),
        lambda t: add_sphere("HandLantern", (0.34, 0.20, -0.06), (0.11, 0.11, 0.14), make_mat("LanC", (0.96, 0.42, 0.28, 1.0), 0.35), parent=t),
    )

    # 7) harbor_patrol.glb (dark peacoat + peaked cap + amber harbor lantern)
    build_base_character(
        "harbor_patrol", (0.11, 0.16, 0.26, 1.0), (0.09, 0.12, 0.18, 1.0),
        lambda h: add_cyl("PatrolCap", (0, 0, 0.08), 0.26, 0.14, make_mat("CapN", (0.10, 0.15, 0.24, 1.0)), parent=h),
        lambda t: add_cyl("AmberLantern", (0.36, 0.18, -0.06), 0.10, 0.24, make_mat("AmberL", (1.0, 0.72, 0.24, 1.0), 0.25), parent=t),
    )


def build_harbor_props():
    # Striped Harbor Lighthouse
    clear_scene()
    mw = make_mat("LhWhite", (0.88, 0.85, 0.78, 1.0), 0.85)
    mr = make_mat("LhRed", (0.78, 0.20, 0.18, 1.0), 0.84)
    mg = make_mat("LhGlass", (1.0, 0.86, 0.48, 1.0), 0.22)
    root = bpy.data.objects.new("LighthouseRoot", None)
    bpy.context.collection.objects.link(root)
    add_cyl("Base", (0, 0, 2.2), 2.4, 4.4, mw, parent=root)
    add_cyl("Stripe1", (0, 0, 5.6), 2.0, 2.8, mr, parent=root)
    add_cyl("Stripe2", (0, 0, 8.6), 1.65, 3.2, mw, parent=root)
    add_cyl("LanternRoom", (0, 0, 11.2), 1.25, 2.0, mg, parent=root)
    add_cyl("Roof", (0, 0, 13.0), 1.6, 1.6, mr, parent=root)
    export_glb("harbor_lighthouse.glb", HARBOR_DIR)

    # Wooden Fishing Sampan
    clear_scene()
    mw2 = make_mat("SampanWood", (0.48, 0.34, 0.22, 1.0), 0.86)
    mt = make_mat("SampanTrim", (0.78, 0.28, 0.20, 1.0), 0.82)
    root2 = bpy.data.objects.new("SampanRoot", None)
    bpy.context.collection.objects.link(root2)
    add_box("Hull", (0, 0, 0.4), (1.8, 5.2, 0.8), mw2, parent=root2)
    add_box("Canopy", (0, 0.2, 1.25), (1.6, 2.0, 0.85), mt, parent=root2)
    export_glb("harbor_sampan.glb", HARBOR_DIR)


if __name__ == "__main__":
    build_all_harbor_characters()
    build_harbor_props()
    print("=== ALL 7 UNIQUE HARBOR CHARACTERS + LIGHTHOUSE/SAMPAN EXPORTED ===")
