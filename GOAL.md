# Goal

**Every Egyptian law in force, written as checked code next to its official text.** Every
article's structure and cross-references checked, and every rule that sets a number, a right
or a duty encoded.

## All at once

There are no stages. The list is the Court of Cassation's public index of legislation: 164,745
laws, decrees and decisions in its sitemaps (counted 14 December 2026, including texts since
amended or repealed). Agents work through all of it in parallel, and a text is taken as soon
as an official copy of it is available. A law whose only copy is behind a bot check waits
until a person opens it and saves it by hand.

Progress is one number: texts done out of the whole list. `goal.json` holds the goal and the
count.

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
