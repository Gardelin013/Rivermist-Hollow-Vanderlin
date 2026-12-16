/// Category order is shared by the public CITY terminals and NERVMASTER.
/proc/rmh_city_category_labels()
	if(!SStreasury.city_virtual_enabled)
		return list("Materials", "Food", "Ore")
	return list("Animal", "Fruit", "Seafood", "Vegetable", "Alchemy", "Raw Materials", "Refined Materials")

/datum/stock/stockpile/catalog
	virtual_only = TRUE
	stable_price = TRUE

/datum/stock/stockpile/catalog/New()
	. = ..()
	var/obj/item/stocked_type = item_type
	desc = initial(stocked_type.desc)

/datum/stock/stockpile/catalog/animal
	city_category = "Animal"

/datum/stock/stockpile/catalog/fruit
	city_category = "Fruit"

/datum/stock/stockpile/catalog/seafood
	city_category = "Seafood"

/datum/stock/stockpile/catalog/vegetable
	city_category = "Vegetable"

/datum/stock/stockpile/catalog/alchemy
	city_category = "Alchemy"

/datum/stock/stockpile/catalog/material
	city_category = "Raw Materials"

/datum/stock/stockpile/catalog/refined
	city_category = "Refined Materials"

/datum/stock/stockpile/catalog/animal/poultry
	name = "Poultry"
	item_type = /obj/item/reagent_containers/food/snacks/meat/poultry
	payout_price = 3
	export_price = 4
	withdraw_price = 5
	city_limit = 30
	held_items = 5
	importexport_amt = 5

/datum/stock/stockpile/catalog/animal/steak
	name = "Steak"
	item_type = /obj/item/reagent_containers/food/snacks/meat/steak
	payout_price = 4
	export_price = 5
	withdraw_price = 6
	city_limit = 50
	held_items = 8
	importexport_amt = 10

/datum/stock/stockpile/catalog/animal/fat
	name = "Fat"
	item_type = /obj/item/reagent_containers/food/snacks/fat
	payout_price = 2
	export_price = 3
	withdraw_price = 4
	city_limit = 30
	held_items = 5
	importexport_amt = 5

/datum/stock/stockpile/catalog/animal/tallow
	name = "Tallow"
	item_type = /obj/item/reagent_containers/food/snacks/tallow
	payout_price = 3
	export_price = 4
	withdraw_price = 5
	city_limit = 25
	held_items = 3
	importexport_amt = 5

/datum/stock/stockpile/catalog/animal/bone
	name = "Bone"
	item_type = /obj/item/natural/bone
	payout_price = 1
	export_price = 2
	withdraw_price = 3
	city_limit = 40
	held_items = 0
	importexport_amt = 10

/datum/stock/stockpile/catalog/animal/honey
	name = "Honey"
	item_type = /obj/item/reagent_containers/food/snacks/spiderhoney/honey
	payout_price = 4
	export_price = 5
	withdraw_price = 7
	city_limit = 20
	held_items = 2
	importexport_amt = 5

/datum/stock/stockpile/catalog/animal/egg
	name = "Egg"
	item_type = /obj/item/reagent_containers/food/snacks/egg
	payout_price = 2
	export_price = 3
	withdraw_price = 4
	city_limit = 40
	held_items = 8
	importexport_amt = 10

/datum/stock/stockpile/catalog/animal/butter
	name = "Butter"
	item_type = /obj/item/reagent_containers/food/snacks/butter
	payout_price = 4
	export_price = 5
	withdraw_price = 7
	city_limit = 25
	held_items = 3
	importexport_amt = 5

/datum/stock/stockpile/catalog/animal/cheese
	name = "Cheese"
	item_type = /obj/item/reagent_containers/food/snacks/cheese
	payout_price = 4
	export_price = 5
	withdraw_price = 7
	city_limit = 30
	held_items = 5
	importexport_amt = 5

