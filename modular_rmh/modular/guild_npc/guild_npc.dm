// Counter staff of the Waterdeep Merchant's Guild. The bankers and the shop clerks share their body,
// portraits and speech from here through parent_type, so their own type paths stay short for mapping.

/// Windows send numbers as numbers or as text.
/proc/guild_ui_number(raw)
	return istext(raw) ? text2num(raw) : (isnum(raw) ? raw : null)

/// Who a guild NPC is: looks, manners and lines.
/// Names, descriptions and lines are in strings/guild_npcs/[id].json, in English and Russian.
/datum/guild_persona
	var/id
	var/species_path = /datum/species/human
	/// Set if the body is built from another species than the one that counts for manners.
	var/appearance_species_path
	var/gender = MALE
	var/skin_tone = SKIN_TONE_WHITE3
	var/hair_style
	var/hair_color
	var/facial_hair_style
	/// The hair colour is used if unset.
	var/facial_hair_color
	var/eye_color
	var/breast_size = 0
	var/outfit_path
	/// Visual-only outfits skip held items, so a prop is drawn on the normal hands layer instead.
	var/icon/prop_icon
	var/prop_state
	/// Portrait mood for events that name none.
	var/default_mood = "idle"
	/// Event -> list("mood" = mood, "en" = lines, "ru" = lines).
	var/list/lines
	/// Short human voice samples. The persona sets the voice, even when the outfit changes.
	var/coin_voice
	var/approval_voice
	var/refusal_voice
	var/list/idle_voices

/datum/guild_persona/New()
	. = ..()
	lines = strings("guild_npcs/[id].json", "lines")

/// Keys are name, title, desc and, for clerks, the dossier entries.
/datum/guild_persona/proc/get_text(key, lang = "en")
	return strings("guild_npcs/[id].json", lang == "ru" ? "ru" : "en")[key]

/datum/guild_persona/proc/get_line(event_key, index = 1, lang = "en")
	return guild_pick_line(lines[event_key], index, lang)

/datum/guild_persona/proc/get_event_mood(event_key)
	return lines[event_key]?["mood"] || default_mood

/// Lines are chosen by number, so the same line stays when the customer switches languages.
/proc/guild_pick_line(list/entry, index, lang)
	var/list/pool = entry?[lang] || entry?["en"]
	return length(pool) ? pool[(max(1, index) - 1) % length(pool) + 1] : null

/mob/living/simple_animal/guild_npc
	name = "Guild Clerk"
	desc = "A member of the Waterdeep Merchant's Guild."
	unique_name = FALSE
	maxHealth = 1000
	health = 1000
	status_flags = GODMODE
	damage_coeff = list(BRUTE = 0, BURN = 0, TOX = 0, CLONE = 0, STAMINA = 0, OXY = 0)
	density = TRUE
	move_resist = INFINITY
	mob_biotypes = MOB_ORGANIC | MOB_HUMANOID
	cmode = FALSE
	wander = FALSE
	response_help_continuous = "speaks with"
	response_help_simple = "speak with"
	/// Personality typepath. Picked at random on spawn if unset.
	var/personality_type
	/// Asset with the window portraits, named "[persona id]_[mood].png".
	var/portrait_asset
	/// Used in windows when there is no portrait.
	var/fallback_portrait
	/// How this NPC avoids a grab.
	var/grab_refusal = "politely steps out of your grasp."
	/// Anti-spam cooldown for voice lines.
	var/next_bark_time = 0
	COOLDOWN_DECLARE(voice_cooldown)
	COOLDOWN_DECLARE(nod_cooldown)

/// The personality datum. Subtypes keep it in a variable of their own type.
/mob/living/simple_animal/guild_npc/proc/get_persona()
	return null

/// Takes on the name and looks of the personality.
/mob/living/simple_animal/guild_npc/proc/assume_persona()
	var/datum/guild_persona/persona = get_persona()
	if(name == initial(name))
		name = persona.get_text("name")
	desc = persona.get_text("desc")
	gender = persona.gender
	INVOKE_ASYNC(src, PROC_REF(build_appearance))

/// Dresses a dummy like a player character and copies its overlays.
/mob/living/simple_animal/guild_npc/proc/build_appearance()
	var/datum/guild_persona/persona = get_persona()
	if(QDELETED(src) || !persona)
		return
	var/mob/living/carbon/human/dummy/dummy = new()
	dummy.gender = persona.gender
	dummy.set_species(persona.appearance_species_path || persona.species_path, icon_update = FALSE)
	dummy.dna.features["body_build"] = dummy.dna.species.get_default_body_build(dummy.gender)
	dummy.stat = DEAD
	dummy.cmode = FALSE
	dummy.skin_tone = persona.skin_tone
	if(persona.hair_style)
		dummy.set_hair_style(persona.hair_style, FALSE)
	dummy.set_hair_color(persona.hair_color, FALSE)
	var/datum/bodypart_feature/hair/facial/beard = dummy.get_bodypart_feature_of_slot(BODYPART_FEATURE_FACIAL_HAIR)
	if(beard && persona.facial_hair_style)
		beard.hair_color = persona.facial_hair_color || persona.hair_color
		beard.set_accessory_type(persona.facial_hair_style, beard.hair_color, dummy)
	dummy.set_eye_color(persona.eye_color, updates_body = FALSE)
	if(persona.breast_size)
		var/obj/item/organ/genitals/filling_organ/breasts/breasts = dummy.getorganslot(ORGAN_SLOT_BREASTS)
		if(!breasts)
			breasts = new()
			breasts.Insert(dummy, TRUE, FALSE)
		breasts.organ_size = persona.breast_size
		breasts.set_accessory_type(/datum/sprite_accessory/genitals/breasts/pair)
	dummy.update_organ_colors()
	if(persona.outfit_path)
		dummy.equipOutfit(persona.outfit_path, visuals_only = TRUE)
	dummy.update_body()
	dummy.update_body_parts(TRUE)
	if(!QDELETED(src))
		icon_state = ""
		appearance_flags |= KEEP_TOGETHER
		copy_overlays(dummy, cut_old = TRUE)
		if(persona.prop_icon)
			add_overlay(mutable_appearance(persona.prop_icon, persona.prop_state, -HANDS_LAYER))
		fallback_portrait = null
		on_appearance_built(dummy)
	qdel(dummy)

