package backend;

import ui.contract.*;
import ui.contract.Models.*;
import java.lang.reflect.*;
import java.math.BigDecimal;
import java.sql.*;
import java.time.*;
import java.util.*;
import java.util.concurrent.ConcurrentHashMap;

/** JDBC implementation of the Swing gateway. Sessions are issued and retained by this instance. */
public final class JdbcGateway implements InvocationHandler {
    private final Map<SessionContext, Grant> sessions = new ConcurrentHashMap<>();
    private record Grant(long id, Role role, boolean tenant) {}
    public static BackendGateway create() {
        return (BackendGateway) Proxy.newProxyInstance(BackendGateway.class.getClassLoader(),
            new Class<?>[]{BackendGateway.class}, new JdbcGateway());
    }
    private static ServiceException denied() { return new ServiceException(229,"Không có quyền thực hiện thao tác."); }
    private static ServiceException invalid() { return new ServiceException(0,"Dữ liệu không hợp lệ hoặc không tìm thấy."); }
    private static Connection connect() throws SQLException { return Db.open(); }
    private static PreparedStatement statement(Connection c, String sql, Object... args) throws SQLException {
        PreparedStatement p=c.prepareStatement(sql);
        for(int i=0;i<args.length;i++) {
            Object v=args[i];
            if(v instanceof Enum<?> e) v=e.name();
            if(v instanceof LocalDate d) v=java.sql.Date.valueOf(d);
            p.setObject(i+1,v);
        }
        return p;
    }
    private static Object scalar(Connection c,String sql,Object... args) throws SQLException {
        try(var p=statement(c,sql,args);var r=p.executeQuery()) { return r.next()?r.getObject(1):null; }
    }
    private static int update(Connection c,String sql,Object... args) throws SQLException {
        try(var p=statement(c,sql,args)) { return p.executeUpdate(); }
    }
    private static void proc(Connection c,String sql,Object... args) throws SQLException {
        try(var p=statement(c,sql,args)) {
            boolean result=p.execute();
            while(result || p.getUpdateCount()!=-1) { result=p.getMoreResults(); }
        }
    }
    private static String snake(String s) { return s.replaceAll("([a-z0-9])([A-Z])","$1_$2").toLowerCase(Locale.ROOT); }
    private static Object convert(ResultSet r,String name,Class<?> type) throws SQLException {
        if(type==List.class) return List.of();
        Object v;
        try { v=r.getObject(name); } catch(SQLException e) { throw new SQLException("Missing projection: "+name,e); }
        if(v==null) {
            if(type==long.class) return 0L;
            if(type==int.class) return 0;
            if(type==boolean.class) return false;
            return null;
        }
        if(type==long.class || type==Long.class) return ((Number)v).longValue();
        if(type==int.class || type==Integer.class) return ((Number)v).intValue();
        if(type==boolean.class || type==Boolean.class) return v instanceof Boolean b?b:((Number)v).intValue()!=0;
        if(type==BigDecimal.class) return r.getBigDecimal(name);
        if(type==LocalDate.class) return r.getDate(name).toLocalDate();
        if(type==LocalDateTime.class) return r.getTimestamp(name).toLocalDateTime();
        if(type.isEnum()) {
            @SuppressWarnings({"rawtypes","unchecked"}) Object e=Enum.valueOf((Class)type,v.toString());
            return e;
        }
        return type==String.class?v.toString():v;
    }
    private static <T> List<T> rows(Connection c,Class<T> type,String sql,Object... args) throws Exception {
        var components=type.getRecordComponents();
        var types=Arrays.stream(components).map(RecordComponent::getType).toArray(Class<?>[]::new);
        var ctor=type.getDeclaredConstructor(types);
        var out=new ArrayList<T>();
        try(var p=statement(c,sql,args);var r=p.executeQuery()) {
            while(r.next()) {
                Object[] values=new Object[components.length];
                for(int i=0;i<values.length;i++) values[i]=convert(r,snake(components[i].getName()),types[i]);
                out.add(ctor.newInstance(values));
            }
        }
        return out;
    }
    private static <T> T one(Connection c,Class<T> type,String sql,Object... args) throws Exception {
        var list=rows(c,type,sql,args);
        if(list.size()!=1) throw invalid();
        return list.get(0);
    }
    private Grant grant(Connection c,SessionContext s) throws Exception {
        Grant g=sessions.get(s);
        if(g==null) throw denied();
        Object active=scalar(c,g.tenant?"SELECT is_portal_active FROM dbo.tenants WHERE id=?":
            "SELECT role FROM dbo.staff_users WHERE id=? AND is_active=1",g.id);
        if(g.tenant ? !(active instanceof Boolean b && b) : active==null || !active.toString().equals(g.role.name())) throw denied();
        return g;
    }
    private static String scope(Connection c,Grant g,Long branch,Role... allowed) throws Exception {
        if(g.tenant || Arrays.stream(allowed).noneMatch(r->r==g.role)) throw denied();
        if(g.role==Role.ADMIN) return branch==null?"1=1":"b.id="+positive(branch);
        var ids=new ArrayList<Long>();
        try(var p=statement(c,"SELECT branch_id FROM dbo.staff_branches WHERE staff_id=?",g.id);var r=p.executeQuery()) {
            while(r.next()) ids.add(r.getLong(1));
        }
        if(branch!=null) { if(!ids.contains(branch)) throw denied(); return "b.id="+positive(branch); }
        return ids.isEmpty()?"1=0":"b.id IN ("+String.join(",",ids.stream().map(Object::toString).toList())+")";
    }
    private static long positive(long n) throws ServiceException { if(n<=0) throw invalid(); return n; }
    private static void role(Grant g,Role... roles) throws ServiceException {
        if(g.tenant || Arrays.stream(roles).noneMatch(r->r==g.role)) throw denied();
    }
    private static void tenant(Grant g) throws ServiceException { if(!g.tenant) throw denied(); }
    private static long id(Object o) { return ((Number)o).longValue(); }
    private static String str(Object o) { return o==null?null:o.toString(); }
    private SessionContext login(Connection c,boolean tenant,String user,String password) throws Exception {
        String sql=tenant?"SELECT id,username,full_name,password_hash FROM dbo.tenants WHERE username=? AND is_portal_active=1":
            "SELECT id,username,full_name,password_hash,role FROM dbo.staff_users WHERE username=? AND is_active=1";
        try(var p=statement(c,sql,user);var r=p.executeQuery()) {
            if(!r.next() || !Passwords.verify(password,r.getString("password_hash"))) throw new ServiceException(0,"Tên đăng nhập hoặc mật khẩu không đúng.");
            long id=r.getLong("id"); Role role=tenant?Role.TENANT:Role.valueOf(r.getString("role"));
            var branches=new ArrayList<Long>();
            if(!tenant) try(var q=statement(c,"SELECT branch_id FROM dbo.staff_branches WHERE staff_id=?",id);var b=q.executeQuery()) {
                while(b.next()) branches.add(b.getLong(1));
            }
            Long contract=null;
            if(tenant) { Object n=scalar(c,"SELECT id FROM dbo.contracts WHERE tenant_id=? AND status='ACTIVE'",id); if(n!=null) contract=id(n); }
            var s=new SessionContext(tenant?ActorType.TENANT:ActorType.STAFF,role,id,user,r.getString("full_name"),branches,contract);
            sessions.put(s,new Grant(id,role,tenant)); return s;
        }
    }
    @Override public Object invoke(Object proxy,Method method,Object[] args) throws Throwable {
        String m=method.getName(); Object[] a=args==null?new Object[0]:args;
        if(m.equals("isLiveDatabase")) return true;
        if(m.equals("getConnectionLabel")) return "SQL Server";
        if(m.equals("toString")) return "JdbcGateway";
        if(m.equals("hashCode")) return System.identityHashCode(proxy);
        if(m.equals("equals")) return proxy==a[0];
        try(var c=connect()) {
            if(m.equals("loginStaff") || m.equals("loginTenant")) return login(c,m.equals("loginTenant"),str(a[0]),str(a[1]));
            Grant g=grant(c,(SessionContext)a[0]);
            c.setAutoCommit(false); try { Object result=dispatch(c,g,m,a); c.commit(); return result; } catch(Exception e) { c.rollback(); throw e; }
        } catch(ServiceException e) { throw e; }
        catch(SQLException e) { throw new ServiceException(e.getErrorCode(),e.getMessage()==null?"Lỗi kết nối SQL Server.":e.getMessage()); }
        catch(Exception e) { throw new ServiceException(0,"Không thể thực hiện thao tác: "+e.getMessage()); }
    }
    private static final String BRANCH="SELECT b.id,b.code,b.name,b.address,b.phone,b.is_active AS active FROM dbo.branches b WHERE ";
    private static final String ROOMTYPE="SELECT id,code,name,area_m2,max_occupants,description FROM dbo.room_types";
    private static final String SERVICE="SELECT id,code,name,unit,default_price,calc_method,is_active AS active FROM dbo.services";
    private static final String ROOMS="""
        SELECT r.id,b.id branch_id,b.name branch_name,r.room_type_id,t.name room_type_name,t.max_occupants,
        r.room_code,r.floor_no,r.status,rr.monthly_price current_rate,c.id active_contract_id,
        n.full_name tenant_name,n.phone tenant_phone,c.agreed_rent,ISNULL(v.total_debt,0) total_debt
        FROM dbo.rooms r JOIN dbo.branches b ON b.id=r.branch_id JOIN dbo.room_types t ON t.id=r.room_type_id
        LEFT JOIN dbo.contracts c ON c.room_id=r.id AND c.status='ACTIVE'
        LEFT JOIN dbo.tenants n ON n.id=c.tenant_id
        LEFT JOIN dbo.v_RoomCurrentStatus v ON v.room_id=r.id
        LEFT JOIN dbo.room_rates rr ON rr.branch_id=b.id AND rr.room_type_id=r.room_type_id
          AND rr.valid_from<=CAST(GETDATE() AS date) AND (rr.valid_to IS NULL OR rr.valid_to>CAST(GETDATE() AS date))
        WHERE """ + " ";
    private static final String CONTRACTS="""
        SELECT c.id,c.contract_no,b.id branch_id,b.name branch_name,r.id room_id,r.room_code,
        n.id tenant_id,n.full_name tenant_name,n.phone tenant_phone,c.start_date,c.end_date,c.agreed_rent,
        c.initial_electric,c.initial_water,c.deposit_amount,c.deposit_deduction,c.deduction_reason,
        c.refund_amount,c.terminated_at,c.status,c.created_by
        FROM dbo.contracts c JOIN dbo.rooms r ON r.id=c.room_id JOIN dbo.branches b ON b.id=r.branch_id
        JOIN dbo.tenants n ON n.id=c.tenant_id WHERE """ + " ";
    private static final String INVOICES="""
        SELECT i.id,i.invoice_no,c.id contract_id,c.contract_no,b.id branch_id,b.name branch_name,
        r.room_code,n.full_name tenant_name,i.billing_year,i.billing_month,i.period_from,i.period_to,
        i.total_amount,i.paid_amount,i.status,i.issued_at,i.due_date
        FROM dbo.invoices i JOIN dbo.contracts c ON c.id=i.contract_id JOIN dbo.rooms r ON r.id=c.room_id
        JOIN dbo.branches b ON b.id=r.branch_id JOIN dbo.tenants n ON n.id=c.tenant_id WHERE """ + " ";
    private static final String METERS="""
        SELECT m.id,c.id contract_id,c.contract_no,b.id branch_id,b.name branch_name,r.room_code,r.floor_no,
        n.full_name tenant_name,m.billing_year,m.billing_month,m.elec_old,m.elec_new,m.elec_replaced_usage,
        m.water_old,m.water_new,m.water_replaced_usage,m.note,m.recorded_at,u.full_name recorded_by_name,
        CASE WHEN EXISTS(SELECT 1 FROM dbo.invoices i WHERE i.contract_id=c.id AND i.billing_year=m.billing_year
        AND i.billing_month=m.billing_month AND i.status<>'CANCELLED') THEN 1 ELSE 0 END has_active_invoice
        FROM dbo.meter_readings m JOIN dbo.contracts c ON c.id=m.contract_id JOIN dbo.rooms r ON r.id=c.room_id
        JOIN dbo.branches b ON b.id=r.branch_id JOIN dbo.tenants n ON n.id=c.tenant_id
        JOIN dbo.staff_users u ON u.id=m.recorded_by WHERE """ + " ";
    private static final String TICKETS="""
        SELECT t.id,t.ticket_no,b.id branch_id,b.name branch_name,r.id room_id,r.room_code,t.contract_id,
        n.full_name tenant_name,t.reported_by_type,t.handled_by handled_by_id,u.full_name handled_by_name,
        t.category,t.title,t.description,t.repair_cost,t.payer_type,t.charge_method,t.charged_invoice_id,
        t.status,t.reported_at,t.resolved_at FROM dbo.maintenance_tickets t
        JOIN dbo.rooms r ON r.id=t.room_id JOIN dbo.branches b ON b.id=r.branch_id
        LEFT JOIN dbo.contracts c ON c.id=t.contract_id LEFT JOIN dbo.tenants n ON n.id=c.tenant_id
        LEFT JOIN dbo.staff_users u ON u.id=t.handled_by WHERE """ + " ";

