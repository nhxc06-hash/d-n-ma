package backend;
import javax.crypto.SecretKeyFactory;
import javax.crypto.spec.PBEKeySpec;
import java.security.SecureRandom;
import java.security.MessageDigest;
import java.util.Base64;
final class Passwords {
 static String hash(String password) throws Exception {
  byte[] salt=new byte[16]; new SecureRandom().nextBytes(salt);
  return "PBKDF2$210000$"+Base64.getEncoder().encodeToString(salt)+"$"+Base64.getEncoder().encodeToString(derive(password,salt,210000));
 }
 static byte[] derive(String p,byte[] salt,int rounds) throws Exception {
  return SecretKeyFactory.getInstance("PBKDF2WithHmacSHA256").generateSecret(new PBEKeySpec(p.toCharArray(),salt,rounds,256)).getEncoded();
 }
 static boolean verify(String p,String hash) {
  try { if(p==null||hash==null) return false; String[] x=hash.split("\\$");
   return x.length==4 && x[0].equals("PBKDF2") && Integer.parseInt(x[1])>=100000 && Integer.parseInt(x[1])<=2000000 &&
    MessageDigest.isEqual(Base64.getDecoder().decode(x[3]),derive(p,Base64.getDecoder().decode(x[2]),Integer.parseInt(x[1])));
  } catch(Exception e){return false;}
 }
}

