import inspect
import os
import sys
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path

BASE_DIR = Path(__file__).resolve().parent
if str(BASE_DIR) not in sys.path:
    sys.path.insert(0, str(BASE_DIR))

import server  # noqa: E402


def _find_http_handler():
    """Find any BaseHTTPRequestHandler subclass defined in server.py."""
    for _, obj in inspect.getmembers(server, inspect.isclass):
        if issubclass(obj, BaseHTTPRequestHandler) and obj is not BaseHTTPRequestHandler:
            if obj.__module__ == server.__name__:
                return obj
    return None


def run() -> None:
    host = os.getenv("HOST", "127.0.0.1")
    port = int(os.getenv("PORT", "8000"))

    if hasattr(server, "main") and callable(server.main):
        server.main()
        return

    if hasattr(server, "app"):
        try:
            import uvicorn
        except ImportError as exc:
            raise RuntimeError(
                'تم العثور على "app" في server.py، لكن حزمة uvicorn غير مثبتة. '
                "ثبتها عبر: pip install uvicorn"
            ) from exc
        uvicorn.run(server.app, host=host, port=port)
        return

    handler_cls = _find_http_handler()
    if handler_cls is not None:
        print(f"Starting server using {handler_cls.__name__} on http://{host}:{port}")
        httpd = ThreadingHTTPServer((host, port), handler_cls)
        try:
            httpd.serve_forever()
        except KeyboardInterrupt:
            print("\nServer stopped.")
        finally:
            httpd.server_close()
        return

    raise RuntimeError(
        "لم يتم العثور على دالة main() أو كائن app أو كلاس BaseHTTPRequestHandler داخل server.py."
    )


if __name__ == "__main__":
    run()
