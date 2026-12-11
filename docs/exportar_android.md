# Exportar a Android (prueba, sin firmar para tienda)

Todavía no hay preset de Android en el repo (sí el de web, ver
`docs/exportar_web.md`; ya activa `import_etc2_astc`, que Android también pide).
Las plantillas de exportación de Godot 4.7.2 ya están instaladas; falta el
Android SDK. Pasos para dejarlo listo (según la guía *Exporting for Android* de
la doc estable de Godot; revisar si la 4.7 cambia versiones):

1. **Plantillas**: Editor > Manage Export Templates > Download and Install
   (deben coincidir con la versión del editor, 4.7.2.stable).
2. **JDK**: OpenJDK 17 recomendado (Temurin). Versiones superiores están
   soportadas, pero la doc recomienda la 17; en este equipo hay un JDK 25 de
   Temurin, que se puede probar antes de instalar el 17.
3. **Android SDK** (Android Studio o `sdkmanager`), con los paquetes que pide la
   doc: platform-tools ≥ 35.0.0, build-tools 35.0.1, platform android-35,
   cmdline-tools latest, CMake 3.10.2.4988404, NDK r28b (28.1.13356709).
   ```sh
   sdkmanager --sdk_root=<ruta_sdk> "platform-tools" "build-tools;35.0.1" "platforms;android-35" "cmdline-tools;latest" "cmake;3.10.2.4988404" "ndk;28.1.13356709"
   ```
4. **Editor Settings > Export > Android**: `Java SDK Path` y `Android SDK Path`.
   El keystore de depuración ya está configurado
   (`%APPDATA%/Godot/keystores/debug.keystore`).
5. **Project > Export > Add… > Android**, nombre del preset `Android`:
   - Architectures: `arm64-v8a` (suficiente para móviles actuales).
   - Package > Unique Name: p. ej. `com.stealth.prototipo`.
   - La orientación sale de `project.godot`
     (`window/handheld/orientation=4`: horizontal con sensor).
   - Resources > Filters to exclude: `test/*, herramientas/*, reports/*` (no
     viajan al APK).
   - Sin Gradle build (no hacen falta plugins Android de momento).
6. Exportar en depuración (`Export Project…` con *Export With Debug*) o
   *One-click deploy* con el móvil conectado por USB y depuración USB activa.
   Desde la línea de comandos:
   ```sh
   godot --headless --path . --export-debug "Android" build/stealth.apk
   ```
7. Commitear `export_presets.cfg` (no contiene secretos mientras se use el
   keystore de depuración del editor; un keystore de release nunca va al repo).

Qué probar en el móvil: arranque sin inercia al tocar, doble toque para correr,
tocar al personaje para parar, pellizco de zoom sin mover al personaje, botones
de atacar y agacharse respetando la *safe area*, rendimiento estable a 60 fps
(Profiler remoto).
