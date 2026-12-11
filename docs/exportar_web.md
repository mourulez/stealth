# Exportar a web y probar en el móvil

La versión web sirve para probar jugabilidad, controles táctiles y cámara en el
móvil sin instalar un APK. **No es representativa del aspecto ni del
rendimiento finales**: en la web Godot solo puede usar el renderer
*Compatibility* (WebGL 2), mientras que el juego usa *Mobile*.

## Requisitos (una vez)

1. **Plantillas de exportación** de la misma versión que el editor (ahora
   4.7.2): Editor > Manage Export Templates > Download and Install. El script
   comprueba que existen y avisa si faltan.
2. **Python 3** (solo biblioteca estándar).
3. Que el script encuentre Godot: variable de entorno `GODOT` con la ruta del
   ejecutable (en Windows, la versión `_console`), `godot` en el PATH o
   `--godot <ruta>`. Por ejemplo, en PowerShell, de forma permanente:
   ```powershell
   [Environment]::SetEnvironmentVariable("GODOT", "C:\ruta\Godot_v4.7.2-stable_win64_console.exe", "User")
   ```

## Uso

```sh
python herramientas/web.py                 # importa, exporta (debug) y sirve
python herramientas/web.py --release       # igual, en release
python herramientas/web.py --solo-exportar # deja build/web/ y termina
python herramientas/web.py --solo-servir   # sirve lo último exportado
python herramientas/web.py --puerto 8080   # otro puerto (por defecto 8000)
python herramientas/web.py --http          # sin TLS: solo sirve en este PC
```

El script imprime dos URL: `https://localhost:8000` para el PC y
`https://<ip-del-pc>:8000` para el móvil, que debe estar en la misma wifi. La
primera vez, Windows pregunta si Python puede usar la red: permitir en **redes
privadas** (si la wifi de casa está marcada como pública, cambiarla a privada).

El certificado es autofirmado, así que cada navegador avisa la primera vez
("la conexión no es privada"): *Configuración avanzada > Acceder a … (sitio no
seguro)*. Se genera con Godot la primera vez que se sirve
(`herramientas/generar_certificado_web.gd`) y se guarda en
`build/certificado_web/` (no se versiona). Para regenerarlo, borrar esa carpeta.

Para ver un cambio: parar con Ctrl+C, volver a ejecutar y recargar la página en
el móvil. El servidor manda `Cache-Control: no-store`, así que no se queda con
el `.pck` antiguo.

## Publicar en GitHub Pages

El workflow `.github/workflows/publicar_web.yml` publica el juego en
**https://mourulez.github.io/stealth/** en cada push a `main` (y a mano desde la
pestaña *Actions* con *Run workflow*). Es un *project site*: GitHub sirve cada
repo con Pages en `mourulez.github.io/<repo>`, igual que los otros juegos, sin
tocar ningún otro repo.

Pasos del workflow:
1. Descarga Godot (Linux) de la versión fijada en `VERSION_GODOT`.
2. Instala solo las plantillas web (`web_nothreads_*`), en caché entre
   ejecuciones: el paquete completo pesa ~1,3 GB.
3. Importa, pasa lint y tests: si fallan, no se publica.
4. Exporta en release con el mismo `herramientas/web.py --solo-exportar
   --release` que se usa en local.
5. Sube `build/web/` y lo despliega.

Requisito (una vez): en el repo, *Settings > Pages > Build and deployment >
Source: GitHub Actions*.

**Al cambiar de versión de Godot**, actualizar `VERSION_GODOT` en el workflow.

En Pages hay HTTPS de verdad: no hay aviso de certificado y se podría activar
la PWA (instalar en la pantalla de inicio) más adelante.

## Decisiones

- **Preset `Web`** en `export_presets.cfg` (versionado). Exporta a
  `build/web/index.html` (`build/` está en `.gitignore`) y excluye `test/*`,
  `herramientas/*`, `reports/*` y `addons/gdUnit4/*`.
