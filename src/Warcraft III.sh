#!/usr/bin/env bash
set -euo pipefail

ports=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)
root="$ports/warcraft3"
if [[ $(uname -m) != aarch64 || ! -x $root/runtime/bin/openwarcraft3 ]]; then
    echo "[warcraft3] Se requiere Linux ARM64 (aarch64) y runtime/bin/openwarcraft3." >&2
    exit 1
fi

find_mpq_dir() {
    local base=$1 found
    [[ -d $base ]] || return 1
    found=$(find "$base" -maxdepth 2 -type f -iname 'war3.mpq' -size +1M 2>/dev/null | head -n 1 || true)
    if [[ -n $found ]]; then
        dirname -- "$found"
        return 0
    fi
    return 1
}

has_mpq() {
    local dir=$1 name=$2 found
    found=$(find "$dir" -maxdepth 1 -type f -iname "$name" -size +1M 2>/dev/null | head -n 1 || true)
    [[ -n $found ]]
}

data=
if [[ -n ${WC3_DATA_DIR:-} ]] && data=$(find_mpq_dir "$WC3_DATA_DIR"); then
    :
elif data=$(find_mpq_dir "$root/gamedata"); then
    :
elif data=$(find_mpq_dir "$(dirname -- "$ports")/.portlandia-warcraft3-native/gamedata"); then
    :
fi

cd -- "$root"
export XDG_DATA_HOME="$root/state" XDG_CONFIG_HOME="$root/state/config"
mkdir -p -- "$XDG_DATA_HOME/warcraft-3" "$XDG_CONFIG_HOME"
controls="$XDG_DATA_HOME/warcraft-3/autoexec.cfg"
if [[ ! -e $controls && -r $root/r36max-controls.cfg ]]; then
    cp -- "$root/r36max-controls.cfg" "$controls"
fi
exec >"$root/log.txt" 2>&1

source "$root/compat/portcompat.sh"
source "$root/compat/portlibs.sh"
wc3_root=$root
wc3_data=$data
portcompat_detect
portcompat_load_control N
root=$wc3_root
data=$wc3_data
# A language change always starts a fresh process, keeping both MPQ trees isolated.
# The save folder remains common. Read only the two archived values we own.
wc3_preference() {
    local row cfg="$root/state/warcraft-3/config.cfg"
    wc3_wanted=en
    wc3_resume=-tft
    if [[ -r $cfg ]]; then
        while IFS= read -r row; do
            case "$row" in
                'seta wc3_language "ru"') wc3_wanted=ru ;;
                'seta wc3_language_tft "0"') wc3_resume=-roc ;;
            esac
        done <"$cfg"
    fi
}
wc3_complete() {
    local filename
    for filename in war3.mpq War3Patch.mpq War3x.mpq War3xlocal.mpq; do
        [[ -s "$1/$filename" ]] || return 1
    done
}
unset WC3_ACTIVE_PACK
wc3_pair=0
if [[ -z ${WC3_DATA_DIR:-} ]] && wc3_complete "$root/gamedata/en" && wc3_complete "$root/gamedata/ru"; then
    wc3_pair=1
    wc3_preference
    export WC3_ACTIVE_PACK=$wc3_wanted
    data="$root/gamedata/$wc3_wanted"
elif [[ -z ${WC3_DATA_DIR:-} ]] && [[ -d $root/gamedata/en || -d $root/gamedata/ru ]]; then
    data=
    for wc3_dir in "$root/gamedata/en" "$root/gamedata/ru"; do
        if wc3_complete "$wc3_dir"; then data=$wc3_dir; break; fi
    done
fi
portcompat_controls /opt/inttools/gamecontrollerdb.txt
portcompat_apply_backends

if [[ -z $data ]]; then
    msg="Faltan los archivos de Warcraft III en warcraft3/gamedata/ (war3.mpq, War3Patch.mpq y opcionalmente War3x.mpq, War3xlocal.mpq y Movies/). Consulta VERSION REQUERIDA.txt."
    echo "[warcraft3] $msg"
    if declare -F pm_message >/dev/null 2>&1; then
        pm_message "$msg" || true
        sleep 4 || true
    fi
    portcompat_finish
    exit 2
fi

edition=()
if [[ ${WC3_EDITION:-auto} == roc ]]; then
    edition=(-roc)
elif [[ ${WC3_EDITION:-auto} == tft ]] || (has_mpq "$data" 'War3x.mpq' && has_mpq "$data" 'War3xlocal.mpq'); then
    edition=(-tft)
fi

