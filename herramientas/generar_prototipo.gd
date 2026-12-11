extends SceneTree
## Genera de forma determinista los recursos y escenas del prototipo de movimiento:
## materiales, tuning, árbol de animación, jugador, marcador, interfaz táctil,
## contador de FPS, botón de pantalla completa, nivel greybox (CSG congelado +
## navmesh horneado) y escena principal.
##
## No sobrescribe lo que ya existe (para no pisar ajustes hechos en el editor),
## salvo con [code]--sobrescribir[/code]:
## [codeblock]
## godot --headless --path . -s res://herramientas/generar_prototipo.gd [-- --sobrescribir]
## [/codeblock]
##
## El nivel se congela con el pipeline de CSG Blockout ([CsgBlockoutBakePipeline] y
## el formato de [CsgBlockoutFreeze]), así que en el editor se puede descongelar
## (Unfreeze), editar y volver a congelar. Ver [code]docs/flujo_greybox.md[/code].

const CAPA_MUNDO := 1
const CAPA_SUELO := 2
const CAPA_JUGADOR := 4

const DIR_JUGADOR := "res://features/jugador/"
const DIR_CAMARA := "res://features/camara/"
const DIR_CONTROLES := "res://features/controles_tactiles/"
const DIR_MARCADOR := "res://features/marcador_destino/"
const DIR_NIVEL := "res://features/niveles/prototipo/"
const DIR_DEPURACION := "res://features/depuracion/"
const DIR_PANTALLA_COMPLETA := "res://features/pantalla_completa/"

const MAT_CUADRICULA_CLARA := "res://addons/csg_blockout/res/materials/mat_grid_light.tres"
const MAT_CUADRICULA_OSCURA := "res://addons/csg_blockout/res/materials/mat_grid_dark.tres"
## Cuadrícula atenuada respecto a la del addon, para que no compita con el juego:
## cuánto más oscuros van los cuadros alternos y qué fracción de su opacidad
## conservan las líneas.
const OSCURECER_CUADROS := 0.04
const OPACIDAD_LINEAS := 0.35
## Opacidad de la silueta del marcador cuando lo tapa la geometría.
const OPACIDAD_SILUETA_MARCADOR := 0.5

const RUTA_GLB := "res://assets/personajes/quaternius_ual/maniqui_f/maniqui_f.glb"
const RUTA_LIBRERIA := "res://assets/personajes/quaternius_ual/animaciones_ual.res"
const LIBRERIA := "ual"

const ALTURA_MURO := 3.0
const GROSOR_MURO := 0.3
const ALTURA_PUERTA := 2.2
const ALTURA_COBERTURA_BAJA := 0.9
const ALTURA_COBERTURA_ALTA := 2.0
const ALTURA_CONDUCTO := 1.3
const ALTURA_PLATAFORMA := 1.5

var _sobrescribir: bool = false
var _errores: int = 0


func _initialize() -> void:
	_sobrescribir = OS.get_cmdline_user_args().has("--sobrescribir")
	_generar.call_deferred()


func _generar() -> void:
	var mat_suelo := _material_cuadricula(
		DIR_NIVEL + "materiales/material_suelo.tres", Color(0.72, 0.74, 0.76), MAT_CUADRICULA_CLARA
	)
	var mat_muro := _material_cuadricula(
		DIR_NIVEL + "materiales/material_muro.tres", Color(0.27, 0.31, 0.35), MAT_CUADRICULA_OSCURA
	)
	var mat_cobertura := _material_cuadricula(
		DIR_NIVEL + "materiales/material_cobertura.tres",
		Color(0.45, 0.62, 0.82),
		MAT_CUADRICULA_CLARA
	)
	var mat_andar := _material_marcador(
		DIR_MARCADOR + "material_andar.tres", Color(0.25, 0.85, 1.0)
	)
	var mat_correr := _material_marcador(
		DIR_MARCADOR + "material_correr.tres", Color(1.0, 0.5, 0.15)
	)
	var parametros: ParametrosJugador = _recurso(
		DIR_JUGADOR + "parametros_jugador.tres", ParametrosJugador.new()
	)
	var ajustes: AjustesCamara = _recurso(DIR_CAMARA + "ajustes_camara.tres", AjustesCamara.new())
	var arbol: AnimationNodeStateMachine = _recurso(
		DIR_JUGADOR + "animacion/arbol_animacion_jugador.tres", _crear_arbol(parametros)
	)

	var escena_jugador := _escena(
		DIR_JUGADOR + "jugador.tscn", _crear_jugador.bind(parametros, arbol)
	)
	var escena_marcador := _escena(
		DIR_MARCADOR + "marcador_destino.tscn", _crear_marcador.bind(mat_andar, mat_correr)
	)
	var escena_boton := _escena(DIR_CONTROLES + "boton_accion.tscn", _crear_boton_accion)
	var escena_interfaz := _escena(
		DIR_CONTROLES + "interfaz_tactil.tscn", _crear_interfaz.bind(escena_boton)
	)
	var escena_fps := _escena(DIR_DEPURACION + "contador_fps.tscn", _crear_contador_fps)
	var escena_pantalla_completa := _escena(
		DIR_PANTALLA_COMPLETA + "boton_pantalla_completa.tscn", _crear_boton_pantalla_completa
	)
	var escena_nivel := await _escena_nivel(
		DIR_NIVEL + "nivel_prototipo.tscn", mat_suelo, mat_muro, mat_cobertura
	)
	_escena(
		DIR_NIVEL + "prototipo.tscn",
		(
			_crear_prototipo
			. bind(
				escena_nivel,
				escena_jugador,
				escena_marcador,
				escena_interfaz,
				escena_fps,
				escena_pantalla_completa,
				parametros,
				ajustes,
			)
		),
	)
	print("Generación terminada con %d errores." % _errores)
	quit(0 if _errores == 0 else 1)


