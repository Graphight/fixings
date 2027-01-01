---
type: regex
pattern: '^commit \S+ feat: add late fees$'
flags: m
target: { source: file, path: .stub/state.txt }
---
