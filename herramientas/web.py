"""Exporta el juego a web y lo sirve en la red local para probarlo en el móvil.

Uso (desde la raíz del proyecto o desde cualquier sitio):

    python herramientas/web.py                 # exporta (debug) y sirve
    python herramientas/web.py --release       # exporta en release y sirve
    python herramientas/web.py --solo-exportar # exporta y termina
    python herramientas/web.py --solo-servir   # sirve lo último exportado
    python herramientas/web.py --http          # HTTP plano: solo vale en este PC

Sirve por HTTPS con un certificado autofirmado (el cargador web de Godot exige
contexto seguro, y http://<ip-local> no lo es): el navegador avisa una vez y hay
que aceptar. El certificado se genera con Godot la primera vez.

El ejecutable de Godot se toma de --godot, si no de la variable de entorno
GODOT, si no de `godot` en el PATH. Detalles en docs/exportar_web.md.
"""

from __future__ import annotations

import argparse
import functools
import http.server
import os
import platform
import shutil
import socket
import ssl
import subprocess
import sys
from collections.abc import Callable
from pathlib import Path

RAIZ_PROYECTO = Path(__file__).resolve().parent.parent
CARPETA_WEB = RAIZ_PROYECTO / "build" / "web"
CARPETA_CERTIFICADO = RAIZ_PROYECTO / "build" / "certificado_web"
SCRIPT_CERTIFICADO = "res://herramientas/generar_certificado_web.gd"
NOMBRE_PRESET = "Web"
PUERTO_POR_DEFECTO = 8000

TIPOS_MIME = {
    ".html": "text/html",
    ".js": "text/javascript",
    ".wasm": "application/wasm",
    ".pck": "application/octet-stream",
    ".png": "image/png",
    ".svg": "image/svg+xml",
    ".json": "application/json",
}


class ErrorWeb(Exception):
    """Fallo con un mensaje pensado para el usuario."""


def main() -> int:
    argumentos = _leer_argumentos()
    try:
        if not argumentos.solo_servir:
            godot = _buscar_godot(argumentos.godot)
            _comprobar_plantillas(godot, argumentos.release)
            _exportar(godot, argumentos.release)
        if not argumentos.solo_exportar:
            contexto_tls = None
            if not argumentos.http:
                contexto_tls = _contexto_tls(lambda: _buscar_godot(argumentos.godot))
            _servir(argumentos.puerto, contexto_tls)
    except ErrorWeb as error:
        print(f"\nError: {error}", file=sys.stderr)
        return 1
    return 0


def _leer_argumentos() -> argparse.Namespace:
    analizador = argparse.ArgumentParser(
        description="Exporta el juego a web y lo sirve en la red local."
    )
    analizador.add_argument("--godot", help="ruta del ejecutable de Godot")
    analizador.add_argument(
        "--release", action="store_true", help="exportar en release (por defecto, debug)"
    )
    analizador.add_argument(
        "--puerto", type=int, default=PUERTO_POR_DEFECTO, help="puerto del servidor"
    )
    analizador.add_argument(
        "--http",
        action="store_true",
        help="servir sin TLS (solo funciona en http://localhost, no desde el móvil)",
    )
    grupo = analizador.add_mutually_exclusive_group()
    grupo.add_argument("--solo-exportar", action="store_true", help="exportar sin servir")
    grupo.add_argument("--solo-servir", action="store_true", help="servir sin exportar")
    return analizador.parse_args()


def _buscar_godot(ruta_indicada: str | None) -> str:
    candidato = ruta_indicada or os.environ.get("GODOT") or "godot"
    encontrado = shutil.which(candidato)
    if encontrado is None:
        raise ErrorWeb(
            f"no encuentro el ejecutable de Godot ('{candidato}'). Pásalo con --godot "
            "o define la variable de entorno GODOT (mejor la versión _console en Windows)."
        )
    return encontrado


def _comprobar_plantillas(godot: str, release: bool) -> None:
    salida = subprocess.run(
        [godot, "--version"], capture_output=True, text=True, check=False
    ).stdout.strip()
    # Carpeta de plantillas: números + estado, sin build ni hash.
    # "4.7.1.stable.official.a13da4feb" -> "4.7.1.stable"; "4.7.stable.official" -> "4.7.stable".
    partes = salida.splitlines()[-1].split(".") if salida else []
    numeros = [parte for parte in partes if parte.isdigit()]
    if len(numeros) < 2 or len(partes) <= len(numeros) or partes[: len(numeros)] != numeros:
        raise ErrorWeb(f"no entiendo la versión de Godot: '{salida}'")
    version = ".".join(partes[: len(numeros) + 1])

    tipo = "release" if release else "debug"
    plantilla = _carpeta_plantillas() / version / f"web_nothreads_{tipo}.zip"
    if not plantilla.is_file():
        raise ErrorWeb(
            f"faltan las plantillas de exportación de Godot {version} "
            f"(no existe {plantilla}).\n"
            "Instálalas desde el editor: Editor > Manage Export Templates > "
            "Download and Install."
        )


def _carpeta_plantillas() -> Path:
    sistema = platform.system()
    if sistema == "Windows":
        return Path(os.environ["APPDATA"]) / "Godot" / "export_templates"
    if sistema == "Darwin":
        return Path.home() / "Library" / "Application Support" / "Godot" / "export_templates"
    datos = os.environ.get("XDG_DATA_HOME") or str(Path.home() / ".local" / "share")
    return Path(datos) / "godot" / "export_templates"


