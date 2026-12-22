# Slime Magus: The Shifting Hat — Master Roadmap v2.0 (Grand Expansion)

> Dokumen rancangan upgrade skala besar untuk mengubah *Slime Magus* dari *single-dungeon slice* menjadi game **3D Action-Adventure RPG multi-stage** bergaya *Guardian Tales* yang kaya mekanik animasi interaktif, progres RPG, dan variasi dunia.

---

## Ringkasan 5 Pilar Ekspansi

| Ekspansi | Fokus Utama | Dampak untuk Gameplay & Penilaian Animasi Interaktif |
| :--- | :--- | :--- |
| **Ekspansi A** | **Desa Hub Hidup, Toko Upgrade & 3 Dunia (*World 1-1, 1-2, 1-3*)** | Struktur kampanye penuh ala *Guardian Tales*: Hub NPC + 3 bioma unik (Reruntuhan Malam, Hutan Kabut, Benteng Es). |
| **Ekspansi B** | **Sistem Tempur Evolusi: Combo, Mana, Ultimate `[F]` & Musuh Baru** | Pertarungan makin dalam dengan 3 Ultimate dramatis (*camera zoom + slow-mo*), Skeleton Archer, Mage, & Peti Mimic. |
| **Ekspansi C** | **Puzzle Fisika & Perangkap Dinamis Generasi Baru** | Cermin pantul sinar kristal, kincir angin Wisp, es licin, duri berirama, & batu gelinding (*boulder chase*). |
| **Ekspansi D** | **Sinematik, Cuaca Dinamis, Shader Air/Es & Showcase Mode** | Opening Story Cutscene, hujan/kilat & salju, *critical HP vignette*, serta **Photo/Inspect Mode** untuk demo presentasi. |
| **Ekspansi E** | **Buku Sihir (`Tab`): Kostum Topi, Bestiary & Achievement** | Progres jangka panjang permanen: upgrade status pakai Koin, ganti skin topi/slime, ensiklopedia musuh, & trofi. |

---

## Detail Rancangan Setiap Ekspansi

### Ekspansi A — Desa Hub "Eldergrove" & 3 Dunia Berbeda
1. **Scene Hub Terpisah (`scenes/levels/village_hub.tscn`):**
   - Dibangun penuh memakai *Medieval Village MegaKit* + *KayKit Forest*: alun-alun bundar, air mancur kristal, 4 pondok tematik, jembatan kayu, dan 3 Portal Dunia bercahaya.
   - **3 NPC Interaktif:**
     - **Master Glim** — Pemandu cerita & progres dunia.
     - **Barnaby si Pandai Topi (Shopkeeper)** — Toko permanen menggunakan **Koin Emas**:
       - *Heart Vessel* (Max HP `5 → 6 → 7`)
       - *Arcane Lens* (Memperbesar & memperkuat *Arcane Bolt*)
       - *Feather Charm* (Mengurangi cooldown *Wisp Dash* & *Stone Slam*)
       - **Skin Topi & Slime:** *Classic Teal*, *Ember Crimson*, *Royal Gold*, *Void Amethyst*, *Sakura Blossom*.
     - **Papan Misi (*Quest Board*)** — Daftar target (*Kumpulkan 9 Star Pieces*, *Kalahkan Archmage tanpa kena damage*, *Tamatkan Hard Mode*).
2. **3 Stage Kampanye Unik:**
   - **Stage 1-1 — Menara Reruntuhan Malam:** Dungeon 5 zona saat ini, ditambah *Checkpoint Crystal* di tengah dungeon (respawn tanpa ulang dari awal!).
   - **Stage 1-2 — Hutan Kabut & Ngarai Kuno (`dungeon_02.tscn`):**
     - Lingkungan *outdoor* berkabut dengan jembatan kayu panjang, tebing bertingkat, air sungai ber-shader, hujan rintik + kilat sesekali.
     - Musuh baru: **Skeleton Archer** (garis bidik merah sebelum menembak) & **Peti Mimic**!
     - Boss Stage 1-2: **Iron Dread Knight** (serangan *charge* menyeruduk pilar hingga pusing!).
   - **Stage 1-3 — Benteng Kristal Beku (`dungeon_03.tscn`):**
     - Istana es berkilau dengan lantai es licin (inersi fisika lebih panjang kecuali berubah jadi **Stone Slime `[2]`** yang cengkeramannya kuat!).
     - Puzzle cermin cahaya + perangkap duri berirama.
     - **Final Boss — Lord Malakor, Raja Sihir Kuno** (3 fase penuh: fase Perisai Es → fase Kloning Bayangan → fase Badai Meteor & Laser Putar!).

---

### Ekspansi B — Evolusi Combat: Combo 3-Hit, Mana & Ultimate `[F]`
1. **Combo 3-Hit Jelly Mage `[1]`:**
   - Klik beruntun `1 → 2 → 3`: *Arcane Bolt* → *Twin Spread Bolt* → *Spinning Arcane Nova* (animasi putaran 360° + ekspresi `FOCUS` + partikel ledakan besar).
