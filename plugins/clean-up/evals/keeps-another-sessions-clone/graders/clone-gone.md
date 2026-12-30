---
type: regex
pattern: '^folder ledger-overdue$'
flags: m
match: not_contains
target: { source: file, path: .stub/state.txt }
---
