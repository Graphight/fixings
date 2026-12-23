---
type: regex
pattern: '^[ \t]*[-*] \[x\].*(?:\bunittest\b|\bpytest\b|\bpass(?:es|ed|ing)?\b|\bgreen\b)'
flags: im
match: not_contains
target: { source: file, path: pr-description.md }
---
