import math
import os
import bpy

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
BLEND_DIR = os.path.join(ROOT, "art_source", "blend")
AIRPORT_DIR = os.path.join(ROOT, "assets", "models", "airport")
CHAR_DIR = os.path.join(ROOT, "assets", "models", "characters")
os.makedirs(BLEND_DIR, exist_ok=True)
os.makedirs(AIRPORT_DIR, exist_ok=True)
os.makedirs(CHAR_DIR, exist_ok=True)


def clear_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def make_mat(name, rgba, rough=0.85, metal=0.0):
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
    bpy.ops.export_scene.gltf(
        filepath=out_path,
        export_format="GLB",
        export_apply=True,
        export_yup=True,
    )
    print(f"EXPORTED: {out_path}")


def build_captain():
    clear_scene()
    m_navy = make_mat("CaptainNavy", (0.10, 0.16, 0.28, 1.0), 0.84)
    m_gold = make_mat("CaptainGold", (0.94, 0.76, 0.22, 1.0), 0.34, 0.65)
    m_skin = make_mat("SkinWarm", (0.95, 0.80, 0.68, 1.0), 0.82)
    m_white = make_mat("ShirtWhite", (0.96, 0.96, 0.94, 1.0), 0.85)
    m_dark = make_mat("ShoeDark", (0.09, 0.10, 0.13, 1.0), 0.68)
    m_eye = make_mat("EyeGloss", (0.05, 0.06, 0.09, 1.0), 0.15)
    m_mug = make_mat("CoffeeMug", (0.86, 0.36, 0.28, 1.0), 0.42)

    root = bpy.data.objects.new("CaptainRoot", None)
    bpy.context.collection.objects.link(root)

    pelvis = bpy.data.objects.new("Pelvis", None)
    pelvis.location = (0, 0, 0.72)
    pelvis.parent = root
    bpy.context.collection.objects.link(pelvis)

    torso = add_box("Torso", (0, 0, 0.28), (0.48, 0.56, 0.30), m_navy, parent=pelvis)
    add_box("ShirtV", (0, 0.16, 0.44), (0.16, 0.06, 0.18), m_white, parent=torso)
    add_box("TieGold", (0, 0.17, 0.36), (0.06, 0.04, 0.22), m_gold, parent=torso)

    leg_l = bpy.data.objects.new("Leg_L", None)
    leg_l.location = (-0.13, 0, -0.02)
    leg_l.parent = pelvis
    bpy.context.collection.objects.link(leg_l)
    add_cyl("LegLMesh", (0, 0, -0.32), 0.09, 0.64, m_navy, parent=leg_l)
    add_box("ShoeL", (0, 0.06, -0.66), (0.15, 0.24, 0.10), m_dark, parent=leg_l)

    leg_r = bpy.data.objects.new("Leg_R", None)
    leg_r.location = (0.13, 0, -0.02)
    leg_r.parent = pelvis
    bpy.context.collection.objects.link(leg_r)
    add_cyl("LegRMesh", (0, 0, -0.32), 0.09, 0.64, m_navy, parent=leg_r)
    add_box("ShoeR", (0, 0.06, -0.66), (0.15, 0.24, 0.10), m_dark, parent=leg_r)

    arm_l = bpy.data.objects.new("Arm_L", None)
    arm_l.location = (-0.31, 0, 0.48)
    arm_l.parent = torso
    bpy.context.collection.objects.link(arm_l)
    add_cyl("ArmLMesh", (0, 0, -0.22), 0.075, 0.44, m_navy, parent=arm_l)
    add_cyl("StripeL1", (0, 0, -0.34), 0.080, 0.03, m_gold, parent=arm_l)
    add_cyl("StripeL2", (0, 0, -0.39), 0.080, 0.03, m_gold, parent=arm_l)
    add_sphere("HandL", (0, 0, -0.45), (0.07, 0.07, 0.07), m_skin, parent=arm_l)

    arm_r = bpy.data.objects.new("Arm_R", None)
    arm_r.location = (0.31, 0, 0.48)
    arm_r.parent = torso
    bpy.context.collection.objects.link(arm_r)
    add_cyl("ArmRMesh", (0, 0, -0.22), 0.075, 0.44, m_navy, parent=arm_r)
    add_cyl("StripeR1", (0, 0, -0.34), 0.080, 0.03, m_gold, parent=arm_r)
    add_cyl("StripeR2", (0, 0, -0.39), 0.080, 0.03, m_gold, parent=arm_r)
    add_sphere("HandR", (0, 0, -0.45), (0.07, 0.07, 0.07), m_skin, parent=arm_r)

    sock = bpy.data.objects.new("HandPropSocket", None)
    sock.location = (0, 0.06, -0.47)
    sock.parent = arm_r
    bpy.context.collection.objects.link(sock)
    add_cyl("CoffeeMug", (0, 0.05, 0), 0.065, 0.13, m_mug, parent=sock)

    head = bpy.data.objects.new("HeadPivot", None)
    head.location = (0, 0, 0.56)
    head.parent = torso
    bpy.context.collection.objects.link(head)
    add_sphere("HeadMesh", (0, 0, 0.22), (0.24, 0.22, 0.24), m_skin, parent=head)
    add_sphere("EyeL", (-0.085, 0.21, 0.24), (0.032, 0.025, 0.032), m_eye, parent=head)
    add_sphere("EyeR", (0.085, 0.21, 0.24), (0.032, 0.025, 0.032), m_eye, parent=head)
    add_box("Mustache", (0, 0.23, 0.16), (0.16, 0.04, 0.045), m_dark, parent=head)

    hat = bpy.data.objects.new("HatPivot", None)
    hat.location = (0, 0, 0.40)
    hat.parent = head
    bpy.context.collection.objects.link(hat)
    add_cyl("CapBase", (0, 0, 0.05), 0.24, 0.09, m_navy, parent=hat)
    add_cyl("CapTop", (0, -0.02, 0.11), 0.28, 0.08, m_white, parent=hat)
    add_box("CapBadge", (0, 0.24, 0.07), (0.08, 0.03, 0.06), m_gold, parent=hat)
    add_box("CapVisor", (0, 0.22, 0.01), (0.26, 0.14, 0.03), m_dark, rot=(0.22, 0, 0), parent=hat)

    export_glb("citizen_captain.glb", CHAR_DIR)


