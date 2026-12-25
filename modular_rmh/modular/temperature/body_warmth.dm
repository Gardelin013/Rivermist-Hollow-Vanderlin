/mob/living/carbon/human
	/// Degrees the surroundings and the body's own warmth moved the body temperature on the last life tick.
	var/bodytemperature_trend = 0

/**
 * How warm a body feels to its owner, as one sentence for the self-check.
 *
 * body_temperature is in degrees; trend is its change per life tick. The sentence names the warmth the body
 * has now and, when the body is noticeably cooling or warming, where it is heading.
 */
/proc/describe_body_warmth(body_temperature, trend = 0)
	var/cooling = trend <= -BODYTEMP_NOTICEABLE_TREND
	var/warming = trend >= BODYTEMP_NOTICEABLE_TREND
	var/feeling
	var/span_class
	// -1 on the cold side, 1 on the hot side, 0 when comfortable.
	var/side = -1
	if(body_temperature < BODYTEMP_COLD_DAMAGE_LIMIT)
		feeling = "I am freezing"
		span_class = "boldblue"
	else if(body_temperature < BODYTEMP_FEELS_COLD)
		feeling = "I feel cold"
		span_class = "blue"
	else if(body_temperature < BODYTEMP_FEELS_CHILLY)
		feeling = "I feel chilly"
		span_class = "notice"
	else if(body_temperature < BODYTEMP_FEELS_HOT)
		feeling = "I feel comfortably warm"
		span_class = "info"
		side = 0
	else if(body_temperature <= BODYTEMP_HEATSTROKE_LIMIT)
		feeling = "I feel hot"
		span_class = "warning"
		side = 1
	else
		feeling = "I am overheating"
		span_class = "red"
		side = 1

	var/heading = ""
	switch(side)
		if(-1)
			if(cooling)
				heading = ", and I am getting colder"
			else if(warming)
				heading = ", but I am warming up"
		if(0)
			// A comfortable body drifting back to its normal warmth is not worth a word.
			if(cooling && body_temperature <= BODYTEMP_NORMAL)
				heading = ", but I am getting colder"
			else if(warming && body_temperature >= BODYTEMP_NORMAL)
				heading = ", but I am getting hotter"
		if(1)
			if(warming)
				heading = ", and I am getting hotter"
			else if(cooling)
				heading = ", but I am cooling down"
	return "<span class='[span_class]'>[feeling][heading].</span>"

/// Body temperature as its owner feels it. A body that cold or heat cannot harm does not feel it either.
/mob/living/carbon/human/proc/get_felt_body_temperature()
	if(HAS_TRAIT(src, TRAIT_RESISTCOLD) && bodytemperature < BODYTEMP_NORMAL)
		return BODYTEMP_NORMAL
	if(HAS_TRAIT(src, TRAIT_RESISTHEAT) && bodytemperature > BODYTEMP_NORMAL)
		return BODYTEMP_NORMAL
	return bodytemperature

/// The sentence on how warm this body feels, or null for a body that feels nothing.
/mob/living/carbon/human/proc/get_body_warmth_text()
	if(stat == DEAD)
		return null
	var/felt = get_felt_body_temperature()
	var/trend = (on_fire || felt != bodytemperature) ? 0 : bodytemperature_trend
	return describe_body_warmth(felt, trend)
