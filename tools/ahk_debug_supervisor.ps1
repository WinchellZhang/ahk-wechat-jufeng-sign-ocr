param(
    [Parameter(Mandatory = $true)]
    [string]$ScriptPath,
    [string[]]$ScriptArgs = @("assist")
)

$ErrorActionPreference = "Stop"
$projectDir = Split-Path -Parent (Split-Path -Parent $ScriptPath)
$runtimeDir = Join-Path $projectDir "runtime"
$debugLog = Join-Path $runtimeDir "ahk_debug_supervisor.log"
$ahkPath = "C:\Program Files\AutoHotkey\v2\AutoHotkey64.exe"

New-Item -ItemType Directory -Path $runtimeDir -Force | Out-Null

function Write-DebugLog([string]$message) {
    Add-Content -LiteralPath $debugLog -Value ("$(Get-Date -Format 'yyyy-MM-dd HH:mm:ss') $message") -Encoding UTF8
}

if (-not (Test-Path -LiteralPath $ahkPath)) {
    Write-DebugLog "AHK runner not found: $ahkPath"
    throw "AutoHotkey v2 runner not found: $ahkPath"
}

Add-Type @"
using System;
using System.Text;
using System.Runtime.InteropServices;

public static class AhkErrorWindowReader {
    private delegate bool EnumWindowsProc(IntPtr hWnd, IntPtr lParam);
    private static StringBuilder result;
    [DllImport("user32.dll")] private static extern bool EnumWindows(EnumWindowsProc callback, IntPtr data);
    [DllImport("user32.dll")] private static extern bool EnumChildWindows(IntPtr parent, EnumWindowsProc callback, IntPtr data);
    [DllImport("user32.dll")] private static extern bool IsWindowVisible(IntPtr hWnd);
    [DllImport("user32.dll", CharSet = CharSet.Unicode)] private static extern int GetWindowText(IntPtr hWnd, StringBuilder text, int max);
    [DllImport("user32.dll", CharSet = CharSet.Unicode)] private static extern int GetClassName(IntPtr hWnd, StringBuilder text, int max);

    private static string Text(IntPtr hWnd) {
        var text = new StringBuilder(1024);
        GetWindowText(hWnd, text, text.Capacity);
        return text.ToString();
    }

    private static bool Child(IntPtr hWnd, IntPtr data) {
        var text = Text(hWnd);
        if (!String.IsNullOrWhiteSpace(text)) result.AppendLine("  " + text);
        EnumChildWindows(hWnd, Child, IntPtr.Zero);
        return true;
    }

    private static bool Window(IntPtr hWnd, IntPtr data) {
        if (!IsWindowVisible(hWnd)) return true;
        var title = Text(hWnd);
        var className = new StringBuilder(256);
        GetClassName(hWnd, className, className.Capacity);
        if (title.IndexOf("Error", StringComparison.OrdinalIgnoreCase) >= 0 || className.ToString() == "#32770") {
            result.AppendLine("WINDOW: " + title + " CLASS: " + className);
            EnumChildWindows(hWnd, Child, IntPtr.Zero);
        }
        return true;
    }

    public static string Scan() {
        result = new StringBuilder();
        EnumWindows(Window, IntPtr.Zero);
        return result.ToString().Trim();
    }
}
"@

$psi = New-Object System.Diagnostics.ProcessStartInfo
$psi.FileName = $ahkPath
$quotedScript = '"' + $ScriptPath + '"'
$quotedArgs = @($ScriptArgs | ForEach-Object { '"' + $_ + '"' })
$psi.Arguments = "/ErrorStdOut=1 $quotedScript " + ($quotedArgs -join " ")
$psi.WorkingDirectory = $projectDir
$psi.UseShellExecute = $false
$psi.CreateNoWindow = $true
$psi.RedirectStandardOutput = $true
$psi.RedirectStandardError = $true

Write-DebugLog "starting: $ahkPath $($psi.Arguments)"
$process = New-Object System.Diagnostics.Process
$process.StartInfo = $psi
[void]$process.Start()
$stdoutTask = $process.StandardOutput.ReadToEndAsync()
$stderrTask = $process.StandardError.ReadToEndAsync()
$lastWindowError = [AhkErrorWindowReader]::Scan()

while (-not $process.HasExited) {
    $windowText = [AhkErrorWindowReader]::Scan()
    if ($windowText -and $windowText -ne $lastWindowError) {
        Write-DebugLog "AHK error window detected:`n$windowText"
        $lastWindowError = $windowText
    }
    Start-Sleep -Milliseconds 250
}

$process.WaitForExit()
$stdout = $stdoutTask.Result
$stderr = $stderrTask.Result
if ($stdout) { Write-DebugLog "AHK stdout:`n$stdout" }
if ($stderr) { Write-DebugLog "AHK stderr:`n$stderr" }
Write-DebugLog "AHK exited with code $($process.ExitCode)"
$process.Dispose()
