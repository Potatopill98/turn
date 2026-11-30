extends CanvasLayer

# B1 演出层：四类动画各自独立实现，不共用同一个 _fade()。
# 1) 拾取物证：图标从热点世界坐标飞向右上手记按钮，起跳光圈 + 加速弧线 + 拖尾 + 落点涟漪与按钮脉冲。
# 2) 开门：黄铜门把门扇绕枢轴旋转 + 门缝暖光与浮尘溢出 + 后接黑场。
# 3) 入梦：灰度 + 双层同心胀环 + 白噪闪一下。
# 4) 换地点：横向擦除 + 主副双金线电影感扫过。

const SKIN = preload("res://ui/theme.gd")

const PICKUP_DURATION: float = 0.55
const DOOR_DURATION: float = 0.62
const DREAM_DURATION: float = 0.90
const WIPE_DURATION: float = 0.50
const WAKE_DURATION: float = 0.70

const JOURNAL_TARGET: Vector2 = Vector2(806, 28)

# ---- 拾取飞行 ----
var _pickup_icon: Panel = null
var _pickup_label: Label = null
var _pickup_from: Vector2 = Vector2.ZERO
var _pickup_to: Vector2 = JOURNAL_TARGET
var _pickup_t: float = 0.0
var _pickup_target: Control = null
var _pickup_done: Callable = Callable()
var _ghosts: Array[ColorRect] = []
var _pickup_rings: Array[Control] = []

# ---- 转场层自持所有权（R112 泄漏修复）----
# 每类转场一个独立状态字典：root / tween / 子节点引用都归自己这一层；
# 完成回调只通过 bind 捕获自己那个 root，不读写全局槽位，避免旧回调误删新层、旧层泄漏。
var _layers: Dictionary = {
	"door": {},
	"dream": {},
	"wipe": {},
	"wake": {},
}

# 同类转场重入：先按本层自己的即毁路径收掉旧层（杀 tween + queue_free），再开新层。
func _teardown_layer(key: String) -> void:
	var st: Dictionary = _layers.get(key, {}) as Dictionary
	var old_tween: Tween = st.get("tween", null) as Tween
	if old_tween != null and is_instance_valid(old_tween):
		old_tween.kill()
	var old_root: Control = st.get("root", null) as Control
	if old_root != null and is_instance_valid(old_root):
		old_root.queue_free()
	_layers[key] = {}

# 完成回调：只释放自己这个 root；若全局指针已被新层顶替，则不动新层。
func _finish_layer(key: String, root: Object, on_done: Callable, free_root: bool) -> void:
	var st: Dictionary = _layers.get(key, {}) as Dictionary
	if st.get("root", null) == root:
		_layers[key] = {}
	if free_root and root != null and root is Control and is_instance_valid(root):
		(root as Control).queue_free()
	if on_done.is_valid():
		on_done.call()

# 供泄漏测试统计本层现存节点数。
func fx_control_count() -> int:
	return _count_controls(self)

func _count_controls(node: Node) -> int:
	var total: int = 1 if node is Control else 0
	for child in node.get_children():
		total += _count_controls(child)
	return total

func _process(delta: float) -> void:
	if _pickup_icon != null:
		_pickup_t += delta
		var k: float = clampf(_pickup_t / PICKUP_DURATION, 0.0, 1.0)
		_update_pickup(k)

# ============================================================ 1. 拾取飞行

