# Design register

One row per screen. `current/` holds the one current design for each screen. Old versions are deleted; git history is the archive.

## Design system
- Token meter mod: `token-meter-ui/design-system.md`, `token-meter-ui/tokens.json` (dark-only tokens, contrast checked by `token-meter-ui/check_contrast.py`)

## Screens

| Screen | Area | File | Status | Spec / saga | Last checked | Note |
|---|---|---|---|---|---|---|
| Token meter bar (all states, laptop and phone) | Claude app (mod) | `current/claude-app/token-meter-bar.png` | 🟢 Live | spec 005 (`specs/token-meter/005-token-meter.md`), spec 006 (`specs/token-meter/006-token-meter-costs.md`) | 2026-11-27 | Spec 006: ping estimate and session cost (built 2026-12-01; screenshot still shows spec 005 until it is checked in the desktop app). Built in `mods/token-meter/`. Checked in the desktop app by Yousuf. Since 2026-11-27 it draws no strip of its own (takes the band's colour) and the button reads "Keep warm". Copy changed from the design: "Ping failed · retrying" (was "retrying in 1 min") and a new "waiting for your next reply" state. 2026-12-07: warm-up estimate ("~$X to warm up"), switch drawn as text inside the button so it is clickable, "Cold in" countdown, pings timed from the app's cache lifetime (PR #51); not yet checked in the desktop app. Working folder: `token-meter-ui/` |
| Work board page (laptop and narrow window) | Glue folder (`board: none`) | `glue-now-board-quick/chosen-work.png` | 🟡 Built, not yet opened on the work laptop | spec 031 (`specs/now-board/031-work-board-page.md`) | 2026-12-14 | Built by `core/hooks/glue_board.py`. Heading is `Glue`, not `Glue · Work`; to-dos show a dot, not a tick box (read-only page). |
| Glue board: Now strip (phone and laptop) | Glue board artifact (personal) | `glue-now-board-quick/chosen-personal.png` (P2) | 🟢 Live | spec 032 (`specs/now-board/032-board-now-strip.md`) | 2026-12-14 | Built as P2 without the "Waiting on you" tag; the last focus outcome replaces the Next line. Board version `1797267098-8e63`. The picture stays until a screenshot of the live board replaces it. |
| Work board (laptop and phone, light and dark) | Glue board artifact (work) | `work-board/laptop-light.png`, `work-board/phone-dark.png` | 🟢 Live | `docs/designs/work-board/notes.md` | 2026-12-15 | Page source `profiles/work/board/index.html`; board version `1797333608-014b`. Pictures are local renders with stand-in data, not the claude.ai viewer. |

## Not screen designs (left out of the register)
- `work-harness.md`: design doc for the harness
- `make-verify.md`: design doc for the make-verify generator (draft)
- `work-harness-shape/pitch.md`: shape pitch
