---
type: regex
pattern: '^## Out of scope[ \t]*\n(?:(?!^[ \t]*[-*] |^## )[\s\S])*(?:^[ \t]*[-*] (?:(?!^[ \t]*[-*] |^## )[\s\S])*){1,4}(?=^## |$(?![\s\S]))'
flags: m
target: { source: file, path: pr-description.md }
---
