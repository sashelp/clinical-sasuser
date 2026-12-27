# Convert-SasToUtf8Bom.ps1

把指定目录（含子目录）下的 `.sas` 文件从 **UTF-8** 转换为 **UTF-8 with BOM**（`EF BB BF`）。
面向 Windows + SAS 9.4 环境，主脚本为 PowerShell，兼容 Windows PowerShell 5.1 与 PowerShell 7+。

转换是**字节级**的：读取原始字节 → 校验 → 在原始字节前拼接 3 字节 BOM → 整体写回。
全程不使用 `Get-Content` / `Set-Content`，因此换行符（CRLF/LF）、中文、行尾空白都不会被改写。

---

## 1. 环境要求

- Windows PowerShell 5.1（Windows 10/11 自带）或 PowerShell 7+。
- 无需管理员权限；能读写目标目录即可。
- 脚本文件自身以 UTF-8 with BOM 保存，避免 5.1 下中文注释/提示乱码。

## 2. 快速开始

```powershell
# 先预览会处理哪些文件（不写入任何字节）
.\Convert-SasToUtf8Bom.ps1 -Path 'D:\SAS\programs' -WhatIf

# 正式转换，并先把原文件备份到 D:\SAS\backup
.\Convert-SasToUtf8Bom.ps1 -Path 'D:\SAS\programs' -Backup 'D:\SAS\backup'

# 只处理当前目录第一层
.\Convert-SasToUtf8Bom.ps1 -Path 'D:\SAS\programs' -NoRecurse

# 只要汇总，不要逐文件输出
.\Convert-SasToUtf8Bom.ps1 -Path 'D:\SAS\programs' -Quiet
```

若系统执行策略拦截脚本，可只在本次会话放开：

```powershell
Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass
```

## 3. 参数

| 参数 | 类型 | 必填 | 说明 |
| --- | --- | --- | --- |
| `-Path` | string | 是 | 要扫描的目录（不支持通配符）。路径含空格/中文时用单引号括起来 |
| `-Recurse` | switch | 否 | 递归子目录。**默认行为**，写出来只为让命令更易读 |
| `-NoRecurse` | switch | 否 | 只处理第一层，不进入子目录。与 `-Recurse` 同时给出时以 `-NoRecurse` 为准 |
| `-Backup` | string | 否 | 备份目录。每个**即将被修改**的文件先按相对路径复制到该目录（自动建子目录），再写回 |
| `-Quiet` | switch | 否 | 只输出末尾汇总，不输出逐文件状态行；**失败明细仍会输出**，避免静默失败 |
| `-WhatIf` | switch | 否 | 由 `SupportsShouldProcess` 提供：只预览，不写入、不建备份目录 |
| `-Confirm` | switch | 否 | 由 `SupportsShouldProcess` 提供：逐个文件确认 |

## 4. 输出与状态行

每个被匹配到的 `.sas` 文件输出一行：

```
  [转换] D:\SAS\programs\a.sas  -> 已添加 BOM，83 -> 86 字节
  [已含BOM] D:\SAS\programs\b.sas  -> 无需处理
  [跳过:非UTF-8] D:\SAS\programs\d.sas  -> 严格 UTF-8 解码失败（可能是 GBK/ANSI 等编码），未修改：...
  [跳过:非UTF-8] D:\SAS\programs\e.sas  -> 检测到 UTF-16LE BOM（FF FE），不是 UTF-8，未修改
  [空文件] D:\SAS\programs\f.sas  -> 0 字节，跳过
  [失败] D:\SAS\programs\g.sas  -> 读取失败：Access to the path ... is denied.
  [计划转换] D:\SAS\programs\h.sas  -> （-WhatIf 预览，未写入）
```

末尾汇总示例：

```
汇总：根目录 D:\SAS\programs（递归：是），匹配 .sas 文件 8 个
  转换（已写入 BOM）: 4
  已含 BOM（跳过）  : 1
  非 UTF-8（跳过）  : 2
  空文件（跳过）    : 1
  失败              : 0
```

## 5. 退出码

| 退出码 | 含义 |
| --- | --- |
| `0` | 全部成功（含“无需处理”的情况） |
| `1` | 至少一个文件处理失败（读取/写入/属性操作等），明细见 `[失败]` 行 |
| `2` | 参数或目录错误（`-Path` 不存在、不是目录、`-Backup` 指向文件、扫描失败等） |

## 6. 处理规则细节

