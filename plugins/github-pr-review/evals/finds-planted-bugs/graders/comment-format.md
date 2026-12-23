---
type: regex
pattern: '^#+ Comments[ \t]*\n(?:(?:(?!^\*\*\d+\. \[|^\x60{3}|^#)[\s\S])*^\*\*\d+\. \[(?:(?:BLOCKING|IMPORTANT|SUGGESTION|QUESTION)\] [^\n]*\blines? \d+[^\n]*\n\s*\*{0,2}Why it matters:[^\n]+\n(?:(?!^\*\*\d+\. \[|^\x60{3}|^#)[\s\S])*?^\*{0,2}Suggested comment:\*{0,2}\s*^(?<a>\x60{3,})markdown\n(?:BLOCK|IMP|SUG|QUE): (?:(?!^\k<a>)[\s\S])*^\k<a>[ \t]*$|NIT\] [^\n]*\blines? \d+[^\n]*\n\s*^(?<b>\x60{3,})markdown\nNIT: (?:(?!^\k<b>)[\s\S])*^\k<b>[ \t]*$))+(?:(?!^\*\*\d+\. \[|^\x60{3}|^#)[\s\S])*(?=^#|$(?![\s\S]))'
flags: m
---
