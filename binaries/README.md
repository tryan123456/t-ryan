# binaries/：上游原檔

每個工具一個資料夾，結構是 `<工具>/<版本>/<上游 release 原檔>`，旁邊放上游的 `LICENSE`。
檔案沒有解開、沒有改名、內容沒有改過，sha256 可以直接跟上游公開的 release 比對。

| 資料夾 | 說明 |
|---|---|
| [`herdr/`](herdr/README.md) | herdr CLI，Linux 和 macOS |
| `7zip/` | electron-builder 打 Windows 安裝檔用，來自 [electron-builder-binaries](https://github.com/electron-userland/electron-builder-binaries/releases) 的 `7zip@1.0.0` release。上游 repo 沒有 LICENSE 檔，授權在 tarball 裡的 `7zip/LICENSE.txt` |
| 其他 | 下面這組 macOS 工具 |

## macOS 工具組

給 **Apple Silicon（arm64）Mac** 用。在沒有網路的公司電腦上安裝，不需要 admin 權限，
所有東西只會放進自己的家目錄。

### 安裝

```bash
cd binaries
./install-macos-cli.sh                          # CLI 工具 → ~/.local/bin，zsh 外掛 → ~/.local/share/zsh-plugins
cat macos-tools.zshrc >> ~/.zshrc && exec zsh   # zsh 設定，只要加一次
./install-macos-apps.sh                         # GUI app → ~/Applications
```

兩支腳本都會先執行 `shasum -a 256 -c macos-tools.sha256`。只要有一個檔案對不上，
就會停下來，什麼都不裝。腳本只用 macOS 內建的 `shasum`、`tar`、`unzip`、`install`、
`ditto`、`hdiutil`、`defaults`，不連網，也不碰 `/usr/local` 或系統設定。重複執行是安全的。

只想裝其中幾個的話，直接照腳本裡對應那一行手動執行就好，每個工具都只有一兩行。

### 只拿一部分：分包 tag

不想把整個 repo 帶進公司掃描的話，可以只拿某一包。每個 tag 指向一個獨立的 commit，
裡面**只有**那一包的檔案（`binaries/` 底下的路徑和 main 一樣）：

| tag | 內容 | 裝法 |
|---|---|---|
| `herdr` | herdr CLI（Linux、macOS） | 看 `binaries/herdr/README.md` |
| `zsh-plugins` | 5 個 zsh 外掛、fzf（fzf-tab 需要它）、`macos-tools.zshrc` | `install-macos-cli.sh` |
| `iterm2` | iTerm2 | `install-macos-apps.sh` |
| `macos-cli` | 全部 CLI 工具、zsh 外掛、`macos-tools.zshrc` | `install-macos-cli.sh` |
| `macos-apps` | 全部 GUI app | `install-macos-apps.sh` |
| `macos-tools` | 上面三個 macOS 分包的總和 | 兩支腳本都有 |

```bash
git clone --branch zsh-plugins --depth 1 <這個 repo 的網址>
# 或在 GitHub 的 tag 頁面下載該 tag 的 zip
```

分包裡的 `macos-tools.sha256` 只列那一包有的檔案。兩支安裝腳本遇到不在包裡的工具會直接跳過，
`macos-tools.zshrc` 也只會載入有裝的東西。這些 tag 沒有版本號，內容更新時會移到新的 commit；
tag 指向的 commit 訊息裡記錄了它是從 main 的哪個 commit 切出來的。

### CLI 工具

| 指令 | 工具 | 版本 | 用途 | 授權 |
|---|---|---|---|---|
| `rg` | ripgrep | 16.0.0 | 程式碼搜尋（取代 grep） | Unlicense / MIT |
| `fd` | fd | 10.5.2 | 檔案搜尋（取代 find） | Apache-2.0 / MIT |
| `fzf` | fzf | 0.75.0 | 模糊搜尋，Ctrl-R 歷史、Ctrl-T 檔案 | MIT |
| `bat` | bat | 0.26.1 | 有語法高亮的 cat | Apache-2.0 / MIT |
| `lsd` | lsd | 1.2.0 | 有圖示、tree、git 狀態的 ls | Apache-2.0 |
| `zoxide` | zoxide | 0.10.0 | `z` 智慧跳轉目錄 | MIT |
| `delta` | git-delta | 0.22.0 | 好讀的 git diff | MIT |
| `jq` | jq | 1.8.2 | JSON 處理 | MIT |
| `yq` | yq | 4.54.3 | YAML 處理 | MIT |
| `xh` | xh | 0.26.3 | HTTP client（取代 curl / httpie） | MIT |
| `difft` | difftastic | 0.72.0 | 依語法結構比對的 diff | MIT |
| `hyperfine` | hyperfine | 2.0.0 | 命令列 benchmark | Apache-2.0 / MIT |
| `dust` | dust | 1.2.8 | 視覺化目錄大小（取代 du） | Apache-2.0 |
| `btm` | bottom | 0.15.0 | 系統監控（取代 top） | MIT |
| `watchexec` | watchexec | 2.8.0 | 檔案變動時自動重跑指令 | Apache-2.0 |
| `just` | just | 1.59.0 | task runner | CC0-1.0 |
| `direnv` | direnv | 2.38.2 | 進目錄時自動載入 `.envrc` | MIT |
| `starship` | starship | 1.27.0 | shell prompt | ISC |
| `glow` | glow | 3.0.0 | 在終端機讀 Markdown | MIT |
| `yazi`、`ya` | yazi | 26.9.1 | 終端機檔案管理器 | MIT |
| `nvim` | neovim | 0.12.6 | 編輯器，整包放在 `~/.local/share/nvim-macos-arm64` | Apache-2.0 / Vim |
| `k9s` | k9s | 0.51.0 | Kubernetes TUI | Apache-2.0 |
| `lazydocker` | lazydocker | 0.25.2 | Docker TUI | MIT |

lazygit 在 [`vendor/lazygit-offline/`](../vendor/lazygit-offline/README.md)，目前只有 Linux 版。

想讓 git diff 改用 delta 顯示，可以加這幾行：

```bash
git config --global core.pager delta
git config --global interactive.diffFilter 'delta --color-only'
git config --global delta.navigate true
```

### zsh 外掛

| 外掛 | 版本 | 用途 | 授權 |
|---|---|---|---|
| zsh-autosuggestions | 0.7.1 | 依歷史用灰字提示整行，按 → 採用 | MIT |
| zsh-syntax-highlighting | 0.8.0 | 輸入時上色，打錯的指令變紅 | BSD-3-Clause |
| zsh-completions | 0.36.0 | 補充大量指令的補全 | 各檔案各自標示 |
| fzf-tab | 1.3.0 | Tab 補全改成 fzf 選單 | MIT |
| zsh-history-substring-search | 1.1.0 | 打一段字再按 ↑↓ 搜尋歷史 | BSD-3-Clause |

這幾個外掛上游沒有發佈 release 檔，所以這裡放的是 GitHub tag 自動產生的原始碼 tarball。
它們的 sha256 是下載時算出來的，不是上游公告的值。要比對的話，可以從
`https://github.com/<owner>/<repo>/archive/refs/tags/<tag>.tar.gz` 重新下載一次。

`macos-tools.zshrc` 的載入順序有講究：fzf-tab 要放在 `compinit` 之後、autosuggestions
之前；history-substring-search 要放在 syntax-highlighting 之後。

**刻意不用外掛管理器**（zinit、antidote、oh-my-zsh）。這類工具會在 shell 啟動時去 GitHub
clone 或更新，在公司網路下會失敗。

### GUI app

| App | 版本 | 用途 | 授權 | 簽章（TeamID） |
|---|---|---|---|---|
| iTerm2 | 3.7.9 | 終端機 | GPL-2.0 | GEORGE NACHMAN（H7V7XYVQ7D） |
| Rectangle | 2.0.5 | 視窗快捷鍵排列 | MIT | Ryan Hanson（XSYZ3E4B7D） |
| AltTab | 11.10.2 | Windows 風格的視窗切換 | GPL-3.0 | Louis Pontoise（QXD7GW8FHY） |
| Stats | 3.1.1 | menu bar 系統監控 | MIT | Serhiy Mytrovtsiy（RP2S87B72W） |
| LinearMouse | 0.13.0 | 外接滑鼠的捲動與加速度 | MIT | Jiahao Lu（C5686NKYJ7） |
| Maccy | 2.8.0 | 剪貼簿歷史 | MIT | Alexey Rodionov（MN3X4648SC） |

6 個 app 都是 universal binary，也都通過 Apple 公證（`spctl` 顯示 `Notarized Developer ID`）。
如果公司有 app 白名單，把上表的 TeamID 給 IT 就可以申請。

`install-macos-apps.sh` 會關掉 iTerm2、Rectangle、AltTab、LinearMouse、Maccy 的 Sparkle
自動更新檢查。**第一次打開時請再手動確認一次**，順便關掉腳本關不到的設定：

| App | 第一次打開要做的事 |
|---|---|
| iTerm2 | Settings → General → Software Update：取消自動檢查。**不要**裝 AI plugin，也不要啟用 Python API（它的 runtime 要上網下載）。Shell Integration 已經由 `macos-tools.zshrc` 從 app 內建的檔案載入，不用再按選單安裝 |
| AltTab | Preferences → General：更新選「Don't check」、當機回報選「Never send」。它要「輔助使用」和「螢幕錄製」權限（螢幕錄製是為了顯示視窗縮圖） |
| Stats | Settings：「Check for updates」選 Never。它有自己的更新機制，不是 Sparkle |
| Rectangle、LinearMouse | 要「輔助使用」權限 |
| Maccy | 要「輔助使用」權限。**剪貼簿工具常被資安視為資料外洩風險，裝之前先問過 IT** |

公司如果用 MDM 管控「輔助使用」或「螢幕錄製」權限，這幾個 app 可能裝得起來但用不了。

### 如果 macOS 擋下執行檔

從 git clone 下來的檔案不會帶 quarantine 標記，所以正常情況下不會跳出 Gatekeeper 警告。
如果檔案是經過瀏覽器下載才進到公司電腦，CLI 工具可能會被擋，畫面會顯示「無法驗證開發者」。
**這時請找 IT，不要用 `xattr` 把標記拿掉。** 那就是在繞過公司的安全控管，資安掃描也會抓。

### 選版本的規則

- **每個工具都選至少兩週前發佈的最新穩定版**（這次的基準日是 2026-11-25）。
  剛發佈的檔案在資安掃描的信譽資料庫裡還沒有紀錄，容易被標成未知檔案；
  也能避開新版被植入惡意程式、還沒被發現的風險。
- **只收 arm64**：2026 年的公司 Mac 幾乎都是 Apple Silicon。GUI app 是 universal，
  Intel Mac 也能用；CLI 工具要支援 Intel 的話，需要另外補 `x86_64` 的檔案。
- **每個 GitHub release 檔案下載後都比對過 GitHub 提供的 sha256 digest**。iTerm2 比對的
  是官網公布的 sha256。

### 沒收的工具和原因

| 工具 | 原因 |
|---|---|
| eza | 上游沒有發佈 macOS binary，改收功能相同的 lsd |
| tokei | 近幾版都沒有發佈 macOS binary |
| Ice | 2024 年後就沒有新版，上游也沒提供 digest |
| Ghostty、WezTerm | 已經有 iTerm2，不需要第二個終端機 |
| Karabiner-Elements | 需要安裝 driver 和 system extension |
| Raycast、Paste | 閉源、要連網帳號，Paste 還會送遙測資料並透過 iCloud 同步剪貼簿 |
| powerlevel10k | 第一次執行時會從 GitHub 下載 `gitstatusd`，改用 starship |
| Hammerspoon | 是能用 Lua 控制整台電腦的自動化引擎，資安審核不容易過 |
| winCodeSign | 裡面有 Microsoft 的 `signtool.exe`，沒有附授權檔，不能公開散佈。electron-builder 要用時，從 electron-builder-binaries 的 `winCodeSign-2.6.0` release 下載 `winCodeSign-2.6.0.7z`，sha256 是 `cdaec7154dda7cc31f88d886e2489379a0625a737d610b5ae7f62a12f16743a4` |

### 升級某個工具

步驟在 main 分支根目錄的 `CLAUDE.md`，「新增或升級工具」那一節。

### 驗到哪裡

2026-12-09 在 macOS arm64 上，把 `HOME` 指到一個空的暫存目錄跑過：

- `install-macos-cli.sh` 裝完 24 個指令，每個都執行 `--version` 確認版本正確；重跑一次也正常
- 把其中一個檔案改壞一個 byte，腳本會停在 sha256 驗證，什麼都不裝
- 在真的 pty 裡開互動式 zsh 載入 `macos-tools.zshrc`，fzf、autosuggestions、
  syntax-highlighting、history-substring-search、zoxide、starship 都載入成功，沒有錯誤
- `install-macos-apps.sh` 把 6 個 app 複製到 `~/Applications`，複製後 `codesign --verify --deep --strict` 全部通過

**還沒驗的**：`defaults write` 寫入後，app 啟動時是否真的不再檢查更新（測試時沒有實際執行 app）；
在真的公司電腦、MDM 管控下的行為。
