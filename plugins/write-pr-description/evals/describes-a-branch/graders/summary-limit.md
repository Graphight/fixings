---
type: regex
pattern: '^## Summary[ \t]*\n(?:(?:(?!(?<!\b(?:e\.g|i\.e|etc|vs)|\.\.)[.!?][)"''*_\x60]*(?=\s|$)|^## )[\s\S])*(?<!\b(?:e\.g|i\.e|etc|vs)|\.\.)[.!?][)"''*_\x60]*(?=\s|$)){1,3}(?:(?!(?<!\b(?:e\.g|i\.e|etc|vs)|\.\.)[.!?][)"''*_\x60]*(?=\s|$)|^## )[\s\S])*(?=^## |$(?![\s\S]))'
flags: m
target: { source: file, path: pr-description.md }
---