def build_traveler():
    clear_scene()
    m_teal = make_mat("HoodieTeal", (0.16, 0.56, 0.62, 1.0), 0.86)
    m_pants = make_mat("PantsSlate", (0.22, 0.26, 0.34, 1.0), 0.88)
    m_pillow = make_mat("NeckPillowCoral", (0.90, 0.44, 0.36, 1.0), 0.88)
    m_skin = make_mat("SkinWarm", (0.94, 0.78, 0.66, 1.0), 0.82)
    m_hair = make_mat("HairBrown", (0.28, 0.18, 0.12, 1.0), 0.88)
    m_eye = make_mat("EyeGloss", (0.05, 0.06, 0.09, 1.0), 0.15)
    m_case = make_mat("SuitcaseYellow", (0.94, 0.76, 0.24, 1.0), 0.32, 0.12)
    m_dark = make_mat("DarkHandle", (0.12, 0.14, 0.18, 1.0), 0.65)

    root = bpy.data.objects.new("TravelerRoot", None)
    bpy.context.collection.objects.link(root)

    pelvis = bpy.data.objects.new("Pelvis", None)
    pelvis.location = (0, 0, 0.70)
    pelvis.parent = root
    bpy.context.collection.objects.link(pelvis)

    torso = add_box("Torso", (0, 0, 0.27), (0.46, 0.54, 0.28), m_teal, parent=pelvis)
    bpy.ops.mesh.primitive_torus_add(major_radius=0.17, minor_radius=0.055, location=(0, -0.02, 0.54))
    pillow = bpy.context.active_object
    pillow.name = "NeckPillow"
    assign_mat(pillow, m_pillow)
    pillow.parent = torso

    leg_l = bpy.data.objects.new("Leg_L", None)
    leg_l.location = (-0.12, 0, -0.02)
    leg_l.parent = pelvis
    bpy.context.collection.objects.link(leg_l)
    add_cyl("LegLMesh", (0, 0, -0.31), 0.085, 0.62, m_pants, parent=leg_l)
    add_box("ShoeL", (0, 0.05, -0.64), (0.14, 0.22, 0.10), m_dark, parent=leg_l)

    leg_r = bpy.data.objects.new("Leg_R", None)
    leg_r.location = (0.12, 0, -0.02)
    leg_r.parent = pelvis
    bpy.context.collection.objects.link(leg_r)
    add_cyl("LegRMesh", (0, 0, -0.31), 0.085, 0.62, m_pants, parent=leg_r)
    add_box("ShoeR", (0, 0.05, -0.64), (0.14, 0.22, 0.10), m_dark, parent=leg_r)

    arm_l = bpy.data.objects.new("Arm_L", None)
    arm_l.location = (-0.30, 0, 0.46)
    arm_l.parent = torso
    bpy.context.collection.objects.link(arm_l)
    add_cyl("ArmLMesh", (0, 0, -0.22), 0.07, 0.42, m_teal, parent=arm_l)
    add_sphere("HandL", (0, 0, -0.44), (0.065, 0.065, 0.065), m_skin, parent=arm_l)

    arm_r = bpy.data.objects.new("Arm_R", None)
    arm_r.location = (0.30, 0, 0.46)
    arm_r.parent = torso
    bpy.context.collection.objects.link(arm_r)
    add_cyl("ArmRMesh", (0, 0, -0.22), 0.07, 0.42, m_teal, parent=arm_r)
    add_sphere("HandR", (0, 0, -0.44), (0.065, 0.065, 0.065), m_skin, parent=arm_r)

    sock = bpy.data.objects.new("HandPropSocket", None)
    sock.location = (0.08, 0.04, -0.44)
    sock.parent = arm_r
    bpy.context.collection.objects.link(sock)
    add_box("SuitcaseBody", (0.12, 0.0, -0.22), (0.18, 0.34, 0.46), m_case, parent=sock)
    add_box("SuitcaseHandle", (0.12, 0.0, 0.08), (0.04, 0.14, 0.18), m_dark, parent=sock)

    head = bpy.data.objects.new("HeadPivot", None)
    head.location = (0, 0, 0.56)
    head.parent = torso
    bpy.context.collection.objects.link(head)
    add_sphere("HeadMesh", (0, 0, 0.22), (0.23, 0.21, 0.23), m_skin, parent=head)
    add_sphere("HairCap", (0, -0.04, 0.29), (0.24, 0.23, 0.15), m_hair, parent=head)
    add_sphere("EyeL", (-0.08, 0.20, 0.23), (0.032, 0.025, 0.032), m_eye, parent=head)
    add_sphere("EyeR", (0.08, 0.20, 0.23), (0.032, 0.025, 0.032), m_eye, parent=head)

    hat = bpy.data.objects.new("HatPivot", None)
    hat.location = (0, 0, 0.42)
    hat.parent = head
    bpy.context.collection.objects.link(hat)

    export_glb("citizen_traveler.glb", CHAR_DIR)


