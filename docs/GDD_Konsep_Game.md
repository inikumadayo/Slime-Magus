# Dokumen Konsep Game (GDD Ringkas)
## **Slime Magus: The Shifting Hat** *(Working Title)*

> **Konteks:** Tugas Mata Kuliah Teknologi Multimedia — Animasi Interaktif  
> **Genre:** 3D Top-Down Action-Adventure & Puzzle (Terinspirasi *Guardian Tales*)  
> **Engine:** Godot 4 (3D)  
> **Tim:** Solo Developer  
> **Target Scope:** *Vertical Slice* — 1 Dungeon utuh (4 Ruangan, durasi main ±3–5 menit)

---

## 1. Gambaran Umum & Ide Utama

**Slime Magus: The Shifting Hat** adalah game petualangan dan puzzle 3D bersudut pandang *3/4 top-down* yang memadukan pesona eksplorasi, puzzle lingkungan (angkat-lempar objek, saklar, obor/bom), dan humor ekspresif ala *Guardian Tales* dengan mekanik utama **Transformasi Wujud** di ruang 3D.

Pemain mengendalikan **Pip**, seekor slime kecil yang tak sengaja mengenakan **Topi Penyihir Kuno**. Topi tersebut memungkinkan Pip mengubah struktur tubuhnya menjadi **3 wujud berbeda** (Normal, Berat, dan Ringan) secara instan untuk memecahkan teka-teki ruang 3D, memanfaatkan ketinggian/fisika, serta mengalahkan penjaga dungeon.

### Pembeda Utama (Unique Selling Point)
1. **3D Stylized bukan Pixel Art:** Menggunakan gaya *low-poly cel-shaded* yang cerah, ringan dijalankan, dan terasa seperti animasi kartun 3D.
2. **Transformasi Wujud Berbasis Fisika & Ruang 3D:** Bukan sekadar ganti tampilan, setiap wujud mengubah berat, ukuran, kecepatan, dan interaksi dengan lingkungan 3D (arus angin vertikal, celah sempit, saklar berat, batu retak).
3. **Animasi Interaktif sebagai Fokus Utama:** Karakter slime bertopi dirancang khusus untuk menonjolkan prinsip animasi (*squash & stretch*, *anticipation*, *secondary motion* pada ujung topi, serta ekspresi wajah reaktif).

---

## 2. Karakter Utama & 3 Wujud Transformasi

**Visual Anchor (Ciri Khas):** Di semua wujud, **Topi Penyihir** tetap berada di kepala Pip dan menyesuaikan ukuran/geraknya sehingga identitas karakter tetap kuat.

| Wujud | Visual | Gerakan & Animasi Khas | Fungsi Puzzle | Fungsi Combat |
| :--- | :--- | :--- | :--- | :--- |
| **1. Jelly Mage** *(Wujud Normal)* | Slime kenyal biru/toska, topi penyihir kebesaran, ekspresi polos ceria. | Gerak memantul kenyal (*squash & stretch*), angkat-lempar objek di atas kepala. | Menekan tuas biasa, mengangkat & melempar kotak/bom/obor ala *Guardian Tales*. | Serangan percikan sihir jarak dekat/pendek yang cepat. |
| **2. Stone Slime** *(Wujud Berat)* | Tubuh mengeras jadi batu/kristal ungu-gelap bersudut, topi bertengger miring. | Gerak lambat tapi mantap, hentakan dengan *camera shake* & partikel debu. | Menginjak **Saklar Berat**, menghancurkan **Batu/Dinding Retak**, kebal dorongan angin. | ***Ground Slam*** area untuk menghancurkan perisai musuh & menahan serangan. |
| **3. Wisp Slime** *(Wujud Ringan)* | Menyusut jadi bola awan/roh kecil bercahaya, topi melayang tipis di atasnya. | Melayang cepat, *dash* dengan jejak partikel cahaya. | Terbang naik mengikuti **Arus Kipas/Angin** ke lantai atas, masuk **Celah Sempit**, kejar pintu ber-timer. | ***Dash*** cepat untuk menghindari serangan area musuh/boss. |

