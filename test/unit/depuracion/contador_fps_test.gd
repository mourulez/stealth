extends GdUnitTestSuite


func test_texto_redondea_los_fps() -> void:
	assert_str(ContadorFps.texto(59.6)).is_equal("60 FPS")
	assert_str(ContadorFps.texto(0.0)).is_equal("0 FPS")
