. "$PSScriptRoot/../13_Sao_luu_phuc_hoi/Helpers.ps1"
$db='Chien17_'+[guid]::NewGuid().ToString('N')
$made=$false
$results=@{}
$testRoot=Join-Path $chien '11_tests'
$files=@(Get-ChildItem $testRoot -Recurse -Filter *.sql | Sort-Object FullName)
if($files.Count -ne 43){throw "Expected 43 SQL files, found $($files.Count)"}
$c=Open-TestSession $main
try{
 Invoke-TestBatch $c "CREATE DATABASE [$db]"
 $made=$true
 $c.ChangeDatabase($db)
 foreach($f in "$diep/01_cau_truc.sql","$diep/02_bo_sung.sql","$diep/05_du_lieu_mau.sql","$chien/03_views.sql","$chien/04_functions.sql","$chien/05_triggers.sql","$chien/06_stored_procedures.sql","$chien/08_indexes.sql","$chien/09_permissions.sql"){
  Invoke-TestBatch $c ((Get-Content $f -Raw -Encoding UTF8).Replace('QuanLyChuoiNhaTro',$db))
 }
 foreach($file in $files){
  $sql=(Get-Content $file.FullName -Raw -Encoding UTF8).Replace('QuanLyChuoiNhaTro',$db)
  $session=Open-TestSession $main $db
  try{
   foreach($batch in [regex]::Split($sql,'(?im)^\s*GO\s*(?:--[^\r\n]*)?\r?$')){
    if(!$batch.Trim()){continue}
    $r=(New-TestCommand $session $batch).ExecuteReader()
    try{do{
     $cols=for($i=0;$i -lt $r.FieldCount;$i++){$r.GetName($i)}
     if($cols -contains 'Bai' -and $cols -contains 'KetQua'){
      while($r.Read()){
       $id=[int]$r['Bai']
       if($results.ContainsKey($id) -or $id -lt 1 -or $id -gt 205){throw "Unexpected ID $id"}
       $results[$id]=[pscustomobject]@{Bai=$id;File=$file.Name;BaiThu=$r['BaiThu'];KetQua=$r['KetQua'];ChiTiet=if($r['KetQua'] -ne 'PASS'){($cols | ForEach-Object {[string]$r[$_]}) -join ' | '}}
      }
     }
    }while($r.NextResult())}finally{$r.Dispose()}
   }
   if((Get-TestScalar $session 'SELECT @@TRANCOUNT') -ne 0){throw 'Open transaction'}
  }catch{throw "$($file.Name) $($_.Exception.Message)"}finally{$session.Dispose()}
 }
}finally{
 try{if($made -and $db -match '^Chien17_[0-9a-f]{32}$'){$c.ChangeDatabase('master');Invoke-TestBatch $c "DROP DATABASE [$db]"}}finally{$c.Dispose()}
}
$ordered=$results.Values | Sort-Object Bai
$ordered | Export-Csv "$PSScriptRoot/SQL_001_205.csv" -Encoding UTF8 -NoTypeInformation
$failed=@($ordered | Where-Object KetQua -ne 'PASS')
$missing=@(1..205 | Where-Object {!$results.ContainsKey($_)})
"SQL count $($results.Count), failures $($failed.Count), missing $missing"
$failed | ForEach-Object {$_.ChiTiet}
if($failed.Count -or $missing.Count){throw 'Check SQL_001_205.csv'}
$log=@(& "$chien/10_Dong_thoi/Run-Step10.ps1" | Tee-Object -FilePath "$PSScriptRoot/T01_T12.txt")
$log
foreach($i in 1..12){
 $pattern='^T{0:00} PASS ' -f $i
 if(@($log -match $pattern).Count -ne 1){throw "Check T$i"}
}
