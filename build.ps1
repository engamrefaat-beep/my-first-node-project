$ErrorActionPreference = "Stop"

if (Test-Path "dist") {
    Remove-Item "dist" -Recurse -Force
}

New-Item -ItemType Directory -Path "dist" | Out-Null

Copy-Item "index.html", "style.css", "script.js" -Destination "dist"

Write-Host "Clean Build completed successfully!"