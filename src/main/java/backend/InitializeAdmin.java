package backend;

import java.io.Console;

/** Run once against a newly installed database using an authorized database account. */
public final class InitializeAdmin {
 public static void main(String[] args) throws Exception {
  Console console=System.console();
  if(console==null) throw new IllegalStateException("Run in a terminal with an interactive console.");
  String user=console.readLine("Admin username: ").trim();
  String name=console.readLine("Full name: ").trim();
  char[] first=console.readPassword("Password (at least 10 characters): ");
  char[] second=console.readPassword("Confirm password: ");
  try {
   if(user.isBlank()||name.isBlank()||first.length<10||!java.util.Arrays.equals(first,second)) throw new IllegalArgumentException("Invalid credentials.");
   try(var c=Db.open();var p=c.prepareStatement("INSERT dbo.staff_users(username,password_hash,full_name,role,is_active) VALUES(?,?,?,'ADMIN',1)")) {
    p.setString(1,user);p.setString(2,Passwords.hash(new String(first)));p.setString(3,name);p.executeUpdate();
   }
   System.out.println("Admin created.");
  } finally {java.util.Arrays.fill(first,(char)0);java.util.Arrays.fill(second,(char)0);}
 }
}


