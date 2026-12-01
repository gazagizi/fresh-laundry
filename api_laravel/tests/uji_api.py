"""Uji alur API Fresh Laundry end-to-end (dijalankan terhadap server lokal)."""
import json, sys, urllib.request, urllib.error, io, uuid

BASE = "http://127.0.0.1:8000/api"
ok = fail = 0

def call(method, path, token=None, body=None, files=None, raw=False):
    headers = {"Accept": "application/json"}
    if token:
        headers["Authorization"] = "Bearer " + token
    data = None
    if files:
        b = "----b" + uuid.uuid4().hex
        buf = io.BytesIO()
        for k, v in (body or {}).items():
            buf.write(f"--{b}\r\nContent-Disposition: form-data; name=\"{k}\"\r\n\r\n{v}\r\n".encode())
        for k, (fn, content, ct) in files.items():
            buf.write(f"--{b}\r\nContent-Disposition: form-data; name=\"{k}\"; filename=\"{fn}\"\r\nContent-Type: {ct}\r\n\r\n".encode())
            buf.write(content + b"\r\n")
        buf.write(f"--{b}--\r\n".encode())
        data = buf.getvalue(); headers["Content-Type"] = "multipart/form-data; boundary=" + b
    elif body is not None:
        data = json.dumps(body).encode(); headers["Content-Type"] = "application/json"
    req = urllib.request.Request(BASE + path, data=data, method=method, headers=headers)
    try:
        with urllib.request.urlopen(req) as r:
            content = r.read()
            return r.status, (content if raw else json.loads(content or b"null")), r.headers
    except urllib.error.HTTPError as e:
        c = e.read()
        try:
            return e.code, json.loads(c), e.headers
        except Exception:
            return e.code, c[:300], e.headers

def check(name, cond, detail=""):
    global ok, fail
    if cond:
        ok += 1; print("  OK  ", name)
    else:
        fail += 1; print("  GAGAL", name, detail)

# PNG 1x1
PNG = bytes.fromhex("89504e470d0a1a0a0000000d4948445200000001000000010806000000"
                    "1f15c4890000000d4944415478da63f8ffff3f0005fe02fea7d9a0a40000000049454e44ae426082")

print("== Login & peran")
s, r, _ = call("POST", "/login", body={"login": "x@x.test", "password": "salah"}); check("login salah ditolak", s == 422)
s, r, _ = call("POST", "/login", body={"login": "081300000001", "password": "password"}); check("login pelanggan via no HP", s == 200 and r["user"]["role"] == "pelanggan"); TP = r["token"]
s, r, _ = call("POST", "/login", body={"login": "andi@freshlaundry.test", "password": "password"}); check("login staff", s == 200 and r["user"]["role"] == "staff"); TS = r["token"]
s, r, _ = call("POST", "/login", body={"login": "pemilik@freshlaundry.test", "password": "password"}); check("login pemilik", s == 200 and r["user"]["role"] == "pemilik"); TO = r["token"]
s, r, _ = call("GET", "/reports", TP); check("pelanggan tidak bisa buka laporan (403)", s == 403)
s, r, _ = call("GET", "/orders", TP); check("pelanggan tidak bisa buka proses pesanan (403)", s == 403)

print("== Registrasi")
phone = "0899" + uuid.uuid4().hex[:7]
s, r, _ = call("POST", "/register", body={"name": "Uji Daftar", "phone": phone, "password": "rahasia123", "address": "Jl. Uji"}); check("registrasi pelanggan", s == 201 and r["user"]["customer"])
s, r, _ = call("POST", "/register", body={"name": "Uji", "phone": phone, "password": "rahasia123"}); check("no HP duplikat ditolak", s == 422)

print("== Tukar poin (di menu Poin)")
s, rw, _ = call("POST", "/settings/reward", TO, {"reward_name": "Potongan Uji Rp3.000", "points_required": 10, "discount_value": 3000})
s, pts, _ = call("GET", "/points", TP); check("lihat poin & katalog", s == 200 and len(pts["catalog"]) >= 3)
bal = pts["balance"]; reward = next(x for x in pts["catalog"] if x["reward_id"] == rw["reward_id"])
s, r, _ = call("POST", "/points/redeem", TP, {"reward_id": reward["reward_id"]})
check("tukar poin " + reward["reward_name"], s == 200 and r["balance"] == bal - reward["points_required"], r)

