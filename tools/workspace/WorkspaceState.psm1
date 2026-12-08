#requires -Version 5.1

function Get-WorkspaceHash([byte[]] $Bytes) {
    $sha = [Security.Cryptography.SHA256]::Create()
    try { [BitConverter]::ToString($sha.ComputeHash($Bytes)).Replace('-', '').ToLowerInvariant() }
    finally { $sha.Dispose() }
}

function Open-WorkspaceLock([string] $Path) {
    $null = [IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($Path))
    for ($attempt = 0; $attempt -lt 8; $attempt++) {
        try { return [IO.File]::Open($Path, 'OpenOrCreate', 'ReadWrite', 'None') }
        catch {
            $reason = $_.Exception.GetBaseException()
            if ($reason -isnot [IO.IOException] -or ($reason.HResult -band 0xffff) -notin @(32, 33) -or $attempt -eq 7) { throw }
            Start-Sleep -Milliseconds 35
        }
    }
}

function Write-WorkspaceText([string] $Path, [string] $Text, [switch] $PreserveBackup) {
    $null = [IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($Path))
    $id = [guid]::NewGuid().ToString('N')
    $temporary = Join-Path ([IO.Path]::GetDirectoryName($Path)) ".$id.tmp"
    try {
        [IO.File]::WriteAllText($temporary, $Text, [Text.UTF8Encoding]::new($false))
        if ([IO.File]::Exists($Path)) {
            $backup = if ($PreserveBackup) { "$Path.damaged-$id" } else { "$Path.previous" }
            [IO.File]::Replace($temporary, $Path, $backup)
        } else {
            [IO.File]::Move($temporary, $Path)
        }
    } finally {
        if ([IO.File]::Exists($temporary)) { [IO.File]::Delete($temporary) }
    }
}

function Read-WorkspaceBytes([string] $Path) {
    $stream = [IO.File]::Open($Path, 'Open', 'Read', [IO.FileShare]::ReadWrite -bor [IO.FileShare]::Delete)
    $payload = [IO.MemoryStream]::new()
    try {
        $stream.CopyTo($payload)
        return ,$payload.ToArray()
    } finally { $stream.Dispose(); $payload.Dispose() }
}

function Read-WorkspaceSnapshot([string] $Path, [string[]] $Required) {
    $primaryHash = $null
    $primaryError = $null
    foreach ($candidate in @($Path, "$Path.previous")) {
        if (-not [IO.File]::Exists($candidate)) { continue }
        try {
            $bytes = Read-WorkspaceBytes $candidate
            if ($candidate -eq $Path) { $primaryHash = Get-WorkspaceHash $bytes }
            $data = [Text.Encoding]::UTF8.GetString($bytes).TrimStart([char]0xfeff) | ConvertFrom-Json -ErrorAction Stop
            if ($data -isnot [pscustomobject] -or $null -eq $data.PSObject.Properties['version']) {
                throw 'Expected a versioned JSON object.'
            }
            if ($data.version -ne 1) { throw [NotSupportedException]::new("Unsupported workspace file version in $candidate.") }
            foreach ($name in $Required) {
                if ($null -eq $data.PSObject.Properties[$name]) { throw "Missing '$name'." }
            }
            return [pscustomobject]@{ Data = $data; Hash = $primaryHash; Recovered = ($candidate -ne $Path) }
        } catch {
            if ($_.Exception -is [NotSupportedException]) { throw }
            if ($candidate -ne $Path) {
                throw "Could not read the workspace file or its saved copy: $Path. $($_.Exception.Message)"
            }
            $primaryError = $_.Exception.Message
        }
    }
    if ($primaryError) { throw "Could not read the workspace file: $Path. $primaryError" }
    return [pscustomobject]@{ Data = $null; Hash = $null; Recovered = $false }
}

function Write-WorkspaceSnapshot([string] $Path, $Data, $Expected = $null) {
    $lock = Open-WorkspaceLock "$Path.lock"
    try {
        if ($null -ne $Expected) {
            $diskHash = if ([IO.File]::Exists($Path)) { Get-WorkspaceHash (Read-WorkspaceBytes $Path) }
            if ($diskHash -ne $Expected.Hash) {
                throw 'The session changed on disk. Use Refresh from disk to load the latest version.'
            }
        }
        Write-WorkspaceText $Path ($Data | ConvertTo-Json -Depth 12) -PreserveBackup:([bool]$Expected.Recovered)
        return [pscustomobject]@{
            Data = $Data
            Hash = Get-WorkspaceHash (Read-WorkspaceBytes $Path)
            Recovered = $false
        }
    } finally { $lock.Dispose() }
}

