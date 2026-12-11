extends GdUnitTestSuite
## La jugadora real y los materiales del marcador llevan la silueta que se ve a
## través de lo que los tapa.

const ESCENA_JUGADOR := preload("res://features/jugador/jugador.tscn")
const MATERIAL_ANDAR := preload("res://features/marcador_destino/material_andar.tres")
const MATERIAL_CORRER := preload("res://features/marcador_destino/material_correr.tres")

var _jugador: Node3D


func after_test() -> void:
	EscenarioPrueba.liberar(_jugador)
	_jugador = null


func test_todas_las_superficies_de_la_jugadora_tienen_silueta() -> void:
	_jugador = ESCENA_JUGADOR.instantiate()
	add_child(_jugador)
	var silueta: SiluetaOculta = _jugador.get_node("%SiluetaOculta")
	var mallas := _jugador.get_node("%Modelo").find_children("*", "MeshInstance3D", true, false)
	assert_int(mallas.size()).is_greater(0)
	for nodo: Node in mallas:
		var malla := nodo as MeshInstance3D
		for i: int in malla.mesh.get_surface_count():
			var activo := malla.get_active_material(i) as BaseMaterial3D
			assert_int(activo.stencil_mode).is_equal(BaseMaterial3D.STENCIL_MODE_CUSTOM)
			var pasada := activo.next_pass as ShaderMaterial
			assert_object(pasada.shader).is_same(SiluetaOculta.SHADER_SILUETA)
			assert_that(pasada.get_shader_parameter(&"color")).is_equal(silueta.color)
			# El material del GLB, compartido, queda sin tocar.
			var original := malla.mesh.surface_get_material(i) as BaseMaterial3D
			assert_int(original.stencil_mode).is_equal(BaseMaterial3D.STENCIL_MODE_DISABLED)


func test_los_materiales_del_marcador_tienen_silueta_de_su_color() -> void:
	for material: StandardMaterial3D in [MATERIAL_ANDAR, MATERIAL_CORRER]:
		assert_int(material.stencil_mode).is_equal(BaseMaterial3D.STENCIL_MODE_CUSTOM)
		assert_int(material.stencil_reference).is_equal(SiluetaOculta.REFERENCIA_STENCIL)
		var pasada := material.next_pass as ShaderMaterial
		assert_object(pasada.shader).is_same(SiluetaOculta.SHADER_SILUETA)
		var color: Color = pasada.get_shader_parameter(&"color")
		assert_that(Color(color, 1.0)).is_equal(material.albedo_color)
		assert_float(color.a).is_less(1.0)
