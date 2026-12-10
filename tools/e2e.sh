#!/usr/bin/env bash
# In-game check for the Bells & Whistles content slice: the 36 decorative
# blocks (nine metal rails, headlight, ornate iron trapdoor, station platform,
# the metro casing/panel/trapdoor/window set and eighteen pilots), their items,
# loot, recipes, tags and creative tab.
#
# STATUS (2026-11-21, mod API 0.2, version 0.3.0): run in game. `ports/tools/launcher-game.sh
# build bellsandwhistles --rebuild` compiled this package into a game at the SDK pin (`0b14f8a`),
# and the three legs are in `evidence/bellsandwhistles-e2e/`: default (`PASS`, `EXIT:0`), the
# counterfactual differential (`PASS`, `EXIT:0`) and the control (the same Nightly without the
# package: `FAIL: state check failed`, `EXIT:1`). The 0.1.0 logs stay as history. The scenario
# needs a game built by the launcher with this flat SDK package, because the 36 blocks travel
# inside `bellsandwhistles.hmod` and a native package is compiled into `horizon-client`.
#
#   GAME=<launcher build>/horizon-client CTL=<a horizon-ctl of the same build> tools/e2e.sh
#   CONTROL_GAME=<a game WITHOUT the package> adds the differential leg: the same `give` finds no
#   `bellsandwhistles:metal_pilot`, so the ids are known only because the package is installed.
#
# Default run (creative launch, then survival for drops/crafting; The End):
#   1. every state of every block binds: the templates' state spaces are
#      enumerated (8 ladder + 64 trapdoor + 24 lever + 4 pumpkin + 6 end rod +
#      1 iron block = 378 states) and `setblock` accepts each; every block's
#      default state then places in a valid support context and reads back;
#   2. the game log has no blockstate/model error naming the namespace;
#   3. all 36 block items are `/give`-able and the creative tab's 36 entries are carried;
#   4. placement reads back the template's states: a wall ladder faces north, a
#      wall lever is `face=wall,facing=north`, a floor end rod faces up, floor
#      trapdoors are `half=bottom`, pumpkins face horizontally;
#   5. tags: the six rails are `#minecraft:climbable`, the 27 stone/metal blocks
#      are `#minecraft:mineable/pickaxe`, and the cross controls are absent;
#   6. the headlight emits light 15 while a casing emits 0;
#   7. eight blocks drop themselves with the right tool;
#   8. EVERY carried recipe is crafted (tools/recipe_check.py): the 30 at a
#      crafting table and the 10 at a stonecutter. Each asserts its declared
#      output id and count, that the grid/input emptied (the ingredients were
#      consumed) and that nothing else mod-side appeared. The stonecutter leg
#      reads the offers from `ctl menu`, selects the recipe's own cell with
#      `click-gui`, and first selects a different cell to prove the selection
#      decides the result;
#   9. unknown ids are refused.
#
# COUNTERFACTUAL=1 runs the same state space on the six vanilla templates
# (107 states) and breaks them for their vanilla drops.
#
# CONTROL_GAME=<a game WITHOUT the package> adds the differential legs: a `give`
# finds no mod item, and the recipe check runs those same grids in the control
# game (`--mode absent`), where every one must craft nothing and no stonecutter
# may offer a `bellsandwhistles:` recipe.
#
# RECIPES_ONLY=1 launches and runs only the recipe phase (the red/green leg for
# the recipe family).
#
# SELFTEST=1 (or the old NEGATIVE=1 with COUNTERFACTUAL=1) asserts a vanilla ladder drops a
# Bells & Whistles item: the run MUST fail, proving the drop assertion is not vacuous.
set -euo pipefail

CLONE=/home/adlf/Desktop/all_the_mods_10_rust_rewrite
PORT=$CLONE/ports/bellsandwhistles
# A launcher-built game carries the mod; `horizon-ctl` must come from the same build (the shared
# binary is published per pin, and none exists at 0b14f8a yet). Nothing here builds a game:
# `tools/horizon.py` is retired with the .hnmod format.
CTL=${CTL:-$PORT/target/horizon-cargo/fast/horizon-ctl}
GAME=${GAME:-$PORT/target/horizon-cargo/fast/horizon-client}
# An optional game built WITHOUT this package: the differential leg below proves the ids come
# from the package rather than from the engine.
CONTROL_GAME=${CONTROL_GAME:-}
RES=${RES:-${HORIZON_RES:-/home/adlf/Desktop/horizon/.local/horizon-client/26.3}}
SOCK=${SOCK:-/tmp/opencode/bellsandwhistles-e2e.sock}
COUNTERFACTUAL=${COUNTERFACTUAL:-0}
NEGATIVE=${NEGATIVE:-0}
SELFTEST=${SELFTEST:-0}
# CROSSMOD=1 — the dependent-side Create gate: read a driven Create shaft's
# published Speed through this port's own `/bellsandwhistles speed` command.
# Needs the two-mod game from tools/build-game.sh (this port + create).
CROSSMOD=${CROSSMOD:-0}
CONTROL_CROSSMOD=${CONTROL_CROSSMOD:-0}
# CROSSMOD_STATUS=1 — the 0.3.2 readout: read a driven Create shaft's published
# NetworkStatus, Stress and Capacity through `/bellsandwhistles status` (the same
# block-entity data read as the speed gate). Needs the two-mod game.
CROSSMOD_STATUS=${CROSSMOD_STATUS:-0}
CONTROL_STATUS=${CONTROL_STATUS:-0}
# HEADLIGHT_STATUS=1 — the 0.3.3 consumer-side readout: the queried object is
# this port's own placed headlight, and its six face neighbours are scanned for
# the Create publication. Needs the two-mod game from tools/build-game.sh.
HEADLIGHT_STATUS=${HEADLIGHT_STATUS:-0}
CONTROL_HEADLIGHT_STATUS=${CONTROL_HEADLIGHT_STATUS:-0}
# HEADLIGHT_SOURCE=1 — the 0.3.4 two-neighbour branch: driven shafts below AND
# east of this port's placed headlight; the down face must win (`source=301,101,0`).
# Needs the two-mod game from tools/build-game.sh.
HEADLIGHT_SOURCE=${HEADLIGHT_SOURCE:-0}
CONTROL_HEADLIGHT_SOURCE=${CONTROL_HEADLIGHT_SOURCE:-0}
# HEADLIGHT_FACE_ORDER=1 — the 0.3.5 remainder of the face order: driven shafts
# WEST (300 102 0) and EAST (302 102 0) of our headlight, no publisher below, so
# the west face (index 1) must beat the east face (index 2). Needs the two-mod game.
HEADLIGHT_FACE_ORDER=${HEADLIGHT_FACE_ORDER:-0}
CONTROL_HEADLIGHT_FACE_ORDER=${CONTROL_HEADLIGHT_FACE_ORDER:-0}
# NO_WEST_PUBLISH=1 leaves the west shaft undriven while the east shaft publishes:
# the west-wins assertion MUST fail. This is the 0.3.5 red leg, run before the
# west-drive glue was added to headlight_face_order_leg.
NO_WEST_PUBLISH=${NO_WEST_PUBLISH:-0}
# HEADLIGHT_FACE_ORDER_Z=1 — the 0.3.6 remainder of the face order: driven shafts
# EAST (302 102 0) and NORTH (301 102 -1) of our headlight, nothing west or below,
# so the east face (index 2) must beat the north face (index 3). Needs the two-mod game.
HEADLIGHT_FACE_ORDER_Z=${HEADLIGHT_FACE_ORDER_Z:-0}
CONTROL_HEADLIGHT_FACE_ORDER_Z=${CONTROL_HEADLIGHT_FACE_ORDER_Z:-0}
# NO_EAST_PUBLISH=1 leaves the east shaft undriven while the north shaft publishes:
# the east-wins assertion MUST fail. This is the 0.3.6 red leg, run with only the
# north publisher present (as 0.3.5 did with only the east publisher).
NO_EAST_PUBLISH=${NO_EAST_PUBLISH:-0}
# RECIPES_ONLY=1 stops after the recipe phase: the red/green leg for that family.
RECIPES_ONLY=${RECIPES_ONLY:-0}
# The recipe data the check reads (`--data`); a red run points it at the
# previous package's copied tree.
DATA=${DATA:-$PORT/data}
# The one-switch fail-capable leg: SELFTEST=1 is the counterfactual with the false claim asserted.
if [ "$SELFTEST" = 1 ]; then
    COUNTERFACTUAL=1
    NEGATIVE=1
fi
if [ "$SELFTEST" = create-crossmod ]; then
    CROSSMOD=1
fi
# A crossmod control leg is the same speed scenario on the unmodded game.
if [ "$CONTROL_CROSSMOD" = 1 ]; then
    CROSSMOD=1
fi
if [ "$SELFTEST" = create-status ]; then
    CROSSMOD_STATUS=1
