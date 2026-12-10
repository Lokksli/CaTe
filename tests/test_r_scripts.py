import json
import os
import shutil
import subprocess
from pathlib import Path

import pytest

ROOT = Path(__file__).resolve().parents[1]

# Skip locally if R is missing, but never skip in CI
pytestmark = pytest.mark.skipif(
    shutil.which("Rscript") is None and not os.getenv("CI"),
    reason="Rscript not installed",
)

HEADER = "date,latitude,longitude,temperature_c\n"


def write_csv(path, rows):
    path.write_text(HEADER + "".join(f"{d},48.5,22.25,{t}\n" for d, t in rows))


@pytest.fixture
def workdir(tmp_path):
    for script in ("main.R", "year_comparison.R"):
        shutil.copy(ROOT / script, tmp_path)
    (tmp_path / "templates").mkdir()
    write_csv(tmp_path / "uzhorod_temperature.csv", [
        ("2000-01-10 08:00:00", -15), ("2000-01-10 14:00:00", -5),
        ("2000-07-10 08:00:00", 20), ("2000-07-10 14:00:00", 30),
    ])
    write_csv(tmp_path / "uzhorod_temperature_2.csv", [
        ("2025-01-10 08:00:00", -2), ("2025-01-10 14:00:00", 2),
        ("2025-07-10 08:00:00", 25), ("2025-07-10 14:00:00", 35),
    ])
    return tmp_path


def run_r(workdir, *args):
    result = subprocess.run(["Rscript", *args], cwd=workdir, capture_output=True,
                            text=True, env={**os.environ, "TZ": "UTC"})
    assert result.returncode == 0, result.stderr


@pytest.mark.parametrize("mode", ["raw", "daily"])
def test_main(workdir, mode):
    run_r(workdir, "main.R", mode, "2000", "2000")
    stats = json.loads((workdir / "templates/stats.json").read_text())
    assert (stats["highest"], stats["lowest"]) == (30, -15)
    assert (stats["hottest_month"], stats["coldest_month"]) == (25, -10)
    assert (workdir / "templates/temperature.html").exists()


@pytest.mark.parametrize("mode", ["raw", "daily"])
def test_year_comparison(workdir, mode):
    run_r(workdir, "year_comparison.R", mode, "2000", "2025")
    stats = json.loads((workdir / "templates/stats_comparison.json").read_text())
    assert (stats["highest"], stats["lowest"]) == (35, -15)
    assert stats["hottest_month_date"] == "2025-07-01"
    assert stats["coldest_month_date"] == "2000-01-01"
    for name in ("start_year_comp", "end_year_comp", "overlay_comp"):
        assert (workdir / f"templates/{name}.html").exists()