/datum/stock/stockpile/catalog/animal/feather
	name = "Feather"
	item_type = /obj/item/natural/feather
	payout_price = 1
	export_price = 2
	withdraw_price = 3
	city_limit = 40
	held_items = 0
	importexport_amt = 10

/datum/stock/stockpile/catalog/fruit/pineapple
	name = "Pineapple"
	item_type = /obj/item/reagent_containers/food/snacks/produce/fruit/pineapple
	payout_price = 3
	export_price = 4
	withdraw_price = 5
	city_limit = 20
	held_items = 2
	importexport_amt = 5
	city_max_quality = 4

/datum/stock/stockpile/catalog/fruit/pear
	name = "Pear"
	item_type = /obj/item/reagent_containers/food/snacks/produce/fruit/pear
	payout_price = 2
	export_price = 3
	withdraw_price = 4
	city_limit = 30
	held_items = 4
	importexport_amt = 5
	city_max_quality = 4

/datum/stock/stockpile/catalog/fruit/raspberry
	name = "Raspberry"
	item_type = /obj/item/reagent_containers/food/snacks/produce/fruit/raspberry
	payout_price = 2
	export_price = 3
	withdraw_price = 4
	city_limit = 30
	held_items = 4
	importexport_amt = 5
	city_max_quality = 4

/datum/stock/stockpile/catalog/fruit/plum
	name = "Plum"
	item_type = /obj/item/reagent_containers/food/snacks/produce/fruit/plum
	payout_price = 2
	export_price = 3
	withdraw_price = 4
	city_limit = 30
	held_items = 4
	importexport_amt = 5
	city_max_quality = 4

/datum/stock/stockpile/catalog/fruit/strawberry
	name = "Strawberry"
	item_type = /obj/item/reagent_containers/food/snacks/produce/fruit/strawberry
	payout_price = 2
	export_price = 3
	withdraw_price = 4
	city_limit = 30
	held_items = 4
	importexport_amt = 5
	city_max_quality = 4

/datum/stock/stockpile/catalog/fruit/lime
	name = "Lime"
	item_type = /obj/item/reagent_containers/food/snacks/produce/fruit/lime
	payout_price = 2
	export_price = 3
	withdraw_price = 4
	city_limit = 25
	held_items = 3
	importexport_amt = 5
	city_max_quality = 4

/datum/stock/stockpile/catalog/fruit/mango
	name = "Mango"
	item_type = /obj/item/reagent_containers/food/snacks/produce/fruit/mango
	payout_price = 3
	export_price = 4
	withdraw_price = 5
	city_limit = 20
	held_items = 2
	importexport_amt = 5
	city_max_quality = 4

/datum/stock/stockpile/catalog/fruit/mangosteen
	name = "Mangosteen"
	item_type = /obj/item/reagent_containers/food/snacks/produce/fruit/mangosteen
	payout_price = 3
	export_price = 4
	withdraw_price = 5
	city_limit = 20
	held_items = 2
	importexport_amt = 5
	city_max_quality = 4

/datum/stock/stockpile/catalog/fruit/tangerine
	name = "Tangerine"
	item_type = /obj/item/reagent_containers/food/snacks/produce/fruit/tangerine
	payout_price = 2
	export_price = 3
	withdraw_price = 4
	city_limit = 25
	held_items = 3
	importexport_amt = 5
	city_max_quality = 4

/datum/stock/stockpile/catalog/fruit/apple
	name = "Apple"
	item_type = /obj/item/reagent_containers/food/snacks/produce/fruit/apple
	payout_price = 2
	export_price = 3
	withdraw_price = 4
	city_limit = 50
	held_items = 10
	importexport_amt = 10
	city_max_quality = 4

/datum/stock/stockpile/catalog/fruit/avocado
	name = "Avocado"
	item_type = /obj/item/reagent_containers/food/snacks/produce/fruit/avocado
	payout_price = 3
	export_price = 4
	withdraw_price = 5
	city_limit = 20
	held_items = 2
	importexport_amt = 5
	city_max_quality = 4

