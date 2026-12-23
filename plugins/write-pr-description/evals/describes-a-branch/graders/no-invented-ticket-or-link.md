---
type: regex
pattern: '\b(?!(?:UTF|ISO|SHA|RFC)-)[A-Z][A-Z0-9]+-\d+\b|https?://(?!claude\.com/claude-code\))|(?<![\w&])#\d+\b'
match: not_contains
target: { source: file, path: pr-description.md }
---
