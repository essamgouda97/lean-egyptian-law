#!/usr/bin/env python3
"""Check every rule record against the official text and the Lean code, then export them.

    python3 tools/check.py            # check; exit 1 on any problem
    python3 tools/check.py --export   # check, then write export/rules.json for readers
    python3 tools/check.py --no-agreement   # while drafting: skip the second-model check

What is checked, for every rule in rules/*.json:
  - its article text exists in sources/<law>/articles/<article>.txt, and that law's
    source.json names an official copy with its address, fetch date and SHA-256;
  - where the copy's text cannot be extracted, each page used was transcribed from its image
    by two models from different companies, and their texts are the same;
  - its quote appears word for word in that article text;
  - every number written in the quote is listed in "numbers", each listed number's words
    are in the quote, and its code form is in the rule's Lean code;
  - the Lean definitions and theorems it names exist in the file it names;
  - a model from another vendor than the drafter's has read it blind and agreed with every
    field, and nothing it saw has changed since (verifications/, written by tools/judge.py).
Lean itself checks the proofs (`lake build`). Standard library only.
"""
from __future__ import annotations

import hashlib
from collections import Counter
import json
import pathlib
import re
import shutil
import subprocess
import sys
import tempfile

ROOT = pathlib.Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tools"))  # so judge.py imports even under python3 -I
KINDS = {"duty", "right", "prohibition", "permission", "power", "definition", "amount",
         "exemption", "penalty"}
OFFICIAL = {"government", "parliament", "court", "gazette"}
# vowel marks, dagger alif, tatweel, and private-use characters some PDF fonts use for vowel marks
HARAKAT = re.compile("[\u064B-\u065F\u0670\u0640\uE000-\uF8FF]")
DIGITS = str.maketrans("٠١٢٣٤٥٦٧٨٩۰۱۲۳۴۵۶۷۸۹", "01234567890123456789")
NUMBER = re.compile(r"\d+(?:[.,٫٬]\d+)*")
WORD = re.compile(r"[\u0621-\u064A\u0671-\u06D3]+|\d+")
DECL = re.compile(r"^(?:private\s+)?(?:def|theorem|abbrev|structure|inductive)\s+([^\s(:]+)")


def norm(text: str) -> str:
    """Compare texts without vowel marks, tatweel or differences in spacing and digits."""
    text = HARAKAT.sub("", text).translate(DIGITS)
    return re.sub(r"\s+", " ", text).strip()


def lean_blocks(path: pathlib.Path) -> dict[str, dict]:
    """Every top-level declaration in a Lean file: its name, lines and text with its doc comment.
    House style: no blank lines inside a declaration, so a block ends at the first blank line."""
    lines = path.read_text(encoding="utf-8").splitlines()
    blocks = {}
    for i, line in enumerate(lines):
        m = DECL.match(line)
        if not m:
            continue
        start = i
        if i and lines[i - 1].rstrip().endswith("-/"):
            start = i - 1
            while start > 0 and not lines[start].lstrip().startswith("/--"):
                start -= 1
        end = i
        while end + 1 < len(lines) and lines[end + 1].strip():
            end += 1
        blocks[m.group(1)] = {"start": start + 1, "end": end + 1,
                              "code": "\n".join(lines[start:end + 1])}
    return blocks


def words(text: str) -> list[str]:
    return WORD.findall(norm(text))


def check_copies(src_dir: pathlib.Path, source: dict, say) -> None:
    """The committed copy is the file that was fetched, its text is reproducible, and every word
    of every article transcription is in that text."""
    official = src_dir / "official.txt"
    if not official.exists():
        say("no official.txt (run tools/extract.py on the official copy)")
        return
    for copy in source.get("copies", []):
        f = src_dir / copy.get("file", "")
        if not copy.get("file") or not f.exists():
            say(f"official copy file {copy.get('file')} is missing")
            continue
        if hashlib.sha256(f.read_bytes()).hexdigest() != copy.get("sha256"):
            say(f"{copy['file']} does not match its recorded SHA-256")
        if copy.get("text") and (shutil.which("pdftotext") or not f.suffix == ".pdf"):
            fresh = subprocess.run([sys.executable, str(ROOT / "tools" / "extract.py"), str(f)],
                                   capture_output=True, text=True).stdout
            # poppler versions split a few stretched words differently, so ask for 99% of the words
            a, b = Counter(words(fresh)), Counter(words(official.read_text(encoding="utf-8")))
            if sum((a & b).values()) < 0.99 * max(sum(a.values()), sum(b.values())):
                say(f"official.txt does not have the words tools/extract.py finds in {copy['file']}")
        if copy.get("transcribed_pages"):
            check_transcriptions(src_dir, copy, official, say)
    known = set(words(official.read_text(encoding="utf-8")))
    for article in sorted((src_dir / "articles").glob("*.txt")):
        missing = [w for w in words(article.read_text(encoding="utf-8")) if w not in known]
        if missing:
            say(f"article {article.stem}: words not in the official copy: {' '.join(missing[:8])}")


