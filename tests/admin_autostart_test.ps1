# The administrator autostart puts a copy and a task on the PC and takes both away again.
# Run elevated, on a PC without that autostart and with no Switchy running. CI does.
param([string]$Exe = (Join-Path $PSScriptRoot '..\build\Switchy.exe'))
$ErrorActionPreference = 'Stop'
Add-Type -Language CSharp @'
using System; using System.Runtime.InteropServices;
public static class W {
  [DllImport("user32.dll", CharSet = CharSet.Unicode)] public static extern IntPtr FindWindow(string cls, string title);
  [DllImport("user32.dll")] public static extern bool PostMessage(IntPtr h, uint msg, IntPtr w, IntPtr l);
}
'@
$Exe = (Resolve-Path $Exe).Path
$dir = Join-Path $env:ProgramFiles 'Switchy'
$copy = Join-Path $dir 'Switchy.exe'
$runKey = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run'

function Check($name, $ok) { if (-not $ok) { throw "FAIL $name" }; "ok   $name" }
function WaitFor($what, [scriptblock]$cond) {
    for ($i = 0; $i -lt 100; $i++) { if (& $cond) { return }; Start-Sleep -Milliseconds 100 }
    throw "FAIL timed out: $what"
}
function Window($class) { [W]::FindWindow($class, [NullString]::Value) }   # $null would become an empty title
function HasTask { [bool](Get-ScheduledTask -TaskName Switchy -ErrorAction SilentlyContinue) }
function Helper($path, $arg) { (Start-Process $path $arg -Wait -PassThru).ExitCode }
function Pending {   # files Windows deletes or renames at the next restart
    (Get-ItemProperty 'HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager').PendingFileRenameOperations
}
function MenuItem($upPresses) {   # counted from the bottom: 1 = Exit, 2 = administrator autostart, 3 = autostart
    $h = (Window 'SwitchyWindow')
    [void][W]::PostMessage($h, 0x8003, [IntPtr]::Zero, [IntPtr]0x205)   # WM_APP_TRAY, WM_RBUTTONUP
    WaitFor 'the menu' { (Window '#32768') -ne [IntPtr]::Zero }
    for ($i = 0; $i -lt $upPresses; $i++) { [void][W]::PostMessage($h, 0x100, [IntPtr]0x26, [IntPtr]::Zero) }
    [void][W]::PostMessage($h, 0x100, [IntPtr]0x0D, [IntPtr]::Zero)
    WaitFor 'the menu to close' { (Window '#32768') -eq [IntPtr]::Zero }
}
function StartCopy {
    $p = Start-Process $copy -PassThru
    WaitFor 'Switchy to start' { (Window 'SwitchyWindow') -ne [IntPtr]::Zero }
    Start-Sleep -Milliseconds 500
    return $p
}

if ((Test-Path $dir) -or (HasTask) -or (Get-Process Switchy -ErrorAction SilentlyContinue)) {
    throw 'Switchy is installed or running here: turn its autostart off and exit it first'
}

Check 'turned on' ((Helper $Exe '--install-task') -eq 0)
Check 'copy and task are there' ((Test-Path $copy) -and (HasTask))
Check 'turned off from another copy' ((Helper $Exe '--uninstall-task') -eq 0)
Check 'task and folder are gone' (-not (HasTask) -and -not (Test-Path $dir))

[void](Helper $Exe '--install-task')
Set-Content (Join-Path $dir 'note.txt') 'not ours'
[void](Helper $Exe '--uninstall-task')
Check 'a foreign file and its folder stay' (-not (Test-Path $copy) -and (Test-Path (Join-Path $dir 'note.txt')))
Remove-Item (Join-Path $dir 'note.txt')
Remove-Item $dir

# from the installed copy itself, through its tray menu
[void](Helper $Exe '--install-task')
$p = StartCopy
MenuItem 2
WaitFor 'the task to go' { -not (HasTask) }
Check 'the running copy stays until exit' (Test-Path $copy)
MenuItem 2
WaitFor 'the task to return' { HasTask }
MenuItem 1
Check 'exit' ($p.WaitForExit(10000))
Check 'turned on again: the copy stays' (Test-Path $copy)

$p = StartCopy
MenuItem 3   # the normal autostart from this copy replaces the task
WaitFor 'the task to go' { -not (HasTask) }
MenuItem 1
Check 'exit' ($p.WaitForExit(10000))
Check 'the normal autostart keeps the copy' ((Test-Path $copy) -and (Get-ItemProperty $runKey).Switchy -eq "`"$copy`"")
Remove-ItemProperty $runKey Switchy

[void](Helper $Exe '--install-task')
$p = StartCopy
MenuItem 2
WaitFor 'the task to go' { -not (HasTask) }
MenuItem 1
Check 'exit' ($p.WaitForExit(10000))
Check 'the copy is out of the way' (-not (Test-Path $copy))
$pending = Pending
"     left: $(Get-ChildItem $dir -ErrorAction SilentlyContinue)"
"     queued: $(($pending | Where-Object { $_ -like '*Switchy*' }) -join ' | ')"
Check 'the rest goes at the next restart' (($pending -like "*\??\$copy.old") -and ($pending -like "*\??\$dir"))
Check 'turned on before that restart' ((Helper $Exe '--install-task') -eq 0 -and (Test-Path $copy))
[void](Helper $Exe '--uninstall-task')
Check 'and off: nothing is left' (-not (Test-Path $dir))
'all passed'
