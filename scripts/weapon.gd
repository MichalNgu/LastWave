class_name Weapon
extends Resource
## Data-driven weapon definition. Add new weapons by creating new .tres
## files; the shop and player pick them up automatically.

@export var display_name: String = "Pistol"
@export var damage: float = 25.0
@export var fire_rate: float = 4.5          ## shots per second
@export var auto: bool = false              ## hold to fire
@export var magazine_size: int = 12
@export var reserve_ammo: int = 120
@export var reload_time: float = 1.0
@export var bullet_speed: float = 1000.0
@export var pellets: int = 1                ## >1 for shotguns
@export var spread_degrees: float = 2.0
@export var knockback: float = 40.0
@export var price: int = 0

## Runtime ammo in the current magazine (not part of the saved resource).
var current_ammo: int = 0


## A ready-to-use copy for gameplay with a full magazine.
func make_runtime() -> Weapon:
	var w := duplicate() as Weapon
	w.current_ammo = w.magazine_size
	return w