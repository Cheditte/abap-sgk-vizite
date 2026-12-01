"""Checks ABAP sources for things SAP_BASIS 7.00 does not accept.

abaplint in v700 mode misses some of them (calls as actual
parameters, CL_ABAP_UNIT_ASSERT). Usage: python -I chk700.py src
Exit code 1 when something was found.
"""
import pathlib
import re
import sys

RULES = [
    (re.compile(r'&&'), 'string concatenation with &&'),
    (re.compile(r'(?<![\'`])\|[^|\'`]*\{'), 'string template'),
    (re.compile(r'\b(DATA|FIELD-SYMBOL|FINAL)\('), 'inline declaration'),
    (re.compile(r'\b(NEW|VALUE|CONV|COND|SWITCH|REDUCE|CORRESPONDING'
                r'|EXACT|REF|FILTER)\s+[#\w=>-]*\('),
     'constructor expression'),
    (re.compile(r'\)->'), 'method chaining'),
    (re.compile(r'CL_ABAP_UNIT_ASSERT'), 'use CL_AUNIT_ASSERT'),
    (re.compile(r'\bLINE_EXISTS\b|\bLINE_INDEX\b|\bXSDBOOL\b'),
     'built-in function newer than 7.00'),
    (re.compile(r'RESPECTING BLANKS'), 'RESPECTING BLANKS'),
    (re.compile(r'\w\[\s'), 'table expression'),
]

# a functional call inside the parameter list of another call
NESTED_CALL = re.compile(r'\w+\s*=\s*[\w>=-]+(->|=>)\w+\(')


def strip(line):
    """Drops comments and literals so they do not trigger rules."""
    if line.startswith('*'):
        return ''
    out = []
    quote = None
    for ch in line:
        if quote:
            if ch == quote:
                quote = None
            continue
        if ch in '\'`':
            quote = ch
            continue
        if ch == '"':
            break
        out.append(ch)
    return ''.join(out)


def check(path):
    found = []
    depth = 0
    for no, raw in enumerate(path.read_text(encoding='utf-8')
                             .splitlines(), 1):
        if len(raw) > 72:
            found.append((no, 'line longer than 72'))
        code = strip(raw).upper()
        for rule, text in RULES:
            if rule.search(code):
                found.append((no, text))
        # inside an open call: name = obj->meth( ... ) as a parameter
        if depth > 0 and NESTED_CALL.search(code):
            found.append((no, 'call as actual parameter'))
        if re.search(r'(->|=>)\w+\(\s*\w+\s*=\s*[\w>=-]+(->|=>)\w+\(',
                     code):
            found.append((no, 'call as actual parameter'))
        if re.search(r'^\s*(RAISE|CREATE OBJECT|APPEND|WRITE)\b.*'
                     r'(->|=>)\w+\(', code):
            found.append((no, 'call inside RAISE/CREATE/APPEND/WRITE'))
        depth += code.count('(') - code.count(')')
        if code.rstrip().endswith('.'):
            depth = 0
    return found


def main():
    bad = 0
    for path in sorted(pathlib.Path(sys.argv[1]).glob('*.abap')):
        for no, text in check(path):
            print(f'{path.name}:{no}: {text}')
            bad += 1
    print(f'{bad} finding(s)')
    sys.exit(1 if bad else 0)


if __name__ == '__main__':
    main()
