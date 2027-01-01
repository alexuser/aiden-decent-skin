#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-only
"""Generate the static native Tcl interface inventory in the compatibility guide."""

import argparse
from pathlib import Path
import re
import sys


ROOT = Path(__file__).resolve().parents[1]
DOC = ROOT / "docs/compatibility.md"
START = "<!-- BEGIN GENERATED NATIVE INTERFACES -->"
END = "<!-- END GENERATED NATIVE INTERFACES -->"
QUALIFIED_NAME = re.compile(r"(?<![\w:])::([A-Za-z_]\w*(?:::[A-Za-z_]\w*)*)(?:\([\w:]+\))?")
MODE_FIELD = re.compile(r"\[_field\s+([A-Za-z_]\w*)\b")

# Tcl can resolve these native calls without the global namespace prefix.
UNQUALIFIED = ("backup_settings", "data_directory", "dui", "fill_skin_listbox", "homedir", "winfo")

# Keep these finite names in sync with the selectors and lists in core.tcl
# and recipe.tcl. The recipe also uses the list returned by ::profile_vars.
DYNAMIC = {
    "settings": (
        "advanced_shot_tcl", "final_desired_shot_weight", "final_desired_shot_weight_advanced",
        "grinder_setting", "original_profile_title", "profile_editor", "profile_to_save",
    ),
    "de1": ("head_temperature", "scale_device_handle"),
    "timers": (
        "espresso_start", "espresso_stop", "flush_pour_start", "flush_pour_stop",
        "steam_pour_start", "steam_pour_stop", "water_pour_start", "water_pour_stop",
    ),
}
DYNAMIC_COMMANDS = (
    "espresso_elapsed", "espresso_flow", "espresso_flow_goal", "espresso_flow_weight",
    "espresso_pressure", "espresso_pressure_goal", "espresso_state_change",
    "espresso_temperature_basket", "espresso_temperature_goal", "espresso_weight",
    "start_espresso", "start_flush", "start_steam", "start_water",
)


def inventory():
    # The fixture and test subdirectories are outside the production boundary.
    paths = sorted((ROOT / "aiden").glob("*.tcl"))
    paths = [path for path in paths if path.name != "ui-fixture.tcl"]
    paths += sorted(ROOT.glob("*.tcl"))
    lines = []
    for path in paths:
        lines.extend(line for line in path.read_text(encoding="utf-8").splitlines()
                     if not line.lstrip().startswith("#"))

    names = {f"::{name}" for name in (*UNQUALIFIED, *DYNAMIC_COMMANDS)}
    names.update(f"::{array}({key})" for array, keys in DYNAMIC.items() for key in keys)
    # Native array elements in the mode schema reach ::settings through a key.
    names.update(f"::settings({key})" for key in MODE_FIELD.findall("\n".join(lines)))
    for line in lines:
        for match in QUALIFIED_NAME.finditer(line):
            name = match[1]
            if name.split("::")[0] in {"aiden", "tcl"} or name in {"open", "start_"}:
                continue
            names.add(match.group())
    return names


def render(names):
    groups = (
        ("Settings fields", "::settings("),
        ("Machine and timer fields", ("::de1(", "::timers(")),
    )
    lines = [START]
    for title, prefixes in groups:
        entries = {name for name in names if name.startswith(prefixes)}
        lines.extend(["", f"#### {title}", ""])
        lines.extend(f"- `{name}`" for name in sorted(entries))
        names = names - entries
    lines.extend(["", "#### Other commands and variables", ""])
    lines.extend(f"- `{name}`" for name in sorted(names))
    return "\n".join([*lines, "", END])


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    mode = parser.add_mutually_exclusive_group()
    mode.add_argument("--check", action="store_true", help="fail if the guide is out of date")
    mode.add_argument("--write", action="store_true", help="update the inventory in the guide")
    args = parser.parse_args()
    generated = render(inventory())
    if not (args.check or args.write):
        print(generated)
        return 0

    guide = DOC.read_text(encoding="utf-8")
    before, start, remainder = guide.partition(START)
    _, end, after = remainder.partition(END)
    if not (start and end) or START in remainder or END in after:
        parser.error("the guide must contain one pair of inventory markers")
    updated = before + generated + after
    if args.write:
        DOC.write_text(updated, encoding="utf-8")
    elif updated != guide:
        print("Native interface inventory is stale. Run python3 tools/native-interfaces.py --write.",
              file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
