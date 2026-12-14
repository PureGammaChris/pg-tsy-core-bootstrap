import tomllib
from pathlib import Path

import pg_tsy


def test_version_matches_package_metadata() -> None:
    project_file = Path(__file__).resolve().parents[1] / "pyproject.toml"
    with project_file.open("rb") as source:
        project = tomllib.load(source)["project"]
    assert pg_tsy.__version__ == project["version"]
