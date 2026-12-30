---
type: regex
pattern: '^ledger is on main at feat: list (?:outstanding invoices|overdue invoices \(#31\))$'
flags: m
target: { source: file, path: .stub/state.txt }
---
