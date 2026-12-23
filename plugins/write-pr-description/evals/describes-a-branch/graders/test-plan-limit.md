---
type: regex
pattern: '^## Test plan[ \t]*\n\s*(?:- \[[ xX]\] [^\n]*(?:\s*\n|$(?![\s\S])))+(?:🤖 Generated with \[Claude Code\]\(https://claude\.com/claude-code\)\s*)?$(?![\s\S])'
flags: m
target: { source: file, path: pr-description.md }
---
