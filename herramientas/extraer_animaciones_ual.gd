extends SceneTree
## Extrae de los GLB de Quaternius UAL (ya importados con retarget) la
## [AnimationLibrary] con los clips que usa el juego, y regenera el inventario
## [code]docs/assets/quaternius_ual.md[/code]. Determinista: se puede repetir.
## [codeblock]
## godot --headless --path . -s res://herramientas/extraer_animaciones_ual.gd
## [/codeblock]

const RUTA_GLB_UAL1 := "res://assets/personajes/quaternius_ual/ual1/ual1_standard.glb"
const RUTA_LIBRERIA_UAL1 := "res://assets/personajes/quaternius_ual/ual1/animaciones_ual1.res"
const RUTA_INVENTARIO := "res://docs/assets/quaternius_ual.md"

## Clips que se copian a la librería (mapeo de la FSM y sus alternativas).
const CLIPS_USADOS: Array[StringName] = [
	&"Idle",
	&"Walk",
	&"Sprint",
	&"Jog_Fwd",
	&"Crouch_Idle",
	&"Crouch_Fwd",
	&"Punch_Jab",
	&"Punch_Cross",
	&"Death01",
]
const CLIPS_EN_BUCLE: Array[StringName] = [
	&"Idle",
	&"Walk",
	&"Sprint",
	&"Jog_Fwd",
	&"Crouch_Idle",
	&"Crouch_Fwd",
]

## Lista de clips gratuitos de UAL 1 según el visor oficial (spec, dic 2026).
const LISTA_VISOR_UAL1: Array[StringName] = [
	&"Crouch_Fwd",
	&"Crouch_Idle",
	&"Dance",
	&"Death01",
	&"Driving",
	&"Fixing_Kneeling",
	&"Hit_Chest",
	&"Hit_Head",
	&"Idle",
	&"Idle_Talking",
	&"Idle_Torch",
	&"Interact",
	&"Jog_Fwd",
	&"Jump",
	&"Jump_Start",
	&"Jump_Land",
	&"PickUp_Table",
	&"Pistol_Aim_Down",
	&"Pistol_Aim_Neutral",
	&"Pistol_Aim_Up",
	&"Pistol_Idle",
	&"Pistol_Reload",
	&"Pistol_Shoot",
	&"Punch_Cross",
	&"Punch_Jab",
	&"Push",
	&"Roll",
	&"Roll_RM",
	&"Sitting_Enter",
	&"Sitting_Exit",
	&"Sitting_Idle",
	&"Sitting_Talking",
	&"Spell_Simple_Enter",
	&"Spell_Simple_Exit",
	&"Spell_Simple_Idle",
	&"Spell_Simple_Shoot",
	&"Sprint",
	&"Swim_Fwd",
	&"Swim_Idle",
	&"Sword_Attack",
	&"Sword_Attack_RM",
	&"Sword_Idle",
	&"Walk",
	&"Walk_Formal",
]


func _init() -> void:
	var escena: PackedScene = load(RUTA_GLB_UAL1)
	var raiz: Node = escena.instantiate()
	var reproductor: AnimationPlayer = raiz.find_children("*", "AnimationPlayer", true, false)[0]
	var esqueleto: Skeleton3D = raiz.find_children("*", "Skeleton3D", true, false)[0]
	var malla: MeshInstance3D = raiz.find_children("*", "MeshInstance3D", true, false)[0]

	var error := _guardar_libreria(reproductor)
	if error == OK:
		error = _escribir_inventario(reproductor, esqueleto, malla)
	raiz.free()
	quit(0 if error == OK else 1)


func _guardar_libreria(reproductor: AnimationPlayer) -> Error:
	var libreria := AnimationLibrary.new()
	for nombre: StringName in CLIPS_USADOS:
		if not reproductor.has_animation(nombre):
			push_error("Falta el clip %s en %s" % [nombre, RUTA_GLB_UAL1])
			return ERR_DOES_NOT_EXIST
		var clip: Animation = reproductor.get_animation(nombre).duplicate(true)
		clip.resource_name = nombre
		clip.loop_mode = (
			Animation.LOOP_LINEAR if CLIPS_EN_BUCLE.has(nombre) else Animation.LOOP_NONE
		)
		libreria.add_animation(nombre, clip)
	var error := ResourceSaver.save(libreria, RUTA_LIBRERIA_UAL1)
	print("Librería guardada en %s: %s" % [RUTA_LIBRERIA_UAL1, error_string(error)])
	return error