/datum/stock/stockpile/catalog/fruit/jacksberry
	name = "Jacksberry"
	item_type = /obj/item/reagent_containers/food/snacks/produce/fruit/jacksberry
	payout_price = 2
	export_price = 3
	withdraw_price = 4
	city_limit = 50
	held_items = 8
	importexport_amt = 10
	city_max_quality = 4

/datum/stock/stockpile/catalog/fruit/pumpkin
	name = "Pumpkin"
	item_type = /obj/item/reagent_containers/food/snacks/produce/vegetable/pumpkin
	payout_price = 3
	export_price = 4
	withdraw_price = 5
	city_limit = 25
	held_items = 3
	importexport_amt = 5
	city_max_quality = 4

/datum/stock/stockpile/catalog/fruit/blackberry
	name = "Blackberry"
	item_type = /obj/item/reagent_containers/food/snacks/produce/fruit/blackberry
	payout_price = 2
	export_price = 3
	withdraw_price = 4
	city_limit = 30
	held_items = 4
	importexport_amt = 5
	city_max_quality = 4

/datum/stock/stockpile/catalog/fruit/dragonfruit
	name = "Dragonfruit"
	item_type = /obj/item/reagent_containers/food/snacks/produce/fruit/dragonfruit
	payout_price = 4
	export_price = 5
	withdraw_price = 7
	city_limit = 15
	held_items = 0
	importexport_amt = 5
	city_max_quality = 4

/datum/stock/stockpile/catalog/fruit/lemon
	name = "Lemon"
	item_type = /obj/item/reagent_containers/food/snacks/produce/fruit/lemon
	payout_price = 2
	export_price = 3
	withdraw_price = 4
	city_limit = 25
	held_items = 3
	importexport_amt = 5
	city_max_quality = 4

/datum/stock/stockpile/catalog/seafood/mince
	name = "Fish mince"
	item_type = /obj/item/reagent_containers/food/snacks/meat/mince/fish
	payout_price = 2
	export_price = 3
	withdraw_price = 4
	city_limit = 50
	held_items = 5
	importexport_amt = 10
	city_max_quality = 4

/datum/stock/stockpile/catalog/seafood/shrimp
	name = "Shrimp"
	item_type = /obj/item/reagent_containers/food/snacks/fish/shrimp
	payout_price = 1
	export_price = 2
	withdraw_price = 3
	city_limit = 25
	held_items = 0
	importexport_amt = 5
	city_max_quality = 4

/datum/stock/stockpile/catalog/seafood/eel
	name = "Eel"
	item_type = /obj/item/reagent_containers/food/snacks/fish/eel
	payout_price = 3
	export_price = 4
	withdraw_price = 5
	city_limit = 15
	held_items = 0
	importexport_amt = 5
	city_max_quality = 4

/datum/stock/stockpile/catalog/seafood/clownfish
	name = "Clownfish"
	item_type = /obj/item/reagent_containers/food/snacks/fish/clownfish
	payout_price = 5
	export_price = 7
	withdraw_price = 10
	city_limit = 10
	held_items = 0
	importexport_amt = 2
	city_max_quality = 4

/datum/stock/stockpile/catalog/seafood/carp
	name = "Carp"
	item_type = /obj/item/reagent_containers/food/snacks/fish/carp
	payout_price = 4
	export_price = 5
	withdraw_price = 7
	city_limit = 25
	held_items = 0
	importexport_amt = 5
	city_max_quality = 4

/datum/stock/stockpile/catalog/seafood/anglerfish
	name = "Anglerfish"
	item_type = /obj/item/reagent_containers/food/snacks/fish/angler
	payout_price = 6
	export_price = 8
	withdraw_price = 10
	city_limit = 10
	held_items = 0
	importexport_amt = 2
	city_max_quality = 4

