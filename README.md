# Lean Egyptian Law

Egyptian law written as [Lean 4](https://lean-lang.org) code, next to the official text it
comes from. Lean accepts the code only if every claim made about it is proved, so anyone can
run the checks and see that the code says what the law says.

Read it alongside the official text at **[mizanmasr.com/law](https://mizanmasr.com/law/)**.

**This is not legal advice. The official text is the law.**

## What is here

| Law | Rules | Official copy |
| --- | --- | --- |
| Constitution of 2014, as amended in 2019: work, pay, social insurance, taxes, spending floors | 11 | State Information Service |
| Income Tax Law 91 of 2005, as amended by Law 7 of 2024: the salary tax | 4 | Official Gazette, via the Egyptian Tax Authority |
| Labour Law 14 of 2025: yearly raise, hours, leave, notice | 4 | Official Gazette, via the Ministry of Labour |
| Social Insurance and Pensions Law 148 of 2019: what employers, workers and the treasury pay in | 4 | National Organization for Social Insurance, transcribed from page images by two models |

The goal is every Egyptian law, decree and decision, all at once: [GOAL.md](GOAL.md).

## Run the checks

You need [elan](https://github.com/leanprover/elan) (it installs the Lean version in
`lean-toolchain`), Python 3, `pdftotext` (poppler) and, for the calculator, Node.

```sh
lake build              # Lean proves every theorem in EgLaw/
python3 tools/check.py  # quotes, numbers, sources and second-model agreement
python3 tools/check.py --export && node tools/test-calculator.mjs  # the calculator matches Lean
```

Both must pass on every commit (see `.github/workflows/check.yml`).

## Check one rule yourself

Take the paid-leave rule, `l-124`:

1. `rules/labour.json` has the record: the article, the rule in plain English and Arabic,
   the quote, and which numbers in the quote match which numbers in the code.
2. `sources/labour/law-14-2025-gazette.pdf` is the official copy. `sources/labour/source.json`
   says where it was downloaded and its SHA-256, so you can download it again and compare:
   `shasum -a 256 sources/labour/law-14-2025-gazette.pdf`.
3. Open the PDF at Article 124 and compare it with `sources/labour/articles/124.txt`.
4. Read `annualLeaveDays` in `EgLaw/Labour.lean`, and what is proved about it in
   `EgLaw/LabourChecks.lean`.
5. `verifications/labour/l-124.json` is what a model from another company said when it read
   the rule blind against the article.

## Layout

```
EgLaw/<Law>.lean        the rules as code
EgLaw/<Law>Checks.lean  what is proved about them
rules/<law>.json        one record per rule: article, plain words, quote, numbers, proofs
sources/<law>/          the official copy, its text (tools/extract.py), one file per article
sources/<law>/transcriptions/  where a copy's text can't be extracted: each page read from its
                        image by two models from different companies; they must match
verifications/<law>/    second-model verdicts (tools/judge.py)
examples/<law>.json     worked examples; check.py --export works them out with the Lean code
EgLaw/Payslip.lean      a month's pay, chaining the rules together
calculator/egypt-law.mjs  the same, for the browser; tools/test-calculator.mjs checks it gives
                        Lean's answers on every case check.py --export works out
goal.json               the goal and the size of the whole list
tools/check.py          the checks that are not Lean proofs, and the export for readers
```

## Limits

- The checks confirm that each quote is in the article text and that every word of the article
  text is in the official copy. They do not confirm word order in the copy; the second
  model's reading covers that.
- Where an official copy's text cannot be extracted (Law 148 of 2019), the article text comes
  from two models' separate transcriptions of the page image. They must match exactly, but a
  mistake both make the same way would not be caught; compare the page yourself.
- A rule encodes what its article says. Executive regulations, decrees and court rulings that
  change how an article is applied are not encoded unless a rule says so.

## License

The code is MIT. The texts of laws are not protected by copyright in Egypt (Law 82 of 2002,
Article 141).

## How a rule is checked

![Official copy, then article text, then Lean code, then the checks, then a second model, then mizanmasr.com. A failed check or a disagreement goes back to the code.](assets/method.svg)