/mob/living/simple_animal/guild_npc/proc/on_appearance_built(mob/living/carbon/human/dummy/dummy)
	return

/mob/living/simple_animal/guild_npc/death(gibbed)
	if(status_flags & GODMODE)
		health = maxHealth
		return FALSE
	return ..()

/mob/living/simple_animal/guild_npc/grabbedby(mob/living/carbon/user, suppress_message = FALSE, item_override)
	if(!suppress_message && user)
		to_chat(user, span_warning("[src] [grab_refusal]"))
	return FALSE

/mob/living/simple_animal/guild_npc/ui_assets(mob/user)
	return list(get_asset_datum(portrait_asset))

/// Moods without a portrait of their own show the idle one.
/mob/living/simple_animal/guild_npc/proc/get_portrait_url(mood)
	var/datum/guild_persona/persona = get_persona()
	var/datum/asset/simple/namespaced/portraits = get_asset_datum(portrait_asset)
	for(var/filename in list("[persona?.id]_[mood].png", "[persona?.id]_idle.png"))
		var/datum/asset_cache_item/portrait = portraits.assets[filename]
		if(portrait)
			return SSassets.transport.get_asset_url(filename, portrait)

/mob/living/simple_animal/guild_npc/proc/ensure_fallback_portrait()
	if(!fallback_portrait)
		var/icon/flat = getFlatIcon(src, SOUTH, no_anim = TRUE)
		if(flat)
			fallback_portrait = "data:image/png;base64,[icon2base64(flat)]"
	return fallback_portrait

/// Shows a line above the head to everyone near, each in their own language. Never writes to the chat log.
/// A line wrapped in asterisks is an action.
/mob/living/simple_animal/guild_npc/proc/show_overhead_line(line_en, line_ru = null)
	if((!line_en && !line_ru) || world.time < next_bark_time)
		return
	next_bark_time = world.time + 2 SECONDS
	for(var/mob/viewer in viewers(7, src))
		if(!viewer.client)
			continue
		var/line = (get_preferred_ui_language(viewer) == "ru" && line_ru) ? line_ru : (line_en || line_ru)
		if(copytext(line, 1, 2) == "*" && copytext(line, -1) == "*")
			viewer.create_chat_message(src, null, trim(replacetext(line, "*", "")), list("emote"))
		else
			viewer.create_chat_message(src, /datum/language/common, line, list(speech_span))

/// Desks are shared with the vending machines, which keep their original sounds.
/proc/guild_transaction_feedback(atom/desk, success = TRUE)
	if(istype(desk, /mob/living/simple_animal/guild_npc))
		var/mob/living/simple_animal/guild_npc/staff = desk
		if(success)
			staff.acknowledge_payment()
		else
			var/datum/guild_persona/persona = staff.get_persona()
			staff.play_voice(persona?.refusal_voice)
		return
	playsound(desk, success ? 'sound/misc/coininsert.ogg' : 'sound/misc/machineno.ogg', 100, FALSE, -1)

/mob/living/simple_animal/guild_npc/proc/play_voice(sample, volume = 40)
	if(!sample || stat != CONSCIOUS || !COOLDOWN_FINISHED(src, voice_cooldown))
		return FALSE
	COOLDOWN_START(src, voice_cooldown, 3 SECONDS)
	playsound(src, sample, volume, FALSE, -3, ignore_walls = FALSE)
	return TRUE

/// The visible nod still works when the buyer immediately spends a deposit.
/mob/living/simple_animal/guild_npc/proc/acknowledge_payment()
	if(stat != CONSCIOUS || !COOLDOWN_FINISHED(src, nod_cooldown))
		return
	COOLDOWN_START(src, nod_cooldown, 1.2 SECONDS)
	var/mutable_appearance/gesture = mutable_appearance('modular_rmh/icons/mob/roleplay_emotes.dmi', "", ABOVE_ALL_MOB_LAYER)
	gesture.pixel_y = 32
	var/atom/movable/flick_visual/indicator = flick_overlay_view(gesture, 1.2 SECONDS)
	indicator.vis_flags = VIS_INHERIT_ID | VIS_INHERIT_PLANE
	flick("nod", indicator)
	var/datum/guild_persona/persona = get_persona()
	play_voice(persona?.approval_voice)

/mob/living/simple_animal/guild_npc/proc/idle_voice()
	var/datum/guild_persona/persona = get_persona()
	if(length(persona?.idle_voices) && prob(55))
		play_voice(pick(persona.idle_voices), 28)
