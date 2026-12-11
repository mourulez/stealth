extends GdUnitTestSuite


func test_solo_se_muestra_en_web_con_pantalla_completa() -> void:
	assert_bool(BotonPantallaCompleta.debe_mostrarse(true, true)).is_true()
	assert_bool(BotonPantallaCompleta.debe_mostrarse(true, false)).is_false()
	assert_bool(BotonPantallaCompleta.debe_mostrarse(false, true)).is_false()
	assert_bool(BotonPantallaCompleta.debe_mostrarse(false, false)).is_false()


func test_desde_ventana_pasa_a_pantalla_completa() -> void:
	for modo: DisplayServer.WindowMode in [
		DisplayServer.WINDOW_MODE_WINDOWED,
		DisplayServer.WINDOW_MODE_MAXIMIZED,
		DisplayServer.WINDOW_MODE_MINIMIZED,
	]:
		assert_int(BotonPantallaCompleta.modo_siguiente(modo)).is_equal(
			DisplayServer.WINDOW_MODE_FULLSCREEN
		)


func test_desde_pantalla_completa_vuelve_a_ventana() -> void:
	for modo: DisplayServer.WindowMode in [
		DisplayServer.WINDOW_MODE_FULLSCREEN,
		DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN,
	]:
		assert_int(BotonPantallaCompleta.modo_siguiente(modo)).is_equal(
			DisplayServer.WINDOW_MODE_WINDOWED
		)