- **Contador de FPS también en release**: el preset añade la *custom feature*
  `contador_fps` (*Features > Custom*), que `ContadorFps` consulta con
  `OS.has_feature`. Para quitarlo de la versión publicada, borrar la feature del
  preset; otros presets (p. ej. Android) deciden por su cuenta.
- **HTTPS con certificado autofirmado.** El cargador web de Godot exige
  *contexto seguro* (HTTPS o `localhost`) **aunque se exporte sin hilos**: por
  `http://192.168.x.x` el móvil muestra "Secure Context - Check web server
  configuration (use HTTPS)". Es la misma solución que usa el editor de Godot
  (*Run in Browser* con *Use TLS*). El certificado se genera con la clase
  `Crypto` de Godot para no depender de OpenSSL ni de paquetes de Python.
  Alternativas descartadas: `adb reverse` (obliga a cable USB y depuración, solo
  Android) y la *flag* del navegador que trata un origen HTTP como seguro (hay
  que configurarla a mano en cada móvil).
- **Sin hilos** (`variant/thread_support=false`, el valor por defecto desde
  Godot 4.3): no necesita las cabeceras COOP/COEP de `SharedArrayBuffer` y es lo
  recomendado por Godot para web, sobre todo en iOS.
- **Sin PWA** de momento: con un certificado autofirmado el navegador no
  registra el *service worker*. Se puede plantear al publicar con HTTPS real.
- **Compresión VRAM para escritorio y móvil** (S3TC/BPTC y ETC2/ASTC): export
  más grande pero válido en las GPU de móvil. Requiere
  `rendering/textures/vram_compression/import_etc2_astc=true` en
  `project.godot`, que también pide Android.
- **Servidor propio** (`ThreadingHTTPServer`) en lugar de `python -m
  http.server`: TLS, `no-store` y tipos MIME fijos (`.wasm` debe ir como
  `application/wasm`; en Windows el registro puede dar otro). Las conexiones
  rechazadas (por `http://` o antes de aceptar el certificado) se resumen en
  una línea.
- **Sin Vite ni bundler**: Godot entrega los archivos listos para servir. Para
  personalizar la página que rodea al juego existe *HTML > Custom HTML Shell* en
  el preset.

## Botón de pantalla completa

`features/pantalla_completa/` (`BotonPantallaCompleta`), arriba a la derecha
dentro de la safe area. Solo aparece en la versión web y si el navegador admite
la API de pantalla completa (Safari de iPhone no); en escritorio nativo y en los
tests no se ve, salvo con `forzar_visible`.

- El cambio se pide desde la señal `pressed` del botón: los navegadores solo
  dejan entrar en pantalla completa en respuesta a un gesto del usuario.
- El icono sigue al modo real, también si se sale con el gesto atrás o Esc.
- **`JavaScriptBridge.eval` en 4.7.2** devuelve un booleano de JavaScript como
  número (`1`), no como `bool` como dice la doc. Para consultar el navegador se
  pide una cadena (`... ? 'si' : 'no'`).
- En el Chrome que controla la extensión de Claude la petición siempre se
  rechaza (`not granted`), incluso desde JavaScript puro: ahí no se puede
  comprobar. Hay que probarlo en un navegador normal.

## Limitaciones conocidas

- Renderer *Compatibility*: sin las funciones exclusivas de *Mobile*; la
  iluminación y el rendimiento difieren. Para medir rendimiento real, usar el
  APK (`docs/exportar_android.md`) con el Profiler remoto.
- La orientación horizontal de `project.godot` no se puede forzar en el
  navegador: girar el móvil a mano.
- La silueta tras muros (stencil) funciona en *Compatibility*: comprobado en
  Chrome de escritorio.

## Siguientes pasos posibles

- PWA en la versión publicada (instalable, a pantalla completa y con la
  orientación fijada).
- Recarga automática de la página al reexportar en local.
