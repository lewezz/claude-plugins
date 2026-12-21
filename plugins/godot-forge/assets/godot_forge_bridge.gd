extends Node
## godot-forge — agent bridge.
## Autoload INACTIVE unless the game is launched with --gf-* user args
## (after "--" on the command line). Frees itself in release builds.
##
## Arguments:
##   --gf-frames=N            frames to simulate before quitting (default 120)
##   --gf-input=SPEC          input sequence: "wait:30,move_right:60,jump:5,move_right+jump:20"
##   --gf-shot=PATH.png       save a screenshot at the end (not with --headless)
##   --gf-shots-every=N       also a screenshot every N frames (PATH_0001.png, ...)
##   --gf-sheet=PATH.png      contact sheet: one image with a thumbnail every --gf-sheet-every frames
##   --gf-sheet-every=N       frames between sheet thumbnails (default 60); max 12 thumbnails, evenly kept
##   --gf-sheet-cols=N        thumbnails per row (default 3)
##   --gf-report=PATH.json    JSON report: scene tree, watched properties, metrics
##   --gf-tree-depth=N        max tree depth in the report (default 6)
##   --gf-watch=A:prop;B:prop paths (relative to the current scene) and properties to record
##   --gf-timescale=X         Engine.time_scale

var _args := {}
var _frame := 0
var _watch_log: Array = []
var _sheet_imgs: Array = []
var _sheet_frames: Array = []
const SHEET_MAX: int = 12
const SHEET_THUMB_W: int = 640

func _ready() -> void:
	if not OS.is_debug_build():
		queue_free()
		return
	for a in OS.get_cmdline_user_args():
		if String(a).begins_with("--gf-"):
			var kv: PackedStringArray = String(a).substr(5).split("=", true, 1)
			_args[kv[0]] = kv[1] if kv.size() > 1 else "true"
	if _args.is_empty():
		set_process(false)
		return
	process_mode = Node.PROCESS_MODE_ALWAYS
	if _args.has("timescale"):
		Engine.time_scale = float(_args["timescale"])
	print("[GF] bridge active: ", _args)
	_run.call_deferred()

func _run() -> void:
	var total: int = int(_args.get("frames", "120"))
	var segments := _parse_input(String(_args.get("input", "")))
	var shots_every: int = int(_args.get("shots-every", "0"))
	var start_ms := Time.get_ticks_msec()

	# Wait for the main scene to be ready
	await get_tree().process_frame
	await get_tree().process_frame

	for seg in segments:
		for action in seg["actions"]:
			Input.action_press(action)
		for i in int(seg["frames"]):
			await _step(shots_every)
		for action in seg["actions"]:
			Input.action_release(action)
	while _frame < total:
		await _step(shots_every)

	var report := {
		"frames": _frame,
		"elapsed_ms": Time.get_ticks_msec() - start_ms,
		"fps": Engine.get_frames_per_second(),
		"current_scene": _scene_path(),
		"watch": _watch_log,
		"tree": _dump(get_tree().root, 0, int(_args.get("tree-depth", "6"))),
		"orphan_nodes": Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT),
		"object_count": Performance.get_monitor(Performance.OBJECT_COUNT),
	}
	if _args.has("shot"):
		await _screenshot(String(_args["shot"]))
	if _args.has("sheet"):
		_save_sheet(String(_args["sheet"]))
	if _args.has("report"):
		var f := FileAccess.open(String(_args["report"]), FileAccess.WRITE)
		if f:
			f.store_string(JSON.stringify(report, "  "))
			f.close()
			print("[GF] report: ", _args["report"])
		else:
			push_error("[GF] could not write the report to %s" % _args["report"])
	print("[GF] DONE frames=%d" % _frame)
	get_tree().quit(0)

func _step(shots_every: int) -> void:
	await get_tree().process_frame
	_frame += 1
	if _args.has("watch") and (_frame % 10 == 0):
		_sample_watch()
	if shots_every > 0 and _args.has("shot") and _frame % shots_every == 0:
		var base: String = String(_args["shot"]).get_basename()
		await _screenshot("%s_%04d.png" % [base, _frame])
	if _args.has("sheet"):
		var every: int = maxi(1, int(_args.get("sheet-every", "60")))
		if _frame % every == 0:
			await _sheet_capture()

func _sheet_capture() -> void:
	await RenderingServer.frame_post_draw
	var tex: ViewportTexture = get_viewport().get_texture()
	var img: Image = tex.get_image() if tex else null
	if img == null or img.is_empty():
		return
	var h: int = int(round(float(img.get_height()) * SHEET_THUMB_W / float(img.get_width())))
	img.resize(SHEET_THUMB_W, maxi(1, h), Image.INTERPOLATE_BILINEAR)
	_sheet_imgs.append(img)
	_sheet_frames.append(_frame)

