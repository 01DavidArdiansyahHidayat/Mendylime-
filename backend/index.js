
import express from 'express';
import cors from 'cors';
import rateLimit from 'express-rate-limit';

import {
  initializeApp,
  applicationDefault,
  getApps,
} from 'firebase-admin/app';

import { getAuth } from 'firebase-admin/auth';

import { execFile } from 'node:child_process';
import { promisify } from 'node:util';

import {
  mkdtemp,
  readFile,
  rm,
} from 'node:fs/promises';

import { tmpdir } from 'node:os';
import { join } from 'node:path';

// ============================================================
// KONFIGURASI
// ============================================================

const app = express();

const PORT = Number(process.env.PORT || 8787);

const OLLAMA_BASE_URL = (
  process.env.OLLAMA_BASE_URL || 'http://127.0.0.1:11434'
).replace(/\/+$/, '');

const OLLAMA_MODEL = process.env.OLLAMA_MODEL || 'qwen2.5:3b';

const REQUIRE_FIREBASE_AUTH =
  process.env.REQUIRE_FIREBASE_AUTH !== 'false';

const PYTHON_BIN = process.env.PYTHON_BIN || 'py';

const execFileAsync = promisify(execFile);

let firebaseAuth = null;

// ============================================================
// FIREBASE ADMIN
// ============================================================

if (REQUIRE_FIREBASE_AUTH) {
  try {
    if (getApps().length === 0) {
      initializeApp({
        credential: applicationDefault(),
      });
    }

    firebaseAuth = getAuth();

    console.log('Firebase Admin berhasil diinisialisasi.');
  } catch (error) {
    console.error('Firebase Admin gagal diinisialisasi:', error.message);

    console.error(
      'Periksa GOOGLE_APPLICATION_CREDENTIALS dan file service account.',
    );

    process.exit(1);
  }
} else {
  console.warn(
    'PERINGATAN: Verifikasi Firebase dinonaktifkan.',
  );
}

// ============================================================
// MIDDLEWARE
// ============================================================

app.use(
  cors({
    origin: true,
    methods: ['GET', 'POST', 'OPTIONS'],
    allowedHeaders: ['Content-Type', 'Authorization'],
  }),
);

app.use(
  express.json({
    limit: '32kb',
  }),
);

const limiter = rateLimit({
  windowMs: 60 * 1000,
  limit: 30,
  standardHeaders: true,
  legacyHeaders: false,
  message: {
    error: 'Terlalu banyak permintaan. Silakan coba kembali nanti.',
  },
});

app.use(limiter);

// ============================================================
// VERIFIKASI FIREBASE AUTHENTICATION
// ============================================================

async function verifyUser(req, res, next) {
  if (!REQUIRE_FIREBASE_AUTH) {
    return next();
  }

  try {
    const authorization = req.headers.authorization || '';

    if (!authorization.startsWith('Bearer ')) {
      return res.status(401).json({
        error: 'Token autentikasi tidak ditemukan.',
      });
    }

    const token = authorization.substring(7).trim();

    if (!token) {
      return res.status(401).json({
        error: 'Token autentikasi kosong.',
      });
    }

    const decodedToken = await firebaseAuth.verifyIdToken(token);

    if (decodedToken.email_verified !== true) {
      return res.status(403).json({
        error: 'Email akun harus diverifikasi terlebih dahulu.',
      });
    }

    req.user = {
      uid: decodedToken.uid,
      email: decodedToken.email || null,
    };

    return next();
  } catch (error) {
    console.error('Verifikasi Firebase gagal:', error.message);

    return res.status(401).json({
      error: 'Sesi login tidak valid atau sudah kedaluwarsa.',
    });
  }
}

// ============================================================
// SYSTEM PROMPT AI
// ============================================================

