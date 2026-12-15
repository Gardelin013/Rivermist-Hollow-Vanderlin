/*
#define STEEL_INT 8
#define IRON_INT 6
#define LEATHER_INT 3
#define CLOTH_INT 3

/obj/item
	var/integrity_scaled = FALSE

/obj/item/Initialize()
	. = ..()

	apply_item_scaling()


/obj/item/proc/apply_item_scaling()

	if(integrity_scaled)
		return

	integrity_scaled = TRUE

	var/mult = get_integrity_multiplier()

	if(mult <= 1)
		return

	// durability scaling
	max_integrity *= mult
	atom_integrity = max_integrity

	// blade scaling
	if(max_blade_int > 0)
		max_blade_int *= mult
		blade_int *= mult
		dismember_blade_int *= mult

/obj/item/proc/get_integrity_multiplier()
	var/mult = 1

	switch(max_integrity)
		if(INTEGRITY_STRONGEST) // steel
			mult = STEEL_INT
		if(INTEGRITY_STRONG) // iron
			mult = IRON_INT
		if(INTEGRITY_STANDARD) // leather
			mult = LEATHER_INT
		if(INTEGRITY_POOR) // cloth
			mult = CLOTH_INT
	if(mult == 1 && max_integrity > INTEGRITY_WORST)
		mult = 3

	return mult

#undef STEEL_INT
#undef IRON_INT
#undef LEATHER_INT
#undef CLOTH_INT
*/
