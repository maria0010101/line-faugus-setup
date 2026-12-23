# LINE × Faugus 快速安裝

在 CachyOS（Arch 系）上以 Faugus Launcher（Proton）安裝 LINE 電腦版，並用 Fcitx5 輸入中文。

## 事前準備

| 依賴 | 用途 |
|---|---|
| **Faugus Launcher** | 執行 LINE。先開啟一次，下載 `Proton-CachyOS Latest` 並設為預設 Runner |
| **Fcitx5** | 輸入中文。需先安裝並加入中文輸入法，例如新酷音 |
| osslsigncode、openssl | 簽署 DLL |
| noto-fonts-cjk | 顯示「微軟正黑體」的替代字型 |
| icoextract、imagemagick | 取出 LINE 圖示（選用） |

```bash
sudo pacman -S faugus-launcher fcitx5-im fcitx5-chewing osslsigncode openssl noto-fonts-cjk icoextract imagemagick
```

只支援原生套件版 Faugus，不支援 Flatpak 版。請用一般使用者執行，不要加 sudo。

## 取得

```bash
gh repo clone maria0010101/line-faugus-setup
cd line-faugus-setup
```

## 安裝

1. 執行 `./1-prepare.sh`：簽署 DLL，從官方網址下載最新的 `LineInst.exe`，再開啟安裝程式。
2. 在安裝視窗中自行完成安裝，然後完全關閉 LINE（含系統匣）。
3. 執行 `./2-finish.sh`：在「實用工具」加入 LINE 和「LINE DLL 重新簽署」捷徑，並加入微軟正黑體。

兩支工具都可以重複執行。

## 微軟正黑體

微軟正黑體不能自由散布，所以預設以 Noto Sans CJK TC 對應這個名稱，實際顯示的是 Noto 字型。
如果有授權的字型檔（Windows 的 `C:\Windows\Fonts\msjh.ttc`），可以改裝原版：

```bash
./2-finish.sh --msjh /放字型的資料夾
```

## Proton 更新後

完全關閉 LINE，執行「實用工具」的「LINE DLL 重新簽署」。只檢查狀態：`line-wine-resign --check`。

## 簽署方式

工具會在本機產生名稱為 Microsoft 的自簽憑證，用來簽署 Proton 和 prefix 內的 DLL，讓 LINE 的簽章檢查通過。
這不是真正的微軟簽章，請勿散布簽署後的檔案。憑證和備份放在 `~/.wine_line_fix_cert/`。

## 下載驗證

安裝檔只從 HTTPS 官方網址下載，並確認內容與簽章相符、簽署者為 LY Corporation。
Linux 沒有內建程式簽章的根憑證，因此不含完整的憑證鏈驗證。

## 已知限制

- 點擊圖片或影片沒有反應（LINE 26.7、Proton-CachyOS 11.0），目前無解。

## 指定其他位置

預設讀取 Faugus 的設定，也可以用環境變數指定：

```bash
PROTON_NAME="Proton-CachyOS Latest" PREFIX="$HOME/Faugus/default" ./1-prepare.sh
```

## 測試環境

CachyOS、KDE Plasma（Wayland）、Faugus Launcher 2.6.6、Proton-CachyOS 11.0-20261204、LINE 26.7.0.4043。
Proton 或 LINE 更新後，行為可能不同。

## 檔案

| 檔案 | 用途 |
|---|---|
| `1-prepare.sh` | 安裝工具 1：簽署 DLL、下載安裝檔 |
| `2-finish.sh` | 安裝工具 2：建立捷徑、加入字型 |
| `line-wine-resign` | DLL 簽署工具，由安裝工具 2 裝到 `~/.local/bin` |
| `common.sh` | 共用函式 |

## 來源

DLL 簽署做法參考 [maker181/LineMessenger_Wine](https://github.com/maker181/LineMessenger_Wine)。
本專案不含 LINE、Proton 或微軟字型的檔案，與 LY Corporation、Microsoft 無關。
