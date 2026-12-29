"""Unit tests for the Flask app (run with `make test`, no cluster needed)."""

import importlib
import sys
from pathlib import Path

import pytest

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "app"))


@pytest.fixture()
def client(monkeypatch):
    # Simulate what the Downward API and the ConfigMap inject in a pod.
    monkeypatch.setenv("POD_NAME", "m351-web-abc123-xyz12")
    monkeypatch.setenv("POD_IP", "10.244.0.7")
    monkeypatch.setenv("NODE_NAME", "minikube")
    monkeypatch.setenv("APP_TITLE", "Test Cloud")
    import app as app_module
    importlib.reload(app_module)  # re-read the environment variables
    return app_module.app.test_client()


def test_curl_gets_one_plain_line_with_pod_name(client):
    r = client.get("/", headers={"Accept": "*/*"})
    assert r.status_code == 200
    assert r.mimetype == "text/plain"
    body = r.get_data(as_text=True)
    assert "served by pod: m351-web-abc123-xyz12" in body
    assert body.count("\n") == 1


def test_browser_gets_html_with_pod_name(client):
    r = client.get("/", headers={"Accept": "text/html,application/xhtml+xml"})
    assert r.status_code == 200
    assert r.mimetype == "text/html"
    assert "m351-web-abc123-xyz12" in r.get_data(as_text=True)


def test_api_returns_identity(client):
    data = client.get("/api").get_json()
    assert data["pod_name"] == "m351-web-abc123-xyz12"
    assert data["pod_ip"] == "10.244.0.7"
    assert data["node"] == "minikube"
    assert data["app"] == "Test Cloud"


def test_healthz(client):
    r = client.get("/healthz")
    assert r.status_code == 200
    assert r.get_data(as_text=True) == "ok\n"
