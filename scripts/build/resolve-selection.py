#!/usr/bin/env python3
# Note: This code is purely AI-generated.
"""Resolve software-selection.json into live-build package/repo lists."""
from __future__ import annotations

import argparse
import json
import re
import sys
from pathlib import Path

PKG_RE = re.compile(r"^[a-z0-9][a-z0-9+.-]+$")


def load_json(path: Path) -> dict:
    try:
        data = json.loads(path.read_text(encoding="utf-8"))
    except (OSError, json.JSONDecodeError) as exc:
        raise SystemExit(f"cannot read {path}: {exc}") from exc
    if not isinstance(data, dict):
        raise SystemExit(f"{path}: expected JSON object")
    return data


def build_index(catalog: dict) -> dict:
    index = {}
    for group in catalog.get("groups", []):
        for cat in group.get("categories", []):
            for opt in cat.get("options", []):
                oid = opt.get("id")
                if not oid or oid in index:
                    raise SystemExit(f"catalog invalid/duplicate option id: {oid!r}")
                index[oid] = {"category": cat.get("id"), "option": opt}
    return index


def resolve(catalog: dict, selection: dict) -> tuple[list[str], list[str]]:
    index = build_index(catalog)
    selected = selection.get("selected_options")
    if not isinstance(selected, list) or not all(isinstance(x, str) for x in selected):
        raise SystemExit("selection: selected_options must be a list of option ids")
    unknown = [x for x in selected if x not in index]
    if unknown:
        raise SystemExit("selection: unknown options: " + ", ".join(sorted(unknown)))
    packages: list[str] = []
    repos: list[str] = []
    for oid in selected:
        opt = index[oid]["option"]
        for pkg in opt.get("packages", []):
            if not isinstance(pkg, str) or not PKG_RE.match(pkg):
                raise SystemExit(f"option {oid}: invalid package {pkg!r}")
            if pkg not in packages:
                packages.append(pkg)
        for repo in opt.get("repos", []):
            if not isinstance(repo, str) or repo not in repos:
                repos.append(repo)
    return packages, repos


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("--catalog", required=True)
    ap.add_argument("--selection", required=True)
    ap.add_argument("--output-packages", required=True)
    ap.add_argument("--output-repos", required=True)
    args = ap.parse_args()
    catalog = load_json(Path(args.catalog))
    selection = load_json(Path(args.selection))
    if selection.get("version") != 1 or catalog.get("version") != 1:
        raise SystemExit("catalog/selection version must be 1")
    packages, repos = resolve(catalog, selection)
    out_pkg = Path(args.output_packages)
    out_pkg.parent.mkdir(parents=True, exist_ok=True)
    out_pkg.write_text(
        "# Note: This code is purely AI-generated.\n"
        "# Generated from software-selection.json; do not hand-edit in work dir.\n"
        + "".join(p + "\n" for p in packages),
        encoding="utf-8",
    )
    out_repo = Path(args.output_repos)
    out_repo.parent.mkdir(parents=True, exist_ok=True)
    out_repo.write_text(
        "# Note: This code is purely AI-generated.\n"
        + "".join(r + "\n" for r in repos),
        encoding="utf-8",
    )
    print(f"selection resolved: {len(packages)} packages, {len(repos)} repos: {', '.join(repos) or 'none'}")


if __name__ == "__main__":
    try:
        main()
    except KeyboardInterrupt:
        sys.exit(130)
