#!/usr/bin/env python3
"""Patch only the verified Office 12.0.1 bundle with the prior bind backport."""
import hashlib
import sys
from pathlib import Path

EXPECTED_SHA256 = "75436c450ece640163acfccf38a1a6f9193c34cf098e0048cb7de4f25e108d4c"
BEFORE = b'r="function"==typeof this.targets[e]?this.targets[e]():this.targets[e];var i='
AFTER = BEFORE.replace(b';var i=', b';if("parent"===e&&r===window)return;var i=')


def main():
    if len(sys.argv) != 3:
        raise SystemExit("Usage: python3 script/patch-richdocuments-self-postmessage.py INPUT OUTPUT")
    source = Path(sys.argv[1]).read_bytes()
    if hashlib.sha256(source).hexdigest() != EXPECTED_SHA256:
        raise SystemExit("Refusing unknown input hash; re-review the installed version first.")
    if source.count(BEFORE) != 1:
        raise SystemExit("Expected exactly one patch location.")
    patched = source.replace(BEFORE, AFTER, 1)
    with Path(sys.argv[2]).open("xb") as output:
        output.write(patched)
    print("Patched SHA-256:", hashlib.sha256(patched).hexdigest())


if __name__ == "__main__":
    main()
