#!/usr/bin/env python3
"""Repository hygiene for the espec toolkit.

Fails when a relative Markdown link does not resolve (links inside fenced code blocks are
format examples and are skipped), when a forbidden reference appears, when an em dash
is used, or when a template prompt file and its command wrapper in template/.claude/commands
do not come in pairs.

It also guards the prompts, which no test can run: every copy of a rule that product tools carry
(the product boundary, the readiness check, the bug readiness check) still holds the terms of the
rule in template/espec/AGENTS.md, every section of AGENTS.md that a prompt points to exists, every
/espec command named anywhere is a prompt file, each prompt has its front matter, input, guardrails
and consecutive steps, and each wrapper shows the same input hint as its prompt. The instructions
of a Microsoft 365 Copilot agent must also fit the field they are pasted into. These are static
checks: they catch drift, not what an assistant does with a prompt.

Run from anywhere: python3 scripts/ci/check-docs.py
"""
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
FORBIDDEN = [r"openspec", r"\bopsx\b"]
SKIP_DIRS = {".git", "node_modules"}
SKIP_TOP = {".claude"}  # the repository's own .claude holds local tool state such as worktrees
FENCE = re.compile(r"```.*?```", re.S)
LINK = re.compile(r"\[[^\]]*\]\(([^)\s]+)\)")


def text_files():
    for path in sorted(ROOT.rglob("*")):
        rel = path.relative_to(ROOT)
        if not path.is_file() or SKIP_DIRS & set(rel.parts) or rel.parts[0] in SKIP_TOP:
            continue
        if path == Path(__file__).resolve():
            continue
        try:
            yield path, path.read_text(encoding="utf-8")
        except UnicodeDecodeError:
            continue


def command_pairs():
    """Every template prompt file has a command wrapper that runs it, and the other way round."""
    prompts = {p.name[: -len(".prompt.md")] for p in (ROOT / "template/.github/prompts").glob("espec-*.prompt.md")}
    commands = ROOT / "template/.claude/commands"
    wrappers = {p.stem for p in commands.glob("espec-*.md")}
    problems = [f"template/.claude/commands/{n}.md: missing wrapper for its prompt file" for n in sorted(prompts - wrappers)]
    problems += [f"template/.claude/commands/{n}.md: no prompt file to run" for n in sorted(wrappers - prompts)]
    for n in sorted(prompts & wrappers):
        text = (commands / f"{n}.md").read_text(encoding="utf-8")
        if f".github/prompts/{n}.prompt.md" not in text or "disable-model-invocation: true" not in text:
            problems.append(f"template/.claude/commands/{n}.md: must run .github/prompts/{n}.prompt.md "
                            "and set disable-model-invocation: true")
    return problems


AGENTS = "template/espec/AGENTS.md"
PRODUCT_COPIES = [
    "product-ai/rovo/feature-definition-agent.md",
    "product-ai/m365-copilot/feature-definition-agent.md",
    "product-ai/prompts/feature-definition.prompt.md",
    "product-ai/prompts/review-feature-definition.prompt.md",
]
# Each rule: the terms every copy must hold, and the files that carry a copy.
RULE_COPIES = {
    "the product boundary": (
        ["APIs", "endpoints", "databases", "tables", "schemas", "queues", "caches", "cron jobs",
         "microservices", "libraries", "frameworks", "programming languages", "cloud services",
         "infrastructure", "architecture", "design patterns", "component names", "CSS",
         "file formats chosen for internal reasons", "performance mechanisms",
         '"implement"', '"build it with"', '"store it in"', '"call the"', '"use the"'],
        [AGENTS] + PRODUCT_COPIES,
    ),
    "the readiness check": (
        ["the cost of doing nothing", "explicit list", 'marked "not needed"', "every question has an owner",
         "validated prototype", "not required with a reason", "what it is shared with"],
        [AGENTS, "template/.github/prompts/espec-feature-definition.prompt.md"] + PRODUCT_COPIES,
    ),
    "the bug readiness check": (
        ["who is affected, how often and what it costs", "expected versus actual behaviour",
         "start from a known state", "fails today and passes once"],
        [AGENTS] + PRODUCT_COPIES,
    ),
}


def flat(text):
    """Text with every run of whitespace as one space, so a term can span a line break."""
    return re.sub(r"\s+", " ", text)


def rule_copies():
    """Every copy of a rule that lives outside AGENTS.md still holds the terms of the rule."""
    problems = []
    for rule, (terms, files) in RULE_COPIES.items():
        for name in files:
            text = flat((ROOT / name).read_text(encoding="utf-8"))
            for term in terms:
                if term not in text:
                    problems.append(f"{name}: the copy of {rule} lacks '{term}' (keep it in step with {AGENTS})")
    return problems


M365_LIMIT = 8000  # characters the Instructions field of Microsoft 365 Copilot agent builder takes
INSTRUCTIONS = re.compile(r"^```text\n(.*?)^```", re.S | re.M)


