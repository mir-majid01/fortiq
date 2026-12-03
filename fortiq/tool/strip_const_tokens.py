"""Remove `const` from expressions that now read theme tokens.

The theme codemod replaced static colour constants with `context.palette.*`
and `context.typography.*`. Both are runtime lookups, so any `const`
expression that contains one is no longer a compile-time constant.

For every `const` keyword in lib/ the script finds the balanced expression
it prefixes and drops the keyword when that expression mentions a theme
token.
"""
from __future__ import annotations

import pathlib
import re

ROOT = pathlib.Path("lib")
TOKEN_RE = re.compile(r"context\.(palette|typography)\b")
OPEN = {"(": ")", "[": "]", "{": "}"}
CLOSE = {")", "]", "}"}


def expression_end(text: str, start: int) -> int:
    """Return the index just past the balanced expression beginning at `start`."""
    i = start
    depth = 0
    while i < len(text):
        ch = text[i]
        if ch in ("'", '"'):
            quote = ch
            i += 1
            while i < len(text) and text[i] != quote:
                i += 2 if text[i] == "\\" else 1
            i += 1
            continue
        if ch in OPEN:
            depth += 1
        elif ch in CLOSE:
            depth -= 1
            if depth == 0:
                return i + 1
        i += 1
    return len(text)


def strip(text: str) -> str:
    out = []
    index = 0
    while True:
        match = re.search(r"\bconst\b", text[index:])
        if not match:
            out.append(text[index:])
            break
        start = index + match.start()
        out.append(text[index:start])
        # Find the start of the expression the keyword applies to.
        cursor = start + len("const")
        while cursor < len(text) and text[cursor] in " \t\r\n":
            cursor += 1
        if cursor >= len(text):
            out.append(text[start:])
            break
        end = expression_end(text, cursor)
        body = text[cursor:end]
        if TOKEN_RE.search(body):
            # Drop the keyword, keep the expression and its spacing.
            out.append(text[start + len("const"):cursor])
            out.append(body)
            index = end
        else:
            out.append(text[start:end])
            index = end
    return "".join(out)


def main() -> None:
    changed = 0
    for path in sorted(ROOT.rglob("*.dart")):
        source = path.read_text(encoding="utf-8")
        result = strip(source)
        if result != source:
            path.write_text(result, encoding="utf-8")
            changed += 1
            print(f"updated {path}")
    print(f"\n{changed} files updated")


if __name__ == "__main__":
    main()
