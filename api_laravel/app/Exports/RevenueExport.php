<?php

namespace App\Exports;

use Maatwebsite\Excel\Concerns\FromArray;
use Maatwebsite\Excel\Concerns\ShouldAutoSize;
use Maatwebsite\Excel\Concerns\WithHeadings;
use Maatwebsite\Excel\Concerns\WithTitle;

class RevenueExport implements FromArray, WithHeadings, ShouldAutoSize, WithTitle
{
    public function __construct(private array $report) {}

    public function array(): array
    {
        $rows = collect($this->report['transactions'])->map(fn ($t) => [
            $t['date'], $t['no_nota'], $t['customer'], $t['services'], $t['method'], $t['total'],
        ])->all();
        $rows[] = ['', '', '', '', 'Total', $this->report['summary']['period_revenue']];

        return $rows;
    }

    public function headings(): array
    {
        return ['Tanggal', 'No Nota', 'Pelanggan', 'Layanan', 'Metode Bayar', 'Total (Rp)'];
    }

    public function title(): string
    {
        return 'Laporan Pendapatan';
    }
}