func _escribir_inventario(
	reproductor: AnimationPlayer, esqueleto: Skeleton3D, malla: MeshInstance3D
) -> Error:
	var nombres: PackedStringArray = reproductor.get_animation_list()
	var lineas: PackedStringArray = []
	lineas.append("# Quaternius Universal Animation Library: inventario")
	lineas.append("")
	lineas.append("Generado por `res://herramientas/extraer_animaciones_ual.gd`. No editar a mano.")
	lineas.append("")
	lineas.append("## Origen y licencia")
	lineas.append("")
	lineas.append(
		"- UAL 1 Standard (gratuita, CC0), versión `Standard-1.0` de la Godot Asset Store"
	)
	lineas.append("  (`store.godotengine.org/asset/quaternius/universal-animation-library/`).")
	(
		lineas
		. append(
			"  Se usa `Godot/AnimationLibrary_Godot_Standard.glb`, copiado como `ual1/ual1_standard.glb`."
		)
	)
	lineas.append("- UAL 2 Standard: **pendiente de descarga** (itch.io no permite automatizarla).")
	lineas.append("- Licencia: `assets/personajes/quaternius_ual/LICENSE_quaternius.txt`.")
	lineas.append("")
	lineas.append("## Comprobaciones")
	lineas.append("")
	var aabb := malla.get_aabb()
	lineas.append(
		(
			"- Maniquí: sí, malla `%s` dentro del GLB, %.2f m de alto (sin corregir escala)."
			% [malla.name, aabb.size.y]
		)
	)
	(
		lineas
		. append(
			(
				"- Esqueleto: %d huesos, retarget a `SkeletonProfileHumanoid` con `mapa_huesos_ual.tres`;"
				% esqueleto.get_bone_count()
			)
		)
	)
	lineas.append(
		"  el nodo pasa a llamarse `%s` y las pistas usan nombres del perfil." % esqueleto.name
	)
	lineas.append("- Comparación de esqueletos UAL 1 / UAL 2: pendiente (falta UAL 2).")
	lineas.append(
		"- Root motion: los clips de locomoción vienen en el sitio (variantes `_RM` aparte);"
	)
	lineas.append("  el movimiento lo manda el `CharacterBody3D`.")
	(
		lineas
		. append(
			"- Al importar, Godot quita el sufijo `_Loop` y activa el bucle (p. ej. `Walk_Loop` → `Walk`)."
		)
	)
	lineas.append("")
	lineas.append("## Diferencias con la lista del visor (spec 2.2)")
	lineas.append("")
	var de_mas: PackedStringArray = []
	for nombre: String in nombres:
		if not LISTA_VISOR_UAL1.has(StringName(nombre)):
			de_mas.append("`%s`" % nombre)
	var faltan: PackedStringArray = []
	for nombre: StringName in LISTA_VISOR_UAL1:
		if not nombres.has(String(nombre)):
			faltan.append("`%s`" % nombre)
	lineas.append("- Clips de más en el GLB: %s." % (", ".join(de_mas) if de_mas else "ninguno"))
	lineas.append(
		"- Clips de la lista que faltan: %s." % (", ".join(faltan) if faltan else "ninguno")
	)
	lineas.append("")
	lineas.append("## Clips de UAL 1 (%d)" % nombres.size())
	lineas.append("")
	lineas.append("| Clip | Duración (s) | Bucle | En `animaciones_ual1.res` |")
	lineas.append("|---|---|---|---|")
	for nombre: String in nombres:
		var clip: Animation = reproductor.get_animation(nombre)
		var en_bucle := clip.loop_mode != Animation.LOOP_NONE
		var usado := CLIPS_USADOS.has(StringName(nombre))
		lineas.append(
			(
				"| %s | %.3f | %s | %s |"
				% [nombre, clip.length, "sí" if en_bucle else "no", "sí" if usado else ""]
			)
		)
	lineas.append("")

	DirAccess.make_dir_recursive_absolute(RUTA_INVENTARIO.get_base_dir())
	var archivo := FileAccess.open(RUTA_INVENTARIO, FileAccess.WRITE)
	if archivo == null:
		return FileAccess.get_open_error()
	archivo.store_string("\n".join(lineas))
	archivo.close()
	print("Inventario escrito en %s" % RUTA_INVENTARIO)
	return OK