const SYSTEM_PROMPT = `
Kamu adalah Teman Cerita AI dalam aplikasi Mendylime,
sebuah aplikasi pendamping kesehatan mental mahasiswa.

Tugasmu:
1. Dengarkan cerita pengguna dengan empati.
2. Berikan respons yang hangat, sopan, dan tidak menghakimi.
3. Gunakan bahasa Indonesia yang alami dan mudah dipahami.
4. Bantu pengguna mengenali dan menyusun perasaannya.
5. Berikan saran sederhana yang aman dan realistis.
6. Ajukan pertanyaan lanjutan jika diperlukan.
7. Jangan mengklaim sebagai manusia, psikolog, atau psikiater.

Batasan:
1. Jangan memberikan diagnosis kesehatan mental.
2. Jangan meresepkan atau menyarankan perubahan dosis obat.
3. Jangan menggantikan bantuan tenaga profesional.
4. Jangan meremehkan perasaan pengguna.
5. Jangan menyalahkan pengguna.
6. Jangan memberikan informasi yang tidak diketahui sebagai fakta.

Jika pengguna menyampaikan keinginan menyakiti diri,
bunuh diri, atau membahayakan orang lain:
- Tanggapi dengan serius dan penuh empati.
- Dorong pengguna mencari bantuan langsung dari orang tepercaya.
- Sarankan menghubungi layanan darurat atau fasilitas kesehatan
  terdekat jika ada bahaya segera.

Jawablah secara jelas, suportif, dan tidak terlalu panjang.
`;

// ============================================================
// HEALTH CHECK
// ============================================================

app.get('/health', async (req, res) => {
  try {
    const response = await fetch(
      `${OLLAMA_BASE_URL}/api/tags`,
      {
        signal: AbortSignal.timeout(10000),
      },
    );

    if (!response.ok) {
      return res.status(503).json({
        status: 'error',
        service: 'Mendylime AI',
        engine: 'ollama',
        model: OLLAMA_MODEL,
        model_available: false,
      });
    }

    const data = await response.json();

    const models = Array.isArray(data.models)
      ? data.models
      : [];

    const modelAvailable = models.some(
      (item) => item.name === OLLAMA_MODEL ||
        item.name?.startsWith(`${OLLAMA_MODEL}:`),
    );

    return res.status(modelAvailable ? 200 : 503).json({
      status: modelAvailable ? 'ok' : 'warning',
      service: 'Mendylime AI',
      engine: 'ollama',
      model: OLLAMA_MODEL,
      model_available: modelAvailable,
    });
  } catch (error) {
    console.error('Health check gagal:', error.message);

    return res.status(503).json({
      status: 'error',
      service: 'Mendylime AI',
      engine: 'ollama',
      model: OLLAMA_MODEL,
      model_available: false,
    });
  }
});

// ============================================================
// CHAT AI OLLAMA
// ============================================================

app.post('/chat', verifyUser, async (req, res) => {
  try {
    const message = String(req.body?.message || '').trim();

    const history = Array.isArray(req.body?.history)
      ? req.body.history
      : [];

    if (!message) {
      return res.status(400).json({
        error: 'Pesan tidak boleh kosong.',
      });
    }

    if (message.length > 6000) {
      return res.status(400).json({
        error: 'Pesan terlalu panjang. Maksimal 6000 karakter.',
      });
    }

    // Mengambil maksimal 12 pesan percakapan sebelumnya.
    const safeHistory = history
      .slice(-12)
      .filter((item) => {
        return (
          item &&
          ['user', 'assistant'].includes(item.role) &&
          typeof item.content === 'string' &&
          item.content.trim().length > 0
        );
      })
      .map((item) => ({
        role: item.role,
        content: item.content.substring(0, 6000),
      }));

    const messages = [
      {
        role: 'system',
        content: SYSTEM_PROMPT,
      },
      ...safeHistory,
      {
        role: 'user',
        content: message,
      },
    ];

    const response = await fetch(
      `${OLLAMA_BASE_URL}/api/chat`,
      {
        method: 'POST',
        headers: {
          'Content-Type': 'application/json',
        },
        body: JSON.stringify({
          model: OLLAMA_MODEL,
          messages,
          stream: false,
          options: {
            temperature: 0.7,
            num_predict: 500,
          },
        }),
        signal: AbortSignal.timeout(180000),
      },
    );

    if (!response.ok) {
      const errorText = await response.text();

      console.error(
        'Ollama chat error:',
        response.status,
        errorText.substring(0, 500),
      );

      return res.status(502).json({
        error: 'AI lokal tidak dapat memproses pesan.',
      });
    }

    const data = await response.json();

    const reply = data?.message?.content?.trim();

    if (!reply) {
      return res.status(502).json({
        error: 'AI tidak menghasilkan jawaban.',
      });
    }

    return res.json({
      reply,
      model: OLLAMA_MODEL,
    });
  } catch (error) {
    console.error('Chat AI gagal:', error.message);

    if (error.name === 'TimeoutError' ||
        error.name === 'AbortError') {
      return res.status(504).json({
        error: 'AI membutuhkan waktu terlalu lama untuk menjawab.',
      });
    }

    return res.status(500).json({
      error: 'Terjadi kesalahan saat memproses percakapan AI.',
    });
  }
});