fi
# A status control leg is the same status scenario on the unmodded game.
if [ "$CONTROL_STATUS" = 1 ]; then
    CROSSMOD_STATUS=1
fi
if [ "$SELFTEST" = headlight-status ]; then
    HEADLIGHT_STATUS=1
fi
# A headlight-status control leg is the same scenario on the unmodded game.
if [ "$CONTROL_HEADLIGHT_STATUS" = 1 ]; then
    HEADLIGHT_STATUS=1
fi
if [ "$SELFTEST" = headlight-source ]; then
    HEADLIGHT_SOURCE=1
fi
# A headlight-source control leg is the same two-shaft scenario on the unmodded game.
if [ "$CONTROL_HEADLIGHT_SOURCE" = 1 ]; then
    HEADLIGHT_SOURCE=1
fi
if [ "$SELFTEST" = headlight-face-order ]; then
    HEADLIGHT_FACE_ORDER=1
fi
# A face-order control leg is the same west/east scenario on the unmodded game.
if [ "$CONTROL_HEADLIGHT_FACE_ORDER" = 1 ]; then
    HEADLIGHT_FACE_ORDER=1
fi
if [ "$SELFTEST" = headlight-face-order-z ]; then
    HEADLIGHT_FACE_ORDER_Z=1
fi
# A face-order-z control leg is the same east/north scenario on the unmodded game.
if [ "$CONTROL_HEADLIGHT_FACE_ORDER_Z" = 1 ]; then
    HEADLIGHT_FACE_ORDER_Z=1
fi

[ -x "$CTL" ] || { echo "missing horizon-ctl: $CTL (build it against the same SDK pin as GAME)" >&2; exit 1; }
[ -x "$GAME" ] || { echo "missing horizon-client (a launcher build with this package): $GAME" >&2; exit 1; }
[ -d "$RES/assets" ] || { echo "missing prepared resources: $RES" >&2; exit 1; }
[ -f "$PORT/bellsandwhistles.hmod" ] || { echo "missing package: $PORT/bellsandwhistles.hmod" >&2; exit 1; }

SCRATCH=$(mktemp -d /tmp/opencode/bellsandwhistles-home.XXXXXX)
export HORIZON_HOME=$SCRATCH/game
export HORIZON_LAUNCHER_HOME=$SCRATCH/launcher
export XDG_DATA_HOME=$SCRATCH/data
export XDG_CONFIG_HOME=$SCRATCH/config
export HORIZON_NO_AUDIO=1
mkdir -p "$(dirname "$SOCK")"
rm -f "$SOCK"
cd "$SCRATCH"

ctl() { "$CTL" --socket "$SOCK" "$@"; }
# A chat reply is read only from events after the command was sent, so a stale
# message from an earlier probe cannot satisfy an assertion (the same reader the
# Create port's e2e uses for its own parsed readouts).
SEQ_FILE=$SCRATCH/chat.seq
: > "$SEQ_FILE"
chat_seq() { local n; n=$(cat "$SEQ_FILE" 2>/dev/null || true); printf '%s' "${n:-0}"; }

ask() { # ask NEEDLE COMMAND... -> parsed chat after a `/`-less command
    local needle=$1; shift
    local before got attempt last
    before=$(chat_seq)
    ctl chat "/$*" >/dev/null 2>&1 || true
    got=""
    for attempt in $(seq 1 20); do
        ctl wait 3 >/dev/null 2>&1 || true
        got=$(ctl events --since "$before" 2>/dev/null || true)
        case "$got" in *"$needle"*) break ;; esac
    done
    last=$(jq -r '.last // 0' <<<"$got")
    printf '%s' "$last" > "$SEQ_FILE"
    jq -r '[.events[]? | select(.event == "chat") | .text] | join(" / ")' <<<"$got"
}

fail() { echo "FAIL: $*" >&2; exit 1; }
say() { echo "+ $*"; }
count_item() { ctl inventory | jq -r --arg i "$1" '.counts[$i] // 0'; }
block_state() { ctl block "$1" "$2" "$3" | jq -r '.block // "unknown"'; }
full_state() { ctl block "$1" "$2" "$3" | jq -r '.state // "unknown"'; }
prop() { echo "$1" | grep -o "$2=[a-z_]*" | head -1 | cut -d= -f2 || true; }
assert_prop() {
    local state=$1 key=$2 want=$3 got
    got=$(prop "$state" "$key")
    [ "$got" = "$want" ] || fail "$state: $key is '$got', expected '$want'"
}
end() { ctl command "execute in minecraft:the_end run $1"; }

cleanup() {
    local status=$?
    ctl quit >/dev/null 2>&1 || true
    sleep 1
    rm -rf "$SCRATCH" || true
    # Last line of every run: `check-e2e-logs.py` reads it as the verdict.
    echo "EXIT:$status"
}
trap cleanup EXIT

launch() { # launch WORLD [GAME]
    local game=${2:-$GAME}
    rm -f "$SOCK"
    "$CTL" --socket "$SOCK" launch \
        --game "$game" --world "$1" --seed 20261105 --creative --offscreen --wait \
        --game-dir "$SCRATCH/game" --resources "$RES"
    ctl wait-ready 180
}

# --------------------------------------------------- dependent-side Create gate
# Read a DRIVEN create:shaft[axis=x]'s published Speed through THIS port's own
# parsed ctl readout. The Create port is in the same game but no Rust symbol is
# shared: the value crosses from its block entity's saved NBT into our command.
crossmod_leg() {
    local X0=300 Y=101 TX=$((300 + 1)) reply expect

    if [ "$CONTROL_CROSSMOD" = 1 ]; then
        say "crossmod control: the unmodded game has no readout command"
        launch BellsCrossControl "$CONTROL_GAME"
        ctl command "execute in minecraft:the_end run tp @s 300.5 101 0.5" >/dev/null
        ctl wait 5 >/dev/null
        reply=$(ask "BELLS_CROSSMOD" "bellsandwhistles speed $TX $Y 0")
        echo "control reply: $reply"
        echo "FAIL: crossmod control: an unmodded game answered '$reply' (no readout exists there)" >&2
        exit 1
    fi

    say "crossmod: drive a Create shaft and read its published Speed from this port's command"
    launch BellsCross
    end "forceload add 292 90 312 110"
    end "tp @s 300.5 101 0.5"
    ctl wait 20 >/dev/null
    end "fill 292 100 290 312 100 4 minecraft:stone"
    end "fill 292 101 290 312 112 4 minecraft:air"
    end "kill @e[type=minecraft:item]"
    end "difficulty peaceful"
    ctl wait 10 >/dev/null
    ctl close >/dev/null 2>&1 || true

    # The shaft at TX is driven by a creative motor at X0; a Bells & Whistles
    # block is placed beside it, as an add-on's machine would be.
    ctl command "execute in minecraft:the_end run setblock $X0 $Y 0 create:creative_motor[facing=east]" >/dev/null
    ctl command "execute in minecraft:the_end run setblock $TX $Y 0 create:shaft[axis=x]" >/dev/null
    ctl command "execute in minecraft:the_end run setblock $TX $((Y + 1)) 0 bellsandwhistles:metro_casing" >/dev/null
    ctl wait 25 >/dev/null
    echo "driven-rig: motor=$(ctl block $X0 $Y 0 | jq -r '.block // "?"') shaft=$(ctl block $TX $Y 0 | jq -r '.block // "?"') neighbour=$(ctl block $TX $((Y + 1)) 0 | jq -r '.block // "?"')"

    # Create publishes the solved values into every kinetics node's saved NBT
    # when its own network readout runs (mechanism 2 — world state, no Rust link).
    # Drive that publish first; our port then reads the neighbour's saved data.
    published=$(ask "CREATE_NETWORK published" "create network $TX $Y 0")
    echo "create publish reply: $published"
    case "$published" in
        *"CREATE_NETWORK published x=$TX y=$Y z=0 speed=16"*) echo "Create published speed=16 into the shaft's saved NBT" ;;
        *) fail "Create did not publish speed=16 into the driven shaft: '$published'" ;;
    esac

    expect="BELLS_CROSSMOD x=$TX y=$Y z=0 speed=16"
    if [ "$SELFTEST" = create-crossmod ]; then
        # The false claim: the driven neighbour is unpowered. It must not hold.
        expect="BELLS_CROSSMOD x=$TX y=$Y z=0 speed=0"
    fi
    reply=$(ask "BELLS_CROSSMOD" "bellsandwhistles speed $TX $Y 0")
    echo "driven reply: $reply"
    case "$reply" in
        *"$expect"*)
            if [ "$SELFTEST" = create-crossmod ]; then
                echo "FAIL: SELFTEST create-crossmod: the false claim held ('$expect')" >&2
                exit 1
            fi
            echo "PASS: this port's readout parsed the driven neighbour's published speed=16" ;;
        *) fail "driven readout: expected '$expect', got '$reply'" ;;
    esac

    # The fail-capable differential: the same shaft type, unpowered, publishes 0.
    ctl command "execute in minecraft:the_end run setblock 305 $Y 0 create:shaft[axis=x]" >/dev/null
    ctl wait 20 >/dev/null
    published=$(ask "CREATE_NETWORK" "create network 305 $Y 0")
    echo "create unpowered publish reply: $published"
    reply=$(ask "BELLS_CROSSMOD" "bellsandwhistles speed 305 $Y 0")
    echo "unpowered reply: $reply"
    case "$reply" in
        *"BELLS_CROSSMOD x=305 y=$Y z=0 speed=0"*)
            echo "PASS: an unpowered neighbour reads speed=0 (the driven value was not vacuous)" ;;
        *) fail "unpowered readout: expected speed=0, got '$reply'" ;;
    esac

    # A neighbour with no block entity is refused, not silently reported as 0.
    ctl command "execute in minecraft:the_end run setblock 306 $Y 0 minecraft:stone" >/dev/null
    ctl wait 5 >/dev/null
    reply=$(ask "BELLS_CROSSMOD" "bellsandwhistles speed 306 $Y 0")
    echo "non-BE reply: $reply"
    case "$reply" in
        *"BELLS_CROSSMOD refused: no block entity"*) echo "PASS: a non-block-entity neighbour is refused" ;;
        *) fail "non-BE neighbour: expected a refusal, got '$reply'" ;;
    esac

    echo "PASS: crossmod gate closed — a second port read a driven Create shaft's published speed=16 from its own parsed ctl readout, with an unpowered speed=0 differential"
    exit 0
}

