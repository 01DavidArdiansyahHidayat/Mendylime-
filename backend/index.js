import express from 'express';
import cors from 'cors';
import rateLimit from 'express-rate-limit';
import admin from 'firebase-admin';
import { createHash } from 'node:crypto';

const app = express();
app.use(cors({ origin: process.env.ALLOWED_ORIGINS?.split(',') ?? false }));
app.use(express.json({ limit: '32kb' }));
app.use(rateLimit({ windowMs: 60_000, limit: 30, standardHeaders: true, legacyHeaders: false }));

if (process.env.REQUIRE_FIREBASE_AUTH !== 'false' && !admin.apps.length) {
  admin.initializeApp();
}

async function verifyUser(req, res, next) {
  if (process.env.REQUIRE_FIREBASE_AUTH === 'false') return next();
  const header = req.headers.authorization ?? '';
  const token = header.startsWith('Bearer ') ? header.slice(7) : '';
  if (!token) return res.status(401).json({ error: 'Login Firebase diperlukan.' });
  try {
    const decoded = await admin.auth().verifyIdToken(token);
    if (!decoded.email_verified) return res.status(403).json({ error: 'Verifikasi email diperlukan.' });
    req.user = decoded;
    next();
  } catch {
    return res.status(401).json({ error: 'Token autentikasi tidak valid atau kedaluwarsa.' });
  }
}

app.get('/health', (_req, res) => res.json({ status: 'ok', service: 'Mendylime AI' }));

app.post('/chat', verifyUser, async (req, res) => {
  try {
    if (!process.env.OPENAI_API_KEY) return res.status(503).json({ error: 'OPENAI_API_KEY belum dipasang pada server.' });
    const message = String(req.body?.message ?? '').trim();
    if (!message || message.length > 6000) return res.status(400).json({ error: 'Pesan kosong atau terlalu panjang.' });

    const history = Array.isArray(req.body?.history) ? req.body.history.slice(-12) : [];
    const safeHistory = history.map((item) => ({
      role: item?.role === 'assistant' ? 'assistant' : 'user',
      content: String(item?.content ?? '').slice(0, 4000),
    }));

    const instructions = `Kamu adalah Teman Cerita AI di aplikasi Mendylime untuk dukungan emosional mahasiswa. Gunakan bahasa Indonesia yang hangat, tenang, tidak menghakimi, dan ringkas. Jangan mendiagnosis, jangan meresepkan obat, jangan menyatakan skrining sebagai diagnosis. Jangan mengaku sebagai psikolog. Dorong pengguna menghubungi psikolog/profesional jika masalah berat atau menetap. Jika ada indikasi bunuh diri, menyakiti diri, atau bahaya segera, utamakan keselamatan: sarankan menghubungi layanan darurat setempat dan orang tepercaya yang dapat mendampingi sekarang. Jangan menjanjikan kerahasiaan absolut.`;

    const safetyId = createHash('sha256').update(req.user?.uid || 'mendylime-local-dev').digest('hex');
    const upstream = await fetch('https://api.openai.com/v1/responses', {
      method: 'POST',
      headers: { Authorization: `Bearer ${process.env.OPENAI_API_KEY}`, 'Content-Type': 'application/json', 'OpenAI-Safety-Identifier': safetyId },
      body: JSON.stringify({
        model: process.env.OPENAI_MODEL || 'gpt-4.1-mini',
        instructions,
        input: [...safeHistory, { role: 'user', content: message }],
        max_output_tokens: 700,
      }),
    });
    const payload = await upstream.json();
    if (!upstream.ok) return res.status(502).json({ error: payload?.error?.message || 'Layanan AI sedang tidak tersedia.' });
    const reply = (payload.output ?? []).flatMap((o) => o.content ?? []).filter((c) => c.type === 'output_text').map((c) => c.text).join('\n').trim();
    if (!reply) return res.status(502).json({ error: 'AI tidak mengembalikan teks.' });
    return res.json({ reply });
  } catch (error) {
    console.error('AI request failed:', error?.message);
    return res.status(500).json({ error: 'Terjadi gangguan saat menghubungi AI.' });
  }
});


app.post('/realtime-token', verifyUser, async (_req, res) => {
  try {
    if (!process.env.OPENAI_API_KEY) return res.status(503).json({ error: 'OPENAI_API_KEY belum dipasang pada server.' });
    const safetyId = createHash('sha256').update(_req.user?.uid || 'mendylime-local-dev').digest('hex');
    res.set('Cache-Control', 'no-store');
    const upstream = await fetch('https://api.openai.com/v1/realtime/client_secrets', {
      method: 'POST',
      headers: { Authorization: `Bearer ${process.env.OPENAI_API_KEY}`, 'Content-Type': 'application/json', 'OpenAI-Safety-Identifier': safetyId },
      body: JSON.stringify({
        session: {
          type: 'realtime',
          model: process.env.OPENAI_REALTIME_MODEL || 'gpt-realtime-2.1',
          instructions: 'Kamu adalah Teman Cerita AI Mendylime. Berbicaralah dalam bahasa Indonesia dengan hangat, empatik, tidak menghakimi, dan ringkas. Kamu bukan psikolog dan tidak boleh mendiagnosis atau meresepkan obat. Untuk risiko menyakiti diri atau bahaya segera, arahkan pengguna menghubungi orang tepercaya dan layanan darurat setempat.',
          audio: { output: { voice: process.env.OPENAI_REALTIME_VOICE || 'marin' } }
        }
      })
    });
    const payload = await upstream.json();
    if (!upstream.ok) return res.status(502).json({ error: payload?.error?.message || 'Gagal membuat token Realtime.' });
    const value = payload?.client_secret?.value;
    if (!value) return res.status(502).json({ error: 'Token Realtime tidak tersedia dari OpenAI.' });
    return res.json({ value, expires_at: payload.client_secret.expires_at });
  } catch (error) {
    console.error('Realtime token failed:', error?.message);
    return res.status(500).json({ error: 'Tidak dapat menyiapkan sesi suara AI.' });
  }
});

const port = Number(process.env.PORT || 8080);
app.listen(port, () => console.log(`Mendylime AI backend listening on ${port}`));
