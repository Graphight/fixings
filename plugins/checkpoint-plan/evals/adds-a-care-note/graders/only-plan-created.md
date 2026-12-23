---
type: regex
pattern: '^(?!(?:\./)?(?:plan\.md$|\.git/|bin/|\.claude/)|.*__pycache__/)[^\n]+$'
flags: m
match: not_contains
target: files
---
