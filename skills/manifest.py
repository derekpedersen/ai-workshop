#!/usr/bin/env python3

import argparse
import hashlib
import json
import re
import shutil
import sys
from pathlib import Path
from pathlib import PurePosixPath


ROOT_DIR = Path(__file__).resolve().parent
MANIFEST_PATH = ROOT_DIR / "manifest.json"
OWNERSHIP_FILE = ".ai-workshop-owned.json"
RESOURCE_DIRS = ("references", "scripts", "assets")
ID_PATTERN = re.compile(r"^[a-z0-9]+(?:-[a-z0-9]+)*$")


def load_manifest():
    manifest = json.loads(MANIFEST_PATH.read_text(encoding="utf-8"))
    if manifest.get("schemaVersion") != 1 or not isinstance(manifest.get("skills"), list):
        raise ValueError("invalid skill manifest schema")

    seen = set()
    for skill in manifest["skills"]:
        skill_id = skill.get("id")
        if not isinstance(skill_id, str) or not ID_PATTERN.fullmatch(skill_id):
            raise ValueError(f"invalid skill id: {skill_id!r}")
        if skill_id in seen:
            raise ValueError(f"duplicate skill id: {skill_id}")
        seen.add(skill_id)
        if skill.get("name") != skill_id:
            raise ValueError(f"skill name must match id: {skill_id}")
        description = skill.get("description")
        if not isinstance(description, str) or not description.strip():
            raise ValueError(f"missing skill description: {skill_id}")
        source = ROOT_DIR / skill_id / "README.md"
        if not source.is_file() or (ROOT_DIR / skill_id / "install.sh").exists():
            raise ValueError(f"invalid local skill source: {skill_id}")

    return manifest["skills"]


def skill_by_id(skill_id):
    for skill in load_manifest():
        if skill["id"] == skill_id:
            return skill
    raise ValueError(f"unknown local skill: {skill_id}")


def skill_files(skill):
    source_dir = ROOT_DIR / skill["id"]
    body = (source_dir / "README.md").read_text(encoding="utf-8").strip()
    frontmatter = "---\nname: {}\ndescription: {}\n---\n\n".format(
        json.dumps(skill["name"], ensure_ascii=True),
        json.dumps(skill["description"], ensure_ascii=True),
    )
    files = {"SKILL.md": (frontmatter + body + "\n").encode("utf-8")}

    for resource_dir in RESOURCE_DIRS:
        source = source_dir / resource_dir
        if not source.is_dir():
            continue
        for path in sorted(source.rglob("*")):
            if path.is_file():
                relative_path = path.relative_to(source_dir).as_posix()
                files[relative_path] = path.read_bytes()

    return files


def validate():
    skills = load_manifest()
    manifest_ids = {skill["id"] for skill in skills}
    source_ids = {
        path.name
        for path in ROOT_DIR.iterdir()
        if path.is_dir() and (path / "README.md").is_file() and not (path / "install.sh").exists()
    }
    if manifest_ids != source_ids:
        missing = sorted(source_ids - manifest_ids)
        stale = sorted(manifest_ids - source_ids)
        raise ValueError(f"skill manifest drift; missing={missing}, stale={stale}")
    print(f"Skill manifest valid ({len(skills)} skills).")


def render(skill_id, destination):
    skill = skill_by_id(skill_id)
    target = destination / skill_id
    if target.exists():
        raise FileExistsError(f"Codex skill target already exists: {target}")

    files = skill_files(skill)
    target.mkdir(parents=True)
    try:
        for relative_path, content in files.items():
            output = target / relative_path
            output.parent.mkdir(parents=True, exist_ok=True)
            output.write_bytes(content)
        ownership = {
            "schemaVersion": 1,
            "files": {
                relative_path: hashlib.sha256(content).hexdigest()
                for relative_path, content in files.items()
            },
        }
        (target / OWNERSHIP_FILE).write_text(
            json.dumps(ownership, indent=2) + "\n", encoding="utf-8"
        )
    except Exception:
        shutil.rmtree(target, ignore_errors=True)
        raise
    print(f"Installed Codex skill: {skill_id} -> {target}")


def remove(skill_id, destination):
    target = destination / skill_id
    ownership_path = target / OWNERSHIP_FILE
    if not target.is_dir() or not ownership_path.is_file():
        raise ValueError(f"Codex skill is not workshop-managed: {target}")

    ownership = json.loads(ownership_path.read_text(encoding="utf-8"))
    if ownership.get("schemaVersion") != 1 or not isinstance(ownership.get("files"), dict):
        raise ValueError(f"invalid Codex skill ownership marker: {ownership_path}")

    expected = ownership["files"]
    actual_paths = {
        path.relative_to(target).as_posix()
        for path in target.rglob("*")
        if path.is_file() and path.name != OWNERSHIP_FILE
    }
    if actual_paths != set(expected):
        raise ValueError(f"Codex skill has modified or unmanaged files; preserving {target}")
    expected_directories = set()
    for relative_path in expected:
        parent = PurePosixPath(relative_path).parent
        while parent != PurePosixPath("."):
            expected_directories.add(parent.as_posix())
            parent = parent.parent
    actual_directories = {
        path.relative_to(target).as_posix()
        for path in target.rglob("*")
        if path.is_dir()
    }
    if actual_directories != expected_directories:
        raise ValueError(f"Codex skill has modified or unmanaged directories; preserving {target}")
    for relative_path, expected_hash in expected.items():
        path = target / relative_path
        if not path.is_file() or hashlib.sha256(path.read_bytes()).hexdigest() != expected_hash:
            raise ValueError(f"Codex skill file was modified; preserving {target}")

    shutil.rmtree(target)
    print(f"Removed Codex skill: {target}")


def main():
    parser = argparse.ArgumentParser()
    subparsers = parser.add_subparsers(dest="command", required=True)
    subparsers.add_parser("validate")
    render_parser = subparsers.add_parser("render")
    render_parser.add_argument("skill_id")
    render_parser.add_argument("destination", type=Path)
    remove_parser = subparsers.add_parser("remove")
    remove_parser.add_argument("skill_id")
    remove_parser.add_argument("destination", type=Path)
    args = parser.parse_args()

    try:
        if args.command == "validate":
            validate()
        elif args.command == "render":
            render(args.skill_id, args.destination)
        else:
            remove(args.skill_id, args.destination)
    except (OSError, ValueError, json.JSONDecodeError) as error:
        print(error, file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    raise SystemExit(main())