param([switch]$Live)
$ErrorActionPreference='Stop'
& (Join-Path $PSScriptRoot 'Build.ps1')
$target=Join-Path $PSScriptRoot 'target'
$jdk=(Get-Content (Join-Path $target 'jdk-path.txt') -Raw).Trim()
$cp=(Join-Path $target 'classes')+';'+(Join-Path $target 'lib/*')
$tests=Get-ChildItem (Join-Path $PSScriptRoot 'src/test/java') -Recurse -Filter '*.java' | ForEach-Object FullName
& (Join-Path $jdk 'bin/javac.exe') --release 17 -encoding UTF-8 -cp $cp -d (Join-Path $target 'classes') $tests
if($LASTEXITCODE -ne 0){throw 'Test compilation failed'}
$native=Join-Path $target 'native'
function Invoke-JavaTest($class) {
 & (Join-Path $jdk 'bin/java.exe') --enable-native-access=ALL-UNNAMED "-Djava.library.path=$native" '-Djava.awt.headless=true' -cp $cp $class
 if($LASTEXITCODE -ne 0){throw "$class failed"}
}
Invoke-JavaTest 'ui.UiSelfTest'
$env:RENTAL_DB_URL='jdbc:sqlserver://localhost:1433;databaseName=QuanLyNhaTro_DemoBanGiao;integratedSecurity=true;encrypt=true;trustServerCertificate=true;loginTimeout=5'
Invoke-JavaTest 'backend.SwingSmokeTest'
if($Live) {
 $env:RENTAL_DB_URL='jdbc:sqlserver://localhost:1433;databaseName=QuanLyNhaTro_E2E_20261222;integratedSecurity=true;encrypt=true;trustServerCertificate=true;loginTimeout=5'
 Invoke-JavaTest 'backend.LiveE2ETest'
}
