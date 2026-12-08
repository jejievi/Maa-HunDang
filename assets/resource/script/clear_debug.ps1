# 清除 MAA 运行日志
# 由 pipeline 节点「==清除日志==」通过 Command 动作调用：
#   powershell.exe -NoProfile -ExecutionPolicy Bypass -File {RESOURCE_DIR}\script\clear_debug.ps1
$ErrorActionPreference = 'SilentlyContinue'

# 脚本位置：<程序根目录>\resource\script\clear_debug.ps1
# 往上两级即程序根目录，debug 目录就在其下
$appRoot = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$debug   = Join-Path $appRoot 'debug'

if (-not (Test-Path -LiteralPath $debug)) {
    exit 0
}

# 1. 错误截图目录 on_error、备份日志等，直接删除
Get-ChildItem -LiteralPath $debug -Force |
    Where-Object { $_.Name -ne 'maafw.log' } |
    Remove-Item -Recurse -Force

# 2. 当前正在写入的 maafw.log 可能被 MaaFW 内核占用，删不掉就清空内容
$log = Join-Path $debug 'maafw.log'
if (Test-Path -LiteralPath $log) {
    try {
        [System.IO.File]::WriteAllText($log, '')
    }
    catch {
        # 文件被独占打开，本次跳过，不影响任务
    }
}

exit 0