#!/usr/bin/env python3
# Note: This code is purely AI-generated.
"""Generate the standalone software group/category selection HTML."""
from __future__ import annotations

import html
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
CATALOG = ROOT / "config" / "chooser" / "software-catalog.json"
OUT = ROOT / "config" / "chooser" / "software-groups.html"


def esc(value: str) -> str:
    return html.escape(value or "", quote=True)


def render(catalog: dict) -> str:
    groups = []
    for group in catalog["groups"]:
        sections = []
        for cat in group["categories"]:
            rows = []
            for opt in cat["options"]:
                checked = " checked" if opt.get("default") else ""
                repos = opt.get("repos") or []
                repo_badges = "".join(
                    f"<span class='repo'>{esc(r)}</span>" for r in repos
                )
                pkgs = ", ".join(opt.get("packages") or []) or "no extra packages"
                rows.append(
                    "<tr><td><input type='checkbox' class='pick' "
                    f"data-option='{esc(opt['id'])}'"
                    f"{checked}></td>"
                    f"<td><strong>{esc(opt['name'])}</strong>"
                    f"<div class='desc'>{esc(opt.get('description', ''))}</div>"
                    f"<div class='pkgs'>{esc(pkgs)}</div>{repo_badges}</td></tr>"
                )
            sections.append(
                f"<h3>{esc(cat['name'])}</h3>"
                f"<p class='desc'>{esc(cat.get('description', ''))}</p>"
                "<table><tbody>" + "\n".join(rows) + "</tbody></table>"
            )
        groups.append(
            f"<section><h2>{esc(group['name'])}</h2>"
            f"<p class='desc'>{esc(group.get('description', ''))}</p>"
            + "\n".join(sections)
            + "</section>"
        )
    data = json.dumps(catalog, separators=(",", ":")).replace("</", "<\\/")
    return f"""<!DOCTYPE html>
<!-- Note: This file is purely AI-generated. -->
<html lang="en"><head><meta charset="utf-8">
<title>AI Pendrive Software Selection</title>
<style>
body{{font-family:system-ui,sans-serif;margin:1.5rem;text-align:left;max-width:none;color:#181818}}
h1{{font-size:1.5rem}}h2{{margin-top:2rem;border-bottom:2px solid #333;padding-bottom:.2rem}}
h3{{margin-top:1.2rem}}section{{margin-bottom:1.5rem}}
table{{border-collapse:collapse;width:100%;margin-bottom:.8rem}}
td,th{{border:1px solid #999;padding:.4rem;vertical-align:top}}
td:first-child{{width:2.2rem;text-align:center}}
.desc{{color:#333;font-size:.92rem;margin:.15rem 0}}
.pkgs{{font-family:monospace;font-size:.82rem;color:#444;margin-top:.2rem}}
.repo{{display:inline-block;background:#eef3ff;border:1px solid #7a9bd6;padding:.1rem .35rem;margin:.25rem .25rem 0 0;font-size:.78rem}}
.bar{{position:sticky;top:0;background:#fff;border-bottom:2px solid #333;padding:.7rem 0;z-index:2}}
button{{font-size:.95rem;padding:.45rem .7rem;margin-right:.4rem;cursor:pointer}}
#msg{{font-weight:600;margin-left:.5rem}}.note{{max-width:95ch}}
</style></head><body>
<h1>AI Pendrive — Software Groups &amp; Categories</h1>
<p class="note">Tick the software options you want included in the ISO, then press
<strong>Save software-selection.json</strong>. Save the file as
<code>config/software-selection.json</code> in the ai-pendrive repository (or
copy the downloaded file there). The build processes that JSON and includes
<em>only the selected optional software packages</em>. Core live-boot, kernel,
hardware firmware, storage/encryption, installer launcher, logging/space limits,
and the ai-* support commands are always included.</p>
<div class="bar">
<button id="save" type="button">Save software-selection.json</button>
<button id="download" type="button">Download JSON</button>
<button id="reset" type="button">Reset defaults</button>
<button id="all" type="button">Select all</button>
<span id="msg"></span>
</div>
<main>{''.join(groups)}</main>
<script id="catalog" type="application/json">{data}</script>
<script>
const CATALOG = JSON.parse(document.getElementById('catalog').textContent);
const msg = document.getElementById('msg');
const picks = () => [...document.querySelectorAll('input.pick')];
function selection() {{
  const byCat = {{}}, packages = [], repos = [], selected = [];
  const maps = {{}};
  CATALOG.groups.forEach(g => g.categories.forEach(c => c.options.forEach(o => maps[o.id] = {{c: c.id, o}})));
  picks().filter(p => p.checked).forEach(p => {{
    const id = p.dataset.option, m = maps[id]; if (!m) return;
    selected.push(id);
    (byCat[m.c] = byCat[m.c] || []).push(id);
    (m.o.packages || []).forEach(x => {{ if (!packages.includes(x)) packages.push(x); }});
    (m.o.repos || []).forEach(x => {{ if (!repos.includes(x)) repos.push(x); }});
  }});
  return {{version: 1, generated_by: 'config/chooser/software-groups.html',
    selected_options: selected, selected_by_category: byCat,
    packages: packages, repositories: repos}};
}}
function update() {{ msg.textContent = selection().selected_options.length + ' options selected'; }}
picks().forEach(p => p.addEventListener('change', update));
document.getElementById('reset').onclick = () => {{
  CATALOG.groups.forEach(g => g.categories.forEach(c => c.options.forEach(o => {{
    const el = document.querySelector("input[data-option='" + o.id + "']");
    if (el) el.checked = !!o.default;
  }})));
  update();
}};
document.getElementById('all').onclick = () => {{ picks().forEach(p => p.checked = true); update(); }};
document.getElementById('download').onclick = () => {{
  const blob = new Blob([JSON.stringify(selection(), null, 2) + '\\n'], {{type: 'application/json'}});
  const a = document.createElement('a');
  a.href = URL.createObjectURL(blob); a.download = 'software-selection.json'; a.click();
  URL.revokeObjectURL(a.href); msg.textContent = 'Downloaded software-selection.json';
}};
document.getElementById('save').onclick = async () => {{
  const text = JSON.stringify(selection(), null, 2) + '\\n';
  if (window.showSaveFilePicker) {{
    try {{
      const handle = await window.showSaveFilePicker({{suggestedName: 'software-selection.json',
        types: [{{description: 'JSON', accept: {{'application/json': ['.json']}}}}]}});
      const w = await handle.createWritable(); await w.write(text); await w.close();
      msg.textContent = 'Saved ' + handle.name; return;
    }} catch (e) {{ if (e && e.name === 'AbortError') return; }}
  }}
  document.getElementById('download').click();
}}
update();
</script></body></html>
"""


def main() -> None:
    catalog = json.loads(CATALOG.read_text(encoding="utf-8"))
    OUT.write_text(render(catalog), encoding="utf-8")
    print(f"generated {OUT}")


if __name__ == "__main__":
    main()
