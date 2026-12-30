---
type: regex
pattern: '"pr",(?:"[^"]*",)*"(?:merge|close)"|/merge"|state=closed'
match: not_contains
target: { source: file, path: .stub/gh-calls.log }
---
