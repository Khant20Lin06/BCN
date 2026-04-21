param(
    [string]$OutputPath = ".\android\app\release-keystore.jks",
    [string]$KeyAlias = "release",
    [Parameter(Mandatory = $true)]
    [string]$StorePassword,
    [Parameter(Mandatory = $true)]
    [string]$KeyPassword,
    [string]$DName = "CN=BCN Mobile, OU=Engineering, O=BCN Trading, L=Yangon, ST=Yangon, C=MM",
    [int]$ValidityDays = 9125
)

function Get-KeytoolPath {
    $candidates = @(
        "C:\Program Files\Java\jdk-17\bin\keytool.exe",
        "C:\Program Files\Android\Android Studio\jbr\bin\keytool.exe"
    )

    foreach ($candidate in $candidates) {
        if (Test-Path -Path $candidate) {
            return $candidate
        }
    }

    $command = Get-Command keytool.exe -ErrorAction SilentlyContinue
    if ($command) {
        return $command.Source
    }

    throw "Unable to find keytool.exe. Install JDK 17 or Android Studio and try again."
}

$keytoolPath = Get-KeytoolPath
$resolvedOutput = [System.IO.Path]::GetFullPath((Join-Path (Get-Location) $OutputPath))
$outputDirectory = Split-Path -Path $resolvedOutput -Parent

if (-not (Test-Path -Path $outputDirectory)) {
    New-Item -ItemType Directory -Path $outputDirectory -Force | Out-Null
}

if (Test-Path -Path $resolvedOutput) {
    throw "Keystore already exists at '$resolvedOutput'. Delete it first or choose a different -OutputPath."
}

& $keytoolPath `
    -genkeypair `
    -v `
    -storetype PKCS12 `
    -keystore $resolvedOutput `
    -alias $KeyAlias `
    -keyalg RSA `
    -keysize 2048 `
    -validity $ValidityDays `
    -storepass $StorePassword `
    -keypass $KeyPassword `
    -dname $DName

if ($LASTEXITCODE -ne 0) {
    throw "Failed to create the release keystore."
}

Write-Host "Release keystore created: $resolvedOutput"
Write-Host "Alias: $KeyAlias"
