#!/usr/bin/env node
/**
 * STAMP - Google Play Console Zero-Dependency Publisher (Android Publisher API v3)
 *
 * Kullanim:
 *   node android/scripts/publish_to_play_console.mjs --track internal --dry-run
 *   node android/scripts/publish_to_play_console.mjs --track internal
 *   node android/scripts/publish_to_play_console.mjs --track production
 *   node android/scripts/publish_to_play_console.mjs --metadata-only
 *
 * Gereksinim:
 *   Google Play Console -> Kurulum -> API Erisimi altindan indirdiginiz Service Account JSON
 *   dosyasini `android/play-service-account.json` olarak kaydedin (veya PLAY_SERVICE_ACCOUNT_JSON ortam degiskeni verin).
 */

import crypto from 'node:crypto';
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const ANDROID_DIR = path.resolve(__dirname, '..');
const ROOT_DIR = path.resolve(ANDROID_DIR, '..');

const PACKAGE_NAME = 'app.stamplogbook';
const DEFAULT_AAB = path.join(ROOT_DIR, 'build', 'app', 'outputs', 'bundle', 'release', 'app-release.aab');
const METADATA_ROOT = path.join(ANDROID_DIR, 'fastlane', 'metadata', 'android');

const args = process.argv.slice(2);
const dryRun = args.includes('--dry-run');
const metadataOnly = args.includes('--metadata-only');
const trackIdx = args.indexOf('--track');
const track = trackIdx !== -1 && args[trackIdx + 1] ? args[trackIdx + 1] : 'internal';

