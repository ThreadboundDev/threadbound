#requires -Version 5.1
[CmdletBinding()]
param(
    [string] $ProjectRoot,
    [string] $StateDirectory,
    [switch] $Check,
    [string] $WorkerRunId,
    [ValidateSet('check', 'demo', 'fresh')] [string] $QueueRun,
    [switch] $Legacy,
    [switch] $BuildDesktop
)

$ErrorActionPreference = 'Stop'
$workspaceScript = $PSCommandPath
Import-Module (Join-Path $PSScriptRoot 'WorkspaceState.psm1')

if (-not $ProjectRoot) {
    $directory = Get-Item -LiteralPath $PSScriptRoot
    while ($directory -and -not (Test-Path -LiteralPath (Join-Path $directory.FullName 'project.godot') -PathType Leaf)) {
        $directory = $directory.Parent
    }
    if (-not $directory) { throw 'Pass -ProjectRoot with the path to your Threadbound checkout.' }
    $ProjectRoot = $directory.FullName
}
$ProjectRoot = (Get-Item -LiteralPath $ProjectRoot).FullName
if (-not (Test-Path -LiteralPath (Join-Path $ProjectRoot 'project.godot') -PathType Leaf)) {
    throw "No project.godot in $ProjectRoot."
}
if (-not $StateDirectory) { $StateDirectory = Join-Path $ProjectRoot 'LocalOnly/ThreadboundWorkspace' }
$StateDirectory = [IO.Path]::GetFullPath($StateDirectory)
$statePath = Join-Path $StateDirectory 'session.json'
$positionPath = Join-Path $StateDirectory 'position.json'
$config = [IO.File]::ReadAllText((Join-Path $PSScriptRoot 'workflows.json')) | ConvertFrom-Json
if ($config.version -ne 1) { throw 'Unsupported workflow configuration version.' }