function Get-WorkspaceDraftPath([string] $Directory, $Context) {
    $path = $Context.path.Replace('\', '/').ToLowerInvariant()
    $key = Get-WorkspaceHash ([Text.Encoding]::UTF8.GetBytes("$($Context.card)|$($Context.stage)|$path|$($Context.hash)"))
    Join-Path $Directory ('drafts/{0}.json' -f $key.Substring(0, 32))
}

function Read-WorkspaceDraft([string] $Directory, $Context) {
    $path = Get-WorkspaceDraftPath $Directory $Context
    (Read-WorkspaceSnapshot $path @('note')).Data
}

function Write-WorkspaceDraft([string] $Directory, $Context, $Note) {
    $path = Get-WorkspaceDraftPath $Directory $Context
    $snapshot = Read-WorkspaceSnapshot $path @('note')
    if (($null -eq $Note -and $null -eq $snapshot.Data.note) -or
        ($null -ne $Note -and $null -ne $snapshot.Data.note -and $Note -ceq $snapshot.Data.note)) { return }
    $data = [pscustomobject]@{
        version = 1; card = $Context.card; stage = $Context.stage; path = $Context.path
        hash = $Context.hash; note = $Note
    }
    $null = Write-WorkspaceSnapshot $path $data $snapshot
}

function Get-WorkspaceRunPath([string] $Directory, [string] $Id) {
    if ($Id -notmatch '^[0-9]{8}-[0-9]{6}-[0-9a-f]{12}$') { throw 'Invalid workspace run identifier.' }
    Join-Path $Directory "runs/$Id.json"
}

function Get-WorkspaceRunLog([string] $Directory, $Run) {
    $null = Get-WorkspaceRunPath $Directory $Run.id
    if ($Run.kind -notin @('check', 'demo', 'fresh')) { throw 'Unknown Godot run type.' }
    Join-Path $Directory "runs/$($Run.kind)-$($Run.id).log"
}

function Get-WorkspaceProcessStamp([Diagnostics.Process] $Process) {
    $Process.StartTime.ToUniversalTime().Ticks.ToString([Globalization.CultureInfo]::InvariantCulture)
}

function Test-WorkspaceProcess([int] $ProcessId, [string] $Stamp) {
    if ($ProcessId -le 0 -or -not $Stamp) { return $false }
    try { $process = [Diagnostics.Process]::GetProcessById($ProcessId) }
    catch { return $false }
    try { return -not $process.HasExited -and (Get-WorkspaceProcessStamp $process) -eq $Stamp }
    catch { return $false }
    finally { $process.Dispose() }
}

function Read-WorkspaceRun([string] $Directory, [string] $Id) {
    $snapshot = Read-WorkspaceSnapshot (Get-WorkspaceRunPath $Directory $Id) @(
        'id', 'kind', 'status', 'card', 'createdAt', 'result', 'profileId', 'workerPid', 'workerStamp', 'enginePid', 'engineStamp'
    )
    if ($snapshot.Data -and $snapshot.Data.id -ne $Id) { throw "Run receipt does not match $Id." }
    $snapshot
}

function Get-WorkspaceRunStatus($Run) {
    if ($Run.status -eq 'queued') {
        $age = [DateTimeOffset]::UtcNow - [DateTimeOffset]$Run.createdAt
        if ($age.TotalSeconds -gt 45) {
            $Run.status = 'interrupted'
            $Run.result = 'The Godot worker did not start. You can retry this run.'
        }
    } elseif ($Run.status -eq 'running' -and -not (Test-WorkspaceProcess $Run.workerPid $Run.workerStamp)) {
        if (Test-WorkspaceProcess $Run.enginePid $Run.engineStamp) {
            $Run.status = 'orphaned'
            $Run.result = 'Godot is still running after the workspace worker stopped.'
        } else {
            $Run.status = 'interrupted'
            $Run.result = 'The Godot worker stopped before recording a result. The log is available if Godot wrote one.'
        }
    }
    return $Run
}

function Get-WorkspaceRuns([string] $Directory) {
    $runsPath = Join-Path $Directory 'runs'
    if (-not [IO.Directory]::Exists($runsPath)) { return }
    $files = Get-ChildItem -LiteralPath $runsPath -Filter '*.json' -File | Sort-Object Name -Descending
    foreach ($file in $files) {
        if ($file.BaseName -notmatch '^[0-9]{8}-[0-9]{6}-[0-9a-f]{12}$') { continue }
        try {
            $receipt = Read-WorkspaceRun $Directory $file.BaseName
            if ($receipt.Data) { Get-WorkspaceRunStatus $receipt.Data }
        } catch {
            Write-Warning "Skipped unreadable run receipt $($file.Name). $($_.Exception.Message)"
        }
    }
}

function New-WorkspaceRun([string] $Directory, [string] $Card, [ValidateSet('check', 'demo', 'fresh')] [string] $Kind, [string] $ProfileId) {
    if ($Kind -ne 'check' -and $ProfileId -notmatch '^[0-9a-f]{32}$') { throw 'Invalid workspace playtest profile.' }
    $lock = Open-WorkspaceLock (Join-Path $Directory 'runs/ledger.lock')
    try {
        $active = Get-WorkspaceRuns $Directory | Where-Object status -In @('queued', 'running', 'orphaned') | Select-Object -First 1
        if ($active) { throw 'A workspace Godot run is already active.' }
        $run = [pscustomobject]@{
            version = 1
            id = [DateTime]::UtcNow.ToString('yyyyMMdd-HHmmss') + '-' + [guid]::NewGuid().ToString('N').Substring(0, 12)
            card = $Card; kind = $Kind; profileId = $ProfileId
            status = 'queued'; result = 'Starting Godot...'; createdAt = [DateTimeOffset]::UtcNow.ToString('o')
            workerPid = 0; workerStamp = ''; enginePid = 0; engineStamp = ''
            exitCode = $null; finishedAt = $null
        }
        $null = Write-WorkspaceSnapshot (Get-WorkspaceRunPath $Directory $run.id) $run
        return $run
    } finally { $lock.Dispose() }
}

function Start-WorkspaceRunRecord([string] $Directory, [string] $Id) {
    $lock = Open-WorkspaceLock (Join-Path $Directory 'runs/ledger.lock')
    try {
        $receipt = Read-WorkspaceRun $Directory $Id
        if (-not $receipt.Data -or (Get-WorkspaceRunStatus $receipt.Data).status -ne 'queued') {
            throw 'The workspace run is no longer queued.'
        }
        $run = $receipt.Data
        $worker = [Diagnostics.Process]::GetCurrentProcess()
        try { $run.workerStamp = Get-WorkspaceProcessStamp $worker } finally { $worker.Dispose() }
        $run.workerPid = $PID
        $run.status = 'running'
        $run.result = if ($run.kind -eq 'check') { 'Godot ending check is running.' } else { 'Godot playtest is running.' }
        $null = Write-WorkspaceSnapshot (Get-WorkspaceRunPath $Directory $Id) $run $receipt
        return $run
    } finally { $lock.Dispose() }
}

function Save-WorkspaceRunRecord([string] $Directory, $Run) {
    $receipt = Read-WorkspaceRun $Directory $Run.id
    $null = Write-WorkspaceSnapshot (Get-WorkspaceRunPath $Directory $Run.id) $Run $receipt
}

function Set-WorkspaceLaunchFailure([string] $Directory, [string] $Id, [string] $Message) {
    $lock = Open-WorkspaceLock (Join-Path $Directory 'runs/ledger.lock')
    try {
        $receipt = Read-WorkspaceRun $Directory $Id
        if ($receipt.Data.status -eq 'queued') {
            $receipt.Data.status = 'failed'
            $receipt.Data.result = $Message
            $receipt.Data.finishedAt = [DateTimeOffset]::UtcNow.ToString('o')
            $null = Write-WorkspaceSnapshot (Get-WorkspaceRunPath $Directory $Id) $receipt.Data $receipt
        }
    } finally { $lock.Dispose() }
}

Export-ModuleMember -Function @(
    'Get-WorkspaceHash', 'Read-WorkspaceSnapshot', 'Write-WorkspaceSnapshot', 'Write-WorkspaceText',
    'Read-WorkspaceDraft', 'Write-WorkspaceDraft', 'Get-WorkspaceRunLog', 'Get-WorkspaceRuns',
    'Get-WorkspaceProcessStamp', 'New-WorkspaceRun', 'Start-WorkspaceRunRecord', 'Save-WorkspaceRunRecord',
    'Set-WorkspaceLaunchFailure'
)
