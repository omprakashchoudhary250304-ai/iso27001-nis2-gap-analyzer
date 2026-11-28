$ErrorActionPreference = "Stop"
. (Join-Path $PSScriptRoot "..\src\Analyze-ComplianceGap.ps1")

$catalog = Get-Content (Join-Path $PSScriptRoot "..\data\controls_iso27001_nis2.json") -Raw | ConvertFrom-Json
$assessment = Get-Content (Join-Path $PSScriptRoot "..\data\sample_assessment.json") -Raw | ConvertFrom-Json

$summary = Get-ComplianceSummary -Catalog $catalog -Assessment $assessment

if ($summary.TotalControls -ne 10) { throw "Expected 10 controls, got $($summary.TotalControls)" }
if ($summary.CompliantCount -ne 3) { throw "Expected 3 compliant controls, got $($summary.CompliantCount)" }
if ($summary.CriticalGapCount -ne 3) { throw "Expected 3 critical gaps, got $($summary.CriticalGapCount)" }
if ($summary.OverallCompliancePct -ne 67.9) { throw "Expected 67.9% weighted compliance, got $($summary.OverallCompliancePct)" }
if ($summary.PrioritizedGaps[0].ControlId -ne "A.5.24") { throw "Expected top gap A.5.24, got $($summary.PrioritizedGaps[0].ControlId)" }

$tempOut = Join-Path $env:TEMP "iso27001_test_out"
$paths = Export-Reports -Summary $summary -TargetDir $tempOut
foreach ($p in $paths.Values) {
    if (-not (Test-Path $p)) { throw "Missing report output: $p" }
}
Remove-Item -Recurse -Force $tempOut

Write-Output "PASS: All ISO 27001 & NIS2 Gap Analyzer tests passed."