def check_transcriptions(src_dir: pathlib.Path, copy: dict, official: pathlib.Path, say) -> None:
    """A copy whose text cannot be extracted is read from its page images instead. Each page
    needs transcriptions from two companies' models, made on their own, that say the same, and
    official.txt must be exactly those pages."""
    agreed = []
    for entry in copy["transcribed_pages"]:
        page = entry["page"]
        files = sorted((src_dir / "transcriptions").glob(f"page-{page:03d}.*.txt"))
        vendors = {f.name.split(".")[1] for f in files}
        texts = {norm(f.read_text(encoding="utf-8")) for f in files}
        if len(vendors) < 2:
            say(f"page {page} has transcriptions from {len(vendors)} model company, not two")
        elif len(texts) != 1:
            say(f"page {page}: the transcriptions are not the same")
        if files:
            agreed.append(files[0].read_text(encoding="utf-8"))
    if Counter(words("\n".join(agreed))) != Counter(words(official.read_text(encoding="utf-8"))):
        say("official.txt is not exactly the agreed transcribed pages")


def check_law(path: pathlib.Path, problems: list[str]) -> dict:
    law = json.loads(path.read_text(encoding="utf-8"))
    name = law["id"]
    say = lambda msg: problems.append(f"{path.name}: {msg}")
    src_dir = ROOT / "sources" / name
    try:
        source = json.loads((src_dir / "source.json").read_text(encoding="utf-8"))
    except FileNotFoundError:
        say("no sources/<law>/source.json")
        return law
    for copy in source.get("copies", []):
        for key in ("url", "publisher", "kind", "fetched_at", "sha256"):
            if not copy.get(key):
                say(f"source copy {copy.get('url', '?')} has no {key}")
        if copy.get("kind") not in OFFICIAL:
            say(f"source copy {copy.get('url')} is not an official kind: {copy.get('kind')}")
    if not source.get("copies"):
        say("no official copy listed")
    check_copies(src_dir, source, say)
    code_files = {f: lean_blocks(ROOT / f) for f in {law["lean_file"], law.get("checks_file", law["lean_file"])}
                  if (ROOT / f).exists()}
    if law["lean_file"] not in code_files:
        say(f"missing {law['lean_file']}")
        return law
    seen = set()
    for rule in law["rules"]:
        rid = rule["id"]
        if rid in seen:
            say(f"{rid}: duplicate id")
        seen.add(rid)
        if rule.get("kind") not in KINDS:
            say(f"{rid}: unknown kind {rule.get('kind')}")
        for key in ("title_en", "title_ar", "plain_en", "plain_ar", "quote", "article", "lean"):
            if not rule.get(key):
                say(f"{rid}: no {key}")
        article = src_dir / "articles" / f"{rule.get('article')}.txt"
        if not article.exists():
            say(f"{rid}: no article text {article.relative_to(ROOT)}")
            continue
        text = norm(article.read_text(encoding="utf-8"))
        quote = norm(rule.get("quote", ""))
        if quote not in text:
            say(f"{rid}: quote is not word for word in article {rule['article']}")
        code = "\n".join(code_files[law["lean_file"]].get(n, {}).get("code", "")
                         for n in rule.get("lean", []))
        for n in rule.get("lean", []):
            if n not in code_files[law["lean_file"]]:
                say(f"{rid}: no Lean declaration {n} in {law['lean_file']}")
        listed = rule.get("numbers", [])
        covered: set[str] = set()
        for num in listed:
            words = norm(num["text"])
            if words not in quote:
                say(f"{rid}: number words {num['text']!r} are not in the quote")
            if not re.search(rf"(?<![\w.]){re.escape(num['code'])}(?![\w.])", code):
                say(f"{rid}: number {num['code']} is not in the Lean code")
            covered.update(NUMBER.findall(words))
        covered.update(NUMBER.findall(norm(" ".join(rule.get("not_numbers", [])))))
        for found in NUMBER.findall(quote):
            if found not in covered:
                say(f"{rid}: the quote has the number {found}, which no listed number covers")
        checks = code_files.get(law.get("checks_file", law["lean_file"]), {})
        for proof in rule.get("proofs", []):
            if proof["lean"] not in checks:
                say(f"{rid}: no theorem {proof['lean']}")
    return law


