#!/usr/bin/env python3
# Note: This code is purely AI-generated.
"""Generate the offline application chooser HTML from applications.csv."""
from __future__ import annotations

import csv
import html
import json
from pathlib import Path

BASE = Path(__file__).resolve().parent.parent / "config" / "chooser"
CSV_PATH = BASE / "applications.csv"
HTML_PATH = BASE / "applications.html"
CUSTOM_ROWS = 5


def esc(value: str) -> str:
    return html.escape(value or "", quote=True)


def load_rows() -> list[dict[str, str]]:
    with CSV_PATH.open(newline="", encoding="utf-8") as handle:
        return list(csv.DictReader(handle))


def html_rows(rows: list[dict[str, str]]) -> str:
    out = []
    for row in rows:
        checked = " checked" if row["default"] == "yes" else ""
        out.append(
            f"<tr><td><input type='checkbox' class='pick'{checked}></td>"
            f"<td>{esc(row['application'])}</td><td>{esc(row['surface'])}</td>"
            f"<td>{esc(row['status'])}</td><td>{esc(row['notes'])}</td>"
            f"<td><input class='cname' value='{esc(row['custom_name'])}' placeholder='custom name'></td>"
            f"<td><input class='curl' value='{esc(row['custom_url'])}' placeholder='https://...'></td></tr>"
        )
    return "\n".join(out)


def custom_rows() -> str:
    return "\n".join(
        "<tr class='custom'><td><input type='checkbox' class='pick'></td>"
        "<td><em>Custom</em></td><td>Any</td><td>Custom</td><td>Enter app name and URL</td>"
        "<td><input class='cname' placeholder='custom name'></td>"
        "<td><input class='curl' placeholder='https://...'></td></tr>"
        for _ in range(CUSTOM_ROWS)
    )


def build_sections(rows: list[dict[str, str]]) -> str:
    head = ("<table><thead><tr><th>Use</th><th>Application</th><th>Surface</th>"
            "<th>Status</th><th>Notes</th><th>Custom name</th><th>Custom URL/link</th>"
            "</tr></thead><tbody>\n")
    parts = []
    for cat in dict.fromkeys(row["category"] for row in rows):
        subset = [r for r in rows if r["category"] == cat]
        parts.append(f"<h2>{esc(cat)}</h2>\n{head}{html_rows(subset)}\n</tbody></table>")
    parts.append(f"<h2>Custom applications (any category)</h2>\n{head}{custom_rows()}\n</tbody></table>")
    return "\n".join(parts)


STYLE = """<style>
body{font-family:system-ui,sans-serif;margin:1rem;text-align:left;max-width:none}
h1{font-size:1.4rem}h2{margin-top:1.6rem;font-size:1.1rem}
table{border-collapse:collapse;width:100%;margin-bottom:.5rem}
th,td{border:1px solid #999;padding:.25rem .35rem;vertical-align:top}
th{background:#eee}input.cname,input.curl{width:15rem;max-width:100%}
.bar{position:sticky;top:0;background:#fff;padding:.5rem 0;border-bottom:2px solid #333}
.note{max-width:75ch;color:#333}</style>"""

SCRIPT = """<script>
const rows = JSON.parse(document.getElementById('catalog').textContent);
const key = 'ai-pendrive-chooser-v1';
const msg = document.getElementById('msg');
function collect() {
  const out = [];
  document.querySelectorAll('tbody tr').forEach((tr, idx) => {
    const pick = tr.querySelector('.pick');
    const source = tr.classList.contains('custom') ? {} : rows[idx] || {};
    if (!pick || !pick.checked) return;
    out.push(Object.assign({}, source, {
      custom_name: tr.querySelector('.cname').value.trim(),
      custom_url: tr.querySelector('.curl').value.trim()
    }));
  });
  return out;
}
function restore() {
  try {
    const saved = JSON.parse(localStorage.getItem(key) || 'null');
    if (!saved) return;
    saved.forEach(item => {
      const idx = rows.findIndex(r => r.category === item.category && r.application === item.application);
      if (idx < 0) return;
      const tr = document.querySelectorAll('tbody tr')[idx];
      tr.querySelector('.pick').checked = true;
      tr.querySelector('.cname').value = item.custom_name || '';
      tr.querySelector('.curl').value = item.custom_url || '';
    });
    msg.textContent = 'Selection restored';
  } catch (e) { msg.textContent = 'Could not restore selection'; }
}
document.getElementById('save').onclick = () => {
  localStorage.setItem(key, JSON.stringify(collect()));
  msg.textContent = 'Selection saved locally';
};
document.getElementById('export').onclick = () => {
  const blob = new Blob([JSON.stringify(collect(), null, 2)], {type: 'application/json'});
  const a = document.createElement('a');
  a.href = URL.createObjectURL(blob);
  a.download = 'applications-selection.json';
  a.click();
  URL.revokeObjectURL(a.href);
  msg.textContent = 'Selection exported';
};
document.getElementById('reset').onclick = () => {
  localStorage.removeItem(key);
  msg.textContent = 'Saved selection cleared (reload to restore defaults)';
};
restore();
</script>"""


def main() -> None:
    rows = load_rows()
    catalog = esc(json.dumps(rows))
    doc = f"""<!doctype html>
<html lang="en"><head><meta charset="utf-8">
<title>Portable AI Workstation — Application Chooser</title>
{STYLE}</head><body>
<div class="bar"><button id="save">Save selection</button>
<button id="export">Export JSON</button> <button id="reset">Reset</button>
<span id="msg"></span></div>
<h1>Portable AI Workstation — Application Chooser</h1>
<p class="note">Offline form generated from applications.csv. Tick applications to
keep/install, edit custom name and URL/link boxes for drop-ins, then save or
export JSON. No network access is used. Config selector only; the image builder
and ai-chooser runtime are still to be implemented.</p>
<pre id="catalog" hidden>{catalog}</pre>
{build_sections(rows)}
{SCRIPT}</body></html>"""
    HTML_PATH.write_text(doc, encoding="utf-8")
    print(f"generated {HTML_PATH.name} from {len(rows)} rows")


if __name__ == "__main__":
    main()
