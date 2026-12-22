# Chạy một kịch bản bằng -Case T01 hoặc bỏ tham số để chạy tất cả.
[CmdletBinding()]
param([ValidatePattern('^(All|T0[1-9]|T1[0-2])$')][string]$Case='All')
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
function Test-Transfer($src,$db,$parts){
    $dest=Open-TestSession $main
    $other=$db+'_Restore'
    $files=@()
    $restored=$false
    try{
        $probe=$parts[1]
        Invoke-TestBatch $src $probe
        $before=Get-TestSnapshot $src
        $name=$db+'.bak'
        if($db -notmatch '^ChienT10_[a-f0-9]{32}$'){throw 'Sai tên DEMO'}
        $scratch=(New-Item -ItemType Directory -Path (Join-Path $PSScriptRoot $db) -ErrorAction Stop).FullName
        $files+=Join-Path $scratch $name
        $acl=Get-Acl -LiteralPath $scratch
        $acl.AddAccessRule([System.Security.AccessControl.FileSystemAccessRule]::new('NT SERVICE\MSSQL$SQLEXPRESS','Modify','ContainerInherit,ObjectInherit','None','Allow'))
        $acl.AddAccessRule([System.Security.AccessControl.FileSystemAccessRule]::new('NT SERVICE\MSSQL$SQLEXPRESS01','ReadAndExecute','ContainerInherit,ObjectInherit','None','Allow'))
        Set-Acl -LiteralPath $scratch -AclObject $acl
        $bak=$files[0].Replace("'","''")
        $path=Get-TestScalar $dest "SELECT CONVERT(nvarchar(4000),SERVERPROPERTY('InstanceDefaultDataPath'))"
        $mdf=Join-Path $path ($other+'.mdf')
        $ldf=Join-Path $path ($other+'_log.ldf')
        Invoke-TestBatch $src ($parts[2].Replace('__SOURCE__',$db).Replace('__FILE__',$bak))
        $restore=$parts[3].Replace('__TARGET__',$other).Replace('__SOURCE__',$db).Replace('__FILE__',$bak).Replace('__DATA__',$mdf).Replace('__LOG__',$ldf)
        Invoke-TestBatch $dest $restore
        $restored=$true
        $dest.ChangeDatabase($other)
        Invoke-TestBatch $dest $probe
        $after=Get-TestSnapshot $dest
        foreach($key in $before.Keys){
            if(-not [string]::Equals($before[$key],$after[$key],[StringComparison]::Ordinal)){throw "Lệch dữ liệu $key"}
        }
        'SQL 2022 -> 2025 | 18 + 1 bảng, khóa, chỉ mục, module và số liệu khớp'
    }finally{
        try{
            if($restored -and $other -match '^ChienT10_[a-f0-9]{32}_Restore$'){
                $dest.ChangeDatabase('master')
                Invoke-TestBatch $dest "DROP DATABASE [$other]"
            }
        }finally{
            $dest.Dispose()
            foreach($item in $files){
                if((Split-Path $item -Leaf) -eq ($db+'.bak') -and $db -match '^ChienT10_[a-f0-9]{32}$' -and (Test-Path -LiteralPath $item)){
                    Remove-Item -LiteralPath $item -ErrorAction Stop
                }
                if($scratch -eq (Join-Path $PSScriptRoot $db)){[IO.Directory]::Delete($scratch)}
            }
        }
    }
}
function Test-TwoSessions($a,$db,$parts){
    $b=Open-TestSession $main $db
    try{
        Invoke-TestBatch $a $parts[0]
        Invoke-TestBatch $a ("BEGIN TRANSACTION; "+$parts[1])
        $wanted=[int]$parts[2]
        $sid=Get-TestScalar $b 'SELECT @@SPID'
        $cmd=New-TestCommand $b $parts[3]
        $job=$cmd.ExecuteNonQueryAsync()
        $wait=$null
        for($i=0;$i -lt 100 -and !$job.IsCompleted;$i++){
            Start-Sleep -Milliseconds 50
            $wait=Get-TestScalar $a "SELECT wait_type FROM sys.dm_exec_requests WHERE session_id=$sid AND blocking_session_id=@@SPID AND wait_type LIKE 'LCK[_]%'"
            if($wait){break}
        }
        if(!$wait){throw 'Không ghi nhận B chờ khóa của A.'}
        Invoke-TestBatch $a 'COMMIT;'
        $actual=0
        try{[void]$job.GetAwaiter().GetResult()}catch{
            $actual=$_.Exception.GetBaseException().Number
            if($actual -ne $wanted){throw}
        }
        if($actual -ne $wanted){throw "Phiên B trả mã $actual thay vì $wanted"}
        if((Get-TestScalar $b 'SELECT @@TRANCOUNT') -ne 0){throw 'B còn giao dịch.'}
        Invoke-TestBatch $a $parts[4]
        "B chờ $wait, A COMMIT, B nhận $actual"
    }finally{
        if($a.State -eq 'Open'){Invoke-TestBatch $a 'IF @@TRANCOUNT>0 ROLLBACK;'}
        $b.Dispose()
    }
}
$run=if($Case -eq 'All'){1..12 | ForEach-Object {'T{0:00}' -f $_}}else{$Case.ToUpperInvariant()}
$bad=0
foreach($id in $run){
    $db='ChienT10_'+[guid]::NewGuid().ToString('N')
    $instance=if($id -eq 'T12'){$source}else{$main}
    $admin=$null;$session=$null;$created=$false
    try{
        $admin=Open-TestSession $instance
        Invoke-TestBatch $admin "CREATE DATABASE [$db]"
        $created=$true
        $session=Open-TestSession $instance $db
        $scripts=@("$diep/01_cau_truc.sql","$diep/02_bo_sung.sql","$diep/05_du_lieu_mau.sql",
            "$chien/03_views.sql","$chien/04_functions.sql","$chien/05_triggers.sql",
            "$chien/06_stored_procedures.sql","$chien/08_indexes.sql","$chien/09_permissions.sql")
        foreach($file in $scripts){
            $body=(Get-Content -LiteralPath $file -Encoding UTF8 -Raw).Replace('QuanLyChuoiNhaTro',$db)
            Invoke-TestBatch $session $body
        }
        $spec=Get-Content -Path "$PSScriptRoot/${id}_*.sql" -Encoding UTF8 -Raw
        Invoke-TestBatch $session "EXEC sys.sp_set_session_context @key=N'Test10',@value=1;"
        $info='SQL'
        if($id -eq 'T12'){
            $parts=[regex]::Split($spec,'(?m)^-- @(?:SNAPSHOT|BACKUP|RESTORE)\r?$')
            Invoke-TestBatch $session $parts[0]
            $info=Test-Transfer $session $db $parts
        }else{
            Invoke-TestBatch $session 'UPDATE dbo.staff_users SET is_active=1 WHERE id IN (1,2,3); UPDATE dbo.tenants SET is_portal_active=1 WHERE id IN (1,2);'
            $parts=[regex]::Split($spec,'(?m)^-- @(?:A|B (\d+)|CHECK)\r?$')
            if($parts.Count -eq 5){$info=Test-TwoSessions $session $db $parts}
            elseif($parts.Count -eq 1){Invoke-TestBatch $session $spec}
            else{throw 'Kiểm tra dấu phân cách hai phiên.'}
        }
        if((Get-TestScalar $session 'SELECT @@TRANCOUNT') -ne 0){throw 'Chưa đóng giao dịch.'}
        Write-Output "$id PASS | $info"
    }catch{
        $bad++
        Write-Output "$id FAIL | $($_.Exception.GetBaseException().Message) | $($_.ScriptStackTrace)"
    }finally{
        if($session){$session.Dispose()}
        if($admin){
            try{if($created -and $db -match '^ChienT10_[0-9a-f]{32}$'){Invoke-TestBatch $admin "DROP DATABASE [$db]"}}
            finally{$admin.Dispose()}
        }
    }
}
if($bad){throw "$bad kịch bản chưa đạt."}

