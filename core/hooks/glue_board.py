#!/usr/bin/env python3
# glue-scripts-version: 0.4.2
"""Write <glue-folder>/board.html: Owl's latest focus, the next step, a Today strip, and the open
inbox lines as to-dos by epic and priority, ideas and the Glue log (specs 031, 033).

Usage: glue_board.py <glue-folder>
For Glue without a board (`board: none`). Reads the folder with glue_status.py's rules,
writes only board.html, calls no network. Never fails: always exits 0.
"""
import html, json, os, re, sys
from datetime import datetime, timezone

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))  # -I leaves the script's folder off the path
try:
    import glue_status as gs
except Exception as e:  # Reported by main(), so a missing copy still exits 0 with one line.
    gs, GS_ERROR = None, e

FOLD_SHOW = 30
DATED_RE = re.compile(r"^(\d{4})-(\d{2})-(\d{2})(?!\d)\s*(?:·\s*)?(.*)$")
PRIO_RE = re.compile(r"^P([1-3])$")
EPIC_RE = re.compile(r"^epic:\s*(.+)$", re.I)
TAG_RE = re.compile(r"^\(([a-z][a-z-]*)\)\s*")
GLUE_TEXT_RE = re.compile(r"^(glue|glue-harness):", re.I)
FROM_JOURNAL_RE = re.compile(r"\(from journal\)\s*$", re.I)
MONTHS = "Jan Feb Mar Apr May Jun Jul Aug Sep Oct Nov Dec".split()
PILLS = {"active": "Active", "done": "Done", "parked": "Parked", "switched": "Switched"}
# The 12 epics from the 14 Dec 2026 workload page; any other name is shown as written.
EPICS = ["Career framework", "Engineering health", "Standardisations", "Tooling", "AI project usage",
         "Learn the products", "Onboarding guide", "MR review process", "Talks with people",
         "Techlog review", "Redline", "Glue"]
NO_EPIC = "No epic"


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


def parse_line(line, index):
    """One open inbox line -> kind (todo, idea, log), category, priority, epic, text and date (spec 033)."""
    text, day, key = line[2:].strip(), "", ""
    m = DATED_RE.match(text)
    if m and 1 <= int(m.group(2)) <= 12:
        y, mo, d, text = m.groups()
        day, key = "%d %s" % (int(d), MONTHS[int(mo) - 1]), "%s-%s-%s" % (y, mo, d)
    prio, epic, kept = None, None, []
    for seg in (x.strip() for x in text.split("·")):
        pm, em = PRIO_RE.match(seg), EPIC_RE.match(seg)
        if pm and prio is None:
            prio = int(pm.group(1))
        elif em and epic is None:
            name = em.group(1).strip()
            epic = next((e for e in EPICS if e.lower() == name.lower()), name)
        elif seg:
            kept.append(seg)
    text = " · ".join(kept)
    category = next((TAG_RE.match(seg).group(1) for seg in kept if TAG_RE.match(seg)), None)
    if category is None:
        category = "from journal" if FROM_JOURNAL_RE.search(text) else "other"
    tags = set(re.findall(r"\(([a-z][a-z-]*)\)", text))
    bare = kept[0] if kept else ""  # the text after the date and P segment
    while TAG_RE.match(bare):
        bare = TAG_RE.sub("", bare, count=1)
    if prio is not None or ("todo" in tags and not GLUE_TEXT_RE.match(bare)):
        kind = "todo"
    elif tags & {"idea", "parked"}:
        kind = "idea"
    else:
        kind = "log"
    return {"kind": kind, "category": category, "prio": prio, "epic": epic,
            "text": text, "day": day, "key": key, "index": index}


def newest_first(items):
    return sorted(items, key=lambda i: (i["key"], i["index"]), reverse=True)


