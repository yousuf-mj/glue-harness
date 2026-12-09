# Token meter

A Claude app mod that draws one thin dark bar above the prompt.

- **5-hour and weekly rings:** % used and time to reset. Green below 70%, amber from 70%, red from 90%. A tick marks an even pace through the window, and "▲N" appears when you are more than 5 points ahead of it.
- **Cold in:** a countdown to when the conversation's prompt cache goes cold, from the app's own expiry time (1 hour on a subscription, 5 minutes on API credits).
- **Keep warm:** a toggle that pings the session's prompt cache 30 seconds before it would expire (1 hour on a subscription, 5 minutes on API credits, as the app reports it), so your next turn reads the cache instead of rewriting it. It turns itself off after 60 minutes with no message, pauses at 95% of the 5-hour limit, and shows the estimated cost per ping and in total. It always starts off.

Install it from the harness marketplace: `claude plugin install token-meter@harness`. For development, load it with `claude --plugin-dir mods/token-meter`.

Spec: `specs/token-meter/005-token-meter.md`, `specs/token-meter/006-token-meter-costs.md`. Design: `docs/designs/token-meter-ui/`.

The warm-up estimate before the first ping (spec 006) is 12.5× (5-minute cache) or 20× (1-hour cache) the cache-read price table `CACHE_READ_PRICES` in `hooks/register.tsx`, copied from Anthropic's pricing page on 2026-12-01: update it when prices change or a new model ships.