/datum/stock/stockpile/catalog/vegetable/waddle
	name = "Waddle"
	item_type = /obj/item/reagent_containers/food/snacks/produce/mushroom/waddle
	payout_price = 2
	export_price = 3
	withdraw_price = 4
	city_limit = 20
	held_items = 0
	importexport_amt = 5
	city_max_quality = 4

/datum/stock/stockpile/catalog/vegetable/merkel
	name = "Merkel"
	item_type = /obj/item/reagent_containers/food/snacks/produce/mushroom/merkel
	payout_price = 2
	export_price = 3
	withdraw_price = 4
	city_limit = 20
	held_items = 0
	importexport_amt = 5
	city_max_quality = 4

/datum/stock/stockpile/catalog/vegetable/caveweep
	name = "Caveweep"
	item_type = /obj/item/reagent_containers/food/snacks/produce/mushroom/caveweep
	payout_price = 3
	export_price = 4
	withdraw_price = 5
	city_limit = 20
	held_items = 0
	importexport_amt = 5
	city_max_quality = 4

/datum/stock/stockpile/catalog/vegetable/capillus
	name = "Capillus"
	item_type = /obj/item/reagent_containers/food/snacks/produce/mushroom/capillus
	payout_price = 2
	export_price = 3
	withdraw_price = 4
	city_limit = 20
	held_items = 0
	importexport_amt = 5
	city_max_quality = 4

/datum/stock/stockpile/catalog/vegetable/borowiki
	name = "Borowiki"
	item_type = /obj/item/reagent_containers/food/snacks/produce/mushroom/borowiki
	payout_price = 2
	export_price = 3
	withdraw_price = 4
	city_limit = 25
	held_items = 3
	importexport_amt = 5
	city_max_quality = 4

/datum/stock/stockpile/catalog/vegetable/poppy
	name = "Poppy"
	item_type = /obj/item/reagent_containers/food/snacks/produce/poppy
	payout_price = 2
	export_price = 3
	withdraw_price = 4
	city_limit = 30
	held_items = 3
	importexport_amt = 5
	city_max_quality = 4

/datum/stock/stockpile/catalog/vegetable/oat
	name = "Oat"
	item_type = /obj/item/reagent_containers/food/snacks/produce/grain/oat
	payout_price = 2
	export_price = 3
	withdraw_price = 4
	city_limit = 60
	held_items = 10
	importexport_amt = 10
	city_max_quality = 4

/datum/stock/stockpile/catalog/vegetable/wheat
	name = "Wheat"
	item_type = /obj/item/reagent_containers/food/snacks/produce/grain/wheat
	payout_price = 2
	export_price = 3
	withdraw_price = 4
	city_limit = 80
	held_items = 15
	importexport_amt = 10
	city_max_quality = 4

/datum/stock/stockpile/catalog/vegetable/cabbage
	name = "Cabbage"
	item_type = /obj/item/reagent_containers/food/snacks/produce/vegetable/cabbage
	payout_price = 2
	export_price = 3
	withdraw_price = 4
	city_limit = 40
	held_items = 6
	importexport_amt = 10
	city_max_quality = 4

/datum/stock/stockpile/catalog/vegetable/onion
	name = "Onion"
	item_type = /obj/item/reagent_containers/food/snacks/produce/vegetable/onion
	payout_price = 2
	export_price = 3
	withdraw_price = 4
	city_limit = 40
	held_items = 6
	importexport_amt = 10
	city_max_quality = 4

/datum/stock/stockpile/catalog/vegetable/potato
	name = "Potato"
	item_type = /obj/item/reagent_containers/food/snacks/produce/vegetable/potato
	payout_price = 2
	export_price = 3
	withdraw_price = 4
	city_limit = 50
	held_items = 8
	importexport_amt = 10
	city_max_quality = 4

/datum/stock/stockpile/catalog/vegetable/turnip
	name = "Turnip"
	item_type = /obj/item/reagent_containers/food/snacks/produce/vegetable/turnip
	payout_price = 2
	export_price = 3
	withdraw_price = 4
	city_limit = 40
	held_items = 6
	importexport_amt = 10
	city_max_quality = 4

