# Bells & Whistles — port notes

Ported from **Create: Bells & Whistles 0.4.7-1.21.1**
(`sudoLev/BellsAndWhistlesMod`, release tag `v0.4.7`, commit
`fb2e040f70ddaf8d98101c6bd484ad597954e804`) for Minecraft Java 26.3 on
Horizon **`0a875da91dbb0fdcb7ba8c42c11341aa229af51a`** / horizon-mixins
**`e59da9094f0c2fdda6c627fe9eff22dec6a906f0`** (0.3.0 repinned from
`0b14f8a`; the retired `.hnmod` bundle was built at `c9d474d` / `d9c83d7`;
see the migration section). Upstream analysis: [`FINDINGS.md`](FINDINGS.md).

**Licence: GPL-3.0** — not "or later". The pinned jar's own
`META-INF/neoforge.mods.toml` declares `license="GPL-3.0"`, its `LICENSE` is
the GPL version 3 text, and the "or any later version" wording appears only in
that text's generic application example, not in a project-specific grant
(`gradle.properties:mod_license=GPL-3.0`; the campaign source map's
`GPL-3.0-or-later` is the claim the artefact corrects). The port ships the
upstream mod's own textures, models and lang under that licence. It is
**local-only until the maintainer approves publishing** (ARCHITECTURE.md §8).