# --- Guardado ----------------------------------------------------------------------


func _existe(ruta: String) -> bool:
	return FileAccess.file_exists(ruta) and not _sobrescribir


## Guarda [param recurso] en [param ruta] y lo devuelve recargado del disco, con su
## ruta puesta: así las escenas que lo usen lo referencian en vez de incrustarlo.
func _guardar(recurso: Resource, ruta: String) -> Resource:
	DirAccess.make_dir_recursive_absolute(ruta.get_base_dir())
	var error := ResourceSaver.save(recurso, ruta)
	if error != OK:
		_errores += 1
		push_error("No se pudo guardar %s: %s" % [ruta, error_string(error)])
		return recurso
	print("Guardado %s" % ruta)
	return ResourceLoader.load(ruta, "", ResourceLoader.CACHE_MODE_REPLACE)


## Devuelve el recurso de [param ruta] si existe; si no, guarda [param nuevo].
func _recurso(ruta: String, nuevo: Resource) -> Resource:
	if _existe(ruta):
		print("Se conserva %s" % ruta)
		return load(ruta)
	return _guardar(nuevo, ruta)


## Devuelve la escena de [param ruta] si existe; si no, la construye con [param constructor].
func _escena(ruta: String, constructor: Callable) -> PackedScene:
	if _existe(ruta):
		print("Se conserva %s" % ruta)
		return load(ruta)
	var raiz: Node = constructor.call()
	var escena := _empaquetar(raiz)
	raiz.free()
	return _guardar(escena, ruta)


func _empaquetar(raiz: Node) -> PackedScene:
	var escena := PackedScene.new()
	var error := escena.pack(raiz)
	if error != OK:
		_errores += 1
		push_error("No se pudo empaquetar %s: %s" % [raiz.name, error_string(error)])
	return escena


## Añade [param hijo] a [param padre] con dueño [param dueno] (y nombre único si se pide).
func _anadir(padre: Node, hijo: Node, dueno: Node, unico: bool = false) -> Node:
	padre.add_child(hijo)
	hijo.owner = dueno
	hijo.unique_name_in_owner = unico
	return hijo


func _con_script(nodo: Node, ruta_script: String, nombre: String) -> Node:
	nodo.name = nombre
	nodo.set_script(load(ruta_script))
	return nodo


# --- Materiales --------------------------------------------------------------------


## Material de cuadrícula de CSG Blockout (cuadros de 1 m alineados al mundo, con
## sublíneas cada 0,5 m) para medir en la greybox. Parte de [param base], un
## material del addon (líneas oscuras sobre claro o claras sobre oscuro), cambia el
## color de fondo y atenúa el dibujo ([constant OSCURECER_CUADROS],
## [constant OPACIDAD_LINEAS]).
func _material_cuadricula(ruta: String, color: Color, base: String) -> ShaderMaterial:
	var material := (load(base) as ShaderMaterial).duplicate() as ShaderMaterial
	material.set_shader_parameter(&"color_a", color)
	material.set_shader_parameter(&"color_b", color.darkened(OSCURECER_CUADROS))
	for parametro: StringName in [&"grid_color", &"sub_grid_color"]:
		var linea: Color = material.get_shader_parameter(parametro)
		linea.a *= OPACIDAD_LINEAS
		material.set_shader_parameter(parametro, linea)
	return _recurso(ruta, material)


