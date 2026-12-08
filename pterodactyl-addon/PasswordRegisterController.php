<?php

namespace Pterodactyl\Http\Controllers\Auth;

use Illuminate\Database\QueryException;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Auth;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Facades\Log;
use Illuminate\Support\Facades\Schema;
use Illuminate\Support\Facades\Validator;
use Pterodactyl\Http\Controllers\Controller;
use Pterodactyl\Models\User;
use Ramsey\Uuid\Uuid;

class PasswordRegisterController extends Controller
{
    /**
     * Serve the panel authentication SPA view for GET /auth/register.
     */
    public function index(): mixed
    {
        try {
            if (class_exists(LoginController::class) && method_exists(LoginController::class, 'index')) {
                return app()->call([app(LoginController::class), 'index']);
            }
        } catch (\Throwable $e) {
            Log::warning('PasswordRegisterController fallback view used: ' . $e->getMessage());
        }

        if (view()->exists('templates/auth.core')) {
            return view('templates/auth.core');
        }

        return view('templates/wrapper');
    }

    /**
     * Register a new user directly with their chosen password and log them in
     * without generating a reset token or sending a password-setup email.
     */
    public function register(Request $request): JsonResponse
    {
        if (!$this->isRegistrationEnabled()) {
            return $this->errorResponse('Public registration is currently disabled.', 403);
        }

        $firstName = trim((string) $request->input('firstname', $request->input('first_name', $request->input('name_first', ''))));
        $lastName = trim((string) $request->input('lastname', $request->input('last_name', $request->input('name_last', ''))));
        $username = trim((string) $request->input('username', ''));
        $email = trim((string) $request->input('email', ''));
        $password = (string) $request->input('password', '');
        $passwordConfirmation = (string) $request->input(
            'password_confirmation',
            $request->input('passwordConfirmation', '')
        );

        $validator = Validator::make([
            'firstname' => $firstName,
            'lastname' => $lastName,
            'username' => $username,
            'email' => $email,
            'password' => $password,
            'password_confirmation' => $passwordConfirmation,
        ], [
            'firstname' => ['required', 'string', 'min:1', 'max:191'],
            'lastname' => ['required', 'string', 'min:1', 'max:191'],
            'username' => ['required', 'string', 'min:2', 'max:191', 'regex:/^[a-zA-Z0-9][a-zA-Z0-9_.-]*[a-zA-Z0-9]$/'],
            'email' => ['required', 'string', 'email', 'max:191'],
            'password' => ['required', 'string', 'min:8', 'max:255', 'confirmed'],
        ], [
            'firstname.required' => 'First name is required.',
            'lastname.required' => 'Last name is required.',
            'username.required' => 'Username is required.',
            'username.min' => 'Username must be at least 2 characters.',
            'username.regex' => 'Username must start and end with a letter or number and contain only letters, numbers, dots, underscores, or hyphens.',
            'email.required' => 'A valid email address is required.',
            'email.email' => 'Please enter a valid email address.',
            'password.required' => 'Password is required.',
            'password.min' => 'Password must be at least 8 characters long.',
            'password.confirmed' => 'Passwords do not match.',
        ]);

        if ($validator->fails()) {
            return $this->errorResponse($validator->errors()->first(), 422);
        }

        if (User::query()->whereRaw('LOWER(email) = ?', [mb_strtolower($email)])->exists()) {
            return $this->errorResponse('An account with this email address already exists.', 422);
        }

        if (User::query()->whereRaw('LOWER(username) = ?', [mb_strtolower($username)])->exists()) {
            return $this->errorResponse('This username is already taken. Please choose another.', 422);
        }

        try {
            $user = DB::transaction(function () use ($email, $username, $firstName, $lastName, $password): User {
                $user = new User();
                $user->uuid = Uuid::uuid4()->toString();
                $user->forceFill([
                    'email' => $email,
                    'username' => $username,
                    'name_first' => $firstName,
                    'name_last' => $lastName,
                    'root_admin' => false,
                    'use_totp' => false,
                    'totp_secret' => null,
                    'language' => (string) config('app.locale', 'en'),
                    'gravatar' => true,
                ]);
                $user->password = Hash::make($password);
                $user->skipValidation()->save();

                return $user;
            });
        } catch (QueryException $e) {
            if (str_contains(strtolower($e->getMessage()), 'duplicate') || (string) $e->getCode() === '23000') {
                return $this->errorResponse('An account with that email or username already exists.', 422);
            }

            Log::error('PasswordRegisterController database error during registration: ' . $e->getMessage());
            return $this->errorResponse('Could not create your account right now. Please try again.', 500);
        } catch (\Throwable $e) {
            Log::error('PasswordRegisterController unexpected error during registration: ' . $e->getMessage());
            return $this->errorResponse('Could not create your account right now. Please try again.', 500);
        }

        Auth::guard('web')->login($user);
        if ($request->hasSession()) {
            $request->session()->regenerate();
        }

        return new JsonResponse([
            'data' => [
                'complete' => true,
                'intended' => '/',
                'user' => [
                    'uuid' => $user->uuid,
                    'username' => $user->username,
                    'email' => $user->email,
                ],
            ],
        ]);
    }

    /**
     * Allow registration unless Arix theme settings explicitly disable it.
     */
    private function isRegistrationEnabled(): bool
    {
        $cfg = config('arix.advanced.registration');
        if ($cfg !== null) {
            return $this->toBoolean($cfg);
        }

        try {
            if (Schema::hasTable('settings')) {
                $rows = DB::table('settings')
                    ->where('key', 'LIKE', '%arix%registration%')
                    ->get();

                $best = null;
                foreach ($rows as $row) {
                    if (property_exists($row, 'key') && ($best === null || strlen((string) $row->key) < strlen((string) $best->key))) {
                        $best = $row;
                    }
                }

                if ($best && property_exists($best, 'value') && $best->value !== null && $best->value !== '') {
                    return $this->toBoolean($best->value);
                }
            }
        } catch (\Throwable $e) {
            // Fall through and allow registration if settings table lookup fails.
        }

        return true;
    }

    private function toBoolean(mixed $value): bool
    {
        if (is_bool($value)) {
            return $value;
        }

        $normalized = strtolower(trim((string) $value));
        return !in_array($normalized, ['0', 'false', 'off', 'no', ''], true);
    }

    private function errorResponse(string $detail, int $status = 422): JsonResponse
    {
        return new JsonResponse([
            'errors' => [
                [
                    'code' => 'DisplayException',
                    'status' => (string) $status,
                    'detail' => $detail,
                ],
            ],
        ], $status);
    }
}
