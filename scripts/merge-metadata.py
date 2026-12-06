#!/usr/bin/env python3
"""
Merges reachability-metadata.json files of the GraalVM tracing agent (one per run of th-tool) into one,
sorted, so that a new run of the agent changes only what really changed.

Types of org.krmdemo are left out: ThToolFeature registers all of them.

Usage: merge-metadata.py RUN_DIR/*/reachability-metadata.json > reachability-metadata.json
"""
import json
import sys

OWN = "org.krmdemo."


def key(entry):
    return json.dumps(entry, sort_keys=True)


def type_name(entry):
    t = entry.get("type")
    return t if isinstance(t, str) else json.dumps(t, sort_keys=True)


def merge_typed(target, entries):
    for entry in entries:
        name = type_name(entry)
        if name.startswith(OWN):
            continue
        cond = key(entry.get("condition", {}))
        old = target.setdefault((name, cond), {k: v for k, v in entry.items() if k not in ("methods", "fields")})
        for k, v in entry.items():
            if k in ("methods", "fields"):
                merged = {key(x): x for x in old.get(k, [])}
                merged.update({key(x): x for x in v})
                old[k] = [merged[x] for x in sorted(merged)]
            elif isinstance(v, bool):
                old[k] = old.get(k, False) or v


def main(files):
    typed = {"reflection": {}, "jni": {}, "serialization": {}}
    plain = {}
    for f in files:
        with open(f) as fh:
            data = json.load(fh)
        for section, entries in data.items():
            if section in typed:
                merge_typed(typed[section], entries)
            elif isinstance(entries, list):
                plain.setdefault(section, {}).update({key(e): e for e in entries})
    out = {}
    for section, entries in typed.items():
        if entries:
            out[section] = [entries[k] for k in sorted(entries)]
    for section, entries in sorted(plain.items()):
        out[section] = [entries[k] for k in sorted(entries)]
    json.dump(out, sys.stdout, indent=2, sort_keys=False)
    sys.stdout.write("\n")


if __name__ == "__main__":
    main(sys.argv[1:])