func _material_marcador(ruta: String, color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = color
	# Se ve como silueta a través de lo que lo tapa.
	SiluetaOculta.configurar(
		material, SiluetaOculta.pasada_silueta(Color(color, OPACIDAD_SILUETA_MARCADOR))
	)
	return _recurso(ruta, material)


# --- Árbol de animación ------------------------------------------------------------


func _clip(nombre: String) -> AnimationNodeAnimation:
	var nodo := AnimationNodeAnimation.new()
	nodo.animation = StringName("%s/%s" % [LIBRERIA, nombre])
	return nodo


func _crear_arbol(parametros: ParametrosJugador) -> AnimationNodeStateMachine:
	var maquina := AnimationNodeStateMachine.new()

	var locomocion := AnimationNodeBlendSpace1D.new()
	locomocion.min_space = 0.0
	locomocion.max_space = 1.0
	# Walk y Sprint empiezan con el mismo pie delante: sincronizados, al mezclarlos
	# los pasos no se cruzan.
	locomocion.sync_mode = AnimationNodeBlendSpace1D.SYNC_MODE_CYCLIC_MUTABLE
	locomocion.add_blend_point(_clip("Idle"), 0.0, -1, &"reposo")
	locomocion.add_blend_point(_clip("Walk"), 0.5, -1, &"andar")
	# Sprint encaja con el ritmo rápido; alternativa en la librería: Jog_Fwd.
	locomocion.add_blend_point(_clip("Sprint"), 1.0, -1, &"correr")
	maquina.add_node(
		ControlAnimacionJugador.NODO_LOCOMOCION, _con_ritmo(locomocion), Vector2(300, 100)
	)

	var agachado := AnimationNodeBlendSpace1D.new()
	agachado.min_space = 0.0
	agachado.max_space = 1.0
	agachado.add_blend_point(_clip("Crouch_Idle"), 0.0, -1, &"quieto")
	agachado.add_blend_point(_clip("Crouch_Fwd"), 1.0, -1, &"andando")
	maquina.add_node(ControlAnimacionJugador.NODO_AGACHADO, _con_ritmo(agachado), Vector2(300, 300))

	# HACK: puñetazo provisional hasta tener un clip de ataque sigiloso (ver estado_atacar.gd).
	var atacar := _clip("Punch_Jab")
	atacar.use_custom_timeline = true
	atacar.timeline_length = parametros.duracion_ataque
	atacar.stretch_time_scale = true
	atacar.loop_mode = Animation.LOOP_NONE
	maquina.add_node(ControlAnimacionJugador.NODO_ATACAR, atacar, Vector2(600, 200))

	var morir := _clip("Death01")
	morir.loop_mode = Animation.LOOP_NONE
	maquina.add_node(ControlAnimacionJugador.NODO_MORIR, morir, Vector2(900, 200))

	var inicio := AnimationNodeStateMachineTransition.new()
	inicio.advance_mode = AnimationNodeStateMachineTransition.ADVANCE_MODE_AUTO
	maquina.add_transition(&"Start", ControlAnimacionJugador.NODO_LOCOMOCION, inicio)

	var vivos: Array[StringName] = [
		ControlAnimacionJugador.NODO_LOCOMOCION,
		ControlAnimacionJugador.NODO_AGACHADO,
		ControlAnimacionJugador.NODO_ATACAR,
	]
	for desde: StringName in vivos:
		for hacia: StringName in vivos:
			if desde != hacia:
				maquina.add_transition(desde, hacia, _transicion(parametros))
		maquina.add_transition(desde, ControlAnimacionJugador.NODO_MORIR, _transicion(parametros))
	return maquina


## Envuelve [param mezcla] en un BlendTree [code]mezcla → ritmo (TimeScale) → salida[/code]
## para que la FSM ajuste el ritmo de los clips a la velocidad.
func _con_ritmo(mezcla: AnimationRootNode) -> AnimationNodeBlendTree:
	var arbol := AnimationNodeBlendTree.new()
	arbol.add_node(ControlAnimacionJugador.NODO_MEZCLA, mezcla, Vector2(0, 0))
	arbol.add_node(
		ControlAnimacionJugador.NODO_RITMO, AnimationNodeTimeScale.new(), Vector2(250, 0)
	)
	arbol.connect_node(ControlAnimacionJugador.NODO_RITMO, 0, ControlAnimacionJugador.NODO_MEZCLA)
	arbol.connect_node(&"output", 0, ControlAnimacionJugador.NODO_RITMO)
	arbol.set_node_position(&"output", Vector2(450, 0))
	return arbol


func _transicion(parametros: ParametrosJugador) -> AnimationNodeStateMachineTransition:
	var transicion := AnimationNodeStateMachineTransition.new()
	transicion.xfade_time = parametros.tiempo_mezcla
	transicion.switch_mode = AnimationNodeStateMachineTransition.SWITCH_MODE_IMMEDIATE
	return transicion


# --- Jugador -----------------------------------------------------------------------


func _crear_jugador(parametros: ParametrosJugador, arbol: AnimationNodeStateMachine) -> Node:
	var jugador := _con_script(CharacterBody3D.new(), DIR_JUGADOR + "jugador.gd", "Jugador")
	var cuerpo := jugador as CharacterBody3D
	cuerpo.collision_layer = CAPA_JUGADOR
	cuerpo.collision_mask = CAPA_MUNDO | CAPA_SUELO
	jugador.set(&"parametros", parametros)

	var colision := CollisionShape3D.new()
	colision.name = "Colision"
	var capsula := CapsuleShape3D.new()
	capsula.radius = parametros.radio_capsula
	capsula.height = parametros.altura_capsula
	colision.shape = capsula
	colision.position.y = parametros.altura_capsula * 0.5
	_anadir(jugador, colision, jugador, true)

	var modelo := (
		(load(RUTA_GLB) as PackedScene).instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE) as Node3D
	)
	modelo.name = "Modelo"
	# El GLB mira a +Z; el frente del personaje en Godot es -Z.
	modelo.rotation_degrees.y = 180.0
	_anadir(jugador, modelo, jugador, true)

	var silueta := SiluetaOculta.new()
	silueta.name = "SiluetaOculta"
	silueta.modelo = modelo
	_anadir(jugador, silueta, jugador, true)

	var animaciones := AnimationPlayer.new()
	animaciones.name = "Animaciones"
	animaciones.root_node = NodePath("../Modelo")
	animaciones.add_animation_library(LIBRERIA, load(RUTA_LIBRERIA))
	_anadir(jugador, animaciones, jugador, true)

	var arbol_animacion := AnimationTree.new()
	arbol_animacion.name = "AnimationTree"
	arbol_animacion.tree_root = arbol
	arbol_animacion.anim_player = NodePath("../Animaciones")
	arbol_animacion.active = true
	_anadir(jugador, arbol_animacion, jugador, true)

	var agente := NavigationAgent3D.new()
	agente.name = "AgenteNavegacion"
	agente.path_desired_distance = 0.3
	agente.target_desired_distance = parametros.distancia_llegada
	agente.radius = parametros.radio_capsula
	agente.height = parametros.altura_capsula
	_anadir(jugador, agente, jugador, true)

	var detector := _con_script(Node3D.new(), DIR_JUGADOR + "detector_techo.gd", "DetectorTecho")
	_anadir(jugador, detector, jugador, true)

	var maquina := _con_script(Node.new(), DIR_JUGADOR + "fsm/maquina_estados.gd", "MaquinaEstados")
	_anadir(jugador, maquina, jugador, true)
	for estado: String in ["reposo", "andar", "correr", "agachado", "atacar", "morir"]:
		var nodo := _con_script(
			Node.new(), DIR_JUGADOR + "fsm/estado_%s.gd" % estado, estado.capitalize()
		)
		_anadir(maquina, nodo, jugador)

	var zona := Area3D.new()
	zona.name = "ZonaAtaque"
	zona.monitoring = false
	zona.monitorable = false
	zona.collision_layer = 0
	zona.collision_mask = CAPA_MUNDO
	zona.position = Vector3(0.0, parametros.altura_capsula * 0.5, -parametros.alcance_ataque * 0.5)
	_anadir(jugador, zona, jugador, true)
	var forma_zona := CollisionShape3D.new()
	forma_zona.name = "Forma"
	var esfera := SphereShape3D.new()
	esfera.radius = parametros.alcance_ataque * 0.5
	forma_zona.shape = esfera
	_anadir(zona, forma_zona, jugador)
	return jugador


