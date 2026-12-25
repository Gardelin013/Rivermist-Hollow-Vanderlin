// Genital organs carry character-identity settings outside the common visible-organ
// fields. Give them matching DNA datums and teach live-organ capture about those
// settings so identity snapshots can round-trip a preference-built body exactly.
/obj/item/organ/genitals/penis
	organ_dna_type = /datum/organ_dna/penis

/obj/item/organ/genitals/penis/imprint_organ_dna(datum/organ_dna/organ_dna)
	. = ..()
	var/datum/organ_dna/penis/penis_dna = organ_dna
	penis_dna.penis_size = organ_size
	penis_dna.length_cm = length_cm
	penis_dna.functional = functional

/obj/item/organ/genitals/filling_organ/testicles
	organ_dna_type = /datum/organ_dna/testicles

/obj/item/organ/genitals/filling_organ/testicles/imprint_organ_dna(datum/organ_dna/organ_dna)
	. = ..()
	var/datum/organ_dna/testicles/testicles_dna = organ_dna
	testicles_dna.ball_size = organ_size
	testicles_dna.virility = virility

/obj/item/organ/genitals/filling_organ/breasts
	organ_dna_type = /datum/organ_dna/breasts

/obj/item/organ/genitals/filling_organ/breasts/imprint_organ_dna(datum/organ_dna/organ_dna)
	. = ..()
	var/datum/organ_dna/breasts/breasts_dna = organ_dna
	breasts_dna.breast_size = organ_size
	breasts_dna.lactating = produces_fluid

/obj/item/organ/genitals/filling_organ/vagina
	organ_dna_type = /datum/organ_dna/vagina

/obj/item/organ/genitals/filling_organ/womb
	organ_dna_type = /datum/organ_dna/womb

/obj/item/organ/genitals/filling_organ/womb/imprint_organ_dna(datum/organ_dna/organ_dna)
	. = ..()
	var/datum/organ_dna/womb/womb_dna = organ_dna
	womb_dna.fertility = fertility

/obj/item/organ/genitals/butt
	organ_dna_type = /datum/organ_dna/butt

/obj/item/organ/genitals/butt/imprint_organ_dna(datum/organ_dna/organ_dna)
	. = ..()
	var/datum/organ_dna/butt/butt_dna = organ_dna
	butt_dna.butt_size = organ_size

/obj/item/organ/genitals/belly
	organ_dna_type = /datum/organ_dna/belly

/obj/item/organ/genitals/belly/imprint_organ_dna(datum/organ_dna/organ_dna)
	. = ..()
	var/datum/organ_dna/belly/belly_dna = organ_dna
	belly_dna.belly_size = resting_size

/**
 * A portable copy of a human's visible identity. Capture from a live human, apply to any
 * human, keep as long as needed — holds no references to the source mob. Powers
 * changeling-style disguises; apply() works on any populated snapshot, captured or hand-built.
 */
/datum/identity_snapshot
	/// Deep copy of the source's DNA — never a live reference
	var/datum/dna/dna
	var/real_name
	var/gender
	var/pronouns
	var/age
	/// A mob var, not DNA-encoded, so it must be carried explicitly
	var/skin_tone
	var/voice_type
	var/voice_color
	var/honorary
	var/honorary_suffix
	/// Sprite accessory typepaths, as used by set_hair_style()/set_facial_hair_style()
	var/hair_style_type
	var/facial_hair_style_type
	var/hair_color
	var/facial_hair_color
	var/eye_color_right
	var/eye_color_left
	/// Field lists for every appearance feature on the source, rebuilt by restore_appearance_features().
	/// A species change wipes and re-rolls these features, so apply() always restores the captured set.
	var/list/appearance_features
	/// Occupation this face claims on examine while worn as a disguise. Not captured; disguise owners set it.
	var/cover_title

/datum/identity_snapshot/Destroy()
	QDEL_NULL(dna)
	appearance_features = null
	return ..()

