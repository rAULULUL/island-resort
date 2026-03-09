extends Node2D

# 游客系统 - 管理游客的生成、移动和行为

signal tourist_arrived(tourist: Node2D)
signal tourist_left(tourist: Node2D)

@export var tourist_scene: PackedScene

var tourists: Array = []
var spawn_timer: float = 0.0
var spawn_interval: float = 5.0  # 每5秒尝试生成游客

func _ready():
	print("游客系统已启动")

func _process(delta):
	spawn_timer += delta
	
	if spawn_timer >= spawn_interval:
		spawn_timer = 0.0
		_try_spawn_tourist()
	
	# 更新所有游客
	for tourist in tourists:
		if is_instance_valid(tourist):
			_update_tourist(tourist, delta)

func _try_spawn_tourist():
	# 检查是否达到最大游客数
	if GameManager.total_tourists >= GameManager.max_tourists:
		return
	
	# 检查是否有足够的住宿设施
	var accommodation_capacity = _calculate_accommodation_capacity()
	if GameManager.total_tourists >= accommodation_capacity:
		return
	
	# 生成新游客
	_spawn_tourist()

func _calculate_accommodation_capacity() -> int:
	# 这里应该查询建造系统中的住宿设施
	# 简化处理：假设每个游客都需要住宿
	return GameManager.max_tourists

func _spawn_tourist():
	var tourist = CharacterBody2D.new()
	tourist.name = "Tourist_" + str(tourists.size())
	
	# 添加视觉表现
	var sprite = Sprite2D.new()
	# 创建一个简单的圆形纹理
	var image = Image.create(16, 16, false, Image.FORMAT_RGBA8)
	image.fill(Color(0, 0, 0, 0))
	for x in range(16):
		for y in range(16):
			var dist = Vector2(x - 8, y - 8).length()
			if dist < 7:
				image.set_pixel(x, y, Color(1, 0.8, 0.6, 1))
	var texture = ImageTexture.create_from_image(image)
	sprite.texture = texture
	tourist.add_child(sprite)
	
	# 设置初始位置（岛屿边缘）
	var spawn_positions = [
		Vector2(200, 360),
		Vector2(1080, 360),
		Vector2(640, 100),
		Vector2(640, 620)
	]
	tourist.position = spawn_positions[randi() % spawn_positions.size()]
	
	# 添加游客数据
	tourist.set_meta("satisfaction", 50.0)
	tourist.set_meta("stay_time", 0.0)
	tourist.set_meta("max_stay_time", randf_range(30.0, 120.0))
	tourist.set_meta("state", "wandering")  # wandering, using_facility, leaving
	tourist.set_meta("target_pos", tourist.position)
	
	add_child(tourist)
	tourists.append(tourist)
	GameManager.add_tourist()
	
	tourist_arrived.emit(tourist)
	print("游客到达: ", tourist.name)

func _update_tourist(tourist: Node2D, delta: float):
	var state = tourist.get_meta("state")
	var stay_time = tourist.get_meta("stay_time")
	var max_stay = tourist.get_meta("max_stay_time")
	
	stay_time += delta
	tourist.set_meta("stay_time", stay_time)
	
	# 检查是否该离开
	if stay_time >= max_stay and state != "leaving":
		tourist.set_meta("state", "leaving")
		state = "leaving"
	
	match state:
		"wandering":
			_update_wandering(tourist, delta)
		"using_facility":
			_update_using_facility(tourist, delta)
		"leaving":
			_update_leaving(tourist, delta)

func _update_wandering(tourist: Node2D, delta: float):
	var target_pos = tourist.get_meta("target_pos")
	var current_pos = tourist.position
	
	# 如果到达目标，选择新目标
	if current_pos.distance_to(target_pos) < 5.0:
		target_pos = _get_random_wander_position()
		tourist.set_meta("target_pos", target_pos)
	
	# 移动向目标
	var direction = (target_pos - current_pos).normalized()
	var speed = 50.0
	tourist.position += direction * speed * delta
	
	# 随机决定使用设施
	if randf() < 0.01:  # 1%概率每帧
		var facility = _find_nearby_facility(tourist.position)
		if facility:
			tourist.set_meta("state", "using_facility")
			tourist.set_meta("facility", facility)
			tourist.set_meta("facility_timer", 0.0)

func _update_using_facility(tourist: Node2D, delta: float):
	var timer = tourist.get_meta("facility_timer")
	timer += delta
	tourist.set_meta("facility_timer", timer)
	
	# 使用设施一段时间
	if timer >= 5.0:  # 使用5秒
		# 增加满意度
		GameManager.update_satisfaction(5.0)
		
		# 产生消费
		var facility = tourist.get_meta("facility")
		if facility and facility.has("daily_income"):
			var income = facility.daily_income / 10  # 简化计算
			Economy.add_money(int(income))
		
		tourist.set_meta("state", "wandering")
		tourist.set_meta("target_pos", _get_random_wander_position())

func _update_leaving(tourist: Node2D, delta: float):
	# 向最近的出口移动
	var exit_positions = [
		Vector2(200, 360),
		Vector2(1080, 360),
		Vector2(640, 100),
		Vector2(640, 620)
	]
	
	var closest_exit = exit_positions[0]
	var closest_dist = tourist.position.distance_to(closest_exit)
	
	for exit_pos in exit_positions:
		var dist = tourist.position.distance_to(exit_pos)
		if dist < closest_dist:
			closest_dist = dist
			closest_exit = exit_pos
	
	var direction = (closest_exit - tourist.position).normalized()
	var speed = 80.0
	tourist.position += direction * speed * delta
	
	# 如果到达出口，移除游客
	if tourist.position.distance_to(closest_exit) < 10.0:
		_remove_tourist(tourist)

func _get_random_wander_position() -> Vector2:
	# 在岛屿范围内随机移动
	return Vector2(
		randf_range(220, 1060),
		randf_range(120, 600)
	)

func _find_nearby_facility(pos: Vector2) -> Dictionary:
	# 这里应该查询建造系统中的设施
	# 简化处理：随机返回一个可能的设施
	return {}

func _remove_tourist(tourist: Node2D):
	tourists.erase(tourist)
	GameManager.remove_tourist()
	tourist_left.emit(tourist)
	tourist.queue_free()
	print("游客离开: ", tourist.name)

func get_tourist_count() -> int:
	return tourists.size()
