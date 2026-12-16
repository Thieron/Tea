extends Interactable
## Look at a customer to see what they're up to (and what they ordered). Info only.


func get_prompt(_player: Player) -> String:
	var customer := get_parent() as Customer
	return customer.get_status_text() if customer else ""


func can_interact(_player: Player) -> bool:
	return false
