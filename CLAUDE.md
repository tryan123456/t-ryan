# CLAUDE.md

這是 public repo，放了幾種互不相干的東西。每個資料夾放什麼、新東西要放哪裡，寫在
[`README.md`](README.md)。照那份放；都不符合就先問使用者，不要在根目錄開新資料夾。
這份只寫 agent 要遵守的規則。

## 一般規則

- 根目錄的 `package.json` 只給 Playwright 用：測試在 `tests/`，執行 `npm test`。
  `.mcp.json` 設定了 Playwright MCP server，可以互動操作瀏覽器。
- `examples/<名稱>/` 是各自獨立的專案，有自己的 `package.json` 和 `node_modules`，
  不共用根目錄的依賴。要在該目錄底下執行 `npm install`、`npm run dev`。
- 搬動或改名資料夾時，在同一個 commit 裡更新 `README.md` 的表格，並用 `git grep <舊路徑>`
  找出所有還寫著舊路徑的文件一起改。`apps/` 改名成 `examples/` 時漏了這一步，
  CLAUDE.md 和 `examples/csv-merge/README.md` 寫錯路徑兩個月。
- `gh` 用 repo 內的認證：`GH_CONFIG_DIR=.gh gh ...`。

## 離線工具包（`binaries/`、`vendor/`）

這個 repo 的另一個用途：把工具打包進來，帶進**網路管制嚴格、要過資安掃描**的公司電腦
（Apple Silicon Mac，沒有網路）。使用者看的說明在 [`binaries/README.md`](binaries/README.md)
和 [`vendor/README.md`](vendor/README.md)，這裡只寫 agent 要遵守的規則。

### 放哪裡

- 單一執行檔、app、外掛原始碼包 → `binaries/<工具>/<版本>/<上游原檔>`，旁邊放上游 `LICENSE`。
  **原檔不解開、不改名、不重新打包**，掃描工具才能拿雜湊值比對上游公開的 release。
  上游 repo 沒有 LICENSE 檔的話，在 `binaries/README.md` 的表格寫明授權在哪裡，不要自己生一份。
  原檔裡有多個不同授權的元件時，照 `binaries/winCodeSign/LICENSES/` 的格式放：`MANIFEST.tsv` 對應檔案和元件，
  `SOURCES.tsv` 記版本和來源，`<元件>/` 放從固定版本上游原樣複製的授權原文。
- 要多個元件配合、需要額外安裝流程的 → `vendor/<名稱>-offline/`（看 `vendor/README.md`）。
- 單檔 >100 MB 推不上 GitHub，>50 MB 會被警告。`vendor/*/artifacts/` 預設不進 git，
  單檔都在 50 MB 以下的包才在 `.gitignore` 加例外，並同步改 `vendor/README.md` 表格的「在 git 裡」那一欄。

### 挑工具與版本

- 優先選：Go/Rust 單一執行檔、上游有發佈 `darwin-arm64` 檔、授權寬鬆、執行時不連網。
  GUI app 只收簽章且通過公證的（`spctl -a -vv -t exec` 要顯示 `Notarized Developer ID`）。
- 不收：閉源付費軟體（public repo 等於散佈）、需要 kext 或 system extension 的、
  VPN／tunnel／proxy／遠端存取／檔案同步類、有遙測或雲端同步的（剪貼簿工具要特別小心）、
  執行時才去 GitHub 抓東西的（zsh 外掛管理器、powerlevel10k 的 gitstatusd）。
- **版本：選至少 14 天前發佈的最新穩定版。** 新檔案在資安掃描的信譽資料庫裡沒有紀錄，
  也還沒經過供應鏈攻擊的觀察期。`binaries/_maintain/select-releases.py` 照這個規則挑版本，
  工具清單在同目錄的 `releases.tsv`。
- 下載後一定比對上游公布的 sha256：GitHub release 用 API 的 `assets[].digest`，
  其他來源用官網公布的值。上游沒公布的（較舊的 GitHub release 沒有 `digest`），
  就重新下載一次比對。對不上就停下來。
- CLI 只收 arm64；GUI app 收上游的 universal 版。

### 安裝腳本的寫法

使用者明確要求「不要用太多新技巧，怕資安掃描不過」：

- 只用 macOS 內建指令：`shasum`、`tar`、`unzip`、`install`、`ditto`、`hdiutil`、`defaults`。
- 不連網、不用 `sudo`、只寫入 `~/.local` 和 `~/Applications`。
- **絕不用 `xattr` 移除 quarantine**、不用 `curl | sh`、不用 `eval` 執行下載來的內容。
  Gatekeeper 擋下來就請使用者找 IT，不要繞過。
- 一開始先跑 `shasum -a 256 -c macos-tools.sha256`，有任何不符就什麼都不裝。
- 遇到不在包裡的檔案要跳過（分包 tag 只帶部分檔案），重複執行要安全。
- GUI app 要關掉自動更新：Sparkle 寫 `SUEnableAutomaticChecks`／`SUAutomaticallyUpdate`；
  有自己更新機制的 app（Stats、AltTab）寫進 README，請使用者手動關。

