extends CanvasLayer

@onready var animate: AnimationPlayer = $Animate

func black_on() -> void:
	animate.play("black_on")

func black_off() -> void:
	animate.play("black_off")