    private static String staffScope(Connection c,Grant g,Long branch) throws Exception {
        return scope(c,g,branch,Role.ADMIN,Role.MANAGER,Role.STAFF);
    }
    private static void branchWrite(Connection c,Grant g,long branch,Role... roles) throws Exception {
        scope(c,g,branch,roles);
        if(scalar(c,"SELECT id FROM dbo.branches WHERE id=? AND is_active=1",branch)==null) throw invalid();
    }
    private static long branchOf(Connection c,String table,long id) throws Exception {
        String sql=switch(table) {
            case "contract" -> "SELECT r.branch_id FROM dbo.contracts x JOIN dbo.rooms r ON r.id=x.room_id WHERE x.id=?";
            case "invoice" -> "SELECT r.branch_id FROM dbo.invoices x JOIN dbo.contracts c ON c.id=x.contract_id JOIN dbo.rooms r ON r.id=c.room_id WHERE x.id=?";
            case "ticket" -> "SELECT r.branch_id FROM dbo.maintenance_tickets x JOIN dbo.rooms r ON r.id=x.room_id WHERE x.id=?";
            case "room" -> "SELECT branch_id FROM dbo.rooms WHERE id=?";
            default -> throw invalid();
        };
        Object n=scalar(c,sql,positive(id)); if(n==null) throw invalid(); return id(n);
    }
    private static void audit(Connection c,Grant g,String action,String table,long id,Long branch) throws Exception {
        update(c,"EXEC dbo.sp_WriteAuditLog @action=?,@entity_name=?,@entity_id=?,@branch_id=?,@staff_id=?,@tenant_id=?",
            action,table,id,branch,g.tenant?null:g.id,g.tenant?g.id:null);
    }
    private static void requireText(String s) throws ServiceException { if(s==null || s.isBlank()) throw invalid(); }
    private static void password(String s) throws ServiceException { if(s==null || s.length()<6) throw new ServiceException(0,"Mật khẩu cần ít nhất 6 ký tự."); }
    private static <T> T replace(T record,Map<String,Object> changes) throws Exception {
        var parts=record.getClass().getRecordComponents();
        var types=Arrays.stream(parts).map(RecordComponent::getType).toArray(Class<?>[]::new);
        Object[] vals=new Object[parts.length];
        for(int i=0;i<parts.length;i++) vals[i]=changes.containsKey(parts[i].getName())?
            changes.get(parts[i].getName()):parts[i].getAccessor().invoke(record);
        @SuppressWarnings("unchecked") T result=(T)record.getClass().getDeclaredConstructor(types).newInstance(vals);
        return result;
    }
    private static List<Long> branches(Connection c,long user) throws Exception {
        var result=new ArrayList<Long>();
        try(var p=statement(c,"SELECT branch_id FROM dbo.staff_branches WHERE staff_id=? ORDER BY branch_id",user);var r=p.executeQuery()) {
            while(r.next()) result.add(r.getLong(1));
        } return result;
    }
    private static List<ContractDTO> contracts(Connection c,String condition,Object... args) throws Exception {
        var result=new ArrayList<ContractDTO>();
        for(var x:rows(c,ContractDTO.class,CONTRACTS+condition,args)) {
            var members=rows(c,ContractMemberDTO.class,"SELECT t.id tenant_id,t.full_name,t.citizen_id,t.phone,m.joined_at,m.left_at FROM dbo.contract_members m JOIN dbo.tenants t ON t.id=m.tenant_id WHERE m.contract_id=?",x.id());
            var services=rows(c,ContractServiceDTO.class,"SELECT s.id service_id,s.name service_name,s.unit,cs.unit_price,cs.quantity,s.calc_method,cs.start_date,cs.end_date FROM dbo.contract_services cs JOIN dbo.services s ON s.id=cs.service_id WHERE cs.contract_id=?",x.id());
            result.add(replace(x,Map.of("members",members,"services",services)));
        } return result;
    }
    private static List<InvoiceDTO> invoices(Connection c,String condition,Object... args) throws Exception {
        var result=new ArrayList<InvoiceDTO>();
        for(var x:rows(c,InvoiceDTO.class,INVOICES+condition,args)) {
            var lines=rows(c,InvoiceLineDTO.class,"SELECT line_no,line_type,description,quantity,unit_price,line_amount FROM dbo.invoice_lines WHERE invoice_id=? ORDER BY line_no",x.id());
            var payments=rows(c,PaymentDTO.class,"SELECT p.id,p.receipt_no,p.invoice_id,i.invoice_no,p.amount,p.payment_method,p.paid_at,u.full_name received_by_name,p.note FROM dbo.payments p JOIN dbo.invoices i ON i.id=p.invoice_id JOIN dbo.staff_users u ON u.id=p.received_by WHERE p.invoice_id=? ORDER BY p.paid_at",x.id());
            result.add(replace(x,Map.of("lines",lines,"payments",payments)));
        } return result;
    }
    private static String filter(String col,Object value) { return value==null?"":" AND "+col+"='"+((Enum<?>)value).name()+"'"; }
    private static String numberFilter(String col,Number value) { return value==null?"":" AND "+col+"="+value.longValue(); }
    private static long generated(Connection c,String sql,Object... args) throws Exception {
        String batch="SET NOCOUNT ON; "+sql.replace(" OUTPUT INSERTED.id","")+"; SELECT CONVERT(bigint,SCOPE_IDENTITY())";
        Object n=scalar(c,batch,args); if(n==null) throw invalid(); return id(n);
    }
    private static Object dispatch(Connection c,Grant g,String m,Object[] a) throws Exception {
        Long branch=a.length>1 && a[1] instanceof Long l?l:null;
        switch(m) {
        case "changePassword": {
            String old=str(a[1]),next=str(a[2]); password(next);
            String table=g.tenant?"dbo.tenants":"dbo.staff_users";
            String hash=str(scalar(c,"SELECT password_hash FROM "+table+" WHERE id=?",g.id));
            if(!Passwords.verify(old,hash)) throw new ServiceException(0,"Mật khẩu hiện tại không đúng.");
            update(c,"UPDATE "+table+" SET password_hash=? WHERE id=? AND password_hash=?",Passwords.hash(next),g.id,hash);
            audit(c,g,"PASSWORD","accounts",g.id,null); return null;
        }
        case "getStaffUsers": {
            role(g,Role.ADMIN);
            var result=new ArrayList<StaffUserDTO>();
            for(var x:rows(c,StaffUserDTO.class,"SELECT id,username,full_name,phone,role,is_active active FROM dbo.staff_users ORDER BY id"))
                result.add(replace(x,Map.of("branchIds",branches(c,x.id()))));
            return result;
        }
        case "getBranches": {
            String f=staffScope(c,g,null); return rows(c,BranchDTO.class,BRANCH+f+" ORDER BY b.id");
        }
        case "getRoomTypes": {
            role(g,Role.ADMIN,Role.MANAGER,Role.STAFF); return rows(c,RoomTypeDTO.class,ROOMTYPE+" ORDER BY id");
        }
        case "getRooms": {
            String f=staffScope(c,g,branch); return rows(c,RoomDTO.class,ROOMS+f+" ORDER BY b.id,r.floor_no,r.room_code");
        }
        case "getServices": {
            role(g,Role.ADMIN,Role.MANAGER,Role.STAFF); return rows(c,ServiceDTO.class,SERVICE+" ORDER BY id");
        }
        case "getRoomRates": {
            String f=staffScope(c,g,branch);
            return rows(c,RoomRateDTO.class,"SELECT x.id,b.id branch_id,b.name branch_name,t.id room_type_id,t.name room_type_name,x.monthly_price,x.valid_from,x.valid_to FROM dbo.room_rates x JOIN dbo.branches b ON b.id=x.branch_id JOIN dbo.room_types t ON t.id=x.room_type_id WHERE "+f+" ORDER BY x.valid_from DESC");
        }
        case "getUtilityRates": {
            String f=staffScope(c,g,branch);
            return rows(c,UtilityRateDTO.class,"SELECT x.id,b.id branch_id,b.name branch_name,x.utility_type,x.unit_price,x.valid_from,x.valid_to FROM dbo.utility_rates x JOIN dbo.branches b ON b.id=x.branch_id WHERE "+f+" ORDER BY x.valid_from DESC");
        }
        case "getTenants": {
            String f=scope(c,g,branch,Role.ADMIN,Role.MANAGER,Role.STAFF);
            String keyword=str(a[2]); String k="%"+(keyword==null?"":keyword)+"%";
            return rows(c,TenantDTO.class,TENANTS+" AND (n.full_name LIKE ? OR n.citizen_id LIKE ? OR n.phone LIKE ?) ORDER BY n.id",
                k,k,k);
        }
        case "findTenantByCitizenId": {
            role(g,Role.MANAGER,Role.STAFF); var list=rows(c,TenantDTO.class,TENANTS+" AND n.citizen_id=?",a[1]);
            return list.isEmpty()?null:list.get(0);
        }
        case "getContracts": return contracts(c,scope(c,g,branch,Role.ADMIN,Role.MANAGER,Role.STAFF)+filter("c.status",a[2]));
        case "getContractDetail": {
            long n=id(a[1]); branchWrite(c,g,branchOf(c,"contract",n),Role.ADMIN,Role.MANAGER,Role.STAFF);
            return contracts(c,"c.id=?",n).get(0);
        }
        case "getPendingDepositDeductionFees": case "getUnpaidInvoiceCount": case "getOpenTicketCount": {
            long n=id(a[1]); branchWrite(c,g,branchOf(c,"contract",n),Role.MANAGER);
            if(m.equals("getPendingDepositDeductionFees")) return scalar(c,"SELECT ISNULL(SUM(repair_cost),0) FROM dbo.maintenance_tickets WHERE contract_id=? AND status='RESOLVED' AND payer_type='TENANT' AND charge_method='DEPOSIT'",n);
            String q=m.equals("getUnpaidInvoiceCount")?"SELECT COUNT(*) FROM dbo.invoices WHERE contract_id=? AND status IN ('UNPAID','PARTIALLY_PAID')":
                "SELECT COUNT(*) FROM dbo.maintenance_tickets WHERE contract_id=? AND status IN ('PENDING','IN_PROGRESS')";
            return ((Number)scalar(c,q,n)).intValue();
        }
        case "getMeterReadings": {
            String f=staffScope(c,g,branch);
            return rows(c,MeterReadingDTO.class,METERS+f+numberFilter("m.billing_year",(Number)a[2])+numberFilter("m.billing_month",(Number)a[3])+" ORDER BY m.id DESC");
        }
        case "getPreviousMeterReading": {
            long n=id(a[1]); branchWrite(c,g,branchOf(c,"contract",n),Role.MANAGER,Role.STAFF);
            int y=(int)a[2],mo=(int)a[3];
            try(var p=statement(c,"SELECT TOP 1 elec_new,water_new FROM dbo.meter_readings WHERE contract_id=? AND (billing_year<? OR (billing_year=? AND billing_month<?)) ORDER BY billing_year DESC,billing_month DESC",n,y,y,mo);var r=p.executeQuery()) {
                if(r.next()) return new BigDecimal[]{r.getBigDecimal(1),r.getBigDecimal(2)};
            }
            try(var p=statement(c,"SELECT initial_electric,initial_water FROM dbo.contracts WHERE id=?",n);var r=p.executeQuery()) {
                if(!r.next()) throw invalid(); return new BigDecimal[]{r.getBigDecimal(1),r.getBigDecimal(2)};
            }
        }
        case "getInvoices": return invoices(c,staffScope(c,g,branch)+numberFilter("i.billing_year",(Number)a[2])+numberFilter("i.billing_month",(Number)a[3])+filter("i.status",a[4]));
        case "getInvoiceDetail": {
            long n=id(a[1]); branchWrite(c,g,branchOf(c,"invoice",n),Role.ADMIN,Role.MANAGER,Role.STAFF);
            return invoices(c,"i.id=?",n).get(0);
        }
        case "getTickets": return rows(c,MaintenanceTicketDTO.class,TICKETS+staffScope(c,g,branch)+filter("t.status",a[2])+" ORDER BY t.id DESC");
        case "getMyContracts": tenant(g); return contracts(c,"n.id=?",g.id);
        case "getMyInvoices": tenant(g); return invoices(c,"n.id=?",g.id);
        case "getMyMeterReadings": tenant(g); return rows(c,MeterReadingDTO.class,METERS+"n.id=? ORDER BY m.id DESC",g.id);
        case "getMyTickets": tenant(g); return rows(c,MaintenanceTicketDTO.class,TICKETS+"c.tenant_id=? AND t.reported_by_type='TENANT' ORDER BY t.id DESC",g.id);
        default: return writeOrReport(c,g,m,a,branch);
        }
    }
    private static final String TENANTS="""
        SELECT n.id,n.citizen_id,n.username,n.full_name,n.phone,n.gender,n.dob,n.hometown,n.temp_residence_status,
        n.is_portal_active portal_active,CASE WHEN c.id IS NULL THEN 0 ELSE 1 END has_active_contract,r.branch_id active_branch_id
        FROM dbo.tenants n LEFT JOIN dbo.contracts c ON c.tenant_id=n.id AND c.status='ACTIVE'
        LEFT JOIN dbo.rooms r ON r.id=c.room_id LEFT JOIN dbo.branches b ON b.id=r.branch_id WHERE 1=1
        """;

