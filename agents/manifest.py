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
    registered_ids = {
        agent["id"] for agent in agents
        if isinstance(agent, dict) and isinstance(agent.get("id"), str)
    }
    for role_dir in sorted((ROOT_DIR / "agents").iterdir()):
        role_file = role_dir / "README.md"
        if not role_dir.is_dir() or not role_file.is_file() or role_dir.name in registered_ids:
            continue
        if not AGENT_ID_PATTERN.fullmatch(role_dir.name):
            raise ValueError(f"invalid agent directory name: {role_dir.name}")
        role_text = role_file.read_text(encoding="utf-8")
        description = next(
            (line.strip() for line in role_text.splitlines() if line.strip() and not line.startswith("#")),
            f"Use for {role_dir.name} tasks.",
        )
        agents.append({
            "id": role_dir.name,
            "category": "local",
            "displayName": role_dir.name.replace("-", " ").title(),
            "description": description,
            "argumentHint": "Describe the task",
            "tools": None,
            "harness": "vscode-copilot",
            "adapterFile": f".github/agents/{role_dir.name}.agent.md",
            "instructionsFile": f"agents/{role_dir.name}/README.md",
            "requiredSkills": [],
            "requiredAgents": [],
            "aliases": [],
            "legacyPaths": [],
        })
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
            "description",
            "argumentHint",
            "tools",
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
        for field in ("description", "argumentHint"):
            if not isinstance(agent[field], str) or not agent[field].strip():
                raise ValueError(f"missing {field} for {agent_id}")
        if agent["tools"] is not None and (
            not isinstance(agent["tools"], list)
            or any(not isinstance(tool, str) or not tool.strip() for tool in agent["tools"])
        ):
            raise ValueError(f"invalid tools for {agent_id}")

        validate_path(agent["adapterFile"], f"adapterFile for {agent_id}")
        instructions = validate_path(agent["instructionsFile"], f"instructionsFile for {agent_id}")
        if agent["adapterFile"] != f".github/agents/{agent_id}.agent.md":
            raise ValueError(f"adapterFile does not match id for {agent_id}")
        if agent["instructionsFile"] != f"agents/{agent_id}/README.md":
            raise ValueError(f"instructionsFile must be under agents/{agent_id}: {agent['instructionsFile']}")
        if not instructions.is_file():
            raise ValueError(f"missing instructions file for {agent_id}: {agent['instructionsFile']}")

        for field in ("requiredSkills", "requiredAgents", "aliases", "legacyPaths"):
            if not isinstance(agent[field], list):
                raise ValueError(f"{field} for {agent_id} must be an array")

        for skill in agent["requiredSkills"]:
            if (not isinstance(skill, str) or not AGENT_ID_PATTERN.fullmatch(skill)
                    or not (ROOT_DIR / "skills" / skill / "README.md").is_file()):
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
    registered_cursor_agents = {f".cursor/agents/{agent['id']}.md" for agent in agents}
    for adapter in (ROOT_DIR / ".cursor" / "agents").glob("*.md"):
        relative_adapter = adapter.relative_to(ROOT_DIR).as_posix()
        if relative_adapter not in registered_cursor_agents:
            raise ValueError(f"Cursor agent is not registered: {relative_adapter}")


def resolve_agent(agents, identifier):
    for agent in agents:
        if agent["id"] == identifier or identifier in agent["aliases"]:
            return agent
    raise ValueError(f"unknown agent id or alias: {identifier}")


def render_agent(agent, agents):
    by_id = {entry["id"]: entry for entry in agents}
    header = [
        "---",
        f"name: {json.dumps(agent['displayName'])}",
        f"description: {json.dumps(agent['description'])}",
        f"argument-hint: {json.dumps(agent['argumentHint'])}",
    ]
    if agent["tools"] is not None:
        header.append(f"tools: {json.dumps(agent['tools'])}")
    if agent["requiredAgents"]:
        header.append(f"agents: {json.dumps([by_id[item]['displayName'] for item in agent['requiredAgents']])}")
    header.extend(["user-invocable: true", "---"])
    guidance = (ROOT_DIR / agent["instructionsFile"]).read_text(encoding="utf-8").strip()
    sections = ["\n".join(header), guidance]
    for skill in agent["requiredSkills"]:
        skill_dir = ROOT_DIR / "skills" / skill
        skill_files = [skill_dir / "README.md"] + sorted((skill_dir / "references").glob("*.md"))
        for skill_file in skill_files:
            content = skill_file.read_text(encoding="utf-8").strip()
            content = re.sub(r"\[([^\]]+)\]\((?!https?://)[^)]+\)", r"\1", content)
            sections.append(content)
    return "\n\n".join(sections) + "\n"


def render_claude_agent(agent, agents):
    tool_mapping = {
        "read": ("Read",),
        "search": ("Grep", "Glob"),
        "edit": ("Edit", "Write"),
        "execute": ("Bash",),
        "agent": ("Agent",),
    }
    header = [
        "---",
        f"name: {json.dumps(agent['id'])}",
        f"description: {json.dumps(agent['description'])}",
        "user-invocable: false",
    ]
    if agent["tools"] is not None:
        tools = []
        for tool in agent["tools"]:
            if tool not in tool_mapping:
                raise ValueError(f"unsupported Claude tool for {agent['id']}: {tool}")
            for mapped_tool in tool_mapping[tool]:
                if mapped_tool not in tools:
                    tools.append(mapped_tool)
        header.append(f"tools: {json.dumps(tools)}")
    header.append("---")
    guidance = render_agent(agent, agents).split("\n---\n", 1)[1].strip()
    handoff = (
        "When running as a subagent, return questions and approval requests to the "
        "parent agent for the user; do not assume approval. Continue only when "
        "the parent supplies the user's answers or approval."
    )
    if agent["requiredAgents"]:
        handoff += " Invoke required Claude agents by their IDs: " + ", ".join(agent["requiredAgents"]) + "."
    return "\n\n".join(("\n".join(header), handoff, guidance)) + "\n"


