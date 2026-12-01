<!doctype html>
<html lang="id">
<head>
<meta charset="utf-8">
<style>
  body { font-family: DejaVu Sans, sans-serif; font-size: 10px; color: #1E293B; }
  h1 { font-size: 16px; margin: 0; }
  .muted { color: #64748B; }
  table { width: 100%; border-collapse: collapse; margin-top: 8px; }
  th, td { border: 1px solid #CBD5E1; padding: 4px 6px; }
  th { background: #F0F9FF; text-align: left; }
  .r { text-align: right; }
  .box td { border: 1px solid #CBD5E1; width: 25%; }
</style>
</head>
<body>
  <h1>Laporan Pendapatan Fresh Laundry</h1>
  <div class="muted">Periode {{ \Illuminate\Support\Carbon::parse($r['from'])->translatedFormat('d F Y') }} s/d {{ \Illuminate\Support\Carbon::parse($r['to'])->translatedFormat('d F Y') }}</div>
  <table class="box">
    <tr>
      <td>Total pendapatan<br><b>Rp{{ number_format($r['summary']['period_revenue'], 0, ',', '.') }}</b></td>
      <td>Jumlah transaksi<br><b>{{ $r['summary']['transactions'] }}</b></td>
      <td>Rata-rata/transaksi<br><b>Rp{{ number_format($r['summary']['average'], 0, ',', '.') }}</b></td>
      <td>Layanan terlaris<br><b>{{ $r['top_services'][0]['service_name'] ?? '-' }}</b></td>
    </tr>
  </table>
  <table>
    <tr><th>Tanggal</th><th>No Nota</th><th>Pelanggan</th><th>Layanan</th><th>Metode</th><th class="r">Total</th></tr>
    @foreach ($r['transactions'] as $t)
      <tr><td>{{ $t['date'] }}</td><td>{{ $t['no_nota'] }}</td><td>{{ $t['customer'] }}</td><td>{{ $t['services'] }}</td><td>{{ $t['method'] }}</td><td class="r">Rp{{ number_format($t['total'], 0, ',', '.') }}</td></tr>
    @endforeach
    <tr><th colspan="5">Total</th><th class="r">Rp{{ number_format($r['summary']['period_revenue'], 0, ',', '.') }}</th></tr>
  </table>
</body>
</html>
