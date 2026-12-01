<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Service;
use Illuminate\Http\Request;

/**
 * Kelola layanan dan harga (FR05).
 */
class ServiceController extends Controller
{
    public function index(Request $request)
    {
        $q = Service::query()->orderBy('category')->orderBy('service_name');
        if (! ($request->boolean('all') && $request->user()->role === 'pemilik')) {
            $q->where('is_active', true);
        }

        return response()->json($q->get());
    }

    public function store(Request $request)
    {
        return response()->json(Service::create($this->validated($request)), 201);
    }

    public function update(Request $request, string $id)
    {
        $service = Service::findOrFail($id);
        $service->update($this->validated($request, true));

        return response()->json($service);
    }

    private function validated(Request $request, bool $partial = false): array
    {
        $r = $partial ? 'sometimes|required' : 'required';

        return $request->validate([
            'service_name' => "$r|string|max:100",
            'category' => "$r|in:kiloan,satuan",
            'unit' => "$r|in:kg,pcs",
            'price_per_unit' => "$r|numeric|min:0",
            'is_active' => 'sometimes|boolean',
        ]);
    }
}
