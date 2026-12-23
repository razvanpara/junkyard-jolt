extends SceneTree
## Dev tool: resizes Kenney character parts and bakes a dark cartoon outline into
## them so every pack in the game shares one line style.
## Usage: godot --headless -s res://tools/bake_sprites.gd -- <folder with extracted Kenney packs>

const OUTLINE_COLOR := Color("2b2136")
const OUTLINE_RADIUS := 4.5
const ROBOT := "robot-pack/PNG/Side view/"
const MONSTER := "monster-builder-pack/PNG/Double/"

## source, destination, scale factor
const JOBS := [
	[ROBOT + "robot_yellowBody.png", "robot/body.png", 0.72],
	[ROBOT + "robot_yellowDamage1.png", "robot/body_damage1.png", 0.72],
	[ROBOT + "robot_yellowDamage2.png", "robot/body_damage2.png", 0.72],
	[ROBOT + "tracks_long1.png", "robot/track_front1.png", 0.72],
	[ROBOT + "tracks_long2.png", "robot/track_front2.png", 0.72],
	[ROBOT + "tracks_back1.png", "robot/track_back1.png", 0.72],
	[ROBOT + "tracks_back2.png", "robot/track_back2.png", 0.72],
	[MONSTER + "body_redA.png", "gremlin/body.png", 0.32],
	[MONSTER + "leg_darkD.png", "gremlin/leg.png", 0.2],
	[MONSTER + "arm_redA.png", "gremlin/arm.png", 0.2],
	[MONSTER + "eye_angry_red.png", "gremlin/eye.png", 0.34],
	[MONSTER + "eye_dead.png", "gremlin/eye_dead.png", 0.4],
	[MONSTER + "mouthF.png", "gremlin/mouth.png", 0.42],
	[MONSTER + "detail_yellow_horn_large.png", "gremlin/horn.png", 0.42],
	[MONSTER + "eye_yellow.png", "can/eye.png", 0.27],
	[MONSTER + "mouthC.png", "can/mouth.png", 0.36],
	[MONSTER + "leg_darkD.png", "can/leg.png", 0.15],
]


func _init() -> void:
	var source: String = OS.get_cmdline_user_args()[0]
	for job: Array in JOBS:
		var image := Image.load_from_file(source.path_join(job[0]))
		image.convert(Image.FORMAT_RGBA8)
		image.resize(int(image.get_width() * job[2]), int(image.get_height() * job[2]), Image.INTERPOLATE_LANCZOS)
		_outlined(image).save_png("res://assets/sprites/" + job[1])
	quit()


func _outlined(source: Image) -> Image:
	var pad := ceili(OUTLINE_RADIUS) + 1
	var result := Image.create_empty(source.get_width() + pad * 2, source.get_height() + pad * 2, false, Image.FORMAT_RGBA8)
	for y in result.get_height():
		for x in result.get_width():
			var coverage := 0.0
			for oy in range(-pad, pad + 1):
				for ox in range(-pad, pad + 1):
					var sx := x - pad + ox
					var sy := y - pad + oy
					if sx < 0 or sy < 0 or sx >= source.get_width() or sy >= source.get_height():
						continue
					var falloff := clampf(OUTLINE_RADIUS + 0.5 - Vector2(ox, oy).length(), 0.0, 1.0)
					if falloff > coverage:
						coverage = maxf(coverage, falloff * source.get_pixel(sx, sy).a)
			var outline := Color(OUTLINE_COLOR, coverage)
			if Rect2i(pad, pad, source.get_width(), source.get_height()).has_point(Vector2i(x, y)):
				outline = outline.blend(source.get_pixel(x - pad, y - pad))
			result.set_pixel(x, y, outline)
	return result
