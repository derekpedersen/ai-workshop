#!/usr/bin/env python3
"""Validate and query the local agent registry."""

import argparse
import json
import re
import sys
from pathlib import Path


ROOT_DIR = Path(__file__).resolve().parent.parent
MANIFEST_PATH = ROOT_DIR / "agents" / "manifest.json"
AGENT_ID_PATTERN = re.compile(r"^[a-z0-9]+(?:-[a-z0-9]+)*$")


def load_manifest():
    with MANIFEST_PATH.open(encoding="utf-8") as manifest_file:
        data = json.load(manifest_file)
    if not isinstance(data, dict) or data.get("schemaVersion") != 1:
        raise ValueError("manifest must be an object with schemaVersion 1")
    agents = data.get("agents")
    if not isinstance(agents, list) or not agents:
        raise ValueError("manifest must contain a non-empty agents array")
    return agents


def validate_path(value, description):
    if not isinstance(value, str) or not value or "\t" in value or "\n" in value:
        raise ValueError(f"{description} must be a non-empty path string")
    path = Path(value)
    if path.is_absolute() or ".." in path.parts:
        raise ValueError(f"{description} must be a repository-relative path")
    return ROOT_DIR / path


def validate_manifest(agents):
    ids = set()
    aliases = set()
    by_id = {}

    for agent in agents:
        if not isinstance(agent, dict):
            raise ValueError("each agents entry must be an object")

        required_fields = (
            "id",
            "category",
            "displayName",
            "harness",
            "adapterFile",
            "instructionsFile",
            "requiredSkills",
            "requiredAgents",
            "aliases",
            "legacyPaths",
        )
        missing = [field for field in required_fields if field not in agent]
        if missing:
            raise ValueError(f"agent entry missing fields: {', '.join(missing)}")

        agent_id = agent["id"]
        if not isinstance(agent_id, str) or not AGENT_ID_PATTERN.fullmatch(agent_id):
            raise ValueError(f"invalid agent id: {agent_id!r}")
        if agent_id.startswith("local-"):
            raise ValueError(f"agent id should not have a local- prefix: {agent_id}")
        if agent_id in ids:
            raise ValueError(f"duplicate agent id: {agent_id}")
        ids.add(agent_id)
        by_id[agent_id] = agent

        if agent["category"] != "local":
            raise ValueError(f"unsupported agent category for {agent_id}: {agent['category']}")
        if agent["harness"] != "vscode-copilot":
            raise ValueError(f"unsupported agent harness for {agent_id}: {agent['harness']}")
        if not isinstance(agent["displayName"], str) or not agent["displayName"].strip():
            raise ValueError(f"missing displayName for {agent_id}")

        adapter = validate_path(agent["adapterFile"], f"adapterFile for {agent_id}")
        instructions = validate_path(agent["instructionsFile"], f"instructionsFile for {agent_id}")
        if agent["adapterFile"] != f".github/agents/{agent_id}.agent.md":
            raise ValueError(f"adapterFile does not match id for {agent_id}")
        if agent["instructionsFile"] != f"agents/local/{agent_id}/README.md":
            raise ValueError(f"instructionsFile must be under agents/local/{agent_id}: {agent['instructionsFile']}")
        if not adapter.is_file():
            raise ValueError(f"missing adapter file for {agent_id}: {agent['adapterFile']}")
        if not instructions.is_file():
            raise ValueError(f"missing instructions file for {agent_id}: {agent['instructionsFile']}")
        adapter_text = adapter.read_text(encoding="utf-8")
        if f"name: {agent['displayName']}" not in adapter_text:
            raise ValueError(f"adapter display name does not match manifest for {agent_id}")
        if agent["instructionsFile"] not in adapter_text:
            raise ValueError(f"adapter does not load canonical instructions for {agent_id}")

        for field in ("requiredSkills", "requiredAgents", "aliases", "legacyPaths"):
            if not isinstance(agent[field], list):
                raise ValueError(f"{field} for {agent_id} must be an array")

        for skill in agent["requiredSkills"]:
            if not isinstance(skill, str) or not (ROOT_DIR / "skills" / skill).is_dir():
                raise ValueError(f"missing required skill for {agent_id}: {skill!r}")

        for alias in agent["aliases"]:
            if not isinstance(alias, str) or not AGENT_ID_PATTERN.fullmatch(alias):
                raise ValueError(f"invalid alias for {agent_id}: {alias!r}")
            if alias in ids or alias in aliases:
                raise ValueError(f"duplicate agent ID or alias: {alias}")
            aliases.add(alias)

        for legacy_path in agent["legacyPaths"]:
            validate_path(legacy_path, f"legacyPaths entry for {agent_id}")

    for agent in agents:
        for alias in agent["aliases"]:
            if alias in by_id:
                raise ValueError(f"agent alias collides with canonical ID: {alias}")
        for dependency in agent["requiredAgents"]:
            if not isinstance(dependency, str) or dependency not in by_id:
                raise ValueError(f"unknown required agent for {agent['id']}: {dependency!r}")

    visiting = set()
    visited = set()

    def visit(agent_id, chain):
        if agent_id in visiting:
            raise ValueError(f"agent dependency cycle: {' -> '.join(chain + [agent_id])}")
        if agent_id in visited:
            return
        visiting.add(agent_id)
        for dependency in by_id[agent_id]["requiredAgents"]:
            visit(dependency, chain + [agent_id])
        visiting.remove(agent_id)
        visited.add(agent_id)

    for agent_id in by_id:
        visit(agent_id, [])

    registered_adapters = {agent["adapterFile"] for agent in agents}
    for adapter in (ROOT_DIR / ".github" / "agents").glob("*.agent.md"):
        relative_adapter = adapter.relative_to(ROOT_DIR).as_posix()
        if relative_adapter not in registered_adapters:
            raise ValueError(f"adapter is not registered: {relative_adapter}")


def resolve_agent(agents, identifier):
    for agent in agents:
        if agent["id"] == identifier or identifier in agent["aliases"]:
            return agent
    raise ValueError(f"unknown agent id or alias: {identifier}")


def record_fields(agent):
    def joined(field):
        return ",".join(agent[field]) if agent[field] else "-"

    fields = (
        agent["id"],
        agent["displayName"],
        agent["harness"],
        agent["adapterFile"],
        agent["instructionsFile"],
        joined("requiredSkills"),
        joined("requiredAgents"),
        joined("aliases"),
        joined("legacyPaths"),
    )
    if any("\t" in field or "\n" in field for field in fields):
        raise ValueError("manifest fields may not contain tabs or newlines")
    return "\t".join(fields)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    subparsers = parser.add_subparsers(dest="command", required=True)
    subparsers.add_parser("validate", help="validate manifest schema and references")
    subparsers.add_parser("list", help="list canonical agent IDs")
    get_parser = subparsers.add_parser("get", help="print an agent record by ID or alias")
    get_parser.add_argument("identifier")
    args = parser.parse_args()

    try:
        agents = load_manifest()
        validate_manifest(agents)
        if args.command == "validate":
            print(f"Agent manifest valid ({len(agents)} agents).")
        elif args.command == "list":
            for agent in agents:
                print(agent["id"])
        else:
            print(record_fields(resolve_agent(agents, args.identifier)))
    except (OSError, json.JSONDecodeError, ValueError) as error:
        print(f"Agent manifest error: {error}", file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())