---
name: "ui-design"
description: "Design a product's visual UI that looks good on laptop and phone: rough concepts, reference research, clearly different directions, then a colour, type and component system, screen visuals and the one wording table. Builds on ux-design when it exists."
---

# UI Design

One skill for the visual design stage: research, explore, decide, systematise, check. UX (flows, structure, states, copy) comes from `ux-design`; this skill decides how it looks. The output is precise enough that `write-spec` can turn every screen and state into acceptance criteria.

The goal is a product people think looks good. A correct screen that reads as plain forms and lists has not met the bar.

**First, read Fox's design playbook** (`../fox/references/playbook-design.md`) and apply the entries that fit this stage.

Skip it for a change that reuses existing screens and the existing design system with no new visual decisions; say so. For a new feature in an existing product, reuse the design system and only add new components and states.

All output goes in `docs/designs/<slug>-ui/`.

## The bar for every screen
- **Laptop and phone are both first-class.** Design them together, with as much crossover as possible. Controls, spacing and layout must suit each device. Don't shrink a laptop screen onto a phone or stretch a phone screen across a laptop.
- **It looks designed.** For every plain list or form, ask what would make it read as this product: colour, grouping, scale, shape or imagery.
- **Colour is deliberate.** Say what colour does on each screen. Use the amount the brief asks for, and don't default to mostly neutral.
- **Every type size has a job.** Use as few sizes as you can. Name what each one is for, and use the same size for the same job. If you can't say why two sizes differ, make them the same.
- **Actions look like actions.** Navigation and buttons must look like controls you can press, not bare text. A new link in a menu or side panel gets the same treatment as its neighbours.
- **Small details are judgement calls.** Decide differences of a few pixels yourself, and don't take them to the user or a reviewer.
- **Say how strong each rule is.** Label every rule you cite as standard (a formal requirement, with its level), convention (a platform or design system says so), research (a study, with its date and size) or opinion. Never present a convention or an opinion as a requirement. For WCAG, always give the level: A, AA or AAA.

## 0. Start from what exists
- If `docs/designs/<slug>-ux/` exists, read it fully. Take users, flows, screens and states from it (its labels are placeholders). Don't re-ask what it answers and don't redesign flows; if a flow looks wrong, raise it with the user and update the UX docs first.
- If it doesn't exist and the change involves new flows, recommend running `ux-design` first. If the user declines, cover the basics in Round 1 below.
- Read the repo for an existing design system, tokens, component library and brand files, plus any project preferences about design.
- **Groundwork before drawing.** Before any direction in step 4 is drawn, run the standards check (2b) and the research (2, Mobbin first) and write `brief.md`. If you skip any of them, name what you skipped to the user before drawing. The `quick-design` pre-work below is exempt.
- If no direction has been chosen yet, start with `quick-design` in pre-work mode: 5 rough PNGs, then 3. Use what the user liked and disliked as input to the intake and research.

