extends Node
## Godot Forge — puente para agentes.
## Autoload INACTIVO salvo que el juego se lance con argumentos de usuario --gf-*
## (después de "--" en la línea de comandos). En builds de release se elimina solo.
##
## Argumentos:
##   --gf-frames=N            frames a simular antes de terminar (por defecto 120)
##   --gf-input=SPEC          secuencia de input: "wait:30,move_right:60,jump:5,move_right+jump:20"
##   --gf-shot=RUTA.png       guarda una captura al final (no funciona con --headless)
##   --gf-shots-every=N       además, una captura cada N frames (RUTA_0001.png, ...)
##   --gf-report=RUTA.json    informe JSON: árbol de escena, propiedades vigiladas, métricas
##   --gf-tree-depth=N        profundidad máxima del árbol en el informe (por defecto 6)
##   --gf-watch=A:prop;B:prop rutas (relativas a la escena actual) y propiedades a registrar
##   --gf-timescale=X         Engine.time_scale (acelera simulaciones largas)

var _args := {}
var _frame := 0
var _watch_log: Array = []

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
	print("[GF] bridge activo: ", _args)
	_run.call_deferred()

func _run() -> void:
	var total: int = int(_args.get("frames", "120"))
	var segments := _parse_input(String(_args.get("input", "")))
	var shots_every: int = int(_args.get("shots-every", "0"))
	var start_ms := Time.get_ticks_msec()

	# Espera a que la escena principal esté lista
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
	if _args.has("report"):
		var f := FileAccess.open(String(_args["report"]), FileAccess.WRITE)
		if f:
			f.store_string(JSON.stringify(report, "  "))
			f.close()
			print("[GF] informe: ", _args["report"])
		else:
			push_error("[GF] no se pudo escribir el informe en %s" % _args["report"])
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
					push_warning("[GF] acción de input desconocida: '%s' (revisa Project Settings > Input Map)" % a)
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
			sample[key] = "<nodo no encontrado>"
		else:
			sample[key] = var_to_str(node.get(parts[1]))
	_watch_log.append(sample)

func _screenshot(path: String) -> void:
	await RenderingServer.frame_post_draw
	var tex := get_viewport().get_texture()
	var img: Image = tex.get_image() if tex else null
	if img == null or img.is_empty():
		push_warning("[GF] captura no disponible (¿modo --headless?)")
		return
	var err := img.save_png(path)
	if err == OK:
		print("[GF] captura: ", path)
	else:
		push_error("[GF] error guardando captura: %s" % error_string(err))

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
