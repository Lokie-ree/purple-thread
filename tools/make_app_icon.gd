extends SceneTree
## Draws the icon you tap on a home screen and the picture on the loading screen: a bomb on its burning thread.
##
## Android may trim the icon to a circle, so everything stays well inside the middle.
## To change the look, edit this file, then run it, import, and rebuild the web version:
## godot --headless --path . --script res://tools/make_app_icon.gd
## godot --headless --path . --import

## Godot makes the browser tab's icon and the iPhone's from this one (Project Settings > Config > Icon).
const ICON: String = "res://art/app_icon.png"
## Android reads these two through web/manifest.webmanifest.
const FOR_ANDROID: Dictionary[int, String] = {192: "res://web/app-icon-192.png", 512: "res://web/app-icon-512.png"}
## The loading screen shows this 192 wide, but phones pack up to 3 real pixels into each of those.
const LOADING: String = "res://art/boot_splash.png"
const LOADING_SIZE: int = 576

const DARK := Color("080a12")
const PURPLE := Color("a94dff")
const CORE := Color("e6c9ff")
const SPARK := Color("fff2ff")
## Everything below is a share of the picture's width.
const BALL := Vector2(0.5, 0.6)
const BALL_RADIUS: float = 0.185
const SHINE := Vector2(0.44, 0.54)
const SHINE_RADIUS: float = 0.06
const THREAD_TOP: float = 0.19
const THREAD_HALF: float = 0.014
const SPARK_RADIUS: float = 0.03
const GLOW_REACH: float = 0.42


func _init() -> void:
	_draw_icon(512).save_png(ICON)
	for size: int in FOR_ANDROID:
		_draw_icon(size).save_png(FOR_ANDROID[size])
	_draw_icon(LOADING_SIZE).save_png(LOADING)
	quit()


## How far right the thread is at this height. It sways more toward its loose end.
func _thread_x(y: float) -> float:
	var up: float = (BALL.y - y) / (BALL.y - THREAD_TOP)
	return 0.5 + 0.07 * sin(up * 5.0) * up


func _draw_icon(size: int) -> Image:
	var picture: Image = Image.create_empty(size, size, false, Image.FORMAT_RGBA8)
	var end := Vector2(_thread_x(THREAD_TOP), THREAD_TOP)
	for y: int in size:
		for x: int in size:
			var at := Vector2(x + 0.5, y + 0.5) / size
			var glow: float = clampf(1.0 - at.distance_to(BALL) / GLOW_REACH, 0.0, 1.0)
			var spark_glow: float = clampf(1.0 - at.distance_to(end) / 0.12, 0.0, 1.0)
			var color: Color = DARK.lerp(PURPLE, 0.45 * glow * glow + 0.5 * spark_glow * spark_glow)
			if at.y > THREAD_TOP and at.y < BALL.y:
				color = color.lerp(PURPLE.lightened(0.25), _cover(absf(at.x - _thread_x(at.y)) - THREAD_HALF, size))
			color = color.lerp(PURPLE, _cover(at.distance_to(BALL) - BALL_RADIUS, size))
			color = color.lerp(CORE, _cover(at.distance_to(SHINE) - SHINE_RADIUS, size))
			color = color.lerp(SPARK, _cover(at.distance_to(end) - SPARK_RADIUS, size))
			picture.set_pixel(x, y, color)
	return picture


## 1 inside a shape, 0 outside, and a smooth pixel in between.
func _cover(distance: float, size: int) -> float:
	return clampf(0.5 - distance * size, 0.0, 1.0)
