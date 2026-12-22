$ErrorActionPreference='Stop'
$source='lpc:.\SQLEXPRESS'
$main='lpc:.\SQLEXPRESS01'
$chien=(Resolve-Path (Join-Path $PSScriptRoot '..')).Path
$designCandidates = @(
    (Join-Path (Split-Path $chien -Parent) 'database-design'),
    (Join-Path (Split-Path $chien -Parent) 'Ban_Diep')
)
$diep = $designCandidates | Where-Object { Test-Path -LiteralPath (Join-Path $_ '01_cau_truc.sql') } | Select-Object -First 1
if (!$diep) { throw 'Không tìm thấy database-design hoặc Ban_Diep chứa 01_cau_truc.sql.' }
function Open-TestSession($instance,$catalog='master'){
    $c=[System.Data.SqlClient.SqlConnection]::new("Server=$instance;Database=$catalog;Integrated Security=true;Pooling=false;TrustServerCertificate=true;Connect Timeout=6")
    $c.Open()
    $c
}
function New-TestCommand($c,$sql){
    $cmd=$c.CreateCommand()
    $cmd.CommandTimeout=90
    $cmd.CommandText=$sql
    $cmd
}
function Invoke-TestBatch($c,[string]$sql){
    foreach($batch in [regex]::Split($sql,'(?im)^\s*GO\s*(?:--[^\r\n]*)?\r?$')){
        if($batch.Trim()){[void](New-TestCommand $c $batch).ExecuteNonQuery()}
    }
}
function Get-TestScalar($c,$sql){(New-TestCommand $c $sql).ExecuteScalar()}
function Get-TestSnapshot($c){
    # Dữ liệu theo khóa chính, kể cả NULL, để đối chiếu từng cột của 19 bảng.
    $tables=(Get-TestScalar $c @'
SELECT STRING_AGG(CONVERT(nvarchar(max),full_name+'|'+keys_),';') WITHIN GROUP(ORDER BY full_name)
FROM (
 SELECT QUOTENAME(SCHEMA_NAME(t.schema_id))+'.'+QUOTENAME(t.name) AS full_name,
 STRING_AGG(QUOTENAME(c.name),',') WITHIN GROUP(ORDER BY ic.key_ordinal) AS keys_
 FROM sys.tables t JOIN sys.indexes i ON i.object_id=t.object_id AND i.is_primary_key=1
 JOIN sys.index_columns ic ON ic.object_id=i.object_id AND ic.index_id=i.index_id
 JOIN sys.columns c ON c.object_id=t.object_id AND c.column_id=ic.column_id
 WHERE t.is_ms_shipped=0 GROUP BY t.schema_id,t.name
) s
'@).Split(';')
    if($tables.Count -ne 19){throw 'Cần đủ 18 bảng nghiệp vụ và ActorMap.'}
    $data=@{}
    foreach($row in $tables){
        $table,$order=$row.Split('|')
        $data[$table]=Get-TestScalar $c "SELECT (SELECT * FROM $table ORDER BY $order FOR JSON PATH, INCLUDE_NULL_VALUES)"
    }
    $data['constraints']=Get-TestScalar $c @'
SELECT (SELECT name,type,parent_object_id,OBJECT_DEFINITION(object_id) AS def
FROM sys.objects WHERE type IN ('C','D','F','PK','UQ') AND is_ms_shipped=0
ORDER BY object_id FOR JSON PATH, INCLUDE_NULL_VALUES)
'@
    $data['keys']=Get-TestScalar $c "SELECT (SELECT * FROM sys.foreign_key_columns ORDER BY constraint_object_id,constraint_column_id FOR JSON PATH)"
    $data['indexes']=Get-TestScalar $c "SELECT (SELECT i.name,i.is_unique,i.is_disabled,i.filter_definition,k.* FROM sys.index_columns k JOIN sys.indexes i ON k.object_id=i.object_id AND k.index_id=i.index_id JOIN sys.tables t ON t.object_id=i.object_id WHERE t.is_ms_shipped=0 ORDER BY i.object_id,i.index_id,k.index_column_id FOR JSON PATH)"
    $data['modules']=Get-TestScalar $c "SELECT (SELECT object_id,definition FROM sys.sql_modules ORDER BY object_id FOR JSON PATH)"
    $data
}

