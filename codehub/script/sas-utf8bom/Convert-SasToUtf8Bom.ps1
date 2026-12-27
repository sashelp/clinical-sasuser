<#
.SYNOPSIS
  把指定目录（含子目录）下的 .sas 文件从 UTF-8 转换为 UTF-8 with BOM（字节级处理，不改写正文）。

.DESCRIPTION
  处理规则：
    1. 只处理扩展名恰为 .sas 的文件，.sas7bdat、.sas.bak 等不会被处理。
    2. 读取原始字节后逐一判断：
       - 文件为 0 字节            -> 空文件，跳过（单独计数）；
       - 开头为 EF BB BF          -> 已含 BOM，跳过；
       - 开头为 FF FE / FE FF     -> UTF-16（LE / BE），判为非 UTF-8，跳过（不修改）；
       - 严格 UTF-8 解码失败      -> 非 UTF-8（如 GBK/ANSI），跳过（不修改）；
       - 严格 UTF-8 解码通过      -> 在原始字节前拼接 EF BB BF，整体写回。
    3. 全程使用 System.IO.File 按字节读写，不使用 Get-Content / Set-Content，
       因此换行符（CRLF/LF）、中文、行尾空白都不会被改写。
    4. 写入前若文件带只读属性会临时去掉，写回后恢复原属性；单个文件失败不影响整批。
    5. 幂等：同一目录重复运行，第二次运行转换数为 0，全部报“已含 BOM”。

.PARAMETER Path
  必填。要扫描的目录（不支持通配符，含中文与空格的路径请用单引号括起来）。

.PARAMETER Recurse
  递归处理子目录。这是默认行为，写出来只是让命令更易读。

.PARAMETER NoRecurse
  只处理目录第一层的 .sas 文件，不进入子目录。若同时给出 -Recurse 和 -NoRecurse，以 -NoRecurse 为准。

.PARAMETER Backup
  可选。备份目录。每个即将被修改的文件，会先按“相对路径”复制到该目录下
  （自动创建子目录结构），然后才写回 BOM。

.PARAMETER Quiet
  只输出末尾汇总，不输出逐文件状态行；失败明细仍会输出，避免静默失败。

.PARAMETER WhatIf
  由 SupportsShouldProcess 提供：只预览计划处理哪些文件，不写入任何字节。

.EXAMPLE
  .\Convert-SasToUtf8Bom.ps1 -Path 'D:\SAS\programs'

.EXAMPLE
  .\Convert-SasToUtf8Bom.ps1 -Path 'D:\SAS\programs' -Backup 'D:\SAS\backup_20261217'

.EXAMPLE
  .\Convert-SasToUtf8Bom.ps1 -Path 'D:\SAS\programs' -Recurse -WhatIf

.EXAMPLE
  .\Convert-SasToUtf8Bom.ps1 -Path 'D:\SAS\programs' -NoRecurse -Quiet

.NOTES
  兼容 Windows PowerShell 5.1 与 PowerShell 7+；本脚本文件自身以 UTF-8 with BOM 保存。
  退出码：0 = 全部成功（含无需处理）；1 = 至少一个文件处理失败；2 = 参数或目录错误。
  提醒：BOM 会影响部分工具或较老的 SAS 读取程序文件，请先在副本上试跑。
#>

[CmdletBinding(SupportsShouldProcess = $true)]
param(
    [Parameter(Mandatory = $true, Position = 0, HelpMessage = '要扫描的目录')]
    [ValidateNotNullOrEmpty()]
    [string]$Path,

    [switch]$Recurse,

    [switch]$NoRecurse,

    [string]$Backup,

    [switch]$Quiet
)

Set-StrictMode -Version 2.0
$ErrorActionPreference = 'Stop'

$script:QuietMode = [bool]$Quiet

# 输出单行状态；-Important 用于失败明细，即使 -Quiet 也要输出
function Write-ItemStatus {
    param(
        [string]$Tag,
        [string]$FilePath,
        [string]$Detail,
        [string]$Color = 'Gray',
        [switch]$Important
    )
    if ($script:QuietMode -and -not $Important) { return }
    $line = '  [' + $Tag + '] ' + $FilePath
    if (-not [string]::IsNullOrEmpty($Detail)) {
        $line = $line + '  -> ' + $Detail
    }
    Write-Host $line -ForegroundColor $Color
}

