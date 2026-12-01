<?php

namespace Tests\Feature;

use Tests\TestCase;

class PlanExpiryTest extends TestCase
{
    public function test_site_works_through_the_last_day(): void
    {
        config(['app.plan_valid_until' => '2027-04-01']);
        $this->travelTo('2027-04-01 23:59:00');

        $this->get('/privacy')->assertOk();
        $this->get('/')->assertRedirect();
    }

    public function test_site_and_api_are_blocked_afterwards(): void
    {
        config(['app.plan_valid_until' => '2027-04-01']);
        $this->travelTo('2027-04-02 00:00:01');

        $this->get('/admin/login')->assertStatus(503)->assertSee('Please renew your plan');
        $this->postJson('/api/login')->assertStatus(503)->assertJson(['success' => false]);
        $this->get('/privacy')->assertOk();
    }

    public function test_empty_date_disables_expiry(): void
    {
        config(['app.plan_valid_until' => '']);
        $this->travelTo('2030-01-01');

        $this->get('/')->assertRedirect();
    }
}
