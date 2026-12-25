import {
  Gift,
  Crown,
  Zap,
  Check,
  Receipt,
  X,
  CheckCircle2,
  Wallet,
  Clock,
  Printer,
  AlertCircle,
  Loader2,
} from 'lucide-react';
import { useState, useEffect, useRef } from 'react';
import { Link } from 'react-router-dom';
import { open } from '@kelviq/js-checkout';
import { Card, CardContent } from '../../components/ui/Card';
import { Button } from '../../components/ui/Button';
import { useAuth } from '../../context/AuthContext';
import { authFetch } from '../../utils/api';
import clsx from 'clsx';

type ChargePeriod = 'MONTHLY' | 'YEARLY';

interface BillingRecord {
  planName: string;
  amount: number;
  currency?: string;
  paymentMethod: string;
  date: string;
  status: string;
  invoiceId: string;
}

interface SubscriptionData {
  subscriptionTier: string;
  subscriptionExpiresAt?: string;
  billingHistory: BillingRecord[];
}

export default function Subscription() {
  const { user, updateUser } = useAuth();

  const [activeTab, setActiveTab] = useState<'plans' | 'billing'>('plans');
  const [subData, setSubData] = useState<SubscriptionData>({
    subscriptionTier: user?.subscriptionTier || 'Free',
    billingHistory: [],
  });
  const [_isLoading, setIsLoading] = useState(false);
  const [loadingChargePeriod, setLoadingChargePeriod] = useState<ChargePeriod | 'FREE' | null>(null);
  const [checkoutError, setCheckoutError] = useState<string | null>(null);
  const [checkoutSuccessMessage, setCheckoutSuccessMessage] = useState<string | null>(null);
  const refreshTimersRef = useRef<number[]>([]);

  // Modal for Viewing Receipt
  const [receiptModalOpen, setReceiptModalOpen] = useState(false);
  const [selectedReceipt, setSelectedReceipt] = useState<BillingRecord | null>(null);

  const formatAmount = (rec: BillingRecord) => {
    const isUsd = rec.currency === 'USD' || rec.paymentMethod?.toLowerCase().includes('kelviq');
    return isUsd ? `$${rec.amount.toLocaleString()}` : `Rs. ${rec.amount.toLocaleString()}`;
  };

  // Fetch subscription info from backend
  const fetchSubscription = async () => {
    try {
      setIsLoading(true);
      const res = await authFetch('/api/subscription');
      if (res.ok) {
        const data = await res.json();
        setSubData(data);
        if (data.subscriptionTier && user) {
          updateUser({ subscriptionTier: data.subscriptionTier });
        }
      }
    } catch (err) {
      console.error('Failed to load subscription details', err);
    } finally {
      setIsLoading(false);
    }
  };

  useEffect(() => {
    const params = new URLSearchParams(window.location.search);
    const status = params.get('checkout');
    if (status === 'success') {
      setCheckoutSuccessMessage(
        'Checkout completed! Your subscription status has been refreshed.'
      );
    } else if (status === 'cancelled') {
      setCheckoutError('Checkout was cancelled before payment completed.');
    }
    fetchSubscription();
    return () => {
      refreshTimersRef.current.forEach((id) => window.clearTimeout(id));
    };
  }, []);

  const currentTier = subData.subscriptionTier || user?.subscriptionTier || 'Free';

  const handleKelviqCheckout = async (chargePeriod: ChargePeriod) => {
    setCheckoutError(null);
    setCheckoutSuccessMessage(null);

    if (!user?._id) {
      setCheckoutError('Please sign in again before starting checkout.');
      return;
    }

    setLoadingChargePeriod(chargePeriod);

    try {
      const res = await authFetch('/api/create-checkout', {
        method: 'POST',
        body: JSON.stringify({
          chargePeriod,
          userId: user._id,
        }),
      });

      const data = await res.json().catch(() => ({}));

      if (!res.ok || !data?.checkoutUrl) {
        setCheckoutError(data?.message || 'Unable to start checkout. Please try again shortly.');
        return;
      }

      open({
        url: data.checkoutUrl,
        onSuccess: () => {
          setCheckoutSuccessMessage(
            'Payment completed! Your subscription is activating and will reflect shortly.'
          );
          fetchSubscription();
          window.dispatchEvent(new CustomEvent('notifications:refresh'));

          // Poll briefly so webhook database update reflects cleanly in UI
          refreshTimersRef.current.forEach((id) => window.clearTimeout(id));
          refreshTimersRef.current = [
            window.setTimeout(() => {
              fetchSubscription();
              window.dispatchEvent(new CustomEvent('notifications:refresh'));
            }, 1500),
            window.setTimeout(() => {
              fetchSubscription();
              window.dispatchEvent(new CustomEvent('notifications:refresh'));
            }, 4000),
          ];
        },
        onError: (err) => {
          setCheckoutError(err?.message || 'Checkout could not be completed. Please try again.');
        },
      });
    } catch (err: any) {
      console.error('[Kelviq] Checkout error:', err);
      setCheckoutError(err?.message || 'Network error while initializing checkout. Please try again.');
    } finally {
      setLoadingChargePeriod(null);
    }
  };

  const handleSwitchToFree = async () => {
    setCheckoutError(null);
    setCheckoutSuccessMessage(null);
    setLoadingChargePeriod('FREE');

    try {
      const res = await authFetch('/api/subscription/upgrade', {
        method: 'POST',
        body: JSON.stringify({ plan: 'Free' }),
      });
      const data = await res.json().catch(() => ({}));

      if (!res.ok) {
        setCheckoutError(data?.message || 'Failed to switch to the Free plan.');
        return;
      }

      setSubData((prev) => ({
        ...prev,
        subscriptionTier: data.subscriptionTier || 'Free',
        subscriptionExpiresAt: data.subscriptionExpiresAt,
        billingHistory: data.billingHistory || prev.billingHistory,
      }));
      if (user) {
        updateUser({ subscriptionTier: data.subscriptionTier || 'Free' });
      }
      setCheckoutSuccessMessage('Your subscription has been switched to the Free plan.');
      window.dispatchEvent(new CustomEvent('notifications:refresh'));
    } catch (err: any) {
      setCheckoutError(err?.message || 'Network error while updating your plan.');
    } finally {
      setLoadingChargePeriod(null);
    }
  };

  const plans = [
    {
      name: 'Free',
      icon: <Gift className="w-6 h-6 text-brand-800" />,
      description: 'Basic features to get started',
      price: 0,
      priceFormatted: '$0',
      period: '/ month',
      features: ['Up to 50 products', 'Basic reports', 'Standard support'],
      cta: 'Free Plan',
      isPopular: false,
      chargePeriod: null as ChargePeriod | null,
    },
    {
      name: 'Premium',
      icon: <Crown className="w-6 h-6 text-orange-500" />,
      description: 'Advanced analytics & features',
      price: 5,
      priceFormatted: '$5',
      period: '/ month',
      features: ['Unlimited products', 'Advanced analytics', 'Priority support', 'Export reports & bills'],
      cta: 'Upgrade to Premium',
      isPopular: true,
      chargePeriod: 'MONTHLY' as ChargePeriod,
    },
    {
      name: 'Annual',
      icon: <Zap className="w-6 h-6 text-red-500" />,
      description: 'Best value for growing businesses',
      price: 52,
      priceFormatted: '$52',
      period: '/ year',
      subPrice: '($4.33 / month)',
      features: ['All Premium features', '2 months discounted', 'Dedicated manager', 'Early access to features'],
      cta: 'Upgrade to Annual',
      isPopular: false,
      badge: 'Save 13%',
      chargePeriod: 'YEARLY' as ChargePeriod,
    },
  ];

  return (
    <div className="space-y-6 max-w-7xl mx-auto pb-12">
      {/* Header */}
      <div className="flex flex-col sm:flex-row sm:items-center justify-between gap-4">
        <div>
          <h1 className="text-2xl font-bold text-gray-900 tracking-tight">Revenue / Subscription</h1>
          <p className="text-gray-500 text-sm mt-1">Unlock more power, automation and AI tools for your clothing business.</p>
        </div>
        <div className="flex items-center gap-3">
          <Button
            variant="outline"
            onClick={() => setActiveTab('billing')}
            className={clsx(
              "flex items-center gap-2",
              activeTab === 'billing' && "border-brand-800 text-brand-800 bg-brand-50"
            )}
          >
            <Receipt className="w-4 h-4" />
            Manage Billing & Invoices
          </Button>
        </div>
      </div>

      {/* Active Subscription Summary Bar */}
      <div className="bg-gradient-to-r from-gray-900 via-brand-950 to-brand-900 text-white rounded-2xl p-5 shadow-sm flex flex-col md:flex-row md:items-center justify-between gap-4">
        <div className="flex items-center gap-4">
          <div className="w-12 h-12 rounded-xl bg-white/10 flex items-center justify-center backdrop-blur-xs text-amber-400">
            {currentTier === 'Annual' ? <Zap className="w-7 h-7 text-amber-400" /> : currentTier === 'Premium' ? <Crown className="w-7 h-7 text-amber-400" /> : <Gift className="w-7 h-7 text-brand-300" />}
          </div>
          <div>
            <div className="flex items-center gap-2">
              <span className="text-xs uppercase tracking-wider text-brand-200 font-semibold">Active Plan</span>
              <span className="text-xs px-2 py-0.5 rounded-full bg-emerald-500/20 text-emerald-300 border border-emerald-500/30 font-medium">
                Active
              </span>
            </div>
            <h2 className="text-xl font-bold text-white tracking-tight">{currentTier} Plan</h2>
            {subData.subscriptionExpiresAt ? (
              <p className="text-xs text-gray-300 flex items-center gap-1.5 mt-0.5">
                <Clock className="w-3.5 h-3.5 text-gray-400" />
                Renews on {new Date(subData.subscriptionExpiresAt).toLocaleDateString()}
              </p>
            ) : (
              <p className="text-xs text-gray-300 mt-0.5">Free tier with essential clothing inventory tools</p>
            )}
          </div>
        </div>
      </div>

      {/* Navigation Tabs */}
      <div className="flex border-b border-gray-200">
        <button
          onClick={() => setActiveTab('plans')}
          className={clsx(
            "px-6 py-3 text-sm font-semibold border-b-2 transition-all cursor-pointer flex items-center gap-2",
            activeTab === 'plans'
              ? "border-brand-800 text-brand-800 bg-brand-50/40"
              : "border-transparent text-gray-500 hover:text-gray-900 hover:border-gray-300"
          )}
        >
          <Crown className="w-4 h-4" />
          Subscription Plans
        </button>

        <button
          onClick={() => setActiveTab('billing')}
          className={clsx(
            "px-6 py-3 text-sm font-semibold border-b-2 transition-all cursor-pointer flex items-center gap-2",
            activeTab === 'billing'
              ? "border-brand-800 text-brand-800 bg-brand-50/40"
              : "border-transparent text-gray-500 hover:text-gray-900 hover:border-gray-300"
          )}
        >
          <Receipt className="w-4 h-4" />
          Billing History & Invoices
        </button>
      </div>

      {/* Error / Success Feedback */}
      {checkoutError && (
        <div className="flex items-start justify-between gap-3 p-4 rounded-xl bg-red-50 border border-red-200 text-red-800 text-sm">
          <div className="flex items-start gap-2.5">
            <AlertCircle className="w-5 h-5 text-red-600 shrink-0 mt-0.5" />
            <span>{checkoutError}</span>
          </div>
          <button
            onClick={() => setCheckoutError(null)}
            className="text-red-500 hover:text-red-700 cursor-pointer p-0.5"
            aria-label="Dismiss error"
          >
            <X className="w-4 h-4" />
          </button>
        </div>
      )}

      {checkoutSuccessMessage && (
        <div className="flex items-start justify-between gap-3 p-4 rounded-xl bg-emerald-50 border border-emerald-200 text-emerald-800 text-sm">
          <div className="flex items-start gap-2.5">
            <CheckCircle2 className="w-5 h-5 text-emerald-600 shrink-0 mt-0.5" />
            <span>{checkoutSuccessMessage}</span>
          </div>
          <button
            onClick={() => setCheckoutSuccessMessage(null)}
            className="text-emerald-600 hover:text-emerald-800 cursor-pointer p-0.5"
            aria-label="Dismiss message"
          >
            <X className="w-4 h-4" />
          </button>
        </div>
      )}

      {/* TAB 1: SUBSCRIPTION PLANS */}
      {activeTab === 'plans' && (
        <div className="space-y-8">
          <div className="grid grid-cols-1 md:grid-cols-3 gap-6">
            {plans.map((plan) => {
              const isCurrent = currentTier.toLowerCase() === plan.name.toLowerCase();
              const isThisLoading =
                (plan.chargePeriod !== null && loadingChargePeriod === plan.chargePeriod) ||
                (plan.name === 'Free' && loadingChargePeriod === 'FREE');

              return (
                <Card
                  key={plan.name}
                  className={clsx(
                    "relative border-2 transition-all hover:shadow-lg flex flex-col justify-between",
                    isCurrent
                      ? "border-emerald-500 bg-emerald-50/10 shadow-md ring-2 ring-emerald-500/20"
                      : plan.isPopular
                        ? "border-brand-800 shadow-md"
                        : "border-gray-200"
                  )}
                >
                  {isCurrent && (
                    <div className="absolute -top-3 left-1/2 -translate-x-1/2 z-10">
                      <span className="bg-emerald-600 text-white text-[10px] font-bold px-3 py-1 rounded-full uppercase tracking-wider shadow-xs flex items-center gap-1">
                        <Check className="w-3 h-3 stroke-[3]" /> Active Plan
                      </span>
                    </div>
                  )}

                  {!isCurrent && plan.isPopular && (
                    <div className="absolute -top-3 left-1/2 -translate-x-1/2 z-10">
                      <span className="bg-orange-500 text-white text-[10px] font-bold px-3 py-1 rounded-full uppercase tracking-wider shadow-xs">
                        Most Popular
                      </span>
                    </div>
                  )}

                  {!isCurrent && plan.badge && (
                    <div className="absolute -top-3 left-1/2 -translate-x-1/2 z-10">
                      <span className="bg-red-500 text-white text-[10px] font-bold px-3 py-1 rounded-full uppercase tracking-wider shadow-xs">
                        {plan.badge}
                      </span>
                    </div>
                  )}

                  <CardContent className="pt-8 pb-6 flex flex-col h-full">
                    <div className="mb-4">
                      <div className="w-12 h-12 bg-gray-50 rounded-xl flex items-center justify-center mb-3 border border-gray-100">
                        {plan.icon}
                      </div>
                      <h3 className="text-lg font-bold text-gray-900">{plan.name}</h3>
                      <p className="text-xs text-gray-500 mt-1">{plan.description}</p>
                    </div>

                    <div className="mb-6">
                      <span className="text-2xl font-bold text-gray-900">{plan.priceFormatted}</span>
                      <span className="text-sm text-gray-500 ml-1">{plan.period}</span>
                      {plan.subPrice && (
                        <p className="text-xs text-emerald-600 font-medium mt-1">{plan.subPrice}</p>
                      )}
                    </div>

                    <ul className="space-y-3 mb-8 flex-1">
                      {plan.features.map((feature) => (
                        <li key={feature} className="flex items-start gap-2 text-sm text-gray-600">
                          <Check className="w-4 h-4 text-brand-800 mt-0.5 shrink-0" />
                          <span>{feature}</span>
                        </li>
                      ))}
                    </ul>

                    {isCurrent ? (
                      <Button
                        variant="outline"
                        className="w-full bg-emerald-50 border-emerald-300 text-emerald-800 font-semibold cursor-default"
                        disabled
                      >
                        ✓ Current Active Plan
                      </Button>
                    ) : (
                      <Button
                        variant={plan.isPopular ? 'primary' : 'outline'}
                        className="w-full font-semibold cursor-pointer flex items-center justify-center gap-2"
                        disabled={loadingChargePeriod !== null}
                        onClick={() => {
                          if (plan.chargePeriod) {
                            handleKelviqCheckout(plan.chargePeriod);
                          } else {
                            handleSwitchToFree();
                          }
                        }}
                      >
                        {isThisLoading ? (
                          <>
                            <Loader2 className="w-4 h-4 animate-spin" />
                            {plan.chargePeriod ? 'Opening Checkout...' : 'Updating Plan...'}
                          </>
                        ) : (
                          plan.cta
                        )}
                      </Button>
                    )}
                  </CardContent>
                </Card>
              );
            })}
          </div>

          {/* CTA Banner */}
          <div className="bg-brand-900 rounded-2xl p-8 flex flex-col md:flex-row items-center justify-between gap-6 overflow-hidden relative shadow-lg">
            <div className="absolute right-0 top-0 w-80 h-full opacity-20 pointer-events-none">
              <img
                src="https://images.unsplash.com/photo-1441986300917-64674bd600d8?auto=format&fit=crop&w=600&q=80"
                alt=""
                className="w-full h-full object-cover"
              />
            </div>
            <div className="z-10">
              <div className="flex items-center gap-3 mb-2">
                <div className="w-10 h-10 bg-brand-800 rounded-xl flex items-center justify-center">
                  <Crown className="w-5 h-5 text-amber-400" />
                </div>
                <h3 className="text-xl font-bold text-white">Take Your Clothing Business to the Next Level</h3>
              </div>
              <p className="text-brand-200 text-sm max-w-xl">
                Get full access to AI assistant, automated re-ordering recommendations, multi-currency support, and unlimited product listings.
              </p>
            </div>
            <Button
              variant="white"
              disabled={loadingChargePeriod !== null}
              onClick={() => {
                if (currentTier === 'Free') {
                  handleKelviqCheckout('MONTHLY');
                } else {
                  setActiveTab('billing');
                }
              }}
              className="z-10 bg-white text-gray-900 hover:bg-gray-100 shrink-0 px-8 py-3 font-bold cursor-pointer shadow-md text-sm flex items-center gap-2"
            >
              {currentTier === 'Free' && loadingChargePeriod === 'MONTHLY' ? (
                <>
                  <Loader2 className="w-4 h-4 animate-spin" />
                  Opening Checkout...
                </>
              ) : currentTier === 'Free' ? (
                'Upgrade to Premium Now'
              ) : (
                'Manage Subscription'
              )}
            </Button>
          </div>
        </div>
      )}

      {/* TAB 2: BILLING HISTORY & INVOICES */}
      {activeTab === 'billing' && (
        <div className="space-y-6">
          <Card>
            <div className="p-6 border-b border-gray-100 flex flex-col sm:flex-row sm:items-center justify-between gap-4">
              <div>
                <h3 className="text-base font-bold text-gray-900">Payment History & Tax Invoices</h3>
                <p className="text-xs text-gray-500 mt-0.5">Download or review receipts for your accounting and business tax records.</p>
              </div>
              <Button
                variant="outline"
                onClick={fetchSubscription}
                className="text-xs py-1.5 gap-1.5 self-start sm:self-auto cursor-pointer"
              >
                Refresh Records
              </Button>
            </div>

            <CardContent className="p-0">
              <div className="overflow-x-auto">
                <table className="w-full text-sm text-left">
                  <thead className="bg-gray-50 text-gray-500 text-xs uppercase font-semibold">
                    <tr>
                      <th className="px-6 py-3.5">Invoice ID</th>
                      <th className="px-6 py-3.5">Description</th>
                      <th className="px-6 py-3.5">Date</th>
                      <th className="px-6 py-3.5">Payment Method</th>
                      <th className="px-6 py-3.5 text-right">Amount</th>
                      <th className="px-6 py-3.5 text-center">Status</th>
                      <th className="px-6 py-3.5 text-center">Action</th>
                    </tr>
                  </thead>
                  <tbody className="divide-y divide-gray-100">
                    {subData.billingHistory && subData.billingHistory.length > 0 ? (
                      subData.billingHistory.map((rec, idx) => (
                        <tr key={rec.invoiceId || idx} className="hover:bg-gray-50/50 transition-colors">
                          <td className="px-6 py-4 font-mono text-xs font-semibold text-gray-900">
                            {rec.invoiceId}
                          </td>
                          <td className="px-6 py-4 font-medium text-gray-900">
                            {rec.planName}
                          </td>
                          <td className="px-6 py-4 text-gray-500 text-xs">
                            {new Date(rec.date).toLocaleDateString()} {new Date(rec.date).toLocaleTimeString([], { hour: '2-digit', minute: '2-digit' })}
                          </td>
                          <td className="px-6 py-4 text-gray-600 text-xs">
                            <span className="inline-flex items-center gap-1 bg-gray-100 px-2 py-0.5 rounded font-medium">
                              <Wallet className="w-3 h-3 text-gray-500" />
                              {rec.paymentMethod}
                            </span>
                          </td>
                          <td className="px-6 py-4 text-right font-bold text-gray-900">
                            {formatAmount(rec)}
                          </td>
                          <td className="px-6 py-4 text-center">
                            <span className="inline-flex items-center gap-1 bg-emerald-50 text-emerald-700 border border-emerald-200 text-xs px-2 py-0.5 rounded-full font-semibold">
                              <CheckCircle2 className="w-3 h-3" />
                              {rec.status}
                            </span>
                          </td>
                          <td className="px-6 py-4 text-center">
                            <button
                              onClick={() => {
                                setSelectedReceipt(rec);
                                setReceiptModalOpen(true);
                              }}
                              className="text-xs text-brand-800 hover:text-brand-900 font-semibold underline cursor-pointer"
                            >
                              View Receipt
                            </button>
                          </td>
                        </tr>
                      ))
                    ) : (
                      <tr>
                        <td colSpan={7} className="px-6 py-12 text-center text-gray-400">
                          <Receipt className="w-8 h-8 mx-auto mb-2 text-gray-300 stroke-[1.5]" />
                          <p className="text-sm font-medium text-gray-600">No payment history yet.</p>
                          <p className="text-xs text-gray-400 mt-0.5">When you upgrade your plan, your invoices will appear here.</p>
                        </td>
                      </tr>
                    )}
                  </tbody>
                </table>
              </div>
            </CardContent>
          </Card>
        </div>
      )}

      {/* RECEIPT / INVOICE VIEW MODAL */}
      {receiptModalOpen && selectedReceipt && (
        <div className="fixed inset-0 bg-black/50 backdrop-blur-xs flex items-center justify-center z-50 p-4">
          <div className="bg-white rounded-3xl max-w-md w-full overflow-hidden shadow-2xl border border-gray-100 p-6 space-y-5">
            <div className="flex items-center justify-between border-b border-gray-100 pb-4">
              <div>
                <h4 className="text-lg font-bold text-gray-900">Official Payment Receipt</h4>
                <p className="text-xs text-gray-500 font-mono mt-0.5">{selectedReceipt.invoiceId}</p>
              </div>
              <button
                onClick={() => setReceiptModalOpen(false)}
                className="p-1 hover:bg-gray-100 rounded-lg text-gray-400 hover:text-gray-700 cursor-pointer"
              >
                <X className="w-5 h-5" />
              </button>
            </div>

            <div className="space-y-3 text-xs">
              <div className="flex justify-between py-1 border-b border-gray-50">
                <span className="text-gray-500">Billed To</span>
                <span className="font-semibold text-gray-900">{user?.name || 'Store Owner'} ({user?.email})</span>
              </div>
              <div className="flex justify-between py-1 border-b border-gray-50">
                <span className="text-gray-500">Date & Time</span>
                <span className="font-semibold text-gray-900">{new Date(selectedReceipt.date).toLocaleString()}</span>
              </div>
              <div className="flex justify-between py-1 border-b border-gray-50">
                <span className="text-gray-500">Item Purchased</span>
                <span className="font-semibold text-gray-900">{selectedReceipt.planName}</span>
              </div>
              <div className="flex justify-between py-1 border-b border-gray-50">
                <span className="text-gray-500">Payment Channel</span>
                <span className="font-semibold text-gray-900">{selectedReceipt.paymentMethod}</span>
              </div>
              <div className="flex justify-between py-2 text-sm font-bold border-t border-gray-200 mt-2">
                <span>Total Paid</span>
                <span className="text-brand-800">{formatAmount(selectedReceipt)}</span>
              </div>
            </div>

            <div className="flex gap-2 pt-2">
              <Button
                variant="outline"
                onClick={() => window.print()}
                className="w-full text-xs font-semibold gap-1.5 cursor-pointer"
              >
                <Printer className="w-4 h-4" />
                Print Receipt
              </Button>
              <Button
                variant="primary"
                onClick={() => setReceiptModalOpen(false)}
                className="w-full text-xs font-semibold cursor-pointer"
              >
                Close
              </Button>
            </div>
          </div>
        </div>
      )}

      {/* Legal Footer Links for Billing & Checkout Compliance */}
      <div className="pt-4 border-t border-gray-200 flex flex-col sm:flex-row items-center justify-between gap-3 text-xs text-gray-500">
        <span>Payments and subscriptions are securely processed via Kelviq.</span>
        <div className="flex flex-wrap items-center gap-4 font-medium">
          <Link to="/terms" className="text-brand-800 hover:underline">
            Terms &amp; Conditions
          </Link>
          <Link to="/privacy" className="text-brand-800 hover:underline">
            Privacy Policy
          </Link>
          <Link to="/refund" className="text-brand-800 hover:underline">
            Refund Policy
          </Link>
        </div>
      </div>
    </div>
  );
}
