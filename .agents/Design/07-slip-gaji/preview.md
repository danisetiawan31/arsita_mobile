# Slip Gaji: preview

In-app viewer. Markup: `#popupSlipPreview`, `scan.html` 8591–8667. Logic: 11690–12576.

<img src="../screenshots/payslip-preview.png" width="240" alt="Preview"> <img src="../screenshots/payslip-fullscreen.png" width="240" alt="Fullscreen">

The slip content shown is a fake one-line PDF.

## Layout

Scrim `rgba(24,15,10,.78)`, blur 4px; modal 378×690, radius 18px, `#f8f3ee`.

| Area | Spec |
| --- | --- |
| Header 54px | Brown gradient; "Slip Gaji" 15px/900, "Periode Desember 2026" 8.5px; fullscreen and close, 33px |
| Zoom bar | Hint 7.8px; − / percentage (tap to reset) / + at 27px |
| Page area | Grey `#d9d9d9`, scrollable; page white, radius 6px |
| Footer | "Download Slip Gaji" (278×39) · "Tutup" (78×39) |

## Behaviour

- Zoom 80%–300% in 20% steps, or pinch.
- Fullscreen enlarges the modal with CSS and keeps the zoom level.
- PDF rendered with PDF.js 4.10.38 from cdnjs, one canvas per page, "Halaman N dari M" when more than one. Images are shown directly.
- Download asks for a fresh ticket, then navigates to it.
- Escape leaves fullscreen first, then closes; backdrop closes.

## States

| State | UI |
| --- | --- |
| Loading | Spinner "Memuat slip gaji..." |
| Failed or not a PDF/image | "Slip gaji tidak ditemukan"; modal shrinks, only "Tutup" |
