<?php

namespace App\Services;

use Illuminate\Support\Facades\Cache;
use Illuminate\Support\Facades\Http;
use Illuminate\Support\Facades\Log;
use Laravel\Sanctum\PersonalAccessToken;

/**
 * Kirim push notification lewat Firebase Cloud Messaging (HTTP v1).
 * Akses token Google dibuat dari kunci service account (JWT RS256) tanpa library tambahan.
 */
class FcmService
{
    private ?array $credentials = null;

    public function enabled(): bool
    {
        return $this->credentials() !== null;
    }

    /** Kirim ke semua perangkat yang sedang login milik user tertentu. */
    public function sendToUsers(array $userIds, string $body, ?string $orderId = null): void
    {
        if (! $this->enabled() || ! $userIds) {
            return;
        }
        $tokens = PersonalAccessToken::whereIn('tokenable_id', $userIds)
            ->whereNotNull('fcm_token')->pluck('fcm_token')->unique();

        foreach ($tokens as $token) {
            $this->send($token, 'Fresh Laundry', $body, array_filter(['order_id' => $orderId]));
        }
    }

    /** @return array{0:int,1:array} status HTTP dan isi respons FCM */
    public function send(string $token, string $title, string $body, array $data = []): array
    {
        try {
            $cred = $this->credentials();
            $res = Http::timeout(10)->withToken($this->accessToken())
                ->post("https://fcm.googleapis.com/v1/projects/{$cred['project_id']}/messages:send", [
                    'message' => [
                        'token' => $token,
                        'notification' => ['title' => $title, 'body' => $body],
                        'data' => (object) array_map('strval', $data),
                        // Channel prioritas tinggi supaya muncul sebagai banner, juga saat aplikasi ditutup
                        'android' => [
                            'priority' => 'high',
                            'notification' => [
                                'channel_id' => 'pesanan',
                                'sound' => 'default',
                                'notification_priority' => 'PRIORITY_HIGH',
                                'default_vibrate_timings' => true,
                            ],
                        ],
                    ],
                ]);

            // Token yang sudah tidak berlaku dihapus supaya tidak dikirimi lagi
            $code = $res->json('error.details.0.errorCode') ?? $res->json('error.status');
            if (in_array($code, ['UNREGISTERED', 'INVALID_ARGUMENT'], true)) {
                PersonalAccessToken::where('fcm_token', $token)->update(['fcm_token' => null]);
            }
            if ($res->failed()) {
                Log::warning('FCM gagal', ['status' => $res->status(), 'code' => $code]);
            } else {
                Log::info('FCM terkirim', ['pesan' => $body]);
            }

            return [$res->status(), $res->json() ?? []];
        } catch (\Throwable $e) {
            Log::warning('FCM error: '.$e->getMessage());

            return [0, ['error' => $e->getMessage()]];
        }
    }

    private function accessToken(): string
    {
        return Cache::remember('fcm_access_token', 3000, function () {
            $cred = $this->credentials();
            $now = time();
            $enc = fn (array $v) => rtrim(strtr(base64_encode(json_encode($v)), '+/', '-_'), '=');
            $unsigned = $enc(['alg' => 'RS256', 'typ' => 'JWT']).'.'.$enc([
                'iss' => $cred['client_email'],
                'scope' => 'https://www.googleapis.com/auth/firebase.messaging',
                'aud' => $cred['token_uri'],
                'iat' => $now,
                'exp' => $now + 3600,
            ]);
            openssl_sign($unsigned, $sig, $cred['private_key'], OPENSSL_ALGO_SHA256);
            $jwt = $unsigned.'.'.rtrim(strtr(base64_encode($sig), '+/', '-_'), '=');

            return Http::asForm()->timeout(10)->post($cred['token_uri'], [
                'grant_type' => 'urn:ietf:params:oauth:grant-type:jwt-bearer',
                'assertion' => $jwt,
            ])->throw()->json('access_token');
        });
    }

    private function credentials(): ?array
    {
        if ($this->credentials === null) {
            $path = config('laundry.fcm_credentials');
            $this->credentials = $path && is_file($path) ? json_decode(file_get_contents($path), true) : [];
        }

        return $this->credentials ?: null;
    }
}
