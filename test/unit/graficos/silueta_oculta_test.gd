extends GdUnitTestSuite

const COLOR := Color(1.0, 0.9, 0.6, 0.6)


func test_la_pasada_de_silueta_usa_su_shader_y_color_y_se_pinta_despues() -> void:
	var pasada := SiluetaOculta.pasada_silueta(COLOR)
	assert_object(pasada.shader).is_same(SiluetaOculta.SHADER_SILUETA)
	assert_that(pasada.get_shader_parameter(&"color")).is_equal(COLOR)
	assert_int(pasada.render_priority).is_greater(0)


func test_configurar_marca_el_stencil_y_encadena_la_pasada() -> void:
	var material := StandardMaterial3D.new()
	var pasada := SiluetaOculta.pasada_silueta(COLOR)
	SiluetaOculta.configurar(material, pasada)
	assert_int(material.stencil_mode).is_equal(BaseMaterial3D.STENCIL_MODE_CUSTOM)
	assert_int(material.stencil_flags).is_equal(BaseMaterial3D.STENCIL_FLAG_WRITE)
	assert_int(material.stencil_compare).is_equal(BaseMaterial3D.STENCIL_COMPARE_ALWAYS)
	assert_int(material.stencil_reference).is_equal(SiluetaOculta.REFERENCIA_STENCIL)
	assert_object(material.next_pass).is_same(pasada)


func test_el_material_configurado_conserva_la_pasada_al_guardar_y_cargar() -> void:
	var material := StandardMaterial3D.new()
	SiluetaOculta.configurar(material, SiluetaOculta.pasada_silueta(COLOR))
	var ruta := "user://silueta_oculta_test.tres"
	assert_int(ResourceSaver.save(material, ruta)).is_equal(OK)
	var cargado := ResourceLoader.load(ruta, "", ResourceLoader.CACHE_MODE_IGNORE) as BaseMaterial3D
	DirAccess.remove_absolute(ruta)
	assert_int(cargado.stencil_mode).is_equal(BaseMaterial3D.STENCIL_MODE_CUSTOM)
	assert_int(cargado.stencil_flags).is_equal(BaseMaterial3D.STENCIL_FLAG_WRITE)
	var pasada := cargado.next_pass as ShaderMaterial
	assert_object(pasada).is_not_null()
	assert_that(pasada.get_shader_parameter(&"color")).is_equal(COLOR)


func test_con_silueta_devuelve_una_copia_y_no_toca_el_original() -> void:
	var original := StandardMaterial3D.new()
	original.albedo_color = Color.RED
	var pasada := SiluetaOculta.pasada_silueta(COLOR)
	var copia := SiluetaOculta.con_silueta(original, pasada)
	assert_object(copia).is_not_same(original)
	assert_that(copia.albedo_color).is_equal(Color.RED)
	assert_object(copia.next_pass).is_same(pasada)
	assert_int(original.stencil_mode).is_equal(BaseMaterial3D.STENCIL_MODE_DISABLED)
	assert_object(original.next_pass).is_null()


func test_aplica_la_silueta_a_todas_las_superficies_del_modelo() -> void:
	var compartido := StandardMaterial3D.new()
	var modelo := Node3D.new()
	var malla := _malla([compartido, compartido])
	modelo.add_child(malla)
	var hijo := Node3D.new()
	modelo.add_child(hijo)
	var otra := _malla([StandardMaterial3D.new()])
	hijo.add_child(otra)
	var silueta := _silueta(modelo)
	add_child(silueta)
	var pasadas: Array[Material] = []
	for instancia: MeshInstance3D in [malla, otra]:
		for i: int in instancia.mesh.get_surface_count():
			var activo := instancia.get_active_material(i) as BaseMaterial3D
			assert_int(activo.stencil_mode).is_equal(BaseMaterial3D.STENCIL_MODE_CUSTOM)
			pasadas.append(activo.next_pass)
	# Una sola pasada de silueta para todo el modelo, con el color del componente.
	for pasada: Material in pasadas:
		assert_object(pasada).is_same(pasadas[0])
	assert_that((pasadas[0] as ShaderMaterial).get_shader_parameter(&"color")).is_equal(COLOR)
	# Una sola copia por material de origen, y el original intacto.
	assert_object(malla.get_active_material(0)).is_same(malla.get_active_material(1))
	assert_int(compartido.stencil_mode).is_equal(BaseMaterial3D.STENCIL_MODE_DISABLED)
	EscenarioPrueba.liberar(silueta)
	modelo.free()


func test_deja_los_materiales_que_no_son_base() -> void:
	var sombreador := ShaderMaterial.new()
	var modelo := Node3D.new()
	var malla := _malla([sombreador])
	modelo.add_child(malla)
	var silueta := _silueta(modelo)
	add_child(silueta)
	assert_object(malla.get_active_material(0)).is_same(sombreador)
	assert_object(malla.get_surface_override_material(0)).is_null()
	EscenarioPrueba.liberar(silueta)
	modelo.free()


func _silueta(modelo: Node3D) -> SiluetaOculta:
	var silueta := SiluetaOculta.new()
	silueta.modelo = modelo
	silueta.color = COLOR
	return silueta


## Malla con una superficie (un triángulo) por cada material de [param materiales].
static func _malla(materiales: Array[Material]) -> MeshInstance3D:
	var malla := ArrayMesh.new()
	for material: Material in materiales:
		var datos := []
		datos.resize(Mesh.ARRAY_MAX)
		datos[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3.ZERO, Vector3.RIGHT, Vector3.UP])
		malla.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, datos)
		malla.surface_set_material(malla.get_surface_count() - 1, material)
	var instancia := MeshInstance3D.new()
	instancia.mesh = malla
	return instancia
