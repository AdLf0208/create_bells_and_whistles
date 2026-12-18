#!/usr/bin/env bash
# Build ONE launcher game carrying BOTH this port (bellsandwhistles 0.3.6) and
# the Create port (0.1.2), for the dependent-side cross-mod gate leg.
#
# `horizon-launcher native-build FOLDER` accepts "a mod folder ... or a folder
# of them" — this script stages the two port trees into one scratch folder,
# builds them in a dedicated instance and exports the result (executable,
# libraries, horizon-native-mods/ and native-mods.json) the way
# `ports/tools/gh-slice.sh prepare (hosted)` exports a single mod. Only the ports'
# sources go over; their .horizon SDK copies and target/ are excluded.
#
#   tools/build-game.sh build           # stage, native-build, export
#   tools/build-game.sh env             # print the exports for tools/e2e.sh
#   tools/build-game.sh run             # build if needed, then a leased e2e leg
#
# Both ports pin the campaign SDK; a mixed build is refused by the launcher.
set -uo pipefail

TOOLS=$(cd "$(dirname "$0")" && pwd)
PORT=$(cd "$TOOLS/.." && pwd)
ROOT=$(cd "$PORT/.." && pwd)
LAUNCHER_VERSION=0.2.92
LAUNCHER_DIR=$ROOT/_shared/bin/launcher-$LAUNCHER_VERSION
LAUNCHER=$LAUNCHER_DIR/horizon-launcher
SDK_PIN=0a875da91dbb0fdcb7ba8c42c11341aa229af51a
PIN=${SDK_PIN:0:7}
RES_VERSION=26.3
E2E_ROOT=${HORIZON_E2E_ROOT:-$HOME/.cache/horizon-e2e}
DATA=$E2E_ROOT/root/data
CONFIG=$E2E_ROOT/root/config
HOME_DIR=$E2E_ROOT/root/home
VERSIONS=$DATA/horizon-launcher/versions
INSTANCE=${HORIZON_E2E_INSTANCE:-bellsandwhistles-crossmod-e2e}
MOD=bellsandwhistles
PARENT=create
OUT=$E2E_ROOT/$PIN/bellsandwhistles-crossmod
STAGE=$E2E_ROOT/scratch/bellsandwhistles-create-mods

say() { printf '%s: %s\n' "${0##*/}" "$*" >&2; }
die() { printf '%s: %s\n' "${0##*/}" "$*" >&2; exit "${2:-1}"; }

