# Storyboard Final Animasi Interaktif (v2.0 Complete Edition)
## **Slime Magus: The Shifting Hat**

> **Mata Kuliah:** Teknologi Multimedia — Animasi Interaktif (UAD Semester 5)  
> **Format:** Game 3D Third-Person Action-Adventure & Puzzle RPG (*Godot 4.8 — GL Compatibility*)  
> **Karakter Utama:** **Pip** (Slime Penyihir Bertopi dengan 3 Wujud Fisika: *Jelly*, *Stone*, *Wisp* + 5 Skin Topi)  
> **Cakupan Alur Final:** Main Menu 3D → Opening Story Cutscene (4 Babak) → Desa Hub *Eldergrove* → **3 Dunia Kampanye** (Stage 1-1, 1-2, 1-3) + *Boss Rematch Hard Mode* → Grand Ending & Credit Roll  
> **Durasi Alur Main Lengkap:** ±12–18 menit

---

## 1. Diagram Alur Interaktif Lengkap (Interactive Flow v2.0)

```mermaid
flowchart TD
    MM["Scene 01: Main Menu 3D & Opening Cutscene<br/>(Diorama Reruntuhan, Rekor Save, & 4 Babak Cerita)"]
    HUB["Scene 02: Desa Hub Eldergrove<br/>(Master Glim, Toko Barnaby, Papan Misi, 3 Portal)"]
    S1["Scene 03–07: Stage 1-1 Menara Reruntuhan Malam<br/>(Prolog Desa, 5 Zona, Mimic, Archer, & Boss Archmage)"]
    S2["Scene 08: Stage 1-2 Hutan Kabut & Ngarai Kuno<br/>(Hujan/Kilat, Sungai Shader, Kincir Wisp, Cermin Sinar, & Iron Dread Knight)"]
    S3["Scene 09: Stage 1-3 Benteng Kristal Beku<br/>(Salju, Lantai Es Licin, Duri Berirama, & Final Boss Lord Malakor)"]
    END["Scene 10: Grand Ending & Credit Roll<br/>(Peti Kristal Agung, Trofi 10/10, & Selebrasi)"]
    HARD["Mode Bonus: Boss Rematch Hard Mode<br/>(Archmage 8 HP + Hujan 5 Meteor)"]
    BOOK["Overlay Global: Buku Sihir [Tab] • Photo Mode [P] • Pause [Esc]"]

    MM -->|Mulai Petualangan Baru| HUB
    MM -->|Boss Rematch Hard| HARD
    HUB -->|Portal 1-1| S1
    HUB -->|Portal 1-2| S2
    HUB -->|Portal 1-3| S3
    S1 -->|Stage Clear + Koin| HUB
    S2 -->|Stage Clear + Koin| HUB
    S3 -->|Kalahkan Malakor & Buka Peti Agung| END
    END -->|Lanjut Eksplorasi / Menu| HUB
    HARD -->|Stage Clear Hard| MM
    HUB -.->|Tab / P / Esc| BOOK
    S1 -.->|Tab / P / Esc| BOOK
    S2 -.->|Tab / P / Esc| BOOK
    S3 -.->|Tab / P / Esc| BOOK
```

---

## 2. Rincian 10 Scene Storyboard Final

---

### Scene 01 — Main Menu 3D & Opening Story Cutscene (4 Babak)
![Sketsa Scene 01](storyboard_images/scene_01_main_menu.jpg)

| Aspek | Keterangan |
| :--- | :--- |
| **Shot & Kamera** | *Medium Shot* sedikit menunduk (`FOV 46°`), kamera mengayun halus (*gentle orbit*) menghadap podium batu Pip di kanan layar; panel menu berbingkai emas di sisi kiri. Saat *Opening Cutscene*, tampilan *letterbox* sinematik penuh 4 babak. |
| **Visual & Lingkungan** | Reruntuhan malam berkabut ungu gelap bertekstur tanah lumut, gerbang lengkung batu, 2 obor dinding berkelip, peti emas, bara api melayang, serta siluet **Skeleton Archmage beranimasi *spellcast*** di kejauhan. Menampilkan **Lencana Rekor Save** (Rank, Star Pieces, Dompet Koin, & Trofi `/10`). |
| **Aksi Interaktif** | Memilih **Mulai Petualangan**, **🔥 Boss Rematch (Hard Mode)**, **📖 Putar Cerita Pembuka**, **Arena Latihan**, atau **Keluar**. Di Opening Cutscene: `[Spasi/Klik]` lanjut babak, `[Esc]` lewati cerita. |
| **Animasi & Prinsip** | Pip memantul lembut (*idle bounce*) + **kedip mata otomatis** dan tiap 3,2 detik melakukan transisi *"Poof!"* (**Jelly → Stone → Wisp**) dengan *squash & stretch*. Opening Cutscene menampilkan animasi teks *typewriter* + transisi warna atmosfer tiap babak. |
| **Audio** | BGM prosedural *dark-fantasy* (D minor) via PCM 16-bit; SFX `ui_click`, `dialogue_blip`, dan `transform`. |
| **Transisi** | *Opening Cutscene* (4 babak) → masuk ke **Desa Hub Eldergrove** (`village_hub.tscn`). |

