extends Node

# 事件管理器 - 处理随机事件和任务

signal event_triggered(event_data: Dictionary)
signal event_ended(event_id: String)

var current_event: Dictionary = {}
var event_active: bool = false

# 事件池
var random_events: Array = [
	{
		"id": "sunny_day",
		"name": "阳光明媚",
		"description": "今天天气特别好，游客满意度上升！",
		"probability": 0.3,
		"duration": 10.0,
		"effect": {
			"satisfaction": 10,
			"income_multiplier": 1.2
		}
	},
	{
		"id": "rainy_day",
		"name": "下雨天气",
		"description": "下雨了，游客满意度下降。",
		"probability": 0.2,
		"duration": 15.0,
		"effect": {
			"satisfaction": -15,
			"income_multiplier": 0.8
		}
	},
	{
		"id": "celebrity_visit",
		"name": "名人来访",
		"description": "一位名人来到了你的度假村！知名度大增。",
		"probability": 0.05,
		"duration": 20.0,
		"effect": {
			"satisfaction": 20,
			"income_multiplier": 1.5,
			"max_tourists": 5
		}
	},
	{
		"id": "equipment_breakdown",
		"name": "设备故障",
		"description": "某个设施发生故障，需要维修费用。",
		"probability": 0.1,
		"duration": 5.0,
		"effect": {
			"cost": 200,
			"satisfaction": -5
		}
	},
	{
		"id": "food_festival",
		"name": "美食节",
		"description": "岛上举办美食节，餐饮收入翻倍！",
		"probability": 0.08,
		"duration": 30.0,
		"effect": {
			"income_multiplier": 2.0,
			"satisfaction": 15
		}
	}
]

func _ready():
	print("事件管理器已启动")

func check_random_event():
	if event_active:
		return
		
	# 随机选择一个事件
	var roll = randf()
	var cumulative_probability = 0.0
	
	for event in random_events:
		cumulative_probability += event.probability
		if roll <= cumulative_probability:
			trigger_event(event)
			return

func trigger_event(event_data: Dictionary):
	current_event = event_data
	event_active = true
	event_triggered.emit(event_data)
	
	print("事件触发: ", event_data.name)
	
	# 应用事件效果
	_apply_event_effect(event_data)
	
	# 设置事件结束定时器
	if event_data.has("duration"):
		await get_tree().create_timer(event_data.duration).timeout
		end_current_event()

func _apply_event_effect(event_data: Dictionary):
	var effect = event_data.get("effect", {})
	
	if effect.has("satisfaction"):
		GameManager.update_satisfaction(effect.satisfaction)
	
	if effect.has("cost"):
		Economy.spend_money(effect.cost)
	
	if effect.has("max_tourists"):
		GameManager.max_tourists += effect.max_tourists

func end_current_event():
	if not event_active:
		return
		
	print("事件结束: ", current_event.get("name", ""))
	event_ended.emit(current_event.get("id", ""))
	
	# 恢复事件效果
	_restore_event_effect(current_event)
	
	current_event = {}
	event_active = false

func _restore_event_effect(event_data: Dictionary):
	var effect = event_data.get("effect", {})
	
	# 恢复游客上限
	if effect.has("max_tourists"):
		GameManager.max_tourists -= effect.max_tourists

func get_current_event() -> Dictionary:
	return current_event

func is_event_active() -> bool:
	return event_active
