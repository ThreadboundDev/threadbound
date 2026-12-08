#requires -Version 5.1
[CmdletBinding()]
param(
    [string] $LiveProject,
    [string] $TestDirectory,
    [switch] $StartLiveRun
)

$ErrorActionPreference = 'Stop'
$testScript = $PSCommandPath
$launcher = Join-Path $PSScriptRoot 'Start-Workspace.ps1'
Import-Module (Join-Path $PSScriptRoot 'WorkspaceState.psm1')

function Assert-Workspace([bool] $Condition, [string] $Description) {
    if (-not $Condition) { throw "Failed: $Description" }
    Write-Output "Passed: $Description"
}

if ($StartLiveRun) {
    if (-not $LiveProject -or -not $TestDirectory) { throw 'The live run requires a project and a separate test state directory.' }
    if (Test-Path -LiteralPath $TestDirectory) { throw 'The live run must start with a new state directory.' }
    $null = . $launcher -ProjectRoot $LiveProject -StateDirectory $TestDirectory -Check
    $Ui.Candidates.SelectedIndex = 1
    if (-not $Ui.ReviewNote.IsEnabled) { throw 'The live project needs a seeded D2-01 review capture for this test.' }
    $Ui.ReviewNote.Text = 'Unsaved review draft before closing the workspace.'
    Start-GodotRun 'check'
    $liveRun = Get-WorkspaceRuns $TestDirectory | Select-Object -First 1
    if ($liveRun.status -notin @('queued', 'running')) { throw "Expected an active run before closing: $($liveRun.status)." }
    $Check = $false
    $Window.Close()
    return
}

if (-not $TestDirectory) {
    $TestDirectory = Join-Path ([IO.Path]::GetTempPath()) ('tbws-' + [guid]::NewGuid().ToString('N').Substring(0, 10))
}
$TestDirectory = [IO.Path]::GetFullPath($TestDirectory)
if (Test-Path -LiteralPath $TestDirectory) { throw 'Choose a new test directory. The test uses its own fixtures and review data.' }
$null = [IO.Directory]::CreateDirectory($TestDirectory)
Write-Output "Test data: $TestDirectory"

$snapshotPath = Join-Path $TestDirectory 'session-fixture.json'
$first = Write-WorkspaceSnapshot $snapshotPath ([pscustomobject]@{ version = 1; note = 'first' })
$null = Write-WorkspaceSnapshot $snapshotPath ([pscustomobject]@{ version = 1; note = 'second' }) $first
$staleBlocked = $false
try { $null = Write-WorkspaceSnapshot $snapshotPath ([pscustomobject]@{ version = 1; note = 'stale' }) $first }
catch { $staleBlocked = $_.Exception.Message -match 'session changed on disk' }
Assert-Workspace $staleBlocked 'Optimistic writes reject stale session data'
[IO.File]::WriteAllText($snapshotPath, '{broken JSON')
$recovered = Read-WorkspaceSnapshot $snapshotPath @('note')
Assert-Workspace ($recovered.Recovered -and $recovered.Data.note -eq 'first') 'A corrupt session loads the last readable copy'
$null = Write-WorkspaceSnapshot $snapshotPath ([pscustomobject]@{ version = 1; note = 'restored' }) $recovered
$backup = Read-WorkspaceSnapshot "$snapshotPath.previous" @('note')
Assert-Workspace ($backup.Data.note -eq 'first' -and @(Get-ChildItem -LiteralPath $TestDirectory -Filter '*.damaged-*').Count -eq 1) 'Saving recovered state preserves the readable backup and the damaged original'
[IO.File]::WriteAllText($snapshotPath, '{"version":2,"note":"future"}')
$futureBlocked = $false
try { $null = Read-WorkspaceSnapshot $snapshotPath @('note') }
catch { $futureBlocked = $_.Exception -is [NotSupportedException] }
Assert-Workspace $futureBlocked 'A newer state version refuses an implicit downgrade'

$testContext = [pscustomobject]@{ card = 'card-a'; stage = 'concept'; path = 'Art/example.png'; hash = 'one' }
Write-WorkspaceDraft $TestDirectory $testContext 'draft for first revision'
$testContext.hash = 'two'
Assert-Workspace ($null -eq (Read-WorkspaceDraft $TestDirectory $testContext)) 'A new image revision does not inherit an older draft'
$testContext.hash = 'one'
Write-WorkspaceDraft $TestDirectory $testContext ''
Assert-Workspace ('' -ceq (Read-WorkspaceDraft $TestDirectory $testContext).note) 'Clearing a saved note remains an editable draft'
Write-WorkspaceDraft $TestDirectory $testContext $null
Assert-Workspace ($null -eq (Read-WorkspaceDraft $TestDirectory $testContext).note) 'Publishing feedback can retire the matching draft'

