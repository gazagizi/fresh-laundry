<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Customer;
use App\Models\User;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Hash;
use Illuminate\Validation\Rule;

/**
 * Kelola data pelanggan oleh staff (FR04). Pelanggan konter dibuatkan akun (D13).
 */
class CustomerController extends Controller
{
    public function index(Request $request)
    {
        $q = Customer::with('user')->withCount('orders');
        if ($phone = $request->query('phone')) {
            $q->whereHas('user', fn ($u) => $u->where('phone', $phone));
        }
        if ($search = $request->query('search')) {
            $q->whereHas('user', fn ($u) => $u->where('name', 'like', "%{$search}%")->orWhere('phone', 'like', "%{$search}%"));
        }

        return response()->json($q->get()->sortBy(fn ($c) => $c->user->name)->values()->map(fn ($c) => $this->present($c)));
    }

    public function store(Request $request)
    {
        $data = $request->validate([
            'name' => 'required|string|max:100',
            'phone' => 'required|string|max:20|unique:users,phone',
            'email' => 'nullable|email|max:100|unique:users,email',
            'address' => 'nullable|string',
        ], ['phone.unique' => 'Nomor HP sudah terdaftar.']);

        $customer = DB::transaction(function () use ($data) {
            // Password awal = nomor HP, pelanggan bisa menggantinya setelah login
            $user = User::create([
                'name' => $data['name'], 'phone' => $data['phone'], 'email' => $data['email'] ?? null,
                'password_hash' => Hash::make($data['phone']), 'role' => 'pelanggan',
            ]);

            return Customer::create(['user_id' => $user->user_id, 'address' => $data['address'] ?? null]);
        });

        return response()->json($this->present($customer->load('user')->loadCount('orders')), 201);
    }

    public function update(Request $request, string $id)
    {
        $customer = Customer::with('user')->findOrFail($id);
        $data = $request->validate([
            'name' => 'required|string|max:100',
            'phone' => ['required', 'string', 'max:20', Rule::unique('users', 'phone')->ignore($customer->user_id, 'user_id')],
            'email' => ['nullable', 'email', 'max:100', Rule::unique('users', 'email')->ignore($customer->user_id, 'user_id')],
            'address' => 'nullable|string',
        ]);
        $customer->user->update(['name' => $data['name'], 'phone' => $data['phone'], 'email' => $data['email'] ?? null]);
        $customer->update(['address' => $data['address'] ?? null]);

        return response()->json($this->present($customer->fresh('user')->loadCount('orders')));
    }

    private function present(Customer $c): array
    {
        return [
            'customer_id' => $c->customer_id, 'user_id' => $c->user_id, 'name' => $c->user->name,
            'phone' => $c->user->phone, 'email' => $c->user->email, 'address' => $c->address,
            'points' => $c->points, 'total_orders' => $c->orders_count ?? 0,
        ];
    }
}
