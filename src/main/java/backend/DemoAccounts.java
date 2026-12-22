package backend;

import java.sql.*;

/** Provision synthetic accounts only in the dedicated demonstration database. */
public final class DemoAccounts {
 public static void main(String[] args) throws Exception {
  try(var c=Db.open()) {
   try(var q=c.createStatement();var r=q.executeQuery("SELECT DB_NAME()")) {
    r.next(); if(!"QuanLyNhaTro_DemoBanGiao".equals(r.getString(1))) throw new IllegalStateException("Demo database required");
   }
   c.setAutoCommit(false);
   try {
    long branch;
    try(var q=c.createStatement();var r=q.executeQuery("SELECT TOP 1 id FROM dbo.branches WHERE is_active=1 ORDER BY id")) {
     if(!r.next()) throw new IllegalStateException("No branch"); branch=r.getLong(1);
    }
    String hash=Passwords.hash("Demo@2026!");
    for(String[] account:new String[][]{{"demo_admin","Chủ chuỗi Demo","ADMIN"},{"demo_manager","Quản lý Demo","MANAGER"},{"demo_staff","Nhân viên Demo","STAFF"}}) {
     long id;
     try(var q=c.prepareStatement("SELECT id FROM dbo.staff_users WHERE username=?")) {
      q.setString(1,account[0]);try(var r=q.executeQuery()){if(r.next()) throw new IllegalStateException("Demo account already exists: "+account[0]);}
     }
     try(var q=c.prepareStatement("INSERT dbo.staff_users(username,password_hash,full_name,role,is_active) OUTPUT INSERTED.id VALUES(?,?,?,?,1)")) {
      q.setString(1,account[0]);q.setString(2,hash);q.setString(3,account[1]);q.setString(4,account[2]);
      try(var r=q.executeQuery()){r.next();id=r.getLong(1);}
     }
     if(!account[2].equals("ADMIN")) try(var q=c.prepareStatement("INSERT dbo.staff_branches(staff_id,branch_id) VALUES(?,?)")) {
      q.setLong(1,id);q.setLong(2,branch);q.executeUpdate();
     }
    }
    try(var q=c.prepareStatement("UPDATE dbo.tenants SET username='demo_tenant',password_hash=?,is_portal_active=1 WHERE id=(SELECT TOP 1 tenant_id FROM dbo.contracts WHERE status='ACTIVE' ORDER BY id) AND username IS NULL")) {
     q.setString(1,hash);if(q.executeUpdate()!=1) throw new IllegalStateException("No available demo tenant");
    }
    c.commit();System.out.println("Demo accounts created.");
   } catch(Exception e){c.rollback();throw e;}
  }
 }
}