case "$E2E_ROOT" in
    /tmp/*|/tmp) die "HORIZON_E2E_ROOT=$E2E_ROOT is under /tmp (a 7.5 GB tmpfs that has been full)" 2 ;;
esac
mkdir -p "$DATA" "$CONFIG" "$HOME_DIR" "$E2E_ROOT/scratch" || die "cannot create the e2e root" 3

launcher() {
    env XDG_DATA_HOME="$DATA" XDG_CONFIG_HOME="$CONFIG" HOME="$HOME_DIR" \
        "$LAUNCHER" "$@"
}

nightly_tag() {
    launcher versions --installed --json 2>/dev/null \
        | python3 -c 'import json,sys
print(next((v for v in json.load(sys.stdin).get("installed",[]) if v.endswith("-'$PIN'")), ""))'
}

prepared() { [ -f "$VERSIONS/$1/.local/horizon-client/$RES_VERSION/horizon-resources.json" ]; }

stage_mods() { # the two source trees, without build output
    rm -rf "$STAGE"
    mkdir -p "$STAGE/$MOD" "$STAGE/$PARENT" || die "cannot create $STAGE" 3
    for m in "$MOD" "$PARENT"; do
        [ -f "$ROOT/$m/horizon-mod.toml" ] || die "no $m port at $ROOT/$m" 2
        tar -C "$ROOT/$m" --exclude=target --exclude=Cargo.lock --exclude=.horizon \
            --exclude='*.hmod' --exclude='*.hnmod' -cf - . | tar -C "$STAGE/$m" -xf - \
            || die "cannot stage $m" 3
    done
}

export_version() { # tag outdir
    local tag=$1 out=$2 f
    rm -rf "$out"
    mkdir -p "$out" || die "cannot create $out" 3
    for f in "$VERSIONS/$tag"/horizon-client "$VERSIONS/$tag"/horizon-ctl \
             "$VERSIONS/$tag"/lib*.so "$VERSIONS/$tag"/horizon-wasm-std.wasm \
             "$VERSIONS/$tag"/research-lock.json "$VERSIONS/$tag"/PLAY.txt; do
        [ -e "$f" ] || continue
        ln -f "$f" "$out/" 2>/dev/null || cp -a "$f" "$out/"
    done
    [ -d "$VERSIONS/$tag/horizon-native-mods" ] && cp -a "$VERSIONS/$tag/horizon-native-mods" "$out/"
    [ -f "$VERSIONS/$tag/native-mods.json" ] && cp -a "$VERSIONS/$tag/native-mods.json" "$out/"
    ldd "$out/horizon-client" 2>/dev/null | grep -q 'not found' \
        && die "the exported game misses a library: $(ldd "$out/horizon-client" | grep 'not found' | tr '\n' ' ')" 9
    return 0
}

# The version the instance plays after the build — correct whether the launcher
# compiled fresh or reused an identical build.
built_version() {
    launcher instance list --json 2>/dev/null | python3 -c '
import json, sys
instances = json.load(sys.stdin)
if isinstance(instances, dict): instances = instances.get("instances", [])
for i in instances:
    if i.get("id") == "'"$INSTANCE"'":
        print(i.get("version") or ""); break
'
}

env_block() {
    local res=$VERSIONS/$(nightly_tag)/.local/horizon-client/$RES_VERSION
    printf 'export GAME=%q\n' "$OUT/horizon-client"
    printf 'export CTL=%q\n' "$OUT/horizon-ctl"
    printf 'export CONTROL_GAME=%q\n' "$E2E_ROOT/$PIN/control/horizon-client"
    printf 'export RES=%q\n' "$res"
    printf 'export HORIZON_RES=%q\n' "$res"
    printf 'export E2E_TMP=%q\n' "$E2E_ROOT/scratch"
    printf 'export SOCK=%q\n' "$E2E_ROOT/scratch/$MOD-crossmod.sock"
}

cmd_build() {
    [ -x "$LAUNCHER" ] || die "no launcher at $LAUNCHER_DIR (run ports/tools/launcher-game.sh ensure)" 2
    local tag built
    tag=$(nightly_tag)
    [ -n "$tag" ] || die "the Nightly at $PIN is not installed (run ports/tools/gh-slice.sh prepare (hosted) $MOD once)" 5
    prepared "$tag" || die "$tag is not prepared (run ports/tools/gh-slice.sh prepare (hosted) $MOD once)" 7
    launcher instance list --json 2>/dev/null | grep -q "\"$INSTANCE\"" \
        || launcher instance create "$INSTANCE" --json >&2 || die "instance create $INSTANCE failed" 8
    stage_mods
    say "native-build $STAGE ($MOD 0.3.6 + $PARENT 0.1.2) against $tag"
    launcher native-build "$STAGE" --instance "$INSTANCE" --trust-native-code >&2 \
        || die "horizon-launcher native-build failed for the bundle" 10
    built=$(built_version)
    [ -n "$built" ] || die "the instance plays no version after native-build" 10
    export_version "$built" "$OUT"
    for m in "$MOD" "$PARENT"; do
        [ -d "$OUT/horizon-native-mods/$m" ] \
            || die "the exported build carries no $m native mod" 10
    done
    say "built $built; exported to $OUT"
}

cmd_run() {
    [ -x "$OUT/horizon-client" ] || cmd_build
    eval "$(env_block)"
    export GAME CTL CONTROL_GAME RES HORIZON_RES E2E_TMP SOCK
    exec "$ROOT/tools/build-slot.sh" run --job W1-bellsandwhistles \
        --port ports/$MOD --step e2e -- bash "$PORT/tools/e2e.sh"
}

case "${1:-}" in
    build) cmd_build ;;
    env)   env_block ;;
    run)   cmd_run ;;
    *)     die "usage: $0 build|env|run" 64 ;;
esac
