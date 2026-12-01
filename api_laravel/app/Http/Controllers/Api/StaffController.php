<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\User;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Hash;
use Illuminate\Validation\Rule;

/**
 * Kelola akun staff oleh pemilik (FR03).
 */
class StaffController extends Controller
{
    public function index()
    {
        return response()->json(User::where('role', 'staff')->orderBy('name')->get()->map(fn ($u) => $this->present($u)));
    }

    public function store(Request $request)
    {
        $data = $request->validate([
            'name' => 'required|string|max:100',
            'email' => 'required|email|max:100|unique:users,email',
            'phone' => 'required|string|max:20|unique:users,phone',
            'password' => 'required|string|min:8',
        ]);
        $user = User::create([
            'name' => $data['name'], 'email' => $data['email'], 'phone' => $data['phone'],
            'password_hash' => Hash::make($data['password']), 'role' => 'staff',
        ]);

        return response()->json($this->present($user), 201);
    }

    public function update(Request $request, string $id)
    {
        $user = User::where('role', 'staff')->findOrFail($id);
        $data = $request->validate([
            'name' => 'sometimes|required|string|max:100',
            'email' => ['sometimes', 'required', 'email', 'max:100', Rule::unique('users', 'email')->ignore($user->user_id, 'user_id')],
            'phone' => ['sometimes', 'required', 'string', 'max:20', Rule::unique('users', 'phone')->ignore($user->user_id, 'user_id')],
            'is_active' => 'sometimes|boolean',
            'password' => 'nullable|string|min:8',
        ]);
        if (! empty($data['password'])) {
            $data['password_hash'] = Hash::make($data['password']);
        }
        unset($data['password']);
        $user->update($data);
        if (array_key_exists('is_active', $data) && ! $data['is_active']) {
            $user->tokens()->delete();
        }

        return response()->json($this->present($user->fresh()));
    }

    private function present(User $u): array
    {
        return ['user_id' => $u->user_id, 'name' => $u->name, 'email' => $u->email, 'phone' => $u->phone, 'is_active' => $u->is_active];
    }
}