func _save_sheet(path: String) -> void:
	if _sheet_imgs.is_empty():
		push_warning("[GF] sheet unavailable (--headless mode, or fewer frames than --gf-sheet-every)")
		return
	# Keep at most SHEET_MAX thumbnails, evenly spread over the run
	var keep: Array = []
	var keep_frames: Array = []
	var n: int = _sheet_imgs.size()
	var count: int = mini(n, SHEET_MAX)
	for i in count:
		var idx: int = n - 1
		if count > 1:
			idx = floori(float(i) * float(n - 1) / float(count - 1))
		keep.append(_sheet_imgs[idx])
		keep_frames.append(_sheet_frames[idx])
	var cols: int = clampi(int(_args.get("sheet-cols", "3")), 1, 6)
	var rows: int = int(ceil(float(keep.size()) / float(cols)))
	var first: Image = keep[0]
	var tw: int = first.get_width()
	var th: int = first.get_height()
	var gap: int = 4
	var sheet: Image = first.duplicate() as Image
	sheet.resize(cols * tw + (cols - 1) * gap, rows * th + (rows - 1) * gap, Image.INTERPOLATE_NEAREST)
	sheet.fill(Color(0.1, 0.1, 0.1))
	for i in keep.size():
		var im: Image = keep[i]
		var dst: Vector2i = Vector2i((i % cols) * (tw + gap), floori(float(i) / float(cols)) * (th + gap))
		sheet.blit_rect(im, Rect2i(0, 0, mini(tw, im.get_width()), mini(th, im.get_height())), dst)
	var err: Error = sheet.save_png(path)
	if err == OK:
		print("[GF] sheet: ", path, " frames=", keep_frames, " (row-major, ", cols, " per row)")
	else:
		push_error("[GF] error saving sheet: %s" % error_string(err))

func _parse_input(spec: String) -> Array:
	var out: Array = []
	if spec.strip_edges().is_empty():
		return out
	for part in spec.split(",", false):
		var kv: PackedStringArray = String(part).strip_edges().split(":")
		var frames: int = int(kv[1]) if kv.size() > 1 else 1
		var actions: Array = []
		if kv[0] != "wait":
			for a in kv[0].split("+", false):
				if InputMap.has_action(a):
					actions.append(a)
				else:
					push_warning("[GF] unknown input action: '%s' (check Project Settings > Input Map)" % a)
		out.append({"actions": actions, "frames": frames})
	return out

func _sample_watch() -> void:
	var scene := get_tree().current_scene
	if scene == null:
		return
	var sample := {"frame": _frame}
	for item in String(_args["watch"]).split(";", false):
		var parts: PackedStringArray = String(item).split(":")
		if parts.size() != 2:
			continue
		var node := scene.get_node_or_null(NodePath(parts[0]))
		var key: String = String(item)
		if node == null:
			sample[key] = "<node not found>"
		else:
			sample[key] = var_to_str(node.get(parts[1]))
	_watch_log.append(sample)

func _screenshot(path: String) -> void:
	await RenderingServer.frame_post_draw
	var tex := get_viewport().get_texture()
	var img: Image = tex.get_image() if tex else null
	if img == null or img.is_empty():
		push_warning("[GF] screenshot unavailable (--headless mode?)")
		return
	var err := img.save_png(path)
	if err == OK:
		print("[GF] screenshot: ", path)
	else:
		push_error("[GF] error saving screenshot: %s" % error_string(err))

func _scene_path() -> String:
	var s := get_tree().current_scene
	return s.scene_file_path if s else ""

func _dump(n: Node, depth: int, max_depth: int) -> Dictionary:
	var d := {"name": String(n.name), "type": n.get_class()}
	var script: Script = n.get_script() as Script
	if script:
		d["script"] = script.resource_path
	if n is Node2D:
		var n2 := n as Node2D
		d["pos"] = [snappedf(n2.global_position.x, 0.01), snappedf(n2.global_position.y, 0.01)]
	elif n is Node3D:
		var p: Vector3 = (n as Node3D).global_position
		d["pos"] = [snappedf(p.x, 0.01), snappedf(p.y, 0.01), snappedf(p.z, 0.01)]
	elif n is Control:
		var c := n as Control
		d["rect"] = [c.global_position.x, c.global_position.y, c.size.x, c.size.y]
	if n is CanvasItem and not (n as CanvasItem).visible:
		d["visible"] = false
	if n is CharacterBody2D:
		var v: Vector2 = (n as CharacterBody2D).velocity
		d["velocity"] = [snappedf(v.x, 0.01), snappedf(v.y, 0.01)]
	elif n is CharacterBody3D:
		var v3: Vector3 = (n as CharacterBody3D).velocity
		d["velocity"] = [snappedf(v3.x, 0.01), snappedf(v3.y, 0.01), snappedf(v3.z, 0.01)]
	elif n is RigidBody2D:
		var lv: Vector2 = (n as RigidBody2D).linear_velocity
		d["velocity"] = [snappedf(lv.x, 0.01), snappedf(lv.y, 0.01)]
	if n.process_mode == Node.PROCESS_MODE_DISABLED:
		d["disabled"] = true
	var kids: Array = []
	if depth < max_depth:
		for c in n.get_children():
			if c == self:
				continue
			kids.append(_dump(c, depth + 1, max_depth))
	elif n.get_child_count() > 0:
		d["children_truncated"] = n.get_child_count()
	if not kids.is_empty():
		d["children"] = kids
	return d