def row(item, extra=""):
    date = '<span class="date">%s</span>' % esc(item["day"]) if item["day"] else ""
    pill = '<span class="prio p%d">P%d</span>' % (item["prio"], item["prio"]) if item["prio"] else ""
    return '<li class="row %s" data-cat="%s"%s><span class="dot"></span>%s<span class="text">%s</span>%s</li>' % (
        item["kind"], esc(item["category"]), extra, pill, esc(item["text"]), date)


def todos_section(todos):
    head = '<h2 class="label count" data-title="To do">To do · %d</h2>' % len(todos)
    if not todos:
        return head + '\n<p class="empty">No open to-dos</p>'
    groups = {}
    for t in todos:
        groups.setdefault(t["epic"] or NO_EPIC, []).append(t)
    best = lambda name: min(t["prio"] or 4 for t in groups[name])
    order = sorted((n for n in groups if n != NO_EPIC), key=lambda n: (best(n), n.lower()))
    order += [NO_EPIC] if NO_EPIC in groups else []
    out = [head]
    for name in order:
        # sorted() is stable, so newest first holds inside each priority.
        items = sorted(newest_first(groups[name]), key=lambda t: t["prio"] or 4)
        out.append('<div class="group">\n<h3 class="epic">%s</h3>\n<ul>\n%s\n</ul>\n</div>'
                   % (esc(name), "\n".join(row(t) for t in items)))
    return "\n".join(out)


def fold_section(title, cls, items):
    items = newest_first(items)
    head = '<summary class="label count %s-count" data-title="%s">%s · %d</summary>' % (cls, title, title, len(items))
    if not items:
        return '<details class="fold">\n%s\n<p class="empty">None</p>\n</details>' % head
    rows = [row(t, "" if i < FOLD_SHOW else ' data-over="1" hidden') for i, t in enumerate(items)]
    over = len(items) - FOLD_SHOW
    more = '<p class="more"%s>and %d more in inbox.md</p>' % (
        "" if over > 0 else " hidden", max(0, over))
    return '<details class="fold">\n%s\n<ul>\n%s\n</ul>\n%s\n</details>' % (head, "\n".join(rows), more)


def filters_bar(items):
    counts = {}
    for t in items:
        counts[t["category"]] = counts.get(t["category"], 0) + 1
    boxes = "".join('<label><input type="checkbox" data-cat="%s" checked> %s · %d</label>' % (esc(c), esc(c), n)
                    for c, n in sorted(counts.items()))
    return ('<div class="filters">%s<button type="button" data-set="all">All</button>'
            '<button type="button" data-set="none">None</button></div>' % boxes)


def lists_html(glue):
    try:
        lines = gs.open_inbox_lines(glue)
    except OSError:
        lines = []
    items = [parse_line(l, i) for i, l in enumerate(lines)]
    of = lambda kind: [t for t in items if t["kind"] == kind]
    out = [filters_bar(items)] if items else []
    out += [todos_section(of("todo")), fold_section("Ideas", "idea", of("idea")),
            fold_section("Glue log", "log", of("log"))]
    return "\n".join(out)


def hhmm(value):
    """Calendar times are wall-clock and shown as written: the first HH:MM in the value."""
    m = re.search(r"\d{2}:\d{2}", str(value or ""))
    return m.group(0) if m else "?"


