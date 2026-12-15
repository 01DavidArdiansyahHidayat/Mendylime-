# Mendylime Cloud & AI

Versi ini mempertahankan fitur UI Mendylime dan menambahkan jalur integrasi:

- Firebase Authentication email/password + verifikasi email.
- Firestore personal state, cache/offline write queue, dan listener snapshot lintas perangkat.
- Firestore global content untuk artikel, kontak bantuan, dan broadcast Admin.
- Chat profesional real-time berdasarkan peserta Firebase UID.
- Backend Node.js yang memverifikasi Firebase ID token sebelum meneruskan permintaan ke OpenAI.
- AI teks OpenAI dengan fallback offline berbasis aturan yang jelas bukan model AI.
- AI voice Realtime dua arah via WebRTC, token singkat dikeluarkan backend.

Lihat `FIREBASE_OPENAI_VOICE_SETUP.md` sebelum menjalankan aplikasi.

**Belum boleh dianggap production-ready:** konfigurasi cloud dan OpenAI harus dipasang pemilik, Admin harus dibuat dengan custom claim, build/test Flutter harus dijalankan, serta kebijakan privasi, retensi, persetujuan, keamanan klinis, dan signing release harus ditinjau.
