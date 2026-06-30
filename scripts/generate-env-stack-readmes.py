#!/usr/bin/env python3
"""Generate Terragrunt env stack README sections from HCL and wrapper outputs."""

from __future__ import annotations

import argparse
import re
import sys
from dataclasses import dataclass, field
from pathlib import Path

import yaml

REPO_ROOT = Path(__file__).resolve().parent.parent
METADATA_PATH = REPO_ROOT / "scripts" / "env-stack-metadata.yaml"
BEGIN_MARKER = "<!-- BEGIN_STACK_DOCS -->"
END_MARKER = "<!-- END_STACK_DOCS -->"
INDEX_BEGIN = "<!-- BEGIN_ENV_STACK_INDEX -->"
INDEX_END = "<!-- END_ENV_STACK_INDEX -->"
GUIDE_LINK = "../../../docs/guides/aws-architecture-implementation-guide.md"

RE_DEPENDENCY = re.compile(
    r'dependency\s+"([^"]+)"\s*\{.*?config_path\s*=\s*"([^"]+)"',
    re.DOTALL,
)
RE_WRAPPER = re.compile(
    r'source\s*=\s*"\$\{include\.root\.locals\.module_source_prefix\}/([^"$]+)',
)
RE_OUTPUT_USE = re.compile(r"dependency\.([^.]+)\.outputs\.([^\s\]\)]+)")
RE_OUTPUT_BLOCK = re.compile(
    r'output\s+"([^"]+)"\s*\{.*?description\s*=\s*"((?:\\.|[^"\\])*)"',
    re.DOTALL,
)


@dataclass
class Stack:
    env: str
    name: str
    directory: Path
    terragrunt_path: Path
    wrapper: str
    dependencies: dict[str, str] = field(default_factory=dict)
    consumed_outputs: dict[str, set[str]] = field(default_factory=dict)


def load_metadata() -> dict:
    with METADATA_PATH.open(encoding="utf-8") as handle:
        return yaml.safe_load(handle)


def normalize_dependency_path(config_path: str, stack_dir: Path) -> str:
    if config_path.startswith("../"):
        resolved = (stack_dir / config_path).resolve()
        try:
            rel = resolved.relative_to((REPO_ROOT / "envs").resolve())
            return str(rel).replace("\\", "/")
        except ValueError:
            return config_path.strip("./")
    return config_path.strip("./")


def stack_name_from_dep_path(dep_path: str) -> str:
    return dep_path.split("/")[-1]


def parse_terragrunt(stack: Stack) -> None:
    content = stack.terragrunt_path.read_text(encoding="utf-8")

    wrapper_match = RE_WRAPPER.search(content)
    if wrapper_match:
        stack.wrapper = wrapper_match.group(1)

    for dep_name, config_path in RE_DEPENDENCY.findall(content):
        stack.dependencies[dep_name] = normalize_dependency_path(
            config_path, stack.directory
        )

    for dep_name, output_name in RE_OUTPUT_USE.findall(content):
        stack.consumed_outputs.setdefault(dep_name, set()).add(output_name)


def parse_wrapper_outputs(wrapper_name: str) -> list[tuple[str, str]]:
    outputs_path = REPO_ROOT / "wrappers" / wrapper_name / "outputs.tf"
    if not outputs_path.exists():
        return []

    content = outputs_path.read_text(encoding="utf-8")
    rows: list[tuple[str, str]] = []
    for name, description in RE_OUTPUT_BLOCK.findall(content):
        rows.append((name, description.replace('\\"', '"')))
    return sorted(rows, key=lambda item: item[0])


def discover_stacks(env: str) -> list[Stack]:
    env_dir = REPO_ROOT / "envs" / env
    stacks: list[Stack] = []

    for terragrunt_path in sorted(env_dir.glob("*/terragrunt.hcl")):
        stack_name = terragrunt_path.parent.name
        stack = Stack(
            env=env,
            name=stack_name,
            directory=terragrunt_path.parent,
            terragrunt_path=terragrunt_path,
            wrapper=stack_name,
        )
        parse_terragrunt(stack)
        stacks.append(stack)

    return stacks


def build_downstream(stacks: list[Stack]) -> dict[str, set[str]]:
    downstream: dict[str, set[str]] = {stack.name: set() for stack in stacks}

    for stack in stacks:
        for dep_path in stack.dependencies.values():
            dep_stack = stack_name_from_dep_path(dep_path)
            if dep_stack in downstream:
                downstream[dep_stack].add(stack.name)

    return downstream


def format_depends_on(stack: Stack, metadata: dict) -> str:
    stack_meta = metadata.get("stacks", {}).get(stack.name, {})
    if stack_meta.get("depends_on_none"):
        return f"None — {stack_meta['depends_on_none']}."

    if not stack.dependencies:
        return "None."

    lines: list[str] = []
    for dep_name, dep_path in sorted(stack.dependencies.items(), key=lambda item: item[1]):
        outputs = stack.consumed_outputs.get(dep_name, set())
        if outputs:
            output_list = ", ".join(f"`{item}`" for item in sorted(outputs))
            lines.append(f"- `{dep_path}` — {output_list}")
        else:
            lines.append(f"- `{dep_path}`")
    return "\n".join(lines)