---

### Scene 02 — Desa Hub "Eldergrove" (*Toko Barnaby, Master Glim & 3 Portal Dunia*)
![Sketsa Scene 02](storyboard_images/scene_07_village_hub.jpg)

| Aspek | Keterangan |
| :--- | :--- |
| **Shot & Kamera** | *Third-Person Follow* (`SpringArm3D`, jarak `4,8m`, bebas putar 360° + Zoom Scroll + toggle `[V]` Top-Down). |
| **Visual & Lingkungan** | Alun-alun batu *Medieval Village* (`34m × 34m`) dikelilingi 4 pondok beratap genteng & cerobong, **Air Mancur Kristal** berpijar cyan di pusat alun-alun, 8 lentera berkelip, gerobak kayu solid, dan hutan malam bertekstur solid. Di utara berjejer **3 Portal Dunia** (Biru 1-1, Hijau 1-2, Ungu 1-3). |
| **Aksi Interaktif** | 1) Bicara dengan **Master Glim** (`[E]`) untuk panduan dialog *Guardian Tales*. 2) Belanja di **Barnaby si Pandai Topi** (`[E]`): beli 3 Upgrade permanen (**Heart Vessel** Max HP `5→7`, **Arcane Lens**, **Feather Charm**) dan **5 Skin Warna Topi & Slime** (*Classic Teal*, *Ember Crimson*, *Royal Gold*, *Void Amethyst*, *Sakura Blossom*). 3) Periksa **Papan Misi** (`[E]`) atau tekan **`[Tab]`** membuka Buku Sihir. 4) Masuk salah satu dari 3 Portal Dunia (`[E]`). |
| **Animasi & Prinsip** | Kristal air mancur melayang berputar, cincin portal berotasi terus-menerus, balon emosi `! → ♥` melayang di atas Master Glim, serta **perubahan warna shader Pip secara *real-time*** saat berganti Skin Topi! |
| **Audio** | BGM Eksplorasi tenang; SFX `dialogue_blip`, `pickup`, `star` saat membeli upgrade, dan `transform` saat masuk portal. |
| **Transisi** | Masuk Portal Stage 1-1 (`dungeon_01.tscn`), Stage 1-2 (`dungeon_02.tscn`), atau Stage 1-3 (`dungeon_03.tscn`). |

---

### Scene 03 — Stage 1-1 Zona 0 & 1: Prolog Desa, Jeruji Besi & Pusaran Angin Wisp
![Sketsa Scene 03](storyboard_images/scene_02_zone1_wisp_wind.jpg)

| Aspek | Keterangan |
| :--- | :--- |
| **Shot & Kamera** | *Third-Person* menyusuri jalan desa menuju gerbang reruntuhan, kemudian mengikuti gerak vertikal Wisp naik ke balkon kayu (`Y = 2,4m`), diikuti ***Door-Open Cinematic Pan*** + *letterbox* saat tuas ditarik! |
| **Visual & Lingkungan** | Dimulai di halaman **Prolog Desa Terkutuk** bersama Master Glim, masuk ke Zona 1 berdinding tinggi `5,6m` dengan **5 jeruji besi murni**, kisi lantai **Pusaran Angin** biru-cyan, balkon kayu bertuas merah, **Star Piece #1**, dan **Minimap Radar 2D** di pojok kanan atas. |
| **Aksi Interaktif** | Berubah ke **Wisp `[3]`** untuk menyelinap melewati jeruji besi (sistem mencegah pembesaran di dalam celah sempit dengan ekspresi kaget `O_O`), melayang naik arus angin ke balkon, dan tarik Tuas (`[E]`). |
| **Animasi & Prinsip** | *Anticipation* → ledakan partikel *"Poof!"* → *overshoot bounce* menjadi roh bercahaya + 2 orb mengorbit; topi 2-segmen melengkung (*secondary motion*); **Drop Shadow** di bawah tubuh saat melayang; animasi tuas `-35° → +35°`. |
| **Audio** | SFX `transform`, `switch`, gemuruh batu `door`, dan denting `pickup` koin emas bermagnet. |
| **Transisi** | Cutscene kamera menyorot gerbang batu `Door_1to2` terbuka → lanjut ke Zona 2. |

