# Reads what the Claude Code sessions on this pc are doing and writes one snapshot
# for the phone dashboard. Read only: it never touches a session, repo or place.
#   -Wait           block until there is something worth sending, then exit
#   -Skip <id>      session id to leave out (the one that does the sending)
#   -MaxWait <sec>  with -Wait: stop after this long and print WAIT when there is nothing to send yet.
#                   Waiting then counts from the last snapshot, so the next run goes on where this one stopped.
param([switch]$Wait, [string]$Skip = '', [int]$MaxWait = 0)

$ErrorActionPreference = 'Stop'
$claude = Join-Path $env:USERPROFILE '.claude'
$studio = Split-Path (Split-Path (Split-Path $PSScriptRoot))
$out = Join-Path $PSScriptRoot 'out'
$utf8 = New-Object System.Text.UTF8Encoding($false)
if (-not (Test-Path $out)) { New-Item -ItemType Directory $out | Out-Null }
[IO.File]::WriteAllText((Join-Path $out '.gitignore'), "*`n", $utf8)
$games = @(Get-ChildItem $studio -Directory | Where-Object { Test-Path (Join-Path $_.FullName 'TASKS.md') })
$finished = @{}

function Get-Tail([string]$path, [int]$bytes) {
    $fs = New-Object IO.FileStream($path, 'Open', 'Read', 'ReadWrite, Delete')
    try {
        $start = [Math]::Max(0, $fs.Length - $bytes)
        [void]$fs.Seek($start, 'Begin')
        $text = (New-Object IO.StreamReader($fs, $utf8)).ReadToEnd()
    } finally { $fs.Dispose() }
    $lines = $text -split "`n"
    if ($start -gt 0) { $lines = $lines | Select-Object -Skip 1 }
    , @($lines)
}

function Get-Short([string]$text, [int]$max) {
    $t = ($text -replace '\[([^\]]+)\]\([^)\s]+\)', '$1' -replace '[*`#]', '' -replace '\s+', ' ').Trim()
    if ($t.Length -gt $max) { $t = $t.Substring(0, $max - 3).TrimEnd() + '...' }
    $t
}

function Get-Step($tool) {
    $i = $tool.input
    $name = $tool.name -replace '^mcp__(.+?)__', ''
    # Only the description of a command, never the command: that could hold a secret.
    if ($i.description) { return Get-Short $i.description 120 }
    if ($i.file_path) { return "$name $(Split-Path $i.file_path -Leaf)" }
    ($name -replace '_', ' ')
}

# Last step, last text, the model that answered and the game being worked on, from the end of a transcript.
function Read-Transcript([string]$path) {
    $r = @{ model = ''; step = ''; tool = ''; text = ''; stop = ''; report = ''; game = '' }
    $lines = Get-Tail $path 4000000
    $hits = @{}
    $seen = 0
    for ($n = $lines.Count - 1; $n -ge 0 -and $seen -lt 40; $n--) {
        $line = $lines[$n]
        if (-not $line.Contains('"role":"assistant"') -or $line.StartsWith('{"type":"api-')) { continue }
        try { $msg = ($line | ConvertFrom-Json).message } catch { continue }
        if ($msg.role -ne 'assistant') { continue }
        $seen++
        if (-not $r.stop) { $r.stop = [string]$msg.stop_reason }
        # "<synthetic>" marks a line Claude Code wrote itself, such as an error.
        if (-not $r.model -and $msg.model -like 'claude-*') { $r.model = [string]$msg.model }
        foreach ($c in @($msg.content)) {
            if ($c.type -eq 'text' -and -not $r.text) { $r.text = Get-Short $c.text 420 }
            if ($c.type -ne 'tool_use') { continue }
            if (-not $r.tool) { $r.tool = $c.name; $r.step = Get-Step $c }
            if ($c.name -eq 'SubagentHandback' -and -not $r.report) { $r.report = Get-Short $c.input.message 420 }
            $json = $c.input | ConvertTo-Json -Depth 4 -Compress
            foreach ($g in $games) {
                if ($json.Contains($g.Name)) { $hits[$g.Name] = 1 + $hits[$g.Name] }
            }
        }
    }
    if ($hits.Count) { $r.game = ($hits.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 1).Key }
    $r
}

# A session copied to the shared Roblox folder exists twice; the newest file is the one in use.
function Get-Log([string]$id) {
    Get-ChildItem (Join-Path $claude "projects\*\$id.jsonl") -ErrorAction SilentlyContinue |
        Sort-Object LastWriteTime -Descending | Select-Object -First 1
}

