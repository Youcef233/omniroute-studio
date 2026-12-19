print('hello termux')
cat << 'EOF' > main.py
from __future__ import annotations

import os
import sys
from pathlib import Path

BASE_DIR = Path(__file__).resolve().parent
if str(BASE_DIR) not in sys.path:
    sys.path.insert(0, str(BASE_DIR))

import server  # noqa: E402


def run() -> None:
    host = os.getenv("HOST", "127.0.0.1")
    port = int(os.getenv("PORT", "8000"))

    if hasattr(server, "main") and callable(server.main):
        server.main()
        return

    if hasattr(server, "app"):
        try:
            import uvicorn

            uvicorn.run(server.app, host=host, port=port)
            return
        except ImportError as exc:
            raise RuntimeError(
                "تم العثور على 'app' في server.py لكن حزمة uvicorn غير مثبتة. "
                "ثبّتها عبر: pip install uvicorn"
            ) from exc

    raise RuntimeError(
        "لم يتم العثور على دالة main() أو كائن app داخل server.py."
    )


if __name__ == "__main__":
    run()
EOF
