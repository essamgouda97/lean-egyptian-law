# Goal

**Every Egyptian law in force, written as checked code next to its official text.** Every
article's structure and cross-references checked, and every rule that sets a number, a right
or a duty encoded.

## Stages

| Stage | Theme | Laws |
| --- | --- | --- |
| 1 | Your pay and your job | The Constitution's articles on work, pay, social insurance, taxes and spending floors; Income Tax Law 91 of 2005 (salary scale, personal exemption, rounding); Labour Law 14 of 2025 (yearly raise, hours, leave, notice). |
| 2 | Your pension and the rest of your job | Social Insurance Law 148 of 2019 and its executive regulations (your share, the wage limits); the rest of the Labour Law (end of service, compensation, fixed-term contracts); the Constitution's rights and freedoms chapter. |
| 3 | Your contracts, home and shopping | Civil Code 131 of 1948 (forming a contract, legal and maximum interest), the rent laws, VAT Law 67 of 2016, the stamp tax. |
| 4 | The shape of every law | Every law split into articles, with each reference to another article checked by Lean. Faults are listed, not fixed. |
| 5 | Everything else | Rules for the remaining laws and regulations, with dates, so a rule can be read as it stood on a given day. |

## When a law is done

1. **Official source.** An official copy (a ministry or authority, Parliament, a court, or the
   Official Gazette), recorded with its address, fetch date and SHA-256. Never a law firm or an
   aggregator. A site behind a bot check is not worked around; a person saves the copy and it
   is recorded as saved by hand.
2. **Encoded.** Each rule is Lean code plus a record: article, kind, plain statement in English
   and Arabic, and a verbatim quote.
3. **Checks pass.** `lake build` and `python3 tools/check.py`.
4. **Two models agree.** A model from another vendor than the drafter's read the rule blind and
   agreed with every field.
5. **Plain words.** One plain sentence per rule in English and Arabic.

## How it grows

Agents draft a rule from an article, the checks run, and a model from another vendor judges
it blind. Only a rule that passes the checks and has both models' agreement is proposed as a
pull request. A disagreement is set aside with its reasons and goes back to the next draft.
