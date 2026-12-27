<?php

namespace App\Http\Controllers\Api;

use App\Models\User;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Hash;
use Illuminate\Validation\ValidationException;

class AuthController
{
    public function login(Request $request): JsonResponse
    {
        $credentials = $request->validate([
            'email' => ['sometimes', 'required_without:phone', 'nullable', 'email', 'max:254'],
            'phone' => ['sometimes', 'required_without:email', 'nullable', 'string', 'max:32'],
            'password' => ['required', 'string', 'min:8'],
        ]);

        $user = null;
        if (! empty($credentials['email'])) {
            $user = User::query()->where('email', $credentials['email'])->first();
        } elseif (! empty($credentials['phone'])) {
            $user = User::query()->where('phone', $credentials['phone'])->first();
        }

        if (! $user
            || ! Hash::check($credentials['password'], $user->password_hash)
            || $user->account_status !== 'active') {
            throw ValidationException::withMessages([
                'email' => ['The provided credentials are incorrect.'],
            ]);
        }

        $token = $user->createToken('flutter-admin')->plainTextToken;

        return response()->json([
            'data' => [
                'token' => $token,
                'account' => $this->accountData($user),
            ],
        ]);
    }

    public function logout(Request $request): JsonResponse
    {
        $request->user()->currentAccessToken()->delete();

        return response()->json(null, 204);
    }

    public function account(Request $request): JsonResponse
    {
        return response()->json([
            'data' => $this->accountData($request->user()),
        ]);
    }

    public function changePassword(Request $request): JsonResponse
    {
        $validated = $request->validate([
            'current_password' => ['required', 'string'],
            'new_password' => ['required', 'string', 'min:8', 'confirmed'],
        ]);

        /** @var User $user */
        $user = $request->user();
        if (! Hash::check($validated['current_password'], $user->password_hash)) {
            throw ValidationException::withMessages([
                'current_password' => ['The current password is incorrect.'],
            ]);
        }

        $user->password_hash = $validated['new_password'];
        $user->save();
        $user->tokens()->delete();

        return response()->json([
            'data' => ['password_changed' => true],
        ]);
    }

    private function accountData(User $user): array
    {
        return [
            'user_id' => $user->user_id,
            'full_name' => $user->full_name,
            'email' => $user->email,
            'phone' => $user->phone,
            'account_role' => $user->account_role,
            'account_status' => $user->account_status,
        ];
    }
}
