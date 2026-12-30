# Builds art/lamplighter.glb from briefs/characters/lamplighter.md and briefs/animations/lamplighter.md.
# blender --background --factory-startup --python make/lamplighter.py -- art/lamplighter.glb
import bpy, math, sys
from mathutils import Matrix, Vector

OUT = sys.argv[sys.argv.index("--") + 1]
FPS = 30
SPEED = 4.0
COLOURS = ["F2B441", "2F5D62", "E8B796", "24474B", "F7EFE0", "1B1830", "8A5A3C", "D8503F"]
GOLD, COAT, SKIN, DARK, BEARD, INK, WOOD, RED = range(8)
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.context.scene.render.fps = FPS

def linear(c):
	return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4

# One material: every face points at one spot of a tiny picture with the palette.
image = bpy.data.images.new("palette", 32, 4)
pixels = []
for y in range(4):
	for x in range(32):
		h = COLOURS[x // 4]
		pixels += [int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)] + [1.0]
image.pixels = pixels
image.pack()

def material(name, glow):
	m = bpy.data.materials.new(name)
	m.use_nodes = True
	b = m.node_tree.nodes["Principled BSDF"]
	b.inputs["Roughness"].default_value = 0.85
	if glow:
		b.inputs["Base Color"].default_value = [linear(int("F2B441"[i:i + 2], 16) / 255) for i in (0, 2, 4)] + [1]
		b.inputs["Emission Color"].default_value = (1.0, 0.62, 0.2, 1)
		b.inputs["Emission Strength"].default_value = 2.0
	else:
		t = m.node_tree.nodes.new("ShaderNodeTexImage")
		t.image = image
		t.interpolation = "Closest"
		m.node_tree.links.new(t.outputs["Color"], b.inputs["Base Color"])
	return m

PAINT, GLOW = material("paint", False), material("glow", True)

# ---- skeleton: names of Godot's humanoid profile, so that other clips can be used later ----
HIP, KNEE, ANKLE = 0.50, 0.27, 0.07
BONES = {
	"Root": (None, (0, 0, 0), (0, 0, 0.12)),
	"Hips": ("Root", (0, 0, HIP), (0, 0, 0.58)),
	"Spine": ("Hips", (0, 0, 0.58), (0, 0, 0.78)),
	"Head": ("Spine", (0, 0, 0.78), (0, 0, 1.18)),
	"LeftUpperArm": ("Spine", (0.15, 0, 0.74), (0.27, 0, 0.60)), "LeftLowerArm": ("LeftUpperArm", (0.27, 0, 0.60), (0.31, -0.04, 0.45)), "LeftHand": ("LeftLowerArm", (0.31, -0.04, 0.45), (0.32, -0.05, 0.38)),
	"RightUpperArm": ("Spine", (-0.15, 0, 0.74), (-0.27, 0, 0.60)), "RightLowerArm": ("RightUpperArm", (-0.27, 0, 0.60), (-0.31, -0.04, 0.45)), "RightHand": ("RightLowerArm", (-0.31, -0.04, 0.45), (-0.32, -0.05, 0.38)),
	"LeftUpperLeg": ("Hips", (0.10, 0, HIP), (0.10, -0.01, KNEE)), "LeftLowerLeg": ("LeftUpperLeg", (0.10, -0.01, KNEE), (0.10, 0, ANKLE)), "LeftFoot": ("LeftLowerLeg", (0.10, 0, ANKLE), (0.10, -0.12, 0.02)),
	"RightUpperLeg": ("Hips", (-0.10, 0, HIP), (-0.10, -0.01, KNEE)), "RightLowerLeg": ("RightUpperLeg", (-0.10, -0.01, KNEE), (-0.10, 0, ANKLE)), "RightFoot": ("RightLowerLeg", (-0.10, 0, ANKLE), (-0.10, -0.12, 0.02)),
	"Pole": ("RightHand", (-0.31, -0.06, 0.42), (-0.31, -0.45, 0.62)),
	"Tip": ("Pole", (-0.31, -0.455, 0.545), (-0.31, -0.455, 0.60)),   # the lantern: here the game hangs its light and tests the hit
}
arm = bpy.data.armatures.new("Skeleton")
rig = bpy.data.objects.new("Lamplighter", arm)
bpy.context.collection.objects.link(rig)
bpy.context.view_layer.objects.active = rig
bpy.ops.object.mode_set(mode="EDIT")
for name, (parent, head, tail) in BONES.items():
	b = arm.edit_bones.new(name)
	b.head, b.tail = head, tail
	b.parent = arm.edit_bones[parent] if parent else None
	b.align_roll(Vector((1, 0, 0)).cross(b.tail - b.head))