# --- Marcador e interfaz -----------------------------------------------------------


func _crear_marcador(mat_andar: Material, mat_correr: Material) -> Node:
	var marcador := _con_script(
		Node3D.new(), DIR_MARCADOR + "marcador_destino.gd", "MarcadorDestino"
	)
	marcador.set(&"material_andar", mat_andar)
	marcador.set(&"material_correr", mat_correr)
	var anillo := MeshInstance3D.new()
	anillo.name = "Anillo"
	var toro := TorusMesh.new()
	toro.inner_radius = 0.32
	toro.outer_radius = 0.45
	toro.rings = 24
	toro.ring_segments = 6
	anillo.mesh = toro
	anillo.scale = Vector3(1.0, 0.15, 1.0)
	anillo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	anillo.material_override = mat_andar
	_anadir(marcador, anillo, marcador, true)
	return marcador


func _crear_boton_accion() -> Node:
	var boton := _con_script(Button.new(), DIR_CONTROLES + "boton_accion.gd", "BotonAccion")
	var control := boton as Button
	control.custom_minimum_size = Vector2(96, 96)
	control.focus_mode = Control.FOCUS_NONE
	return boton


func _crear_interfaz(escena_boton: PackedScene) -> Node:
	var interfaz := _con_script(
		CanvasLayer.new(), DIR_CONTROLES + "interfaz_tactil.gd", "InterfazTactil"
	)
	var margenes := MarginContainer.new()
	margenes.name = "Margenes"
	margenes.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margenes.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_anadir(interfaz, margenes, interfaz, true)
	var columna := VBoxContainer.new()
	columna.name = "Botones"
	columna.size_flags_horizontal = Control.SIZE_SHRINK_END
	columna.size_flags_vertical = Control.SIZE_SHRINK_END
	columna.mouse_filter = Control.MOUSE_FILTER_IGNORE
	columna.add_theme_constant_override("separation", 24)
	_anadir(margenes, columna, interfaz)
	var agacharse := escena_boton.instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE) as Button
	agacharse.name = "BotonAgacharse"
	agacharse.set(&"accion", &"agacharse")
	agacharse.text = "Agacharse"
	agacharse.custom_minimum_size = Vector2(96, 96)
	_anadir(columna, agacharse, interfaz, true)
	var atacar := escena_boton.instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE) as Button
	atacar.name = "BotonAtacar"
	atacar.set(&"accion", &"atacar")
	atacar.text = "Atacar"
	atacar.custom_minimum_size = Vector2(128, 128)
	_anadir(columna, atacar, interfaz, true)
	return interfaz


