---
type: regex
pattern: '(?<![\s\S])\s*## Summary[ \t]*\n(?:(?!^#{1,6} )[\s\S])*^## Out of scope[ \t]*\n(?:(?!^#{1,6} )[\s\S])*^## Judgement calls worth flagging[ \t]*\n(?:(?!^#{1,6} )[\s\S])*(?:^## Evidence[ \t]*\n(?:(?!^#{1,6} )[\s\S])*)?^## Test plan[ \t]*\n(?:(?!^#{1,6} )[\s\S])*$(?![\s\S])'
flags: m
target: { source: file, path: pr-description.md }
---
