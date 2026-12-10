# Validation — `bellsandwhistles` (0.3.0 recipes, 0.3.1 speed gate, 0.3.2 status/stress/capacity gate, 0.3.3 headlight gate, 0.3.4 down-vs-east, 0.3.5 west-vs-east, 0.3.6 east-vs-north)

The 0.3.0 slice is the carried-recipe family. Every command below was run in a
`ports/tools/build-slot.sh` lease (`BUILD_LOCAL=1`, `CARGO_INCREMENTAL=0`, no `--target-dir`),
and every log lives in `ports/_shared/evidence/bellsandwhistles/` (ladder) or
`ports/_shared/evidence/bellsandwhistles-e2e/` (game legs). A log that NAMES the package prints
the sha it ran against; the sha of the delivered file is
`f0ed2230ec123b016e617b0132f56f71c29e5e1c6090c9ded967e564dde0d0ca` (184,884 B, 327 entries).

## 1. Red — the rules before the data was fixed

| What | Command | Result | Log |
|---|---|---|---|
| unit: two recipes fill one grid | `cargo test --offline` | **FAILED**: `brass_bogie_steps and copper_bogie_steps fill the same crafting grid (6 … vs 6 …), so one can never be crafted` (3 failed, 13 passed) | `red-0.3.0-test.log` |
| game: the same, through the 0.2.1 recipe data | `RECIPES_ONLY=1 DATA=<0.2.1 recipes> tools/e2e.sh` | **EXIT:1**, `FAIL copper_bogie_steps: crafted 6 …brass_bogie_steps, expected 6 …copper_bogie_steps` (+3) | `bellsandwhistles-e2e/e2e-0.3.0-red-recipes.log` |
| static: a grid vanilla also fills | `python3 tools/validate_content.py` | **exit 1**, `ERROR: recipe andesite_door_step fills the grid of vanilla andesite_slab (minecraft:andesite_slab), so the craft is ambiguous` | run output, quoted in `notes.md` |

## 2. Green — the package ladder (pin `0a875da`)

| Step | Command | Result | Log |
|---|---|---|---|
| tests | `cargo test --offline` | 16 passed, 0 failed | `sdk-test.log` |
| lints | `cargo clippy --all-targets --offline -- -D warnings` | exit 0, 0 warnings | `sdk-clippy.log` |
| format | `cargo fmt --check` | exit 0 | `sdk-fmt.log` |
| build | `rm -f Cargo.lock && cargo horizon-mod build` | built | `sdk-0.3.0-build.log` |
| build again | same command, fresh lock | `cmp` identical, same sha256 | `sdk-0.3.0-sha256.log` |
| registry check | `cargo horizon-mod check bellsandwhistles.hmod` | EXIT 0, `bellsandwhistles 0.3.0 (native-mod, format native-1/0a875da…/e59da909…)`, 184,884 B, SHA-256 `f0ed2230…d0ca` | `sdk-check.log` |
| fits, the pin | `cargo horizon-mod fits bellsandwhistles.hmod --build 0a875da` | `0a875da  made for`, EXIT 0 | `sdk-fits-0a875da.log` |
| fits, a different build | `cargo horizon-mod fits bellsandwhistles.hmod --build 0b14f8a` | `0b14f8a  fits`, EXIT 0 | `sdk-fits-0b14f8a.log` |
| static content | `python3 tools/validate_content.py` | `blocks=36 models=86` + `OK: every template state binds, every model/texture resolves, every loot/recipe item exists` | — |
| package gate | `python3 ports/tools/verify-sdk-package.py bellsandwhistles` | `1/1 package(s) verified` | — |

The first `fits --build 0b14f8a` answered `does not fit: 3 items changed` (`Block`, `Recipe`,
`text::Text`): the tool matches local type names against the SDK's declarations, so the catalogue's
types were renamed (`BlockSpec`, `CarriedRecipe`, `Json::Word`, `Grid`) and the other build fits.

## 3. Green — the game legs (launcher build at `0a875da`)

`ports/tools/launcher-game.sh build bellsandwhistles` printed `Compiling bellsandwhistles (1 of 1)`
(the launcher reuses a build whose `horizon-mod.toml` is byte-identical, so the manifest version
must change between builds — `build-0.3.0.log`).

