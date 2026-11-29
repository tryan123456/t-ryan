# estro-offline

[Estro](https://munza.github.io/herdr-mods/docs/estro.html) 的離線版：Herdr app 的一個 layout，
加上它用到的 8 個 mod（Better Files / Changes / Sidebar / Tabs / Config / Search、Branch PR、Branch Issue）。

```bash
./install-offline.sh --list    # 驗 helper 的 sha256、列出會裝 / 更新哪些，不動系統
./install-offline.sh           # 安裝，跑 herdr-app check，切到 estro layout
```

支援 `linux-x86_64`、`linux-aarch64`、`macos-aarch64`（跟 `herdr-app-offline/` 一樣）。
目標機器要先裝好 Herdr app（用 `../herdr-app-offline/`），而且**打開過一次**，
讓它建出 `~/.config/herdr-app/`。不需要 Go、git、jq、python、node。

整包都在 git 裡（含 helper binary，約 28 MB），clone 下來就能直接裝。

## 為什麼要搬

上游的安裝方式是把這段 prompt 貼給 Herdr 裡的 agent：

> Read ~/.config/herdr-app/AGENTS.md, then add this layout: https://github.com/munza/herdr-mods/tree/main/estro

agent 會去 GitHub 讀 `estro/`，再照每個 mod 的 RECIPE 從 GitHub 抓檔案；
Branch PR 和 Branch Issue 還要在本機用 Go 1.23+ `go build` 出 helper。
三件事都要網路（GitHub、Go toolchain），離線環境一件都做不到。

## 原理

1. `upstream/` 是 [munza/herdr-mods](https://github.com/munza/herdr-mods) 的快照，
   commit 記在 `upstream/REVISION`。只留安裝需要的：每個 mod 的 `mods/<mod>/`、
   `README.md`、`RECIPE.md`、`keys.json`，Branch PR / Issue 的 `helper/` 原始碼，
   以及 `estro/layouts/estro.json`。**檔案內容一個字都沒改**，只是少了 tests、預覽圖、
   編輯器型別檔（`*.d.ts`、`jsconfig.json`，上游 `sync.sh` 本來就不會裝它們）。
2. `artifacts/<target>/` 是兩支 helper（`herdr-pr`、`herdr-linear`），用 `upstream/` 裡的原始碼
   cross-compile，`CGO_ENABLED=0` 靜態連結。`manifest.txt` 記 sha256，安裝前會比對。
3. `install-offline.sh` 做的事跟上游 agent 一樣，只是來源換成本機：
   - 把 `mods/<mod>/` 複製到 `~/.config/herdr-app/mods/<mod>/`，helper 放進 `bin/`
     （上游 Go installer 放的位置，mod 從 `mods/branch-pr/bin/herdr-pr` 呼叫）
   - `layouts/estro.json` 已經存在就不動（上游：「your existing estro layout is left alone」）
   - 每個 mod 跑 `herdr-app check`，全部通過才 `layout.switch` 到 estro
4. **更新**：同名同 title 的 mod 會整個換新（舊版留下的檔案會清掉），
   但已安裝的 `mod.json` 裡的 `"settings"`（Better Config 存使用者設定的地方）會搬到新的 `mod.json`。
5. **衝突**：`mods/<mod>` 是 symlink，或是 title 不同的別的 mod，就整個中止，
   一個都不裝（上游：「never overwrites a mod already there under the same name」）。
   所有檢查都在動手前跑完。
6. **快捷鍵不會自動加**。上游規定只有在使用者同意時才合併 `keys.json`，
   因為 Herdr 對改過的 `keys.json` 不再更新預設快捷鍵。安裝完會印出建議的快捷鍵
   （⌘⌥P 開 Better Search 等），要的話自己加到 `~/.config/herdr-app/keys.json` 的 `"global"`。

## 離線環境裡的限制

這些是 mod 本身的行為，不是安裝的問題：

- **Branch PR** 靠 `gh` 連 GitHub。內網沒有 GitHub（例如只有 Azure DevOps）時，
  面板會顯示 `gh` 沒裝 / 沒登入，其他功能不受影響。
- **Branch Issue** 預設讀 Linear（需要 `LINEAR_API_KEY`），GitHub 模式一樣要 `gh`。離線時同上。
- 用不到的話可以從 `estro.json` 拿掉它們的按鈕和 block（上游 RECIPE 允許），
  但 mod 本身還是要裝著，否則 layout 會引用到不存在的 mod。
- 介面裡「在 GitHub 上打開」之類的連結，離線時點了打不開。

## 升級版本

在有網路、有 Go 1.23+ 的機器上：

```bash
./fetch.sh                 # 抓 main 最新版
./fetch.sh <commit>        # 或指定 commit
git diff --stat            # 看改了什麼，尤其是 RECIPE.md 有沒有多出新的安裝步驟
```

`fetch.sh` 會檢查上游 `estro/mods/` 的 mod 清單跟 `lib.sh` 的 `MODS` 一致、
`estro.json` 沒有引用其他 mod，不一致就停下來，不會悄悄裝少。
**RECIPE.md 改了安裝步驟時（新的檔案位置、新的 helper），`install-offline.sh` 要跟著改。**

helper 的 build 是可重現的：用同一版 Go 重跑 `./fetch.sh "$(cat upstream/REVISION)"`，
`manifest.txt` 的 sha256 不會變（快照當時用的是 go1.26.11）。

## 驗證過的部分

- macOS arm64：用 `sandbox-exec` 擋掉所有對外連線、暫時的 `HOME`，搭配這個 repo 的 Herdr 0.1.18，
  8 個 mod 的 `herdr-app check` 全過
- Linux x86_64 和 aarch64：`docker run --network none`（Ubuntu 24.04 + Herdr 需要的 X11/Wayland 函式庫），
  Herdr 0.1.18 linux 版，8 個 mod 的 `herdr-app check` 全過，helper 是對應架構的靜態 ELF
- 更新時保留 `settings`（含跳脫字元的字串），舊版殘留檔案被清掉，既有的 `estro.json` 不被覆蓋
- 同名但不同 title 的 mod：中止，系統完全沒變
- 竄改 helper：sha256 不符，中止，系統完全沒變
- `fetch.sh` 重跑：`manifest.txt` 完全相同

**沒驗證的**：Herdr 視窗實際開著時的 `layout.switch`（測試環境裡沒有視窗，腳本會提示手動切換），
以及 helper 連上真的 GitHub / Linear 之後的行為。上游是對 Herdr 0.1.16 做測試的。

## 授權

`upstream/` 是上游的程式碼，Apache-2.0，見 `upstream/LICENSE` 和 `upstream/NOTICE`。
