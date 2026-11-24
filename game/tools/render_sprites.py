"""FBX → 도트 스프라이트 PNG 렌더 (Blender --background --python 용 뼈대).

규격은 docs/art/style-guide-v2.md 4-2 표(렌더)·4-4 표(프레임)·1-3 표(크기·피벗)·7-1(파일 이름)에서 가져왔다.
문서에 값이 없는 항목은 아래 상수에 '문서 미정'으로 표시해 두었다 (팀장 확인 필요).

실행:
  blender --background --python render_sprites.py -- --in <폴더|파일.fbx> --out <출력 폴더>
  blender --background --python render_sprites.py -- --test --out <출력 폴더>   # FBX 없이 큐브로 동작 확인

출력 (7-1 이름 규칙):
  {이름}_{동작}_{프레임2자리}.png   낱장 (Aseprite 로 가져감, 4-2)
  {이름}_{동작}.png                 동작별 가로 한 줄 시트 (결정 15 / 4-6)
"""

import math
import os
import sys

import bpy
import numpy as np

# ---------------- 렌더 규격 (style-guide-v2 4-2 표) ----------------
CAM_TILT_DEG = 35.0  # 내려다보는 각
CAM_DIST = 10.0  # 직교 카메라라 거리는 그림에 영향 없음 (클리핑용)
ORTHO_SCALE = 1.6  # ★문서 미정: '유닛 공통 고정값, 첫 유닛으로 22px 영역에 맞춰 정하고 문서에 기록' (4-2)
SUN_AZIMUTH_DEG = -45.0  # 왼쪽 위 앞
SUN_ELEVATION_DEG = 50.0
SUN_ENERGY = 3.0  # ★문서 미정: '세기 고정'만 적혀 있음
AMBIENT = 0.08  # ★문서 미정: '환경광 약하게 (어둠 단이 완전 검정이 안 되게)'
FILTER_SIZE = 0.0  # 안티에일리어싱 끔
SAMPLES = 1  # ★문서 미정: 평면 셰이딩이라 1로 둠

# 종류별 렌더 크기·피벗 (1-3 표). 피벗 발밑 가운데 = 아래에서 (크기 - 피벗y) px 위
KINDS = {
	"unit": {"size": 24, "foot_px": 2, "back": False},  # 유닛은 화면 아래를 봄 (결정 4)
	"enemy": {"size": 16, "foot_px": 1, "back": True},  # 적·숙적은 모델 180° 회전 (4-2)
	"boss": {"size": 48, "foot_px": 2, "back": True},  # 골리앗만 48×56 허용 → --height 로 덮어씀
}
# 동작별 프레임 수 (4-4 표). 30fps 원본에서 균등 솎아냄
FRAMES = {
	"unit": {"idle": 4, "attack": 6},
	"enemy": {"walk": 4},
	"boss": {"walk": 6, "attack": 4, "kneel": 1},
}

# 재질 이름 → ColorRamp 3단 (어둠·기본·밝음). 팔레트 docs/art/poker-defense.gpl 2장 램프 그대로.
# 재질 이름은 4-1 의 예시(spade·steel_melee·skin)를 부분 일치로 찾는다.
RAMPS = {
	"spade": ("#1B3566", "#2E5EAA", "#8FB3F0"),
	"heart": ("#7E1F12", "#D9412B", "#F59A8A"),
	"club": ("#0B5A4A", "#16A085", "#7FE0C9"),
	"diamond": ("#8A6510", "#E8B030", "#FFE08A"),
	"magic": ("#4A2878", "#9B5DE5", "#CDA8F5"),
	"steel_melee": ("#454B5A", "#A7B1C2", "#D3D8E0"),
	"ivory_ranged": ("#6B7385", "#EFE6CF", "#FFF8E7"),  # ★문서 미정: 원거리 상아 램프의 어둠 단
	"skin": ("#8A5A3C", "#C98A62", "#F2C8A0"),
	"wood": ("#2A1C12", "#75502F", "#A07444"),
	"enemy": ("#454B5A", "#8D99AE", "#D3D8E0"),  # ★문서 미정: 일반 적 회색 램프
}
DEFAULT_RAMP = ("#454B5A", "#6B7385", "#D3D8E0")  # 금속 (04·05·08)
RAMP_STOPS = (0.0, 0.34, 0.67)  # Constant 3단 경계

ACTIONS = ("idle", "attack", "walk", "kneel")


# ---------------- 도우미 ----------------

def srgb_to_linear(c):
	return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4


