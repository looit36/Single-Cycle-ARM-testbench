# Nhiem vu: to mau hinh datapath (datapath.tex)

Chi sua file `datapath.tex` (TikZ, standalone). Khong doi toa do, kich thuoc, noi dung chu, vi tri khoi hay day noi. Chi them mau.
Doc `_unslop_rules.md` truoc neu viet comment. Bo qua GEMINI.md.

Yeu cau:
1. Dinh nghia mau bang `\definecolor` (hoac xcolor `rgb`) ngay sau `\usepackage{mathptmx}`: mau nhat, dep khi in, chu den van doc ro tren nen mau.
   - Bo nho (Instruction Memory, Data Memory): xanh la nhat (vd. 198,230,198).
   - Register File, thanh ghi PC: xanh duong nhat (vd. 190,215,240).
   - ALU, cac bo cong (pcadd1, pcadd2, adder): cam/vang nhat (vd. 255,224,170).
   - Mux (hinh thang): tim nhat (vd. 220,205,235).
   - Extend (Extend/ExtImm), CondLogic/condcheck, Flags: hong nhat hoac xam nhat.
   - Khoi Controller/Decoder (neu co): vang nhat.
2. Chi doi `fill=` trong cac lenh ve khoi (dang `\draw[blk] ...`): them style moi trong phan khai bao tikzpicture, vd. `blkmem/.style={blk, fill=memcol}`, `blkreg`, `blkalu`, `blkmux`, `blkmisc`, roi thay `blk` bang style thich hop o tung khoi. Giu `line width=0.8pt`, vien den.
3. Day du lieu giu den, day dieu khien giu xanh duong net dut nhu cu. Khong doi.
4. Khong them package la, khong them thu vien TikZ moi (xcolor da co qua tikz).
5. Khong de nen mau che chu hoac day. Moi khoi phai con chu den ro rang.
6. Sau khi sua, ghi vao `_task_color_done.txt`: bang ngan "khoi -> style/mau" da ap dung.
