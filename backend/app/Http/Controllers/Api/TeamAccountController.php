<?php

declare(strict_types=1);

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\User;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Validation\Rule;

class TeamAccountController extends Controller
{
    private const STAFF_ROLES = ['data_editor', 'reviewer', 'administrator'];

    public function index(): JsonResponse
    {
        $accounts = User::query()
            ->whereIn('account_role', self::STAFF_ROLES)
            ->orderBy('full_name')
            ->get()
            ->map(fn (User $user) => $this->serialize($user))
            ->values();

        return response()->json(['data' => $accounts]);
    }

    public function store(Request $request): JsonResponse
    {
        $validated = $request->validate([
            'full_name' => ['required', 'string', 'max:180'],
            'email' => ['required', 'email', 'max:254', Rule::unique('app_users', 'email')],
            'phone' => ['sometimes', 'nullable', 'string', 'max:32'],
            'account_role' => ['required', Rule::in(self::STAFF_ROLES)],
            'password' => ['required', 'string', 'min:8'],
            'account_status' => ['sometimes', Rule::in(['active', 'pending'])],
        ]);

        $user = User::query()->create([
            'full_name' => $validated['full_name'],
            'email' => $validated['email'],
            'phone' => $validated['phone'] ?? null,
            'account_role' => $validated['account_role'],
            'account_status' => $validated['account_status'] ?? 'active',
            'password_hash' => $validated['password'],
        ]);

        return response()->json(['data' => $this->serialize($user)], 201);
    }

    public function updateStatus(Request $request, int $userId): JsonResponse
    {
        $validated = $request->validate([
            'account_status' => ['required', Rule::in(['active', 'suspended', 'closed'])],
        ]);

        $user = User::query()
            ->whereIn('account_role', self::STAFF_ROLES)
            ->findOrFail($userId);

        if ($request->user()->user_id === $user->user_id && $validated['account_status'] !== 'active') {
            return response()->json([
                'message' => 'You cannot suspend or close your own active account.',
            ], 409);
        }

        if ($user->account_status === 'closed' && $validated['account_status'] !== 'closed') {
            return response()->json([
                'message' => 'Closed accounts cannot be reactivated.',
            ], 409);
        }

        $user->account_status = $validated['account_status'];
        $user->save();

        if (in_array($validated['account_status'], ['suspended', 'closed'], true)) {
            $user->tokens()->delete();
        }

        return response()->json(['data' => $this->serialize($user)]);
    }

    /**
     * @return array<string, mixed>
     */
    private function serialize(User $user): array
    {
        return [
            'user_id' => $user->user_id,
            'full_name' => $user->full_name,
            'email' => $user->email,
            'phone' => $user->phone,
            'account_role' => $user->account_role,
            'account_status' => $user->account_status,
            'created_at' => $user->created_at?->toISOString(),
        ];
    }
}
