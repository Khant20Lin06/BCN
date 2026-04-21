param(
    [Parameter(Mandatory = $true)]
    [string]$KeystorePath,

    [string]$KeyAlias,
    [string]$StorePassword,
    [string]$KeyPassword,
    [string]$OutputFile,
    [switch]$ToClipboard
)

$resolvedPath = Resolve-Path -Path $KeystorePath -ErrorAction Stop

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

    return $null
}

function Test-KeystoreCredentials {
    param(
        [string]$KeytoolPath,
        [string]$Path,
        [string]$Alias,
        [string]$StorePass
    )

    if (-not $KeytoolPath -or -not $Alias -or -not $StorePass) {
        return
    }

    $listOutput = & $KeytoolPath -list -v -keystore $Path -storepass $StorePass -alias $Alias 2>&1
    if ($LASTEXITCODE -ne 0) {
        throw "Keystore validation failed. Check the keystore path, alias, and password.`n$listOutput"
    }

    $fullListOutput = & $KeytoolPath -list -v -keystore $Path -storepass $StorePass 2>&1
    $keystoreType = $null
    foreach ($line in $fullListOutput) {
        if ($line -match "^Keystore type:\s*(.+)$") {
            $keystoreType = $Matches[1].Trim()
            break
        }
    }

    return $keystoreType
}

$keytoolPath = Get-KeytoolPath
$keystoreType = Test-KeystoreCredentials -KeytoolPath $keytoolPath -Path $resolvedPath -Alias $KeyAlias -StorePass $StorePassword

$keystoreBytes = [System.IO.File]::ReadAllBytes($resolvedPath)
$keystoreBase64 = [System.Convert]::ToBase64String($keystoreBytes)

$lines = @(
    "ANDROID_KEYSTORE_BASE64=$keystoreBase64"
)

if ($StorePassword) {
    $lines += "ANDROID_KEYSTORE_PASSWORD=$StorePassword"
}

if ($KeyAlias) {
    $lines += "ANDROID_KEY_ALIAS=$KeyAlias"
}

if ($KeyPassword) {
    $effectiveKeyPassword = $KeyPassword
    if ($keystoreType -eq "PKCS12" -and $StorePassword) {
        $effectiveKeyPassword = $StorePassword
        if ($KeyPassword -ne $StorePassword) {
            Write-Warning "PKCS12 keystores use the store password for the key password. Writing ANDROID_KEY_PASSWORD with the store password."
        }
    }

    $lines += "ANDROID_KEY_PASSWORD=$effectiveKeyPassword"
}

$output = $lines -join [Environment]::NewLine

if ($OutputFile) {
    Set-Content -Path $OutputFile -Value $output -Encoding ascii
    Write-Host "Secrets template written to $OutputFile"
}

if ($ToClipboard) {
    Set-Clipboard -Value $output
    Write-Host "Secrets template copied to clipboard."
}

if (-not $OutputFile -and -not $ToClipboard) {
    Write-Output $output
}
