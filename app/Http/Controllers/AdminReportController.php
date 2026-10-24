<?php

namespace App\Http\Controllers;

use Kreait\Firebase\Contract\Database;

class AdminReportController extends Controller
{
    protected $database;
    public function __construct(Database $database) { $this->database = $database; }

    public function index()
    {
        $raw = $this->database->getReference('reports')->getValue();
        $reports = collect($raw ?? [])->map(function ($report, $key) {
            $report = is_array($report) ? $report : [];
            $report['_key'] = (string) $key;
            return $report;
        })->sortByDesc('created_at');
        $pendingCount = $reports->filter(fn ($r) => !in_array(strtolower((string)($r['status'] ?? 'pending')), ['resolved','closed','rejected'], true))->count();
        $resolvedCount = $reports->filter(fn ($r) => strtolower((string)($r['status'] ?? '')) === 'resolved')->count();
        return view('admin.reports', compact('reports','pendingCount','resolvedCount') + ['activePage' => 'reports']);
    }

    public function resolve($id)
    {
        $this->database->getReference('reports/' . $id)->update([
            'status' => 'Resolved',
            'resolved_at' => now()->toDateTimeString(),
        ]);
        return redirect()->back()->with('success', 'Report resolved successfully.');
    }
}