"""Generator wireframe low-fi (SVG) untuk Fresh Laundry.
Jalankan:  python -I wf.py   -> menghasilkan ../mobile/*.svg dan ../desktop/*.svg
SVG memakai <text> dan <rect> biasa supaya saat diimpor ke Figma setiap elemen jadi layer yang bisa diedit.
"""
import os, html

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.dirname(HERE)
FONT = "Inter, Arial, sans-serif"

# warna low-fi (abu-abu)
C_BG = "#FFFFFF"; C_PANEL = "#F3F4F6"; C_BOX = "#E5E7EB"; C_LINE = "#9CA3AF"
C_TXT = "#111827"; C_SUB = "#6B7280"; C_DARK = "#374151"; C_MID = "#D1D5DB"

def esc(s): return html.escape(str(s), quote=True)

def wrap(text, width, size):
    cw = size * 0.55
    maxc = max(4, int(width / cw))
    out, line = [], ""
    for w in str(text).split():
        if len(line) + len(w) + (1 if line else 0) > maxc:
            out.append(line); line = w
        else:
            line = (line + " " + w) if line else w
    if line: out.append(line)
    return out or [""]


class Canvas:
    def __init__(self, w):
        self.w = w; self.el = []
    def rect(self, x, y, w, h, fill=C_BOX, stroke=None, r=8, sw=1, dash=None, name=None):
        a = f' stroke="{stroke}" stroke-width="{sw}"' if stroke else ""
        if dash: a += f' stroke-dasharray="{dash}"'
        n = f' id="{esc(name)}"' if name else ""
        self.el.append(f'<rect{n} x="{x}" y="{y}" width="{w}" height="{h}" rx="{r}" fill="{fill}"{a}/>')
    def text(self, x, y, s, size=14, weight=400, color=C_TXT, anchor="start"):
        self.el.append(f'<text x="{x}" y="{y}" font-family="{FONT}" font-size="{size}" font-weight="{weight}" fill="{color}" text-anchor="{anchor}">{esc(s)}</text>')
    def para(self, x, y, s, width, size=14, weight=400, color=C_TXT, lh=1.4):
        lines = wrap(s, width, size)
        for i, l in enumerate(lines):
            self.text(x, y + size + i * size * lh, l, size, weight, color)
        return int(len(lines) * size * lh + 4)
    def line(self, x1, y1, x2, y2, color=C_MID, sw=1):
        self.el.append(f'<line x1="{x1}" y1="{y1}" x2="{x2}" y2="{y2}" stroke="{color}" stroke-width="{sw}"/>')
    def circle(self, cx, cy, r, fill=C_BOX, stroke=None):
        a = f' stroke="{stroke}" stroke-width="1.5"' if stroke else ""
        self.el.append(f'<circle cx="{cx}" cy="{cy}" r="{r}" fill="{fill}"{a}/>')
    def image(self, x, y, w, h, label="Gambar"):
        self.rect(x, y, w, h, C_BOX, C_LINE, 6)
        self.line(x, y, x + w, y + h, C_LINE); self.line(x + w, y, x, y + h, C_LINE)
        self.text(x + w / 2, y + h / 2 + 5, label, 12, 500, C_SUB, "middle")


# ---------------- blok konten ----------------
# setiap blok: fungsi(c, x, y, w, desktop) -> tinggi
def B_title(t, sub=None):
    def f(c, x, y, w, d):
        c.text(x, y + 22, t, 22 if d else 20, 700)
        h = 32
        if sub: h += c.para(x, y + 30, sub, w, 13, color=C_SUB)
        return h + 8
    return f

def B_section(t, action=None):
    def f(c, x, y, w, d):
        c.text(x, y + 16, t, 16, 700)
        if action: c.text(x + w, y + 16, action, 13, 500, C_SUB, "end")
        return 28
    return f

def B_text(t, size=13, color=C_SUB, weight=400):
    return lambda c, x, y, w, d: c.para(x, y, t, w, size, weight, color) + 4

def B_input(label, ph="", h=44, icon=None):
    def f(c, x, y, w, d):
        c.text(x, y + 13, label, 12, 600, C_DARK)
        c.rect(x, y + 20, w, h, C_BG, C_LINE, 8)
        c.text(x + 12, y + 20 + h / 2 + 5, ph, 13, 400, C_SUB)
        if icon: c.text(x + w - 12, y + 20 + h / 2 + 5, icon, 13, 400, C_SUB, "end")
        return h + 32
    return f

def B_search(ph="Cari..."):
    def f(c, x, y, w, d):
        c.rect(x, y, w, 44, C_PANEL, C_LINE, 22)
        c.circle(x + 22, y + 22, 7, C_BG, C_SUB)
        c.text(x + 40, y + 27, ph, 13, 400, C_SUB)
        return 56
    return f

def B_button(label, kind="primary", full=True, bw=None):
    def f(c, x, y, w, d):
        ww = w if full else (bw or 160)
        if kind == "primary":
            c.rect(x, y, ww, 48, C_DARK, None, 10); col = "#FFFFFF"
        else:
            c.rect(x, y, ww, 48, C_BG, C_DARK, 10, 1.5); col = C_DARK
        c.text(x + ww / 2, y + 30, label, 14, 600, col, "middle")
        return 60
    return f

def B_buttons(items):
    """items: list of (label, kind)"""
    def f(c, x, y, w, d):
        n = len(items); gap = 12; bw = (w - gap * (n - 1)) / n
        for i, (l, k) in enumerate(items):
            B_button(l, k, False, bw)(c, x + i * (bw + gap), y, bw, d)
        return 60
    return f

def B_link(t, align="middle"):
    def f(c, x, y, w, d):
        xx = x + w / 2 if align == "middle" else (x + w if align == "end" else x)
        c.text(xx, y + 16, t, 13, 600, C_DARK, align)
        return 28
    return f

def B_image(h=140, label="Gambar / Ilustrasi"):
    return lambda c, x, y, w, d: (c.image(x, y, w, h, label), h + 12)[1]

def B_logo(label="LOGO"):
    def f(c, x, y, w, d):
        c.circle(x + w / 2, y + 44, 40, C_BOX, C_LINE)
        c.text(x + w / 2, y + 49, label, 13, 700, C_SUB, "middle")
        return 100
    return f

def B_chips(items, active=0):
    def f(c, x, y, w, d):
        xx = x
        for i, t in enumerate(items):
            tw = len(t) * 7.5 + 28
            c.rect(xx, y, tw, 34, C_DARK if i == active else C_BG, None if i == active else C_LINE, 17)
            c.text(xx + tw / 2, y + 22, t, 13, 600, "#FFFFFF" if i == active else C_DARK, "middle")
            xx += tw + 8
        return 46
    return f