def hex_rgba(h):
	h = h.lstrip("#")
	rgb = [int(h[i:i + 2], 16) / 255.0 for i in (0, 2, 4)]
	return tuple(srgb_to_linear(c) for c in rgb) + (1.0,)


def set_enum(owner, prop, *candidates):
	"""enum 식별자를 하드코딩하지 않는다 — RNA 가 받는 값 중 먼저 맞는 것을 쓴다."""
	items = [i.identifier for i in owner.bl_rna.properties[prop].enum_items]
	for c in candidates:
		if c in items:
			setattr(owner, prop, c)
			return c
	for c in candidates:  # 동적 enum(색 관리처럼 OCIO 설정에서 오는 값)은 RNA 가 다 알려주지 않는다
		try:
			setattr(owner, prop, c)
			return c
		except TypeError:
			continue
	raise RuntimeError("%s.%s: %s 중 쓸 수 있는 값이 없음 (RNA 목록: %s)" % (owner, prop, candidates, items))


def node_of(tree, node_type):
	for n in tree.nodes:
		if n.type == node_type:
			return n
	return None


def ramp_for(name):
	low = name.lower()
	for key, cols in RAMPS.items():
		if key in low:
			return cols
	for key, cols in RAMPS.items():  # 'heart_cloth' 처럼 앞부분만 맞는 경우
		if low.startswith(key.split("_")[0]):
			return cols
	return DEFAULT_RAMP


# ---------------- 장면 설정 ----------------

def setup_render(scene, width, height):
	r = scene.render
	r.resolution_x, r.resolution_y, r.resolution_percentage = width, height, 100
	r.film_transparent = True  # 투명 배경
	r.filter_size = FILTER_SIZE
	set_enum(r.image_settings, "file_format", "PNG")
	set_enum(r.image_settings, "color_mode", "RGBA")
	set_enum(r.image_settings, "color_depth", "8")
	# 색 관리: Standard / Look None / 노출 0 (Filmic·AgX 금지)
	vs = scene.view_settings
	set_enum(vs, "view_transform", "Standard", "Raw")
	try:
		set_enum(vs, "look", "None", "AgX - None", "Standard - None")
	except RuntimeError:
		pass  # Look 목록은 버전마다 달라서 없으면 그대로 둔다
	vs.exposure = 0.0
	vs.gamma = 1.0
	# 엔진: EEVEE. 식별자가 버전마다 달라 현재 값부터 확인하고 try 로 바꾼다
	if "EEVEE" not in scene.render.engine.upper():
		for name in ("BLENDER_EEVEE_NEXT", "BLENDER_EEVEE"):
			try:
				scene.render.engine = name
				break
			except TypeError:
				continue
	ee = scene.eevee
	for prop, val in (("use_shadows", False), ("use_raytracing", False), ("use_gtao", False),
			("use_bloom", False), ("use_ssr", False), ("use_volumetric_lights", False),
			("taa_render_samples", SAMPLES)):
		if hasattr(ee, prop):
			try:
				setattr(ee, prop, val)
			except (AttributeError, TypeError):
				pass
	world = scene.world or bpy.data.worlds.new("w")
	scene.world = world
	if getattr(world, "node_tree", None) is None:  # 5.x 는 항상 노드 (use_nodes 는 없어질 예정)
		world.use_nodes = True
	bg = node_of(world.node_tree, "BACKGROUND")
	if bg:
		bg.inputs[0].default_value = (1.0, 1.0, 1.0, 1.0)
		bg.inputs[1].default_value = AMBIENT


def setup_camera(scene, size, foot_px):
	cam_data = bpy.data.cameras.new("render_cam")
	set_enum(cam_data, "type", "ORTHO")
	cam_data.ortho_scale = ORTHO_SCALE
	cam_data.clip_start, cam_data.clip_end = 0.01, CAM_DIST * 10
	# 발밑(모델 원점)이 아래에서 foot_px 위에 오게 프레임을 올린다 → 피벗 발밑 가운데 (결정 15, 1-3 표)
	cam_data.shift_x = 0.0
	cam_data.shift_y = 0.5 - foot_px / float(size)
	cam = bpy.data.objects.new("render_cam", cam_data)
	scene.collection.objects.link(cam)
	tilt = math.radians(CAM_TILT_DEG)
	cam.rotation_euler = (math.radians(90.0) - tilt, 0.0, 0.0)  # 정면에서 35° 내려다봄
	cam.location = (0.0, -CAM_DIST * math.cos(tilt), CAM_DIST * math.sin(tilt))
	scene.camera = cam
	return cam


