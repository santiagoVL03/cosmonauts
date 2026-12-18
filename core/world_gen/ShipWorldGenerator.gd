class_name ShipWorldGenerator
extends RefCounted

## Generador procedural del mundo tutorial:
## una cabina de estacion espacial arriba y un asteroide con minerales y cuevas debajo.

const WORLD_WIDTH: int = 64
const WORLD_HEIGHT: int = 32

# Cabina de la nave (coordenadas de grid, y crece hacia abajo)
const SHIP_LEFT: int = 25
const SHIP_RIGHT: int = 39
const SHIP_TOP_Y: int = 5
const SHIP_FLOOR_Y: int = 13
const SHIP_DOOR_HEIGHT: int = 2
const WINDOW_LEFT: int = 30
const WINDOW_RIGHT: int = 34

# Asteroide bajo la nave
const ASTEROID_MIN_TOP_Y: int = 16
const ASTEROID_BASE_TOP_Y: int = 19
const ASTEROID_AMPLITUDE: float = 2.5
const CAVE_THRESHOLD: float = 0.34
const ORE_THRESHOLD: float = 0.30

var width: int = WORLD_WIDTH
var height: int = WORLD_HEIGHT
var seed_value: int = 12345
var spawn_cell: Vector2i = Vector2i.ZERO


func generate(grid: WorldGrid) -> void:
	grid.resize(width, height)
	_build_ship(grid)
	_build_asteroid(grid)


func _build_ship(grid: WorldGrid) -> void:
	for x: int in range(SHIP_LEFT, SHIP_RIGHT + 1):
		grid.set_block(Vector2i(x, SHIP_TOP_Y), WorldConstants.BLOCK_STATION_METAL)
		grid.set_block(Vector2i(x, SHIP_FLOOR_Y), WorldConstants.BLOCK_STATION_METAL)

	for x: int in range(WINDOW_LEFT, WINDOW_RIGHT + 1):
		grid.set_block(Vector2i(x, SHIP_TOP_Y), WorldConstants.BLOCK_SHIP_GLASS)

	for y: int in range(SHIP_TOP_Y + 1, SHIP_FLOOR_Y):
		grid.set_block(Vector2i(SHIP_LEFT, y), WorldConstants.BLOCK_STATION_METAL)
		grid.set_block(Vector2i(SHIP_RIGHT, y), WorldConstants.BLOCK_STATION_METAL)

	# Puerta abierta en la pared derecha para que el jugador pueda salir al vacio.
	for i: int in range(SHIP_DOOR_HEIGHT):
		grid.set_block(Vector2i(SHIP_RIGHT, SHIP_FLOOR_Y - 1 - i), WorldConstants.BLOCK_AIR)

	var center_x: int = int((float(SHIP_LEFT) + float(SHIP_RIGHT)) * 0.5)
	spawn_cell = Vector2i(center_x, SHIP_FLOOR_Y - 1)


func _build_asteroid(grid: WorldGrid) -> void:
	var surface_noise: FastNoiseLite = FastNoiseLite.new()
	surface_noise.seed = seed_value
	surface_noise.noise_type = FastNoiseLite.TYPE_PERLIN
	surface_noise.frequency = 0.06

	var cave_noise: FastNoiseLite = FastNoiseLite.new()
	cave_noise.seed = seed_value + 101
	cave_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	cave_noise.frequency = 0.14

	var ore_noise: FastNoiseLite = FastNoiseLite.new()
	ore_noise.seed = seed_value + 202
	ore_noise.noise_type = FastNoiseLite.TYPE_PERLIN
	ore_noise.frequency = 0.24

	for x: int in range(width):
		var surface_offset: float = surface_noise.get_noise_2d(float(x), 0.0) * ASTEROID_AMPLITUDE
		var top_y: int = clampi(ASTEROID_BASE_TOP_Y + int(round(surface_offset)), ASTEROID_MIN_TOP_Y, height - 4)
		for y: int in range(top_y, height):
			# Conserva una capa exterior de roca antes de excavar cuevas.
			if y > top_y + 1 and cave_noise.get_noise_2d(float(x), float(y)) > CAVE_THRESHOLD:
				continue
			var block_id: int = WorldConstants.BLOCK_ASTEROID_ROCK
			if y > top_y and ore_noise.get_noise_2d(float(x), float(y)) > ORE_THRESHOLD:
				block_id = WorldConstants.BLOCK_IRON_ORE
			grid.set_block(Vector2i(x, y), block_id)
