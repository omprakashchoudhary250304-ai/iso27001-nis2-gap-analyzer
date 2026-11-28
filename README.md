# ISO 27001:2022 & EU NIS2 Compliance Gap Analyzer

A GRC (Governance, Risk & Compliance) assessment engine and interactive dashboard that maps **ISO/IEC 27001:2022 Annex A** controls to **EU NIS2 Directive (Article 21 & 23)** requirements, calculates weighted compliance maturity, and generates prioritized executive remediation reports.

## Key Features
- **Dual Framework Mapping:** Maps 10 high-impact ISO 27001:2022 controls directly to NIS2 risk-management & reporting obligations.
- **Weighted Maturity Scoring:** Evaluates controls on a 0–3 maturity scale (`Non-Compliant` → `Compliant`) weighted by risk criticality.
- **Automated Audit Exports:** Outputs structured **JSON**, **Markdown**, and **HTML** compliance reports.
- **Interactive Browser Dashboard:** Includes a standalone client-side HTML/JS dashboard (`web/index.html`) for live workshops and JSON export.

## Project Structure
```text
├── data/
│   ├── controls_iso27001_nis2.json   # ISO 27001:2022 <-> NIS2 control catalog
│   └── sample_assessment.json        # Example organization maturity responses
├── src/
│   └── Analyze-ComplianceGap.ps1     # Weighted scoring & report generator
├── tests/
│   └── Test-ComplianceGap.ps1        # Automated unit & report tests
└── web/
    └── index.html                    # Interactive browser GRC dashboard
```

## Quick Start
Run the analyzer on the sample assessment:
```powershell
powershell -ExecutionPolicy Bypass -File .\src\Analyze-ComplianceGap.ps1
```
Run automated tests:
```powershell
powershell -ExecutionPolicy Bypass -File .\tests\Test-ComplianceGap.ps1
```

## Author
**Omprakash Choudhary** — MSc Cybersecurity Management @ ECE Paris