def B_tabs(items, active=0):
    def f(c, x, y, w, d):
        tw = w / len(items)
        for i, t in enumerate(items):
            c.text(x + tw * i + tw / 2, y + 20, t, 14, 700 if i == active else 500, C_TXT if i == active else C_SUB, "middle")
            if i == active: c.rect(x + tw * i + 8, y + 32, tw - 16, 3, C_DARK, None, 2)
        c.line(x, y + 36, x + w, y + 36)
        return 48
    return f

def B_card(lines, badge=None, h=None, icon=True, action=None):
    """lines: [judul, sub1, sub2...]"""
    def f(c, x, y, w, d):
        hh = h or (30 + 20 * len(lines))
        c.rect(x, y, w, hh, C_BG, C_LINE, 12)
        tx = x + 16
        if icon:
            c.rect(x + 14, y + 14, 44, 44, C_BOX, None, 10); tx = x + 70
        c.text(tx, y + 30, lines[0], 15, 700)
        for i, l in enumerate(lines[1:]):
            c.text(tx, y + 52 + i * 20, l, 13, 400, C_SUB)
        if badge:
            bw = len(badge) * 7 + 20
            c.rect(x + w - bw - 12, y + 14, bw, 24, C_PANEL, C_LINE, 12)
            c.text(x + w - bw / 2 - 12, y + 30, badge, 11, 700, C_DARK, "middle")
        if action:
            c.text(x + w - 16, y + hh - 16, action, 13, 700, C_DARK, "end")
        return hh + 12
    return f

def B_stats(items, per_row_mobile=2):
    """items: [(label, value)]"""
    def f(c, x, y, w, d):
        n = len(items) if d else per_row_mobile
        gap = 16 if d else 10; cw = (w - gap * (n - 1)) / n; ch = 96 if d else 84
        rows = (len(items) + n - 1) // n
        for i, (l, v) in enumerate(items):
            r, k = divmod(i, n)
            xx, yy = x + k * (cw + gap), y + r * (ch + gap)
            c.rect(xx, yy, cw, ch, C_PANEL, C_LINE, 12)
            c.text(xx + 14, yy + 26, l, 12, 500, C_SUB)
            c.text(xx + 14, yy + 62, v, 22 if d else 18, 700)
        return rows * (ch + gap) + 4
    return f

def B_kv(rows, box=True):
    """rows: [(label, value)]"""
    def f(c, x, y, w, d):
        hh = 16 + 28 * len(rows)
        if box: c.rect(x, y, w, hh, C_BG, C_LINE, 12)
        for i, (k, v) in enumerate(rows):
            yy = y + 30 + i * 28
            bold = k.lower().startswith("total")
            c.text(x + 16, yy, k, 13, 700 if bold else 400, C_TXT if bold else C_SUB)
            c.text(x + w - 16, yy, v, 13, 700 if bold else 500, C_TXT, "end")
        return hh + 12
    return f

def B_table(headers, rows, mobile_title_col=0):
    def f(c, x, y, w, d):
        if not d:  # mobile: tabel -> kartu
            h = 0
            for r in rows:
                lines = [r[mobile_title_col]] + [f"{headers[i]}: {v}" for i, v in enumerate(r) if i != mobile_title_col][:3]
                h += B_card(lines, icon=False)(c, x, y + h, w, d)
            return h
        cw = w / len(headers); rh = 44
        c.rect(x, y, w, rh, C_PANEL, C_LINE, 0)
        for i, hd in enumerate(headers): c.text(x + i * cw + 14, y + 27, hd, 12, 700, C_DARK)
        for j, r in enumerate(rows):
            yy = y + rh * (j + 1)
            c.rect(x, yy, w, rh, C_BG, C_LINE, 0)
            for i, v in enumerate(r): c.text(x + i * cw + 14, yy + 27, v, 13, 400, C_TXT)
        return rh * (len(rows) + 1) + 16
    return f

def B_timeline(steps, current):
    def f(c, x, y, w, d):
        for i, (s, t) in enumerate(steps):
            yy = y + i * 52
            done = i <= current
            c.circle(x + 12, yy + 12, 10, C_DARK if done else C_BG, C_DARK)
            if i < len(steps) - 1: c.line(x + 12, yy + 22, x + 12, yy + 52, C_DARK if i < current else C_MID, 2)
            c.text(x + 34, yy + 12, s, 14, 700 if i == current else 500, C_TXT if done else C_SUB)
            c.text(x + 34, yy + 30, t, 12, 400, C_SUB)
        return len(steps) * 52 + 8
    return f

def B_radio(items, active=0):
    def f(c, x, y, w, d):
        for i, (t, sub) in enumerate(items):
            yy = y + i * 64
            c.rect(x, yy, w, 54, C_BG, C_DARK if i == active else C_LINE, 10, 1.5 if i == active else 1)
            c.circle(x + 24, yy + 27, 9, C_BG, C_DARK)
            if i == active: c.circle(x + 24, yy + 27, 5, C_DARK)
            c.text(x + 44, yy + 24, t, 14, 600)
            c.text(x + 44, yy + 42, sub, 12, 400, C_SUB)
        return len(items) * 64 + 4
    return f

def B_upload(label="Unggah bukti pembayaran (JPG/PNG, maks 2 MB)"):
    def f(c, x, y, w, d):
        c.rect(x, y, w, 120, C_PANEL, C_LINE, 12, 1.5, "6 4")
        c.text(x + w / 2, y + 52, "+", 28, 400, C_SUB, "middle")
        c.text(x + w / 2, y + 84, label, 12, 500, C_SUB, "middle")
        return 132
    return f

def B_chart(h=200, label="Grafik pendapatan 7 hari"):
    def f(c, x, y, w, d):
        c.rect(x, y, w, h, C_BG, C_LINE, 12)
        c.text(x + 16, y + 26, label, 13, 700)
        n = 7; bw = (w - 64) / n
        for i, v in enumerate([0.4, 0.6, 0.5, 0.8, 0.7, 0.9, 0.65]):
            bh = (h - 70) * v
            c.rect(x + 32 + i * bw + bw * 0.2, y + h - 24 - bh, bw * 0.6, bh, C_MID, None, 4)
        c.line(x + 24, y + h - 24, x + w - 24, y + h - 24, C_LINE)
        return h + 12
    return f

