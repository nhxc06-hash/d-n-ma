package backend;
import java.sql.*;
final class Db {
 static Connection open() throws SQLException {
  String url=System.getenv("RENTAL_DB_URL");
  if(url==null||url.isBlank()) url="jdbc:sqlserver://localhost:1433;databaseName=QuanLyChuoiNhaTro;encrypt=true;integratedSecurity=true;loginTimeout=5";
  var p=new java.util.Properties();
  String user=System.getenv("RENTAL_DB_USER"), password=System.getenv("RENTAL_DB_PASSWORD");
  if(user!=null&&!user.isBlank()){p.setProperty("user",user);p.setProperty("password",password==null?"":password);}
  Connection c=DriverManager.getConnection(url,p);
  try(var s=c.createStatement()) {
   s.execute("SET QUOTED_IDENTIFIER ON; SET ANSI_NULLS ON; SET ANSI_PADDING ON; SET ANSI_WARNINGS ON; SET ARITHABORT ON; SET CONCAT_NULL_YIELDS_NULL ON; SET NUMERIC_ROUNDABORT OFF;");
   return c;
  } catch(SQLException e) { c.close(); throw e; }
 }
}

