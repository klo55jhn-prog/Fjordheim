// FarToTheWest · app de escritorio
// La app es una "carcasa" ligera: el pueblo (index.html) se descarga siempre de GitHub,
// así que cada cambio que se sube al repositorio llega solo, sin reinstalar nada.
const { app, BrowserWindow, protocol, net, shell, session, Menu } = require('electron');
const path = require('path');
const fs = require('fs');

const REMOTE = process.env.FTW_REMOTE || 'https://raw.githubusercontent.com/klo55jhn-prog/Fjordheim/main/index.html';
const CHECK_EVERY = +process.env.FTW_CHECK_MS || 15 * 60 * 1000;

protocol.registerSchemesAsPrivileged([
  { scheme: 'app', privileges: { standard: true, secure: true, supportFetchAPI: true, corsEnabled: true, stream: true } }
]);

const cacheFile = () => path.join(app.getPath('userData'), 'web', 'index.html');
const bundled = path.join(__dirname, 'app', 'index.html');

function current() {
  try { return fs.readFileSync(cacheFile(), 'utf8'); } catch { }
  try { return fs.readFileSync(bundled, 'utf8'); } catch { }
  return '<!DOCTYPE html><meta charset="utf-8"><body style="background:#111;color:#eee;font:18px sans-serif;padding:40px">No se pudo cargar FarToTheWest. Conéctate a internet y vuelve a abrir la app.</body>';
}

const looksValid = t => typeof t === 'string' && t.length > 20000 && /<!DOCTYPE html>/i.test(t.slice(0, 200)) && t.includes('</html>');

async function fetchLatest(timeout = 8000) {
  const ctl = new AbortController();
  const timer = setTimeout(() => ctl.abort(), timeout);
  try {
    const r = await net.fetch(REMOTE + (REMOTE.includes('?') ? '&' : '?') + 't=' + Date.now(), { signal: ctl.signal, cache: 'no-store' });
    if (!r.ok) return null;
    const t = await r.text();
    return looksValid(t) ? t : null;
  } catch { return null; } finally { clearTimeout(timer); }
}

// Descarga la última versión; devuelve true si ha cambiado.
async function update() {
  const t = await fetchLatest();
  if (!t || t === current()) return false;
  fs.mkdirSync(path.dirname(cacheFile()), { recursive: true });
  fs.writeFileSync(cacheFile() + '.tmp', t);
  fs.renameSync(cacheFile() + '.tmp', cacheFile());
  return true;
}

const BANNER = `(()=>{if(document.getElementById('ftwUpd'))return;const d=document.createElement('div');d.id='ftwUpd';
d.style.cssText='position:fixed;left:50%;top:14px;transform:translateX(-50%);z-index:9999;display:flex;gap:12px;align-items:center;padding:10px 14px;border-radius:12px;background:rgba(20,22,26,.92);color:#f3ead8;font:15px system-ui,sans-serif;box-shadow:0 6px 24px rgba(0,0,0,.4);border:1px solid rgba(255,255,255,.12)';
d.innerHTML='<span>Hay una versión nueva de tu pueblo.</span>';const b=document.createElement('button');b.textContent='Actualizar ahora';
b.style.cssText='border:0;border-radius:9px;padding:8px 12px;background:#e8873a;color:#1a1009;font-weight:700;cursor:pointer';b.onclick=()=>location.reload();
const x=document.createElement('button');x.textContent='Luego';x.style.cssText='border:1px solid rgba(255,255,255,.2);border-radius:9px;padding:8px 12px;background:transparent;color:inherit;cursor:pointer';x.onclick=()=>d.remove();
d.append(b,x);document.body.appendChild(d)})()`;

let win = null;

function createWindow() {
  win = new BrowserWindow({
    width: 1400, height: 880, minWidth: 900, minHeight: 600,
    backgroundColor: '#0d1014', title: 'FarToTheWest', show: false,
    icon: path.join(__dirname, 'build', 'icon.png'),
    webPreferences: { contextIsolation: true, sandbox: true, nodeIntegration: false, spellcheck: false }
  });
  win.webContents.setUserAgent(win.webContents.getUserAgent() + ' FarToTheWest-Desktop/' + app.getVersion());
  win.webContents.setWindowOpenHandler(({ url }) => {
    if (/^https:\/\//i.test(url)) shell.openExternal(url);
    return { action: 'deny' };
  });
  win.webContents.on('will-navigate', (e, url) => {
    if (!url.startsWith('app://')) { e.preventDefault(); if (/^https:\/\//i.test(url)) shell.openExternal(url); }
  });
  win.webContents.on('before-input-event', (e, i) => {
    if (i.type !== 'keyDown') return;
    if (i.key === 'F11') { win.setFullScreen(!win.isFullScreen()); e.preventDefault(); }
    else if (i.key === 'F5') { win.webContents.reload(); e.preventDefault(); }
    else if (i.key === 'I' && i.control && i.shift) { win.webContents.toggleDevTools(); e.preventDefault(); }
  });
  win.on('page-title-updated', e => e.preventDefault());
  win.once('ready-to-show', () => win.show());
  win.loadURL('app://fartothewest/index.html');
}

async function checkAndNotify() {
  if (await update() && win && !win.isDestroyed()) win.webContents.executeJavaScript(BANNER).catch(() => { });
}

if (!app.requestSingleInstanceLock()) app.quit();
else {
  app.on('second-instance', () => { if (win) { if (win.isMinimized()) win.restore(); win.focus(); } });
  app.whenReady().then(async () => {
    Menu.setApplicationMenu(null);
    protocol.handle('app', req => {
      const p = new URL(req.url).pathname;
      if (p === '/' || p === '/index.html') return new Response(current(), { headers: { 'content-type': 'text/html; charset=utf-8', 'cache-control': 'no-store' } });
      return new Response('', { status: 404 });
    });
    session.defaultSession.setPermissionRequestHandler((wc, perm, cb) => cb(['media', 'notifications', 'fullscreen', 'clipboard-sanitized-write'].includes(perm)));
    await update();            // al abrir: trae la última versión (si hay internet)
    createWindow();
    setInterval(checkAndNotify, CHECK_EVERY);
    let last = Date.now();
    app.on('browser-window-focus', () => { if (Date.now() - last > 5 * 60 * 1000) { last = Date.now(); checkAndNotify(); } });
    // La propia carcasa también se actualiza sola (instalador de Windows y AppImage de Linux).
    try { if (app.isPackaged) require('electron-updater').autoUpdater.checkForUpdatesAndNotify().catch(() => { }); } catch { }
  });
  app.on('window-all-closed', () => app.quit());
}