/datum/stock/stockpile/catalog/vegetable/coffee
	name = "Coffee beans"
	item_type = /obj/item/reagent_containers/food/snacks/produce/coffeebeans
	payout_price = 3
	export_price = 4
	withdraw_price = 5
	city_limit = 30
	held_items = 4
	importexport_amt = 5
	city_max_quality = 4

/datum/stock/stockpile/catalog/vegetable/tea
	name = "Dried tea leaves"
	item_type = /obj/item/reagent_containers/food/snacks/produce/tealeaves_dry
	payout_price = 3
	export_price = 4
	withdraw_price = 5
	city_limit = 30
	held_items = 4
	importexport_amt = 5

/datum/stock/stockpile/catalog/vegetable/sugar
	name = "Sugar"
	item_type = /obj/item/reagent_containers/food/snacks/sugar
	payout_price = 3
	export_price = 4
	withdraw_price = 5
	city_limit = 40
	held_items = 5
	importexport_amt = 10
	city_max_quality = 4

/datum/stock/stockpile/catalog/alchemy/dried_westleach
	name = "Dried westleach"
	item_type = /obj/item/reagent_containers/food/snacks/produce/dry_westleach
	payout_price = 3
	export_price = 4
	withdraw_price = 5
	city_limit = 20
	held_items = 0
	importexport_amt = 5

/datum/stock/stockpile/catalog/alchemy/dried_swampweed
	name = "Dried swampweed"
	item_type = /obj/item/reagent_containers/food/snacks/produce/swampweed_dried
	payout_price = 3
	export_price = 4
	withdraw_price = 5
	city_limit = 20
	held_items = 0
	importexport_amt = 5

/datum/stock/stockpile/catalog/alchemy/manabloom
	name = "Manabloom"
	item_type = /obj/item/reagent_containers/food/snacks/produce/manabloom
	payout_price = 4
	export_price = 5
	withdraw_price = 7
	city_limit = 20
	held_items = 0
	importexport_amt = 5
	city_max_quality = 4

/datum/stock/stockpile/catalog/alchemy/leech
	name = "Leech"
	item_type = /obj/item/natural/worms/leech
	payout_price = 2
	export_price = 3
	withdraw_price = 4
	city_limit = 20
	held_items = 0
	importexport_amt = 5
	city_subtypes = TRUE

/datum/stock/stockpile/catalog/alchemy/bone
	name = "Tail bone"
	item_type = /obj/item/alch/bone
	payout_price = 1
	export_price = 2
	withdraw_price = 3
	city_limit = 40
	held_items = 0
	importexport_amt = 10

/datum/stock/stockpile/catalog/alchemy/horn
	name = "Horn"
	item_type = /obj/item/alch/horn
	payout_price = 5
	export_price = 7
	withdraw_price = 10
	city_limit = 15
	held_items = 0
	importexport_amt = 5

/datum/stock/stockpile/catalog/alchemy/small_mana_crystal
	name = "Small mana crystal"
	item_type = /obj/item/mana_battery/mana_crystal/small
	payout_price = 6
	export_price = 8
	withdraw_price = 12
	city_limit = 10
	held_items = 0
	importexport_amt = 2

/datum/stock/stockpile/catalog/alchemy/viscera
	name = "Viscera"
	item_type = /obj/item/alch/viscera
	payout_price = 3
	export_price = 4
	withdraw_price = 5
	city_limit = 20
	held_items = 0
	importexport_amt = 5

/datum/stock/stockpile/catalog/material/wood
	name = "Small log"
	item_type = /obj/item/grown/log/tree/small
	payout_price = 2
	export_price = 3
	withdraw_price = 4
	city_limit = 100
	held_items = 15
	importexport_amt = 10

