# CLAUDE.md

Juego stealth 3D original, **mobile first**, en **Godot 4.7** (renderer `mobile`, física Jolt). Ritmo rápido y preciso (referencia de ritmo: Hotline Miami en 3D). El proyecto previo *commandos* (TypeScript) es referencia de ideas, no de código a portar tal cual.

Idioma: castellano en todo: conversación, código (nombres de variables, funciones, clases, señales, archivos), comentarios, specs y mensajes de commit. Solo la API de Godot y de los addons queda en inglés, como es.

## Documentación: siempre la actual

- Antes de escribir código o afirmar algo sobre la API de Godot (o de un addon), consulta **Context7**: `resolve-library-id` y después `query-docs`. IDs útiles: `/websites/godotengine_en_stable` (stable) o `/godotengine/godot-docs`; gdUnit4: `/godot-gdunit-labs/gdunit4`.
- No te fíes de la memoria: Godot 4.x cambia API entre versiones menores. Si la doc no cubre la 4.7, dilo.
- Comprueba la versión real en `project.godot` (`config/features`) antes de usar algo nuevo.

## Principio rector: soluciones generales, no parches

- Antes de arreglar algo, entiende la causa y dónde encaja en la arquitectura. Prefiere la solución que resuelve la familia de problemas, no solo el caso planteado.
- Si la solución correcta exige un cambio mayor, **propónla y pregunta** antes de hacerla.
- Si aplicas un parche (por tiempo, por bloqueo o porque se pide), **avísalo explícitamente**: qué es parche, por qué, y cuál sería la solución de fondo. Déjalo marcado en el código con `# HACK:` y una línea de motivo.
- Nunca "hagas pasar" un test, warning o bug silenciándolo, ni con casos especiales `if` para el escenario concreto.

## Buenas prácticas Godot

**GDScript**
- Tipado estático siempre (`var velocidad: float`, `func mover(direccion: Vector3) -> void`). Activar en Project Settings > Debug > GDScript el warning `untyped_declaration` (como Error) y revisar los `unsafe_*`.
- Seguir la guía de estilo oficial: `snake_case` para archivos, funciones y variables; `PascalCase` para `class_name` y nodos; `CONSTANT_CASE`; orden de código oficial (signals, enums, consts, @export, vars, @onready, métodos virtuales, públicos, privados con `_`).
- `class_name` solo para tipos reutilizados; `##` doc comments en clases y API pública.

**Arquitectura**
- Composición sobre herencia: escenas pequeñas y reutilizables (componentes como nodos hijos).
- "Llamar hacia abajo, señales hacia arriba": un nodo no busca a su padre ni hermanos por ruta; se comunica por señales o dependencias inyectadas (`@export`).
- Lógica pura (visión de guardias, ruido, alertas, reglas) en clases/`Resource` sin dependencia de la escena: así es testeable.
- Datos de diseño (stats de enemigos, niveles, tuning) en `Resource` (`.tres`), no hardcodeados.
- Autoloads solo para servicios verdaderamente globales (eventos, guardado, ajustes). Nada de estado de juego "porque es cómodo".
- Usar `@onready` / `%UniqueName` en lugar de rutas largas `$A/B/C`.

**Mobile first**
- Diseñar el input para táctil primero (InputMap con acciones, nunca teclas directas en la lógica); teclado/ratón/mando como extra.
- UI con anchors/containers y probar en aspecto vertical y horizontal y en pantallas pequeñas.
- Presupuesto de rendimiento de móvil: pocas luces dinámicas, sombras limitadas, materiales compartidos, `MultiMesh`/instancing para repetidos, evitar trabajo en `_process` si puede ir por señal o timer. Física y gameplay en `_physics_process`.
- Medir con el Profiler y monitores antes de optimizar.

