<!doctype html>
<html lang="id">
<head>
<meta charset="utf-8">
<style>
  body { font-family: DejaVu Sans, sans-serif; font-size: 10px; color: #1E293B; margin: 0; }
  .c { text-align: center; }
  h1 { font-size: 14px; margin: 4px 0 0; }
  .muted { color: #64748B; }
  hr { border: 0; border-top: 1px dashed #94A3B8; margin: 6px 0; }
  table { width: 100%; border-collapse: collapse; }
  td { padding: 1px 0; vertical-align: top; }
  .r { text-align: right; }
  .total td { font-weight: bold; font-size: 11px; }
  .badge { display: inline-block; border: 1px solid #0284C7; color: #0284C7; padding: 2px 8px; font-weight: bold; }
</style>
</head>
<body>
  <div class="c">
    <h1>FRESH LAUNDRY</h1>
    <div class="muted">Cuci bersih, pantau dari HP</div>
  </div>
  <hr>
  <table>
    <tr><td>No Nota</td><td class="r">{{ $o['no_nota'] }}</td></tr>
    <tr><td>Tanggal</td><td class="r">{{ $o['created_at'] }}</td></tr>
    <tr><td>Pelanggan</td><td class="r">{{ $o['customer']['name'] }}</td></tr>
    <tr><td>Jenis</td><td class="r">{{ $o['order_type'] === 'online' ? 'Online' : 'Konter' }}</td></tr>
  </table>
  <hr>
  <table>
    @foreach ($o['items'] as $i)
      <tr><td>{{ $i['service_name'] }}<br><span class="muted">{{ rtrim(rtrim(number_format($i['quantity'], 2, ',', '.'), '0'), ',') }} {{ $i['unit'] }} x Rp{{ number_format($i['price_per_unit'], 0, ',', '.') }}</span></td>
          <td class="r">Rp{{ number_format($i['subtotal'], 0, ',', '.') }}</td></tr>
    @endforeach
    @if ($o['delivery_fee'] > 0)
      <tr><td>Antar-jemput</td><td class="r">Rp{{ number_format($o['delivery_fee'], 0, ',', '.') }}</td></tr>
    @endif
    @if ($o['discount'] > 0)
      <tr><td>Potongan{{ $o['promo_code'] ? ' ('.$o['promo_code'].')' : '' }}{{ $o['points_redeemed'] ? ' + poin' : '' }}</td><td class="r">-Rp{{ number_format($o['discount'], 0, ',', '.') }}</td></tr>
    @endif
  </table>
  <hr>
  <table><tr class="total"><td>TOTAL</td><td class="r">Rp{{ number_format($o['total_price'], 0, ',', '.') }}</td></tr></table>
  <hr>
  <div class="c"><span class="badge">{{ strtoupper($o['payment_status']) }}</span></div>
  <p class="c muted">Terima kasih telah menggunakan Fresh Laundry.</p>
</body>
</html>
