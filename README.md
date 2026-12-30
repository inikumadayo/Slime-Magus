# Slime Magus: The Shifting Hat (Grand Expansion v2.0)

> **Tugas Mata Kuliah Teknologi Multimedia — Animasi Interaktif (UAD Semester 5)**  
> **Genre:** 3D Third-Person Action-Adventure & Puzzle RPG (Terinspirasi *Guardian Tales*)  
> **Engine:** Godot 4.8 (`GL Compatibility`)

---

## Fitur Utama & Pembeda
Kamu bermain sebagai **Pip**, seekor slime penyihir bertopi yang bertualang menyelamatkan Kristal Agung Desa Eldergrove melewati **Desa Hub + 3 Dunia Berbeda**:
1. **Transformasi 3 Wujud Fisika 3D + Combo & 3 Ultimate Skill `[F]`:**
   * **`[1]` Jelly Mage:** **Combo 3-Hit** (*Arcane Bolt* → *Twin Spread Bolts* → *360° Arcane Nova*), mekanik **angkat & lempar** (*Throw Trajectory Arc*), dan Ultimate **`[F]` Starfall Barrage** (8 bola sihir *homing*).
   * **`[2]` Stone Slime:** Menginjak **Saklar Berat**, ***Ground Slam*** pemecah batu/perisai + kawah retakan, cengkeraman anti-licin di **Lantai Es**, dan Ultimate **`[F]` Titan Quake** (3 gelombang gempa raksasa).
   * **`[3]` Wisp Slime:** Menyelinap **jeruji besi**, naik **pusaran angin**, memutar **Kincir Angin**, ***Dash*** berjejak *afterimage*, dan Ultimate **`[F]` Phantom Storm** (kebal + badai petir).
2. **Desa Hub "Eldergrove" + Toko Upgrade & 5 Skin Topi Live:**
   * **Master Glim** (mentor + dialog *typewriter* ala *Guardian Tales*), **Barnaby si Pandai Topi** (**Heart Vessel** Max HP `5→7`, **Arcane Lens**, **Feather Charm**, & **5 Skin Warna Topi/Slime** yang berubah *real-time*), serta **Papan Misi & 3 Portal Dunia**.
3. **3 Dunia Kampanye Unik + 3 Boss + Mode Hard:**
   * **Stage 1-1 — Menara Reruntuhan Malam:** 5 Zona bertingkat, jeruji & angin, pedupaan api, lorong pacu waktu, Peti Mimic rahasia, Skeleton Archer, & Boss **Archmage Penjaga** (+ Mode **`🔥 Boss Rematch Hard Mode`** dengan Hujan 5 Meteor!).
   * **Stage 1-2 — Hutan Kabut & Ngarai Kuno:** Hujan *real-time*, kilat petir, **Sungai ber-shader air mengalir**, **Kincir Angin Wisp** pengangkat jembatan, **Puzzle Cermin Pantul Sinar Kristal**, & Boss **Iron Dread Knight** (pancing serudukan tabrak 4 Pilar Batu!).
   * **Stage 1-3 — Benteng Kristal Beku:** Salju berkilau, **Lantai Es Licin berbasis fisika**, **Perangkap Duri Berirama**, & **Final Boss 3-Fase Lord Malakor** (Perisai Es → 2 Kloning Bayangan → Badai Laser Putar) → **Grand Ending & Credit Roll**!
4. **Presentasi Multimedia & Animasi Interaktif:**
   * *Opening Story Cutscene* 4 babak, *Cutscene Kamera Sinematik + Letterbox*, **Minimap Radar 2D *real-time***, **Buku Sihir `[Tab]`** (Kostum, Bestiary 8 Musuh & Boss, 10 Trofi Achievement + Toast), *Critical HP Vignette*, **Showcase / Photo Mode `[P]`** (putar kamera 360° & uji 3 wujud + 5 ekspresi wajah Pip untuk presentasi!), serta **Audio SFX & Dynamic BGM Prosedural PCM 16-bit** dengan slider volume BGM/SFX.

---

## Kontrol
| Tombol | Fungsi |
| :--- | :--- |
| `W A S D` / Panah | Gerak mengikuti arah kamera |
| `Mouse` / `Scroll` | Putar kamera 360° & Zoom in/out |
| `1` / `2` / `3` / `Q` | Ganti wujud (Jelly / Stone / Wisp / Siklus) |
| `Spasi` / `Klik Kiri` | Aksi Utama (Combo Sihir / Ground Slam / Wisp Dash) / Lanjut Dialog |
| `F` | **Ultimate Skill** (*Starfall Barrage* / *Titan Quake* / *Phantom Storm*) saat Mana 100% |
| `E` / `Klik Kanan` | Interaksi (NPC / Toko / Portal / Putar Cermin / Angkat & Lempar / Buka Peti) |
| `Tab` | **Buku Sihir** (Upgrade & Kostum, Bestiary Musuh, 10 Trofi Achievement) |
| `P` | **Showcase / Photo Mode** (bekukan dunia, putar 360°, uji 3 wujud & 5 ekspresi Pip) |
| `V` | Toggle kamera **Third-Person ↔ 3/4 Top-Down** |
| `Esc` | Pause Menu + Slider Volume BGM & SFX |
| `M` | Mute / Unmute Audio |
| `R` | Ulang Stage |

---

## Cara Menjalankan
* **Download Rilis Windows (Otomatis dari GitHub Actions):** Buka tab [**Releases**](https://github.com/inikumadayo/Slime-Magus/releases), unduh **`SlimeMagus-Windows-x64-<versi>.zip`**, ekstrak ke satu folder, lalu jalankan **`SlimeMagus.exe`**.
* **Build Lokal (Windows Standalone):** Jalankan `build/SlimeMagus.exe` (jika sudah diekspor secara lokal).
* **Via Godot Editor:** Buka **Godot 4.8** → **Import** → pilih `godot_project/project.godot`, lalu tekan **`F5`**.

## Dokumentasi & Kredit Aset 3D
* **Dokumen Konsep, Storyboard & Roadmap:** [docs/GDD_Konsep_Game.md](docs/GDD_Konsep_Game.md), [docs/STORYBOARD.md](docs/STORYBOARD.md), [docs/Storyboard_Slime_Magus.docx](docs/Storyboard_Slime_Magus.docx), dan [docs/ROADMAP_EXPANSION_V2.md](docs/ROADMAP_EXPANSION_V2.md).
* **KayKit Dungeon Pack 1.1**, **KayKit Forest Nature Pack 1.0**, **KayKit Skeletons 1.1**, dan **KayKit Character Animations 1.1** oleh Kay Lousberg (Lisensi CC0 / Public Domain).
* **Medieval Village MegaKit** oleh Quaternius (Lisensi CC0 / Public Domain).
