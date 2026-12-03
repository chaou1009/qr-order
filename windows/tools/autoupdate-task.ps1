# Turns automatic updates on (or off with AUTO_UPDATE=0 in config.ini).
# The update check runs 3 minutes after the computer turns on, and every day at 4:00 AM if the computer is on.
# It only installs when GitHub has a newer version, and goes back to the old version if the new one does not start.
param([switch]$Quiet)
. "$PSScriptRoot\common.ps1"
try {
  $cfg = Read-Config
  if ($cfg.AUTO_UPDATE -eq '0') {
    if (Get-ScheduledTask -TaskName $UpdateTaskName -ErrorAction SilentlyContinue) { Unregister-ScheduledTask -TaskName $UpdateTaskName -Confirm:$false }
    if (-not $Quiet) { Ok 'Automatic updates are off (AUTO_UPDATE=0 in config.ini)' }
    exit 0
  }
  $action  = New-ScheduledTaskAction -Execute 'powershell.exe' -Argument "-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File `"$AppDir\tools\update.ps1`" -Auto" -WorkingDirectory $AppDir
  $boot    = New-ScheduledTaskTrigger -AtStartup
  $boot.Delay = 'PT3M'
  $daily   = New-ScheduledTaskTrigger -Daily -At '4:00'
  $settings = New-ScheduledTaskSettingsSet -ExecutionTimeLimit (New-TimeSpan -Minutes 30) -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries -MultipleInstances IgnoreNew
  $principal = New-ScheduledTaskPrincipal -UserId 'SYSTEM' -LogonType ServiceAccount -RunLevel Highest
  Register-ScheduledTask -TaskName $UpdateTaskName -Action $action -Trigger @($boot, $daily) -Settings $settings -Principal $principal -Force | Out-Null
  if (-not $Quiet) { Ok 'Automatic updates are on (when the computer turns on, and daily at 4:00 AM)' }
} catch {
  if (-not $Quiet) { Warn "Could not turn on automatic updates: $($_.Exception.Message)" }
}
