# Akun: Edit Profil, Foto Profil tab

Source: `js/account.js` (crop UI 95–143, processing 454–738).

<img src="../screenshots/account-edit-photo.png" width="220" alt="Photo tab"> <img src="../screenshots/account-photo-crop.png" width="220" alt="Crop"> <img src="../screenshots/account-photo-draft.png" width="220" alt="Unsaved draft">

## Tab

Card on `#fffaf5`, radius 16px, padding 14px.

| Element | Spec |
| --- | --- |
| Preview | 96px circle, 3px `#7a3b12` border + 3px cream ring |
| Text | "Foto Profil" + instructions, 13px (says max 200 KB) |
| "Unggah / Ambil Selfie" | Always; opens file picker with `capture="user"` |
| "Simpan Foto", "Batal" | Only with an unsaved draft |
| "Hapus Foto" | Outlined red `#9b3527`; only if a custom photo exists |

"Simpan Data" is hidden on this tab; "Kembali" stays.

## Crop dialog "Atur Foto Profil"

| Element | Spec |
| --- | --- |
| Dialog | 366px, radius 22px, padding 16px |
| Canvas | 332px circle (320px bitmap), drag to move, pinch to zoom |
| Hint | 13px muted |
| Zoom slider | From "fit whole photo" (min 0.1) to 3× |
| Confirm | "Pakai Foto" |

Accepts JPG, PNG, WebP up to 12 MB. Output is JPEG, stepping down 512→192px and quality 0.82→0.52 until at most 200 KB.

## States

| State | Message |
| --- | --- |
| Draft ready | "Foto belum disimpan. Tekan Simpan Foto untuk menyimpan." |
| Wrong type | "Pilih file JPG, PNG, atau WebP." |
| Too large | "Ukuran foto sumber maksimal 12 MB. ..." |
| Saved / removed | Alert "Berhasil"; header avatar updates |

## Issues

- The confirm button is not covered by the themed button rules, so it renders in the base blue `#2563eb`, Arial, radius 5px.
- Its label is "Pakai Foto" at first but is reset to "Siapkan Foto" after the first use.

## Data

`GET attendance/profile_photo` · `POST attendance/upload_profile_photo` (multipart `photo`) · `POST attendance/delete_profile_photo`.
