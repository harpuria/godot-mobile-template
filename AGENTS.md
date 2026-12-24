# Repository instructions

## Start here

- At the start of a new task, read [docs/CODEBASE_MAP.md](docs/CODEBASE_MAP.md) for entry points, ownership, task-to-file mappings and validation routes. Follow its task-specific document links before editing the relevant area.
- For live Godot editor work, use the Godot MCP selected by the user or the receiving project. The template default is Godot AI. See [connection and replacement](docs/DEVELOPMENT.md#godot-mcp).
- If no editor is open or the MCP does not connect on the first try, continue with the headless commands in [docs/CODEBASE_MAP.md](docs/CODEBASE_MAP.md#변경-후-검증). Do not wait or retry the connection.
- To start a new game on a fresh template copy, run `tools/new_game.sh "<name>" <package_id> [orientation]` instead of the manual skeleton copy steps.
- When applying this template to a new or existing game, or updating a derived game to a newer template version, follow [docs/template/APPLYING.md](docs/template/APPLYING.md).
- Run commands from the repository root. Validation commands are listed in [docs/CODEBASE_MAP.md](docs/CODEBASE_MAP.md#변경-후-검증).
- If `godot` is not on PATH, use the Godot 4.7.2 executable path instead (macOS default: `/Applications/Godot.app/Contents/MacOS/Godot`).

## Boundaries

- Game-specific code belongs under `game/`.
- `examples/` holds reference implementations (e.g. purchase ledger). Copy them into `game/` and adapt; game code must not load files from `examples/`.
- Template-owned native plugin sources go under `native/` (none at the moment). Build outputs go to `addons/` and stay out of Git until device-verified.
- Store submission steps live in `docs/STORE_RELEASE.md`. Android targets Google Play only; keep one store per Android export preset if another store is added later.
- Do not access mobile plugins directly from game code.
- Use AdsService (`App.ads`) for advertisements.
- Use BillingService (`App.billing`) for IAP.
- Use SaveManager for persistence; use Settings for user preferences.
- Use AudioManager for audio and SceneManager for scene transitions.
- Do not modify `core/` or `services/` unless framework changes are required.
- Prefer existing abstractions over creating new managers.
- Avoid duplicate singleton managers. App owns service instances.
- Read `docs/ARCHITECTURE.md` before changing initialization, persistence, service contracts or adapters.

## Game work order

1. Read the Project information section below, `docs/CODEBASE_MAP.md`, `game/README.md` and the game document `docs/game/README.md`. If it is empty or the request changes rules it does not cover, fill in or update it before coding.
2. Build the feature under `game/`, using `docs/HOWTO.md` for the shared APIs. Keep tunable values such as speeds, costs, timings and drop rates together in data files or constants under `game/`, not as literals scattered through scripts.
3. Register save schema changes, migrations and translations in the `app/init_script` hook (`game/game_init.gd`).
4. Add or update a check in `game/tests/` for every new or changed game rule. Games started from the skeleton run them with `res://game/tests/game_tests.tscn`.
5. Run the checks for the change in [docs/CODEBASE_MAP.md](docs/CODEBASE_MAP.md#변경-후-검증), then update the documents listed in "Code and documentation".

## Definition of done

- The configured main scene starts with F5 (or bootstrap in headless mode) and the requested behaviour works from there, including pause, Android back and saving.
- Integration checks and game tests report 0 failures, `tools/check_docs.py` passes, and the logs show no `SCRIPT ERROR` or `Parse Error`.
- `docs/game/README.md`, `docs/CODEBASE_MAP.md` (when files or entry flows moved) and the dependency records (when a dependency changed) match the code.
- The report states what was verified and what was not, such as Android/iOS exports, physical devices, store accounts or real ads and purchases.

## Dependencies and validation

- Godot is locked to 4.7.2. Never silently upgrade dependency versions.
- Do not introduce new dependencies without documenting them.
- Any new plugin or library must be added to the README dependency BOM and `docs/DEPENDENCIES.md` with exact version, source, license, native SDKs and compatibility evidence.
- Unverified native plugins remain deferred; use interface/Mock until their compatibility is established.
- Mock purchases must never succeed in release builds.
- For native changes, read `docs/DEPENDENCIES.md` and perform Android/iOS export and device checks before claiming Verified.
- Run the affected integration scenarios in `tests/integration.tscn`; `--disabled` and `--native` cover unavailable initialization paths.
- Template checks (`tests/integration.tscn`) read `tests/fixtures/game.cfg` and `tests/fixtures/products.json`, not `config/`. They must pass unchanged whatever the game sets in `config/` (features, products, achievement IDs, services mode). Do not edit `tests/` or `services/` to make them pass after a game config change; a failure there means a template or game code problem.
- `tools/configure.gd` exits with code 1 while `main_scene` is a game scene and the package, bundle or in-use product IDs still start with `com.example`. Replace the IDs; do not bypass the check.
- Record actual validation and remaining limits of template features in `docs/template/VALIDATION.md`; a derived game records its own validation in `docs/game/README.md`. Do not claim device verification from Desktop tests.
- Keep production IDs, signing material and secrets outside Git.
- Update Godot AI as one change: the whole `addons/godot_ai/` from the verified official ZIP, plus the version, `--exclude-newer` cutoff and port in `.mcp.json` and `.codex/config.toml`. Do not use the dock's Update button, because it changes only the add-on.

## Code and documentation

- Use GDScript, simple explicit APIs and typed public boundaries.
- Add a short Korean `##` class description at the top of each `.gd` file and Korean doc comments for major methods.
- Keep game rules and data schemas in `game/`; register save schema and migrations through the `app/init_script` hook instead of editing `scenes/bootstrap.gd`. `demo/` holds the template demo and device diagnostic scenes; do not put game code there. Adapters must not grant game-specific rewards.
- Keep game design, plan and validation documents under `docs/game/` and update README entry points when behavior changes. `docs/template/` holds template history and procedures; do not use it for game plans or design.
- When changing the template version, update `GameConfig.TEMPLATE_VERSION`, README and `docs/template/CHANGELOG.md` together.
- Update `docs/CODEBASE_MAP.md` in the same change when moving files or changing entry flows, public access APIs, configuration propagation or validation commands.

## Project information

Derived games replace this section with their own values and keep it current.

- Game: none. This repository is the template itself.
- Game document: `docs/game/README.md` (overview, template source, decisions, validation and release records).
- Game tests: `game/tests/`, run with `res://game/tests/game_tests.tscn`. The template ships an example in `examples/game_skeleton/tests/`.
- Template source: recorded in the 출처 table of `docs/game/README.md`, as described in `docs/template/APPLYING.md`.
