import json
import runpy
import subprocess
from pathlib import Path

import flask
import pytest

ROOT = Path(__file__).resolve().parents[1]

ENDPOINTS = [
    ("/daily_average_temperature", "start_year", "end_year", "main.R", "stats.json"),
    ("/compare_years", "start_year_comparison", "end_year_comparison",
     "year_comparison.R", "stats_comparison.json"),
]


@pytest.fixture
def client(monkeypatch, tmp_path):
    # main.py calls app.run() on import, so disable it first
    monkeypatch.setattr(flask.Flask, "run", lambda *a, **k: None)
    app = runpy.run_path(str(ROOT / "main.py"))["app"]
    (tmp_path / "templates").mkdir()
    for name in ("stats.json", "stats_comparison.json"):
        (tmp_path / "templates" / name).write_text(json.dumps({"highest": 1}))
    monkeypatch.chdir(tmp_path)
    return app.test_client()


def fake_r(monkeypatch, returncode=0, stderr=""):
    calls = []

    def run(cmd, **kwargs):
        calls.append(cmd)
        return subprocess.CompletedProcess(cmd, returncode, "", stderr)

    monkeypatch.setattr(subprocess, "run", run)
    return calls


def test_index(client):
    assert client.get("/").status_code == 200


@pytest.mark.parametrize("url,start_key,end_key,script,stats", ENDPOINTS)
@pytest.mark.parametrize("start,end,expected", [
    (1970, 1980, ["1970", "1980"]),
    (1960, 2025, ["1960", "2025"]),
    (1990, 1980, ["1960", "2025"]),
    (1959, 1980, ["1960", "2025"]),
    (1980, 2026, ["1960", "2025"]),
    ("abc", 1980, ["1960", "2025"]),
    (None, None, ["1960", "2025"]),
])
def test_year_validation(client, monkeypatch, url, start_key, end_key,
                         script, stats, start, end, expected):
    calls = fake_r(monkeypatch)
    res = client.post(url, json={start_key: start, end_key: end})
    assert res.status_code == 200
    assert res.get_json()["stats"] == {"highest": 1}
    assert calls == [["Rscript", script, "raw", *expected]]


@pytest.mark.parametrize("url,start_key,end_key,script,stats", ENDPOINTS)
def test_daily_mode(client, monkeypatch, url, start_key, end_key, script, stats):
    calls = fake_r(monkeypatch)
    client.post(url, json={"daily_average": True, start_key: 2000, end_key: 2001})
    assert calls[0][2] == "daily"


@pytest.mark.parametrize("url,start_key,end_key,script,stats", ENDPOINTS)
def test_r_failure_returns_500(client, monkeypatch, url, start_key, end_key,
                               script, stats):
    fake_r(monkeypatch, returncode=1, stderr="boom")
    res = client.post(url, json={})
    assert res.status_code == 500
    assert res.get_json() == {"error": "boom"}
