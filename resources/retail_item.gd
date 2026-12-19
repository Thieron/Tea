class_name RetailItem
extends MenuItem
## Something a customer takes home from the Accessory Shelf: a shop mug, a gift teapot, a bag of
## loose-leaf tea or a bag of coffee beans. These aren't loaded from data/ like the menu: they're
## made by GameManager.get_available_retail(), so customers only ask for what the shop can sell
## right now (loose-leaf only for teas on today's menu, coffee beans only once coffee is on the
## menu, and nothing that's out of stock).

enum Kind { MUG, TEAPOT, LOOSE_TEA, COFFEE_BAG }

const SHELF_UPGRADE := &"accessory_shelf"
## Inventory used up when you take one from the shelf (restocked at the shop computer).
const STOCK := {
	Kind.MUG: &"gift_mugs",
	Kind.TEAPOT: &"gift_teapots",
	Kind.LOOSE_TEA: &"tea_bags",
	Kind.COFFEE_BAG: &"coffee_bags",
}
const PRICES := {Kind.MUG: 12, Kind.TEAPOT: 24, Kind.LOOSE_TEA: 9, Kind.COFFEE_BAG: 11}
## How often each comes up when a customer wants something from the shelf.
## (Loose-leaf's share is split between the teas on the menu.)
const WEIGHTS := {Kind.MUG: 1.0, Kind.TEAPOT: 0.5, Kind.LOOSE_TEA: 1.6, Kind.COFFEE_BAG: 1.0}
const KIND_NAMES := {Kind.MUG: "shop mug", Kind.TEAPOT: "gift teapot", Kind.LOOSE_TEA: "tea bag",
	Kind.COFFEE_BAG: "bag of coffee beans"}

var kind: Kind = Kind.MUG
## The tea in a loose-leaf bag (null for everything else).
var tea: TeaRecipe = null

static var _made: Dictionary = {}


## One shared RetailItem per kind (and per tea for loose-leaf), so orders compare cleanly.
static func make(new_kind: Kind, new_tea: TeaRecipe = null) -> RetailItem:
	var key := "%d_%s" % [new_kind, String(new_tea.id) if new_tea else ""]
	if _made.has(key):
		return _made[key]
	var item := RetailItem.new()
	item.kind = new_kind
	item.tea = new_tea
	item.id = StringName("retail_" + key)
	item.display_name = item._make_name()
	item.base_price = PRICES[new_kind]
	item.max_tip = 2
	item.xp_reward = 6
	_made[key] = item
	return item


## "Earl Grey", "Matcha" (for the Matcha Latte), "Peach Tea" (for the Peach Iced Tea).
static func leaf_name(recipe: TeaRecipe) -> String:
	if recipe == null:
		return "tea"
	return recipe.display_name.replace(" Latte", "").replace("Iced Tea", "Tea")


static func stock_id(for_kind: Kind) -> StringName:
	return STOCK[for_kind]


## Sets how often customers pick it (see WEIGHTS) and returns it.
static func with_weight(item: RetailItem, weight: float) -> RetailItem:
	item.popularity = maxf(weight, 0.1)
	return item


func _make_name() -> String:
	match kind:
		Kind.MUG:
			return "Shop Mug"
		Kind.TEAPOT:
			return "Gift Teapot"
		Kind.LOOSE_TEA:
			return "%s Loose-Leaf" % leaf_name(tea)
	return "Coffee Beans"


func get_category() -> MenuItem.Category:
	return MenuItem.Category.RETAIL


## Colour for chips: the tea's tin for loose-leaf.
func get_color() -> Color:
	if kind == Kind.LOOSE_TEA and tea:
		return tea.tin_color
	return Color("c9a878")


func get_order_name(_temperature: MenuItem.Temperature, _extras: int) -> String:
	return "%s (to take home)" % display_name


func matches_item(item: Holdable, _temperature: MenuItem.Temperature) -> bool:
	var good := item as RetailGood
	return good != null and good.matches(self)
