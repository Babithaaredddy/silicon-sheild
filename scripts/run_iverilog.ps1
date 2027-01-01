$ErrorActionPreference = "Stop"
Set-Location (Join-Path $PSScriptRoot "..")
New-Item -ItemType Directory -Force build, results | Out-Null
$rtl = Get-ChildItem rtl/*.v | ForEach-Object { $_.FullName }
& iverilog -g2012 -s tb_siliconshield -o build/siliconshield.vvp @rtl tb/tb_siliconshield.sv
if ($LASTEXITCODE -ne 0) { throw "Compilation failed" }
& vvp build/siliconshield.vvp | Tee-Object -FilePath results/rtl_simulation.log
if ($LASTEXITCODE -ne 0) { throw "Simulation failed" }
if (-not (Select-String -Path results/rtl_simulation.log -Pattern '^ALL TESTS PASSED' -Quiet)) { throw "Success marker absent" }