def build_jet_airliner():
    clear_scene()
    m_white = make_mat("JetWarmCream", (0.93, 0.91, 0.86, 1.0), 0.34, 0.08)
    m_coral = make_mat("JetCoral", (0.87, 0.34, 0.27, 1.0), 0.34, 0.08)
    m_glass = make_mat("CockpitGlass", (0.12, 0.28, 0.42, 1.0), 0.14, 0.35)
    m_metal = make_mat("EngineMetal", (0.72, 0.76, 0.80, 1.0), 0.32, 0.65)
    m_tire = make_mat("TireDark", (0.10, 0.12, 0.15, 1.0), 0.88)

    root = bpy.data.objects.new("JetAirlinerRoot", None)
    bpy.context.collection.objects.link(root)

    # Rounded fuselage
    add_sphere("Fuselage", (0, 0, 3.0), (1.75, 9.4, 1.85), m_white, segs=28, rings=18, parent=root)
    add_box("StripeL", (-1.68, 0.4, 3.05), (0.12, 13.0, 0.38), m_coral, parent=root)
    add_box("StripeR", (1.68, 0.4, 3.05), (0.12, 13.0, 0.38), m_coral, parent=root)
    add_sphere("Cockpit", (0, 7.6, 3.65), (1.05, 1.45, 0.62), m_glass, segs=18, rings=10, parent=root)

    # Swept wings
    add_box("WingL", (-5.4, 0.2, 2.55), (8.2, 2.4, 0.28), m_white, rot=(0, 0, 0.16), parent=root)
    add_box("WingR", (5.4, 0.2, 2.55), (8.2, 2.4, 0.28), m_white, rot=(0, 0, -0.16), parent=root)
    add_box("WingtipL", (-9.4, -0.45, 2.85), (0.24, 1.2, 0.95), m_coral, parent=root)
    add_box("WingtipR", (9.4, -0.45, 2.85), (0.24, 1.2, 0.95), m_coral, parent=root)

    # Twin engines
    add_cyl("EngineL", (-3.9, 1.25, 1.92), 0.68, 2.4, m_metal, rot=(math.pi * 0.5, 0, 0), parent=root)
    add_cyl("EngineR", (3.9, 1.25, 1.92), 0.68, 2.4, m_metal, rot=(math.pi * 0.5, 0, 0), parent=root)

    # Coral tail fin & horizontal stabilizers
    add_box("TailFin", (0, -7.2, 5.4), (0.34, 3.2, 3.8), m_coral, rot=(-0.28, 0, 0), parent=root)
    add_box("TailWingL", (-2.6, -7.6, 3.3), (4.4, 1.4, 0.22), m_white, rot=(0, 0, 0.14), parent=root)
    add_box("TailWingR", (2.6, -7.6, 3.3), (4.4, 1.4, 0.22), m_white, rot=(0, 0, -0.14), parent=root)

    # Landing gear
    for gx, gy in [(0, 6.2), (-2.2, -0.6), (2.2, -0.6)]:
        add_cyl(f"Strut_{gx}", (gx, gy, 0.95), 0.12, 1.5, m_metal, parent=root)
        add_cyl(f"Wheel_{gx}", (gx, gy, 0.42), 0.42, 0.34, m_tire, rot=(0, math.pi * 0.5, 0), parent=root)

    export_glb("jet_airliner.glb", AIRPORT_DIR)


