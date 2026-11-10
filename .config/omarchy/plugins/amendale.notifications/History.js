// Read Omarchy's notification history and the center's own "cleared" state,
// and format timestamps.
//
// Since Omarchy 4.5 the notification service keeps its history as one file,
// ~/.local/state/omarchy/notifications/history.json: a JSON array, newest
// first, of every notification that left the screen in the last 24 hours
// (fields include key, app, summary, body, glyph, urgency, ts and closed_ts,
// both in seconds). The service owns that file -- it holds the list in memory
// and rewrites the file whole -- and offers no way to remove entries, so
// "clearing" is the center's own bookkeeping: a watermark for Clear all and a
// set of individually cleared entries, kept in a separate state file.
.pragma library

var RETENTION_SECONDS = 24 * 3600

function entryId(entry) {
  return String(entry.key || "") + "@" + String(entry.closed_ts || entry.ts || 0)
}

// { clearedBefore: seconds, cleared: { entryId: closed_ts } }
function parseState(text) {
  var state = { clearedBefore: 0, cleared: {} }
  var raw = String(text || "").trim()
  if (!raw) return state
  try {
    var read = JSON.parse(raw)
    if (read && typeof read === "object" && !Array.isArray(read)) {
      if (typeof read.clearedBefore === "number" && isFinite(read.clearedBefore)) state.clearedBefore = read.clearedBefore
      if (read.cleared && typeof read.cleared === "object" && !Array.isArray(read.cleared)) {
        for (var id in read.cleared) {
          var at = Number(read.cleared[id])
          if (isFinite(at)) state.cleared[id] = at
        }
      }
    }
  } catch (e) {
    // A corrupt state file just means nothing is cleared.
  }
  return state
}

// Drops cleared ids the service has itself forgotten (past retention, or
// already under the watermark), so the state file cannot grow without bound.
function pruneState(state, nowSeconds) {
  var cutoff = Math.max(state.clearedBefore, nowSeconds - RETENTION_SECONDS)
  var cleared = {}
  for (var id in state.cleared) if (state.cleared[id] > cutoff) cleared[id] = state.cleared[id]
  return { clearedBefore: state.clearedBefore, cleared: cleared }
}

function serialiseState(state) {
  return JSON.stringify({ clearedBefore: state.clearedBefore, cleared: state.cleared }) + "\n"
}

// The history rows still worth showing: inside the service's retention and
// not cleared here. Newest first, each with its `id` and `closedAt`.
function visibleRows(text, state, nowSeconds) {
  var out = []
  var raw = String(text || "").trim()
  if (!raw) return out
  var entries
  try { entries = JSON.parse(raw) } catch (e) { return out }   // caught mid-write
  if (!Array.isArray(entries)) return out
  var cutoff = nowSeconds - RETENTION_SECONDS
  for (var i = 0; i < entries.length; i++) {
    var entry = entries[i]
    if (!entry || typeof entry !== "object") continue
    var closedAt = Number(entry.closed_ts || entry.ts || 0)
    if (!(closedAt > cutoff) || closedAt <= state.clearedBefore) continue
    var id = entryId(entry)
    if (state.cleared[id] !== undefined) continue
    out.push({
      id: id,
      closedAt: closedAt,
      app: String(entry.app || ""),
      summary: String(entry.summary || ""),
      body: String(entry.body || ""),
      glyph: String(entry.glyph || ""),
      urgency: typeof entry.urgency === "number" ? entry.urgency : 1,
      timestamp: Number(entry.ts || closedAt) * 1000
    })
  }
  out.sort(function(a, b) { return b.closedAt - a.closedAt })
  return out
}

function relTime(ts, nowMs) {
  var delta = Math.max(0, nowMs - ts)
  var s = Math.floor(delta / 1000)
  if (s < 45) return "just now"
  var m = Math.floor(s / 60)
  if (m < 60) return m + "m ago"
  var h = Math.floor(m / 60)
  if (h < 24) return h + "h ago"
  var d = Math.floor(h / 24)
  if (d < 7) return d + "d ago"
  return new Date(ts).toLocaleDateString()
}
