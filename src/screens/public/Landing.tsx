import { useState } from 'react';
import { Link } from 'react-router-dom';
import {
  ArrowRight,
  BarChart3,
  Bot,
  Check,
  Crown,
  Gift,
  Layers,
  Mail,
  ShieldCheck,
  ShoppingBag,
  Smartphone,
  Sparkles,
  TrendingUp,
  Zap,
} from 'lucide-react';
import Logo from '../../components/ui/Logo';
import { DownloadAppModal } from '../../components/DownloadAppModal';
import { useAuth } from '../../context/AuthContext';

export default function Landing() {
  const { user } = useAuth();
  const [showDownloadModal, setShowDownloadModal] = useState(false);

  const features = [
    {
      title: 'Inventory & Gender-Filtered Catalog Management',
      description:
        "Organize Men's, Women's, and Kids' apparel collections with category filters, stock tracking, SKU pricing, and automated low-stock alerts.",
      icon: Layers,
      highlights: ["Men's, Women's & Kids' catalog filtering", 'Real-time stock alerts & SKU control'],
    },
    {
      title: 'POS Counter & Sales Tracking',
      description:
        'Ring up clothing sales in seconds with an intuitive Point of Sale counter, 80mm thermal receipts, customer records, returns, and expense tracking.',
      icon: ShoppingBag,
      highlights: ['Fast POS checkout & thermal receipts', 'Held sales, returns & customer history'],
    },
    {
      title: 'Analytics & Predictions',
      description:
        'Track revenue, profit margins, and category performance at a glance, backed by demand forecasting to plan upcoming inventory restocks.',
      icon: BarChart3,
      highlights: ['Revenue, margin & category breakdowns', 'ML-powered demand & restock predictions'],
    },
    {
      title: 'AI Store Assistant',
      description:
        'Chat with an apparel-aware AI store assistant that analyzes your catalog, answers store performance questions, and recommends smarter actions.',
      icon: Bot,
      highlights: ['Instant store & inventory insights', 'Smart restock and sales guidance'],
    },
  ];

  const pricingPlans = [
    {
      name: 'Free',
      badge: null,
      icon: Gift,
      iconColor: 'text-brand-800',
      price: '$0',
      period: '/ month',
      subtext: 'Ideal for getting started',
      description: 'Essential tools to launch and organize your clothing store.',
      features: ['Up to 50 products', 'Basic reports', 'Standard support'],
      cta: user ? 'Manage Plan' : 'Get Started',
      to: user ? '/subscription' : '/register',
      highlighted: false,
    },
    {
      name: 'Premium',
      badge: 'Most Popular',
      icon: Crown,
      iconColor: 'text-amber-500',
      price: '$5',
      period: '/ month',
      subtext: 'Billed monthly via Kelviq',
      description: 'Full power for growing boutiques and multi-category apparel shops.',
      features: [
        'Unlimited products',
        'Advanced analytics',
        'Priority support',
        'Export reports & bills',
      ],
      cta: user ? 'Upgrade to Premium' : 'Get Started',
      to: user ? '/subscription' : '/register',
      highlighted: true,
    },
    {
      name: 'Annual',
      badge: 'Save 13%',
      icon: Zap,
      iconColor: 'text-emerald-600',
      price: '$52',
      period: '/ year',
      subtext: '$4.33 / month — 2 months discounted',
      description: 'Best value for established clothing brands scaling year-round.',
      features: [
        'All Premium features',
        '2 months discounted',
        'Dedicated manager',
        'Early access',
      ],
      cta: user ? 'Choose Annual Plan' : 'Get Started',
      to: user ? '/subscription' : '/register',
      highlighted: false,
    },
  ];

  return (
    <div className="w-full min-h-screen bg-gray-50 text-gray-900 flex flex-col">
      {/* Sticky Top Header */}
      <header className="sticky top-0 z-30 bg-white/90 backdrop-blur-md border-b border-gray-200/80">
        <div className="max-w-6xl mx-auto px-4 sm:px-6 h-16 flex items-center justify-between gap-4">
          <Link to="/" className="flex items-center gap-2.5 text-brand-800 hover:opacity-90 transition-opacity">
            <div className="p-2 rounded-xl bg-brand-50 border border-brand-100">
              <Logo className="w-6 h-6" />
            </div>
            <span className="font-bold text-lg tracking-tight text-gray-900">Threadly</span>
          </Link>

          <nav className="hidden md:flex items-center gap-7 text-sm font-medium text-gray-600">
            <a href="#features" className="hover:text-brand-800 transition-colors">
              Features
            </a>
            <a href="#pricing" className="hover:text-brand-800 transition-colors">
              Pricing
            </a>
            <Link to="/terms" className="hover:text-brand-800 transition-colors">
              Terms
            </Link>
            <Link to="/privacy" className="hover:text-brand-800 transition-colors">
              Privacy
            </Link>
            <Link to="/refund" className="hover:text-brand-800 transition-colors">
              Refund Policy
            </Link>
          </nav>

          <div className="flex items-center gap-2.5 text-sm">
            <button
              type="button"
              onClick={() => setShowDownloadModal(true)}
              className="hidden sm:inline-flex items-center gap-1.5 px-3.5 py-2 rounded-xl border border-brand-200 bg-brand-50/70 hover:bg-brand-100 text-brand-800 font-semibold transition-colors cursor-pointer"
            >
              <Smartphone className="w-4 h-4" />
              Download App
            </button>
            {user ? (
              <Link
                to="/dashboard"
                className="inline-flex items-center gap-1.5 px-4 py-2 rounded-xl bg-brand-800 hover:bg-brand-900 text-white font-semibold shadow-xs transition-colors"
              >
                Go to Dashboard
                <ArrowRight className="w-4 h-4" />
              </Link>
            ) : (
              <>
                <Link
                  to="/login"
                  className="px-3.5 py-2 rounded-xl text-gray-700 hover:text-gray-900 hover:bg-gray-100 font-semibold transition-colors"
                >
                  Log In
                </Link>
                <Link
                  to="/register"
                  className="inline-flex items-center gap-1.5 px-4 py-2 rounded-xl bg-brand-800 hover:bg-brand-900 text-white font-semibold shadow-xs transition-colors"
                >
                  Get Started
                  <ArrowRight className="w-4 h-4" />
                </Link>
              </>
            )}
          </div>
        </div>
      </header>

      <main className="flex-1">
        {/* Hero Section */}
        <section className="relative overflow-hidden bg-gradient-to-b from-white via-brand-50/40 to-gray-50 border-b border-gray-200/70">
          <div className="absolute inset-0 pointer-events-none overflow-hidden">
            <div className="absolute -top-32 -right-24 w-96 h-96 rounded-full bg-brand-100/70 blur-3xl" />
            <div className="absolute -bottom-32 -left-24 w-96 h-96 rounded-full bg-brand-100/60 blur-3xl" />
          </div>

          <div className="relative max-w-6xl mx-auto px-4 sm:px-6 py-14 sm:py-20 lg:py-24 grid grid-cols-1 lg:grid-cols-12 gap-10 lg:gap-12 items-center">
            <div className="lg:col-span-7 space-y-6">
              <div className="inline-flex items-center gap-2 px-3.5 py-1.5 rounded-full bg-brand-50 border border-brand-200 text-brand-800 text-xs font-semibold">
                <Sparkles className="w-3.5 h-3.5" />
                AI-Assisted Apparel &amp; Clothing Store Management SaaS
              </div>

              <h1 className="text-3xl sm:text-5xl font-extrabold tracking-tight text-gray-900 leading-[1.12]">
                Manage inventory, POS billing, and growth for your clothing brand.
              </h1>

              <p className="text-base sm:text-lg text-gray-600 leading-relaxed max-w-2xl">
                Threadly is an all-in-one cloud workspace built for fashion boutiques, apparel retailers, and
                clothing stores. Organize Men&apos;s, Women&apos;s, and Kids&apos; collections, process fast POS
                counter checkouts, forecast demand, and get actionable guidance from your AI store assistant.
              </p>

              <div className="flex flex-wrap items-center gap-3.5 pt-1">
                {user ? (
                  <>
                    <Link
                      to="/dashboard"
                      className="inline-flex items-center justify-center gap-2 px-6 py-3.5 rounded-2xl bg-brand-800 hover:bg-brand-900 text-white font-semibold text-sm sm:text-base shadow-md transition-colors"
                    >
                      Go to Dashboard
                      <ArrowRight className="w-4 h-4" />
                    </Link>
                    <a
                      href="#pricing"
                      className="inline-flex items-center justify-center gap-2 px-6 py-3.5 rounded-2xl bg-white hover:bg-gray-100 text-gray-800 border border-gray-200 font-semibold text-sm sm:text-base shadow-xs transition-colors"
                    >
                      View Pricing
                    </a>
                    <button
                      type="button"
                      onClick={() => setShowDownloadModal(true)}
                      className="inline-flex items-center justify-center gap-2 px-5 py-3.5 rounded-2xl bg-brand-50 hover:bg-brand-100 text-brand-800 border border-brand-200 font-semibold text-sm sm:text-base shadow-xs transition-colors cursor-pointer"
                    >
                      <Smartphone className="w-4 h-4" />
                      Download App
                    </button>
                  </>
                ) : (
                  <>
                    <Link
                      to="/register"
                      className="inline-flex items-center justify-center gap-2 px-6 py-3.5 rounded-2xl bg-brand-800 hover:bg-brand-900 text-white font-semibold text-sm sm:text-base shadow-md transition-colors"
                    >
                      Get Started
                      <ArrowRight className="w-4 h-4" />
                    </Link>
                    <button
                      type="button"
                      onClick={() => setShowDownloadModal(true)}
                      className="inline-flex items-center justify-center gap-2 px-5 py-3.5 rounded-2xl bg-brand-50 hover:bg-brand-100 text-brand-800 border border-brand-200 font-semibold text-sm sm:text-base shadow-xs transition-colors cursor-pointer"
                    >
                      <Smartphone className="w-4 h-4" />
                      Download App
                    </button>
                    <Link
                      to="/login"
                      className="inline-flex items-center justify-center gap-2 px-6 py-3.5 rounded-2xl bg-white hover:bg-gray-100 text-gray-800 border border-gray-200 font-semibold text-sm sm:text-base shadow-xs transition-colors"
                    >
                      Log In
                    </Link>
                  </>
                )}
              </div>

              <div className="pt-2 flex flex-wrap items-center gap-x-6 gap-y-2 text-xs text-gray-500 font-medium">
                <span className="inline-flex items-center gap-1.5">
                  <Check className="w-4 h-4 text-brand-800" />
                  Free tier for up to 50 products
                </span>
                <span className="inline-flex items-center gap-1.5">
                  <Check className="w-4 h-4 text-brand-800" />
                  Thermal 80mm POS receipts
                </span>
                <span className="inline-flex items-center gap-1.5">
                  <Check className="w-4 h-4 text-brand-800" />
                  Cancel anytime
                </span>
              </div>
            </div>

            {/* Product Preview Card */}
            <div className="lg:col-span-5">
              <div className="bg-gradient-to-br from-brand-950 via-brand-900 to-brand-800 rounded-3xl p-6 text-white shadow-xl border border-brand-800/60 space-y-5">
                <div className="flex items-center justify-between border-b border-white/15 pb-4">
                  <div className="flex items-center gap-3">
                    <div className="w-10 h-10 rounded-xl bg-white/10 flex items-center justify-center">
                      <Logo className="w-6 h-6 text-white" />
                    </div>
                    <div>
                      <p className="text-sm font-bold text-white">Threadly Store Hub</p>
                      <p className="text-xs text-brand-200">Inventory • POS • AI Insights</p>
                    </div>
                  </div>
                  <span className="text-[11px] font-semibold px-2.5 py-1 rounded-full bg-emerald-400/20 text-emerald-200 border border-emerald-400/30">
                    Cloud Live
                  </span>
                </div>

                <div className="grid grid-cols-2 gap-3">
                  <div className="bg-white/10 rounded-2xl p-3.5 border border-white/10">
                    <div className="flex items-center justify-between text-xs text-brand-100 mb-1">
                      <span>Catalog Filter</span>
                      <Layers className="w-3.5 h-3.5 text-brand-200" />
                    </div>
                    <p className="text-sm font-bold">Men / Women / Kids</p>
                    <p className="text-[11px] text-brand-200 mt-0.5">Category &amp; stock tracking</p>
                  </div>

                  <div className="bg-white/10 rounded-2xl p-3.5 border border-white/10">
                    <div className="flex items-center justify-between text-xs text-brand-100 mb-1">
                      <span>POS Counter</span>
                      <ShoppingBag className="w-3.5 h-3.5 text-brand-200" />
                    </div>
                    <p className="text-sm font-bold">Instant Checkout</p>
                    <p className="text-[11px] text-brand-200 mt-0.5">Receipts, returns &amp; CRM</p>
                  </div>
                </div>

                <div className="bg-white/10 rounded-2xl p-4 border border-white/10 space-y-2">
                  <div className="flex items-center justify-between">
                    <span className="inline-flex items-center gap-1.5 text-xs font-semibold text-emerald-200">
                      <TrendingUp className="w-3.5 h-3.5" />
                      Demand Forecast &amp; AI Assistant
                    </span>
                    <Bot className="w-4 h-4 text-brand-200" />
                  </div>
                  <p className="text-xs text-brand-100 leading-relaxed">
                    Monitor top-selling garments, detect low-stock sizes early, and ask your AI store assistant
                    for restock and margin recommendations.
                  </p>
                </div>
              </div>
            </div>
          </div>
        </section>

        {/* Features Section */}
        <section id="features" className="max-w-6xl mx-auto px-4 sm:px-6 py-16 sm:py-20">
          <div className="text-center max-w-2xl mx-auto mb-12 space-y-3">
            <span className="inline-block text-xs font-bold uppercase tracking-wider text-brand-800 bg-brand-50 border border-brand-200 px-3 py-1 rounded-full">
              Built for Clothing Retail
            </span>
            <h2 className="text-2xl sm:text-4xl font-bold tracking-tight text-gray-900">
              Everything you need to run your apparel store
            </h2>
            <p className="text-sm sm:text-base text-gray-600">
              Replace scattered spreadsheets and disconnected tools with one purpose-built platform for clothing
              businesses.
            </p>
          </div>

          <div className="grid grid-cols-1 md:grid-cols-2 gap-6">
            {features.map((feature) => {
              const Icon = feature.icon;
              return (
                <div
                  key={feature.title}
                  className="bg-white rounded-3xl p-7 border border-gray-200/80 shadow-xs hover:shadow-md transition-shadow flex flex-col justify-between gap-5"
                >
                  <div className="space-y-3">
                    <div className="w-12 h-12 rounded-2xl bg-brand-50 border border-brand-100 flex items-center justify-center text-brand-800">
                      <Icon className="w-6 h-6" />
                    </div>
                    <h3 className="text-lg font-bold text-gray-900 tracking-tight">{feature.title}</h3>
                    <p className="text-sm text-gray-600 leading-relaxed">{feature.description}</p>
                  </div>
                  <ul className="space-y-2 pt-3 border-t border-gray-100">
                    {feature.highlights.map((item) => (
                      <li key={item} className="flex items-center gap-2 text-xs font-medium text-gray-700">
                        <Check className="w-4 h-4 text-brand-800 shrink-0" />
                        <span>{item}</span>
                      </li>
                    ))}
                  </ul>
                </div>
              );
            })}
          </div>
        </section>

        {/* Public Pricing Section */}
        <section id="pricing" className="bg-white border-y border-gray-200/80 py-16 sm:py-20">
          <div className="max-w-6xl mx-auto px-4 sm:px-6">
            <div className="text-center max-w-2xl mx-auto mb-12 space-y-3">
              <span className="inline-block text-xs font-bold uppercase tracking-wider text-brand-800 bg-brand-50 border border-brand-200 px-3 py-1 rounded-full">
                Transparent Pricing
              </span>
              <h2 className="text-2xl sm:text-4xl font-bold tracking-tight text-gray-900">
                Simple plans for every stage of your store
              </h2>
              <p className="text-sm sm:text-base text-gray-600">
                Start free with up to 50 products and upgrade anytime as your clothing catalog and team grow.
              </p>
            </div>

            <div className="grid grid-cols-1 md:grid-cols-3 gap-6 items-stretch">
              {pricingPlans.map((plan) => {
                const Icon = plan.icon;
                return (
                  <div
                    key={plan.name}
                    className={`relative rounded-3xl p-7 flex flex-col justify-between border-2 transition-shadow ${
                      plan.highlighted
                        ? 'border-brand-800 bg-brand-50/20 shadow-lg'
                        : 'border-gray-200 bg-white shadow-xs hover:shadow-md'
                    }`}
                  >
                    {plan.badge && (
                      <span
                        className={`absolute -top-3.5 left-1/2 -translate-x-1/2 px-3 py-1 rounded-full text-[11px] font-bold uppercase tracking-wider text-white shadow-xs ${
                          plan.highlighted ? 'bg-brand-800' : 'bg-emerald-600'
                        }`}
                      >
                        {plan.badge}
                      </span>
                    )}

                    <div>
                      <div className="flex items-center justify-between mb-4">
                        <div className="w-11 h-11 rounded-2xl bg-gray-50 border border-gray-100 flex items-center justify-center">
                          <Icon className={`w-6 h-6 ${plan.iconColor}`} />
                        </div>
                        <span className="text-xs font-semibold text-gray-500">{plan.subtext}</span>
                      </div>

                      <h3 className="text-xl font-bold text-gray-900">{plan.name}</h3>
                      <p className="text-xs text-gray-500 mt-1 leading-relaxed">{plan.description}</p>

                      <div className="my-6 pb-6 border-b border-gray-100">
                        <span className="text-3xl font-extrabold text-gray-900">{plan.price}</span>
                        <span className="text-sm text-gray-500 ml-1.5">{plan.period}</span>
                      </div>

                      <ul className="space-y-3 mb-8">
                        {plan.features.map((feat) => (
                          <li key={feat} className="flex items-start gap-2.5 text-sm text-gray-700">
                            <Check className="w-4 h-4 text-brand-800 mt-0.5 shrink-0" />
                            <span>{feat}</span>
                          </li>
                        ))}
                      </ul>
                    </div>

                    <Link
                      to={plan.to}
                      className={`w-full py-3 px-4 rounded-xl text-sm font-semibold text-center transition-colors ${
                        plan.highlighted
                          ? 'bg-brand-800 hover:bg-brand-900 text-white shadow-sm'
                          : 'bg-gray-100 hover:bg-gray-200 text-gray-900'
                      }`}
                    >
                      {plan.cta}
                    </Link>
                  </div>
                );
              })}
            </div>

            <p className="text-center text-xs text-gray-500 mt-8 max-w-2xl mx-auto leading-relaxed">
              Paid subscriptions are billed recurringly and processed securely through our payment partner, Kelviq.
              You can cancel anytime before your next billing date. Read our{' '}
              <Link to="/terms" className="text-brand-800 hover:underline font-medium">
                Terms &amp; Conditions
              </Link>
              ,{' '}
              <Link to="/privacy" className="text-brand-800 hover:underline font-medium">
                Privacy Policy
              </Link>
              , and{' '}
              <Link to="/refund" className="text-brand-800 hover:underline font-medium">
                Refund Policy
              </Link>
              .
            </p>
          </div>
        </section>
      </main>

      {/* Footer */}
      <footer className="bg-gray-50 border-t border-gray-200">
        <div className="max-w-6xl mx-auto px-4 sm:px-6 py-10 flex flex-col md:flex-row items-start md:items-center justify-between gap-6">
          <div className="space-y-2">
            <div className="flex items-center gap-2.5">
              <div className="p-1.5 rounded-lg bg-brand-50 border border-brand-100 text-brand-800">
                <Logo className="w-5 h-5" />
              </div>
              <span className="font-bold text-base text-gray-900">Threadly</span>
            </div>
            <p className="text-xs text-gray-500 max-w-sm">
              AI-assisted clothing and apparel store management SaaS for inventory, POS counter billing, analytics,
              and demand predictions.
            </p>
            <div className="flex items-center gap-1.5 text-xs text-gray-500 pt-1">
              <ShieldCheck className="w-4 h-4 text-brand-800 shrink-0" />
              <span>© {new Date().getFullYear()} Threadly. All rights reserved.</span>
            </div>
          </div>

          <div className="flex flex-col sm:items-end gap-3 text-xs">
            <div className="flex flex-wrap items-center gap-5 font-medium text-gray-600">
              <Link to="/download" className="hover:text-brand-800 hover:underline transition-colors">
                Download App
              </Link>
              <Link to="/terms" className="hover:text-brand-800 hover:underline transition-colors">
                Terms &amp; Conditions
              </Link>
              <Link to="/privacy" className="hover:text-brand-800 hover:underline transition-colors">
                Privacy Policy
              </Link>
              <Link to="/refund" className="hover:text-brand-800 hover:underline transition-colors">
                Refund Policy
              </Link>
            </div>

            <a
              href="mailto:khanmuhammadnaveed480@gmail.com"
              className="inline-flex items-center gap-1.5 text-gray-600 hover:text-brand-800 font-medium transition-colors"
            >
              <Mail className="w-3.5 h-3.5 text-brand-800" />
              khanmuhammadnaveed480@gmail.com
            </a>
          </div>
        </div>
      </footer>

      <DownloadAppModal
        isOpen={showDownloadModal}
        onClose={() => setShowDownloadModal(false)}
      />
    </div>
  );
}
