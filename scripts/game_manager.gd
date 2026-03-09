extends Node

# 游戏管理器 - 全局游戏状态和核心逻辑

signal money_changed(new_amount: int)
signal day_changed(new_day: int)
signal game_state_changed(state: GameState)

enum GameState {
	PLAYING,
	BUILDING,
	PAUSED,
	EVENT
}

# 游戏状态
var current_state: GameState = GameState.PLAYING
var current_day: int = 1
var game_time: float = 0.0
var day_duration: float = 60.0  # 一天60秒

# 游客数据
var total_tourists: int = 0
var max_tourists: int = 10
var tourist_satisfaction: float = 50.0  # 0-100

# 建造模式
var selected_building: Dictionary = {}
var is_building_mode: bool = false

func _ready():
	print("游戏管理器已启动")
	
func _process(delta: float):
	if current_state == GameState.PAUSED:
		return
		
	# 时间推进
	game_time += delta
	if game_time >= day_duration:
		game_time = 0.0
		_advance_day()

func _advance_day():
	current_day += 1
	day_changed.emit(current_day)
	print("第 ", current_day, " 天")
	
	# 每日收入结算
	Economy.daily_income()
	
	# 触发随机事件检查
	EventManager.check_random_event()

func set_game_state(new_state: GameState):
	current_state = new_state
	game_state_changed.emit(new_state)

func enter_build_mode(building_data: Dictionary):
	selected_building = building_data
	is_building_mode = true
	set_game_state(GameState.BUILDING)

func exit_build_mode():
	selected_building = {}
	is_building_mode = false
	set_game_state(GameState.PLAYING)

func add_tourist():
	total_tourists += 1

func remove_tourist():
	total_tourists = max(0, total_tourists - 1)

func update_satisfaction(delta: float):
	tourist_satisfaction = clamp(tourist_satisfaction + delta, 0.0, 100.0)