### Efek Transisi Transformasi (*"Poof!" Animation*)
Agar pengerjaan solo tetap efisien namun terlihat profesional:
1. **Anticipation (0.12 detik):** Karakter sedikit memipih/mengembang.
2. **Swap + VFX:** Ledakan partikel asap & bintang sihir (`GPUParticles3D`) + SFX *"poof!"*, mesh wujud lama langsung ditukar ke mesh wujud baru.
3. **Overshoot / Bounce (0.18 detik):** Wujud baru muncul dengan efek memantul (*scale spring*) + ujung topi ikut berayun.

---

## 3. Penerapan Prinsip Animasi Interaktif

Karena fokus tugas adalah **Animasi Interaktif**, elemen berikut dijadikan prioritas utama:

1. **Squash & Stretch:** Diterapkan pada gerakan dasar slime, saat melompat/mendarat, dan saat berubah wujud.
2. **Secondary Motion (Follow-Through):** Ujung topi penyihir berayun tertinggal saat Pip berlari, berbalik arah, atau berhenti mendadak.
3. **Anticipation:** Sebelum *Ground Slam* (Wujud Berat), Pip melompat kecil dan menahan sebentar di udara sebelum menghantam tanah.
4. **Ekspresi Wajah Dinamis (2D Face Swap pada Model 3D):** Mata dan mulut menggunakan tekstur 2D (sprite/material swap) agar mudah diubah sesuai situasi:
   - `Idle/Happy` (normal & selebrasi)
   - `Focus/Angry` (menyerang / *Ground Slam*)
   - `Effort` (mengangkat objek berat)
   - `Shock/Dizzy` (terkena serangan musuh)
5. **Feedback Lingkungan Interaktif:** Saklar yang turun disertai cahaya indikator, pintu batu bergeser dengan debu, objek pecah berkeping-keping, serta *hit-flash* putih + *knockback* saat musuh terkena serangan.

---

## 4. Kontrol & Gameplay Dasar

| Aksi | Keyboard / Mouse |
| :--- | :--- |
| Gerak (8 Arah) | `W A S D` / Panah |
| Serang / Aksi Utama (*Slam* / *Dash*) | `Spasi` atau `Klik Kiri` |
| Interaksi (Angkat / Lempar / Tekan Tuas) | `E` atau `Klik Kanan` |
| Ubah Wujud: **Normal (Jelly)** | `1` |
| Ubah Wujud: **Berat (Stone)** | `2` |
| Ubah Wujud: **Ringan (Wisp)** | `3` |
| Siklus Ganti Wujud Cepat | `Q` / `Tab` |

*Catatan UI:* Di pojok layar terdapat HUD sederhana: **HP (hati)**, **ikon 3 wujud** (yang aktif menyala/membesar), dan **petunjuk tombol kontekstual** yang muncul di atas objek saat pemain mendekat (misal `[E] Angkat`).

---

## 5. Rancangan Level (*Vertical Slice*: 1 Dungeon = 4 Ruangan)

Dungeon bertema **Menara Reruntuhan Penyihir Kuno** dengan alur progresif:

### Ruangan 1 — Aula Angin *(Tutorial Gerak & Wujud Ringan)*
- **Tujuan:** Mengenalkan kontrol dasar, kamera 3/4, dan transformasi **Wisp Slime**.
- **Alur:**
  1. Pemain berjalan melewati jembatan pendek dan mengaktifkan tuas gerbang pertama (Wujud Normal).
  2. Jalan terhalang jeruji besi dengan celah kecil → berubah ke **Wisp Slime** untuk menyelinap lewat celah.
  3. Menginjak arus kipas/angin vertikal untuk melayang ke balkon atas dan membuka pintu ke Ruangan 2.