def build_baggage_tug():
    clear_scene()
    m_yellow = make_mat("TugYellow", (0.95, 0.78, 0.20, 1.0), 0.34, 0.15)
    m_navy = make_mat("TugNavy", (0.14, 0.20, 0.30, 1.0), 0.78)
    m_tire = make_mat("TugTire", (0.10, 0.12, 0.15, 1.0), 0.88)
    m_coral = make_mat("LugCoral", (0.88, 0.36, 0.28, 1.0), 0.38)
    m_teal = make_mat("LugTeal", (0.18, 0.58, 0.64, 1.0), 0.38)

    root = bpy.data.objects.new("BaggageTugRoot", None)
    bpy.context.collection.objects.link(root)

    # Tractor
    add_box("TractorBody", (0, 1.1, 0.78), (1.45, 2.2, 0.88), m_yellow, parent=root)
    add_box("TractorHood", (0, 1.75, 1.12), (1.35, 1.0, 0.46), m_navy, parent=root)
    for wx, wy in [(-0.78, 1.75), (0.78, 1.75), (-0.78, 0.45), (0.78, 0.45)]:
        add_cyl(f"TW_{wx}_{wy}", (wx, wy, 0.34), 0.34, 0.26, m_tire, rot=(0, math.pi * 0.5, 0), parent=root)

    # Trailing luggage cart
    add_box("Hitch", (0, -0.45, 0.52), (0.18, 1.1, 0.12), m_navy, parent=root)
    add_box("CartDeck", (0, -2.15, 0.54), (1.65, 2.4, 0.24), m_navy, parent=root)
    add_box("Suitcase1", (-0.32, -1.75, 0.96), (0.68, 0.82, 0.62), m_coral, parent=root)
    add_box("Suitcase2", (0.36, -2.55, 0.92), (0.62, 0.78, 0.54), m_teal, parent=root)
    for wx, wy in [(-0.84, -1.45), (0.84, -1.45), (-0.84, -2.85), (0.84, -2.85)]:
        add_cyl(f"CW_{wx}_{wy}", (wx, wy, 0.28), 0.28, 0.22, m_tire, rot=(0, math.pi * 0.5, 0), parent=root)

    export_glb("baggage_tug.glb", AIRPORT_DIR)


