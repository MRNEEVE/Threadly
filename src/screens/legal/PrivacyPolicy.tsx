import { Link } from 'react-router-dom';
import {
  ArrowLeft,
  Shield,
  Mail,
  Globe,
  Calendar,
  Lock,
  Database,
  CreditCard,
  ShieldCheck,
} from 'lucide-react';
import Logo from '../../components/ui/Logo';
import { useAuth } from '../../context/AuthContext';

export default function PrivacyPolicy() {
  const { user } = useAuth();
  const sections = [
    {
      title: '1. Overview & Scope',
      body: (
        <p>
          This Privacy Policy explains how <strong>Threadly</strong> (accessible at{' '}
          <a
            href="https://threadly-production-213491bb.up.railway.app"
            target="_blank"
            rel="noopener noreferrer"
            className="text-brand-800 hover:underline font-medium"
          >
            https://threadly-production-213491bb.up.railway.app
          </a>
          ) collects, uses, stores, and protects information when you use our clothing business management platform.
          By using Threadly, you agree to the practices described in this policy alongside our{' '}
          <Link to="/terms" className="text-brand-800 hover:underline font-medium">
            Terms and Conditions
          </Link>
          .
        </p>
      ),
    },
    {
      title: '2. Information We Collect',
      body: (
        <div className="space-y-2.5">
          <p>We collect only the information needed to operate Threadly and support your retail operations:</p>
          <ul className="list-disc pl-5 space-y-2">
            <li>
              <strong>Account Information:</strong> Name, email address, phone number, encrypted password hash,
              two-factor authentication settings, and subscription tier status.
            </li>
            <li>
              <strong>Store, Inventory &amp; Sales Data:</strong> Business profile details, product catalogs, stock
              levels, POS transactions, returns, customer records, and business expenses you enter into Threadly.
            </li>
            <li>
              <strong>Usage &amp; Technical Logs:</strong> Basic request metadata, error diagnostics, browser
              preferences (such as theme and language), and timestamps used to keep the service secure and reliable.
            </li>
          </ul>
        </div>
      ),
    },
    {
      title: '3. Payment Processing via Kelviq',
      body: (
        <div className="space-y-2.5">
          <p>
            Subscription checkout and payment processing for Threadly are handled directly by{' '}
            <strong>Kelviq</strong>, our payment processor and Merchant of Record.
          </p>
          <p>
            <strong>We do not store your credit/debit card numbers or raw payment credentials on Threadly servers.</strong>{' '}
            When you upgrade to Premium or Annual, your payment details are transmitted directly to Kelviq&apos;s
            encrypted checkout environment. Threadly receives only non-sensitive billing metadata—such as your
            subscription status, plan tier, billing period, and invoice reference—needed to activate and manage your
            plan.
          </p>
        </div>
      ),
    },
    {
      title: '4. How We Use Your Data',
      body: (
        <ul className="list-disc pl-5 space-y-2">
          <li>To authenticate your account, enforce security (including 2FA), and deliver core POS and inventory features.</li>
          <li>To generate your sales analytics, demand forecasts, and AI assistant responses tailored to your store.</li>
          <li>To manage active subscriptions, verify webhook events from Kelviq, and display billing invoices.</li>
          <li>To send essential transactional alerts, stock notifications, and customer support responses.</li>
          <li>We do not sell your personal information or retail business data to third-party advertisers.</li>
        </ul>
      ),
    },
    {
      title: '5. Data Security',
      body: (
        <p>
          We implement industry-standard safeguards including hashed passwords (bcrypt), signed JWT authentication,
          HTTPS encryption in transit, optional two-factor authentication, and verified HMAC webhook signatures for
          billing events. While no online system can guarantee absolute security, we continuously maintain technical
          and organizational controls to protect your business data against unauthorized access or loss.
        </p>
      ),
    },
    {
      title: '6. Cookies & Local Storage',
      body: (
        <p>
          Threadly uses browser <strong>localStorage</strong> and essential session mechanisms solely for core
          application functionality—such as keeping you signed in (<code>threadly_user</code>), remembering your display theme
          and language preference, and preserving POS workspace preferences. We do not use third-party advertising
          tracking cookies.
        </p>
      ),
    },
    {
      title: '7. Your Privacy Rights & Data Requests',
      body: (
        <div className="space-y-2">
          <p>
            You may access, update, or export your store and profile information directly within Threadly. You also
            have the right to request access to, correction of, or deletion of your account and associated personal
            data (subject to legal or accounting retention requirements).
          </p>
          <p>
            To submit a data access, correction, or deletion request, email us at{' '}
            <a
              href="mailto:khanmuhammadnaveed480@gmail.com"
              className="text-brand-800 hover:underline font-medium"
            >
              khanmuhammadnaveed480@gmail.com
            </a>{' '}
            from your registered account email address.
          </p>
        </div>
      ),
    },
    {
      title: '8. Policy Updates & Contact',
      body: (
        <p>
          We may update this Privacy Policy periodically to reflect service or regulatory changes. Any updates will
          be posted on this page with a revised Effective Date. For any privacy questions, please reach out to{' '}
          <a
            href="mailto:khanmuhammadnaveed480@gmail.com"
            className="text-brand-800 hover:underline font-medium"
          >
            khanmuhammadnaveed480@gmail.com
          </a>
          .
        </p>
      ),
    },
  ];

  return (
    <div className="w-full min-h-screen bg-gray-50 text-gray-900 flex flex-col relative overflow-hidden">
      {/* Subtle decorative backdrop */}
      <div className="absolute top-0 left-0 w-full h-96 overflow-hidden pointer-events-none z-0">
        <div className="absolute -top-32 -left-24 w-96 h-96 rounded-full bg-brand-100 blur-3xl opacity-60" />
        <div className="absolute -top-24 -right-24 w-96 h-96 rounded-full bg-brand-100 blur-3xl opacity-50" />
      </div>

      {/* Top Navigation */}
      <header className="sticky top-0 z-20 bg-white/90 backdrop-blur-md border-b border-gray-200/80">
        <div className="max-w-4xl mx-auto px-4 sm:px-6 h-16 flex items-center justify-between gap-4">
          <Link to="/" className="flex items-center gap-2.5 text-brand-800 hover:opacity-90 transition-opacity">
            <div className="p-2 rounded-xl bg-brand-50 border border-brand-100">
              <Logo className="w-6 h-6" />
            </div>
            <span className="font-bold text-lg tracking-tight text-gray-900">Threadly</span>
          </Link>

          <div className="flex items-center gap-2 sm:gap-3 text-sm">
            <Link
              to="/terms"
              className="hidden sm:inline-block px-3 py-1.5 rounded-lg text-gray-600 hover:text-gray-900 hover:bg-gray-100 font-medium transition-colors"
            >
              Terms
            </Link>
            <Link
              to="/refund"
              className="hidden sm:inline-block px-3 py-1.5 rounded-lg text-gray-600 hover:text-gray-900 hover:bg-gray-100 font-medium transition-colors"
            >
              Refunds
            </Link>
            <Link
              to={user ? '/dashboard' : '/login'}
              className="inline-flex items-center gap-1.5 px-3.5 py-1.5 rounded-xl bg-brand-800 hover:bg-brand-900 text-white font-semibold transition-colors"
            >
              <ArrowLeft className="w-4 h-4" />
              {user ? 'Back to App' : 'Log In'}
            </Link>
          </div>
        </div>
      </header>

      {/* Main Content */}
      <main className="flex-1 z-10 max-w-4xl w-full mx-auto px-4 sm:px-6 py-8 sm:py-12">
        <div className="bg-white rounded-3xl shadow-sm border border-gray-200/80 overflow-hidden">
          {/* Header Banner */}
          <div className="bg-gradient-to-r from-brand-950 via-brand-900 to-brand-800 text-white px-6 sm:px-10 py-8 sm:py-10">
            <div className="inline-flex items-center gap-2 px-3 py-1 rounded-full bg-white/10 border border-white/15 text-xs font-semibold text-brand-100 mb-4">
              <Shield className="w-3.5 h-3.5" />
              Data Protection &amp; Privacy
            </div>
            <h1 className="text-2xl sm:text-3xl font-bold tracking-tight">Privacy Policy</h1>
            <p className="text-brand-100 text-sm mt-2 max-w-2xl">
              How Threadly collects, safeguards, and processes your account, retail store, and subscription billing
              information.
            </p>

            <div className="mt-6 flex flex-wrap gap-4 text-xs text-brand-100">
              <span className="inline-flex items-center gap-1.5 bg-white/10 px-3 py-1.5 rounded-lg">
                <Calendar className="w-3.5 h-3.5" />
                Effective Date: December 10, 2026
              </span>
              <span className="inline-flex items-center gap-1.5 bg-white/10 px-3 py-1.5 rounded-lg">
                <Globe className="w-3.5 h-3.5" />
                threadly-production-213491bb.up.railway.app
              </span>
              <span className="inline-flex items-center gap-1.5 bg-white/10 px-3 py-1.5 rounded-lg">
                <Mail className="w-3.5 h-3.5" />
                khanmuhammadnaveed480@gmail.com
              </span>
            </div>
          </div>

          {/* Quick Highlights */}
          <div className="grid grid-cols-1 sm:grid-cols-3 gap-4 px-6 sm:px-10 py-5 bg-gray-50/70 border-b border-gray-100 text-xs">
            <div className="flex items-center gap-2.5 text-gray-700">
              <CreditCard className="w-4 h-4 text-brand-800 shrink-0" />
              <span>Card details are never stored by Threadly</span>
            </div>
            <div className="flex items-center gap-2.5 text-gray-700">
              <Lock className="w-4 h-4 text-brand-800 shrink-0" />
              <span>Encrypted auth &amp; verified webhooks</span>
            </div>
            <div className="flex items-center gap-2.5 text-gray-700">
              <Database className="w-4 h-4 text-brand-800 shrink-0" />
              <span>No selling of merchant or customer data</span>
            </div>
          </div>

          {/* Sections */}
          <div className="px-6 sm:px-10 py-8 space-y-8">
            {sections.map((section) => (
              <section key={section.title} className="space-y-2.5">
                <h2 className="text-lg font-bold text-gray-900 tracking-tight">{section.title}</h2>
                <div className="text-sm text-gray-600 leading-relaxed">{section.body}</div>
              </section>
            ))}
          </div>
        </div>
      </main>

      {/* Footer */}
      <footer className="z-10 border-t border-gray-200 bg-white">
        <div className="max-w-4xl mx-auto px-4 sm:px-6 py-6 flex flex-col sm:flex-row items-center justify-between gap-4 text-xs text-gray-500">
          <div className="flex items-center gap-2">
            <ShieldCheck className="w-4 h-4 text-brand-800" />
            <span>© {new Date().getFullYear()} Threadly. All rights reserved.</span>
          </div>
          <div className="flex flex-wrap items-center gap-5 font-medium">
            <Link to="/terms" className="hover:text-gray-900 transition-colors">
              Terms &amp; Conditions
            </Link>
            <Link to="/privacy" className="text-brand-800 font-semibold">
              Privacy Policy
            </Link>
            <Link to="/refund" className="hover:text-gray-900 transition-colors">
              Refund Policy
            </Link>
            <a
              href="mailto:khanmuhammadnaveed480@gmail.com"
              className="hover:text-gray-900 transition-colors"
            >
              Contact Support
            </a>
          </div>
        </div>
      </footer>
    </div>
  );
}
