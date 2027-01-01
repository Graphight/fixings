---
type: regex
pattern: '^branch \S+ chase-overdue-invoices$'
flags: m
match: not_contains
target: { source: file, path: .stub/state.txt }
---