def B_stars(n=5, active=4):
    def f(c, x, y, w, d):
        for i in range(n):
            c.text(x + w / 2 + (i - 2) * 44, y + 36, "★" if i < active else "☆", 36, 400, C_DARK if i < active else C_LINE, "middle")
        return 56
    return f

def B_textarea(label, ph, h=100):
    return B_input(label, ph, h)

def B_divider():
    return lambda c, x, y, w, d: (c.line(x, y + 8, x + w, y + 8), 18)[1]

def B_space(h=12):
    return lambda c, x, y, w, d: h

def B_cols(cols, ratio=None):
    """desktop: kolom berdampingan; mobile: ditumpuk"""
    def f(c, x, y, w, d):
        if not d:
            h = 0
            for col in cols:
                for b in col: h += b(c, x, y + h, w, d)
            return h
        gap = 24; r = ratio or [1] * len(cols); tot = sum(r)
        ww = [(w - gap * (len(cols) - 1)) * k / tot for k in r]
        maxh, xx = 0, x
        for col, cw in zip(cols, ww):
            h = 0
            for b in col: h += b(c, xx, y + h, cw, d)
            maxh = max(maxh, h); xx += cw + gap
        return maxh
    return f

def B_list(items):
    """daftar baris sederhana dengan panah"""
    def f(c, x, y, w, d):
        for i, t in enumerate(items):
            yy = y + i * 52
            c.rect(x, yy, w, 52, C_BG, None, 0)
            c.rect(x, yy + 12, 28, 28, C_BOX, None, 6)
            c.text(x + 42, yy + 31, t, 14, 500)
            c.text(x + w - 4, yy + 31, "›", 18, 400, C_SUB, "end")
            c.line(x, yy + 52, x + w, yy + 52)
        return len(items) * 52 + 12
    return f

def B_note(t):
    """catatan desain (kotak kuning muda, bisa dihapus di Figma)"""
    def f(c, x, y, w, d):
        lines = wrap(t, w - 24, 12)
        hh = 16 + len(lines) * 17
        c.rect(x, y, w, hh, "#FEF9C3", "#CA8A04", 6, 1, "4 3")
        for i, l in enumerate(lines): c.text(x + 12, y + 22 + i * 17, l, 12, 500, "#854D0E")
        return hh + 12
    return f


# ---------------- frame ----------------
def appbar(c, title, back, w, actions=None):
    c.rect(0, 24, w, 56, C_BG, None, 0); c.line(0, 80, w, 80)
    x = 16
    if back:
        c.text(16, 58, "‹", 26, 400, C_TXT); x = 44
    c.text(x, 58, title, 17, 700)
    if actions:
        for i, a in enumerate(actions):
            c.circle(w - 28 - i * 40, 52, 14, C_BOX)
            c.text(w - 28 - i * 40, 56, a, 10, 700, C_SUB, "middle")

def statusbar(c, w):
    c.rect(0, 0, w, 24, C_PANEL, None, 0)
    c.text(16, 17, "9:41", 11, 600, C_DARK)
    c.text(w - 16, 17, "▮▮ 100%", 11, 600, C_DARK, "end")

def bottomnav(c, items, active, w, y):
    c.rect(0, y, w, 64, C_BG, None, 0); c.line(0, y, w, y)
    iw = w / len(items)
    for i, t in enumerate(items):
        col = C_DARK if i == active else C_SUB
        c.rect(iw * i + iw / 2 - 11, y + 12, 22, 22, col if i == active else C_BOX, None, 6)
        c.text(iw * i + iw / 2, y + 52, t, 11, 700 if i == active else 500, col, "middle")

def sidebar(c, items, active, h, role):
    c.rect(0, 0, 240, h, C_PANEL, None, 0); c.line(240, 0, 240, h)
    c.circle(40, 40, 18, C_BOX, C_LINE); c.text(68, 37, "Fresh Laundry", 15, 700); c.text(68, 55, role, 12, 500, C_SUB)
    for i, t in enumerate(items):
        y = 96 + i * 44
        if i == active: c.rect(12, y, 216, 38, C_DARK, None, 8)
        c.rect(26, y + 11, 16, 16, "#FFFFFF" if i == active else C_BOX, None, 4)
        c.text(52, y + 24, t, 13, 600 if i == active else 500, "#FFFFFF" if i == active else C_DARK)
    c.text(26, h - 28, "⎋  Keluar", 13, 600, C_SUB)

def topbar(c, title, w, user):
    c.rect(240, 0, w - 240, 64, C_BG, None, 0); c.line(240, 64, w, 64)
    c.text(272, 40, title, 18, 700)
    c.rect(w - 380, 14, 220, 36, C_PANEL, C_LINE, 18); c.text(w - 360, 37, "Cari no nota / pelanggan", 12, 400, C_SUB)
    c.circle(w - 120, 32, 14, C_BOX); c.circle(w - 48, 32, 16, C_BOX, C_LINE)
    c.text(w - 72, 37, user, 12, 600, C_DARK, "end")


NAV_P = ["Beranda", "Pesanan", "Poin", "Profil"]
NAV_S_M = ["Beranda", "Order Konter", "Verifikasi", "Pelanggan", "Akun"]
NAV_O = ["Beranda", "Pesanan", "Layanan", "Pengaturan", "Akun"]
SIDE_S = ["Beranda", "Order Konter", "Verifikasi Bayar", "Data Pelanggan"]
SIDE_O = ["Beranda", "Proses Pesanan", "Order Konter", "Verifikasi Bayar", "Data Pelanggan", "Layanan & Harga", "Akun Staff", "Pengaturan"]


def render_mobile(fid, title, blocks, back=False, nav=None, nav_active=0, appbar_on=True, actions=None, pad_top=None):
    w = 360; c = Canvas(w)
    y = pad_top if pad_top is not None else (96 if appbar_on else 48)
    body = Canvas(w)
    for b in blocks: y += b(body, 16, y, w - 32, False)
    bottom = 64 if nav else 0
    h = max(800, int(y + 16 + bottom))
    c.rect(0, 0, w, h, C_BG, None, 0)
    c.el += body.el
    statusbar(c, w)
    if appbar_on: appbar(c, title, back, w, actions)
    if nav: bottomnav(c, nav, nav_active, w, h - 64)
    return svg(fid, title, w, h, c)

def render_desktop(fid, title, blocks, role="Staff Laundry", active=0, owner=False):
    w = 1440; c = Canvas(w); body = Canvas(w)
    x0 = 272; cw = w - 240 - 64; y = 96
    for b in blocks: y += b(body, x0, y, cw, True)
    h = max(900, int(y + 32))
    c.rect(0, 0, w, h, C_BG, None, 0)
    c.el += body.el
    sidebar(c, SIDE_O if owner else SIDE_S, active, h, role)
    topbar(c, title, w, "Pemilik" if owner else "Staff")
    return svg(fid, title, w, h, c)