func _spawn_pickup_ring(center: Vector2, radius: float, start_scale: float, end_scale: float, dur: float, col: Color) -> void:
	var ring := PickupRippleRing.new()
	ring.setup(radius, col)
	ring.position = center - Vector2(radius, radius)
	ring.pivot_offset = Vector2(radius, radius)
	ring.scale = Vector2(start_scale, start_scale)
	ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(ring)
	_pickup_rings.append(ring)
	var rtw: Tween = ring.create_tween()
	rtw.set_parallel(true)
	rtw.tween_property(ring, "scale", Vector2(end_scale, end_scale), dur).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	rtw.tween_property(ring, "modulate:a", 0.0, dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	rtw.set_parallel(false)
	rtw.tween_callback(func() -> void:
		_pickup_rings.erase(ring)
		if is_instance_valid(ring):
			ring.queue_free()
	)

func play_pickup(from_screen: Vector2, text: String, target: Control, on_done: Callable) -> void:
	# 上一架飞行还没落地时，不抢占、不清掉前一架（R036）。
	if _pickup_icon != null and is_instance_valid(_pickup_icon):
		if on_done.is_valid():
			on_done.call()
		return
	_pickup_from = from_screen
	_pickup_to = JOURNAL_TARGET
	_pickup_target = target
	_pickup_done = on_done
	_pickup_t = 0.0

	# 起跳瞬间金色扩散涟漪环
	_spawn_pickup_ring(from_screen, 16.0, 0.55, 1.90, 0.28, Color(SKIN.GOLD, 0.90))

	_pickup_icon = Panel.new()
	_pickup_icon.position = from_screen - Vector2(13, 13)
	_pickup_icon.size = Vector2(26, 26)
	_pickup_icon.pivot_offset = Vector2(13, 13)
	_pickup_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pickup_icon.add_theme_stylebox_override("panel", SKIN.style(SKIN.GOLD, SKIN.INK, 1, 6))
	add_child(_pickup_icon)

	var short_name: String = text.left(3)
	_pickup_label = SKIN.make_label(short_name, 12, SKIN.INK, 26.0, HORIZONTAL_ALIGNMENT_CENTER)
	_pickup_label.position = Vector2(0, 4)
	_pickup_icon.add_child(_pickup_label)

	var tw: Tween = create_tween()
	tw.tween_method(_set_pickup_progress, 0.0, 1.0, PICKUP_DURATION).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(_pickup_land)

func _set_pickup_progress(value: float) -> void:
	_pickup_t = value * PICKUP_DURATION

func _update_pickup(k: float) -> void:
	if _pickup_icon == null:
		return
	# 加速曲线：二次缓入；途中抬一道弧线，避免直线平飞。
	var ease_k: float = k * k
	var arc: float = sin(k * PI) * -46.0
	var pos: Vector2 = _pickup_from.lerp(_pickup_to, ease_k) + Vector2(0, arc)
	_pickup_icon.position = pos - Vector2(13, 13)
	var scale_v: float = 1.0 + 0.35 * sin(k * PI) - 0.20 * k
	_pickup_icon.scale = Vector2(scale_v, scale_v)
	# 拖尾：沿途留半透明残影。
	if k > 0.08 and k < 0.92 and int(_pickup_t * 30.0) % 3 == 0:
		_spawn_ghost(pos)

func _spawn_ghost(pos: Vector2) -> void:
	var ghost: ColorRect = ColorRect.new()
	ghost.color = Color(SKIN.GOLD, 0.35)
	ghost.position = pos - Vector2(7, 7)
	ghost.size = Vector2(14, 14)
	ghost.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(ghost)
	_ghosts.append(ghost)
	var tw: Tween = create_tween()
	tw.tween_property(ghost, "color:a", 0.0, 0.28)
	tw.tween_callback(ghost.queue_free)

func _pickup_land() -> void:
	if _pickup_icon != null:
		_pickup_icon.queue_free()
		_pickup_icon = null
	# 落点金色清脆涟漪环 + 手记按钮脉冲一次
	_spawn_pickup_ring(JOURNAL_TARGET, 18.0, 0.60, 2.05, 0.18, Color(SKIN.GOLD, 0.95))
	if _pickup_target != null and is_instance_valid(_pickup_target):
		var pulse: Tween = create_tween()
		pulse.tween_property(_pickup_target, "scale", Vector2(1.26, 1.26), 0.12)
		pulse.tween_property(_pickup_target, "scale", Vector2(1.0, 1.0), 0.16)
	for ghost in _ghosts:
		if is_instance_valid(ghost):
			ghost.queue_free()
	_ghosts.clear()
	var done: Callable = _pickup_done
	_pickup_done = Callable()
	if done.is_valid():
		done.call()

func _clear_pickup() -> void:
	if _pickup_icon != null and is_instance_valid(_pickup_icon):
		_pickup_icon.queue_free()
	_pickup_icon = null
	for ghost in _ghosts:
		if is_instance_valid(ghost):
			ghost.queue_free()
	_ghosts.clear()
	for ring in _pickup_rings:
		if is_instance_valid(ring):
			ring.queue_free()
	_pickup_rings.clear()

# ============================================================ 2. 开门

func play_door_open(on_done: Callable) -> void:
	_teardown_layer("door")
	var root: Control = Control.new()
	root.size = Vector2(960, 600)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	# 门缝光：门后暖光，随门扇打开溢出，内含 6 粒暖色微尘缓升。
	var light: ColorRect = ColorRect.new()
	light.name = "DoorLight"
	light.color = Color(1.0, 0.84, 0.50, 0.0)
	light.position = Vector2(300, 0)
	light.size = Vector2(660, 600)
	light.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(light)

	var mote_origins: Array[Vector2] = [
		Vector2(46.0, 172.0),
		Vector2(92.0, 248.0),
		Vector2(70.0, 342.0),
		Vector2(138.0, 206.0),
		Vector2(124.0, 396.0),
		Vector2(188.0, 286.0),
	]
	var motes: Array[Panel] = []
	for mi in mote_origins.size():
		var mote: Panel = Panel.new()
		var msz: float = 5.0 + float(mi % 3) * 1.5
		mote.position = mote_origins[mi]
		mote.size = Vector2(msz, msz)
		mote.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var mstyle: StyleBoxFlat = SKIN.style(Color("#fff1c6", 0.90), Color(SKIN.GOLD, 0.45), 1, int(ceil(msz * 0.5)))
		mstyle.shadow_size = 0
		mote.add_theme_stylebox_override("panel", mstyle)
		mote.modulate = Color(1.0, 1.0, 1.0, 0.0)
		light.add_child(mote)
		motes.append(mote)

	# 门扇：左铰链枢轴，向内旋转，带金属黄铜门锁底座与球把高光。
	var leaf: Panel = Panel.new()
	leaf.name = "DoorLeaf"
	leaf.position = Vector2(0, 0)
	leaf.size = Vector2(380, 600)
	leaf.pivot_offset = Vector2(0, 300)
	leaf.mouse_filter = Control.MOUSE_FILTER_IGNORE
	leaf.add_theme_stylebox_override("panel", SKIN.style(Color("#4a3826"), Color("#2a1f14"), 2, 2))
	root.add_child(leaf)
	for i in 4:
		var plank: ColorRect = ColorRect.new()
		plank.color = Color(1.0, 1.0, 1.0, 0.08)
		plank.position = Vector2(70.0 * float(i), 0)
		plank.size = Vector2(4, 600)
		plank.mouse_filter = Control.MOUSE_FILTER_IGNORE
		leaf.add_child(plank)

	var lock_plate: Panel = Panel.new()
	lock_plate.position = Vector2(338.0, 286.0)
	lock_plate.size = Vector2(16.0, 52.0)
	lock_plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lock_plate.add_theme_stylebox_override("panel", SKIN.style(Color("#2e2115"), Color("#8e6c3d"), 1, 3))
	leaf.add_child(lock_plate)

	var keyhole: ColorRect = ColorRect.new()
	keyhole.color = Color("#140e08")
	keyhole.position = Vector2(344.0, 323.0)
	keyhole.size = Vector2(4.0, 8.0)
	keyhole.mouse_filter = Control.MOUSE_FILTER_IGNORE
	leaf.add_child(keyhole)

	var knob: Panel = Panel.new()
	knob.position = Vector2(335.0, 296.0)
	knob.size = Vector2(22.0, 22.0)
	knob.mouse_filter = Control.MOUSE_FILTER_IGNORE
	knob.add_theme_stylebox_override("panel", SKIN.style(Color("#cb9d54"), Color("#f7dca8"), 1, 11))
	leaf.add_child(knob)

	var knob_glint: Panel = Panel.new()
	knob_glint.position = Vector2(339.0, 299.0)
	knob_glint.size = Vector2(7.0, 7.0)
	knob_glint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var glint_style: StyleBoxFlat = SKIN.style(Color("#fff6de", 0.88), Color(1.0, 1.0, 1.0, 0.0), 0, 4)
	glint_style.shadow_size = 0
	knob_glint.add_theme_stylebox_override("panel", glint_style)
	leaf.add_child(knob_glint)

	# 黑场：开门末尾压黑，后接新场景。
	var black: ColorRect = ColorRect.new()
	black.name = "DoorBlack"
	black.color = Color(0.0, 0.0, 0.0, 0.0)
	black.position = Vector2(0, 0)
	black.size = Vector2(960, 600)
	black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(black)

	var tw: Tween = root.create_tween()
	tw.set_parallel(true)
	tw.tween_property(leaf, "rotation", -1.55, 0.40).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(light, "color:a", 0.55, 0.18).set_delay(0.10)
	for mi in motes.size():
		var m_node: Panel = motes[mi]
		var drift_to: Vector2 = mote_origins[mi] + Vector2(26.0 + float(mi % 3) * 8.0, -20.0 - float(mi % 2) * 9.0)
		tw.tween_property(m_node, "modulate:a", 0.86, 0.14).set_delay(0.10 + float(mi) * 0.018)
		tw.tween_property(m_node, "position", drift_to, 0.38).set_delay(0.10).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		tw.tween_property(m_node, "modulate:a", 0.18, 0.14).set_delay(0.38)
	tw.tween_property(black, "color:a", 1.0, 0.22).set_delay(0.40)
	tw.set_parallel(false)
	tw.tween_callback(func() -> void:
		# 开门阶段不拆层：root 要留到 door_reveal 再拆，不能在这里清空状态引用。
		if on_done.is_valid():
			on_done.call())
	_layers["door"] = {"root": root, "tween": tw, "black": black, "leaf": leaf, "light": light}

# 新场景已经在黑场背后就位：黑场仍全黑时先退净门扇与暖光，再压黑淡出、拆层（R034）。
func door_reveal(on_done: Callable) -> void:
	var st: Dictionary = _layers.get("door", {}) as Dictionary
	var root: Control = st.get("root", null) as Control
	var black: ColorRect = st.get("black", null) as ColorRect
	if root == null or not is_instance_valid(root) or black == null or not is_instance_valid(black):
		if on_done.is_valid():
			on_done.call()
		return
	var leaf: Panel = st.get("leaf", null) as Panel
	var light: ColorRect = st.get("light", null) as ColorRect
	var tw: Tween = root.create_tween()
	if leaf != null and is_instance_valid(leaf):
		tw.tween_property(leaf, "modulate:a", 0.0, 0.06)
	if light != null and is_instance_valid(light):
		tw.tween_property(light, "modulate:a", 0.0, 0.06)
	tw.tween_property(black, "color:a", 0.0, 0.18)
	tw.tween_callback(func() -> void: _finish_layer("door", root, on_done, true))
	st["tween"] = tw

# ============================================================ 3. 入梦

func play_dream_in(on_mid: Callable, on_done: Callable) -> void:
	_teardown_layer("dream")
	var root: Control = Control.new()
	root.size = Vector2(960, 600)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	# 灰度层。
	var gray: ColorRect = ColorRect.new()
	gray.name = "DreamGray"
	gray.color = Color(0.18, 0.18, 0.20, 0.0)
	gray.position = Vector2(0, 0)
	gray.size = Vector2(960, 600)
	gray.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(gray)

	# 外层径向缩放环：从中心向外胀开。
	var ring: Panel = Panel.new()
	ring.name = "DreamRing"
	ring.position = Vector2(360, 180)
	ring.size = Vector2(240, 240)
	ring.pivot_offset = Vector2(120, 120)
	ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ring.add_theme_stylebox_override("panel", SKIN.style(Color(1, 1, 1, 0.0), Color(SKIN.GOLD, 0.6), 3, 120))
	ring.modulate = Color(1, 1, 1, 0.5)
	root.add_child(ring)

	# 内层错拍同心涟漪环（DreamRingInner）
	var ring_inner: Panel = Panel.new()
	ring_inner.name = "DreamRingInner"
	ring_inner.position = Vector2(400, 220)
	ring_inner.size = Vector2(160, 160)
	ring_inner.pivot_offset = Vector2(80, 80)
	ring_inner.scale = Vector2(0.72, 0.72)
	ring_inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ring_inner.add_theme_stylebox_override("panel", SKIN.style(Color(1, 1, 1, 0.0), Color(SKIN.GOLD, 0.75), 2, 80))
	ring_inner.modulate = Color(1, 1, 1, 0.0)
	root.add_child(ring_inner)

	# 白噪闪：一批随机小方块 + 一次全白闪光。
	var noise: Control = Control.new()
	noise.name = "DreamNoise"
	noise.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(noise)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 20261126
	for i in 36:
		var chip: ColorRect = ColorRect.new()
		chip.color = Color(1.0, 0.95, 0.82, 0.0)
		chip.position = Vector2(rng.randf_range(0, 920), rng.randf_range(0, 560))
		chip.size = Vector2(rng.randf_range(4, 18), rng.randf_range(4, 18))
		chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		noise.add_child(chip)

	var flash: ColorRect = ColorRect.new()
	flash.name = "DreamFlash"
	flash.color = Color(0.96, 0.90, 0.78, 0.0)
	flash.position = Vector2(0, 0)
	flash.size = Vector2(960, 600)
	flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(flash)

	var tw: Tween = root.create_tween()
	tw.set_parallel(true)
	tw.tween_property(gray, "color:a", 0.55, 0.35)
	tw.tween_property(ring, "scale", Vector2(1.6, 1.6), DREAM_DURATION).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(ring, "modulate:a", 0.0, DREAM_DURATION)
	tw.tween_property(ring_inner, "modulate:a", 0.58, 0.12).set_delay(0.10)
	tw.tween_property(ring_inner, "scale", Vector2(1.85, 1.85), DREAM_DURATION - 0.12).set_delay(0.12).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(ring_inner, "modulate:a", 0.0, DREAM_DURATION - 0.24).set_delay(0.24)
	tw.tween_property(flash, "color:a", 0.72, 0.10).set_delay(0.22)
	tw.tween_property(flash, "color:a", 0.0, 0.20).set_delay(0.34)
	for chip in noise.get_children():
		var chip_rect: ColorRect = chip as ColorRect
		tw.tween_property(chip_rect, "color:a", 0.5, 0.06).set_delay(rng.randf_range(0.18, 0.30))
		tw.tween_property(chip_rect, "color:a", 0.0, 0.16).set_delay(0.34)
	tw.set_parallel(false)
	tw.tween_callback(_dream_mid.bind(on_mid)).set_delay(0.45)
	tw.tween_property(gray, "color:a", 0.12, 0.40)
	tw.tween_callback(func() -> void: _finish_layer("dream", root, on_done, true))
	_layers["dream"] = {"root": root, "tween": tw}

func _dream_mid(on_mid: Callable) -> void:
	if on_mid.is_valid():
		on_mid.call()

# ============================================================ 4. 换地点擦除

func play_location_wipe(on_mid: Callable, on_done: Callable) -> void:
	_teardown_layer("wipe")
	var root: Control = Control.new()
	root.size = Vector2(960, 600)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	var cover: ColorRect = ColorRect.new()
	cover.name = "WipeCover"
	cover.color = Color(0.06, 0.07, 0.08, 1.0)
	cover.position = Vector2(0, 0)
	cover.size = Vector2(960, 600)
	cover.modulate = Color(1, 1, 1, 0.0)
	cover.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(cover)

	var band: ColorRect = ColorRect.new()
	band.name = "WipeBand"
	band.color = Color(SKIN.GOLD, 0.85)
	band.position = Vector2(-20, 0)
	band.size = Vector2(20, 600)
	band.modulate = Color(1, 1, 1, 0.0)
	band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(band)

	# 紧随主金带之后的纤细金色副线，营造胶片转场质感
	var trail: ColorRect = ColorRect.new()
	trail.name = "WipeTrail"
	trail.color = Color(SKIN.GOLD, 0.55)
	trail.position = Vector2(-30, 0)
	trail.size = Vector2(3, 600)
	trail.modulate = Color(1, 1, 1, 0.0)
	trail.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(trail)

	var half: float = WIPE_DURATION * 0.5
	var tw: Tween = root.create_tween()
	# 前半：擦除盖入 + 主副金边横扫；中段切入新场景；后半：擦除淡出露出新场景。
	tw.set_parallel(true)
	tw.tween_property(cover, "modulate:a", 1.0, half)
	tw.tween_property(band, "modulate:a", 0.9, 0.05)
	tw.tween_property(band, "position:x", 960.0, half).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(trail, "modulate:a", 0.82, 0.05)
	tw.tween_property(trail, "position:x", 950.0, half).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	tw.set_parallel(false)
	tw.tween_callback(_wipe_mid.bind(on_mid))
	tw.set_parallel(true)
	tw.tween_property(cover, "modulate:a", 0.0, half)
	tw.tween_property(band, "modulate:a", 0.0, 0.10)
	tw.tween_property(trail, "modulate:a", 0.0, 0.10)
	tw.set_parallel(false)
	tw.tween_callback(func() -> void: _finish_layer("wipe", root, on_done, true))
	_layers["wipe"] = {"root": root, "tween": tw}

func _wipe_mid(on_mid: Callable) -> void:
	if on_mid.is_valid():
		on_mid.call()

# ============================================================ 5. 梦醒 veil 抽离（R035）
# 与入梦相反：梦层面纱由浓变淡、双层同心环向内收拢，中段切回现实场景，后半 veil 散尽。
# 不复用换地点的金边擦除横带。

func play_wake_out(on_mid: Callable, on_done: Callable) -> void:
	_teardown_layer("wake")
	var root: Control = Control.new()
	root.size = Vector2(960, 600)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	var veil: ColorRect = ColorRect.new()
	veil.name = "WakeVeil"
	veil.color = Color(0.62, 0.56, 0.46, 0.85)
	veil.position = Vector2(0, 0)
	veil.size = Vector2(960, 600)
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(veil)

	var ring: Panel = Panel.new()
	ring.name = "WakeRing"
	ring.position = Vector2(360, 180)
	ring.size = Vector2(240, 240)
	ring.pivot_offset = Vector2(120, 120)
	ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ring.add_theme_stylebox_override("panel", SKIN.style(Color(1, 1, 1, 0.0), Color(SKIN.GOLD, 0.5), 3, 120))
	ring.modulate = Color(1, 1, 1, 0.6)
	root.add_child(ring)

	var ring_inner: Panel = Panel.new()
	ring_inner.name = "WakeRingInner"
	ring_inner.position = Vector2(400, 220)
	ring_inner.size = Vector2(160, 160)
	ring_inner.pivot_offset = Vector2(80, 80)
	ring_inner.scale = Vector2(1.28, 1.28)
	ring_inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ring_inner.add_theme_stylebox_override("panel", SKIN.style(Color(1, 1, 1, 0.0), Color(SKIN.GOLD, 0.65), 2, 80))
	ring_inner.modulate = Color(1, 1, 1, 0.55)
	root.add_child(ring_inner)

	var half: float = WAKE_DURATION * 0.5
	var tw: Tween = root.create_tween()
	tw.set_parallel(true)
	tw.tween_property(veil, "modulate:a", 0.0, WAKE_DURATION)
	tw.tween_property(ring, "scale", Vector2(0.55, 0.55), WAKE_DURATION).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(ring, "modulate:a", 0.0, WAKE_DURATION)
	tw.tween_property(ring_inner, "scale", Vector2(0.38, 0.38), WAKE_DURATION - 0.10).set_delay(0.10).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(ring_inner, "modulate:a", 0.0, WAKE_DURATION - 0.10).set_delay(0.10)
	tw.set_parallel(false)
	tw.tween_callback(_wake_mid.bind(on_mid)).set_delay(half)
	tw.tween_callback(func() -> void: _finish_layer("wake", root, on_done, true))
	_layers["wake"] = {"root": root, "tween": tw}

func _wake_mid(on_mid: Callable) -> void:
	if on_mid.is_valid():
		on_mid.call()


class PickupRippleRing extends Control:
	var _radius: float = 16.0
	var _col: Color = Color("#ebc389")

	func setup(r: float, c: Color) -> void:
		_radius = r
		_col = c
		size = Vector2(r * 2.0, r * 2.0)
		custom_minimum_size = size
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		queue_redraw()

	func _draw() -> void:
		var center := Vector2(_radius, _radius)
		draw_arc(center, _radius - 1.5, 0.0, TAU, 32, _col, 1.8, true)
		draw_arc(center, maxf(2.0, _radius * 0.65), 0.0, TAU, 24, Color(_col, _col.a * 0.42), 1.0, true)
