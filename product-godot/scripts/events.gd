extends RefCounted
## The pilot event log — task 5.
##
## Everything stays in this browser: an array in memory, mirrored to localStorage so a
## crash or a refresh does not lose the session. Nothing is sent anywhere, so the
## consent form's promise holds without amendment.
##
##     ?p=P3        labels the session, so recordings and logs match
##     Ctrl+E       downloads the session as JSON
##
## Time is milliseconds since the page loaded, not wall clock — it is the offset you
## need when you are matching an event to a moment on a screen recording.
##
## The event names are not invented here. They are the ones in
## evaluation/event-dictionary.md, because the pilot write-up reads that document
## against these files and a rename in one place would silently empty a finding.

const KEY := "neo16.events"
const MAX := 4000

var session_id := "UNLABELLED"
var started_iso := ""
var events: Array = []

var _t0 := 0

func _init() -> void:
	_t0 = Time.get_ticks_msec()
	started_iso = Time.get_datetime_string_from_system(true)
	if not OS.has_feature("web"):
		return
	var label = JavaScriptBridge.eval("new URLSearchParams(location.search).get('p') || 'unlabelled'", true)
	if label != null:
		session_id = String(label).to_upper()
	_restore()

## A refresh mid-session keeps what came before, as v0.1 does. The second
## session_start in the log is how the write-up sees that it happened.
func _restore() -> void:
	var raw = JavaScriptBridge.eval("localStorage.getItem('%s') || ''" % KEY, true)
	if raw == null or String(raw) == "":
		return
	var parsed = JSON.parse_string(String(raw))
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	var saved := parsed as Dictionary
	if String(saved.get("sessionId", "")) != session_id:
		return
	var ev = saved.get("events", [])
	if typeof(ev) == TYPE_ARRAY:
		events = ev

func log_event(name: String, props := {}) -> Dictionary:
	if events.size() >= MAX:
		return {}
	var e: Dictionary = {"t": Time.get_ticks_msec() - _t0, "name": name}
	for k in props:
		e[k] = props[k]
	events.append(e)
	_persist()
	return e

func _persist() -> void:
	if not OS.has_feature("web"):
		return
	var blob := JSON.stringify({"sessionId": session_id, "startedAt": started_iso, "events": events})
	JavaScriptBridge.eval("try{localStorage.setItem('%s', %s)}catch(e){}" % [KEY, JSON.stringify(blob)], true)

func _viewport() -> Dictionary:
	if not OS.has_feature("web"):
		return {}
	var v = JavaScriptBridge.eval("JSON.stringify({w:innerWidth,h:innerHeight,dpr:devicePixelRatio})", true)
	if v == null:
		return {}
	var parsed = JSON.parse_string(String(v))
	if typeof(parsed) == TYPE_DICTIONARY:
		return parsed
	return {}

func _user_agent() -> String:
	if not OS.has_feature("web"):
		return ""
	var ua = JavaScriptBridge.eval("navigator.userAgent", true)
	return "" if ua == null else String(ua)

func payload() -> Dictionary:
	return {
		"sessionId": session_id,
		"startedAt": started_iso,
		"exportedAt": Time.get_datetime_string_from_system(true),
		"userAgent": _user_agent(),
		"viewport": _viewport(),
		"eventCount": events.size(),
		"events": events,
	}

## Hands the file to the browser. The export event is logged after the payload is
## built, exactly as v0.1 does, so the file describes the session up to the export
## rather than containing a note that it was exported.
func download() -> bool:
	if not OS.has_feature("web"):
		return false
	var body := JSON.stringify(payload(), "  ")
	var code := """
		(function(){
		  var text = %s;
		  var blob = new Blob([text], {type:'application/json'});
		  var a = document.createElement('a');
		  a.href = URL.createObjectURL(blob);
		  a.download = 'neo16-events-%s.json';
		  document.body.appendChild(a); a.click(); a.remove();
		  setTimeout(function(){ URL.revokeObjectURL(a.href); }, 1000);
		  return 'ok';
		})()
	""" % [JSON.stringify(body), session_id]
	JavaScriptBridge.eval(code, true)
	log_event("export")
	return true

func count() -> int:
	return events.size()

func clear() -> void:
	events.clear()
	if OS.has_feature("web"):
		JavaScriptBridge.eval("try{localStorage.removeItem('%s')}catch(e){}" % KEY, true)