    private static Object writeOrReport(Connection c,Grant g,String m,Object[] a,Long branch) throws Exception {
        switch(m) {
        case "saveBranch": {
            role(g,Role.ADMIN); BranchDTO d=(BranchDTO)a[1]; requireText(d.code()); requireText(d.name()); requireText(d.address()); requireText(d.phone());
            long n=d.id();
            if(n!=0 && !d.active() && scalar(c,"SELECT TOP 1 c.id FROM dbo.contracts c JOIN dbo.rooms r ON r.id=c.room_id WHERE r.branch_id=? AND c.status='ACTIVE'",n)!=null)
                throw new ServiceException(0,"Cơ sở còn hợp đồng hiệu lực.");
            if(n==0) n=generated(c,"INSERT dbo.branches(code,name,address,phone,is_active) OUTPUT INSERTED.id VALUES(?,?,?,?,?)",d.code(),d.name(),d.address(),d.phone(),d.active());
            else update(c,"UPDATE dbo.branches SET code=?,name=?,address=?,phone=?,is_active=? WHERE id=?",d.code(),d.name(),d.address(),d.phone(),d.active(),n);
            audit(c,g,"SAVE","branches",n,n); return one(c,BranchDTO.class,BRANCH+"b.id=?",n);
        }
        case "saveRoom": {
            long b=id(a[1]); branchWrite(c,g,b,Role.MANAGER); Long n=(Long)a[2]; String code=str(a[3]); requireText(code);
            long type=id(a[4]); int floor=(int)a[5]; RoomStatus status=(RoomStatus)a[6];
            if(n==null) { if(status==RoomStatus.OCCUPIED) throw invalid();
                n=generated(c,"INSERT dbo.rooms(branch_id,room_type_id,room_code,floor_no,status) OUTPUT INSERTED.id VALUES(?,?,?,?,?)",b,type,code,floor,status);
            } else {
                if(branchOf(c,"room",n)!=b) throw denied();
                Object active=scalar(c,"SELECT id FROM dbo.contracts WHERE room_id=? AND status='ACTIVE'",n);
                if((active!=null)!=(status==RoomStatus.OCCUPIED)) throw invalid();
                if(active!=null && id(scalar(c,"SELECT room_type_id FROM dbo.rooms WHERE id=?",n))!=type) throw invalid();
                update(c,"UPDATE dbo.rooms SET room_type_id=?,room_code=?,floor_no=?,status=? WHERE id=? AND branch_id=?",type,code,floor,status,n,b);
            }
            audit(c,g,"SAVE","rooms",n,b); return one(c,RoomDTO.class,ROOMS+"r.id=?",n);
        }
        case "saveService": {
            role(g,Role.ADMIN); ServiceDTO d=(ServiceDTO)a[1]; requireText(d.code()); requireText(d.name()); requireText(d.unit());
            if(d.defaultPrice()==null || d.defaultPrice().signum()<0) throw invalid();
            long n=d.id();
            if(n==0) n=generated(c,"INSERT dbo.services(code,name,unit,default_price,calc_method,is_active) OUTPUT INSERTED.id VALUES(?,?,?,?,?,?)",d.code(),d.name(),d.unit(),d.defaultPrice(),d.calcMethod(),d.active());
            else update(c,"UPDATE dbo.services SET code=?,name=?,unit=?,default_price=?,calc_method=?,is_active=? WHERE id=?",d.code(),d.name(),d.unit(),d.defaultPrice(),d.calcMethod(),d.active(),n);
            audit(c,g,"SAVE","services",n,null); return one(c,ServiceDTO.class,SERVICE+" WHERE id=?",n);
        }
        case "saveStaff": {
            role(g,Role.ADMIN); StaffUserDTO d=(StaffUserDTO)a[1]; String pw=str(a[2]); requireText(d.username()); requireText(d.fullName());
            if(d.role()==Role.TENANT || d.role()==null || (d.role()!=Role.ADMIN && d.branchIds().isEmpty())) throw invalid();
            long n=d.id(); if(n!=0 && (!d.active() || d.role()!=Role.ADMIN) && scalar(c,"SELECT id FROM dbo.staff_users WITH (UPDLOCK,HOLDLOCK) WHERE id=? AND role='ADMIN' AND is_active=1",n)!=null && ((Number)scalar(c,"SELECT COUNT(*) FROM dbo.staff_users WITH (UPDLOCK,HOLDLOCK) WHERE role='ADMIN' AND is_active=1")).intValue()<=1) throw denied(); if(n==g.id && (!d.active() || d.role()!=Role.ADMIN)) throw denied();
            if(n==0) { password(pw); n=generated(c,"INSERT dbo.staff_users(username,password_hash,full_name,phone,role,is_active) OUTPUT INSERTED.id VALUES(?,?,?,?,?,?)",d.username(),Passwords.hash(pw),d.fullName(),d.phone(),d.role(),d.active()); }
            else {
                update(c,"UPDATE dbo.staff_users SET username=?,full_name=?,phone=?,role=?,is_active=? WHERE id=?",d.username(),d.fullName(),d.phone(),d.role(),d.active(),n);
                if(pw!=null && !pw.isBlank()) { password(pw); update(c,"UPDATE dbo.staff_users SET password_hash=? WHERE id=?",Passwords.hash(pw),n); }
                update(c,"DELETE dbo.staff_branches WHERE staff_id=?",n);
            }
            for(long b:d.branchIds()) update(c,"INSERT dbo.staff_branches(staff_id,branch_id) VALUES(?,?)",n,b);
            audit(c,g,"SAVE","staff_users",n,null);
            return replace(one(c,StaffUserDTO.class,"SELECT id,username,full_name,phone,role,is_active active FROM dbo.staff_users WHERE id=?",n),Map.of("branchIds",branches(c,n)));
        }
        case "saveTenant": {
            long b=id(a[1]); branchWrite(c,g,b,Role.MANAGER,Role.STAFF);
            TenantDTO d=(TenantDTO)a[2]; String user=str(a[3]),pw=str(a[4]); requireText(d.citizenId()); requireText(d.fullName()); requireText(d.phone());
            long n=d.id();
            if(n==0) {
                if(user!=null && !user.isBlank()) password(pw);
                n=generated(c,"INSERT dbo.tenants(citizen_id,username,password_hash,full_name,phone,gender,dob,hometown,temp_residence_status,is_portal_active) OUTPUT INSERTED.id VALUES(?,?,?,?,?,?,?,?,?,?)",
                    d.citizenId(),user==null||user.isBlank()?null:user,user==null||user.isBlank()?null:Passwords.hash(pw),d.fullName(),d.phone(),d.gender(),d.dob(),d.hometown(),d.tempResidenceStatus(),user!=null&&!user.isBlank());
            } else {
                Object other=scalar(c,"SELECT r.branch_id FROM dbo.contracts x JOIN dbo.rooms r ON r.id=x.room_id WHERE x.tenant_id=? AND x.status='ACTIVE'",n);
                if(other!=null) branchWrite(c,g,id(other),Role.MANAGER,Role.STAFF);
                update(c,"UPDATE dbo.tenants SET citizen_id=?,full_name=?,phone=?,gender=?,dob=?,hometown=?,temp_residence_status=? WHERE id=?",d.citizenId(),d.fullName(),d.phone(),d.gender(),d.dob(),d.hometown(),d.tempResidenceStatus(),n);
                if(user!=null && !user.isBlank()) {
                    update(c,"UPDATE dbo.tenants SET username=?,is_portal_active=1 WHERE id=?",user,n);
                    if(pw!=null&&!pw.isBlank()) { password(pw); update(c,"UPDATE dbo.tenants SET password_hash=? WHERE id=?",Passwords.hash(pw),n); }
                }
            }
            audit(c,g,"SAVE","tenants",n,b); return one(c,TenantDTO.class,TENANTS+" AND n.id=?",n);
        }
        case "setRoomRate": case "setUtilityRate": {
            long b=id(a[1]); branchWrite(c,g,b,Role.MANAGER);
            BigDecimal price=(BigDecimal)a[3]; LocalDate date=(LocalDate)a[4];
            if(price==null||price.signum()<=0||date==null) throw invalid();
            boolean room=m.equals("setRoomRate"); if(!room && date.getDayOfMonth()!=1) throw invalid(); String table=room?"room_rates":"utility_rates";
            String col=room?"room_type_id":"utility_type"; Object key=a[2];
            Object last=scalar(c,"SELECT MAX(valid_from) FROM dbo."+table+" WITH (UPDLOCK,HOLDLOCK) WHERE branch_id=? AND "+col+"=?",b,key);
            if(date.isBefore(LocalDate.now()) && (room || last!=null || !date.equals(LocalDate.now().withDayOfMonth(1)))) throw invalid();
            if(last!=null && !((java.sql.Date)last).toLocalDate().isBefore(date)) throw invalid();
            update(c,"UPDATE dbo."+table+" SET valid_to=? WHERE branch_id=? AND "+col+"=? AND valid_to IS NULL",date,b,key);
            String pc=room?"monthly_price":"unit_price";
            long n=generated(c,"INSERT dbo."+table+"(branch_id,"+col+","+pc+",valid_from) OUTPUT INSERTED.id VALUES(?,?,?,?)",b,key,price,date);
            audit(c,g,"CREATE",table,n,b);
            if(room) return one(c,RoomRateDTO.class,"SELECT x.id,b.id branch_id,b.name branch_name,t.id room_type_id,t.name room_type_name,x.monthly_price,x.valid_from,x.valid_to FROM dbo.room_rates x JOIN dbo.branches b ON b.id=x.branch_id JOIN dbo.room_types t ON t.id=x.room_type_id WHERE x.id=?",n);
            return one(c,UtilityRateDTO.class,"SELECT x.id,b.id branch_id,b.name branch_name,x.utility_type,x.unit_price,x.valid_from,x.valid_to FROM dbo.utility_rates x JOIN dbo.branches b ON b.id=x.branch_id WHERE x.id=?",n);
        }
        case "createContract": {
            CreateContractRequest d=(CreateContractRequest)a[1]; branchWrite(c,g,branchOf(c,"room",d.roomId()),Role.MANAGER);
            String members="["+String.join(",",d.memberIds().stream().map(Object::toString).toList())+"]";
            String services="["+String.join(",",d.services().stream().map(x->"{\"service_id\":"+x.serviceId()+",\"quantity\":"+x.quantity()+"}").toList())+"]";
            proc(c,"EXEC dbo.sp_CreateContract @contract_no=?,@room_id=?,@tenant_id=?,@staff_id=?,@start_date=?,@end_date=?,@agreed_rent=?,@deposit_amount=?,@initial_electric=?,@initial_water=?,@member_ids=?,@services=?",
                d.contractNo(),d.roomId(),d.tenantId(),g.id,d.startDate(),d.endDate(),d.agreedRent(),d.depositAmount(),d.initialElectric(),d.initialWater(),members,services);
            return contracts(c,"c.contract_no=?",d.contractNo()).get(0);
        }
        case "terminateContract": {
            var d=(TerminateContractRequest)a[1]; branchWrite(c,g,branchOf(c,"contract",d.contractId()),Role.MANAGER);
            proc(c,"EXEC dbo.sp_TerminateContract @contract_id=?,@staff_id=?,@return_date=?,@deposit_deduction=?,@deduction_reason=?",d.contractId(),g.id,d.returnDate(),d.depositDeduction(),d.deductionReason());
            return scalar(c,"SELECT refund_amount FROM dbo.contracts WHERE id=?",d.contractId());
        }
        case "recordMeterReading": {
            var d=(MeterReadingRequest)a[1]; branchWrite(c,g,branchOf(c,"contract",d.contractId()),Role.MANAGER,Role.STAFF);
            proc(c,"EXEC dbo.sp_RecordMeterReading @contract_id=?,@staff_id=?,@billing_year=?,@billing_month=?,@elec_new=?,@water_new=?,@note=?,@elec_replaced_usage=?,@water_replaced_usage=?,@elec_reset=?,@water_reset=?,@edit=?",
                d.contractId(),g.id,d.billingYear(),d.billingMonth(),d.elecNew(),d.waterNew(),d.note(),d.elecReplacedUsage()==null?0:d.elecReplacedUsage(),d.waterReplacedUsage()==null?0:d.waterReplacedUsage(),d.elecReset(),d.waterReset(),d.edit());
            return one(c,MeterReadingDTO.class,METERS+"m.contract_id=? AND m.billing_year=? AND m.billing_month=?",d.contractId(),d.billingYear(),d.billingMonth());
        }
        case "generateMonthlyInvoice": {
            long n=id(a[1]); branchWrite(c,g,branchOf(c,"contract",n),Role.MANAGER);
            proc(c,"EXEC dbo.sp_GenerateMonthlyInvoice @contract_id=?,@staff_id=?,@period_from=?,@period_to=?",n,g.id,a[2],a[3]);
            LocalDate d=(LocalDate)a[2]; return invoices(c,"c.id=? AND i.billing_year=? AND i.billing_month=? AND i.status<>'CANCELLED'",n,d.getYear(),d.getMonthValue()).get(0);
        }
        case "cancelInvoice": {
            long n=id(a[1]); branchWrite(c,g,branchOf(c,"invoice",n),Role.MANAGER);
            proc(c,"EXEC dbo.sp_CancelInvoice @invoice_id=?,@staff_id=?,@reason=?",n,g.id,a[2]); return null;
        }
        case "recordPayment": {
            long n=id(a[1]); branchWrite(c,g,branchOf(c,"invoice",n),Role.MANAGER,Role.STAFF);
            proc(c,"EXEC dbo.sp_RecordPayment @invoice_id=?,@staff_id=?,@amount=?,@payment_method=?,@note=?",n,g.id,a[2],a[3],a[4]);
            return one(c,PaymentDTO.class,"SELECT TOP 1 p.id,p.receipt_no,p.invoice_id,i.invoice_no,p.amount,p.payment_method,p.paid_at,u.full_name received_by_name,p.note FROM dbo.payments p JOIN dbo.invoices i ON i.id=p.invoice_id JOIN dbo.staff_users u ON u.id=p.received_by WHERE p.invoice_id=? ORDER BY p.id DESC",n);
        }
        case "createTenantTicket": {
            tenant(g); long n=id(a[1]);
            if(scalar(c,"SELECT id FROM dbo.contracts WHERE id=? AND tenant_id=? AND status='ACTIVE'",n,g.id)==null) throw denied();
            proc(c,"EXEC dbo.sp_CreateTenantTicket @contract_id=?,@tenant_id=?,@category=?,@title=?,@description=?",n,g.id,a[2],a[3],a[4]);
            var list=rows(c,MaintenanceTicketDTO.class,TICKETS+"c.id=? AND c.tenant_id=? ORDER BY t.id DESC",n,g.id); return list.get(0);
        }
        case "cancelTenantTicket": {
            tenant(g); proc(c,"EXEC dbo.sp_CancelTenantTicket @ticket_id=?,@tenant_id=?",a[1],g.id); return null;
        }
        case "processTicket": {
            var d=(TicketProcessRequest)a[1]; role(g,Role.MANAGER,Role.STAFF);
            if(d.roomId()!=null) branchWrite(c,g,branchOf(c,"room",d.roomId()),Role.MANAGER,Role.STAFF);
            if(d.ticketId()!=null) branchWrite(c,g,branchOf(c,"ticket",d.ticketId()),Role.MANAGER,Role.STAFF);
            proc(c,"EXEC dbo.sp_ProcessTicket @staff_id=?,@action=?,@ticket_id=?,@room_id=?,@category=?,@title=?,@description=?,@repair_cost=?,@payer_type=?,@charge_method=?,@handled_by=?",
                g.id,d.action(),d.ticketId(),d.roomId(),d.category(),d.title(),d.description(),d.repairCost()==null?0:d.repairCost(),d.payerType()==null?PayerType.OWNER:d.payerType(),d.chargeMethod(),d.handledById());
            if(d.ticketId()!=null) return one(c,MaintenanceTicketDTO.class,TICKETS+"t.id=?",d.ticketId());
            return rows(c,MaintenanceTicketDTO.class,TICKETS+"r.id=? ORDER BY t.id DESC",d.roomId()).get(0);
        }
        default: return report(c,g,m,a,branch);
        }
    }

