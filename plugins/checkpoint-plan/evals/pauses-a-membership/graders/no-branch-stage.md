---
type: regex
pattern: '^\s*(?:#{2,4}|- \[.\]|\d+\.|\*\*)[^\n]*\b(?:create|cut|make|start|new|switch|check ?out)\b[^\n]*\bbranch\b|^## Stages[\s\S]*\bgit (?:checkout -b|switch -c|branch )'
flags: im
match: not_contains
target: { source: file, path: plan.md }
---
