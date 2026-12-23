#!/bin/bash
# 安裝工具 1：簽署 DLL → 下載官方 LineInst.exe → 由使用者自行安裝
# 用法：./1-prepare.sh [--no-run]   （--no-run：下載後不詢問是否啟動安裝程式）
set -u -o pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
. "$HERE/common.sh"
URL="https://desktop.line-scdn.net/win/new/LineInst.exe"
RUN=1
case "${1:-}" in "") ;; --no-run) RUN=0 ;; *) die "用法：$0 [--no-run]" ;; esac

# 確認檔案雜湊與簽章相符，且簽署者是 LINE。
# Linux 憑證庫沒有程式簽章的根憑證，因此不含憑證鏈驗證，來源由 HTTPS 官方網址保證。
installer_ok() {
    local out
    out="$(osslsigncode verify -in "$1" 2>/dev/null)"
    awk '/^Current message digest/    { cur = $NF }
         /^Calculated message digest/ { n++; if ($NF != cur) bad = 1 }
         /^Signer.s certificate:/     { signer = 1 }
         signer && /Subject:/         { if ($0 !~ /O=(LY|LINE) Corporation,/) bad = 1; signer = 0; s++ }
         END { exit !(n && s && !bad) }' <<< "$out"
}

info "檢查環境"
load_env
need openssl:openssl osslsigncode:osslsigncode curl:curl file:file tar:tar pgrep:procps-ng
command -v fcitx5 >/dev/null && ok "Fcitx5 已安裝" || warn "未安裝 Fcitx5，LINE 將無法輸入中文（sudo pacman -S fcitx5-im fcitx5-chewing）"
line_running && die "LINE 或其安裝程式正在執行，請先完全關閉。"
ok "Runner：$PROTON_NAME"; ok "Prefix：$PREFIX"
save_conf

if [ ! -d "$PREFIX/drive_c/windows/system32" ]; then
    info "建立 Faugus prefix（第一次會下載執行環境，請稍候）"
    mkdir -p "$PREFIX"
    umu wineboot || die "prefix 建立失敗"
    [ -d "$PREFIX/drive_c/windows/system32" ] || die "prefix 建立失敗：$PREFIX"
    ok "prefix 已建立"
fi

info "簽署 DLL"
PROTON_DIR="$PROTON_DIR" PREFIX="$PREFIX" bash "$HERE/line-wine-resign" --no-pause || die "DLL 簽署未完成"

info "下載官方安裝檔"
DL="$(xdg-user-dir DOWNLOAD 2>/dev/null)"; [ -d "$DL" ] || DL="$HOME"
OUT="$DL/LineInst.exe"
PART="$(mktemp "$DL/.LineInst.XXXXXX")" || die "無法寫入 $DL"
trap 'rm -f "$PART"' EXIT
curl -fL --proto '=https' --retry 3 --connect-timeout 20 -o "$PART" "$URL" || die "下載失敗：$URL"
file -b "$PART" | grep -q '^PE32' || die "下載的內容不是 Windows 程式"
installer_ok "$PART" || die "安裝檔內容與簽章不符，或簽署者不是 LINE（LY Corporation），已停止"
if [ -f "$OUT" ] && ! cmp -s "$PART" "$OUT"; then
    OLD="$DL/LineInst-$(date +%Y%m%d-%H%M%S).exe"
    mv "$OUT" "$OLD"; warn "舊的安裝檔改名為 $OLD"
fi
chmod 644 "$PART"; mv -f "$PART" "$OUT"
ok "$OUT"

echo
if [ $RUN -eq 1 ] && [ -t 0 ]; then
    read -rp "現在啟動 LINE 安裝程式？[Y/n] " a
    if [[ ! "$a" =~ ^[Nn] ]]; then
        info "請在安裝視窗中自行完成安裝"
        faugus-launcher --run "WINEPREFIX='$PREFIX' PROTONPATH='$PROTON_NAME' '$UMU_RUN' '$OUT'"
    fi
else
    echo "請用 Faugus 開啟 $OUT 自行安裝。"
fi
echo "LINE 安裝完成並完全關閉後，再執行：$HERE/2-finish.sh"
