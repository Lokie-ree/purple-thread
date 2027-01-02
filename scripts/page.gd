class_name Page
extends RefCounted
## The web page around the game: the notch, the address, and leaving and coming back. Every line of JavaScript the
## game runs is in here. Outside a browser, each of these gives a plain answer.

## JavaScript forgets a callback unless someone holds on to it.
static var _on_hide: JavaScriptObject
static var _on_invite: JavaScriptObject
static var _how_it_went: Callable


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


## Browsers only open the share sheet, or copy, as a direct answer to a finished tap, and Godot hears about a tap one
## frame too late. So the page listens for itself: this tells it where the button is, and what to send. The link is this
## page's own address with the group on the end, wherever the game is hosted.
## how_it_went gets "sent", "copied", "failed", or "" if you changed your mind.
static func offer_invite(button: Rect2, screen: Vector2, group: String, how_it_went: Callable) -> void:
	_how_it_went = how_it_went
	if not is_web():
		return
	_on_invite = JavaScriptBridge.create_callback(func(answer: Array) -> void:
		if _how_it_went.is_valid():
			_how_it_went.call(str(answer[0])))
	JavaScriptBridge.get_interface("window").inviteAnswer = _on_invite
	JavaScriptBridge.eval("""(function () {
		window.invite = { left: %f, top: %f, right: %f, bottom: %f, group: '%s' };
		if (window.sendInvite) { return; }
		var last = 0;
		window.sendInvite = function () {
			// The page hears a tap first, and then the game's button asks too. Once is enough.
			if (!window.invite || Date.now() - last < 1000) { return; }
			last = Date.now();
			var link = location.origin + location.pathname + '?group=' + window.invite.group;
			var say = function (how) { window.inviteAnswer(how); };
			var copy = function () {
				if (!navigator.clipboard) { say('failed'); return; }
				navigator.clipboard.writeText(link).then(function () { say('copied'); }, function () { say('failed'); });
			};
			if (navigator.share && navigator.maxTouchPoints > 0) {
				navigator.share({ title: document.title, url: link }).then(function () { say('sent'); }, function (error) {
					if (error.name === 'AbortError') { say(''); } else { copy(); }
				});
			} else { copy(); }
		};
		document.addEventListener('touchend', function (event) {
			var at = event.changedTouches[0], where = window.invite;
			var x = at.clientX / window.innerWidth, y = at.clientY / window.innerHeight;
			if (where && x > where.left && x < where.right && y > where.top && y < where.bottom) { window.sendInvite(); }
		}, true);
	})()""" % [button.position.x / screen.x, button.position.y / screen.y, button.end.x / screen.x, button.end.y / screen.y, group], true)


static func stop_offering() -> void:
	if is_web():
		JavaScriptBridge.eval("window.invite = null", true)


## For a mouse, a key or a controller. A tap has already been answered by the page.
static func invite() -> void:
	if is_web():
		JavaScriptBridge.eval("window.sendInvite && window.sendInvite()", true)
	else:
		_how_it_went.call("failed")  # no page, so no link. Showing the code is the next best thing


## True on an iPhone, unless the game was opened from the home screen. No web page can go full screen in an
## iPhone's browser, but a copy on the home screen opens without the address bar.
static func in_iphone_browser() -> bool:
	return is_web() and bool(JavaScriptBridge.eval("/iPhone|iPod/.test(navigator.userAgent) && !navigator.standalone", true))
