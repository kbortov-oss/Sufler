#!/usr/bin/env python3
"""Offline source guardrail. Never prints the matching text itself.

python3 scripts/audit-source.py             check the working tree
python3 scripts/audit-source.py --history   also check every commit in git history

Generic rules always run. A private denylist (one entry per line: `stem`, `word`,
`phrase` or `number`) is read from `.private/denylist.txt` or $SUFLER_AUDIT_DENYLIST
when present. It is git-ignored on purpose: the list itself is sensitive.
"""
from pathlib import Path
import os
import re
import subprocess
import sys

ROOT = Path(__file__).resolve().parent.parent
EXCLUDED = {'.git', '.build', '.venv', '.private', 'dist', '__pycache__', '.pytest_cache', '.DS_Store'}
BINARY = ('.ttf', '.icns', '.png', '.pyc', '.zip')
ALLOWED_DATA = {'examples'}
RULES = {
    'credential-like token': re.compile(r'\b(?:sk-(?:ant-|proj-)[A-Za-z0-9_-]{16,}|gh[pousr]_[A-Za-z0-9]{30,}|AKIA[0-9A-Z]{16})'),
    'private key block': re.compile(r'-----BEGIN (?:[A-Z ]+ )?PRIVATE KEY-----'),
    'personal absolute home path': re.compile(r'/Users/(?!Shared/)[A-Za-z0-9_.-]+/'),
    'personal email address': re.compile(r'\b[A-Za-z0-9_.+-]+@(?:gmail|icloud|me|mail|yandex|outlook|yahoo)\.[A-Za-z]+\b', re.I),
}
TOKEN = re.compile(r'\d+(?:[ .,]\d+)*|[^\W\d_]+(?:-[^\W\d_]+)*')


def private_runtime_file(relative):
    """Meeting data and personal config must never be packaged."""
    parts, name = relative.parts, relative.name
    if 'sessions' in parts or name.endswith(('.f32', '.wav', '.jsonl', '.log')):
        return True
    if name in {'cards.json', 'cards.csv', 'cards.xlsx', 'prompt.txt', 'config.json', 'place.json', '.env'}:
        return not (set(parts) & ALLOWED_DATA)
    return name.endswith(('.pem', '.key', '.p12', '.p8', '.mobileprovision'))


def normal(text):
    return text.lower().replace('ё', 'е')


def number_key(token):
    return re.sub(r'\s', '', token).replace(',', '.')


def load_denylist():
    path = Path(os.environ.get('SUFLER_AUDIT_DENYLIST') or ROOT / '.private/denylist.txt')
    rules = {'stem': [], 'word': set(), 'phrase': [], 'number': set()}
    if not path.exists():
        return None
    for line in path.read_text(encoding='utf-8').splitlines():
        kind, _, value = line.strip().partition(' ')
        if not value or kind.startswith('#'):
            continue
        value = normal(value.strip())
        if kind == 'number':
            rules['number'].add(number_key(value))
        elif kind == 'phrase':
            rules['phrase'].append(value)
        elif kind in rules:
            (rules[kind].add if kind == 'word' else rules[kind].append)(value)
    return rules


def denied(line, rules):
    """True when the line contains any denylist entry. The entry is never returned."""
    text = normal(line)
    if any(p in text for p in rules['phrase']):
        return True
    for token in TOKEN.findall(text):
        if token[0].isdigit():
            if number_key(token) in rules['number'] or any(number_key(t) in rules['number'] for t in re.split(r'\s', token)):
                return True
            continue
        for word in [token, *token.split('-')]:
            if word in rules['word'] or any(word.startswith(s) for s in rules['stem']):
                return True
    return False


def scan_text(label, content, rules):
    findings = []
    for number, line in enumerate(content.splitlines(), 1):
        for name, pattern in RULES.items():
            if pattern.search(line):
                findings.append(f'{label}:{number}: {name}')
        if rules and denied(line, rules):
            findings.append(f'{label}:{number}: private denylist entry')
    return findings


def source_files(root=ROOT):
    for path in sorted(root.rglob('*')):
        relative = path.relative_to(root)
        if any(part in EXCLUDED or part.endswith(('.app', '.dSYM')) for part in relative.parts):
            continue
        if path.is_symlink():
            raise ValueError(f'Symlinks need manual review: {relative}')
        if path.is_file():
            yield path


def audit_tree(rules):
    findings, files = [], list(source_files())
    for path in files:
        relative = path.relative_to(ROOT)
        if private_runtime_file(relative):
            findings.append(f'{relative}: private runtime file must not be published')
        if path.suffix in BINARY:
            continue
        try:
            findings += scan_text(str(relative), path.read_text(encoding='utf-8'), rules)
        except UnicodeDecodeError:
            findings.append(f'{relative}: unexpected binary file, review manually')
    return findings, len(files)


def git(*args):
    return subprocess.run(['git', '-C', str(ROOT), *args], capture_output=True, text=True, check=True).stdout


def audit_history(rules):
    findings = []
    if '.private' in git('ls-files'):
        findings.append('.private/ is tracked by git: remove it from the index')
    commits = git('rev-list', '--all').split()
    for commit in commits:
        for path in git('ls-tree', '-r', '--name-only', commit).splitlines():
            if private_runtime_file(Path(path)):
                findings.append(f'{commit[:8]}:{path}: private runtime file in history')
            if path.endswith(BINARY):
                continue
            blob = subprocess.run(['git', '-C', str(ROOT), 'show', f'{commit}:{path}'], capture_output=True).stdout
            try:
                findings += scan_text(f'{commit[:8]}:{path}', blob.decode('utf-8'), rules)
            except UnicodeDecodeError:
                findings.append(f'{commit[:8]}:{path}: unexpected binary file')
        message = git('log', '-1', '--format=%an <%ae>%n%B', commit)
        findings += scan_text(f'{commit[:8]}:message', message, rules)
    return sorted(set(findings)), len(commits)


def main():
    rules = load_denylist()
    findings, count = audit_tree(rules)
    note = 'private denylist on' if rules else 'no private denylist, generic rules only'
    if '--history' in sys.argv:
        more, commits = audit_history(rules)
        findings += more
        note += f', {commits} commits checked'
    if findings:
        print('\n'.join(findings), file=sys.stderr)
        print(f'Source audit FAILED: {len(findings)} finding(s).', file=sys.stderr)
        return 1
    print(f'Source audit passed ({count} files; {note}).')
    return 0


if __name__ == '__main__':
    try:
        sys.exit(main())
    except (ValueError, subprocess.CalledProcessError) as error:
        print(error, file=sys.stderr)
        sys.exit(1)