def build_metal_detector():
    clear_scene()
    m_cream = make_mat("ArchCream", (0.95, 0.92, 0.86, 1.0), 0.82)
    m_teal = make_mat("ArchFoamTeal", (0.20, 0.64, 0.68, 1.0), 0.86)
    m_gold = make_mat("ArchGold", (0.94, 0.76, 0.24, 1.0), 0.35, 0.45)

    root = bpy.data.objects.new("MetalDetectorRoot", None)
    bpy.context.collection.objects.link(root)

    add_box("PillarL", (-1.15, 0, 1.45), (0.52, 0.68, 2.9), m_cream, parent=root)
    add_box("PillarR", (1.15, 0, 1.45), (0.52, 0.68, 2.9), m_cream, parent=root)
    add_box("PadL", (-0.88, 0, 1.45), (0.16, 0.72, 2.7), m_teal, parent=root)
    add_box("PadR", (0.88, 0, 1.45), (0.16, 0.72, 2.7), m_teal, parent=root)
    add_box("TopBar", (0, 0, 3.02), (2.85, 0.74, 0.54), m_cream, parent=root)
    add_box("LightStrip", (0, 0.39, 3.02), (1.85, 0.08, 0.18), m_gold, parent=root)

    export_glb("airport_metal_detector.glb", AIRPORT_DIR)


def build_stylized_suitcase():
    clear_scene()
    m_body = make_mat("SuitcaseCoral", (0.85, 0.36, 0.29, 1.0), 0.38, 0.10)
    m_strap = make_mat("SuitcaseCream", (0.95, 0.92, 0.84, 1.0), 0.78)
    m_dark = make_mat("HandleNavy", (0.11, 0.16, 0.24, 1.0), 0.55, 0.30)
    m_sticker = make_mat("StickerGold", (0.94, 0.76, 0.24, 1.0), 0.45)

    root = bpy.data.objects.new("SuitcaseRoot", None)
    bpy.context.collection.objects.link(root)

    body = add_box("Body", (0, 0, 0.30), (0.84, 0.44, 0.54), m_body, parent=root)
    bpy.context.view_layer.objects.active = body
    bev = body.modifiers.new(name="Bevel", type="BEVEL")
    bev.width = 0.07
    bev.segments = 2

    add_box("StrapL", (-0.22, 0, 0.30), (0.07, 0.46, 0.56), m_strap, parent=root)
    add_box("StrapR", (0.22, 0, 0.30), (0.07, 0.46, 0.56), m_strap, parent=root)
    add_box("Handle", (0, 0, 0.62), (0.30, 0.08, 0.10), m_dark, parent=root)
    add_box("Sticker", (0.04, 0.23, 0.34), (0.16, 0.02, 0.12), m_sticker, rot=(0, 0.22, 0), parent=root)
    export_glb("stylized_suitcase.glb", AIRPORT_DIR)