### 驗證方式

- **把 `HOME` 指到 scratchpad 的空目錄**再跑安裝腳本，不要動使用者真正的家目錄。
- `defaults write` 會寫到真正的偏好設定（不看 `HOME`），測試時要換成 echo；也不要在測試中打開 app。
- 每個指令跑 `--version`；故意改壞一個檔案，確認腳本停在 sha256 驗證；app 複製後跑
  `codesign --verify --deep --strict`。
- zshrc 要在真的 pty 裡驗：`script -q <log> zsh -i`。`zsh -c` 沒有 zle，結果不準。
- 檢查來路不明的 dmg：用 `hdiutil attach -readonly -nobrowse` 掛載，看 `codesign`、`spctl`、
  `lipo -archs`、entitlements，用 `strings` 找遙測和連網的 URL。**不要執行它。**

### 新增或升級工具

1. 在 `releases.tsv` 加一行（非 GitHub release 的工具直接手動下載），執行
   `GH_CONFIG_DIR=.gh python3 -I binaries/_maintain/select-releases.py` 挑版本，它會列出 GitHub 記錄的 sha256
2. 下載到 `binaries/<工具>/<版本>/`、比對 sha256、放 `LICENSE`；升級的話刪掉舊版本的資料夾
3. 更新 `macos-tools.sha256`、`install-macos-*.sh`、`binaries/README.md` 的表格，
   再跑 `shasum -a 256 -c macos-tools.sha256` 確認全部 OK
4. 把工具加進 `_maintain/make-subset-tags.sh` 的 `CLI`／`ZSH`／`APPS` 清單（漏了它會報錯）
5. 用假的 `HOME` 跑一次安裝

### Tag

- 每次推上 main 就打一個 lightweight 語義化 tag（`0.0.N`，接著最新的往下編）。
- 分包 tag（`herdr`、`zsh-plugins`、`iterm2`、`macos-cli`、`macos-apps`、`macos-tools`）
  由 `binaries/_maintain/make-subset-tags.sh` 產生：每個 tag 指向一個沒有 parent 的 commit，
  裡面只有那一包的檔案。`binaries/` 的內容改了就要重新產生。
- 分包 tag 已經推上去了，要移動就得 `git push --force origin <tag>`。**先問使用者。**

## 推送前必須檢查機敏資料

**這是 public repo。** 每次 `git push` 之前 — 包含 `gh repo create --push`、`git push --force`、
建立 PR — 一律先掃過即將公開的內容，確認沒有機敏或可識別資料。

檢查範圍是「這次推送新增的所有內容」，不只是最後一個 commit：

```bash
git diff origin/main..HEAD                          # 尚未推送的變更
git ls-files                                        # 目前 tracked 的所有檔案
git log --format='%an <%ae>%n%cn <%ce>' origin/main..HEAD | sort -u   # commit 身分
```

**第三行不能省。** 洩漏不只發生在「內容」，也發生在 commit metadata — author / committer
的姓名與 email 不會出現在 `git diff` 或 `git ls-files` 裡，所以只掃前兩項會整個漏掉。
本 repo 的正確身分是 `tryan <318998150+tryan123456@users.noreply.github.com>`；
出現任何其他值（尤其是真實 gmail、含 `+公司名` 的 subaddress）就是問題，停下來問 user。

用 `10\.[0-9]+\.` 掃內網 IP 會誤判版本號（例如 `10.5.2`），看到命中要逐行確認。

### 要找的東西

**憑證與金鑰**
- `.env`、`.env.local` 等環境變數檔，或任何直接寫死的環境變數值
- token / API key：`gho_`、`ghp_`、`sk-`、`AKIA`、`-----BEGIN * PRIVATE KEY-----`
- 認證設定目錄，例如 `.gh/`（存 gh CLI 的 token）

**可識別資訊**
- 個人或公司 email。注意 `user+tag@gmail.com` 這種 plus-address **不算遮蔽** —
  去掉 `+tag` 就還原成主信箱，而 tag 本身常常又洩漏公司名
- 含使用者名稱的絕對路徑（`/Users/<name>/...`、`/home/<name>/...`）
- GitHub 帳號、真實姓名、公司或部門名稱、專案代號
- 內部網域、主機名稱、內網 IP、非公開的 API endpoint

**機器專屬設定**
- `.claude/settings.local.json`（個人設定，含本機路徑）
- 任何只在單一機器上成立的絕對路徑

### 發現時的處理

**先停下來，不要 push，直接詢問 user。** 說明找到什麼、在哪個檔案的哪一行、
為什麼判斷它是機敏資料，並提供處理選項（加進 `.gitignore`、改用環境變數、
改寫成佔位符、或 user 確認可以公開）。由 user 決定，不要自行判斷「這個應該沒關係」。

若該內容已經被 commit 過，要一併提醒 user：單純刪掉檔案再 commit 是**不夠的**，
舊 commit 仍留有紀錄，需要改寫歷史，而且已經公開過的憑證必須視為外洩、直接輪替。
