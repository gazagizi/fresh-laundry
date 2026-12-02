<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Customer;
use App\Models\User;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Facades\Log;
use Illuminate\Validation\Rule;
use Illuminate\Validation\ValidationException;

class AuthController extends Controller
{
    public function register(Request $request)
    {
        $data = $request->validate([
            'name' => 'required|string|max:100',
            'phone' => 'required|string|max:20|unique:users,phone',
            'email' => 'nullable|email|max:100|unique:users,email',
            'password' => 'required|string|min:8',
            'address' => 'nullable|string',
        ], [
            'phone.unique' => 'Nomor HP sudah terdaftar.',
            'email.unique' => 'Email sudah terdaftar.',
        ]);

        $user = DB::transaction(function () use ($data) {
            $user = User::create([
                'name' => $data['name'], 'phone' => $data['phone'], 'email' => $data['email'] ?? null,
                'password_hash' => Hash::make($data['password']), 'role' => 'pelanggan',
            ]);
            Customer::create(['user_id' => $user->user_id, 'address' => $data['address'] ?? null]);

            return $user;
        });

        return response()->json($this->tokenResponse($user), 201);
    }

    public function login(Request $request)
    {
        $data = $request->validate(['login' => 'required|string', 'password' => 'required|string']);
        $user = User::where('email', $data['login'])->orWhere('phone', $data['login'])->first();

        if (! $user || ! Hash::check($data['password'], $user->password_hash)) {
            throw ValidationException::withMessages(['login' => 'Email/no HP atau password salah.']);
        }
        if (! $user->is_active) {
            return response()->json(['message' => 'Akun Anda sudah dinonaktifkan.'], 403);
        }

        return response()->json($this->tokenResponse($user));
    }

    /** Simpan token FCM perangkat Android untuk sesi login ini (push notification). */
    public function saveFcmToken(Request $request)
    {
        $data = $request->validate(['token' => 'required|string|max:255']);
        $current = $request->user()->currentAccessToken();

        // Satu perangkat hanya terhubung ke satu sesi login
        $current::where('fcm_token', $data['token'])->where('id', '!=', $current->id)->update(['fcm_token' => null]);
        $current->forceFill(['fcm_token' => $data['token']])->save();
        Log::info('FCM token tersimpan', ['user' => $request->user()->name, 'sesi' => $current->id]);

        return response()->json(['message' => 'Token notifikasi tersimpan.']);
    }

    /** Catat kegagalan pendaftaran notifikasi dari HP (izin ditolak, token gagal dibuat, dll). */
    public function fcmStatus(Request $request)
    {
        $data = $request->validate(['stage' => 'required|string|max:30', 'error' => 'nullable|string|max:1000']);
        Log::warning('FCM perangkat gagal', [
            'user' => $request->user()->name,
            'tahap' => $data['stage'],
            'error' => $data['error'] ?? null,
            'perangkat' => substr((string) $request->userAgent(), 0, 120),
        ]);

        return response()->json(['message' => 'Tercatat.']);
    }

    public function logout(Request $request)
    {
        $request->user()->currentAccessToken()?->delete();

        return response()->json(['message' => 'Berhasil keluar.']);
    }

    public function me(Request $request)
    {
        return response()->json($this->profile($request->user()));
    }

    public function updateProfile(Request $request)
    {
        $user = $request->user();
        $data = $request->validate([
            'name' => 'required|string|max:100',
            'email' => ['nullable', 'email', 'max:100', Rule::unique('users', 'email')->ignore($user->user_id, 'user_id')],
            'address' => 'nullable|string',
        ]);
        $user->update(['name' => $data['name'], 'email' => $data['email'] ?? null]);
        if ($user->customer) {
            $user->customer->update(['address' => $data['address'] ?? null]);
        }

        return response()->json($this->profile($user->fresh()));
    }

    public function changePassword(Request $request)
    {
        $data = $request->validate(['old_password' => 'required|string', 'new_password' => 'required|string|min:8']);
        $user = $request->user();
        if (! Hash::check($data['old_password'], $user->password_hash)) {
            throw ValidationException::withMessages(['old_password' => 'Password lama salah.']);
        }
        $user->update(['password_hash' => Hash::make($data['new_password'])]);

        return response()->json(['message' => 'Password berhasil diubah.']);
    }

    public function notifications(Request $request)
    {
        $items = $request->user()->notifications()->limit(50)->get();

        return response()->json([
            'unread' => $items->where('is_read', false)->count(),
            'data' => $items->map(fn ($n) => [
                'notification_id' => $n->notification_id, 'order_id' => $n->order_id, 'message' => $n->message,
                'is_read' => $n->is_read, 'created_at' => $n->created_at?->format('Y-m-d H:i'),
            ])->values(),
        ]);
    }

    public function readNotifications(Request $request)
    {
        $request->user()->notifications()->where('is_read', false)->update(['is_read' => true]);

        return response()->json(['message' => 'Semua notifikasi sudah dibaca.']);
    }

    private function tokenResponse(User $user): array
    {
        return ['token' => $user->createToken('app')->plainTextToken, 'user' => $this->profile($user)];
    }

    private function profile(User $user): array
    {
        $user->loadMissing('customer');

        return [
            'user_id' => $user->user_id, 'name' => $user->name, 'email' => $user->email, 'phone' => $user->phone,
            'role' => $user->role, 'is_active' => $user->is_active,
            'customer' => $user->customer ? [
                'customer_id' => $user->customer->customer_id, 'address' => $user->customer->address,
                'points' => $user->customer->points,
            ] : null,
        ];
    }
}
