extends Control

# UI管理器 - 处理所有UI更新和交互

@onready var money_label: Label = $TopBar/MoneyLabel
@onready var day_label: Label = $TopBar/DayLabel
@onready var tourist_label: Label = $TopBar/TouristLabel
@onready var income_label: Label = $TopBar/IncomeLabel
@onready var event_panel: Panel = $EventPanel
@onready var event_title: Label = $EventPanel/EventTitle
@onready var event_desc: Label = $EventPanel/EventDesc
@onready var building_list: VBoxContainer = $BuildMenu/ScrollContainer/BuildingList

var building_data: Dictionary = {}
var building_buttons: Array = []

func _ready():
	print("UI管理器已启动")
	
	# 连接信号
	Economy.money_changed.connect(_on_money_changed)
	Economy.income_changed.connect(_on_income_changed)
	GameManager.day_changed.connect(_on_day_changed)
	EventManager.event_triggered.connect(_on_event_triggered)
	EventManager.event_ended.connect(_on_event_ended)
	
	# 加载建筑数据
	_load_building_data()
	
	# 创建建筑按钮
	_create_building_buttons()
	
	# 初始化显示
	_update_all_labels()

func _load_building_data():
	var file = FileAccess.open("res://data/buildings.json", FileAccess.READ)
	if file:
		var json = JSON.new()
		var error = json.parse(file.get_as_text())
		if error == OK:
			building_data = json.data
		else:
			print("JSON解析错误: ", json.get_error_message())
	else:
		print("无法打开建筑数据文件")

func _create_building_buttons():
	if not building_data.has("facilities"):
		return
		
	for facility in building_data.facilities:
		var button = Button.new()
		button.text = facility.name + "\n💰" + str(facility.cost)
		button.custom_minimum_size = Vector2(140, 60)
		button.alignment = HORIZONTAL_ALIGNMENT_CENTER
		
		# 存储建筑数据到按钮
		button.set_meta("building_data", facility)
		
		# 连接点击信号
		button.pressed.connect(_on_building_button_pressed.bind(facility))
		
		building_list.add_child(button)
		building_buttons.append(button)

func _on_building_button_pressed(facility_data: Dictionary):
	print("选择建筑: ", facility_data.name)
	
	# 检查资金
	if not Economy.can_afford(facility_data.cost):
		print("资金不足！")
		return
	
	# 进入建造模式
	var building_system = get_node("../../BuildingSystem")
	if building_system:
		building_system.enter_build_mode(facility_data)

func _on_money_changed(new_amount: int):
	money_label.text = "💰 " + str(new_amount)
	
	# 更新按钮可用状态
	_update_button_states()

func _on_income_changed(new_income: int):
	var sign = "+" if new_income >= 0 else ""
	income_label.text = "📈 " + sign + str(new_income) + "/天"

func _on_day_changed(new_day: int):
	day_label.text = "📅 第 " + str(new_day) + " 天"

func _update_all_labels():
	money_label.text = "💰 " + str(Economy.money)
	day_label.text = "📅 第 " + str(GameManager.current_day) + " 天"
	tourist_label.text = "👥 " + str(GameManager.total_tourists) + "/" + str(GameManager.max_tourists)
	
	var net_income = Economy.daily_income_amount - Economy.daily_expense_amount
	var sign = "+" if net_income >= 0 else ""
	income_label.text = "📈 " + sign + str(net_income) + "/天"

func _update_button_states():
	for button in building_buttons:
		var facility_data = button.get_meta("building_data")
		if facility_data:
			button.disabled = not Economy.can_afford(facility_data.cost)

func _on_event_triggered(event_data: Dictionary):
	event_title.text = event_data.get("name", "事件")
	event_desc.text = event_data.get("description", "")
	event_panel.visible = true
	
	# 5秒后自动隐藏
	await get_tree().create_timer(5.0).timeout
	event_panel.visible = false

func _on_event_ended(_event_id: String):
	event_panel.visible = false

func _process(_delta):
	# 更新游客数量显示
	tourist_label.text = "👥 " + str(GameManager.total_tourists) + "/" + str(GameManager.max_tourists)
