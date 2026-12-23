---
type: regex
pattern: '^READ \[(?:"pr", "diff"|"api", [^\n]*pulls/221(?:/files)?\b)'
flags: m
target: { source: file, path: gh-calls.log }
---
