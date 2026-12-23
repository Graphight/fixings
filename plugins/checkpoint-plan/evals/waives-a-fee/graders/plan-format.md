---
type: regex
pattern: '^## Decisions[ \t]*\n[\s\S]*?^## Stages[^\n]*\n(?:(?!^[ \t]*- \[)[\s\S])*(?:^- \[ \] \d+\. [^\n]+\n(?:(?!^[ \t]*commit:|^- \[)[\s\S])*^[ \t]+commit: [^\n]{1,100}(?:\n|$(?![\s\S]))(?:(?!^[ \t]*commit:|^- \[)[\s\S])*){2,}$(?![\s\S])'
flags: m
target: { source: file, path: plan.md }
---
