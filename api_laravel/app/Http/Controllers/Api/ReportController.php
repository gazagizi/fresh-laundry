<?php

namespace App\Http\Controllers\Api;

use App\Exports\RevenueExport;
use App\Http\Controllers\Controller;
use App\Models\Order;
use App\Models\OrderItem;
use Barryvdh\DomPDF\Facade\Pdf;
use Illuminate\Http\Request;
use Illuminate\Support\Carbon;
use Maatwebsite\Excel\Facades\Excel;

/**
 * Laporan pendapatan pemilik beserta ringkasan dan grafik (FR18).
 */
class ReportController extends Controller
{
    /** GET /reports?from=&to= */
    public function index(Request $request)
    {
        return response()->json($this->build($request));
    }

    /** GET /reports/export?format=pdf|excel&from=&to= */
    public function export(Request $request)
    {
        $r = $this->build($request);
        $name = 'Laporan-Pendapatan-'.$r['from'].'-sd-'.$r['to'];
        if ($request->query('format') === 'excel') {
            return Excel::download(new RevenueExport($r), $name.'.xlsx');
        }

        return Pdf::loadView('pdf.laporan', ['r' => $r])->setPaper('a4')->download($name.'.pdf');
    }

    private function build(Request $request): array
    {
        $from = Carbon::parse($request->query('from', now()->startOfMonth()->toDateString()))->startOfDay();
        $to = Carbon::parse($request->query('to', now()->toDateString()))->endOfDay();

        $paid = fn () => Order::where('payment_status', 'lunas');
        $orders = $paid()->with(['customer.user', 'payments.method', 'items.service'])
            ->whereBetween('created_at', [$from, $to])->orderBy('created_at')->get();

        $daily = [];
        for ($d = $from->copy(); $d->lte($to); $d->addDay()) {
            $daily[$d->format('Y-m-d')] = 0;
        }
        foreach ($orders as $o) {
            $daily[$o->created_at->format('Y-m-d')] += $o->total_price;
        }

        $top = OrderItem::selectRaw('service_id, COUNT(*) as total_order, SUM(subtotal) as revenue')
            ->whereHas('order', fn ($q) => $q->where('payment_status', 'lunas')->whereBetween('created_at', [$from, $to]))
            ->groupBy('service_id')->orderByDesc('total_order')->with('service')->limit(5)->get()
            ->map(fn ($r) => ['service_name' => $r->service->service_name, 'total_order' => (int) $r->total_order, 'revenue' => (float) $r->revenue]);

        $periodRevenue = (float) $orders->sum('total_price');

        return [
            'from' => $from->toDateString(),
            'to' => $to->toDateString(),
            'summary' => [
                'today_revenue' => (float) $paid()->whereDate('created_at', today())->sum('total_price'),
                'month_revenue' => (float) $paid()->whereBetween('created_at', [now()->startOfMonth(), now()->endOfMonth()])->sum('total_price'),
                'period_revenue' => $periodRevenue,
                'transactions' => $orders->count(),
                'average' => $orders->count() ? round($periodRevenue / $orders->count()) : 0,
            ],
            'daily' => collect($daily)->map(fn ($v, $k) => ['date' => $k, 'revenue' => $v])->values(),
            'top_services' => $top,
            'transactions' => $orders->sortByDesc('created_at')->values()->map(fn ($o) => [
                'date' => $o->created_at->format('Y-m-d'),
                'no_nota' => $o->no_nota,
                'customer' => $o->customer->user->name,
                'services' => $o->items->map(fn ($i) => $i->service->service_name)->implode(', '),
                'method' => $this->methodLabel($o->payments->firstWhere('verified_at', '!=', null) ?? $o->payments->first()),
                'total' => $o->total_price,
            ]),
        ];
    }

    private function methodLabel($payment): string
    {
        if (! $payment || ! $payment->method) {
            return '-';
        }

        return match ($payment->method->type) {
            'transfer' => 'Transfer '.$payment->method->bank_name,
            'qris' => 'QRIS',
            default => 'Tunai',
        };
    }
}
