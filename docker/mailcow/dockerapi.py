"""Runs the commands that Mailcow sends to its containers inside this container.

It replaces Mailcow's dockerapi, which needs the socket of Docker. mailcow_commands.py is the original list of
commands. Only containers of this environment reach the port, because there is no login.
"""

import json
import os
import ssl
import subprocess
import sys
import types
import urllib.request
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from threading import Timer
from types import SimpleNamespace


OWN_SERVICE = os.environ["MAILCOW_SERVICE"]
SERVICES = ["dovecot-mailcow"]
if "sogo" in os.environ["SERVICES"].split(","):
    SERVICES.append("sogo-mailcow")
PROJECT = os.environ["COMPOSE_PROJECT_NAME"]
UNCHECKED_TLS = ssl._create_unverified_context()


class Response(SimpleNamespace):
    def __init__(self, content, media_type):
        super().__init__(content=content, media_type=media_type)


for name in ("psutil", "fastapi"):
    sys.modules[name] = types.ModuleType(name)
vars(sys.modules["fastapi"]).update(FastAPI=None, Response=Response, Request=None)

from mailcow_commands import DockerApi  # noqa: E402


class ThisContainer:
    @staticmethod
    def exec_run(command, user=None, environment=None):
        result = subprocess.run(
            command,
            user=user,
            env={**os.environ, **(environment or {})},
            stdout=subprocess.PIPE,
            stderr=subprocess.STDOUT,
        )
        return SimpleNamespace(exit_code=result.returncode, output=result.stdout)

    @staticmethod
    def restart():
        """Mailcow restarts SOGo for a new domain. Docker starts the container again"""
        if OWN_SERVICE == "sogo-mailcow":
            Timer(0.2, subprocess.run, (["killall", "-KILL", "sogod"],)).start()


def container_id(service):
    return service.encode().hex()


def container(service):
    return {
        "Id": container_id(service),
        "Config": {
            "Image": service,
            "Labels": {"com.docker.compose.project": PROJECT, "com.docker.compose.service": service},
        },
        "State": {"Running": True, "Status": "running", "StartedAt": STARTED_AT},
    }


def run_here(action, request):
    method = "__".join(["container_post", action, *(request[key] for key in ("cmd", "task") if key in request)])
    commands = DockerApi(None, DOCKER, None, None)
    answer = getattr(commands, method)(request, container_id=container_id(OWN_SERVICE))
    if isinstance(answer, str):
        return Response(json.dumps(answer), "application/json")
    return answer or failure("the request is not complete")


def forward(service, path, body):
    request = urllib.request.Request(f"https://{service}{path}", body, {"Content-Type": "application/json"})
    with urllib.request.urlopen(request, context=UNCHECKED_TLS) as answer:
        return Response(answer.read().decode(), answer.headers["Content-Type"])


def failure(message):
    return Response(json.dumps({"type": "danger", "msg": str(message)}), "application/json")


class Handler(BaseHTTPRequestHandler):
    def do_GET(self):
        parts = self.path.partition("?")[0].strip("/").split("/")
        if parts == ["containers", "json"]:
            answer = {container_id(service): container(service) for service in SERVICES}
        elif parts[0] == "containers" and parts[2:] == ["json"]:
            answer = container(bytes.fromhex(parts[1]).decode())
        else:
            answer = {}
        self.answer(Response(json.dumps(answer), "application/json"))

    def do_POST(self):
        body = self.rfile.read(int(self.headers.get("Content-Length", 0)))
        try:
            _, hex_name, action = self.path.strip("/").split("/", 2)
            service = bytes.fromhex(hex_name).decode()
            if service == OWN_SERVICE:
                self.answer(run_here(action, json.loads(body or b"{}")))
            else:
                self.answer(forward(service, self.path, body))
        except Exception as error:
            self.answer(failure(error))

    def answer(self, response):
        content = response.content.encode()
        self.send_response(200)
        self.send_header("Content-Type", response.media_type)
        self.send_header("Content-Length", str(len(content)))
        self.end_headers()
        self.wfile.write(content)

    def log_message(self, *args):
        pass


DOCKER = SimpleNamespace(containers=SimpleNamespace(list=lambda **_: [ThisContainer]))
STARTED_AT = subprocess.run(["date", "-u", "+%Y-%m-%dT%H:%M:%SZ"], capture_output=True, text=True).stdout.strip()
server = ThreadingHTTPServer(("", 443), Handler)
tls = ssl.SSLContext(ssl.PROTOCOL_TLS_SERVER)
tls.load_cert_chain("/certs/server.pem", "/certs/server.key")
server.socket = tls.wrap_socket(server.socket, server_side=True, do_handshake_on_connect=False)
server.serve_forever()