def format_downstream(stack_name: str, downstream: dict[str, set[str]]) -> str:
    consumers = sorted(downstream.get(stack_name, set()))
    if not consumers:
        return "None within this environment."
    return ", ".join(f"`{name}`" for name in consumers) + "."


def format_outputs_table(wrapper_name: str) -> str:
    rows = parse_wrapper_outputs(wrapper_name)
    if not rows:
        return "_No wrapper outputs found._"

    lines = [
        "| Output | Description |",
        "| --- | --- |",
    ]
    for name, description in rows:
        lines.append(f"| `{name}` | {description} |")
    return "\n".join(lines)


def generate_stack_section(
    stack: Stack,
    metadata: dict,
    downstream: dict[str, set[str]],
) -> str:
    rel_path = stack.directory.relative_to(REPO_ROOT).as_posix()

    parts = [
        "## Depends on",
        "",
        format_depends_on(stack, metadata),
        "",
        "## Downstream",
        "",
        format_downstream(stack.name, downstream),
        "",
        "## Outputs",
        "",
        format_outputs_table(stack.wrapper),
        "",
        "## Apply",
        "",
        "```bash",
        f"cd {rel_path}",
        "terragrunt plan",
        "terragrunt apply",
        "```",
        "",
        "## Live values",
        "",
        "```bash",
        "terragrunt output",
        "```",
        "",
        f"Do not commit output snapshots. See [{GUIDE_LINK.split('/')[-1]}]({GUIDE_LINK}).",
    ]
    return "\n".join(parts)


def build_header(stack: Stack, metadata: dict) -> str:
    stack_meta = metadata.get("stacks", {}).get(stack.name, {})
    summary = stack_meta.get("summary", "Terragrunt stack.")
    notes = stack_meta.get("notes", "").strip()

    lines = [f"# {stack.name} ({stack.env})", "", summary, ""]
    if notes:
        lines.extend([notes, ""])
    return "\n".join(lines)


def render_stack_readme(
    stack: Stack,
    metadata: dict,
    downstream: dict[str, set[str]],
) -> str:
    header = build_header(stack, metadata)
    generated = generate_stack_section(stack, metadata, downstream)
    return f"{header.rstrip()}\n\n{BEGIN_MARKER}\n{generated}\n{END_MARKER}\n"


def update_stack_readme(
    stack: Stack,
    metadata: dict,
    downstream: dict[str, set[str]],
    check: bool,
) -> bool:
    readme_path = stack.directory / "README.md"
    new_content = render_stack_readme(stack, metadata, downstream)

    if readme_path.exists() and readme_path.read_text(encoding="utf-8") == new_content:
        return False

    if check:
        return True

    readme_path.write_text(new_content, encoding="utf-8")
    return True


def generate_env_index(env: str, stacks: list[Stack], check: bool) -> bool:
    readme_path = REPO_ROOT / "envs" / env / "README.md"
    if not readme_path.exists():
        return False

    table_lines = [
        "| Stack | README |",
        "| --- | --- |",
    ]
    for stack in stacks:
        table_lines.append(
            f"| `{stack.name}` | [{stack.name}/README.md]({stack.name}/README.md) |"
        )
    generated_table = "\n".join(table_lines)

    content = readme_path.read_text(encoding="utf-8")
    block = f"{INDEX_BEGIN}\n{generated_table}\n{INDEX_END}"

    if INDEX_BEGIN in content and INDEX_END in content:
        new_content = re.sub(
            rf"{re.escape(INDEX_BEGIN)}.*?{re.escape(INDEX_END)}",
            block,
            content,
            count=1,
            flags=re.DOTALL,
        )
    else:
        marker = "## Stacks\n\n"
        if marker in content:
            new_content = content.replace(
                marker,
                marker + block + "\n\n",
                1,
            )
        else:
            new_content = content.rstrip() + "\n\n## Stacks\n\n" + block + "\n"

    if content == new_content:
        return False

    if check:
        return True

    readme_path.write_text(new_content, encoding="utf-8")
    return True


def generate_env(env: str, check: bool) -> list[str]:
    metadata_root = load_metadata()
    env_metadata = metadata_root["environments"].get(env)
    if not env_metadata:
        raise SystemExit(f"Unknown environment in metadata: {env}")

    stacks = discover_stacks(env)
    downstream = build_downstream(stacks)
    changed: list[str] = []

    for stack in stacks:
        if update_stack_readme(stack, env_metadata, downstream, check):
            changed.append(stack.directory.relative_to(REPO_ROOT).as_posix())

    if generate_env_index(env, stacks, check):
        changed.append(f"envs/{env}/README.md")

    return changed


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        "--env",
        default="staging",
        help="Environment directory under envs/ (default: staging)",
    )
    parser.add_argument(
        "--check",
        action="store_true",
        help="Exit 1 if generated README content would change",
    )
    args = parser.parse_args()

    changed = generate_env(args.env, args.check)

    if args.check:
        if changed:
            print(
                "Env stack README docs are out of date. Run:\n"
                f"  python3 scripts/generate-env-stack-readmes.py --env {args.env}",
                file=sys.stderr,
            )
            for path in changed:
                print(f"  - {path}", file=sys.stderr)
            return 1
        return 0

    if changed:
        print("Updated:")
        for path in changed:
            print(f"  - {path}")
    else:
        print("All env stack README docs are up to date.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
