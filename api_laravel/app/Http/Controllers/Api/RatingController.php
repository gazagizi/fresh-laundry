<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Order;
use App\Models\Rating;
use Illuminate\Http\Request;

/**
 * Rating dan ulasan setelah pesanan selesai (FR19).
 */
class RatingController extends Controller
{
    public function store(Request $request, string $id)
    {
        $data = $request->validate([
            'score' => 'required|integer|min:1|max:5',
            'review_text' => 'nullable|string|max:500',
        ]);
        $order = Order::with('customer', 'rating')->findOrFail($id);
        if ($order->customer->user_id !== $request->user()->user_id) {
            abort(404);
        }
        if ($order->order_status !== 'selesai') {
            return response()->json(['message' => 'Rating hanya bisa diberikan setelah pesanan selesai.'], 422);
        }
        if ($order->rating) {
            return response()->json(['message' => 'Pesanan ini sudah diberi rating.'], 422);
        }

        $rating = Rating::create([
            'order_id' => $order->order_id, 'customer_id' => $order->customer_id,
            'score' => $data['score'], 'review_text' => $data['review_text'] ?? null,
        ]);

        return response()->json(['message' => 'Terima kasih atas penilaianmu.', 'rating' => $rating], 201);
    }
}