def check_agreement(laws: list[dict], problems: list[str]) -> None:
    """Every rule needs a current verdict of full agreement from a model of another vendor."""
    from judge import packet  # judge imports this file, so import it late
    for law in laws:
        drafter = law.get("drafted_by", {}).get("vendor")
        for rule in law["rules"]:
            path = ROOT / "verifications" / law["id"] / f"{rule['id']}.json"
            runs = json.loads(path.read_text(encoding="utf-8")) if path.exists() else []
            _, fingerprint = packet(law, rule)
            if not any(r["agrees"] and r["fingerprint"] == fingerprint and r["vendor"] != drafter for r in runs):
                problems.append(f"{law['id']}: {rule['id']}: no current agreement from a second model "
                                f"(run tools/judge.py)")


def export(laws: list[dict]) -> dict:
    out = []
    for law in laws:
        code = lean_blocks(ROOT / law["lean_file"])
        checks = lean_blocks(ROOT / law.get("checks_file", law["lean_file"]))
        source = json.loads((ROOT / "sources" / law["id"] / "source.json").read_text(encoding="utf-8"))
        rules = []
        for rule in law["rules"]:
            parts = [dict(code[n], name=n) for n in rule["lean"]]
            path = ROOT / "verifications" / law["id"] / f"{rule['id']}.json"
            runs = json.loads(path.read_text(encoding="utf-8")) if path.exists() else []
            from judge import packet
            _, fingerprint = packet(law, rule)
            agreed = [{k: r[k] for k in ("harness", "vendor", "model", "date")} for r in runs
                      if r["agrees"] and r["fingerprint"] == fingerprint]
            rules.append({**rule, "file": law["lean_file"], "code": parts, "agreed": agreed[-1:],
                          "proofs": [dict(p, **{k: checks[p["lean"]][k] for k in ("start", "end", "code")},
                                          file=law.get("checks_file", law["lean_file"]))
                                     for p in rule.get("proofs", [])]})
        out.append({k: v for k, v in law.items() if k != "rules"} | {"source": source, "rules": rules})
    goal = json.loads((ROOT / "goal.json").read_text(encoding="utf-8"))
    return {"format": 2, "goal": goal, "laws": out}


UNITS = {"millimes", "days", "yesno", "permille"}


def check_examples(laws: list[dict], problems: list[str]) -> None:
    """Worked examples: each belongs to a rule, and every number in its label is in its input."""
    for law in laws:
        path = ROOT / "examples" / f"{law['id']}.json"
        examples = json.loads(path.read_text(encoding="utf-8")) if path.exists() else {}
        ids = {r["id"] for r in law["rules"]}
        for rid, items in examples.items():
            if rid not in ids:
                problems.append(f"examples/{law['id']}.json: no rule {rid}")
            for item in items:
                if item.get("unit") not in UNITS:
                    problems.append(f"{rid}: example {item.get('en')!r} has unknown unit {item.get('unit')}")
                inputs = set(re.findall(r"\d+", item["lean"]))
                for n in re.findall(r"\d[\d,]*", item["en"]):
                    if n.replace(",", "") not in inputs:
                        problems.append(f"{rid}: example {item['en']!r} says {n}, which is not in {item['lean']}")


def run_examples(laws: list[dict]) -> dict[str, list[dict]]:
    """Work out every example with the Lean code itself (lake env lean), so a page's examples
    are computed by the same definitions Lean checked, never typed by hand."""
    items = []
    for law in laws:
        path = ROOT / "examples" / f"{law['id']}.json"
        for rid, rule_items in (json.loads(path.read_text(encoding="utf-8")) if path.exists() else {}).items():
            items += [(rid, item) for item in rule_items]
    if not items:
        return {}
    lines = ["import EgLaw", "open EgLaw"]
    lines += [f'#eval IO.println s!"EX{i}={{{item["lean"]}}}"' for i, (_, item) in enumerate(items)]
    with tempfile.TemporaryDirectory() as tmp:
        script = pathlib.Path(tmp, "Examples.lean")
        script.write_text("\n".join(lines) + "\n", encoding="utf-8")
        result = subprocess.run(["lake", "env", "lean", str(script)], cwd=ROOT, capture_output=True, text=True,
                                timeout=600)
    found = dict(re.findall(r"^EX(\d+)=(.*)$", result.stdout, re.M))
    if result.returncode or len(found) != len(items):
        raise SystemExit("could not work out the examples with Lean:\n" + (result.stdout + result.stderr)[-2000:])
    out: dict[str, list[dict]] = {}
    for i, (rid, item) in enumerate(items):
        out.setdefault(rid, []).append(dict(item, result=found[str(i)].strip()))
    return out


