// Coloured blood stains: greyscale sprites tinted with the blood colour (approach after Azure Peak).

/// TRUE if the greyscale blood sprite file has this icon state.
/proc/greyscale_blood_state_exists(state)
	var/static/list/grey_states
	if(!grey_states)
		grey_states = list()
		for(var/grey_state in icon_states('icons/effects/blood_greyscale.dmi'))
			grey_states[grey_state] = TRUE
	if(!state)
		return FALSE
	return !!grey_states[state]

/// Colour matrix that maps a red blood sprite's red channel onto the tint.
/proc/blood_tint_matrix(tint, gain = 1)
	var/list/rgb = rgb2num(tint)
	var/scale = gain / 255
	return list(rgb[1] * scale, rgb[2] * scale, rgb[3] * scale, 0, 0, 0, 0, 0, 0, 0, 0, 0)

/// Darker shade of a blood tint for dried stains.
/proc/dried_blood_tint(tint)
	var/list/rgb = rgb2num(tint)
	return rgb(rgb[1] * 0.6, rgb[2] * 0.6, rgb[3] * 0.6)

/// Tint of the newest blood in this atom's blood record, or null when that blood uses the red sprites.
/atom/proc/get_blood_dna_tint()
	return blood_dna_list_tint(GET_ATOM_BLOOD_DNA(src))

/// Tint of the last blood in a blood record list, or null when that blood uses the red sprites.
/proc/blood_dna_list_tint(list/all_dna)
	if(!length(all_dna))
		return null
	var/datum/blood_type/blood = GLOB.blood_types[all_dna[all_dna[length(all_dna)]]]
	if(!blood?.greyscale_decals)
		return null
	return blood.color

/// Tint for this mob's own blood, or null when it uses the red sprites.
/mob/living/proc/get_blood_tint()
	var/datum/blood_type/blood = get_blood_type()
	if(!blood?.greyscale_decals)
		return null
	return blood.color

/mob/living/carbon/human/get_blood_tint()
	var/species_tint = dna?.species?.get_blood_tint(src)
	return species_tint || ..()

/// Blood tint the species sets itself, or null to use the blood type's.
/datum/species/proc/get_blood_tint(mob/living/carbon/human/owner)
	return null
