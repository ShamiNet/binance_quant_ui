param([string]$Gradle = '')
$ErrorActionPreference = 'Stop'
$projectRoot = $PSScriptRoot
$signingFolder = Join-Path $env:LOCALAPPDATA 'Irtiqaa\AndroidSigning'
$keystore = Join-Path $signingFolder 'irtiqaa-release.p12'
$protectedPassword = Join-Path $signingFolder 'password.dpapi'
if (!(Test-Path -LiteralPath $signingFolder)) {
    New-Item -ItemType Directory -Path $signingFolder -Force | Out-Null
    $identity = [Security.Principal.WindowsIdentity]::GetCurrent().Name
    & icacls.exe $signingFolder /inheritance:r /grant:r "${identity}:(OI)(CI)F" 'SYSTEM:(OI)(CI)F' | Out-Null
    if ($LASTEXITCODE -ne 0) { throw 'Cannot secure Android signing directory.' }
}
if (!(Test-Path -LiteralPath $protectedPassword)) {
    if (Test-Path -LiteralPath $keystore) { throw 'Existing signing key has no password file; refusing to replace it.' }
    $generatedPassword = [Convert]::ToBase64String([Security.Cryptography.RandomNumberGenerator]::GetBytes(48))
    $generatedPassword | ConvertTo-SecureString -AsPlainText -Force | ConvertFrom-SecureString |
        Set-Content -LiteralPath $protectedPassword -Encoding ascii
    $generatedPassword = $null
}
$securePassword = (Get-Content -LiteralPath $protectedPassword -Raw).Trim() | ConvertTo-SecureString
$passwordPointer = [Runtime.InteropServices.Marshal]::SecureStringToBSTR($securePassword)
$previousJava = $env:JAVA_HOME
$previousSdk = $env:ANDROID_HOME
try {
    $env:IRTIQAA_SIGNING_PASSWORD = [Runtime.InteropServices.Marshal]::PtrToStringBSTR($passwordPointer)
    $env:IRTIQAA_KEYSTORE = $keystore
    if (!$env:JAVA_HOME) { $env:JAVA_HOME = 'C:\Program Files\Android\Android Studio\jbr' }
    if (!$env:ANDROID_HOME) { $env:ANDROID_HOME = Join-Path $env:LOCALAPPDATA 'Android\sdk' }
    if (!(Test-Path -LiteralPath $keystore)) {
        & (Join-Path $env:JAVA_HOME 'bin\keytool.exe') -genkeypair -storetype PKCS12 -keystore $keystore `
            -storepass:env IRTIQAA_SIGNING_PASSWORD -keypass:env IRTIQAA_SIGNING_PASSWORD `
            -alias irtiqaa-release -keyalg RSA -keysize 3072 -validity 10000 -dname 'CN=Irtiqaa Android, O=Irtiqaa'
        if ($LASTEXITCODE -ne 0) { throw 'Android signing key generation failed.' }
    }
    if (!$Gradle) {
        $Gradle = Get-ChildItem -LiteralPath (Join-Path $env:USERPROFILE '.gradle\wrapper\dists\gradle-8.14-all') `
            -Filter gradle.bat -Recurse | Select-Object -First 1 -ExpandProperty FullName
    }
    if (!$Gradle) { throw 'Install Gradle8.14 or pass -Gradle with its absolute path.' }
    & $Gradle -p $projectRoot --no-daemon assembleRelease lintRelease
    if ($LASTEXITCODE -ne 0) { throw 'Android release build or lint failed.' }
} finally {
    [Runtime.InteropServices.Marshal]::ZeroFreeBSTR($passwordPointer)
    Remove-Item Env:IRTIQAA_SIGNING_PASSWORD -ErrorAction SilentlyContinue
    Remove-Item Env:IRTIQAA_KEYSTORE -ErrorAction SilentlyContinue
    $env:JAVA_HOME = $previousJava
    $env:ANDROID_HOME = $previousSdk
}
