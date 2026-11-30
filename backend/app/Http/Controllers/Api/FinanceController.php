<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Requests\Finance\ExpenseRequest;
use App\Http\Requests\Finance\FinanceTransactionQueryRequest;
use App\Http\Resources\ExpenseResource;
use App\Http\Resources\FinanceTransactionResource;
use App\Models\Expense;
use App\Services\FinanceService;
use Illuminate\Http\Request;

class FinanceController extends Controller
{
    public function __construct(private readonly FinanceService $finance)
    {
    }

    public function summary(): array
    {
        return ['data' => $this->finance->summary()];
    }

    public function transactions(FinanceTransactionQueryRequest $request)
    {
        return FinanceTransactionResource::collection(
            $this->finance->transactions($request->user(), $request->validated()),
        );
    }

    public function expenses(Request $request)
    {
        $filters = $request->validate([
            'q' => ['sometimes', 'string', 'max:120'],
            'category' => ['sometimes', 'string', 'max:100'],
            'from' => ['sometimes', 'date'],
            'to' => ['sometimes', 'date', 'after_or_equal:from'],
            'sort_by' => ['sometimes', 'string', 'in:expense_date,category,amount,created_at'],
            'sort_order' => ['sometimes', 'string', 'in:asc,desc'],
            'per_page' => ['sometimes', 'integer', 'between:1,100'],
        ]);

        return ExpenseResource::collection(
            Expense::query()
                ->with('creator')
                ->search($filters['q'] ?? null)
                ->when(isset($filters['category']), fn ($query) => $query->where('category', $filters['category']))
                ->when(isset($filters['from']), fn ($query) => $query->whereDate('expense_date', '>=', $filters['from']))
                ->when(isset($filters['to']), fn ($query) => $query->whereDate('expense_date', '<=', $filters['to']))
                ->orderBy($filters['sort_by'] ?? 'expense_date', $filters['sort_order'] ?? 'desc')
                ->paginate($filters['per_page'] ?? 20)
                ->withQueryString(),
        );
    }

    public function store(ExpenseRequest $request)
    {
        return (new ExpenseResource($this->finance->createExpense($request->user(), $request->validated())))
            ->response()
            ->setStatusCode(201);
    }

    public function show(Expense $expense): ExpenseResource
    {
        return new ExpenseResource($expense->load('creator'));
    }

    public function update(ExpenseRequest $request, Expense $expense): ExpenseResource
    {
        return new ExpenseResource($this->finance->updateExpense($expense, $request->validated()));
    }

    public function destroy(Expense $expense)
    {
        $this->finance->archiveExpense($expense);

        return response()->json(['data' => ['message' => 'Expense archived.']]);
    }
}
