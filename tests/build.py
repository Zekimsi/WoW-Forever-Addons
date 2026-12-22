"""Check the published Forever client build without changing any files."""
from pathlib import Path
import re
from subprocess import check_output

url = "https://wowfdb.com/zones/mount-hyjal/"
page = check_output(["curl", "-fsSL", "--max-time", "30", "--retry", "2", url], text=True)
found = re.search(r'client build\s+(\d+\.\d+\.\d+\.\d+)', page, re.I)
if not found:
    raise SystemExit("Cannot read the Forever build. Check the source manually.")
expected = Path("forever-build.txt").read_text().strip()
print("Baseline", expected, "Published", found[1])
if found[1] != expected:
    raise SystemExit("Forever build changed. Follow the patch review in README.md.")
