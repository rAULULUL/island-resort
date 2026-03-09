extends Node2D

# 建造系统 - 处理网格建造逻辑

signal building_placed(building_data: Dictionary, position: Vector2i)
signal building_removed(position: Vector2i)
signal build_mode_entered(building_data: Dictionary)
signal build_mode_exited()

@onready var tile_map: TileMap = $TileMap
@onready var preview_sprite: Sprite2D = $PreviewSprite

# 建造数据
var placed_buildings: Dictionary = {}  # Vector2i -> building_data
var current_building: Dictionary = {}
var is_in_build_mode: bool = false

# 网格配置
var tile_size: int = 32

func _ready():
	preview_sprite.visible = false
	print("建造系统已启动")

func _process(_delta):
	if is_in_build_mode:
		_update_preview_position()
		
		if Input.is_action_just_pressed("click"):
			_try_place_building()
		elif Input.is_action_just_pressed("right_click"):
			exit_build_mode()

func _update_preview_position():
	var mouse_pos = get_global_mouse_position()
	var grid_pos = _world_to_grid(mouse_pos)
	var world_pos = _grid_to_world(grid_pos)
	preview_sprite.position = world_pos
	
	# 检查是否可以建造
	if _can_build_at(grid_pos):
		preview_sprite.modulate = Color(0, 1, 0, 0.5)  # 绿色
	else:
		preview_sprite.modulate = Color(1, 0, 0, 0.5)  # 红色

func enter_build_mode(building_data: Dictionary):
	current_building = building_data
	is_in_build_mode = true
	preview_sprite.visible = true
	
	# 设置预览精灵
	if building_data.has("texture"):
		preview_sprite.texture = load(building_data.texture)
	
	GameManager.enter_build_mode(building_data)
	build_mode_entered.emit(building_data)
	print("进入建造模式: ", building_data.name)

func exit_build_mode():
	current_building = {}
	is_in_build_mode = false
	preview_sprite.visible = false
	GameManager.exit_build_mode()
	build_mode_exited.emit()

func _try_place_building():
	var mouse_pos = get_global_mouse_position()
	var grid_pos = _world_to_grid(mouse_pos)
	
	if not _can_build_at(grid_pos):
		print("无法在此建造")
		return
		
	if not Economy.can_afford(current_building.cost):
		print("资金不足")
		return
	
	# 扣除费用
	Economy.spend_money(current_building.cost)
	
	# 放置建筑
	_place_building(grid_pos, current_building)
	
	# 继续建造模式（可以连续放置）
	if not Input.is_key_pressed(KEY_SHIFT):
		exit_build_mode()

func _place_building(grid_pos: Vector2i, building_data: Dictionary):
	# 在TileMap上设置瓦片
	var atlas_coords = building_data.get("atlas_coords", Vector2i(0, 0))
	tile_map.set_cells_terrain_connect(0, [grid_pos], 0, 0)
	
	# 创建建筑实例
	var building_instance = Sprite2D.new()
	building_instance.texture = load(building_data.texture)
	building_instance.position = _grid_to_world(grid_pos)
	add_child(building_instance)
	
	# 记录建筑数据
	var placed_data = building_data.duplicate()
	placed_data["instance"] = building_instance
	placed_buildings[grid_pos] = placed_data
	
	# 注册收入
	if building_data.has("daily_income") and building_data.daily_income > 0:
		var building_id = str(grid_pos.x) + "_" + str(grid_pos.y)
		Economy.register_facility_income(building_id, building_data.daily_income)
	
	building_placed.emit(placed_data, grid_pos)
	print("建筑已放置: ", building_data.name, " 在 ", grid_pos)

func remove_building(grid_pos: Vector2i):
	if not placed_buildings.has(grid_pos):
		return
		
	var building_data = placed_buildings[grid_pos]
	
	# 移除实例
	if building_data.has("instance"):
		building_data.instance.queue_free()
	
	# 移除TileMap瓦片
	tile_map.erase_cell(0, grid_pos)
	
	# 注销收入
	var building_id = str(grid_pos.x) + "_" + str(grid_pos.y)
	Economy.unregister_facility_income(building_id)
	
	placed_buildings.erase(grid_pos)
	building_removed.emit(grid_pos)
	print("建筑已移除: ", grid_pos)

func _can_build_at(grid_pos: Vector2i) -> bool:
	# 检查是否已有建筑
	if placed_buildings.has(grid_pos):
		return false
		
	# 检查是否在地图范围内
	var cell_data = tile_map.get_cell_tile_data(0, grid_pos)
	if cell_data == null:
		return false
		
	return true

func _world_to_grid(world_pos: Vector2) -> Vector2i:
	return tile_map.local_to_map(tile_map.to_local(world_pos))

func _grid_to_world(grid_pos: Vector2i) -> Vector2:
	return tile_map.to_global(tile_map.map_to_local(grid_pos))

func get_building_at(grid_pos: Vector2i) -> Dictionary:
	return placed_buildings.get(grid_pos, {})

func has_building_at(grid_pos: Vector2i) -> bool:
	return placed_buildings.has(grid_pos)
