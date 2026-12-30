#!/usr/bin/env python3
"""Repository hygiene for the espec toolkit.

Fails when a relative Markdown link does not resolve or names a heading its target does not have
(links inside fenced code blocks are format examples and are skipped), when a file the README or
the website shows is missing, when a forbidden reference appears, when an em dash is used, or when
a template prompt file and its command wrapper in template/.claude/commands do not come in pairs.

It also guards the rules and the prompts. The rules are template/espec/AGENTS.md and the topic
files under template/espec/rules/: the index in AGENTS.md names every topic file and every section
in it, no section name is used twice, and each file stays within its size budget. Every copy of a
rule that product tools carry (the product boundary, the readiness check, the bug readiness check)
still holds the terms of the rule, every section a prompt points to is in AGENTS.md or in a topic
file the prompt tells the assistant to read, what a prompt always reads stays within a budget,
every /espec command named anywhere is a prompt file, each prompt has its front matter, input,
guardrails and consecutive steps, and each wrapper shows the same input hint as its prompt. The
instructions of a Microsoft 365 Copilot agent must also fit the field they are pasted into, and the
sizes the product pack states are the real ones. The ticket statuses have the same names wherever
they are listed, every key under tickets.columns in the config template is one the rules and both
CLIs know, and every CLI command is in the help of both CLIs and in the command reference. These are
static checks: they catch drift, not what an assistant does with a prompt (scripts/evals does that).

Run from anywhere: python3 scripts/ci/check-docs.py
"""
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
FORBIDDEN = [r"openspec", r"\bopsx\b"]
FORBIDDEN_OK = {"site/index.html"}  # the website compares espec with OpenSpec by name, on purpose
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
RULES_DIR = "template/espec/rules"
CORE_LIMIT = 32_000    # bytes of AGENTS.md: every command reads it
TOPIC_LIMIT = 24_000   # bytes of one topic file
PROMPT_LIMIT = 72_000  # bytes of rules a command reads before its first step: AGENTS.md and its topic files


def topic_files():
    return sorted((ROOT / RULES_DIR).glob("*.md"))


def rules_text():
    """The rules as one text: AGENTS.md and every topic file."""
    return "\n".join(p.read_text(encoding="utf-8") for p in [ROOT / AGENTS, *topic_files()])