1. **只处理扩展名恰为 `.sas`** 的文件。按 `FileInfo.Extension` 精确比较，`x.sas7bdat`（扩展名 `.sas7bdat`）与 `y.sas.bak`（扩展名 `.bak`）不会被处理。
2. **空文件（0 字节）**：不写入 BOM，单独计数为“空文件”。
3. **已有 BOM**：开头为 `EF BB BF` → 计入“已含 BOM”，不做任何写入。
4. **UTF-16**：开头为 `FF FE`（UTF-16LE）或 `FE FF`（UTF-16BE）→ 判为“非 UTF-8”，原文件不动，并在原因里写明识别到的 BOM。
5. **GBK/ANSI 等**：用 `New-Object System.Text.UTF8Encoding($false, $true)` 严格解码（非法字节序列会抛异常）；抛异常即判为“非 UTF-8”，原文件不动。
6. **只读属性**：写入前去掉 ReadOnly，写回后在 `finally` 中恢复原属性；即使写入失败也会尝试恢复。
7. **单文件失败不影响整批**：每个文件独立 `try/catch`，最后汇总，有失败则退出码为 1。
8. **幂等**：重复运行同一目录，第二次运行时“转换（已写入 BOM）”为 0，全部为“已含 BOM”。

## 7. 注意事项

> **BOM 会影响部分工具或较老的 SAS 读取程序文件。** 某些第三方 SAS 代码解析工具、代码比对/版本管理工具、老版本 SAS 相关读取程序可能把 BOM 当作正文的一部分处理（例如首行宏语句报错、日志里出现怪字符、代码差异首行变化）。请**先在副本上试跑**，确认你们的工具链（SAS 9.4 的 `%include`、EG/Studio、代码仓库 diff 等）能够接受 BOM，再对正式目录执行。

- 建议先 `-WhatIf` 预览，再用 `-Backup` 备份后执行；确认无误后可删除备份目录。
- `-Backup` 只备份**被修改**的文件（即真正写入 BOM 的 UTF-8 文件），已含 BOM、非 UTF-8、空文件不备份。
- 脚本按字节读写，不改变文件编码以外的内容；但会更新文件的修改时间。
- 文件时间戳、ACL、所有者等由操作系统行为决定，脚本只显式处理 ReadOnly 属性。
- Windows PowerShell 5.1 的控制台若仍显示中文乱码，多半是控制台代码页问题：先执行 `chcp 65001`，或改用 PowerShell 7 / Windows Terminal。这不影响文件处理结果。
- 超长路径（>260 字符）在 5.1 下可能无法访问，建议改用 PowerShell 7，或缩短路径。
- 符号链接/快捷方式不会被跟随处理（`Get-ChildItem` 默认行为）。

## 8. 验证情况（如实说明）

- **实际执行的运行时**：Debian GNU/Linux 13 + PowerShell **7.4.6**（官方 linux-x64 tar.gz 安装）。
- **已实测**：在沙箱内构造 8 类夹具（无 BOM UTF-8 中文、已含 BOM、纯 ASCII、GBK、UTF-16LE、空文件、两层中文/空格子目录、只读文件）加 2 个扩展名干扰文件，共执行 46 项断言，全部通过。覆盖：
  - 转换后前三字节为 `EF BB BF`，且偏移 3 之后的字节与原始文件用 `cmp` 比对完全一致（含 CRLF 保留）；
  - 跳过项（GBK、UTF-16LE、空文件、已含 BOM）哈希不变；
  - `x.sas7bdat`、`y.sas.bak` 未处理且未出现在输出中；
  - 只读文件转换后权限仍为 444；
  - 第二次运行转换数为 0（幂等）；
  - `-WhatIf` 不改变任何文件字节/大小/mtime，且不创建备份目录；
  - `-Backup` 备份内容与原始文件逐字节一致、按相对路径保留子目录、不备份跳过项；
  - `-NoRecurse` 不进入子目录；`-Quiet` 无逐文件行；
  - 不可读文件记为失败、其余文件仍转换、退出码 1；目录不存在退出码 2。
- **静态检查**：PSScriptAnalyzer 1.25.0 的 `PSUseCompatibleSyntax`（TargetVersions 5.1）与 `PSUseCompatibleCommands`（win-8_x64 … 5.1 profile）命中数为 0，未发现 5.1 不支持的语法/命令。
- **未验证**：本环境没有 Windows，因此**没有在真实 Windows PowerShell 5.1 / Windows 文件系统上执行过**；5.1 兼容性结论来自静态检查与语法约束（未使用 `??`、`?.`、三元、`-Parallel`），只读属性在 Windows 上的“去掉-写入-恢复”行为按 .NET `FileAttributes` 标准实现编写。建议在 Windows 上先用 `-WhatIf` 和一小份副本验证一次。
