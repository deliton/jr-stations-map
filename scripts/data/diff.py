from dataclasses import dataclass, field

LIST_LIMIT = 30


@dataclass
class Changes:
    added: list[str] = field(default_factory=list)
    removed: list[str] = field(default_factory=list)
    changed: dict[str, list[str]] = field(default_factory=dict)

    @property
    def empty(self) -> bool:
        return not (self.added or self.removed or self.changed)


def key(row: dict) -> str:
    if "station" in row:
        return " ".join(str(row.get(name) or "") for name in ("station", "adjacent", "other", "code", "line"))
    if "owner_id" in row:
        return f"{row['owner_id']} {row['file']}"
    return row["id"]


def compare(old: list[dict], new: list[dict]) -> Changes:
    before = {key(row): row for row in old}
    after = {key(row): row for row in new}
    changes = Changes(
        added=sorted(set(after) - set(before)),
        removed=sorted(set(before) - set(after)),
    )
    for name in sorted(set(before) & set(after)):
        fields = sorted(k for k in set(before[name]) | set(after[name]) if before[name].get(k) != after[name].get(k))
        if fields:
            changes.changed[name] = fields
    return changes


def label(row: dict | None, identifier: str) -> str:
    if not row:
        return identifier
    name = row.get("name_ja") or row.get("name_en") or row.get("file") or ""
    return f"{identifier} {name}".strip()


def section(title: str, changes: Changes, old: dict[str, dict], new: dict[str, dict]) -> list[str]:
    lines = [f"### {title}", ""]
    lines.append(f"{len(changes.added)} added, {len(changes.removed)} removed, {len(changes.changed)} changed")
    entries = [f"- added: {label(new.get(i), i)}" for i in changes.added]
    entries += [f"- removed: {label(old.get(i), i)}" for i in changes.removed]
    entries += [f"- changed: {label(new.get(i), i)} ({', '.join(f)})" for i, f in changes.changed.items()]
    if entries:
        lines.append("")
        lines += entries[:LIST_LIMIT]
    if len(entries) > LIST_LIMIT:
        lines.append(f"- and {len(entries) - LIST_LIMIT} more")
    return lines + [""]


def coverage_table(coverage: dict) -> list[str]:
    columns = [
        "stations",
        "shown",
        "shown_on_a_line",
        "shown_with_other_lines",
        "city",
        "romaji",
        "numbers",
        "telegraph",
        "lines",
        "lines_in_one_piece",
        "lines_with_shape",
        "popular_lines",
        "photo",
        "photos",
        "shown_with_places",
    ]
    lines = ["### Coverage", "", "| operator | " + " | ".join(columns) + " |"]
    lines.append("|" + " --- |" * (len(columns) + 1))
    for operator, counts in coverage.items():
        lines.append(f"| {operator} | " + " | ".join(str(counts[c]) for c in columns) + " |")
    return lines + [""]


def report(old: dict, new: dict, results: dict[str, Changes]) -> str:
    lines = ["## Data refresh", ""]
    for name, changes in results.items():
        before = {key(row): row for row in old[name]}
        after = {key(row): row for row in new[name]}
        lines += section(name.capitalize(), changes, before, after)
    lines += coverage_table(new["coverage"])
    return "\n".join(lines)
