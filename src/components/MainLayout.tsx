import { Link, Outlet, useLocation } from 'react-router-dom';
import { useState, useEffect } from 'react';
import { AlertTriangle, X } from 'lucide-react';
import Sidebar from './Sidebar';
import TopBar from './TopBar';

export interface POSLayoutContextType {
  isPOSZenMode: boolean;
  setIsPOSZenMode: React.Dispatch<React.SetStateAction<boolean>>;
  toggleZenMode: () => void;
}

export default function MainLayout() {
  const location = useLocation();
  const isPOS = location.pathname === '/pos';
  const [isPOSZenMode, setIsPOSZenMode] = useState<boolean>(() => {
    return localStorage.getItem('threadly_pos_zen') === 'true';
  });
  const [anomalyWarning, setAnomalyWarning] = useState<string | null>(null);

  useEffect(() => {
    localStorage.setItem('threadly_pos_zen', String(isPOSZenMode));
  }, [isPOSZenMode]);

  useEffect(() => {
    let timeoutId: number | undefined;
    const handleWarning = (event: Event) => {
      const detail = (event as CustomEvent<{ warning?: string }>).detail;
      if (!detail?.warning) return;
      setAnomalyWarning(detail.warning);
      if (timeoutId) window.clearTimeout(timeoutId);
      timeoutId = window.setTimeout(() => {
        setAnomalyWarning(null);
      }, 12000);
    };

    window.addEventListener('app:warning', handleWarning);
    return () => {
      window.removeEventListener('app:warning', handleWarning);
      if (timeoutId) window.clearTimeout(timeoutId);
    };
  }, []);

  const toggleZenMode = () => {
    setIsPOSZenMode((prev) => !prev);
  };

  const hideNavigation = isPOS && isPOSZenMode;

  return (
    <div className="flex h-screen w-full bg-gray-50 dark:bg-slate-950 text-gray-900 dark:text-slate-100 overflow-hidden select-none transition-colors">
      {!hideNavigation && <Sidebar />}
      <div className="flex flex-col flex-1 min-w-0 h-full overflow-hidden">
        {!hideNavigation && <TopBar />}
        {anomalyWarning && (
          <div
            role="alert"
            className="mx-4 mt-3 px-4 py-3 rounded-xl bg-amber-50 dark:bg-amber-950/60 border border-amber-300 dark:border-amber-700 text-amber-900 dark:text-amber-200 shadow-sm flex items-start justify-between gap-3 z-40"
          >
            <div className="flex items-start gap-2.5 text-sm">
              <AlertTriangle className="w-5 h-5 text-amber-600 dark:text-amber-400 shrink-0 mt-0.5" />
              <div>
                <p className="font-bold text-amber-950 dark:text-amber-100">Activity Warning</p>
                <p className="text-xs sm:text-sm text-amber-800 dark:text-amber-200/90 mt-0.5">{anomalyWarning}</p>
              </div>
            </div>
            <button
              type="button"
              onClick={() => setAnomalyWarning(null)}
              aria-label="Dismiss warning"
              className="p-1 rounded-lg text-amber-700 dark:text-amber-300 hover:bg-amber-200/60 dark:hover:bg-amber-900/60 transition-colors cursor-pointer"
            >
              <X className="w-4 h-4" />
            </button>
          </div>
        )}
        <main className={isPOS ? "flex-1 h-full overflow-hidden p-0 bg-gray-50 dark:bg-slate-950" : "flex-1 overflow-y-auto p-8 bg-gray-50 dark:bg-slate-950 transition-colors"}>
          <div className={isPOS ? "h-full w-full" : "max-w-7xl mx-auto min-h-full flex flex-col"}>
            <div className={isPOS ? "h-full w-full" : "flex-1"}>
              <Outlet context={{ isPOSZenMode, setIsPOSZenMode, toggleZenMode }} />
            </div>
            {!isPOS && (
              <footer className="mt-10 pt-4 border-t border-gray-200 dark:border-slate-800 flex flex-col sm:flex-row items-center justify-between gap-2 text-xs text-gray-500 dark:text-slate-400">
                <span>© {new Date().getFullYear()} Threadly</span>
                <div className="flex flex-wrap items-center gap-4">
                  <Link to="/terms" className="hover:text-brand-800 dark:hover:text-brand-300 hover:underline transition-colors">
                    Terms &amp; Conditions
                  </Link>
                  <Link to="/privacy" className="hover:text-brand-800 dark:hover:text-brand-300 hover:underline transition-colors">
                    Privacy Policy
                  </Link>
                  <Link to="/refund" className="hover:text-brand-800 dark:hover:text-brand-300 hover:underline transition-colors">
                    Refund Policy
                  </Link>
                </div>
              </footer>
            )}
          </div>
        </main>
      </div>
    </div>
  );
}
