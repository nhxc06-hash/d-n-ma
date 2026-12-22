from pathlib import Path
from reportlab.pdfgen import canvas
from reportlab.lib.colors import HexColor
from reportlab.pdfbase import pdfmetrics
from reportlab.pdfbase.ttfonts import TTFont
from reportlab.lib.utils import simpleSplit

root=Path(__file__).resolve().parents[1]
for n,f in [("A","arial.ttf"),("AB","arialbd.ttf")]:
 pdfmetrics.registerFont(TTFont(n,str(Path("C:/Windows/Fonts")/f)))
c=canvas.Canvas(str(root/"docs/Slide_thuyet_trinh/Slide.pdf"),pagesize=(960,540))
navy="#122D42"; teal="#087E83"; pale="#EEF4F5"; ink="#17364A"; gold="#EAB65C"
def rect(x,y,w,h,color):
 c.setFillColor(HexColor(color));c.rect(x,y,w,h,fill=1,stroke=0)
def text(x,y,t,size=20,font="A",color=ink):
 c.setFillColor(HexColor(color));c.setFont(font,size);c.drawString(x,y,t)
def wrap(x,y,t,width,size=20,font="A",color=ink):
 for line in simpleSplit(t,font,size,width):
  text(x,y,line,size,font,color);y-=size*1.35
 return y
def start(title,n):
 rect(0,0,960,540,"#FFFFFF");rect(0,0,13,540,teal)
 text(48,488,title,30,"AB");rect(48,470,864,2,teal)
 text(48,22,"NHÓM 2  /  QUẢN LÝ CHUỖI NHÀ TRỌ",10,"AB",teal)
 text(875,22,f"{n:02}",12,"AB",teal)
def end(): c.showPage()
rect(0,0,960,540,navy);rect(0,0,16,540,teal)
text(65,440,"ĐỒ ÁN CƠ SỞ DỮ LIỆU",16,"AB",gold)
wrap(65,350,"Hệ thống quản lý vận hành chuỗi nhà trọ",790,43,"AB","#FFFFFF")
text(65,155,"Java Swing  ·  JDBC  ·  SQL Server",23,"A","#CDE4E7")
text(65,85,"Nhóm 2  |  Lớp 75DCHT22",17,"A","#FFFFFF");end()
slides=[
 ("Bài toán và phạm vi",["Quản lý tập trung nhiều cơ sở, phòng và khách thuê.","Theo dõi hợp đồng, chỉ số, hóa đơn, thanh toán và sự cố.","Lưu lịch sử giá và phân quyền theo cơ sở."]),
 ("Bốn vai trò",["A01  Chủ chuỗi quản lý cơ sở và tài khoản.","A02  Quản lý hợp đồng, giá và báo cáo tại cơ sở.","A03  Nhân viên ghi chỉ số, thu tiền và xử lý sự cố.","A04  Khách xem dữ liệu cá nhân và gửi yêu cầu."]),
 ("Thiết kế cơ sở dữ liệu",["18 bảng liên kết bằng khóa chính và khóa ngoại.","Hợp đồng liên kết phòng, khách, người ở ghép và dịch vụ.","Hóa đơn lưu dòng chi tiết; phiếu thu ghi từng lần thanh toán.","Chỉ mục lọc giới hạn hợp đồng và hóa đơn đang hiệu lực."]),
 ("Kiến trúc ứng dụng",["Swing hiển thị màn hình theo vai trò.","JDBC Gateway kiểm tra phiên và phạm vi cơ sở.","SQL Server thực thi thủ tục, ràng buộc và trigger.","Tham số truy vấn được truyền qua PreparedStatement."]),
 ("Lập hợp đồng và thanh lý",["Khóa phòng, kiểm tra tình trạng và sức chứa.","Lưu hợp đồng, người ở ghép, dịch vụ và nhật ký.","Khi thanh lý, kiểm tra công nợ và sự cố còn mở.","Hoàn cọc bằng tiền cọc trừ khấu trừ."]),
 ("Ví dụ chốt hóa đơn",["Tiền phòng   3.500.000 đồng","Điện   120 × 3.800 = 456.000 đồng","Nước   8 × 25.000 = 200.000 đồng","Dịch vụ   250.000 đồng","Tổng   4.406.000 đồng"]),
 ("Thanh toán và sự cố",["Thu 3.000.000 đồng, còn nợ 1.406.000 đồng.","Thu đủ phần còn lại để chuyển hóa đơn sang PAID.","Khách gửi phiếu; nhân viên tiếp nhận và ghi chi phí.","Phí khách chịu được tính một lần qua hóa đơn hoặc cọc."]),
 ("Kiểm thử",["Java biên dịch thành công với đích Java 17.","32/32 kiểm thử giao diện đạt trên dữ liệu giả lập.","Bộ SQL và T01–T12 có kịch bản chạy riêng.","Cần kiểm thử JDBC và SQL Server trên máy chủ trước nghiệm thu."]),
 ("Trình diễn",["Đăng nhập và chọn cơ sở, xem trạng thái phòng.","Lập hợp đồng, ghi chỉ số và chốt hóa đơn.","Thu tiền từng phần, tra cứu bằng tài khoản khách.","Gửi và xử lý sự cố, xem báo cáo."]),
 ("Kết luận",["Đã tích hợp mã nguồn Swing, JDBC và bộ script SQL.","Tài liệu thiết kế, báo cáo và kịch bản demo nằm trong kho.","Bước nghiệm thu còn lại là chạy SQL Server và đối soát thực tế.","Hướng mở rộng gồm thanh toán trực tuyến và công tơ IoT."])
]
for i,(title,items) in enumerate(slides,2):
 start(title,i)
 y=414
 for j,item in enumerate(items):
  rect(51,y-4,7,26,teal if j%2==0 else gold)
  y=wrap(77,y+2,item,820,21,"AB" if title=="Ví dụ chốt hóa đơn" and j==4 else "A")-23
 end()
c.save()

