package backend;

import ui.admin.*;
import ui.tenant.*;
import ui.contract.*;
import ui.theme.AppTheme;
import javax.swing.*;
import java.awt.*;
import java.awt.image.BufferedImage;
import java.util.function.Supplier;

/** Read-only Swing rendering and JDBC refresh on the dedicated demo database. */
public final class SwingSmokeTest {
 static void exercise(JPanel panel) {
  try {
   var method=panel.getClass().getMethod("refresh"); method.invoke(panel);
   panel.setSize(1200,800); layout(panel);
   var image=new BufferedImage(1200,800,BufferedImage.TYPE_INT_RGB);
   var graphics=image.createGraphics();try{panel.paint(graphics);}finally{graphics.dispose();}
   System.out.println("PASS | "+panel.getClass().getSimpleName());
  } catch(Exception e){throw new IllegalStateException(panel.getClass().getSimpleName(),e);}
 }
 static void layout(Container c) {
  c.doLayout();for(Component child:c.getComponents()) if(child instanceof Container x) layout(x);
 }
 public static void main(String[] args) throws Exception {
  try(var c=Db.open();var q=c.createStatement();var r=q.executeQuery("SELECT DB_NAME()")) {
   r.next();if(!"QuanLyNhaTro_DemoBanGiao".equals(r.getString(1))) throw new IllegalStateException("Demo DB required");
  }
  var g=JdbcGateway.create(); var a=g.loginStaff("demo_admin","Demo@2026!");
  var m=g.loginStaff("demo_manager","Demo@2026!");var s=g.loginStaff("demo_staff","Demo@2026!");
  var t=g.loginTenant("demo_tenant","Demo@2026!");long bid=g.getBranches(m).get(0).id();
  Supplier<Long> all=()->null, branch=()->bid;
  SwingUtilities.invokeAndWait(()->{
   AppTheme.setup(false);
   exercise(new DashboardPanel(g,a,all,r->{})); exercise(new DashboardPanel(g,s,branch,r->{}));
   exercise(new BranchPanel(g,a));exercise(new ServicePanel(g,a));exercise(new StaffPanel(g,a));
   exercise(new RoomMapPanel(g,m,branch,r->{}));exercise(new RatePanel(g,m,branch));
   exercise(new TenantPanel(g,s,branch));exercise(new ContractPanel(g,m,branch));
   exercise(new MeterReadingPanel(g,s,branch));exercise(new InvoicePanel(g,m,branch));
   exercise(new MaintenanceAdminPanel(g,s,branch));exercise(new ReportPanel(g,m,branch));
   exercise(new TenantContractPanel(g,t));exercise(new TenantInvoicePanel(g,t));exercise(new TenantTicketPanel(g,t));
  });
 }
}
