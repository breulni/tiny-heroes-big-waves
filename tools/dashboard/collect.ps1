# Reads what the Claude Code sessions on this pc are doing and writes one snapshot
# for the phone dashboard. Read only: it never touches a session, repo or place.
#   -Wait           block until there is something worth sending, then exit
#   -Skip <id>      session id to leave out (the one that does the sending)
param([switch]$Wait, [string]$Skip = '')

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

# Last step, last text and the game being worked on, from the end of a transcript.
function Read-Transcript([string]$path) {
    $r = @{ step = ''; tool = ''; text = ''; stop = ''; report = ''; game = '' }
    $lines = Get-Tail $path 1500000
    $hits = @{}
    $seen = 0
    for ($n = $lines.Count - 1; $n -ge 0 -and $seen -lt 40; $n--) {
        $line = $lines[$n]
        if (-not $line.Contains('"role":"assistant"') -or $line.StartsWith('{"type":"api-')) { continue }
        try { $msg = ($line | ConvertFrom-Json).message } catch { continue }
        if ($msg.role -ne 'assistant') { continue }
        $seen++
        if (-not $r.stop) { $r.stop = [string]$msg.stop_reason }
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
        $meta = [IO.File]::ReadAllText($m.FullName, $utf8) | ConvertFrom-Json
        $t = Read-Transcript $log.FullName
        $quiet = ((Get-Date) - $log.LastWriteTime).TotalMinutes
        $done = $t.tool -eq 'SubagentHandback' -or $t.stop -eq 'end_turn'
        $status = if ($done) { 'done' } elseif (-not $alive) { 'stopped' } elseif ($quiet -gt 10) { 'quiet' } else { 'busy' }
        $said = if ($t.report) { $t.report } else { $t.text }
        $agent = [ordered]@{
            id = $m.Name -replace '\.meta\.json$', ''
            title = Get-Short $meta.description 90
            model = [string]$meta.model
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
        $log = Get-ChildItem (Join-Path $claude "projects\*\$($s.sessionId).jsonl") -ErrorAction SilentlyContinue | Select-Object -First 1
        if (-not $log) { continue }
        $t = Read-Transcript $log.FullName
        $agents = @(Get-Agents ($log.FullName -replace '\.jsonl$', '') $true | Sort-Object { $_.start } -Descending | Select-Object -First 40)
        $since = if ($s.statusUpdatedAt) { $s.statusUpdatedAt } else { $s.startedAt }
        [ordered]@{
            id = $s.sessionId
            name = [string]$s.name
            game = $t.game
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

[Console]::OutputEncoding = $utf8
$file = Join-Path $out 'now.json'
$sigFile = Join-Path $out 'signature.txt'
$began = Get-Date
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
        exit 0
    }
    Start-Sleep -Seconds 15
}
