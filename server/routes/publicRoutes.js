import express from 'express';

const router = express.Router();

const DEFAULT_APK_URL = 'https://github.com/MRNEEVE/Threadly/releases/latest/download/threadly.apk';
const GITHUB_LATEST_RELEASE_API = 'https://api.github.com/repos/MRNEEVE/Threadly/releases/latest';
const CACHE_TTL_MS = 5 * 60 * 1000;

let cachedReleaseStatus = null;
let cachedAt = 0;

// @desc    Check latest GitHub Release APK availability (cached, non-blocking)
// @route   GET /api/public/apk-status
// @access  Public
router.get('/apk-status', async (_req, res) => {
  const configuredUrl = (process.env.VITE_ANDROID_APK_URL || '').trim() || DEFAULT_APK_URL;
  const now = Date.now();

  if (cachedReleaseStatus && now - cachedAt < CACHE_TTL_MS) {
    return res.json({
      ...cachedReleaseStatus,
      downloadUrl: configuredUrl,
    });
  }

  try {
    const controller = new AbortController();
    const timeoutId = setTimeout(() => controller.abort(), 3500);

    const response = await fetch(GITHUB_LATEST_RELEASE_API, {
      headers: {
        Accept: 'application/vnd.github+json',
        'User-Agent': 'Threadly-Web-Server',
      },
      signal: controller.signal,
    });
    clearTimeout(timeoutId);

    if (!response.ok) {
      cachedReleaseStatus = {
        available: false,
        version: null,
        fileName: 'threadly.apk',
        sizeBytes: null,
        publishedAt: null,
      };
      cachedAt = now;
      return res.json({
        ...cachedReleaseStatus,
        downloadUrl: configuredUrl,
      });
    }

    const release = await response.json();
    const assets = Array.isArray(release.assets) ? release.assets : [];
    const apkAsset =
      assets.find((a) => String(a.name || '').toLowerCase() === 'threadly.apk') ||
      assets.find((a) => String(a.name || '').toLowerCase().endsWith('.apk'));

    cachedReleaseStatus = {
      available: Boolean(apkAsset),
      version: release.tag_name || release.name || null,
      fileName: apkAsset?.name || 'threadly.apk',
      sizeBytes: typeof apkAsset?.size === 'number' ? apkAsset.size : null,
      publishedAt: release.published_at || null,
      releaseUrl: release.html_url || 'https://github.com/MRNEEVE/Threadly/releases',
    };
    cachedAt = now;

    return res.json({
      ...cachedReleaseStatus,
      downloadUrl: apkAsset?.browser_download_url || configuredUrl,
    });
  } catch {
    return res.json({
      available: false,
      version: null,
      fileName: 'threadly.apk',
      sizeBytes: null,
      publishedAt: null,
      downloadUrl: configuredUrl,
    });
  }
});

export default router;