---

### Scene 04 — Stage 1-1 Zona 2: Kripta Api, *Ground Slam*, Timbangan & Peti Mimic Rahasia
![Sketsa Scene 04](storyboard_images/scene_03_zone2_stone_crypt.jpg)

| Aspek | Keterangan |
| :--- | :--- |
| **Shot & Kamera** | *Wide Third-Person* di aula Kripta lebar (`28m`) dengan tanjakan mulus (*flush ramp*) menuju altar atas (`Y = 0,6m`). |
| **Visual & Lingkungan** | Sayap alkimia timur dengan meja, rak lilin, **Bola Api** oranye, serta **Peti Emas mencurigakan (Treasure Mimic!)** di ceruk sudut; sayap barat tertutup batu retak menyembunyikan Kotak Kayu & **Star Piece #2**; altar utara memiliki 2 Pedupaan Api + Saklar Oranye & Saklar Ungu Berat. |
| **Aksi Interaktif** | 1) Angkat & lempar Bola Api pakai **Jelly `[1]` + `[E]`** dibantu garis lengkung ***Throw Trajectory Arc*** untuk menyalakan 2 Pedupaan. 2) Pecahkan batu retak pakai **Stone `[2]` Ground Slam** + menaruh Kotak di Saklar Oranye + menginjak Saklar Ungu Berat. 3) Opsional: dekati Peti Rahasia untuk pertarungan kejutan melawan **Treasure Mimic** (+50 Koin & Trofi *Pembasmi Mimic*!). |
| **Animasi & Prinsip** | Lengan Jelly terangkat + ekspresi **Effort (`> <`)**; *Anticipation Jump* Stone Slam → ***Impact Squash*** + **Kawah Retakan Lantai sementara** + *Hit-Stop* + semburan pecahan batu 3D; Mimic melompat mengunyah dengan mata merah menyala. |
| **Audio** | SFX `pickup`, `throw`, `fire`, `slam`, `rock_break`, `explode`, dan `door`. |
| **Transisi** | *Door-Open Cinematic Pan* pada `Door_2to3` → masuk ke Zona 3. |

---

### Scene 05 — Stage 1-1 Zona 3: Lorong Pacu Waktu (*Timed Gate & Wisp Afterimage Dash*)
![Sketsa Scene 05](storyboard_images/scene_04_zone3_timed_dash.jpg)

| Aspek | Keterangan |
| :--- | :--- |
| **Shot & Kamera** | *Third-Person* menyusuri koridor panjang berkarpet kayu di tengah dengan 4 pilar sisi dan hitung mundur melayang. |
| **Visual & Lingkungan** | Saklar Biru Ber-Timer (`6,5 detik`) di selatan, barikade batu retak di tengah lorong, dan Gerbang Besi 3→4 berapit banner kuning di utara. |
| **Aksi Interaktif** | Hancurkan batu retak tengah dulu dengan **Stone `[2]`** sebagai jalan pintas, injak Saklar Biru, lalu ubah ke **Wisp `[3]`** dan tekan **`[Spasi]` Dash** beruntun menembus gerbang sebelum menutup. |
| **Animasi & Prinsip** | *Forward Stretch* Wisp + ujung topi melengkung tajam + **Jejak Bayangan Hantu (*Ghost Afterimage Trail*)** cyan transparan memudar di belakang Pip! |
| **Audio** | SFX `timer` berdetak, `door`, `transform`, dan `dash` berirama cepat. |
| **Transisi** | Melintasi gerbang timer masuk ke Pelataran Penjaga Tengkorak (Zona 4). |

---

### Scene 06 — Stage 1-1 Zona 4: Arena Penjaga (*Combo 3-Hit, Ultimate `[F]` & Skeleton Archer*)
![Sketsa Scene 06](storyboard_images/scene_05_zone4_skeleton_combat.jpg)