def svg(fid, title, w, h, c):
    return (f'<svg xmlns="http://www.w3.org/2000/svg" width="{w}" height="{h}" viewBox="0 0 {w} {h}">'
            f'<title>{esc(fid + " " + title)}</title>' + "".join(c.el) + "</svg>")


# ================= ISI HALAMAN =================
ORDER_STEPS = [("Menunggu Konfirmasi", "17 Nov, 08.10"), ("Diterima", "17 Nov, 09.30 · berat 4,5 kg"),
               ("Dicuci", "17 Nov, 11.00"), ("Disetrika", "-"), ("Siap Diantar", "-"), ("Selesai", "-")]

M = {}  # halaman mobile
D = {}  # halaman desktop

# ---- Bersama ----
M["W-00_Splash"] = dict(title="Splash", appbar_on=False, pad_top=280, blocks=[
    B_logo(), B_space(8), lambda c, x, y, w, d: (c.text(x + w / 2, y + 24, "Fresh Laundry", 24, 700, C_TXT, "middle"), 34)[1],
    B_text("Cuci bersih, pantau dari HP", 13, C_SUB), B_note("Tampil 1–2 detik, lalu ke Login (atau langsung ke beranda sesuai peran jika masih login).")])
M["W-01_Login"] = dict(title="Login", appbar_on=False, pad_top=72, blocks=[
    B_logo(), B_title("Masuk", "Gunakan akun Fresh Laundry kamu"), B_input("Email", "contoh@email.com"),
    B_input("Password", "••••••••", icon="◉"), B_link("Lupa password?", "end"), B_button("Masuk"),
    B_text("Belum punya akun?", 13), B_link("Daftar sebagai Pelanggan"),
    B_note("Satu halaman login untuk semua peran. Setelah login: Pelanggan → P-01, Staff → S-01, Pemilik → O-01.")])
M["W-02_Registrasi"] = dict(title="Daftar Akun", back=True, blocks=[
    B_text("Isi data diri untuk membuat akun pelanggan.", 13), B_input("Nama Lengkap", "Nama kamu"),
    B_input("No. HP / WhatsApp", "08xxxxxxxxxx"), B_input("Email", "contoh@email.com"),
    B_input("Password", "Minimal 8 karakter"), B_input("Alamat", "Alamat untuk antar-jemput", 64), B_button("Daftar")])

# ---- Pelanggan ----
M["P-01_Beranda"] = dict(title="Beranda", appbar_on=False, pad_top=40, nav=NAV_P, nav_active=0, blocks=[
    lambda c, x, y, w, d: (c.text(x, y + 20, "Halo, Rina", 20, 700), c.circle(x + w - 18, y + 14, 16, C_BOX), c.text(x + w - 18, y + 18, "!", 12, 400, C_SUB, "middle"), 36)[-1],
    B_text("Mau cuci apa hari ini?", 13),
    B_stats([("Poin Member", "120 poin"), ("Pesanan Aktif", "1")]),
    B_button("+ Pesan Laundry"),
    B_section("Pesanan Aktif", "Lihat semua"),
    B_card(["FL-261117-004", "Cuci Setrika · 4,5 kg", "Rp31.500"], badge="Dicuci"),
    B_section("Layanan & Harga"),
    B_card(["Cuci Setrika", "Kiloan · Rp7.000 / kg"]), B_card(["Cuci Saja", "Kiloan · Rp5.000 / kg"]),
    B_card(["Bed Cover", "Satuan · Rp25.000 / pcs"]),
    B_section("Promo"), B_image(110, "Banner promo · kode HEMAT10")])
M["P-02_Pesan_Layanan"] = dict(title="Pesan Laundry (1/3)", back=True, blocks=[
    B_text("Langkah 1 dari 3 · Pilih Layanan", 12, C_SUB, 600), B_chips(["Kiloan", "Satuan"], 0),
    B_radio([("Cuci Setrika", "Rp7.000 / kg"), ("Cuci Saja", "Rp5.000 / kg"), ("Setrika Saja", "Rp4.000 / kg")], 0),
    B_input("Perkiraan berat (kg)", "4"), B_kv([("Harga estimasi", "4 kg × Rp7.000 = Rp28.000")]),
    B_textarea("Catatan (opsional)", "Pisahkan baju putih, dll.", 72),
    B_note("B6: harga estimasi muncul otomatis dari perkiraan berat. Harga final ditetapkan setelah cucian ditimbang staff."), B_button("Lanjut")])
M["P-03_Pesan_AntarJemput"] = dict(title="Pesan Laundry (2/3)", back=True, blocks=[
    B_text("Langkah 2 dari 3 · Pengambilan Cucian", 12, C_SUB, 600),
    B_radio([("Antar sendiri ke outlet", "Datang ke Fresh Laundry · tanpa ongkos"), ("Antar-jemput oleh staff", "Ongkos tetap Rp5.000")], 1),
    B_input("Alamat penjemputan", "Jl. Contoh No. 12, Semarang", 64), B_cols([[B_input("Tanggal jemput", "17/11/2026", icon="▦")], [B_input("Jam jemput", "08.00–10.00", icon="▾")]]),
    B_note("B7–B9: staff yang menjemput dan mengantar. Pelanggan memilih tanggal dan slot jam. Ongkos antar-jemput tarif tetap Rp5.000 (konfigurasi aplikasi)."), B_button("Lanjut")])
M["P-04_Pesan_Konfirmasi"] = dict(title="Pesan Laundry (3/3)", back=True, blocks=[
    B_text("Langkah 3 dari 3 · Konfirmasi", 12, C_SUB, 600),
    B_kv([("Layanan", "Cuci Setrika"), ("Perkiraan berat", "4 kg"), ("Pengambilan", "Dijemput"), ("Jadwal", "17 Nov, 08.00–10.00"), ("Alamat", "Jl. Contoh No. 12")]),
    B_input("Kode promo", "HEMAT10", icon="Pakai"),
    B_kv([("Perkiraan subtotal", "Rp28.000"), ("Promo HEMAT10 (10%)", "-Rp2.800"), ("Potongan poin", "-Rp10.000"), ("Ongkos antar-jemput", "Rp5.000"), ("Total perkiraan", "Rp20.200")]),
    B_note("Potongan poin berasal dari penukaran di menu Poin yang belum terpakai, dan dipakai otomatis di pesanan ini. Promo boleh digabung dengan poin."),
    B_button("Kirim Pesanan")])
