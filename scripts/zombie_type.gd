class_name ZombieType
extends Resource
## One kind of zombie: its stats, its footprint, the hitbox bullets land on and
## the walk atlas it animates from. Add a new kind by duplicating a .tres in
## resources/zombies and pointing walk_atlas at a sprite atlas whose frames sit
## side by side.

@export var display_name: String = "Shambler"

@export_group("Stats")
@export var max_health: float = 46.0
@export var speed: float = 62.0
@export var damage: float = 8.0
@export var reward: int = 10
@export var points: int = 50
@export var attack_range: float = 34.0
@export var attack_cooldown: float = 1.1

@export_group("Body")
## Small circle that keeps zombies apart: the top-down footprint, not the
## full height of the drawn sprite.
@export var body_radius: float = 15.0

@export_group("Hitbox")
## Capsule covering the drawn body, so bullets connect where the sprite is
## rather than at a dot in its middle.
@export var hurt_radius: float = 18.0
@export var hurt_height: float = 104.0
## True for low, stretched-out kinds (crawlers): lays the hitbox on its side.
@export var hurt_horizontal: bool = false

@export_group("Sprite")
## Strip of walk frames laid out left to right.
@export var walk_atlas: Texture2D = null
@export var walk_frames: int = 6
@export var walk_fps: float = 5.0
## Scene scale for the sprite, so the kinds keep their relative size.
@export var sprite_scale: float = 0.5

@export_group("Spawning")
@export var min_wave: int = 1
@export var spawn_weight: float = 1.0

var _frames: SpriteFrames = null


## SpriteFrames built from the atlas once and shared by every zombie of this
## kind: a single looping "walking" animation.
func build_frames() -> SpriteFrames:
	if _frames != null:
		return _frames
	var frames := SpriteFrames.new()
	if frames.has_animation(&"default"):
		frames.remove_animation(&"default")
	if walk_atlas == null:
		_frames = frames
		return _frames
	var count := maxi(1, walk_frames)
	var frame_w := floori(float(walk_atlas.get_width()) / float(count))
	var frame_h := walk_atlas.get_height()
	frames.add_animation(&"walking")
	frames.set_animation_loop(&"walking", true)
	frames.set_animation_speed(&"walking", walk_fps)
	for i in count:
		var tex := AtlasTexture.new()
		tex.atlas = walk_atlas
		tex.region = Rect2(i * frame_w, 0, frame_w, frame_h)
		frames.add_frame(&"walking", tex)
	_frames = frames
	return _frames


## Capsule sized to the drawn body of this kind.
func build_hurt_shape() -> CapsuleShape2D:
	var shape := CapsuleShape2D.new()
	shape.radius = maxf(2.0, hurt_radius)
	shape.height = maxf(hurt_height, shape.radius * 2.0)
	return shape
