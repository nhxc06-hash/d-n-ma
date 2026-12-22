package backend;
import java.sql.*;
final class Db {
 static Connection open() throws SQLException {
  String url=System.getenv("RENTAL_DB_URL");
  if(url==null||url.isBlank()) url="jdbc:sqlserver://localhost:1433;databaseName=QuanLyChuoiNhaTro;encrypt=true;integratedSecurity=true;authenticationScheme=JavaKerberos;loginTimeout=5";
  var p=new java.util.Properties();
  String user=System.getenv("RENTAL_DB_USER"), password=System.getenv("RENTAL_DB_PASSWORD");
  if(user!=null&&!user.isBlank()){p.setProperty("user",user);p.setProperty("password",password==null?"":password);}
  return DriverManager.getConnection(url,p);
 }
}

