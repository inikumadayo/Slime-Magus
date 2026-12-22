# Panduan Pipeline Aset 3D: Blender → Godot 4
## Untuk **Slime Magus: The Shifting Hat**

Proyek ini sudah memiliki karakter **Pip (3 Wujud + Topi Penyihir 2-Segmen)**, **5 Ekspresi Wajah 2D**, dan **Toon Shader + Outline** yang langsung berjalan di Godot 4.  
Jika kamu ingin mengganti mesh bawaan dengan model 3D buatanmu sendiri di **Blender**, ikuti aturan di bawah agar langsung pas **tanpa perlu mengubah satu baris kode pun**!

---

## 1. Standar Skala & Orientasi di Blender
Agar model langsung cocok dengan kolisi dan arah gerak di `player.gd`:
* **Skala:** `1 meter di Blender = 1 unit di Godot`.
  * Tinggi tubuh **Jelly Mage**: `~0.85 m` (lebar `~0.95 m`).
  * Tinggi tubuh **Stone Slime**: `~1.0 m`.
  * Diameter **Wisp Slime**: `~0.55 m`.
* **Pivot / Origin:** Letakkan **Origin titik `(0, 0, 0)` di dasar kaki/bawah slime** (menyentuh lantai `Z = 0` di Blender).
* **Arah Hadap Depan:** Karakter menghadap ke **`+Y` di Blender** (atau saat ekspor `.glb` pastikan wajah menghadap **`+Z` di Godot**, karena `FaceQuad` dan rotasi gerak `player.gd` menggunakan `+Z` sebagai arah depan).
* **Apply Transforms:** Sebelum ekspor, tekan `Ctrl + A` → **All Transforms** (Location, Rotation, Scale).

---

## 2. Pengaturan Ekspor `.glb` (glTF 2.0) dari Blender
1. Pilih objek yang ingin diekspor → `File` → `Export` → `glTF 2.0 (.glb/.gltf)`.
2. Format: **glTF Binary (`.glb`)**.
3. Centang:
   * `Include` → **Selected Objects** (jika mengekspor satu per satu).
   * `Transform` → **+Y Up** (aktif secara default).
   * `Geometry` → **Apply Modifiers**.
   * `Animation` → centang jika model memiliki animasi Armature/Rig sendiri.
4. Simpan file ke folder:
   ```text
   godot_project/assets/models/
   ```
   Contoh penamaan: `pip_jelly.glb`, `pip_stone.glb`, `pip_wisp.glb`, `wizard_hat.glb`, `golem_boss.glb`.

---

## 3. Cara Mengganti Visual di `player.tscn` Tanpa Ubah Kode
Buka `scenes/player/player.tscn` di Godot 4:
1. Untuk mengganti tubuh **Jelly Mage**:
   * Sembunyikan `VisualRoot/FormJelly/BodyMesh`.
   * Drag `pip_jelly.glb` sebagai child dari `VisualRoot/FormJelly`.
2. Untuk mengganti tubuh **Stone Slime**:
   * Sembunyikan mesh di dalam `VisualRoot/FormStone`.
   * Drag `pip_stone.glb` sebagai child dari `VisualRoot/FormStone`.
3. Untuk mengganti **Topi Penyihir** (tetap dapat *secondary motion* otomatis!):
   * Sembunyikan mesh di dalam `VisualRoot/HatPivot`.
   * Drag `wizard_hat.glb` ke dalam `VisualRoot/HatPivot` (origin topi di bagian pinggir bawah topi).
4. **Menerapkan Toon Shader + Outline pada Model Blender:**
   * Klik mesh hasil impor → pada **Inspector** → `Surface Material Override` → pilih material dengan shader `res://assets/shaders/toon_surface.gdshader`, lalu pada `Next Pass` pasang `ShaderMaterial` dengan `res://assets/shaders/toon_outline.gdshader`.
5. **Mengganti / Menggambar Ulang Ekspresi Wajah 2D:**
   * Cukup edit atau timpa 5 file SVG di `godot_project/assets/textures/faces/`:
     * `face_normal.svg` (diam & jalan normal + kedipan otomatis)
     * `face_focus.svg` (menyerang, Ground Slam, wujud Stone)
     * `face_effort.svg` (mengangkat kotak/bom)
     * `face_shock.svg` (terkena serangan / gagal membesar di jeruji)
     * `face_happy.svg` (berubah wujud, menarik tuas, & selebrasi menang)