def today_html(glue, now):
    day = gs.today_london()
    try:
        with open(os.path.join(glue, "owl", "today.json"), encoding="utf-8") as f:
            data = json.load(f)
    except (OSError, ValueError):
        data = None
    out = ['<h2 class="label">Today</h2>', '<div class="today">']
    if isinstance(data, dict) and str(data.get("date")) == day:
        slots = [(hhmm(m.get("start")), '<li class="meeting">%s–%s %s</li>' % (
                    esc(hhmm(m.get("start"))), esc(hhmm(m.get("end"))), esc(m.get("subject") or "")))
                 for m in data.get("meetings") or [] if isinstance(m, dict)]
        slots += [(hhmm(g.get("start")), '<li class="free">%s–%s free</li>' % (
                    esc(hhmm(g.get("start"))), esc(hhmm(g.get("end")))))
                  for g in data.get("free") or [] if isinstance(g, dict)]
        cal = "\n".join(h for _k, h in sorted(slots, key=lambda x: x[0])) or '<li class="empty">No meetings</li>'
        plan = [p for p in data.get("plan") or [] if isinstance(p, dict)][:3]
        plan_rows = "\n".join('<li class="plan%s"><span class="tick">%s</span>%s</li>' % (
            " done" if p.get("done") else "", "✓" if p.get("done") else "○", esc(p.get("text") or ""))
            for p in plan) or '<li class="empty">No plan items</li>'
        out.append('<div><h3 class="sub">Calendar</h3>\n<ul>\n%s\n</ul></div>' % cal)
        out.append('<div><h3 class="sub">Plan</h3>\n<ul>\n%s\n</ul></div>' % plan_rows)
    else:
        out.append('<div><p class="empty">No plan for today</p></div>')
    out.append('<div><h3 class="sub">Focus</h3>\n%s</div>' % focus_log(glue, day, now))
    out.append("</div>")
    return "\n".join(out)


