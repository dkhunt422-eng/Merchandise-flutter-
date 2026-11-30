<?php

namespace App\Http\Middleware;

use App\Models\AuditLog;
use App\Models\User;
use Closure;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Http\Request;
use Illuminate\Routing\Route;
use Symfony\Component\HttpFoundation\Response;
use Throwable;

class AuditApiMutations
{
    public function handle(Request $request, Closure $next): Response
    {
        $response = $next($request);
        if (! in_array($request->method(), ['POST', 'PUT', 'PATCH', 'DELETE'], true)
            || $response->getStatusCode() < 200
            || $response->getStatusCode() >= 300) {
            return $response;
        }

        $actor = $request->user();
        $route = $request->route();
        if (! $actor instanceof User || ! $route instanceof Route) {
            return $response;
        }

        try {
            [$subjectType, $subjectId] = $this->subject($route, $response);
            $payload = $this->safePayload($request);
            if (strlen((string) json_encode($payload)) > 32768) {
                $payload = [
                    'truncated' => true,
                    'field_names' => array_slice(array_keys($payload), 0, 100),
                ];
            }

            AuditLog::query()->create([
                'user_id' => $actor->getKey(),
                'event' => $route->getActionName(),
                'route' => $route->uri(),
                'http_method' => strtoupper($request->method()),
                'response_status' => $response->getStatusCode(),
                'subject_type' => $subjectType,
                'subject_id' => $subjectId,
                'ip_address' => $request->ip(),
                'user_agent' => $request->userAgent(),
                'payload' => $payload,
            ]);
        } catch (Throwable $error) {
            report($error);
        }

        return $response;
    }

    /** @return array{?string, ?string} */
    private function subject(Route $route, Response $response): array
    {
        foreach ($route->parameters() as $parameter) {
            if ($parameter instanceof Model) {
                return [$parameter->getMorphClass(), (string) $parameter->getKey()];
            }
        }

        $id = null;
        try {
            $body = json_decode($response->getContent(), true, flags: JSON_THROW_ON_ERROR);
            $candidate = $body['data']['id'] ?? null;
            if (is_int($candidate) || is_string($candidate)) {
                $id = (string) $candidate;
            }
        } catch (Throwable) {
            // Some successful writes return an empty response without a new record id.
        }

        [$controller] = explode('@', $route->getActionName(), 2);
        $controllerName = class_basename($controller);
        $modelName = str_ends_with($controllerName, 'Controller')
            ? substr($controllerName, 0, -strlen('Controller'))
            : $controllerName;
        $modelClass = 'App\\Models\\'.$modelName;
        if ($id !== null && class_exists($modelClass) && is_subclass_of($modelClass, Model::class)) {
            $model = app($modelClass);

            return [$model->getMorphClass(), $id];
        }

        return [$controller, $id];
    }

    /** @return array<string, mixed> */
    private function safePayload(Request $request): array
    {
        return $this->redact($request->except(['_token']));
    }

    /** @return array<string, mixed> */
    private function redact(array $values): array
    {
        $safe = [];
        foreach ($values as $key => $value) {
            $name = (string) $key;
            if (preg_match('/password|token|secret|authorization|api[_-]?key/i', $name) === 1) {
                $safe[$name] = '[redacted]';
            } elseif (is_array($value)) {
                $safe[$name] = $this->redact($value);
            } elseif ($value === null || is_scalar($value)) {
                $safe[$name] = $value;
            } else {
                $safe[$name] = '[omitted]';
            }
        }

        return $safe;
    }
}