# For a session whose last steps name no game: the repo it stands in, then its title, then the repo
# it mentioned most. Sessions started in the shared folder do not have a repo as their start folder.
function Find-Game([string]$path, [string]$title) {
    $lines = Get-Tail $path 4000000
    for ($n = $lines.Count - 1; $n -ge 0; $n--) {
        $m = [regex]::Match($lines[$n], '"cwd":"([^"]*)"')
        if (-not $m.Success) { continue }
        $cwd = ($m.Groups[1].Value -replace '[\\/]+', '/') + '/'
        foreach ($g in $games) { if ($cwd.Contains("/$($g.Name)/")) { return $g.Name } }
        break
    }
    $slug = $title.ToLowerInvariant() -replace '[^a-z0-9]+', '-'
    foreach ($g in $games) { if ($slug.Contains($g.Name)) { return $g.Name } }
    $text = $lines -join "`n"
    $best = ''; $most = 0
    foreach ($g in $games) {
        $count = [regex]::Matches($text, 'Roblox[\\/]+' + [regex]::Escape($g.Name)).Count
        if ($count -gt $most) { $most = $count; $best = $g.Name }
    }
    $best
}

function Get-Stamp([datetime]$d) { $d.ToUniversalTime().ToString('yyyy-MM-ddTHH:mm:ssZ') }
function Get-Iso([long]$ms) { Get-Stamp ([DateTimeOffset]::FromUnixTimeMilliseconds($ms).UtcDateTime) }

function Get-Agents([string]$folder, [bool]$alive) {
    $dir = Join-Path $folder 'subagents'
    if (-not (Test-Path $dir)) { return }
    foreach ($m in Get-ChildItem $dir -Filter '*.meta.json') {
        $log = Get-Item ($m.FullName -replace '\.meta\.json$', '.jsonl') -ErrorAction SilentlyContinue
        if (-not $log -or $log.LastWriteTime -lt (Get-Date).AddHours(-24)) { continue }
        $key = "$($log.FullName)|$($log.Length)"
        if ($finished[$key]) { $finished[$key]; continue }
        # A crash of the pc can leave a file full of zero bytes; one bad file must not stop the dashboard.
        try { $meta = [IO.File]::ReadAllText($m.FullName, $utf8) | ConvertFrom-Json } catch { continue }
        $t = Read-Transcript $log.FullName
        $quiet = ((Get-Date) - $log.LastWriteTime).TotalMinutes
        $done = $t.tool -eq 'SubagentHandback' -or $t.stop -eq 'end_turn'
        $status = if ($done) { 'done' } elseif (-not $alive) { 'stopped' } elseif ($quiet -gt 10) { 'quiet' } else { 'busy' }
        $said = if ($t.report) { $t.report } else { $t.text }
        $agent = [ordered]@{
            id = $m.Name -replace '\.meta\.json$', ''
            title = Get-Short $meta.description 90
            model = if ($t.model) { $t.model } else { [string]$meta.model }
            status = $status
            start = Get-Stamp $log.CreationTime
            last = Get-Stamp $log.LastWriteTime
            step = if ($done) { '' } else { $t.step }
            report = if ($done) { $said } else { '' }
        }
        if ($done) { $finished[$key] = $agent }
        $agent
    }
}

function Get-Snapshot {
    $sessions = foreach ($f in Get-ChildItem (Join-Path $claude 'sessions') -Filter '*.json') {
        try { $s = [IO.File]::ReadAllText($f.FullName, $utf8) | ConvertFrom-Json } catch { continue }
        if ($s.sessionId -eq $Skip -or -not (Get-Process -Id $s.pid -ErrorAction SilentlyContinue)) { continue }
        if (-not ([string]$s.cwd).StartsWith($studio, 'OrdinalIgnoreCase')) { continue }
        $log = Get-Log $s.sessionId
        if (-not $log) { continue }
        $t = Read-Transcript $log.FullName
        $agents = @(Get-Agents ($log.FullName -replace '\.jsonl$', '') $true | Sort-Object { $_.start } -Descending | Select-Object -First 40)
        $since = if ($s.statusUpdatedAt) { $s.statusUpdatedAt } else { $s.startedAt }
        [ordered]@{
            id = $s.sessionId
            name = [string]$s.name
            game = if ($t.game) { $t.game } else { Find-Game $log.FullName $s.name }
            model = $t.model
            status = [string]$s.status
            since = Get-Iso $since
            started = Get-Iso $s.startedAt
            last = Get-Stamp $log.LastWriteTime
            step = $t.step
            text = $t.text
            agents = $agents
        }
    }
    $progress = foreach ($g in $games) {
        $phases = @(); $next = ''
        foreach ($line in [IO.File]::ReadAllLines((Join-Path $g.FullName 'TASKS.md'), $utf8)) {
            if ($line -match '^## (.+)') { $phases += @{ name = $Matches[1]; done = 0; open = 0 } }
            elseif ($phases.Count -and $line -match '^\s*- \[( |x|X)\] (.+)') {
                if ($Matches[1] -eq ' ') {
                    $phases[-1].open++
                    if (-not $next) { $next = Get-Short ($Matches[2] -replace '\[(model|parallel)[^\]]*\]\s*', '') 160 }
                } else { $phases[-1].done++ }
            }
        }
        $git = & git -C $g.FullName log -1 --all --format='%cI|%s' 2>$null
        $when, $what = ([string]$git) -split '\|', 2
        [ordered]@{
            id = $g.Name
            phases = @($phases | Where-Object { $_.done + $_.open })
            next = $next
            commit = Get-Short $what 120
            commitAt = $when
            commitsToday = [int](& git -C $g.FullName rev-list --all --count --since=midnight 2>$null)
        }
    }
    [ordered]@{ at = Get-Stamp (Get-Date); sessions = @($sessions); games = @($progress) }
}