$ledger = Join-Path $TestDirectory 'run-fixtures'
$run = New-WorkspaceRun $ledger 'demo-baseline' 'check' ''
$duplicateBlocked = $false
try { $null = New-WorkspaceRun $ledger 'demo-baseline' 'check' '' }
catch { $duplicateBlocked = $_.Exception.Message -match 'already active' }
Assert-Workspace $duplicateBlocked 'A queued run blocks a second launcher'
$run = Start-WorkspaceRunRecord $ledger $run.id
Assert-Workspace ((Get-WorkspaceRuns $ledger).status -eq 'running') 'A new reader recognizes a live worker'
$run.workerStamp = 'old-process'
$run.enginePid = $PID
$self = [Diagnostics.Process]::GetCurrentProcess()
try { $run.engineStamp = Get-WorkspaceProcessStamp $self } finally { $self.Dispose() }
Save-WorkspaceRunRecord $ledger $run
Assert-Workspace ((Get-WorkspaceRuns $ledger).status -eq 'orphaned') 'A live game with a missing worker remains active'
$run.engineStamp = 'old-process'
Save-WorkspaceRunRecord $ledger $run
Assert-Workspace ((Get-WorkspaceRuns $ledger).status -eq 'interrupted') 'A stale PID cannot make an interrupted run look alive'
$queued = New-WorkspaceRun $ledger 'demo-baseline' 'check' ''
$queued.createdAt = [DateTimeOffset]::UtcNow.AddMinutes(-2).ToString('o')
Save-WorkspaceRunRecord $ledger $queued
Assert-Workspace ((Get-WorkspaceRuns $ledger | Where-Object id -EQ $queued.id).status -eq 'interrupted') 'An abandoned queued run becomes retryable'
$failed = New-WorkspaceRun $ledger 'demo-baseline' 'check' ''
Set-WorkspaceLaunchFailure $ledger $failed.id 'Expected test launch failure.'
Assert-Workspace ((Get-WorkspaceRuns $ledger | Where-Object id -EQ $failed.id).status -eq 'failed') 'Launch errors are recorded for the next session'

if ($LiveProject) {
    $liveState = Join-Path $TestDirectory 'live-state'
    $boot = [Diagnostics.ProcessStartInfo]::new()
    $boot.FileName = Join-Path $env:SystemRoot 'System32/WindowsPowerShell/v1.0/powershell.exe'
    $boot.Arguments = '-NoProfile -STA -ExecutionPolicy RemoteSigned -File "{0}" -LiveProject "{1}" -TestDirectory "{2}" -StartLiveRun' -f $testScript, $LiveProject, $liveState
    $boot.UseShellExecute = $false
    $boot.CreateNoWindow = $true
    $frontend = [Diagnostics.Process]::Start($boot)
    try {
        if (-not $frontend.WaitForExit(30000)) {
            $frontend.Kill()
            throw 'Timed out while the first workspace instance was starting.'
        }
        Assert-Workspace ($frontend.ExitCode -eq 0) 'The original workspace closed while the Godot job was pending'
    } finally { $frontend.Dispose() }

    $null = . $launcher -ProjectRoot $LiveProject -StateDirectory $liveState -Check
    Assert-Workspace ($Ui.Candidates.SelectedIndex -eq 1 -and $Ui.ReviewNote.Text -eq 'Unsaved review draft before closing the workspace.' -and
        $Ui.DraftStatus.Text -eq 'Draft restored' -and @($State.reviews).Count -eq 0) 'A reopened workspace restores the draft as unpublished feedback'
    $waitUntil = [DateTime]::UtcNow.AddSeconds(105)
    do {
        Update-Runs
        $reopenedRun = $Ui.RunHistory.SelectedItem
        if ($reopenedRun.label -notmatch '\| (queued|running)$') { break }
        Start-Sleep -Milliseconds 500
    } while ([DateTime]::UtcNow -lt $waitUntil)
    Assert-Workspace ($reopenedRun.label -match '\| passed$' -and [IO.File]::Exists($reopenedRun.log)) 'The reopened workspace shows the real Godot pass and its log'
    Assert-Workspace ($Ui.OpenRunLog.IsEnabled -and (Get-Handoff 'Codex') -match 'Demo ending check passed') 'The result can be opened and is included in the same card handoff'
    $profiles = @(Get-ChildItem -Path "$liveState/checks/*/Roaming/Godot/app_userdata/*" -ErrorAction SilentlyContinue)
    Assert-Workspace ($profiles.Count -gt 0) 'Godot ran with workspace-only user data'
    Write-Output "Godot log: $($reopenedRun.log)"
}