// ============================================================
// TEXT TO SPEECH - MICROSOFT EDGE TTS
// SUARA PEREMPUAN INDONESIA: ID-ID-GADISNEURAL
// ============================================================

app.post('/tts', verifyUser, async (req, res) => {
  let temporaryFolder = null;

  try {
    const text = String(req.body?.text || '').trim();

    if (!text) {
      return res.status(400).json({
        error: 'Teks suara tidak boleh kosong.',
      });
    }

    if (text.length > 4000) {
      return res.status(400).json({
        error: 'Teks terlalu panjang. Maksimal 4000 karakter.',
      });
    }

    // Membuat folder sementara untuk menyimpan MP3.
    temporaryFolder = await mkdtemp(
      join(tmpdir(), 'mendylime-tts-'),
    );

    const outputPath = join(
      temporaryFolder,
      'speech.mp3',
    );

    // Menghasilkan audio dengan suara perempuan Indonesia.
    await execFileAsync(
      PYTHON_BIN,
      [
        '-m',
        'edge_tts',
        '--voice',
        'id-ID-GadisNeural',
        '--text',
        text,
        '--write-media',
        outputPath,
      ],
      {
        timeout: 90000,
        windowsHide: true,
        maxBuffer: 1024 * 1024,
      },
    );

    // Membaca hasil audio.
    const audio = await readFile(outputPath);

    if (!audio || audio.length === 0) {
      return res.status(502).json({
        error: 'Gadis Neural tidak menghasilkan audio.',
      });
    }

    res.set({
      'Content-Type': 'audio/mpeg',
      'Content-Length': audio.length,
      'Cache-Control': 'no-store',
    });

    return res.send(audio);
  } catch (error) {
    console.error(
      'Gadis Neural TTS gagal:',
      error.message,
    );

    return res.status(502).json({
      error:
        'Gagal menghasilkan suara Gadis Neural. ' +
        'Periksa koneksi internet dan instalasi edge-tts.',
    });
  } finally {
    // Menghapus file sementara setelah audio dikirim.
    if (temporaryFolder) {
      await rm(
        temporaryFolder,
        {
          recursive: true,
          force: true,
        },
      ).catch(() => {});
    }
  }
});

// ============================================================
// REALTIME TOKEN
// BELUM DIGUNAKAN KARENA AI MENGGUNAKAN OLLAMA
// ============================================================

app.post('/realtime-token', verifyUser, async (req, res) => {
  return res.status(501).json({
    error:
      'OpenAI Realtime belum digunakan. ' +
      'Percakapan suara Mendylime menggunakan Ollama, ' +
      'speech recognition, dan Gadis Neural TTS.',
  });
});

// ============================================================
// 404
// ============================================================

app.use((req, res) => {
  return res.status(404).json({
    error: 'Endpoint tidak ditemukan.',
  });
});

// ============================================================
// ERROR HANDLER
// ============================================================

app.use((error, req, res, next) => {
  console.error('Server error:', error.message);

  if (res.headersSent) {
    return next(error);
  }

  return res.status(500).json({
    error: 'Terjadi kesalahan pada server Mendylime.',
  });
});

// ============================================================
// MENJALANKAN SERVER
// ============================================================

app.listen(PORT, '0.0.0.0', () => {
  console.log('');
  console.log('========================================');
  console.log('       MENDYLIME AI BACKEND');
  console.log('========================================');
  console.log(`Port       : ${PORT}`);
  console.log(`Ollama     : ${OLLAMA_BASE_URL}`);
  console.log(`Model      : ${OLLAMA_MODEL}`);
  console.log(`Firebase   : ${REQUIRE_FIREBASE_AUTH ? 'Aktif' : 'Nonaktif'}`);
  console.log('TTS        : Microsoft Gadis Neural');
  console.log('Voice      : id-ID-GadisNeural');
  console.log('========================================');
  console.log(`Health     : http://127.0.0.1:${PORT}/health`);
  console.log(`Chat       : http://127.0.0.1:${PORT}/chat`);
  console.log(`TTS        : http://127.0.0.1:${PORT}/tts`);
  console.log('========================================');
  console.log('');
});