def section_names(text):
    """The names of the level 2 and 3 headings of a rules file, without what is in brackets."""
    return [re.sub(r"\s*\(.*\)\s*$", "", m.group(1)).strip()
            for m in re.finditer(r"^#{2,3} (.+)$", FENCE.sub("", text), re.M)]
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
        ["Human aimed summary", "the cost of doing nothing", "explicit list", 'marked "not needed"',
         "every question has an owner", "validated prototype", "not required with a reason", "what it is shared with"],
        [AGENTS, "template/.github/prompts/espec-feature-definition.prompt.md"] + PRODUCT_COPIES,
    ),
    "the bug readiness check": (
        ["Human aimed summary", "who is affected, how often and what it costs",
         "expected versus actual behaviour",
         "start from a known state", "fails today and passes once"],
        [AGENTS] + PRODUCT_COPIES,
    ),
    "the ticket statuses": (
        ["Draft", "Waiting for analytics", "Ready for tech proposal", "In technical assessment",
         "Further discovery required", "Assessed, ready for tech proposal", "Tech proposal in review",
         "In progress", "Ready for acceptance", "Accepted / Ready for release", "Done / Released"],
        [AGENTS, "template/espec/config.yaml", "product-ai/ticket-templates/jira-feature-definition.md",
         "docs/guides/setup-product.md", "docs/conventions.md", "scripts/assets/jira-board-gif.py"],
    ),
    "the analytics ticket": (
        ["What we need to learn", "What users will do", "What we ask", "Done when"],
        [AGENTS, "template/espec/templates/analytics-ticket.md",
         "product-ai/ticket-templates/analytics-follow-up.md", "product-ai/prompts/analytics-follow-up.prompt.md"],
    ),
    "the success metrics format": (
        ["**Objective:**", "**KPI:**", "ROI", "SM-", "GM-", "Primary", "Measure", "Source", "Baseline",
         "Target", "Read on", "Must stay", "Watched", "If breached", "Decides on", "Ship when", "release + 60d"],
        [AGENTS, "template/espec/templates/feature.md", "template/.github/ISSUE_TEMPLATE/feature-definition.md",
         "product-ai/ticket-templates/jira-feature-definition.md",
         "product-ai/ticket-templates/github-issue-feature-definition.md",
         "product-ai/prompts/feature-definition.prompt.md", "product-ai/rovo/feature-definition-agent.md",
         "product-ai/m365-copilot/knowledge/espec-success-metrics.md"],
    ),
    "the edge case sweep": (
        ["loading or slow", "fails", "times out or never finishes", "interrupted", "repeated",
         "empty data and first use", "limits and maximum sizes", "two people at once", "permissions and roles",
         "access that changes midway", "offline or slow connection", "partial failure",
         "relies on is unavailable", "data changed or deleted meanwhile", "time zones and dates",
         "languages and locales", "currencies", "duplicates", "retries", "undo",
         "what the user sees and how they recover", "Checked, not applicable"],
        [AGENTS, "template/.github/prompts/espec-feature-definition.prompt.md",
         "template/.github/prompts/espec-inspect-feature-definition.prompt.md",
         "product-ai/rovo/feature-definition-agent.md", "product-ai/prompts/feature-definition.prompt.md",
         "product-ai/prompts/review-feature-definition.prompt.md",
         "product-ai/m365-copilot/knowledge/espec-edge-cases.md"],
    ),
    "the flag removal ticket": (
        ["Remove feature flag:", "Remove when", "Also released behind it", "espec: no behaviour change"],
        [AGENTS, "template/espec/templates/flag-removal-ticket.md"],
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
            text = flat(rules_text() if name == AGENTS else (ROOT / name).read_text(encoding="utf-8"))
            for term in terms:
                if term not in text:
                    where = "the rules (AGENTS.md and the topic files)" if name == AGENTS else name
                    problems.append(f"{where}: the copy of {rule} lacks '{term}' (keep it in step with the rules)")
    return problems


CONFIG = "template/espec/config.yaml"
# Where each CLI keeps the keys it accepts under tickets.columns.
CLI_COLUMN_KEYS = {
    "template/espec/bin/espec": (re.compile(r'-v known="([^"]*)"'), re.compile(r"\S+")),
    "template/espec/bin/espec.ps1": (re.compile(r"\$known = @\((.*?)\)", re.S), re.compile(r"'([^']+)'")),
}


def column_keys():
    """The keys under tickets.columns in the config template are the ones the rules, the conventions
    page and both CLIs know: a key one of them lacks is a move nobody makes or a name doctor rejects."""
    keys, command, inside = [], None, False
    for line in (ROOT / CONFIG).read_text(encoding="utf-8").splitlines():
        m = re.match(r"^( *)([A-Za-z_-]+):", line)
        if not m:
            continue
        indent, key = len(m.group(1)), m.group(2)
        if indent <= 2:
            inside = indent == 2 and key == "columns"
        elif inside and indent == 4:
            command = key
        elif inside and indent == 6:
            keys.append(f"{command}.{key}")
    if not keys:
        return [f"{CONFIG}: no keys found under tickets.columns"]
    problems = []
    for name in (AGENTS, "docs/conventions.md"):
        text = rules_text() if name == AGENTS else (ROOT / name).read_text(encoding="utf-8")
        problems += [f"{name}: does not name `{k}`, a key under tickets.columns in {CONFIG}" for k in keys if f"`{k}`" not in text]
    for name, (block, item) in CLI_COLUMN_KEYS.items():
        found = block.search((ROOT / name).read_text(encoding="utf-8"))
        known = set(item.findall(found.group(1))) if found else set()
        for k in sorted(set(keys) ^ known):
            where = "lacks" if k in keys else "accepts"
            problems.append(f"{name}: {where} `{k}`, which is{'' if k in keys else ' not'} a key under tickets.columns in {CONFIG}")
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


SECTION_REF = re.compile(r"\*\*([^*]+)\*\*(?: (?:section|sections|format|table))? (?:in|of) the rules")
TOPIC_LINK = re.compile(r"\]\(\.\./\.\./espec/rules/([a-z-]+\.md)\)")
SECTION_LIST = re.compile(r"follow the ((?:\*\*[^*]+\*\*(?:, | and )?)+) sections?")
INPUT = re.compile(r"^Input: `\$\{input:([a-z_]+):([^}]*)\}`$", re.M)
COMMAND = re.compile(r"(?<![\w./-])/espec[:-]([a-z]+(?:-[a-z]+)*)")


def prompt_lint():
    """Static checks on the template prompt files and on every mention of an espec command."""
    problems = []
    core = ROOT / AGENTS
    # Where each section of the rules is: "AGENTS.md" or the name of its topic file.
    home = {name.lower(): "AGENTS.md" for name in section_names(core.read_text(encoding="utf-8"))}
    for topic in topic_files():
        home.update({name.lower(): topic.name for name in section_names(topic.read_text(encoding="utf-8"))})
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
        # The topic files the prompt tells the assistant to read: all of them, and the ones it
        # always reads, named before "When it applies".
        rules_para = raw.split("**Rules.**", 1)[1].split("\n\n", 1)[0] if "**Rules.**" in raw else ""
        if not rules_para:
            problems.append(f"{rel}: needs a paragraph that starts with **Rules.** and links the topic files to read")
        linked = set(TOPIC_LINK.findall(rules_para))
        always = set(TOPIC_LINK.findall(rules_para.split("When it applies", 1)[0]))
        for name in sorted(linked):
            if not (ROOT / RULES_DIR / name).exists():
                problems.append(f"{rel}: reads espec/rules/{name}, which does not exist")
        for ref in refs:
            homes = {f for h, f in home.items() if h.startswith(ref.lower())}
            if not homes:
                problems.append(f"{rel}: points to a section of the rules that does not exist: '{ref}'")
            elif "AGENTS.md" not in homes and not homes & linked:
                problems.append(f"{rel}: follows '{ref}', which is in espec/rules/{sorted(homes)[0]}: "
                                "name that file in its **Rules.** paragraph")
        load = core.stat().st_size + sum((ROOT / RULES_DIR / n).stat().st_size for n in always
                                         if (ROOT / RULES_DIR / n).exists())
        if load > PROMPT_LIMIT:
            problems.append(f"{rel}: reads {load} bytes of rules before step 1, over the {PROMPT_LIMIT} budget: "
                            "move a topic file under 'When it applies' or shorten the rules")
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


INDEX_ROW = re.compile(r"^\| `rules/([a-z-]+\.md)` \| ([^|]+) \|", re.M)


def rules_index():
    """The index in AGENTS.md and the topic files say the same, and each file stays in its budget."""
    problems = []
    core = (ROOT / AGENTS).read_text(encoding="utf-8")
    rows = {name: [s.strip() for s in sections.split(", ")] for name, sections in INDEX_ROW.findall(core)}
    files = {p.name: p for p in topic_files()}
    problems += [f"{AGENTS}: the index names rules/{n}, which does not exist" for n in sorted(set(rows) - set(files))]
    problems += [f"{RULES_DIR}/{n}: not in the index of {AGENTS} (Where the rules are)" for n in sorted(set(files) - set(rows))]
    seen = {name: "AGENTS.md" for name in section_names(core)}
    for name, path in files.items():
        text = path.read_text(encoding="utf-8")
        if not text.startswith("# espec rules: ") or "](../AGENTS.md)" not in text:
            problems.append(f"{RULES_DIR}/{name}: starts with '# espec rules: <topic>' and links ../AGENTS.md")
        names = section_names(text)
        # "Size, splitting and dependencies" holds commas: compare the row as it is written.
        if name in rows and ", ".join(names) != ", ".join(rows[name]):
            problems.append(f"{AGENTS}: the index row of rules/{name} lists '{', '.join(rows[name])}', "
                            f"the file holds '{', '.join(names)}'")
        for section in names:
            if section in seen:
                problems.append(f"{RULES_DIR}/{name}: '{section}' is also a section of {seen[section]}: "
                                "a section is found by its name, so the name is used once")
            seen[section] = name
        if path.stat().st_size > TOPIC_LIMIT:
            problems.append(f"{RULES_DIR}/{name}: {path.stat().st_size} bytes, over the {TOPIC_LIMIT} a topic file may be: split it")
    size = (ROOT / AGENTS).stat().st_size
    if size > CORE_LIMIT:
        problems.append(f"{AGENTS}: {size} bytes, over the {CORE_LIMIT} budget: every command reads it, "
                        f"so move a subject to a file under {RULES_DIR}")
    return problems


HEADING = re.compile(r"^#{1,6} (.+)$", re.M)


def anchors_of(path, cache={}):
    """The anchors GitHub gives the headings of a Markdown file."""
    if path not in cache:
        found, text = set(), FENCE.sub("", path.read_text(encoding="utf-8"))
        for m in HEADING.finditer(text):
            anchor = re.sub(r"[^\w\- ]", "", m.group(1).strip().lower()).replace(" ", "-")
            n = 0
            while (anchor if n == 0 else f"{anchor}-{n}") in found:
                n += 1
            found.add(anchor if n == 0 else f"{anchor}-{n}")
        found |= set(re.findall(r'<a (?:name|id)="([^"]+)"', text))
        cache[path] = found
    return cache[path]


HTML_REF = re.compile(r'(?:src|href)="([^"#][^"]*)"')
PAGES_COPIES = ("assets/",)   # .github/workflows/pages.yml copies assets/*.gif and *.svg beside the site


def html_refs():
    """Every local file the README and the website show or link exists."""
    problems = []
    for name, base in (("README.md", ROOT), ("site/index.html", ROOT / "site")):
        text = (ROOT / name).read_text(encoding="utf-8")
        for ref in sorted(set(HTML_REF.findall(text))):
            if re.match(r"[a-z]+:", ref) or ref.startswith("{{"):
                continue
            target = ref.split("#")[0]
            home = ROOT if name.startswith("site/") and target.startswith(PAGES_COPIES) else base
            if not (home / target).exists():
                problems.append(f"{name}: shows or links '{ref}', which does not exist")
    return problems


USAGE_COMMAND = re.compile(r"^  ([a-z][a-z-]*)(?= |$)", re.M)
# The help text of a CLI: from its Usage line to the end of the here-document that holds it.
HELP_TEXT = re.compile(r"^Usage: espec\S* <command>[^\n]*\n(.*?)^(?:EOF|'@)$", re.S | re.M)
CLI_HELP = {"template/espec/bin/espec": HELP_TEXT, "template/espec/bin/espec.ps1": HELP_TEXT}


def cli_commands():
    """Both CLIs offer the same commands, and the command reference has a row for each."""
    problems, offered = [], {}
    for name, block in CLI_HELP.items():
        found = block.search((ROOT / name).read_text(encoding="utf-8"))
        offered[name] = set(USAGE_COMMAND.findall(found.group(1))) - {"help"} if found else set()
        if not offered[name]:
            problems.append(f"{name}: no commands found in its help text")
    bash, pwsh = (offered[n] for n in CLI_HELP)
    if bash and pwsh:
        problems += [f"template/espec/bin/espec.ps1: its help lacks `{c}`, which the bash CLI offers" for c in sorted(bash - pwsh)]
        problems += [f"template/espec/bin/espec: its help lacks `{c}`, which the PowerShell CLI offers" for c in sorted(pwsh - bash)]
    reference = (ROOT / "docs/commands.md").read_text(encoding="utf-8")
    problems += [f"docs/commands.md: no row for `espec {c}` in the CLI table" for c in sorted(bash)
                 if not re.search(rf"^\| `espec {c}[ `]", reference, re.M)]
    return problems


SIZE_ROW = re.compile(r"^\| ([^|]+?) \| ([\d,]+) \|$", re.M)
PASTE_BLOCKS = {
    "Rovo, Feature Definition instructions": "product-ai/rovo/feature-definition-agent.md",
    "M365 Copilot, Feature Definition instructions": "product-ai/m365-copilot/feature-definition-agent.md",
    "`prompts/feature-definition.prompt.md`": "product-ai/prompts/feature-definition.prompt.md",
}


def paste_block_sizes():
    """The sizes product-ai/README.md states for the paste blocks are the sizes they have."""
    problems = []
    readme = (ROOT / "product-ai/README.md").read_text(encoding="utf-8")
    stated = {label: int(size.replace(",", "")) for label, size in SIZE_ROW.findall(readme)}
    for label, name in PASTE_BLOCKS.items():
        text = (ROOT / name).read_text(encoding="utf-8")
        blocks = INSTRUCTIONS.findall(text)
        size = len(blocks[0].rstrip("\n")) if blocks else len(text.rstrip("\n"))
        if label not in stated:
            problems.append(f"product-ai/README.md: the Length limits table has no row for {label}")
        elif stated[label] != size:
            problems.append(f"product-ai/README.md: says {label} is {stated[label]:,} characters, it is {size:,}")
    return problems


def main() -> int:
    problems = []
    links = 0
    for path, text in text_files():
        rel = path.relative_to(ROOT)
        for pattern in [] if rel.as_posix() in FORBIDDEN_OK else FORBIDDEN:
            for m in re.finditer(pattern, text, re.IGNORECASE):
                line = text.count("\n", 0, m.start()) + 1
                problems.append(f"{rel}:{line}: forbidden reference '{m.group(0)}'")
        if "—" in text:
            line = text.count("\n", 0, text.index("—")) + 1
            problems.append(f"{rel}:{line}: em dash")
        if path.suffix == ".md":
            for m in LINK.finditer(FENCE.sub("", text)):
                href, _, fragment = m.group(1).partition("#")
                if href.startswith(("http://", "https://", "mailto:")):
                    continue
                target = (path.parent / href).resolve() if href else path
                if href:
                    links += 1
                    if not target.exists():
                        problems.append(f"{rel}: broken link '{m.group(1)}'")
                        continue
                if fragment and target.suffix == ".md" and fragment not in anchors_of(target):
                    problems.append(f"{rel}: '{m.group(1)}' names a heading that "
                                    f"{target.relative_to(ROOT)} does not have")
    problems += html_refs()
    problems += command_pairs()
    problems += rules_index()
    problems += rule_copies()
    problems += column_keys()
    problems += instruction_limits()
    problems += paste_block_sizes()
    problems += cli_commands()
    problems += prompt_lint()
    for p in problems:
        print(p)
    print(f"{links} relative links checked, {len(problems)} problem(s)")
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main())