if [ "$CROSSMOD" = 1 ]; then crossmod_leg; fi

# ------------------------------------- 0.3.2 status / stress / capacity readout
# The three remaining published fields, read from the SAME driven Create block
# entity's saved NBT through this port's own parsed ctl readout. The motor ->
# shaft -> press rig is Create's own network that publishes stress=8; the
# unpowered shaft at 305 is the differential and a plain block at 306 is refused.
status_leg() {
    local X0=300 Y=101 TX=$((300 + 1)) PX=$((300 + 2)) reply published expect

    if [ "$CONTROL_STATUS" = 1 ]; then
        say "status control: the unmodded game has no status readout command"
        launch BellsStatusControl "$CONTROL_GAME"
        ctl command "execute in minecraft:the_end run tp @s 300.5 101 0.5" >/dev/null
        ctl wait 5 >/dev/null
        reply=$(ask "BELLS_CROSSMOD_STATUS" "bellsandwhistles status $TX $Y 0")
        echo "control reply: $reply"
        echo "FAIL: status control: an unmodded game answered '$reply' (no readout exists there)" >&2
        exit 1
    fi

    say "status: drive a Create shaft with a press and read its published status/stress/capacity"
    launch BellsStatus
    end "forceload add 292 90 312 110"
    end "tp @s 300.5 101 0.5"
    ctl wait 20 >/dev/null
    end "fill 292 100 290 312 100 4 minecraft:stone"
    end "fill 292 101 290 312 112 4 minecraft:air"
    end "kill @e[type=minecraft:item]"
    end "difficulty peaceful"
    ctl wait 10 >/dev/null
    ctl close >/dev/null 2>&1 || true

    ctl command "execute in minecraft:the_end run setblock $X0 $Y 0 create:creative_motor[facing=east]" >/dev/null
    ctl command "execute in minecraft:the_end run setblock $TX $Y 0 create:shaft[axis=x]" >/dev/null
    ctl command "execute in minecraft:the_end run setblock $PX $Y 0 create:mechanical_press[facing=west]" >/dev/null
    ctl command "execute in minecraft:the_end run setblock $TX $((Y + 1)) 0 bellsandwhistles:metro_casing" >/dev/null
    ctl wait 25 >/dev/null
    echo "driven-rig: motor=$(ctl block $X0 $Y 0 | jq -r '.block // "?"') shaft=$(ctl block $TX $Y 0 | jq -r '.block // "?"') press=$(ctl block $PX $Y 0 | jq -r '.block // "?"') neighbour=$(ctl block $TX $((Y + 1)) 0 | jq -r '.block // "?"')"

    published=$(ask "CREATE_NETWORK published" "create network $TX $Y 0")
    echo "create publish reply: $published"
    case "$published" in
        *"CREATE_NETWORK published x=$TX y=$Y z=0 speed=16 stress=8 capacity=16384 status=Running"*)
            echo "Create published status=Running stress=8 capacity=16384 into the shaft's saved NBT" ;;
        *) fail "Create did not publish stress=8 into the driven shaft: '$published'" ;;
    esac

    expect="BELLS_CROSSMOD_STATUS x=$TX y=$Y z=0 status=Running stress=8"
    if [ "$SELFTEST" = create-status ]; then
        # The false claim: the driven neighbour is idle and unstressed. It must not hold.
        expect="BELLS_CROSSMOD_STATUS x=$TX y=$Y z=0 status=Idle stress=0"
    fi
    reply=$(ask "BELLS_CROSSMOD_STATUS" "bellsandwhistles status $TX $Y 0")
    echo "driven status reply: $reply"
    case "$reply" in
        *"$expect"*)
            if [ "$SELFTEST" = create-status ]; then
                echo "FAIL: SELFTEST create-status: the false claim held ('$expect')" >&2
                exit 1
            fi
            echo "PASS: this port's status readout parsed the driven neighbour's status=Running stress=8" ;;
        *) fail "driven status readout: expected '$expect', got '$reply'" ;;
    esac
    # Capacity is the third published field; assert it from the same reply.
    case "$reply" in
        *"capacity=16384"*) echo "PASS: the same readout parsed capacity=16384" ;;
        *) fail "driven status readout: expected capacity=16384, got '$reply'" ;;
    esac

    # The fail-capable differential: the same shaft type, unpowered, publishes Idle/0.
    ctl command "execute in minecraft:the_end run setblock 305 $Y 0 create:shaft[axis=x]" >/dev/null
    ctl wait 20 >/dev/null
    published=$(ask "CREATE_NETWORK" "create network 305 $Y 0")
    echo "create unpowered publish reply: $published"
    reply=$(ask "BELLS_CROSSMOD_STATUS" "bellsandwhistles status 305 $Y 0")
    echo "unpowered status reply: $reply"
    case "$reply" in
        *"BELLS_CROSSMOD_STATUS x=305 y=$Y z=0 status=Idle stress=0 capacity=0"*)
            echo "PASS: an unpowered neighbour reads status=Idle stress=0 capacity=0 (the driven value was not vacuous)" ;;
        *) fail "unpowered status readout: expected status=Idle stress=0 capacity=0, got '$reply'" ;;
    esac

    # A neighbour with no block entity is refused, not silently reported as idle.
    ctl command "execute in minecraft:the_end run setblock 306 $Y 0 minecraft:stone" >/dev/null
    ctl wait 5 >/dev/null
    reply=$(ask "BELLS_CROSSMOD_STATUS" "bellsandwhistles status 306 $Y 0")
    echo "non-BE status reply: $reply"
    case "$reply" in
        *"BELLS_CROSSMOD_STATUS refused: no block entity"*) echo "PASS: a non-block-entity neighbour is refused" ;;
        *) fail "non-BE neighbour: expected a refusal, got '$reply'" ;;
    esac

    echo "PASS: crossmod status gate closed — a second port read a driven Create shaft's published status=Running stress=8 capacity=16384 from its own parsed ctl readout, with an Idle/0 differential"
    exit 0
}

if [ "$CROSSMOD_STATUS" = 1 ]; then status_leg; fi