### Ruangan 2 — Ruang Timbangan Kuno *(Puzzle Wujud Berat & Lempar Objek)*
- **Tujuan:** Mengenalkan **Stone Slime** + mekanik angkat-lempar ala *Guardian Tales*.
- **Alur:**
  1. Dinding batu retak menghalangi kotak/bom → ubah ke **Stone Slime** lalu *Ground Slam* untuk menghancurkannya.
  2. Terdapat dua saklar: satu saklar biasa (ditahan dengan melempar/meletakkan kotak batu menggunakan **Jelly Mage**) dan satu **Saklar Berat** yang hanya turun jika diinjak **Stone Slime**.
  3. Kedua saklar aktif → jembatan/pintu ke Ruangan 3 terbuka.

### Ruangan 3 — Pelataran Penjaga *(Combat Interaktif)*
- **Tujuan:** Melatih pergantian wujud secara cepat saat bertarung.
- **Musuh (2 jenis saja agar efisien):**
  1. **Slime Gelap / Imp Kecil (x2):** Cepat, bisa langsung dikalahkan dengan serangan **Jelly Mage**.
  2. **Penjaga Perisai (x1):** Kebal serangan biasa dari depan → pemain harus menghantamnya dengan *Ground Slam* (**Stone Slime**) untuk memecahkan perisai, lalu menghabisinya atau menghindari serangan baliknya pakai *Dash* (**Wisp Slime**).
- Semua musuh kalah → gerbang ruang boss terbuka + muncul item pemulih HP.

### Ruangan 4 — Altar Kristal *(Mini-Boss & Selebrasi)*
- **Tujuan:** Klimaks singkat yang menguji ketiga wujud sekaligus.
- **Mini-Boss — *Golem Penjaga Menara*:** Memiliki 3 pola bergantian yang mudah dibaca (*telegraphed*):
  1. **Hentakan Gelombang:** Area merah muncul di lantai → hindari pakai *Dash* (**Wisp Slime**).
  2. **Mode Perisai Batu:** Boss menutup diri → pecahkan pakai *Ground Slam* (**Stone Slime**).
  3. **Fase Lemah / Bom Sihir:** Muncul bom kristal di arena → angkat & lempar ke arah Boss (**Jelly Mage**) untuk membuat Boss pusing (*stun*) lalu serang!
- **Penutup:** Boss kalah → muncul **Peti Harta / Kristal Sihir** → pemain membukanya → animasi selebrasi Pip melompat senang sambil melambai ke kamera → layar *Stage Clear*.

---

## 6. Gaya Visual & Audio (Art Direction)

- **Visual Style:** *Stylized Low-Poly + Cel-Shading (Toon Shader)* dengan palet warna hangat & kontras tinggi (batu reruntuhan krem/abu hangat, lumut hijau segar, slime biru cerah, sihir ungu/emas).
- **Kamera:** `Camera3D` perspektif sudut ~45°–55° (3/4 *top-down*) mengikuti pemain dengan *smooth lerp* dan sedikit *camera shake* saat *Ground Slam* atau terkena hit.
- **Audio (SFX & BGM):**
  - BGM dungeon petualangan ringan/ceria (1 track eksplorasi + 1 track boss opsional, bisa pakai aset CC0/bebas royalti).
  - SFX reaktif: suara *squish* slime, *"poof!"* transformasi, *thud* batu berat, desiran angin, bunyi saklar, pecah batu, dan kiprah kemenangan.

---

## 7. Arsitektur Teknis di Godot 4

### Struktur Folder Proyek (Rekomendasi)
```text
ProjectGame/
├── docs/                 # Dokumen konsep & catatan desain
├── godot_project/        # Root proyek Godot 4 (project.godot)
│   ├── assets/
│   │   ├── models/       # File .glb dari Blender (player, musuh, props)
│   │   ├── textures/     # Tekstur wajah 2D, palet warna, UI
│   │   ├── shaders/      # Toon shader, outline, hit-flash
│   │   └── audio/        # BGM & SFX
│   ├── scenes/
│   │   ├── player/       # Player.tscn + 3 model wujud
│   │   ├── enemies/      # Imp, ShieldGuard, MiniBoss
│   │   ├── interactables/# Switch, HeavySwitch, Crate, Bomb, WindFan, BreakableWall, Door
│   │   ├── levels/       # Dungeon_01.tscn (4 ruangan)
│   │   └── ui/           # HUD, MainMenu, Pause, StageClear
│   └── scripts/          # GDScript (Player, FormManager, StateMachine, Interactables)
```