/// Hair of every kind, face details and accessories carry no state beyond their look.
/datum/identity_snapshot/proc/is_appearance_feature(datum/bodypart_feature/feature)
	return istype(feature, /datum/bodypart_feature/hair) || istype(feature, /datum/bodypart_feature/face_detail) || istype(feature, /datum/bodypart_feature/accessory)

/datum/identity_snapshot/proc/capture_appearance_features(mob/living/carbon/human/source)
	appearance_features = list()
	for(var/obj/item/bodypart/bodypart as anything in source.bodyparts)
		for(var/datum/bodypart_feature/feature as anything in bodypart.bodypart_features)
			if(!is_appearance_feature(feature) && !istype(feature, /datum/bodypart_feature/harpy_leg))
				continue
			var/list/feature_colors = feature.accessory_colors
			var/list/fields = list(
				"type" = feature.type,
				"accessory_type" = feature.accessory_type,
				"accessory_colors" = islist(feature_colors) ? feature_colors.Copy() : feature_colors,
			)
			if(istype(feature, /datum/bodypart_feature/hair))
				var/datum/bodypart_feature/hair/hair_feature = feature
				fields["hair_color"] = hair_feature.hair_color
				fields["natural_color"] = hair_feature.natural_color
				fields["natural_gradient"] = hair_feature.natural_gradient
				fields["hair_dye_color"] = hair_feature.hair_dye_color
				fields["hair_dye_gradient"] = hair_feature.hair_dye_gradient
				fields["natural_accessory_type"] = hair_feature.natural_accessory_type
			if(istype(feature, /datum/bodypart_feature/hair/body_hair))
				var/datum/bodypart_feature/hair/body_hair/body_hair = feature
				fields["current_level"] = body_hair.current_level
				fields["target_level"] = body_hair.target_level
				fields["growth_enabled"] = body_hair.growth_enabled
				fields["material"] = body_hair.material
			appearance_features += list(fields)

/// Replaces the target's appearance features with the captured ones, so features the source lacked are removed.
/// Returns FALSE for a snapshot that never captured features.
/datum/identity_snapshot/proc/restore_appearance_features(mob/living/carbon/human/target)
	if(!islist(appearance_features))
		return FALSE
	for(var/obj/item/bodypart/bodypart as anything in target.bodyparts)
		for(var/datum/bodypart_feature/feature as anything in LAZYCOPY(bodypart.bodypart_features))
			if(!is_appearance_feature(feature))
				continue
			bodypart.bodypart_features -= feature
			qdel(feature)
	for(var/list/fields as anything in appearance_features)
		var/feature_type = fields["type"]
		// Bird legs belong to the species: other bodies can't grow them, and a harpy never goes without.
		if(ispath(feature_type, /datum/bodypart_feature/harpy_leg) && !isharpy(target))
			continue
		var/datum/bodypart_feature/feature = new feature_type()
		feature.accessory_type = fields["accessory_type"]
		var/list/colors = fields["accessory_colors"]
		feature.accessory_colors = islist(colors) ? colors.Copy() : colors
		if(istype(feature, /datum/bodypart_feature/hair))
			var/datum/bodypart_feature/hair/hair_feature = feature
			hair_feature.hair_color = fields["hair_color"]
			hair_feature.natural_color = fields["natural_color"]
			hair_feature.natural_gradient = fields["natural_gradient"]
			hair_feature.hair_dye_color = fields["hair_dye_color"]
			hair_feature.hair_dye_gradient = fields["hair_dye_gradient"]
			hair_feature.natural_accessory_type = fields["natural_accessory_type"]
		if(istype(feature, /datum/bodypart_feature/hair/body_hair))
			var/datum/bodypart_feature/hair/body_hair/body_hair = feature
			body_hair.current_level = fields["current_level"]
			body_hair.target_level = fields["target_level"]
			body_hair.growth_enabled = fields["growth_enabled"]
			body_hair.material = fields["material"]
		target.add_bodypart_feature(feature)
	return TRUE

