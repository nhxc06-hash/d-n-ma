from pathlib import Path
import hashlib
import zipfile

root=Path(__file__).resolve().parents[1]
handoff=root.parent/"Ban_giao"
backup=handoff/"QuanLyNhaTro_DemoBanGiao.bak"
checksum=handoff/"QuanLyNhaTro_DemoBanGiao.bak.sha256.txt"
if not backup.is_file() or not checksum.is_file():
 raise SystemExit("Place the verified backup and checksum in Ban_giao first.")
actual=hashlib.sha256(backup.read_bytes()).hexdigest().upper()
if actual != checksum.read_text(encoding="ascii").strip().upper():
 raise SystemExit("Backup checksum mismatch.")
output=handoff/"QuanLyNhaTro_BanGiao.zip"
with zipfile.ZipFile(output,"w",compression=zipfile.ZIP_DEFLATED,compresslevel=6) as z:
 for p in root.rglob("*"):
  rel=p.relative_to(root)
  if not p.is_file() or any(part in {".git","target","__pycache__",".codex"} for part in rel.parts):
   continue
  if p.suffix.lower() in {".bak",".trn",".log"}: continue
  z.write(p,"QuanLyNhaTro/"+rel.as_posix())
 z.write(backup,"Ban_giao/"+backup.name)
 z.write(checksum,"Ban_giao/"+checksum.name)
 z.writestr("BAT_DAU.txt","Mo QuanLyNhaTro/README.md. Tren may da cai CSDL mau, chay Chay_demo.cmd. May moi can khoi phuc backup hoac chay Install-Demo.ps1.\n".encode("utf-8-sig"))
print(output)
