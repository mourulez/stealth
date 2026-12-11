extends GdUnitTestSuite

const ORIGEN := Vector3(0, 20, 20)
const DIRECCION := Vector3(0, -1, -1)

var _mundo: ConsultaMundoFalsa
var _selector: SelectorDestino


func before_test() -> void:
	_mundo = ConsultaMundoFalsa.new()
	_selector = SelectorDestino.new(_mundo, 0.75)


func test_rayo_que_da_en_suelo_da_destino() -> void:
	_mundo.impactos = [_suelo(Vector3(3, 0, 4))]
	assert_that(_selector.seleccionar(ORIGEN, DIRECCION)).is_equal(Vector3(3, 0, 4))


func test_rayo_sin_impacto_no_da_orden() -> void:
	assert_that(_selector.seleccionar(ORIGEN, DIRECCION)).is_null()


func test_muro_sin_suelo_detras_no_da_orden() -> void:
	_mundo.impactos = [_obstaculo(Vector3(3, 2, 4))]
	assert_that(_selector.seleccionar(ORIGEN, DIRECCION)).is_null()


func test_atraviesa_los_obstaculos_hasta_el_suelo_que_tapan() -> void:
	_mundo.impactos = [
		_obstaculo(Vector3(0, 3, 3)), _obstaculo(Vector3(0, 2, 2)), _suelo(Vector3(0, 0, 0))
	]
	assert_that(_selector.seleccionar(ORIGEN, DIRECCION)).is_equal(Vector3(0, 0, 0))
	assert_int(_mundo.rayos.size()).is_equal(3)


func test_tras_un_obstaculo_relanza_desde_un_poco_mas_alla_en_la_misma_direccion() -> void:
	var impacto := Vector3(0, 3, 3)
	_mundo.impactos = [_obstaculo(impacto), _suelo(Vector3(0, 0, 0))]
	_selector.seleccionar(ORIGEN, DIRECCION)
	var normal := DIRECCION.normalized()
	var segundo: Array = _mundo.rayos[1]
	var desde: Vector3 = segundo[0]
	var hasta: Vector3 = segundo[1]
	assert_vector(desde).is_equal_approx(
		impacto + normal * SelectorDestino.AVANCE_TRAS_IMPACTO, Vector3.ONE * 1e-5
	)
	assert_vector((hasta - desde).normalized()).is_equal_approx(normal, Vector3.ONE * 1e-5)


func test_se_queda_con_el_primer_suelo() -> void:
	_mundo.impactos = [_suelo(Vector3(3, 1.5, 4)), _suelo(Vector3(3, 0, 5))]
	assert_that(_selector.seleccionar(ORIGEN, DIRECCION)).is_equal(Vector3(3, 1.5, 4))
	assert_int(_mundo.rayos.size()).is_equal(1)


func test_suelo_oculto_lejos_del_navmesh_no_da_orden() -> void:
	_mundo.impactos = [_obstaculo(Vector3(3, 0.9, 4)), _suelo(Vector3(3, 0, 4.5))]
	_mundo.ajuste_navmesh = Vector3(1.0, 0.0, 0.0)
	assert_that(_selector.seleccionar(ORIGEN, DIRECCION)).is_null()


func test_no_lanza_mas_rayos_que_el_maximo() -> void:
	for i: int in SelectorDestino.MAXIMO_RAYOS:
		_mundo.impactos.append(_obstaculo(Vector3(0, 10 - i, 10 - i)))
	_mundo.impactos.append(_suelo(Vector3(0, 0, 0)))
	assert_that(_selector.seleccionar(ORIGEN, DIRECCION)).is_null()
	assert_int(_mundo.rayos.size()).is_equal(SelectorDestino.MAXIMO_RAYOS)


func test_ajusta_al_punto_mas_cercano_del_navmesh() -> void:
	_mundo.impactos = [_suelo(Vector3(3, 0, 4))]
	_mundo.ajuste_navmesh = Vector3(0.3, 0.05, 0.0)
	assert_that(_selector.seleccionar(ORIGEN, DIRECCION)).is_equal(Vector3(3.3, 0.05, 4))


func test_suelo_lejos_del_navmesh_no_da_orden() -> void:
	_mundo.impactos = [_suelo(Vector3(3, 0, 4))]
	_mundo.ajuste_navmesh = Vector3(1.0, 0.0, 0.0)
	assert_that(_selector.seleccionar(ORIGEN, DIRECCION)).is_null()


func test_el_rayo_sale_del_origen_en_la_direccion_dada() -> void:
	_selector.seleccionar(Vector3(1, 2, 3), Vector3(0, 0, -2))
	var rayo: Array = _mundo.rayos[0]
	assert_that(rayo[0]).is_equal(Vector3(1, 2, 3))
	assert_that(rayo[1]).is_equal(Vector3(1, 2, 3 - SelectorDestino.LONGITUD_RAYO))


static func _suelo(posicion: Vector3) -> Dictionary:
	return {"posicion": posicion, "es_suelo": true}


static func _obstaculo(posicion: Vector3) -> Dictionary:
	return {"posicion": posicion, "es_suelo": false}
