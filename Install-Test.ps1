param([string]$Server='.\SQLEXPRESS')
$ErrorActionPreference='Stop'
$root=$PSScriptRoot
$db='QuanLyNhaTro_E2E_20261222'
$sqlcmd=(Get-Command sqlcmd -ErrorAction Stop).Source
& $sqlcmd -S $Server -E -C -b -Q "IF DB_ID(N'$db') IS NOT NULL THROW 51000,N'Database already exists. Run Run.ps1 -DemoDatabase to use it.',1;"
if ($LASTEXITCODE -ne 0) { throw 'Database already exists or SQL Server unavailable.' }
$tmp=Join-Path $root 'target/sql-install'
New-Item -ItemType Directory -Force $tmp | Out-Null
$files=@('database-design/01_cau_truc.sql','database-design/02_bo_sung.sql','database-design/05_du_lieu_mau.sql','database-programming/03_views.sql','database-programming/04_functions.sql','database-programming/05_triggers.sql','database-programming/06_stored_procedures.sql','database-programming/08_indexes.sql','database-programming/09_permissions.sql')
foreach($f in $files) {
 $dest=Join-Path $tmp ([IO.Path]::GetFileName($f))
 (Get-Content -Raw -Encoding utf8 (Join-Path $root $f)).Replace('QuanLyChuoiNhaTro',$db) | Set-Content -Encoding utf8 $dest
 $catalog=if($f -eq $files[0]){'master'}else{$db}
 & $sqlcmd -S $Server -E -C -I -d $catalog -b -f 65001 -i $dest
 if ($LASTEXITCODE -ne 0) { throw "Install failed at $f. Inspect the newly created demo database before retrying." }
}
Write-Output 'E2E test database installed.'