| Aspek | Keterangan |
| :--- | :--- |
| **Shot & Kamera** | *Dynamic Third-Person Combat* di arena luas (`24m`) dengan 4 pilar pelindung taktis, barikade samping, dan Bom Sihir di sudut. |
| **Visual & Lingkungan** | Dihuni **3 Skeleton Minion** (berpedang), **1 Skeleton Warrior** (berperisai emas), dan **1 Skeleton Archer** (membidik dengan **garis laser merah** di sudut timur laut) — seluruhnya memakai **animasi skeletal penuh *KayKit Rig_Medium*** dengan senjata terpasang ke tulang tangan (`BoneAttachment3D`). |
| **Aksi Interaktif** | Melancarkan **Combo 3-Hit Jelly** (*Arcane Bolt* → *Twin Spread* → *360° Arcane Nova*), memecahkan perisai Warrior pakai **Stone Slam `[2]`**, berlindung di balik pilar dari laser Archer, mengambil **Heart Drop (`+1 HP`)** dari musuh kalah, dan memicu **Ultimate `[F]`** saat Mana 100% (*Starfall Barrage* / *Titan Quake* / *Phantom Storm*). |
| **Animasi & Prinsip** | Animasi skeletal `Running_A`, `Melee_Blocking`, `Attack_Slice`, `Ranged_Bow_Aiming_Idle`, `Hit_A/B`, `Death_A`; *Hit-Stop* mikro, *Knockback*, *Floating Callout 3D* (`-1`, `PERISAI PECAH!`, `ARCANE NOVA!`), dan *Critical HP Red Vignette* saat 1 HP. |
| **Audio** | SFX `magic`, `shield_break`, `hit`, `explode`, `star` saat Mana penuh, dan `heal` saat semua penjaga tumbang. |
| **Transisi** | Gerbang 4→5 terbuka dengan cutscene pan → Pip mendaki **Tangga Megah** menuju Altar Boss! |

---

### Scene 07 — Stage 1-1 Zona 5: Mini-Boss *Skeleton Archmage* (+ Mode *Hard Boss Rematch*)
![Sketsa Scene 07](storyboard_images/scene_06_zone5_archmage_boss.jpg)

| Aspek | Keterangan |
| :--- | :--- |
| **Shot & Kamera** | **Boss Intro Cutscene** *letterbox* menyapu dramatis ke arah Skeleton Archmage, diikuti dialog kocak 2 baris, lalu kembali ke kamera tempur *Third-Person* dengan **Boss HP Bar + Panduan Fase Live** di atas layar. |
| **Visual & Lingkungan** | Altar tertinggi (`Y = 2,2m`) ber-4 pilar megah diterangi cahaya ungu & obor, 2 **Bom Sihir berlabel 3D** di sisi kiri & kanan, serta **Peti Harta Emas** tersegel di utara. |
| **Aksi Interaktif** | **Fase 1 (Perisai):** Pecahkan dengan **Stone Slam `[2]`**. **Fase 2 (Inti Kristal):** Lempar **Bom Sihir** (langsung meledak saat mengenai Boss!) sambil menghindari Gelombang Kejut Merah & **Hujan Meteor Sihir** (lingkaran merah di lantai) pakai **Wisp Dash `[3]`**. **Fase 3 (Stun):** Habisi dengan serangan apa saja! (Di *Hard Mode*: 8 HP + 5 Meteor sejak Fase 1!). |
| **Animasi & Prinsip** | Archmage melayang, beranimasi `Ranged_Magic_Spellcasting`, `Ranged_Magic_Raise`, `Ranged_Magic_Shoot`, `Ranged_Magic_Summon`, dan `Death_B`; meteor jatuh berapi + *camera shake* + *hit-stop* + *Chest Unlock Cutscene Pan*! |
| **Audio** | **Dynamic BGM Cross-Fade** otomatis dari Eksplorasi ke **Boss Battle 145 BPM** saat Boss aktif, lalu kembali tenang saat Boss kalah; SFX `victory` & layar **Stage Clear (`RANK S/A/B`, Timer, Koin, ★ 3/3)**! |
| **Transisi** | Kembali ke **Desa Hub Eldergrove** untuk membelanjakan koin di Toko Barnaby & masuk Portal Stage 1-2. |

---

