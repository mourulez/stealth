# Addons

Addons de terceros instalados en `res://addons/`. Se copian tal cual desde la
release oficial; no se modifican (si hiciera falta, se anota aquí el cambio y el
motivo). Los zips originales no se commitean.

| Addon | Versión | Origen | Licencia | Instalado |
|---|---|---|---|---|
| gdUnit4 | v6.2.3 | Tag `v6.2.3` de [godot-gdunit-labs/gdUnit4](https://github.com/godot-gdunit-labs/gdUnit4) | MIT | 2026-12-10 |
| CSG Blockout | 3.1.0 | Release `3.1.0` de [qwqzhanqwq/Godot-CSG-Blockout](https://github.com/qwqzhanqwq/Godot-CSG-Blockout) | MIT | 2026-12-10 |

De CSG Blockout se quitaron `.github/`, `.gitignore` y `.gitattributes` de la
carpeta del addon (metadatos de su repositorio, no del addon).

Los dos plugins están activos en Project Settings > Plugins (`[editor_plugins]`
en `project.godot`).

## gdUnit4: cómo se ejecuta

```sh
# 1. Registrar class_name nuevos (sin esto, scripts recién creados no se resuelven).
godot --headless --path . --import
# 2. Todos los tests.
godot --headless --path . -s res://addons/gdUnit4/bin/GdUnitCmdTool.gd --ignoreHeadlessMode -a res://test -c
```

- Códigos de salida: `0` todo verde, `100` tests fallidos, `105` errores de script.
- `--ignoreHeadlessMode` es obligatorio: sin él, gdUnit4 v6 se niega a ejecutar
  en headless (avisa de que su *scene runner* no puede simular input de ventana).
  Nuestros tests de input empujan eventos al viewport con `push_input`, así que no
  dependen de eso.
- No usar `-d`: con el depurador activo, un error de parseo deja el proceso
  esperando en el prompt del depurador en lugar de terminar.
- Los informes se escriben en `reports/` (ignorado en git).

## CSG Blockout: avisos conocidos

- Al cerrar el editor tras `--import` aparecen avisos de `ObjectDB instances
  leaked` y `resources still in use` de los scripts de herramientas del plugin
  (`csg_tool_manager.gd`, `csg_ghost.gd`, …). Son referencias cíclicas dentro del
  plugin al descargarse el editor: no afectan al juego (el plugin no se carga en
  ejecución) ni a los tests. Pendiente de reportar aguas arriba si molesta.
- Freeze/Unfreeze dependen de `EditorInterface`; para generar el nivel en headless
  `herramientas/generar_prototipo.gd` reutiliza su pipeline interno
  (`CsgBlockoutBakePipeline.build`, `CsgBlockoutFreeze._build_frozen` y
  `_pack_source`). Si una versión nueva del addon cambia esa API, hay que revisar
  el generador. Ver [flujo_greybox.md](flujo_greybox.md).
