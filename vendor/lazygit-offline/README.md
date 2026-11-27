# lazygit 離線安裝包

[lazygit](https://github.com/jesseduffield/lazygit)（終端機裡的 git UI）的**完全離線**安裝方式，
給 Ubuntu／Linux 用。安裝過程不連任何網路。

目前打包的平台：**linux-x86_64**、**linux-arm64**（v0.66.3）。

lazygit 是單一個靜態連結的 Go binary，不依賴系統函式庫。目標機器上只需要有 **`git`**。

## 安裝指令

### 步驟 0：把這包拿到目標機器上

`artifacts/` 已經在 git 裡，所以 clone 下來就是完整的，可以直接裝：

```bash
git clone <這個 repo 的網址>
cd <repo>/vendor/lazygit-offline
```

目標機器不能連 GitHub 的話，就在有網路的機器 clone，再把 `lazygit-offline/`
整個資料夾搬過去（tar、scp、隨身碟都可以）。

### 步驟 1：先驗包（不會動到系統）

```bash
./install-offline.sh --list
```

預期輸出：

```
  linux-x86_64  v0.66.3  verified
  linux-arm64   v0.66.3  verified
```

### 步驟 2：安裝

```bash
# 裝到 ~/.local/bin（不需要 sudo）
./install-offline.sh

# 或裝到整台機器共用的 /usr/local/bin
sudo ./install-offline.sh --prefix /usr/local
```

腳本會先用 `manifest.txt` 的 sha256 驗 tarball，驗過才解開，把 `lazygit` 放進
`<prefix>/bin`，最後跑一次 `lazygit --version`。重複執行是安全的。

`<prefix>/bin` 不在 PATH 裡的話，腳本結尾會印出該怎麼加。

### 步驟 3：跑起來

```bash
cd 某個-git-repo
lazygit
```

選好項目後按 `?`，會列出它能做的所有操作（也就是 git-graph 的右鍵選單）。

| 選項 | 作用 |
|---|---|
| `--list` | 驗證包內所有平台的 sha256，不安裝（任何機器上都能跑） |
| `--prefix <dir>` | 裝到 `<dir>/bin`，預設 `~/.local` |
| `--target <t>` | 覆寫平台偵測，只對 `--list` 有意義；跟主機不符時會拒絕安裝 |

## 驗到哪裡

2026-11-27 在 `ubuntu:24.04` 容器、`--network none`，**amd64 和 arm64 各跑一次**，確認：

- `--list` 兩個 sha256 都過
- 安裝後 `lazygit --version` 回 `version=0.66.3`，arch 跟主機一致
- 重跑安裝、`--prefix` 裝到別的目錄都正常
- 餵壞掉的 tarball 會停在 `FAILED`，什麼都不會裝

**還沒驗的**：在真的 TTY 裡開 lazygit 操作 repo（容器裡沒有 git、也沒有 TTY）。
第一次部署請照步驟 3 開一次。

## 這個目錄裡有什麼

```
install-offline.sh     離線安裝腳本
manifest.txt           artifact 清單 + 官方 sha256
LICENSE.upstream       上游的 MIT 授權
artifacts/             release tarball（在 git 裡，每個約 7 MB）
```

上游沒有發佈安裝腳本（Ubuntu 的官方做法就是下載 tarball、解出 binary、放進 PATH），
所以這包沒有 `installers/`，`install-offline.sh` 自己做這三步。

### 為什麼 `artifacts/` 進 git

其他包的 `artifacts/` 被根目錄 `.gitignore` 的 `/vendor/*/artifacts/` 擋著，
因為它們的單檔超過 GitHub 100 MB 上限。lazygit 的 tarball 每個只有約 7 MB，
所以 `.gitignore` 用 `!/vendor/lazygit-offline/artifacts/` 把這包例外放行，
讓 `git clone` 下來就能直接裝。

### 升級到新版

1. 把新版 tarball 下載到 `artifacts/`，刪掉舊版的檔案
2. 從該版 release 的 `checksums.txt` 抄 sha256，更新 `manifest.txt` 的版本、檔名和 sha256
3. `./install-offline.sh --list` 確認驗得過