**Proyecto y repositorio**
- Estructura por feature: `res://features/<feature>/` (escenas, scripts, recursos juntos), `res://core/` para lo compartido, `res://test/` para tests, `res://addons/` para addons.
- Commitear los `.uid` y `.import`; nunca `.godot/`.
- Editar `.tscn`/`.tres` a mano solo para cambios triviales; si no, indicar al usuario qué hacer en el editor o generar la escena por código de forma determinista.
- Renombrar/mover archivos `res://` con cuidado: actualizar todas las referencias (o pedir que se haga desde el editor).
- Versión web: `python herramientas/web.py` exporta y sirve por HTTPS en la red local para probar en el móvil. Cada push a `main` pasa lint y tests y publica en https://mourulez.github.io/stealth/ (`.github/workflows/publicar_web.yml`). Al cambiar de versión de Godot, actualizar `VERSION_GODOT` en el workflow. Detalles en `docs/exportar_web.md`.

## Testing

**Framework: gdUnit4** (versión en `docs/addons.md`). Motivos: aserciones fluidas, mocks/spies, y un *scene runner* que simula input táctil, de teclado y de acciones también en headless, útil para un juego móvil.

- Tests en `res://test/`, reflejando la estructura del código (`test/unit/`, `test/integration/`). Archivos `*_test.gd`.
- Toda lógica de gameplay nueva lleva tests unitarios. Los bugs se arreglan escribiendo primero el test que falla.
- Tests de escena (integración) para flujos clave: detección del jugador, alertas, completar/fallar nivel.
- Tests deterministas: sin depender de tiempo real ni aleatoriedad sin semilla.
- Ejecutar en headless (detalles y códigos de salida en `docs/addons.md`); primero `--import` para registrar `class_name` nuevos, y sin `-d` (con el depurador, un error de parseo deja el proceso colgado):
  `godot --headless --path . --import`
  `godot --headless --path . -s res://addons/gdUnit4/bin/GdUnitCmdTool.gd --ignoreHeadlessMode -a res://test -c`
- Tests de integración con escena: usar `test/integration/escenario_prueba.gd` (cuenta ticks físicos completos y espera a que el mapa de navegación esté listo) y liberar la escena en `after_test` con `EscenarioPrueba.liberar`.
- En headless no hay render: tests que dependan de imagen/shaders van aparte.
- **Lint**: `gdtoolkit` 4.x (`pip install --user "gdtoolkit==4.*"`): `gdlint core features test herramientas` y `gdformat --check core features test herramientas`, más cero warnings del editor. `addons/` es de terceros y no se lintea.

## Ramas

- `main` siempre funciona: arranca, tests verdes, sin warnings nuevos.
- Todo trabajo se hace en una rama desde `main` actualizado: `feat/...`, `fix/...`, `refactor/...`, `chore/...`.
- Commits pequeños y con mensaje claro (prefijos Conventional Commits `feat:`, `fix:`... y descripción en castellano).
- Para volver a `main`: rebase de la rama sobre `main` y merge **fast-forward** (`git merge --ff-only`). Historia lineal, sin merge commits.
- No hacer commit ni push sin que el usuario lo pida, salvo dentro de "consolida".

## Specs

- Cada tarea no trivial empieza con una spec en `specs/<nombre>.md`: objetivo, alcance, diseño, criterios de aceptación y tests previstos.
- La spec es temporal: vive mientras se implementa y se borra al consolidar. Lo que deba perdurar (decisiones de arquitectura) se pasa a `docs/` o a este archivo.

## "Consolida"

Cuando el usuario dice **consolida**, ejecuta en orden y para si algo falla:

1. Pasar lint y todos los tests. Si fallan, arreglar (sin parches silenciosos) o avisar y parar.
2. Borrar la(s) spec(s) implementada(s) en la sesión y trasladar a `docs/` lo que deba perdurar.
3. Commit en la rama de trabajo con un mensaje que resuma lo implementado.
4. Actualizar `main` (`git fetch`), rebase de la rama sobre `origin/main` y volver a pasar los tests si hubo cambios.
5. `git checkout main` y `git merge --ff-only <rama>`.
6. `git push origin main`.
7. Borrar la rama local (y la remota si existía) y quedarse en `main`.
8. Resumir al usuario qué se consolidó (commits y spec borrada).
