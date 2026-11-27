# herdr-app-offline

`curl -fsSL https://releases.herdr.dev/app/install.sh | sh` 的離線版。
裝 Herdr app（GUI）0.1.18，以及 herdr-core（`hc`）0.1.22。

```bash
./install-offline.sh --list    # 只驗 sha256，不動系統
./install-offline.sh           # 裝 app；沒有 herdr-core 就一起裝
./install-offline.sh --core    # 只裝 / 更新 herdr-core
```

支援 `linux-x86_64`、`linux-aarch64`、`macos-aarch64`（含 Rosetta 下的 Apple Silicon）。
Intel Mac 上游本來就不支援。目標機器需要 `curl` 和 `tar`（上游腳本的要求）。

## 原理

線上安裝會連網三次：抓 `app/latest.json`、抓 app tarball、`curl … core/install.sh | sh`
（它再抓 `core/latest.json` 和 core tarball）。兩支上游腳本都讀 `HERDR_RELEASES_URL`
決定 release server，而 curl 讀得了 `file://`，所以：

1. `releases/` 是上游四個檔案的原文：`app/install.sh`、`app/latest.json`、
   `core/install.sh`、`core/latest.json`。**上游腳本一個字都沒改。**
2. `install-offline.sh` 在暫存目錄建一個 `file://` mirror，`latest.json` 裡只把 `url`
   改成本機 tarball，**sha256 保持上游發佈的值** —— 壞掉或被換掉的 tarball
   會被上游自己的檢查擋下，跟線上一樣。
3. PATH 前面放一個 `curl` shim，遇到任何非 `file://` 的 URL 就拒絕並讓安裝失敗。
   之後換新版上游腳本，如果多了連網的地方，會直接失敗，不會偷偷連出去。
4. macOS 上，core installer 只有在 URL 是官方 server 時才檢查 Developer ID 簽章，
   改指 mirror 會讓這步被跳過。`install-offline.sh` 自己補跑同一個檢查，
   requirement 字串直接從 `releases/core/install.sh` 讀出來，不會跟上游不同步。
5. 上游 app installer 遇到 core 裝失敗只會印一行就繼續（「Herdr 打開時會再提示」），
   離線環境不會有之後，所以這裡把它當失敗處理。

## 補齊 artifacts/

`artifacts/` 不在 git 裡（三個 target 加起來約 108 MB）。clone 下來之後，在有網路的機器上：

```bash
./fetch.sh                  # 全部 target
./fetch.sh linux-x86_64     # 只抓要用的
```

會依照 `releases/*/latest.json` 下載，逐一比對 sha256，已經有的會跳過。

搬機器用 tar，不要走 git：

```bash
tar -czf herdr-app-offline.tgz -C .. herdr-app-offline
```

## 升級版本

在有網路的機器上，重抓 `releases/` 四個檔，看一下 diff（尤其是 `install.sh`
有沒有多出連網的地方），再跑 `fetch.sh`：

```bash
for f in app/install.sh app/latest.json core/install.sh core/latest.json; do
  curl -fsSL "https://releases.herdr.dev/$f" -o "releases/$f"
done
git diff releases/
./fetch.sh
```

## 驗證過的部分

在 macOS arm64 上用 `sandbox-exec` 擋掉所有對外連線、搭配暫時的 `HOME` 跑過：

- 完整安裝成功：Herdr.app 帶 Developer ID（Herdr, Inc. / 2W9652Q7QR）簽章，`hc --version` 回 `hc 0.1.22`
- 重跑冪等：app 換新，既有的 core 保留不動並提示 `--core`
- `--core` 在乾淨的 HOME 上只裝 core
- 竄改 app 或 core tarball：sha256 不符，安裝失敗
- 在上游腳本塞一行 `curl https://…`：被 shim 擋下，安裝失敗

**Linux 還沒實測**（當時 docker daemon 沒開）。腳本走的是同一條路，
但第一次在 Linux 上用之前，建議先在 `docker run --network none` 裡跑一遍。

## 不在範圍內

- 這裡只處理「安裝」。Herdr app 執行時本來會自己更新 app 和 core，
  離線時那些檢查應該只會失敗，但沒有驗證過 app 本身完全離線時的行為。
- 這個 Herdr app 跟 `~/.local/bin/herdr`（herdr TUI）是不同的東西，
  安裝時不會動到它。

`releases/*/install.sh` 是上游的程式碼，授權（Apache-2.0）在 `LICENSE.upstream`。
