$ErrorActionPreference='Stop'
$output=Join-Path $PSScriptRoot 'Ket_qua_50k'
New-Item -ItemType Directory -Force $output | Out-Null
$chien=(Resolve-Path (Join-Path $PSScriptRoot '..')).Path
$designCandidates = @(
    (Join-Path (Split-Path $chien -Parent) 'database-design'),
    (Join-Path (Split-Path $chien -Parent) 'Ban_Diep')
)
$diep = $designCandidates | Where-Object { Test-Path -LiteralPath (Join-Path $_ '01_cau_truc.sql') } | Select-Object -First 1
if (!$diep) { throw 'Không tìm thấy database-design hoặc Ban_Diep chứa 01_cau_truc.sql.' }
$db='ChienPerf_'+[guid]::NewGuid().ToString('N')
$c=[Data.SqlClient.SqlConnection]::new('Server=lpc:.\SQLEXPRESS01;Database=master;Integrated Security=true;Pooling=false;TrustServerCertificate=true')
function New-BenchCommand($sql){
 $cmd=$c.CreateCommand()
 $cmd.CommandTimeout=240
 $cmd.CommandText=$sql
 $cmd
}
function Invoke-BenchSql($sql){
 foreach($batch in [regex]::Split($sql,'(?im)^\s*GO\s*(?:--[^\r\n]*)?\r?$')){
  if($batch.Trim()){[void](New-BenchCommand $batch).ExecuteNonQuery()}
 }
}
function Read-BenchScript($file){
 $body=(Get-Content $(if ([IO.Path]::IsPathRooted($file)) { $file } else { Join-Path $PSScriptRoot $file }) -Raw -Encoding UTF8).Replace('QuanLyChuoiNhaTro',$db)
 foreach($match in [regex]::Matches($body,'(?im)^\s*USE\s+\[?([A-Za-z0-9_]+)\]?\s*;')){
  if($match.Groups[1].Value -ne $db){throw 'Sai CSDL'}
 }
 $body
}
$created=$false
$rows=@()
$checks=@{}
try{
 $c.Open()
 Invoke-BenchSql "CREATE DATABASE [$db]"
 $created=$true
 $c.ChangeDatabase($db)
 foreach($f in '01_cau_truc','02_bo_sung'){Invoke-BenchSql (Read-BenchScript (Join-Path $diep "$f.sql"))}
 $seed=Read-BenchScript (Join-Path $diep '05_du_lieu_mau.sql')
 # 50.000 hop dong, moi hop dong lay mot ky trong 20 thang.
 $seed=$seed.Replace("'DEMO',3,30,50,24,5","'DEMO',100,50001,100000,50000,20").Replace('c.n,e.n)','c.n,e.n,f.n,g.n)').Replace('d e ORDER BY','d e CROSS JOIN d f CROSS JOIN d g ORDER BY')
 $seed=$seed.Replace('WHERE nums.n<=@m','WHERE nums.n=@m-((c.id-1)%@m)').Replace('@c*@m','@c')
 if(!$seed.Contains('WHERE nums.n=@m-')){throw 'Check seed'}
 Invoke-BenchSql $seed
 foreach($t in 'contracts','invoices','payments','meter_readings'){
  $n=(New-BenchCommand "SELECT COUNT(*) FROM dbo.$t").ExecuteScalar()
  "$t $n"
  if($t -eq 'payments') {
   if($n -le 0){throw $t}
  } elseif($n -ne 50000){throw $t}
  Invoke-BenchSql "UPDATE STATISTICS dbo.$t WITH FULLSCAN"
 }
 $files=@(Get-ChildItem $PSScriptRoot -Filter '8.*.sql' | Sort-Object Name)
 if($files.Count -ne 4){throw 'Missing queries'}
 foreach($phase in 'Before','After'){
  if($phase -eq 'After'){Invoke-BenchSql (Read-BenchScript '../08_indexes.sql')}
  foreach($file in $files){
   $id=$file.BaseName.Substring(0,3)
   $tag="/*$db-$phase-$id*/"
   $sql=$tag+(Get-Content $file.FullName -Raw -Encoding UTF8).Trim()
   $r=(New-BenchCommand "SET STATISTICS XML ON; $sql").ExecuteReader()
   try{
    $result=[Data.DataTable]::new()
    $result.Load($r)
    if(!$r.Read()){throw 'Missing actual plan'}
    $plan=$r.GetString(0)
   }finally{$r.Dispose()}
   Invoke-BenchSql 'SET STATISTICS XML OFF'
   $keys=($result.Select('','id') | ForEach-Object { $_.ItemArray -join '|' }) -join '~'
   if(!$keys){throw 'Empty result'}
   if($phase -eq 'Before'){$checks[$id]=$keys}elseif($checks[$id] -cne $keys){throw "Mismatch $id"}
   [IO.File]::WriteAllText((Join-Path $output "$id-$phase.sqlplan"),$plan,[Text.Encoding]::Unicode)
   $cmd=New-BenchCommand $sql
   $stat=New-BenchCommand "SELECT TOP 1 last_logical_reads,last_worker_time,last_elapsed_time,last_rows FROM sys.dm_exec_query_stats q CROSS APPLY sys.dm_exec_sql_text(q.sql_handle) s WHERE s.text LIKE N'$tag%' ORDER BY last_execution_time DESC"
   for($i=-2;$i -le 11;$i++){
    [void]$cmd.ExecuteNonQuery()
    if($i -le 0){continue}
    $r=$stat.ExecuteReader()
    try{
     if(!$r.Read() -or $r[3] -ne $result.Rows.Count){throw "Missing stats $id"}
     $rows+=[pscustomobject]@{Test=$id;Phase=$phase;Run=$i;Rows=$r[3];Reads=$r[0];CPU_us=$r[1];Elapsed_us=$r[2]}
    }finally{$r.Dispose()}
   }
   "$phase $id $($rows[-1].Reads)"
  }
 }
 $rows | Export-Csv (Join-Path $output 'Measurements.csv') -NoTypeInformation -Encoding UTF8
}finally{
 try{
  if($created -and $db -match '^ChienPerf_[a-f0-9]{32}$'){
   $c.ChangeDatabase('master')
   Invoke-BenchSql "DROP DATABASE [$db]"
  }
 }finally{$c.Dispose()}
}