# What makes a change worth sending at once. Steps and times change constantly and wait for the heartbeat.
function Get-Signature($snap) {
    $parts = foreach ($s in $snap.sessions) {
        "$($s.id):$($s.name):$($s.status)"
        foreach ($a in $s.agents) { "$($a.id):$($a.status)" }
    }
    $parts += foreach ($g in $snap.games) { "$($g.id):$($g.commitAt):" + (($g.phases | ForEach-Object { "$($_.done)/$($_.open)" }) -join ',') }
    $parts -join "`n"
}

# Screenshots the agents took or looked at, from the end of the recent transcripts. A picture is
# sent once as its own document; old ones are listed for deletion so the store never fills up.
function Get-Shots($snap) {
    Add-Type -AssemblyName System.Drawing
    $dir = Join-Path $out 'shots'
    if (-not (Test-Path $dir)) { New-Item -ItemType Directory $dir | Out-Null }
    $listFile = Join-Path $out 'shots.txt'
    $known = @(if (Test-Path $listFile) { [IO.File]::ReadAllLines($listFile, $utf8) | Where-Object { $_ } })
    $fresh = @()
    foreach ($s in $snap.sessions) {
        $main = Get-Log $s.id
        $logs = @($main) + @(Get-ChildItem ($main.FullName -replace '\.jsonl$', '\subagents\*.jsonl') -ErrorAction SilentlyContinue)
        $found = @()
        foreach ($log in $logs | Where-Object { $_.LastWriteTime -gt (Get-Date).AddHours(-3) }) {
            $names = @{}
            $lines = Get-Tail $log.FullName 8000000
            foreach ($line in $lines) {
                if ($line.StartsWith('{"type":"api-')) { continue }
                if ($line.Contains('"role":"assistant"')) {
                    foreach ($m in [regex]::Matches($line, '"id":"(toolu_\w+)","name":"Read","input":\{"file_path":"([^"]+)\.(?:png|jpe?g)"')) {
                        $names[$m.Groups[1].Value] = '?' + ($m.Groups[2].Value -split '[\\/]+')[-1]
                    }
                    foreach ($m in [regex]::Matches($line, '"id":"(toolu_\w+)","name":"mcp__Roblox_Studio__screen_capture","input":\{([^}]*)\}')) {
                        $names[$m.Groups[1].Value] = if ($m.Groups[2].Value -match '"capture_id":"([^"]+)"') { $Matches[1] } else { 'Studio' }
                    }
                    continue
                }
                $at = $line.IndexOf('"data":"')
                if ($at -lt 0 -or -not $line.Contains('"type":"image"')) { continue }
                if ($line.Substring(0, [Math]::Min($line.Length, 3000)) -notmatch '"tool_use_id":"(toolu_\w+)"') { continue }
                $id = $Matches[1]
                if (-not $names[$id]) { continue }
                $time = [regex]::Matches($line, '"timestamp":"([^"]+)"') | Select-Object -Last 1
                if (-not $time) { continue }
                $end = $line.IndexOf('"', $at + 8)
                $found += @{ id = $id; at = $time.Groups[1].Value; title = ($names[$id] -replace '[_-]+', ' '); data = $line.Substring($at + 8, $end - $at - 8) }
            }
        }
        $picked = 0
        foreach ($f in $found | Sort-Object { $_.at } -Descending) {
            if ($picked -ge 3) { break }
            # An image that was opened from disk can also be a texture or a model: keep only game screen shapes.
            if ($f.title.StartsWith('?')) {
                $f.title = $f.title.Substring(1)
                try { $probe = [Drawing.Image]::FromStream((New-Object IO.MemoryStream(, [Convert]::FromBase64String($f.data))), $false, $false) } catch { continue }
                $shape = $probe.Width / $probe.Height; $wide = $probe.Width
                $probe.Dispose()
                if ($wide -lt 800 -or $shape -lt 1.5 -or $shape -gt 2.2) { continue }
            }
            $picked++
            if ($known -like "$($f.id) *") { continue }
            $f.session = $s.name; $f.game = $s.game; $f.sid = $s.id
            $fresh += $f
        }
    }
    $sent = @()
    foreach ($f in $fresh | Sort-Object { $_.at }) {
        try {
            $ms = New-Object IO.MemoryStream(, [Convert]::FromBase64String($f.data))
            $src = [Drawing.Image]::FromStream($ms)
            $scale = [Math]::Min(1.0, 960 / [Math]::Max($src.Width, $src.Height))
            $w = [int]($src.Width * $scale); $h = [int]($src.Height * $scale)
            $bmp = New-Object Drawing.Bitmap($w, $h)
            $g = [Drawing.Graphics]::FromImage($bmp)
            $g.InterpolationMode = 'HighQualityBicubic'
            $g.DrawImage($src, 0, 0, $w, $h)
            $codec = [Drawing.Imaging.ImageCodecInfo]::GetImageEncoders() | Where-Object { $_.MimeType -eq 'image/jpeg' }
            $opt = New-Object Drawing.Imaging.EncoderParameters(1)
            $opt.Param[0] = New-Object Drawing.Imaging.EncoderParameter([Drawing.Imaging.Encoder]::Quality, [long]60)
            $jpg = New-Object IO.MemoryStream
            $bmp.Save($jpg, $codec, $opt)
            $g.Dispose(); $bmp.Dispose(); $src.Dispose()
        } catch { continue }
        $doc = [ordered]@{ at = $f.at; title = $f.title; session = $f.session; game = $f.game; w = $w; h = $h; jpg = [Convert]::ToBase64String($jpg.ToArray()) }
        [IO.File]::WriteAllText((Join-Path $dir "$($f.id).json"), ($doc | ConvertTo-Json -Compress), $utf8)
        $sent += "$($f.id) $($f.sid)"
    }
    $all = @($known) + $sent
    # Six per session, so one game does not push out the pictures of another.
    $keep = @($all | Group-Object { ($_ -split ' ')[1] } | ForEach-Object { $_.Group | Select-Object -Last 6 })
    $old = @($all | Where-Object { $keep -notcontains $_ })
    if ($keep.Count -gt 24) { $old += $keep | Select-Object -First ($keep.Count - 24) }
    $sent = @($sent | Where-Object { $old -notcontains $_ })
    [IO.File]::WriteAllLines($listFile, [string[]]@($all | Where-Object { $old -notcontains $_ }), $utf8)
    foreach ($id in $old | ForEach-Object { ($_ -split ' ')[0] }) { Remove-Item (Join-Path $dir "$id.json") -ErrorAction SilentlyContinue }
    foreach ($id in $sent | ForEach-Object { ($_ -split ' ')[0] }) { "SHOT shots/$id " + (Join-Path $dir "$id.json") }
    foreach ($id in $old | Where-Object { $known -contains $_ } | ForEach-Object { ($_ -split ' ')[0] }) { "DELETE shots/$id" }
}