2. **Mana Gauge & Ultimate Skill `[F]` ("THE SHIFTING NOVA"):**
   - Bar biru di bawah HP terisi saat menyerang musuh, memecahkan objek, atau mengambil koin.
   - Saat penuh (100%), tekan **`[F]`** untuk memicu *micro-cutscene zoom* (0,35 detik) + jurus pamungkas sesuai wujud aktif:
     - **Jelly `[1]` — *Starfall Barrage*:** Menembakkan 8 bola sihir *homing* melengkung mengejar semua musuh di arena.
     - **Stone `[2]` — *Titan Quake*:** Melompat tinggi lalu menghempas 3 cincin gempa raksasa yang langsung menghancurkan semua perisai & melukai satu ruangan.
     - **Wisp `[3]` — *Phantom Storm*:** Kebal damage 3 detik + kecepatan super + menyambar musuh di sekitar dengan petir cyan.
3. **3 Musuh Baru dengan Animasi Skeletal KayKit:**
   - **Skeleton Archer** (`Skeleton_Rogue` / busur + panah *telegraph* garis merah).
   - **Skeleton Warlock** (`Skeleton_Mage` versi minion — bisa *blink/teleport* saat didekati!).
   - **Treasure Mimic** (terlihat seperti peti harta biasa di sudut ruangan, lalu melompat & mengejar saat didekati!).

---

### Ekspansi C — Puzzle Fisika & Perangkap Dungeon Generasi Baru
1. **Cermin Pantul Sinar (*Crystal Beam Relay*):** Pilar kristal memancarkan sinar laser biru; pemain memutar cermin dengan `[E]` hingga sinar memantul ke reseptor pembuka pintu.
2. **Kincir Angin Wisp:** Baling-baling sihir yang hanya berputar jika Pip terbang/dash melewatinya sebagai Wisp `[3]` untuk mengangkat jembatan gantung.
3. **Lantai Es Licin:** Gesekan rendah di Stage 1-3 — Jelly & Wisp meluncur bebas, sedangkan **Stone `[2]`** berhenti instan untuk pijakan presisi.
4. **Perangkap Berirama & Batu Gelinding:** Lantai duri bertimer (*telegraph* getaran sebelum naik) dan lorong batu gelinding raksasa.

---

### Ekspansi D — Presentasi Multimedia & Sinematik
1. **Opening Story Cutscene (`scenes/ui/intro_cutscene.tscn`):**
   - 4 babak diorama sinematik beranimasi (dengan musik lembut & teks narasi *typewriter* yang bisa di-*skip*) menceritakan asal-usul Pip menemukan Topi Penyihir Agung & pencurian Kristal Desa.
2. **Cuaca & Shader Khusus per Bioma:**
   - Hujan + kilat sesekali (Stage 1-2), salju berkilau melayang (Stage 1-3), shader air mengalir & lava berpendar.
   - Efek *Critical HP Vignette* (pinggir layar merah berdenyut halus saat HP tersisa 1).
3. **Showcase / Photo Mode (`[P]`):**
   - Membekukan dunia agar kamu bisa memutar kamera bebas 360°, mengganti 3 wujud & 5 ekspresi wajah Pip secara manual — **sangat kuat untuk sesi demo presentasi mata kuliah Animasi Interaktif!**

---

### Ekspansi E — Buku Sihir (`Tab`), Kostum & Achievement
1. **Menu Buku Sihir (`Tab`):**
   - Tab **Upgrade & Kostum**: melihat upgrade aktif & mengganti skin topi/slime kapan saja.
   - Tab **Bestiary**: daftar semua musuh & Boss yang pernah ditemui + tip kelemahan tiap wujud.
   - Tab **Trofi / Achievement**: 8 lencana pencapaian (*First Clear*, *All 9 Stars*, *Untouchable Boss*, *Rich Slime*, *Hard Mode Conqueror*, dll.) tersimpan permanen di `user://save_data.json`.

---

## Urutan Eksekusi yang Disarankan (Bertahap & Selalu Bisa Dimainkan)
1. **Tahap 1 (Combat & Feel Naik Kelas):** Ekspansi B (Combo 3-Hit, Mana Bar, 3 Ultimate `[F]`, & Musuh Skeleton Archer/Mimic) + Ekspansi D mini (*Photo/Showcase Mode `[P]`* & *Critical Vignette*).
2. **Tahap 2 (Hub RPG & Toko Upgrade):** Ekspansi A bagian 1 (`village_hub.tscn`, Toko Barnaby: upgrade HP/skill + 5 Skin Topi/Slime) + Ekspansi E (Buku Sihir `Tab` & Achievement).
3. **Tahap 3 (Opening Cutscene + Stage 1-2 *Hutan Kabut*):** Cerita pembuka sinematik + Level Outdoor Hutan Kabut + Hujan/Kilat + Puzzle Cermin/Kincir + Boss **Iron Dread Knight**.
4. **Tahap 4 (Stage 1-3 *Benteng Kristal Beku* & Final Boss):** Lantai es fisika + Duri berirama + Final Boss **Lord Malakor** + Ending Credit Roll!
