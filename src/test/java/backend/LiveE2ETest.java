package backend;

import ui.contract.*;
import ui.contract.Models.*;
import java.math.BigDecimal;
import java.time.LocalDate;
import java.util.List;
import java.util.UUID;
import javax.swing.SwingUtilities;

/** Destructive only to the explicitly named disposable integration database. */
public final class LiveE2ETest {
 static void check(boolean ok,String name) { if(!ok) throw new AssertionError(name); System.out.println("PASS | "+name); }
 public static void main(String[] args) throws Exception {
  String suffix=UUID.randomUUID().toString().substring(0,8);
  String pw=UUID.randomUUID().toString();
  String admin="e2e_admin_"+suffix, manager="e2e_manager_"+suffix, staff="e2e_staff_"+suffix, user="e2e_tenant_"+suffix;
  try(var c=Db.open()) {
   if(!"QuanLyNhaTro_E2E_20261222".equals(JdbcDatabaseName.read(c))) throw new IllegalStateException("Disposable E2E database required");
   try(var p=c.prepareStatement("INSERT dbo.staff_users(username,password_hash,full_name,role,is_active) VALUES(?,?,N'E2E Admin','ADMIN',1)")) {
    p.setString(1,admin);p.setString(2,Passwords.hash(pw));p.executeUpdate();
   }
  }
  BackendGateway g=JdbcGateway.create();
  var a=g.loginStaff(admin,pw); check(a.isAdmin(),"Admin login");
  var branch=g.getBranches(a).get(0); check(g.getBranches(a).size()>=3,"Three branches");
  g.getStaffUsers(a); g.getRoomTypes(a); g.getServices(a); g.getDashboardSummary(a,null);
  var extra=g.saveBranch(a,new BranchDTO(0,"E2E"+suffix,"E2E branch","Test address","0900000000",true));
  var service=g.saveService(a,new ServiceDTO(0,"E2E"+suffix,"E2E service","gói",new BigDecimal("10000"),CalcMethod.PER_ROOM,true));
  check(extra.id()>0 && service.id()>0,"Create branch and service");
  String extraManager="e2e_extra_"+suffix;
  g.saveStaff(a,new StaffUserDTO(0,extraManager,"E2E Extra",null,Role.MANAGER,true,List.of(extra.id())),pw);
  var em=g.loginStaff(extraManager,pw);
  var type=g.getRoomTypes(a).get(0);
  g.setRoomRate(em,extra.id(),type.id(),new BigDecimal("3500000"),LocalDate.now());
  g.setUtilityRate(em,extra.id(),UtilityType.ELECTRIC,new BigDecimal("3800"),LocalDate.now().withDayOfMonth(1));
  g.setUtilityRate(em,extra.id(),UtilityType.WATER,new BigDecimal("25000"),LocalDate.now().withDayOfMonth(1));
  var extraRoom=g.saveRoom(em,extra.id(),null,"P101",type.id(),1,RoomStatus.AVAILABLE);
  check(extraRoom.id()>0,"Create room and rates");
  try {g.getRooms(em,branch.id());throw new AssertionError("Cross-branch access");}
  catch(ServiceException expected){check(expected.getErrorCode()==229,"Reject cross-branch access");}
  g.saveStaff(a,new StaffUserDTO(0,manager,"E2E Manager",null,Role.MANAGER,true,List.of(branch.id())),pw);
  g.saveStaff(a,new StaffUserDTO(0,staff,"E2E Staff",null,Role.STAFF,true,List.of(branch.id())),pw);
  var m=g.loginStaff(manager,pw); var s=g.loginStaff(staff,pw);
  check(g.getBranches(m).size()==1,"Branch scope");
  var room=g.getRooms(m,branch.id()).stream().filter(r->r.status()==RoomStatus.AVAILABLE).findFirst().orElseThrow();
  g.getRoomRates(m,branch.id());g.getUtilityRates(m,branch.id());g.getTenants(s,branch.id(),"");
  var tenant=g.saveTenant(s,branch.id(),new TenantDTO(0,"9"+String.format("%011d",Math.abs(UUID.randomUUID().getLeastSignificantBits()%100000000000L)),user,"E2E Tenant","0900000000",null,null,null,"PENDING",true,false,null),user,pw);
  var today=LocalDate.now();
  var contract=g.createContract(m,new CreateContractRequest("E2E"+suffix,room.id(),tenant.id(),today,today.plusYears(1),new BigDecimal("3500000"),new BigDecimal("3500000"),BigDecimal.ZERO,BigDecimal.ZERO,List.of(),List.of()));
  check(contract.id()>0,"Create contract");
  var reading=g.recordMeterReading(s,new MeterReadingRequest(contract.id(),today.getYear(),today.getMonthValue(),new BigDecimal("120"),new BigDecimal("8"),null,null,null,null,null,false));
  check(reading.elecUsage().intValue()==120,"Record meter");
  var invoice=g.generateMonthlyInvoice(m,contract.id(),today,today.withDayOfMonth(today.lengthOfMonth()));
  check(invoice.totalAmount().signum()>0,"Generate invoice");
  g.cancelInvoice(m,invoice.id(),"E2E correction");
  check(g.getInvoiceDetail(s,invoice.id()).status()==InvoiceStatus.CANCELLED,"Cancel invoice");
  invoice=g.generateMonthlyInvoice(m,contract.id(),today,today.withDayOfMonth(today.lengthOfMonth()));
  long invoiceId=invoice.id();
  var payment=g.recordPayment(s,invoice.id(),new BigDecimal("1000"),PaymentMethod.CASH,"E2E");
  check(payment.id()>0,"Partial payment");
  var updated=g.getInvoiceDetail(s,invoice.id());
  check(updated.status()==InvoiceStatus.PARTIALLY_PAID,"Partial payment status");
  g.recordPayment(s,invoice.id(),updated.remainingDebt(),PaymentMethod.TRANSFER,"E2E");
  check(g.getInvoiceDetail(s,invoice.id()).status()==InvoiceStatus.PAID,"Paid invoice");
  var t=g.loginTenant(user,pw);
  check(g.getMyContracts(t).stream().anyMatch(x->x.id()==contract.id()),"Tenant contract");
  check(g.getMyInvoices(t).stream().anyMatch(x->x.id()==invoiceId),"Tenant invoice");
  g.getMyMeterReadings(t);
  var cancelled=g.createTenantTicket(t,contract.id(),"Nước","E2E hủy","Phiếu kiểm thử");
  g.cancelTenantTicket(t,cancelled.id());
  check(g.getMyTickets(t).stream().anyMatch(x->x.id()==cancelled.id() && x.status()==TicketStatus.CANCELLED),"Cancel tenant ticket");
  var ticket=g.createTenantTicket(t,contract.id(),"Điện","E2E sửa đèn","Kiểm tra đèn");
  check(g.getMyTickets(t).stream().anyMatch(x->x.id()==ticket.id()),"Tenant ticket");
  var handled=g.processTicket(s,new TicketProcessRequest("ACCEPT",ticket.id(),null,null,null,null,null,null,null,s.getUserId()));
  check(handled.status()==TicketStatus.IN_PROGRESS,"Accept ticket");
  handled=g.processTicket(s,new TicketProcessRequest("RESOLVE",ticket.id(),null,null,null,null,new BigDecimal("100000"),PayerType.OWNER,null,s.getUserId()));
  check(handled.status()==TicketStatus.RESOLVED,"Resolve ticket");
  g.getTickets(s,branch.id(),null);g.getContracts(m,branch.id(),null);
  g.getMeterReadings(s,branch.id(),today.getYear(),today.getMonthValue());g.getInvoices(s,branch.id(),null,null,null);
  g.getRevenueReport(m,branch.id(),today.getYear());g.getOverdueInvoices(m,branch.id());
  g.getDepositSummary(m,branch.id());g.getUtilityTop10(m,branch.id(),today.getYear(),today.getMonthValue());
  g.getMaintenanceCostReport(m,branch.id(),today.withDayOfMonth(1),today);
  g.getProfitReport(m,branch.id(),today.getYear()); check(true,"Reports and lists");
  g.terminateContract(m,new TerminateContractRequest(contract.id(),today,BigDecimal.ZERO,"E2E"));
  check(g.getContractDetail(m,contract.id()).status()==ContractStatus.TERMINATED,"Terminate contract");
  g.changePassword(em,pw,pw+"new");
  check(g.loginStaff(extraManager,pw+"new").isManager(),"Change password");
  if(args.length>0 && args[0].equals("--ui")) SwingUtilities.invokeLater(()->{
   ui.theme.AppTheme.setup(false);
   var frame=new ui.MainFrame(g,a,()->{}); frame.setVisible(true);
  });
 }
 private static final class JdbcDatabaseName {
  static String read(java.sql.Connection c) throws Exception {
   try(var p=c.prepareStatement("SELECT DB_NAME()");var r=p.executeQuery()){r.next();return r.getString(1);}
  }
 }
}
