import { Link } from 'react-router-dom';
import {
  ArrowLeft,
  RotateCcw,
  Mail,
  Globe,
  Calendar,
  ShieldCheck,
  CreditCard,
  Clock,
  CheckCircle2,
} from 'lucide-react';
import Logo from '../../components/ui/Logo';
import { useAuth } from '../../context/AuthContext';

export default function RefundPolicy() {
  const { user } = useAuth();

  const sections = [
    {
      title: '1. Overview & Merchant of Record',
      body: (
        <p>
          This Refund Policy applies to all paid subscriptions purchased on <strong>Threadly</strong> (accessible at{' '}
          <a
            href="https://threadly-production-213491bb.up.railway.app"
            target="_blank"
            rel="noopener noreferrer"
            className="text-brand-800 hover:underline font-medium"
          >
            https://threadly-production-213491bb.up.railway.app
          </a>
          ). All paid subscription checkouts, tax invoicing, and recurring renewals are processed securely through our
          Merchant of Record and payment processor, <strong>Kelviq</strong>. Please read this policy together with our{' '}
          <Link to="/terms" className="text-brand-800 hover:underline font-medium">
            Terms and Conditions
          </Link>{' '}
          and{' '}
          <Link to="/privacy" className="text-brand-800 hover:underline font-medium">
            Privacy Policy
          </Link>
          .
        </p>
      ),
    },
    {
      title: '2. Subscription Plans & Billing Cycles',
      body: (
        <div className="space-y-2.5">
          <p>Threadly offers both a Free plan and recurring paid plans processed via Kelviq:</p>
          <ul className="list-disc pl-5 space-y-2">
            <li>
              <strong>Free Plan ($0/month):</strong> Includes up to 50 products, basic reports, and standard support
              with no recurring charges.
            </li>
            <li>
              <strong>Premium Plan ($5/month):</strong> Billed monthly in advance on a recurring monthly cycle from the
              date of purchase. Includes unlimited products, advanced analytics, priority support, and report/bill
              exports.
            </li>
            <li>
              <strong>Annual Plan ($52/year):</strong> Billed once per year in advance on a recurring annual cycle
              (2 months discounted compared to monthly billing). Includes all Premium features, a dedicated manager,
              and early access to new features.
            </li>
          </ul>
          <p>
            Paid subscriptions automatically renew at the end of each billing cycle (monthly or annual) via Kelviq
            unless cancelled beforehand.
          </p>
        </div>
      ),
    },
    {
      title: '3. Cancellation Policy',
      body: (
        <div className="space-y-2.5">
          <p>
            You may cancel or downgrade your paid subscription at any time before your next scheduled billing date to
            prevent future renewal charges:
          </p>
          <ul className="list-disc pl-5 space-y-2">
            <li>
              <strong>Self-Service Cancellation:</strong> Open the <strong>Subscription</strong> page in your Threadly
              account to switch back to the Free tier or manage your active billing cycle.
            </li>
            <li>
              <strong>Support-Assisted Cancellation:</strong> Email{' '}
              <a
                href="mailto:khanmuhammadnaveed480@gmail.com"
                className="text-brand-800 hover:underline font-medium"
              >
                khanmuhammadnaveed480@gmail.com
              </a>{' '}
              prior to your renewal date with your registered account email and we will cancel the upcoming renewal for
              you.
            </li>
            <li>
              <strong>Effect of Cancellation:</strong> Cancelling stops all future automatic renewals. You will not be
              billed again unless you choose to re-subscribe.
            </li>
          </ul>
        </div>
      ),
    },
    {
      title: '4. Non-Refundable Partial Periods After Active Usage',
      body: (
        <div className="space-y-2.5">
          <p>
            Because Threadly provides immediate digital access to cloud inventory, POS billing, analytics, and AI
            store assistant features upon payment confirmation,{' '}
            <strong>
              subscription fees are non-refundable for partial billing periods (partial months or partial years) once
              active usage has occurred during that cycle
            </strong>
            .
          </p>
          <p>
            Similarly, if you downgrade or cancel partway through a monthly or annual billing period after actively
            using the paid features, no prorated refund will be issued for the remaining unused days of that billing
            cycle, except where required by applicable consumer protection law.
          </p>
        </div>
      ),
    },
    {
      title: '5. How Refund Requests Are Handled',
      body: (
        <div className="space-y-2.5">
          <p>
            We review refund requests fairly on a case-by-case basis for verified billing issues, duplicate charges,
            technical failure preventing access to paid features, or accidental renewals reported promptly:
          </p>
          <ul className="list-disc pl-5 space-y-2">
            <li>
              <strong>7-Day Request Window:</strong> Please contact us within <strong>7 days of the charge date</strong>{' '}
              at{' '}
              <a
                href="mailto:khanmuhammadnaveed480@gmail.com"
                className="text-brand-800 hover:underline font-medium"
              >
                khanmuhammadnaveed480@gmail.com
              </a>
              .
            </li>
            <li>
              <strong>Required Details:</strong> Include your registered Threadly account email address, your Kelviq
              invoice ID or transaction reference (available under Subscription &rarr; Billing History &amp; Invoices),
              the date and amount charged, and the reason for your request.
            </li>
            <li>
              <strong>Review &amp; Processing:</strong> Our support team will respond within 2 business days. Approved
              refunds are processed back to your original payment method via Kelviq and typically appear within 5–10
              business days depending on your bank or card issuer.
            </li>
          </ul>
        </div>
      ),
    },
    {
      title: '6. Chargebacks & Billing Support',
      body: (
        <p>
          If you notice an unexpected charge or billing discrepancy, please contact{' '}
          <a
            href="mailto:khanmuhammadnaveed480@gmail.com"
            className="text-brand-800 hover:underline font-medium"
          >
            khanmuhammadnaveed480@gmail.com
          </a>{' '}
          first so we can resolve the issue quickly with Kelviq. Most billing errors and duplicate charges are resolved
          directly without needing a payment dispute.
        </p>
      ),
    },
    {
      title: '7. Policy Updates & Contact Information',
      body: (
        <p>
          We may update this Refund Policy from time to time by posting the revised version with an updated Effective
          Date. For any questions about subscriptions, cancellations, or refunds, please contact{' '}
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
              to="/privacy"
              className="hidden sm:inline-block px-3 py-1.5 rounded-lg text-gray-600 hover:text-gray-900 hover:bg-gray-100 font-medium transition-colors"
            >
              Privacy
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
              <RotateCcw className="w-3.5 h-3.5" />
              Billing &amp; Cancellation Policy
            </div>
            <h1 className="text-2xl sm:text-3xl font-bold tracking-tight">Refund Policy</h1>
            <p className="text-brand-100 text-sm mt-2 max-w-2xl">
              Clear rules on Threadly&apos;s monthly and annual subscription billing cycles, anytime cancellation, and
              how refund requests are reviewed via Kelviq.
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
              <span>Monthly &amp; annual billing via Kelviq</span>
            </div>
            <div className="flex items-center gap-2.5 text-gray-700">
              <CheckCircle2 className="w-4 h-4 text-brand-800 shrink-0" />
              <span>Cancel anytime before renewal date</span>
            </div>
            <div className="flex items-center gap-2.5 text-gray-700">
              <Clock className="w-4 h-4 text-brand-800 shrink-0" />
              <span>7-day window for billing error reviews</span>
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
            <Link to="/privacy" className="hover:text-gray-900 transition-colors">
              Privacy Policy
            </Link>
            <Link to="/refund" className="text-brand-800 font-semibold">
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
