# ai-pendrive — Output Rationale History

> **Note:** All documentation and code in this project are purely AI-generated.

## 2026-12-27T03:05:00+05:30
- Kept `ARCHITECTURE.md` as the approved design baseline; only updated status and
  cross-referenced acceptance gates/open decisions so SPECIFICATION and ROADMAP
  own requirements/gates without conflicting duplication.
- Documented HANDBOOK commands as planned interface because no scripts exist yet.
- Left runtime/build directories empty with .gitkeep to establish structure
  without inventing untested implementation.

## 2026-12-27T04:45:00+05:30
- Kept `TOOLS-AND-APPLICATIONS.md` as the human/Markdown-readable catalog and `config/chooser/` as the selectable form/spreadsheet; documented they are not installed packages yet.
- Recorded VPN-over-Tor constraints honestly (TCP-capable transport only; WireGuard UDP cannot traverse Tor) and both layering directions as separate profiles.
- Documented VM disk placement only on already-mounted storage to preserve Rule 24 and user consent; no OS images bundled due to licensing/size.
- Left all runtime/build directories empty; only chooser generator scripts and documentation/assets exist so far.


## 2026-12-28T23:41:53+05:30
- Chose one `build-env/` definition plus `scripts/build/run-in-build-env.sh` wrapper instead of repeating inline container setup in each workflow; avoids drift between core and profile builds and makes snapshot refreshes a single reviewed change.
- Kept final image binary mirrors on normal Debian defaults while pinning bootstrap/chroot build mirrors to the snapshot; runtime apt remains usable while build inputs stay reproducible.
- Did not run a container or image build because workspace rules require explicit build execution consent; static validation only.
