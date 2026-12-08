# 清除 MAA 运行日志
# 由 pipeline 节点「==清除日志==」通过 Command 动作调用：
#   powershell.exe -NoProfile -ExecutionPolicy Bypass -File {RESOURCE_DIR}\script\clear_debug.ps1
#
# 程序根目录下有两处日志：
#   debug\   —— MaaFramework 内核日志 maafw.log、错误截图 on_error\
#   logs\    —— MFAAvalonia 按天滚动的 log-YYYYMMDD.log
# 正在被程序占用的当次日志删不掉，脚本自动跳过，重启后下次执行即可清空。
$ErrorActionPreference = 'SilentlyContinue'

# 脚本位置：<程序根目录>\resource\script\clear_debug.ps1，往上两级就是程序根目录
$appRoot = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)

# 1. debug\：错误截图 on_error\、maafw.bak.log 等全部删除，只留当前 maafw.log
$debug = Join-Path $appRoot 'debug'
if (Test-Path -LiteralPath $debug) {
    Get-ChildItem -LiteralPath $debug -Force |
        Where-Object { $_.Name -ne 'maafw.log' } |
        Remove-Item -Recurse -Force

    # 当前 maafw.log 被内核占用时删不掉，退而尝试清空；仍失败就跳过
    $log = Join-Path $debug 'maafw.log'
    if (Test-Path -LiteralPath $log) {
        try {
            $fs = [System.IO.File]::Open($log, 'Truncate', 'Write', 'None')
            $fs.Close()
        }
        catch {
            # 被占用，保留当次日志
        }
    }
}

# 2. logs\：MFAAvalonia 的按天日志，删历史文件；当天正在写的会因占用而跳过
$logs = Join-Path $appRoot 'logs'
if (Test-Path -LiteralPath $logs) {
    Get-ChildItem -LiteralPath $logs -File -Force |
        Where-Object { $_.Name -like 'log-*.log' -and $_.LastWriteTime -lt (Get-Date).Date } |
        Remove-Item -Force
}

exit 0