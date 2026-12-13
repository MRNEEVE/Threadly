import { Link } from 'react-router-dom';
import {
  ArrowLeft,
  FileText,
  Mail,
  Globe,
  Calendar,
  ShieldCheck,
  CreditCard,
  UserCheck,
  Scale,
} from 'lucide-react';
import Logo from '../../components/ui/Logo';
import { useAuth } from '../../context/AuthContext';

export default function TermsAndConditions() {
  const { user } = useAuth();
  const sections = [
    {
      title: '1. Acceptance of Terms',
      body: (
        <p>
          By accessing or using <strong>Threadly</strong> (accessible at{' '}
          <a
            href="https://threadly-production-213491bb.up.railway.app"
            target="_blank"
            rel="noopener noreferrer"
            className="text-brand-800 hover:underline font-medium"
          >
            https://threadly-production-213491bb.up.railway.app
          </a>
          ), creating an account, or purchasing a paid subscription, you agree to be bound by these Terms and
          Conditions and our{' '}
          <Link to="/privacy" className="text-brand-800 hover:underline font-medium">
            Privacy Policy
          </Link>
          . If you are using Threadly on behalf of a retail business or organization, you represent that you have
          the authority to bind that entity to these terms. If you do not agree, you must not use the service.
        </p>
      ),
    },
    {
      title: '2. Description of Service',
      body: (
        <p>
          Threadly is a cloud-based clothing business management SaaS platform designed for apparel retailers,
          boutiques, and wholesalers. The service includes product and stock inventory management, Point of Sale
          (POS) billing and returns, customer and expense tracking, business analytics and demand predictions, and
          an AI-powered business assistant. We may update, enhance, or modify features over time to improve
          reliability and performance.
        </p>
      ),
    },
    {
      title: '3. User Accounts & Security',
      body: (
        <ul className="list-disc pl-5 space-y-2">
          <li>
            You must provide accurate, complete registration information (such as your name and email address) and
            keep your account details current.
          </li>
          <li>
            You are responsible for safeguarding your password, two-factor authentication (2FA) credentials, and
            all activity occurring under your account.
          </li>
          <li>
            Notify us promptly at{' '}
            <a
              href="mailto:khanmuhammadnaveed480@gmail.com"
              className="text-brand-800 hover:underline font-medium"
            >
              khanmuhammadnaveed480@gmail.com
            </a>{' '}
            if you suspect unauthorized access to your account.
          </li>
        </ul>
      ),
    },
    {
      title: '4. Subscription Billing & Renewals (Processed via Kelviq)',
      body: (
        <div className="space-y-2.5">
          <p>
            Threadly offers a Free tier as well as paid subscription plans (including <strong>Premium</strong>{' '}
            monthly at $5/month and <strong>Annual</strong> at $52/year). Paid subscriptions are billed in
            advance on a recurring monthly or annual basis depending on the plan you select.
          </p>
          <p>
            All paid subscription checkouts, tax handling, invoicing, and recurring renewals are processed securely
            through our Merchant of Record and payment partner, <strong>Kelviq</strong>. By subscribing to a paid
            plan, you authorize Kelviq to charge your chosen payment method on each renewal cycle until you cancel.
            Applicable taxes may be calculated and collected by Kelviq based on your billing location.
          </p>
        </div>
      ),
    },
    {
      title: '5. Cancellation & Refund Policy',
      body: (
        <ul className="list-disc pl-5 space-y-2">
          <li>
            <strong>Cancellation:</strong> You may cancel or downgrade your paid subscription to the Free plan at
            any time from your Threadly subscription settings or by contacting support prior to the next renewal
            date to avoid future charges.
          </li>
          <li>
            <strong>Access After Cancellation:</strong> Unless otherwise stated, cancellation stops future
            recurring billing and your account reverts to the Free tier at the end of the current billing period (or
            immediately upon switching to Free).
          </li>
          <li>
            <strong>Refunds:</strong> Subscription fees are generally non-refundable once a billing period begins and
            active usage occurs, except where required by applicable law or in the case of accidental duplicate charges
            or verified billing errors. See our{' '}
            <Link to="/refund" className="text-brand-800 hover:underline font-medium">
              Refund Policy
            </Link>{' '}
            for full details, or contact{' '}
            <a
              href="mailto:khanmuhammadnaveed480@gmail.com"
              className="text-brand-800 hover:underline font-medium"
            >
              khanmuhammadnaveed480@gmail.com
            </a>{' '}
            within 7 days of the transaction with your invoice ID.
          </li>
        </ul>
      ),
    },
    {
      title: '6. Acceptable Use',
      body: (
        <div className="space-y-2">
          <p>You agree not to misuse Threadly or assist others in doing so. Specifically, you must not:</p>
          <ul className="list-disc pl-5 space-y-1.5">
            <li>Use the platform for unlawful, fraudulent, or deceptive commercial activities.</li>
            <li>
              Attempt to probe, scan, reverse-engineer, bypass authentication/subscription controls, or disrupt
              our servers, databases, or AI endpoints.
            </li>
            <li>
              Upload malicious code, automated scraping bots, or content that infringes the intellectual property
              or privacy rights of others.
            </li>
          </ul>
        </div>
      ),
    },
    {
      title: '7. Intellectual Property',
      body: (
        <p>
          The Threadly application, user interface, source code, branding, logos, and documentation remain the
          exclusive intellectual property of Threadly and its licensors. You retain full ownership of all store,
          product, customer, and sales data you enter into Threadly, and you grant us a limited license to host
          and process that data solely to deliver and improve the service for you.
        </p>
      ),
    },
    {
      title: '8. Limitation of Liability',
      body: (
        <p>
          Threadly is provided on an &ldquo;as is&rdquo; and &ldquo;as available&rdquo; basis. To the maximum
          extent permitted by applicable law, Threadly shall not be liable for any indirect, incidental, special,
          consequential, or punitive damages, or any loss of profits, revenue, inventory, or data arising from your
          use of or inability to use the service (including AI-generated forecasts or recommendations, which are
          informational aids and not guaranteed financial advice). Our total aggregate liability for any claim
          related to the service will not exceed the amount you paid to Threadly in the three (3) months preceding
          the event giving rise to the claim.
        </p>
      ),
    },
    {
      title: '9. Changes & Contact Information',
      body: (
        <p>
          We may update these Terms and Conditions from time to time by posting the revised version with an updated
          effective date. Continued use of Threadly after updates constitutes acceptance of the revised terms. If
          you have questions about these Terms, please email{' '}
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
              to="/privacy"
              className="hidden sm:inline-block px-3 py-1.5 rounded-lg text-gray-600 hover:text-gray-900 hover:bg-gray-100 font-medium transition-colors"
            >
              Privacy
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
              <FileText className="w-3.5 h-3.5" />
              Legal Agreement
            </div>
            <h1 className="text-2xl sm:text-3xl font-bold tracking-tight">Terms and Conditions</h1>
            <p className="text-brand-100 text-sm mt-2 max-w-2xl">
              Please read these terms carefully before using Threadly&apos;s clothing inventory, POS, analytics,
              and subscription services.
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
              <UserCheck className="w-4 h-4 text-brand-800 shrink-0" />
              <span>Your business &amp; store data remains yours</span>
            </div>
            <div className="flex items-center gap-2.5 text-gray-700">
              <CreditCard className="w-4 h-4 text-brand-800 shrink-0" />
              <span>Billing &amp; renewals powered by Kelviq</span>
            </div>
            <div className="flex items-center gap-2.5 text-gray-700">
              <Scale className="w-4 h-4 text-brand-800 shrink-0" />
              <span>Cancel or switch plans anytime</span>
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
            <Link to="/terms" className="text-brand-800 font-semibold">
              Terms &amp; Conditions
            </Link>
            <Link to="/privacy" className="hover:text-gray-900 transition-colors">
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
