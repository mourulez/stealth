extends GdUnitTestSuite
## El nivel commiteado va congelado (sin CSG en ejecución), con colisiones y navmesh.

const RUTA := "res://features/niveles/prototipo/nivel_prototipo.tscn"

var _nivel: Node


func before_test() -> void:
	_nivel = auto_free((load(RUTA) as PackedScene).instantiate())


func test_no_hay_nodos_csg() -> void:
	assert_array(_nivel.find_children("*", "CSGShape3D", true, false)).is_empty()


func test_hay_colisiones_de_mundo_y_de_suelo() -> void:
	var capas := 0
	for cuerpo: Node in _nivel.find_children("*", "StaticBody3D", true, false):
		capas |= (cuerpo as StaticBody3D).collision_layer
	assert_int(capas & 0b01).is_equal(0b01)
	assert_int(capas & 0b10).is_equal(0b10)


func test_las_partes_congeladas_se_pueden_descongelar() -> void:
	var congelados := 0
	for malla: Node in _nivel.find_children("*", "MeshInstance3D", true, false):
		if malla.has_meta(&"_csg_blockout_source"):
			congelados += 1
	assert_int(congelados).is_greater_equal(5)


func test_tiene_navmesh_horneado() -> void:
	var regiones := _nivel.find_children("*", "NavigationRegion3D", true, false)
	assert_int(regiones.size()).is_equal(1)
	var navmesh := (regiones[0] as NavigationRegion3D).navigation_mesh
	assert_int(navmesh.get_polygon_count()).is_greater(0)
	assert_float(navmesh.agent_height).is_equal_approx(1.1, 0.001)


func test_tiene_punto_de_inicio() -> void:
	assert_object(_nivel.get_node_or_null("InicioJugador")).is_not_null()


func test_el_sol_ilumina_desde_arriba_sin_giro() -> void:
	var sol := _nivel.get_node_or_null("Sol") as DirectionalLight3D
	assert_object(sol).is_not_null()
	# La luz viaja hacia -Z local del nodo: debe bajar y no tener componente este-oeste.
	var direccion := -sol.transform.basis.z
	assert_float(direccion.y).is_less(-0.5)
	assert_float(direccion.x).is_equal_approx(0.0, 0.001)
