# 共用函式，由其他腳本載入，不需單獨執行。
RED=$'\033[0;31m'; GREEN=$'\033[0;32m'; YELLOW=$'\033[1;33m'; BLUE=$'\033[0;34m'; NC=$'\033[0m'
info() { printf '%s\n' "${BLUE}==>${NC} $*"; }
ok()   { printf '%s\n' "${GREEN}  ✓${NC} $*"; }
warn() { printf '%s\n' "${YELLOW}  !${NC} $*"; }
die()  { printf '%s\n' "${RED}錯誤：$*${NC}" >&2; exit 1; }

FAUGUS_CONFIG="$HOME/.config/faugus-launcher/config.json"
UMU_RUN="$HOME/.local/share/faugus-launcher/umu-run"
CONF="$HOME/.config/line-faugus.conf"

need() {  # need 指令:套件 ...
    local item missing=()
    for item in "$@"; do
        command -v "${item%%:*}" >/dev/null || missing+=("${item##*:}")
    done
    [ ${#missing[@]} -eq 0 ] || die "缺少套件：${missing[*]}（Arch／CachyOS：sudo pacman -S ${missing[*]}）"
}

faugus_setting() {
    python3 - "$FAUGUS_CONFIG" "$1" <<'PY'
import json, sys
try:
    print(str(json.load(open(sys.argv[1])).get(sys.argv[2], "")).strip('"'))
except (OSError, ValueError):
    print("")
PY
}

# 優先順序：環境變數 > Faugus 設定 > 預設值
load_env() {
    need faugus-launcher:faugus-launcher python3:python
    [ -f "$FAUGUS_CONFIG" ] && [ -x "$UMU_RUN" ] \
        || die "Faugus 尚未完成初始化，請先開啟一次 Faugus Launcher，等它下載完元件再執行。"
    local base
    PROTON_NAME="${PROTON_NAME:-$(faugus_setting default-runner)}"
    PROTON_NAME="${PROTON_NAME:-Proton-CachyOS Latest}"
    base="$(faugus_setting default-prefix)"; base="${base/#\~/$HOME}"
    PREFIX="${PREFIX:-${base:-$HOME/Faugus}/default}"
    PROTON_DIR="${PROTON_DIR:-$HOME/.local/share/Steam/compatibilitytools.d/$PROTON_NAME}"
    [ -d "$PROTON_DIR/files/lib/wine/x86_64-windows" ] \
        || die "找不到 Proton：$PROTON_DIR
請在 Faugus 下載 Proton-CachyOS Latest 並設為預設 Runner（系統套件版的 Proton 無法簽署）。"
    [ -w "$PROTON_DIR/files/lib/wine/x86_64-windows" ] || die "沒有 Proton 目錄的寫入權限：$PROTON_DIR"
    case "$PREFIX$PROTON_NAME$UMU_RUN" in
        *[\'\"\\\`\$%]*) die "路徑含有引號、反斜線、\`、\$ 或 %，無法建立捷徑。" ;;
    esac
    LINE_DIR="$PREFIX/drive_c/users/steamuser/AppData/Local/LINE/bin"
}

save_conf() {
    mkdir -p "${CONF%/*}"
    printf 'PROTON_DIR=%q\nPREFIX=%q\n' "$PROTON_DIR" "$PREFIX" > "$CONF"
}

line_running() { pgrep -f '[\\/](LINE|LineLauncher|LineInst|LineMediaPlayer)\.exe' >/dev/null; }

umu() { WINEPREFIX="$PREFIX" PROTONPATH="$PROTON_NAME" GAMEID=umu-default "$UMU_RUN" "$@"; }
