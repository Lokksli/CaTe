import csv
import runpy
import sys
import types
from datetime import datetime
from pathlib import Path

import numpy as np
import pytest

ROOT = Path(__file__).resolve().parents[1]


class Message:
    validDate = datetime(2025, 1, 1, 2)

    def __init__(self, name, value):
        self.name = name
        self.values = np.array([[0.0, 0.0], [value, 0.0]])

    def latlons(self):
        lats = np.array([[49.0, 49.0], [48.5, 48.5]])
        lons = np.array([[22.25, 22.5], [22.25, 22.5]])
        return lats, lons


class Grib(list):
    def close(self):
        pass


def test_extracts_nearest_point_and_converts_units(monkeypatch, tmp_path):
    messages = Grib([Message("2 metre temperature", 283.15),
                     Message("Total precipitation", 0.002),
                     Message("Something else", 5.0)])
    monkeypatch.setitem(sys.modules, "pygrib",
                        types.SimpleNamespace(open=lambda _: messages))
    monkeypatch.chdir(tmp_path)
    runpy.run_path(str(ROOT / "calculator.py"))

    for filename, expected in [("uzhorod_temperature_2.csv", 10.0),
                               ("uzhorod_prec_2.csv", 2.0)]:
        with open(filename, newline="") as f:
            rows = list(csv.reader(f))
        assert len(rows) == 2
        assert rows[1][:3] == ["2025-01-01 02:00:00", "48.5", "22.25"]
        assert float(rows[1][3]) == pytest.approx(expected)
