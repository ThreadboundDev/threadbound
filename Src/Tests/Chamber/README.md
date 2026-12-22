# Painted Chamber playtest

Open [painted_chamber_playtest.tscn](painted_chamber_playtest.tscn) and press **F6**. The normal player starts at the left arch of Wayfarer’s Loom. Enter either arch to reveal the workshop. **F1–F5** jump to the hub and Loom, Red, Blue, Yellow, and boss arena, respectively.

The art comes from the latest readable Chamber painting snapshot. Terrain, brass, dark core, and placed platforms register at the original Godot origin of (−9984, −5632). Registration guides are excluded from the game art. The 2,048-world-pixel grid uses half-resolution textures with sampling gutters and desktop VRAM compression. Room boundaries follow the painted Outline, and the platform tops use one-way collision.

The title screen’s **New Game** and **Continue** open the live [Demo 2.0 scene](<../../Environment/World/Chamber Of The First Weave - Demo 2.0.tscn>). It shares the painted layout with this playtest and adds the tutorial, wing encounters, checkpoints, Follower merchant, and boss. Older saves use the associated blossom if the stored position no longer fits the connected route. Yellow’s objectives and portal endpoints are on the connected lower route. Its two enclosed rooms are reserved for later.

## Foliage

Use the **Foliage Painter** dock with **Behind Player** or **Front of Player**. The starting clumps are individually editable and use the existing wind and contact-bending shader. Front clumps can overlap the player’s boots. Keep the arches and tight landings clear.

| Area | Grass preset | Accent colors |
| --- | --- | --- |
| Blue | Blue Grass · moss green `#73A858` | Cherry pink `#DB8FA7` and pale petal pink `#F1C5CE` |
| Red | Red Ash Grass · ash `#9B8584` | Charcoal `#453C42` and ember orange `#CA7148` |
| Yellow | Yellow Plum Grass · dusty plum `#80647D` | Pale lavender `#C3ACC9` |
| Hub | Hub Sage Grass · gray-green `#75836F` | Ivory `#D8CFB7` |
| Boss | Mix the three wing presets in separate clumps | Use each wing’s accent sparingly near its terrain color |