def instruction_limits():
    """Every instructions block of a Microsoft 365 Copilot agent fits the field it is pasted into."""
    problems = []
    for path in sorted((ROOT / "product-ai/m365-copilot").glob("*.md")):
        rel = path.relative_to(ROOT)
        blocks = INSTRUCTIONS.findall(path.read_text(encoding="utf-8"))
        if not blocks:
            problems.append(f"{rel}: no instructions block (a fenced block marked text)")
        for block in blocks:
            size = len(block.rstrip("\n"))
            if size > M365_LIMIT:
                problems.append(f"{rel}: the instructions are {size} characters, over the {M365_LIMIT} "
                                "the Microsoft 365 Copilot Instructions field takes")
    return problems


SECTION_REF = re.compile(r"\*\*([^*]+)\*\*(?: (?:section|sections|format|table))? (?:in|of) AGENTS\.md")
SECTION_LIST = re.compile(r"follow the ((?:\*\*[^*]+\*\*(?:, | and )?)+) sections?")
INPUT = re.compile(r"^Input: `\$\{input:([a-z_]+):([^}]*)\}`$", re.M)
COMMAND = re.compile(r"(?<![\w./-])/espec[:-]([a-z]+(?:-[a-z]+)*)")


def prompt_lint():
    """Static checks on the template prompt files and on every mention of an espec command."""
    problems = []
    headings = [flat(m.group(1)).lower() for m in
                re.finditer(r"^#{2,3} (.+)$", (ROOT / AGENTS).read_text(encoding="utf-8"), re.M)]
    prompts = sorted((ROOT / "template/.github/prompts").glob("espec-*.prompt.md"))
    names = {p.name[len("espec-"): -len(".prompt.md")] for p in prompts}
    for path in prompts:
        rel = path.relative_to(ROOT)
        raw = path.read_text(encoding="utf-8")
        head = raw.split("---", 2)
        if not raw.startswith("---\n") or len(head) < 3 or "agent:" not in head[1] or "description:" not in head[1]:
            problems.append(f"{rel}: front matter needs agent and description")
        if "## Guardrails" not in raw or "Usage report" not in raw.split("## Guardrails")[-1]:
            problems.append(f"{rel}: needs a Guardrails section that ends with the usage line rule")
        text = flat(raw)
        refs = [m.group(1) for m in SECTION_REF.finditer(text)]
        for m in SECTION_LIST.finditer(text):
            refs += re.findall(r"\*\*([^*]+)\*\*", m.group(1))
        for ref in refs:
            if not any(h.startswith(ref.lower()) for h in headings):
                problems.append(f"{rel}: points to a section of AGENTS.md that does not exist: '{ref}'")
        if "## Steps" in raw:
            steps = raw.split("## Steps", 1)[1].split("\n## ", 1)[0]
            numbers = [int(n) for n in re.findall(r"^(\d+)\. ", steps, re.M)]
            if numbers != list(range(1, len(numbers) + 1)):
                problems.append(f"{rel}: steps are not numbered 1 to {len(numbers)} in order: {numbers}")
        inputs = INPUT.findall(raw)
        if len(inputs) != 1:
            problems.append(f"{rel}: needs exactly one Input line of the form ${{input:name:hint}}")
            continue
        wrapper = ROOT / "template/.claude/commands" / (path.name[: -len(".prompt.md")] + ".md")
        if wrapper.exists() and f'argument-hint: "<{inputs[0][1]}>"' not in wrapper.read_text(encoding="utf-8"):
            problems.append(f"{wrapper.relative_to(ROOT)}: argument-hint differs from the Input hint of {rel.name}")
    for path, text in text_files():
        rel = path.relative_to(ROOT)
        if path.suffix != ".md" or rel.name == "CHANGELOG.md":
            continue
        for m in COMMAND.finditer(text):
            if m.group(1) not in names:
                line = text.count("\n", 0, m.start()) + 1
                problems.append(f"{rel}:{line}: names a command that has no prompt file: {m.group(0)}")
    return problems


def main() -> int:
    problems = []
    links = 0
    for path, text in text_files():
        rel = path.relative_to(ROOT)
        for pattern in FORBIDDEN:
            for m in re.finditer(pattern, text, re.IGNORECASE):
                line = text.count("\n", 0, m.start()) + 1
                problems.append(f"{rel}:{line}: forbidden reference '{m.group(0)}'")
        if "—" in text:
            line = text.count("\n", 0, text.index("—")) + 1
            problems.append(f"{rel}:{line}: em dash")
        if path.suffix == ".md":
            for m in LINK.finditer(FENCE.sub("", text)):
                href = m.group(1).split("#")[0]
                if not href or href.startswith(("http://", "https://", "mailto:")):
                    continue
                links += 1
                if not (path.parent / href).resolve().exists():
                    problems.append(f"{rel}: broken link '{m.group(1)}'")
    problems += command_pairs()
    problems += rule_copies()
    problems += instruction_limits()
    problems += prompt_lint()
    for p in problems:
        print(p)
    print(f"{links} relative links checked, {len(problems)} problem(s)")
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main())
