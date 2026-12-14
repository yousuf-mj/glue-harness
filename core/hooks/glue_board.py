#!/usr/bin/env python3
# glue-scripts-version: 0.4.0
"""Write <glue-folder>/board.html: Owl's latest focus, the next step and the open to-dos (spec 031).

Usage: glue_board.py <glue-folder>
For Glue without a board (`board: none`). Reads the folder with glue_status.py's rules,
writes only board.html, calls no network. Never fails: always exits 0.
"""
import html, os, re, sys
from datetime import datetime, timezone

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))  # -I leaves the script's folder off the path
try:
    import glue_status as gs
except Exception as e:  # Reported by main(), so a missing copy still exits 0 with one line.
    gs, GS_ERROR = None, e

TODO_SHOW = 15
DATED_RE = re.compile(r"^(\d{4})-(\d{2})-(\d{2})\s*·\s*(.*)$")
MONTHS = "Jan Feb Mar Apr May Jun Jul Aug Sep Oct Nov Dec".split()
PILLS = {"active": "Active", "done": "Done", "parked": "Parked", "switched": "Switched"}


def esc(value):
    return html.escape(str(value), quote=True)


def london(dt):
    try:
        from zoneinfo import ZoneInfo
        return dt.astimezone(ZoneInfo("Europe/London"))
    except Exception:
        return dt


def parse_time(value):
    try:
        dt = datetime.fromisoformat(str(value).replace("Z", "+00:00"))
    except (TypeError, ValueError):
        return None
    return dt if dt.tzinfo else dt.replace(tzinfo=timezone.utc)