# --- Depuración --------------------------------------------------------------------


func _crear_contador_fps() -> Node:
	var contador := _con_script(
		CanvasLayer.new(), DIR_DEPURACION + "contador_fps.gd", "ContadorFps"
	)
	# Por encima de la interfaz táctil.
	(contador as CanvasLayer).layer = 10
	var margenes := MarginContainer.new()
	margenes.name = "Margenes"
	margenes.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margenes.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_anadir(contador, margenes, contador, true)
	var etiqueta := Label.new()
	etiqueta.name = "Etiqueta"
	etiqueta.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	etiqueta.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	etiqueta.mouse_filter = Control.MOUSE_FILTER_IGNORE
	etiqueta.add_theme_font_size_override("font_size", 20)
	etiqueta.add_theme_color_override("font_outline_color", Color.BLACK)
	etiqueta.add_theme_constant_override("outline_size", 6)
	_anadir(margenes, etiqueta, contador, true)
	var refresco := Timer.new()
	refresco.name = "Refresco"
	_anadir(contador, refresco, contador, true)
	return contador


# --- Pantalla completa ------------------------------------------------------------


func _crear_boton_pantalla_completa() -> Node:
	var capa := _con_script(
		CanvasLayer.new(),
		DIR_PANTALLA_COMPLETA + "boton_pantalla_completa.gd",
		"BotonPantallaCompleta",
	)
	# Por encima de la interfaz táctil, como el contador de FPS.
	(capa as CanvasLayer).layer = 10
	capa.set(&"icono_entrar", load(DIR_PANTALLA_COMPLETA + "icono_entrar.svg"))
	capa.set(&"icono_salir", load(DIR_PANTALLA_COMPLETA + "icono_salir.svg"))
	var margenes := MarginContainer.new()
	margenes.name = "Margenes"
	margenes.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margenes.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_anadir(capa, margenes, capa, true)
	var boton := Button.new()
	boton.name = "Boton"
	boton.size_flags_horizontal = Control.SIZE_SHRINK_END
	boton.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	boton.custom_minimum_size = Vector2(72, 72)
	boton.expand_icon = true
	boton.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	boton.focus_mode = Control.FOCUS_NONE
	boton.icon = load(DIR_PANTALLA_COMPLETA + "icono_entrar.svg")
	_anadir(margenes, boton, capa, true)
	return capa


# --- Nivel greybox -----------------------------------------------------------------


## Construye el nivel con CSG, lo congela y hornea el navmesh. Necesita estar en el
## árbol para que CSG y navegación calculen.
func _escena_nivel(
	ruta: String, mat_suelo: Material, mat_muro: Material, mat_cobertura: Material
) -> PackedScene:
	if _existe(ruta):
		print("Se conserva %s" % ruta)
		return load(ruta)
	var nivel := Node3D.new()
	nivel.name = "NivelPrototipo"
	root.add_child(nivel)

	_crear_iluminacion(nivel)
	var region := NavigationRegion3D.new()
	region.name = "Navegacion"
	region.navigation_mesh = _crear_navmesh()
	_anadir(nivel, region, nivel)

	var raices: Array[CSGShape3D] = [
		_csg_suelo(region, nivel, mat_suelo),
		_csg_muros(region, nivel, mat_muro),
		_csg_bloque_conducto(region, nivel, mat_muro),
		_csg_coberturas(region, nivel, mat_muro, mat_cobertura),
		_csg_plataforma(region, nivel, mat_suelo),
		_csg_escalera(region, nivel, mat_suelo),
	]
	_colision_escalera(region, nivel)

	var inicio := Marker3D.new()
	inicio.name = "InicioJugador"
	inicio.position = Vector3(4.0, 0.0, 6.0)
	_anadir(nivel, inicio, nivel, true)

	# CSG actualiza su malla un frame después de los cambios.
	await process_frame
	await process_frame
	for raiz: CSGShape3D in raices:
		_congelar(raiz, nivel)

	region.bake_navigation_mesh(false)
	var navmesh := region.navigation_mesh
	print("Navmesh: %d polígonos" % navmesh.get_polygon_count())
	if navmesh.get_polygon_count() == 0:
		_errores += 1
		push_error("El navmesh horneado está vacío")
	region.navigation_mesh = _guardar(navmesh, DIR_NIVEL + "navmesh_nivel_prototipo.res")

	var escena := _empaquetar(nivel)
	root.remove_child(nivel)
	nivel.free()
	return _guardar(escena, ruta)