/// Rebuilds one DNA datum from a body's live organs without sharing organ-DNA references.
/datum/identity_snapshot/proc/capture_organ_dna(mob/living/carbon/human/source, datum/dna/target_dna)
	target_dna.organ_dna = list()
	for(var/obj/item/organ/organ as anything in source.internal_organs)
		if(!organ.slot)
			continue
		var/datum/organ_dna/stored_organ_dna = target_dna.organ_dna[organ.slot]
		if(stored_organ_dna)
			organ.imprint_organ_dna(stored_organ_dna)
		else
			target_dna.organ_dna[organ.slot] = organ.create_organ_dna()

/// Fills this snapshot from a live human. Returns src for chaining.
/datum/identity_snapshot/proc/capture(mob/living/carbon/human/source)
	if(!istype(source) || !source.dna)
		return
	QDEL_NULL(dna)
	dna = new
	source.dna.copy_dna(dna)
	capture_organ_dna(source, dna)
	real_name = source.real_name
	gender = source.gender
	pronouns = source.pronouns
	age = source.age
	skin_tone = source.skin_tone
	voice_type = source.voice_type
	voice_color = source.voice_color
	honorary = source.honorary
	honorary_suffix = source.honorary_suffix
	var/datum/bodypart_feature/hair/head_feature = source.get_bodypart_feature_of_slot(BODYPART_FEATURE_HAIR)
	var/datum/bodypart_feature/hair/facial_feature = source.get_bodypart_feature_of_slot(BODYPART_FEATURE_FACIAL_HAIR)
	hair_style_type = head_feature?.accessory_type
	facial_hair_style_type = facial_feature?.accessory_type
	hair_color = source.get_hair_color()
	facial_hair_color = source.get_facial_hair_color()
	eye_color_right = source.get_eye_color(RIGHT_SIDE)
	eye_color_left = source.get_eye_color(LEFT_SIDE)
	capture_appearance_features(source)
	return src

/// Applies this snapshot to a live human's current body. Returns TRUE on success.
/datum/identity_snapshot/proc/apply(mob/living/carbon/human/target)
	if(!istype(target) || !target.dna || !dna)
		return FALSE
	dna.transfer_identity(target)
	// set_species() randomizes clientless humans in this fork. Rebuild from the
	// captured live-organ DNA after the species swap, then detach the target's
	// DNA from the snapshot's owned list.
	target.dna.organ_dna = dna.organ_dna
	target.dna.species.regenerate_organs(target, target.dna.species)
	apply_markings_to_body_parts(target.dna.body_markings, target)
	capture_organ_dna(target, target.dna)
	target.real_name = real_name
	target.age = age
	target.pronouns = pronouns
	target.skin_tone = skin_tone
	target.voice_type = voice_type
	target.voice_color = voice_color
	target.honorary = honorary
	target.honorary_suffix = honorary_suffix
	// The species swap re-rolled hair and other features for the body's old gender. Rebuild them
	// exactly, including removing a beard the source never had.
	if(!restore_appearance_features(target))
		target.set_hair_color(hair_color, FALSE)
		target.set_hair_style(hair_style_type, FALSE)
		target.set_facial_hair_color(facial_hair_color, FALSE)
		target.set_facial_hair_style(facial_hair_style_type, FALSE)
	target.set_eye_color(eye_color_right, eye_color_left, FALSE)
	// Organ sprites cache their colors from skin tone at build time; rebuild after the swap
	target.update_organ_colors()
	// updateappearance() re-derives gender from the DNA block, so gender is (re)applied AFTER it
	target.updateappearance(mutcolor_update = TRUE)
	target.update_body_parts(TRUE)
	target.gender = gender
	target.name = target.get_visible_name()
	return TRUE
