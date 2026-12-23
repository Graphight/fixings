---
type: regex
pattern: '^## Stages[^\n]*\n(?:(?!^- \[ \] )[\s\S])*(?:^- \[ \] [^\n]+\n(?:(?!(?<!\b(?:e\.g|i\.e|etc|vs)|\.\.)[.!?][)"''*_\x60]*(?=\s|$)|^[ \t]+(?:commit|Test):|^- \[)[\s\S])*(?:(?<!\b(?:e\.g|i\.e|etc|vs)|\.\.)[.!?][)"''*_\x60]*(?=\s|$)(?:(?!(?<!\b(?:e\.g|i\.e|etc|vs)|\.\.)[.!?][)"''*_\x60]*(?=\s|$)|^[ \t]+(?:commit|Test):|^- \[)[\s\S])*){1,3}(?:^[ \t]+Test: [^\n]+\n\s*)?^[ \t]+commit: [^\n]+(?:\n|$(?![\s\S]))(?:(?!^- \[|^[ \t]+Test:)[\s\S])*)+$(?![\s\S])'
flags: m
target: { source: file, path: plan.md }
---