func _crear_iluminacion(nivel: Node3D) -> void:
	var entorno := WorldEnvironment.new()
	entorno.name = "Entorno"
	var ambiente := Environment.new()
	ambiente.background_mode = Environment.BG_COLOR
	ambiente.background_color = Color(0.16, 0.18, 0.2)
	ambiente.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	ambiente.ambient_light_color = Color(0.75, 0.78, 0.82)
	ambiente.ambient_light_energy = 0.6
	entorno.environment = ambiente
	_anadir(nivel, entorno, nivel)
	var sol := DirectionalLight3D.new()
	sol.name = "Sol"
	# Sin giro: la luz viene del sur, como la cámara, y las sombras caen rectas
	# hacia el norte. Con giro, todas las sombras salen en diagonal hacia el mismo
	# lado y la vista parece torcida.
	sol.rotation_degrees = Vector3(-55.0, 0.0, 0.0)
	sol.light_energy = 1.1
	sol.shadow_enabled = true
	sol.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sol.directional_shadow_max_distance = 60.0
	_anadir(nivel, sol, nivel)


func _crear_navmesh() -> NavigationMesh:
	var navmesh := NavigationMesh.new()
	navmesh.cell_size = 0.05
	navmesh.cell_height = 0.05
	# Altura del agente agachado: el hueco bajo también es navegable (spec 3.5).
	navmesh.agent_height = 1.1
	navmesh.agent_radius = 0.35
	navmesh.agent_max_climb = 0.25
	navmesh.agent_max_slope = 45.0
	navmesh.region_min_size = 4.0
	navmesh.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	navmesh.geometry_collision_mask = CAPA_MUNDO | CAPA_SUELO
	return navmesh


## Raíz CSG (un árbol por zona, como recomienda CSG Blockout) con colisión en [param capa].
func _raiz_csg(nombre: String, region: Node, nivel: Node, capa: int) -> CSGCombiner3D:
	var raiz := CSGCombiner3D.new()
	raiz.name = nombre
	raiz.use_collision = capa != 0
	raiz.collision_layer = capa
	raiz.collision_mask = 0
	_anadir(region, raiz, nivel)
	return raiz


## Caja CSG entre dos esquinas (x0, y0, z0) y (x1, y1, z1), en metros.
func _caja(
	padre: Node,
	nivel: Node,
	nombre: String,
	desde: Vector3,
	hasta: Vector3,
	material: Material,
	operacion: CSGShape3D.Operation = CSGShape3D.OPERATION_UNION,
) -> CSGBox3D:
	var caja := CSGBox3D.new()
	caja.name = nombre
	caja.size = (hasta - desde).abs()
	caja.position = (desde + hasta) * 0.5
	caja.material = material
	caja.operation = operacion
	_anadir(padre, caja, nivel)
	return caja


func _hueco(padre: Node, nivel: Node, nombre: String, desde: Vector3, hasta: Vector3) -> void:
	_caja(padre, nivel, nombre, desde, hasta, null, CSGShape3D.OPERATION_SUBTRACTION)


func _csg_suelo(region: Node, nivel: Node, material: Material) -> CSGShape3D:
	var raiz := _raiz_csg("Suelo", region, nivel, CAPA_SUELO)
	_caja(raiz, nivel, "Losa", Vector3(-0.15, -0.2, -0.15), Vector3(30.15, 0.0, 30.15), material)
	return raiz


## Muros de 3 m (plano: docs/planos/nivel_prototipo.svg). X hacia el este, Z hacia el sur.
func _csg_muros(region: Node, nivel: Node, material: Material) -> CSGShape3D:
	var raiz := _raiz_csg("Muros", region, nivel, CAPA_MUNDO)
	var g := GROSOR_MURO * 0.5
	var h := ALTURA_MURO
	_caja(raiz, nivel, "MuroNorte", Vector3(-g, 0, -g), Vector3(30 + g, h, g), material)
	_caja(raiz, nivel, "MuroSur", Vector3(-g, 0, 30 - g), Vector3(30 + g, h, 30 + g), material)
	_caja(raiz, nivel, "MuroOeste", Vector3(-g, 0, -g), Vector3(g, h, 30 + g), material)
	_caja(raiz, nivel, "MuroEste", Vector3(30 - g, 0, -g), Vector3(30 + g, h, 30 + g), material)
	_caja(raiz, nivel, "MuroSalasPasillo", Vector3(0, 0, 10 - g), Vector3(30, h, 10 + g), material)
	_caja(raiz, nivel, "MuroPasilloPatio", Vector3(0, 0, 13 - g), Vector3(30, h, 13 + g), material)
	_caja(raiz, nivel, "MuroPatioSalaD", Vector3(20 - g, 0, 13), Vector3(20 + g, h, 30), material)
	_caja(raiz, nivel, "MuroSalaBSalaC", Vector3(22 - g, 0, 0), Vector3(22 + g, h, 10), material)
	var p := ALTURA_PUERTA
	var e := g + 0.05
	_hueco(raiz, nivel, "PuertaSalaA", Vector3(3.5, -0.1, 10 - e), Vector3(5, p, 10 + e))
	_hueco(raiz, nivel, "PuertaSalaB", Vector3(15, -0.1, 10 - e), Vector3(16.5, p, 10 + e))
	_hueco(raiz, nivel, "PuertaSalaC", Vector3(25, -0.1, 10 - e), Vector3(26.5, p, 10 + e))
	_hueco(raiz, nivel, "AberturaPatio", Vector3(6, -0.1, 13 - e), Vector3(10, h + 0.1, 13 + e))
	_hueco(raiz, nivel, "PuertaSalaD", Vector3(24, -0.1, 13 - e), Vector3(25.5, p, 13 + e))
	_hueco(raiz, nivel, "PuertaPatioSalaD", Vector3(20 - e, -0.1, 21), Vector3(20 + e, p, 22.5))
	# Ventana: alféizar a 1 m, se ve a través y no se puede cruzar.
	_hueco(raiz, nivel, "Ventana", Vector3(22 - e, 1.0, 3), Vector3(22 + e, 2.2, 7))
	return raiz


