class_name Page
extends RefCounted
## The web page around the game: the notch, the address, and leaving and coming back. Every line of JavaScript the
## game runs is in here. Outside a browser, each of these gives a plain answer.

## JavaScript forgets a callback unless someone holds on to it.
static var _on_hide: JavaScriptObject


static func is_web() -> bool:
	return OS.has_feature("web")


## How much of the top the notch or the phone's clock covers, as a share of the screen's height.
static func top_share() -> float:
	if not is_web():
		return 0.0
	return float(JavaScriptBridge.eval("""(function () {
		var probe = document.createElement('div');
		probe.style.cssText = 'position:fixed;visibility:hidden;padding-top:env(safe-area-inset-top,0px)';
		document.body.appendChild(probe);
		var top = parseFloat(getComputedStyle(probe).paddingTop) || 0;
		probe.remove();
		return top / window.innerHeight;
	})()""", true))


## The loading screen's bomb shrinks into the one in his hands, so the page needs to know where that is: how far
## below the middle, in percent of the screen's height.
static func say_where_bomb_is(from_middle: float) -> void:
	if is_web():
		JavaScriptBridge.eval("document.documentElement.style.setProperty('--bomb-at', %f)" % from_middle, true)


## Calls back when you lock the phone or switch to another tab or app. Godot hears about some of these, not all.
static func when_hidden(callback: Callable) -> void:
	if not is_web():
		return
	_on_hide = JavaScriptBridge.create_callback(func(_event: Array) -> void:
		if bool(JavaScriptBridge.eval("document.hidden", true)):
			callback.call())
	JavaScriptBridge.get_interface("document").addEventListener("visibilitychange", _on_hide)


## The group code in an invite link, such as ?group=PORCH. Empty when there isn't one.
static func invited_to() -> String:
	if not is_web():
		return ""
	return str(JavaScriptBridge.eval("new URLSearchParams(location.search).get('group') || ''", true))


## This page's own address with a group code on the end, wherever the game is hosted.
static func invite_link(group: String) -> String:
	if not is_web():
		return group
	return str(JavaScriptBridge.eval("location.origin + location.pathname", true)) + "?group=" + group


## True on an iPhone, unless the game was opened from the home screen. No web page can go full screen in an
## iPhone's browser, but a copy on the home screen opens without the address bar.
static func in_iphone_browser() -> bool:
	return is_web() and bool(JavaScriptBridge.eval("/iPhone|iPod/.test(navigator.userAgent) && !navigator.standalone", true))