def setup_sun(scene):
	data = bpy.data.lights.new("sun", type="POINT")
	set_enum(data, "type", "SUN")
	data.energy = SUN_ENERGY
	if hasattr(data, "angle"):
		data.angle = 0.0  # 그림자 경계 흐림 없음
	data.use_shadow = False
	sun = bpy.data.objects.new("sun", data)
	scene.collection.objects.link(sun)
	az, el = math.radians(SUN_AZIMUTH_DEG), math.radians(SUN_ELEVATION_DEG)
	sun.rotation_euler = (math.radians(90.0) - el, 0.0, az)  # 왼쪽 위 앞
	return sun


def cel_shade(mat):
	"""재질 → Diffuse → Shader to RGB → ColorRamp(Constant 3단) → Emission → 출력 (4-2 셰이딩).
	ColorRamp 는 색이라 Surface 에 바로 못 꽂혀서 Emission 을 거친다 (다시 조명 받지 않게)."""
	if getattr(mat, "node_tree", None) is None:
		mat.use_nodes = True
	tree = mat.node_tree
	out = node_of(tree, "OUTPUT_MATERIAL")
	if out is None:
		out = tree.nodes.new("ShaderNodeOutputMaterial")
	for n in list(tree.nodes):
		if n is not out:
			tree.nodes.remove(n)
	diffuse = tree.nodes.new("ShaderNodeBsdfDiffuse")
	to_rgb = tree.nodes.new("ShaderNodeShaderToRGB")
	ramp = tree.nodes.new("ShaderNodeValToRGB")
	emit = tree.nodes.new("ShaderNodeEmission")
	diffuse.inputs["Color"].default_value = (1.0, 1.0, 1.0, 1.0)
	cols = ramp_for(mat.name)
	el = ramp.color_ramp.elements
	while len(el) > len(cols):
		el.remove(el[-1])
	while len(el) < len(cols):
		el.new(1.0)
	set_enum(ramp.color_ramp, "interpolation", "CONSTANT")
	for i, (pos, col) in enumerate(zip(RAMP_STOPS, cols)):
		el[i].position = pos
		el[i].color = hex_rgba(col)
	tree.links.new(diffuse.outputs[0], to_rgb.inputs[0])
	tree.links.new(to_rgb.outputs[0], ramp.inputs[0])
	tree.links.new(ramp.outputs[0], emit.inputs[0])
	tree.links.new(emit.outputs[0], out.inputs[0])


# ---------------- 렌더 ----------------

def pick_frames(action, count):
	"""30fps 원본을 동작 프레임 수만큼 균등하게 솎아낸다 (4-2·4-4)."""
	start, end = (int(round(v)) for v in action.frame_range) if action else (1, 1)
	if count <= 1 or end <= start:
		return [start]
	span = (end - start) / float(count)  # 마지막 프레임 = 첫 프레임 반복이라 한 칸 비움 (반복 동작)
	return [int(round(start + i * span)) for i in range(count)]


def assign_action(obj, action):
	ad = obj.animation_data or obj.animation_data_create()
	ad.action = action
	# 4.4+ 슬롯 방식: 알맞은 슬롯이 자동으로 안 잡히면 첫 번째를 쓴다
	if hasattr(ad, "action_slot") and ad.action_slot is None:
		slots = getattr(ad, "action_suitable_slots", None) or getattr(action, "slots", None)
		if slots:
			ad.action_slot = slots[0]


def find_actions(tag):
	hits = [a for a in bpy.data.actions if tag in a.name.lower()]
	return hits[0] if hits else None


def animated_objects():
	return [o for o in bpy.data.objects if o.animation_data or o.type == "ARMATURE"]


def sheet(paths, out_path):
	"""동작별 가로 한 줄 시트 (결정 15 / 4-6). 프레임 크기 일정, 간격 0."""
	if len(paths) < 2:
		return None
	tiles = []
	for p in paths:
		img = bpy.data.images.load(p)
		buf = np.empty(len(img.pixels), dtype=np.float32)
		img.pixels.foreach_get(buf)
		tiles.append(buf.reshape(img.size[1], img.size[0], 4))
		bpy.data.images.remove(img)
	row = np.concatenate(tiles, axis=1)
	out = bpy.data.images.new("sheet", width=row.shape[1], height=row.shape[0], alpha=True)
	out.pixels.foreach_set(row.ravel())
	out.file_format = "PNG"
	out.filepath_raw = out_path
	out.save()
	bpy.data.images.remove(out)
	return out_path


