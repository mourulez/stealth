extends SceneTree
## Configura la importación de los GLB de Quaternius (UAL 1, UAL 2 y maniquí
## femenino) para retarget humanoide.
##
## Hay dos rigs: el de UAL 1 (Rigify, huesos [code]DEF-*[/code]) y el de UAL 2,
## que comparte el maniquí femenino (nombres al estilo Unreal: [code]pelvis[/code],
## [code]spine_01[/code]...). Para cada rig crea un [BoneMap] hacia
## [SkeletonProfileHumanoid] y lo asigna al Skeleton3D en el [code].import[/code]
## de cada GLB. Tras el retarget, todos los esqueletos se llaman
## [code]%GeneralSkeleton[/code] y sus huesos usan los nombres del perfil, así que
## cualquier clip sirve para cualquier modelo. Determinista: se puede repetir.
## Después hay que reimportar:
## [codeblock]
## godot --headless --path . -s res://herramientas/configurar_importacion_ual.gd
## godot --headless --path . --import
## [/codeblock]

const DIR_UAL := "res://assets/personajes/quaternius_ual/"
const RUTA_MAPA_UAL1 := DIR_UAL + "mapa_huesos_ual1.tres"
const RUTA_MAPA_UAL2 := DIR_UAL + "mapa_huesos_ual2.tres"

