param([switch]$DemoDatabase,[switch]$DemoMemory)
$ErrorActionPreference='Stop'
& (Join-Path $PSScriptRoot 'Build.ps1')
$target=Join-Path $PSScriptRoot 'target'
$jdk=(Get-Content (Join-Path $target 'jdk-path.txt') -Raw).Trim()
if ($DemoDatabase) {
 $env:RENTAL_DB_URL='jdbc:sqlserver://localhost:1433;databaseName=QuanLyNhaTro_DemoBanGiao;integratedSecurity=true;encrypt=true;trustServerCertificate=true;loginTimeout=5'
 $env:RENTAL_DEMO_LOGIN_HINT='1'
} else {
 Remove-Item Env:RENTAL_DEMO_LOGIN_HINT -ErrorAction SilentlyContinue
}
$cp=(Join-Path $target 'classes')+';'+(Join-Path $target 'lib/*')
$native=Join-Path $target 'native'
if ($DemoMemory) { & (Join-Path $jdk 'bin/java.exe') --enable-native-access=ALL-UNNAMED "-Djava.library.path=$native" -cp $cp Main --demo }
else { & (Join-Path $jdk 'bin/java.exe') --enable-native-access=ALL-UNNAMED "-Djava.library.path=$native" -cp $cp Main }
exit $LASTEXITCODE