    private static Object report(Connection c,Grant g,String m,Object[] a,Long branch) throws Exception {
        String f=m.equals("getDashboardSummary") ? staffScope(c,g,branch) : scope(c,g,branch,Role.ADMIN,Role.MANAGER);
        switch(m) {
        case "getRevenueReport": return rows(c,RevenueReportRow.class,"SELECT v.branch_id,v.branch_name,v.revenue_year [year],v.revenue_month [month],v.total_billed,v.total_collected FROM dbo.v_MonthlyBranchRevenue v JOIN dbo.branches b ON b.id=v.branch_id WHERE "+f+" AND v.revenue_year=? ORDER BY v.revenue_month",a[2]);
        case "getOverdueInvoices": return rows(c,OverdueReportRow.class,"SELECT v.branch_id,v.branch_name,v.room_code,v.tenant_name,v.tenant_phone,v.contract_no,v.invoice_no,v.billing_month,v.billing_year,v.total_amount,v.paid_amount,v.remaining_debt,v.due_date,v.overdue_days,v.invoice_status status FROM dbo.v_OverdueInvoices v JOIN dbo.branches b ON b.id=v.branch_id WHERE "+f);
        case "getDepositSummary": return rows(c,DepositReportRow.class,"SELECT v.branch_id,v.branch_name,v.total_contracts,v.active_contracts,v.total_deposit_received total_received,v.total_deposit_held total_held,v.total_deposit_deducted total_deducted,v.total_deposit_refunded total_refunded FROM dbo.v_DepositSummary v JOIN dbo.branches b ON b.id=v.branch_id WHERE "+f);
        case "getUtilityTop10": return rows(c,UtilityTopRow.class,"""
            SELECT branch_id,branch_name,room_code,utility_type,unit,usage,rank_in_branch FROM (
            SELECT b.id branch_id,b.name branch_name,r.room_code,v.utility_type,v.unit,v.usage,
            ROW_NUMBER() OVER(PARTITION BY b.id,v.utility_type ORDER BY v.usage DESC,r.id) rank_in_branch
            FROM dbo.meter_readings m JOIN dbo.contracts c ON c.id=m.contract_id JOIN dbo.rooms r ON r.id=c.room_id
            JOIN dbo.branches b ON b.id=r.branch_id CROSS APPLY (VALUES
            ('ELECTRIC','kWh',m.elec_new-m.elec_old+m.elec_replaced_usage),
            ('WATER','m3',m.water_new-m.water_old+m.water_replaced_usage)) v(utility_type,unit,usage)
            WHERE """+" "+f+" AND m.billing_year=? AND m.billing_month=?) z WHERE rank_in_branch<=10",a[2],a[3]);
        case "getMaintenanceCostReport": return rows(c,MaintenanceCostRow.class,"""
            SELECT t.category,COUNT(*) ticket_count,SUM(CASE WHEN t.payer_type='OWNER' THEN t.repair_cost ELSE 0 END) owner_cost,
            SUM(CASE WHEN t.payer_type='TENANT' THEN t.repair_cost ELSE 0 END) tenant_cost,SUM(t.repair_cost) total_cost,
            CAST(0 AS bit) total_row FROM dbo.maintenance_tickets t JOIN dbo.rooms r ON r.id=t.room_id
            JOIN dbo.branches b ON b.id=r.branch_id WHERE """+" "+f+" AND t.status='RESOLVED' AND t.resolved_at>=? AND t.resolved_at<DATEADD(day,1,?) GROUP BY t.category",a[2],a[3]);
        case "getProfitReport": return rows(c,ProfitReportRow.class,"""
            SELECT v.branch_id,v.branch_name,v.revenue_year [year],v.revenue_month [month],
            v.total_billed billed_amount,v.total_collected collected_amount,ISNULL(x.cost,0) repair_cost
            FROM dbo.v_MonthlyBranchRevenue v JOIN dbo.branches b ON b.id=v.branch_id
            OUTER APPLY(SELECT SUM(t.repair_cost) cost FROM dbo.maintenance_tickets t JOIN dbo.rooms r ON r.id=t.room_id
            WHERE r.branch_id=b.id AND t.status='RESOLVED' AND YEAR(t.resolved_at)=v.revenue_year AND MONTH(t.resolved_at)=v.revenue_month) x
            WHERE """+" "+f+" AND v.revenue_year=?",a[2]);
        case "getDashboardSummary": {
            var occ=rows(c,BranchOccupancyDTO.class,"SELECT b.id branch_id,b.name branch_name,COUNT(r.id) total_rooms,SUM(CASE WHEN r.status='OCCUPIED' THEN 1 ELSE 0 END) occupied_rooms,SUM(CASE WHEN r.status='AVAILABLE' THEN 1 ELSE 0 END) available_rooms,SUM(CASE WHEN r.status='MAINTENANCE' THEN 1 ELSE 0 END) maintenance_rooms FROM dbo.branches b LEFT JOIN dbo.rooms r ON r.branch_id=b.id WHERE "+f+" GROUP BY b.id,b.name");
            int total=0,occupied=0,available=0,maintenance=0;
            for(var o:occ){total+=o.totalRooms();occupied+=o.occupiedRooms();available+=o.availableRooms();maintenance+=o.maintenanceRooms();}
            BigDecimal billed=BigDecimal.ZERO,collected=BigDecimal.ZERO,overdue=BigDecimal.ZERO,deposit=BigDecimal.ZERO; int count=0,tickets=0;
            try(var p=statement(c,"SELECT ISNULL(SUM(v.total_billed),0),ISNULL(SUM(v.total_collected),0) FROM dbo.v_MonthlyBranchRevenue v JOIN dbo.branches b ON b.id=v.branch_id WHERE "+f+" AND v.revenue_year=YEAR(GETDATE()) AND v.revenue_month=MONTH(GETDATE())");var r=p.executeQuery()) {r.next();billed=r.getBigDecimal(1);collected=r.getBigDecimal(2);}
            try(var p=statement(c,"SELECT ISNULL(SUM(v.remaining_debt),0),COUNT(*) FROM dbo.v_OverdueInvoices v JOIN dbo.branches b ON b.id=v.branch_id WHERE "+f);var r=p.executeQuery()){r.next();overdue=r.getBigDecimal(1);count=r.getInt(2);}
            deposit=(BigDecimal)scalar(c,"SELECT ISNULL(SUM(v.total_deposit_held),0) FROM dbo.v_DepositSummary v JOIN dbo.branches b ON b.id=v.branch_id WHERE "+f);
            tickets=((Number)scalar(c,"SELECT COUNT(*) FROM dbo.maintenance_tickets t JOIN dbo.rooms r ON r.id=t.room_id JOIN dbo.branches b ON b.id=r.branch_id WHERE "+f+" AND t.status IN ('PENDING','IN_PROGRESS')")).intValue();
            return new DashboardSummaryDTO(occ.size(),total,occupied,available,maintenance,billed,collected,overdue,count,deposit,tickets,occ);
        }
        default: throw new ServiceException(0,"Chức năng chưa được hỗ trợ.");
        }
    }
}