M["P-05_Daftar_Pesanan"] = dict(title="Pesanan Saya", nav=NAV_P, nav_active=1, blocks=[
    B_tabs(["Aktif", "Riwayat"], 0),
    B_card(["FL-261117-004", "17 Nov 2026 · Cuci Setrika", "Rp31.500 · Belum bayar"], badge="Dicuci"),
    B_card(["FL-261116-011", "16 Nov 2026 · Bed Cover x2", "Rp50.000 · Lunas"], badge="Siap Diambil"),
    B_card(["FL-261117-009", "17 Nov 2026 · Cuci Saja", "Menunggu timbang"], badge="Menunggu")])
M["P-06_Detail_Lacak"] = dict(title="Detail Pesanan", back=True, blocks=[
    B_card(["FL-261117-004", "Dibuat 17 Nov 2026, 08.10", "Dijemput · Diantar kembali"], badge="Dicuci", icon=False),
    B_section("Status Cucian"), B_timeline(ORDER_STEPS, 2),
    B_section("Rincian"), B_kv([("Cuci Setrika 4,5 kg × Rp7.000", "Rp31.500"), ("Ongkos antar-jemput", "Rp5.000"), ("Potongan poin", "-Rp5.000"), ("Total", "Rp31.500"), ("Status bayar", "Belum Bayar")]),
    B_buttons([("Lihat Nota", "secondary"), ("Bayar Sekarang", "primary")]),
    B_note("Tombol Batalkan hanya muncul sebelum status Dicuci (B10). Tombol Beri Rating muncul setelah Selesai.")])
M["P-07_Pembayaran"] = dict(title="Pembayaran", back=True, blocks=[
    B_kv([("No nota", "FL-261117-004"), ("Total bayar", "Rp31.500")]), B_section("Metode Pembayaran"),
    B_radio([("Tunai", "Bayar langsung ke staff"), ("Transfer BRI", "Bank Rakyat Indonesia"), ("Transfer BCA", "Bank Central Asia"), ("QRIS", "Scan kode QR dari aplikasi bank/e-wallet")], 2),
    B_section("Info Rekening"),
    B_kv([("Bank", "BCA"), ("No. rekening", "1234567890"), ("Atas nama", "Fresh Laundry")]),
    B_note("Jika memilih QRIS, bagian ini berganti menjadi gambar kode QRIS. Jika Tunai, tidak perlu unggah bukti."),
    B_upload(), B_button("Kirim Bukti Bayar"),
    B_note("A1–A5: status bayar jadi Menunggu Verifikasi sampai dicek staff. Jika Ditolak, pelanggan bisa unggah ulang.")])
M["P-08_Nota_Digital"] = dict(title="Nota", back=True, blocks=[
    B_logo("LOGO"), lambda c, x, y, w, d: (c.text(x + w / 2, y + 16, "FRESH LAUNDRY", 16, 700, C_TXT, "middle"), c.text(x + w / 2, y + 36, "Jl. Contoh Outlet · 08xx-xxxx", 12, 400, C_SUB, "middle"), 50)[-1],
    B_divider(), B_kv([("No nota", "FL-261117-004"), ("Tanggal", "17 Nov 2026"), ("Pelanggan", "Rina"), ("Metode bayar", "Transfer BCA")], False),
    B_divider(), B_kv([("Cuci Setrika 4,5 kg", "Rp31.500"), ("Antar-jemput", "Rp5.000"), ("Potongan poin", "-Rp5.000"), ("Total", "Rp31.500")], False),
    B_divider(), lambda c, x, y, w, d: (c.rect(x + w / 2 - 50, y, 100, 30, C_PANEL, C_DARK, 6), c.text(x + w / 2, y + 20, "LUNAS", 13, 700, C_DARK, "middle"), 42)[-1],
    B_buttons([("Bagikan", "secondary"), ("Unduh PDF", "primary")])])
M["P-09_Poin_Member"] = dict(title="Poin Member", nav=NAV_P, nav_active=2, blocks=[
    lambda c, x, y, w, d: (c.rect(x, y, w, 120, C_DARK, None, 16), c.text(x + 20, y + 36, "Saldo Poin", 13, 500, "#E5E7EB"), c.text(x + 20, y + 80, "120 poin", 30, 700, "#FFFFFF"), c.text(x + 20, y + 104, "Tukar lewat katalog penukaran", 12, 400, "#E5E7EB"), 132)[-1],
    B_text("Dapat 1 poin setiap belanja Rp10.000. Poin masuk saat pesanan Lunas.", 12),
    B_section("Katalog Penukaran"),
    B_card(["Potongan Rp5.000", "Butuh 50 poin"], badge="Tukar", icon=True),
    B_card(["Potongan Rp10.000", "Butuh 100 poin"], badge="Tukar", icon=True),
    B_card(["Potongan Rp25.000", "Butuh 250 poin"], badge="Kurang 130", icon=True),
    B_kv([("Potongan tersimpan (belum dipakai)", "Rp10.000")]),
    B_note("Penukaran dilakukan di sini. Potongan yang tersimpan dipakai otomatis pada pesanan berikutnya."),
    B_section("Riwayat Poin"), B_tabs(["Semua", "Dapat", "Tukar"], 0),
    B_card(["+3 poin", "FL-261116-011 · 16 Nov"], icon=False), B_card(["-50 poin", "Tukar Potongan Rp5.000 · FL-261110-002"], icon=False), B_card(["+5 poin", "FL-261108-007 · 8 Nov"], icon=False)])
M["P-10_Notifikasi"] = dict(title="Notifikasi", back=True, blocks=[
    B_card(["Cucian sedang dicuci", "FL-261117-004 · 11.00"]), B_card(["Pesanan dikonfirmasi", "Berat 4,5 kg · total Rp31.500"]),
    B_card(["Pembayaran diterima", "FL-261116-011 · +3 poin"]), B_card(["Cucian siap diambil", "FL-261116-011 · kemarin"])])
M["P-11_Rating"] = dict(title="Beri Rating", back=True, blocks=[
    B_card(["FL-261116-011", "Bed Cover × 2 · Selesai"], icon=False), B_text("Bagaimana layanan kami?", 15, C_TXT, 700),
    B_stars(), B_chips(["Bersih", "Wangi", "Tepat waktu"], 0), B_textarea("Ulasan (opsional)", "Ceritakan pengalamanmu...", 100), B_button("Kirim Rating")])