bpy.ops.object.mode_set(mode="OBJECT")

# ---- body: simple turned shapes, each held by one bone ----
verts, faces, uvs, groups, glow = [], [], [], [], []

def add(points, polygons, colour, bone, shine=False):
	start = len(verts)
	verts.extend(points)
	groups.extend([bone] * len(points))
	for p in polygons:
		faces.append([start + i for i in p])
		uvs.append(((colour * 4 + 2) / 32, 0.5))
		glow.append(shine)

def turned(profile, colour, bone, at=(0, 0, 0), sides=16, squash=(1, 1), turn=None, shine=False):
	"""profile: list of (radius, height), from the bottom to the top"""
	points, polygons = [], []
	for r, z in profile:
		for s in range(sides):
			a = 2 * math.pi * s / sides
			p = Vector((r * math.cos(a) * squash[0], r * math.sin(a) * squash[1], z))
			points.append(tuple((turn @ p if turn else p) + Vector(at)))
	for i in range(len(profile) - 1):
		for s in range(sides):
			t = (s + 1) % sides
			polygons.append((i * sides + s, i * sides + t, (i + 1) * sides + t, (i + 1) * sides + s))
	polygons.append(tuple(reversed(range(sides))))
	polygons.append(tuple((len(profile) - 1) * sides + s for s in range(sides)))
	add(points, polygons, colour, bone, shine)

def ball(r, colour, bone, at, sides=14, squash=(1, 1), tall=1.0, shine=False):
	rings = sides // 2
	turned([(max(r * math.sin(math.pi * i / rings), r * 0.02), -r * tall * math.cos(math.pi * i / rings)) for i in range(rings + 1)], colour, bone, at, sides, squash, None, shine)

def rod(a, b, r1, r2, colour, bone, sides=10):
	a, b = Vector(a), Vector(b)
	turn = (b - a).to_track_quat("Z", "Y").to_matrix()
	turned([(r1, 0), (r2, (b - a).length)], colour, bone, a, sides, (1, 1), turn)

turned([(0.265, 0.30), (0.285, 0.315), (0.275, 0.36), (0.225, 0.54), (0.20, 0.60)], COAT, "Hips", squash=(1, 0.86), sides=20)
turned([(0.205, 0.565), (0.215, 0.58), (0.212, 0.61), (0.205, 0.62)], WOOD, "Hips", squash=(1.03, 0.9), sides=20)
turned([(0.205, 0.58), (0.20, 0.68), (0.15, 0.78), (0.08, 0.81)], COAT, "Spine", squash=(1, 0.86), sides=20)
turned([(0.10, 0.755), (0.145, 0.765), (0.155, 0.795), (0.135, 0.83), (0.08, 0.84)], RED, "Spine", sides=18)
rod((0.08, 0.10, 0.80), (0.12, 0.30, 0.70), 0.055, 0.075, RED, "Spine", 6)
for x, z in ((0, 0.70), (0, 0.63)):
	ball(0.018, GOLD, "Spine", (x, -0.172, z), 8)
