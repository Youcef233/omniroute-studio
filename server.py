import json
import os
import urllib.error
import urllib.request
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

PROVIDER = os.getenv("OMNIROUTE_PROVIDER", "groq").strip().lower()
API_KEY = os.getenv("OMNIROUTE_API_KEY", "").strip()
DEFAULT_MODEL = os.getenv("OMNIROUTE_MODEL", "").strip()

GROQ_URL = "https://api.groq.com/openai/v1/chat/completions"
GEMINI_BASE = "https://generativelanguage.googleapis.com/v1beta/models"


def _cors_headers():
    return {
        "Access-Control-Allow-Origin": "*",
        "Access-Control-Allow-Methods": "GET, POST, OPTIONS",
        "Access-Control-Allow-Headers": "Content-Type, Authorization, X-API-Key",
    }


def _call_groq(messages, model):
    if not API_KEY:
        raise RuntimeError("Missing OMNIROUTE_API_KEY for Groq.")
    payload = {
        "model": model or DEFAULT_MODEL or "llama-3.3-70b-versatile",
        "messages": messages,
        "temperature": 0.7,
    }
    req = urllib.request.Request(
        GROQ_URL,
        data=json.dumps(payload).encode("utf-8"),
        headers={
            "Content-Type": "application/json",
            "Authorization": f"Bearer {API_KEY}",
        },
        method="POST",
    )
    with urllib.request.urlopen(req, timeout=60) as resp:
        data = json.loads(resp.read().decode("utf-8"))
    reply = data["choices"][0]["message"]["content"]
    return {"reply": reply, "provider": "groq", "model": payload["model"]}


def _call_gemini(messages, model):
    if not API_KEY:
        raise RuntimeError("Missing OMNIROUTE_API_KEY for Gemini.")
    model_name = model or DEFAULT_MODEL or "gemini-2.5-flash"
    contents = []
    system_parts = []
    for m in messages:
        role = m.get("role", "user")
        text = m.get("content", "")
        if role == "system":
            system_parts.append({"text": text})
        else:
            gem_role = "model" if role == "assistant" else "user"
            contents.append({"role": gem_role, "parts": [{"text": text}]})

    payload = {"contents": contents}
    if system_parts:
        payload["systemInstruction"] = {"parts": system_parts}

    url = f"{GEMINI_BASE}/{model_name}:generateContent?key={API_KEY}"
    req = urllib.request.Request(
        url,
        data=json.dumps(payload).encode("utf-8"),
        headers={"Content-Type": "application/json"},
        method="POST",
    )
    with urllib.request.urlopen(req, timeout=60) as resp:
        data = json.loads(resp.read().decode("utf-8"))
    candidates = data.get("candidates", [])
    reply = ""
    if candidates:
        parts = candidates[0].get("content", {}).get("parts", [])
        reply = "".join(p.get("text", "") for p in parts)
    return {"reply": reply, "provider": "gemini", "model": model_name}


class OmniRouteProxyHandler(BaseHTTPRequestHandler):
    def _send_json(self, status_code, body):
        raw = json.dumps(body, ensure_ascii=False).encode("utf-8")
        self.send_response(status_code)
        for k, v in _cors_headers().items():
            self.send_header(k, v)
        self.send_header("Content-Type", "application/json; charset=utf-8")
        self.send_header("Content-Length", str(len(raw)))
        self.end_headers()
        self.wfile.write(raw)

    def do_OPTIONS(self):
        self.send_response(204)
        for k, v in _cors_headers().items():
            self.send_header(k, v)
        self.end_headers()

    def do_GET(self):
        if self.path in ("/health", "/api/health"):
            self._send_json(200, {"ok": True, "provider": PROVIDER, "configured": bool(API_KEY)})
            return

        target = "omniroute_studio.html" if self.path in ("/", "/studio") else self.path.lstrip("/")
        if ".." in target or target.startswith(".git"):
            self._send_json(403, {"error": "Forbidden"})
            return

        if os.path.isfile(target):
            ctype = "text/html; charset=utf-8" if target.endswith(".html") else "application/octet-stream"
            with open(target, "rb") as f:
                data = f.read()
            self.send_response(200)
            for k, v in _cors_headers().items():
                self.send_header(k, v)
            self.send_header("Content-Type", ctype)
            self.send_header("Content-Length", str(len(data)))
            self.end_headers()
            self.wfile.write(data)
            return

        self._send_json(404, {"error": "Not found"})

    def do_POST(self):
        length = int(self.headers.get("Content-Length", "0"))
        raw = self.rfile.read(length) if length > 0 else b"{}"
        try:
            data = json.loads(raw.decode("utf-8"))
        except Exception:
            self._send_json(400, {"error": "Invalid JSON body"})
            return

        messages = data.get("messages")
        if not isinstance(messages, list) or not messages:
            prompt = data.get("message") or data.get("prompt") or ""
            messages = [{"role": "user", "content": str(prompt)}]

        model = data.get("model")
        if model == "auto":
            model = ""

        provider = (data.get("provider") or PROVIDER).strip().lower()

        try:
            if provider == "gemini":
                result = _call_gemini(messages, model)
            else:
                result = _call_groq(messages, model)
            self._send_json(200, result)
        except urllib.error.HTTPError as e:
            detail = e.read().decode("utf-8", errors="replace")
            self._send_json(e.code, {"error": f"Upstream HTTP {e.code}", "detail": detail})
        except Exception as e:
            self._send_json(500, {"error": str(e)})


def main():
    host = os.getenv("HOST", "127.0.0.1")
    port = int(os.getenv("PORT", "8000"))
    server = ThreadingHTTPServer((host, port), OmniRouteProxyHandler)
    print(f"OmniRoute free proxy running on http://{host}:{port} (provider={PROVIDER})")
    server.serve_forever()


if __name__ == "__main__":
    main()