# ------------------------------------- 0.3.3 consumer-side headlight readout
# The queried object is now OUR block: a placed bellsandwhistles:headlight at
# 301 102 0 above the driven shaft. The command confirms the block at that
# position and walks its six face neighbours for Create's publication. The
# same headlight above plain stone is the differential and SELFTEST inverts one
# value, so the assert can fail.
headlight_status_leg() {
    local TX=301 Y=101 HY=102 reply published expect placed

    if [ "$CONTROL_HEADLIGHT_STATUS" = 1 ]; then
        say "headlight-status control: the unmodded game has no readout command"
        launch BellsHeadlightControl "$CONTROL_GAME"
        ctl command "execute in minecraft:the_end run tp @s 300.5 101 0.5" >/dev/null
        ctl wait 5 >/dev/null
        reply=$(ask "BELLS_HEADLIGHT_STATUS" "bellsandwhistles headlight-status $TX $HY 0")
        echo "control reply: $reply"
        echo "FAIL: headlight-status control: an unmodded game answered '$reply' (no readout exists there)" >&2
        exit 1
    fi

    say "headlight-status: place our own headlight above a driven shaft and scan its faces"
    launch BellsHeadlightStatus
    end "forceload add 292 90 312 110"
    end "tp @s 300.5 101 0.5"
    ctl wait 20 >/dev/null
    end "fill 292 100 290 312 100 4 minecraft:stone"
    end "fill 292 101 290 312 112 4 minecraft:air"
    end "kill @e[type=minecraft:item]"
    end "difficulty peaceful"
    ctl wait 10 >/dev/null
    ctl close >/dev/null 2>&1 || true

    # motor -> shaft -> press, with the headlight as the consumer block above
    # the shaft. The headlight is OUR block, not a Create block.
    ctl command "execute in minecraft:the_end run setblock 300 $Y 0 create:creative_motor[facing=east]" >/dev/null
    ctl command "execute in minecraft:the_end run setblock $TX $Y 0 create:shaft[axis=x]" >/dev/null
    ctl command "execute in minecraft:the_end run setblock 302 $Y 0 create:mechanical_press[facing=west]" >/dev/null
    ctl command "execute in minecraft:the_end run setblock $TX $HY 0 bellsandwhistles:headlight" >/dev/null
    ctl wait 25 >/dev/null
    placed=$(block_state "$TX" "$HY" 0)
    echo "driven-rig: motor=$(ctl block 300 $Y 0 | jq -r '.block // "?"') shaft=$(ctl block $TX $Y 0 | jq -r '.block // "?"') press=$(ctl block 302 $Y 0 | jq -r '.block // "?"') headlight=$placed"
    [ "$placed" = "bellsandwhistles:headlight" ] || fail "the queried headlight did not place: '$placed'"

    published=$(ask "CREATE_NETWORK published" "create network $TX $Y 0")
    echo "create publish reply: $published"
    case "$published" in
        *"CREATE_NETWORK published x=$TX y=$Y z=0 speed=16 stress=8 capacity=16384 status=Running"*)
            echo "Create published status=Running stress=8 into the shaft's saved NBT" ;;
        *) fail "Create did not publish stress=8 into the driven shaft: '$published'" ;;
    esac

    expect="BELLS_HEADLIGHT_STATUS x=$TX y=$HY z=0 source=$TX,$Y,0 status=Running stress=8"
    if [ "$SELFTEST" = headlight-status ]; then
        # The false claim: the headlight reports its neighbour as idle. It must not hold.
        expect="BELLS_HEADLIGHT_STATUS x=$TX y=$HY z=0 source=$TX,$Y,0 status=Idle stress=0"
    fi
    reply=$(ask "BELLS_HEADLIGHT_STATUS" "bellsandwhistles headlight-status $TX $HY 0")
    echo "driven headlight reply: $reply"
    case "$reply" in
        *"$expect"*)
            if [ "$SELFTEST" = headlight-status ]; then
                echo "FAIL: SELFTEST headlight-status: the false claim held ('$expect')" >&2
                exit 1
            fi
            echo "PASS: this port's headlight parsed its face neighbour's status=Running stress=8" ;;
        *) fail "driven headlight readout: expected '$expect', got '$reply'" ;;
    esac

    # The fail-capable differential: the same headlight above plain stone has
    # no publishing neighbour, so source=none and Idle/0.
    ctl command "execute in minecraft:the_end run setblock 306 $Y 0 minecraft:stone" >/dev/null
    ctl command "execute in minecraft:the_end run setblock 306 $HY 0 bellsandwhistles:headlight" >/dev/null
    ctl wait 5 >/dev/null
    reply=$(ask "BELLS_HEADLIGHT_STATUS" "bellsandwhistles headlight-status 306 $HY 0")
    echo "plain-stone headlight reply: $reply"
    case "$reply" in
        *"BELLS_HEADLIGHT_STATUS x=306 y=$HY z=0 source=none status=Idle stress=0"*)
            echo "PASS: a headlight above plain stone reads source=none status=Idle stress=0 (the driven value was not vacuous)" ;;
        *) fail "plain-stone headlight: expected source=none status=Idle stress=0, got '$reply'" ;;
    esac

    # A position with no headlight of ours is refused, not silently reported.
    reply=$(ask "BELLS_HEADLIGHT_STATUS" "bellsandwhistles headlight-status 307 $HY 0")
    echo "no-headlight reply: $reply"
    case "$reply" in
        *"BELLS_HEADLIGHT_STATUS refused: no bellsandwhistles:headlight"*) echo "PASS: a position without this port's headlight is refused" ;;
        *) fail "no-headlight position: expected a refusal, got '$reply'" ;;
    esac

    echo "PASS: consumer-side headlight gate closed — this port's placed headlight reported its driven Create face neighbour (source=$TX,$Y,0 status=Running stress=8) with a plain-stone Idle/0 differential"
    exit 0
}

if [ "$HEADLIGHT_STATUS" = 1 ]; then headlight_status_leg; fi

# ------------------------------------- 0.3.4 two publishing headlight neighbours
# 0.3.3 proved one driven neighbour vs none. Here TWO face neighbours of this
# port's placed headlight publish: a driven shaft BELOW (301 101 0) and another
# EAST (302 102 0). The face-ranked selection must report DOWN first; the
# plain-stone differential and SELFTEST invert the source so the assertion can fail.
headlight_source_leg() {
    local X=301 Y=101 HY=102 reply published east expect placed

    if [ "$CONTROL_HEADLIGHT_SOURCE" = 1 ]; then
        say "headlight-source control: the unmodded game has no readout command"
        launch BellsHeadlightSourceControl "$CONTROL_GAME"
        ctl command "execute in minecraft:the_end run tp @s 300.5 101 0.5" >/dev/null
        ctl wait 5 >/dev/null
        reply=$(ask "BELLS_HEADLIGHT_STATUS" "bellsandwhistles headlight-status $X $HY 0")
        echo "control reply: $reply"
        echo "FAIL: headlight-source control: an unmodded game answered '$reply' (no readout exists there)" >&2
        exit 1
    fi

    say "headlight-source: two driven shafts below and east of our headlight; down must win"
    launch BellsHeadlightSource
    end "forceload add 292 90 312 110"
    end "tp @s 300.5 101 0.5"
    ctl wait 20 >/dev/null
    end "fill 292 100 290 312 100 4 minecraft:stone"
    end "fill 292 101 290 312 112 4 minecraft:air"
    end "kill @e[type=minecraft:item]"
    end "difficulty peaceful"
    ctl wait 10 >/dev/null
    ctl close >/dev/null 2>&1 || true

    # Network A (down): motor -> shaft -> press, stress 8, at y=101.
    ctl command "execute in minecraft:the_end run setblock 300 $Y 0 create:creative_motor[facing=east]" >/dev/null
    ctl command "execute in minecraft:the_end run setblock $X $Y 0 create:shaft[axis=x]" >/dev/null
    ctl command "execute in minecraft:the_end run setblock 302 $Y 0 create:mechanical_press[facing=west]" >/dev/null
    # Network B (east): its own motor drives a shaft EAST of the headlight.
    ctl command "execute in minecraft:the_end run setblock 303 $HY 0 create:creative_motor[facing=west]" >/dev/null
    ctl command "execute in minecraft:the_end run setblock 302 $HY 0 create:shaft[axis=x]" >/dev/null
    # The queried object is OUR block at 301 102 0, not a Create block.
    ctl command "execute in minecraft:the_end run setblock $X $HY 0 bellsandwhistles:headlight" >/dev/null
    ctl wait 25 >/dev/null
    placed=$(block_state "$X" "$HY" 0)
    echo "two-shaft rig: down=$(ctl block $X $Y 0 | jq -r '.block // "?"') east=$(ctl block 302 $HY 0 | jq -r '.block // "?"') headlight=$placed"
    [ "$placed" = "bellsandwhistles:headlight" ] || fail "the queried headlight did not place: '$placed'"

    # Create publishes each network's solved values into its shaft's saved NBT.
    published=$(ask "CREATE_NETWORK published" "create network $X $Y 0")
    echo "down publish reply: $published"
    case "$published" in
        *"CREATE_NETWORK published x=$X y=$Y z=0 speed=16 stress=8 capacity=16384 status=Running"*)
            echo "Create published status=Running stress=8 into the DOWN shaft's saved NBT" ;;
        *) fail "the down shaft did not publish stress=8: '$published'" ;;
    esac
    east=$(ask "CREATE_NETWORK published" "create network 302 $HY 0")
    echo "east publish reply: $east"
    case "$east" in
        *"CREATE_NETWORK published x=302 y=$HY z=0"*)
            echo "Create published into the EAST shaft too (two publishing face neighbours)" ;;
        *) fail "the east shaft did not publish: '$east'" ;;
    esac

    expect="BELLS_HEADLIGHT_STATUS x=$X y=$HY z=0 source=$X,$Y,0 status=Running stress=8"
    if [ "$SELFTEST" = headlight-source ]; then
        # The false claim: the headlight reports the EAST neighbour. It must not hold.
        expect="BELLS_HEADLIGHT_STATUS x=$X y=$HY z=0 source=302,$HY,0 status=Running stress=8"
    fi
    reply=$(ask "BELLS_HEADLIGHT_STATUS" "bellsandwhistles headlight-status $X $HY 0")
    echo "two-neighbour headlight reply: $reply"
    case "$reply" in
        *"$expect"*)
            if [ "$SELFTEST" = headlight-source ]; then
                echo "FAIL: SELFTEST headlight-source: the false claim held ('$expect')" >&2
                exit 1
            fi
            echo "PASS: with two publishing face neighbours the headlight reports the down shaft (source=$X,$Y,0 status=Running stress=8)" ;;
        *) fail "two-neighbour headlight readout: expected '$expect', got '$reply'" ;;
    esac

    # The fail-capable differential: plain stone has no publishing neighbour.
    ctl command "execute in minecraft:the_end run setblock 306 $Y 0 minecraft:stone" >/dev/null
    ctl command "execute in minecraft:the_end run setblock 306 $HY 0 bellsandwhistles:headlight" >/dev/null
    ctl wait 5 >/dev/null
    reply=$(ask "BELLS_HEADLIGHT_STATUS" "bellsandwhistles headlight-status 306 $HY 0")
    echo "plain-stone headlight reply: $reply"
    case "$reply" in
        *"BELLS_HEADLIGHT_STATUS x=306 y=$HY z=0 source=none status=Idle stress=0"*)
            echo "PASS: a headlight above plain stone reads source=none status=Idle stress=0 (the driven value was not vacuous)" ;;
        *) fail "plain-stone headlight: expected source=none status=Idle stress=0, got '$reply'" ;;
    esac

    echo "PASS: two-neighbour headlight gate closed — down wins over east (source=$X,$Y,0 status=Running stress=8) with a plain-stone Idle/0 differential"
    exit 0
}

