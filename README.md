# wa-transkrip-n8n

Self-bot WhatsApp menggunakan **WAHA**, **n8n**, **Faster-Whisper (Speaches)**, dan **Groq AI** lewat Docker Compose untuk:
1. **Transkrip voice note (VN) & audio** (`!transkrip`).
2. **Mode `/offwa` (AI Auto-Reply Gratis via Groq)** — global untuk semua chat pribadi maupun khusus untuk nomor/chat tertentu.

Perintah kontrol hanya bisa dipicu dari nomor WhatsApp kamu sendiri (`fromMe: true`).

---

## Cara Pakai di WhatsApp

### 1. Transkrip Audio / Voice Note

| Cara | Perintah | Hasil Dikirim Ke |
|---|---|---|
| Reply VN/audio di chat mana saja (pribadi/grup) | `!tr` *(alias: `!transkrip`)* | Langsung membalas di **chat / grup yang bersangkutan** |
| Reply VN/audio di chat mana saja (mode diam-diam) | `!tr pv` *(alias: `!transkrip privat`)* | **Ruang Kontrol** (grup `/setcontrol` atau chat "Saya") |
| Forward VN/audio ke Ruang Kontrol / chat "Saya", lalu kirim teks | `!tr` | Langsung di chat tersebut |
| *(Opsional)* Set `AUTO_TRANSCRIBE_SELF_CHAT=true` di `.env` | Cukup forward VN ke Ruang Kontrol / chat "Saya" | Otomatis langsung ditranskrip tanpa ketik `!tr` |

### 2. Mode `/offwa` (AI Auto-Reply Groq — Global & Khusus Orang Tertentu)

Semua konfirmasi aktivasi/status dikirim ke **Ruang Kontrol** (default: chat **"Saya"**, atau bisa dipindah ke **grup khusus** lewat `/setcontrol`). AI **hanya membalas chat pribadi** (grup & status/broadcast selalu diabaikan), **menyapa sekali saja di pesan pertama** lalu langsung menjawab pertanyaan selanjutnya dengan memori percakapan (hingga 20 pesan / 6 jam) + **RAG manual**.

| Mode | Perintah | Lokasi Ketik | Fungsi |
|---|---|---|---|
| **Global ON** | `/offwa` atau `/offwa lagi di jalan` | Ruang Kontrol / Chat "Saya" | Aktifkan AI untuk **semua chat pribadi** (bisa tambah alasan opsional) |
| **Global ON (eksplisit)** | `/offwa global lagi rapat` | Chat mana saja | Aktifkan AI global dari chat mana saja |
| **Khusus 1 Orang ON (diam-diam)** | `/offwa 08123456789` atau `/offwa 08123456789 lagi sibuk` | Ruang Kontrol / Chat "Saya" | Aktifkan AI hanya untuk nomor tersebut (tanpa mengirim teks perintah ke chat orangnya) |
| **Khusus Chat Ini ON** | `/offwa sini` atau `/offwa` | Langsung di chat pribadi orang tsb | Aktifkan AI khusus untuk chat itu saja |
| **Matikan Khusus 1 Orang** | `/onwa 08123456789` (atau `/onwa sini` di chat tsb) | Ruang Kontrol / chat tsb | Matikan AI untuk orang tersebut (jika Global sedang ON, nomor ini otomatis dikecualikan) |
| **Matikan Global saja** | `/onwa global` | Chat mana saja | Matikan mode global, chat khusus tetap aktif |
| **Matikan Semua** | `/onwa` atau `/onwa semua` | Ruang Kontrol / Chat "Saya" | Matikan mode global **dan** semua chat khusus (juga mereset memori sesi) |
| **Cek Status** | `/statuswa` atau `/offwa status` | Ruang Kontrol / Chat "Saya" | Lihat status Global, ruang kontrol, daftar nomor khusus, dan jumlah catatan RAG |

### 3. Ruang Kontrol di Grup Khusus (`/setcontrol`) & RAG Manual (`/rag`)

| Fitur | Perintah | Fungsi |
|---|---|---|
| **Pindah Kontrol ke Grup** | `/setcontrol` (atau `/setgrup`) | Ketik di dalam grup WA pilihanmu — semua konfirmasi `/offwa`, `/rag`, dan hasil `!transkrip` akan dikirim ke grup itu (bisa juga simpan permanen di `CONTROL_CHAT_ID` pada `.env`) |
| **Kembalikan ke Chat Saya** | `/resetcontrol` | Kembalikan tujuan kontrol & transkrip ke chat **"Saya"** |
| **Tambah Pengetahuan RAG via WA** | `/rag tambah Judul \| Isi info` | Tambah catatan pengetahuan langsung lewat WA (misal jadwal, lokasi, FAQ) agar dipakai AI saat menjawab |
| **Lihat Daftar RAG** | `/rag list` | Lihat daftar topik dari file `knowledge/rag.md` dan catatan yang ditambah lewat WA |
| **Hapus / Reset RAG WA** | `/rag hapus <nomor>` atau `/rag reset` | Hapus item RAG yang ditambah lewat WA (isi file `knowledge/rag.md` tetap aman) |

> **RAG dari File:** Kamu juga bisa mengedit file [`knowledge/rag.md`](knowledge/rag.md) langsung di VPS (pisahkan tiap topik dengan `## Nama Topik`). Perubahan langsung dibaca otomatis tanpa perlu restart Docker!

### 4. Ringkasan AI Chat / Grup (`!r` & `!r pv`)

