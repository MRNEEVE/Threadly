import { Link } from 'react-router-dom';
import { ArrowLeft, ArrowRight, ShieldCheck } from 'lucide-react';
import Logo from '../../components/ui/Logo';
import { DownloadAppContent } from '../../components/DownloadAppModal';
import { useAuth } from '../../context/AuthContext';

export default function DownloadApp() {
  const { user } = useAuth();

  return (
    <div className="w-full min-h-screen bg-[#F6F8F7] text-gray-900 flex flex-col">
      {/* Header */}
      <header className="sticky top-0 z-30 bg-white/90 backdrop-blur-md border-b border-gray-200/80">
        <div className="max-w-5xl mx-auto px-4 sm:px-6 h-16 flex items-center justify-between gap-4">
          <Link to="/" className="flex items-center gap-2.5 text-brand-800 hover:opacity-90 transition-opacity">
            <div className="p-2 rounded-xl bg-brand-50 border border-brand-100">
              <Logo className="w-6 h-6" />
            </div>
            <span className="font-bold text-lg tracking-tight text-gray-900">Threadly</span>
          </Link>

          <div className="flex items-center gap-2.5 text-sm">
            <Link
              to="/"
              className="inline-flex items-center gap-1.5 px-3.5 py-2 rounded-xl text-gray-700 hover:text-gray-900 hover:bg-gray-100 font-semibold transition-colors"
            >
              <ArrowLeft className="w-4 h-4" />
              Home
            </Link>
            <Link
              to={user ? '/dashboard' : '/register'}
              className="inline-flex items-center gap-1.5 px-4 py-2 rounded-xl bg-[#1A3A2A] hover:bg-[#1E3F2E] text-white font-semibold shadow-xs transition-colors"
            >
              {user ? 'Go to Dashboard' : 'Get Started'}
              <ArrowRight className="w-4 h-4" />
            </Link>
          </div>
        </div>
      </header>

      {/* Main Content */}
      <main className="flex-1 max-w-4xl w-full mx-auto px-4 sm:px-6 py-10 sm:py-14">
        <div className="mb-6 space-y-2">
          <span className="inline-block text-xs font-bold uppercase tracking-wider text-brand-800 bg-brand-50 border border-brand-200 px-3 py-1 rounded-full">
            Mobile Access
          </span>
          <h1 className="text-2xl sm:text-4xl font-extrabold tracking-tight text-gray-900">
            Get Threadly on Your Phone
          </h1>
          <p className="text-sm sm:text-base text-gray-600 max-w-2xl">
            Install the Android APK directly from GitHub Releases or add Threadly to your Home Screen on iPhone, iPad, and desktop.
          </p>
        </div>

        <div className="bg-white rounded-3xl border border-gray-200/80 shadow-sm p-5 sm:p-8">
          <DownloadAppContent />
        </div>
      </main>

      {/* Footer */}
      <footer className="bg-white border-t border-gray-200 py-6">
        <div className="max-w-5xl mx-auto px-4 sm:px-6 flex flex-col sm:flex-row items-center justify-between gap-3 text-xs text-gray-500">
          <div className="flex items-center gap-1.5">
            <ShieldCheck className="w-4 h-4 text-brand-800" />
            <span>© {new Date().getFullYear()} Threadly. All rights reserved.</span>
          </div>
          <div className="flex items-center gap-4 font-medium">
            <Link to="/terms" className="hover:text-brand-800 hover:underline">
              Terms
            </Link>
            <Link to="/privacy" className="hover:text-brand-800 hover:underline">
              Privacy
            </Link>
            <Link to="/refund" className="hover:text-brand-800 hover:underline">
              Refund Policy
            </Link>
          </div>
        </div>
      </footer>
    </div>
  );
}