ball(0.165, SKIN, "Head", (0, 0, 0.93), 18, (1, 0.95))
ball(0.05, SKIN, "Head", (0, -0.165, 0.915), 10)
ball(0.135, BEARD, "Head", (0, -0.075, 0.855), 14, (1.05, 0.75), 0.85)
for side in (-1, 1):
	ball(0.022, INK, "Head", (side * 0.062, -0.147, 0.965), 8, tall=1.3)
	ball(0.04, SKIN, "Head", (side * 0.165, 0, 0.92), 8, (0.6, 1))
turned([(0.27, 1.005), (0.28, 1.015), (0.27, 1.027), (0.155, 1.035), (0.135, 1.10), (0.115, 1.185), (0.09, 1.20)], DARK, "Head", sides=20)
turned([(0.16, 1.03), (0.162, 1.035), (0.152, 1.065), (0.14, 1.07)], GOLD, "Head", sides=20)
for side, name in ((1, "Left"), (-1, "Right")):
	up, low, hand = (BONES[name + n] for n in ("UpperArm", "LowerArm", "Hand"))
	rod(up[1], up[2], 0.062, 0.058, COAT, name + "UpperArm")
	ball(0.06, COAT, name + "LowerArm", low[1], 10)
	rod(low[1], low[2], 0.056, 0.066, COAT, name + "LowerArm")
	ball(0.055, WOOD, name + "Hand", (hand[1][0], hand[1][1] - 0.01, hand[1][2] - 0.03), 10)
	thigh, shin = BONES[name + "UpperLeg"], BONES[name + "LowerLeg"]
	rod(thigh[1], thigh[2], 0.075, 0.06, DARK, name + "UpperLeg")
	ball(0.06, DARK, name + "LowerLeg", shin[1], 10)
	rod(shin[1], shin[2], 0.058, 0.06, DARK, name + "LowerLeg")
	turned([(0.062, 0.0), (0.075, 0.02), (0.07, 0.07), (0.055, 0.11), (0.06, 0.14)], WOOD, name + "Foot", (side * 0.10, 0, 0), 12)
	turned([(0.062, 0.0), (0.07, 0.02), (0.055, 0.065), (0.02, 0.08)], WOOD, name + "Foot", (side * 0.10, -0.075, 0), 12, (1, 1.15))
a, b = Vector(BONES["Pole"][1]), Vector(BONES["Pole"][2])
way = (b - a).normalized()
rod(a - way * 0.32, b, 0.014, 0.012, WOOD, "Pole", 8)
tip = b + Vector((0, -0.005, -0.075))
turned([(0.045, -0.05), (0.05, -0.045), (0.05, -0.035)], INK, "Tip", tip, 6)
turned([(0.036, -0.036), (0.043, 0.0), (0.036, 0.036)], GOLD, "Tip", tip, 6, shine=True)
turned([(0.052, 0.034), (0.05, 0.045), (0.012, 0.075)], INK, "Tip", tip, 6)

mesh = bpy.data.meshes.new("Body")
mesh.from_pydata(verts, [], faces)
layer = mesh.uv_layers.new(name="UVMap")
mesh.materials.append(PAINT)
mesh.materials.append(GLOW)
for p in mesh.polygons:
	p.material_index = int(glow[p.index])
	p.use_smooth = True
	for l in p.loop_indices:
		layer.data[l].uv = uvs[p.index]
mesh.validate()
body = bpy.data.objects.new("Body", mesh)
bpy.context.collection.objects.link(body)
for name in BONES:
	g = body.vertex_groups.new(name=name)
	mine = [i for i, n in enumerate(groups) if n == name]
	if mine:
		g.add(mine, 1.0, "REPLACE")