def minutes(start, end):
    return max(0, int((end - start).total_seconds() // 60))


def todo_row(line):
    text, day = line[2:].strip(), ""
    m = DATED_RE.match(text)
    if m:
        y, mo, d, rest = m.groups()
        if 1 <= int(mo) <= 12:
            text, day = rest, "%d %s" % (int(d), MONTHS[int(mo) - 1])
    date = '<span class="date">%s</span>' % esc(day) if day else ""
    return '<li class="todo"><span class="dot"></span><span class="text">%s</span>%s</li>' % (esc(text), date)


def todos_html(glue):
    try:
        lines = gs.open_inbox_lines(glue)
    except OSError:
        lines = []
    n = len(lines)
    if not n:
        return '<h2 class="label">To do</h2>\n<p class="empty">No open to-dos</p>'
    rows = "\n".join(todo_row(l) for l in reversed(lines[-TODO_SHOW:]))
    more = '\n<p class="more">and %d more in inbox.md</p>' % (n - TODO_SHOW) if n > TODO_SHOW else ""
    return '<h2 class="label">To do · %d open</h2>\n<ul>\n%s\n</ul>%s' % (n, rows, more)


def focus_html(glue, now):
    f, _bad, _found = gs.latest_focus(glue)
    if f is None:
        return '<h2 class="label">Focus</h2>\n<p class="empty">No focus set</p>'
    status = str(f.get("status") or "unknown").lower()
    pill = PILLS.get(status, status.capitalize())
    start, checked = parse_time(f.get("startedAt")), parse_time(f.get("checkedAt"))
    try:
        budget = int(float(f.get("budget")))
    except (TypeError, ValueError, OverflowError):
        budget = None
    if budget is not None and budget < 1:
        budget = None
    end = now if status == "active" or checked is None else checked
    used = minutes(start, end) if start else 0
    started = london(start).strftime("%H:%M") if start else "?"
    # The script on the page recomputes `used` each minute for an active focus.
    attrs = ' data-active="1" data-started="%s"' % esc(start.isoformat()) if status == "active" and start else ""
    budget_attr = ' data-budget="%d"' % budget if budget else ""
    of = " of %d min" % budget if budget else " min"
    out = ['<div class="clock"%s%s>' % (attrs, budget_attr),
           '<h2 class="label">Focus <span class="pill pill-%s">%s</span></h2>' % (esc(status), esc(pill)),
           '<p class="focus">%s</p>' % esc(f.get("focus")),
           '<p class="time"><span class="used">%d</span><span class="of">%s</span></p>' % (used, esc(of))]
    if budget:
        ratio = used / budget
        tone = "green" if ratio < 1 else ("amber" if ratio <= 1.5 else "red")
        left = budget - used
        rest = "%d min left" % left if left >= 0 else "%d min over" % -left
        out.append('<div class="bar"><div class="fill %s" style="width:%d%%"></div></div>'
                   % (tone, min(100, round(ratio * 100))))
        out.append('<p class="meta">Started %s · <span class="rest">%s</span></p>' % (esc(started), rest))
    else:
        out.append('<p class="meta">Started %s</p>' % esc(started))
    if status != "active":
        out.append('<p class="outcome">Outcome: %s</p>' % esc(f.get("outcome") or "none"))
    out.append("</div>")
    return "\n".join(out)


def next_html(glue):
    h = gs.newest_handoff(glue)
    if h is None:
        body = '<p class="empty">No hand-off yet</p>'
    elif h.get("next"):
        body = '<p class="next">%s</p>' % esc(h["next"])
    else:  # Same words glue_status.py prints for this hand-off.
        body = '<p class="empty">%s</p>' % esc(h.get("error") or "not found in file")
    return '<h2 class="label">Next step</h2>\n' + body


CSS = """
*{box-sizing:border-box}
body{margin:0;background:#f3f2ee;color:#1c1b1f;font:15px/1.45 -apple-system,BlinkMacSystemFont,"Segoe UI",Roboto,Helvetica,Arial,sans-serif}
main{max-width:1200px;margin:0 auto;padding:40px}
header{display:flex;justify-content:space-between;align-items:baseline;margin-bottom:20px}
h1{font-size:26px;margin:0}
.updated{color:#6b6a70;font-size:13px}
.cols{display:grid;grid-template-columns:420px 1fr;gap:18px;align-items:start}
.card{border-radius:10px;padding:20px}
.dark{background:#1c1b1f;color:#fff}
.light{background:#fff;border:1px solid #d8d6cf}
.label{font-size:12px;letter-spacing:.08em;text-transform:uppercase;margin:0 0 8px;font-weight:700;color:#6b6a70}
.dark .label{color:#c9c8cf}
.pill{display:inline-block;margin-left:4px;padding:1px 9px;border-radius:999px;font-size:12px;color:#1c1b1f;background:#c9c8cf}
.pill-active{background:#9be3a8}
.focus{font-size:22px;font-weight:700;line-height:1.25;margin:0 0 16px;overflow-wrap:anywhere}
.time{margin:0 0 6px}
.used{font-size:64px;font-weight:800;line-height:1}
.of{font-size:24px;color:#b3b2b9;margin-left:6px}
.bar{height:12px;border-radius:6px;background:#47464c;overflow:hidden;margin:10px 0 6px}
.fill{height:100%}
.green{background:#7ad88a}.amber{background:#f0b44c}.red{background:#e5625c}
.meta,.outcome{margin:0;font-size:13px;color:#c9c8cf}
.outcome{margin-top:6px}
.nextbox{border-top:1px dashed #5d5c63;margin-top:16px;padding-top:12px}
.next{margin:0;overflow-wrap:anywhere}
.empty{margin:0;color:#8d8c93}
ul{list-style:none;margin:0;padding:0}
.todo{display:flex;align-items:baseline;gap:12px;padding:10px 0;border-bottom:1px solid #e6e4dd}
.dot{flex:none;width:8px;height:8px;border-radius:50%;background:#8d8c93;position:relative;top:-1px}
.text{flex:1;overflow-wrap:anywhere}
.date{flex:none;color:#6b6a70;font-size:13px}
.more{margin:12px 0 0;color:#6b6a70;font-size:13px}
@media (max-width:800px){main{padding:20px}.cols{grid-template-columns:1fr}}
"""

# Keeps the minutes true between rewrites: recomputed from data-started and the laptop clock each minute.
TICK = """
(function(){
  var c=document.querySelector('.clock[data-active]'); if(!c) return;
  var start=Date.parse(c.getAttribute('data-started')), budget=parseInt(c.getAttribute('data-budget')||'0',10);
  function tick(){
    var used=Math.max(0,Math.floor((Date.now()-start)/60000));
    c.querySelector('.used').textContent=used;
    if(!budget) return;
    var r=used/budget, f=c.querySelector('.fill'), left=budget-used;
    f.className='fill '+(r<1?'green':(r<=1.5?'amber':'red'));
    f.style.width=Math.min(100,Math.round(r*100))+'%';
    c.querySelector('.rest').textContent=left>=0?left+' min left':(-left)+' min over';
  }
  tick(); setInterval(tick,60000);
})();
"""


def page(glue, now):
    local = london(now)
    updated = "Updated %s · %s %d %s" % (local.strftime("%H:%M"), local.strftime("%a"), local.day, MONTHS[local.month - 1])
    parts = []
    for build in (lambda: focus_html(glue, now), lambda: next_html(glue), lambda: todos_html(glue)):
        try:
            parts.append(build())
        except Exception as e:  # One broken section must not stop the page.
            parts.append('<p class="empty">Couldn\'t read this part: %s</p>' % esc(e))
    focus, nxt, todos = parts
    return """<!DOCTYPE html>
<html lang="en-GB">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<meta http-equiv="refresh" content="60">
<title>Glue</title>
<style>%s</style>
</head>
<body>
<main>
<header><h1>Glue</h1><span class="updated">%s</span></header>
<div class="cols">
<section class="card dark">
%s
<div class="nextbox">
%s
</div>
</section>
<section class="card light">
%s
</section>
</div>
</main>
<script>%s</script>
</body>
</html>
""" % (CSS, esc(updated), focus, nxt, todos, TICK)


def main(argv):
    if len(argv) < 2:
        print("Usage: glue_board.py <glue-folder>")
        return
    glue = argv[1]
    if not os.path.isdir(glue):
        print("Glue folder not found: " + glue)
        return
    if gs is None:
        print("Board not written: %s" % GS_ERROR)
        return
    target = os.path.join(glue, "board.html")
    try:
        text = page(glue, datetime.now(timezone.utc))
        tmp = target + ".tmp"
        with open(tmp, "w", encoding="utf-8") as f:
            f.write(text)
        os.replace(tmp, target)
    except Exception as e:
        try:
            os.remove(target + ".tmp")
        except OSError:
            pass
        print("Board not written: %s" % e)
        return
    print("Board written: " + target)


if __name__ == "__main__":
    try:
        main(sys.argv)
    except Exception as e:
        print("Board not written: %s" % e)
    sys.exit(0)
