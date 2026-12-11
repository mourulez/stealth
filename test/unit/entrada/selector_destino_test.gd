extends GdUnitTestSuite

var _mundo: ConsultaMundoFalsa
var _selector: SelectorDestino


func before_test() -> void:
	_mundo = ConsultaMundoFalsa.new()
	_selector = SelectorDestino.new(_mundo, 0.75)


func test_rayo_que_da_en_suelo_da_destino() -> void:
	_mundo.impacto = {"posicion": Vector3(3, 0, 4), "es_suelo": true}
	var destino: Variant = _selector.seleccionar(Vector3(0, 20, 20), Vector3(0, -1, -1))
	assert_that(destino).is_equal(Vector3(3, 0, 4))


func test_rayo_sin_impacto_no_da_orden() -> void:
	_mundo.impacto = {}
	assert_that(_selector.seleccionar(Vector3(0, 20, 20), Vector3(0, -1, -1))).is_null()


func test_rayo_que_da_en_muro_no_da_orden() -> void:
	_mundo.impacto = {"posicion": Vector3(3, 2, 4), "es_suelo": false}
	assert_that(_selector.seleccionar(Vector3(0, 20, 20), Vector3(0, -1, -1))).is_null()


func test_ajusta_al_punto_mas_cercano_del_navmesh() -> void:
	_mundo.impacto = {"posicion": Vector3(3, 0, 4), "es_suelo": true}
	_mundo.ajuste_navmesh = Vector3(0.3, 0.05, 0.0)
	var destino: Variant = _selector.seleccionar(Vector3(0, 20, 20), Vector3(0, -1, -1))
	assert_that(destino).is_equal(Vector3(3.3, 0.05, 4))


func test_suelo_lejos_del_navmesh_no_da_orden() -> void:
	_mundo.impacto = {"posicion": Vector3(3, 0, 4), "es_suelo": true}
	_mundo.ajuste_navmesh = Vector3(1.0, 0.0, 0.0)
	assert_that(_selector.seleccionar(Vector3(0, 20, 20), Vector3(0, -1, -1))).is_null()


func test_el_rayo_sale_del_origen_en_la_direccion_dada() -> void:
	_selector.seleccionar(Vector3(1, 2, 3), Vector3(0, 0, -2))
	var rayo: Array = _mundo.rayos[0]
	assert_that(rayo[0]).is_equal(Vector3(1, 2, 3))
	assert_that(rayo[1]).is_equal(Vector3(1, 2, 3 - SelectorDestino.LONGITUD_RAYO))
