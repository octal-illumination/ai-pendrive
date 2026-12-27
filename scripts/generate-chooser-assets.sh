#!/bin/bash
# Note: This code is purely AI-generated.
# Regenerate the application chooser HTML and XLSX from config/chooser/applications.csv.
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
python3 "$here/generate-chooser-html.py"
python3 "$here/generate-chooser-xlsx.py"