firmware_graphics_dir=
clocks_helper="$root/port_clocks.py"
clocks_guard_pid=
game_pid=
cleaned=0

run_clocks() {
    [[ -f $clocks_helper ]] && command -v python3 >/dev/null 2>&1 || return 0
    if [[ $(id -u) -eq 0 ]]; then
        python3 "$clocks_helper" "$@" || true
    elif command -v sudo >/dev/null 2>&1; then
        sudo -n python3 "$clocks_helper" "$@" || true
    else
        python3 "$clocks_helper" "$@" || true
    fi
}

source "$root/compat/memory-session.sh"

cleanup() {
    [[ $cleaned == 0 ]] || return 0
    cleaned=1
    if [[ -n $clocks_guard_pid ]]; then
        kill "$clocks_guard_pid" 2>/dev/null || true
        wait "$clocks_guard_pid" 2>/dev/null || true
        clocks_guard_pid=
    fi
    run_clocks restore
    portcompat_memory_stop || true
    if [[ $firmware_graphics_dir == /tmp/portlandia-graphics.* ]]; then
        rm -f -- "$firmware_graphics_dir"/{libEGL.so.1,libGLESv2.so.2,libgbm.so.1,libMali.so}
        rmdir -- "$firmware_graphics_dir" 2>/dev/null || true
    fi
    portcompat_finish
}
on_signal() {
    if [[ -n $game_pid ]]; then
        kill -TERM "$game_pid" 2>/dev/null || true
        wait "$game_pid" 2>/dev/null || true
    fi
    cleanup
    exit 143
}
trap cleanup EXIT
trap on_signal INT TERM

source "$root/compat/native-graphics.sh"
if portcompat_is_r36_validated; then
    profile=r36
else
    profile=firmware
fi
portcompat_memory_start || true
wc3_engine="$root/runtime/bin/openwarcraft3"
if ! portlibs_select "$root" "$wc3_engine" "${LD_LIBRARY_PATH:-}"; then
    echo '[warcraft3] No se pudo cargar el motor con las bibliotecas del sistema ni con las incluidas.' >&2
    exit 3
fi
portcompat_before_exec "$wc3_engine"
ulimit -c 0

if [[ ${WC3_MAX_PROFILE:-1} = 1 ]]; then
    run_clocks start
fi

render_scale=${WC3_RENDER_SCALE:-100}
unit_shadows=${WC3_UNIT_SHADOWS:-1}

while :; do
printf '[warcraft3] data=%s edition=%s\n' "$data" "${edition[*]:-auto}"
"${PORTLIBS_RUN[@]}" -data "$data" "${edition[@]}" \
    +set vid_native 1 +set vid_fullscreen 1 +set r_render_scale "$render_scale" \
    +set r_vsync 0 +set r_sync_swap 0 +set r_particles 1 +set r_lights 0 \
    +set r_unit_shadows "$unit_shadows" +set r_texture_quality 1 +set r_model_detail 0 \
    +set r_batch_tiles 1 +set r_single_water 1 +set r_mdx_cull 1 +set r_mdx_building_step 64 \
    +set r_fog_cull 1 +set s_lazy_registration 1 +set s_buffer_frames 2048 \
    +set cl_gamepad 1 +set cl_gamepad_precision 1 +set com_server_worker 1 \
    +set cl_scene_worker 1 +set cl_scene_horizon 2850 \
    +set skip_cutscene 0 +set com_maxfps 60 +set scr_showfps 0 \
    +set wc3_campaign_visibility "${WC3_CAMPAIGN_VISIBILITY:-unlocked}" "$@" &
game_pid=$!

if [[ ${WC3_MAX_PROFILE:-1} = 1 && -f $clocks_helper ]] && command -v python3 >/dev/null 2>&1; then
    run_clocks guard "$game_pid" &
    clocks_guard_pid=$!
fi

rc=0
wait "$game_pid" || rc=$?
game_pid=
if [[ $rc != 0 || $wc3_pair != 1 ]]; then break; fi
wc3_preference
if [[ $wc3_wanted == "$WC3_ACTIVE_PACK" ]]; then break; fi
if ! wc3_complete "$root/gamedata/$wc3_wanted"; then rc=2; break; fi
if [[ -n $clocks_guard_pid ]]; then
    kill "$clocks_guard_pid" 2>/dev/null || true
    wait "$clocks_guard_pid" 2>/dev/null || true
    clocks_guard_pid=
fi
export WC3_ACTIVE_PACK=$wc3_wanted
data="$root/gamedata/$wc3_wanted"
edition=("$wc3_resume")
done
exit "$rc"
