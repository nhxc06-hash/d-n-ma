from pathlib import Path
from xml.sax.saxutils import escape
import re
from reportlab.lib import colors
from reportlab.lib.enums import TA_CENTER
from reportlab.lib.pagesizes import A4
from reportlab.lib.styles import ParagraphStyle
from reportlab.lib.units import mm
from reportlab.pdfbase import pdfmetrics
from reportlab.pdfbase.ttfonts import TTFont
from reportlab.platypus import SimpleDocTemplate, Paragraph, Spacer, Table, TableStyle, PageBreak

root = Path(__file__).resolve().parents[1]
fonts = Path("C:/Windows/Fonts")
pdfmetrics.registerFont(TTFont("Report", str(fonts / "arial.ttf")))
pdfmetrics.registerFont(TTFont("ReportBold", str(fonts / "arialbd.ttf")))
pdfmetrics.registerFontFamily("Report", normal="Report", bold="ReportBold")
ink = colors.HexColor("#18344A")
styles = {
 "title": ParagraphStyle("title", fontName="ReportBold", fontSize=19, leading=25, textColor=ink, spaceAfter=16),
 "head": ParagraphStyle("head", fontName="ReportBold", fontSize=14, leading=19, textColor=ink, spaceBefore=12, spaceAfter=8, keepWithNext=True),
 "body": ParagraphStyle("body", fontName="Report", fontSize=10.5, leading=15, spaceAfter=8),
 "cell": ParagraphStyle("cell", fontName="Report", fontSize=9.5, leading=13),
}
def para(text, style="body"):
 return Paragraph(escape(text), styles[style])
lines=(root/"docs/Bao_cao_tong_ket/Bao_cao.md").read_text(encoding="utf-8-sig").splitlines()
story=[]
i=0
while i<len(lines):
 line=lines[i].strip()
 if not line: i+=1; continue
 if line.startswith("# "): story.append(para(line[2:],"title"))
 elif line.startswith("## "): story.append(para(line[3:],"head"))
 elif line.startswith("|"):
  data=[]
  while i<len(lines) and lines[i].strip().startswith("|"):
   cells=[v.strip() for v in lines[i].strip().strip("|").split("|")]
   if not all(re.fullmatch(r"[-: ]+",v) for v in cells):
    data.append([para(v,"cell") for v in cells])
   i+=1
  if data:
   table=Table(data,colWidths=[34*mm,136*mm],repeatRows=1,hAlign="LEFT")
   table.setStyle(TableStyle([("BACKGROUND",(0,0),(-1,0),colors.HexColor("#DDEAF1")),
    ("VALIGN",(0,0),(-1,-1),"TOP"),("GRID",(0,0),(-1,-1),0.4,colors.HexColor("#B9C9D3")),
    ("LEFTPADDING",(0,0),(-1,-1),7),("RIGHTPADDING",(0,0),(-1,-1),7),
    ("TOPPADDING",(0,0),(-1,-1),5),("BOTTOMPADDING",(0,0),(-1,-1),5)]))
   story.extend([table,Spacer(1,9)])
  continue
 else: 
  if line.startswith('Mười truy vấn Q01'): story.append(PageBreak())
  story.append(para(line))
 i+=1
def footer(canvas,doc):
 canvas.setFont("Report",9);canvas.setFillColor(ink)
 canvas.drawString(20*mm,13*mm,"Nhóm 2 • Quản lý chuỗi nhà trọ")
 canvas.drawRightString(A4[0]-20*mm,13*mm,str(doc.page))
out=root/"docs/Bao_cao_tong_ket/Bao_cao.pdf"
doc=SimpleDocTemplate(str(out),pagesize=A4,leftMargin=20*mm,rightMargin=20*mm,topMargin=20*mm,bottomMargin=22*mm)
doc.build(story,onFirstPage=footer,onLaterPages=footer)
print(out)


