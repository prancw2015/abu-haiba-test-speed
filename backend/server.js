const http = require('node:http');
const crypto = require('node:crypto');
const fs = require('node:fs');
const path = require('node:path');

const PORT = Number(process.env.PORT || 8080);
const HOST = process.env.K_SERVICE ? '0.0.0.0' : '127.0.0.1';
const DATA_FILE = path.join(__dirname, 'isp_stats_store.json');
const MAX_DOWNLOAD_BYTES = 50 * 1024 * 1024;
const CHUNK_SIZE = 256 * 1024;
const COLLECTION_NAME = 'isp_measurements';

// Pre-generate uncompressible random buffer once so CPU never bottlenecks download throughput.
const RANDOM_CHUNK = crypto.randomBytes(CHUNK_SIZE);

let firestoreDb = null;
if (process.env.FIRESTORE_DATABASE_ID) {
  try {
    const { Firestore } = require('@google-cloud/firestore');
    firestoreDb = new Firestore({
      databaseId: process.env.FIRESTORE_DATABASE_ID,
    });
    console.log(`Connected to Firestore database: ${process.env.FIRESTORE_DATABASE_ID}`);
  } catch (err) {
    console.warn('Firestore init unavailable, falling back to local file store:', err.message);
  }
}

function loadStore() {
  try {
    if (fs.existsSync(DATA_FILE)) {
      const parsed = JSON.parse(fs.readFileSync(DATA_FILE, 'utf8'));
      if (Array.isArray(parsed)) return parsed;
    }
  } catch (_) {}
  return [];
}

function saveStore(entries) {
  try {
    fs.writeFileSync(DATA_FILE, JSON.stringify(entries.slice(-5000), null, 2));
  } catch (_) {}
}

let statsEntries = loadStore();

async function persistEntry(entry) {
  if (firestoreDb) {
    await firestoreDb.collection(COLLECTION_NAME).add(entry);
    return;
  }
  statsEntries.push(entry);
  saveStore(statsEntries);
}

async function fetchRecentEntries() {
  if (firestoreDb) {
    const snap = await firestoreDb
      .collection(COLLECTION_NAME)
      .orderBy('createdAtMs', 'desc')
      .limit(1000)
      .get();
    return snap.docs.map((d) => d.data());
  }
  return statsEntries;
}

function sendJson(res, statusCode, payload) {
  res.writeHead(statusCode, {
    'Content-Type': 'application/json; charset=utf-8',
    'Cache-Control': 'no-store, no-cache',
    'Access-Control-Allow-Origin': '*',
    'Access-Control-Allow-Methods': 'GET, POST, OPTIONS',
    'Access-Control-Allow-Headers': 'Content-Type',
  });
  res.end(JSON.stringify(payload));
}

function aggregateByIsp(entries) {
  const grouped = new Map();
  for (const item of entries) {
    const key = String(item.ispName || 'Unknown').trim() || 'Unknown';
    if (!grouped.has(key)) grouped.set(key, []);
    grouped.get(key).push(item);
  }
  const result = [];
  for (const [ispName, list] of grouped.entries()) {
    const n = list.length;
    const avg = (fn) => list.reduce((s, e) => s + Number(fn(e) || 0), 0) / n;
    result.push({
      ispName,
      testCount: n,
      avgDownloadMbps: Number(avg((e) => e.downloadMbps).toFixed(2)),
      avgUploadMbps: Number(avg((e) => e.uploadMbps).toFixed(2)),
      avgPingMs: Number(avg((e) => e.idlePingMs).toFixed(1)),
      avgBufferbloatDeltaMs: Number(avg((e) => e.bufferbloatDeltaMs).toFixed(1)),
      isCommunityData: true,
    });
  }
  result.sort((a, b) => b.avgDownloadMbps - a.avgDownloadMbps);
  return result;
}

function aggregateByTimeBucket(entries) {
  const buckets = ['morning', 'afternoon', 'peakEvening', 'lateNight'];
  return buckets.map((bucket) => {
    const list = entries.filter((e) => e.timeBucket === bucket);
    const n = list.length;
    if (n === 0) {
      return { bucket, testCount: 0, avgDownloadMbps: 0, avgUploadMbps: 0, avgPingMs: 0 };
    }
    const avg = (fn) => list.reduce((s, e) => s + Number(fn(e) || 0), 0) / n;
    return {
      bucket,
      testCount: n,
      avgDownloadMbps: Number(avg((e) => e.downloadMbps).toFixed(2)),
      avgUploadMbps: Number(avg((e) => e.uploadMbps).toFixed(2)),
      avgPingMs: Number(avg((e) => e.idlePingMs).toFixed(1)),
    };
  });
}