### Hierarki Node Player (`Player.tscn`)
```text
Player (CharacterBody3D)
├── CollisionShape3D          # Berubah ukuran saat masuk Wisp (celah sempit)
├── VisualRoot (Node3D)       # Target efek squash & stretch + rotasi hadap
│   ├── Form_Jelly            # Mesh + AnimationPlayer / Skeleton
│   ├── Form_Stone            # Mesh + AnimationPlayer
│   ├── Form_Wisp             # Mesh + AnimationPlayer
│   └── TransformParticles    # GPUParticles3D efek "Poof!"
├── CarryPoint (Marker3D)     # Titik posisi objek yang diangkat di atas kepala
├── InteractArea (Area3D)     # Deteksi objek/tuas/musuh di depan pemain
├── AttackHitbox (Area3D)     # Area serangan & Ground Slam
└── AnimationTree / SFXPlayer # Pengatur transisi animasi & efek suara
```

---

## 8. Daftar Aset & Animasi Minimum (MVP Solo Dev)

### A. Model & Animasi Karakter (Prioritas Tertinggi)
- [ ] **Jelly Mage:** Idle, Move/Hop, Attack, Pick/Carry/Throw, Hit, Victory.
- [ ] **Stone Slime:** Idle, Heavy Move, Ground Slam (anticipation + impact).
- [ ] **Wisp Slime:** Float Idle, Fast Move/Dash, Updraft Float.
- [ ] **Ekspresi Wajah 2D:** 4 tekstur ekspresi (Normal, Fokus, Kaget/Hit, Senang).

### B. Musuh (Sederhana & Modular)
- [ ] **Imp Kecil:** Idle, Chase, Attack, Hit/Defeat.
- [ ] **Penjaga Perisai:** Idle, Guard, Shield Break, Chase/Attack, Defeat.
- [ ] **Mini-Boss Golem:** Idle, Shockwave Slam, Shield Phase, Stunned, Defeat.

### C. Props & Interaktif Lingkungan (Modular)
- [ ] Ubin lantai, dinding, pilar, gerbang pintu (animasi buka/tutup).
- [ ] Tuas biasa, Saklar biasa, Saklar berat.
- [ ] Kotak/Batu yang bisa diangkat & Bom Sihir.
- [ ] Dinding/Batu retak (bisa pecah), Jeruji celah sempit, Kipas/Kristal angin vertikal.
- [ ] Peti harta karun (animasi terbuka + cahaya).

---

## 9. Rencana Tahapan Pengerjaan (Roadmap)

1. **Fase 1 — Greybox & Core Prototype (Godot):**
   - Buat kontrol pemain, kamera 3/4, sistem ganti 3 wujud (pakai bentuk kapsul/kubus/bola dulu sebagai *placeholder*), dan mekanik dasar (*pick/throw*, *slam*, *dash*, *updraft*).
2. **Fase 2 — Mekanik Puzzle & 4 Ruangan Greybox:**
   - Bangun seluruh interaksi (saklar, celah sempit, batu retak, kipas angin, pintu) dan susun Ruangan 1–4 sampai bisa dimainkan dari awal hingga tamat.
3. **Fase 3 — Modeling & Animasi 3D (Blender → Godot):**
   - Buat model 3 wujud Pip beserta topi penyihirnya, ekspresi wajah 2D, animasi lengkap, lalu ganti *placeholder* di Godot. Lanjutkan dengan musuh & props lingkungan.
4. **Fase 4 — Combat, Mini-Boss & UI:**
   - Implementasikan AI sederhana untuk 2 musuh + 1 Mini-Boss, HUD (HP + indikator wujud), Main Menu, dan layar *Stage Clear*.
5. **Fase 5 — Polish ("Juice" & Presentasi):**
   - Tambahkan *toon shader*, partikel transformasi & debu, *camera shake*, *hit-flash*, BGM/SFX, lalu uji coba & perbaiki bug.