bpy.context.view_layer.objects.active = body
body.select_set(True)
bpy.ops.object.mode_set(mode="EDIT")
bpy.ops.mesh.select_all(action="SELECT")
bpy.ops.mesh.normals_make_consistent(inside=False)
bpy.ops.object.mode_set(mode="OBJECT")
sharp = body.modifiers.new("Edges", "EDGE_SPLIT")
sharp.split_angle = math.radians(50)
body.modifiers.new("Triangles", "TRIANGULATE")
body.parent = rig
body.modifiers.new("Skin", "ARMATURE").object = rig

# ---- animation ----
rest = {n: rig.data.bones[n].matrix_local.copy() for n in BONES}
rig.animation_data_create()

def turn(name, x=0.0, y=0.0, z=0.0, move=(0, 0, 0)):
	"""Turns a bone around the axes of the world, as seen in the rest pose. Degrees."""
	r = rest[name].to_3x3()
	world = Matrix.Rotation(math.radians(z), 3, "Z") @ Matrix.Rotation(math.radians(y), 3, "Y") @ Matrix.Rotation(math.radians(x), 3, "X")
	pb = rig.pose.bones[name]
	pb.rotation_quaternion = (r.inverted() @ world @ r).to_quaternion()
	pb.location = r.inverted() @ Vector(move)

def leg(side, foot, tilt, hips_down, lean=0.0):
	"""Two-bone IK: foot = (forward, up) of the ankle. Angles come from the law of cosines."""
	u, l = HIP - KNEE, KNEE - ANKLE
	forward, down = foot[0], (HIP - hips_down) - foot[1]
	d = min(math.hypot(forward, down), (u + l) * 0.999)
	knee = math.acos(max(-1, min(1, (u * u + l * l - d * d) / (2 * u * l))))
	inner = math.acos(max(-1, min(1, (u * u + d * d - l * l) / (2 * u * d))))
	hip = math.atan2(forward, down) + inner
	bend = math.pi - knee
	# Forward is -Y, and a positive turn around X moves a hanging leg towards +Y.
	turn(side + "UpperLeg", -math.degrees(hip) - lean)
	turn(side + "LowerLeg", math.degrees(bend))
	turn(side + "Foot", math.degrees(hip - bend) + tilt)

def clip(name, seconds, pose, loop):
	action = bpy.data.actions.new(name + ("-loop" if loop else ""))
	action.use_fake_user = True
	rig.animation_data.action = action
	last = round(seconds * FPS)
	for f in range(last + 1):
		for pb in rig.pose.bones:
			pb.rotation_mode = "QUATERNION"
			pb.rotation_quaternion = (1, 0, 0, 0)
			pb.location = (0, 0, 0)
		pose(f / last, f / FPS)
		for pb in rig.pose.bones:
			pb.keyframe_insert("rotation_quaternion", frame=f)
			if pb.name in ("Hips",):
				pb.keyframe_insert("location", frame=f)
	action.frame_range = (0, last)
	track = rig.animation_data.nla_tracks.new()
	track.name = action.name
	strip = track.strips.new(action.name, 0, action)
	strip.action_slot = action.slots[0]
	track.mute = True
	rig.animation_data.action = None

wave = lambda p: math.sin(2 * math.pi * p)

def idle(p, t):
	down = 0.012 + 0.008 * wave(p)
	turn("Hips", move=(0, 0, -down))
	turn("Spine", x=1.5 * wave(p - 0.12))
	turn("Head", x=-2 * wave(p - 0.2), z=6 * wave(p))
	for s, k in (("Left", 1), ("Right", -1)):
		leg(s, (0, ANKLE), 0, down)
		turn(s + "UpperArm", x=3 * wave(p - 0.15), y=2 * k * wave(p - 0.1))
	turn("Pole", x=4 * wave(p - 0.3))

STANCE = 0.28
def step(p, cycle):
	"""Where the ankle is, and how the foot is tilted. On the ground it moves back exactly at SPEED."""
	p %= 1.0
	half = SPEED * STANCE * cycle / 2
	if p <= STANCE:
		q = p / STANCE
		return (half - 2 * half * q, ANKLE), 0
	q = (p - STANCE) / (1 - STANCE)
	ease = q * q * (3 - 2 * q)
	return (-half + 2 * half * ease, ANKLE + 0.20 * math.sin(math.pi * q) ** 1.2), 45 * math.sin(math.pi * min(q * 1.4, 1))