## Bloque macizo entre las salas A y B con el conducto bajo (techo a 1,3 m) que las une.
func _csg_bloque_conducto(region: Node, nivel: Node, material: Material) -> CSGShape3D:
	var raiz := _raiz_csg("BloqueConducto", region, nivel, CAPA_MUNDO)
	_caja(raiz, nivel, "Bloque", Vector3(10, 0, 0), Vector3(12, ALTURA_MURO, 10), material)
	_hueco(raiz, nivel, "Conducto", Vector3(9.9, -0.1, 4.0), Vector3(12.1, ALTURA_CONDUCTO, 5.2))
	return raiz


func _csg_coberturas(
	region: Node, nivel: Node, mat_alta: Material, mat_baja: Material
) -> CSGShape3D:
	var raiz := _raiz_csg("Coberturas", region, nivel, CAPA_MUNDO)
	var baja := ALTURA_COBERTURA_BAJA
	var alta := ALTURA_COBERTURA_ALTA
	var bajas: Array[Rect2] = [
		Rect2(3, 16, 2, 1),
		Rect2(8, 20, 1, 2),
		Rect2(14, 17, 2, 1),
		Rect2(4, 25, 1.5, 1.5),
		Rect2(15, 26, 2, 1),
		Rect2(25, 4, 3, 1.2),
	]
	var altas: Array[Rect2] = [
		Rect2(11, 15, 1, 3),
		Rect2(6, 22, 3, 1),
		Rect2(12, 23, 1, 3),
		Rect2(17, 21, 1.5, 1.5),
		Rect2(2, 28, 2, 1),
	]
	for i: int in bajas.size():
		var r := bajas[i]
		var nombre := "Mesa" if i == bajas.size() - 1 else "CoberturaBaja%d" % (i + 1)
		_caja(
			raiz,
			nivel,
			nombre,
			Vector3(r.position.x, 0, r.position.y),
			Vector3(r.end.x, baja, r.end.y),
			mat_baja
		)
	for i: int in altas.size():
		var r := altas[i]
		_caja(
			raiz,
			nivel,
			"CoberturaAlta%d" % (i + 1),
			Vector3(r.position.x, 0, r.position.y),
			Vector3(r.end.x, alta, r.end.y),
			mat_alta
		)
	return raiz


## Plataforma de 1,5 m en la sala D con rampa que sube hacia el sur.
func _csg_plataforma(region: Node, nivel: Node, material: Material) -> CSGShape3D:
	var raiz := _raiz_csg("PlataformaRampa", region, nivel, CAPA_SUELO)
	var g := GROSOR_MURO * 0.5
	_caja(
		raiz,
		nivel,
		"Plataforma",
		Vector3(24, 0, 21),
		Vector3(30 - g, ALTURA_PLATAFORMA, 30 - g),
		material
	)
	var rampa := CSGMesh3D.new()
	rampa.name = "Rampa"
	var prisma := PrismMesh.new()
	# left_to_right = 1: la cara vertical queda en +X local; al girar, en +Z (sur).
	prisma.left_to_right = 1.0
	prisma.size = Vector3(6.0, ALTURA_PLATAFORMA, 3.0 - g)
	rampa.mesh = prisma
	rampa.material = material
	rampa.rotation_degrees.y = -90.0
	rampa.position = Vector3(27 + (3.0 - g) * 0.5, ALTURA_PLATAFORMA * 0.5, 18)
	_anadir(raiz, rampa, nivel)
	return raiz


