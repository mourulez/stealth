extends SceneTree
## Configura la importación del GLB de Quaternius UAL para retarget humanoide.
##
## Crea un [BoneMap] (esqueleto Rigify "DEF-*" → [SkeletonProfileHumanoid]) y lo
## asigna al Skeleton3D en el [code].import[/code] del GLB. Determinista: se puede
## repetir. Después hay que reimportar:
## [codeblock]
## godot --headless --path . -s res://herramientas/configurar_importacion_ual.gd
## godot --headless --path . --import
## [/codeblock]

const RUTA_GLB_UAL1 := "res://assets/personajes/quaternius_ual/ual1/ual1_standard.glb"
const RUTA_MAPA_HUESOS := "res://assets/personajes/quaternius_ual/mapa_huesos_ual.tres"
const NODO_ESQUELETO := "PATH:Rig/Skeleton3D"

## Hueso del perfil humanoide → hueso del rig de Quaternius (Rigify).
const MAPA: Dictionary[StringName, StringName] = {
	&"Root": &"root",
	&"Hips": &"DEF-hips",
	&"Spine": &"DEF-spine.001",
	&"Chest": &"DEF-spine.002",
	&"UpperChest": &"DEF-spine.003",
	&"Neck": &"DEF-neck",
	&"Head": &"DEF-head",
	&"LeftShoulder": &"DEF-shoulder.L",
	&"LeftUpperArm": &"DEF-upper_arm.L",
	&"LeftLowerArm": &"DEF-forearm.L",
	&"LeftHand": &"DEF-hand.L",
	&"LeftThumbMetacarpal": &"DEF-thumb.01.L",
	&"LeftThumbProximal": &"DEF-thumb.02.L",
	&"LeftThumbDistal": &"DEF-thumb.03.L",
	&"LeftIndexProximal": &"DEF-f_index.01.L",
	&"LeftIndexIntermediate": &"DEF-f_index.02.L",
	&"LeftIndexDistal": &"DEF-f_index.03.L",
	&"LeftMiddleProximal": &"DEF-f_middle.01.L",
	&"LeftMiddleIntermediate": &"DEF-f_middle.02.L",
	&"LeftMiddleDistal": &"DEF-f_middle.03.L",
	&"LeftRingProximal": &"DEF-f_ring.01.L",
	&"LeftRingIntermediate": &"DEF-f_ring.02.L",
	&"LeftRingDistal": &"DEF-f_ring.03.L",
	&"LeftLittleProximal": &"DEF-f_pinky.01.L",
	&"LeftLittleIntermediate": &"DEF-f_pinky.02.L",
	&"LeftLittleDistal": &"DEF-f_pinky.03.L",
	&"RightShoulder": &"DEF-shoulder.R",
	&"RightUpperArm": &"DEF-upper_arm.R",
	&"RightLowerArm": &"DEF-forearm.R",
	&"RightHand": &"DEF-hand.R",
	&"RightThumbMetacarpal": &"DEF-thumb.01.R",
	&"RightThumbProximal": &"DEF-thumb.02.R",
	&"RightThumbDistal": &"DEF-thumb.03.R",
	&"RightIndexProximal": &"DEF-f_index.01.R",
	&"RightIndexIntermediate": &"DEF-f_index.02.R",
	&"RightIndexDistal": &"DEF-f_index.03.R",
	&"RightMiddleProximal": &"DEF-f_middle.01.R",
	&"RightMiddleIntermediate": &"DEF-f_middle.02.R",
	&"RightMiddleDistal": &"DEF-f_middle.03.R",
	&"RightRingProximal": &"DEF-f_ring.01.R",
	&"RightRingIntermediate": &"DEF-f_ring.02.R",
	&"RightRingDistal": &"DEF-f_ring.03.R",
	&"RightLittleProximal": &"DEF-f_pinky.01.R",
	&"RightLittleIntermediate": &"DEF-f_pinky.02.R",
	&"RightLittleDistal": &"DEF-f_pinky.03.R",
	&"LeftUpperLeg": &"DEF-thigh.L",
	&"LeftLowerLeg": &"DEF-shin.L",
	&"LeftFoot": &"DEF-foot.L",
	&"LeftToes": &"DEF-toe.L",
	&"RightUpperLeg": &"DEF-thigh.R",
	&"RightLowerLeg": &"DEF-shin.R",
	&"RightFoot": &"DEF-foot.R",
	&"RightToes": &"DEF-toe.R",
}


func _init() -> void:
	var error := _guardar_mapa_huesos()
	if error == OK:
		error = _configurar_import(RUTA_GLB_UAL1)
	quit(0 if error == OK else 1)


func _guardar_mapa_huesos() -> Error:
	var perfil := SkeletonProfileHumanoid.new()
	var mapa := BoneMap.new()
	mapa.profile = perfil
	for hueso_perfil: StringName in MAPA:
		if perfil.find_bone(hueso_perfil) < 0:
			push_error("El perfil humanoide no tiene el hueso %s" % hueso_perfil)
			return ERR_INVALID_DATA
		mapa.set_skeleton_bone_name(hueso_perfil, MAPA[hueso_perfil])
	var error := ResourceSaver.save(mapa, RUTA_MAPA_HUESOS)
	print("Mapa de huesos guardado en %s: %s" % [RUTA_MAPA_HUESOS, error_string(error)])
	return error


func _configurar_import(ruta_glb: String) -> Error:
	var ruta_import := ruta_glb + ".import"
	var config := ConfigFile.new()
	var error := config.load(ruta_import)
	if error != OK:
		push_error("No se pudo leer %s (¿falta una primera importación?)" % ruta_import)
		return error
	var subrecursos: Dictionary = config.get_value("params", "_subresources", {})
	var nodos: Dictionary = subrecursos.get("nodes", {})
	var opciones_esqueleto: Dictionary = nodos.get(NODO_ESQUELETO, {})
	opciones_esqueleto["retarget/bone_map"] = load(RUTA_MAPA_HUESOS)
	nodos[NODO_ESQUELETO] = opciones_esqueleto
	subrecursos["nodes"] = nodos
	config.set_value("params", "_subresources", subrecursos)
	error = config.save(ruta_import)
	print("Importación configurada en %s: %s" % [ruta_import, error_string(error)])
	return error