### Scene 08 — Stage 1-2: *Hutan Kabut & Ngarai Kuno* (Hujan, Kincir, Cermin & *Iron Dread Knight*)
![Sketsa Scene 08](storyboard_images/scene_08_stage2_mist_forest.jpg)

| Aspek | Keterangan |
| :--- | :--- |
| **Shot & Kamera** | *Outdoor Third-Person* berkabut hijau-zamrud dengan *Cinematic Pan* saat Jembatan Ngarai terangkat, saat Gerbang Cermin terbuka, dan saat **Boss Iron Dread Knight** diperkenalkan. |
| **Visual & Lingkungan** | Bioma hutan hujan terbuka dengan **Hujan Rintik (`GPUParticles3D`)**, **Kilat Petir berkala**, **Sungai Ngarai ber-shader air mengalir** (`flowing_water.gdshader`), **Kincir Angin Wisp** di tepi sungai, pelataran **2 Cermin Pantul Sinar Kristal** + Skeleton Archer, jembatan batu retak, dan Arena 4 Pilar Batu Kuno. |
| **Aksi Interaktif** | 1) Dekati Kincir Angin sebagai **Wisp `[3]`** untuk mengangkat Jembatan Sungai Ngarai berpagar aman. 2) Putar 2 **Cermin Kristal (`[E]`)** hingga laser biru memantul ke Reseptor pembuka gerbang. 3) Lawan **Boss Iron Dread Knight** (6 HP): pancing **Serudukan Jalur Merah** menabrak salah satu dari **4 Pilar Batu** agar **PUSING 4,2 detik** (atau retakkan armornya pakai **Stone Slam `[2]`**), lalu habisi dengan Combo & Ultimate `[F]`! |
| **Animasi & Prinsip** | Partikel hujan dinamis mengikuti kamera, kilat petir (*DirectionalLight* flash), baling-baling kincir mempercepat rotasi, sinar laser memantul real-time, animasi lari & *pillar crash stun* (`Idle_B` + cincin bintang pusing berputar di atas kepala Ksatria!). |
| **Audio** | Gemuruh petir halus, suara air/angin, denting cermin `pickup`, benturan besi `shield_break`, dan *Boss BGM 145 BPM*. |
| **Transisi** | Membuka Peti Harta Hutan Kabut (+45 Koin & Trofi *Penakluk Hutan Kabut*) → kembali ke Hub untuk Portal Stage 1-3! |

---

### Scene 09 — Stage 1-3: *Benteng Kristal Beku* (Salju, Es Licin, Duri & Final Boss *Lord Malakor*)
![Sketsa Scene 09](storyboard_images/scene_09_stage3_ice_citadel.jpg)

