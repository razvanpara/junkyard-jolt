class_name Fx
extends RefCounted
## One-shot visual effects. Every effect frees itself when done.

const SPARK := preload("res://assets/sprites/particles/spark.svg")
const PUFF := preload("res://assets/sprites/particles/puff.svg")
const NUT := preload("res://assets/sprites/items/nut.svg")
## 256 px wide, so GLOW_SCALE converts it to the 128 px unit the sizes below use.
const GLOW := preload("res://assets/sprites/particles/glow.svg")
const GLOW_SCALE := 0.6
const CONFETTI := preload("res://assets/sprites/particles/confetti.svg")

const CYAN := Color("6fe9ff")
const GOLD := Color("ffd23f")
const RED := Color("ff4b5c")
const GREEN := Color("7dff6a")
const DUST := Color("cdb9b4")
const CONFETTI_COLORS: Array[Color] = [GOLD, RED, CYAN, GREEN, Color("ff9ff0")]


static func burst(parent: Node, at: Vector2, color: Color, amount := 12, speed := 230.0,
		texture: Texture2D = SPARK, size := 0.6, lifetime := 0.45) -> void:
	var particles := CPUParticles2D.new()
	particles.position = at
	particles.texture = texture
	particles.amount = amount
	particles.lifetime = lifetime
	particles.one_shot = true
	particles.explosiveness = 0.95
	particles.spread = 180.0
	particles.gravity = Vector2.ZERO
	particles.initial_velocity_min = speed * 0.4
	particles.initial_velocity_max = speed
	particles.damping_min = speed * 1.2
	particles.damping_max = speed * 1.6
	particles.angular_velocity_min = -400.0
	particles.angular_velocity_max = 400.0
	particles.angle_max = 180.0
	particles.scale_amount_min = size * 0.5
	particles.scale_amount_max = size
	particles.scale_amount_curve = _shrink_curve()
	particles.color = color
	particles.z_index = 5
	parent.add_child(particles)
	particles.emitting = true
	particles.finished.connect(particles.queue_free)


static func debris(parent: Node, at: Vector2) -> void:
	burst(parent, at, Color.WHITE, 7, 340.0, NUT, 0.42, 0.7)
	burst(parent, at, DUST, 8, 170.0, PUFF, 0.8, 0.5)


static func confetti(parent: Node, at: Vector2, amount := 26) -> void:
	for color in CONFETTI_COLORS:
		burst(parent, at, color, ceili(amount / 5.0), 420.0, CONFETTI, 1.3, 1.1)


static func explosion(parent: Node, at: Vector2, radius: float) -> void:
	flash(parent, at, Color("ffb04a"), radius / 26.0, 0.4)
	flash(parent, at, Color.WHITE, radius / 45.0, 0.16)
	burst(parent, at, Color("ff8a3c"), 22, radius * 4.2, PUFF, 1.5, 0.55)
	burst(parent, at, Color("5b4a66"), 14, radius * 2.4, PUFF, 1.8, 0.95)
	burst(parent, at, GOLD, 16, radius * 5.0, SPARK, 0.9, 0.5)
	burst(parent, at, Color.WHITE, 6, radius * 3.5, NUT, 0.45, 0.8)


static func dust(parent: Node, at: Vector2) -> void:
	burst(parent, at, Color(DUST, 0.7), 3, 60.0, PUFF, 0.38, 0.4)


static func flash(parent: Node, at: Vector2, color: Color, size := 1.6, duration := 0.25) -> void:
	var sprite := Sprite2D.new()
	sprite.texture = GLOW
	sprite.position = at
	sprite.modulate = color
	sprite.scale = Vector2.ONE * size * GLOW_SCALE * 0.5
	sprite.material = additive()
	sprite.z_index = 4
	parent.add_child(sprite)
	var tween := sprite.create_tween().set_parallel()
	tween.tween_property(sprite, "scale", Vector2.ONE * size * GLOW_SCALE, duration).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tween.tween_property(sprite, "modulate:a", 0.0, duration)
	tween.chain().tween_callback(sprite.queue_free)


static func floating_text(parent: Node, at: Vector2, text: String, color: Color, font_size := 26) -> void:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.z_index = 20
	parent.add_child(label)
	label.reset_size()
	label.pivot_offset = label.size * 0.5
	label.position = at - label.size * 0.5
	# Keep it on screen and out from under the HUD, including the upward drift.
	label.position.x = clampf(label.position.x, 8.0, 1272.0 - label.size.x)
	label.position.y = maxf(label.position.y, 124.0)
	label.scale = Vector2.ONE * 0.3
	var tween := label.create_tween()
	tween.tween_property(label, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(label, "position:y", label.position.y - 46.0, 0.8).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tween.parallel().tween_property(label, "modulate:a", 0.0, 0.25).set_delay(0.55)
	tween.tween_callback(label.queue_free)


static func additive() -> CanvasItemMaterial:
	var material := CanvasItemMaterial.new()
	material.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	# Glows stay bright in dark levels.
	material.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	return material


static func _shrink_curve() -> Curve:
	var curve := Curve.new()
	curve.add_point(Vector2(0.0, 1.0))
	curve.add_point(Vector2(0.5, 0.8))
	curve.add_point(Vector2(1.0, 0.0))
	return curve
