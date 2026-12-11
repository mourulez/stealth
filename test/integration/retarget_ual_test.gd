extends GdUnitTestSuite
## Retarget de Quaternius UAL: la librería de clips sirve para la jugadora (maniquí
## femenino) y para el maniquí masculino (enemigos) con la misma pose. Ver
## [code]docs/assets/quaternius_ual.md[/code].

const ESCENA_JUGADOR := preload("res://features/jugador/jugador.tscn")
const MODELO_FEMENINO := preload("res://assets/personajes/quaternius_ual/maniqui_f/maniqui_f.glb")
const MODELO_MASCULINO := preload("res://assets/personajes/quaternius_ual/ual1/ual1_standard.glb")
const LIBRERIA := preload("res://assets/personajes/quaternius_ual/animaciones_ual.res")
const NOMBRE_LIBRERIA: StringName = &"ual"
## Muestras por clip para comparar poses.
const MUESTRAS := 6
const TOLERANCIA_GRADOS := 1.0
const TOLERANCIA_CADERAS := 0.005
## Segmentos (hueso origen → hueso destino del perfil) cuya dirección se compara.
const SEGMENTOS: Array[Array] = [
	[&"Hips", &"Head"],
	[&"LeftUpperArm", &"LeftLowerArm"],
	[&"LeftLowerArm", &"LeftHand"],
	[&"RightUpperArm", &"RightLowerArm"],
	[&"RightLowerArm", &"RightHand"],
	[&"LeftUpperLeg", &"LeftLowerLeg"],
	[&"LeftLowerLeg", &"LeftFoot"],
	[&"LeftFoot", &"LeftToes"],
	[&"RightUpperLeg", &"RightLowerLeg"],
	[&"RightLowerLeg", &"RightFoot"],
	[&"RightFoot", &"RightToes"],
]


func test_las_pistas_del_jugador_resuelven_en_su_modelo() -> void:
	var jugador: Node = auto_free(ESCENA_JUGADOR.instantiate())
	var animaciones: AnimationPlayer = jugador.get_node("%Animaciones")
	var raiz := animaciones.get_node(animaciones.root_node)
	var sin_resolver: PackedStringArray = []
	for nombre_libreria: StringName in animaciones.get_animation_library_list():
		var libreria := animaciones.get_animation_library(nombre_libreria)
		for nombre_clip: StringName in libreria.get_animation_list():
			var clip := libreria.get_animation(nombre_clip)
			for pista in clip.get_track_count():
				var ruta := clip.track_get_path(pista)
				if not _resuelve(raiz, ruta):
					sin_resolver.append("%s/%s %s" % [nombre_libreria, nombre_clip, ruta])
	assert_array(Array(sin_resolver)).is_empty()


func test_la_jugadora_usa_el_maniqui_femenino() -> void:
	var jugador: Node = auto_free(ESCENA_JUGADOR.instantiate())
	var modelo: Node = jugador.get_node("%Modelo")
	assert_str(modelo.scene_file_path).is_equal(MODELO_FEMENINO.resource_path)


func test_cada_clip_da_la_misma_pose_en_femenino_y_masculino() -> void:
	var femenino := _preparar(MODELO_FEMENINO)
	var masculino := _preparar(MODELO_MASCULINO)
	var peor_angulo := 0.0
	var peor_caso := ""
	var peor_caderas := 0.0
	var caderas_reposo := _posicion(_posar(femenino, &"Idle", 0.0), &"Hips")
	var maximo_movimiento := 0.0
	for nombre_clip: StringName in LIBRERIA.get_animation_list():
		var clip := LIBRERIA.get_animation(nombre_clip)
		for muestra in MUESTRAS:
			var tiempo := clip.length * muestra / float(MUESTRAS)
			var esq_f := _posar(femenino, nombre_clip, tiempo)
			var esq_m := _posar(masculino, nombre_clip, tiempo)
			for segmento: Array in SEGMENTOS:
				var angulo := rad_to_deg(
					_direccion(esq_f, segmento).angle_to(_direccion(esq_m, segmento))
				)
				if angulo > peor_angulo:
					peor_angulo = angulo
					peor_caso = "%s t=%.2f %s" % [nombre_clip, tiempo, segmento]
			var caderas_f := _posicion(esq_f, &"Hips")
			peor_caderas = maxf(peor_caderas, caderas_f.distance_to(_posicion(esq_m, &"Hips")))
			maximo_movimiento = maxf(maximo_movimiento, caderas_f.distance_to(caderas_reposo))
	# Guarda: si los clips no llegaran a posar el esqueleto, todo coincidiría en reposo.
	assert_float(maximo_movimiento).is_greater(0.5)
	(
		assert_float(peor_angulo)
		. override_failure_message("Peor desviación %.2f° en %s" % [peor_angulo, peor_caso])
		. is_less(TOLERANCIA_GRADOS)
	)
	assert_float(peor_caderas).is_less(TOLERANCIA_CADERAS)


## Instancia [param escena] con un [AnimationPlayer] propio que tiene la librería.
func _preparar(escena: PackedScene) -> AnimationPlayer:
	var modelo: Node = auto_free(escena.instantiate())
	add_child(modelo)
	var reproductor := AnimationPlayer.new()
	modelo.add_child(reproductor)
	reproductor.root_node = NodePath("..")
	reproductor.add_animation_library(NOMBRE_LIBRERIA, LIBRERIA)
	return reproductor


func _posar(reproductor: AnimationPlayer, clip: StringName, tiempo: float) -> Skeleton3D:
	reproductor.play(StringName("%s/%s" % [NOMBRE_LIBRERIA, clip]))
	reproductor.seek(tiempo, true)
	return reproductor.get_node(^"..").get_node(^"%GeneralSkeleton")


func _direccion(esqueleto: Skeleton3D, segmento: Array) -> Vector3:
	return (_posicion(esqueleto, segmento[1]) - _posicion(esqueleto, segmento[0])).normalized()


func _posicion(esqueleto: Skeleton3D, hueso: StringName) -> Vector3:
	return esqueleto.get_bone_global_pose(esqueleto.find_bone(hueso)).origin


## La pista [param ruta] apunta a un hueso de un [Skeleton3D] bajo [param raiz].
func _resuelve(raiz: Node, ruta: NodePath) -> bool:
	var nodo := raiz.get_node_or_null(NodePath(ruta.get_concatenated_names()))
	if nodo == null:
		return false
	var hueso := ruta.get_concatenated_subnames()
	if hueso.is_empty():
		return true
	return nodo is Skeleton3D and (nodo as Skeleton3D).find_bone(hueso) >= 0
