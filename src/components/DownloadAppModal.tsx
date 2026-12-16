import { useEffect, useState } from 'react';
import {
  CheckCircle2,
  Clock,
  Download,
  ExternalLink,
  ShieldCheck,
  Smartphone,
  Share,
  X,
  FolderOpen,
  Sparkles,
} from 'lucide-react';
import clsx from 'clsx';

export const DEFAULT_APK_URL =
  'https://github.com/MRNEEVE/Threadly/releases/latest/download/threadly.apk';
export const DEFAULT_PWA_URL = 'https://dancing-meringue-63be0f.netlify.app';

interface ApkReleaseStatus {
  available: boolean;
  version: string | null;
  fileName: string | null;
  sizeBytes: number | null;
  publishedAt: string | null;
  downloadUrl: string;
  releaseUrl?: string;
}

function formatBytes(bytes: number | null): string {
  if (!bytes || bytes <= 0) return 'Direct APK Installer';
  const mb = bytes / (1024 * 1024);
  return `${mb.toFixed(1)} MB`;
}

export function DownloadAppContent({ onClose }: { onClose?: () => void }) {
  const configuredEnvUrl = (import.meta.env.VITE_ANDROID_APK_URL as string | undefined)?.trim();
  const fallbackUrl = configuredEnvUrl || DEFAULT_APK_URL;
  const pwaUrl = (import.meta.env.VITE_PWA_URL as string | undefined)?.trim() || DEFAULT_PWA_URL;

  const [status, setStatus] = useState<ApkReleaseStatus>({
    available: false,
    version: null,
    fileName: 'threadly.apk',
    sizeBytes: null,
    publishedAt: null,
    downloadUrl: fallbackUrl,
  });
  const [checking, setChecking] = useState(true);

  useEffect(() => {
    let active = true;
    const checkRelease = async () => {
      try {
        const res = await fetch('/api/public/apk-status');
        if (res.ok && active) {
          const data = await res.json();
          setStatus({
            available: Boolean(data.available),
            version: data.version || null,
            fileName: data.fileName || 'threadly.apk',
            sizeBytes: typeof data.sizeBytes === 'number' ? data.sizeBytes : null,
            publishedAt: data.publishedAt || null,
            downloadUrl: configuredEnvUrl || data.downloadUrl || fallbackUrl,
            releaseUrl: data.releaseUrl,
          });
        }
      } catch {
        // Keep fallback state silently
      } finally {
        if (active) setChecking(false);
      }
    };
    checkRelease();
    return () => {
      active = false;
    };
  }, [configuredEnvUrl, fallbackUrl]);

  const effectiveDownloadUrl = configuredEnvUrl || status.downloadUrl || DEFAULT_APK_URL;
  const isLive = status.available || Boolean(configuredEnvUrl && configuredEnvUrl !== DEFAULT_APK_URL);

  const steps = [
    {
      step: '1',
      title: 'Tap Download App',
      description: 'Download the latest signed Threadly Android package (threadly.apk) directly from GitHub Releases.',
      icon: Download,
    },
    {
      step: '2',
      title: "Allow 'Install from unknown sources'",
      description: 'If prompted by Chrome or your file manager, tap Settings and allow installing apps from this source.',
      icon: FolderOpen,
    },
    {
      step: '3',
      title: 'Tap Install',
      description: 'Complete installation and sign in with your Threadly store credentials to sync POS & inventory.',
      icon: CheckCircle2,
    },
  ];

  return (
    <div className="space-y-6">
      {/* Header Banner */}
      <div className="relative overflow-hidden rounded-2xl bg-gradient-to-br from-[#162B1F] via-[#1A3A2A] to-[#1E3F2E] text-white p-6 border border-brand-800/60 shadow-lg">
        <div className="absolute -top-16 -right-16 w-48 h-48 rounded-full bg-emerald-400/15 blur-2xl pointer-events-none" />

        <div className="relative z-10 flex flex-col sm:flex-row sm:items-center justify-between gap-4">
          <div className="flex items-start gap-4">
            <div className="w-12 h-12 rounded-2xl bg-white/10 border border-white/15 flex items-center justify-center shrink-0">
              <Smartphone className="w-6 h-6 text-emerald-300" />
            </div>
            <div className="space-y-1.5">
              <div className="flex flex-wrap items-center gap-2">
                <h2 className="text-xl font-bold tracking-tight text-white">Threadly Android App</h2>
                {checking ? (
                  <span className="inline-flex items-center gap-1.5 px-2.5 py-0.5 rounded-full text-[11px] font-semibold bg-white/10 text-brand-100 border border-white/15">
                    <Clock className="w-3 h-3 animate-pulse" />
                    Checking release...
                  </span>
                ) : isLive ? (
                  <span className="inline-flex items-center gap-1.5 px-2.5 py-0.5 rounded-full text-[11px] font-bold bg-emerald-400/20 text-emerald-200 border border-emerald-400/30">
                    <Sparkles className="w-3 h-3" />
                    {status.version || 'v1.0.0'} • Android APK
                  </span>
                ) : (
                  <span className="inline-flex items-center gap-1.5 px-2.5 py-0.5 rounded-full text-[11px] font-bold bg-amber-400/20 text-amber-200 border border-amber-400/30">
                    <Clock className="w-3 h-3" />
                    Coming Soon • Latest Release
                  </span>
                )}
              </div>
              <p className="text-xs sm:text-sm text-brand-100/90 leading-relaxed max-w-xl">
                Run POS checkout, manage garment stock, and check daily sales on the go. Backed directly by official GitHub Releases.
              </p>
            </div>
          </div>

          {onClose && (
            <button
              type="button"
              onClick={onClose}
              aria-label="Close download modal"
              className="hidden sm:flex p-1.5 rounded-lg bg-white/10 hover:bg-white/20 text-white/80 hover:text-white transition-colors self-start cursor-pointer"
            >
              <X className="w-4 h-4" />
            </button>
          )}
        </div>

        {/* Download Action Row */}
        <div className="relative z-10 mt-5 pt-5 border-t border-white/15 flex flex-col sm:flex-row sm:items-center justify-between gap-4">
          <div className="space-y-0.5 text-xs text-brand-100">
            <p className="font-semibold text-white">
              {status.fileName || 'threadly.apk'} • {formatBytes(status.sizeBytes)}
            </p>
            <p className="text-brand-200/80">
              {isLive
                ? 'Ready for direct Android installation (Android 8.0+).'
                : 'APK release pending upload to MRNEEVE/Threadly GitHub Releases.'}
            </p>
          </div>

          <div className="flex flex-wrap items-center gap-2.5">
            <a
              href={effectiveDownloadUrl}
              target="_blank"
              rel="noopener noreferrer"
              download="threadly.apk"
              className={clsx(
                'inline-flex items-center justify-center gap-2 px-5 py-2.5 rounded-xl font-bold text-sm transition-all shadow-sm',
                isLive
                  ? 'bg-white text-[#1A3A2A] hover:bg-emerald-50'
                  : 'bg-white/95 text-[#1A3A2A] hover:bg-white'
              )}
            >
              <Download className="w-4 h-4" />
              {isLive ? 'Download APK' : 'Download Latest Release'}
              <ExternalLink className="w-3.5 h-3.5 opacity-60" />
            </a>
          </div>
        </div>
      </div>

      {/* Placeholder notice when release is not published yet */}
      {!checking && !isLive && (
        <div className="rounded-xl border border-amber-200 dark:border-amber-800/60 bg-amber-50/90 dark:bg-amber-950/30 p-3.5 flex items-start gap-3 text-xs text-amber-900 dark:text-amber-200">
          <Clock className="w-4 h-4 text-amber-600 dark:text-amber-400 shrink-0 mt-0.5" />
          <div className="space-y-0.5">
            <p className="font-semibold">APK build not published yet</p>
            <p className="opacity-90 leading-relaxed">
              Once <code className="font-mono bg-amber-100/80 dark:bg-amber-900/50 px-1 py-0.5 rounded">threadly.apk</code> is uploaded to GitHub Releases (<span className="font-mono">MRNEEVE/Threadly</span>), this button automatically serves the latest release. In the meantime, you can use Threadly as a full-screen web app below.
            </p>
          </div>
        </div>
      )}

      {/* 3-Step Visual Install Guide */}
      <div className="space-y-3">
        <div className="flex items-center justify-between">
          <h3 className="text-sm font-bold text-gray-900 dark:text-white flex items-center gap-2">
            <ShieldCheck className="w-4 h-4 text-brand-800 dark:text-emerald-400" />
            3-Step Android Install Guide
          </h3>
          <span className="text-[11px] font-medium text-gray-500 dark:text-slate-400">
            Takes less than 1 minute
          </span>
        </div>

        <div className="grid grid-cols-1 md:grid-cols-3 gap-3">
          {steps.map((item) => {
            const StepIcon = item.icon;
            return (
              <div
                key={item.step}
                className="rounded-2xl border border-gray-200 dark:border-slate-800 bg-[#F6F8F7] dark:bg-slate-800/60 p-4 space-y-2.5"
              >
                <div className="flex items-center justify-between">
                  <span className="w-7 h-7 rounded-full bg-[#1A3A2A] text-white text-xs font-bold flex items-center justify-center">
                    {item.step}
                  </span>
                  <StepIcon className="w-4 h-4 text-brand-800 dark:text-emerald-400" />
                </div>
                <p className="text-sm font-bold text-gray-900 dark:text-white leading-snug">
                  {item.title}
                </p>
                <p className="text-xs text-gray-600 dark:text-slate-300 leading-relaxed">
                  {item.description}
                </p>
              </div>
            );
          })}
        </div>
      </div>

      {/* iPhone / iPad & Desktop PWA Note */}
      <div className="rounded-2xl border border-brand-100 dark:border-slate-800 bg-brand-50/60 dark:bg-slate-800/80 p-4 flex flex-col sm:flex-row sm:items-center justify-between gap-3.5">
        <div className="flex items-start gap-3.5">
          <div className="w-9 h-9 rounded-xl bg-white dark:bg-slate-900 border border-brand-200/70 dark:border-slate-700 flex items-center justify-center text-brand-800 dark:text-emerald-400 shrink-0">
            <Share className="w-4 h-4" />
          </div>
          <div className="space-y-1 text-xs">
            <p className="font-bold text-gray-900 dark:text-white">
              Using an iPhone, iPad, or Desktop? Install Threadly as a Web App (PWA)
            </p>
            <p className="text-gray-600 dark:text-slate-300 leading-relaxed">
              Open{' '}
              <a
                href={pwaUrl}
                target="_blank"
                rel="noopener noreferrer"
                className="font-semibold text-brand-800 dark:text-emerald-300 underline hover:opacity-80"
              >
                {pwaUrl.replace(/^https?:\/\//, '')}
              </a>{' '}
              in Safari on iPhone/iPad, tap the <span className="font-semibold">Share</span> icon at the bottom of your screen, and select <span className="font-semibold">&ldquo;Add to Home Screen&rdquo;</span> for an instant full-screen app icon. On Chrome/Edge desktop, click the install icon in the address bar.
            </p>
          </div>
        </div>
        <a
          href={pwaUrl}
          target="_blank"
          rel="noopener noreferrer"
          className="inline-flex items-center justify-center gap-1.5 px-4 py-2 rounded-xl bg-[#1A3A2A] hover:bg-[#1E3F2E] text-white font-semibold text-xs shrink-0 shadow-xs transition-colors"
        >
          Launch Web App
          <ExternalLink className="w-3.5 h-3.5 opacity-80" />
        </a>
      </div>
    </div>
  );
}

export function DownloadAppModal({
  isOpen,
  onClose,
}: {
  isOpen: boolean;
  onClose: () => void;
}) {
  useEffect(() => {
    if (!isOpen) return;
    const handleEsc = (e: KeyboardEvent) => {
      if (e.key === 'Escape') onClose();
    };
    window.addEventListener('keydown', handleEsc);
    return () => window.removeEventListener('keydown', handleEsc);
  }, [isOpen, onClose]);

  if (!isOpen) return null;

  return (
    <div
      className="fixed inset-0 z-50 bg-black/55 backdrop-blur-xs flex items-center justify-center p-4 overflow-y-auto"
      onClick={onClose}
      role="dialog"
      aria-modal="true"
      aria-label="Download Threadly App"
    >
      <div
        className="w-full max-w-3xl bg-white dark:bg-slate-900 rounded-3xl border border-gray-200 dark:border-slate-800 shadow-2xl p-5 sm:p-7 my-auto animate-in fade-in zoom-in-95 duration-200"
        onClick={(e) => e.stopPropagation()}
      >
        <div className="flex items-center justify-between sm:hidden mb-4">
          <span className="text-sm font-bold text-gray-900 dark:text-white">Download App</span>
          <button
            type="button"
            onClick={onClose}
            className="p-1.5 rounded-lg text-gray-500 hover:bg-gray-100 dark:hover:bg-slate-800"
          >
            <X className="w-4 h-4" />
          </button>
        </div>
        <DownloadAppContent onClose={onClose} />
      </div>
    </div>
  );
}