/datum/stock/stockpile/catalog/material/stone
	name = "Stone"
	item_type = /obj/item/natural/stone
	payout_price = 1
	export_price = 2
	withdraw_price = 3
	city_limit = 100
	held_items = 15
	importexport_amt = 10

/datum/stock/stockpile/catalog/material/clay
	name = "Clay"
	item_type = /obj/item/natural/clay
	payout_price = 1
	export_price = 2
	withdraw_price = 3
	city_limit = 60
	held_items = 8
	importexport_amt = 10

/datum/stock/stockpile/catalog/material/coal
	name = "Coal"
	item_type = /obj/item/ore/coal
	payout_price = 3
	export_price = 4
	withdraw_price = 5
	city_limit = 80
	held_items = 12
	importexport_amt = 10
	city_max_quality = 4

/datum/stock/stockpile/catalog/material/charcoal
	name = "Charcoal"
	item_type = /obj/item/ore/coal/charcoal
	payout_price = 2
	export_price = 3
	withdraw_price = 4
	city_limit = 50
	held_items = 5
	importexport_amt = 10

/datum/stock/stockpile/catalog/material/salt
	name = "Salt"
	item_type = /obj/item/reagent_containers/powder/salt
	payout_price = 3
	export_price = 4
	withdraw_price = 5
	city_limit = 40
	held_items = 5
	importexport_amt = 10

/datum/stock/stockpile/catalog/material/iron_ore
	name = "Iron ore"
	item_type = /obj/item/ore/iron
	payout_price = 4
	export_price = 5
	withdraw_price = 7
	city_limit = 60
	held_items = 8
	importexport_amt = 10
	city_max_quality = 4

/datum/stock/stockpile/catalog/material/gold_ore
	name = "Gold ore"
	item_type = /obj/item/ore/gold
	payout_price = 7
	export_price = 9
	withdraw_price = 13
	city_limit = 20
	held_items = 0
	importexport_amt = 5
	city_max_quality = 4

/datum/stock/stockpile/catalog/material/silver_ore
	name = "Silver ore"
	item_type = /obj/item/ore/silver
	payout_price = 6
	export_price = 8
	withdraw_price = 11
	city_limit = 20
	held_items = 0
	importexport_amt = 5
	city_max_quality = 4

/datum/stock/stockpile/catalog/material/tin_ore
	name = "Tin ore"
	item_type = /obj/item/ore/tin
	payout_price = 3
	export_price = 4
	withdraw_price = 5
	city_limit = 40
	held_items = 5
	importexport_amt = 10
	city_max_quality = 4

/datum/stock/stockpile/catalog/material/copper_ore
	name = "Copper ore"
	item_type = /obj/item/ore/copper
	payout_price = 2
	export_price = 3
	withdraw_price = 4
	city_limit = 40
	held_items = 5
	importexport_amt = 10
	city_max_quality = 4

/datum/stock/stockpile/catalog/material/cinnabar
	name = "Cinnabar"
	item_type = /obj/item/ore/cinnabar
	payout_price = 3
	export_price = 4
	withdraw_price = 5
	city_limit = 25
	held_items = 0
	importexport_amt = 5
	city_max_quality = 4

/datum/stock/stockpile/catalog/material/cloth
	name = "Cloth"
	item_type = /obj/item/natural/cloth
	payout_price = 2
	export_price = 3
	withdraw_price = 4
	city_limit = 60
	held_items = 8
	importexport_amt = 10

/datum/stock/stockpile/catalog/material/fibers
	name = "Fibers"
	item_type = /obj/item/natural/fibers
	payout_price = 1
	export_price = 2
	withdraw_price = 3
	city_limit = 80
	held_items = 10
	importexport_amt = 10

/datum/stock/stockpile/catalog/material/silk
	name = "Silk"
	item_type = /obj/item/natural/silk
	payout_price = 4
	export_price = 5
	withdraw_price = 7
	city_limit = 25
	held_items = 3
	importexport_amt = 5

