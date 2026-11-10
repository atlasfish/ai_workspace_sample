# Windows rsync 运行时

本目录提供团队内部模拟器工具使用的 cwRsync 6.5.0 x64 运行时。`bin` 保存官方发行包中的程序和 DLL；`etc` 保存发行包配置。模拟器脚本通过 `runtime.directory` 定位本目录，并直接启动 `rsync.exe` 和 `ssh.exe`。

| 组件 | 版本 |
| --- | --- |
| cwRsync | 6.5.0 x64 free |
| rsync | 3.5.1，协议 33 |
| OpenSSH | 10.6p1 |
| OpenSSL | 3.5.9 |
| Cygwin DLL | 3.6.11 |

官方主页：<https://itefix.net/cwrsync/>

官方归档：<https://itefix.net/downloads/cwrsync/cwrsync_6.5.0_x64_free.zip>

官方公布的 SHA-256：

```text
8dc20afec889908c05c2abaa21d37f3fcad3e7ea5f3f37e95b25e6178f6b983a
```

原始归档保存在 `../packages/cwrsync_6.5.0_x64_free.zip`。`SOURCE.json` 保存下载来源、组件版本与二进制校验值。内部工具包携带运行库、许可证与来源记录。

## 许可证和上游来源

`README.rsync.txt`、HTML 手册及发行包原有文件随目录保留。`licenses` 保存许可证文本与 Cygwin 许可说明：

| 组件 | 许可及来源 |
| --- | --- |
| rsync | GPLv3 或更新版本；<https://rsync.samba.org/> |
| Cygwin | LGPLv3 或更新版本及 Cygwin linking exception；<https://cygwin.com/licensing.html> |
| OpenSSH | 上游 `LICENCE` 中的 BSD 等许可；<https://www.openssh.com/portable.html> |
| OpenSSL | Apache 2.0；<https://github.com/openssl/openssl> |
| zlib | zlib license；<https://github.com/madler/zlib> |
| zstd、LZ4、xxHash | 随附的 BSD 许可文本；<https://github.com/facebook/zstd>、<https://github.com/lz4/lz4>、<https://github.com/Cyan4973/xxHash> |
| popt | 随附的 `COPYING`；<https://github.com/rpm-software-management/popt> |
| libiconv、libintl | LGPL 许可文本；<https://www.gnu.org/software/libiconv/>、<https://www.gnu.org/software/gettext/> |
| libidn2 | LGPLv3 或更新版本；<https://www.gnu.org/software/libidn/> |
| GCC runtime | GPLv3 与 GCC Runtime Library Exception 3.1；<https://gcc.gnu.org/> |