def focus_log(glue, day, now):
    folder = os.path.join(glue, "owl")
    try:
        names = sorted(os.listdir(folder))
    except OSError:
        names = []
    recs = []
    for name in names:
        m = gs.FOCUS_RE.match(name)
        if m and m.group(1) == day:
            try:
                recs.append(gs.load_focus(os.path.join(folder, name)))
            except Exception:
                pass  # An unreadable record is left out; glue_status.py reports it.
    if not recs:
        return '<p class="empty">No focus yet today</p>'
    rows = []
    for f in sorted(recs, key=lambda d: parse_time(d.get("startedAt")) or datetime.max.replace(tzinfo=timezone.utc)):
        status = str(f.get("status") or "unknown").lower()
        start, checked = parse_time(f.get("startedAt")), parse_time(f.get("checkedAt"))
        end = now if status == "active" or checked is None else checked
        used = minutes(start, end) if start else 0
        try:
            budget = int(float(f.get("budget")))
        except (TypeError, ValueError, OverflowError):
            budget = 0
        spent = "%d of %d min" % (used, budget) if budget > 0 else "%d min" % used
        rows.append('<li class="flog"><span class="ftext">%s</span> <span class="pill pill-%s">%s</span> '
                    '<span class="fmin">%s</span></li>' % (
                        esc(f.get("focus")), esc(status), esc(PILLS.get(status, status.capitalize())), esc(spent)))
    return "<ul>\n%s\n</ul>" % "\n".join(rows)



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
.row{display:flex;align-items:baseline;gap:12px;padding:10px 0;border-bottom:1px solid #e6e4dd}
.row[hidden],.group[hidden],.more[hidden]{display:none}
.prio{flex:none;padding:0 8px;border-radius:999px;font-size:12px;font-weight:700;color:#1c1b1f}
.p1{background:#f2a09b}.p2{background:#f5cf8a}.p3{background:#c9dcf5}
.epic{font-size:14px;margin:16px 0 2px}
.group:first-of-type .epic{margin-top:4px}
.fold{margin-top:18px}
.fold summary{cursor:pointer}
.filters{display:flex;flex-wrap:wrap;gap:6px 14px;align-items:center;margin:0 0 14px;font-size:13px;color:#4a494f}
.filters label{white-space:nowrap}
.filters button{font:inherit;font-size:12px;padding:2px 10px;border:1px solid #d8d6cf;border-radius:6px;background:#f3f2ee;cursor:pointer}
.todaycard{margin-bottom:18px}
.today{display:grid;grid-template-columns:repeat(3,1fr);gap:18px}
.sub{font-size:13px;margin:0 0 6px;color:#4a494f}
.today li{padding:3px 0;overflow-wrap:anywhere}
.free{color:#2f7d3f}
.tick{display:inline-block;width:18px;color:#6b6a70}
.plan.done{color:#6b6a70;text-decoration:line-through}
.plan.done .tick{color:#2f7d3f;text-decoration:none}
.dot{flex:none;width:8px;height:8px;border-radius:50%;background:#8d8c93;position:relative;top:-1px}
.text{flex:1;overflow-wrap:anywhere}
.date{flex:none;color:#6b6a70;font-size:13px}
.more{margin:12px 0 0;color:#6b6a70;font-size:13px}
@media (max-width:800px){main{padding:20px}.cols,.today{grid-template-columns:1fr}}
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

# Category filters (spec 033): show or hide lines only; the choice is kept in this browser's storage.
FILTER = """
(function(){
  var bar=document.querySelector('.filters'); if(!bar) return;
  var KEY='glue-board-unticked', boxes=[].slice.call(bar.querySelectorAll('input[data-cat]'));
  var off=[]; try{off=JSON.parse(localStorage.getItem(KEY)||'[]');}catch(e){} if(!Array.isArray(off)) off=[];
  boxes.forEach(function(b){b.checked=off.indexOf(b.getAttribute('data-cat'))<0;});
  function on(cat){for(var i=0;i<boxes.length;i++){if(boxes[i].getAttribute('data-cat')===cat)return boxes[i].checked;}return true;}
  function apply(){
    var rows=[].slice.call(document.querySelectorAll('li[data-cat]'));
    var tc=document.querySelector('h2.count'), todo=0;
    rows.forEach(function(r){if(r.classList.contains('todo')){r.hidden=!on(r.getAttribute('data-cat'));if(!r.hidden)todo++;}});
    if(tc) tc.textContent=tc.getAttribute('data-title')+' \\u00b7 '+todo;
    [].forEach.call(document.querySelectorAll('.group'),function(g){g.hidden=!g.querySelector('li:not([hidden])');});
    [].forEach.call(document.querySelectorAll('details.fold'),function(d){
      var shown=0, over=0;
      [].forEach.call(d.querySelectorAll('li[data-cat]'),function(r){
        var keep=on(r.getAttribute('data-cat'));
        if(keep){shown++;} r.hidden=!keep||shown>%d; if(keep&&shown>%d) over++;
      });
      var n=d.querySelector('summary.count'); if(n) n.textContent=n.getAttribute('data-title')+' \\u00b7 '+shown;
      var m=d.querySelector('.more'); if(m){m.hidden=over<1;m.textContent='and '+over+' more in inbox.md';}
    });
  }
  // Save only when the user changes a filter: Chrome can read a file:// page's storage as empty after a reload, and saving on load would then wipe the choice.
  function changed(){
    apply();
    off=boxes.filter(function(b){return !b.checked;}).map(function(b){return b.getAttribute('data-cat');});
    try{localStorage.setItem(KEY,JSON.stringify(off));}catch(e){}
  }
  boxes.forEach(function(b){b.addEventListener('change',changed);});
  [].forEach.call(bar.querySelectorAll('button[data-set]'),function(btn){
    btn.addEventListener('click',function(){var all=btn.getAttribute('data-set')==='all';boxes.forEach(function(b){b.checked=all;});changed();});
  });
  apply();
})();
""" % (FOLD_SHOW, FOLD_SHOW)


def page(glue, now):
    local = london(now)
    updated = "Updated %s · %s %d %s" % (local.strftime("%H:%M"), local.strftime("%a"), local.day, MONTHS[local.month - 1])
    parts = []
    for build in (lambda: focus_html(glue, now), lambda: next_html(glue), lambda: today_html(glue, now),
                  lambda: lists_html(glue)):
        try:
            parts.append(build())
        except Exception as e:  # One broken section must not stop the page.
            parts.append('<p class="empty">Couldn\'t read this part: %s</p>' % esc(e))
    focus, nxt, today, lists = parts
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
<section class="card light todaycard">
%s
</section>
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
<script>%s%s</script>
</body>
</html>
""" % (CSS, esc(updated), today, focus, nxt, lists, TICK, FILTER)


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
