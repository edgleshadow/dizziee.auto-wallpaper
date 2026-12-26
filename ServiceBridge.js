.pragma library

// The live service, for widgets the shell will not hand it to.
//
// A replacement bar (a clone of omarchy.bar, e.g. Liminal) gives its widgets
// a service-less facade whose serviceFor() returns null, so the bar widget
// never finds this plugin's service. `.pragma library` makes this one
// instance per engine rather than one per importing document, so the service
// and every bar widget meet here regardless of load order.
var _service = null

function set(service) {
  _service = service
}

function get() {
  return _service
}

// Only the instance that registered may unregister, so a reloaded service
// coming up before the old one is destroyed is not wiped out by it.
function clear(service) {
  if (_service === service) _service = null
}
