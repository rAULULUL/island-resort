extends Node

# 经济系统 - 管理金币、收入和支出

signal money_changed(new_amount: int)
signal income_changed(new_income: int)

var money: int = 5000  # 初始资金
var daily_income_amount: int = 0
var daily_expense_amount: int = 0

# 收入来源
var facility_income: Dictionary = {}  # 设施ID -> 收入

func _ready():
	print("经济系统已启动")
	emit_money_changed()

func add_money(amount: int):
	money += amount
	emit_money_changed()

func spend_money(amount: int) -> bool:
	if money >= amount:
		money -= amount
		emit_money_changed()
		return true
	return false

func can_afford(amount: int) -> bool:
	return money >= amount

func emit_money_changed():
	money_changed.emit(money)

# 注册设施收入
func register_facility_income(facility_id: String, income: int):
	facility_income[facility_id] = income
	_recalculate_daily_income()

# 移除设施收入
func unregister_facility_income(facility_id: String):
	facility_income.erase(facility_id)
	_recalculate_daily_income()

func _recalculate_daily_income():
	daily_income_amount = 0
	for income in facility_income.values():
		daily_income_amount += income
	income_changed.emit(daily_income_amount - daily_expense_amount)

# 每日结算
func daily_income():
	var net_income = daily_income_amount - daily_expense_amount
	add_money(net_income)
	print("每日结算: +", net_income, " 金币")

# 设置每日维护费用
func set_daily_expense(expense: int):
	daily_expense_amount = expense
	_recalculate_daily_income()
