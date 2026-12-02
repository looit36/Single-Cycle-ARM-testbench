"""Render a representative waveform (PNG) from a VCD file written by the testbench.

Usage:  python make_waveform.py <in.vcd> <out.png> [t_start_ns] [t_end_ns]
Needs:  matplotlib
"""
import sys
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt

vcd, out = sys.argv[1], sys.argv[2]
t0 = float(sys.argv[3]) if len(sys.argv) > 3 else 0.0
t1 = float(sys.argv[4]) if len(sys.argv) > 4 else 1e9

# (hierarchical name, label, kind)  kind: bit | hex | bin
WANT = [
    ("tb_top.clk", "clk", "bit"),
    ("tb_top.reset", "reset", "bit"),
    ("tb_top.dut.PC", "PC", "hex"),
    ("tb_top.dut.Instr", "Instr", "hex"),
    ("tb_top.dut.u_arm.RegWrite", "RegWrite", "bit"),
    ("tb_top.dut.MemWrite", "MemWrite", "bit"),
    ("tb_top.dut.u_arm.PCSrc", "PCSrc", "bit"),
    ("tb_top.dut.u_arm.u_ctrl.u_cl.Flags", "Flags NZCV", "bin"),
    ("tb_top.dut.DataAdr", "ALUResult/DataAdr", "hex"),
    ("tb_top.dut.WriteData", "WriteData", "hex"),
    ("tb_top.dut.ReadData", "ReadData", "hex"),
    ("tb_top.dut.u_arm.u_dp.Result", "Result", "hex"),
]

ids, scope, timescale = {}, [], 1.0
changes = {}          # id -> [(t, value)]
t = 0
with open(vcd) as f:
    for line in f:
        s = line.strip()
        if s.startswith("$timescale"):
            body = s if "$end" in s else s + " " + next(f).strip()
            txt = body.replace("$timescale", "").replace("$end", "").strip()
            num = int("".join(c for c in txt if c.isdigit()) or 1)
            unit = "".join(c for c in txt if c.isalpha())
            timescale = num * {"ps": 1e-3, "ns": 1.0, "us": 1e3}.get(unit, 1.0)
        elif s.startswith("$scope"):
            scope.append(s.split()[2])
        elif s.startswith("$upscope"):
            scope.pop()
        elif s.startswith("$var"):
            p = s.split()
            name = ".".join(scope + [p[4]])
            ids.setdefault(p[3], []).append(name)
        elif s.startswith("#"):
            t = int(s[1:]) * timescale
        elif s and s[0] in "01xXzZ" and not s.startswith("$"):
            changes.setdefault(s[1:], []).append((t, s[0]))
        elif s and s[0] in "bB":
            v, i = s[1:].split()
            changes.setdefault(i, []).append((t, v))

rows = []
for name, label, kind in WANT:
    for i, names in ids.items():
        if name in names:
            rows.append((label, kind, changes.get(i, [])))
            break

tend = min(t1, max(c[-1][0] for _, _, c in rows if c))
fig, axes = plt.subplots(len(rows), 1, figsize=(15, 0.62 * len(rows) + 1), sharex=True)
for ax, (label, kind, ch) in zip(axes, rows):
    ch = [(tt, v) for tt, v in ch]
    pts = [c for c in ch if c[0] <= tend]
    ax.set_ylabel(label, rotation=0, ha="right", va="center", fontsize=8)
    ax.set_yticks([])
    for sp in ("top", "right", "left"):
        ax.spines[sp].set_visible(False)
    if kind == "bit":
        xs, ys, last = [], [], None
        for tt, v in pts:
            y = 1 if v == "1" else 0
            if last is not None:
                xs.append(tt); ys.append(last)
            xs.append(tt); ys.append(y); last = y
        xs.append(tend); ys.append(last if last is not None else 0)
        ax.plot(xs, ys, drawstyle="steps-post", lw=1.2)
        ax.set_ylim(-0.3, 1.3)
    else:
        for k, (tt, v) in enumerate(pts):
            nxt = pts[k + 1][0] if k + 1 < len(pts) else tend
            if nxt < t0 or tt > tend:
                continue
            if set(v) <= set("01"):
                txt = ("%08X" % int(v, 2)) if kind == "hex" else v.zfill(4)
            else:
                txt = "x"
            ax.axvspan(max(tt, t0), nxt, ymin=0.15, ymax=0.85, fill=False, lw=0.8)
            if nxt - tt > 4:
                ax.text((max(tt, t0) + nxt) / 2, 0.5, txt, ha="center", va="center",
                        fontsize=7, transform=ax.get_xaxis_transform())
        ax.set_ylim(0, 1)
    ax.set_xlim(t0, tend)
axes[-1].set_xlabel("time (ns)")
fig.suptitle("ARM single-cycle DUT - test INTEG_BOOK_TAKEN (ADD SUB AND ORR STR LDR SUBS BEQ)", fontsize=10)
fig.tight_layout()
fig.savefig(out, dpi=130)
print("written", out)