## Hueso del perfil humanoide → hueso del rig de UAL 1 (Rigify).
const MAPA_UAL1: Dictionary[StringName, StringName] = {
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

## Hueso del perfil humanoide → hueso del rig de UAL 2 y del maniquí femenino.
## Los huesos [code]*_leaf_*[/code] (puntas de dedos y pies) no tienen
## equivalente en el perfil y se quedan sin mapear.
const MAPA_UAL2: Dictionary[StringName, StringName] = {
	&"Root": &"root",
	&"Hips": &"pelvis",
	&"Spine": &"spine_01",
	&"Chest": &"spine_02",
	&"UpperChest": &"spine_03",
	&"Neck": &"neck_01",
	&"Head": &"Head",
	&"LeftShoulder": &"clavicle_l",
	&"LeftUpperArm": &"upperarm_l",
	&"LeftLowerArm": &"lowerarm_l",
	&"LeftHand": &"hand_l",
	&"LeftThumbMetacarpal": &"thumb_01_l",
	&"LeftThumbProximal": &"thumb_02_l",
	&"LeftThumbDistal": &"thumb_03_l",
	&"LeftIndexProximal": &"index_01_l",
	&"LeftIndexIntermediate": &"index_02_l",
	&"LeftIndexDistal": &"index_03_l",
	&"LeftMiddleProximal": &"middle_01_l",
	&"LeftMiddleIntermediate": &"middle_02_l",
	&"LeftMiddleDistal": &"middle_03_l",
	&"LeftRingProximal": &"ring_01_l",
	&"LeftRingIntermediate": &"ring_02_l",
	&"LeftRingDistal": &"ring_03_l",
	&"LeftLittleProximal": &"pinky_01_l",
	&"LeftLittleIntermediate": &"pinky_02_l",
	&"LeftLittleDistal": &"pinky_03_l",
	&"RightShoulder": &"clavicle_r",
	&"RightUpperArm": &"upperarm_r",
	&"RightLowerArm": &"lowerarm_r",
	&"RightHand": &"hand_r",
	&"RightThumbMetacarpal": &"thumb_01_r",
	&"RightThumbProximal": &"thumb_02_r",
	&"RightThumbDistal": &"thumb_03_r",
	&"RightIndexProximal": &"index_01_r",
	&"RightIndexIntermediate": &"index_02_r",
	&"RightIndexDistal": &"index_03_r",
	&"RightMiddleProximal": &"middle_01_r",
	&"RightMiddleIntermediate": &"middle_02_r",
	&"RightMiddleDistal": &"middle_03_r",
	&"RightRingProximal": &"ring_01_r",
	&"RightRingIntermediate": &"ring_02_r",
	&"RightRingDistal": &"ring_03_r",
	&"RightLittleProximal": &"pinky_01_r",
	&"RightLittleIntermediate": &"pinky_02_r",
	&"RightLittleDistal": &"pinky_03_r",
	&"LeftUpperLeg": &"thigh_l",
	&"LeftLowerLeg": &"calf_l",
	&"LeftFoot": &"foot_l",
	&"LeftToes": &"ball_l",
	&"RightUpperLeg": &"thigh_r",
	&"RightLowerLeg": &"calf_r",
	&"RightFoot": &"foot_r",
	&"RightToes": &"ball_r",
}

## GLB → nodo del esqueleto en el GLB, mapa de huesos y si se quitan las pistas
## de huesos sin mapear (los [code]*_leaf_*[/code] de UAL 2: el perfil no los
## tiene y el maniquí de UAL 1 tampoco).
const IMPORTACIONES: Array[Dictionary] = [
	{
		"glb": DIR_UAL + "ual1/ual1_standard.glb",
		"nodo": "PATH:Rig/Skeleton3D",
		"mapa": RUTA_MAPA_UAL1,
		"quitar_sin_mapear": false,
	},
	{
		"glb": DIR_UAL + "ual2/ual2_standard.glb",
		"nodo": "PATH:Armature/Skeleton3D",
		"mapa": RUTA_MAPA_UAL2,
		"quitar_sin_mapear": true,
	},
	{
		"glb": DIR_UAL + "maniqui_f/maniqui_f.glb",
		"nodo": "PATH:Armature/Skeleton3D",
		"mapa": RUTA_MAPA_UAL2,
		"quitar_sin_mapear": false,
	},
]


func _init() -> void:
	var error := _guardar_mapa_huesos(MAPA_UAL1, RUTA_MAPA_UAL1)
	if error == OK:
		error = _guardar_mapa_huesos(MAPA_UAL2, RUTA_MAPA_UAL2)
	for importacion: Dictionary in IMPORTACIONES:
		if error != OK:
			break
		error = _configurar_import(importacion)
	quit(0 if error == OK else 1)


func _guardar_mapa_huesos(mapa_rig: Dictionary[StringName, StringName], ruta: String) -> Error:
	var perfil := SkeletonProfileHumanoid.new()
	var mapa := BoneMap.new()
	mapa.profile = perfil
	for hueso_perfil: StringName in mapa_rig:
		if perfil.find_bone(hueso_perfil) < 0:
			push_error("El perfil humanoide no tiene el hueso %s" % hueso_perfil)
			return ERR_INVALID_DATA
		mapa.set_skeleton_bone_name(hueso_perfil, mapa_rig[hueso_perfil])
	var error := ResourceSaver.save(mapa, ruta)
	print("Mapa de huesos guardado en %s: %s" % [ruta, error_string(error)])
	return error


func _configurar_import(importacion: Dictionary) -> Error:
	var ruta_import: String = importacion["glb"] + ".import"
	var config := ConfigFile.new()
	var error := config.load(ruta_import)
	if error != OK:
		push_error("No se pudo leer %s (¿falta una primera importación?)" % ruta_import)
		return error
	var subrecursos: Dictionary = config.get_value("params", "_subresources", {})
	var nodos: Dictionary = subrecursos.get("nodes", {})
	var nodo: String = importacion["nodo"]
	var opciones_esqueleto: Dictionary = nodos.get(nodo, {})
	opciones_esqueleto["retarget/bone_map"] = load(importacion["mapa"])
	opciones_esqueleto["retarget/remove_tracks/unmapped_bones"] = importacion["quitar_sin_mapear"]
	nodos[nodo] = opciones_esqueleto
	subrecursos["nodes"] = nodos
	config.set_value("params", "_subresources", subrecursos)
	error = config.save(ruta_import)
	print("Importación configurada en %s: %s" % [ruta_import, error_string(error)])
	return error