const server = http.createServer(async (req, res) => {
  const url = new URL(req.url || '/', `http://${req.headers.host || 'localhost'}`);

  if (req.method === 'OPTIONS') {
    res.writeHead(204, {
      'Access-Control-Allow-Origin': '*',
      'Access-Control-Allow-Methods': 'GET, POST, OPTIONS',
      'Access-Control-Allow-Headers': 'Content-Type',
    });
    res.end();
    return;
  }

  if ((url.pathname === '/' || url.pathname === '/health') && req.method === 'GET') {
    try {
      const entries = await fetchRecentEntries();
      sendJson(res, 200, {
        service: 'Abu Haiba Test Speed Backend',
        status: 'ok',
        storage: firestoreDb ? 'firestore' : 'local_json',
        totalMeasurements: entries.length,
        endpoints: ['/api/ping', '/api/download?bytes=1048576', '/api/upload', '/api/isp-stats'],
      });
    } catch (err) {
      sendJson(res, 200, {
        service: 'Abu Haiba Test Speed Backend',
        status: 'ok',
        storage: 'fallback',
        error: err.message,
      });
    }
    return;
  }

  if (url.pathname === '/api/ping') {
    sendJson(res, 200, { ok: true, serverTime: Date.now() });
    return;
  }

  if (url.pathname === '/api/download' && req.method === 'GET') {
    const requested = Number(url.searchParams.get('bytes') || 1048576);
    const totalBytes = Math.max(0, Math.min(MAX_DOWNLOAD_BYTES, Math.floor(requested)));

    res.writeHead(200, {
      'Content-Type': 'application/octet-stream',
      'Content-Length': String(totalBytes),
      'Cache-Control': 'no-store, no-cache',
      'Content-Encoding': 'identity',
      'Access-Control-Allow-Origin': '*',
    });

    if (totalBytes === 0) {
      res.end();
      return;
    }

    let remaining = totalBytes;
    const writeMore = () => {
      let ok = true;
      while (remaining > 0 && ok) {
        const size = Math.min(remaining, CHUNK_SIZE);
        const slice = size === CHUNK_SIZE ? RANDOM_CHUNK : RANDOM_CHUNK.subarray(0, size);
        remaining -= size;
        if (remaining === 0) {
          res.end(slice);
          return;
        }
        ok = res.write(slice);
      }
      if (remaining > 0) {
        res.once('drain', writeMore);
      }
    };
    writeMore();
    return;
  }

  if (url.pathname === '/api/upload' && req.method === 'POST') {
    const started = Date.now();
    let bytesReceived = 0;
    req.on('data', (chunk) => {
      bytesReceived += chunk.length;
    });
    req.on('end', () => {
      sendJson(res, 200, {
        ok: true,
        bytesReceived,
        elapsedMs: Date.now() - started,
      });
    });
    req.on('error', () => {
      if (!res.headersSent) sendJson(res, 400, { ok: false });
    });
    return;
  }

  if (url.pathname === '/api/isp-stats') {
    if (req.method === 'GET') {
      try {
        const entries = await fetchRecentEntries();
        sendJson(res, 200, {
          totalMeasurements: entries.length,
          isps: aggregateByIsp(entries),
          timeBuckets: aggregateByTimeBucket(entries),
        });
      } catch (err) {
        sendJson(res, 500, { error: err.message });
      }
      return;
    }

    if (req.method === 'POST') {
      let body = '';
      req.on('data', (chunk) => {
        body += chunk.toString('utf8');
        if (body.length > 32 * 1024) req.destroy();
      });
      req.on('end', async () => {
        try {
          const parsed = JSON.parse(body);
          const entry = {
            ispName: String(parsed.ispName || 'Unknown').slice(0, 80),
            city: String(parsed.city || 'Unknown').slice(0, 60),
            country: String(parsed.country || 'Unknown').slice(0, 12),
            connectionType: String(parsed.connectionType || 'unknown').slice(0, 20),
            timeBucket: String(parsed.timeBucket || 'morning').slice(0, 20),
            downloadMbps: Math.max(0, Math.min(10000, Number(parsed.downloadMbps || 0))),
            uploadMbps: Math.max(0, Math.min(10000, Number(parsed.uploadMbps || 0))),
            idlePingMs: Math.max(0, Math.min(5000, Number(parsed.idlePingMs || 0))),
            jitterMs: Math.max(0, Math.min(5000, Number(parsed.jitterMs || 0))),
            bufferbloatDeltaMs: Math.max(0, Math.min(10000, Number(parsed.bufferbloatDeltaMs || 0))),
            timestamp: String(parsed.timestamp || new Date().toISOString()),
            createdAtMs: Date.now(),
          };
          await persistEntry(entry);
          sendJson(res, 201, { ok: true });
        } catch (_) {
          sendJson(res, 400, { error: 'Invalid JSON payload' });
        }
      });
      return;
    }
  }

  sendJson(res, 404, { error: 'Not found' });
});

server.listen(PORT, HOST, () => {
  console.log(`Abu Haiba Test Speed backend listening on http://localhost:${PORT}`);
});
