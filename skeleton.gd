extends Skeleton3D
@export var skeleton: Skeleton3D
@export var simulator: PhysicalBoneSimulator3D
@export var anim_player: AnimationPlayer

func _ready():
	anim_player.stop() # アニメーションがボーンを上書きするのを防ぐ
	simulator.active = true              # ← これが最重要！
	simulator.physical_bones_start_simulation()
