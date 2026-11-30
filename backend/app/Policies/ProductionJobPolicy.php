<?php

namespace App\Policies;

use App\Models\ProductionJob;
use App\Models\User;
use App\Policies\Concerns\ChecksPermissions;

class ProductionJobPolicy
{
    use ChecksPermissions;

    public function viewAny(User $user): bool { return $this->allows($user, 'production.view'); }
    public function view(User $user, ProductionJob $job): bool { return $this->allows($user, 'production.view'); }
    public function create(User $user): bool { return $this->allows($user, 'production.create'); }
    public function update(User $user, ProductionJob $job): bool { return $this->allows($user, 'production.update'); }
    public function delete(User $user, ProductionJob $job): bool { return $this->allows($user, 'production.delete'); }
    public function manageMaterials(User $user, ProductionJob $job): bool { return $this->allows($user, 'production.materials.manage'); }
    public function manageStages(User $user, ProductionJob $job): bool { return $this->allows($user, 'production.stages.manage'); }
}