def render_action(scene, stem, tag, count, out_dir):
	action = find_actions(tag)
	if action is None and count > 1:
		print("  [건너뜀] 동작 '%s' 애니메이션이 FBX 에 없음" % tag)
		return []
	if action:
		for obj in animated_objects():
			try:
				assign_action(obj, action)
			except Exception as e:  # 리그 구조에 따라 실패할 수 있어 로그만 남긴다
				print("  [경고] %s 에 동작 '%s' 적용 실패: %s" % (obj.name, tag, e))
	paths = []
	for i, f in enumerate(pick_frames(action, count)):
		scene.frame_set(f)
		path = os.path.join(out_dir, "%s_%s_%02d.png" % (stem, tag, i + 1))
		scene.render.filepath = path
		bpy.ops.render.render(write_still=True)
		paths.append(path)
	s = sheet(paths, os.path.join(out_dir, "%s_%s.png" % (stem, tag)))
	print("  %s: 낱장 %d장%s" % (tag, len(paths), (" + 시트 " + os.path.basename(s)) if s else ""))
	return paths


def kind_of(stem):
	head = stem.split("_")[0]
	return head if head in KINDS else "unit"


def clear_scene():
	bpy.ops.wm.read_factory_settings(use_empty=True)


def prepare(stem, kind, height=None):
	scene = bpy.context.scene
	size = KINDS[kind]["size"]
	setup_render(scene, size, height or size)
	setup_camera(scene, height or size, KINDS[kind]["foot_px"])
	setup_sun(scene)
	for mat in bpy.data.materials:
		cel_shade(mat)
	if KINDS[kind]["back"]:  # 적·숙적은 모델을 180° 돌려 뒤쪽 3/4 뷰 (4-2)
		for o in bpy.data.objects:
			if o.type in ("MESH", "ARMATURE") and o.parent is None:
				o.rotation_euler.z += math.pi
	return scene


def render_fbx(fbx, out_dir, height=None):
	stem = os.path.splitext(os.path.basename(fbx))[0]
	kind = kind_of(stem)
	clear_scene()
	bpy.ops.import_scene.fbx(filepath=fbx)
	scene = prepare(stem, kind, height)
	print("%s (%s, %dpx)" % (stem, kind, KINDS[kind]["size"]))
	for tag, count in FRAMES[kind].items():
		render_action(scene, stem, tag, count, out_dir)


def render_test(out_dir):
	"""FBX 없이 동작 확인: 큐브 하나를 유닛 규격으로 렌더한다."""
	clear_scene()
	bpy.ops.mesh.primitive_cube_add(size=1.0, location=(0, 0, 0.5))  # 발밑이 원점
	cube = bpy.context.active_object
	mat = bpy.data.materials.new("heart_cloth")
	cube.data.materials.append(mat)
	for f, z in ((1, 0.0), (31, math.radians(90))):  # 30fps 'idle' 흉내 — 프레임 솎기·시트까지 확인
		cube.rotation_euler.z = z
		cube.keyframe_insert("rotation_euler", frame=f)
	cube.animation_data.action.name = "idle"
	scene = prepare("unit_test_melee", "unit")
	print("테스트 렌더 (큐브)")
	render_action(scene, "unit_test_melee", "idle", 2, out_dir)


def main():
	argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
	src = out = None
	height = None
	test = False
	i = 0
	while i < len(argv):
		a = argv[i]
		if a in ("--in", "-i"):
			i += 1
			src = argv[i]
		elif a in ("--out", "-o"):
			i += 1
			out = argv[i]
		elif a == "--height":  # 골리앗 48×56 같은 예외 (1-3 표)
			i += 1
			height = int(argv[i])
		elif a == "--test":
			test = True
		else:
			raise SystemExit("모르는 인자: %s" % a)
		i += 1
	if not out:
		raise SystemExit("--out <출력 폴더> 가 필요합니다")
	out = os.path.abspath(out)
	os.makedirs(out, exist_ok=True)
	if test:
		render_test(out)
		return
	if not src:
		raise SystemExit("--in <폴더|파일.fbx> 또는 --test 가 필요합니다")
	src = os.path.abspath(src)
	files = [src] if src.lower().endswith(".fbx") else [
		os.path.join(src, f) for f in sorted(os.listdir(src)) if f.lower().endswith(".fbx")]
	if not files:
		raise SystemExit("FBX 를 찾지 못했습니다: %s" % src)
	for fbx in files:
		render_fbx(fbx, out, height)


main()
