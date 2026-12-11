param(
    [int]$Width = 1600,
    [int]$Height = 720,
    [string]$ClassName = "UnityWndClass",
    [string]$Title = "魂坠深境",
    [int]$SettleMs = 800
)

$ErrorActionPreference = "Stop"
$logFile = Join-Path $env:TEMP "mhd_set_window_size.log"

function Write-Log([string]$msg) {
    $line = "[{0}] {1}" -f (Get-Date -Format "yyyy-MM-dd HH:mm:ss"), $msg
    Write-Output $line
    Add-Content -Path $logFile -Value $line -Encoding UTF8
}

Add-Type -TypeDefinition @"
using System;
using System.Runtime.InteropServices;
using System.Text;

public class MhdWinSizer
{
    public delegate bool EnumWindowsProc(IntPtr hWnd, IntPtr lParam);

    [DllImport("user32.dll")] public static extern bool SetProcessDPIAware();
    [DllImport("user32.dll")] public static extern bool EnumWindows(EnumWindowsProc lpEnumFunc, IntPtr lParam);
    [DllImport("user32.dll", CharSet = CharSet.Unicode)] public static extern int GetClassName(IntPtr hWnd, StringBuilder lpClassName, int nMaxCount);
    [DllImport("user32.dll", CharSet = CharSet.Unicode)] public static extern int GetWindowText(IntPtr hWnd, StringBuilder lpString, int nMaxCount);
    [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr hWnd);
    [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr hWnd, out RECT lpRect);
    [DllImport("user32.dll")] public static extern bool GetClientRect(IntPtr hWnd, out RECT lpRect);
    [DllImport("user32.dll")] public static extern bool SetWindowPos(IntPtr hWnd, IntPtr hWndInsertAfter, int X, int Y, int cx, int cy, uint uFlags);

    [StructLayout(LayoutKind.Sequential)]
    public struct RECT { public int Left; public int Top; public int Right; public int Bottom; }

    public static IntPtr Find(string className, string titleKeyword)
    {
        IntPtr found = IntPtr.Zero;
        EnumWindows(delegate(IntPtr h, IntPtr l)
        {
            if (!IsWindowVisible(h)) return true;
            StringBuilder cls = new StringBuilder(256);
            GetClassName(h, cls, 256);
            if (cls.ToString() != className) return true;
            StringBuilder txt = new StringBuilder(512);
            GetWindowText(h, txt, 512);
            if (titleKeyword.Length == 0 || txt.ToString().IndexOf(titleKeyword, StringComparison.Ordinal) >= 0)
            {
                found = h;
                return false;
            }
            return true;
        }, IntPtr.Zero);
        return found;
    }
}
"@

[void][MhdWinSizer]::SetProcessDPIAware()

$hwnd = [MhdWinSizer]::Find($ClassName, $Title)
if ($hwnd -eq [IntPtr]::Zero) {
    Write-Log "找不到窗口 class=$ClassName title~=$Title"
    exit 1
}

$outer = New-Object MhdWinSizer+RECT
$client = New-Object MhdWinSizer+RECT
if (-not [MhdWinSizer]::GetWindowRect($hwnd, [ref]$outer)) { Write-Log "GetWindowRect 失败"; exit 1 }
if (-not [MhdWinSizer]::GetClientRect($hwnd, [ref]$client)) { Write-Log "GetClientRect 失败"; exit 1 }

$curW = $client.Right - $client.Left
$curH = $client.Bottom - $client.Top
$frameW = ($outer.Right - $outer.Left) - $curW
$frameH = ($outer.Bottom - $outer.Top) - $curH

Write-Log "hwnd=$hwnd 当前客户区=${curW}x${curH} 边框=${frameW}x${frameH} 目标=${Width}x${Height}"

if ($curW -eq $Width -and $curH -eq $Height) {
    Write-Log "尺寸已符合，无需调整"
    exit 0
}

$SWP_NOZORDER = 0x0004
$SWP_NOACTIVATE = 0x0010
$ok = [MhdWinSizer]::SetWindowPos($hwnd, [IntPtr]::Zero, $outer.Left, $outer.Top,
    ($Width + $frameW), ($Height + $frameH), ($SWP_NOZORDER -bor $SWP_NOACTIVATE))

if (-not $ok) { Write-Log "SetWindowPos 调用失败"; exit 1 }

if ($SettleMs -gt 0) { Start-Sleep -Milliseconds $SettleMs }

$after = New-Object MhdWinSizer+RECT
[void][MhdWinSizer]::GetClientRect($hwnd, [ref]$after)
$newW = $after.Right - $after.Left
$newH = $after.Bottom - $after.Top
Write-Log "调整后客户区=${newW}x${newH}"

if ([Math]::Abs($newW - $Width) -gt 2 -or [Math]::Abs($newH - $Height) -gt 2) {
    Write-Log "尺寸未生效，游戏可能处于独占全屏，请切到窗口化/无边框窗口"
    exit 1
}

exit 0