M["P-12_Profil"] = dict(title="Profil", nav=NAV_P, nav_active=3, blocks=[
    lambda c, x, y, w, d: (c.circle(x + 36, y + 36, 32, C_BOX, C_LINE), c.text(x + 84, y + 30, "Rina Wulandari", 17, 700), c.text(x + 84, y + 52, "rina@email.com · 0812xxxx", 12, 400, C_SUB), 84)[-1],
    B_list(["Ubah Data Diri", "Alamat Saya", "Ubah Password", "Notifikasi", "Bantuan & Kontak Outlet"]), B_button("Keluar", "secondary")])

# ---- Staff (mobile) ----
# Revisi 27 Nov: tidak ada dashboard. Halaman utama staff = Proses Pesanan (konfirmasi + timbang + update status).
STATS_STAFF = B_stats([("Menunggu Konfirmasi", "3"), ("Sedang Diproses", "8"), ("Siap Diambil/Diantar", "5"), ("Menunggu Verifikasi", "2")])
LIST_ORDER = [
    B_card(["FL-261117-009 · Rina", "Online · Cuci Saja · perkiraan ±3 kg", "Jemput 17 Nov, 08.00–10.00"], badge="Konfirmasi", icon=False),
    B_card(["FL-261117-004 · Rina", "Online · Cuci Setrika 4,5 kg · Rp31.500"], badge="Dicuci", icon=False),
    B_card(["FL-261117-001 · Sari", "Konter · Cuci Saja 3 kg · Rp15.000"], badge="Diterima", icon=False),
    B_card(["FL-261116-011 · Rina", "Online · Bed Cover x2 · Rp50.000"], badge="Siap Diantar", icon=False)]
M["S-01_Proses_Pesanan"] = dict(title="Proses Pesanan", nav=NAV_S_M, nav_active=0, blocks=[
    B_text("Senin, 17 Nov 2026 · Halo, Andi", 13), STATS_STAFF, B_search("Cari no nota / nama"),
    B_chips(["Semua", "Konfirmasi", "Dicuci", "Siap"], 0)] + LIST_ORDER + [
    B_note("Halaman utama staff. Ringkasan jumlah pesanan per status ada di sini. Ketuk pesanan untuk konfirmasi/timbang atau ubah status.")])
S02 = [B_card(["FL-261117-009 · Rina", "Cuci Saja · perkiraan ±3 kg (estimasi Rp15.000)", "Jemput 17 Nov, 08.00–10.00 · Jl. Contoh No. 12"], badge="Menunggu", icon=False),
       B_cols([[B_section("Hasil Timbang"), B_input("Berat aktual (kg)", "3,2"),
                B_kv([("Cuci Saja 3,2 kg × Rp5.000", "Rp16.000"), ("Ongkos antar-jemput", "Rp5.000"), ("Total final", "Rp21.000")])],
               [B_section("Aksi"), B_button("Konfirmasi & Simpan"),
                B_note("Berat dan harga final selalu dari timbangan staff. Perkiraan berat dari pelanggan hanya untuk harga estimasi.")]])]
M["S-02_Konfirmasi_Timbang"] = dict(title="Konfirmasi & Timbang", back=True, blocks=S02)
S03 = [B_card(["FL-261117-004 · Rina", "0812xxxx · Dijemput, diantar kembali", "Dibuat 17 Nov 2026, 08.10"], badge="Dicuci", icon=False),
       B_cols([[B_section("Rincian"), B_kv([("Berat aktual", "4,5 kg"), ("Cuci Setrika 4,5 kg", "Rp31.500"), ("Antar-jemput", "Rp5.000"), ("Potongan poin", "-Rp5.000"), ("Total", "Rp31.500"), ("Status bayar", "Belum Bayar")])],
               [B_section("Ubah Status"), B_button("Ubah ke: Disetrika"), B_section("Riwayat Status"), B_timeline(ORDER_STEPS[:3], 2)]]),
       B_note("Tombol hanya menampilkan status berikutnya. Selesai hanya bisa jika sudah Lunas (A2). Pembatalan hanya dilakukan pelanggan sebelum Dicuci (FR17).")]
M["S-03_Detail_Ubah_Status"] = dict(title="Detail Pesanan", back=True, blocks=S03)
S04 = [B_cols([[B_section("Pelanggan"), B_search("Cari nama / no HP pelanggan"), B_link("+ Pelanggan baru (buat akun: nama + no HP)", "start"),
                 B_section("Layanan"), B_input("Jenis layanan", "Cuci Setrika (Rp7.000/kg)", icon="▾"), B_input("Berat hasil timbang / jumlah", "4,5 kg"), B_link("+ Tambah layanan lain", "start"), B_textarea("Catatan", "Opsional", 64)],
                [B_section("Ringkasan"), B_kv([("Cuci Setrika 4,5 kg", "Rp31.500"), ("Promo / poin", "-"), ("Total", "Rp31.500")]), B_section("Pembayaran"),
                 B_radio([("Bayar sekarang (Tunai)", "Langsung Lunas (A3)"), ("Bayar nanti", "Status: Belum Bayar")], 0), B_button("Simpan & Cetak Nota"),
                 B_note("D13: pelanggan baru otomatis dibuatkan akun dan bisa login dengan no HP tersebut.")]], [3, 2])]
M["S-04_Order_Konter"] = dict(title="Order Konter", nav=NAV_S_M, nav_active=1, blocks=S04)
S05 = [B_text("Bukti pembayaran transfer/QRIS yang menunggu dicek", 13),
       B_cols([[B_card(["FL-261117-004 · Rina", "Transfer BCA · Rp31.500", "Diunggah 17 Nov, 12.40"], badge="Menunggu", icon=False),
                B_card(["FL-261116-015 · Dodi", "QRIS · Rp22.000", "Diunggah 16 Nov, 19.02"], badge="Menunggu", icon=False)],
               [B_image(260, "Foto bukti bayar"), B_kv([("Nominal tagihan", "Rp31.500"), ("Metode", "Transfer BCA")]), B_buttons([("Tolak", "secondary"), ("Terima (Lunas)", "primary")]),
                B_note("Tolak wajib isi alasan. Pelanggan lalu bisa unggah ulang (A5). Terima → Lunas, poin pelanggan bertambah.")]])]