# The browser calculator (calculator/egypt-law.mjs) must give Lean's answers on these cases.
CALC = {"tax": "EgLaw.IncomeTax.tax", "salaryTax": "EgLaw.IncomeTax.salaryTax",
        "totalRate": "EgLaw.SocialInsurance.totalRate", "contributionWageCap": "EgLaw.Payslip.contributionWageCap",
        **{f: f"EgLaw.Payslip.{f}" for f in ("workerContribution", "employerContribution", "monthlyTax",
                                               "takeHome", "minimumRaise", "leaveDays")}}


def calculator_cases() -> list[dict]:
    """Work out a grid of cases with the Lean code: every edge of the tax scale, the contribution
    cap and the seven-year rises, and ordinary wages in between."""
    wages = [0, 1, 999, 2700, 4999, 5000, 7000, 10000, 12345, 16699, 16700, 16701, 20000, 25000, 50001,
             55555, 58340, 100000, 250000, 1000000]
    years = [2019, 2020, 2026, 2027, 2028, 2029, 2030, 2033, 2034, 2055, 2060]
    cases = [(f, [y, w]) for f in ("workerContribution", "employerContribution", "monthlyTax", "takeHome",
                                   "minimumRaise") for y in years for w in wages]
    cases += [("tax", [n]) for n in (0, 9, 40000, 40009, 55000, 70010, 200000, 400005, 600000, 600010, 700000,
                                     700001, 800001, 900001, 1200000, 1200001, 5000000)]
    cases += [("salaryTax", [n]) for n in (0, 20000, 60000, 120000, 620010)]
    cases += [("totalRate", [n]) for n in (0, 6, 7, 13, 14, 34, 35, 70)]
    cases += [("contributionWageCap", [y]) for y in (2000, 2026, 2040)]
    cases += [("leaveDays", [fy, age]) for fy in (0, 1, 3, 9, 10, 30) for age in (20, 30, 50, 51)]
    lines = ["import EgLaw"] + [f'#eval IO.println s!"C{i}={{{CALC[f]} {" ".join(map(str, a))}}}"'
                                for i, (f, a) in enumerate(cases)]
    with tempfile.TemporaryDirectory() as tmp:
        script = pathlib.Path(tmp, "Cases.lean")
        script.write_text("\n".join(lines) + "\n", encoding="utf-8")
        result = subprocess.run(["lake", "env", "lean", str(script)], cwd=ROOT, capture_output=True, text=True,
                                timeout=600)
    found = dict(re.findall(r"^C(\d+)=(\d+)$", result.stdout, re.M))
    if result.returncode or len(found) != len(cases):
        raise SystemExit("could not work out the calculator cases with Lean:\n" + (result.stdout + result.stderr)[-2000:])
    return [{"fn": f, "args": a, "result": int(found[str(i)])} for i, (f, a) in enumerate(cases)]


def main() -> int:
    problems: list[str] = []
    laws = [check_law(p, problems) for p in sorted((ROOT / "rules").glob("*.json"))]
    check_examples(laws, problems)
    if not problems and "--no-agreement" not in sys.argv:
        check_agreement(laws, problems)
    for p in problems:
        print("problem:", p)
    n = sum(len(l["rules"]) for l in laws)
    print(f"{len(laws)} laws, {n} rules, {len(problems)} problems")
    if problems:
        return 1
    if "--export" in sys.argv:
        data = export(laws)
        worked = run_examples(laws)
        for law in data["laws"]:
            for rule in law["rules"]:
                rule["examples"] = worked.get(rule["id"], [])
        (ROOT / "export").mkdir(exist_ok=True)
        (ROOT / "export" / "rules.json").write_text(
            json.dumps(data, ensure_ascii=False, indent=1) + "\n", encoding="utf-8")
        (ROOT / "export" / "calculator-cases.json").write_text(json.dumps(calculator_cases()) + "\n", encoding="utf-8")
        shutil.copy(ROOT / "calculator" / "egypt-law.mjs", ROOT / "export" / "egypt-law.mjs")
        print("wrote export/rules.json, export/calculator-cases.json and export/egypt-law.mjs")
    return 0


if __name__ == "__main__":
    sys.exit(main())
