---
type: regex
pattern: '^stash \S+ On chase-overdue-invoices: longest overdue first$'
flags: m
target: { source: file, path: .stub/state.txt }
---