print("== Pesan online")
s, svcs, _ = call("GET", "/services", TP); cs = next(x for x in svcs if x["service_name"] == "Cuci Setrika")
s, est, _ = call("POST", "/orders/estimate", TP, {"items": [{"service_id": cs["service_id"], "quantity": 4}], "pickup": True, "promo_code": "HEMAT10"})
check("harga estimasi (4kg x 7000, promo 10%, ongkir 5000, potongan poin)", s == 200 and est["subtotal"] == 28000 and est["promo_discount"] == 2800 and est["delivery_fee"] == 5000 and est["point_discount"] == reward["discount_value"], est)
s, o, _ = call("POST", "/orders", TP, {"items": [{"service_id": cs["service_id"], "quantity": 4}], "pickup": True, "promo_code": "HEMAT10",
                                        "pickup_address": "Jl. Contoh No. 12", "pickup_date": "2030-01-01", "pickup_slot": "08.00-10.00"})
check("pesanan online dibuat (Menunggu Konfirmasi, nota FL-YYMMDD-NNN)", s == 201 and o["order_status"] == "menunggu konfirmasi" and o["no_nota"].startswith("FL-") and len(o["no_nota"]) == 13, o)
oid = o["order_id"]
check("potongan poin dipakai otomatis", o["points_redeemed"] == reward["points_required"])
s, pts2, _ = call("GET", "/points", TP); check("potongan tersimpan habis setelah dipakai", pts2["saved_discount"] == 0)
s, r, _ = call("POST", "/payments", TP, {"order_id": oid, "method_id": "x"}); check("belum bisa bayar sebelum harga final", s == 422)

print("== Proses pesanan (staff)")
s, lst, _ = call("GET", "/orders?status=menunggu%20konfirmasi", TS); check("staff lihat pesanan menunggu konfirmasi + ringkasan", s == 200 and lst["summary"]["menunggu_konfirmasi"] >= 1)
s, d, _ = call("GET", f"/orders/{oid}", TS)
s, r, _ = call("PUT", f"/orders/{oid}/confirm", TS, {"items": [{"item_id": d["items"][0]["item_id"], "quantity": 4.5}]})
exp = 4.5 * 7000 - 4.5 * 7000 * 0.1 - reward["discount_value"] + 5000
check("konfirmasi + timbang: harga final dari berat aktual", s == 200 and r["order_status"] == "diterima" and abs(r["total_price"] - exp) < 1, (r.get("total_price"), exp))
s, r, _ = call("PUT", f"/orders/{oid}/status", TS, {"status": "disetrika"}); check("lompat status ditolak", s == 422)
s, r, _ = call("PUT", f"/orders/{oid}/cancel", TS); check("staff tidak bisa membatalkan", s == 403)
for st in ["dicuci", "disetrika", "siap diantar"]:
    s, r, _ = call("PUT", f"/orders/{oid}/status", TS, {"status": st}); check("status -> " + st, s == 200 and r["order_status"] == st, r)
s, r, _ = call("PUT", f"/orders/{oid}/status", TS, {"status": "selesai"}); check("belum lunas tidak bisa Selesai", s == 422)

