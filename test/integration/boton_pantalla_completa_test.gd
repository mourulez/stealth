extends GdUnitTestSuite
## El botón de pantalla completa de la escena del prototipo: oculto fuera de la
## web y, forzado, arriba a la derecha con el icono de entrar.

const ESCENA_PROTOTIPO := preload("res://features/niveles/prototipo/prototipo.tscn")

var _prototipo: Node3D


func after_test() -> void:
	EscenarioPrueba.liberar(_prototipo)


func test_fuera_de_la_web_no_aparece() -> void:
	assert_bool(OS.has_feature("web")).is_false()
	var capa := _crear(false)
	assert_bool(capa.visible).is_false()


func test_forzado_aparece_con_el_icono_de_entrar() -> void:
	var capa := _crear(true)
	var boton := capa.get_node("%Boton") as Button
	assert_bool(capa.visible).is_true()
	assert_object(capa.icono_entrar).is_not_null()
	assert_object(capa.icono_salir).is_not_null()
	assert_object(boton.icon).is_same(capa.icono_entrar)
	assert_int(boton.focus_mode).is_equal(Control.FOCUS_NONE)
	# Arriba a la derecha: la esquina del contador de FPS es la izquierda.
	var pantalla := capa.get_viewport().get_visible_rect().size
	await get_tree().process_frame
	var rect := boton.get_global_rect()
	assert_float(rect.get_center().x).is_greater(pantalla.x * 0.5)
	assert_float(rect.get_center().y).is_less(pantalla.y * 0.5)


func _crear(forzar: bool) -> BotonPantallaCompleta:
	_prototipo = ESCENA_PROTOTIPO.instantiate()
	var capa := _prototipo.get_node("BotonPantallaCompleta") as BotonPantallaCompleta
	capa.forzar_visible = forzar
	add_child(_prototipo)
	return capa
