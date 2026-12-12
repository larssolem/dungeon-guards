# Dungeon Guards

Build a party of up to four adventurers, set their tactics, and send them into automated 3D dungeon battles. Watch each encounter unfold or return later to review the expedition report.

The game includes 17 classes, 20 prestige classes, 12 bosses, and a campaign with 100 adventures. The interface supports English and Norwegian Bokmål.

## Run the game

Use Godot 4.7.2 with the Compatibility renderer. Import the project in the Godot Project Manager and press **F5**, or run these commands from the repository root.

```sh
godot --headless --import
godot --path .
```

Choose an empty party slot, preview a preset hero from any of the 17 classes, then click **Add**. Choose **Create your own** to start with the class you just previewed. Select a category to compare cards and see changes to health, defense and attack. Search longer lists by name or effect. The tabs count remaining level-one choices. **Next starting choice** takes you to the first missing one, and **Fill starting choices** completes the rest.

Recruit up to four heroes and select **Use party**. Use **Q** and **E** to rotate, the mouse wheel to zoom, **0** to reset the camera, and **F8** to toggle cinema mode. **Esc** exits cinema mode.

[Spillguide på norsk](docs/README.md) · [Party tactics](docs/kampvalg.md) · [Test procedures](docs/visuell-kontroll.md)

Open **Camp** from the main screen or party builder for the quick guide, guild hall, infirmary, collection and local GM. **Camp → Challenges** offers a weekly expedition, replayable challenge codes and personal bests. Earn badges for bonus objectives and one weekly chest per profile. The expedition rotates on Monday at 00:00 UTC. **Profiles and codes** provides three save slots, text backups and shareable party builds. Back up Web saves before clearing browser data. See the [camp guide](docs/leir.md) for costs, room rules and local API formats.

**Camp → Collection → Class sets** lists three monster-only sets for each of the 17 classes. Rings, amulets and boots drop for primary classes in the party. Win the dungeon stage to keep the drops. Two matching pieces give a stat bonus and three unlock an effect that can trigger once per fight. [Drop rates and equipment rules](docs/leir.md#klassesett).

## Development

- [game](game) contains the scenes, simulation, interface and shaders.
- [art](art) contains runtime assets and the [Blender build scripts](art/source). Generated Blender working files are local. The exported models are included, so Blender is optional.
- [tests](tests) contains standalone Godot test scripts. After importing, try `godot --headless --script tests/smoke.gd`.
- [tools](tools) contains simulation trials, visual fixtures and the music generator.

After importing, run `bash tools/verify.sh` for isolated tests, script checks, a startup check and 600 balance trials. The [Godot workflow](.github/workflows/godot.yml) runs the same checks on pushes and pull requests. The single-threaded Web preset enables PWA support.

## Credits and licensing

See [the credits and ORC notice](game/credits.txt) for the adapted mechanics and reserved material. The [Noto font license](art/ui/Noto-LICENSE.txt) and [texture credits](docs/poc.md) cover additional assets.