# 去掉路径末尾的分隔符，便于用 Substring 计算相对路径
function Get-TrimmedRoot {
    param([string]$Value)
    $result = $Value
    while ($result.Length -gt 1 -and ($result.EndsWith('\') -or $result.EndsWith('/'))) {
        $result = $result.Substring(0, $result.Length - 1)
    }
    return $result
}

# ---------------- 校验 -Path ----------------
try {
    $resolved = Resolve-Path -LiteralPath $Path -ErrorAction Stop
}
catch {
    Write-Host ('错误：目录不存在或无法访问 -> ' + $Path) -ForegroundColor Red
    exit 2
}

$root = Get-TrimmedRoot ([string]$resolved.ProviderPath)
if (-not (Test-Path -LiteralPath $root -PathType Container)) {
    Write-Host ('错误：路径不是目录 -> ' + $root) -ForegroundColor Red
    exit 2
}

# ---------------- 校验 / 准备 -Backup ----------------
$backupRoot = $null
if (-not [string]::IsNullOrEmpty($Backup)) {
    $backupRoot = Get-TrimmedRoot ([System.IO.Path]::GetFullPath($Backup))
    if (Test-Path -LiteralPath $backupRoot) {
        if (-not (Test-Path -LiteralPath $backupRoot -PathType Container)) {
            Write-Host ('错误：-Backup 指向的不是目录 -> ' + $backupRoot) -ForegroundColor Red
            exit 2
        }
    }
    elseif ($WhatIfPreference) {
        # -WhatIf 下不创建任何东西
        Write-Host ('提示：-WhatIf 模式不会创建备份目录 -> ' + $backupRoot) -ForegroundColor DarkYellow
    }
    else {
        New-Item -ItemType Directory -Path $backupRoot -Force | Out-Null
    }
}

# ---------------- 枚举 .sas 文件 ----------------
$gciParams = @{ LiteralPath = $root; File = $true; ErrorAction = 'Stop' }
$doRecurse = $true
if ($NoRecurse) { $doRecurse = $false }
if ($doRecurse) { $gciParams['Recurse'] = $true }

try {
    $allFiles = @(Get-ChildItem @gciParams)
}
catch {
    Write-Host ('错误：扫描目录失败 -> ' + $_.Exception.Message) -ForegroundColor Red
    exit 2
}

# 只保留扩展名恰为 .sas 的文件（.sas7bdat / .sas.bak 的 Extension 分别是 .sas7bdat / .bak）
$targets = @($allFiles | Where-Object { $_.Extension -eq '.sas' } | Sort-Object -Property FullName)

$total = $targets.Count
$converted = 0
$alreadyBom = 0
$nonUtf8 = 0
$emptyCount = 0
$failedCount = 0
$plannedCount = 0

# 严格 UTF-8 解码器：不输出 BOM，遇到非法字节序列抛异常
$strictUtf8 = New-Object System.Text.UTF8Encoding($false, $true)

foreach ($file in $targets) {
    $fullPath = $file.FullName

    # ---- 1. 读取原始字节 ----
    try {
        $bytes = [System.IO.File]::ReadAllBytes($fullPath)
    }
    catch {
        $failedCount = $failedCount + 1
        Write-ItemStatus '失败' $fullPath ('读取失败：' + $_.Exception.Message) 'Red' -Important
        continue
    }

    # ---- 2. 空文件 ----
    if ($bytes.Length -eq 0) {
        $emptyCount = $emptyCount + 1
        Write-ItemStatus '空文件' $fullPath '0 字节，跳过' 'DarkGray'
        continue
    }

    # ---- 3. 已含 UTF-8 BOM ----
    if ($bytes.Length -ge 3 -and $bytes[0] -eq 0xEF -and $bytes[1] -eq 0xBB -and $bytes[2] -eq 0xBF) {
        $alreadyBom = $alreadyBom + 1
        Write-ItemStatus '已含BOM' $fullPath '无需处理' 'DarkGray'
        continue
    }

    # ---- 4. UTF-16 BOM（FF FE = LE，FE FF = BE） ----
    if ($bytes.Length -ge 2 -and $bytes[0] -eq 0xFF -and $bytes[1] -eq 0xFE) {
        $nonUtf8 = $nonUtf8 + 1
        Write-ItemStatus '跳过:非UTF-8' $fullPath '检测到 UTF-16LE BOM（FF FE），不是 UTF-8，未修改' 'Yellow'
        continue
    }
    if ($bytes.Length -ge 2 -and $bytes[0] -eq 0xFE -and $bytes[1] -eq 0xFF) {
        $nonUtf8 = $nonUtf8 + 1
        Write-ItemStatus '跳过:非UTF-8' $fullPath '检测到 UTF-16BE BOM（FE FF），不是 UTF-8，未修改' 'Yellow'
        continue
    }

    # ---- 5. 严格 UTF-8 解码验证 ----
    $isUtf8 = $true
    $decodeError = $null
    try {
        [void]$strictUtf8.GetString($bytes)
    }
    catch {
        $isUtf8 = $false
        $decodeError = $_.Exception.Message
    }
    if (-not $isUtf8) {
        $nonUtf8 = $nonUtf8 + 1
        Write-ItemStatus '跳过:非UTF-8' $fullPath ('严格 UTF-8 解码失败（可能是 GBK/ANSI 等编码），未修改：' + $decodeError) 'Yellow'
        continue
    }

    # ---- 6. 用 ShouldProcess 统一控制 -WhatIf / -Confirm ----
    if (-not $PSCmdlet.ShouldProcess($fullPath, '在文件开头添加 UTF-8 BOM')) {
        $plannedCount = $plannedCount + 1
        Write-ItemStatus '计划转换' $fullPath '（-WhatIf 预览，未写入）' 'Cyan'
        continue
    }

    # ---- 7. 备份 + 写回（只读属性临时去掉，写完恢复） ----
    try {
        if ($null -ne $backupRoot) {
            $relative = $fullPath.Substring($root.Length)
            $relative = $relative.TrimStart([char]'\', [char]'/')
            $backupFile = [System.IO.Path]::Combine($backupRoot, $relative)
            $backupDir = [System.IO.Path]::GetDirectoryName($backupFile)
            if (-not [string]::IsNullOrEmpty($backupDir) -and -not (Test-Path -LiteralPath $backupDir)) {
                New-Item -ItemType Directory -Path $backupDir -Force | Out-Null
            }
            Copy-Item -LiteralPath $fullPath -Destination $backupFile -Force
            # 备份副本去掉只读属性，保证下次可覆盖，内容不受影响
            $bakAttrs = [int][System.IO.File]::GetAttributes($backupFile)
            $bakReadOnly = [int][System.IO.FileAttributes]::ReadOnly
            if (($bakAttrs -band $bakReadOnly) -ne 0) {
                [System.IO.File]::SetAttributes($backupFile, [System.IO.FileAttributes]($bakAttrs -band (-bnot $bakReadOnly)))
            }
        }

        # 拼接 BOM + 原始字节，整体写回
        $newBytes = New-Object 'byte[]' ($bytes.Length + 3)
        $newBytes[0] = 0xEF
        $newBytes[1] = 0xBB
        $newBytes[2] = 0xBF
        [System.Array]::Copy($bytes, 0, $newBytes, 3, $bytes.Length)

        $originalAttrs = [System.IO.File]::GetAttributes($fullPath)
        $originalAttrsInt = [int]$originalAttrs
        $readOnlyFlag = [int][System.IO.FileAttributes]::ReadOnly
        $wasReadOnly = (($originalAttrsInt -band $readOnlyFlag) -ne 0)

        try {
            if ($wasReadOnly) {
                [System.IO.File]::SetAttributes($fullPath, [System.IO.FileAttributes]($originalAttrsInt -band (-bnot $readOnlyFlag)))
            }
            [System.IO.File]::WriteAllBytes($fullPath, $newBytes)
        }
        finally {
            if ($wasReadOnly) {
                [System.IO.File]::SetAttributes($fullPath, $originalAttrs)
            }
        }

        $converted = $converted + 1
        $attrNote = ''
        if ($wasReadOnly) { $attrNote = '，只读属性已恢复' }
        Write-ItemStatus '转换' $fullPath ('已添加 BOM，{0} -> {1} 字节{2}' -f $bytes.Length, $newBytes.Length, $attrNote) 'Green'
    }
    catch {
        $failedCount = $failedCount + 1
        Write-ItemStatus '失败' $fullPath $_.Exception.Message 'Red' -Important
    }
}

# ---------------- 汇总 ----------------
$recurseText = '是'
if (-not $doRecurse) { $recurseText = '否' }

Write-Host ''
Write-Host ('汇总：根目录 ' + $root + '（递归：' + $recurseText + '），匹配 .sas 文件 ' + $total + ' 个')
Write-Host ('  转换（已写入 BOM）: ' + $converted)
Write-Host ('  已含 BOM（跳过）  : ' + $alreadyBom)
Write-Host ('  非 UTF-8（跳过）  : ' + $nonUtf8)
Write-Host ('  空文件（跳过）    : ' + $emptyCount)
if ($plannedCount -gt 0) {
    Write-Host ('  -WhatIf 预览（未写入）: ' + $plannedCount)
}
if ($failedCount -gt 0) {
    Write-Host ('  失败              : ' + $failedCount) -ForegroundColor Red
    Write-Host '存在失败项，请查看上面的 [失败] 明细。' -ForegroundColor Red
    exit 1
}

Write-Host ('  失败              : 0')
exit 0
