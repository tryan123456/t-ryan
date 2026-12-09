# vendor/：離線安裝包

每個資料夾是一個獨立的離線安裝包，彼此不依賴。要搬哪個就 tar 哪個，不用整個 `vendor/` 一起搬。

| 目錄 | 裝什麼 | 平台 | `artifacts/` 在 git 裡 |
|---|---|---|---|
| [`terminal-browser-offline/`](terminal-browser-offline/README.md) | terminal-browser（終端機裡的瀏覽器）和它的 herdr plugin | linux-x64 | 否，單檔 139 MB |
| [`tode-offline/`](tode-offline/README.md) | tode（終端機裡的 VS Code）、code-server 和它的 herdr plugin | linux-x64 | 否，單檔 129–239 MB |
| [`herdr-app-offline/`](herdr-app-offline/README.md) | Herdr app（GUI）和 herdr-core（`hc`） | linux-x86_64、linux-aarch64、macos-aarch64 | 是，單檔最大 36 MB |
| [`lazygit-offline/`](lazygit-offline/README.md) | lazygit（終端機裡的 git UI） | linux-x86_64、linux-arm64 | 是，單檔約 7 MB |
| [`estro-offline/`](estro-offline/README.md) | Estro layout 和它的 8 個 herdr-app mod，含預先 build 好的 Go helper | linux-x86_64、linux-aarch64、macos-aarch64 | 是，單檔最大 7 MB |

每一包都有 `README.md` 和 `install-offline.sh`。其他檔案的意思如下，不是每包都有：

```
install-offline.sh     離線安裝腳本，先驗 sha256 再裝
manifest.txt           artifact 清單和上游公布的 sha256
LICENSE.upstream       上游授權（estro-offline 的放在 upstream/LICENSE）
artifacts/             上游 release 檔
installers/            上游安裝腳本的原文（terminal-browser、tode）
herdr-plugin/          給 herdr plugin link 用的目錄（terminal-browser、tode）
releases/              上游 release server 上的檔案原文（herdr-app）
upstream/              上游 mod 原始碼（estro）
fetch.sh               在有網路的機器上補齊 artifacts/（herdr-app、estro）
src/                   上游原始碼快照，只在本機，不在 git 裡
```

`artifacts/` 不在 git 裡的包，clone 下來是不完整的。補齊的指令在各自的 README。
搬機器時用 `tar` 打包整個資料夾，不要走 git。

## herdr plugin 要用 link 裝

`herdr plugin install` 在離線環境不能用。它會 `git fetch` GitHub，也會跑 plugin 的 `[[build]]`，
而上游的 `[[build]]` 是 `curl … | bash`。

離線時改用 `herdr plugin link <絕對路徑>`。它不碰 git，也不跑 `[[build]]`，所以本體要先用
`install-offline.sh` 裝好。`--link-plugin` 會把這兩步接起來：

```bash
./install-offline.sh --list          # 只驗 sha256，不動系統
./install-offline.sh --link-plugin   # 裝本體，再執行 herdr plugin link
```

herdr 本體的執行檔在 [`binaries/herdr/`](../binaries/herdr/README.md)。