> **2026-11-21 — 0.3.0: the carried-recipe family, complete and unambiguous.** Repinned to
> `0a875da`; all 40 carried recipes are parsed by the tests and crafted in game (30 at a crafting
> table, 10 at a stonecutter), asserting output id and count and that the ingredients were
> consumed. Three defects came out of it and are fixed: the four brass recipes were the *same
> grids* as their copper counterparts (both metals mapped to copper) so one of each pair could
> never be crafted; four `*_pilot_from_cut` files were exact duplicates of their base file; and the
> andesite door step filled vanilla's `andesite_slab` grid. Details, red proofs and the in-game
> transcripts: [`## 0.3.0 — the recipe family`](#030--the-recipe-family-2026-11-21).

> **2026-11-18 — migrated to the SDK format (mod API 0.2), version 0.2.0.**
> Horizon's mod-API merge retired `.hnmod`; this port is now one flat
> `bellsandwhistles.hmod` (36 blocks and their data + `src/lib.rs`) built against
> SDK `0b14f8a` / mixins `e59da90`. `src/runtime.rs` is byte-identical to the
> retired bundle and the content is the same 323 files. The retired tree is in
> `ports/_shared/evidence/bellsandwhistles/retired-hnmod-0.1.0/`; the recipe,
> ladder, traps and changelog are in
> [`## Migration to the SDK format (0.2.0)`](#migration-to-the-sdk-format-020-2026-11-18)
> at the end of this file. The e2e section below is **historical** (0.1.0,
> `--dev-mod content/`): no launcher was installed then, so the 0.2.0 package was
> not re-run in game. **0.2.1 re-ran it** (launcher build at `0b14f8a`) and also
> corrected `src/runtime.rs`'s header licence line, the only diff from 0.2.0's copy.
> **0.3.0 repinned to `0a875da` and crafted every carried recipe in game** — see the 0.3.0
> section at the end of this file.

> **2026-11-25 — 0.3.2: the status / stress / capacity readout.** The second half of the Create
> cross-mod gate: the same neighbour block-entity saved-NBT read now publishes `NetworkStatus`,
> `Stress` and `Capacity` through `/bellsandwhistles status <pos>`. A motor → shaft → press
> network reads `BELLS_CROSSMOD_STATUS x=301 y=101 z=0 status=Running stress=8 capacity=16384`;
> an unpowered shaft reads `status=Idle stress=0 capacity=0`; a non-BE position is refused.
> Red → green, transcript and coverage: [`## 0.3.2`](#032--the-status--stress--capacity-readout-2026-11-25).

> **2026-11-25 — 0.3.4: two publishing headlight neighbours.** 0.3.3 proved one driven neighbour
> vs none; 0.3.4 proves the remaining branch of the selection rule. Two Create shafts publish into
> the face neighbours of one of this port's own placed headlights — **below** at `301 101 0`
> (`Running / stress=8`) and **east** at `302 102 0` (`Running / stress=0`) — and the readout must
> report the **down** one: `BELLS_HEADLIGHT_STATUS x=301 y=102 z=0 source=301,101,0 status=Running
> stress=8`. The precedence is now intrinsic to the pure rule (`headlight_reading_at` ranks by face
> index, not scan order). Plain stone reads `source=none status=Idle stress=0`;
> `SELFTEST=headlight-source` inverts the source to `302,102,0` and ends `EXIT:1`.
> Red → green, transcript and coverage: [`## 0.3.4`](#034--two-publishing-headlight-neighbours-2026-11-25).

> **2026-11-25 — 0.3.5: west-vs-east face-order precedence.** The remaining pair at the
> headlight's own y: two driven Create shafts **west** (`300 102 0`) and **east** (`302 102 0`),
> plain stone below, make the readout report the west neighbour
> `BELLS_HEADLIGHT_STATUS x=301 y=102 z=0 source=300,102,0 status=Running stress=8`. With the west
> publisher absent the readout reports the east source and the assertion fails; `SELFTEST=headlight-face-order`
> inverts the source and ends `EXIT:1`. Red → green, transcript and coverage: [`## 0.3.5`](#035--west-vs-east-face-order-precedence-2026-11-25).

> **2026-11-25 — 0.3.6: east-vs-north face-order precedence.** The chain leaves the x axis: driven
> Create shafts **east** (`302 102 0`) and **north** (`301 102 -1`), nothing west or below, make the
> readout report the east neighbour `BELLS_HEADLIGHT_STATUS x=301 y=102 z=0 source=302,102,0
> status=Running stress=8`. With only the north shaft publishing the readout reports
> `source=301,102,-1` and the assertion fails; `SELFTEST=headlight-face-order-z` inverts the source
> and ends `EXIT:1`. Red → green, transcript and coverage: [`## 0.3.6`](#036--east-vs-north-face-order-precedence-2026-11-25).

Status: **slice 1 implemented and verified in-game (0.1.0).** The slice is content
only: the 36 decorative blocks `ModBlocks` registers, their block items,
self-drop loot, the 44 recipe files that 26.3 can express (40 unique after
0.3.0), the climbable and
pickaxe tags, and one creative tab. There is no block entity, entity, menu,
renderer, config or network code. The test-only catalogue model pins the
content (10/10 tests, clippy clean); the `.hmod` builds and checks; the e2e
passes in default, counterfactual and negative modes. The staged ladder
reached `stage` (exit 0); `check` was killed by the campaign-wide
`clean-targets.sh` race (exit 143) and is requeued, so `test`, `build` and
`ctl` are still pending (see the environment note below).

**0.2.0 (SDK package) status:** compile-and-test verified — `cargo test` 10/10, clippy
0 warnings, `fmt --check` clean, `cargo horizon-mod check` and `fits` exit 0, two builds
byte-identical. Not re-run in game: no `horizon-launcher` here (gap 10 in the migration
section).

**0.2.1 status (2026-11-19, licence-label correction):** `Cargo.toml` and the
`horizon-mod.toml` comment now say **GPL-3.0** (they said `GPL-3.0-or-later`, contradicting
the jar, the entry and the port's own README/NOTICE). No behaviour change: the content is
unchanged, `src/runtime.rs` differs from 0.2.0 only in its header licence line. Rebuilt
byte-identically, ladder green, and re-run in game (launcher build at `0b14f8a`) — see
[`## 0.2.1 — the licence label inside the package`](#021--the-licence-label-inside-the-package-2026-11-19).

## Scope: what is in the slice

`ModBlocks.java:23-102` registers **36** blocks and `ModItems.java` registers no
standalone items, so every item is a block item. Upstream's own tab
(`ModCreativeModeTabs.java:19-62`) lists exactly those 36, in this order:

| # | id | template | states | light | tags | recipes |
|---|---|---|---:|---:|---|---:|
| 1 | `andesite_bogie_steps` | `minecraft:ladder` | 8 | 0 | climbable | 2 |
| 2 | `brass_bogie_steps` | `minecraft:ladder` | 8 | 0 | climbable | 2 |
| 3 | `copper_bogie_steps` | `minecraft:ladder` | 8 | 0 | climbable | 2 |
| 4 | `andesite_grab_rails` | `minecraft:ladder` | 8 | 0 | climbable | 2 |
| 5 | `brass_grab_rails` | `minecraft:ladder` | 8 | 0 | climbable | 2 |
| 6 | `copper_grab_rails` | `minecraft:ladder` | 8 | 0 | climbable | 2 |
| 7 | `andesite_door_step` | `minecraft:ladder` | 8 | 0 | — | 2 |
| 8 | `brass_door_step` | `minecraft:ladder` | 8 | 0 | — | 2 |
| 9 | `copper_door_step` | `minecraft:ladder` | 8 | 0 | — | 2 |
| 10 | `ornate_iron_trapdoor` | `minecraft:iron_trapdoor` | 64 | 0 | pickaxe | 1 |
| 11 | `headlight` | `minecraft:lever` | 24 | **15** | pickaxe | 2 |
| 12 | `station_platform` | `minecraft:carved_pumpkin` | 4 | 0 | pickaxe | 2 |
| 13 | `metro_casing` | `minecraft:iron_block` | 1 | 0 | pickaxe | 1 |
| 14 | `corrugated_metro_casing` | `minecraft:iron_block` | 1 | 0 | pickaxe | 1 |
| 15 | `metro_panel` | `minecraft:end_rod` | 6 | 0 | pickaxe | 2 |
| 16 | `corrugated_metro_panel` | `minecraft:end_rod` | 6 | 0 | pickaxe | 2 |
| 17 | `metro_trapdoor` | `minecraft:iron_trapdoor` | 64 | 0 | pickaxe | 1 |
| 18 | `metro_window` | `minecraft:iron_trapdoor` | 64 | 0 | pickaxe | 1 |
| 19 | `andesite_pilot` | `minecraft:carved_pumpkin` | 4 | 0 | pickaxe | 1 |
| 20 | `brass_pilot` | `minecraft:carved_pumpkin` | 4 | 0 | pickaxe | 1 |
| 21 | `copper_pilot` | `minecraft:carved_pumpkin` | 4 | 0 | pickaxe | 1 |
| 22 | `metal_pilot` | `minecraft:carved_pumpkin` | 4 | 0 | pickaxe | 1 |
| 23 | `polished_andesite_pilot` | `minecraft:carved_pumpkin` | 4 | 0 | pickaxe | 1 |
| 24 | `polished_granite_pilot` | `minecraft:carved_pumpkin` | 4 | 0 | pickaxe | 1 |
| 25 | `polished_diorite_pilot` | `minecraft:carved_pumpkin` | 4 | 0 | pickaxe | 1 |
| 26 | `polished_deepslate_pilot` | `minecraft:carved_pumpkin` | 4 | 0 | pickaxe | 1 |
| 27 | `polished_dripstone_pilot` | `minecraft:carved_pumpkin` | 4 | 0 | pickaxe | 0 |
| 28 | `polished_tuff_pilot` | `minecraft:carved_pumpkin` | 4 | 0 | pickaxe | 1 |
| 29 | `polished_calcite_pilot` | `minecraft:carved_pumpkin` | 4 | 0 | pickaxe | 0 |
| 30 | `polished_limestone_pilot` | `minecraft:carved_pumpkin` | 4 | 0 | pickaxe | 0 |
| 31 | `polished_scoria_pilot` | `minecraft:carved_pumpkin` | 4 | 0 | pickaxe | 0 |
| 32 | `polished_scorchia_pilot` | `minecraft:carved_pumpkin` | 4 | 0 | pickaxe | 0 |
| 33 | `polished_crimsite_pilot` | `minecraft:carved_pumpkin` | 4 | 0 | pickaxe | 0 |
| 34 | `polished_ochrum_pilot` | `minecraft:carved_pumpkin` | 4 | 0 | pickaxe | 0 |
| 35 | `polished_veridium_pilot` | `minecraft:carved_pumpkin` | 4 | 0 | pickaxe | 0 |
| 36 | `polished_asurine_pilot` | `minecraft:carved_pumpkin` | 4 | 0 | pickaxe | 0 |

State total: 9×8 + 3×64 + 1×24 + 19×4 + 2×6 + 2×1 = **378**.

## Content adaptations to 26.3

1. **Templates.** Horizon has no Create, so each Create-derived class maps to
   the vanilla class it extends: `MetalLadderBlock` → `minecraft:ladder`
   (facing + waterlogged, climbable), `TrainTrapdoorBlock` /
   `TrapDoorBlock` → `minecraft:iron_trapdoor`, `PilotBlock` /
   `PlatformBlock` → `minecraft:carved_pumpkin` (horizontal facing),
   `PanelBlock` → `minecraft:end_rod` (six-way facing), plain casings →
   `minecraft:iron_block`, and the face-attached headlight → the only vanilla
   face-attached-horizontal block without a menu, `minecraft:lever`.
2. **The headlight's lever state.** Upstream's headlight has `face` ×
   `facing` (12 states). The lever template adds `powered` (24 states), so the
   blockstate binds all 24 and right-click toggles the lever state (and its
   redstone output). The model ignores `powered`; the light is a constant 15
   from the block declaration. This is the price of the missing vanilla
   face-attached block; `minecraft:grindstone` was rejected because its
   right-click opens a grindstone menu.
3. **Shapes.** Only the station platform and the panels declare `shapes`: the
   platform's upstream `SHAPE` rotated by the blockstate's y quarter turns,
   and Create's `CASING_3PX` three-pixel plate per facing. The rails,
   headlight and pilots keep the template shape (the pilot's upstream boxes
   extend outside the block, from y=-12 to 14).
4. **Recipes: Create materials mapped.** 26.3 has no Create items, so the
   carried recipes substitute vanilla materials and are documented here:
   `create:andesite_alloy` → `minecraft:andesite`; `c:ingots/brass` and
   `create:brass_sheet` → **`minecraft:gold_ingot`**; `c:nuggets/brass` and
   `create:brass_nugget` → **`minecraft:gold_nugget`** (0.3.0: brass is the
   yellow metal, one-to-one with copper→copper — before, both mapped to copper
   and the four brass crafting recipes were the same grids as the copper ones);
   `create:copper_nugget` → `minecraft:copper_nugget`; `c:ingots/copper` /
   `create:copper_sheet` → `minecraft:copper_ingot`; `create:iron_sheet` →
   `minecraft:iron_ingot`;
   `create:ornate_iron_window` → `minecraft:iron_bars`; `c:glass` →
   `minecraft:glass`; `create:polished_cut_{andesite,deepslate,diorite,
   granite,tuff}` and their stairs → the vanilla `polished_*` block and
   stairs. The nine Create-only polished-cut stones (asurine, calcite,
   crimsite, dripstone, limestone, ochrum, scoria, scorchia, veridium) have
   **no** recipe, because no vanilla item stands in for them.
5. **Recipe files are flat.** 26.3 reads `data/<ns>/recipe/*.json`; upstream's
   nested folders are flattened and the two `door_steps/<metal>_grab_rails`
   recipes take their output's name (`<metal>_door_step`). 40 of upstream's
   52 recipes are carried: the nine Create-only pilots keep none, and the four
   `polished_{andesite,deepslate,diorite,granite}_pilot_from_cut` files are
   dropped because their `create:polished_cut_*` ingredient has no distinct
   26.3 stand-in (they would be byte-for-byte duplicates of the base file —
   dead data, notes said so in 0.3.0). `polished_tuff_pilot` keeps its recipe
   because vanilla has no polished tuff of its own to duplicate.
6. **Loot `random_sequence`.** Upstream writes
   `"random_sequence": "minecraft:blocks/acacia_log"` in almost every table
   (a datagen copy-paste); the port writes
   `bellsandwhistles:blocks/<id>` and uses 26.3's pool-level `condition`.
7. **Tags.** `#minecraft:climbable` gets the six rail blocks and
   `#minecraft:mineable/pickaxe` the 27 stone/metal blocks, exactly as
   upstream's `BlockTagProvider` does. `"replace": false` is dropped: 26.3
   merges tags from every namespace.
8. **Assets.** Blockstates and models are the upstream files; the NeoForge
   `render_type` field is dropped (26.3 decides transparency from the sprite,
   as vanilla's ladder model does) and the 1.21 `models/item/*.json` files
   are referenced from 26.3's `items/*.json` model definitions. Textures and
   the seven lang files are copied byte for byte.
9. **Creative tab.** Horizon has no vanilla-tab insertion, so the mod has one
   tab (`Bells & Whistles`, icon `bellsandwhistles:metal_pilot`) listing the
   same 36 blocks in the same order.

## Runtime

[`src/runtime.rs`](src/runtime.rs) is a test-only catalogue (`Shape`,
`BlockSpec`, `BLOCKS`, and the carried recipes parsed from the shipped JSON)
that the content generator and the notes read from. It has **16 tests**: 10 for
the blocks (36 unique valid ids, every block has an item and a self-drop, only
the headlight emits light 15, the climbable set is the six rails, the pickaxe
set is the 27 stone/metal blocks, the templates' state spaces total 378, the
nine Create-only pilots have no recipe, 27 blocks carry 40 unique recipe files,
and every recipe stem names a known block) and 6 for the recipe family:

- `the_carried_recipe_files_are_exactly_the_catalogue` — the files under
  `data/bellsandwhistles/recipe/` and `BLOCKS` name the same 40 stems;
- `no_two_carried_recipes_fill_the_same_grid` — vanilla's match (every offset,
  both mirror orientations, every cell outside the pattern empty) over every
  pair, so two crafting-table recipes can never shadow each other;
- `no_two_stonecutting_recipes_offer_the_same_result`;
- `every_carried_recipe_uses_a_resolvable_item` (no `create:*`, every id
  namespaced, counts 1-64);
- `brass_recipes_name_gold_and_copper_recipes_name_copper` (the metals are one
  to one);
- `the_two_headlight_files_are_mirror_images` (why that pair may share a grid).

The parser is a ~150-line recursive-descent reader for the recipe JSON subset
inside the test module, so the rules run on the shipped data instead of a
second hand-written table. There is no gameplay hook, so the package has one
empty `impl mod_api::Hooks`.

Skills: superpowers/using-superpowers,brainstorming,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices,rust-port

Skills: superpowers/using-superpowers,writing-plans,verification-before-completion; BeautifulRust/none (no Rust change) — documentation-consistency job (2026-11-19): pin line corrected to `0b14f8a`/`e59da90`, licence label to `GPL-3.0`, no code touched.

## Verification

### Runtime (standalone crate)

| Command | Result |
|---|---|
| `cargo fmt` / `cargo fmt --check` | exit 0 |
| `cargo test --locked --offline` | exit 0, **16 passed; 0 failed** (0.3.0) |
| `cargo clippy --all-targets --locked --offline -- -D warnings` | exit 0, **0 warnings** |

### 0.3.0 package ladder (2026-11-21, pin `0a875da`)

Every log is in `ports/_shared/evidence/bellsandwhistles/` and each one names the sha it ran
against.

| Step | Command | Result |
|---|---|---|
| tests | `cargo test --offline` | **16 passed; 0 failed** — `sdk-test.log` |
| lints | `cargo clippy --all-targets --offline -- -D warnings` | exit 0, 0 warnings — `sdk-clippy.log` |
| format | `cargo fmt --check` | exit 0 — `sdk-fmt.log` |
| build | `rm -f Cargo.lock && cargo horizon-mod build` | `Built …/bellsandwhistles.hmod` — `sdk-0.3.0-build.log` |
| reproducible | second build, `cmp` the delivered file | **byte-identical**, same sha256 — `sdk-0.3.0-sha256.log` |
| registry check | `cargo horizon-mod check bellsandwhistles.hmod` | **EXIT 0**, `bellsandwhistles 0.3.0 (native-mod, format native-1/0a875da…/e59da909…)`, 184,884 B, SHA-256 `f0ed2230…d0ca` — `sdk-check.log` |
| fits, the pin | `cargo horizon-mod fits bellsandwhistles.hmod --build 0a875da` | `0a875da  made for`, EXIT 0 — `sdk-fits-0a875da.log` |
| fits, a different build | `cargo horizon-mod fits bellsandwhistles.hmod --build 0b14f8a` | `0b14f8a  fits`, EXIT 0 — `sdk-fits-0b14f8a.log` |
| static content | `python3 tools/validate_content.py` | `blocks=36 models=86` / `OK: every template state binds, every model/texture resolves, every loot/recipe item exists` (plus the two recipe rules and the vanilla-shadow check) |
| gate | `python3 ports/tools/verify-sdk-package.py bellsandwhistles` | **1/1** |

The second `fits` run first answered `does not fit: 3 items changed` — `Block`, `Recipe` and
`text::Text` — because the tool matches local type names against the SDK's declarations
(the handover's trap 3). The catalogue's types were renamed to `BlockSpec`, `CarriedRecipe` and
`Json::Word` (and `Body` to `Grid`), after which the other build answers `fits`.

### Staged pin (`stage → check → test → build`)

| Step | Command | Result |
|---|---|---|
| stage | `tools/horizon.py stage` | exit 0, `staging_seconds: 367`, `stage_changed: true` at c9d474d |
| check | `tools/horizon.py check` | **exit 143 (SIGTERM)**: the shared `ports/tools/clean-targets.sh` deleted `target/mixins` and `target/horizon-cargo` while the check was compiling, then the transient unit was terminated. Requeued (`target/run-direct.sh`); see the environment note. |
| test | `tools/horizon.py test` | PENDING (queued behind check) |
| build | `tools/horizon.py build` | PENDING (queued) |

The 0.1.0 staged-ladder rows above are history: the retired format's `tools/horizon.py` is
gone, and the 0.3.0 package (a launcher-compiled `.hmod`) is verified by the ladder in the
previous section.

### Content

| Step | Command | Result |
|---|---|---|
| build | `cargo-horizon-mod build` (from `content/`) | exit 0, `target/horizon-mod/bellsandwhistles.hmod` |
| check | `cargo-horizon-mod check content/bellsandwhistles.hmod` | exit 0, `bellsandwhistles 0.4.7-1.21.1 (mod, API 0.2, both)`, **158,394 bytes**, SHA-256 `b36202e9…e6ac0af`, 324 files, unsigned, "no code: content only" |
| static | `tools/validate_content.py` | 36 blocks, 86 models: every template state binds, every model/texture resolves, every loot/recipe item exists |

Delivered `.hmod`: [`content/bellsandwhistles.hmod`](content/bellsandwhistles.hmod),
**158,394 bytes**, SHA-256
`b36202e93b59ca552c0d2add1c19d9bbc363f1db0bb598660499fe041e6ac0af`,
324 entries (323 asset/data files + `horizon-mod.toml`), unsigned, "no code:
content only".

### In-game e2e (`tools/e2e.sh`, offscreen renderer, The End)

The runs below use the **same pin's** fast binaries from
`ports/dyenamics/target/horizon-cargo/fast` (`CTL=`/`GAME=`), because the
shared cleanup killed this port's own staged build; the content is loaded with
`--dev-mod content/`, exactly as the final run does. The campaign already uses
this cross-port binary path for content ports (e.g. `supplementaries`' e2e
with `CTL=…/dyenamics/…`).

| Run | Result |
|---|---|
| default | **PASS** (`target/e2e-probe.log`): 378/378 states accepted, 36/36 blocks place and read back their default state, 36/36 items give, the tab lists 36, placement reads ladder north / lever wall+north / end rods up / trapdoors bottom / pumpkins horizontal, the six climbable rails and 27 pickaxe blocks are tagged (cross controls absent), the headlight emits 15 and a casing 0, eight blocks drop themselves, six recipes craft and four controls stay empty, unknown ids are refused |
| counterfactual (`COUNTERFACTUAL=1`) | **PASS** (`target/e2e-cf-probe.log`): 107/107 vanilla template states accepted, 6/6 templates place and read back, the six templates drop only themselves, five vanilla recipe grids craft nothing, unknown mod ids refused |
| negative (`COUNTERFACTUAL=1 NEGATIVE=1`) | **exit 1, as required**: the false claim "a vanilla ladder drops a Bells & Whistles item" fails (`NEGATIVE: the false claim failed as required (minecraft:ladder dropped no mod item)`) |

The probe log's final line still says "378 states bind" from the run before
the wording change; the check itself prints "378 states accepted by the
registry" and "36/36 blocks place and read back their default state".

### Environment note (staged ladder)

The host rebooted at 02:18 and the campaign-wide
`ports/tools/clean-targets.sh` ran while the first `check` was compiling: it
deletes every port's `target/mixins` (and with `--all` every
`target/horizon-cargo`), so the staged source and artifacts vanished and the
transient unit received SIGTERM (`check exit 143`). The ladder was requeued as
[`target/run-direct.sh`](target/run-direct.sh) under the campaign lock. The
runtime, content, `.hmod` and e2e evidence above do not depend on that build:
the e2e loads this port's `content/` with `--dev-mod` and uses the same pin's
fast binaries.

`ports/tools/clean-targets.sh --dry-run` was run at the end (69 G free before;
it would remove every port's `target/mixins` and incremental caches). The real
clean was left to the orchestrator: it is campaign-wide and 20 jobs were
building in parallel, so running it here would have deleted their staged
sources mid-build. This port's own `target/` is 7.8 MB; the delivered
`content/` and `.hmod` are outside it.

## Gaps and deviations

1. **Create is not ported.** The wrench behaviour, Create's panel placement
   helper and copycat face-hiding, and the train-door forms
   (`folding_metro_door`, `sliding_metro_door`) are deferred. The two door
   forms are not registered by `ModBlocks` at 0.4.7 anyway.
2. **The headlight uses `minecraft:lever`.** Its `powered` state and
   right-click toggle are a template artefact; the light is constant 15.
3. **Custom shapes** for the rails, headlight and pilots are not declared.
4. **Nine pilots have no recipe** (Create's polished-cut stones).
5. **Recipe materials are substituted** (see the map above); the recipes are
   not upstream's exact ingredients, because Create is absent. Brass is gold,
   copper is copper, andesite is andesite (the alloy has no stand-in).
6. ~~**Stonecutting recipes are carried but not crafted in the e2e.**~~
   **Closed in 0.3.0**: `tools/recipe_check.py` drives all 10 stonecutting
   recipes through a real stonecutter — the offers from `ctl menu`, the cell
   clicked with `click-gui`, the selected result's id and count asserted, the
   input consumed — and the same grids on the control game offer no mod recipe.
   The harness fact that cost four runs: **a station must be opened by
   right-clicking the block (`ctl interact`) with the player beside it and
   looking at it**. `ctl use` sets the station but leaves the screen in
   `playing`, and then every slot click silently misses (the carried stack is
   still carried, `click-slot 600` deposits nowhere; probes in
   `evidence/bellsandwhistles/`).
7. **No block entity, entity, menu, renderer, config or network code** — the
   slice is content only. That is the whole mod at this version: there is no
   gameplay logic to port.
8. **The creative tab's position** differs from upstream (which inserts into
   vanilla tabs); Horizon content mods cannot.
9. **Map colour** is the template's (upstream copied mossy cobblestone/stone
   map colours); it was not visually checked headless.
10. **`uses.json` over-approximates the recipe code** (0.3.0). The package's
    `uses.json` lists `hook:ingredient`, `hook:items`, `method:Hooks::ingredient`,
    `method:Hooks::items`, `handle:Item::new` and `handle:Tag::id` because the
    tool matches the *words* `ingredient`/`items` in the recipe tests. The real
    subscriptions are still three: `capability:registries`, `macro:horizon_mod`,
    `trait:Hooks`. No behaviour is claimed from the names (the same finding as
    0.2.0's catalogue `Block`).
11. **`Cargo.toml`'s version is 0.3.6 as well**, bumped with the manifest at
    every slice since 0.3.0. The identity is `horizon-mod.toml`'s version either way.
12. **The andesite door step is two andesite, not three.** Three andesite in a
    row is exactly vanilla `andesite_slab`'s grid, so which recipe the crafting
    table offered was the recipe manager's order (the mod's won in this build,
    but that is not guaranteed). Two andesite is the nearest grid vanilla does
    not claim; the output stays 8. `validate_content.py` now fails any carried
    grid that a vanilla 26.3 crafting recipe also fills.

## Files

```
horizon-mod.toml                             the only manifest: id, version 0.3.6, api 0.2,
                                             side both, registries, [native] SDK pins (0a875da)
Cargo.toml                                   one crate (version 0.3.6), horizon-mod-api from
                                             .horizon/sdk/
bellsandwhistles.hmod                        delivered 328-entry SDK package (native + content)
assets/bellsandwhistles/                     36 blockstates, 45 block models,
                                             36 item models, 36 item definitions,
                                             44 textures, 7 lang files
data/bellsandwhistles/horizon/               36 block declarations, 1 tab
data/bellsandwhistles/loot_table/            36 self-drop tables
data/bellsandwhistles/recipe/                40 recipes (30 crafting, 10 stonecutting)
data/minecraft/tags/block/                   climbable, mineable/pickaxe
src/lib.rs                                   the one impl mod_api::Hooks (three command hooks)
src/runtime.rs                               pure catalogue + published_speed/status/measure
                                             mappings, 23 tests (10 blocks, 6 recipe rules, 7
                                             cross-mod/face-order rules), the recipe JSON reader
src/support.rs                               command glue: the speed and status block-entity data
                                             reads through the SDK host API
LICENSE, LICENSE-NOTICE.md                   GPL-3.0, inside the package
README.md                                    inside the package
.gitignore                                   /target, /.horizon, /Cargo.lock
FINDINGS.md, notes.md                        the record
tools/gen_content.py                         reproduces assets/ and data/
tools/state_check.py                         the 378-state + default-placement check
tools/recipe_check.py                        crafts every carried recipe (table + stonecutter),
                                             asserts output/count/consumption; --mode absent is
                                             the control-game differential
tools/validate_content.py                    the static content/model/recipe check
tools/e2e.sh                                 default/counterfactual/SELFTEST/RECIPES_ONLY plus
                                             CROSSMOD/STATUS and their control/selftest legs
tools/build-game.sh                          builds the two-mod game (this port + create)
VALIDATION.md                                the 0.3.0/0.3.1/0.3.2 ladder evidence in one place
```

Retired with the `.hnmod` format and kept as evidence in
`ports/_shared/evidence/bellsandwhistles/retired-hnmod-0.1.0/`: `mixins/`,
`compatibility.json`, `rust-toolchain.toml`, `content/` (the 0.1.0 content package), `tools/horizon.py`.
`Cargo.lock` was deleted (never packed).

## Skills used

- Superpowers: `test-driven-development` (the catalogue tests were written
  first; the first run failed on `station_platform_stonecutter`, then went
  green), `systematic-debugging` (the shape-rotation index bug and the
  unnamespaced recipe ids were found by the static validator), and
  `verification-before-completion` (every claim below is a command output).
- Beautiful Rust:
  `ports/_shared/skills/BeautifulRust/skills/rust-best-practices/SKILL.md`;
  `cargo fmt`, `cargo clippy --all-targets --locked --offline -- -D warnings`
  and `cargo test --locked --offline` clean, no `allow`/`expect` needed.

## Migration to the SDK format (0.2.0, 2026-11-18)

Horizon's mod-API merge (#16941, launcher ≥ 0.2.70, PR #17992) retired `.hnmod`. This port had no
registry submission before the purge, so **0.2.0 is its first publication** — there is no closed
PR to supersede. One flat `bellsandwhistles.hmod` now carries the content *and* the code. Pins: SDK
nightly **`0b14f8acfd97fa2c750e42795249dcc981178ca4`** (2026-11-18, `package_format` 6,
`content_api` "0.2"), horizon-mixins **`e59da9094f0c2fdda6c627fe9eff22dec6a906f0`**, mod API
`0.2`. The SDK is cached in-tree at `ports/_shared/sdk/0b14f8a/`, copied into `.horizon/sdk/`
(gitignored, 21 MB) so the whole ladder stayed offline, and never packed.

**Done in this order.** The retired paths were moved to
`ports/_shared/evidence/bellsandwhistles/retired-hnmod-0.1.0/` **before** the first
`cargo horizon-mod build` (the tool refuses a project root holding retired package paths); then
`src/runtime.rs` was copied with `cp` and proved with `cmp` + `sha256sum`; `cargo test` ran on the
new crate **before any glue existed** (10/10); only then was the `impl Hooks` added (10/10 again).
There is no behaviour glue in this port, so no `todo!()` red run exists — see trap 3.

### Where the retired tree is, and the file map

| 0.1.0 path | 0.2.0 | Evidence |
|---|---|---|
| `mixins/bellsandwhistles/runtime.rs` | `src/runtime.rs`, **copied**, `cmp` + sha256 identical (`81f9989180c606736325087ef89ad5c7a42ce59a766cf3608f4f31fc34242199`), and identical inside the package | `retired-hnmod-0.1.0/mixins/bellsandwhistles/runtime.rs` |
| `mixins/bellsandwhistles/horizon-mixin.toml` (1 `[[module]]`, 0 `[[injection]]`) | no plan: `src/lib.rs` declares `pub mod runtime;` and the one `#[mod_api::horizon_mod] impl Hooks` (empty — nothing to hook) | `retired-hnmod-0.1.0/mixins/bellsandwhistles/` |
| `content/assets/` (204 files) | `assets/` — the same tree, moved with `mv`; byte-identical to the source and inside the package | `retired-hnmod-0.1.0/content-package-0.1.0/` (the unpacked 0.1.0 package) |
| `content/data/` (119 files) | `data/` — same | same |
| `content/horizon-mod.toml` (content-only, `api = "0.2"`, version `0.4.7-1.21.1`) | merged into the root `horizon-mod.toml`: `id`/`name`/`description`/`authors`/`api`/`side`/`capabilities` kept, `version` → **0.2.0**, plus `[native]` | `retired-hnmod-0.1.0/content/horizon-mod.toml` |
| `content/bellsandwhistles.hmod` (158,394 B content-only package) and `content/target/horizon-mod/…` | not needed: content is inside the one package | `retired-hnmod-0.1.0/content/` |
| `compatibility.json`, `rust-toolchain.toml` | `[native]` in `horizon-mod.toml` (`game = "26.3"`, both 40-hex commits); the pinned commit decides the toolchain | `retired-hnmod-0.1.0/` |
| `tools/horizon.py` (stage/check/test/build/ctl ladder) | deleted: staging, `.hnmod` packaging and the game build belong to the retired format | `retired-hnmod-0.1.0/tools-horizon.py` |
| `Cargo.lock` | deleted, never packed: it changes the artifact (trap 5) | not kept |

**Kept and updated:** `tools/e2e.sh` (now requires a launcher-built game, with an optional
`CONTROL_GAME` differential and `SELFTEST=1`), `tools/gen_content.py`, `tools/state_check.py`,
`tools/craft_check.py`, `tools/validate_content.py`, `notes.md`, `FINDINGS.md`, `LICENSE`,
`LICENSE-NOTICE.md` (new), `README.md` (new — it is packed inside the `.hmod`).

### Content diff (the "unchanged" evidence)

The content was **moved**, not copied: `git`-less tree, so the proof is two diffs.

- **New package vs the port root:** 323 files under `assets/` + `data/`; size list and sha256 list
  identical (`evidence/bellsandwhistles/sdk-entries.log`; the unpacked package was diffed file by
  file). The package's content *is* the source tree.
- **Retired 0.1.0 package vs the new root:** 322 of 323 files byte-identical. The one difference is
  `assets/bellsandwhistles/lang/ru_ru.json` — 7,841 B in the 0.1.0 package, 7,775 B in the tree
  (five corrected Russian lines: the three door steps, the ornate iron trapdoor and the station
  platform). The package was built at **01:51** and that file was edited at **03:52**, so the
  delivered 0.1.0 `.hmod` was already stale against its own source. The 0.2.0 package carries the
  **newer** file; the stale one was not restored (trap 2).

### Helper → hook table (every `[[module]]` and `[[injection]]` mapped)

| 0.1.0 | 0.2.0 | Mapping notes |
|---|---|---|
| `[[module]] runtime` (`crate::game::bellsandwhistles`) | `src/runtime.rs` as an ordinary module (`pub mod runtime;`) | `Template`, `Block`, `BLOCKS` and the 10 tests unchanged; `runtime.rs` is `#[cfg(test)]`-only, so the non-test crate is empty |
| *(no `[[injection]]`)* | `impl Hooks for Mod {}` — **empty by design** | the slice has no gameplay hook; the 36 blocks are registered from `data/<id>/horizon/block/*.json`, which needs no code |
| the `content` half as a separate `.hmod` loaded with `--dev-mod content` | the flat package's own `assets/` + `data/` | the retired format's content half and its load step are gone |
| `game.native_*` calls | none | there were none to map: the module was test-only |

### The ladder (measured 2026-11-18)

Every compile ran in a `ports/tools/build-slot.sh` lease with `BUILD_LOCAL=1` (trap 6),
`CARGO_INCREMENTAL=0`, no `--target-dir`, and the `cd` inside the wrapped command.

| Step | Command | Result | Evidence |
|---|---|---|---|
| runtime only, no glue | `cargo test --offline` | **10 passed**, 0 failed | `sdk-test-runtime-only.log` |
| tests with the `impl Hooks` | `cargo test --offline` | **10 passed**, 0 failed (0 doc-tests) | `sdk-test.log` |
| lints | `cargo clippy --all-targets --offline -- -D warnings` | exit 0, **0 warnings** | `sdk-clippy.log` |
| format | `cargo fmt --check` (**not** `--all`) | exit 0, empty diff | `sdk-fmt.log` |
| package | `rm -f Cargo.lock && cargo horizon-mod build` | `SDK 0b14f8a (build 0b14f8acfd97fa2c750e42795249dcc981178ca4) in ./.horizon/sdk` / `Built ./target/horizon-mod/bellsandwhistles.hmod` | `sdk-build.log` |
| registry check | `cargo horizon-mod check bellsandwhistles.hmod` | **EXIT 0**, verbatim below | `sdk-check.log` |
| fits | `cargo horizon-mod fits bellsandwhistles.hmod --build nightly` | `0b14f8a  made for`, **EXIT 0** | `sdk-fits.log` |
| second build | `rm -f Cargo.lock && cargo horizon-mod build` | identical bytes (`cmp`), same sha256 | `sdk-build-second.log`, `sdk-sha256.log` |
| runtime untouched | `unzip -p bellsandwhistles.hmod src/runtime.rs \| sha256sum` | `81f99891…2199` = the retired file | `sdk-sha256.log` |
| static content | `python3 tools/validate_content.py` | `blocks=36 models=86` / `OK: every template state binds, every model/texture resolves, every loot/recipe item exists` | this run |
| clean-target re-run | `cargo test --offline` after `rm -rf target` | **10 passed**, 0 failed, from scratch (1m 28s) | `sdk-test-final-clean-target.log` |

```
$ cargo horizon-mod check bellsandwhistles.hmod
bellsandwhistles 0.2.0 (native-mod, format native-1/0b14f8acfd97fa2c750e42795249dcc981178ca4/e59da9094f0c2fdda6c627fe9eff22dec6a906f0, for 26.3)
  180757 bytes, SHA-256 eb007e38766bbce05ded7c5fad8a3531f1f2d229a01030d17bd125a174e3a32c, unsigned
  native source: unsandboxed; not executed by the registry check. Compile and test against the exact pinned Horizon and Mixins revisions before review.

$ cargo horizon-mod fits bellsandwhistles.hmod --build nightly
Bells & Whistles:
0b14f8a  made for
```

### Package

`bellsandwhistles.hmod` — **180,757 B**, SHA-256
`eb007e38766bbce05ded7c5fad8a3531f1f2d229a01030d17bd125a174e3a32c`, **331 entries**:
`horizon-mod.toml`, `Cargo.toml`, `LICENSE` (35,149 B, the GPL v3 text), `LICENSE-NOTICE.md`,
`README.md`, `src/lib.rs`, `src/runtime.rs`, `uses.json`, **204** `assets/` files and **119**
`data/` files. Built **twice with identical bytes** (reproducible). No `Cargo.lock`. The licence
travels **inside** the package, as GPL-3.0 requires.

`uses.json` (from the package, `sdk-uses-from-package.json`) has **21 entries**, `made_for`
`0b14f8a`, and **no hook entry at all**. The real subscriptions are three —
`capability:registries`, `macro:horizon_mod`, `trait:Hooks`. The other 18 (`15 type`, `2 part`,
`1 handle`) are the tool's name-based over-approximation: the catalogue's `Block` struct is read as
the SDK's `Block` declaration (`fields_hash`, `built_at: src/runtime.rs:71`), and `part:block` /
`part:item` come from the words in the catalogue's comments. No behaviour is claimed from them.

### Traps **new** to this port (the reference recipes' traps were already known)

1. **A content-carrying native package splits the old tree.** `cargo horizon-mod build` packs
   `assets/` and `data/` at the project root and refuses `content/` as an unexpected package path.
   Move `content/assets` → `assets`, `content/data` → `data`, merge `content/horizon-mod.toml`
   into the root manifest, and only then move the rest of `content/` to evidence.
2. **A delivered 0.1.0 package can be staler than its own source tree.** `lang/ru_ru.json` was
   edited after the 0.1.0 `.hmod` was built, so the diff is 322/323, not 323/323. The new package
   must carry the *source tree's* file; do not "restore" the stale zip's copy to make a diff say
   zero.
3. **There is no glue to be red.** `src/runtime.rs` is entirely `#[cfg(test)] mod tests`, so the
   non-test crate is empty and the campaign's "glue first red on `todo!()`" step has nothing to
   fail: the pre-glue run and the post-glue run are the same 10 tests. Recorded as a fact rather
   than simulated with a `todo!()` that no caller would ever reach.
4. **The catalogue's type names collide with the SDK's declarations in `uses.json`.** `Block`,
   `Block.id`, `Block.template`, `part:block` and `part:item` all appear because the tool matches
   names in the source, not because the port calls them. Read `uses.json` as an over-approximation
   (the same finding `chisel`/`enderstorage` recorded) and report only `capability`,
   `macro` and the trait.
5. **`tools/gen_content.py` would have overwritten the root manifest** with its old content-only
   one (no `[native]`, version `0.4.7-1.21.1`). Its manifest write is removed and `--out` now
   defaults to the port root; `validate_content.py`'s `ROOT` likewise moved from `content/` to the
   root. Both are the port's own tools, so this is a real trap for a later regeneration.
6. **`BUILD_LOCAL=1` on every step.** The SDK is a 21 MB tree inside the port (`.horizon/sdk/`) and
   the slot runner's automatic forward would sync the whole port to the far box; the local lease is
   the supported path for an SDK package (same finding as `chisel`). The SDK was copied from
   `ports/framedblocks/.horizon/sdk` (same pin, gitignored), so no step needed the network.

### Gaps after the migration

Everything in *Gaps and deviations* above still stands (Create not ported, the headlight's lever
template, custom shapes, nine recipe-less pilots, substituted recipe materials, stonecutting not
crafted in the scenario, the creative tab's position, map colour). Added by this format:

10. **No in-game run of the 0.2.0 package** — **closed in 0.2.1** (2026-11-19): the launcher
    (`0.2.78`) is installed, `ports/tools/launcher-game.sh build bellsandwhistles --rebuild`
    compiled the package into a game at `0b14f8a`, and the default, counterfactual and control
    legs are recorded in `evidence/bellsandwhistles-e2e/` (see the 0.2.1 section). The paragraph
    below is the state on 2026-11-18. The scenario needed a game the launcher built with this
    package (`horizon-launcher native-build ports/bellsandwhistles --instance <i>
    --trust-native-code`), and `horizon-launcher` was not installed then: there was no game build at
    `0b14f8a` and no shared `horizon-ctl` for that pin (`ports/_shared/bin/` has `1d63e0a5` and
    `41f822b6` only). The compile-and-test gate (`cargo test` 10/10, clippy, fmt, `check`, `fits`,
    a reproducible package, the static content validator) was green; the behaviour evidence was the
    0.1.0 run, whose content is the same 323 files and whose code was test-only then too.
11. **The live creative-tab listing is not asserted any more.** The 0.1.0 run read
    `.horizon-cache/mod-content/creative-inventory.json`, which only the `--dev-mod` content path
    writes; a launcher-built package produces no such file and `horizon-ctl` has no creative-tab
    reader. `tools/e2e.sh` asserts the package's tab entry list (36) and 36 successful `give`s
    instead — weaker than the 0.1.0 check, and recorded as a gap rather than quietly dropped.
12. **No diagnostics.** The SDK exports no logger and a native mod may not add a crate; this port
    never logged anything, so nothing was lost.
13. **`side` is `both`** because the blocks are content both halves need; a client-only package
    would not receive them.

### Changelog (0.2.0)

> **0.2.0 — first publication, as an SDK `.hmod`.** This is the first registry version of Bells &
> Whistles: there is no earlier submission to supersede. Horizon's mod-API merge (launcher ≥
> 0.2.70) retired `.hnmod`, so the port ships as one flat package (mod API `0.2`) built against SDK
> `0b14f8a` / mixins `e59da90` for 26.3. It carries the mod's 36 decorative station, metro and
> train blocks and everything that makes them work — block items, self-drop loot, 44 recipes, the
> climbable and mineable/pickaxe tags and one creative tab — in the same package as `src/lib.rs`
> (the one `impl mod_api::Hooks`, empty because this slice has no gameplay hook) and
> `src/runtime.rs` (the pure catalogue, byte-identical to the retired bundle, 10 tests). The
> blocks copy vanilla templates because the original's Create classes are absent: the headlight is
> a lever with a constant light 15, and the nine Create-only polished-cut pilots are
> creative-only. GPL-3.0, with `LICENSE` and `LICENSE-NOTICE.md` inside the package.

## 0.2.1 — the licence label inside the package (2026-11-19)

**The defect.** The delivered 0.2.0 package declared **GPL-3.0-or-later** in two files that
travel *inside* the `.hmod`: `Cargo.toml:13` and the `horizon-mod.toml` header comment. The
registry entry, the pinned jar and this port's own `README.md` / `LICENSE-NOTICE.md` all say
**GPL-3.0**, so the package contradicted its own listing.

**The evidence** (read from the pinned jar, not guessed): `META-INF/neoforge.mods.toml`
declares `license="GPL-3.0"`; the jar's `LICENSE` is the GPL v3 text with **no
project-specific "or any later version" grant** (that wording appears only in the text's
generic application example); `gradle.properties` says `mod_license = GPL-3.0`. The source
map's `GPL-3.0-or-later` is the claim the artefact corrects. `iceandfire` is different — its
upstream `LICENSE` header does grant "or any later version", so its `-or-later` label is
right and was not touched.

**Changed in 0.2.1.**

- `Cargo.toml:13` → `license = "GPL-3.0"`.
- `horizon-mod.toml` header → `# Licence: GPL-3.0 … no project-specific "or later" version`;
  `version` → **0.2.1**.
- `src/runtime.rs:4` header → `GPL-3.0` — the only change to that file.
- `tools/gen_content.py` docstring → `GPL-3.0`.
- `horizon-mod.toml`'s migration note no longer claims `src/runtime.rs` is byte-identical to the
  retired bundle: it is "unchanged except its header licence line (0.2.1)".
- `FINDINGS.md` marks the source-map claim as the one the jar corrects.
- `README.md`, `LICENSE-NOTICE.md`, `notes.md`: already corrected by the doc-consistency job;
  checked, nothing contradicts.
- **No behaviour change.** The 204 `assets/` + 119 `data/` files are byte-identical.
- `Cargo.toml`'s package `version` stays `0.2.0`: the job bumped `horizon-mod.toml` only, and
  Cargo's name/version are not the mod's identity (the manifest says so; `imfast` ships the same
  split). The registry and `check` read the `horizon-mod.toml` version.

**Verification (fresh runs 2026-11-19; every log in `evidence/bellsandwhistles/`).**

| Step | Command | Result | Log |
|---|---|---|---|
| tests | `cargo test --offline` | **10 passed; 0 failed** | `sdk-0.2.1-test.log` |
| lints | `cargo clippy --all-targets --offline -- -D warnings` | exit 0, 0 warnings | `sdk-0.2.1-clippy.log` |
| format | `cargo fmt --check` | exit 0 | `sdk-0.2.1-fmt.log` |
| build | `rm -f Cargo.lock && cargo horizon-mod build` | exit 0 | `sdk-0.2.1-build.log` |
| reproducible | second build, `cmp` the delivered file | identical, same sha256 | `sdk-0.2.1-sha256.log` |
| registry check | `cargo horizon-mod check bellsandwhistles.hmod` | **EXIT 0** | `sdk-0.2.1-check.log` |
| fits | `cargo horizon-mod fits bellsandwhistles.hmod --build 0b14f8a` | `0b14f8a  made for`, exit 0 | `sdk-0.2.1-fits.log` |
| label inside | `unzip -p … Cargo.toml \| grep '^license'` | `license = "GPL-3.0"` | `sdk-0.2.1-licence-inside-package.log` |
| label inside | `unzip -p … horizon-mod.toml \| grep -i gpl` | `# Licence: GPL-3.0, …` | same |

**Package:** `bellsandwhistles.hmod`, **181,037 B**, SHA-256
`b0b240ef02790d9da2d5ebafe1e07b0ceecde0aafb45bad84c1d50b885cdb986`, 331 entries (the
0.2.0 package was 180,757 B / `eb007e38…`). `check` prints
`bellsandwhistles 0.2.1 (native-mod, …)`. Grepping the unpacked package for
`GPL-3.0-or-later` finds **nothing**.

**In game** (`launcher-game.sh build bellsandwhistles --rebuild`, then `run bellsandwhistles`;
logs in `evidence/bellsandwhistles-e2e/`, `check-e2e-logs.py bellsandwhistles-e2e --strict`
= 3/3 ok):

| Leg | Result |
|---|---|
| default | `PASS: 378 states accepted, … unknown ids are refused` + `EXIT:0` |
| counterfactual (`COUNTERFACTUAL=1`) | `PASS: counterfactual differential` + `EXIT:0` |
| control (same Nightly, no package) | `FAIL: state check failed` (`unknown block name` for `bellsandwhistles:andesite_bogie_steps`) + `EXIT:1` |

Skills: superpowers/using-superpowers,verification-before-completion; BeautifulRust/rust-best-practices — licence-label job (2026-11-19): `GPL-3.0` in `Cargo.toml`/`horizon-mod.toml`/`src/runtime.rs`, 0.2.1 rebuild, full ladder and the three in-game legs.

## 0.3.0 — the recipe family (2026-11-21)

### The slice, and the gap it closes

The port's own gap list said:

> **Stonecutting recipes are carried but not crafted in the e2e.** The crafting path is proved for
> six recipes; the stonecutter menu path is not exercised.

and the campaign's parity ruling (2026-11-20) makes the recipe family the sharpest case: *a carried
recipe that is never crafted is dead data*. 0.3.0 takes the whole family — **all 40 carried recipes**
— through a real game: 30 at a crafting table and 10 at a stonecutter, each asserting its declared
output id and count, that the grid (or the stonecutter's input) emptied, and that nothing else on
the mod's side appeared. The control game runs the same grids with the package absent and must
craft nothing and offer no `bellsandwhistles:` recipe.

### The defects the family exposed (each proved before it was fixed)

**1. The four brass crafting recipes were the same grids as their copper counterparts.**
Upstream's brass recipes name `c:ingots/brass` / `c:nuggets/brass` and its copper ones
`c:ingots/copper` / `c:nuggets/copper` (jar: `data/bellsandwhistles/recipe/{bogie_steps,door_steps,
grab_rails,pilots}/*.json`), but `tools/gen_content.py` mapped **both** to
`minecraft:copper_ingot` / `minecraft:copper_nugget`. Two recipes that fill one grid cannot both be
crafted: the recipe manager offers one.

The unit red (`cargo test --offline`, log `red-0.3.0-test.log`):

```
---- runtime::tests::no_two_carried_recipes_fill_the_same_grid stdout ----
thread 'runtime::tests::no_two_carried_recipes_fill_the_same_grid' panicked at src/runtime.rs:1093:17:
brass_bogie_steps and copper_bogie_steps fill the same crafting grid (6 bellsandwhistles:brass_bogie_steps vs 6 bellsandwhistles:copper_bogie_steps), so one can never be crafted
```

and the game said the same thing through the old package
(`e2e-0.3.0-red-recipes.log`, the delivered 0.2.1 recipe data with the 0.3.0 harness):

```
FAIL copper_bogie_steps: crafted 6 bellsandwhistles:brass_bogie_steps, expected 6 bellsandwhistles:copper_bogie_steps
FAIL copper_door_step: crafted 8 bellsandwhistles:brass_door_step, expected 8 bellsandwhistles:copper_door_step
FAIL copper_grab_rails: crafted 8 bellsandwhistles:brass_grab_rails, expected 8 bellsandwhistles:copper_grab_rails
FAIL copper_pilot: crafted 1 bellsandwhistles:brass_pilot, expected 1 bellsandwhistles:copper_pilot
FAIL: 4 recipe(s) failed: ['copper_bogie_steps', 'copper_door_step', 'copper_grab_rails', 'copper_pilot']
```

**Fix:** brass maps to **gold** (`c:ingots/brass` + `create:brass_sheet` → `minecraft:gold_ingot`,
`c:nuggets/brass` + `create:brass_nugget` → `minecraft:gold_nugget`), copper stays copper — one to
one, so each of the eight metal items has its own recipe. `ITEM_MAP`/`TAG_MAP` and the seven
affected recipe files carry it; the unit test `brass_recipes_name_gold_and_copper_recipes_name_copper`
pins the rule.

**2. Four `polished_*_pilot_from_cut.json` files were duplicates of their base file.** Upstream
distinguishes `polished_andesite` from Create's `create:polished_cut_andesite`; the port mapped both
to `minecraft:polished_andesite`, so `polished_andesite_pilot` and `polished_andesite_pilot_from_cut`
became the same recipe file twice (and the same for deepslate, diorite and granite). The 0.2.1 run
"crafted" both copies into the same item — dead data. **Fix:** the four are dropped (44 → 40
recipe files); the recipe is still carried and crafted, and the 0.3.0 log shows one line per
surviving file.

**3. The andesite door step filled vanilla's `andesite_slab` grid.** `tools/validate_content.py`
grew the same collision rules plus a **vanilla-shadow** check against the prepared 26.3 recipe
files, and its first run said:

```
ERROR: recipe andesite_door_step fills the grid of vanilla andesite_slab (minecraft:andesite_slab), so the craft is ambiguous
```

Three andesite in a row is vanilla's slab recipe; which one the table offered was the recipe
manager's order (in the red run the mod's won, which is luck, not a contract). **Fix:** the andesite
door step takes **two** andesite (`["##"]`), the nearest grid vanilla does not claim; the output
stays 8. `RECIPE_PATCHES` in `gen_content.py` records it so a regeneration reproduces the file,
and the new validator rule fails any future grid that a vanilla recipe also fills.

**4. The two headlight files are one grid.** `headlight` and `headlight_2` are mirror images and
26.3's shaped match tries both orientations, so one grid crafts the headlight — the pair is exempt
from the collision rule (same output, same count) and
`the_two_headlight_files_are_mirror_images` pins why.

### The harness fact: a station is opened by `interact`, not `use`

`ctl use X Y Z` sets the station but leaves the screen in `playing`; every station-slot click then
silently misses — the carried stack stays carried, `click-slot 600` deposits nowhere, and an
inventory click lands one table over (`click-slot 9` put the item in slot 16). A real right-click
does it: stand beside the block, `look-at-block`, `interact`. Then the input lands in slot 600, the
offers appear in `ctl menu`'s `info.recipes`, `click-gui` on a recipe cell sets `info.selected` and
`info.result`, and `click-slot 650` takes the product. Probes:
`evidence/bellsandwhistles/probe-station-use-vs-interact.log` and `probe-station-interact.log`.
Four in-game runs were spent on `use` before this was found; `tools/recipe_check.py` records it in
the docstring so the next station leg starts there.

### Red → green (in game)

| Leg | Log | Result |
|---|---|---|
| red (0.2.1 recipe data, 0.3.0 harness) | `e2e-0.3.0-red-recipes.log` | `FAIL: 4 recipe(s) failed …` + `EXIT:1` |
| default (0.3.0 package) | `e2e-0.3.0-default.log` | 73 `PASS` lines (40 recipes + 33 others), `PASS: 378 states accepted, … every carried recipe crafts and consumes its ingredients, unknown ids are refused` + `EXIT:0` |
| control-game differential (inside the default log) | same | 40 `PASS … without the package …` lines, then the modded leg |
| control (same Nightly, no package) | `e2e-0.3.0-control.log` | `FAIL: state check failed` (`unknown block name` for `bellsandwhistles:andesite_bogie_steps`) + `EXIT:1` |
| SELFTEST | `e2e-0.3.0-selftest.log` | `FAIL: SELFTEST: the false claim failed as required (minecraft:ladder dropped no mod item)` + `EXIT:1` |

`python3 ports/tools/check-e2e-logs.py bellsandwhistles-e2e --strict` → **7/7 ok**.

Sample stonecutter transcripts (the differential is the second cell's result):

```
PASS andesite_bogie_steps_stonecutting: bellsandwhistles:andesite_bogie_steps x4 from one minecraft:andesite
     (cell 1 was bellsandwhistles:andesite_door_step x6), the input was consumed
PASS brass_bogie_steps_stonecutting: bellsandwhistles:brass_bogie_steps x3 from one minecraft:gold_ingot
     (cell 1 was bellsandwhistles:brass_door_step x6), the input was consumed
PASS station_platform_stonecutter: bellsandwhistles:station_platform x2 from one minecraft:smooth_stone
     (cell 0 was minecraft:smooth_stone_slab x2), the input was consumed
```

### Coverage (family by family, from the jar)

| Family | State | Evidence |
|---|---|---|
| 36 blocks, their block items, default/placement states | tested | `state_check.py` in `e2e-0.3.0-default.log`: 378 states accepted, 36 place and read back |
| self-drop loot tables (36) | tested (8 broken with the right tool) | `drops:` lines; the full set is the loot data |
| `#minecraft:climbable` and `#minecraft:mineable/pickaxe` | tested (positive + cross controls) | `TAG_CLIMB` … / `TAG_BAD_*` absent |
| headlight light 15 | tested | `ctl light` = `f` vs casing `0` |
| creative tab | carried; the live listing is not readable on a launcher build (0.2.0 gap 11) | 36 gives + the package's tab JSON |
| **30 crafting-table recipes** | **tested** | one `PASS <stem>: N <id>, the grid emptied …` line each: output, count, consumption, no foreign mod item |
| **10 stonecutting recipes** | **tested** | one `PASS <stem>: <id> xN from one …` line each: offer list, selected cell, result, input consumed, differential cell |
| recipes' materials (Create absent) | substituted, documented | the map above; brass→gold, copper→copper |
| nine Create-only pilots' recipes | not ported (no 26.3 stand-in) | `notes.md` gap 4 |
| Create's wrench, panel helper, copycat, train doors | not ported | gap 1 (Create is not a dependency of any registered block) |
| custom shapes for rails/headlight/pilots | not ported | gap 3 |
| block entity, entity, menu, renderer, config, network | not ported | gap 7 — the jar at 0.4.7 ships none |

### Changelog (0.3.0)

> **0.3.0 — the carried recipes, complete and unambiguous.** An update of the 0.2.1 package, built
> at the campaign pin `0a875da` (mixins `e59da90`). Every one of the mod's 40 carried recipes is now
> crafted in game and asserted — 30 at a crafting table, 10 at a stonecutter — with its output id
> and count and its ingredients' consumption, and the same grids prove absent on a game without the
> package. Three recipe defects are fixed on the way: the brass recipes were the same grids as the
> copper ones (both metals mapped to copper; brass is gold now), four `_from_cut` pilot files were
> duplicates of their base file (dropped), and the andesite door step filled vanilla's
> `andesite_slab` grid (two andesite now). Same 36 blocks, items, loot, tags and tab; no hook, no
> block entity, no menu.

Skills: superpowers/using-superpowers,brainstorming,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices — 0.3.0 recipe-family job (2026-11-21): the recipe JSON reader, the six recipe rules (red → green), the brass→gold and duplicate-recipe fixes, `recipe_check.py` (table + stonecutter + absent mode), the repin to `0a875da`, the package ladder and the four game legs.

## 0.3.1 — closing Create's cross-mod gate from the dependent side (2026-11-24)

### The slice, the gap line and the first gate

> **Gap line** (`ports/create/notes.md:194-201` and its `## Next slice` at `:253-274`): the active
> cross-mod demonstration gate — the accepted proof needs a *second* port's parsed readout of a
> driven Create block entity's published values, not Create's own `CREATE_NETWORK published …`.

**First gate (open, not `blocked`):** the brief required the jar inventory and a pin grep for a
neighbour block-entity data read. Create's published fields are `Speed` (f32 bits),
`Capacity`, `Stress` and `NetworkStatus` in each kinetics node's saved NBT
(`ports/_shared/external/create-horizon-architecture.md:184-197`). The SDK at `0a875da` supplies
the read as `BlockEntitiesHost::block_entity(level, pos) -> Option<BlockEntityRef>`
(`crates/horizon-mod-vocab/src/host/block_entities.rs:10-11`) and
`BlockEntityRef::data(&Backend) -> Option<Compound>` (same file `:55-58`; generated
`wire_guest_generated.rs:787`), i.e. the SDK-0.2 equivalent of the retired
`native_with_mod_block_entity` (API 18). Evidence log:
`ports/_shared/evidence/bellsandwhistles/gate-0.3.1.md` (the plan, with the citations).
The gate is therefore **closed by this slice** from the dependent side; `ports/create/**` was not
edited, and no Create Rust symbol is named.

**Why it fits the tier:** this port is class `content`, tier `deep`; a read of world state is
within that tier and adds no new Create mechanic. The package is already `kind = "native-mod"`
since 0.2.0, so adding code changes no registry kind.

### Red → green (unit)

The test was written before any glue. RED (`red-0.3.1-test.log`, exit 101):

```
error[E0425]: cannot find function `published_speed` in module `super`
    --> src/runtime.rs:1212:27
     |
1212 |         assert_eq!(super::published_speed(Some(16.0_f32.to_bits())), 16);
```

GREEN: `published_speed` (pure f32-bits → whole RPM, absent = 0) in `src/runtime.rs` and the
command glue in `src/support.rs` (`host.block_entity(level, pos)` → `entity.data(&*host)` →
`Tag::Float` → `published_speed`). `src/lib.rs` registers
`/bellsandwhistles speed <pos:block_pos>` through `register_commands` / `run_mod_command`.

### Green ladder

| Step | Result | Log |
|---|---|---|
| `cargo test --offline` (after the final build) | **17 passed / 0 failed** | `sdk-test.log` |
| `cargo clippy --all-targets --offline -- -D warnings` | 0 warnings | `sdk-clippy.log` |
| `cargo fmt --check` | exit 0 | `sdk-fmt.log` |
| two `rm -f Cargo.lock && cargo horizon-mod build` | byte-identical (`cmp`), SHA-256 `48c0dedf…17417` | `sdk-0.3.1-build.log`, `sdk-0.3.1-build-second.log`, `sdk-0.3.1-sha256.log` |
| `cargo horizon-mod check bellsandwhistles.hmod` | `bellsandwhistles 0.3.1 (native-mod, format native-1/0a875da…/e59da90…)`, **190,972 B**, sha `48c0dedf…17417` | `sdk-check.log` |
| `fits --build 0a875da91…` | `0a875da  made for`, exit 0 | `sdk-fits-0a875da.log` |
| `fits --build 0b14f8acfd…` | `0b14f8a  fits`, exit 0 | `sdk-fits-0b14f8a.log` |
| static content | `blocks=36 models=86`, every state/model/loot/recipe resolves | run output |
| package gate | **1/1** (`package matches the tree`, 328 entries, no `Cargo.lock`) | — |
| e2e log gate | **14/14 ok**, `missing-exit=0 bad-exit=0` | — |

Both `fits` runs used `HORIZON_SDK_BASE=ports/_shared/sdk` (the in-tree signed mirror with
`sdk-<40hex>` links) and the full 40-hex shas, because the release API 404s.

### In-game transcript (two-mod game: create 0.1.2 + bellsandwhistles 0.3.1)

`tools/build-game.sh build` staged both port trees and printed `Compiling bellsandwhistles (1 of 2)`
/ `Compiling create (2 of 2)`; the separate single-mod build printed `Compiling bellsandwhistles
(1 of 1)` (`build-0.3.1.log`). The export's `horizon-native-mods/bellsandwhistles/src` is
byte-identical to this port's `src/`, and its manifest says `version = "0.3.1"`.

```
create publish reply: … CREATE_NETWORK x=301 y=101 z=0 speed=16 stress=0 capacity=16384 status=Running / CREATE_NETWORK published x=301 y=101 z=0 speed=16 …
driven reply: BELLS_CROSSMOD x=301 y=101 z=0 speed=16
PASS: this port's readout parsed the driven neighbour's published speed=16
create unpowered publish reply: … CREATE_NETWORK published x=305 y=101 z=0 speed=0 stress=0 capacity=0 status=Idle
unpowered reply: BELLS_CROSSMOD x=305 y=101 z=0 speed=0
PASS: an unpowered neighbour reads speed=0 (the driven value was not vacuous)
non-BE reply: … / BELLS_CROSSMOD refused: no block entity at that position
PASS: a non-block-entity neighbour is refused
PASS: crossmod gate closed … + EXIT:0
```

Create publishes the solved value into the shaft's saved NBT through **its own** `/create network`
readout (mechanism 2 — world state). Our command only reads that saved data; the first run without
that publish step read `speed=0` and was fixed by driving the publish, not by changing the assertion.

| Leg | Log | Result |
|---|---|---|
| default 0.3.1 (with absent-game differential) | `e2e-0.3.1-default.log` | `PASS: 378 states … every carried recipe …` + `EXIT:0` |
| counterfactual | `e2e-0.3.1-counterfactual.log` | `PASS: counterfactual differential` + `EXIT:0` |
| control (no package) | `e2e-0.3.1-control.log` | `FAIL: state check failed` + `EXIT:1` |
| selftest (`SELFTEST=1`) | `e2e-0.3.1-selftest.log` | `FAIL: SELFTEST: the false claim failed as required` + `EXIT:1` |
| **crossmod** (`CROSSMOD=1`) | `e2e-0.3.1-crossmod.log` | `PASS: crossmod gate closed …` + `EXIT:0` |
| crossmod control (no package) | `e2e-0.3.1-crossmod-control.log` | `Unknown or incomplete command` + `EXIT:1` |
| crossmod selftest (`SELFTEST=create-crossmod`) | `e2e-0.3.1-crossmod-selftest.log` | `FAIL: driven readout: expected … speed=0, got … speed=16` + `EXIT:1` |

### Coverage (new family)

| Family | State | Evidence |
|---|---|---|
| **neighbour block-entity data read (Create cross-mod gate)** | **tested** | `BELLS_CROSSMOD x=301 y=101 z=0 speed=16` in `e2e-0.3.1-crossmod.log`; unpowered `speed=0` differential; non-BE refusal; unit `neighbour_published_speed_maps_f32_bits_to_rpm` |
| existing 36 blocks, items, loot, tags, 40 recipes | unchanged, all legs re-run green | `e2e-0.3.1-*.log` |

### Changelog (0.3.1)

> **0.3.1 — the dependent half of the Create cross-mod gate.** Adds one player command,
> `/bellsandwhistles speed <pos>`, and the pure `published_speed` mapping. The command reads a
> neighbouring block entity's saved compound through the SDK's `block_entity` /
> `BlockEntityRef::data` pair — the SDK-0.2 equivalent of `native_with_mod_block_entity` — and
> reports the neighbour's published `Speed`. A driven `create:shaft[axis=x]` reads `speed=16`, an
> unpowered one `speed=0`, and a neighbour with no block entity is refused. No Create Rust symbol
> is linked and `ports/create/**` was not touched. All 36 blocks, items, loot, tags and 40 recipes
> are unchanged and every prior e2e leg was re-run green. GPL-3.0, licence inside the package.

Skills: superpowers/using-superpowers,brainstorming,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices — 0.3.1 cross-mod gate job (2026-11-24): the SDK gate grep, red→green `published_speed`, the speed command glue, the two-mod game harness, the fail-capable in-game readout and all ladder/gate evidence.

## 0.3.2 — the status / stress / capacity readout (2026-11-25)

### The slice, the gap line and why it fits

> **Gap line** (this port's previous `## Next slice`): "the second published field the same
> mechanism exposes — `NetworkStatus` (and its `Stress`/`Capacity` companions) — read by **this**
> port from the same driven shaft". `ports/create/notes.md:259-262` records the neighbour BE
> publish as `tested (in-port)`, the cross-mod gate now closed by 0.3.1 from the dependent side;
> the secondary gap `per-tick re-solve in block_entity_tick — blocked(no-level-in-tick-event)` is
> SDK-bound and is not scheduled ahead of this.

**Field shape as read** (not guessed): `ports/_shared/external/create-horizon-architecture.md:184-191`
and `ports/create/src/support.rs:23-36,136-148` — every solved kinetics node's saved compound holds
`NetworkStatus` as a Java string (`Running`, `Overstressed`, `Idle`) and `Capacity`, `Stress` and
`Speed` as raw IEEE-754 f32 bits under `Tag::Float`. The SDK read is unchanged from 0.3.1:
`BlockEntitiesHost::block_entity(level, pos)` → `BlockEntityRef::data(&host)`. No Create Rust
symbol is named and `ports/create/**` was not edited.

**Why it fits the tier:** class `content`, tier `deep`; this is a second read of the same
world-state fields, adding no Create mechanic and no solver. The package has been
`kind = "native-mod"` since 0.2.0, so no registry kind changes.

### Red → green (unit)

The mapping test was written before any mapping or glue. RED (`red-0.3.2-test.log`, exit 101):

```
error[E0425]: cannot find function `published_status` in module `super`
    --> src/runtime.rs:1234:27
     |
1234 |         assert_eq!(super::published_status(Some("Running")), "Running");
     |                           ^^^^^^^^^^^^^^^^
error[E0425]: cannot find function `published_measure` in module `super`
    --> src/runtime.rs:1239:27
     |
1239 |         assert_eq!(super::published_measure(Some(8.0_f32.to_bits())), 8);
     |                                                 ^^^^^^^^^^^^^^^^^ not found in `super`
error: could not compile `horizon-bellsandwhistles` (lib test) due to 9 previous errors
```

GREEN (`green-0.3.2-mapping-test.log`, 18 passed — the mapping test plus 0.3.1's 17):
`published_status` (Create's three states pass through; absent/unknown → `Idle`) and
`published_measure` (f32 bits → whole number, shared with `published_speed`) in `src/runtime.rs`.
**Only after green** did `src/support.rs` gain the second command and the three-tag extraction.

### Green ladder (pin `0a875da`)

Every Rust step ran in a `build-slot.sh` lease, forwarded to `AdLf-PC` (no `BUILD_LOCAL=1`),
`CARGO_INCREMENTAL=0`, no `--target-dir`. `sdk-test.log` and `sdk-clippy.log` were regenerated
after the final build — the remote `pull_port` overwrites same-named evidence logs with its older
copies, so both were restored from a safe local copy after the last forwarded step.

| Step | Result | Log |
|---|---|---|
| `cargo test --offline` (after final build) | **18 passed / 0 failed** | `sdk-test.log` |
| `cargo clippy --all-targets --offline -- -D warnings` | 0 warnings, `Checking horizon-bellsandwhistles v0.3.2` | `sdk-clippy.log` |
| `cargo fmt --check` | exit 0 | `sdk-fmt.log` |
| `rm -f Cargo.lock && cargo horizon-mod build` ×2 | `cmp`-identical, **192,060 B**, SHA-256 `62d509d1…de697d` | `sdk-0.3.2-build.log`, `sdk-0.3.2-build-second.log`, `sdk-0.3.2-sha256.log` |
| `cargo horizon-mod check bellsandwhistles.hmod` | `bellsandwhistles 0.3.2 (native-mod, format native-1/0a875da…/e59da909…, for 26.3)`, exit 0 | `sdk-check.log` |
| `fits --build 0a875da91dbb0fdcb7ba8c42c11341aa229af51a` | `0a875da  made for`, exit 0 | `sdk-fits-0a875da.log` |
| `fits --build 0b14f8acfd97fa2c750e42795249dcc981178ca4` | `0b14f8a  fits`, exit 0 | `sdk-fits-0b14f8a.log` |
| static content | `blocks=36 models=86`, every state/model/loot/recipe resolves | run output |
| package gate | **1/1** — `package matches the tree`, 328 entries, R9 clean, no lock | — |
| e2e log gate | **24/24 ok**, `missing-exit=0 bad-exit=0` | — |

Both `fits` calls used `HORIZON_SDK_BASE=ports/_shared/sdk` with the full 40-hex shas (the
release API 404s). The launcher's single-mod rebuild printed
`Compiling bellsandwhistles (1 of 1)` (`build-0.3.2.log`); the two-mod build exported a game whose
manifest says `version = "0.3.2"` and whose three `src/*.rs` are byte-identical to this port
(`build-game-0.3.2.log`). `E2E_TMP` stayed at `$E2E_ROOT/scratch`, never under `/tmp`.

### In-game transcript (two-mod game: bellsandwhistles 0.3.2 + create 0.1.2)

A press was added to 0.3.1's motor → shaft rig so Create publishes `Stress = 8`:

```
driven-rig: motor=create:creative_motor shaft=create:shaft press=create:mechanical_press neighbour=bellsandwhistles:metro_casing
create publish reply: … CREATE_NETWORK x=301 y=101 z=0 speed=16 stress=8 capacity=16384 status=Running / CREATE_NETWORK published x=301 y=101 z=0 speed=16 stress=8 capacity=16384 status=Running
driven status reply: BELLS_CROSSMOD_STATUS x=301 y=101 z=0 status=Running stress=8 capacity=16384
PASS: this port's status readout parsed the driven neighbour's status=Running stress=8
PASS: the same readout parsed capacity=16384
create unpowered publish reply: … CREATE_NETWORK published x=305 y=101 z=0 speed=0 stress=0 capacity=0 status=Idle
unpowered status reply: BELLS_CROSSMOD_STATUS x=305 y=101 z=0 status=Idle stress=0 capacity=0
PASS: an unpowered neighbour reads status=Idle stress=0 capacity=0 (the driven value was not vacuous)
non-BE status reply: … / BELLS_CROSSMOD_STATUS refused: no block entity at that position
PASS: a non-block-entity neighbour is refused
PASS: crossmod status gate closed … + EXIT:0
```

| Leg | Log | Result |
|---|---|---|
| status default (`CROSSMOD_STATUS=1`) | `e2e-0.3.2-status.log` | `PASS … status=Running stress=8 capacity=16384` + `EXIT:0` |
| status control (`CONTROL_STATUS=1`, unmodded nightly) | `e2e-0.3.2-status-control.log` | `FAIL: status control … Unknown or incomplete command` + `EXIT:1` |
| status selftest (`SELFTEST=create-status`) | `e2e-0.3.2-status-selftest.log` | `FAIL: driven status readout: expected … status=Idle stress=0, got … status=Running stress=8 capacity=16384` + `EXIT:1` |
| the 14 prior legs, re-run on the 0.3.2 game | `e2e-0.3.2-{default,counterfactual,control,selftest,crossmod,crossmod-control,crossmod-selftest}.log` | all green; default `PASS` + `EXIT:0`, the three fail-capable legs `FAIL` + `EXIT:1` |

The harness needed two switch fixes found by running it: `CONTROL_STATUS=1` and
`CONTROL_CROSSMOD=1` must also enable their scenario, otherwise the ordinary control leg runs
and the run ends `EXIT:0`. Both are recorded in `tools/e2e.sh` next to the `SELFTEST` mappings.

### Coverage (new family)

| Family | State | Evidence |
|---|---|---|
| neighbour BE `NetworkStatus` / `Stress` / `Capacity` read | **tested** | `BELLS_CROSSMOD_STATUS x=301 y=101 z=0 status=Running stress=8 capacity=16384` in `e2e-0.3.2-status.log`; unpowered `Idle/0/0` differential; non-BE refusal; units `neighbour_published_status_stress_capacity_map_the_saved_fields` |
| existing 36 blocks, items, loot, tags, 40 recipes, speed gate | unchanged, all legs re-run green | `e2e-0.3.2-*.log` |

### Changelog (0.3.2)

> **0.3.2 — the status / stress / capacity half of the Create cross-mod gate.** Adds
> `/bellsandwhistles status <pos>` and the pure `published_status` / `published_measure` mappings.
> Like 0.3.1's speed command, it reads a neighbouring Create block entity's saved compound through
> the SDK block-entity data API and reports the fields Create publishes; a driven motor → shaft →
> press network reads `Running` / `8` / `16384`, an unpowered shaft `Idle` / `0` / `0`, and a
> non-BE position is refused. No Create Rust symbol is linked and `ports/create/**` was not
> touched. All 36 blocks, items, loot, tags and 40 recipes are unchanged and every prior e2e leg
> was re-run green. GPL-3.0, licence inside the package.

Skills: superpowers/using-superpowers,brainstorming,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices,rust-port — 0.3.2 status/stress/capacity job (2026-11-25): the field-shape read, red→green mappings, the second command's glue, the two-mod status leg (default/control/selftest), the six re-run legs and all ladder/gate evidence.

## 0.3.3 — the consumer-side headlight readout (2026-11-25)

### The slice, the gap line and the first gate

> **Gap line** (0.3.2's own `## Next slice`): "make the readout genuinely consumer-side — bind
> it to a Bells & Whistles block … the next slice makes a placed `bellsandwhistles:headlight` the
> queried object and scans its adjacent block entities for the Create source." Gap 7
> (`no block entity, entity, menu, renderer, config or network code`) still holds: the port adds
> no BE of its own.

**First gate — open, not `blocked`.** Evidence: `gate-0.3.3.md`. The pin exposes
`LevelRef::block(host, pos) -> Option<BlockKey>` (`mod_api_generated_host.rs:1742`, API 381),
`KeysHost::block_key(id)` (`:22`) and `Host::block_entity(level, pos)` /
`BlockEntityRef::data(host)` (`host/block_entities.rs:10-11,55-58`) — so a placed block can be
identified at its own position and its face neighbours resolved. The pin has no dedicated block
neighbour iterator; the six face offsets are computed in this port's pure
`HEADLIGHT_NEIGHBOURS` and each is resolved with those position lookups.

**Why it fits the tier:** class `content`, tier `deep`. This is a read of world state from one
of this port's own placed blocks; it adds no Create mechanic, no solver, no block entity and no
Rust link to another port. `ports/create/**` was not edited and no Create Rust symbol is named.

### Red → green (unit)

The selection test was written before any lookup or glue. RED (`red-0.3.3-test.log`, exit 101):

```
error[E0425]: cannot find value `HEADLIGHT_NEIGHBOURS` in module `super`
    --> src/runtime.rs:1274:32
error[E0425]: cannot find function `headlight_reading` in module `super`
    --> src/runtime.rs:1295:29
error[E0422]: cannot find struct, variant or union type `NeighbourPublication` in module `super`
    --> src/runtime.rs:1296:20
error[E0422]: cannot find struct, variant or union type `HeadlightReading` in module `super`
    --> src/runtime.rs:1309:20
error: could not compile `horizon-bellsandwhistles` (lib test) due to 8 previous errors
```

GREEN (`green-0.3.3-mapping-test.log`, **20 passed** — the two new tests plus 0.3.2's 18):
`HEADLIGHT_NEIGHBOURS` is exactly the six faces; `headlight_reading` picks the first neighbour
publishing a recognised `NetworkStatus` or a non-zero `Stress`, maps it through the 0.3.1/0.3.2
functions, and reports `source = none`, `Idle / 0` when no face neighbour publishes. **Only after
green** did `src/support.rs` gain the third command, the headlight block lookup and the six-face
scan.

### Green ladder (pin `0a875da`)

Every Rust step ran in a `build-slot.sh` lease, forwarded to `AdLf-PC` (no `BUILD_LOCAL=1`),
`CARGO_INCREMENTAL=0`, no `--target-dir`. `sdk-test.log` was regenerated from the final green
run **after** the builds, because the remote `pull_port` overwrites same-named evidence logs.
README (which is packed) was edited before the final build; `notes.md`/`VALIDATION.md` are not
packed.

| Step | Result | Log |
|---|---|---|
| `cargo test --offline` (after the final build) | **20 passed / 0 failed** | `sdk-test.log` |
| `cargo clippy --all-targets --offline -- -D warnings` | 0 warnings, `Checking horizon-bellsandwhistles v0.3.3` | `sdk-0.3.3-clippy.log` |
| `cargo fmt --check` | exit 0 | `sdk-0.3.3-fmt.log` |
| `rm -f Cargo.lock && cargo horizon-mod build` ×2 | `cmp`-identical, **194,359 B**, SHA-256 `7bf30806…f63fa3` | `sdk-0.3.3-build.log`, `sdk-0.3.3-build-second.log`, `sdk-0.3.3-sha256.log` |
| `cargo horizon-mod check bellsandwhistles.hmod` | `bellsandwhistles 0.3.3 (native-mod, format native-1/0a875da…/e59da909…, for 26.3)`, exit 0 | `sdk-0.3.3-check.log` |
| `fits --build 0a875da91dbb0fdcb7ba8c42c11341aa229af51a` | `0a875da  made for`, exit 0 | `sdk-0.3.3-fits-0a875da.log` |
| `fits --build 0b14f8acfd97fa2c750e42795249dcc981178ca4` | `0b14f8a  fits`, exit 0 | `sdk-0.3.3-fits-0b14f8a.log` |
| static content (launcher's prepared 26.3 root as `HORIZON_RES`) | `blocks=36 models=86`, OK | run output |
| package gate | **1/1** — `package matches the tree`, 328 entries, R9 clean, no lock | — |
| e2e log gate | **37/37 ok**, `missing-exit=0 bad-exit=0` | — |

Both `fits` calls used `HORIZON_SDK_BASE=ports/_shared/sdk` with full 40-hex shas (the release API
404s on short ids). No local `Block`/`Item` type variants were introduced, so the `0b14f8a`
comparison stays green. The launcher's single-mod build printed
`Compiling bellsandwhistles (1 of 1)` (`build-0.3.3.log`); the two-mod build exported a game whose
manifest says `version = "0.3.3"` and whose three `src/*.rs` are byte-identical to this port
(`build-game-0.3.3.log`). Stale bellsandwhistles `native-*` tags were removed before both
builds; `E2E_TMP` stayed under `~/.cache/horizon-e2e`, never `/tmp`.

### In-game transcript (two-mod game: bellsandwhistles 0.3.3 + create 0.1.2)

```
driven-rig: motor=create:creative_motor shaft=create:shaft press=create:mechanical_press headlight=bellsandwhistles:headlight
create publish reply: … CREATE_NETWORK published x=301 y=101 z=0 speed=16 stress=8 capacity=16384 status=Running
driven headlight reply: BELLS_HEADLIGHT_STATUS x=301 y=102 z=0 source=301,101,0 status=Running stress=8
PASS: this port's headlight parsed its face neighbour's status=Running stress=8
plain-stone headlight reply: … BELLS_HEADLIGHT_STATUS x=306 y=102 z=0 source=none status=Idle stress=0
PASS: a headlight above plain stone reads source=none status=Idle stress=0 (the driven value was not vacuous)
no-headlight reply: BELLS_HEADLIGHT_STATUS refused: no bellsandwhistles:headlight at 307 102 0
PASS: a position without this port's headlight is refused
PASS: consumer-side headlight gate closed … + EXIT:0
```

| Leg | Log | Result |
|---|---|---|
| headlight-status default (`HEADLIGHT_STATUS=1`) | `e2e-0.3.3-headlight-status.log` | `PASS … source=301,101,0 status=Running stress=8` + `EXIT:0` |
| headlight-status control (`CONTROL_HEADLIGHT_STATUS=1`, unmodded nightly) | `e2e-0.3.3-headlight-status-control.log` | `FAIL … Unknown or incomplete command` + `EXIT:1` |
| headlight-status selftest (`SELFTEST=headlight-status`) | `e2e-0.3.3-headlight-status-selftest.log` | `FAIL: driven headlight readout: expected … status=Idle stress=0, got … status=Running stress=8` + `EXIT:1` |
| the 10 prior leg kinds, re-run on the 0.3.3 game | `e2e-0.3.3-{default,counterfactual,control,selftest,crossmod,crossmod-control,crossmod-selftest,status,status-control,status-selftest}.log` | default/counterfactual/crossmod/status `PASS` + `EXIT:0`; the six fail-capable legs `FAIL` + `EXIT:1` |

### Coverage (new family)

| Family | State | Evidence |
|---|---|---|
| a placed `bellsandwhistles:headlight` as the queried object | **tested** | block lookup at `301 102 0` reads back `bellsandwhistles:headlight`; a position without it is refused (`e2e-0.3.3-headlight-status.log`) |
| six-face neighbour scan → Create source | **tested** | `BELLS_HEADLIGHT_STATUS x=301 y=102 z=0 source=301,101,0 status=Running stress=8`; plain-stone `source=none status=Idle stress=0` differential; unit `headlight_reads_the_publishing_face_neighbour_not_the_plain_one` + `headlight_scans_the_six_faces_of_its_own_position` |
| existing 36 blocks, items, loot, tags, 40 recipes, three commands | unchanged, all legs re-run green | `e2e-0.3.3-*.log` |

### Changelog (0.3.3)

> **0.3.3 — the consumer-side half of the Create cross-mod gate.** Adds
> `/bellsandwhistles headlight-status <pos>`, the pure `HEADLIGHT_NEIGHBOURS` /
> `headlight_reading` selection and the `NeighbourPublication` / `HeadlightReading` values. The
> queried object is one of this port's own placed headlights; the command confirms the block at
> that position and walks its six face neighbours for Create's published `NetworkStatus` / `Stress`
> through the SDK block-entity data API. A driven motor → shaft → press network reads
> `source=301,101,0 status=Running stress=8`, plain stone reads `source=none status=Idle stress=0`,
> and a position without our headlight is refused. No Create Rust symbol is linked, no block
> entity is added, and `ports/create/**` was not touched. All 36 blocks, items, loot, tags and 40
> recipes are unchanged and every prior e2e leg was re-run green. GPL-3.0, licence inside the
> package.

Skills: superpowers/using-superpowers,brainstorming,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices — 0.3.3 consumer-side headlight job (2026-11-25): the SDK gate grep, red→green `headlight_reading`, the third command's glue, the two-mod headlight leg (default/control/selftest), the ten re-run legs and all ladder/gate evidence.

## 0.3.4 — two publishing headlight neighbours (2026-11-25)

### The slice, the gap line and why it fits

> **Gap line** (0.3.3's own `## Next slice`): "prove the headlight selection rule's remaining
> branch — a headlight with **two** publishing face neighbours. 0.3.3 proved 'one driven neighbour
> vs none'; the pure rule also says which of two it reports (down first), and that choice is not
> yet proven in game." Gap 7 (`no block entity, entity, menu, renderer, config or network code`)
> still holds: a second-source precedence check stays a read. The alternative, a per-tick re-solve
> in `block_entity_tick`, remains `blocked(no-level-in-tick-event)` and is SDK-bound.

**Why it fits the tier:** class `content`, tier `deep`. It reads world state from one of this
port's own placed blocks and adds no Create mechanic, no solver, no block entity and no Rust link
to another port. `ports/create/**` was not edited and no Create Rust symbol is named.

**What changed in the rule:** 0.3.3's pure `headlight_reading(neighbours)` picked the *first*
publishing neighbour in the order supplied, so the down-first choice was an artefact of the game
glue's loop order rather than a property of the rule. 0.3.4 replaces it with
`headlight_reading_at(origin, neighbours)`, which ranks publishing neighbours by their index in
`HEADLIGHT_NEIGHBOURS` (down, west, east, north, south, up). The winner is now independent of scan
order; `support.rs` passes the headlight's own position so the in-game selection uses it.

### Red → green (unit)

The two-neighbour test was written before the face-ranked lookup. RED (`red-0.3.4-test.log`,
exit 101):

```
error[E0425]: cannot find function `headlight_reading_at` in module `super`
    --> src/runtime.rs:1416:24
     |
  80 | pub(crate) fn headlight_reading(neighbours: &[NeighbourPublication]) -> HeadlightReading {
     | ---------------------------------------------------------------------------------------- similarly named function `headlight_reading` defined here
...
1416 |                 super::headlight_reading_at([301, 102, 0], &neighbours),
     |                        ^^^^^^^^^^^^^^^^^^^^
     |
help: a function with a similar name exists
     |
1416 +                 super::headlight_reading([301, 102, 0], &neighbours),
     |
error: could not compile `horizon-bellsandwhistles` (lib test) due to 1 previous error
```

GREEN (`green-0.3.4-mapping-test.log`, **21 passed** — the new test plus 0.3.3's 20):
`headlight_reading_at` ranks publishing neighbours by face index, so `down` is reported whether
the neighbours arrive east-first or down-first. **Only after green** did `src/support.rs` switch
from `headlight_reading(&neighbours)` to `headlight_reading_at(pos, &neighbours)`.

### Green ladder (pin `0a875da`)

Every Rust step ran in a `build-slot.sh` lease, forwarded to `AdLf-PC` (no `BUILD_LOCAL=1`),
`CARGO_INCREMENTAL=0`, no `--target-dir`. `sdk-test.log` and `sdk-0.3.4-clippy.log` were captured
to a path outside the synced tree and restored after the last forwarded step — the remote
`pull_port` otherwise overwrites same-named evidence logs with its older copies (trap confirmed
again this slice). Neither `README.md` nor any packed source changed after the final build.

| Step | Result | Log |
|---|---|---|
| `cargo test --offline` (after final build) | **21 passed / 0 failed** | `sdk-test.log` |
| `cargo clippy --all-targets --offline -- -D warnings` | 0 warnings, `Checking horizon-bellsandwhistles v0.3.4` | `sdk-0.3.4-clippy.log` |
| `cargo fmt --check` | exit 0 | `sdk-0.3.4-fmt.log` |
| `rm -f Cargo.lock && cargo horizon-mod build` ×2 | `cmp`-identical, **195,637 B**, SHA-256 `f290ba3f…0292c` | `sdk-0.3.4-build.log`, `sdk-0.3.4-build-second.log`, `sdk-0.3.4-sha256.log` |
| `cargo horizon-mod check bellsandwhistles.hmod` | `bellsandwhistles 0.3.4 (native-mod, format native-1/0a875da…/e59da909…, for 26.3)`, exit 0 | `sdk-0.3.4-check.log` |
| `fits --build 0a875da91dbb0fdcb7ba8c42c11341aa229af51a` | `0a875da  made for`, exit 0 | `sdk-0.3.4-fits-0a875da.log` |
| `fits --build 0b14f8acfd97fa2c750e42795249dcc981178ca4` | `0b14f8a  fits`, exit 0 | `sdk-0.3.4-fits-0b14f8a.log` |
| static content (launcher's prepared 26.3 root as `HORIZON_RES`) | `blocks=36 models=86`, OK | run output |
| package gate | **1/1** — `package matches the tree`, 328 entries, R9 clean, no lock | — |
| e2e log gate | **40/40 ok**, `missing-exit=0 bad-exit=0` | — |

Both `fits` calls used the full 40-hex shas (the release API 404s on short ids). No stale
bellsandwhistles `native-*` tags existed before the launcher builds, so nothing was removed;
`E2E_TMP` stayed under `~/.cache/horizon-e2e`, never `/tmp`. The single-mod build printed
`Compiling bellsandwhistles (1 of 1)` (`build-0.3.4.log`); the two-mod build exported a game whose
manifest says `version = "0.3.4"` and whose three `src/*.rs` are byte-identical to this port
(`build-game-0.3.4.log`).

### In-game transcript (two-mod game: bellsandwhistles 0.3.4 + create 0.1.2)

```
two-shaft rig: down=create:shaft east=create:shaft headlight=bellsandwhistles:headlight
down publish reply: … CREATE_NETWORK published x=301 y=101 z=0 speed=16 stress=8 capacity=16384 status=Running
Create published status=Running stress=8 into the DOWN shaft's saved NBT
east publish reply: CREATE_NETWORK x=302 y=102 z=0 speed=16 stress=0 capacity=16384 status=Running / CREATE_NETWORK published x=302 y=102 z=0 speed=16 stress=0 capacity=16384 status=Running
Create published into the EAST shaft too (two publishing face neighbours)
two-neighbour headlight reply: BELLS_HEADLIGHT_STATUS x=301 y=102 z=0 source=301,101,0 status=Running stress=8
PASS: with two publishing face neighbours the headlight reports the down shaft (source=301,101,0 status=Running stress=8)
plain-stone headlight reply: … BELLS_HEADLIGHT_STATUS x=306 y=102 z=0 source=none status=Idle stress=0
PASS: a headlight above plain stone reads source=none status=Idle stress=0 (the driven value was not vacuous)
PASS: two-neighbour headlight gate closed — down wins over east (source=301,101,0 status=Running stress=8) with a plain-stone Idle/0 differential
EXIT:0
```

Both neighbours were genuine publishers: the east shaft's published values (`Running / stress=0`)
were printed and asserted before the readout, so the down-first choice was not vacuous.

| Leg | Log | Result |
|---|---|---|
| headlight-source default (`HEADLIGHT_SOURCE=1`) | `e2e-0.3.4-headlight-source.log` | `PASS … source=301,101,0 status=Running stress=8` + `EXIT:0` |
| headlight-source control (`CONTROL_HEADLIGHT_SOURCE=1`, unmodded nightly) | `e2e-0.3.4-headlight-source-control.log` | `FAIL … Unknown or incomplete command` + `EXIT:1` |
| headlight-source selftest (`SELFTEST=headlight-source`) | `e2e-0.3.4-headlight-source-selftest.log` | `FAIL: two-neighbour headlight readout: expected … source=302,102,0 …, got … source=301,101,0 …` + `EXIT:1` |
| the 37 prior leg kinds | `e2e-0.2.1-*.log` … `e2e-0.3.3-*.log` | all still green; `check-e2e-logs.py bellsandwhistles-e2e --strict` → `logs=40 ok=40 missing-exit=0 bad-exit=0` |

### Coverage (new family)

| Family | State | Evidence |
|---|---|---|
| two publishing face neighbours → down-first selection | **tested** | `BELLS_HEADLIGHT_STATUS x=301 y=102 z=0 source=301,101,0 status=Running stress=8` in `e2e-0.3.4-headlight-source.log`; east neighbour's own `CREATE_NETWORK published x=302 y=102 z=0 … Running` asserted first; plain-stone `source=none status=Idle stress=0` differential; `SELFTEST=headlight-source` inverts the source; unit `headlight_prefers_down_over_east_when_both_publish` |
| existing 36 blocks, items, loot, tags, 40 recipes, three commands | unchanged, all prior legs green | the 37 prior `e2e-*.log` files; package gate `package matches the tree` |

### Changelog (0.3.4)

> **0.3.4 — two publishing headlight neighbours.** The selection rule is now a face-ranked pure
> function, `headlight_reading_at(origin, neighbours)`, so down-first precedence no longer depends
> on the order the game glue scans neighbours. In game, two driven Create shafts publish into the
> face neighbours of one of this port's placed headlights — below (`Running / stress=8`) and east
> (`Running / stress=0`) — and the readout reports the down shaft
> `source=301,101,0 status=Running stress=8`; plain stone reads `source=none status=Idle stress=0`
> and `SELFTEST=headlight-source` inverts the source and fails. No Create Rust symbol is linked, no
> block entity is added, and `ports/create/**` was not touched. All 36 blocks, items, loot, tags and
> 40 recipes are unchanged and all 37 prior e2e logs remain green. GPL-3.0, licence inside the
> package.

Skills: superpowers/using-superpowers,brainstorming,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices — 0.3.4 two-neighbour job (2026-11-25): the red→green face-ranked selection, the switched command glue, the two-shaft game leg (default/control/selftest), the 37 re-audited prior logs and all ladder/gate evidence.

## 0.3.5 — west-vs-east face-order precedence (2026-11-25)

### The slice, the gap line and why it fits

> **Gap line** (0.3.4's own `## Next slice`): "prove the rest of the face-order precedence, not
> just that down is first — a headlight with two publishing neighbours **west** (`300 102 0`) and
> **east** (`302 102 0`) at its own y, and no publishing neighbour below. 0.3.3 proved one vs none
> and 0.3.4 proved down-vs-east; the pure `HEADLIGHT_NEIGHBOURS` order also ranks west (1) before
> east (2), and that pair is unproven."

**Why it fits the tier:** class `content`, tier `deep`. This is one more read of world state from
one of this port's own placed headlights; it adds no Create mechanic, no solver, no block entity and
no Rust link to another port. `ports/create/**` was not edited and no Create Rust symbol is named.
The package has been `kind = "native-mod"` since 0.2.0, so no registry kind changes.

### Red → green (unit, then in game)

The unit test `headlight_prefers_west_over_east_when_both_publish` was written **before** any change
and run first (`unit-first-0.3.5.log`, exit 0, 22 passed). It passed immediately: 0.3.4's
`headlight_reading_at` already ranks by `HEADLIGHT_NEIGHBOURS` face index, where west is 1 and east
is 2, so the pure rule needed no change. That is recorded as a fact rather than simulated with a
deleted function. The **fail-capable red** for this slice is therefore the in-game leg, run before
the west-drive glue existed (`NO_WEST_PUBLISH=1`: no west shaft, east driven), verbatim from
`e2e-0.3.5-red-face-order.log`:

```
face-order rig: below=minecraft:stone west=minecraft:air east=create:shaft headlight=bellsandwhistles:headlight
Create published status=Running stress=8 into the EAST shaft's saved NBT
west publish reply: CREATE_NETWORK x=300 y=102 z=0 speed=0 stress=0 capacity=0 status=Idle / CREATE_NETWORK published x=300 y=102 z=0 speed=0 stress=0 capacity=0 status=Idle
face-order headlight reply: BELLS_HEADLIGHT_STATUS x=301 y=102 z=0 source=302,102,0 status=Running stress=8
FAIL: face-order headlight readout: expected 'BELLS_HEADLIGHT_STATUS x=301 y=102 z=0 source=300,102,0 status=Running stress=8', got 'BELLS_HEADLIGHT_STATUS x=301 y=102 z=0 source=302,102,0 status=Running stress=8'
EXIT:1
```

GREEN: after adding the west network (its own motor and press, driven along z so neither machine
lands on the headlight), the same assertion reads the west source. The east publication is asserted
first in both runs, so the west choice is not vacuous.

### Green ladder (pin `0a875da`)

Every Rust step ran in a `build-slot.sh` lease, forwarded to `AdLf-PC` (no `BUILD_LOCAL=1`),
`CARGO_INCREMENTAL=0`, no `--target-dir`. Logs were captured outside the synced tree and copied to
evidence after the last forwarded step — the remote `pull_port` overwrites same-named evidence logs
with older copies (trap confirmed again). The packed README was edited before the final build;
`notes.md`/`VALIDATION.md` are not packed.

| Step | Result | Log |
|---|---|---|
| `cargo test --offline` (after final build) | **22 passed / 0 failed** | `sdk-test.log` |
| `cargo clippy --all-targets --offline -- -D warnings` | 0 warnings, `Checking horizon-bellsandwhistles v0.3.5` | `sdk-0.3.5-clippy.log` |
| `cargo fmt --check` | exit 0 | `sdk-0.3.5-fmt.log` |
| `rm -f Cargo.lock && cargo horizon-mod build` ×2 | `cmp`-identical, **196,103 B**, SHA-256 `31712416…e98e6ae` | `sdk-0.3.5-build.log`, `sdk-0.3.5-build-second.log`, `sdk-0.3.5-sha256.log` |
| `cargo horizon-mod check bellsandwhistles.hmod` | `bellsandwhistles 0.3.5 (native-mod, format native-1/0a875da…/e59da909…, for 26.3)`, exit 0 | `sdk-0.3.5-check.log` |
| `fits --build 0a875da91dbb0fdcb7ba8c42c11341aa229af51a` | `0a875da  made for`, exit 0 | `sdk-0.3.5-fits-0a875da.log` |
| `fits --build 0b14f8acfd97fa2c750e42795249dcc981178ca4` | `0b14f8a  fits`, exit 0 | `sdk-0.3.5-fits-0b14f8a.log` |
| static content | `blocks=36 models=86`, every state/model/loot/recipe resolves | run output |
| package gate | **1/1** — `package matches the tree`, 328 entries, R9 clean, no lock | — |
| e2e log gate | **44/44 ok**, `missing-exit=0 bad-exit=0` | — |

Both `fits` calls used `HORIZON_SDK_BASE=ports/_shared/sdk` with the full 40-hex shas (the release
API 404s on short ids). No stale bellsandwhistles `native-*` tags existed before the launcher
builds (the ones present belong to other ports); `E2E_TMP` stayed under `~/.cache/horizon-e2e`,
never `/tmp`. The single-mod build printed `Compiling bellsandwhistles (1 of 1)`
(`build-0.3.5.log`); the two-mod build printed `Compiling bellsandwhistles (1 of 2)` /
`Compiling create (2 of 2)` and exported a game whose manifest says `version = "0.3.5"` and whose
three `src/*.rs` are byte-identical to this port (`build-game-0.3.5.log`).

### In-game transcript (two-mod game: bellsandwhistles 0.3.5 + create 0.1.2)

```
face-order rig: below=minecraft:stone west=create:shaft east=create:shaft headlight=bellsandwhistles:headlight
east publish reply: … CREATE_NETWORK published x=302 y=102 z=0 speed=16 stress=8 capacity=16384 status=Running
Create published status=Running stress=8 into the EAST shaft's saved NBT
west publish reply: CREATE_NETWORK x=300 y=102 z=0 speed=16 stress=8 capacity=16384 status=Running / CREATE_NETWORK published x=300 y=102 z=0 speed=16 stress=8 capacity=16384 status=Running
face-order headlight reply: BELLS_HEADLIGHT_STATUS x=301 y=102 z=0 source=300,102,0 status=Running stress=8
PASS: with west and east publishing at its own y, the headlight reports the west shaft (source=300,102,0 status=Running stress=8)
plain-stone headlight reply: … BELLS_HEADLIGHT_STATUS x=306 y=102 z=0 source=none status=Idle stress=0
PASS: a headlight above plain stone reads source=none status=Idle stress=0 (the driven value was not vacuous)
PASS: face-order gate closed — west wins over east (source=300,102,0 status=Running stress=8) with plain stone below and a plain-stone Idle/0 differential
EXIT:0
```

| Leg | Log | Result |
|---|---|---|
| face-order default (`HEADLIGHT_FACE_ORDER=1`) | `e2e-0.3.5-headlight-face-order.log` | `PASS … source=300,102,0 status=Running stress=8` + `EXIT:0` |
| face-order red (`NO_WEST_PUBLISH=1`) | `e2e-0.3.5-red-face-order.log` | `FAIL … expected source=300,102,0 …, got source=302,102,0 …` + `EXIT:1` |
| face-order control (`CONTROL_HEADLIGHT_FACE_ORDER=1`, unmodded nightly) | `e2e-0.3.5-headlight-face-order-control.log` | `FAIL … Unknown or incomplete command` + `EXIT:1` |
| face-order selftest (`SELFTEST=headlight-face-order`) | `e2e-0.3.5-headlight-face-order-selftest.log` | `FAIL … expected source=302,102,0 …, got source=300,102,0 …` + `EXIT:1` |
| the 40 prior logs | `e2e-0.2.1-*.log` … `e2e-0.3.4-*.log` | unchanged and green; the strict gate audits all 44 together |

### Coverage (new family)

| Family | State | Evidence |
|---|---|---|
| west-vs-east face precedence at the headlight's own y | **tested** | `BELLS_HEADLIGHT_STATUS x=301 y=102 z=0 source=300,102,0 status=Running stress=8` in `e2e-0.3.5-headlight-face-order.log`; the east neighbour's own `CREATE_NETWORK published x=302 y=102 z=0 … Running` asserted first; the red run without a west publisher reads the east source; `SELFTEST=headlight-face-order` inverts the source; unit `headlight_prefers_west_over_east_when_both_publish` |
| existing 36 blocks, items, loot, tags, 40 recipes, four commands | unchanged, all prior logs green | the 40 prior `e2e-*.log` files; package gate `package matches the tree` |

### Changelog (0.3.5)

> **0.3.5 — west-vs-east face-order precedence.** Proves the rest of the face order the pure
> selection already encodes: two driven Create shafts publish into the west and east faces of one
> of this port's placed headlights at its own y, with plain stone below, and the readout reports the
> west neighbour `source=300,102,0 status=Running stress=8`. A run without the west publisher
> reports the east source and fails; `SELFTEST=headlight-face-order` inverts the source and fails.
> No Create Rust symbol is linked, no block entity is added, and `ports/create/**` was not touched.
> All 36 blocks, items, loot, tags and 40 recipes are unchanged and all 40 prior e2e logs remain
> green. GPL-3.0, licence inside the package.

Skills: superpowers/using-superpowers,brainstorming,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices,rust-port — 0.3.5 west-vs-east face-order job (2026-11-25): the unit characterization first, the in-game red/with-held-publisher → green/with-both-publishers rig, the new leg (default/red/control/selftest), the 40 re-audited prior logs and all ladder/gate evidence.

## 0.3.6 — east-vs-north face-order precedence (2026-11-25)

### The slice, the gap line and why it fits

> **Gap line** (0.3.5's own `## Next slice`): "extend the face-order chain off the x axis — east
> vs north. 0.3.4 proved down (0) beats east (2), 0.3.5 proved west (1) beats east (2); the next
> unproven pair is east (2) vs north (3), with no west or down publisher."

**Why it fits the tier:** class `content`, tier `deep`. This is one more read of world state from
one of this port's own placed headlights; it adds no Create mechanic, no solver, no block entity and
no Rust link to another port. `ports/create/**` was not edited and no Create Rust symbol is named.
The package has been `kind = "native-mod"` since 0.2.0, so no registry kind changes. GPL-3.0; the
full source and licence travel inside the package.

### Red → green (unit characterization, then the in-game rig)

The unit test `headlight_prefers_east_over_north_when_both_publish` was written **before** any
change and run first (`unit-first-0.3.6.log`, exit 0, 23 passed). It passed immediately: 0.3.4's
`headlight_reading_at` already ranks by `HEADLIGHT_NEIGHBOURS` face index, where east is 2 and north
is 3. That is recorded as a fact, not simulated with a deleted function. Per the brief the
**fail-capable red** is therefore the in-game leg with only the north shaft publishing
(`NO_EAST_PUBLISH=1`, exactly as 0.3.5 held back the west publisher), verbatim from
`e2e-0.3.6-red-face-order-z.log`:

```
face-order-z rig: below=minecraft:stone west=minecraft:air north=create:shaft east=minecraft:air headlight=bellsandwhistles:headlight
north publish reply: … CREATE_NETWORK published x=301 y=102 z=-1 speed=16 stress=0 capacity=16384 status=Running
east publish reply: CREATE_NETWORK x=302 y=102 z=0 speed=0 stress=0 capacity=0 status=Idle / CREATE_NETWORK published x=302 y=102 z=0 speed=0 stress=0 capacity=0 status=Idle
face-order-z headlight reply: BELLS_HEADLIGHT_STATUS x=301 y=102 z=0 source=301,102,-1 status=Running stress=0
FAIL: face-order-z headlight readout: expected 'BELLS_HEADLIGHT_STATUS x=301 y=102 z=0 source=302,102,0 status=Running stress=8', got 'BELLS_HEADLIGHT_STATUS x=301 y=102 z=0 source=301,102,-1 status=Running stress=0'
EXIT:1
```

GREEN: after driving the east network (its own motor at `302 102 -1` and press at `302 102 1`,
along z so neither machine lands on the headlight), the same assertion reads the east source. The
north publication is asserted first in both runs, so the east choice is not vacuous. The east
shaft's motor and the north shaft's motor occupy different x (`302 102 -1` vs `301 102 -2`), so the
two Create networks stay independent.

### Green ladder (pin `0a875da`)

Every Rust step ran in a `build-slot.sh` lease forwarded to `AdLf-PC` (no `BUILD_LOCAL=1`),
`CARGO_INCREMENTAL=0`, no `--target-dir`. Logs were captured outside the synced tree and copied to
evidence after the last forwarded step — the remote `pull_port` otherwise overwrites same-named
logs with older copies (trap confirmed again). The packed README was edited before the final build;
`notes.md`/`VALIDATION.md` are not packed.

| Step | Result | Log |
|---|---|---|
| `cargo test --offline` (unit characterization, before any change) | **23 passed / 0 failed** | `unit-first-0.3.6.log` |
| `cargo test --offline` (regenerated after the final build) | **23 passed / 0 failed** | `sdk-test.log` |
| `cargo clippy --all-targets --offline -- -D warnings` | 0 warnings, `Checking horizon-bellsandwhistles v0.3.6` | `sdk-0.3.6-clippy.log` |
| `cargo fmt --check` | exit 0 | `sdk-0.3.6-fmt.log` |
| `rm -f Cargo.lock && cargo horizon-mod build` ×2 | `cmp`-identical, **196,432 B**, SHA-256 `5cf25dbf…f74a5c` | `sdk-0.3.6-build.log`, `sdk-0.3.6-build-second.log`, `sdk-0.3.6-sha256.log` |
| `cargo horizon-mod check bellsandwhistles.hmod` | `bellsandwhistles 0.3.6 (native-mod, format native-1/0a875da…/e59da909…, for 26.3)`, exit 0 | `sdk-0.3.6-check.log` |
| `fits --build 0a875da91dbb0fdcb7ba8c42c11341aa229af51a` | `0a875da  made for`, exit 0 | `sdk-0.3.6-fits-0a875da.log` |
| `fits --build 0b14f8acfd97fa2c750e42795249dcc981178ca4` | `0b14f8a  fits`, exit 0 | `sdk-0.3.6-fits-0b14f8a.log` |
| static content | `blocks=36 models=86`, OK | run output |
| package gate | **1/1** — `package matches the tree`, 328 entries, R9 clean, no lock | — |
| e2e log gate | **67/67 ok**, `missing-exit=0 bad-exit=0` | — |

Both `fits` calls used `HORIZON_SDK_BASE=ports/_shared/sdk` with the full 40-hex shas (the release
API 404s on short ids). No stale bellsandwhistles `native-*` tags existed before the launcher
builds; `E2E_TMP` stayed under `~/.cache/horizon-e2e`, never `/tmp`. The single-mod build printed
`Compiling bellsandwhistles (1 of 1)` (`build-0.3.6.log`); the two-mod build printed
`Compiling bellsandwhistles (1 of 2)` / `Compiling create (2 of 2)` and exported a game whose
manifest says `version = "0.3.6"` and whose three `src/*.rs` are byte-identical to this port
(`build-game-0.3.6.log`).

**Infrastructure note (honest):** the launcher's SDK-assets cache had been evicted and the upstream
SDK release currently answers 404 — the cached
`native/sdk/0a875da…/runtime-x86_64-unknown-linux-gnu.tar.xz` is a saved HTTP error body. Before
this slice the campaign had already observed that upstream outage. The two builds above succeeded
after an **offline cache repair**: the launcher's own extracted pin slices in
`native/prebuilt-package/` were hard-linked into `native/prebuilt/<build>-x86_64-unknown-linux-gnu-client/{runtime,api}`
with valid stamps, so the launcher reported "Using the mod tools for the Nov 20 update kept from an
earlier build". No SDK bytes were invented or altered; the compile used the same pinned slices as
the 0.3.5 game. This is recorded so a reviewer can reproduce it; if that repair is unavailable on
another box, the game half of this slice would be `blocked(in-game-green: launcher-sdk-assets)`.

### In-game transcript (two-mod game: bellsandwhistles 0.3.6 + create 0.1.2)

```
face-order-z rig: below=minecraft:stone west=minecraft:air north=create:shaft east=create:shaft headlight=bellsandwhistles:headlight
north publish reply: … CREATE_NETWORK published x=301 y=102 z=-1 speed=16 stress=0 capacity=16384 status=Running
east publish reply: CREATE_NETWORK x=302 y=102 z=0 speed=16 stress=8 capacity=16384 status=Running / CREATE_NETWORK published x=302 y=102 z=0 speed=16 stress=8 capacity=16384 status=Running
face-order-z headlight reply: BELLS_HEADLIGHT_STATUS x=301 y=102 z=0 source=302,102,0 status=Running stress=8
PASS: with east and north publishing at its own y, the headlight reports the east shaft (source=302,102,0 status=Running stress=8)
plain-stone headlight reply: … BELLS_HEADLIGHT_STATUS x=306 y=102 z=0 source=none status=Idle stress=0
PASS: a headlight above plain stone reads source=none status=Idle stress=0 (the driven value was not vacuous)
PASS: face-order-z gate closed — east wins over north (source=302,102,0 status=Running stress=8) with no west/down publisher and a plain-stone Idle/0 differential
EXIT:0
```

| Leg | Log | Result |
|---|---|---|
| face-order-z default (`HEADLIGHT_FACE_ORDER_Z=1`) | `e2e-0.3.6-headlight-face-order-z.log` | `PASS … source=302,102,0 status=Running stress=8` + `EXIT:0` |
| face-order-z red (`NO_EAST_PUBLISH=1`) | `e2e-0.3.6-red-face-order-z.log` | `FAIL … got source=301,102,-1 …` + `EXIT:1` |
| face-order-z control (`CONTROL_HEADLIGHT_FACE_ORDER_Z=1`, unmodded nightly) | `e2e-0.3.6-headlight-face-order-z-control.log` | `FAIL … Unknown or incomplete command` + `EXIT:1` |
| face-order-z selftest (`SELFTEST=headlight-face-order-z`) | `e2e-0.3.6-headlight-face-order-z-selftest.log` | `FAIL … expected source=301,102,-1 …, got source=302,102,0 …` + `EXIT:1` |
| the 22 prior leg kinds, re-run on the 0.3.6 game | `e2e-0.3.6-*.log` | green by verdict (10 `PASS`/`EXIT:0`, 12 `FAIL`/`EXIT:1`); the strict gate audits all 67 logs together |

### Coverage (new family)

| Family | State | Evidence |
|---|---|---|
| east-vs-north face precedence at the headlight's own y | **tested** | `BELLS_HEADLIGHT_STATUS x=301 y=102 z=0 source=302,102,0 status=Running stress=8` in `e2e-0.3.6-headlight-face-order-z.log`; the north neighbour's own `CREATE_NETWORK published x=301 y=102 z=-1 … status=Running` asserted first; plain stone below and air west (no competing publisher); the red run with only the north publisher reads `source=301,102,-1`; `SELFTEST=headlight-face-order-z` inverts the source; unit `headlight_prefers_east_over_north_when_both_publish` |
| existing 36 blocks, items, loot, tags, 40 recipes, four commands | unchanged, all prior legs green | the earlier `e2e-*.log` files plus the 22 `e2e-0.3.6-*.log` re-runs; package gate `package matches the tree` |

### Changelog (0.3.6)

> **0.3.6 — east-vs-north face-order precedence.** Extends the face order the pure selection already
> encodes off the x axis: two driven Create shafts publish into the east and north faces of one of
> this port's placed headlights at its own y, with nothing west or below, and the readout reports the
> east neighbour `source=302,102,0 status=Running stress=8`. A run with only the north publisher
> reports `source=301,102,-1` and fails; `SELFTEST=headlight-face-order-z` inverts the source and
> fails. No Create Rust symbol is linked, no block entity is added, and `ports/create/**` was not
> touched. All 36 blocks, items, loot, tags and 40 recipes are unchanged; all prior e2e legs were
> re-run green on the 0.3.6 game. GPL-3.0, licence inside the package.

Skills: superpowers/using-superpowers,brainstorming,writing-plans,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices,rust-port — 0.3.6 east-vs-north face-order job (2026-11-25): the unit characterization first, the in-game red/with-held-publisher → green/with-both-publishers rig, the new leg (default/red/control/selftest), the 22 re-run legs, the offline launcher-cache repair and all ladder/gate evidence.

## Re-pin to 11cd443 (2026-12-09)

**Why.** ARCHITECTURE.md §5 (2026-12-09) moved the campaign pin from `0a875da` to
`11cd4438f756aa5ed1fb90802dfde0cf7a9e38be`: every `sdk-0a875da…` asset answers HTTP **404**, so a
package at the retired pin can never be rebuilt. 0.3.6 was "verified but unpublished (upstream 404)";
this is its **held-version re-cut** as **0.3.7**. The move is strictly additive (+70 hooks, +135
handles, +178 types, +12 traits, +5 functions; 0 removals, 0 changed signatures), and `package_format`
6, `content_api` "0.2", the mixins revision `e59da909…` and toolchain 1.99.1 are unchanged.

**The manifest diff** — the re-cut *is* the delta; no Rust source changed.

```
-version = "0.3.6"
+version = "0.3.7"
-horizon = "0a875da91dbb0fdcb7ba8c42c11341aa229af51a"
+horizon = "11cd4438f756aa5ed1fb90802dfde0cf7a9e38be"
```

`horizon-mod.toml:38` = `11cd4438f…`, `.horizon/sdk/build` = `11cd4438f756aa5ed1fb90802dfde0cf7a9e38be`,
`Cargo.toml` `version = "0.3.7"` (kept in step, as at every slice since 0.3.0; the identity is
`horizon-mod.toml`). Applied with `ports/tools/repin-port.sh bellsandwhistles --bump patch --apply`
(exit 0), which also staged the pin's SDK into `.horizon/sdk/` and removed the two retired
`.horizon/cache/<pin>` entries. `mixins`, `api`, `side`, `capabilities` and the 36 blocks / 40
recipes / 323 content files are untouched.

**The five gate lines.** Every cargo step ran through `ports/tools/build-slot.sh` (forwarded to the
remote runner, no `BUILD_LOCAL=1`), `CARGO_INCREMENTAL=0`, no `--target-dir`. The port ships **no**
`Cargo.lock` on purpose, so the ladder runs `rm -f Cargo.lock && cargo … --offline`; `--locked` is
refused by cargo for that reason.

| Step | Command | Result | Log |
|---|---|---|---|
| unit | `cargo test --offline` | **23 passed; 0 failed** | `evidence/bellsandwhistles/repin-11cd443/sdk-test.log` |
| lints | `cargo clippy --all-targets --offline -- -D warnings` | exit 0, **0 warnings**, `Checking horizon-bellsandwhistles v0.3.7` | `…/sdk-clippy.log` |
| format | `cargo fmt --check` | `FMT_EXIT=0` | `…/sdk-clippy.log` |
| registry check | `cargo horizon-mod check bellsandwhistles.hmod` | **EXIT 0**, `bellsandwhistles 0.3.7 (native-mod, format native-1/11cd4438f…/e59da909…, for 26.3)` | `…/sdk-check.log` |
| fits | `cargo horizon-mod fits bellsandwhistles.hmod --build 11cd4438f…` | `11cd443  made for`, **EXIT 0** | `…/sdk-fits-11cd443.log` |

`check` and `fits` both name `11cd443`. Both needed
`HORIZON_SDK_BASE=/home/adlf/Desktop/all_the_mods_10_rust_rewrite/ports/_shared/sdk/11cd443/channel`
(var/migration/repin-execution.md §2). **`fits` runs locally**: the tool needs a signed SDK per build
(`…/channel/sdk-<sha>/SHA256SUMS`) and only the campaign host carries that channel — forwarded, it
exits 2 with `has no signed SDK`. A `fits --build 0b14f8a` also exits 2 for the same reason (the
channel holds `11cd443` only); that is the channel's coverage, not a package defect.

**Package.** `bellsandwhistles.hmod`, **196,430 B**, SHA-256
`290134818cfc13eece46b5e77719d47526039465fafbe8f167499accd7084e37`, 328 entries — built twice,
`cmp`-identical. The 0.3.6 package was 196,432 B / `5cf25dbf…f74a5c`; the 2-byte delta is the version
string. `python3 ports/tools/verify-sdk-package.py bellsandwhistles` → **1/1** (`package matches the
tree`, R9 clean, no packed `Cargo.lock`, skills gate PASS).

**In game** (`launcher-game.sh build bellsandwhistles --rebuild` →
`native-11cd443-da8ad03de592 built and selected`, `bellsandwhistles 0.3.7`):

| Leg | Log | Result |
|---|---|---|
| default | `evidence/bellsandwhistles-e2e/e2e-0.3.7-default.log` | **`PASS:` + `EXIT:0`** — 74 PASS lines: 378 states accepted, 36/36 place and read back, 36 give, tab 36, placement/tags/light/drops, **all 40 carried recipes craft and consume their ingredients**, unknown ids refused |
| counterfactual (`SELFTEST=1`) | `evidence/bellsandwhistles-e2e/e2e-0.3.7-selftest.log` | **`FAIL:` + `EXIT:1`** — `FAIL: SELFTEST: the false claim failed as required (minecraft:ladder dropped no mod item)` |

```
$ python3 ports/tools/check-e2e-logs.py bellsandwhistles-e2e --strict
logs=69  ok=69  missing-exit=0  bad-exit=0        (exit 0)
```

Both logs are also kept in `evidence/bellsandwhistles/repin-11cd443/` beside `REPORT.md`; the
`-e2e/` copies are the ones the strict gate globs (it reads `evidence/<mod>/e2e*.log` at the top
level, so a subdirectory is invisible to it).

**Behaviour is identical to 0.3.6.** The port's own `## Next slice` (north-vs-south face order) is a
new rig — `NO_NORTH_PUBLISH`, `HEADLIGHT_FACE_ORDER_S`, a `SELFTEST=headlight-face-order-s` branch —
i.e. a slice in its own right, not a cheap delta, so the re-cut carries no behaviour change.

**Publishing is still owed.** The GitLab audit filed the 0.3.6 request (MR !1947) but **no archive is
attached** (GitHub releases unusable); 0.3.7 needs its own change request carrying this package.

Skills: superpowers/using-superpowers,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices — re-pin job (2026-12-09): pin and version only, no Rust change; the five gates, the two game legs and the strict audit above are the applied checks.

## Slice — north-vs-south face precedence: blocked (2026-12-09, SDK 11cd443)

**Outcome: `blocked(no-crossmod-game-at-11cd443)`. No version was made; 0.3.7 stays delivered.**

### The family and the gap line

> **Gap line** (this port's own `## Next slice`): "continue the face-order chain along z — **north vs
> south**. 0.3.4 proved down (0) beats east (2), 0.3.5 west (1) beats east (2), 0.3.6 east (2) beats
> north (3); the next unproven pair is north (3) vs south (4)."

The family itself is sound and the pure rule already encodes it, so this stop is **not** about a
missing API on this side. It is about the *proof*: every leg in the face-order chain needs a genuine
Create publisher (`create:shaft` with its `create:creative_motor` and `create:mechanical_press`) in
the **same game**, because this port has no block entity of its own for anything else to publish
into.

### Why the in-game leg cannot run at this pin

The port is re-cut at `11cd443`; the Create port is still at the retired `0a875da`. A two-mod build
mixes both pins and the launcher refuses it. Measured, `crossmod-blocker-0.3.8.log` (`EXIT=10`):

```
build-game.sh: native-build …/bellsandwhistles-create-mods (bellsandwhistles 0.3.6 + create 0.1.2) against nightly-2026-11-20-0a875da
Checking 2 mods
create was left out of this build: create's package was made by an older tool and doesn't say what it
uses, so it works on the Nov 20 update only. Its author can rebuild it with the current mod tools.
error: create was left out of this build: …
build-game.sh: horizon-launcher native-build failed for the bundle 10
EXIT=10
```

The pin facts behind it (`crossmod-pin-mismatch.log`):

| port | manifest version | `[native] horizon` | `.horizon/sdk/build` |
|---|---|---|---|
| `bellsandwhistles` | 0.3.7 | `11cd4438f…` | `11cd4438f…` |
| `create` | 0.1.2 | `0a875da91d…` | `0a875da91d…` |

The only previously built two-mod export is
`~/.cache/horizon-e2e/0a875da/bellsandwhistles-crossmod/`, whose `native-mods.json` says
`"base":"nightly-2026-11-20-0a875da"` and carries `bellsandwhistles 0.3.6` — it proves nothing about a
`11cd443` package and cannot be reused for this slice.

### Two escapes that were tried and do not exist

1. **Drive the readout without Create.** `data merge block` *does* write a mod block entity's NBT
   (proven elsewhere in the campaign: `ports/_shared/evidence/enderstorage/red-bug1-stack-0.2.3.log`
   answers `{"chat":["Changed the block at 0, 64, 0"],"ok":true}`). It cannot help here: all 36 blocks
   this port registers copy vanilla templates with **no block entity**
   (`ladder`, `lever`, `iron_trapdoor`, `carved_pumpkin`, `end_rod`, `iron_block` — measured from
   `data/bellsandwhistles/horizon/block/*.json`), so there is no compound to merge into and no
   publisher to create. The neighbour must be Create's block entity.
2. **Re-pin `create` to `11cd443` myself.** `ports/create/**` is outside this slice's write ownership
   (only `ports/bellsandwhistles/**` and `ports/_shared/evidence/bellsandwhistles/repin-11cd443/**`),
   and a re-cut of that port is its own held-version job with its own gates.

So the honest result is a **stop naming the gap**, which `ARCHITECTURE.md` §8 records as a complete
result rather than a failed slice.

### What was done and reverted

A characterization unit test for this pair was written first and run as the red leg. It **passed**
(25/25, `red` leg at `…/repin-11cd443/`), which is recorded as a fact and not dressed up as a
red→green pair: `headlight_reading_at` already ranks by `face_rank`, and north is face index 3 while
south is 4, so the pure rule answers this pair today. A first-in-input rule would fail the test in the
south-first input order (verified with a standalone harness: `first-in … match=false`), so the test is
not vacuous — but with no in-game leg to pair it with, keeping it would put an unproven behaviour
claim into the crate. **Both added tests were reverted**; `src/runtime.rs` is byte-for-byte the 0.3.7
file and `cargo test` is back to **23 passed / 0 failed**.

### State of the port after this slice

| item | value |
|---|---|
| version | **0.3.7** (unchanged — no version was made) |
| manifest pin | `11cd4438f756aa5ed1fb90802dfde0cf7a9e38be` |
| package | `bellsandwhistles.hmod`, **196,430 B**, SHA-256 `290134818cfc13eece46b5e77719d47526039465fafbe8f167499accd7084e37` |
| unit tests | 23 passed / 0 failed |
| `check-skills.py --notes ports/bellsandwhistles --strict` | **PASS** |
| licence | **GPL-3.0** — `LICENSE` and `LICENSE-NOTICE.md` travel inside the package |

### Changelog

> No version. The north-vs-south face pair is `blocked(no-crossmod-game-at-11cd443)`: its only
> fail-capable form needs a genuine `create:shaft` publisher in the same game, and the Create port is
> pinned at the retired `0a875da`, which the launcher refuses to mix with this port's `11cd443`.
> `data merge block` cannot stand in, because none of the 36 carried templates has a block entity.
> 0.3.7 stays delivered and unchanged.

Skills: superpowers/using-superpowers,brainstorming,test-driven-development,systematic-debugging,verification-before-completion; BeautifulRust/rust-best-practices — 2026-12-09 north-vs-south attempt: the characterization test written first and honestly reported as passing (face-rank already answers it), a standalone harness proving the test is not vacuous against a first-in-input rule, two measured cross-mod build attempts recorded as the blocking evidence, and a clean revert returning the crate to 23 tests.

## Next slice

**Family:** the face-order chain is **exhausted at this pin** — every pair it names needs Create in the
same game, and the cross-mod build is refused (see the section above). The next genuine family must
therefore come from a part of the mod that does **not** depend on another port.

**Gap line:** gap 2 (`## Gaps and deviations`) — "**The headlight uses `minecraft:lever`.** Its
`powered` state and right-click toggle are a template artefact; the light is constant 15."

**Why it fits the tier:** class `content`, tier `logic`. The headlight's lever template already gives
it a `powered` state and a toggle, but nothing this port ships tests what those states *mean*. Making
the light follow `powered` (15 when on, 0 when off) is a `logic`-tier behaviour callback
(`native_use_item_on` / the lever's own toggle) with **no cross-mod dependency and no new block
entity**, so it can be proven on the single-mod game the launcher already builds at `11cd443`
(`~/.cache/horizon-e2e/11cd443/bellsandwhistles/`).

**Concrete assertion:** place `bellsandwhistles:headlight[face=wall,facing=north,powered=false]` at
`301 102 0`; `ctl light 301 102 0 301 102 0` must report block light **0**. Toggle it with
`ctl interact 301 102 0` and read `ctl block 301 102 0` → `powered=true`, then `ctl light` must report
**15**. `SELFTEST=headlight-powered` inverts the expectation (light 15 while `powered=false`) and must
end `FAIL`/`EXIT:1`. The fail-capable red is the current package, whose light is constant 15 in both
states. **Open question for the orchestrator first:** gap 2 says the constant light is a *template
artefact*; if upstream 0.4.7's headlight is genuinely always lit, this is `not ported (by design)` and
the next family should instead be gap 3's custom shapes — say which before dispatch.
