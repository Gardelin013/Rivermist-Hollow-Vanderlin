# Taur artwork

Source [GarrusVakarian/Bad-Drakian-RW, 2cee366f](https://github.com/GarrusVakarian/Bad-Drakian-RW/tree/2cee366fb21f614f22827a56dc0aa4b64e3ce5de).
Unmodified sprites under [CC BY-SA 3.0](https://creativecommons.org/licenses/by-sa/3.0/).
The body sprites come from `icons/mob`, with `big_legs.dmi` from `icons/mob/taurs`.
The imported barding comes from `icons/roguetown/clothing/special/onmob`.
See `big_legs.LICENSE` and `bunny_taur_clothing.LICENSE` for the Ochre Valley sources and credits.
The horse ears come from `icons/mob/sprite_accessory/ears/horse.dmi`.
The optional insect layer comes from `icons/mob/sprite_accessory/genitals`.
The insect overlays are by tatsu. The other sheet credits [SPLURT and Skyrat contributors](https://github.com/SPLURT-Station/S.P.L.U.R.T-tg) under CC BY-SA 3.0.
The other matching anatomy sheets are already present in Rivermist.

## Fitted mantles

The travelling mantle uses the Bad-Drakian `poncho` and the court mantle uses
`shortcloak` with its `_detail` trim. These states, their sleeves and the
`waistpron` panel are already present in Rivermist's `icons/roguetown/clothing/cloaks.dmi`
and `icons/roguetown/clothing/onmob/cloaks.dmi`. Their corresponding frames match
the Bad-Drakian sprites. The lower halves use `caparison_*` and `caparison-tabard_*`
from the four original barding sheets. The game chooses a related cut for bodies
without a dedicated one and uses the shorter waist panel for narrow silhouettes.

## Horseshoes

Source [Rotwood-Vale/Ratwood-2.0, ff1e1619](https://github.com/Rotwood-Vale/Ratwood-2.0/tree/ff1e16199f1e2444911a48f4e51fd0005ecbcb0f/modular_twilight_axis/icons/tat_items),
Twilight Axis port from CausticCove. Both files are unmodified under
[CC BY-SA 3.0](https://creativecommons.org/licenses/by-sa/3.0/).

- `roguetown_clothing_feet.dmi` contains the iron, bronze, steel and silver items.
- `roguetown_clothing_onmob_64x32_saiga.dmi` contains the four worn states.
  The saiga uses the original placement. On the other six hooved bodies
  the renderer moves each rim to the corresponding hoof without recoloring it.

## Footsteps

Source [Bad-Drakian-RW footsteps, 2cee366f](https://github.com/GarrusVakarian/Bad-Drakian-RW/tree/2cee366fb21f614f22827a56dc0aa4b64e3ce5de/sound/foley/footsteps)
under [CC BY-SA 3.0](https://creativecommons.org/licenses/by-sa/3.0/).
The imported OGG files in `modular_rmh/sound/foley/taur` are byte-for-byte copies.
The shared Rivermist effects have the same Vorbis audio packets as Bad-Drakian.

| Movement | Original files under `sound/foley/footsteps` | Usage |
| --- | --- | --- |
| Hooves | `hoof/horsewalk (1–3).ogg`, `hoof/horserun (1–3).ogg` | Shared |
| Shod hooves | `highheel1.ogg` through `highheel4.ogg` | Imported hard heel clicks used for the shoe strike |
| Paws | `softbarefoot (1–3).ogg` | Shared |
| Heavy bodies | `bigwalk (1–4).ogg` | Shared |
| Snakes | `lamia_slither (1–3).ogg` | Imported |
| Fins and wet bodies | `FTSHAL (1–5).ogg` | Shared shallow-water steps |
| Chitin | `armor/woodarmor (1–3).ogg` | Imported wood armor taps |
