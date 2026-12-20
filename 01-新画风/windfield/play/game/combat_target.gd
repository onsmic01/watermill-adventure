extends Node3D

signal hit_received(event:Dictionary)
@export var radius:=.46
@export var half_height:=.83

func _ready():
	add_to_group("combat_targets")

func receive_hit(event:Dictionary):
	hit_received.emit(event)