| Perintah | Lokasi Ketik | Hasil Dikirim Ke |
|---|---|---|
| `!r` atau `!r 100` *(default 50, maks 150 pesan)* | Chat grup / pribadi mana saja | Langsung membalas ringkasan di **chat / grup tersebut** |
| `!r pv` atau `!r pv 100` *(alias: `!ringkas pv`)* | Chat grup / pribadi mana saja | Dikirim **privat ke Ruang Kontrol** (grup `/setcontrol` atau chat "Saya") |

> Ringkasan otomatis dibagi menjadi *Topik Utama*, *Info / Keputusan Penting*, dan *Jadwal / Tugas / Action Item* memakai Groq AI (`0 MB` disk tambahan).

---

## Arsitektur Singkat

```text
WhatsApp (nomor kamu)
  └─> WAHA (event: message.any)
        └─> n8n Webhook (/webhook/wa-transkrip)
              ├─ [fromMe=true] Perintah /offwa, /onwa, /statuswa
              │     └─ Simpan state global & per-chat -> Kirim konfirmasi ke chat "Saya"
              ├─ [fromMe=true] Perintah !transkrip
              │     ├─ Download audio dari WAHA
              │     ├─ POST ke Faster-Whisper (Speaches) / Groq Whisper
              │     └─ Kirim hasil transkrip via WAHA (/api/sendText)
              └─ [fromMe=false] Chat pribadi masuk saat /offwa aktif
                    ├─ Cek status (khusus chat / global & tidak dikecualikan) + cooldown
                    ├─ Jeda 1-3 detik -> Tandai dibaca (/api/sendSeen) -> Mulai mengetik (/api/startTyping)
                    ├─ Jeda acak mengetik 5-15 detik -> POST ke Groq Chat Completions (openai/gpt-oss-120b)
                    └─ Berhenti mengetik (/api/stopTyping) -> Kirim balasan AI via WAHA (/api/sendText)
```

---

## Langkah Setup

### 1. Siapkan `.env`
```powershell
cd D:\myporto\wa-transkrip-n8n
Copy-Item .env.example .env
```
Buka `.env`, lalu minimal ubah:
- `WAHA_API_KEY` (isi teks acak rahasia)
- `WAHA_DASHBOARD_PASSWORD`
- `GROQ_API_KEY` (ambil gratis di `https://console.groq.com/keys` untuk fitur AI `/offwa`; kalau sudah mengisi `WHISPER_API_KEY` dengan key Groq `gsk_...`, boleh dibiarkan kosong karena otomatis dipakai bersama)
- `OFFWA_OWNER_NAME` (opsional, nama kamu agar AI lebih natural saat membalas)

### 2. Jalankan Container Docker

**Mode default (100% lokal dengan Faster-Whisper CPU):**
```powershell
docker compose up -d
```
*Catatan: Saat pertama kali dijalankan, container `whisper` akan mengunduh model `Systran/faster-whisper-small` (~500 MB) ke volume Docker `whisper-cache`.*

**Mode ringan tanpa container Whisper lokal (pakai Groq Whisper free tier):**
1. Uncomment 3 baris `WHISPER_*` milik Groq di `.env` dan isi API key Groq kamu.
2. Jalankan hanya WAHA + n8n:
   ```powershell
   docker compose up -d waha n8n
   ```

### 3. Nyalakan Session WAHA & Scan QR
Jalankan skrip helper (otomatis mengaktifkan NOWEB store + webhook `message.any` ke n8n):
```powershell
.\scripts\start-waha-session.ps1
```
Lalu buka WAHA Dashboard di `http://localhost:3000/dashboard`, login pakai username/password di `.env`, dan scan QR WhatsApp dari HP kamu.

### 4. Import Workflow ke n8n
1. Buka n8n di `http://localhost:5678` dan buat akun lokal pertama kali.
2. Klik menu **Workflows → Import from File**.
3. Pilih file `workflows/wa-transkrip-n8n.json`.
4. Aktifkan toggle **Active** di kanan atas workflow.

### 5. Uji Coba
- **Transkrip VN:** Kirim/forward satu voice note ke chat **"Saya"**, lalu balas dengan `!transkrip`.
- **AI Auto-Reply (`/offwa`):**
  - Ketik `/offwa lagi sibuk` di chat **"Saya"** (mode global) atau `/offwa 08123456789 lagi di jalan` (khusus 1 nomor).
  - Ketik `/statuswa` untuk cek status aktif.
  - Kirim pesan dari nomor WA lain untuk melihat AI Groq membalas otomatis, lalu matikan dengan `/onwa`.

---

## Troubleshooting Cepat

- **Webhook tidak masuk ke n8n:** Pastikan workflow di n8n sudah **Active** (bukan mode Test) dan jalankan ulang `.\scripts\start-waha-session.ps1` untuk memastikan event `message.any` terdaftar.
- **State `/offwa` tidak tersimpan:** Pastikan workflow dijalankan dalam mode **Active** (bukan tombol *Test workflow*), karena `$getWorkflowStaticData` di n8n hanya tersimpan permanen pada eksekusi aktif.
- **Audio di-reply tidak ketemu:** Pastikan session WAHA berjalan dengan `noweb.store.enabled = true` (sudah otomatis jika memakai `scripts/start-waha-session.ps1`). Alternatifnya, ubah `WAHA_ENGINE=WEBJS` di `.env` lalu `docker compose up -d`.
- **Transkrip di CPU terasa lambat:** Ubah `WHISPER_MODEL=Systran/faster-whisper-base` di `.env` (lebih cepat & ringan), atau pindah ke opsi Groq Whisper di `.env`.
