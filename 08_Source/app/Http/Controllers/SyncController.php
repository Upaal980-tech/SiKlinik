<?php

namespace App\Http\Controllers;

use App\Models\AppState;
use Illuminate\Http\Request;

class SyncController extends Controller
{
    // GET /api/sync -> ambil data
    public function show()
    {
        $state = AppState::find(1);

        // Kirim teks "null", BUKAN response()->json(null).
        // Laravel mengubah null jadi {}, dan {} dianggap "ada isi" oleh
        // JavaScript, sehingga frontend tidak memuat data seed.
        if (!$state) {
            return response('null', 200)->header('Content-Type', 'application/json');
        }

        // Kirim JSON mentah apa adanya, supaya struktur data tidak berubah.
        return response($state->data, 200)->header('Content-Type', 'application/json');
    }

    // POST /api/sync -> simpan data
    public function store(Request $request)
    {
        $raw = $request->getContent();

        json_decode($raw);
        if (json_last_error() !== JSON_ERROR_NONE) {
            return response()->json(['error' => 'JSON tidak valid'], 422);
        }

        AppState::updateOrCreate(['id' => 1], ['data' => $raw]);

        return response()->json(['status' => 'ok']);
    }
}