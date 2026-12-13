#!/usr/bin/env python3
"""Turn an official copy into plain text, the same way every time.

    python3 tools/extract.py sources/labour/law-14-2025.pdf > sources/labour/official.txt

PDFs go through `pdftotext` (poppler). The State Information Service's constitution page is
read article by article. The text is then normalised: Unicode NFKC (which turns the
"presentation forms" that some PDFs use back into ordinary Arabic letters) and no invisible
direction marks. `tools/check.py` compares each article's text with this file word by word.
"""
from __future__ import annotations

import html
import re
import subprocess
import sys
import unicodedata


def clean(text: str) -> str:
    text = unicodedata.normalize("NFKC", text)
    return re.sub("[​-‏‪-‮⁦-⁩﻿]", "", text)


def pdf_text(path: str) -> str:
    out = subprocess.run(["pdftotext", "-q", path, "-"], capture_output=True, check=True).stdout
    return clean(out.decode("utf-8"))


def _strip(chunk: str) -> str:
    for _ in range(2):  # the page escapes its article HTML once more
        chunk = re.sub(r"<br\s*/?>|</p>|</h\d>|</div>|</li>", "\n", chunk)
        chunk = re.sub(r"<[^>]+>", " ", chunk)
        chunk = html.unescape(chunk)
    lines = (re.sub(r"\s+", " ", clean(line)).strip() for line in chunk.splitlines())
    return "\n".join(line for line in lines if line)


def sis_constitution(path: str) -> str:
    page = open(path, encoding="utf-8").read()
    parts = re.split(r"<h2 class=.header-top-bottom-line.>", page)[1:]
    out = []
    for part in parts:
        head, _, body = part.partition("</h2>")
        out.append(_strip(head) + "\n" + _strip(body.split("<footer")[0]))
    return "\n".join(out) + "\n"


def main(path: str) -> None:
    text = pdf_text(path) if path.endswith(".pdf") else sis_constitution(path)
    sys.stdout.write(text)


if __name__ == "__main__":
    main(sys.argv[1])