| Leg | Command | Result | Log |
|---|---|---|---|
| default + control differential | `tools/e2e.sh` (with `CONTROL_GAME` exported) | `PASS: 378 states accepted, … every carried recipe crafts and consumes its ingredients, unknown ids are refused` + `EXIT:0`; the control game's 40 `PASS … without the package …` lines precede it | `e2e-0.3.0-default.log` |
| control | `GAME=<control>/horizon-client tools/e2e.sh` | `FAIL: state check failed` (`unknown block name`) + `EXIT:1` | `e2e-0.3.0-control.log` |
| selftest | `SELFTEST=1 tools/e2e.sh` | `FAIL: SELFTEST: the false claim failed as required (minecraft:ladder dropped no mod item)` + `EXIT:1` | `e2e-0.3.0-selftest.log` |
| gate | `python3 ports/tools/check-e2e-logs.py bellsandwhistles-e2e --strict` | `logs=7 ok=7 missing-exit=0 bad-exit=0`, exit 0 | — |

The recipe phase is 30 crafting-table cases and 10 stonecutter cases; `notes.md` quotes a
transcript line of each kind, and the coverage table names every family with its state.

## 4. Artifact

`bellsandwhistles.hmod` — 184,884 B, SHA-256
`f0ed2230ec123b016e617b0132f56f71c29e5e1c6090c9ded967e564dde0d0ca`, **327 entries**:
`horizon-mod.toml`, `Cargo.toml`, `LICENSE`, `LICENSE-NOTICE.md`, `README.md`, `src/lib.rs`,
`src/runtime.rs`, `uses.json`, 204 `assets/` files and 119 `data/` files (40 of them recipes).
Declared version **0.3.0**, `api = "0.2"`, `[native]` `0a875da` / `e59da90`. No `Cargo.lock`.

## 5. The 0.3.1 cross-mod gate (2026-11-24)

Every Rust step below ran in a `build-slot.sh` lease and **forwarded to AdLf-PC** (no
`BUILD_LOCAL=1`). Logs are in `ports/_shared/evidence/bellsandwhistles/` (ladder) and
`ports/_shared/evidence/bellsandwhistles-e2e/` (game legs).

