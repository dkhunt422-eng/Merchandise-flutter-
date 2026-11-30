<?php

namespace Tests\Feature;

use App\Models\InventoryItem;
use App\Models\Employee;
use App\Models\Permission;
use App\Models\ProductionJob;
use App\Models\Role;
use App\Models\StockTransaction;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class ProductionTest extends TestCase
{
    use RefreshDatabase;

    public function test_job_materials_completion_and_finished_stock_share_one_transactional_ledger(): void
    {
        Sanctum::actingAs($this->userWithPermissions([
            'production.view', 'production.create', 'production.update', 'production.delete',
            'production.materials.manage', 'production.stages.manage', 'inventory.view',
        ]));
        $raw = InventoryItem::query()->create([
            'sku' => 'RS-RAW-JOB-01',
            'name' => 'Silver grain',
            'unit' => 'g',
            'quantity_on_hand' => '10.000',
            'net_weight_on_hand_g' => '100.000',
            'reorder_level' => '0.000',
        ]);
        $finished = InventoryItem::query()->create([
            'sku' => 'RS-FIN-JOB-01',
            'name' => 'Silver bracelet',
            'unit' => 'piece',
            'quantity_on_hand' => '0.000',
            'net_weight_on_hand_g' => '0.000',
            'reorder_level' => '0.000',
        ]);

        $created = $this->postJson('/api/v1/production/jobs', [
            'job_number' => 'JOB-9001',
            'product_name' => 'Silver bracelet',
            'finished_item_id' => $finished->id,
            'target_quantity' => '1.000',
            'target_net_weight_g' => '9.000',
            'stages' => ['Casting', 'Finishing'],
        ])->assertCreated()->assertJsonPath('data.status', 'planned');
        $jobId = $created->json('data.id');

        $this->postJson("/api/v1/production/jobs/{$jobId}/materials", [
            'inventory_item_id' => $raw->id,
            'quantity' => '2.000',
            'net_weight_g' => '20.000',
            'notes' => 'Issue silver for job',
        ])->assertOk()->assertJsonCount(1, 'data.materials');
        $this->assertSame('8.000', $raw->fresh()->quantity_on_hand);
        $this->assertSame('80.000', $raw->fresh()->net_weight_on_hand_g);

        $this->postJson("/api/v1/production/jobs/{$jobId}/status", ['status' => 'in_progress'])
            ->assertOk()->assertJsonPath('data.status', 'in_progress');
        $job = ProductionJob::query()->findOrFail($jobId);
        $lineId = $job->materials()->value('id');
        $stages = $job->stages()->orderBy('position')->get();

        $this->putJson("/api/v1/production/jobs/{$jobId}/stages/{$stages[0]->id}", ['status' => 'in_progress'])->assertOk();
        $this->putJson("/api/v1/production/jobs/{$jobId}/stages/{$stages[0]->id}", ['status' => 'completed'])->assertOk();
        $this->putJson("/api/v1/production/jobs/{$jobId}/stages/{$stages[1]->id}", ['status' => 'in_progress'])->assertOk();
        $this->putJson("/api/v1/production/jobs/{$jobId}/stages/{$stages[1]->id}", ['status' => 'completed'])->assertOk();
        $this->putJson("/api/v1/production/jobs/{$jobId}/stages/{$stages[1]->id}", ['status' => 'in_progress'])
            ->assertOk()->assertJsonPath('data.status', 'in_progress');
        $this->putJson("/api/v1/production/jobs/{$jobId}/stages/{$stages[1]->id}", ['status' => 'completed'])->assertOk();
        $this->postJson("/api/v1/production/jobs/{$jobId}/materials/{$lineId}/consumption", [
            'consumed_quantity' => '1.000',
            'consumed_net_weight_g' => '12.000',
        ])->assertOk();
        $this->postJson("/api/v1/production/jobs/{$jobId}/status", ['status' => 'quality_check'])
            ->assertOk()->assertJsonPath('data.status', 'quality_check');
        $this->postJson("/api/v1/production/jobs/{$jobId}/complete", [
            'actual_quantity' => '1.000',
            'actual_net_weight_g' => '11.000',
            'wastage_weight_g' => '2.000',
        ])->assertUnprocessable();
        $this->assertSame('80.000', $raw->fresh()->net_weight_on_hand_g);

        $this->postJson("/api/v1/production/jobs/{$jobId}/complete", [
            'actual_quantity' => '1.000',
            'actual_net_weight_g' => '8.000',
            'wastage_weight_g' => '2.000',
        ])->assertOk()->assertJsonPath('data.status', 'completed');

        $this->assertSame('9.000', $raw->fresh()->quantity_on_hand);
        $this->assertSame('88.000', $raw->fresh()->net_weight_on_hand_g);
        $this->assertSame('1.000', $finished->fresh()->quantity_on_hand);
        $this->assertSame('8.000', $finished->fresh()->net_weight_on_hand_g);
        $this->assertDatabaseHas('production_job_items', [
            'production_job_id' => $jobId,
            'consumed_quantity' => '1.000',
            'returned_quantity' => '1.000',
            'returned_net_weight_g' => '8.000',
        ]);
        $this->assertSame(3, StockTransaction::query()->count());
        $this->assertDatabaseHas('stock_transactions', ['type' => 'production_issue']);
        $this->assertDatabaseHas('stock_transactions', ['type' => 'production_return']);
        $this->assertDatabaseHas('stock_transactions', ['type' => 'production_output']);
    }

    public function test_stock_shortage_and_invalid_status_transitions_are_rejected(): void
    {
        Sanctum::actingAs($this->userWithPermissions([
            'production.view', 'production.create', 'production.update', 'production.materials.manage',
        ]));
        $raw = InventoryItem::query()->create([
            'sku' => 'RS-RAW-JOB-02',
            'name' => 'Silver wire',
            'unit' => 'g',
            'quantity_on_hand' => '1.000',
            'net_weight_on_hand_g' => '3.000',
        ]);
        $finished = InventoryItem::query()->create([
            'sku' => 'RS-FIN-JOB-02',
            'name' => 'Silver ring',
            'unit' => 'piece',
        ]);
        $jobId = $this->postJson('/api/v1/production/jobs', [
            'job_number' => 'JOB-9002',
            'product_name' => 'Silver ring',
            'finished_item_id' => $finished->id,
        ])->assertCreated()->json('data.id');

        $this->postJson("/api/v1/production/jobs/{$jobId}/materials", [
            'inventory_item_id' => $raw->id,
            'quantity' => '2.000',
            'net_weight_g' => '3.000',
            'notes' => 'Issue more than available',
        ])->assertUnprocessable();
        $this->postJson("/api/v1/production/jobs/{$jobId}/status", ['status' => 'quality_check'])
            ->assertStatus(409);
        $this->assertSame('1.000', $raw->fresh()->quantity_on_hand);
        $this->assertDatabaseCount('stock_transactions', 0);
    }

    public function test_assigned_employee_receives_job_assignment_and_status_notifications(): void
    {
        $manager = $this->userWithPermissions([
            'production.view', 'production.create', 'production.update',
            'production.stages.manage',
        ]);
        $employeeUser = $this->userWithPermissions(['notifications.view']);
        $employee = Employee::query()->create([
            'user_id' => $employeeUser->id,
            'employee_code' => 'RS-PROD-NOTICE-001',
            'name' => 'Asha Rao',
        ]);
        $finished = InventoryItem::query()->create([
            'sku' => 'RS-FIN-NOTICE-001',
            'name' => 'Silver anklet',
            'unit' => 'piece',
        ]);
        Sanctum::actingAs($manager);

        $jobId = $this->postJson('/api/v1/production/jobs', [
            'job_number' => 'JOB-NOTICE-001',
            'product_name' => 'Silver anklet',
            'finished_item_id' => $finished->id,
            'employee_ids' => [$employee->id],
            'stages' => ['Casting'],
        ])->assertCreated()->json('data.id');

        $this->assertDatabaseHas('notifications', [
            'user_id' => $employeeUser->id,
            'created_by' => $manager->id,
            'type' => 'production',
            'title' => 'Production job assigned',
        ]);
        $this->postJson("/api/v1/production/jobs/{$jobId}/status", ['status' => 'in_progress'])
            ->assertOk()->assertJsonPath('data.status', 'in_progress');
        $this->assertDatabaseHas('notifications', [
            'user_id' => $employeeUser->id,
            'created_by' => $manager->id,
            'type' => 'production',
            'title' => 'Production job status updated',
        ]);

        $stageId = ProductionJob::query()->findOrFail($jobId)->stages()->value('id');
        $this->putJson("/api/v1/production/jobs/{$jobId}/stages/{$stageId}", [
            'status' => 'blocked',
            'notes' => 'Waiting for a tool replacement.',
        ])->assertOk();
        $this->assertDatabaseHas('notifications', [
            'user_id' => $employeeUser->id,
            'created_by' => $manager->id,
            'type' => 'production',
            'title' => 'Production stage blocked',
        ]);

        Sanctum::actingAs($employeeUser);
        $this->getJson('/api/v1/notifications?status=unread')
            ->assertOk()
            ->assertJsonFragment(['title' => 'Production job assigned'])
            ->assertJsonFragment(['title' => 'Production job status updated'])
            ->assertJsonFragment(['title' => 'Production stage blocked']);
    }

    public function test_production_job_rejects_inactive_employee_assignments(): void
    {
        Sanctum::actingAs($this->userWithPermissions(['production.create']));
        $employee = Employee::query()->create([
            'employee_code' => 'RS-PROD-INACTIVE-001',
            'name' => 'Former Employee',
            'employment_status' => 'terminated',
        ]);
        $finished = InventoryItem::query()->create([
            'sku' => 'RS-FIN-INACTIVE-001',
            'name' => 'Silver pendant',
            'unit' => 'piece',
        ]);

        $this->postJson('/api/v1/production/jobs', [
            'job_number' => 'JOB-INACTIVE-001',
            'product_name' => 'Silver pendant',
            'finished_item_id' => $finished->id,
            'employee_ids' => [$employee->id],
        ])->assertUnprocessable()->assertJsonValidationErrors('employee_ids');

        $this->assertDatabaseCount('production_jobs', 0);
        $this->assertDatabaseCount('production_assignments', 0);
        $this->assertDatabaseCount('notifications', 0);
    }

    /** @param list<string> $permissionSlugs */
    private function userWithPermissions(array $permissionSlugs): User
    {
        $user = User::query()->create([
            'name' => 'Production Manager',
            'email' => fake()->unique()->safeEmail(),
            'password' => 'correct horse battery staple',
            'is_active' => true,
        ]);
        $role = Role::query()->create(['name' => 'Production Role '.uniqid(), 'slug' => 'production-'.uniqid()]);

        foreach ($permissionSlugs as $slug) {
            $permission = Permission::query()->firstOrCreate(
                ['slug' => $slug],
                ['name' => $slug, 'module' => explode('.', $slug, 2)[0]],
            );
            $role->permissions()->attach($permission->id);
        }
        $user->roles()->attach($role->id);

        return $user;
    }
}
