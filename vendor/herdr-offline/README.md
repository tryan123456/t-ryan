# herdr-offline

`curl -fsSL https://herdr.dev/install.sh | sh` 的離線版，裝 `herdr` CLI 本體（終端機裡的
workspace 管理器，`herdr plugin link` 就是它）。跟 [`../herdr-app-offline/`](../herdr-app-offline/README.md)
的 GUI app 是不同的東西。

```bash
./install-offline.sh --list             # 只驗 sha256，不動系統
./install-offline.sh                    # 裝最新的版本資料夾，到 ~/.local/bin/herdr
./install-offline.sh --version 0.9.5    # 指定版本
HERDR_INSTALL_DIR=/opt/bin ./install-offline.sh   # 換安裝位置（上游的變數）
```

支援 `linux-x86_64`、`linux-aarch64`、`macos-x86_64`、`macos-aarch64`。
Windows 上游走 PowerShell installer，這包沒收。目標機器只需要 `sh` 和 `awk`，不需要 `curl`。

## 結構

每個版本一個資料夾，舊版可以並存：

```
0.9.5/
  install.sh            上游 https://herdr.dev/install.sh 原文
  latest.json           上游 https://herdr.dev/latest.json 原文（含 sha256）
  herdr-<target>        四個平台的 binary，約 22–30 MB
fetch.sh                在有網路的機器上拉最新版
install-offline.sh      離線安裝
lib.sh                  兩支腳本共用
LICENSE.upstream        上游的 Apache-2.0 授權
```

binary 在 git 裡，clone 下來就能直接裝。

## 原理

上游 `install.sh` 連網兩次：抓 `https://herdr.dev/latest.json`，再抓裡面寫的 GitHub
release binary。這兩個 URL 都寫死在腳本或 manifest 裡，沒有環境變數可以改指 mirror，所以：

1. **上游腳本和 manifest 一個字都沒改**，直接從版本資料夾跑。
2. PATH 前面放一個 `curl` shim，只認那兩個 URL：manifest 給本機的 `latest.json`，
   `…/releases/download/v<版本>/<檔名>` 給同資料夾的 binary。其他 URL 一律拒絕，安裝失敗。
   之後上游腳本如果多了連網的地方，會直接失敗，不會偷偷連出去。
3. sha256 是上游發佈的值，由上游腳本自己檢查 —— 壞掉或被換掉的 binary 會跟線上一樣被擋下。
   `install-offline.sh` 在跑上游腳本之前也會先驗一次，錯誤訊息比較清楚。

## 更新到新版

在有網路的機器上：

```bash
./fetch.sh                  # 全部平台
./fetch.sh linux-x86_64     # 只抓要用的
```

它會讀 `latest.json` 的版本號，建一個新的版本資料夾。已經下載且 sha256 對的檔案會跳過。
如果上游 `install.sh` 不再讀 `https://herdr.dev/latest.json`，`fetch.sh` 會直接停下來，
因為 `install-offline.sh` 的 shim 要跟著改。
