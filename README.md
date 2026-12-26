# Balatris

[**Download Balatris for macOS or Windows**](https://github.com/djswizzy/Balatris/releases/latest)

Extract the ZIP first. Open `Balatris.app` on Mac or run `Balatris.exe` from the extracted folder on Windows. Keep the Windows files together. Both builds run without Godot. The Mac app is ad hoc signed and the Windows build is unsigned.

A single-player falling-block roguelite built with Godot 4.7.2. Take a five-card hand into nine rounds, choose which piece to drop next, and build a collection of celestial jokers.

![Balatris title screen](docs/menu.png)

## Play

Open `project.godot` in Godot 4.7.2 and press **F5**. You can also run `godot --path .` after importing the project. The game uses the Compatibility renderer and a 1280 × 800 canvas. No external add-ons or online services are required.

| Action | Input |
| --- | --- |
| Choose a card | Click or press 1–5 |
| Redraw a card | Right-click or press R then choose a card |
| Move | A / D or left / right arrows |
| Rotate | Q / W, Z / X or up arrow |
| Soft drop | S or down arrow |
| Hard drop | Space |
| Read a joker | Hover its portrait in the market or during play. Click during play to keep the description visible. |
| Pause or go back | Escape |
| Mute music and effects | M or the speaker icon |

![A mid-round board with a landing guide](docs/play.png)

## Build a run

The deck starts with four of each of seven shapes. Take your time choosing a card. Gravity starts when you play it. Each round gives you a fresh board, a new deal, 16 plays and two redraws before upgrades. Reach the target before running out of space or plays.

Each placement earns 10 base points. The starting Familiar adds another 10. Clearing one to four rows adds 100, 280, 520 or 880 points. Consecutive clears add 50 per extra step. Gilded cards add 25 before joker multipliers. Round three starts with rubble, round six speeds up gravity and round nine adds rubble and disables redraws.

When a piece lands, each scoring joker lights up and plays a sound in turn. **Last Play** shows the base points, bonuses and the exact points added by each multiplier. Bloom awards coins separately. You can choose the next card while the score counts up.

![Four jokers scoring a gilded double clear](docs/scoring.png)

The round summary shows your score, payout and banked sparks. Click **Visit Night Market** or press **Enter** to continue. The gold balance in the upper right tracks your spending. Hover over an owned joker to read its ability before deciding what to sell.

![Joker ability and current balance at the Night Market](docs/shop.png)

At the Night Market, spend coins on up to four simultaneous jokers from a pool of 12. You can sell a joker, reroll offers, gild a card or pay two coins to add or cut one plain card per visit. Deck changes and jokers last until the run ends.

Clearing a round banks one spark, or two for a boss. Spend sparks between runs in the Workshop to increase starting coins, add plays, slow gravity or start with gilded cards. The active run and workshop are saved to `user://progress.cfg`. On macOS this is under `~/Library/Application Support/Godot/app_userdata/Balatris/`.

## Development

- `scripts/run.gd` handles rules, the market, progression and saves.
- `scripts/score.gd` calculates the score and the individual joker contributions in one pass.
- `scripts/table.gd` handles screens, effects, controls and audio.
- `scripts/art.gd` draws the cards, tiles and interface. The animated sky uses `art/nebula.gdshader`.
- `tools/art.py` regenerates the original pixel illustrations, icon and lettering with Python and Pillow. The PNGs are committed, so this is optional.

Run the checks from the project root. The simulation plays a seeded game using the hand it sees. No test touches your progress file.

```sh
godot --headless --import
godot --headless --script tests/rules.gd
godot --headless --script tests/input.gd
godot --headless --script tests/playthrough.gd
```

To capture sample scenes or export a universal macOS app, create the output directory first. The export requires matching Godot export templates and uses local ad hoc signing.

```sh
mkdir -p build
touch build/.gdignore
godot --resolution 1280x800 --audio-driver Dummy --script tests/screens.gd
godot --headless --export-release macOS build/Balatris.app
```

The Windows standalone workflow builds and smoke-tests the executable on a Windows x64 runner. Both release archives include the Godot and font notices.

## Credits

Music and effects were generated for Balatris with Sound. The included Jersey 10 and Pixelify Sans fonts are distributed under the SIL Open Font License. See [Jersey 10](fonts/OFL-Jersey10.txt) and [Pixelify Sans](fonts/OFL-PixelifySans.txt) for their notices. Built with [Godot Engine](https://godotengine.org/license/).