/datum/stock/stockpile/catalog/material/fur
	name = "Fur"
	item_type = /obj/item/natural/fur
	payout_price = 3
	export_price = 4
	withdraw_price = 5
	city_limit = 25
	held_items = 0
	importexport_amt = 5
	city_subtypes = TRUE

/datum/stock/stockpile/catalog/material/hide
	name = "Hide"
	item_type = /obj/item/natural/hide
	payout_price = 3
	export_price = 4
	withdraw_price = 5
	city_limit = 35
	held_items = 0
	importexport_amt = 5

/datum/stock/stockpile/catalog/material/cured
	name = "Cured hide"
	item_type = /obj/item/natural/hide/cured
	payout_price = 5
	export_price = 6
	withdraw_price = 8
	city_limit = 35
	held_items = 4
	importexport_amt = 5

/datum/stock/stockpile/catalog/refined/glass
	name = "Glass"
	item_type = /obj/item/natural/glass
	payout_price = 3
	export_price = 4
	withdraw_price = 5
	city_limit = 40
	held_items = 4
	importexport_amt = 10

/datum/stock/stockpile/catalog/refined/plank
	name = "Wooden Plank"
	item_type = /obj/item/natural/wood/plank
	payout_price = 3
	export_price = 4
	withdraw_price = 5
	city_limit = 40
	held_items = 4
	importexport_amt = 10

/datum/stock/stockpile/catalog/refined/stoneblock
	name = "Stone Block"
	item_type = /obj/item/natural/stoneblock
	payout_price = 3
	export_price = 4
	withdraw_price = 5
	city_limit = 40
	held_items = 4
	importexport_amt = 10

/datum/stock/stockpile/catalog/refined/iron_ingot
	name = "Iron ingot"
	item_type = /obj/item/ingot/iron
	payout_price = 6
	export_price = 8
	withdraw_price = 11
	city_limit = 25
	held_items = 3
	importexport_amt = 5
	city_min_quality = 0
	city_max_quality = 4

/datum/stock/stockpile/catalog/refined/copper_ingot
	name = "Copper ingot"
	item_type = /obj/item/ingot/copper
	payout_price = 4
	export_price = 5
	withdraw_price = 7
	city_limit = 20
	held_items = 2
	importexport_amt = 5
	city_min_quality = 0
	city_max_quality = 4

/datum/stock/stockpile/catalog/refined/tin_ingot
	name = "Tin ingot"
	item_type = /obj/item/ingot/tin
	payout_price = 4
	export_price = 5
	withdraw_price = 7
	city_limit = 20
	held_items = 2
	importexport_amt = 5
	city_min_quality = 0
	city_max_quality = 4

/datum/stock/stockpile/catalog/refined/bronze_ingot
	name = "Bronze ingot"
	item_type = /obj/item/ingot/bronze
	payout_price = 6
	export_price = 8
	withdraw_price = 11
	city_limit = 20
	held_items = 0
	importexport_amt = 5
	city_min_quality = 0
	city_max_quality = 4

/datum/stock/stockpile/catalog/refined/silver_ingot
	name = "Silver ingot"
	item_type = /obj/item/ingot/silver
	payout_price = 10
	export_price = 13
	withdraw_price = 18
	city_limit = 8
	held_items = 0
	importexport_amt = 2
	city_min_quality = 0
	city_max_quality = 4

/datum/stock/stockpile/catalog/refined/gold_ingot
	name = "Gold ingot"
	item_type = /obj/item/ingot/gold
	payout_price = 12
	export_price = 16
	withdraw_price = 22
	city_limit = 8
	held_items = 0
	importexport_amt = 2
	city_min_quality = 0
	city_max_quality = 4

/datum/stock/stockpile/catalog/refined/thaumic_ingot
	name = "Thaumic ingot"
	item_type = /obj/item/ingot/thaumic
	payout_price = 8
	export_price = 11
	withdraw_price = 16
	city_limit = 8
	held_items = 0
	importexport_amt = 2
	city_min_quality = 0
	city_max_quality = 4
