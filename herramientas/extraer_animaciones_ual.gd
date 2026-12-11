extends SceneTree
## Extrae de los GLB de Quaternius UAL 1 y UAL 2 (ya importados con retarget) la
## [AnimationLibrary] con los clips que usa el juego, y regenera el inventario
## [code]docs/assets/quaternius_ual.md[/code]. Determinista: se puede repetir.
## [codeblock]
## godot --headless --path . -s res://herramientas/extraer_animaciones_ual.gd
## [/codeblock]
##
## Tras el retarget todos los clips animan [code]%GeneralSkeleton[/code] con huesos
## del perfil humanoide, así que se juntan en una sola librería ([code]ual/…[/code])
## que sirve para cualquier modelo de [code]quaternius_ual/[/code]. El bucle de
## cada clip es el de la importación (Godot lo activa por el sufijo [code]_Loop[/code]).

const DIR_UAL := "res://assets/personajes/quaternius_ual/"
const RUTA_LIBRERIA := DIR_UAL + "animaciones_ual.res"
const RUTA_INVENTARIO := "res://docs/assets/quaternius_ual.md"
const RUTA_MANIQUI_F := DIR_UAL + "maniqui_f/maniqui_f.glb"

## Clips de UAL 1 que se copian a la librería (mapeo de la FSM y sus alternativas).
const CLIPS_USADOS_UAL1: Array[StringName] = [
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

## Clips de UAL 2 que se copian a la librería (alternativa al ataque).
const CLIPS_USADOS_UAL2: Array[StringName] = [
	&"Melee_Hook",
	&"Melee_Hook_Rec",
]

## Lista de clips gratuitos de UAL 1 según el visor oficial (dic 2026).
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

## Lista de clips gratuitos de UAL 2 según el visor oficial (dic 2026). El visor
## nombra con [code]_RM[/code] los que en el GLB sin root motion no lo llevan.
const LISTA_VISOR_UAL2: Array[StringName] = [
	&"Chest_Open",
	&"ClimbUp_1m_RM",
	&"Consume",
	&"Farm_Harvest",
	&"Farm_PlantSeed",
	&"Farm_Watering",
	&"Hit_Knockback",
	&"Hit_Knockback_RM",
	&"Idle_FoldArms",
	&"Idle_Lantern",
	&"Idle_No",
	&"Idle_Rail",
	&"Idle_Rail_Call",
	&"Idle_Shield",
	&"Idle_Shield_Break",
	&"Idle_TalkingPhone",
	&"LayToIdle",
	&"Melee_Hook",
	&"Melee_Hook_Rec",
	&"NinjaJump_Idle",
	&"NinjaJump_Start",
	&"NinjaJump_Land",
	&"OverhandThrow",
	&"Shield_Dash_RM",
	&"Shield_OneShot",
	&"Slide",
	&"Slide_Start",
	&"Slide_Exit",
	&"Sword_Block",
	&"Sword_Dash_RM",
	&"Sword_Regular_A",
	&"Sword_Regular_A_Rec",
	&"Sword_Regular_B",
	&"Sword_Regular_B_Rec",
	&"Sword_Regular_C",
	&"Sword_Regular_Combo",
	&"TreeChopping",
	&"Walk_Carry",
	&"Yes",
	&"Zombie_Idle",
	&"Zombie_Scratch",
	&"Zombie_Walk_Fwd",
]

## Fuentes de clips, en orden. [code]glb[/code] es la ruta, [code]origen[/code]
## el texto para el inventario.
const FUENTES: Array[Dictionary] = [
	{
		"nombre": "UAL 1",
		"glb": DIR_UAL + "ual1/ual1_standard.glb",
		"usados": CLIPS_USADOS_UAL1,
		"visor": LISTA_VISOR_UAL1,
		"origen":
		(
			"UAL 1 Standard (gratuita, CC0), versión `Standard-1.0` de la Godot Asset Store"
			+ " (`store.godotengine.org/asset/quaternius/universal-animation-library/`)."
			+ " Se usa `Godot/AnimationLibrary_Godot_Standard.glb`, copiado como"
			+ " `ual1/ual1_standard.glb`."
		),
	},
	{
		"nombre": "UAL 2",
		"glb": DIR_UAL + "ual2/ual2_standard.glb",
		"usados": CLIPS_USADOS_UAL2,
		"visor": LISTA_VISOR_UAL2,
		"origen":
		(
			"UAL 2 Standard (gratuita, CC0), zip `Universal Animation Library 2[Standard].zip`"
			+ " de la página de Quaternius en itch.io."
			+ " Se usa `Unreal-Godot/UAL2_Standard.glb` (sin root motion), copiado como"
			+ " `ual2/ual2_standard.glb`. La variante `UAL2_Standard_RM.glb` no se importa."
		),
	},
]


## Datos de un GLB importado.
class Modelo:
	var raiz: Node
	var reproductor: AnimationPlayer
	var esqueleto: Skeleton3D
	var malla: MeshInstance3D

	func _init(ruta: String) -> void:
		raiz = (load(ruta) as PackedScene).instantiate()
		var reproductores := raiz.find_children("*", "AnimationPlayer", true, false)
		reproductor = reproductores[0] if reproductores else null
		esqueleto = raiz.find_children("*", "Skeleton3D", true, false)[0]
		malla = raiz.find_children("*", "MeshInstance3D", true, false)[0]


func _init() -> void:
	var modelos: Array[Modelo] = []
	for fuente: Dictionary in FUENTES:
		modelos.append(Modelo.new(fuente["glb"]))
	var maniqui_f := Modelo.new(RUTA_MANIQUI_F)

	var error := _guardar_libreria(modelos)
	if error == OK:
		error = _escribir_inventario(modelos, maniqui_f)
	for modelo: Modelo in modelos:
		modelo.raiz.free()
	maniqui_f.raiz.free()
	quit(0 if error == OK else 1)


func _guardar_libreria(modelos: Array[Modelo]) -> Error:
	var libreria := AnimationLibrary.new()
	for i in FUENTES.size():
		var fuente := FUENTES[i]
		var reproductor := modelos[i].reproductor
		var usados: Array[StringName] = fuente["usados"]
		for nombre: StringName in usados:
			if not reproductor.has_animation(nombre):
				push_error("Falta el clip %s en %s" % [nombre, fuente["glb"]])
				return ERR_DOES_NOT_EXIST
			if libreria.has_animation(nombre):
				push_error("Clip repetido entre fuentes: %s" % nombre)
				return ERR_ALREADY_EXISTS
			var clip: Animation = reproductor.get_animation(nombre).duplicate(true)
			clip.resource_name = nombre
			libreria.add_animation(nombre, clip)
	var error := ResourceSaver.save(libreria, RUTA_LIBRERIA)
	print("Librería guardada en %s: %s" % [RUTA_LIBRERIA, error_string(error)])
	return error


func _escribir_inventario(modelos: Array[Modelo], maniqui_f: Modelo) -> Error:
	var lineas: PackedStringArray = []
	lineas.append("# Quaternius Universal Animation Library: inventario")
	lineas.append("")
	lineas.append("Generado por `res://herramientas/extraer_animaciones_ual.gd`. No editar a mano.")
	lineas.append("")
	lineas.append("## Origen y licencia")
	lineas.append("")
	for fuente: Dictionary in FUENTES:
		lineas.append("- %s" % fuente["origen"])
	lineas.append(
		(
			"- Maniquí femenino: `Female Mannequin/Unreal-Godot/Mannequin_F.glb` del zip de UAL 2,"
			+ " copiado como `maniqui_f/maniqui_f.glb` (sin clips: usa los de la librería)."
		)
	)
	lineas.append("- Licencia (CC0): `assets/personajes/quaternius_ual/LICENSE_quaternius.txt`.")
	lineas.append("")
	lineas.append("## Comprobaciones")
	lineas.append("")
	lineas.append_array(_comprobaciones(modelos, maniqui_f))
	lineas.append("")
	lineas.append("## Librería `animaciones_ual.res`")
	lineas.append("")
	lineas.append(
		(
			"Prefijo `ual/` en el `AnimationPlayer`. Para añadir un clip: ponerlo en"
			+ " `CLIPS_USADOS_*` de la herramienta y volver a ejecutarla."
		)
	)
	for i in FUENTES.size():
		lineas.append("")
		lineas.append_array(_seccion_fuente(FUENTES[i], modelos[i].reproductor))
	lineas.append("")

	DirAccess.make_dir_recursive_absolute(RUTA_INVENTARIO.get_base_dir())
	var archivo := FileAccess.open(RUTA_INVENTARIO, FileAccess.WRITE)
	if archivo == null:
		return FileAccess.get_open_error()
	archivo.store_string("\n".join(lineas))
	archivo.close()
	print("Inventario escrito en %s" % RUTA_INVENTARIO)
	return OK


func _comprobaciones(modelos: Array[Modelo], maniqui_f: Modelo) -> PackedStringArray:
	var lineas: PackedStringArray = []
	var todos: Array[Modelo] = modelos.duplicate()
	todos.append(maniqui_f)
	var nombres: PackedStringArray = []
	for fuente: Dictionary in FUENTES:
		nombres.append(fuente["nombre"])
	nombres.append("maniquí F")
	for i in todos.size():
		var modelo := todos[i]
		(
			lineas
			. append(
				(
					"- %s: malla `%s`, %.2f m de alto; esqueleto `%s` con %d huesos."
					% [
						nombres[i],
						modelo.malla.name,
						modelo.malla.get_aabb().size.y,
						modelo.esqueleto.name,
						modelo.esqueleto.get_bone_count(),
					]
				)
			)
		)
	lineas.append(
		(
			"- Retarget a `SkeletonProfileHumanoid` (`mapa_huesos_ual1.tres` para el rig Rigify"
			+ " de UAL 1, `mapa_huesos_ual2.tres` para el de UAL 2 y el maniquí F). Las pistas"
			+ " quedan como `%GeneralSkeleton:<hueso del perfil>`, independientes de la jerarquía."
		)
	)
	lineas.append(
		(
			"- En UAL 2 se quitan las pistas de huesos sin mapear (`*_leaf_*`, puntas de dedos y"
			+ " pies): el perfil y el maniquí de UAL 1 no los tienen."
		)
	)
	var perfil := SkeletonProfileHumanoid.new()
	lineas.append(
		(
			"- Reposo UAL 1 frente a UAL 2: diferencia máxima entre huesos del perfil de %.1f mm"
			% (_diferencia_reposo(modelos[0].esqueleto, modelos[1].esqueleto, perfil) * 1000.0)
		)
	)
	lineas.append("  (mismo esqueleto con otros nombres).")
	lineas.append(
		(
			"- Reposo maniquí F frente a UAL 2: diferencia máxima de %.1f mm"
			% (_diferencia_reposo(maniqui_f.esqueleto, modelos[1].esqueleto, perfil) * 1000.0)
		)
	)
	lineas.append(
		(
			"  (proporciones femeninas; la pose de cada clip es la misma: ver"
			+ " `test/integration/retarget_ual_test.gd`)."
		)
	)
	lineas.append(
		(
			"- Root motion: los clips usados vienen en el sitio; el movimiento lo manda el"
			+ " `CharacterBody3D`."
		)
	)
	lineas.append(
		(
			"- Al importar, Godot quita el sufijo `_Loop` y activa el bucle"
			+ " (p. ej. `Walk_Loop` → `Walk`)."
		)
	)
	return lineas


## Mayor distancia (m) entre la posición de reposo global de los huesos del perfil
## en dos esqueletos retargeteados.
func _diferencia_reposo(a: Skeleton3D, b: Skeleton3D, perfil: SkeletonProfile) -> float:
	var maxima := 0.0
	for i in perfil.bone_size:
		var hueso := perfil.get_bone_name(i)
		var en_a := a.find_bone(hueso)
		var en_b := b.find_bone(hueso)
		if en_a < 0 or en_b < 0:
			continue
		var distancia := a.get_bone_global_rest(en_a).origin.distance_to(
			b.get_bone_global_rest(en_b).origin
		)
		maxima = maxf(maxima, distancia)
	return maxima


func _seccion_fuente(fuente: Dictionary, reproductor: AnimationPlayer) -> PackedStringArray:
	var lineas: PackedStringArray = []
	var nombres: PackedStringArray = reproductor.get_animation_list()
	var visor: Array[StringName] = fuente["visor"]
	var usados: Array[StringName] = fuente["usados"]
	lineas.append("## Clips de %s (%d)" % [fuente["nombre"], nombres.size()])
	lineas.append("")
	var de_mas: PackedStringArray = []
	for nombre: String in nombres:
		if not visor.has(StringName(nombre)):
			de_mas.append("`%s`" % nombre)
	var faltan: PackedStringArray = []
	for nombre: StringName in visor:
		if not nombres.has(String(nombre)):
			faltan.append("`%s`" % nombre)
	lineas.append("Diferencias con la lista del visor oficial:")
	lineas.append("")
	lineas.append(
		"- En el GLB y no en el visor: %s." % (", ".join(de_mas) if de_mas else "ninguno")
	)
	lineas.append(
		"- En el visor y no en el GLB: %s." % (", ".join(faltan) if faltan else "ninguno")
	)
	lineas.append("")
	lineas.append("| Clip | Duración (s) | Bucle | En la librería |")
	lineas.append("|---|---|---|---|")
	for nombre: String in nombres:
		var clip: Animation = reproductor.get_animation(nombre)
		var en_bucle := clip.loop_mode != Animation.LOOP_NONE
		(
			lineas
			. append(
				(
					"| %s | %.3f | %s | %s |"
					% [
						nombre,
						clip.length,
						"sí" if en_bucle else "no",
						"sí" if usados.has(StringName(nombre)) else "",
					]
				)
			)
		)
	return lineas
