// Guidelines for Stockpiles. Items should always cost ~50% more to withdraw than was received for depositing.
// Export Prices should fall between the payout and the withdraw, unless the item is incredibly cheap.

/datum/stock/stockpile
	var/oversupply_amount = 999
	var/oversupply_payout = 0
	var/city_category = "Materials"
	var/city_amount = 0
	var/city_limit = 100
	var/accept_enabled = TRUE
	/// Catalog additions which depend on numeric stock are omitted on legacy rounds.
	var/virtual_only = FALSE
	/// Hold the stock through item/coin movement signals.
	var/city_stock_busy = FALSE
	/// Derived from the registered CITY categories at round start. Purchases require a separate opt-in.
	var/auto_eligible = FALSE
	var/auto_enabled = FALSE
	var/auto_floor = 10
	var/auto_batch = 5

/datum/stock/stockpile/New()
	. = ..()
	if(SStreasury.city_virtual_enabled)
		initialize_city_stock()

/datum/stock/stockpile/get_held_count()
	return SStreasury.city_virtual_enabled ? city_amount : ..()

/datum/stock/stockpile/get_payout_price(obj/item/I)
	if(SStreasury.city_virtual_enabled)
		return city_payout(I ? I.recipe_quality : 1)
	return held_items >= oversupply_amount ? oversupply_payout : payout_price

/datum/stock/stockpile/wood
	name = "Small Log"
	desc = "Wooden logs cut short for transport."
	item_type = /obj/item/grown/log/tree/small
	held_items = 5
	payout_price = 1
	withdraw_price = 6
	export_price = 5
	importexport_amt = 10
	oversupply_amount = 25

/datum/stock/stockpile/stone
	name = "Stone"
	desc = "Chunks of stone good for masonry and construction."
	item_type = /obj/item/natural/stone
	held_items = 5
	payout_price = 1
	withdraw_price = 4
	export_price = 3
	importexport_amt = 10
	oversupply_amount = 25

/datum/stock/stockpile/cloth
	name = "Cloth"
	desc = "Cloth sewn for further sewing and tailoring."
	item_type = /obj/item/natural/cloth
	held_items = 4
	payout_price = 1
	withdraw_price = 3
	export_price = 2
	importexport_amt = 10
	oversupply_amount = 20

/datum/stock/stockpile/hide
	name = "Hide"
	desc = "Hide stripped off of prey."
	item_type = /obj/item/natural/hide
	held_items = 0
	importexport_amt = 10
	payout_price = 4
	withdraw_price = 7
	export_price = 6
	importexport_amt = 10

/datum/stock/stockpile/cured
	name = "Cured Leather"
	desc = "Cured Leather ready to be worked."
	item_type = /obj/item/natural/hide/cured
	held_items = 4
	payout_price = 3
	withdraw_price = 15
	export_price = 12

/datum/stock/stockpile/silk
	name = "Silk"
	desc = "Strands of fine silk used for exotic weaving"
	item_type = /obj/item/natural/silk
	held_items = 4
	payout_price = 5
	withdraw_price = 8
	export_price = 7
	importexport_amt = 10

/datum/stock/stockpile/salt
	city_category = "Food"
	name = "Salt"
	desc = "Rock salt useful for curing and cooking."
	item_type = /obj/item/reagent_containers/powder/salt
	held_items = 5
	payout_price = 4
	withdraw_price = 6
	export_price = 5
	importexport_amt = 20
	stockpile_id = STOCK_FOOD

/datum/stock/stockpile/grain
	city_category = "Food"
	name = "Grain"
	desc = "Wheat grains primed for milling."
	item_type = /obj/item/reagent_containers/food/snacks/produce/grain/wheat
	held_items = 5
	payout_price = 2
	withdraw_price = 6
	export_price = 5
	importexport_amt = 20
	stockpile_id = STOCK_FOOD

/datum/stock/stockpile/oat
	city_category = "Food"
	name = "Oat"
	desc = "Oat grains primed for milling."
	item_type = /obj/item/reagent_containers/food/snacks/produce/grain/oat
	held_items = 5
	payout_price = 2
	withdraw_price = 6
	export_price = 5
	importexport_amt = 20
	stockpile_id = STOCK_FOOD

/datum/stock/stockpile/turnip
	city_category = "Food"
	name = "Turnips"
	desc = "A hearty root vegetable fit for soup."
	item_type = /obj/item/reagent_containers/food/snacks/produce/vegetable/turnip
	held_items = 2
	payout_price = 2
	withdraw_price = 5
	export_price = 4
	importexport_amt = 20
	stockpile_id = STOCK_FOOD

/datum/stock/stockpile/potato
	city_category = "Food"
	name = "Potatoes"
	desc = "A reliable if tough vegetable of Dwarven popularity."
	item_type = /obj/item/reagent_containers/food/snacks/produce/vegetable/potato
	held_items = 2
	payout_price = 2
	withdraw_price = 6
	export_price = 5
	importexport_amt = 20
	stockpile_id = STOCK_FOOD

/datum/stock/stockpile/borowiki
	city_category = "Food"
	name = "Borowiki"
	desc = "A hearty mushroom fit for stews and pies."
	item_type = /obj/item/reagent_containers/food/snacks/produce/mushroom/borowiki
	held_items = 2
	payout_price = 2
	withdraw_price = 7
	export_price = 4
	importexport_amt = 20
	stockpile_id = STOCK_FOOD

/datum/stock/stockpile/coal
	city_category = "Ore"
	name = "Coal"
	desc = "Chunks of coal used for fuel and alloying."
	item_type = /obj/item/ore/coal
	held_items = 5
	payout_price = 3
	withdraw_price = 6
	export_price = 5
	importexport_amt = 20
	stockpile_id = STOCK_METAL

/datum/stock/stockpile/copper
	city_category = "Ore"
	name = "Copper Ore"
	desc = "Raw unrefined copper."
	item_type = /obj/item/ore/copper
	held_items = 4
	payout_price = 2
	withdraw_price = 6
	export_price = 5
	importexport_amt = 10
	stockpile_id = STOCK_METAL

/datum/stock/stockpile/tin
	city_category = "Ore"
	name = "Tin Ore"
	desc = "Raw tin fit for alloying."
	item_type = /obj/item/ore/tin
	held_items = 4
	payout_price = 2
	withdraw_price = 7
	export_price = 6
	importexport_amt = 10
	stockpile_id = STOCK_METAL

/datum/stock/stockpile/iron
	city_category = "Ore"
	name = "Iron Ore"
	desc = "Raw unrefined iron."
	item_type = /obj/item/ore/iron
	held_items = 2
	payout_price = 4
	withdraw_price = 12
	export_price = 10
	importexport_amt = 10
	stockpile_id = STOCK_METAL

/datum/stock/stockpile/silver
	city_category = "Ore"
	name = "Silver Ore"
	desc = "Raw unrefined silver."
	item_type = /obj/item/ore/silver
	held_items = 4
	payout_price = 10
	withdraw_price = 22
	export_price = 30
	importexport_amt = 5
	stockpile_id = STOCK_METAL

/datum/stock/stockpile/gold
	city_category = "Ore"
	name = "Gold Ore"
	desc = "Raw unrefined gold."
	item_type = /obj/item/ore/gold
	held_items = 4
	payout_price = 15
	withdraw_price = 35
	export_price = 40
	importexport_amt = 5
	stockpile_id = STOCK_METAL
