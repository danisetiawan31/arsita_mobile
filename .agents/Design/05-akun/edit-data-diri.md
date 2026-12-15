# Akun: Edit Profil, Data Diri tab

Source: `js/account.js` (fields 4–21, form 189–345, save 1032).

<img src="../screenshots/account-edit-data.png" width="240" alt="Data Diri"> <img src="../screenshots/account-edit-sip.png" width="240" alt="SIP section">

## Frame

Dialog 366×820 (max 720 wide). Header "Edit Profil" / "Perbarui data diri dan kepegawaian Anda.", with scroll-to-top ↑ and close × (42px). Scrolling body, fixed footer.

| Element | Spec |
| --- | --- |
| Tabs | "Data Diri" · "Foto Profil"; segmented control on `#f7f1eb`, radius 14px; selected tab white |
| Section title | 14px/800 `#754721` |
| Label | 13px/700 `#62462f`; required fields add `*` |
| Field | 328×44, radius 10px, 1px `#ddc9b7`, 14px |
| Footer | "Kembali" (solid brown) · "Simpan Data" (gradient), 159×42 |

## Fields

| Section | Label | Control | Rule |
| --- | --- | --- | --- |
| Data Diri | Nama dengan Gelar * | text | Required, 255 |
| | Nama tanpa Gelar | text | 255 |
| | Tanggal Lahir | date | Not after today |
| | Jenis Kelamin | select | Laki-laki, Perempuan |
| | Email | email | 254 |
| | Telepon | tel | Digits, spaces, `+ - . ( )`; 30 |
| | NIK | numeric | Empty or 16 digits, not all zero; hint below |
| Data Kepegawaian | Jabatan | text | 255 |
| | NIP | text | 50 |
| | Divisi | searchable select (Select2) | From server |
| | Status Pegawai | searchable select | From server |
| | Tipe Pegawai | searchable select | From server |
| SIP | Nomor SIP | text | 60 if linked to SIMRS, else 100 |
| | Tanggal Kedaluwarsa | date | |

## SIP section

Bordered fieldset (radius 16px), shown only for employee types that need a SIP (ids 1, 2, 8–17).

- Type 1 (doctor): number comes from SIMRS and has its own "Simpan Nomor SIP" button. "Muat Ulang Profil" appears after a conflict or failure.
- Other types: saved with the main form.
- Unavailable data shows "Data SIP belum tersedia. Hubungi admin." or the server's message.

The description text mentions "Simpan Perubahan", but the button is labelled "Simpan Data".

## States

| State | UI |
| --- | --- |
| Loading | "Memuat profil Anda...", controls disabled |
| Load failed | Error notice + "Muat Ulang"; save disabled |
| Saving | "Menyimpan..."; close and back disabled |
| Saved | Alert "Berhasil" and inline notice |
| Failed | Alert "Profil belum tersimpan" and inline notice |

Requests time out after 15s.

## Profile reminder

After login, if Tipe Pegawai or Jenis Kelamin is missing: dialog "Lengkapi Profil" with "Nanti" and "Lengkapi Profil", which opens this tab.

## Data

`GET attendance/me` · `POST attendance/update_profile` (returns a new token) · `POST attendance/update_simrs_sip {nomor_sip, expected_sip}`.
