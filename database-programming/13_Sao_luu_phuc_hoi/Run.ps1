param([ValidateSet('All','Demo','Main')]$Mode='All')
. "$PSScriptRoot/Helpers.ps1"
function Read-Step($f){Get-Content "$PSScriptRoot/$f.sql" -Raw -Encoding UTF8}
function Get-State13($conn){
 if($null -ne (Get-TestScalar $conn (Read-Step '04_Test'))){throw 'DBCC returned errors'}
 $state=Get-TestSnapshot $conn
 $state['permissions']=Get-TestScalar $conn "SELECT (SELECT * FROM sys.database_permissions ORDER BY class,major_id,minor_id,grantee_principal_id,grantor_principal_id,type FOR JSON PATH)"
 $state['members']=Get-TestScalar $conn "SELECT (SELECT * FROM sys.database_role_members ORDER BY role_principal_id,member_principal_id FOR JSON PATH)"
 $state
}
function Start-Backup13([bool]$demo){
 $uid='Chien13_'+[guid]::NewGuid().ToString('N')
 $target=$uid+'_Restore'
 $db='QuanLyChuoiNhaTro'
 $server=$main
 $label='Main_2025'
 if($demo){$db=$uid;$server=$source;$label='Demo_2022'}
 $made=$false;$restored=$false;$scratch=$null;$dest=$null
 $src=Open-TestSession $server
 try{
  if($demo){
   Invoke-TestBatch $src "CREATE DATABASE [$db]"
   $made=$true
  }
  $src.ChangeDatabase($db)
  if($demo){
   foreach($f in "$diep/01_cau_truc.sql","$diep/02_bo_sung.sql","$diep/05_du_lieu_mau.sql","$chien/03_views.sql","$chien/04_functions.sql","$chien/05_triggers.sql","$chien/06_stored_procedures.sql","$chien/08_indexes.sql","$chien/09_permissions.sql"){
    Invoke-TestBatch $src ((Get-Content $f -Raw -Encoding UTF8).Replace('QuanLyChuoiNhaTro',$db))
   }
  }
  $before=Get-State13 $src
  $dest=Open-TestSession $main
  $scratch=(New-Item -ItemType Directory -Path (Join-Path $PSScriptRoot $uid)).FullName
  $tmp=Join-Path $scratch 'copy.bak'
  $acl=Get-Acl -LiteralPath $scratch
  $acl.AddAccessRule([Security.AccessControl.FileSystemAccessRule]::new(('NT SERVICE\MSSQL$'+$server.Split('\')[-1]),'Modify','ContainerInherit,ObjectInherit','None','Allow'))
  if($demo){$acl.AddAccessRule([Security.AccessControl.FileSystemAccessRule]::new('NT SERVICE\MSSQL$SQLEXPRESS01','ReadAndExecute','ContainerInherit,ObjectInherit','None','Allow'))}
  Set-Acl -LiteralPath $scratch -AclObject $acl
  $file=$tmp.Replace("'","''")
  Invoke-TestBatch $src ((Read-Step '01_Backup').Replace('__SOURCE__',$db).Replace('__FILE__',$file))
  Invoke-TestBatch $dest ((Read-Step '02_Verify').Replace('__FILE__',$file))
  $base=Get-TestScalar $dest "SELECT CONVERT(nvarchar(4000),SERVERPROPERTY('InstanceDefaultDataPath'))"
  Invoke-TestBatch $dest ((Read-Step '03_Restore').Replace('__TARGET__',$target).Replace('__SOURCE__',$db).Replace('__FILE__',$file).Replace('__DATA__',(Join-Path $base "$target.mdf")).Replace('__LOG__',(Join-Path $base "$target.ldf")))
  $restored=$true
  $dest.ChangeDatabase($target)
  $after=Get-State13 $dest
  foreach($k in $before.Keys){if(![string]::Equals($before[$k],$after[$k],[StringComparison]::Ordinal)){throw "Mismatch $k"}}
  $totals=Get-TestScalar $dest "SELECT CONCAT('Invoices=',COUNT(*),', billed=',SUM(total_amount),', payments=',(SELECT SUM(amount) FROM dbo.payments),', deposits=',(SELECT SUM(deposit_amount) FROM dbo.contracts)) FROM dbo.invoices"
  $out=Join-Path $PSScriptRoot ("QuanLyChuoiNhaTro_"+$label+'_'+(Get-Date -Format yyyyMMdd_HHmmss))
  [IO.File]::Copy($tmp,"$out.bak",$false)
  $hash=(Get-FileHash "$out.bak").Hash
  if($hash -ne (Get-FileHash $tmp).Hash){throw 'Copy mismatch'}
  @("Source $server / $db","Restored $main / $target","PASS COPY_ONLY CHECKSUM VERIFYONLY RESTORE CHECKDB CHECKCONSTRAINTS","PASS 19 tables and all rows, constraints, keys, indexes, modules, permissions and role memberships",$totals,"SHA256 $hash") | Set-Content "$out.txt" -Encoding UTF8
  "$label PASS $totals"
 }finally{
  try{
   if($dest){
    try{if($restored -and $target -match '^Chien13_[a-f0-9]{32}_Restore$'){$dest.ChangeDatabase('master');Invoke-TestBatch $dest "DROP DATABASE [$target]"}}finally{$dest.Dispose()}
   }
  }finally{
   try{if($made -and $db -match '^Chien13_[a-f0-9]{32}$'){$src.ChangeDatabase('master');Invoke-TestBatch $src "DROP DATABASE [$db]"}}finally{
    $src.Dispose()
    if($scratch -and $scratch -eq (Join-Path $PSScriptRoot $uid)){
     if(Test-Path -LiteralPath $tmp){Remove-Item -LiteralPath $tmp}
     [IO.Directory]::Delete($scratch)
    }
   }
  }
 }
}
if($Mode -ne 'Main'){Start-Backup13 $true}
if($Mode -ne 'Demo'){Start-Backup13 $false}
