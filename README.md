# golom-rice

Implementasi dan pengumpulan data eksperimen **Golomb-Rice coding** pada kompresi citra grayscale 8-bit.
Tugas Individu 3, mata kuliah Pengkodean dan Kompresi Data (Muchammad Noor Arifin, NIM 101102400037, kelas CE-07-02).

Encoder dan decoder ditulis sendiri (tanpa codec jadi): prediktor (`none`, `left`, `MED`), zigzag, kode Rice (unary + k bit), kode escape, k statis atau adaptif, dan mode near-lossless (parameter δ).

## Isi repositori

| Berkas / folder | Keterangan |
|---|---|
| `Tugas3_Implementasi_Golomb-Rice.ipynb` | Notebook Python: implementasi, pengujian (Eksperimen A–E), tabel hasil, dokumentasi |
| `tugas3_golomb_rice.m` | Versi MATLAB dari program yang sama |
| `dataset/` | Tiga citra uji 128×128 (halus, sedang, berderau) |
| `dataset_percobaan/` | Citra tiap percobaan Eksperimen E (seed 0–4, 15 citra) |
| `hasil/` | Tabel CSV dan grafik hasil eksperimen |
| `laporan/` | Laporan (DOCX dan PDF) dalam template konferensi IEEE |

## Eksperimen

- **A**: prediktor × nilai k pada citra sedang (lossless, 9 konfigurasi)
- **B**: jenis citra (MED, k adaptif)
- **C**: near-lossless, δ ∈ {0, 1, 2, 4, 8}
- **D**: sapuan k statis 0–6 dibanding k adaptif
- **E**: pengulangan **5 percobaan** (seed 0–4, citra dibangkitkan ulang), 13 konfigurasi × 3 citra × 5 percobaan = 195 run, seluruhnya valid

Metrik: ukuran terkompresi (byte), CR = ukuran asli / ukuran terkompresi, waktu encode, PSNR.

## Ringkasan hasil (Eksperimen E, rata-rata ± simpangan baku)

| Konfigurasi | CR halus | CR sedang | CR berderau |
|---|---|---|---|
| none, k adaptif | 0,839 ± 0,009 | 0,883 ± 0,004 | 0,830 ± 0,001 |
| MED, k = 3 | 2,000 ± 0,001 | 1,695 ± 0,066 | 0,867 ± 0,038 |
| MED, k adaptif | 4,537 ± 0,160 | 1,606 ± 0,082 | 1,117 ± 0,017 |
| MED, k adaptif, δ = 4 | 7,002 ± 0,101 | 4,138 ± 0,437 | 2,034 ± 0,061 |

Tanpa prediktor, Golomb-Rice memperbesar data (CR < 1). Dengan prediktor MED, CR naik dan near-lossless memberi kendali CR terhadap PSNR (citra sedang: δ = 1 → 8, CR 2,371 → 5,803, PSNR 49,89 → 35,24 dB).

## Menjalankan

Python 3 dengan NumPy, Pandas, Pillow, Matplotlib:

```bash
jupyter nbconvert --to notebook --execute --inplace Tugas3_Implementasi_Golomb-Rice.ipynb
```

MATLAB (R2019a atau lebih baru, tanpa toolbox tambahan): jalankan `tugas3_golomb_rice.m` dari folder yang berisi `dataset/`, `dataset_percobaan/`, dan `hasil/`. Skrip juga membandingkan ukuran terkompresi dengan `hasil/tabel_5_percobaan_mentah.csv`.

## Catatan

- Versi MATLAB pernah dijalankan di MATLAB Online pada versi 20 percobaan: ukuran terkompresi seluruh 780 run identik dengan Python. Citra seed 0–4 adalah bagian dari 20 percobaan tersebut, tetapi skrip versi 5 percobaan belum dijalankan ulang di MATLAB.
- Dataset bersifat sintetis dan berukuran kecil, sehingga hasil pada citra alami dapat berbeda.
- Waktu bergantung mesin dan Python murni, jadi hanya untuk perbandingan relatif.
