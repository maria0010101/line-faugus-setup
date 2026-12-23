#!/bin/bash
# 安裝工具 2：LINE 安裝完成後，建立選單捷徑（套用 Fcitx）並加入微軟正黑體
# 用法：./2-finish.sh [--msjh 資料夾]
#   --msjh  內含 msjh.ttc（可另含 msjhbd.ttc、msjhl.ttc）的資料夾，須為自己有授權的字型
#           未指定時，以 Noto Sans CJK TC 對應「微軟正黑體」
set -u -o pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
. "$HERE/common.sh"
MSJH=""
case "${1:-}" in
    "") ;;
    --msjh) MSJH="${2:-}"; [ -f "$MSJH/msjh.ttc" ] || die "找不到 $MSJH/msjh.ttc" ;;
    *) die "用法：$0 [--msjh 資料夾]" ;;
esac

info "檢查環境"
load_env
need fc-match:fontconfig fc-scan:fontconfig pgrep:procps-ng
EXE="$LINE_DIR/LineLauncher.exe"
[ -f "$EXE" ] || die "尚未安裝 LINE（找不到 $EXE），請先執行 1-prepare.sh 並完成安裝。"
line_running && die "LINE 正在執行，請先完全關閉（含系統匣）。"
ok "已找到 LINE"
command -v fcitx5 >/dev/null || warn "未安裝 Fcitx5，安裝後才能輸入中文（sudo pacman -S fcitx5-im fcitx5-chewing）"
save_conf

info "建立開始功能表捷徑（實用工具）"
APPS="$HOME/.local/share/applications"; ICONS="$HOME/.local/share/icons/hicolor"
mkdir -p "$APPS" "$HOME/.local/bin"
install -m 755 "$HERE/line-wine-resign" "$HOME/.local/bin/line-wine-resign" || die "無法安裝簽署工具"

ICON=internet-chat
T="$(mktemp -d)"; trap 'rm -rf "$T"' EXIT
if command -v icoextract >/dev/null && command -v magick >/dev/null \
    && icoextract "$EXE" "$T/line.ico" 2>/dev/null; then
    mkdir -p "$ICONS/256x256/apps"
    i=$(magick identify -format '%p %w\n' "$T/line.ico" 2>/dev/null | sort -k2 -n | tail -1 | cut -d' ' -f1)
    magick "$T/line.ico[$i]" -resize 256x256 "$ICONS/256x256/apps/line-wine.png" && ICON=line-wine
fi
[ $ICON = line-wine ] || warn "無法取出 LINE 圖示（需要 icoextract、imagemagick），改用一般圖示"

cat > "$APPS/line-wine.desktop" <<DESKTOP
[Desktop Entry]
Type=Application
Name=LINE
Comment=透過 Faugus 執行 LINE（Fcitx 輸入法）
Exec=env XMODIFIERS=@im=fcitx faugus-launcher --run "WINEPREFIX='$PREFIX' PROTONPATH='$PROTON_NAME' '$UMU_RUN' '$EXE'"
Path=$LINE_DIR
Icon=$ICON
Terminal=false
Categories=Utility;
DESKTOP
cat > "$APPS/line-wine-resign.desktop" <<DESKTOP
[Desktop Entry]
Type=Application
Name=LINE DLL 重新簽署
Comment=Proton 更新後重新簽署 DLL，讓 LINE 能正常開啟
Exec="$HOME/.local/bin/line-wine-resign"
Icon=security-high
Terminal=true
Categories=Utility;
DESKTOP
if command -v desktop-file-validate >/dev/null; then
    desktop-file-validate "$APPS/line-wine.desktop" "$APPS/line-wine-resign.desktop" || die "捷徑格式有誤"
fi
command -v update-desktop-database >/dev/null && update-desktop-database -q "$APPS"
command -v kbuildsycoca6 >/dev/null && kbuildsycoca6 >/dev/null 2>&1
ok "LINE（已套用 Fcitx）"; ok "LINE DLL 重新簽署"

info "加入微軟正黑體"
FONTS="$PREFIX/drive_c/windows/Fonts"; mkdir -p "$FONTS"
NAMES=("Microsoft JhengHei" "Microsoft JhengHei UI" "Microsoft JhengHei Light" "Microsoft JhengHei UI Light" "微軟正黑體" "微軟正黑體 Light")
if [ -n "$MSJH" ]; then
    [[ "$(fc-scan --format '%{family}\n' "$MSJH/msjh.ttc" 2>/dev/null)" == *"Microsoft JhengHei"* ]] || die "msjh.ttc 不是微軟正黑體"
    for f in msjh.ttc msjhbd.ttc msjhl.ttc; do
        [ -f "$MSJH/$f" ] && { install -m 644 "$MSJH/$f" "$FONTS/$f" || die "字型複製失敗"; }
    done
    VALUE='-'
else
    for s in Regular Bold; do
        r="$(fc-match -f '%{family}|%{file}' "Noto Sans CJK TC:style=$s")"
        [[ "$r" == *"Noto Sans CJK TC"* ]] || die "找不到 Noto Sans CJK TC（sudo pacman -S noto-fonts-cjk）"
        install -m 644 "${r##*|}" "$FONTS/" || die "字型複製失敗"
    done
    VALUE='"Noto Sans CJK TC"'
fi
python3 - "$T/font.reg" "$VALUE" "${NAMES[@]}" <<'PY'
import sys
out, value, *names = sys.argv[1:]
lines = ["Windows Registry Editor Version 5.00", "",
         r"[HKEY_CURRENT_USER\Software\Wine\Fonts\Replacements]"]
lines += [f'"{n}"={value}' for n in names] + [""]
open(out, "w", encoding="utf-16", newline="\r\n").write("\n".join(lines))
PY
# 只保留第一次執行前的備份
[ -e "$PREFIX/user.reg.line-setup.bak" ] || cp -p "$PREFIX/user.reg" "$PREFIX/user.reg.line-setup.bak" || die "user.reg 備份失敗"
umu regedit "$T/font.reg" >"$T/regedit.log" 2>&1 || { tail -5 "$T/regedit.log"; die "字型設定寫入失敗"; }
sleep 2
n=$(grep -a -c '="Noto Sans CJK TC"$' "$PREFIX/user.reg")
if [ -n "$MSJH" ]; then
    [ "$n" -eq 0 ] || die "字型對應未移除"
    ok "已安裝你提供的微軟正黑體"
else
    [ "$n" -ge ${#NAMES[@]} ] || die "字型對應未寫入"
    ok "「微軟正黑體」已對應到 Noto Sans CJK TC"
fi

echo
echo "完成。請從開始功能表「實用工具」開啟 LINE，並在 LINE 設定中選擇字型。"
