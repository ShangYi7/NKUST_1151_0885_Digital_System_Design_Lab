# 平行執行所有 Lab 的 testbench，最後列出每題結果
# 用法：powershell -ExecutionPolicy Bypass -File sim\run_all.ps1            (全部)
#       powershell -ExecutionPolicy Bypass -File sim\run_all.ps1 lab9 lab10 (只跑指定的)
param([Parameter(ValueFromRemainingArguments = $true)][string[]]$Only)
$root = Split-Path $PSScriptRoot -Parent
$tmp  = Join-Path $env:TEMP 'dsd_lab_sim'
foreach ($t in 'iverilog', 'vvp') {
    if (-not (Get-Command $t -ErrorAction SilentlyContinue)) { Write-Host "找不到 $t，請先把 Icarus Verilog 的 bin 加到 PATH"; exit 1 }
}
$tbs = @(Get-ChildItem "$root\Lab*\lab*\*_tb.v" | Where-Object { -not $Only -or $Only -contains $_.Directory.Name })
if ($tbs.Count -eq 0) { Write-Host '找不到符合的 testbench'; exit 1 }

$jobs = @(); $result = @{}
foreach ($tb in $tbs) {
    $n = $tb.Directory.Name; $dir = Join-Path $tmp $n
    # 舊 testbench 會把波形寫到 <名稱>\<名稱>.vcd，所以先建好子資料夾
    New-Item -ItemType Directory -Force (Join-Path $dir $n) | Out-Null
    $src = @("$root\sim\sim_models.v") + @(Get-ChildItem "$($tb.Directory.FullName)\*.v" | ForEach-Object FullName)
    & iverilog -g2005-sv -I "$root\sim" -s "${n}_tb" -o "$dir\sim.vvp" $src
    if ($LASTEXITCODE -ne 0) { $result[$n] = '編譯失敗'; continue }
    while (@($jobs | Where-Object { -not $_.P.HasExited }).Count -ge 6) { Start-Sleep -Milliseconds 200 }
    $p = Start-Process vvp -ArgumentList '-n', 'sim.vvp' -WorkingDirectory $dir -NoNewWindow -PassThru `
         -RedirectStandardOutput "$dir\out.txt" -RedirectStandardError "$dir\err.txt"
    $jobs += [pscustomobject]@{ N = $n; P = $p; Out = "$dir\out.txt" }
}
foreach ($j in $jobs) {
    if (-not $j.P.WaitForExit(300000)) { $j.P.Kill(); $result[$j.N] = '逾時 (5 分鐘)'; continue }
    $text = [IO.File]::ReadAllText($j.Out)
    $result[$j.N] = if ($text -match '\[FAIL\]|: FAIL') { 'FAIL' }
                    elseif ($text -match ': PASS \(|所有測試|ALL TESTS PASSED|ALL \d+ TESTS PASSED') { 'PASS' }
                    else { '沒有結果' }
}
$result.GetEnumerator() | Sort-Object { [int]($_.Key -replace '^lab(\d+).*', '$1') }, Key | ForEach-Object { '{0,-8} {1}' -f $_.Key, $_.Value }
Write-Host "輸出與 VGA 畫面 (.ppm) 在 $tmp"
if (@($result.Values | Where-Object { $_ -ne 'PASS' }).Count) { exit 1 }