## 1. Intake
Ask in rounds, using the multiple-choice question tool when available (up to 4 questions per round, following the `me` skill's question rule: 3–4 genuinely different options, multi-select when choices can combine, "or add anything else" at the end). Skip anything already answered.

**Round 1: what and who** (only if no UX docs)
- What are we designing, for whom, and the one job the key screen must do

**Round 2: taste**
- Products the user thinks look great, from any industry, and ones they dislike
- Competitors to study, by name
- Where to search: their own files or screenshots; Mobbin (default when connected); competitor sites and app-store screenshots; other galleries like Page Flows, Refero, Land-book, Awwwards, Dribbble, Behance; or "you pick" (which means Mobbin first)

**Round 3: brand and feel**
- Existing brand assets: logo, colours, fonts, design system (or none)
- Three personality adjectives
- How much colour, and what it should do
- Light, dark, or both
- Density: airy, balanced, or compact
- Typography feel, imagery, icon style and amount of motion

**Round 4: constraints**
- Accessibility target (default WCAG 2.2 AA)
- Tech: component library and styling, any headless or native parts already in use, the oldest browsers to support, and anything that must be kept
- Screens in scope

Save to `brief.md`. Read it back in five lines and get a yes.

## 2. Research what looks good
Study at least 5 real products that show the same kind of screen as ours, such as a schedule, an admin list or a settings page. Include products from other industries.
- Search where the user said to. If a source needs a login, ask first; don't sign in on your own.
- **Mobbin first when it's connected:** use `search_screens` for the key screen types (e.g. "class schedule", "admin list", "settings") and `search_sections` for components and patterns (cards, filters, nav bars, empty states). Search for named competitors and for products in other industries. If ux-design already made a Mobbin collection for this project, start from it with `get_collection_contents`. If Mobbin isn't connected or has nothing relevant, use the other sources above and say which source each reference came from.
- Save the references you use to a Mobbin collection named after the project and stage (e.g. "<project> – UI references"), creating it if it doesn't exist, with a short comment on each item saying what we'll borrow from it.
- For each reference: link, screenshot or description, and specifically why it looks good: how it uses colour, type sizes, grouping, density, buttons and navigation. Note how it handles both laptop and phone.
- References are inspiration, not templates: never copy a layout wholesale, and never reuse logos, illustrations, brand names or copy.
- Write `research.md` with cited links and a synthesis: what we'll borrow, what would make ours stand out, and what to avoid.

## 2b. Standards check
Looks come from step 2. Rules come from here. Do this before any direction is drawn.
- Read `standards.md` beside this skill. If its "Last checked" date is over 12 months old, or the work uses a pattern it doesn't cover, fetch the named sources. Don't answer from memory.
- For each screen type in scope (list, table, form, settings, navigation), write what applies in `research.md` under "Standards": the rule, its label (standard, convention, research or opinion) and the link.
- List every decision already made that a standard touches, and say whether it passes, passes with a condition, or conflicts. Take any conflict to the user before step 4.
- If sources disagree, say so and show both. Don't pick one silently.

## 3. Principles
Write 3-5 visual principles specific to this product, each usable to settle a disagreement later. Add them to `brief.md`.

## 4. Explore clearly different directions
Create 3 directions that a person would call different at a glance. They must differ in at least three of: layout structure, role of colour, typography, density, shape language. A new palette on the same layout is not a new direction. One direction must be an unexpected option the user wouldn't have asked for.

For each:
- A name and a one-line mood
- Palette, type pairing, density and shape language (radius, borders, elevation)
- What this direction gives up, and what makes it better than the others
- A rough PNG of the key screen with realistic content, showing laptop and phone together

Before presenting, put the three side by side and ask: would someone notice the difference from across a room? If not, redo the closest two. Say which idea in each is new.

The user picks one or names what to mix. Record the decision and why. Build a self-contained HTML prototype in `directions/` only for the chosen direction.

### Test pages for picks
When the user picks from options on a page (boards, A/B/C, notes, a Pick button):
- **Name the options.** Each option button and caption shows the option's name, not only a letter. Letters restart on every board, so never refer to an option by its letter alone in chat.
- **One current page.** Keep one "current picks" page that shows only what is picked, on real screens. When a pick changes, redraw that page; don't add a new board beside the old one. Old boards live in the page's version history.
- **The Pick step can't be missed.** Until every board has a pick, the text the Pick button copies starts with "Not picked yet: boards …".
- **Look before showing.** Render each board or page and look at it at laptop and phone widths before showing it to the user. If it can't be looked at, say plainly that it was not looked at.
- **Keep the source as a file.** Write the page to a file in the working folder and publish from that file, so step 8 can render it.
- The second reviewer (Christine, as `sign-off` 0b says) sees each batch as it's picked, not everything at the end.

## 5. Palette
- Start from one brand hue (or the existing brand colour). Generate a 50-950 scale in OKLCH so steps are perceptually even.
- Neutrals: a grey scale tinted slightly towards the brand hue.
- Semantic colours: success, warning, danger, info, each with a scale and clearly distinct from the brand colour.
- Semantic tokens on top: background, surface, surface-raised, border, text, text-muted, primary, primary-hover, on-primary, focus-ring, and so on. Components use semantic tokens only.
- Set how much of each screen is colour from the brief, not from a fixed ratio.
- Dark mode, if in scope, is its own token set (not inverted), slightly desaturated, with elevation shown by lighter surfaces, not shadows. Follow the device by default and offer system, light and dark. Set `color-scheme` so native controls and scrollbars match. Check every screen in both modes, including images, dividers and QR codes.
- Verify contrast with code, not by eye, for text and control pairs in both modes. Body text at least 4.5:1; large text, icons and control borders at least 3:1; focus ring at least 3:1. Fix failures and record the table.

## 6. Design system
Write `design-system.md` plus tokens and CSS variables. Keep the repo's token format if it has one. If it has none, write `tokens.json` in the Design Tokens format (designtokens.org, version 2025.10: `$value`, `$type`, aliases in `{braces}`):
- Colour tokens, spacing, radius, elevation, motion, breakpoints, icon size and stroke
- A type table: each size, its job, and where it's used on laptop and phone
- Components in scope, each with every state: default, hover, focus-visible, active, disabled, loading, error, empty
- For each component, say how it gets built: **hand-built** on tokens (buttons, notices, headers, fields, chips, tables), **native** (`<dialog>` for sheets and modals, the Popover API for simple menus and hints), or a **headless primitive** from one library (menu with arrow keys, select with search, combobox, date picker). Choose native or headless whenever the hard part is keyboard and focus behaviour, not the look. Use the library already in the repo; if there is none, propose one and give its cost (size, lock-in, upkeep). Don't propose a styled library to a product that has its own design system. Check browser support on web.dev Baseline or MDN before relying on a native feature.
- Rules: sizes and targets from `standards.md` (44px tap targets on phone with an 8px gap, 24px the floor anywhere, inputs at 16px or more, focus ring 2px or more), focus always visible and never covered by a sticky bar, never colour alone for meaning, a tap alternative for anything dragged, truncation and wrapping behaviour. When a control looks smaller than its target (a 40px button in a dense row), say how the tap area reaches the target size.

## 7. Screens
Write `screens.md`: for every screen and state from the UX inventory (or your own if there's no UX doc), the visual layout at laptop and phone, components and tokens used. Refine the chosen prototype to cover the key screens and states.

## 7b. Wording, once
When the key screens have settled (the user has reacted to them and the layout is stable), make the one wording table: `docs/designs/<slug>-wording.md`, following `sign-off` step 3. List every word that carries the flow: navigation, titles, labels, buttons (verbs), empty states, errors (what happened, how to fix), confirmations, notifications and emails.
- Show it once, as the wording page in `sign-off` step 3 (numbers on the screens, words that change as the user picks), and get it signed off in one pass. Add rows later only for words that new screens need.
- If `docs/review-packs/usability/` exists, every row passes its `checklist.md` and `house-rules.md`. Tone follows the moment: no playfulness in errors, payments or anything about harm.
- Then apply the chosen words to every screen and say which screens changed.

## 7c. Comments on the design
Before acting on a comment on the canvas or a screen:
- Re-read the whole thread and the current version of that screen (it may have changed since).
- Make the change, then reply in the thread with exactly what changed and anything you didn't do, and why.
- If the user says they left comments you can't see, ask them to paste them or send each to you. Never guess what they said.

## 8. Check
- Render every key screen and look at screenshots of the actual pixels at laptop and phone widths, before showing them, from a local render of the source file. Checking widths by calculation, not by looking, doesn't count. If you couldn't look, say plainly that it wasn't looked at.
- Check each screen against "The bar for every screen". Fix anything that looks plain before showing it.
- Check the basics: one clear primary action per screen and it is filled, not an outline; busy buttons show a loading state; contrast table passes; every state designed; long content tested; generic AI tells avoided (default purple gradients, everything in centred cards, emoji as icons, identical stat tiles, decorative blobs).
- Check for patterns the research is against: navigation hidden behind a menu when it would fit, placeholder text used as a label, errors shown in a toast, carousels and sideways-scrolling rows of tabs or filters, a sheet opened from a sheet. Each one needs a stated reason or a fix.
- **Check every number against the code.** All sample figures come from one made-up set that adds up across every screen. For each figure or label that measures something, write in `screens.md` what it counts, from when to when, and the table or field it comes from. Drop any figure the app can't know.
- Run `review-design` on this folder (stage mode), with the screenshots, before the user sees them. Use two reviewers when the session has both models: Opus at high effort and Fable at low effort. Triage and apply fixes.
- Show the user the screenshots. Put any sample of a live screen they may not have seen next to its new version.
- **Say what isn't drawn.** Before asking the user to confirm a design, list every screen and state in scope as drawn in the chosen look or not drawn yet. Never ask for a yes while that list is missing.

## 9. Hand back
When all design stages are done, run `review-design` in design mode across all design folders. Any design doc made from this links `docs/designs/<slug>-ui/` (and `-ux/`), and its specs turn each screen state into Given/When/Then scenarios and acceptance criteria, including contrast and focus requirements.

Write the hand-back note (`fox` section 1, `lens: design`) and run `sign-off` with it. Sign-off shows the summary and asks which of Fox's next steps to take. Don't name the next skill yourself. When this skill ran as a step inside another skill, skip this: the outer skill hands back.

## Tell Glue (last step, every time)
When this skill finishes, before the final reply, run `add-to-glue` so Glue shows what happened. Don't ask first and don't skip it: a finished skill that Glue hasn't heard about counts as unfinished. If Glue can't be reached, say so in one line and carry on.

- Event: **Stage finished** for the epic, stage `ui-design`, linking `design-system.md` and the screens, once its review has passed.