M["S-05_Verifikasi_Pembayaran"] = dict(title="Verifikasi Pembayaran", nav=NAV_S_M, nav_active=2, blocks=S05)
S06_TABLE = B_table(["Nama", "No HP", "Alamat", "Poin", "Total Order"], [["Rina Wulandari", "0812xxxx", "Jl. Contoh 12", "120", "14"], ["Sari Dewi", "0857xxxx", "Jl. Melati 3", "40", "5"], ["Budi Santoso", "0813xxxx", "Jl. Mawar 8", "15", "2"]])
M["S-06_Data_Pelanggan"] = dict(title="Data Pelanggan", nav=NAV_S_M, nav_active=3, blocks=[B_search("Cari nama / no HP"), B_button("+ Tambah Pelanggan", "secondary", False, 200), S06_TABLE])
M["S-07_Nota"] = dict(title="Nota", back=True, blocks=M["P-08_Nota_Digital"]["blocks"][:-1] + [B_buttons([("Bagikan WA", "secondary"), ("Cetak / PDF", "primary")])])

# ---- Pemilik ----
# Revisi 27 Nov: tidak ada dashboard. Halaman utama pemilik = Laporan Pendapatan (ringkasan + grafik + layanan terlaris).
O01 = [B_cols([[B_chips(["Harian", "Bulanan", "Rentang"], 1)], [B_input("Periode", "November 2026", icon="▦")]], [1, 1]),
       B_stats([("Pendapatan Hari Ini", "Rp845.000"), ("Pendapatan Bulan Ini", "Rp12,4 jt"), ("Jumlah Transaksi", "312"), ("Rata-rata/Transaksi", "Rp39.700")]),
       B_cols([[B_chart(240, "Grafik pendapatan per hari")], [B_section("Layanan Terlaris"), B_list(["Cuci Setrika · 128 order", "Cuci Saja · 74 order", "Bed Cover · 31 order"])]], [2, 1]),
       B_section("Rincian Transaksi"),
       B_table(["Tanggal", "No Nota", "Pelanggan", "Metode", "Total"], [["17 Nov", "FL-261117-004", "Rina", "Transfer BCA", "Rp31.500"], ["17 Nov", "FL-261117-001", "Sari", "Tunai", "Rp15.000"], ["16 Nov", "FL-261116-011", "Rina", "QRIS", "Rp50.000"]]),
       B_buttons([("Ekspor Excel", "secondary"), ("Ekspor PDF", "primary")])]
M["O-01_Laporan_Pendapatan"] = dict(title="Laporan Pendapatan", nav=NAV_O, nav_active=0, blocks=O01)
O02 = [B_button("+ Tambah Layanan", "primary", False, 200),
       B_table(["Layanan", "Kategori", "Satuan", "Harga", "Status"], [["Cuci Setrika", "Kiloan", "kg", "Rp7.000", "Aktif"], ["Cuci Saja", "Kiloan", "kg", "Rp5.000", "Aktif"], ["Setrika Saja", "Kiloan", "kg", "Rp4.000", "Aktif"], ["Selimut", "Satuan", "pcs", "Rp15.000", "Aktif"], ["Bed Cover", "Satuan", "pcs", "Rp25.000", "Aktif"], ["Jaket", "Satuan", "pcs", "Rp10.000", "Aktif"]])]
M["O-02_Layanan_Harga"] = dict(title="Layanan & Harga", nav=NAV_O, nav_active=2, blocks=O02)
O03 = [B_button("+ Tambah Staff", "primary", False, 200),
       B_table(["Nama", "Email", "No HP", "Status", "Aksi"], [["Andi Pratama", "andi@freshlaundry.id", "0812xxxx", "Aktif", "Ubah · Nonaktifkan"], ["Maya Sari", "maya@freshlaundry.id", "0857xxxx", "Aktif", "Ubah · Nonaktifkan"]])]
M["O-03_Akun_Staff"] = dict(title="Akun Staff", back=True, blocks=O03)
O04 = [B_tabs(["Promo", "Katalog Poin", "Metode Bayar"], 0),
       B_cols([[B_section("Promo / Voucher", "+ Tambah"),
                B_card(["HEMAT10", "Diskon 10%", "Berlaku s/d 30 Nov 2026"], badge="Aktif", icon=False), B_image(90, "Banner HEMAT10"),
                B_card(["DESEMBER15", "Diskon 15%", "Berlaku s/d 31 Des 2026"], badge="Aktif", icon=False)],
               [B_section("Katalog Penukaran Poin", "+ Tambah"),
                B_table(["Nama", "Poin", "Potongan", "Status"], [["Potongan Rp5.000", "50", "Rp5.000", "Aktif"], ["Potongan Rp10.000", "100", "Rp10.000", "Aktif"], ["Potongan Rp25.000", "250", "Rp25.000", "Aktif"]])]]),
       B_cols([[B_section("Metode Pembayaran", "+ Tambah"),
                B_table(["Jenis", "Bank", "No. Rekening", "Atas Nama", "Status"], [["Tunai", "-", "-", "-", "Aktif"], ["Transfer", "BRI", "0123-01-000123-50-1", "Fresh Laundry", "Aktif"], ["Transfer", "BCA", "1234567890", "Fresh Laundry", "Aktif"], ["QRIS", "-", "-", "Fresh Laundry", "Aktif"]]),
                B_upload("Unggah gambar QRIS (JPG/PNG)")]]),
       B_note("Satu menu Pengaturan untuk promo, katalog poin, dan metode bayar. Ongkos antar-jemput (Rp5.000) dan aturan 1 poin per Rp10.000 adalah konfigurasi tetap aplikasi.")]
M["O-04_Pengaturan"] = dict(title="Pengaturan", nav=NAV_O, nav_active=3, blocks=O04)

# ---- Web (Staff & Pemilik) ----
D["S-01_Proses_Pesanan"] = dict(title="Proses Pesanan", active=0, blocks=[STATS_STAFF,
    B_cols([[B_search("Cari no nota / nama")], [B_chips(["Semua", "Menunggu Konfirmasi", "Diterima", "Dicuci", "Disetrika", "Siap"], 0)]], [1, 2]),
    B_table(["No Nota", "Pelanggan", "Tipe", "Layanan", "Total", "Bayar", "Status"], [
        ["FL-261117-009", "Rina", "Online", "Cuci Saja ±3 kg", "Estimasi", "-", "Menunggu Konfirmasi"],
        ["FL-261117-004", "Rina", "Online", "Cuci Setrika 4,5 kg", "Rp31.500", "Belum", "Dicuci"],
        ["FL-261117-001", "Sari", "Konter", "Cuci Saja 3 kg", "Rp15.000", "Lunas", "Diterima"],
        ["FL-261116-011", "Rina", "Online", "Bed Cover x2", "Rp50.000", "Lunas", "Siap Diantar"]]),
    B_note("Halaman utama staff (pengganti dashboard). Klik baris untuk konfirmasi & timbang atau ubah status.")])
