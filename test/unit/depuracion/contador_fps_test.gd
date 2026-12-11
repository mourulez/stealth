extends GdUnitTestSuite


func test_texto_redondea_los_fps() -> void:
	assert_str(ContadorFps.texto(59.6)).is_equal("60 FPS")
	assert_str(ContadorFps.texto(0.0)).is_equal("0 FPS")


func test_aparece_en_depuracion_o_con_la_feature_de_exportacion() -> void:
	assert_bool(ContadorFps.debe_mostrarse(true, false)).is_true()
	assert_bool(ContadorFps.debe_mostrarse(false, true)).is_true()
	assert_bool(ContadorFps.debe_mostrarse(true, true)).is_true()
	assert_bool(ContadorFps.debe_mostrarse(false, false)).is_false()
