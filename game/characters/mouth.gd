extends MeshInstance3D
## The actor supplies a continuous face with Speak and Purse blend shapes.
var aperture := 0.
var rounding := 0.


func _init() -> void:
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func pose(dt: float, lips: Vector2) -> void:
	aperture = lerpf(aperture,lips.x,1.-exp(-dt*36.))
	rounding = lerpf(rounding,lips.y,1.-exp(-dt*22.))
	var rounded := minf(rounding,aperture)
	set_blend_shape_value(0,aperture-rounded)
	set_blend_shape_value(1,rounded)