D["S-02_Konfirmasi_Timbang"] = dict(title="Konfirmasi & Timbang", active=0, blocks=S02)
D["S-03_Detail_Ubah_Status"] = dict(title="Detail Pesanan", active=0, blocks=S03)
D["S-04_Order_Konter"] = dict(title="Order Konter", active=1, blocks=S04)
D["S-05_Verifikasi_Pembayaran"] = dict(title="Verifikasi Pembayaran", active=2, blocks=S05)
D["S-06_Data_Pelanggan"] = dict(title="Data Pelanggan", active=3, blocks=[B_cols([[B_search("Cari nama / no HP")], [B_button("+ Tambah Pelanggan", "primary", False, 200)]], [3, 1]), S06_TABLE])
D["S-07_Nota"] = dict(title="Nota", active=0, blocks=[B_cols([M["S-07_Nota"]["blocks"], [B_note("Pratinjau nota siap cetak (A6) atau disimpan sebagai PDF lalu dibagikan ke WhatsApp. Tanpa printer thermal (D14).")]], [1, 1])])
for k, (t, a, b) in {"O-01_Laporan_Pendapatan": ("Laporan Pendapatan", 0, O01), "O-02_Layanan_Harga": ("Layanan & Harga", 5, O02),
                     "O-03_Akun_Staff": ("Akun Staff", 6, O03), "O-04_Pengaturan": ("Pengaturan", 7, O04)}.items():
    D[k] = dict(title=t, active=a, blocks=b, owner=True)


def render_web_auth(fid, title, blocks):
    """halaman login/daftar versi web: panel ilustrasi kiri + form kanan"""
    w, h = 1440, 900; c = Canvas(w)
    c.rect(0, 0, w, h, C_BG, None, 0)
    c.image(0, 0, 720, h, "Ilustrasi / foto laundry")
    y = 150
    for b in blocks: y += b(c, 880, y, 400, True)
    return svg(fid, title, w, h, c)

D_AUTH = {
    "W-01_Login": ("Login", [B_logo(), B_title("Masuk ke Fresh Laundry", "Pelanggan, staff, dan pemilik masuk dari halaman yang sama"),
                             B_input("Email", "contoh@email.com"), B_input("Password", "••••••••", icon="◉"), B_link("Lupa password?", "end"),
                             B_button("Masuk"), B_link("Belum punya akun? Daftar")]),
    "W-02_Registrasi": ("Daftar Akun", [B_title("Daftar Akun Pelanggan"), B_input("Nama Lengkap", "Nama kamu"), B_input("No. HP / WhatsApp", "08xxxxxxxxxx"),
                                        B_input("Email", "contoh@email.com"), B_input("Password", "Minimal 8 karakter"), B_button("Daftar"), B_link("Sudah punya akun? Masuk")]),
}

# Struktur folder: Platform / Peran / Halaman
FOLDER = {
    "W-00_Splash": ("1. Umum", "01 Splash"), "W-01_Login": ("1. Umum", "02 Login"), "W-02_Registrasi": ("1. Umum", "03 Registrasi"),
    "P-01_Beranda": ("2. Pelanggan", "01 Beranda"),
    "P-02_Pesan_Layanan": ("2. Pelanggan", "02 Pesan Laundry"), "P-03_Pesan_AntarJemput": ("2. Pelanggan", "02 Pesan Laundry"), "P-04_Pesan_Konfirmasi": ("2. Pelanggan", "02 Pesan Laundry"),
    "P-05_Daftar_Pesanan": ("2. Pelanggan", "03 Pesanan & Lacak"), "P-06_Detail_Lacak": ("2. Pelanggan", "03 Pesanan & Lacak"),
    "P-07_Pembayaran": ("2. Pelanggan", "04 Pembayaran & Nota"), "P-08_Nota_Digital": ("2. Pelanggan", "04 Pembayaran & Nota"),
    "P-09_Poin_Member": ("2. Pelanggan", "05 Poin Member"), "P-10_Notifikasi": ("2. Pelanggan", "06 Notifikasi"),
    "P-11_Rating": ("2. Pelanggan", "07 Rating"), "P-12_Profil": ("2. Pelanggan", "08 Profil"),
    "S-01_Proses_Pesanan": ("3. Staff", "01 Beranda - Proses Pesanan"), "S-02_Konfirmasi_Timbang": ("3. Staff", "01 Beranda - Proses Pesanan"),
    "S-03_Detail_Ubah_Status": ("3. Staff", "01 Beranda - Proses Pesanan"), "S-04_Order_Konter": ("3. Staff", "02 Order Konter"),
    "S-05_Verifikasi_Pembayaran": ("3. Staff", "03 Verifikasi Pembayaran"), "S-06_Data_Pelanggan": ("3. Staff", "04 Data Pelanggan"), "S-07_Nota": ("3. Staff", "05 Nota"),
    "O-01_Laporan_Pendapatan": ("4. Pemilik", "01 Beranda - Laporan Pendapatan"), "O-02_Layanan_Harga": ("4. Pemilik", "02 Layanan & Harga"),
    "O-03_Akun_Staff": ("4. Pemilik", "03 Akun Staff"), "O-04_Pengaturan": ("4. Pemilik", "04 Pengaturan"),
}

WEB_RENAME = {"3. Staff": "2. Staff", "4. Pemilik": "3. Pemilik", "02 Login": "01 Login", "03 Registrasi": "02 Registrasi"}

def save(platform, fid, s):
    role, page = FOLDER[fid]
    if platform == "Web":
        role, page = WEB_RENAME.get(role, role), WEB_RENAME.get(page, page)
    d = os.path.join(OUT, platform, role, page)
    os.makedirs(d, exist_ok=True)
    open(os.path.join(d, fid + ".svg"), "w", encoding="utf-8").write(s)

def main():
    n = {"Mobile": 0, "Web": 0}
    for fid, p in M.items():
        save("Mobile", fid, render_mobile(fid, p["title"], p["blocks"], p.get("back", False), p.get("nav"), p.get("nav_active", 0), p.get("appbar_on", True), None, p.get("pad_top")))
        n["Mobile"] += 1
    for fid, (t, b) in D_AUTH.items():
        save("Web", fid, render_web_auth(fid, t, b)); n["Web"] += 1
    for fid, p in D.items():
        save("Web", fid, render_desktop(fid, p["title"], p["blocks"], "Pemilik" if p.get("owner") else "Staff Laundry", p.get("active", 0), p.get("owner", False)))
        n["Web"] += 1
    print(n)

if __name__ == "__main__":
    main()
