$ErrorActionPreference = 'Stop'
$root = $PSScriptRoot
$target = Join-Path $root 'target'
$lib = Join-Path $target 'lib'
$native = Join-Path $target 'native'
$classes = Join-Path $target 'classes'
New-Item -ItemType Directory -Force $lib,$native,$classes | Out-Null
function Get-VerifiedDependency($url,$path,$sha) {
 if (!(Test-Path -LiteralPath $path) -or (Get-FileHash -LiteralPath $path -Algorithm SHA256).Hash -ne $sha) {
  Invoke-WebRequest -UseBasicParsing -Uri $url -OutFile $path
 }
 if ((Get-FileHash -LiteralPath $path -Algorithm SHA256).Hash -ne $sha) { throw "Checksum mismatch: $path" }
}
Get-VerifiedDependency 'https://repo.maven.apache.org/maven2/com/formdev/flatlaf/3.5.4/flatlaf-3.5.4.jar' (Join-Path $lib 'flatlaf-3.5.4.jar') '3C34B6AEB2F170A954C4358647EB43B68B447A2C351FF311072F7157A5D4E2FE'
Get-VerifiedDependency 'https://repo.maven.apache.org/maven2/com/microsoft/sqlserver/mssql-jdbc/13.4.0.jre11/mssql-jdbc-13.4.0.jre11.jar' (Join-Path $lib 'mssql-jdbc.jar') 'E36F5237C1267983E5B88DC2169F6B9D7E50ECEEC6DC1CA31018E3877E14AF66'
Get-VerifiedDependency 'https://repo.maven.apache.org/maven2/com/microsoft/sqlserver/mssql-jdbc_auth/13.4.0.x64/mssql-jdbc_auth-13.4.0.x64.dll' (Join-Path $native 'mssql-jdbc_auth-13.4.0.x64.dll') '759D0D189B5A8D1AE21A32B10C1D2FFD476C22476FF0705CE758D8E4BE860C81'
$jdk = $null
if ($env:JAVA_HOME -and (Test-Path (Join-Path $env:JAVA_HOME 'bin/javac.exe'))) { $jdk = $env:JAVA_HOME }
if (!$jdk) {
 $candidate = Get-ChildItem 'C:/Program Files/Java' -Directory -Filter 'jdk-*' -ErrorAction SilentlyContinue | Where-Object { Test-Path (Join-Path $_.FullName 'bin/javac.exe') } | Sort-Object LastWriteTime -Descending | Select-Object -First 1
 if ($candidate) { $jdk = $candidate.FullName }
}
if (!$jdk) { $jdk = Split-Path (Split-Path (Get-Command javac -ErrorAction Stop).Source -Parent) -Parent }
$files = Get-ChildItem (Join-Path $root 'src/main/java') -Recurse -Filter '*.java' | ForEach-Object FullName
& (Join-Path $jdk 'bin/javac.exe') --release 17 -encoding UTF-8 -cp "$lib/*" -d $classes $files
if ($LASTEXITCODE -ne 0) { throw 'Java compilation failed' }
Set-Content -Encoding utf8 (Join-Path $target 'jdk-path.txt') $jdk
Write-Output 'Build complete.'