function base64Url(input) {
  const buf = Buffer.isBuffer(input) ? input : Buffer.from(input, 'utf8');
  return buf.toString('base64').replace(/\+/g, '-').replace(/\//g, '_').replace(/=+$/g, '');
}

async function getAccessToken(saJsonPath) {
  const sa = JSON.parse(fs.readFileSync(saJsonPath, 'utf8'));
  const now = Math.floor(Date.now() / 1000);
  const header = base64Url(JSON.stringify({ alg: 'RS256', typ: 'JWT' }));
  const claim = base64Url(
    JSON.stringify({
      iss: sa.client_email,
      scope: 'https://www.googleapis.com/auth/androidpublisher',
      aud: sa.token_uri || 'https://oauth2.googleapis.com/token',
      iat: now,
      exp: now + 3600,
    })
  );
  const sign = crypto.createSign('RSA-SHA256');
  sign.update(`${header}.${claim}`);
  const sig = base64Url(sign.sign(sa.private_key));
  const jwt = `${header}.${claim}.${sig}`;

  const res = await fetch(sa.token_uri || 'https://oauth2.googleapis.com/token', {
    method: 'POST',
    headers: { 'Content-Type': 'application/x-www-form-urlencoded' },
    body: new URLSearchParams({
      grant_type: 'urn:ietf:params:oauth:grant-type:jwt-bearer',
      assertion: jwt,
    }),
  });
  const data = await res.json();
  if (!res.ok) throw new Error(`OAuth token hatasi: ${JSON.stringify(data)}`);
  return data.access_token;
}

async function apiJson(token, method, url, body) {
  const res = await fetch(url, {
    method,
    headers: {
      Authorization: `Bearer ${token}`,
      ...(body ? { 'Content-Type': 'application/json' } : {}),
    },
    body: body ? JSON.stringify(body) : undefined,
  });
  const txt = await res.text();
  const data = txt ? JSON.parse(txt) : {};
  if (!res.ok) throw new Error(`Play API hatasi (${method} ${url}): ${txt}`);
  return data;
}

async function uploadBinary(token, url, filePath, mimeType) {
  const bytes = fs.readFileSync(filePath);
  const res = await fetch(url, {
    method: 'POST',
    headers: {
      Authorization: `Bearer ${token}`,
      'Content-Type': mimeType,
      'Content-Length': String(bytes.length),
    },
    body: bytes,
  });
  const txt = await res.text();
  if (!res.ok) throw new Error(`Yukleme hatasi (${url}): ${txt}`);
  return JSON.parse(txt);
}

function readTrimmed(p) {
  return fs.existsSync(p) ? fs.readFileSync(p, 'utf8').trim() : '';
}

async function main() {
  const saPath = process.env.PLAY_SERVICE_ACCOUNT_JSON || path.join(ANDROID_DIR, 'play-service-account.json');
  console.log(`Paket Adi : ${PACKAGE_NAME}`);
  console.log(`Hedef Kanal: ${track}${metadataOnly ? ' (Yalnizca magaza metinleri ve gorseller)' : ''}`);
  console.log(`AAB Dosyasi: ${DEFAULT_AAB} (${fs.existsSync(DEFAULT_AAB) ? 'MEVCUT' : 'BULUNAMADI'})`);

  for (const locale of ['tr-TR', 'en-US']) {
    const locDir = path.join(METADATA_ROOT, locale);
    const title = readTrimmed(path.join(locDir, 'title.txt'));
    const shortDesc = readTrimmed(path.join(locDir, 'short_description.txt'));
    const fullDesc = readTrimmed(path.join(locDir, 'full_description.txt'));
    if (title.length > 30) throw new Error(`${locale} title > 30 karakter (${title.length})`);
    if (shortDesc.length > 80) throw new Error(`${locale} short_description > 80 karakter (${shortDesc.length})`);
    if (fullDesc.length > 4000) throw new Error(`${locale} full_description > 4000 karakter (${fullDesc.length})`);
    console.log(`[OK] ${locale}: baslik=${title.length}/30, kisa=${shortDesc.length}/80, uzun=${fullDesc.length}/4000`);
  }

  if (!fs.existsSync(saPath)) {
    console.log(`\n[BILGI] Yetki dosyasi henuz eklenmemis: ${saPath}`);
    console.log('Play Console -> API Erisimi altindan indirdiginiz JSON anahtarini bu yola kaydettiginizde tek komutla yukleme baslar.');
    if (dryRun) return;
    process.exit(1);
  }

  const token = await getAccessToken(saPath);
  const baseApi = `https://androidpublisher.googleapis.com/androidpublisher/v3/applications/${PACKAGE_NAME}`;
  const uploadApi = `https://androidpublisher.googleapis.com/upload/androidpublisher/v3/applications/${PACKAGE_NAME}`;

  const edit = await apiJson(token, 'POST', `${baseApi}/edits`, {});
  const editId = edit.id;
  console.log(`Edit olusturuldu: ${editId}`);

  // 0. App Details (Varsayilan dil, destek e-postasi ve web sitesi)
  await apiJson(token, 'PUT', `${baseApi}/edits/${editId}/details`, {
    defaultLanguage: 'tr-TR',
    contactEmail: 'destek@stamplogbook.app',
    contactWebsite: 'https://stamplogbook.app',
  });
  console.log('[YUKLENDI] Uygulama iletisim bilgileri (destek@stamplogbook.app, https://stamplogbook.app).');

  // 1. TR & EN Magaza Metinleri ve Gorselleri
  for (const locale of ['tr-TR', 'en-US']) {
    const locDir = path.join(METADATA_ROOT, locale);
    await apiJson(token, 'PUT', `${baseApi}/edits/${editId}/listings/${locale}`, {
      language: locale,
      title: readTrimmed(path.join(locDir, 'title.txt')),
      shortDescription: readTrimmed(path.join(locDir, 'short_description.txt')),
      fullDescription: readTrimmed(path.join(locDir, 'full_description.txt')),
    });

    const imgDir = path.join(locDir, 'images');
    await uploadBinary(token, `${uploadApi}/edits/${editId}/listings/${locale}/icon?uploadType=media`, path.join(imgDir, 'icon.png'), 'image/png');
    await uploadBinary(token, `${uploadApi}/edits/${editId}/listings/${locale}/featureGraphic?uploadType=media`, path.join(imgDir, 'featureGraphic.png'), 'image/png');

    await apiJson(token, 'DELETE', `${baseApi}/edits/${editId}/listings/${locale}/phoneScreenshots`);
    const shotsDir = path.join(imgDir, 'phoneScreenshots');
    const shots = fs.readdirSync(shotsDir).filter((f) => f.endsWith('.png')).sort((a, b) => parseInt(a, 10) - parseInt(b, 10));
    for (const shot of shots) {
      await uploadBinary(token, `${uploadApi}/edits/${editId}/listings/${locale}/phoneScreenshots?uploadType=media`, path.join(shotsDir, shot), 'image/png');
    }
    console.log(`[YUKLENDI] ${locale} metinler, ikon, ozellik grafigi ve ${shots.length} ekran goruntusu.`);
  }

  // 2. AAB Paketi ve Surum Notlari
  if (!metadataOnly) {
    if (!fs.existsSync(DEFAULT_AAB)) throw new Error(`AAB dosyasi bulunamadi: ${DEFAULT_AAB}`);
    const bundleRes = await uploadBinary(token, `${uploadApi}/edits/${editId}/bundles?uploadType=media`, DEFAULT_AAB, 'application/octet-stream');
    const vCode = bundleRes.versionCode;
    console.log(`[YUKLENDI] AAB versionCode=${vCode}`);

    const releaseNotes = ['tr-TR', 'en-US'].map((loc) => ({
      language: loc,
      text: readTrimmed(path.join(METADATA_ROOT, loc, 'changelogs', `${vCode}.txt`)) || readTrimmed(path.join(METADATA_ROOT, loc, 'changelogs', '4.txt')),
    }));

    await apiJson(token, 'PUT', `${baseApi}/edits/${editId}/tracks/${track}`, {
      track,
      releases: [
        {
          status: 'completed',
          versionCodes: [String(vCode)],
          releaseNotes,
        },
      ],
    });
    console.log(`[ATANDI] Kanal=${track}, versionCode=${vCode}`);
  }

  if (dryRun) {
    await apiJson(token, 'DELETE', `${baseApi}/edits/${editId}`);
    console.log('[DRY-RUN] Tum kontroller basarili; edit iptal edildi (degisiklik kaydedilmedi).');
  } else {
    await apiJson(token, 'POST', `${baseApi}/edits/${editId}:commit`);
    console.log('[TAMAMLANDI] Play Console guncellemesi basariyla yayina kaydedildi!');
  }
}

main().catch((err) => {
  console.error(err);
  process.exit(1);
});
