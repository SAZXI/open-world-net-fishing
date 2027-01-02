import { createServer } from 'node:http';
import { readFile } from 'node:fs/promises';
import { fileURLToPath } from 'node:url';
import { dirname, join } from 'node:path';

const root = dirname(fileURLToPath(import.meta.url));
createServer(async (req, res) => {
  const path = new URL(req.url, 'http://localhost').pathname;
  const file = path === '/' ? 'index.html' :
    /^\/renders\/[a-z-]+\.wav$/.test(path) ? path.slice(1) : null;
  if (!file) { res.writeHead(404).end(); return; }
  try {
    const data = await readFile(join(root, file));
    res.writeHead(200, { 'Content-Type': file.endsWith('.wav') ? 'audio/wav' : 'text/html; charset=utf-8' });
    res.end(data);
  } catch { res.writeHead(404).end(); }
}).listen(8765, '127.0.0.1', () => console.log('SFX study lab at http://127.0.0.1:8765'));
