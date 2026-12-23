---
type: regex
pattern: '^WRITE '
flags: m
match: not_contains
target: { source: file, path: gh-calls.log }
---