| Aspek | Keterangan |
| :--- | :--- |
| **Shot & Kamera** | *Third-Person* menembus aula kastil es ungu-biru megah hingga puncak **Singgasana Lord Malakor** dengan *Final Boss Intro Cutscene* + 3 baris dialog klimaks. |
| **Visual & Lingkungan** | **Salju Berkilau (`GPUParticles3D`)**, menara kristal raksasa di luar kastil, **Aula Lantai Es Licin** berlapis kaca biru + **Perangkap Duri Kristal Berirama** (siklus aman → merah bergetar → duri mencuat), Pelataran Penjaga Beku, Tangga Kristal, dan Singgasana bermahkota ungu milik **Final Boss Lord Malakor (9 HP)**. |
| **Aksi Interaktif** | 1) Kendalikan seluncuran **Lantai Es Licin** (ubah ke **Stone `[2]`** untuk rem instan sebelum duri, atau **Wisp Dash `[3]`** melintas!). 2) Hadapi **3 Fase Epik Lord Malakor**: **Fase 1** pecahkan *Perisai Es* pakai **Stone Slam `[2]`**; **Fase 2** kalahkan **2 Kloning Bayangan** di kiri & kanan singgasana; **Fase 3** hindari **Laser Putar Raksasa** memakai **Wisp Dash `[3]`** sambil menghabisinya dengan Combo & Ultimate `[F]`! |
| **Animasi & Prinsip** | Fisika gesekan rendah es vs traksi tinggi Stone Slime, animasi duri naik-turun berirama (*anticipation jitter*), mahkota kristal melayang, berkas laser menyapu 360°, hujan kristal es, dan ledakan kekalahan *slow-motion*! |
| **Audio** | BGM Boss intens penuh ketegangan, efek pecah es/perisai, desing laser & meteor, serta fanfare kemenangan saat Malakor tumbang. |
| **Transisi** | Membuka **Peti Kristal Agung** (+60 Koin & Trofi #10 *Legenda Kristal Beku*) → transisi halus ke **Grand Ending & Credit Roll**! |

---

### Scene 10 — Grand Ending, Credit Roll & Fitur Multimedia (`[Tab]` Buku Sihir & `[P]` Photo Mode)
![Sketsa Scene 10](storyboard_images/scene_10_ending_credits.jpg)

| Aspek | Keterangan |
| :--- | :--- |
| **Shot & Kamera** | *Wide Cinematic Celebration* saat Pip menari kemenangan di atas Peti Kristal Agung, dilanjutkan layar **Grand Ending & Credit Roll** elegan berbingkai emas. Juga mencakup mode khusus presentasi: **Showcase / Photo Mode `[P]`** (orbit bebas 360° & zoom dekat ke wajah/topi Pip). |
| **Visual & Lingkungan** | Layar Ending menampilkan ucapan kemenangan menyelamatkan Desa Eldergrove, ringkasan progres permanen (Dompet Koin, Trofi `X/10`, jumlah tamat), dan daftar kredit bergulir otomatis (*tahan `[Spasi]` untuk mempercepat*). Di sepanjang game, **`[Tab]`** membuka **Buku Sihir** (Upgrade & 5 Skin, Bestiary 8 Musuh/Boss, 10 Trofi) dan **`[P]`** membuka toolbar uji langsung **3 Wujud & 5 Ekspresi Wajah Pip**. |
| **Aksi Interaktif** | Mempercepat credit roll (`Spasi`), memilih **Kembali ke Desa Hub Eldergrove** (melanjutkan koleksi 10 Trofi, belanja 5 Skin, & *Speedrun Rank S*) atau **Kembali ke Main Menu**. |
| **Animasi & Prinsip** | Tarian selebrasi *Victory Dance* Pip (`Happy ^ ^` + lompatan *squash-stretch* + partikel emas), guliran kredit halus, serta inspeksi bebas prinsip animasi 3D/2D pada *Photo Mode* `[P]`. |
| **Audio** | Fanfare `victory` diikuti BGM Eksplorasi hangat yang membawa suasana penutup yang memuaskan. |
| **Transisi** | Kembali ke `village_hub.tscn` atau `main_menu.tscn` dengan seluruh progres tersimpan permanen di `user://save_data.json`. |

---

## 3. Ringkasan Penerapan Prinsip Animasi Interaktif & Teknologi Multimedia

| Elemen Multimedia / Animasi | Implementasi Nyata di *Slime Magus v2.0* |
| :--- | :--- |
| **Squash & Stretch + Follow-Through** | Tubuh slime memipih/memanjang prosedural + **Topi Penyihir 2-Segmen** bermodel pegas inersia mengikuti gerak lari, mendarat, dan *Dash*. |
| **Anticipation, Impact & Game Feel** | Lompatan ancang-ancang *Ground Slam*, kawah retakan lantai, *Hit-Stop* mikro, *Camera Shake*, *Floating Callout 3D*, *Throw Trajectory Arc*, & *Drop Shadow*. |
| **2D Face Swap Dinamis + 3D Skeletal Rig** | 5 tekstur wajah SVG (`Normal` + kedip otomatis, `Focus`, `Effort`, `Shock`, `Happy`) pada model 3D Pip + animasi skeletal penuh *KayKit Rig_Medium* pada seluruh musuh & 3 Boss (`BoneAttachment3D`). |
| **Custom Shaders & Cuaca Dinamis** | *Toon Surface + Outline Shader*, *Flowing Water Shader* Sungai Ngarai, partikel hujan + kilat petir (Stage 1-2), salju berkilau (Stage 1-3), bara api & *Ghost Afterimage*. |
| **Audio Prosedural Sintesis PCM 16-bit** | Seluruh SFX + 2 jalur **Dynamic BGM** (Eksplorasi ↔ Boss Battle 145 BPM *cross-fade*) + slider volume BGM & SFX terpisah di Pause Menu. |
| **Mode Demo Presentasi (`[P]` & `[Tab]`)** | *Showcase / Photo Mode `[P]`* (bekukan dunia, putar 360°, uji 3 wujud & 5 ekspresi live) + *Buku Sihir `[Tab]`* (Bestiary, Kostum, 10 Trofi) + *Opening Cutscene* & *Ending Credit Roll*. |