def run(p, t):
	down = 0.085 - 0.035 * math.sin(4 * math.pi * (p - STANCE * 0.5) - math.pi / 2)
	turn("Hips", x=0, z=7 * wave(p + 0.1), move=(0, 0, -down))
	turn("Spine", x=11, z=-12 * wave(p + 0.1))
	turn("Head", x=-7 + 3 * wave(2 * p), z=5 * wave(p + 0.1))
	for s, o in (("Left", 0.0), ("Right", 0.5)):
		foot, tilt = step(p + o, 0.5)
		leg(s, foot, tilt, down)
	swing = wave(p + 0.1)
	turn("LeftUpperArm", x=42 * swing + 8)
	turn("LeftLowerArm", x=-55)
	turn("RightUpperArm", x=-16 * swing - 6)
	turn("RightLowerArm", x=-24)
	turn("Pole", x=10 + 6 * wave(2 * p))

def mix(keys, t):
	"""keys: [(time, value)], eased"""
	for (t0, a), (t1, b) in zip(keys, keys[1:]):
		if t <= t1:
			q = max(0, min(1, (t - t0) / (t1 - t0)))
			return a + (b - a) * q * q * (3 - 2 * q)
	return keys[-1][1]

def jump(p, t):
	down = mix([(0, 0.13), (0.1, 0.0), (0.4, 0.02)], t)
	turn("Hips", move=(0, 0, -down))
	turn("Spine", x=mix([(0, 16), (0.12, -4), (0.4, 4)], t))
	tuck = mix([(0, 0), (0.12, 0.0), (0.4, 0.16)], t)
	leg("Left", (0.02 + tuck * 0.7, ANKLE + tuck), 25 * tuck / 0.16, down)
	leg("Right", (-0.02 - tuck * 0.5, ANKLE + tuck * 0.6), 40 * tuck / 0.16, down)
	lift = mix([(0, -10), (0.14, 70), (0.4, 55)], t)
	turn("LeftUpperArm", y=-lift)
	turn("RightUpperArm", x=-lift * 0.6)
	turn("RightLowerArm", x=-20)

def light(p, t):
	"""Anticipation until 0.07 s, contact at 0.17 s, held for three frames, then back."""
	go = mix([(0, 0), (0.07, -0.35), (0.17, 1), (0.27, 1), (0.5, 0)], t)
	down = 0.012 + 0.05 * max(go, 0)
	turn("Hips", z=-14 * go, move=(0, -0.06 * go, -down))
	turn("Spine", x=9 * go, z=22 * go)
	turn("Head", x=-6 * go, z=-14 * go)
	leg("Left", (0.06 * go + 0.10 * max(go, 0), ANKLE), 0, down)
	leg("Right", (0.06 * go - 0.10 * max(go, 0), ANKLE), 0, down)
	turn("RightUpperArm", x=-52 * go)
	turn("RightLowerArm", x=-18 * go)
	turn("LeftUpperArm", x=30 * go)
	turn("Pole", x=46 * go)
	turn("Tip", x=-20 * go)

clip("idle", 2.0, idle, True)
clip("run", 0.5, run, True)
clip("jump", 0.4, jump, False)
clip("light", 0.5, light, False)
for pb in rig.pose.bones:
	pb.rotation_quaternion = (1, 0, 0, 0)
	pb.location = (0, 0, 0)

bpy.ops.export_scene.gltf(filepath=OUT, export_format="GLB", export_yup=True, export_apply=True, export_animation_mode="NLA_TRACKS", export_force_sampling=True, export_optimize_animation_size=False)
print("written", OUT, sum(len(f) - 2 for f in faces), "triangles")
