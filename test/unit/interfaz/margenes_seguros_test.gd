extends GdUnitTestSuite

const VENTANA := Vector2(1000, 500)


func test_sin_safe_area_no_hay_margenes() -> void:
	var margenes := MargenesSeguros.calcular(VENTANA, VENTANA, Vector2.ZERO, Rect2())
	assert_that(margenes).is_equal(Vector4.ZERO)


func test_safe_area_completa_no_deja_margenes() -> void:
	var margenes := MargenesSeguros.calcular(
		VENTANA, VENTANA, Vector2.ZERO, Rect2(Vector2.ZERO, VENTANA)
	)
	assert_that(margenes).is_equal(Vector4.ZERO)


func test_muesca_a_la_izquierda_y_barra_abajo() -> void:
	var segura := Rect2(Vector2(40, 0), Vector2(960, 480))
	var margenes := MargenesSeguros.calcular(VENTANA, VENTANA, Vector2.ZERO, segura)
	assert_that(margenes).is_equal(Vector4(40, 0, 0, 20))


func test_escala_a_pixeles_del_viewport_y_descuenta_el_origen_de_la_ventana() -> void:
	var segura := Rect2(Vector2(140, 100), Vector2(960, 500))
	var margenes := MargenesSeguros.calcular(VENTANA * 0.5, VENTANA, Vector2(100, 100), segura)
	assert_that(margenes).is_equal(Vector4(20, 0, 0, 0))
