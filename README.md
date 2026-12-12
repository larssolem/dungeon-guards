# Dungeon Guards

Build a party of up to four adventurers, set their tactics, and send them into automated 3D dungeon battles. Watch each encounter unfold or return later to review the expedition report.

The game includes 17 classes, 20 prestige classes, 12 bosses, and a campaign with 100 adventures. The interface supports English and Norwegian Bokmål.

## Run the game

Use Godot 4.7.2 with the Compatibility renderer. Import the project in the Godot Project Manager and press **F5**, or run these commands from the repository root.

```sh
godot --headless --import
godot --path .
```

Choose an empty party slot, preview a preset hero from any of the 17 classes, then click **Add**. You can also choose **Create your own**. Recruit up to four heroes and select **Use party**. Use **Q** and **E** to rotate, the mouse wheel to zoom, **0** to reset the camera, and **F8** to toggle cinema mode. **Esc** exits cinema mode.

[Spillguide på norsk](docs/README.md) · [Party tactics](docs/kampvalg.md) · [Test procedures](docs/visuell-kontroll.md)

## Development

- [game](game) contains the scenes, simulation, interface and shaders.
- [art](art) contains runtime assets and the [Blender build scripts](art/source). Generated Blender working files are local. The exported models are included, so Blender is optional.
- [tests](tests) contains standalone Godot test scripts. After importing, try `godot --headless --script tests/smoke.gd`.
- [tools](tools) contains simulation trials, visual fixtures and the music generator.

## Credits and licensing

See [the credits and ORC notice](game/credits.txt) for the adapted mechanics and reserved material. The [Noto font license](art/ui/Noto-LICENSE.txt) and [texture credits](docs/poc.md) cover additional assets.
