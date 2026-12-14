#!/usr/bin/env python3
"""Ask a second model to read each rule against its article, blind, and keep its verdict.

    python3 tools/judge.py agy                    # every rule that has no current verdict from agy
    python3 tools/judge.py agy --law labour       # one law
    python3 tools/judge.py claude --rule l-124    # one rule, even if it already has a verdict

The judge sees the article's official text, the rule record and its Lean code, and nothing
about how the rule was drafted. It answers field by field. Verdicts go to
verifications/<law>/<rule>.json, keyed by a fingerprint of everything it saw, so a verdict
stops counting the moment the rule, the article or the code changes.

Harnesses are the agent command-line tools, used as they are signed in on your machine:
codex (OpenAI), agy (Antigravity, Google) and claude (Anthropic).
"""
from __future__ import annotations

import argparse
import datetime
import hashlib
import json
import pathlib
import re
import shutil
import subprocess
import sys
import tempfile

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
from check import ROOT, lean_blocks  # noqa: E402

VENDOR = {"codex": "openai", "agy": "google", "claude": "anthropic"}
FIELDS = ["kind", "title", "plain", "quote", "numbers", "code", "proofs"]
VERDICT = {"type": "string", "enum": ["ok", "wrong", "missing"]}
SCHEMA = {
    "type": "object",
    "properties": {
        "fields": {"type": "object", "properties": {f: VERDICT for f in FIELDS}, "required": FIELDS,
                   "additionalProperties": False},
        "problems": {"type": "array", "items": {"type": "string"}},
    },
    "required": ["fields", "problems"],
    "additionalProperties": False,
}

PROMPT = """You check one rule of Egyptian law that someone wrote as Lean 4 code.
Read the article's official Arabic text, then the rule record and its Lean code. Judge each field
on its own, strictly, against the article text only. Do not use outside knowledge of the law
except to read the Arabic correctly.

Fields:
- kind: is the kind (right, duty, prohibition, permission, power, definition, amount, exemption,
  penalty) what the article does?
- title: do title_en and title_ar name the rule fairly?
- plain: do plain_en and plain_ar say what the article says, without adding or dropping a
  condition that matters? Plain words are wanted; leaving out detail is fine if it is not wrong.
- quote: is the quote the right part of the article for this rule?
- numbers: does each listed number's code form mean the same as its words in the article
  (rates are in parts per thousand in the code, so 10% is 100)?
- code: does the Lean code compute or state exactly what the article says, for every input?
- proofs: does each proof's plain sentence say what its Lean theorem proves? "missing" only if
  a rule that computes a number has no proof at all. Rules that state a right, duty,
  prohibition or permission with no computation need no proof.

How to read the code: money is whole pounds and tax is whole millimes (1,000 to a pound);
rates are parts per thousand, so 3% is 30; subtraction on whole numbers stops at zero, which
is intended where a comment says so. A `Norm` records an article's rule in words. A field
`note_en` in the record lists parts of the article that the rule leaves out on purpose:
leaving those out is not wrong, but anything the rule does say must be right.

Answer "ok", "wrong" or "missing" for each field, and list every problem in plain words
(empty when all are ok).

ARTICLE {article} (official text):
{text}

RULE RECORD:
{record}

LEAN CODE ({file}):
{code}

PROOFS ({checks_file}):
{proofs}
"""


def packet(law: dict, rule: dict) -> tuple[str, str]:
    """The text the judge sees, and its fingerprint."""
    article = (ROOT / "sources" / law["id"] / "articles" / f"{rule['article']}.txt").read_text(encoding="utf-8")
    code = lean_blocks(ROOT / law["lean_file"])
    checks = lean_blocks(ROOT / law.get("checks_file", law["lean_file"]))
    record = {k: v for k, v in rule.items() if k not in ("drafted_by",)}
    text = PROMPT.format(
        article=rule["article"], text=article.strip(), record=json.dumps(record, ensure_ascii=False, indent=1),
        file=law["lean_file"], code="\n\n".join(code[n]["code"] for n in rule["lean"]),
        checks_file=law.get("checks_file", law["lean_file"]),
        proofs="\n\n".join(checks[p["lean"]]["code"] for p in rule.get("proofs", [])) or "(none)")
    return text, hashlib.sha256(text.encode("utf-8")).hexdigest()


def ask(harness: str, prompt: str) -> dict:
    binary = shutil.which(harness)
    if not binary:
        sys.exit(f"{harness} is not installed")
    with tempfile.TemporaryDirectory() as work:
        if harness == "codex":
            schema = pathlib.Path(work, "schema.json")
            schema.write_text(json.dumps(SCHEMA))
            last = pathlib.Path(work, "last.txt")
            subprocess.run([binary, "exec", "--skip-git-repo-check", "--sandbox", "read-only",
                            "--output-schema", str(schema), "-o", str(last), "-"],
                           input=prompt, text=True, capture_output=True, check=True, cwd=work, timeout=900)
            return json.loads(last.read_text())
        if harness == "agy":
            # agy reaches for a shell when it can; everything it needs is in the prompt
            prompt += "\nAnswer from the text above alone. Do not run commands or read files.\n"
            out = subprocess.run([binary, "-p", prompt, "--output-format", "json", "--json-schema",
                                  json.dumps(SCHEMA)], text=True, capture_output=True, check=True, cwd=work,
                                 timeout=900).stdout
            body = json.loads(out)
            return body.get("structured_output") or _json(body.get("response", ""))
        if harness == "claude":
            full = prompt + "\nReply with only a JSON object matching this schema:\n" + json.dumps(SCHEMA)
            out = subprocess.run([binary, "-p", full, "--output-format", "json", "--disallowedTools",
                                  "Bash,Edit,Write,WebFetch,WebSearch"], text=True, capture_output=True,
                                 check=True, cwd=work, timeout=900).stdout
            return _json(json.loads(out).get("result", ""))
    sys.exit(f"unknown harness {harness}")


def _json(text: str) -> dict:
    start, end = text.find("{"), text.rfind("}")
    return json.loads(text[start:end + 1])


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("harness", choices=sorted(VENDOR))
    parser.add_argument("--model", default="", help="the model name to record, if you know it")
    parser.add_argument("--law")
    parser.add_argument("--rule")
    args = parser.parse_args()
    for path in sorted((ROOT / "rules").glob("*.json")):
        law = json.loads(path.read_text(encoding="utf-8"))
        if args.law and law["id"] != args.law:
            continue
        for rule in law["rules"]:
            if args.rule and rule["id"] != args.rule:
                continue
            out = ROOT / "verifications" / law["id"] / f"{rule['id']}.json"
            runs = json.loads(out.read_text(encoding="utf-8")) if out.exists() else []
            prompt, fingerprint = packet(law, rule)
            if not args.rule and any(r["harness"] == args.harness and r["fingerprint"] == fingerprint for r in runs):
                continue
            verdict = ask(args.harness, prompt)
            agrees = all(v == "ok" for v in verdict["fields"].values())
            runs.append({"harness": args.harness, "vendor": VENDOR[args.harness], "model": args.model,
                         "date": datetime.date.today().isoformat(), "fingerprint": fingerprint,
                         "agrees": agrees, **verdict})
            out.parent.mkdir(parents=True, exist_ok=True)
            out.write_text(json.dumps(runs, ensure_ascii=False, indent=1) + "\n", encoding="utf-8")
            print(f"{rule['id']}: {'agrees' if agrees else 'disagrees: ' + '; '.join(verdict['problems'])}")


if __name__ == "__main__":
    main()