def render_codex_agent(agent, agents):
    by_id = {entry["id"]: entry for entry in agents}
    sections = [(ROOT_DIR / agent["instructionsFile"]).read_text(encoding="utf-8").strip()]
    if agent["requiredAgents"]:
        names = ", ".join(agent["requiredAgents"])
        sections.append(f"When delegation is useful, delegate to these required agents: {names}.")
    for skill in agent["requiredSkills"]:
        skill_dir = ROOT_DIR / "skills" / skill
        skill_files = [skill_dir / "README.md"] + sorted((skill_dir / "references").glob("*.md"))
        for skill_file in skill_files:
            content = skill_file.read_text(encoding="utf-8").strip()
            content = re.sub(r"\[([^\]]+)\]\((?!https?://)[^)]+\)", r"\1", content)
            sections.append(content)
    developer_instructions = "\n\n".join(sections)
    return "\n".join((
        f"name = {json.dumps(agent['id'], ensure_ascii=False)}",
        f"description = {json.dumps(agent['description'], ensure_ascii=False)}",
        f"developer_instructions = {json.dumps(developer_instructions, ensure_ascii=False)}",
        "",
    ))


def render_cursor_agent(agent, agents):
    sections = [(ROOT_DIR / agent["instructionsFile"]).read_text(encoding="utf-8").strip()]
    if agent["requiredAgents"]:
        names = ", ".join(agent["requiredAgents"])
        sections.append(f"When delegation is useful, invoke these required subagents by name: {names}.")
    for skill in agent["requiredSkills"]:
        skill_dir = ROOT_DIR / "skills" / skill
        skill_files = [skill_dir / "README.md"] + sorted((skill_dir / "references").glob("*.md"))
        for skill_file in skill_files:
            content = skill_file.read_text(encoding="utf-8").strip()
            content = re.sub(r"\[([^\]]+)\]\((?!https?://)[^)]+\)", r"\1", content)
            sections.append(content)
    header = [
        "---",
        f"name: {json.dumps(agent['id'], ensure_ascii=False)}",
        f"description: {json.dumps(agent['description'], ensure_ascii=False)}",
        "---",
    ]
    return "\n".join(header) + "\n\n" + "\n\n".join(sections) + "\n"


def adapter_path(agent, wrapper):
    if wrapper == "cursor":
        return ROOT_DIR / ".cursor" / "agents" / f"{agent['id']}.md"
    if wrapper == "codex":
        return ROOT_DIR / ".codex" / "agents" / f"{agent['id']}.toml"
    if wrapper == "claude":
        return ROOT_DIR / ".claude" / "agents" / f"{agent['id']}.md"
    return ROOT_DIR / agent["adapterFile"]


def render_for_wrapper(agent, agents, wrapper):
    if wrapper == "cursor":
        return render_cursor_agent(agent, agents)
    if wrapper == "codex":
        return render_codex_agent(agent, agents)
    if wrapper == "claude":
        return render_claude_agent(agent, agents)
    return render_agent(agent, agents)


def check_agents(agents, wrappers=("copilot", "claude", "codex", "cursor")):
    for agent in agents:
        for wrapper in wrappers:
            adapter = adapter_path(agent, wrapper)
            if not adapter.is_file() or adapter.read_text(encoding="utf-8") != render_for_wrapper(agent, agents, wrapper):
                path = adapter.relative_to(ROOT_DIR).as_posix()
                raise ValueError(f"generated agent is missing or stale: {path}; run python3 agents/manifest.py generate")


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
    render_parser = subparsers.add_parser("render", help="render a standalone agent")
    render_parser.add_argument("identifier")
    render_parser.add_argument("--wrapper", choices=("copilot", "claude", "codex", "cursor"), default="copilot")
    generate_parser = subparsers.add_parser("generate", help="generate or check standalone agents")
    generate_parser.add_argument("--check", action="store_true", help="check generated agents without writing")
    generate_parser.add_argument("--wrapper", choices=("all", "copilot", "claude", "codex", "cursor"), default="all")
    args = parser.parse_args()

    try:
        agents = load_manifest()
        validate_manifest(agents)
        if args.command == "validate":
            check_agents(agents)
            print(f"Agent manifest valid ({len(agents)} agents).")
        elif args.command == "list":
            for agent in agents:
                print(agent["id"])
        elif args.command == "render":
            agent = resolve_agent(agents, args.identifier)
            rendered = render_for_wrapper(agent, agents, args.wrapper)
            print(rendered, end="")
        elif args.command == "generate":
            wrappers = ("copilot", "claude", "codex", "cursor") if args.wrapper == "all" else (args.wrapper,)
            if args.check:
                check_agents(agents, wrappers)
                print(f"Generated agents are current ({len(agents)} agents).")
            else:
                for agent in agents:
                    for wrapper in wrappers:
                        adapter = adapter_path(agent, wrapper)
                        adapter.parent.mkdir(parents=True, exist_ok=True)
                        adapter.write_text(render_for_wrapper(agent, agents, wrapper), encoding="utf-8")
                        print(f"Generated {adapter.relative_to(ROOT_DIR).as_posix()}")
        else:
            print(record_fields(resolve_agent(agents, args.identifier)))
    except (OSError, json.JSONDecodeError, ValueError) as error:
        print(f"Agent manifest error: {error}", file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())