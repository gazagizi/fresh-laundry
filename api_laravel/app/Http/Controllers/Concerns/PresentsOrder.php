<?php

namespace App\Http\Controllers\Concerns;

use App\Models\Order;

trait PresentsOrder
{
    protected function orderRelations(): array
    {
        return ['customer.user', 'items.service', 'statusLogs.changer', 'payments.method', 'promo', 'rating', 'handler'];
    }

    protected function presentOrder(Order $o, bool $detail = true): array
    {
        $subtotal = $o->items->sum('subtotal');
        $lastPayment = $o->payments->first();
        $data = [
            'order_id' => $o->order_id,
            'no_nota' => $o->no_nota,
            'order_type' => $o->order_type,
            'order_status' => $o->order_status,
            'payment_status' => $o->payment_status,
            'customer' => [
                'customer_id' => $o->customer->customer_id,
                'name' => $o->customer->user->name,
                'phone' => $o->customer->user->phone,
                'address' => $o->customer->address,
            ],
            'items' => $o->items->map(fn ($i) => [
                'item_id' => $i->item_id,
                'service_id' => $i->service_id,
                'service_name' => $i->service->service_name,
                'unit' => $i->service->unit,
                'price_per_unit' => $i->service->price_per_unit,
                'quantity' => $i->quantity_or_weight,
                'subtotal' => $i->subtotal,
            ])->values(),
            'subtotal' => $subtotal,
            'estimated_weight' => $o->estimated_weight,
            'total_actual_weight' => $o->total_actual_weight,
            'pickup_address' => $o->pickup_address,
            'pickup_schedule' => $o->pickup_schedule?->format('Y-m-d H:i'),
            'delivery_fee' => $o->delivery_fee,
            'discount' => $o->discount,
            'points_redeemed' => $o->points_redeemed,
            'promo_code' => $o->promo?->promo_code,
            'total_price' => $o->total_price,
            'is_final_price' => $o->order_status !== 'menunggu konfirmasi',
            'created_at' => $o->created_at?->format('Y-m-d H:i'),
            'next_status' => $o->nextStatus(),
            'can_cancel' => in_array($o->order_status, ['menunggu konfirmasi', 'diterima'], true),
            'can_pay' => ! in_array($o->order_status, ['menunggu konfirmasi', 'dibatalkan'], true)
                && in_array($o->payment_status, ['belum bayar', 'ditolak'], true),
            'can_rate' => $o->order_status === 'selesai' && ! $o->rating,
            'last_payment' => $lastPayment ? [
                'payment_id' => $lastPayment->payment_id,
                'method' => $lastPayment->method?->type,
                'bank_name' => $lastPayment->method?->bank_name,
                'amount' => $lastPayment->amount,
                'proof_url' => $lastPayment->proof_url,
                'note' => $lastPayment->note,
                'verified_at' => $lastPayment->verified_at?->format('Y-m-d H:i'),
            ] : null,
        ];
        if ($detail) {
            $data['status_logs'] = $o->statusLogs->map(fn ($l) => [
                'status' => $l->status,
                'timestamp' => $l->timestamp?->format('Y-m-d H:i'),
                'changed_by' => $l->changer?->name,
            ])->values();
            $data['rating'] = $o->rating ? ['score' => $o->rating->score, 'review_text' => $o->rating->review_text] : null;
            $data['handled_by'] = $o->handler?->name;
        }

        return $data;
    }
}