## Escalera solo visual (sin colisión): la colisión es una rampa invisible
## ([method _colision_escalera]) para que el CharacterBody3D suba sin saltos.
func _csg_escalera(region: Node, nivel: Node, material: Material) -> CSGShape3D:
	var raiz := _raiz_csg("Escalera", region, nivel, 0)
	var peldanos := 6
	var huella := 2.5 / peldanos
	for i: int in peldanos:
		var x0 := 21.5 + huella * i
		var alto := ALTURA_PLATAFORMA * (i + 1) / peldanos
		_caja(
			raiz, nivel, "Peldano%d" % (i + 1), Vector3(x0, 0, 24), Vector3(24, alto, 27), material
		)
	return raiz


func _colision_escalera(region: Node, nivel: Node) -> void:
	var cuerpo := StaticBody3D.new()
	cuerpo.name = "ColisionEscalera"
	cuerpo.collision_layer = CAPA_SUELO
	cuerpo.collision_mask = 0
	_anadir(region, cuerpo, nivel)
	var forma := CollisionShape3D.new()
	forma.name = "Rampa"
	var cuna := ConvexPolygonShape3D.new()
	cuna.points = PackedVector3Array(
		[
			Vector3(21.5, 0, 24),
			Vector3(21.5, 0, 27),
			Vector3(24, 0, 24),
			Vector3(24, 0, 27),
			Vector3(24, ALTURA_PLATAFORMA, 24),
			Vector3(24, ALTURA_PLATAFORMA, 27),
		]
	)
	forma.shape = cuna
	_anadir(cuerpo, forma, nivel)


## Congela [param raiz] igual que el Freeze de CSG Blockout (reversible con Unfreeze).
func _congelar(raiz: CSGShape3D, nivel: Node) -> void:
	var opciones := CsgBlockoutBakePipeline.default_options()
	var horneado := CsgBlockoutBakePipeline.build(raiz, opciones)
	if horneado.is_empty():
		_errores += 1
		push_error("CSG vacío al congelar %s" % raiz.name)
		return
	var congelado := CsgBlockoutFreeze._build_frozen(raiz, horneado, opciones)
	congelado.set_meta(CsgBlockoutFreeze.META_SOURCE, CsgBlockoutFreeze._pack_source(raiz, nivel))
	var padre := raiz.get_parent()
	var indice := raiz.get_index()
	var nombre := raiz.name
	padre.remove_child(raiz)
	raiz.free()
	congelado.name = nombre
	padre.add_child(congelado)
	padre.move_child(congelado, indice)
	congelado.owner = nivel
	for hijo: Node in congelado.get_children():
		CsgBlockoutSceneOps.own_subtree(hijo, nivel)
		hijo.owner = nivel


# --- Escena principal --------------------------------------------------------------


func _crear_prototipo(
	escena_nivel: PackedScene,
	escena_jugador: PackedScene,
	escena_marcador: PackedScene,
	escena_interfaz: PackedScene,
	escena_fps: PackedScene,
	escena_pantalla_completa: PackedScene,
	parametros: ParametrosJugador,
	ajustes: AjustesCamara,
) -> Node:
	var prototipo := _con_script(Node3D.new(), DIR_NIVEL + "prototipo.gd", "Prototipo")
	var nivel := escena_nivel.instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE)
	nivel.name = "Nivel"
	_anadir(prototipo, nivel, prototipo)

	var entrada_jugador := _con_script(
		Node.new(), "res://core/entrada/entrada_jugador.gd", "EntradaJugador"
	)
	_anadir(prototipo, entrada_jugador, prototipo, true)

	var jugador := escena_jugador.instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE) as Node3D
	jugador.name = "Jugador"
	_anadir(prototipo, jugador, prototipo, true)
	jugador.set(&"entrada", entrada_jugador)

	var camara := _con_script(Camera3D.new(), DIR_CAMARA + "camara_seguimiento.gd", "Camara")
	(camara as Camera3D).current = true
	camara.set(&"ajustes", ajustes)
	_anadir(prototipo, camara, prototipo, true)
	camara.set(&"objetivo", jugador)

	var entrada_mundo := _con_script(Node.new(), DIR_CONTROLES + "entrada_mundo.gd", "EntradaMundo")
	entrada_mundo.set(&"parametros", parametros)
	_anadir(prototipo, entrada_mundo, prototipo, true)
	entrada_mundo.set(&"camara", camara)
	entrada_mundo.set(&"jugador", jugador)

	var marcador := escena_marcador.instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE)
	marcador.name = "MarcadorDestino"
	_anadir(prototipo, marcador, prototipo, true)

	var interfaz := escena_interfaz.instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE)
	interfaz.name = "InterfazTactil"
	_anadir(prototipo, interfaz, prototipo)

	var contador_fps := escena_fps.instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE)
	contador_fps.name = "ContadorFps"
	_anadir(prototipo, contador_fps, prototipo)

	var pantalla_completa := escena_pantalla_completa.instantiate(
		PackedScene.GEN_EDIT_STATE_INSTANCE
	)
	pantalla_completa.name = "BotonPantallaCompleta"
	_anadir(prototipo, pantalla_completa, prototipo)

	prototipo.set(&"inicio", nivel.get_node("InicioJugador"))
	return prototipo