print("== Pembayaran & verifikasi")
s, ms, _ = call("GET", "/payment-methods", TP); bca = next(m for m in ms if m.get("bank_name") == "BCA")
check("metode bayar tampil info rekening", bca["account_number"] == "1234567890")
s, r, _ = call("POST", "/payments", TP, {"order_id": oid, "method_id": bca["method_id"]}, files={"proof": ("bukti.png", PNG, "image/png")})
check("unggah bukti bayar -> Menunggu Verifikasi", s == 201 and r["payment_status"] == "menunggu verifikasi", r)
s, pend, _ = call("GET", "/payments?status=menunggu", TS); pay = next(p for p in pend if p["order_id"] == oid)
s, r, _ = call("PUT", f"/payments/{pay['payment_id']}/reject", TS, {"note": "Nominal tidak sesuai"}); check("tolak bukti -> Ditolak", s == 200 and r["payment_status"] == "ditolak")
s, r, _ = call("POST", "/payments", TP, {"order_id": oid, "method_id": bca["method_id"]}, files={"proof": ("bukti2.png", PNG, "image/png")}); check("unggah ulang setelah ditolak", s == 201)
s, pend, _ = call("GET", "/payments?status=menunggu", TS); pay = next(p for p in pend if p["order_id"] == oid)
s, pbefore, _ = call("GET", "/points", TP)
s, r, _ = call("PUT", f"/payments/{pay['payment_id']}/verify", TS); check("verifikasi -> Lunas", s == 200 and r["payment_status"] == "lunas")
s, pafter, _ = call("GET", "/points", TP); check("poin bertambah saat lunas (1 poin/Rp10.000)", pafter["balance"] == pbefore["balance"] + int(exp // 10000), (pbefore["balance"], pafter["balance"]))
s, r, _ = call("PUT", f"/orders/{oid}/status", TS, {"status": "selesai"}); check("Selesai setelah lunas", s == 200 and r["order_status"] == "selesai")

print("== Rating, riwayat, nota, notifikasi")
s, r, _ = call("POST", f"/orders/{oid}/rating", TP, {"score": 5, "review_text": "Mantap"}); check("rating tersimpan", s == 201)
s, r, _ = call("POST", f"/orders/{oid}/rating", TP, {"score": 4}); check("rating kedua ditolak", s == 422)
s, h, _ = call("GET", "/orders/history?tab=riwayat", TP); check("riwayat pesanan", s == 200 and any(x["order_id"] == oid for x in h))
s, pdf, hd = call("GET", f"/orders/{oid}/receipt", TP, raw=True); check("nota PDF", s == 200 and pdf[:4] == b"%PDF")
s, n, _ = call("GET", "/notifications", TP); check("notifikasi pelanggan tercatat", s == 200 and len(n["data"]) >= 5)

print("== Pembatalan oleh pelanggan")
s, o2, _ = call("POST", "/orders", TP, {"items": [{"service_id": cs["service_id"], "quantity": 2}], "pickup": False})
s, r, _ = call("PUT", f"/orders/{o2['order_id']}/cancel", TP); check("pelanggan batalkan sebelum Dicuci", s == 200 and r["order_status"] == "dibatalkan")

print("== Order konter + pelanggan baru")
p2 = "0877" + uuid.uuid4().hex[:7]
s, c, _ = call("POST", "/customers", TS, {"name": "Pelanggan Konter", "phone": p2}); check("staff buat akun pelanggan konter", s == 201)
s, ok2, _ = call("POST", "/login", body={"login": p2, "password": p2}); check("pelanggan konter bisa login (password awal = no HP)", s == 200)
s, o3, _ = call("POST", "/orders", TS, {"customer_id": c["customer_id"], "items": [{"service_id": cs["service_id"], "quantity": 3}], "pay_now": True})
check("order konter tunai langsung Lunas", s == 201 and o3["order_status"] == "diterima" and o3["payment_status"] == "lunas" and o3["total_price"] == 21000, o3)

print("== Pemilik")
s, rep, _ = call("GET", "/reports", TO); check("laporan pendapatan + ringkasan + grafik", s == 200 and rep["summary"]["transactions"] > 0 and len(rep["daily"]) > 0 and len(rep["top_services"]) > 0)
s, b, _ = call("GET", "/reports/export?format=pdf", TO, raw=True); check("ekspor PDF", s == 200 and b[:4] == b"%PDF")
s, b, _ = call("GET", "/reports/export?format=excel", TO, raw=True); check("ekspor Excel", s == 200 and b[:2] == b"PK")
s, st, _ = call("POST", "/staff", TO, {"name": "Staff Uji", "email": f"u{uuid.uuid4().hex[:6]}@freshlaundry.test", "phone": "0855" + uuid.uuid4().hex[:7], "password": "rahasia123"}); check("tambah staff", s == 201)
s, r, _ = call("PUT", f"/staff/{st['user_id']}", TO, {"is_active": False}); check("nonaktifkan staff", s == 200 and r["is_active"] is False)
s, sv, _ = call("POST", "/services", TO, {"service_name": "Karpet", "category": "satuan", "unit": "pcs", "price_per_unit": 30000}); check("tambah layanan", s == 201)
s, r, _ = call("PUT", f"/services/{sv['service_id']}", TO, {"is_active": False}); check("nonaktifkan layanan", s == 200 and r["is_active"] is False)
s, se, _ = call("GET", "/settings", TO); check("pengaturan (promo, katalog, metode bayar)", s == 200 and len(se["payment_methods"]) == 4)
s, r, _ = call("POST", "/settings/promo", TO, {"promo_code": "UJI" + uuid.uuid4().hex[:4], "discount_percentage": 5, "valid_until": "2026-12-31"}, files={"banner": ("b.png", PNG, "image/png")}); check("tambah promo + banner", s == 201 and r["banner_url"])
s, r, _ = call("POST", "/settings/reward", TO, {"reward_name": "Potongan Rp2.000", "points_required": 20, "discount_value": 2000}); check("tambah katalog poin", s == 201)
s, r, _ = call("POST", "/settings/payment-method", TO, {"type": "transfer", "bank_name": "Mandiri", "account_number": "999", "account_holder": "Fresh Laundry"}); check("tambah metode bayar", s == 201)
s, r, _ = call("GET", "/staff", TS); check("staff tidak bisa kelola akun staff (403)", s == 403)

print(f"\nHasil: {ok} lulus, {fail} gagal")
sys.exit(1 if fail else 0)
