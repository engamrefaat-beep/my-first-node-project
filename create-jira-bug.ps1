
$reportPath = Join-Path $PSScriptRoot "test-results.json"

if (-not (Test-Path $reportPath)) {
    throw "Playwright JSON report was not found: $reportPath"
}

$report = Get-Content $reportPath -Raw | ConvertFrom-Json
$failedTests = [System.Collections.Generic.List[object]]::new()

function Find-FailedTests($suites, $parentTitle = "") {
    foreach ($suite in $suites) {
        $suiteTitle = if ($parentTitle) {
            "$parentTitle > $($suite.title)"
        } else {
            $suite.title
        }

        foreach ($spec in $suite.specs) {
            foreach ($test in $spec.tests) {
                if ($test.status -eq "unexpected") {
                    $lastResult = $test.results | Select-Object -Last 1
                    $errorMessage = ""

                    if ($lastResult.error.message) {
                        $errorMessage = $lastResult.error.message
                    }

                    $failedTests.Add([PSCustomObject]@{
                        Name  = "$suiteTitle > $($spec.title)"
                        Error = $errorMessage
                    })
                }
            }
        }

        if ($suite.suites) {
            Find-FailedTests $suite.suites $suiteTitle
        }
    }
}

Find-FailedTests $report.suites

if ($failedTests.Count -eq 0) {
    Write-Host "No failed tests found. No Jira Bug will be created."
    exit 0
}

Write-Host "Found $($failedTests.Count) failed test(s)."

$descriptionText = "Playwright detected $($failedTests.Count) failed test(s).`n`n"

foreach ($test in $failedTests) {
    $descriptionText += "FAILED TEST: $($test.Name)`n"
    $descriptionText += "ERROR: $($test.Error)`n"
    $descriptionText += "--------------------------------`n"
}

$descriptionText += "`nGitHub Actions run: $env:GITHUB_RUN_URL"

$description = @{
    type = "doc"
    version = 1
    content = @(
        @{
            type = "paragraph"
            content = @(
                @{
                    type = "text"
                    text = $descriptionText
                }
            )
        }
    )
}

$auth = [Convert]::ToBase64String(
    [Text.Encoding]::ASCII.GetBytes(
        "$($env:JIRA_EMAIL):$($env:JIRA_API_TOKEN)"
    )
)

$headers = @{
    Authorization = "Basic $auth"
    Accept = "application/json"
}

$payload = @{
    fields = @{
        project = @{ key = "CALC" }
        summary = "Automated Playwright test failures - $($failedTests.Count) test(s)"
        issuetype = @{ name = "Bug" }
        description = $description
        labels = @("automated-test", "playwright")
    }
}

# Local test mode: do not send anything to Jira
if ($env:JIRA_DRY_RUN -eq "true") {
    Write-Host "`n=== DRY RUN: Jira Bug Preview ==="
    Write-Host "Summary: $($payload.fields.summary)"
    Write-Host "Project: $($payload.fields.project.key)"
    Write-Host "Issue Type: $($payload.fields.issuetype.name)"
    Write-Host "`nDescription:"
    Write-Host $descriptionText
    Write-Host "`nNo issue was sent to Jira."
    exit 0
}


$body = ConvertTo-Json -InputObject $payload -Depth 20 -Compress

Write-Host "Validating Jira JSON payload..."

try {
    $null = $body | ConvertFrom-Json -ErrorAction Stop
    Write-Host "JSON validation passed."
}
catch {
    throw "Invalid JSON payload: $($_.Exception.Message)"
}


try {
    
$bodyBytes = [System.Text.Encoding]::UTF8.GetBytes($body)

$response = Invoke-RestMethod `
    -Uri "$($env:JIRA_BASE_URL)/rest/api/3/issue" `
    -Method Post `
    -Headers $headers `
    -ContentType "application/json; charset=utf-8" `
    -Body $bodyBytes `
    -ErrorAction Stop


    if (-not $response.key) {
        throw "Jira did not return an issue key."
    }

    Write-Host "Jira Bug created successfully: $($response.key)"
}


catch {
    Write-Host "===== JIRA ERROR DIAGNOSTICS ====="

    Write-Host "Exception:"
    Write-Host $_.Exception.Message

    Write-Host "Error Details:"
    Write-Host $_.ErrorDetails.Message

    if ($_.Exception.Response) {
        Write-Host "HTTP Status:"
        Write-Host ([int]$_.Exception.Response.StatusCode)

        Write-Host "Response Headers:"
        Write-Host $_.Exception.Response.Headers
    }

    Write-Host "Full Error:"
    $_ | Format-List * -Force | Out-String | Write-Host

    exit 1
}
