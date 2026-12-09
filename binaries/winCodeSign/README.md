# winCodeSign

electron-builder 打 Windows 安裝檔時用來簽章和打包 appx 的工具組。沒有網路時，electron-builder 沒辦法自己下載它。

`2.6.0/winCodeSign-2.6.0.7z` 是 [electron-builder-binaries](https://github.com/electron-userland/electron-builder-binaries/releases/tag/winCodeSign-2.6.0) 的 release 原檔，沒有改過。
上游沒有公布 sha256，下面的值是從上游重新下載後算出來的：

```
cdaec7154dda7cc31f88d886e2489379a0625a737d610b5ae7f62a12f16743a4  winCodeSign-2.6.0.7z
```

## 授權

上游 repo 沒有 LICENSE 檔，壓縮檔裡也只附了 OpenSSL 的授權。壓縮檔裡有好幾個不同來源的元件，
所以各元件的授權原文放在 `LICENSES/`。格式照 electron-builder-binaries 新版 `win-codesign@1.x` release 裡的 `LICENSES/`：

| 檔案 | 內容 |
|---|---|
| `LICENSES/MANIFEST.tsv` | 壓縮檔裡的每個執行檔和函式庫屬於哪個元件 |
| `LICENSES/SOURCES.tsv` | 每個元件的版本、授權原文從哪裡抓的、開源元件的原始碼在哪裡 |
| `LICENSES/<元件>/` | 授權原文，從固定版本的上游原樣複製，沒有手寫或改寫 |

| 元件 | 授權 | 在壓縮檔裡的位置 |
|---|---|---|
| Windows SDK 工具（signtool、makeappx 等） | Microsoft Windows SDK 授權 | `windows-10/`、`windows-6/` |
| osslsigncode | GPL-3.0 以上，附 OpenSSL 例外 | `linux/`、`darwin/` |
| libgsf | LGPL-2.1，靜態連結在 `linux/osslsigncode` 裡 | `linux/osslsigncode` |
| bzip2、zlib | 寬鬆授權，靜態連結在 `linux/osslsigncode` 裡 | `linux/osslsigncode` |
| OpenSSL 1.0.2 | OpenSSL License 和 SSLeay License | `openssl-ia32/`、`darwin/10.12/lib/` |
| rcedit | MIT | `rcedit-*.exe` |

沒有對應授權的只有 `appxAssets/` 的 4 張範例圖，它們來自 electron-builder 本身。

## 散佈前要知道的事

Windows SDK 授權只允許轉散佈 [Microsoft REDIST 清單](https://learn.microsoft.com/en-us/legal/windows-sdk/redist)上的檔案。
2026-12-10 查到的清單裡有 `SignTool.exe`、`MakeAppx.exe`、`MakePri.exe`，以及它們需要的 DLL。
`makecert.exe`、`makecat.exe`、`pvk2pfx.exe` 不在清單上。上游新版的 `windows-kits-bundle` 還是有放這三個，而且也歸在 Windows SDK 授權底下。

`LICENSES/windows-sdk/` 裡的授權原文對應的是 SDK 10.0.26100.0，壓縮檔裡的工具是 10.0.17763.1 和 Windows 8.1 SDK 的版本。
舊版 SDK 的授權原文只附在 SDK 安裝檔裡，所以這裡用的是上游新版 bundle 附的那一份。

osslsigncode 是 GPL，libgsf 是 LGPL。散佈它們的執行檔時，要讓拿到的人取得原始碼。原始碼位置寫在 `LICENSES/SOURCES.tsv`。
