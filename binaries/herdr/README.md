# herdr

herdr CLI 本體（終端機裡的 workspace 管理器，`herdr plugin link` 就是它），給沒有網路的機器用。
跟 [`vendor/herdr-app-offline/`](../../vendor/herdr-app-offline/README.md) 的 GUI app 是不同的東西。

每個版本一個資料夾，裡面是上游 GitHub release 的原檔，沒有改過。herdr 是單一執行檔，
沒有其他依賴，複製過去就能用。

| 檔案 | 平台 |
|---|---|
| `herdr-linux-x86_64` | Linux x86_64 |
| `herdr-linux-aarch64` | Linux ARM64 |
| `herdr-macos-x86_64` | macOS Intel |
| `herdr-macos-aarch64` | macOS Apple Silicon |

Windows 版上游是給 PowerShell installer 用的 zip，這裡沒收。

## 安裝

複製到 `~/.local/bin/herdr`（上游 installer 預設的位置）：

```bash
cd 0.9.5
mkdir -p ~/.local/bin
cp herdr-macos-aarch64 ~/.local/bin/herdr      # 換成這台機器的檔名
chmod +x ~/.local/bin/herdr
herdr --version                                 # herdr 0.9.5
```

`~/.local/bin` 不在 PATH 裡的話，在 shell 設定檔加 `export PATH="$HOME/.local/bin:$PATH"`。

## 加新版本

在有網路的機器上，從 <https://herdr.dev/latest.json> 讀 `version` 和 `assets`。`assets` 是
各平台的 GitHub release 下載網址，下載到新的版本資料夾，再把上面安裝步驟裡的資料夾換成新版本。

## 授權

上游是 Apache-2.0，原文在 [`LICENSE`](LICENSE)。
