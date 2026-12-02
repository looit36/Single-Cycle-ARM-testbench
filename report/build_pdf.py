"""Build report/final_report.pdf from the three markdown parts.

Usage (from ARM_Verification/):  python report/build_pdf.py
Needs: pip install markdown ; Google Chrome or Microsoft Edge (headless print-to-pdf).
"""
import base64, pathlib, re, subprocess, sys, shutil
import markdown

root = pathlib.Path(__file__).resolve().parent.parent
rep = root / "report"
parts = ["architecture_analysis.md", "verification_plan.md", "final_report.md"]

title = """
<div class="cover">
<h1>PROJECT CUỐI KỲ – THIẾT KẾ SỐ VÀ VI XỬ LÝ</h1>
<h2>Design Verification of an ARM Single-Cycle Processor</h2>
<p>Môi trường kiểm chứng SystemVerilog cho CPU ARM Single-Cycle hỗ trợ 7 lệnh<br>
(ADD, SUB, AND, ORR, LDR, STR, BEQ) – ModelSim Intel FPGA</p>
<p class="small">Gồm: A. Phân tích kiến trúc · B. Verification Plan / Test Plan · C. Môi trường, kết quả, lỗi phát hiện, giới hạn</p>
</div>
"""

body = []
for p in parts:
    text = (rep / p).read_text(encoding="utf-8")
    # embed images as data URIs so the PDF is self-contained
    def emb(m):
        img = (rep / m.group(2)).resolve()
        data = base64.b64encode(img.read_bytes()).decode()
        return f"![{m.group(1)}](data:image/png;base64,{data})"
    text = re.sub(r"!\[(.*?)\]\((.*?\.png)\)", emb, text)
    body.append(markdown.markdown(text, extensions=["tables", "fenced_code"]))

css = """
@page { size: A4; margin: 14mm 12mm; }
body { font-family: 'Segoe UI', Arial, sans-serif; font-size: 10pt; line-height: 1.4; color: #111; }
h1 { font-size: 17pt; border-bottom: 2px solid #1f4e79; padding-bottom: 3px; color:#1f4e79; page-break-before: always; }
h2 { font-size: 13pt; color:#1f4e79; margin-top: 16px; }
.cover h1 { page-break-before: avoid; border: none; font-size: 22pt; margin-top: 60mm; text-align:center; }
.cover h2 { text-align:center; border:none; font-size: 15pt; }
.cover p { text-align:center; font-size: 11pt; } .small { color:#555; font-size: 9pt !important; }
table { border-collapse: collapse; width: 100%; margin: 8px 0; font-size: 8.5pt; page-break-inside: auto; }
tr { page-break-inside: avoid; }
th, td { border: 1px solid #999; padding: 3px 5px; vertical-align: top; }
th { background: #e8eef5; }
code { font-family: Consolas, monospace; font-size: 8.5pt; background:#f3f3f3; padding: 0 2px; }
pre { background:#f3f3f3; padding: 6px; font-size: 7.5pt; line-height: 1.2; overflow: hidden; white-space: pre-wrap; }
pre code { background: none; }
img { max-width: 100%; }
"""
html = f"<!doctype html><html><head><meta charset='utf-8'><title>Final report</title><style>{css}</style></head><body>{title}{''.join(body)}</body></html>"
html_path = rep / "_final_report.html"
html_path.write_text(html, encoding="utf-8")

browser = None
for c in [r"C:\Program Files\Google\Chrome\Application\chrome.exe",
          r"C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe",
          r"C:\Program Files\Microsoft\Edge\Application\msedge.exe"]:
    if pathlib.Path(c).exists():
        browser = c; break
if not browser:
    sys.exit("No Chrome/Edge found: open report/_final_report.html and print to PDF manually")

out = rep / "final_report.pdf"
subprocess.run([browser, "--headless", "--disable-gpu", "--no-pdf-header-footer",
                f"--print-to-pdf={out}", html_path.as_uri()], check=True)
html_path.unlink()
print("written", out)
