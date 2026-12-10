# UI standards: defaults and sources

Last checked: 9 Dec 2026. Re-check any line older than 12 months before relying on it.

Labels: S = standard (formal requirement). P = platform convention. R = research finding. O = opinion.

## Default numbers
| Item | Default | Floor | Label and source |
|---|---|---|---|
| Tap target, phone | 44px | 24px, or spaced so 24px circles don't overlap | 44 = WCAG 2.5.5 (AAA) and Apple; 24 = WCAG 2.5.8 (AA). S |
| Gap between targets | 8px | | Android. P |
| Pointer target, laptop | 32px | 24px | WCAG 2.5.8 (AA) floor. S. 32 is house choice. O |
| Body text | 16px | | Apple 17pt, Material 16sp, GOV.UK 19px. P |
| Small text | 13px | 11–12px | Apple 11pt minimum, Material 11–12sp. P. WCAG sets no minimum. 13 is house choice. O |
| Input text | 16px | 16px | iOS Safari zooms the page under 16px. P |
| Text contrast | 4.5:1 | 3:1 for large text (18pt, about 24px; or 14pt bold, about 18.7px) | WCAG 1.4.3 (AA). S |
| Control edges, icons, state marks | 3:1 | | WCAG 1.4.11 (AA). S |
| Focus ring | 2px or more, 3:1 change | visible | Visible = WCAG 2.4.7 (AA). Size = 2.4.13 (AAA). S |
| Narrowest layout | 320px, no sideways page scroll | | WCAG 1.4.10 (AA). Data tables exempt. S |
| Text zoom | Works at 200% | | WCAG 1.4.4 (AA). S |

## Rules with evidence
- Phone navigation: show up to 5 destinations; don't hide them all in a menu. Laptop: visible sidebar or top bar. R (NN/g 2016)
- Labels sit above fields. No placeholder as a label. R (NN/g), P (GOV.UK)
- Errors sit beside the field and stay until fixed. No toasts for errors. R (NN/g 2024)
- Don't use an outline button for the main action. R (NN/g 2017; CXL 2019, small)
- One main button per screen. P (Apple, Material, Carbon, GOV.UK, Primer)
- Sheets: short tasks, a Close button, never stacked. R (NN/g 2023), P (Apple)
- Tabs: selected tab marked two ways; no sideways-scrolling tab rows. R (NN/g 2024)
- Segmented control: 5 segments or fewer on a phone. P (Apple)
- Anything draggable has a tap alternative. S (WCAG 2.5.7, AA)
- Sticky bars never fully cover the focused item. S (WCAG 2.4.11, AA)
- Dark and light: follow the device by default; offer system, light and dark; set `color-scheme`. R (NN/g 2023), P (Chrome)

## Sources to consult (fetch, don't recall)
- W3C WCAG 2.2: w3.org/TR/WCAG22 and the Understanding pages
- W3C ARIA Authoring Practices Guide: w3.org/WAI/ARIA/apg
- Apple Human Interface Guidelines (add `.md` to a page URL for plain text)
- Material 3: m3.material.io needs JavaScript; use developer.android.com for the same guidance
- GOV.UK Design System: design-system.service.gov.uk
- Nielsen Norman Group articles; Baymard (mostly paywalled)
- web.dev Baseline and MDN for browser support
- Design Tokens format: designtokens.org
