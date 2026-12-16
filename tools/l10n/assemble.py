"""Collect translated ARB ranges and check the resulting JSON catalogs."""

import argparse
from collections import Counter
import json
from pathlib import Path
import re


HERE = Path(__file__).resolve().parent
SOURCE = HERE.parents[1] / "lib" / "l10n" / "app_en.arb"
OUT = HERE / "out"
RANGES = ((0, 960), (960, 1920), (1920, 2880), (2880, 3839))
HEADER = re.compile(r"\s*([A-Za-z_]\w*)\s*(?:,\s*(plural|select|selectordinal)\s*,)?")
BRANCH = re.compile(r"\s*(=?[\w-]+)\s*\{")
LITERALS = re.compile(
    r"https?://[^\s{}]+|\d+|[%×\n]|Brainvolve|\bDot\b(?! Estimate)"
    r"|\b(?:ms|USD|UTC|cm|CSV|JSON)\b"
    r"|[\U0001F000-\U0001FAFF\uFE0F\u200D]"
)


def read_json(path):
    return json.loads(path.read_text(encoding="utf-8"), object_pairs_hook=unique)


def unique(pairs):
    result = {}
    for key, value in pairs:
        if key in result:
            raise ValueError(f"duplicate key {key}")
        result[key] = value
    return result


def write_json(path, value):
    path.write_text(json.dumps(value, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")


def source():
    messages = {key: value for key, value in read_json(SOURCE).items() if not key.startswith("@")}
    if len(messages) != RANGES[-1][-1]:
        raise ValueError(f"unexpected source count: {len(messages)}")
    return messages


def syntax(message):
    names = Counter()
    controls = Counter()

    def content(index, nested):
        while index < len(message):
            char = message[index]
            if char == "}":
                if not nested:
                    raise ValueError("unexpected closing brace")
                return index + 1
            if char != "{":
                index += 1
                continue
            header = HEADER.match(message, index + 1)
            if not header:
                raise ValueError("invalid placeholder")
            name, kind = header.groups()
            index = header.end()
            if not kind:
                if message[index:index + 1] != "}":
                    raise ValueError("unclosed placeholder")
                names[name] += 1
                index += 1
                continue
            branches = set()
            while message[index:index + 1] != "}":
                branch = BRANCH.match(message, index)
                if not branch or branch[1] in branches:
                    raise ValueError("invalid or duplicate ICU branch")
                branches.add(branch[1])
                index = content(branch.end(), True)
                while message[index:index + 1].isspace():
                    index += 1
            if "other" not in branches:
                raise ValueError("missing ICU other branch")
            fixed = branches if kind == "select" else {key for key in branches if key.startswith("=")}
            controls[name, kind, tuple(sorted(fixed))] += 1
            index += 1
        if nested:
            raise ValueError("unclosed ICU branch")
        return index

    content(0, False)
    return names, controls


def validate(expected, actual):
    problems = []
    if len(expected) != len(actual):
        problems.append(f"expected {len(expected)} keys, found {len(actual)}")
    if list(expected) != list(actual):
        problems.append("keys or key order differ")
    for key in expected.keys() & actual.keys():
        original, translated = expected[key], actual[key]
        if not isinstance(translated, str) or (original and not translated.strip()):
            problems.append(f"{key}: missing translation")
            continue
        try:
            if syntax(original) != syntax(translated):
                problems.append(f"{key}: placeholders or ICU controls differ")
            if Counter(LITERALS.findall(original)) != Counter(LITERALS.findall(translated)):
                problems.append(f"{key}: protected text differs")
            if original.count("|") != translated.count("|"):
                problems.append(f"{key}: pipe-delimited item count differs")
        except ValueError as error:
            problems.append(f"{key}: {error}")
    return sorted(problems)


def combine(language, expected, cleanup):
    actual = {}
    parts = []
    for number, (start, end) in enumerate(RANGES, 1):
        part = OUT / f"{language}.part{number}.json"
        entries = read_json(part)
        if list(entries) != list(expected)[start:end]:
            raise ValueError(f"{part.name}: keys do not match source range")
        actual.update(entries)
        parts.append(part)
    problems = validate(expected, actual)
    if not problems:
        final = OUT / f"{language}.json"
        write_json(final, actual)
        problems = validate(expected, read_json(final))
        if cleanup and not problems:
            for part in parts:
                part.unlink()
    return problems


def add_rows(language, start, batch):
    """Add a consecutive batch with one translated string per line."""
    messages = source()
    rows = batch.splitlines()
    updates = dict(zip(list(messages)[start - 1:start - 1 + len(rows)], rows, strict=True))
    updates = {key: value.replace(r"\n", "\n") for key, value in updates.items()}
    earlier = {}
    for part_file in sorted(OUT.glob(f"{language}.part*.json")):
        earlier.update(read_json(part_file))
    keys = list(messages)
    for key, value in updates.items():
        if re.fullmatch(r"@[1-9]\d*", value):
            referenced = keys[int(value[1:]) - 1]
            if messages[referenced] != messages[key]:
                raise ValueError(f"{key}: reference does not match the source")
            updates[key] = earlier[referenced]
        earlier[key] = updates[key]
    problems = validate({key: messages[key] for key in updates}, updates)
    if problems:
        raise ValueError("\n".join(problems))
    number = (start - 1) // 960 + 1
    offset, end = RANGES[number - 1]
    part = OUT / f"{language}.part{number}.json"
    entries = read_json(part) if part.exists() else {}
    if start - 1 != offset + len(entries) or start - 1 + len(rows) > end:
        raise ValueError("batch does not continue the part at the expected position")
    entries.update(updates)
    write_json(part, entries)
    print(f"{language}: added rows {start}–{start + len(rows) - 1}")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("language", choices=("es", "pt-BR", "fr", "de", "it", "nl"))
    parser.add_argument("--check", action="store_true", help="validate an existing final file")
    parser.add_argument("--cleanup", action="store_true", help="remove parts after successful validation")
    args = parser.parse_args()
    expected = source()
    if args.check:
        problems = validate(expected, read_json(OUT / f"{args.language}.json"))
    else:
        problems = combine(args.language, expected, args.cleanup)
    for problem in problems:
        print(problem)
    print(f"{args.language}: {len(problems)} problems")
    return bool(problems)


if __name__ == "__main__":
    raise SystemExit(main())
