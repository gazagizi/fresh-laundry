<?php

namespace App\Http\Middleware;

use Closure;
use Illuminate\Http\Request;
use Symfony\Component\HttpFoundation\Response;

/**
 * Membatasi akses rute berdasarkan peran: role:pelanggan, role:staff,pemilik, role:pemilik
 */
class EnsureRole
{
    public function handle(Request $request, Closure $next, string ...$roles): Response
    {
        $user = $request->user();
        if (! $user || ! in_array($user->role, $roles, true)) {
            return response()->json(['message' => 'Anda tidak memiliki akses ke fitur ini.'], 403);
        }
        if (! $user->is_active) {
            return response()->json(['message' => 'Akun Anda sudah dinonaktifkan.'], 403);
        }

        return $next($request);
    }
}