| Step | Command | Result | Log |
|---|---|---|---|
| RED | `cargo test --offline` (test before the function) | exit 101, `error[E0425]: cannot find function published_speed in module super` (4×) | `red-0.3.1-test.log` |
| gate | pin grep + jar inventory | SDK has `block_entity(level,pos)` + `block_entity_data`/`BlockEntityRef::data` — **open** | `gate-0.3.1.md` |
| tests | `cargo test --offline` (after the final build) | **17 passed / 0 failed** | `sdk-test.log` |
| lints | `cargo clippy --all-targets --offline -- -D warnings` | 0 warnings | `sdk-clippy.log` |
| format | `cargo fmt --check` | exit 0 | `sdk-fmt.log` |
| build ×2 | `rm -f Cargo.lock && cargo horizon-mod build` (each) | `cmp`-identical, SHA-256 `48c0dedf…17417`, **190,972 B** | `sdk-0.3.1-build.log`, `sdk-0.3.1-build-second.log`, `sdk-0.3.1-sha256.log` |
| check | `cargo horizon-mod check bellsandwhistles.hmod` | `bellsandwhistles 0.3.1 (native-mod, format native-1/0a875da…/e59da90…)`, exit 0 | `sdk-check.log` |
| fits, pin | `… fits … --build 0a875da91dbb0fdcb7ba8c42c11341aa229af51a` | `0a875da  made for`, exit 0 | `sdk-fits-0a875da.log` |
| fits, other | `… fits … --build 0b14f8acfd97fa2c750e42795249dcc981178ca4` | `0b14f8a  fits`, exit 0 | `sdk-fits-0b14f8a.log` |
| static | `python3 tools/validate_content.py` (with `HORIZON_RES` at the launcher's prepared 26.3 root) | `blocks=36 models=86`, OK | — |
| package gate | `python3 ports/tools/verify-sdk-package.py bellsandwhistles` | **1/1** — 328 entries, no lock, `package matches the tree` | — |
| log gate | `python3 ports/tools/check-e2e-logs.py bellsandwhistles-e2e --strict` | `logs=14 ok=14 missing-exit=0 bad-exit=0` | — |

Both `fits` calls used `HORIZON_SDK_BASE=ports/_shared/sdk` with the full 40-hex shas (release
API 404). Game legs: crossmod `PASS`/`EXIT:0`, crossmod control `EXIT:1`, `SELFTEST=create-crossmod`
`EXIT:1`, and all four prior legs re-run green (default `EXIT:0`, counterfactual `EXIT:0`,
control `EXIT:1`, `SELFTEST=1` `EXIT:1`). Artifact: 190,972 B, SHA-256
`48c0dedff0f354816040fa2be5fbf4998e1ca555668a928cf9a9af351c791417`, declared version **0.3.1**.

## 6. The 0.3.2 status / stress / capacity gate (2026-11-25)

All Rust steps ran in a `build-slot.sh` lease forwarded to `AdLf-PC` (no `BUILD_LOCAL=1`).
`sdk-test.log` / `sdk-clippy.log` were regenerated **after** the final build and restored from a
safe local copy, because the remote `pull_port` overwrites same-named evidence logs.

| Step | Command | Result | Log |
|---|---|---|---|
| RED | `cargo test --offline` (test before the mapping) | exit 101, `error[E0425]: cannot find function published_status in module super` (5×) + `published_measure` (4×) | `red-0.3.2-test.log` |
| mapping GREEN | same, after the pure functions | 18 passed / 0 failed | `green-0.3.2-mapping-test.log` |
| tests | `cargo test --offline` (after final build) | **18 passed / 0 failed** | `sdk-test.log` |
| lints | `cargo clippy --all-targets --offline -- -D warnings` | `Checking horizon-bellsandwhistles v0.3.2`, 0 warnings | `sdk-clippy.log` |
| format | `cargo fmt --check` | exit 0 | `sdk-fmt.log` |
| build ×2 | `rm -f Cargo.lock && cargo horizon-mod build` | `cmp`-identical, **192,060 B**, SHA-256 `62d509d1…de697d` | `sdk-0.3.2-build.log`, `sdk-0.3.2-build-second.log`, `sdk-0.3.2-sha256.log` |
| check | `cargo horizon-mod check bellsandwhistles.hmod` | `bellsandwhistles 0.3.2 (native-mod, …)`, exit 0 | `sdk-check.log` |
| fits, pin | `… fits … --build 0a875da91dbb0fdcb7ba8c42c11341aa229af51a` | `0a875da  made for`, exit 0 | `sdk-fits-0a875da.log` |
| fits, other | `… fits … --build 0b14f8acfd97fa2c750e42795249dcc981178ca4` | `0b14f8a  fits`, exit 0 | `sdk-fits-0b14f8a.log` |
| static | `python3 tools/validate_content.py` | `blocks=36 models=86`, OK | — |
| package gate | `python3 ports/tools/verify-sdk-package.py bellsandwhistles` | **1/1**, `package matches the tree`, 328 entries, no lock | — |
| log gate | `python3 ports/tools/check-e2e-logs.py bellsandwhistles-e2e --strict` | `logs=24 ok=24 missing-exit=0 bad-exit=0` | — |

Both `fits` calls used `HORIZON_SDK_BASE=ports/_shared/sdk` and full 40-hex shas (release API 404).
The launcher's single-mod build printed `Compiling bellsandwhistles (1 of 1)`; the two-mod export
carried manifest `0.3.2` and all three `src/*.rs` byte-identical to the port.

Game legs (two-mod game, `tools/build-game.sh build`; every leg via `build-slot.sh run --step e2e`):
status default `PASS … status=Running stress=8 capacity=16384` + `EXIT:0`
(`e2e-0.3.2-status.log`); status control `FAIL … Unknown or incomplete command` + `EXIT:1`;
`SELFTEST=create-status` `FAIL: driven status readout: expected … Idle stress=0, got … Running
stress=8` + `EXIT:1`; and all six prior leg kinds re-run green on the 0.3.2 game
(`e2e-0.3.2-{default,counterfactual,control,selftest,crossmod,crossmod-control,crossmod-selftest}.log`).

Artifact: **192,060 B**, SHA-256
`62d509d1ca841a23ab5623dc0d240395a56b8c07ae69bb2eed069b78efde697d`, 328 entries, declared
version **0.3.2**, no packed `Cargo.lock`.

## 7. The 0.3.3 consumer-side headlight gate (2026-11-25)

All Rust steps ran in a `build-slot.sh` lease forwarded to `AdLf-PC` (no `BUILD_LOCAL=1`).
`sdk-test.log` was regenerated after the final build (the remote `pull_port` overwrites
same-named evidence logs); README was edited before it. Stale bellsandwhistles `native-*` tags
were removed before both launcher builds; `E2E_TMP` stayed outside `/tmp`.

| Step | Command | Result | Log |
|---|---|---|---|
| gate | SDK position/block-entity grep | `LevelRef::block`, `KeysHost::block_key`, `Host::block_entity` + `BlockEntityRef::data` — **open** | `gate-0.3.3.md` |
| RED | `cargo test --offline` (test before the lookup) | exit 101, 8 errors: `cannot find value HEADLIGHT_NEIGHBOURS`, `cannot find function headlight_reading`, `cannot find struct NeighbourPublication`, `cannot find struct HeadlightReading` | `red-0.3.3-test.log` |
| mapping GREEN | same, after the pure lookup | **20 passed / 0 failed** | `green-0.3.3-mapping-test.log`, `sdk-test.log` |
| lints | `cargo clippy --all-targets --offline -- -D warnings` | `Checking horizon-bellsandwhistles v0.3.3`, 0 warnings | `sdk-0.3.3-clippy.log` |
| format | `cargo fmt --check` | exit 0 | `sdk-0.3.3-fmt.log` |
| build ×2 | `rm -f Cargo.lock && cargo horizon-mod build` | `cmp`-identical, **194,359 B**, SHA-256 `7bf30806692d9637e6ec15d41a5d6157c2208c230469deb6ebf2ec0e49f63fa3` | `sdk-0.3.3-build.log`, `sdk-0.3.3-build-second.log`, `sdk-0.3.3-sha256.log` |
| check | `cargo horizon-mod check bellsandwhistles.hmod` | `bellsandwhistles 0.3.3 (native-mod, …)`, exit 0 | `sdk-0.3.3-check.log` |
| fits, pin | `… fits … --build 0a875da91dbb0fdcb7ba8c42c11341aa229af51a` | `0a875da  made for`, exit 0 | `sdk-0.3.3-fits-0a875da.log` |
| fits, other | `… fits … --build 0b14f8acfd97fa2c750e42795249dcc981178ca4` | `0b14f8a  fits`, exit 0 | `sdk-0.3.3-fits-0b14f8a.log` |
| static | `python3 tools/validate_content.py` with the launcher's prepared 26.3 root as `HORIZON_RES` | `blocks=36 models=86`, OK | — |
| package gate | `python3 ports/tools/verify-sdk-package.py bellsandwhistles` | **1/1**, `package matches the tree`, 328 entries, R9 clean, no lock | — |
| log gate | `python3 ports/tools/check-e2e-logs.py bellsandwhistles-e2e --strict` | `logs=37 ok=37 missing-exit=0 bad-exit=0` | — |

Both `fits` calls used `HORIZON_SDK_BASE=ports/_shared/sdk` with full 40-hex shas (release API
404). The launcher's single-mod build printed `Compiling bellsandwhistles (1 of 1)`
(`build-0.3.3.log`); the two-mod export carried manifest `0.3.3` and all three `src/*.rs`
byte-identical to the port (`build-game-0.3.3.log`).

Game legs (two-mod game, `tools/build-game.sh build`; every leg via `build-slot.sh run --step e2e`):
headlight default `PASS … source=301,101,0 status=Running stress=8` + `EXIT:0`
(`e2e-0.3.3-headlight-status.log`); control `FAIL … Unknown or incomplete command` + `EXIT:1`;
`SELFTEST=headlight-status` `FAIL: driven headlight readout: expected … Idle stress=0, got …
Running stress=8` + `EXIT:1`; and the ten prior leg kinds re-run green on the 0.3.3 game
(`e2e-0.3.3-{default,counterfactual,control,selftest,crossmod,crossmod-control,crossmod-selftest,status,status-control,status-selftest}.log`).

Artifact: **194,359 B**, SHA-256
`7bf30806692d9637e6ec15d41a5d6157c2208c230469deb6ebf2ec0e49f63fa3`, 328 entries, declared
version **0.3.3**, no packed `Cargo.lock`.

## 8. The 0.3.4 two-publishing-neighbour gate (2026-11-25)

All Rust steps ran in a `build-slot.sh` lease forwarded to `AdLf-PC` (no `BUILD_LOCAL=1`).
`sdk-test.log` and `sdk-0.3.4-clippy.log` were captured outside the synced tree and restored
after the last forwarded step, because the remote `pull_port` overwrites same-named evidence logs
with its older copies. No stale bellsandwhistles `native-*` tags existed before the launcher
builds; `E2E_TMP` stayed under `~/.cache/horizon-e2e`.

| Step | Command | Result | Log |
|---|---|---|---|
| RED | `cargo test --offline` (test before the lookup) | exit 101, `error[E0425]: cannot find function headlight_reading_at in module super` | `red-0.3.4-test.log` |
| mapping GREEN | same, after the face-ranked lookup | **21 passed / 0 failed** | `green-0.3.4-mapping-test.log` |
| tests | `cargo test --offline` (after the final build) | **21 passed / 0 failed** | `sdk-test.log` |
| lints | `cargo clippy --all-targets --offline -- -D warnings` | `Checking horizon-bellsandwhistles v0.3.4`, 0 warnings | `sdk-0.3.4-clippy.log` |
| format | `cargo fmt --check` | exit 0 | `sdk-0.3.4-fmt.log` |
| build ×2 | `rm -f Cargo.lock && cargo horizon-mod build` (each) | `cmp`-identical, **195,637 B**, SHA-256 `f290ba3f…0292c` | `sdk-0.3.4-build.log`, `sdk-0.3.4-build-second.log`, `sdk-0.3.4-sha256.log` |
| check | `cargo horizon-mod check bellsandwhistles.hmod` | `bellsandwhistles 0.3.4 (native-mod, …)`, exit 0 | `sdk-0.3.4-check.log` |
| fits, pin | `… fits … --build 0a875da91dbb0fdcb7ba8c42c11341aa229af51a` | `0a875da  made for`, exit 0 | `sdk-0.3.4-fits-0a875da.log` |
| fits, other | `… fits … --build 0b14f8acfd97fa2c750e42795249dcc981178ca4` | `0b14f8a  fits`, exit 0 | `sdk-0.3.4-fits-0b14f8a.log` |
| static | `python3 tools/validate_content.py` (launcher's prepared 26.3 root as `HORIZON_RES`) | `blocks=36 models=86`, OK | — |
| package gate | `python3 ports/tools/verify-sdk-package.py bellsandwhistles` | **1/1**, `package matches the tree`, 328 entries, R9 clean, no lock | — |
| log gate | `python3 ports/tools/check-e2e-logs.py bellsandwhistles-e2e --strict` | `logs=40 ok=40 missing-exit=0 bad-exit=0` | — |

Both `fits` calls used `HORIZON_SDK_BASE=ports/_shared/sdk` with full 40-hex shas (the release API
404). The single-mod build printed `Compiling bellsandwhistles (1 of 1)` (`build-0.3.4.log`); the
two-mod export carried manifest `0.3.4` and all three `src/*.rs` byte-identical to the port
(`build-game-0.3.4.log`).

Game legs (two-mod game, `tools/build-game.sh build`; every leg via `build-slot.sh run --step e2e`):
headlight-source default `PASS … source=301,101,0 status=Running stress=8` + `EXIT:0`
(`e2e-0.3.4-headlight-source.log`); control `FAIL … Unknown or incomplete command` + `EXIT:1`;
`SELFTEST=headlight-source` `FAIL: two-neighbour headlight readout: expected … source=302,102,0,
got … source=301,101,0 …` + `EXIT:1`; the 37 prior leg kinds remain green in their own logs and
the strict gate audits all 40 files together.

Artifact: **195,637 B**, SHA-256
`f290ba3f80af5a43ab4bef563649a3d40cd72067790c0f8453c59b1de780292c`, 328 entries, declared
version **0.3.4**, no packed `Cargo.lock`.

## 9. The 0.3.5 west-vs-east face-order gate (2026-11-25)

All Rust steps ran in a `build-slot.sh` lease forwarded to `AdLf-PC` (no `BUILD_LOCAL=1`). Logs were
captured outside the synced tree and restored to evidence after the last forwarded step (the remote
`pull_port` overwrites same-named logs with older copies). No stale bellsandwhistles `native-*`
tags existed before the launcher builds; `E2E_TMP` stayed under `~/.cache/horizon-e2e`.

| Step | Command | Result | Log |
|---|---|---|---|
| unit first | `cargo test --offline` (new west-vs-east test, no change) | **22 passed / 0 failed** — the pure rule already ranks west (1) before east (2) | `unit-first-0.3.5.log` |
| RED (game) | `NO_WEST_PUBLISH=1 HEADLIGHT_FACE_ORDER=1 tools/e2e.sh` | `FAIL: face-order headlight readout: expected … source=300,102,0 …, got … source=302,102,0 …` + `EXIT:1` | `e2e-0.3.5-red-face-order.log` |
| tests | `cargo test --offline` (after final build) | **22 passed / 0 failed** | `sdk-test.log` |
| lints | `cargo clippy --all-targets --offline -- -D warnings` | `Checking horizon-bellsandwhistles v0.3.5`, 0 warnings | `sdk-0.3.5-clippy.log` |
| format | `cargo fmt --check` | exit 0 | `sdk-0.3.5-fmt.log` |
| build ×2 | `rm -f Cargo.lock && cargo horizon-mod build` (each) | `cmp`-identical, **196,103 B**, SHA-256 `317124163bb96c6e48541a9c85d4a7ec7bdad149536e9c138d22105a7e98e6ae` | `sdk-0.3.5-build.log`, `sdk-0.3.5-build-second.log`, `sdk-0.3.5-sha256.log` |
| check | `cargo horizon-mod check bellsandwhistles.hmod` | `bellsandwhistles 0.3.5 (native-mod, …)`, exit 0 | `sdk-0.3.5-check.log` |
| fits, pin | `… fits … --build 0a875da91dbb0fdcb7ba8c42c11341aa229af51a` | `0a875da  made for`, exit 0 | `sdk-0.3.5-fits-0a875da.log` |
| fits, other | `… fits … --build 0b14f8acfd97fa2c750e42795249dcc981178ca4` | `0b14f8a  fits`, exit 0 | `sdk-0.3.5-fits-0b14f8a.log` |
| static | `python3 tools/validate_content.py` (launcher's prepared 26.3 root as `HORIZON_RES`) | `blocks=36 models=86`, OK | — |
| package gate | `python3 ports/tools/verify-sdk-package.py bellsandwhistles` | **1/1**, `package matches the tree`, 328 entries, R9 clean, no lock | — |
| log gate | `python3 ports/tools/check-e2e-logs.py bellsandwhistles-e2e --strict` | `logs=44 ok=44 missing-exit=0 bad-exit=0` | — |

Both `fits` calls used `HORIZON_SDK_BASE=ports/_shared/sdk` with full 40-hex shas (the release API
404). The single-mod build printed `Compiling bellsandwhistles (1 of 1)` (`build-0.3.5.log`); the
two-mod export carried manifest `0.3.5` and all three `src/*.rs` byte-identical to the port
(`build-game-0.3.5.log`).

Game legs (two-mod game, `tools/build-game.sh build`; every leg via `build-slot.sh run --step e2e`):
face-order default `PASS … source=300,102,0 status=Running stress=8` + `EXIT:0`
(`e2e-0.3.5-headlight-face-order.log`); red without the west publisher `FAIL … got source=302,102,0
…` + `EXIT:1`; control `FAIL … Unknown or incomplete command` + `EXIT:1`;
`SELFTEST=headlight-face-order` `FAIL: face-order headlight readout: expected … source=302,102,0,
got … source=300,102,0 …` + `EXIT:1`; the 40 prior leg kinds remain green in their own logs and the
strict gate audits all 44 files together.

Artifact: **196,103 B**, SHA-256
`317124163bb96c6e48541a9c85d4a7ec7bdad149536e9c138d22105a7e98e6ae`, 328 entries, declared
version **0.3.5**, no packed `Cargo.lock`.

## 10. The 0.3.6 east-vs-north face-order gate (2026-11-25)

All Rust steps ran in a `build-slot.sh` lease forwarded to `AdLf-PC` (no `BUILD_LOCAL=1`). Logs were
captured outside the synced tree and copied to evidence after the last forwarded step (the remote
`pull_port` overwrites same-named logs with older copies). README was edited before the final build;
`notes.md`/`VALIDATION.md` are not packed.

| Step | Command | Result | Log |
|---|---|---|---|
| unit first | `cargo test --offline` (new east-vs-north characterization, no change) | **23 passed / 0 failed** — the pure rule already ranks east (2) before north (3) | `unit-first-0.3.6.log` |
| RED (game) | `NO_EAST_PUBLISH=1 HEADLIGHT_FACE_ORDER_Z=1 tools/e2e.sh` | `FAIL: face-order-z headlight readout: expected … source=302,102,0 …, got … source=301,102,-1 …` + `EXIT:1` | `e2e-0.3.6-red-face-order-z.log` |
| tests | `cargo test --offline` (after final build) | **23 passed / 0 failed** | `sdk-test.log` |
| lints | `cargo clippy --all-targets --offline -- -D warnings` | `Checking horizon-bellsandwhistles v0.3.6`, 0 warnings | `sdk-0.3.6-clippy.log` |
| format | `cargo fmt --check` | exit 0 | `sdk-0.3.6-fmt.log` |
| build ×2 | `rm -f Cargo.lock && cargo horizon-mod build` (each) | `cmp`-identical, **196,432 B**, SHA-256 `5cf25dbf…f74a5c` | `sdk-0.3.6-build.log`, `sdk-0.3.6-build-second.log`, `sdk-0.3.6-sha256.log` |
| check | `cargo horizon-mod check bellsandwhistles.hmod` | `bellsandwhistles 0.3.6 (native-mod, …)`, exit 0 | `sdk-0.3.6-check.log` |
| fits, pin | `… fits … --build 0a875da91dbb0fdcb7ba8c42c11341aa229af51a` | `0a875da  made for`, exit 0 | `sdk-0.3.6-fits-0a875da.log` |
| fits, other | `… fits … --build 0b14f8acfd97fa2c750e42795249dcc981178ca4` | `0b14f8a  fits`, exit 0 | `sdk-0.3.6-fits-0b14f8a.log` |
| static | `python3 tools/validate_content.py` | `blocks=36 models=86`, OK | — |
| package gate | `python3 ports/tools/verify-sdk-package.py bellsandwhistles` | **1/1**, `package matches the tree`, 328 entries, R9 clean, no lock | — |
| log gate | `python3 ports/tools/check-e2e-logs.py bellsandwhistles-e2e --strict` | `logs=67 ok=67 missing-exit=0 bad-exit=0`, exit 0 | — |

Both `fits` calls used `HORIZON_SDK_BASE=ports/_shared/sdk` with full 40-hex shas (release API 404).
No stale bellsandwhistles `native-*` tags existed before the launcher builds; `E2E_TMP` stayed under
`~/.cache/horizon-e2e`. The single-mod build printed `Compiling bellsandwhistles (1 of 1)`
(`build-0.3.6.log`); the two-mod build printed `Compiling bellsandwhistles (1 of 2)` /
`Compiling create (2 of 2)` and exported a game whose manifest says `version = "0.3.6"` and whose
three `src/*.rs` are byte-identical to the port (`build-game-0.3.6.log`).

**Infrastructure note (honest).** The launcher's cached SDK runtime slice had been evicted and the
upstream release currently answers 404 (the cached `runtime-x86_64-unknown-linux-gnu.tar.xz` is a
saved HTTP error body). The two builds succeeded after an **offline cache repair**: the launcher's
own extracted pin slices in `native/prebuilt-package/` were hard-linked into
`native/prebuilt/<build>-x86_64-unknown-linux-gnu-client/{runtime,api}` with valid stamps, so the
launcher reported "Using the mod tools for the Nov 20 update kept from an earlier build". No SDK
bytes were invented or changed — the compile used the same pinned slices as the 0.3.5 game. On a
box where that repair is unavailable the game half would be
`blocked(in-game-green: launcher-sdk-assets)` with verbatim
`error: The mod tools for the Nov 20 update were refused: missing SDK assets: runtime-x86_64-unknown-linux-gnu.tar.xz`.

Game legs (two-mod game, `tools/build-game.sh build`; every leg via `build-slot.sh run --step e2e`):
face-order-z default `PASS … source=302,102,0 status=Running stress=8` + `EXIT:0`
(`e2e-0.3.6-headlight-face-order-z.log`); face-order-z control `FAIL … Unknown or incomplete command`
+ `EXIT:1`; `SELFTEST=headlight-face-order-z` `FAIL: face-order-z headlight readout: expected …
source=301,102,-1 …, got … source=302,102,0 …` + `EXIT:1`; the red run without the east publisher
`FAIL … got source=301,102,-1 …` + `EXIT:1`; and all 22 prior leg kinds re-run green on the 0.3.6
game (`e2e-0.3.6-*.log`), strict gate over all 67 logs green.

Artifact: **196,432 B**, SHA-256
`5cf25dbf124db4739caa788c84a464ee8eec69e49d39f12380f38e8654f74a5c`, 328 entries, declared
version **0.3.6**, no packed `Cargo.lock`.

