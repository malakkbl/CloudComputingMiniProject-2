"""
M351 - Mini-project #2 : tiny "cloud-style" web service.

Every replica (pod) answers with its own identity, so that load balancing
across the copies can be observed from outside the cluster.

The identity comes from the Kubernetes Downward API (see k8s/deployment.yaml):
    POD_NAME, POD_UID, POD_IP, POD_NAMESPACE, NODE_NAME
When run outside Kubernetes (e.g. plain `docker run`), we fall back to the
container hostname, which is also the pod name inside Kubernetes.

Endpoints
    GET /         plain-text line for curl, HTML card for a browser
    GET /api      same information as JSON
    GET /healthz  liveness / readiness probe (always cheap, no I/O)
"""

import os
import socket
from datetime import datetime, timezone

from flask import Flask, jsonify, render_template_string, request

app = Flask(__name__)

# Read once at start-up: these values never change for the life of a pod.
STARTED_AT = datetime.now(timezone.utc)
HOSTNAME = socket.gethostname()
POD_NAME = os.getenv("POD_NAME", HOSTNAME)
POD_UID = os.getenv("POD_UID", "n/a")
POD_IP = os.getenv("POD_IP", "n/a")
POD_NAMESPACE = os.getenv("POD_NAMESPACE", "n/a")
NODE_NAME = os.getenv("NODE_NAME", "n/a")

# Settings coming from the ConfigMap (k8s/configmap.yaml).
APP_TITLE = os.getenv("APP_TITLE", "M351 Micro-Cloud")
APP_MESSAGE = os.getenv("APP_MESSAGE", "Hello from Kubernetes!")
APP_VERSION = os.getenv("APP_VERSION", "1.0")


def identity() -> dict:
    """Everything a response needs to tell which copy served it."""
    return {
        "app": APP_TITLE,
        "version": APP_VERSION,
        "message": APP_MESSAGE,
        "pod_name": POD_NAME,
        "pod_uid": POD_UID,
        "pod_ip": POD_IP,
        "namespace": POD_NAMESPACE,
        "node": NODE_NAME,
        "started_at": STARTED_AT.isoformat(timespec="seconds"),
        "served_at": datetime.now(timezone.utc).isoformat(timespec="seconds"),
    }


PAGE = """<!doctype html>
<html lang="en">
<head>
  <meta charset="utf-8">
  <meta name="viewport" content="width=device-width, initial-scale=1">
  <title>{{ i.app }}</title>
  <style>
    body { font-family: system-ui, sans-serif; background: #f4f6f8; margin: 0;
           display: flex; min-height: 100vh; align-items: center; justify-content: center; }
    .card { background: #fff; border-radius: 12px; padding: 2rem 2.5rem;
            box-shadow: 0 4px 16px rgba(0,0,0,.08); min-width: 22rem; }
    h1 { margin: 0 0 .25rem; font-size: 1.4rem; }
    p.msg { color: #555; margin: 0 0 1.5rem; }
    .pod { font-family: ui-monospace, monospace; font-size: 1.25rem;
           background: #e8f0fe; padding: .6rem .8rem; border-radius: 8px; }
    table { margin-top: 1.25rem; border-collapse: collapse; font-size: .9rem; }
    td { padding: .2rem 1rem .2rem 0; } td:first-child { color: #777; }
    small { display: block; margin-top: 1.25rem; color: #999; }
  </style>
</head>
<body>
  <div class="card">
    <h1>{{ i.app }} <span style="color:#999">v{{ i.version }}</span></h1>
    <p class="msg">{{ i.message }}</p>
    <div>Served by pod:</div>
    <div class="pod">{{ i.pod_name }}</div>
    <table>
      <tr><td>Pod IP</td><td>{{ i.pod_ip }}</td></tr>
      <tr><td>Pod UID</td><td>{{ i.pod_uid }}</td></tr>
      <tr><td>Node</td><td>{{ i.node }}</td></tr>
      <tr><td>Namespace</td><td>{{ i.namespace }}</td></tr>
      <tr><td>Pod started</td><td>{{ i.started_at }}</td></tr>
      <tr><td>Served at</td><td>{{ i.served_at }}</td></tr>
    </table>
    <small>Refresh the page: the pod name changes as the Service balances the load.</small>
  </div>
</body>
</html>"""


@app.get("/")
def index():
    info = identity()
    # A browser asks for text/html; curl sends "*/*" and gets one clean line.
    if "text/html" in request.headers.get("Accept", ""):
        return render_template_string(PAGE, i=info)
    line = (
        f"{info['app']} v{info['version']} | served by pod: {info['pod_name']} "
        f"| ip: {info['pod_ip']} | node: {info['node']}\n"
    )
    return line, 200, {"Content-Type": "text/plain; charset=utf-8"}


@app.get("/api")
def api():
    return jsonify(identity())


@app.get("/healthz")
def healthz():
    return "ok\n", 200, {"Content-Type": "text/plain; charset=utf-8"}


if __name__ == "__main__":
    # Local development only; in the container gunicorn serves the app.
    app.run(host="0.0.0.0", port=int(os.getenv("PORT", "5000")))
