import { Box, Icon } from "tgui-core/components";

import type { ExamineItem } from "../ExaminePanelData";

const WEAPON_CATEGORY_ICONS: Record<string, string> = {
  // Swords
  Sword: "khanda",
  Longsword: "khanda",
  Shortsword: "khanda",
  Greatsword: "khanda",
  Scimitar: "khanda",
  Rapier: "khanda",
  Sabre: "khanda",
  Katana: "khanda",
  Khopesh: "khanda",
  Gladius: "khanda",
  // Axes
  Axe: "gavel",
  Greataxe: "gavel",
  // Blunt
  Mace: "hammer",
  Warhammer: "hammer",
  // Bladed sidearms
  Knife: "khanda",
  Dagger: "khanda",
  Sickle: "khanda",
  // Polearms
  Polearm: "khanda",
  Halberd: "khanda",
  Spear: "khanda",
  // Other melee
  Flail: "link",
  Whip: "grip-lines",
  Katar: "hand-fist",
  Knuckles: "hand-fist",
  "War Pick": "hammer",
  // Shields
  Shield: "shield",
  "Tower Shield": "shield",
  "Heater Shield": "shield-halved",
  // Ranged
  Bow: "bow-arrow",
  Longbow: "bow-arrow",
  Shortbow: "bow-arrow",
  Crossbow: "crosshairs",
  Musket: "crosshairs",
  Pistol: "crosshairs",
  Blowgun: "crosshairs",
  Airgun: "crosshairs",
  Firearm: "crosshairs",
};

const TAG_ICONS: Record<string, string> = {
  Light: "feather",
  "Extra Reach": "arrows-left-right",
  "Two-Handed": "hands",
  Versatile: "shuffle",
};

const INTENT_ICONS: Record<string, string> = {
  chop: "khanda",
  cut: "khanda",
  hack: "khanda",
  rend: "khanda",
  "long rend": "khanda",
  "arc slash": "khanda",
  "precision cut": "khanda",
  stab: "arrow-right-long",
  thrust: "arrow-right-long",
  impale: "arrow-right-long",
  lunge: "arrow-right-long",
  spear: "arrow-right-long",
  pick: "location-crosshairs",
  drill: "location-crosshairs",
  strike: "hammer",
  smash: "hammer",
  bash: "hammer",
  "pommel strike": "hammer",
  "pommel bash": "hammer",
};
const DEFAULT_INTENT_ICON = "khanda";

// One colour per grip, so grip-exclusive attacks stand out.
const GRIP_COLOR: Record<string, string> = {
  normal: "#8fc97a",
  gripped: "#5fa8d3", // two-handed/wielded-only intents
  alt: "#c98fd0", // alt-grip-only intents (right-click reversed grip, etc)
};

export function WeaponDamageAndIntents({
  weaponDamage,
  intents,
}: Pick<ExamineItem, "weaponDamage" | "intents">) {
  return (
    <>
      {!!weaponDamage && (
        <Box bold fontSize="13px" style={{ color: "#8fc97a" }} mb={0.25}>
          {weaponDamage.force} Damage
        </Box>
      )}
      {!!intents?.length && (
        <>
          <Box fontSize="11px" style={{ color: "#7fa7c9" }}>
            <Icon name="award" mr={0.5} />
            Proficiency
          </Box>
          <Box style={{ display: "flex", flexWrap: "wrap", gap: "2px 10px" }} mb={0.25}>
            {intents.map((intent) => (
              <Box
                key={intent.name}
                bold
                fontSize="10px"
                style={{ color: GRIP_COLOR[intent.grip] ?? GRIP_COLOR.normal }}
              >
                <Icon name={INTENT_ICONS[intent.name] ?? DEFAULT_INTENT_ICON} mr={0.5} />
                {intent.name.toUpperCase()}
              </Box>
            ))}
          </Box>
        </>
      )}
    </>
  );
}

export function WeaponProperties({
  weaponCategory,
  tags,
}: Pick<ExamineItem, "weaponCategory" | "tags">) {
  return (
    <>
      {!!weaponCategory && (
        <Box fontSize="11px" style={{ color: "#7fa7c9", whiteSpace: "nowrap" }}>
          <Icon name={WEAPON_CATEGORY_ICONS[weaponCategory] ?? "question"} mr={0.5} />
          {weaponCategory}
        </Box>
      )}
      {tags?.map((tag) => (
        <Box key={tag} fontSize="11px" style={{ color: "#8a7a66", whiteSpace: "nowrap" }}>
          <Icon name={TAG_ICONS[tag] ?? "question"} mr={0.5} />
          {tag}
        </Box>
      ))}
    </>
  );
}
