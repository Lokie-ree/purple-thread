class_name Screen
extends Control
## What every menu screen shares. A screen only asks for things, with signals, and scripts/menus.gd decides what
## happens, like a React page that gets onPlay and onBack as props.

signal play
signal resume
signal quit
signal back
## Open another screen, by its node's name.
signal go(screen: String)

## The button a keyboard or controller starts on.
@export var first: Control

## Set by menus.gd.
var game: Game


## Called each time the screen comes up. Fill in anything that may have changed.
func opened() -> void:
	pass


## Called when it goes away.
func closed() -> void:
	pass


## Esc or B. True means the screen dealt with it, so nothing closes.
func step_back() -> bool:
	return false
