# Installs dist\*-setup.exe and uses the installed app the way a user would, with a stand-in for Claude.
$ErrorActionPreference = 'Stop'
Set-Location (Split-Path $PSScriptRoot)
function Is($what, $ok) { if (!$ok) { throw "FAILED: $what" }; "ok: $what" }
function Wait($what, [scriptblock]$test) { foreach ($i in 1..60) { if (& $test) { return "ok: $what" }; Start-Sleep -Milliseconds 500 }; throw "FAILED: $what" }

$p = Start-Process -Wait -PassThru (Resolve-Path dist\VaultViewer-windows-x64-setup.exe) '/VERYSILENT /SUPPRESSMSGBOXES'
Is 'installer' ($p.ExitCode -eq 0)
$app = "$env:LOCALAPPDATA\Programs\Vault Viewer"
Is 'files in place' ((Test-Path "$app\vault_viewer.exe") -and (Test-Path "$app\helper.exe") -and (Test-Path "$app\Resources\llm-wiki.md"))

# A user of its own, with a Korean name and a space in it.
$home2 = Join-Path $env:TEMP '시험 사용자'
Remove-Item -Recurse -Force $home2 -ErrorAction Ignore
$vault = "$home2\내 위키"; $data = "$home2\AppData\Local\Vault Viewer"; $bin = "$home2\.local\bin"
New-Item -ItemType Directory -Force "$vault\.obsidian", "$vault\raw", "$data\bots\1\space\files", "$data\bots\1\space\out", "$data\bots\1\space\skills", "$data\tools", "$home2\Desktop", $bin | Out-Null
$utf8 = New-Object Text.UTF8Encoding $false
function Put($file, $text) { [IO.File]::WriteAllText($file, $text, $utf8) }
Put "$vault\첫 노트.md" "# 첫 노트`n`n[[둘째]]로 가는 링크`n"
Put "$vault\둘째.md" "# 둘째`n`n본문입니다.`n"
Put "$vault\.obsidian\x" 'x'
Put "$home2\claude.cs" @'
using System; using System.IO; using System.Text;
class P { static int Main(string[] a) {
    if (a.Length > 0 && a[0] == "auth") return 0;
    string asked = new StreamReader(Console.OpenStandardInput(), Encoding.UTF8).ReadToEnd();
    if (asked.Contains("오래")) System.Threading.Thread.Sleep(60000);
    File.AppendAllText("vault/첫 노트.md", "덧붙인 줄\n");
    byte[] o = Encoding.UTF8.GetBytes("끝 " + asked.Contains("할 일: 시험") + " [" + Environment.GetEnvironmentVariable("ANTHROPIC_API_KEY") + "]");
    Console.OpenStandardOutput().Write(o, 0, o.Length); return 0; } }
'@
& "$env:SystemRoot\Microsoft.NET\Framework64\v4.0.30319\csc.exe" /nologo /codepage:65001 "/out:$bin\claude.exe" "$home2\claude.cs"
Is 'stand-in built' ($LASTEXITCODE -eq 0)
$env:USERPROFILE = $home2
$env:ANTHROPIC_API_KEY = 'leak'