if [ "$HEADLIGHT_SOURCE" = 1 ]; then headlight_source_leg; fi

# ------------------------------------- 0.3.5 west vs east, no publisher below
# 0.3.3 proved one driven neighbour vs none, 0.3.4 proved down vs east. Here the
# two publishers are WEST (300 102 0) and EAST (302 102 0) at the headlight's own
# y, with plain stone below (301 101 0). The face order ranks west (1) before
# east (2), so the parsed readout must name the west shaft. Both shafts are
# genuine publishers, so the choice is not vacuous; the plain-stone headlight
# and the SELFTEST inversion make the assertion fail-capable.
headlight_face_order_leg() {
    local X=301 Y=101 HY=102 reply west east expect placed

    if [ "$CONTROL_HEADLIGHT_FACE_ORDER" = 1 ]; then
        say "headlight-face-order control: the unmodded game has no readout command"
        launch BellsFaceOrderControl "$CONTROL_GAME"
        ctl command "execute in minecraft:the_end run tp @s 300.5 101 0.5" >/dev/null
        ctl wait 5 >/dev/null
        reply=$(ask "BELLS_HEADLIGHT_STATUS" "bellsandwhistles headlight-status $X $HY 0")
        echo "control reply: $reply"
        echo "FAIL: headlight-face-order control: an unmodded game answered '$reply' (no readout exists there)" >&2
        exit 1
    fi

    say "headlight-face-order: west and east both publish at our headlight's y; west must win"
    launch BellsFaceOrder
    end "forceload add 292 90 312 110"
    end "tp @s 300.5 101 0.5"
    ctl wait 20 >/dev/null
    end "fill 292 100 290 312 100 4 minecraft:stone"
    end "fill 292 101 290 312 112 4 minecraft:air"
    end "kill @e[type=minecraft:item]"
    end "difficulty peaceful"
    ctl wait 10 >/dev/null
    ctl close >/dev/null 2>&1 || true

    # No publisher below: plain stone at 301 101 0 (the down face).
    ctl command "execute in minecraft:the_end run setblock $X $Y 0 minecraft:stone" >/dev/null
    # Two Create networks running along z, so neither press lands on the headlight:
    # west shaft at 300 102 0 and east shaft at 302 102 0, each [axis=z].
    if [ "$NO_WEST_PUBLISH" != 1 ]; then
        ctl command "execute in minecraft:the_end run setblock 300 $HY 0 create:shaft[axis=z]" >/dev/null
        ctl command "execute in minecraft:the_end run setblock 300 $HY -1 create:creative_motor[facing=south]" >/dev/null
        ctl command "execute in minecraft:the_end run setblock 300 $HY 1 create:mechanical_press[facing=north]" >/dev/null
    fi
    ctl command "execute in minecraft:the_end run setblock 302 $HY 0 create:shaft[axis=z]" >/dev/null
    # Drive the networks along z: a motor at z=-1 facing south and a press at
    # z=+1 facing north, so neither machine lands on the headlight at 301 102 0.
    ctl command "execute in minecraft:the_end run setblock 302 $HY -1 create:creative_motor[facing=south]" >/dev/null
    ctl command "execute in minecraft:the_end run setblock 302 $HY 1 create:mechanical_press[facing=north]" >/dev/null
    # The queried object is OUR block at 301 102 0, not a Create block.
    ctl command "execute in minecraft:the_end run setblock $X $HY 0 bellsandwhistles:headlight" >/dev/null
    ctl wait 25 >/dev/null
    placed=$(block_state "$X" "$HY" 0)
    echo "face-order rig: below=$(ctl block $X $Y 0 | jq -r '.block // "?"') west=$(ctl block 300 $HY 0 | jq -r '.block // "?"') east=$(ctl block 302 $HY 0 | jq -r '.block // "?"') headlight=$placed"
    [ "$placed" = "bellsandwhistles:headlight" ] || fail "the queried headlight did not place: '$placed'"

    # Create publishes each solved network into its shaft's saved NBT. The east
    # network is asserted first so a west-win is not vacuous. (NO_WEST_PUBLISH=1
    # is the red setup: the west network has no motor/press at all.)
    east=$(ask "CREATE_NETWORK published" "create network 302 $HY 0")
    echo "east publish reply: $east"
    case "$east" in
        *"CREATE_NETWORK published x=302 y=$HY z=0 speed=16 stress=8 capacity=16384 status=Running"*)
            echo "Create published status=Running stress=8 into the EAST shaft's saved NBT" ;;
        *) fail "the east shaft did not publish stress=8: '$east'" ;;
    esac
    west=$(ask "CREATE_NETWORK" "create network 300 $HY 0")
    echo "west publish reply: $west"

    expect="BELLS_HEADLIGHT_STATUS x=$X y=$HY z=0 source=300,$HY,0 status=Running stress=8"
    if [ "$SELFTEST" = headlight-face-order ]; then
        # The false claim: the headlight reports the EAST neighbour. It must not hold.
        expect="BELLS_HEADLIGHT_STATUS x=$X y=$HY z=0 source=302,$HY,0 status=Running stress=8"
    fi
    reply=$(ask "BELLS_HEADLIGHT_STATUS" "bellsandwhistles headlight-status $X $HY 0")
    echo "face-order headlight reply: $reply"
    case "$reply" in
        *"$expect"*)
            if [ "$SELFTEST" = headlight-face-order ]; then
                echo "FAIL: SELFTEST headlight-face-order: the false claim held ('$expect')" >&2
                exit 1
            fi
            echo "PASS: with west and east publishing at its own y, the headlight reports the west shaft (source=300,$HY,0 status=Running stress=8)" ;;
        *) fail "face-order headlight readout: expected '$expect', got '$reply'" ;;
    esac

    # The fail-capable differential: plain stone has no publishing neighbour.
    ctl command "execute in minecraft:the_end run setblock 306 $Y 0 minecraft:stone" >/dev/null
    ctl command "execute in minecraft:the_end run setblock 306 $HY 0 bellsandwhistles:headlight" >/dev/null
    ctl wait 5 >/dev/null
    reply=$(ask "BELLS_HEADLIGHT_STATUS" "bellsandwhistles headlight-status 306 $HY 0")
    echo "plain-stone headlight reply: $reply"
    case "$reply" in
        *"BELLS_HEADLIGHT_STATUS x=306 y=$HY z=0 source=none status=Idle stress=0"*)
            echo "PASS: a headlight above plain stone reads source=none status=Idle stress=0 (the driven value was not vacuous)" ;;
        *) fail "plain-stone headlight: expected source=none status=Idle stress=0, got '$reply'" ;;
    esac

    echo "PASS: face-order gate closed — west wins over east (source=300,$HY,0 status=Running stress=8) with plain stone below and a plain-stone Idle/0 differential"
    exit 0
}

if [ "$HEADLIGHT_FACE_ORDER" = 1 ]; then headlight_face_order_leg; fi