[Console]::OutputEncoding = $utf8
$file = Join-Path $out 'now.json'
$sigFile = Join-Path $out 'signature.txt'
$began = Get-Date
$started = $began
if ($MaxWait -and (Test-Path $sigFile)) { $began = (Get-Item $sigFile).LastWriteTime }
while ($true) {
    $snap = Get-Snapshot
    $sig = Get-Signature $snap
    $reason = 'manual'
    if ($Wait) {
        $old = if (Test-Path $sigFile) { [IO.File]::ReadAllText($sigFile, $utf8) } else { '' }
        $waited = ((Get-Date) - $began).TotalSeconds
        $busy = @($snap.sessions | Where-Object { $_.status -eq 'busy' }).Count
        $reason = if ($sig -ne $old -and $waited -ge 45) { 'change' }
            elseif ($busy -and $waited -ge 240) { 'busy' }
            elseif ($waited -ge 540) { 'idle' }
            else { '' }
    }
    if ($reason) {
        [IO.File]::WriteAllText($file, ($snap | ConvertTo-Json -Depth 8 -Compress), $utf8)
        [IO.File]::WriteAllText($sigFile, $sig, $utf8)
        "READY $reason $file"
        Get-Shots $snap
        exit 0
    }
    if ($MaxWait -and ((Get-Date) - $started).TotalSeconds -ge $MaxWait) { 'WAIT'; exit 0 }
    Start-Sleep -Seconds 15
}