# A bot's worker. Its document tools are not what is tried here, so they count as installed.
$bot = "$data\bots\1"
Put "$data\tools\ready" ''
Put "$data\ai" "0`n4`nm`nhttps://api.openai.com/v1`nm"
Put "$bot\root" $vault.Replace('\', '/')
Put "$bot\name" '비서'; Put "$bot\ai" '0'; Put "$bot\about" ''
function Ask($text) { Put "$bot\task" $text; Put "$bot\chat" "$([char]30)U$text" }
Ask '할 일: 시험'
Start-Process -Wait "$app\vault_viewer.exe" '--bot 1'
$done = Get-Content -Raw -Encoding utf8 "$bot\done"
Is "job ended well: $done" (!$done)
$answer = Get-Content -Raw -Encoding utf8 "$bot\answer"
Is "prompt arrived, key did not: $answer" ($answer -eq '끝 True []')
Is 'copy changed, vault not' ((Get-Content -Raw -Encoding utf8 "$bot\space\vault\첫 노트.md").Contains('덧붙인') -and !(Get-Content -Raw -Encoding utf8 "$vault\첫 노트.md").Contains('덧붙인'))
Is 'dot files not copied' (!(Test-Path "$bot\base\.obsidian"))

# The helper.
function Help-Me { $i = New-Object Diagnostics.ProcessStartInfo "$app\helper.exe", ($args -join ' '); $i.UseShellExecute = $false; $i.RedirectStandardOutput = $true; $i.StandardOutputEncoding = $utf8
    $h = [Diagnostics.Process]::Start($i); $script:said = $h.StandardOutput.ReadToEnd(); $h.WaitForExit(); $h.ExitCode }
$env:VAULT_KEY = 'made-up-test-value'
Is 'secret kept' ((Help-Me key-set vault-viewer-check) -eq 0)
Is 'secret read' ((Help-Me key-get vault-viewer-check) -eq 0 -and $said -eq $env:VAULT_KEY)
Is 'secret removed' ((Help-Me key-delete vault-viewer-check) -eq 0 -and (Help-Me key-get vault-viewer-check) -ne 0)
Add-Type -AssemblyName System.Drawing, System.Windows.Forms
$b = New-Object Drawing.Bitmap 40, 20; for ($x = 0; $x -lt 40; $x++) { for ($y = 0; $y -lt 20; $y++) { $b.SetPixel($x, $y, [Drawing.Color]::Red) } }
$b.Save("$env:TEMP\red.png")
Is 'picture shrunk' ((Help-Me picture "$env:TEMP\red.png" "$env:TEMP\red.raw" 10) -eq 0 -and $said.Trim() -eq '10 5')
$raw = [IO.File]::ReadAllBytes("$env:TEMP\red.raw")
Is "picture is RGBA: $($raw[0..3])" ($raw.Length -eq 200 -and $raw[0] -gt 250 -and $raw[2] -lt 5 -and $raw[3] -gt 250)
Is 'picture cut out' ((Help-Me picture "$env:TEMP\red.png" "$env:TEMP\red.raw" 16 0.25 0 0.5) -eq 0 -and (Get-Item "$env:TEMP\red.raw").Length -eq 1024)

# curl takes the secret from its environment only from 8.3 on.
"curl: $((& "$env:SystemRoot\System32\curl.exe" --version)[0])"

# The window.
function Shot($name) { $s = [Windows.Forms.SystemInformation]::VirtualScreen; $i = New-Object Drawing.Bitmap $s.Width, $s.Height
    $g = [Drawing.Graphics]::FromImage($i); $g.CopyFromScreen($s.Location, [Drawing.Point]::Empty, $s.Size); $i.Save((Join-Path (Resolve-Path dist) "$name.png")) }
trap { Shot 'failed'; break }
Add-Type -AssemblyName UIAutomationClient, UIAutomationTypes
$A = [Windows.Automation.AutomationElement]
# Found the way a screen reader finds it, in any of the app's windows.
function Find($name) { foreach ($one in $A::RootElement.FindAll('Children', (New-Object Windows.Automation.PropertyCondition $A::ProcessIdProperty, $w.Id))) {
    $b = $one.FindFirst('Descendants', (New-Object Windows.Automation.PropertyCondition $A::NameProperty, $name)); if ($b) { return $b } } }
function Press($name) { Wait "pressed $name" ({
    $b = Find $name
    if (!$b) { return $false }
    $how = $null
    if ($b.TryGetCurrentPattern([Windows.Automation.InvokePattern]::Pattern, [ref]$how)) { $how.Invoke() } else { $b.GetCurrentPattern([Windows.Automation.SelectionItemPattern]::Pattern).Select() }
    $true }) }
function Windows-Open { $A::RootElement.FindAll('Children', (New-Object Windows.Automation.PropertyCondition $A::ProcessIdProperty, $w.Id)).Count }

Put "$vault\AGENTS.md" "# 규칙`n"
# A bot that is at work, for the folder that was open last.
$slash = $vault.Replace('\', '/')
Put "$data\last-vault" "$slash`n첫 노트`n0`n`nnote`n"
Remove-Item "$bot\done", "$bot\answer"
Ask '오래 걸리는 일'
# A file it made before.
Put "$bot\space\out\월간 보고서.txt" '보고서'
Put "$bot\chat" "$([char]30)U보고서를 만들어줘$([char]30)B만들었습니다.`n`n만든 파일: 월간 보고서.txt$([char]30)U오래 걸리는 일"
$job = Start-Process -PassThru "$app\vault_viewer.exe" '--bot 1'
Put "$bot\pid" "$($job.Id)"
Wait 'long job under way' { Get-Process claude -ErrorAction Ignore }

# A Claude Code session in the folder, which this script stands in for.
New-Item -ItemType Directory -Force "$home2\.claude\sessions" | Out-Null
Put "$home2\.claude\sessions\$PID.json" (@{ cwd = $vault; status = 'busy' } | ConvertTo-Json)
$w = Start-Process -PassThru "$app\vault_viewer.exe"
Wait 'window opened' { $w.Refresh(); if ($w.HasExited) { throw "the app ended: $($w.ExitCode)" }; $w.MainWindowHandle -ne 0 }
Start-Sleep 1
Shot 'window'
Wait 'session in the folder shown' { Find '● Claude Code 사용 중' }
Press '그래프'
Start-Sleep 1
Shot 'window-graph'
Press 'AI'
Wait 'window started a worker' { Test-Path "$data\ai-status" }
"status: $((Get-Content "$data\ai-status") -join ' ')"
Is 'Claude found' ((Get-Content "$data\ai-status")[0] -eq 'yes')
Press '에이전트'
Start-Sleep 1
Shot 'window-agents'
Press '열기'
Press '중지'
Wait 'job and its AI stopped' { $job.HasExited -and !(Get-Process claude -ErrorAction Ignore) }
Shot 'window-made'
Press '월간 보고서.txt'
Wait 'made file opened' { Get-Process | Where-Object { $_.MainWindowTitle -like '*월간 보고서*' } }
Press '다른 곳에 저장'
$dialog = [Windows.Automation.AndCondition]::new([Windows.Automation.Condition[]]@((New-Object Windows.Automation.PropertyCondition $A::NameProperty, '다른 곳에 저장'), (New-Object Windows.Automation.PropertyCondition $A::ControlTypeProperty, ([Windows.Automation.ControlType]::Window))))
Wait 'save dialog opened' { foreach ($one in $A::RootElement.FindAll('Children', (New-Object Windows.Automation.PropertyCondition $A::ProcessIdProperty, $w.Id))) { if ($one.FindFirst('Subtree', $dialog)) { return $true } } }
Start-Sleep 2
Shot 'window-save'
# A new name without its ending, which is to be kept.
Set-Clipboard "$home2\Desktop\옮긴 것"
[Windows.Forms.SendKeys]::SendWait('^v')
Start-Sleep 1
[Windows.Forms.SendKeys]::SendWait('{ENTER}')
Wait 'made file saved elsewhere' { (Test-Path "$home2\Desktop\옮긴 것.txt") -and (Get-Content -Raw -Encoding utf8 "$home2\Desktop\옮긴 것.txt") -eq '보고서' }
Shot 'window-saved'
Press '새 봇 만들기'
Wait 'bot window opened' { (Windows-Open) -eq 3 }
Start-Sleep 1
Shot 'window-bot'
Press '설정'
Start-Sleep 1
Shot 'window-set'
Is 'still running' (!$w.HasExited)
$null = $w.CloseMainWindow()
Wait 'window closed' { $w.HasExited }
Is "window ended well: $($w.ExitCode)" ($w.ExitCode -eq 0)
$kept = (Get-Content -Raw -Encoding utf8 "$data\last-vault").Split("`n")
Is "place remembered: $($kept -join ' | ')" ($kept[0] -eq $slash -and $kept[1] -eq '첫 노트' -and $kept[3])