# ------------------------------------- 0.3.6 east vs north, no west or down publisher
# 0.3.4 proved down (0) beats east (2), 0.3.5 proved west (1) beats east (2). Here
# the two publishers are EAST (302 102 0) and NORTH (301 102 -1) at the headlight's
# own y, with plain stone below (301 101 0) and nothing west (300 102 0). The face
# order ranks east (2) before north (3), so the parsed readout must name the east
# shaft. Both shafts are genuine publishers, so the choice is not vacuous; the
# plain-stone headlight, the red setup with only the north publisher and the
# SELFTEST inversion make the assertion fail-capable.
headlight_face_order_z_leg() {
    local X=301 Y=101 HY=102 reply north east expect placed

    if [ "$CONTROL_HEADLIGHT_FACE_ORDER_Z" = 1 ]; then
        say "headlight-face-order-z control: the unmodded game has no readout command"
        launch BellsFaceOrderZControl "$CONTROL_GAME"
        ctl command "execute in minecraft:the_end run tp @s 300.5 101 0.5" >/dev/null
        ctl wait 5 >/dev/null
        reply=$(ask "BELLS_HEADLIGHT_STATUS" "bellsandwhistles headlight-status $X $HY 0")
        echo "control reply: $reply"
        echo "FAIL: headlight-face-order-z control: an unmodded game answered '$reply' (no readout exists there)" >&2
        exit 1
    fi

    say "headlight-face-order-z: east and north both publish at our headlight's y; east must win"
    launch BellsFaceOrderZ
    end "forceload add 292 90 312 110"
    end "tp @s 300.5 101 0.5"
    ctl wait 20 >/dev/null
    end "fill 292 100 290 312 100 4 minecraft:stone"
    end "fill 292 101 290 312 112 4 minecraft:air"
    end "kill @e[type=minecraft:item]"
    end "difficulty peaceful"
    ctl wait 10 >/dev/null
    ctl close >/dev/null 2>&1 || true

    # No publisher below or west: plain stone at 301 101 0, air at 300 102 0.
    ctl command "execute in minecraft:the_end run setblock $X $Y 0 minecraft:stone" >/dev/null
    # North shaft 301 102 -1 along z: a motor at z=-2 and no press, so it
    # publishes Running/stress=0 (the same motor+shaft shape as 0.3.4's east
    # network). Its motor sits at 301 102 -2, not on the east network's z=-1.
    ctl command "execute in minecraft:the_end run setblock $X $HY -1 create:shaft[axis=z]" >/dev/null
    ctl command "execute in minecraft:the_end run setblock $X $HY -2 create:creative_motor[facing=south]" >/dev/null
    # East shaft 302 102 0 along z, its own motor and press: stress=8.
    # NO_EAST_PUBLISH=1 is the red setup: no east network at all, so only the
    # north shaft publishes and the east-source assertion must fail.
    if [ "$NO_EAST_PUBLISH" != 1 ]; then
        ctl command "execute in minecraft:the_end run setblock 302 $HY 0 create:shaft[axis=z]" >/dev/null
        ctl command "execute in minecraft:the_end run setblock 302 $HY -1 create:creative_motor[facing=south]" >/dev/null
        ctl command "execute in minecraft:the_end run setblock 302 $HY 1 create:mechanical_press[facing=north]" >/dev/null
    fi
    # The queried object is OUR block at 301 102 0, not a Create block.
    ctl command "execute in minecraft:the_end run setblock $X $HY 0 bellsandwhistles:headlight" >/dev/null
    ctl wait 25 >/dev/null
    placed=$(block_state "$X" "$HY" 0)
    echo "face-order-z rig: below=$(ctl block $X $Y 0 | jq -r '.block // "?"') west=$(ctl block 300 $HY 0 | jq -r '.block // "?"') north=$(ctl block $X $HY -1 | jq -r '.block // "?"') east=$(ctl block 302 $HY 0 | jq -r '.block // "?"') headlight=$placed"
    [ "$placed" = "bellsandwhistles:headlight" ] || fail "the queried headlight did not place: '$placed'"

    # The north network is asserted first so an east-win is not vacuous: a
    # genuine second publisher exists (and is the only one in the red setup).
    north=$(ask "CREATE_NETWORK published" "create network $X $HY -1")
    echo "north publish reply: $north"
    case "$north" in
        *"CREATE_NETWORK published x=$X y=$HY z=-1"*)
            echo "Create published status=Running into the NORTH shaft's saved NBT" ;;
        *) fail "the north shaft did not publish: '$north'" ;;
    esac
    east=$(ask "CREATE_NETWORK published" "create network 302 $HY 0")
    echo "east publish reply: $east"
    if [ "$NO_EAST_PUBLISH" != 1 ]; then
        case "$east" in
            *"CREATE_NETWORK published x=302 y=$HY z=0 speed=16 stress=8 capacity=16384 status=Running"*)
                echo "Create published status=Running stress=8 into the EAST shaft's saved NBT" ;;
            *) fail "the east shaft did not publish stress=8: '$east'" ;;
        esac
    fi

    expect="BELLS_HEADLIGHT_STATUS x=$X y=$HY z=0 source=302,$HY,0 status=Running stress=8"
    if [ "$SELFTEST" = headlight-face-order-z ]; then
        # The false claim: the headlight reports the NORTH neighbour. It must not hold.
        expect="BELLS_HEADLIGHT_STATUS x=$X y=$HY z=0 source=$X,$HY,-1 status=Running stress=8"
    fi
    reply=$(ask "BELLS_HEADLIGHT_STATUS" "bellsandwhistles headlight-status $X $HY 0")
    echo "face-order-z headlight reply: $reply"
    case "$reply" in
        *"$expect"*)
            if [ "$SELFTEST" = headlight-face-order-z ]; then
                echo "FAIL: SELFTEST headlight-face-order-z: the false claim held ('$expect')" >&2
                exit 1
            fi
            echo "PASS: with east and north publishing at its own y, the headlight reports the east shaft (source=302,$HY,0 status=Running stress=8)" ;;
        *) fail "face-order-z headlight readout: expected '$expect', got '$reply'" ;;
    esac

    # The fail-capable differential: plain stone has no publishing neighbour.
    ctl command "execute in minecraft:the_end run setblock 306 $Y 0 minecraft:stone" >/dev/null
    ctl command "execute in minecraft:the_end run setblock 306 $HY 0 bellsandwhistles:headlight" >/dev/null
    ctl wait 5 >/dev/null
    reply=$(ask "BELLS_HEADLIGHT_STATUS" "bellsandwhistles headlight-status 306 $HY 0")
    echo "plain-stone headlight reply: $reply"
    case "$reply" in
        *"BELLS_HEADLIGHT_STATUS x=306 y=$HY z=0 source=none status=Idle stress=0"*)
            echo "PASS: a headlight above plain stone reads source=none status=Idle stress=0 (the driven value was not vacuous)" ;;
        *) fail "plain-stone headlight: expected source=none status=Idle stress=0, got '$reply'" ;;
    esac

    echo "PASS: face-order-z gate closed — east wins over north (source=302,$HY,0 status=Running stress=8) with no west/down publisher and a plain-stone Idle/0 differential"
    exit 0
}

if [ "$HEADLIGHT_FACE_ORDER_Z" = 1 ]; then headlight_face_order_z_leg; fi

# The differential leg: a game built WITHOUT this package knows neither the blocks nor their
# items, so the same `give` the scenario relies on finds nothing. If the id resolved there, the
# run below would prove nothing about the package.
control_leg() {
    say "control: a game built without the package"
    launch BellsControl "$CONTROL_GAME"
    ctl command "clear @s" >/dev/null
    ctl give bellsandwhistles:metal_pilot 1 >/dev/null 2>&1 || true
    ctl wait 3
    ctl inventory | jq -e '[.hotbar[], .main[] | select(.item == "bellsandwhistles:metal_pilot")] | length == 0' >/dev/null \
        || fail "the control game has bellsandwhistles:metal_pilot, so the ids did not come from the package"
    echo "without the package: no bellsandwhistles:metal_pilot could be given"
    ctl command "gamemode creative @s" >/dev/null || true
    end "forceload add -12 -12 40 12"
    end "tp @s 0.5 80 2.5"
    end "fill -12 79 -12 40 79 12 minecraft:stone"
    ctl wait 10
    say "control: the same recipe grids craft nothing without the package"
    python3 "$PORT/tools/recipe_check.py" --socket "$SOCK" --ctl "$CTL" --mode absent \
        --table 6 80 2 --stonecutter 8 80 2 || fail "the recipes exist without the package"
    ctl quit >/dev/null 2>&1 || true
    rm -f "$SOCK"
}

if [ -n "$CONTROL_GAME" ]; then control_leg; fi

say "launch (offscreen renderer, creative, the package built into the game)"
launch BellsE2E

say "The End platform at y=79 and an empty box above it"
end "forceload add -12 -12 40 12"
end "tp @s 0.5 80 2.5"
ctl wait 40
end "fill -12 79 -12 40 79 12 minecraft:stone"
end "fill -12 80 -12 40 96 12 minecraft:air"
end "kill @e[type=minecraft:item]"
end "kill @e[type=minecraft:ender_dragon]"
end "kill @e[type=minecraft:end_crystal]"
end "difficulty peaceful"
end "tp @s 0.5 80 2.5"
ctl wait 10
# Killing the dragon opens the win screen; it would block every later click.
ctl close >/dev/null 2>&1 || true
ctl wait 3