$rootPrefix = $ProjectRoot.TrimEnd('\') + '\'
$imageExtensions = @('.png', '.jpg', '.jpeg', '.gif', '.bmp')
$textExtensions = @('.md', '.txt', '.json', '.gd', '.tscn', '.tres', '.ps1', '.log', '.cfg', '.godot', '.csv', '.yml', '.yaml')

function Get-ProjectPath([string] $RelativePath) {
    if ([string]::IsNullOrWhiteSpace($RelativePath) -or [IO.Path]::IsPathRooted($RelativePath) -or $RelativePath.Contains(':')) {
        throw 'Choose a file inside the Threadbound project.'
    }
    $fullPath = [IO.Path]::GetFullPath((Join-Path $ProjectRoot $RelativePath))
    if (-not $fullPath.StartsWith($rootPrefix, [StringComparison]::OrdinalIgnoreCase)) {
        throw 'Choose a file inside the Threadbound project.'
    }
    return $fullPath
}

function Get-RelativeProjectPath([string] $FullPath) {
    $full = [IO.Path]::GetFullPath($FullPath)
    if (-not $full.StartsWith($rootPrefix, [StringComparison]::OrdinalIgnoreCase)) {
        throw 'Choose a file inside the Threadbound project.'
    }
    return $full.Substring($rootPrefix.Length).Replace('\', '/')
}

function Read-Session {
    $script:SessionSnapshot = Read-WorkspaceSnapshot $statePath @(
        'currentCard', 'currentStage', 'currentCandidate', 'cards', 'attachments', 'reviews', 'links', 'playtestProfile', 'lastRun'
    )
    $script:State = if ($SessionSnapshot.Data) { $SessionSnapshot.Data } else {
        [pscustomobject]@{
            version = 1; currentCard = 'demo-baseline'; currentStage = ''; currentCandidate = ''
            cards = @(); attachments = @(); reviews = @(); links = @()
            playtestProfile = ''; lastRun = $null
        }
    }
    $script:PositionSnapshot = Read-WorkspaceSnapshot $positionPath @('card', 'stage', 'candidate')
    if ($PositionSnapshot.Data) {
        $State.currentCard = $PositionSnapshot.Data.card
        $State.currentStage = $PositionSnapshot.Data.stage
        $State.currentCandidate = $PositionSnapshot.Data.candidate
    }
}

function Save-Session {
    $script:SessionSnapshot = Write-WorkspaceSnapshot $statePath $State $SessionSnapshot
}

function Get-StageList($Card) {
    $config.types.PSObject.Properties[$Card.workflow].Value
}

function Get-CardCandidates($Card, [string] $StageId) {
    @($Card.candidates) + @($State.attachments | Where-Object card -EQ $Card.id) |
        Where-Object { $_ -and $_.stage -eq $StageId }
}

function Get-Review($Card, $Stage, [string] $Path) {
    $State.reviews | Where-Object { $_.card -eq $Card.id -and $_.stage -eq $Stage.id -and $_.path -eq $Path } |
        Select-Object -First 1
}

function Get-ApprovalChain($Card, [object[]] $Stages) {
    $basis = 'start'
    foreach ($stage in $Stages) {
        $approval = $null
        if ($basis) {
            $approved = @($State.reviews | Where-Object {
                $_.card -eq $Card.id -and $_.stage -eq $stage.id -and $_.decision -eq 'approved' -and $_.basis -eq $basis
            } | Sort-Object at -Descending)
            foreach ($entry in $approved) {
                $path = Get-ProjectPath $entry.path
                if ([IO.File]::Exists($path) -and (Get-FileHash -LiteralPath $path -Algorithm SHA256).Hash -eq $entry.hash) {
                    $approval = $entry.id
                    break
                }
            }
        }
        [pscustomobject]@{ id = $stage.id; basis = $basis; approval = $approval }
        $basis = $approval
    }
}

function Read-Bitmap([byte[]] $Bytes) {
    $stream = [IO.MemoryStream]::new($Bytes, $false)
    try {
        $bitmap = [Windows.Media.Imaging.BitmapImage]::new()
        $bitmap.BeginInit()
        $bitmap.CacheOption = 'OnLoad'
        $bitmap.DecodePixelWidth = 1600
        $bitmap.StreamSource = $stream
        $bitmap.EndInit()
        $bitmap.Freeze()
        return $bitmap
    } finally {
        $stream.Dispose()
    }
}

function Read-SmallText([string] $Path) {
    $reader = [IO.StreamReader]::new($Path)
    try {
        $buffer = New-Object char[] 50001
        $count = $reader.ReadBlock($buffer, 0, $buffer.Length)
        if ($count -eq $buffer.Length) {
            return [string]::new($buffer, 0, 50000) + "`r`n[Preview shortened. Open to read the full file.]"
        }
        return [string]::new($buffer, 0, $count)
    } finally {
        $reader.Dispose()
    }
}

function Find-Godot {
    $versionPattern = "*$($config.godot.preferredVersion)*"
    $installations = @($env:ProgramFiles, ${env:ProgramFiles(x86)} | Where-Object { $_ } |
        ForEach-Object { Join-Path $_ 'Godot' } | Where-Object { Test-Path -LiteralPath $_ -PathType Container })
    foreach ($folder in $installations) {
        $engine = Get-ChildItem -LiteralPath $folder -Filter '*.exe' -Recurse -File | Where-Object {
            $_.Name -like $versionPattern -and $_.Name -notlike '*_console.exe'
        } | Select-Object -First 1
        if ($engine) { return $engine.FullName }
    }
    $command = Get-Command godot -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($command) { return $command.Source }
    throw "Godot $($config.godot.preferredVersion) was not found. Install it under Program Files\Godot or put Godot on PATH."
}

function ConvertTo-WindowsArguments([string[]] $Arguments) {
    ($Arguments | ForEach-Object {
        if ($_.Contains('"')) { throw 'A launch argument contains an invalid quote.' }
        '"{0}"' -f ($_ -replace '(\\+)$', '$1$1')
    }) -join ' '
}

function Find-WorkspaceCodex {
    $command = Get-Command 'codex.exe' -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($command) { return $command.Source }
    try {
        $package = Get-AppxPackage -Name 'OpenAI.Codex' -ErrorAction Stop | Select-Object -First 1
        if ($package) {
            $candidate = Join-Path $package.InstallLocation 'app/resources/codex.exe'
            if ([IO.File]::Exists($candidate)) { return $candidate }
        }
    } catch { Write-Verbose $_.Exception.Message }
}

function Get-GodotStartInfo([string[]] $Arguments, [switch] $Headless) {
    $start = [Diagnostics.ProcessStartInfo]::new()
    $start.FileName = Find-Godot
    $start.WorkingDirectory = $ProjectRoot
    $start.Arguments = ConvertTo-WindowsArguments $Arguments
    $start.UseShellExecute = $false
    $start.CreateNoWindow = $Headless.IsPresent
    return $start
}

function Invoke-GodotWorker([string] $Id) {
    $run = Start-WorkspaceRunRecord $StateDirectory $Id
    $engine = $null
    try {
        $headless = $run.kind -eq 'check'
        $log = Get-WorkspaceRunLog $StateDirectory $run
        $arguments = @('--path', $ProjectRoot, '--log-file', $log)
        if ($headless) {
            $scene = $config.godot.endingCheck
            if (-not [IO.File]::Exists((Get-ProjectPath $scene))) { throw "Missing Godot verification scene: $scene" }
            $arguments += @('--headless', "res://$scene")
            $profile = Join-Path $StateDirectory "checks/$Id"
        } else {
            if ($run.profileId -notmatch '^[0-9a-f]{32}$') { throw 'Invalid workspace playtest profile.' }
            $profile = Join-Path $StateDirectory "playtests/$($run.profileId)"
        }
        $start = Get-GodotStartInfo $arguments -Headless:$headless
        $start.EnvironmentVariables['APPDATA'] = [IO.Directory]::CreateDirectory((Join-Path $profile 'Roaming')).FullName
        $start.EnvironmentVariables['LOCALAPPDATA'] = [IO.Directory]::CreateDirectory((Join-Path $profile 'Local')).FullName
        $engine = [Diagnostics.Process]::Start($start)
        $run.enginePid = $engine.Id
        $run.engineStamp = Get-WorkspaceProcessStamp $engine
        Save-WorkspaceRunRecord $StateDirectory $run
        if ($headless -and -not $engine.WaitForExit(90000)) {
            if (-not $engine.HasExited) { $engine.Kill() }
            $engine.WaitForExit()
            $run.status = 'timedOut'
            $run.result = 'Ending check timed out after 90 seconds. Open the log for details.'
        } else {
            $engine.WaitForExit()
            $run.exitCode = $engine.ExitCode
            if ($run.exitCode -ne 0) {
                $run.status = 'failed'
                $run.result = "Godot exited with code $($run.exitCode). Open the log for details."
            } elseif (-not $headless) {
                $run.status = 'completed'
                $run.result = 'Playtest closed. The workspace test profile is saved.'
            } elseif ([IO.File]::Exists($log) -and (Select-String -LiteralPath $log -SimpleMatch 'Demo ending verification passed.' -Quiet)) {
                $run.status = 'passed'
                $run.result = 'Demo ending check passed. The full D2-01 playthrough is still awaiting review.'
            } else {
                $run.status = 'failed'
                $run.result = 'Ending check closed without its pass marker. Open the log for details.'
            }
        }
    } catch {
        if ($engine -and -not $engine.HasExited) { $engine.Kill() }
        $run.status = 'failed'
        $run.result = "Godot run failed: $($_.Exception.Message)"
    } finally {
        if ($engine) { $engine.Dispose() }
        $run.finishedAt = [DateTimeOffset]::UtcNow.ToString('o')
        Save-WorkspaceRunRecord $StateDirectory $run
    }
}

function Open-GodotEditor([string] $Scene) {
    $arguments = @('--editor', '--path', $ProjectRoot)
    if ($Scene) { $arguments += "res://$Scene" }
    $null = [Diagnostics.Process]::Start((Get-GodotStartInfo $arguments))
}

function Open-ProjectFile([string] $RelativePath) {
    $path = Get-ProjectPath $RelativePath
    if (-not (Test-Path -LiteralPath $path)) { throw "File is missing: $RelativePath" }
    $extension = [IO.Path]::GetExtension($path)
    if (Test-Path -LiteralPath $path -PathType Container) {
        Invoke-Item -LiteralPath $path
    } elseif ($extension -eq '.tscn') {
        Open-GodotEditor (Get-RelativeProjectPath $path)
    } elseif ($extension -eq '.godot') {
        Open-GodotEditor
    } elseif ($extension -in $textExtensions) {
        Start-Process -FilePath 'notepad.exe' -ArgumentList ('"{0}"' -f $path)
    } elseif ($extension -in $imageExtensions -or $extension -in @('.blend', '.kra', '.webp', '.mp4', '.wav', '.ogg', '.pdf')) {
        Invoke-Item -LiteralPath $path
    } else {
        throw 'Open the containing folder to use this file type.'
    }
}

function Open-NativeChat([string] $Provider) {
    $app = Get-StartApps | Where-Object {
        if ($Provider -eq 'Codex') { $_.AppID -like 'OpenAI.Codex_*!App' }
        else { $_.AppID -eq 'com.freebuff.desktop' -or $_.Name -eq 'Freebuff' }
    } | Select-Object -First 1
    if (-not $app) { throw "$Provider was not found in the Windows Start menu." }
    Start-Process -FilePath 'explorer.exe' -ArgumentList "shell:AppsFolder\$($app.AppID)"
}

function Set-Status([string] $Text) { $Ui.Status.Text = $Text }

function Invoke-Ui([scriptblock] $Action) {
    try { & $Action }
    catch {
        Set-Status $_.Exception.Message
        Write-Verbose $_.ScriptStackTrace
    }
}

function Set-Selection {
    $card = $Ui.Cards.SelectedItem
    $stage = $Ui.Stages.SelectedItem
    $candidate = $Ui.Candidates.SelectedItem
    if ($card) { $State.currentCard = $card.id }
    $State.currentStage = if ($stage) { $stage.id } else { '' }
    $State.currentCandidate = if ($candidate) { $candidate.path } else { '' }
}

function Save-Position {
    Set-Selection
    $current = [pscustomobject]@{
        version = 1; card = $State.currentCard; stage = $State.currentStage; candidate = $State.currentCandidate
    }
    $before = $PositionSnapshot.Data
    if (-not $PositionSnapshot.Recovered -and $before.card -eq $current.card -and
        $before.stage -eq $current.stage -and $before.candidate -eq $current.candidate) { return }
    $script:PositionSnapshot = Write-WorkspaceSnapshot $positionPath $current $PositionSnapshot
}

function Save-PendingDraft {
    $DraftTimer.Stop()
    if (-not $DraftContext) { return }
    $text = $Ui.ReviewNote.Text
    $note = if ($text -cne $DraftContext.baseNote) { $text }
    if ($text -cne $DraftContext.lastText) {
        Write-WorkspaceDraft $StateDirectory $DraftContext $note
        $DraftContext.lastText = $text
    }
    $Ui.DraftStatus.Text = if ($null -eq $note) { '' } else { 'Draft saved locally' }
}

function Read-Candidate {
    Save-PendingDraft
    $script:DraftContext = $null
    $card = $Ui.Cards.SelectedItem
    $stage = $Ui.Stages.SelectedItem
    $candidate = $Ui.Candidates.SelectedItem
    $script:PreviewHash = $null
    $Ui.PreviewImage.Source = $null
    $Ui.EmptyPreview.Visibility = 'Visible'
    $Ui.EmptyPreview.Text = 'Select or add an image'
    $Ui.PreviewCaption.Text = ''
    $Ui.ReviewNote.Text = ''
    $Ui.DraftStatus.Text = ''
    $Ui.ReviewNote.IsEnabled = $false
    $Ui.Approve.IsEnabled = $false
    $Ui.RequestChanges.IsEnabled = $false
    $Ui.SaveNote.IsEnabled = $false
    $Ui.OpenImage.IsEnabled = $false
    $Ui.NextStep.IsEnabled = $false
    if (-not $card -or -not $stage) { return }
    $gate = Get-ApprovalChain $card @(Get-StageList $card) | Where-Object id -EQ $stage.id
    $Ui.NextStep.IsEnabled = [bool]$gate.approval -and $Ui.Stages.SelectedIndex -lt ($Ui.Stages.Items.Count - 1)
    $Ui.StageRule.Text = $stage.rule
    $Ui.ReviewStatus.Text = if ($gate.basis) { 'Select a candidate to leave feedback.' } else { 'Approve a candidate in the previous step to unlock approval here.' }
    if (-not $candidate) { return }
    $path = Get-ProjectPath $candidate.path
    if (-not [IO.File]::Exists($path)) {
        $Ui.EmptyPreview.Text = 'Image is missing from this checkout'
        $Ui.PreviewCaption.Text = $candidate.path
        return
    }
    $bytes = [IO.File]::ReadAllBytes($path)
    $Ui.PreviewImage.Source = Read-Bitmap $bytes
    $script:PreviewHash = Get-WorkspaceHash $bytes
    $Ui.EmptyPreview.Visibility = 'Collapsed'
    $Ui.PreviewCaption.Text = $candidate.title
    $Ui.OpenImage.IsEnabled = $true
    $Ui.ReviewNote.IsEnabled = $true
    $Ui.SaveNote.IsEnabled = $true
    $Ui.RequestChanges.IsEnabled = $true
    $Ui.Approve.IsEnabled = [bool]$gate.basis
    if ($gate.basis) { $Ui.ReviewStatus.Text = 'Awaiting feedback for this image.' }
    $review = Get-Review $card $stage $candidate.path
    if ($review -and $review.hash -eq $PreviewHash) {
        $Ui.ReviewNote.Text = $review.note
        $Ui.ReviewStatus.Text = switch ($review.decision) {
            'approved' {
                if ($review.basis -eq $gate.basis) { 'Approved for this image revision.' }
                else { 'Previous approval needs review because an earlier step changed.' }
            }
            'changes' { 'Changes requested for this image revision.' }
            'superseded' { 'Another candidate was chosen for this step.' }
            default { 'Note saved for this image revision.' }
        }
    } elseif ($review) {
        $Ui.ReviewStatus.Text = 'The image changed. Review this revision before approving.'
    }
    $context = [pscustomobject]@{
        card = $card.id; stage = $stage.id; path = $candidate.path; hash = $PreviewHash
        baseNote = $Ui.ReviewNote.Text; lastText = $Ui.ReviewNote.Text
    }
    $draft = Read-WorkspaceDraft $StateDirectory $context
    if ($null -ne $draft.note -and $draft.note -cne $context.baseNote) {
        $Ui.ReviewNote.Text = $draft.note
        $context.lastText = $draft.note
        $Ui.DraftStatus.Text = 'Draft restored'
    }
    $script:DraftContext = $context
}

function Show-Stage([string] $PreferredCandidate) {
    $card = $Ui.Cards.SelectedItem
    $stage = $Ui.Stages.SelectedItem
    if (-not $card -or -not $stage) { return }
    $script:Updating = $true
    try {
        $gate = Get-ApprovalChain $card @(Get-StageList $card) | Where-Object id -EQ $stage.id
        $candidates = @(Get-CardCandidates $card $stage.id | ForEach-Object {
            $entry = Get-Review $card $stage $_.path
            $tag = if ($entry) {
                $path = Get-ProjectPath $_.path
                if (-not [IO.File]::Exists($path)) { '  |  Missing' }
                elseif ((Get-FileHash -LiteralPath $path -Algorithm SHA256).Hash -ne $entry.hash) { '  |  Updated' }
                elseif ($entry.decision -eq 'approved' -and $entry.basis -ne $gate.basis) { '  |  Reopen' }
                elseif ($entry.decision -eq 'approved') { '  |  Approved' }
                elseif ($entry.decision -eq 'changes') { '  |  Revise' }
                elseif ($entry.decision -eq 'superseded') { '  |  Superseded' }
                else { '  |  Note' }
            }
            [pscustomobject]@{ path = $_.path; title = $_.title; label = $_.title + $tag }
        })
        $Ui.Candidates.ItemsSource = $candidates
        $Ui.Candidates.SelectedItem = $candidates | Where-Object path -EQ $PreferredCandidate | Select-Object -First 1
        if ($Ui.Candidates.SelectedIndex -lt 0 -and $candidates.Count) { $Ui.Candidates.SelectedIndex = 0 }
    } finally {
        $script:Updating = $false
    }
    Read-Candidate
}

function Show-Card([string] $PreferredStage, [string] $PreferredCandidate) {
    $card = $Ui.Cards.SelectedItem
    if (-not $card) { return }
    $Ui.CardTitle.Text = $card.title
    $Ui.CardSummary.Text = $card.summary
    $Ui.RunButtons.Visibility = if ($card.workflow -eq 'playtest') { 'Visible' } else { 'Collapsed' }
    $Ui.NextStep.Visibility = if ($card.workflow -eq 'playtest') { 'Collapsed' } else { 'Visible' }
    $script:Updating = $true
    try {
        $stages = @(Get-StageList $card)
        $Ui.Stages.ItemsSource = $stages
        $Ui.Stages.SelectedItem = $stages | Where-Object id -EQ $PreferredStage | Select-Object -First 1
        if ($Ui.Stages.SelectedIndex -lt 0) {
            $pending = Get-ApprovalChain $card $stages | Where-Object { -not $_.approval } | Select-Object -First 1
            if ($pending) { $Ui.Stages.SelectedItem = $stages | Where-Object id -EQ $pending.id }
            else { $Ui.Stages.SelectedIndex = 0 }
        }
    } finally {
        $script:Updating = $false
    }
    Show-Stage $PreferredCandidate
}

function Show-Cards {
    $script:Updating = $true
    try {
        $cards = @($config.cards) + @($State.cards)
        $Ui.Cards.ItemsSource = $cards
        $Ui.Cards.SelectedItem = $cards | Where-Object id -EQ $State.currentCard | Select-Object -First 1
        if ($Ui.Cards.SelectedIndex -lt 0) { $Ui.Cards.SelectedIndex = 0 }
    } finally {
        $script:Updating = $false
    }
    Show-Card $State.currentStage $State.currentCandidate
}

function Save-Review([string] $Decision) {
    Save-PendingDraft
    $card = $Ui.Cards.SelectedItem
    $stage = $Ui.Stages.SelectedItem
    $candidate = $Ui.Candidates.SelectedItem
    if (-not $DraftContext -or $DraftContext.card -ne $card.id -or $DraftContext.stage -ne $stage.id -or
        $DraftContext.path -ne $candidate.path) { throw 'Reload the image selection before saving feedback.' }
    $path = Get-ProjectPath $candidate.path
    if (-not $PreviewHash -or (Get-FileHash -LiteralPath $path -Algorithm SHA256).Hash -ne $PreviewHash) {
        Read-Candidate
        throw 'The image changed while open. Review the updated preview and try again.'
    }
    $stages = @(Get-StageList $card)
    $gate = Get-ApprovalChain $card $stages | Where-Object id -EQ $stage.id
    if ($Decision -eq 'approved' -and -not $gate.basis) { throw 'Approve the previous step first.' }
    $existing = Get-Review $card $stage $candidate.path
    $note = $Ui.ReviewNote.Text.Trim()
    if ($Decision -eq 'changes' -and -not $note) { throw 'Add a short note describing the change you want.' }
    if ($Decision -eq 'note' -and $existing -and $existing.hash -eq $PreviewHash) {
        $entry = $existing.PSObject.Copy()
        $entry.note = $note
    } else {
        $entry = [pscustomobject]@{
            id = [guid]::NewGuid().ToString('N')
            at = [DateTime]::UtcNow.ToString('o')
            card = $card.id
            stage = $stage.id
            path = $candidate.path
            hash = $PreviewHash
            decision = $Decision
            basis = $gate.basis
            note = $note
        }
    }
    $previousReviews = $State.reviews
    $State.reviews = @(foreach ($review in $previousReviews) {
        $sameStage = $review.card -eq $card.id -and $review.stage -eq $stage.id
        if ($sameStage -and $review.path -eq $candidate.path) { continue }
        if ($sameStage -and $card.workflow -eq 'sprite' -and $Decision -eq 'approved' -and $review.decision -eq 'approved') {
            $review = $review.PSObject.Copy()
            $review.decision = 'superseded'
        }
        $review
    }) + @($entry)
    Set-Selection
    try { Save-Session } catch { $State.reviews = $previousReviews; throw }
    $savedContext = $DraftContext
    $script:DraftContext = $null
    Write-WorkspaceDraft $StateDirectory $savedContext $null
    Show-Stage $candidate.path
    Update-Handoff
    Save-Position
    Set-Status "Saved feedback on $($candidate.title)."
}

function Add-ImageCandidates {
    $dialog = [Microsoft.Win32.OpenFileDialog]::new()
    $dialog.InitialDirectory = $ProjectRoot
    $dialog.Filter = 'Review images (*.png;*.jpg;*.jpeg;*.gif;*.bmp)|*.png;*.jpg;*.jpeg;*.gif;*.bmp'
    $dialog.Multiselect = $true
    if (-not $dialog.ShowDialog($Window)) { return }
    $card = $Ui.Cards.SelectedItem
    $stage = $Ui.Stages.SelectedItem
    $listed = @(Get-CardCandidates $card $stage.id | ForEach-Object path)
    $attachments = @(foreach ($file in $dialog.FileNames) {
        $path = Get-RelativeProjectPath $file
        if ($path -notin $listed -and [IO.Path]::GetExtension($path) -in $imageExtensions) {
            [pscustomobject]@{ card = $card.id; stage = $stage.id; path = $path; title = [IO.Path]::GetFileName($path) }
        }
    })
    if (-not $attachments.Count) { return }
    $previous = $State.attachments
    $State.attachments = @($previous) + $attachments
    Set-Selection
    $State.currentCandidate = $attachments[0].path
    try { Save-Session } catch { $State.attachments = $previous; throw }
    Show-Stage $State.currentCandidate
    Save-Position
    Set-Status 'Images added to this review step.'
}

function New-SpriteCard {
    Add-Type -AssemblyName Microsoft.VisualBasic
    $title = [Microsoft.VisualBasic.Interaction]::InputBox('Name this sprite review', 'New sprite review').Trim()
    if (-not $title) { return }
    $card = [pscustomobject]@{
        id = [guid]::NewGuid().ToString('N')
        title = $title
        summary = 'Attach the concept options you want to compare.'
        workflow = 'sprite'
        candidates = @()
    }
    $previous = $State.cards
    $State.cards = @($previous) + @($card)
    $State.currentCard = $card.id
    $State.currentStage = 'concept'
    $State.currentCandidate = ''
    try { Save-Session } catch { $State.cards = $previous; throw }
    Show-Cards
    Update-Runs -Force
    Save-Position
    Set-Status "Created $title."
}

function New-FileTreeItem($Item) {
    $node = [Windows.Controls.TreeViewItem]::new()
    $node.Header = $Item.Name
    $node.Tag = $Item.FullName
    $node.ToolTip = Get-RelativeProjectPath $Item.FullName
    if ($Item.PSIsContainer -and -not ($Item.Attributes -band [IO.FileAttributes]::ReparsePoint)) {
        $null = $node.Items.Add('Loading...')
        $node.Add_Expanded({
            param($treeNode, $event)
            if ($event.OriginalSource -ne $treeNode -or $treeNode.Items.Count -ne 1 -or $treeNode.Items[0] -isnot [string]) { return }
            try {
                $children = @(Get-ChildItem -LiteralPath $treeNode.Tag | Sort-Object @{ Expression = 'PSIsContainer'; Descending = $true }, Name)
                $treeNode.Items.Clear()
                foreach ($child in $children) { $null = $treeNode.Items.Add((New-FileTreeItem $child)) }
            } catch {
                Set-Status $_.Exception.Message
            }
        })
    }
    return $node
}

function Show-Tree {
    $Ui.FileTree.Items.Clear()
    $entries = Get-ChildItem -LiteralPath $ProjectRoot | Where-Object Name -NotIn @('.git', '.godot') |
        Sort-Object @{ Expression = 'PSIsContainer'; Descending = $true }, Name
    foreach ($item in $entries) { $null = $Ui.FileTree.Items.Add((New-FileTreeItem $item)) }
}

function Show-FilePreview([string] $RelativePath) {
    $Ui.FileImage.Source = $null
    $Ui.FileImageSurface.Visibility = 'Collapsed'
    if (-not $RelativePath) { return }
    $path = Get-ProjectPath $RelativePath
    $Ui.FileHeading.Text = [IO.Path]::GetFileName($path)
    $Ui.FileHeading.ToolTip = $RelativePath
    $Ui.FilePreview.Text = $RelativePath
    if (-not [IO.File]::Exists($path)) { return }
    $extension = [IO.Path]::GetExtension($path)
    if ($extension -in $imageExtensions) {
        $Ui.FileImage.Source = Read-Bitmap ([IO.File]::ReadAllBytes($path))
        $Ui.FileImageSurface.Visibility = 'Visible'
    } elseif ($extension -in $textExtensions) {
        $Ui.FilePreview.Text = Read-SmallText $path
        $Ui.FilePreview.ScrollToHome()
    }
}

function Show-Links {
    $Ui.Links.ItemsSource = @($config.links) + @($State.links)
}

function Pin-TreeFile {
    $node = $Ui.FileTree.SelectedItem
    if (-not $node) { throw 'Select a file or folder to pin.' }
    $path = Get-RelativeProjectPath $node.Tag
    if ($path -in (@($config.links) + @($State.links) | ForEach-Object path)) { return }
    $previous = $State.links
    $State.links = @($previous) + @([pscustomobject]@{ title = $node.Header; path = $path })
    try { Save-Session } catch { $State.links = $previous; throw }
    Show-Links
    Set-Status "Pinned $($node.Header)."
}

function Remove-PinnedFile {
    $link = $Ui.Links.SelectedItem
    if (-not $link -or $link.path -notin ($State.links | ForEach-Object path)) { return }
    $previous = $State.links
    $State.links = @($previous | Where-Object path -NE $link.path)
    try { Save-Session } catch { $State.links = $previous; throw }
    Show-Links
    Set-Status "Unpinned $($link.title)."
}

function Get-Handoff([string] $Provider) {
    $card = $Ui.Cards.SelectedItem
    if (-not $card) { return '' }
    $stages = @(Get-StageList $card)
    $chain = @(Get-ApprovalChain $card $stages)
    $lines = @("# Threadbound workspace handoff", '', "Project: $ProjectRoot", "Card: $($card.title)", $card.summary)
    if ($Ui.Stages.SelectedItem) { $lines += "Selected step: $($Ui.Stages.SelectedItem.title)" }
    if ($Ui.Candidates.SelectedItem) { $lines += "Selected file: $($Ui.Candidates.SelectedItem.path)" }
    $lines += ''
    if ($Provider -eq 'Freebuff') {
        $lines += @('Review the listed local evidence and report findings with file or log references. Keep this pass read-only. Return the strongest findings, limits and a suggested next check for Codex.', '')
    } else {
        $lines += @('Continue the selected task using AGENTS.md and the project worklist. Treat review decisions as approval for the listed image revision only.', '')
    }
    $lines += '## Steps and feedback'
    for ($index = 0; $index -lt $stages.Count; $index++) {
        $stage = $stages[$index]
        $gate = $chain[$index]
        $lines += @('', "### $($stage.title)", $stage.rule)
        foreach ($candidate in @(Get-CardCandidates $card $stage.id)) {
            $review = Get-Review $card $stage $candidate.path
            $path = Get-ProjectPath $candidate.path
            $result = 'unreviewed'
            if (-not [IO.File]::Exists($path)) { $result = 'file missing' }
            elseif ($review) {
                if ((Get-FileHash -LiteralPath $path -Algorithm SHA256).Hash -ne $review.hash) { $result = 'file changed since review' }
                elseif ($review.decision -eq 'approved' -and $review.basis -ne $gate.basis) { $result = 'approval needs review' }
                else { $result = $review.decision }
            }
            $lines += "- $($candidate.path) - $result"
            if ($review) {
                $lines += "  SHA-256 $($review.hash) | $($review.at)"
                if ($review.note) { $lines += ($review.note -split '\r?\n' | ForEach-Object { "  > $_" }) }
            }
        }
    }
    $lines += @('', '## Project links')
    foreach ($link in @($config.links) + @($State.links)) { $lines += "- $($link.title) - $($link.path)" }
    $latestRun = Get-CardRuns | Select-Object -First 1
    if ($latestRun) {
        $lines += @('', "Latest Godot run: $($latestRun.result)")
        if ($latestRun.log) { $lines += "Log: $($latestRun.log)" }
    }
    return $lines -join [Environment]::NewLine
}

function Update-Handoff { $Ui.HandoffPreview.Text = Get-Handoff $HandoffProvider }

function Copy-Handoff([string] $Provider) {
    $text = Get-Handoff $Provider
    $null = [IO.Directory]::CreateDirectory($StateDirectory)
    $destination = Join-Path $StateDirectory ('handoff-' + $Provider.ToLowerInvariant() + '.md')
    Write-WorkspaceText $destination $text
    [Windows.Clipboard]::SetText($text)
    $script:HandoffProvider = $Provider
    $Ui.HandoffPreview.Text = $text
    Set-Status "Copied the $Provider handoff and saved it to $destination."
}

function Get-CardRuns {
    $card = $Ui.Cards.SelectedItem
    foreach ($entry in ($RunReceipts | Where-Object card -EQ $card.id)) {
        $date = ([DateTimeOffset]$entry.createdAt).LocalDateTime.ToString('MMM d, HH:mm:ss')
        $kind = switch ($entry.kind) { 'check' { 'Ending check' }; 'fresh' { 'Fresh playtest' }; default { 'Playtest' } }
        [pscustomobject]@{
            id = $entry.id; label = "$date | $kind | $($entry.status)"
            result = $entry.result; log = Get-WorkspaceRunLog $StateDirectory $entry
        }
    }
    if ($card.id -eq 'demo-baseline' -and $State.lastRun) {
        $legacyLog = $null
        if ([IO.Path]::IsPathRooted($State.lastRun.log)) {
            $candidateLog = [IO.Path]::GetFullPath($State.lastRun.log)
            $logsPrefix = (Join-Path $StateDirectory 'runs').TrimEnd('\') + '\'
            if ($candidateLog.StartsWith($logsPrefix, [StringComparison]::OrdinalIgnoreCase)) { $legacyLog = $candidateLog }
        }
        [pscustomobject]@{ id = 'previous'; label = 'Run from the earlier workspace'; result = $State.lastRun.result; log = $legacyLog }
    }
}

function Show-SelectedRun {
    $run = $Ui.RunHistory.SelectedItem
    $Ui.RunStatus.Text = if ($run) { $run.result } else { 'No Godot runs for this card yet.' }
    $Ui.OpenRunLog.IsEnabled = [bool]($run -and [IO.File]::Exists($run.log))
}

function Update-Runs([switch] $Force) {
    $script:RunReceipts = @(Get-WorkspaceRuns $StateDirectory | Sort-Object { [DateTimeOffset]$_.createdAt } -Descending)
    $active = $RunReceipts | Where-Object status -In @('queued', 'running', 'orphaned') | Select-Object -First 1
    $RunTimer.Interval = if ($active) { [TimeSpan]::FromSeconds(1.5) } else { [TimeSpan]::FromSeconds(5) }
    foreach ($button in @($Ui.RunDemo, $Ui.FreshDemo, $Ui.RunCheck)) { $button.IsEnabled = -not $active }
    $runs = @(Get-CardRuns)
    $signature = ($runs | ForEach-Object { "$($_.id)|$($_.label)|$($_.result)" }) -join "`n"
    if ($Force -or $signature -cne $RunSignature) {
        $selectedId = $Ui.RunHistory.SelectedItem.id
        $Ui.RunHistory.ItemsSource = $runs
        $Ui.RunHistory.SelectedItem = $runs | Where-Object id -EQ $selectedId | Select-Object -First 1
        if ($Ui.RunHistory.SelectedIndex -lt 0 -and $runs.Count) { $Ui.RunHistory.SelectedIndex = 0 }
        $Ui.ReviewRunStatus.Text = if ($runs.Count) { $runs[0].result } else { '' }
        $script:RunSignature = $signature
        Update-Handoff
    }
    Show-SelectedRun
}

function Start-WorkspaceGodot([string] $Kind, [string] $Card, [string] $LegacyProfile) {
    $profileId = ''
    if ($Kind -ne 'check') {
        $previous = Get-WorkspaceRuns $StateDirectory | Where-Object { $_.kind -ne 'check' -and $_.enginePid } |
            Sort-Object { [DateTimeOffset]$_.createdAt } -Descending | Select-Object -First 1
        $profileId = if ($previous) { $previous.profileId } else { $LegacyProfile }
        if ($Kind -eq 'fresh' -or $profileId -notmatch '^[0-9a-f]{32}$') { $profileId = [guid]::NewGuid().ToString('N') }
    }
    $run = New-WorkspaceRun $StateDirectory $Card $Kind $profileId
    try {
        $start = [Diagnostics.ProcessStartInfo]::new()
        $start.FileName = Join-Path $env:SystemRoot 'System32/WindowsPowerShell/v1.0/powershell.exe'
        $start.Arguments = ConvertTo-WindowsArguments @(
            '-NoProfile', '-NonInteractive', '-ExecutionPolicy', 'RemoteSigned', '-File', $workspaceScript,
            '-ProjectRoot', $ProjectRoot, '-StateDirectory', $StateDirectory, '-WorkerRunId', $run.id
        )
        $start.UseShellExecute = $false
        $start.CreateNoWindow = $true
        $worker = [Diagnostics.Process]::Start($start)
        $worker.Dispose()
    } catch {
        Set-WorkspaceLaunchFailure $StateDirectory $run.id "Godot worker failed to start: $($_.Exception.Message)"
        throw
    }
    return $run
}

function Start-GodotRun([string] $Kind) {
    try {
        $run = Start-WorkspaceGodot $Kind $Ui.Cards.SelectedItem.id $State.playtestProfile
        Set-Status 'Godot run queued. Its result will stay on this card.'
    } finally { Update-Runs }
    $Ui.RunHistory.SelectedItem = $Ui.RunHistory.Items | Where-Object id -EQ $run.id | Select-Object -First 1
}

if ($WorkerRunId) {
    Invoke-GodotWorker $WorkerRunId
    return
}

if ($QueueRun) {
    $snapshot = Read-WorkspaceSnapshot $statePath @('playtestProfile')
    $null = Start-WorkspaceGodot $QueueRun 'demo-baseline' $snapshot.Data.playtestProfile
    Write-Output 'Godot run queued. Its result will appear under Evidence.'
    return
}

$desktopFolder = Join-Path $StateDirectory 'Desktop'
$desktopExe = Join-Path $desktopFolder 'ThreadboundWorkspace.exe'
$desktopPointer = Join-Path $desktopFolder 'current.txt'
if ([IO.File]::Exists($desktopPointer)) {
    $currentBuild = [IO.File]::ReadAllText($desktopPointer).Trim()
    if ($currentBuild -match '^[0-9a-f]{32}$') {
        $installedExe = Join-Path $desktopFolder "versions/$currentBuild/ThreadboundWorkspace.exe"
        if ([IO.File]::Exists($installedExe)) { $desktopExe = $installedExe }
    }
}
if ($BuildDesktop) {
    $desktopProject = Join-Path $PSScriptRoot 'desktop/ThreadboundWorkspace.csproj'
    $buildId = [guid]::NewGuid().ToString('N')
    $buildFolder = Join-Path $desktopFolder "versions/$buildId"
    & dotnet publish $desktopProject -c Release -o $buildFolder --self-contained false -p:RestoreLockedMode=true
    if ($LASTEXITCODE -ne 0) { throw 'The Threadbound desktop build failed.' }
    $publishedExe = Join-Path $buildFolder 'ThreadboundWorkspace.exe'
    if (-not [IO.File]::Exists($publishedExe)) { throw 'The desktop build did not contain its launch executable.' }
    Write-WorkspaceText $desktopPointer $buildId
    Write-Output $publishedExe
    return
}
if (-not $Legacy -and -not $Check -and [IO.File]::Exists($desktopExe)) {
    $desktop = [Diagnostics.ProcessStartInfo]::new()
    $desktop.FileName = $desktopExe
    $arguments = @('--project', $ProjectRoot, '--state', $StateDirectory, '--launcher', $workspaceScript)
    $codex = Find-WorkspaceCodex
    if ($codex) { $arguments += @('--codex', $codex) }
    $desktop.Arguments = ConvertTo-WindowsArguments $arguments
    $desktop.WorkingDirectory = $ProjectRoot
    $desktop.UseShellExecute = $false
    $null = [Diagnostics.Process]::Start($desktop)
    return
}

Add-Type -AssemblyName PresentationFramework, PresentationCore, WindowsBase
if ([Threading.Thread]::CurrentThread.ApartmentState -ne 'STA') {
    throw 'Start the workspace in PowerShell with the -STA option.'
}

[xml] $markup = [IO.File]::ReadAllText((Join-Path $PSScriptRoot 'Workspace.xaml'))
$reader = [Xml.XmlNodeReader]::new($markup)
try { $Window = [Windows.Markup.XamlReader]::Load($reader) } finally { $reader.Dispose() }
$iconPath = Join-Path $PSScriptRoot 'ThreadboundWorkspace.ico'
if ([IO.File]::Exists($iconPath)) {
    $Window.Icon = [Windows.Media.Imaging.BitmapFrame]::Create(
        [Uri]::new($iconPath), 'PreservePixelFormat', 'OnLoad'
    )
}
$Ui = @{}
foreach ($node in $markup.SelectNodes('//*[@*[local-name()="Name"]]')) {
    $name = $node.GetAttribute('Name', 'http://schemas.microsoft.com/winfx/2006/xaml')
    if ($name -and $Window.FindName($name)) { $Ui[$name] = $Window.FindName($name) }
}

$script:Updating = $false
$script:DraftContext = $null
$script:HandoffProvider = 'Codex'
$script:RunReceipts = @()
$script:RunSignature = ''
$script:DraftTimer = [Windows.Threading.DispatcherTimer]::new()
$DraftTimer.Interval = [TimeSpan]::FromMilliseconds(650)
$DraftTimer.Add_Tick({ Invoke-Ui { Save-PendingDraft } })
$script:RunTimer = [Windows.Threading.DispatcherTimer]::new()
$RunTimer.Interval = [TimeSpan]::FromSeconds(1.5)
$RunTimer.Add_Tick({ Invoke-Ui { Update-Runs } })

try { Read-Session } catch {
    if ($Check) { throw }
    $null = [Windows.MessageBox]::Show($_.Exception.Message, 'Threadbound Workspace', 'OK', 'Error')
    return
}
$Ui.ProjectPath.Text = $ProjectRoot
Show-Cards
Show-Links
Show-Tree
Update-Runs -Force
if ($SessionSnapshot.Recovered -or $PositionSnapshot.Recovered) {
    Set-Status 'Recovered workspace data from the last readable copy.'
}

$Ui.Cards.Add_SelectionChanged({
    if (-not $Updating) { Invoke-Ui { Show-Card; Update-Runs -Force; Save-Position } }
})
$Ui.Stages.Add_SelectionChanged({
    if (-not $Updating) { Invoke-Ui { Show-Stage; Update-Handoff; Save-Position } }
})
$Ui.Candidates.Add_SelectionChanged({
    if (-not $Updating) { Invoke-Ui { Read-Candidate; Update-Handoff; Save-Position } }
})
$Ui.ReviewNote.Add_TextChanged({
    if ($DraftContext -and $Ui.ReviewNote.Text -cne $DraftContext.lastText) {
        $Ui.DraftStatus.Text = 'Saving draft...'
        $DraftTimer.Stop()
        $DraftTimer.Start()
    }
})
$Ui.CreateSprite.Add_Click({ Invoke-Ui { New-SpriteCard } })
$Ui.AddImages.Add_Click({ Invoke-Ui { Add-ImageCandidates } })
$Ui.Approve.Add_Click({ Invoke-Ui { Save-Review 'approved' } })
$Ui.RequestChanges.Add_Click({ Invoke-Ui { Save-Review 'changes' } })
$Ui.SaveNote.Add_Click({ Invoke-Ui { Save-Review 'note' } })
$Ui.OpenImage.Add_Click({ Invoke-Ui { Open-ProjectFile $Ui.Candidates.SelectedItem.path } })
$Ui.NextStep.Add_Click({
    Invoke-Ui {
        if ($Ui.NextStep.IsEnabled) { $Ui.Stages.SelectedIndex++ }
    }
})
$Ui.OpenCredits.Add_Click({ Invoke-Ui { Open-ProjectFile ($config.links | Where-Object title -EQ 'Demo credits resource').path } })
$Ui.OpenKrita.Add_Click({ Invoke-Ui { Open-ProjectFile ($config.links | Where-Object title -EQ 'Chamber paint (Krita)').path } })
$Ui.OpenBlender.Add_Click({ Invoke-Ui { Open-ProjectFile ($config.links | Where-Object title -EQ 'Shared outfit fitting (Blender)').path } })
$Ui.OpenGodot.Add_Click({ Invoke-Ui { Open-GodotEditor } })
$Ui.OpenWorklist.Add_Click({ Invoke-Ui { Open-ProjectFile ($config.links | Where-Object title -EQ 'Project worklist').path } })
$Ui.OpenLink.Add_Click({ Invoke-Ui { if ($Ui.Links.SelectedItem) { Open-ProjectFile $Ui.Links.SelectedItem.path } } })
$Ui.Links.Add_MouseDoubleClick({ Invoke-Ui { if ($Ui.Links.SelectedItem) { Open-ProjectFile $Ui.Links.SelectedItem.path } } })
$Ui.Links.Add_SelectionChanged({ Invoke-Ui { Show-FilePreview $Ui.Links.SelectedItem.path } })
$Ui.RemoveLink.Add_Click({ Invoke-Ui { Remove-PinnedFile } })
$Ui.FileTree.Add_SelectedItemChanged({ Invoke-Ui { if ($Ui.FileTree.SelectedItem) { Show-FilePreview (Get-RelativeProjectPath $Ui.FileTree.SelectedItem.Tag) } } })
$Ui.OpenTreeFile.Add_Click({ Invoke-Ui { if ($Ui.FileTree.SelectedItem) { Open-ProjectFile (Get-RelativeProjectPath $Ui.FileTree.SelectedItem.Tag) } } })
$Ui.PinTreeFile.Add_Click({ Invoke-Ui { Pin-TreeFile } })
$Ui.CopyCodex.Add_Click({ Invoke-Ui { Copy-Handoff 'Codex' } })
$Ui.CopyFreebuff.Add_Click({ Invoke-Ui { Copy-Handoff 'Freebuff' } })
$Ui.LaunchCodex.Add_Click({ Invoke-Ui { Open-NativeChat 'Codex' } })
$Ui.LaunchFreebuff.Add_Click({ Invoke-Ui { Open-NativeChat 'Freebuff' } })
$Ui.RunDemo.Add_Click({ Invoke-Ui { Start-GodotRun 'demo' } })
$Ui.FreshDemo.Add_Click({ Invoke-Ui { Start-GodotRun 'fresh' } })
$Ui.RunCheck.Add_Click({ Invoke-Ui { Start-GodotRun 'check' } })
$Ui.RunHistory.Add_SelectionChanged({ Invoke-Ui { Show-SelectedRun } })
$Ui.OpenRunLog.Add_Click({
    Invoke-Ui {
        $log = $Ui.RunHistory.SelectedItem.log
        if ([IO.File]::Exists($log)) { Start-Process -FilePath 'notepad.exe' -ArgumentList ('"{0}"' -f $log) }
    }
})
$Ui.RefreshWorkspace.Add_Click({
    Invoke-Ui {
        Save-PendingDraft
        Read-Session
        Show-Cards
        Show-Links
        Show-Tree
        Update-Runs -Force
        $message = if ($SessionSnapshot.Recovered -or $PositionSnapshot.Recovered) {
            'Recovered workspace data from the last readable copy.'
        } else { 'Reloaded workspace files.' }
        Set-Status $message
    }
})
$Window.Add_Closing({
    param($sender, $event)
    if ($Check) { return }
    try { Save-PendingDraft }
    catch { $event.Cancel = $true; Set-Status $_.Exception.Message }
})

if ($Check) {
    [pscustomobject]@{ ProjectRoot = $ProjectRoot; Controls = $Ui.Count; Cards = $Ui.Cards.Items.Count; SelectedCard = $Ui.CardTitle.Text }
    return
}
$RunTimer.Start()
try { $null = $Window.ShowDialog() }
finally { $RunTimer.Stop(); $DraftTimer.Stop() }
