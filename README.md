# t-ryan

個人用的 public repo，放了幾種互不相干的東西。下表是每個資料夾放什麼、怎麼用。

| 路徑 | 放什麼 | 說明 |
|---|---|---|
| `binaries/` | 上游原檔：單一執行檔、GUI app、zsh 外掛。主要是給沒有網路的 Apple Silicon Mac 用的 macOS 工具組 | [binaries/README.md](binaries/README.md) |
| `vendor/` | 要多個元件配合、有自己安裝流程的離線安裝包，大多給 Linux | [vendor/README.md](vendor/README.md) |
| `examples/` | 自己寫的小專案和實驗，每個都有自己的 `package.json` | 各自的 README |
| `tests/` | Playwright 測試，設定在根目錄的 `playwright.config.ts` 和 `package.json` | `npm install`，再執行 `npm test` |
| `scripts/` | 本機維運腳本。預設不進 git，只有 `.gitignore` 列為例外的檔案會公開 | 看腳本開頭的註解 |

只想拿 macOS 工具組的其中一包，不想 clone 整個 repo 的話，用分包 tag。
做法在 [binaries/README.md](binaries/README.md) 的「只拿一部分：分包 tag」。

## 新東西放哪裡

照順序看，放進第一個符合的位置：

1. 上游發佈的單一檔案，不用改就能裝，例如執行檔、`.dmg`、外掛的原始碼 tarball：
   放 `binaries/<工具>/<版本>/<上游原檔>`，旁邊放上游的 `LICENSE`。
2. 要多個檔案配合，或要自己寫安裝流程：放 `vendor/<名稱>-offline/`。
3. 自己寫的程式或實驗：放 `examples/<名稱>/`。它有自己的 `package.json` 和 `.gitignore`，
   不共用根目錄的依賴，要在該目錄執行 `npm install`。
4. Playwright 測試：放 `tests/`。
5. 只在自己機器上用的腳本：放 `scripts/`。

都不符合的話，不要在根目錄開新資料夾，先把上面這張表改好。

`node_modules/`、`dist/`、`target/` 這類 build 產物不進 git。