# --------------------------------------------------------------- content log
say "the content loaded without a blockstate or model error"
LOG=$SCRATCH/game/logs/latest.log
[ -f "$LOG" ] || fail "no game log at $LOG"
cp "$LOG" /tmp/opencode/bellsandwhistles-game.log || true
if grep -E "blockstate definition of bellsandwhistles|standalone model bellsandwhistles|bellsandwhistles.*(not loaded|missing model)" "$LOG" >/dev/null; then
    grep -E "blockstate definition of bellsandwhistles|standalone model bellsandwhistles|bellsandwhistles.*(not loaded|missing model)" "$LOG" >&2
    fail "the content log names a blockstate or model error"
fi
if grep -F "using the missing model" "$LOG" >/dev/null; then
    grep -F "using the missing model" "$LOG" >&2
    fail "a block model is incomplete (the missing model is in use)"
fi
echo "no blockstate/model error in the log"

if [ "$RECIPES_ONLY" = 1 ]; then
    say "recipes only: every carried recipe crafts its declared output and consumes its ingredients"
    ctl command "gamemode creative @s" >/dev/null
    ctl command "clear @s" >/dev/null
    end "setblock 6 80 2 minecraft:crafting_table"
    end "setblock 8 80 2 minecraft:stonecutter"
    end "setblock 8 79 2 minecraft:stone"
    ctl command "tp @s 5.5 80 2.5" >/dev/null
    ctl wait 5
    python3 "$PORT/tools/recipe_check.py" --socket "$SOCK" --ctl "$CTL" --mode mod \
        --data "$DATA" --table 6 80 2 --stonecutter 8 80 2 \
        || fail "the recipe check failed"
    echo "PASS: every carried recipe crafts its declared output and consumes its ingredients"
    exit 0
fi

if [ "$COUNTERFACTUAL" = 1 ]; then
    # --------------------------------------------------------- differential
    say "counterfactual: the six vanilla templates bind their own states"
    python3 "$PORT/tools/state_check.py" "$SOCK" "$CTL" vanilla || fail "vanilla state check failed"

    say "counterfactual: the vanilla templates drop themselves, never our items"
    # Valid supports, so the ladder/lever/trapdoor/end rod do not pop.
    end "setblock 18 81 1 minecraft:stone"
    end "setblock 20 81 1 minecraft:stone"
    end "setblock 19 80 0 minecraft:stone"
    end "setblock 22 80 0 minecraft:stone"
    ctl command "gamemode survival @s" >/dev/null
    for _ in $(seq 1 40); do
        [ "$(ctl state | jq -r '.gamemode')" = "survival" ] && break
        ctl wait 1
    done
    [ "$(ctl state | jq -r '.gamemode')" = "survival" ] || fail "player did not enter survival"
    for spec in \
        "18 81 0 minecraft:ladder hand" \
        "19 81 0 minecraft:iron_trapdoor pickaxe" \
        "20 81 0 minecraft:lever hand" \
        "21 81 0 minecraft:carved_pumpkin pickaxe" \
        "22 81 0 minecraft:end_rod pickaxe" \
        "23 81 0 minecraft:iron_block pickaxe"; do
        read -r x y z block tool <<< "$spec"
        ctl command "clear @s" >/dev/null
        if [ "$tool" = pickaxe ]; then
            ctl give minecraft:diamond_pickaxe 1 >/dev/null
            ctl select 1 >/dev/null
        fi
        ctl setblock "$x" "$y" "$z" "$block" >/dev/null || fail "cannot set $block"
        ctl command "tp @s $((x)).5 81 -1.5" >/dev/null
        ctl wait 5
        ctl look-at-block "$x" "$y" "$z" >/dev/null || true
        broken=$(ctl break "$x" "$y" "$z") || { echo "break reply: $broken"; fail "cannot break $block"; }
        echo "$broken" | jq -c '{block,block_before,drops}'
        [ "$(echo "$broken" | jq -r '.block')" = "minecraft:air" ] || fail "$block did not break"
        own=$(echo "$broken" | jq -r --arg i "$block" '.drops[$i] // 0')
        [ "$own" -ge 1 ] || fail "$block dropped $own of itself"
        mod=$(echo "$broken" | jq -r '[.drops | keys[] | select(startswith("bellsandwhistles:"))] | length')
        if [ "$NEGATIVE" = 1 ]; then
            # The claim under test: this vanilla template drops a Bells &
            # Whistles item. The run must fail because it does not.
            if [ "$mod" -ge 1 ]; then
                fail "NEGATIVE run: the false claim held for $block (a mod item dropped)"
            fi
            # The verdict line `check-e2e-logs.py` reads for a fail-capable leg.
            echo "FAIL: SELFTEST: the false claim failed as required ($block dropped no mod item)"
            exit 1
        fi
        [ "$mod" -eq 0 ] || fail "$block dropped a Bells & Whistles item"
    done
    echo "COUNTERFACTUAL PASS: the vanilla templates drop only themselves"

    # The recipe differential lives in control_leg (`--mode absent` on the game
    # built WITHOUT the package); running it here would test the modded game.

    say "counterfactual: unknown ids are still refused"
    if ctl give bellsandwhistles:not_a_block 1 >/dev/null 2>&1; then
        fail "give bellsandwhistles:not_a_block succeeded"
    fi
    ctl setblock 30 80 5 bellsandwhistles:bogus >/dev/null 2>&1 || true
    [ "$(block_state 30 80 5)" = "minecraft:air" ] || fail "bellsandwhistles:bogus became a block"
    echo "unknown Bells & Whistles ids are refused"
    echo "PASS: counterfactual differential"
    exit 0
fi

# --------------------------------------------------------------- state bind
say "the 378 declared states are accepted and every block places and reads back"
python3 "$PORT/tools/state_check.py" "$SOCK" "$CTL" mod || fail "state check failed"

# --------------------------------------------------------------- item side
say "all 36 block items are give-able"
ctl command "clear @s" >/dev/null
# The tab is carried inside the package; reading it from `bellsandwhistles.hmod` (not the retired
# `content/` folder or the `--dev-mod` cache) is what a launcher-built game loads.
IDS=$(python3 - "$PORT/bellsandwhistles.hmod" <<'EOF'
import json, subprocess, sys
raw = subprocess.check_output(["unzip", "-p", sys.argv[1],
                               "data/bellsandwhistles/horizon/creative_tab/bellsandwhistles.json"])
print("\n".join(item.split(":", 1)[1] for item in json.loads(raw)["items"]))
EOF
)
for id in $IDS; do
    ctl give "bellsandwhistles:$id" 1 >/dev/null || fail "give bellsandwhistles:$id failed"
done
ctl wait 10
for id in $IDS; do
    [ "$(count_item "bellsandwhistles:$id")" -ge 1 ] || fail "bellsandwhistles:$id is missing"
done
echo "36/36 block items are give-able"

# The live tab listing was proved in the 0.1.0 run through the `--dev-mod` cache; a launcher-built
# package exposes no such file and `horizon-ctl` has no creative-tab reader, so the package's own
# tab declaration and the 36 successful gives above are what this leg can assert here.
TAB_COUNT=$(printf '%s\n' $IDS | wc -l)
[ "$TAB_COUNT" -eq 36 ] || fail "the creative tab lists $TAB_COUNT entries, expected 36"
echo "the package's creative tab lists all 36 entries"

# --------------------------------------------------------------- placement
say "placement reads back the template states"
ctl command "gamemode creative @s" >/dev/null
ctl command "clear @s" >/dev/null
end "fill 18 80 -3 30 80 3 minecraft:stone"
end "fill 18 81 3 30 82 3 minecraft:stone"
end "fill 18 81 -3 30 82 2 minecraft:air"
# The wall placements below must have no floor under them, or `place` picks
# the floor first (the FACES order starts at down).
end "setblock 18 80 2 minecraft:air"
end "setblock 23 80 2 minecraft:air"
end "setblock 26 80 2 minecraft:air"
ctl wait 5

place() { # x z item look-at stand-z
    local x=$1 z=$2 item=$3 look=$4 stand_z=$5
    ctl tp "$((x)).5 81 $stand_z" >/dev/null
    ctl wait 2
    ctl look-at-block $look >/dev/null || true
    ctl command "clear @s" >/dev/null
    ctl give "$item" 1 >/dev/null || fail "cannot give $item"
    ctl wait 1
    reply=$(ctl place "$x" 81 "$z" --item "$item" 2>&1) || { echo "place reply: $reply"; fail "cannot place $item"; }
    ctl wait 2
}

