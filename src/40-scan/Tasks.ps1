function Invoke-ScanTasks {
    foreach ($task in (Get-ScheduledTask -ErrorAction SilentlyContinue)) {
        foreach ($taskAction in $task.Actions) {
            if (-not ($taskAction.PSObject.Properties.Name -contains 'Execute')) { continue }
            if ([string]::IsNullOrWhiteSpace($taskAction.Execute)) { continue }
            $exec = Expand-SafePath -Path $taskAction.Execute.Trim('"')
            if (-not $exec) { continue }
            if ($exec -notmatch '^[A-Za-z]:\\') { continue }
            if (Test-ExeMissing -ExePath $exec) {
                Add-Finding -Category 'Tasks' -Name ($task.TaskPath + $task.TaskName) -Target $exec `
                    -Detail ("状态: {0}" -f $task.State) `
                    -RemoveKind 'Task' -RemoveData @{ TaskPath = $task.TaskPath; TaskName = $task.TaskName }
            }
        }
    }
}

