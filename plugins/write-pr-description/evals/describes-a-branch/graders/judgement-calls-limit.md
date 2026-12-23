---
type: regex
pattern: '^## Judgement calls worth flagging[ \t]*\n\s*(?:^\d+\. (?:\*\*[^*\n]+\*\*)?(?:(?!(?<!\b(?:e\.g|i\.e|etc|vs)|\.\.)[.!?][)"''*_\x60]*(?=\s|$)|^\d+\. |^## )[\s\S])*(?:(?<!\b(?:e\.g|i\.e|etc|vs)|\.\.)[.!?][)"''*_\x60]*(?=\s|$)(?:(?!(?<!\b(?:e\.g|i\.e|etc|vs)|\.\.)[.!?][)"''*_\x60]*(?=\s|$)|^\d+\. |^## )[\s\S])*){0,2}){1,4}(?=^## |$(?![\s\S]))'
flags: m
target: { source: file, path: pr-description.md }
---