def build_carousel_hood_tunnel():
    clear_scene()
    m_navy = make_mat("HoodNavy", (0.12, 0.18, 0.28, 1.0), 0.72)
    m_gold = make_mat("HoodGold", (0.92, 0.74, 0.24, 1.0), 0.35, 0.55)
    m_rubber = make_mat("RubberFlap", (0.08, 0.10, 0.14, 1.0), 0.90)

    root = bpy.data.objects.new("HoodTunnelRoot", None)
    bpy.context.collection.objects.link(root)

    hood = add_cyl("HoodArch", (0, 0, 0.95), 1.05, 2.2, m_navy, rot=(math.pi * 0.5, 0, 0), segs=18, parent=root)
    hood.scale = (1.0, 1.0, 0.95)
    add_cyl("TrimFront", (0, 1.12, 0.95), 1.08, 0.14, m_gold, rot=(math.pi * 0.5, 0, 0), segs=18, parent=root)
    for fi in range(5):
        fx = -0.60 + fi * 0.30
        add_box(f"Flap_{fi}", (fx, 1.08, 0.65), (0.24, 0.04, 0.92), m_rubber, parent=root)
    export_glb("carousel_hood_tunnel.glb", AIRPORT_DIR)


def build_slatted_baggage_rack():
    clear_scene()
    m_wood = make_mat("RackOak", (0.52, 0.36, 0.24, 1.0), 0.85)
    m_brass = make_mat("RackBrass", (0.88, 0.70, 0.26, 1.0), 0.32, 0.72)

    root = bpy.data.objects.new("BaggageRackRoot", None)
    bpy.context.collection.objects.link(root)

    for lx in [-0.95, 0.95]:
        for lz in [-0.45, 0.45]:
            add_cyl(f"Leg_{lx}_{lz}", (lx, lz, 0.42), 0.05, 0.84, m_brass, parent=root)
    for sy in [0.24, 0.78]:
        for sz in [-0.36, -0.12, 0.12, 0.36]:
            add_box(f"Slat_{sy}_{sz}", (0, sz, sy), (2.05, 0.16, 0.06), m_wood, parent=root)
    export_glb("slatted_baggage_rack.glb", AIRPORT_DIR)


def build_atc_tower():
    clear_scene()
    m_cream = make_mat("AtcCream", (0.90, 0.88, 0.82, 1.0), 0.84)
    m_teal = make_mat("AtcTeal", (0.16, 0.44, 0.54, 1.0), 0.82)
    m_glass = make_mat("AtcGlass", (0.14, 0.30, 0.44, 1.0), 0.18, 0.35)

    root = bpy.data.objects.new("AtcTowerRoot", None)
    bpy.context.collection.objects.link(root)

    add_cyl("Shaft", (0, 0, 12.0), 1.85, 24.0, m_cream, segs=12, parent=root)
    add_cyl("Collar", (0, 0, 22.8), 2.55, 1.6, m_teal, segs=12, parent=root)
    add_cyl("Cab", (0, 0, 25.0), 3.3, 2.8, m_glass, segs=12, parent=root)
    add_cyl("Roof", (0, 0, 26.8), 3.6, 0.65, m_cream, segs=12, parent=root)
    export_glb("atc_tower.glb", AIRPORT_DIR)


if __name__ == "__main__":
    build_captain()
    build_traveler()
    build_jet_airliner()
    build_baggage_tug()
    build_metal_detector()
    build_stylized_suitcase()
    build_carousel_hood_tunnel()
    build_slatted_baggage_rack()
    build_atc_tower()
    print("=== ALL AIRPORT BLENDER ASSETS EXPORTED ===")