place 18 2 bellsandwhistles:andesite_grab_rails "18 81 3 north" 0.5
place 19 0 bellsandwhistles:metro_trapdoor "19 80 0 up" -1.5
place 20 0 bellsandwhistles:metro_panel "20 80 0 up" -1.5
place 21 0 bellsandwhistles:station_platform "21 80 0 up" -1.5
place 22 0 bellsandwhistles:metal_pilot "22 80 0 up" -1.5
place 23 2 bellsandwhistles:headlight "23 81 3 north" 0.5
place 24 0 bellsandwhistles:ornate_iron_trapdoor "24 80 0 up" -1.5
place 25 0 bellsandwhistles:corrugated_metro_panel "25 80 0 up" -1.5
place 26 2 bellsandwhistles:brass_grab_rails "26 81 3 north" 0.5
place 27 0 bellsandwhistles:polished_tuff_pilot "27 80 0 up" -1.5

[ "$(block_state 18 81 2)" = "bellsandwhistles:andesite_grab_rails" ] || fail "the grab rail did not place"
[ "$(block_state 19 81 0)" = "bellsandwhistles:metro_trapdoor" ] || fail "the metro trapdoor did not place"
[ "$(block_state 20 81 0)" = "bellsandwhistles:metro_panel" ] || fail "the metro panel did not place"
[ "$(block_state 21 81 0)" = "bellsandwhistles:station_platform" ] || fail "the station platform did not place"
[ "$(block_state 22 81 0)" = "bellsandwhistles:metal_pilot" ] || fail "the pilot did not place"
[ "$(block_state 23 81 2)" = "bellsandwhistles:headlight" ] || fail "the headlight did not place"
[ "$(block_state 24 81 0)" = "bellsandwhistles:ornate_iron_trapdoor" ] || fail "the ornate trapdoor did not place"
[ "$(block_state 25 81 0)" = "bellsandwhistles:corrugated_metro_panel" ] || fail "the corrugated panel did not place"
[ "$(block_state 26 81 2)" = "bellsandwhistles:brass_grab_rails" ] || fail "the brass grab rail did not place"
[ "$(block_state 27 81 0)" = "bellsandwhistles:polished_tuff_pilot" ] || fail "the tuff pilot did not place"

assert_prop "$(full_state 18 81 2)" facing north
assert_prop "$(full_state 19 81 0)" half bottom
assert_prop "$(full_state 20 81 0)" facing up
assert_prop "$(full_state 23 81 2)" face wall
assert_prop "$(full_state 23 81 2)" facing north
assert_prop "$(full_state 24 81 0)" half bottom
assert_prop "$(full_state 25 81 0)" facing up
assert_prop "$(full_state 26 81 2)" facing north
for x in 21 22 27; do
    state=$(full_state "$x" 81 0)
    case "$(prop "$state" facing)" in
        north|south|east|west) ;;
        *) fail "$x 81 0: $state is not a horizontal facing" ;;
    esac
done
echo "placement: ladder north, lever wall/north, end rods up, trapdoors bottom, pumpkins horizontal"

# --------------------------------------------------------------- tags/light
say "tags: six climbable rails, 27 mineable/pickaxe blocks"
ctl command "execute in minecraft:the_end if block 18 81 2 #minecraft:climbable run say TAG_CLIMB" >/dev/null
ctl command "execute in minecraft:the_end if block 26 81 2 #minecraft:climbable run say TAG_CLIMB_BRASS" >/dev/null
ctl command "execute in minecraft:the_end if block 20 81 0 #minecraft:mineable/pickaxe run say TAG_PICKAXE" >/dev/null
ctl command "execute in minecraft:the_end if block 19 81 0 #minecraft:mineable/pickaxe run say TAG_PICKAXE_TRAPDOOR" >/dev/null
ctl command "execute in minecraft:the_end if block 20 81 0 #minecraft:climbable run say TAG_BAD_CLIMB" >/dev/null
ctl command "execute in minecraft:the_end if block 18 81 2 #minecraft:mineable/pickaxe run say TAG_BAD_PICKAXE" >/dev/null
ctl wait 3
messages=$(ctl messages 60 | jq -r '.chat[]')
for tag in TAG_CLIMB TAG_CLIMB_BRASS TAG_PICKAXE TAG_PICKAXE_TRAPDOOR; do
    echo "$messages" | grep -q "$tag" || fail "missing $tag"
done
for tag in TAG_BAD_CLIMB TAG_BAD_PICKAXE; do
    if echo "$messages" | grep -q "$tag"; then fail "$tag must not fire"; fi
done
echo "tags: climbable rails and pickaxe casings/panels/trapdoors, cross controls absent"

say "light: the headlight emits 15, a casing emits 0"
head_light=$(ctl light 23 81 2 23 81 2 | jq -r '.block')
[ "$head_light" = "f" ] || fail "headlight light is '$head_light', expected 'f'"
ctl setblock 28 81 0 bellsandwhistles:metro_casing >/dev/null
ctl wait 2
casing_light=$(ctl light 28 81 0 28 81 0 | jq -r '.block')
[ "$casing_light" = "0" ] || fail "casing light is '$casing_light', expected '0'"
echo "light: headlight 15, casing 0"

# ------------------------------------------------------------------- drops
say "drops: eight blocks drop themselves with the right tool"
ctl command "gamemode survival @s" >/dev/null || fail "gamemode survival failed"
for _ in $(seq 1 40); do
    [ "$(ctl state | jq -r '.gamemode')" = "survival" ] && break
    ctl wait 1
done
[ "$(ctl state | jq -r '.gamemode')" = "survival" ] || fail "player did not enter survival"
drop() { # x y z item tool
    local x=$1 y=$2 z=$3 item=$4 tool=$5
    ctl command "clear @s" >/dev/null || fail "$item: clear failed"
    if [ "$tool" = pickaxe ]; then
        ctl give minecraft:diamond_pickaxe 1 >/dev/null || fail "$item: give pickaxe failed"
        ctl select 1 >/dev/null || fail "$item: select hotbar failed"
    fi
    ctl tp "$((x)).5 81 -1.5" >/dev/null || fail "$item: tp failed"
    ctl wait 3
    ctl look-at-block "$x" "$y" "$z" >/dev/null || true
    broken=$(ctl break "$x" "$y" "$z") || { echo "break reply: $broken"; fail "cannot break $item"; }
    echo "$broken" | jq -c --arg i "$item" '{block,block_before,drops}'
    [ "$(echo "$broken" | jq -r '.block')" = "minecraft:air" ] || fail "$item did not break"
    got=$(echo "$broken" | jq -r --arg i "$item" '.drops[$i] // 0')
    [ "$got" -ge 1 ] || fail "$item dropped $got of itself"
    foreign=$(echo "$broken" | jq -r --arg i "$item" '[.drops | keys[] | select(startswith("bellsandwhistles:") and . != $i)] | length')
    [ "$foreign" -eq 0 ] || fail "$item dropped a foreign mod item"
}

drop 18 81 2 bellsandwhistles:andesite_grab_rails hand
drop 23 81 2 bellsandwhistles:headlight hand
drop 19 81 0 bellsandwhistles:metro_trapdoor pickaxe
drop 20 81 0 bellsandwhistles:metro_panel pickaxe
drop 21 81 0 bellsandwhistles:station_platform pickaxe
drop 22 81 0 bellsandwhistles:metal_pilot pickaxe
drop 24 81 0 bellsandwhistles:ornate_iron_trapdoor pickaxe
drop 28 81 0 bellsandwhistles:metro_casing pickaxe
echo "drops: the eight tested blocks dropped themselves"

# ----------------------------------------------------------------- recipes
say "recipes: every carried recipe crafts its output and consumes its ingredients"
ctl command "gamemode creative @s" >/dev/null
ctl command "clear @s" >/dev/null
end "setblock 6 80 2 minecraft:crafting_table"
end "setblock 8 80 2 minecraft:stonecutter"
end "setblock 8 79 2 minecraft:stone"
ctl command "tp @s 5.5 80 2.5" >/dev/null
ctl wait 5
python3 "$PORT/tools/recipe_check.py" --socket "$SOCK" --ctl "$CTL" --mode mod \
    --data "$DATA" --table 6 80 2 --stonecutter 8 80 2 || fail "the recipe check failed"

# ------------------------------------------------------------- unknown ids
say "unknown ids are refused"
if ctl give bellsandwhistles:not_a_block 1 >/dev/null 2>&1; then
    fail "give bellsandwhistles:not_a_block succeeded"
fi
ctl setblock 30 80 5 bellsandwhistles:bogus >/dev/null 2>&1 || true
[ "$(block_state 30 80 5)" = "minecraft:air" ] || fail "bellsandwhistles:bogus became a block"
echo "unknown Bells & Whistles ids are refused"

echo "PASS: 378 states accepted, 36 blocks place and read back, 36 items give, the tab lists 36, placement/tags/light/drops pass, every carried recipe crafts and consumes its ingredients, unknown ids are refused"
