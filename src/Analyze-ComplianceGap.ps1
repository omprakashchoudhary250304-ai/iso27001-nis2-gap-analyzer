<#
.SYNOPSIS
    Evaluates organizational maturity against an ISO 27001:2022 & EU NIS2 control catalog.
.DESCRIPTION
    Computes weighted compliance percentage, domain maturity averages (0-3 scale),
    and prioritized remediation gaps, exporting JSON, Markdown, and HTML audit reports.
#>
[CmdletBinding()]
param(
    [string]$CatalogPath = (Join-Path $PSScriptRoot "..\data\controls_iso27001_nis2.json"),
    [string]$AssessmentPath = (Join-Path $PSScriptRoot "..\data\sample_assessment.json"),
    [string]$OutputDir = (Join-Path $PSScriptRoot "..\output")
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

function Get-ComplianceSummary {
    param(
        [Parameter(Mandatory)] [array]$Catalog,
        [Parameter(Mandatory)] $Assessment
    )

    $maxLevel = 3.0
    $weightedAchieved = 0.0
    $weightedTotal = 0.0
    $results = @()

    foreach ($ctrl in $Catalog) {
        $score = 0
        if ($null -ne $Assessment.responses.PSObject.Properties[$ctrl.id]) {
            $raw = [int]$Assessment.responses.($ctrl.id)
            $score = [Math]::Max(0, [Math]::Min(3, $raw))
        }

        $weight = [double]$ctrl.weight
        $weightedAchieved += ($score * $weight)
        $weightedTotal += ($maxLevel * $weight)

        $status = switch ($score) {
            0 { "Non-Compliant" }
            1 { "Initial / Ad-hoc" }
            2 { "Partially Implemented" }
            3 { "Compliant" }
        }

        $priorityScore = ($maxLevel - $score) * $weight
        $results += [PSCustomObject]@{
            ControlId      = $ctrl.id
            Domain         = $ctrl.domain
            Title          = $ctrl.title
            Nis2Reference  = $ctrl.nis2_article
            Weight         = $weight
            MaturityScore  = $score
            Status         = $status
            PriorityScore  = $priorityScore
            Remediation    = $ctrl.remediation
        }
    }

    $overallPct = if ($weightedTotal -gt 0) { [Math]::Round(($weightedAchieved / $weightedTotal) * 100, 1) } else { 0.0 }
    $domainStats = $results | Group-Object Domain | ForEach-Object {
        $avg = [Math]::Round((($_.Group | Measure-Object MaturityScore -Average).Average), 2)
        [PSCustomObject]@{
            Domain       = $_.Name
            ControlCount = $_.Count
            AverageScore = $avg
            CompliancePct = [Math]::Round(($avg / $maxLevel) * 100, 1)
        }
    } | Sort-Object CompliancePct

    $gaps = $results | Where-Object { $_.MaturityScore -lt 3 } | Sort-Object -Property PriorityScore -Descending

    return [PSCustomObject]@{
        Organization       = $Assessment.organization
        Assessor           = $Assessment.assessor
        AssessmentDate     = $Assessment.assessment_date
        OverallCompliancePct = $overallPct
        TotalControls      = $results.Count
        CompliantCount     = @($results | Where-Object { $_.MaturityScore -eq 3 }).Count
        CriticalGapCount   = @($results | Where-Object { $_.MaturityScore -le 1 }).Count
        DomainBreakdown    = @($domainStats)
        PrioritizedGaps    = @($gaps)
        Controls           = @($results)
    }
}

function Export-Reports {
    param(
        [Parameter(Mandatory)] $Summary,
        [Parameter(Mandatory)] [string]$TargetDir
    )

    New-Item -ItemType Directory -Force -Path $TargetDir | Out-Null
    $jsonPath = Join-Path $TargetDir "compliance_report.json"
    $mdPath = Join-Path $TargetDir "compliance_report.md"
    $htmlPath = Join-Path $TargetDir "compliance_report.html"

    $Summary | ConvertTo-Json -Depth 6 | Set-Content -Path $jsonPath -Encoding UTF8

    $md = New-Object System.Text.StringBuilder
    [void]$md.AppendLine("# ISO 27001:2022 & NIS2 Gap Assessment Report")
    [void]$md.AppendLine("")
    [void]$md.AppendLine("- **Organization:** $($Summary.Organization)")
    [void]$md.AppendLine("- **Assessor:** $($Summary.Assessor)")
    [void]$md.AppendLine("- **Date:** $($Summary.AssessmentDate)")
    [void]$md.AppendLine("- **Overall Weighted Compliance:** **$($Summary.OverallCompliancePct)%**")
    [void]$md.AppendLine("- **Compliant Controls:** $($Summary.CompliantCount) / $($Summary.TotalControls) (Critical Gaps: $($Summary.CriticalGapCount))")
    [void]$md.AppendLine("")
    [void]$md.AppendLine("## Domain Maturity Breakdown")
    [void]$md.AppendLine("| Domain | Avg Maturity (0-3) | Compliance % |")
    [void]$md.AppendLine("|---|---:|---:|")
    foreach ($d in $Summary.DomainBreakdown) {
        [void]$md.AppendLine("| $($d.Domain) | $($d.AverageScore) | $($d.CompliancePct)% |")
    }
    [void]$md.AppendLine("")
    [void]$md.AppendLine("## Prioritized Remediation Roadmap")
    [void]$md.AppendLine("| Priority | Control | Title | Current Status | NIS2 Mapping | Recommended Action |")
    [void]$md.AppendLine("|---:|---|---|---|---|---|")
    foreach ($g in $Summary.PrioritizedGaps) {
        [void]$md.AppendLine("| $($g.PriorityScore) | $($g.ControlId) | $($g.Title) | $($g.Status) ($($g.MaturityScore)/3) | $($g.Nis2Reference) | $($g.Remediation) |")
    }
    $md.ToString() | Set-Content -Path $mdPath -Encoding UTF8

    $rows = ($Summary.Controls | ForEach-Object {
        $badge = switch ($_.MaturityScore) {
            3 { "#16a34a" }
            2 { "#ca8a04" }
            default { "#dc2626" }
        }
        "<tr><td><b>$($_.ControlId)</b></td><td>$($_.Domain)</td><td>$($_.Title)</td><td>$($_.Nis2Reference)</td><td><span style='color:#fff;background:$badge;padding:2px 8px;border-radius:10px;font-size:12px;'>$($_.Status) ($($_.MaturityScore)/3)</span></td><td>$($_.Remediation)</td></tr>"
    }) -join "`n"

    $html = @"
<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="UTF-8">
<title>ISO 27001 &amp; NIS2 Gap Report - $($Summary.Organization)</title>
<style>
  body { font-family: Segoe UI, Arial, sans-serif; margin: 32px; background: #f8fafc; color: #0f172a; }
  .kpi { display: flex; gap: 16px; margin: 20px 0; flex-wrap: wrap; }
  .card { background: #fff; border: 1px solid #e2e8f0; border-radius: 10px; padding: 16px 22px; min-width: 180px; }
  .val { font-size: 28px; font-weight: 700; color: #1d4ed8; }
  table { width: 100%; border-collapse: collapse; background: #fff; border-radius: 8px; overflow: hidden; }
  th, td { padding: 10px 12px; border-bottom: 1px solid #e2e8f0; text-align: left; font-size: 14px; }
  th { background: #0f172a; color: #fff; }
</style>
</head>
<body>
  <h1>ISO 27001:2022 &amp; NIS2 Gap Assessment</h1>
  <p><b>Organization:</b> $($Summary.Organization) | <b>Assessor:</b> $($Summary.Assessor) | <b>Date:</b> $($Summary.AssessmentDate)</p>
  <div class="kpi">
    <div class="card"><div>Overall Compliance</div><div class="val">$($Summary.OverallCompliancePct)%</div></div>
    <div class="card"><div>Compliant Controls</div><div class="val">$($Summary.CompliantCount) / $($Summary.TotalControls)</div></div>
    <div class="card"><div>Critical Gaps (&le;1)</div><div class="val" style="color:#dc2626">$($Summary.CriticalGapCount)</div></div>
  </div>
  <table>
    <thead><tr><th>ID</th><th>Domain</th><th>Control</th><th>NIS2 Article 21</th><th>Status</th><th>Remediation</th></tr></thead>
    <tbody>$rows</tbody>
  </table>
</body>
</html>
"@
    $html | Set-Content -Path $htmlPath -Encoding UTF8

    return @{
        Json = $jsonPath
        Markdown = $mdPath
        Html = $htmlPath
    }
}

if ($MyInvocation.InvocationName -ne ".") {
    $catalog = Get-Content -Path $CatalogPath -Raw | ConvertFrom-Json
    $assessment = Get-Content -Path $AssessmentPath -Raw | ConvertFrom-Json
    $summary = Get-ComplianceSummary -Catalog $catalog -Assessment $assessment
    $paths = Export-Reports -Summary $summary -TargetDir $OutputDir
    Write-Output "Assessment complete for $($summary.Organization): $($summary.OverallCompliancePct)% compliance ($($summary.CriticalGapCount) critical gaps)."
    Write-Output "Reports generated: $($paths.Markdown), $($paths.Html), $($paths.Json)"
}