def _exportar(godot: str, release: bool) -> None:
    CARPETA_WEB.mkdir(parents=True, exist_ok=True)
    modo = "--export-release" if release else "--export-debug"
    pasos = [
        ("Importando recursos", [godot, "--headless", "--path", str(RAIZ_PROYECTO), "--import"]),
        (
            f"Exportando ({modo})",
            [
                godot,
                "--headless",
                "--path",
                str(RAIZ_PROYECTO),
                modo,
                NOMBRE_PRESET,
                str(CARPETA_WEB / "index.html"),
            ],
        ),
    ]
    for descripcion, orden in pasos:
        print(f"\n== {descripcion} ==", flush=True)
        resultado = subprocess.run(orden, check=False)
        if resultado.returncode != 0:
            raise ErrorWeb(f"{descripcion.lower()} falló (código {resultado.returncode}).")
    print(f"\nExportado en {CARPETA_WEB}")


def _contexto_tls(buscar_godot: Callable[[], str]) -> ssl.SSLContext:
    clave = CARPETA_CERTIFICADO / "web.key"
    certificado = CARPETA_CERTIFICADO / "web.crt"
    if not (clave.is_file() and certificado.is_file()):
        print("\n== Generando certificado autofirmado ==", flush=True)
        orden = [
            buscar_godot(),
            "--headless",
            "--path",
            str(RAIZ_PROYECTO),
            "-s",
            SCRIPT_CERTIFICADO,
            "--",
            str(CARPETA_CERTIFICADO),
        ]
        resultado = subprocess.run(orden, check=False)
        if resultado.returncode != 0 or not certificado.is_file():
            raise ErrorWeb(f"no se pudo generar el certificado (código {resultado.returncode}).")
    contexto = ssl.SSLContext(ssl.PROTOCOL_TLS_SERVER)
    contexto.load_cert_chain(certificado, clave)
    return contexto


class _ServidorWeb(http.server.ThreadingHTTPServer):
    """Servidor con hilos que resume en una línea los fallos de conexión TLS."""

    def handle_error(self, request: object, client_address: tuple[str, int]) -> None:
        error = sys.exc_info()[1]
        if isinstance(error, (ssl.SSLError, ConnectionError)):
            # Normal al pedir por http:// o mientras el navegador no acepta el certificado.
            print(f"  Conexión rechazada de {client_address[0]}: {error}", flush=True)
            return
        super().handle_error(request, client_address)


class _ManejadorSinCache(http.server.SimpleHTTPRequestHandler):
    """Sirve archivos estáticos sin caché y con tipos MIME fijos."""

    extensions_map = {**http.server.SimpleHTTPRequestHandler.extensions_map, **TIPOS_MIME}

    def end_headers(self) -> None:
        # Tras reexportar, el móvil debe pedir de nuevo el .pck y el .wasm.
        self.send_header("Cache-Control", "no-store")
        super().end_headers()


def _servir(puerto: int, contexto_tls: ssl.SSLContext | None) -> None:
    if not (CARPETA_WEB / "index.html").is_file():
        raise ErrorWeb(f"no hay exportación en {CARPETA_WEB}; ejecuta sin --solo-servir.")
    manejador = functools.partial(_ManejadorSinCache, directory=str(CARPETA_WEB))
    try:
        servidor = _ServidorWeb(("0.0.0.0", puerto), manejador)
    except OSError as error:
        raise ErrorWeb(f"no puedo abrir el puerto {puerto} ({error}). Prueba con --puerto.")
    esquema = "http"
    if contexto_tls is not None:
        esquema = "https"
        # Negociación TLS en el hilo de cada petición, no en accept(): un cliente
        # lento o que rechaza el certificado no bloquea a los demás.
        servidor.socket = contexto_tls.wrap_socket(
            servidor.socket, server_side=True, do_handshake_on_connect=False
        )

    print("\nSirviendo la versión web (Ctrl+C para parar):")
    print(f"  En este PC:  {esquema}://localhost:{puerto}")
    ip_local = _ip_en_la_red_local()
    if contexto_tls is None:
        print("  Sin HTTPS el móvil no puede cargarla (Godot exige contexto seguro).")
    elif ip_local is not None:
        print(f"  En el móvil: https://{ip_local}:{puerto}  (misma wifi)")
        print("  El certificado es autofirmado: aceptar el aviso del navegador una vez.")
    else:
        print("  No he podido averiguar la IP local; búscala con ipconfig.")
    sys.stdout.flush()
    with servidor:
        try:
            servidor.serve_forever()
        except KeyboardInterrupt:
            print("\nServidor parado.")


def _ip_en_la_red_local() -> str | None:
    # Conectar un socket UDP no envía paquetes: solo elige la interfaz de salida.
    with socket.socket(socket.AF_INET, socket.SOCK_DGRAM) as sonda:
        try:
            sonda.connect(("10.255.255.255", 1))
            ip: str = sonda.getsockname()[0]
        except OSError:
            return None
    return None if ip.startswith("127.") else ip


if __name__ == "__main__":
    sys.exit(main())
