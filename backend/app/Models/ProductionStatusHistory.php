<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class ProductionStatusHistory extends Model
{
    protected $table = 'production_status_history';

    protected $fillable = ['production_job_id', 'from_status', 'to_status', 'changed_by', 'notes'];

    public function job(): BelongsTo
    {
        return $this->belongsTo(ProductionJob::class, 'production_job_id');
    }
}
