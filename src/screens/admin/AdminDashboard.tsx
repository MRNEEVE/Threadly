import { useCallback, useEffect, useMemo, useState } from 'react';
import { Link, useNavigate } from 'react-router-dom';
import {
  Activity,
  ArrowLeft,
  ArrowUpRight,
  BarChart3,
  Crown,
  DollarSign,
  Download,
  FileSpreadsheet,
  LayoutDashboard,
  Loader2,
  Menu,
  RefreshCw,
  Search,
  ShieldCheck,
  ShieldAlert,
  AlertTriangle,
  Ban,
  CheckCircle2,
  XCircle,
  Store,
  TrendingDown,
  TrendingUp,
  Users,
  X,
  Receipt,
} from 'lucide-react';
import {
  ResponsiveContainer,
  BarChart,
  Bar,
  AreaChart,
  Area,
  XAxis,
  YAxis,
  CartesianGrid,
  Tooltip,
} from 'recharts';
import clsx from 'clsx';
import Logo from '../../components/ui/Logo';
import { useAuth } from '../../context/AuthContext';
import { authFetch } from '../../utils/api';

type AdminTab = 'dashboard' | 'users' | 'alerts' | 'transactions' | 'reports';

interface AdminKpis {
  totalUsers: number;
  usersLast7d: number;
  usersPrev7d: number;
  userGrowthPercent: number;
  activeUsers7d: number;
  activeUsers30d: number;
  activeGrowthPercent: number;
  premiumUsers: number;
  premiumMonthlyCount: number;
  annualCount: number;
  freeCount: number;
  premiumConversionRate: number;
  premiumGrowthPercent: number;
  totalRevenueUsd: number;
  totalRevenuePkr: number;
  usdLast7d: number;
  revenueGrowthPercent: number;
  estimatedMrrUsd: number;
  totalTransactions: number;
  openAlertsCount?: number;
}

interface RecapPoint {
  label: string;
  date?: string;
  revenue: number;
  pkrRevenue?: number;
  transactions: number;
  signups: number;
}

interface AdminTransaction {
  id: string;
  invoiceId: string;
  userId: string;
  userName: string;
  storeName: string;
  email: string;
  plan: string;
  paymentMethod: string;
  status: 'Completed' | 'Pending' | 'Cancelled';
  currency: string;
  amount: number;
  date: string;
}

interface AdminUserRow {
  _id: string;
  name: string;
  email: string;
  storeName: string;
  businessType: string;
  city: string;
  subscriptionTier: string;
  subscriptionExpiresAt: string | null;
  productCount: number;
  salesCount: number;
  role: string;
  isAdmin?: boolean;
  isSuspended?: boolean;
  suspendedReason?: string;
  suspendedAt?: string | null;
  warningCount?: number;
  alertCount?: number;
  openAlertCount?: number;
  lastActiveAt: string;
  createdAt: string;
}

interface SecurityAlertRow {
  _id: string;
  user: {
    _id: string;
    name: string;
    email: string;
    role?: string;
    isSuspended?: boolean;
    suspendedReason?: string;
    warningCount?: number;
  } | null;
  business: {
    _id: string;
    businessName?: string;
    city?: string;
  } | null;
  type: 'UNREALISTIC_PRICE' | 'DUPLICATE_PRODUCT' | 'BULK_SPAM' | 'FAILED_LOGIN_SPIKE' | 'UNUSUAL_TRANSACTION';
  severity: 'low' | 'medium' | 'high';
  title: string;
  details: Record<string, unknown> | string;
  status: 'open' | 'reviewed' | 'dismissed';
  createdAt: string;
}

interface OverviewResponse {
  kpis: AdminKpis;
  weeklyRecap: RecapPoint[];
  eightWeekRecap: RecapPoint[];
  planBreakdown: Array<{ name: string; count: number }>;
  recentTransactions: AdminTransaction[];
  users: AdminUserRow[];
  generatedAt: string;
}

function formatMoney(amount: number, currency: string) {
  if (currency === 'USD') {
    return `$${amount.toLocaleString('en-US', {
      minimumFractionDigits: 2,
      maximumFractionDigits: 2,
    })}`;
  }
  return `Rs. ${amount.toLocaleString('en-US')}`;
}

function formatDate(iso: string) {
  try {
    return new Date(iso).toLocaleDateString('en-US', {
      month: 'short',
      day: 'numeric',
      year: 'numeric',
    });
  } catch {
    return '—';
  }
}

function TrendBadge({ value, suffix = '%' }: { value: number; suffix?: string }) {
  const isPositive = value >= 0;
  return (
    <span
      className={clsx(
        'inline-flex items-center gap-1 px-2 py-0.5 rounded-full text-[11px] font-bold border',
        isPositive
          ? 'bg-emerald-50 text-emerald-700 border-emerald-200 dark:bg-emerald-950/50 dark:text-emerald-300 dark:border-emerald-800'
          : 'bg-rose-50 text-rose-700 border-rose-200 dark:bg-rose-950/50 dark:text-rose-300 dark:border-rose-800'
      )}
    >
      {isPositive ? <TrendingUp className="w-3 h-3" /> : <TrendingDown className="w-3 h-3" />}
      {isPositive ? `+${value}${suffix}` : `${value}${suffix}`}
    </span>
  );
}

function StatusBadge({ status }: { status: AdminTransaction['status'] }) {
  return (
    <span
      className={clsx(
        'inline-flex items-center px-2.5 py-0.5 rounded-full text-[11px] font-semibold border',
        status === 'Completed' &&
          'bg-emerald-50 text-emerald-700 border-emerald-200 dark:bg-emerald-950/50 dark:text-emerald-300 dark:border-emerald-800',
        status === 'Pending' &&
          'bg-amber-50 text-amber-700 border-amber-200 dark:bg-amber-950/50 dark:text-amber-300 dark:border-amber-800',
        status === 'Cancelled' &&
          'bg-rose-50 text-rose-700 border-rose-200 dark:bg-rose-950/50 dark:text-rose-300 dark:border-rose-800'
      )}
    >
      {status}
    </span>
  );
}

function TierBadge({ tier }: { tier: string }) {
  const isPaid = tier === 'Premium' || tier === 'Annual' || tier === 'Pro' || tier === 'Enterprise';
  return (
    <span
      className={clsx(
        'inline-flex items-center gap-1 px-2.5 py-0.5 rounded-full text-[11px] font-semibold border',
        tier === 'Annual' &&
          'bg-amber-50 text-amber-800 border-amber-200 dark:bg-amber-950/50 dark:text-amber-300 dark:border-amber-800',
        tier === 'Premium' &&
          'bg-[#1A3A2A]/10 text-[#1A3A2A] border-[#1A3A2A]/25 dark:bg-emerald-950/60 dark:text-emerald-300 dark:border-emerald-800',
        !isPaid &&
          'bg-gray-100 text-gray-700 border-gray-200 dark:bg-slate-800 dark:text-slate-300 dark:border-slate-700'
      )}
    >
      {isPaid && <Crown className="w-3 h-3" />}
      {tier || 'Free'}
    </span>
  );
}

function downloadCsv(filename: string, headers: string[], rows: Array<Array<string | number>>) {
  const escapeCell = (val: string | number) => {
    const str = String(val ?? '');
    if (str.includes(',') || str.includes('"') || str.includes('\n')) {
      return `"${str.replace(/"/g, '""')}"`;
    }
    return str;
  };
  const csv = [headers.map(escapeCell).join(','), ...rows.map((r) => r.map(escapeCell).join(','))].join('\n');
  const blob = new Blob([csv], { type: 'text/csv;charset=utf-8;' });
  const url = URL.createObjectURL(blob);
  const link = document.createElement('a');
  link.href = url;
  link.download = filename;
  link.click();
  URL.revokeObjectURL(url);
}

export default function AdminDashboard() {
  const { user } = useAuth();
  const navigate = useNavigate();

  const [activeTab, setActiveTab] = useState<AdminTab>('dashboard');
  const [mobileMenuOpen, setMobileMenuOpen] = useState(false);
  const [chartRange, setChartRange] = useState<'7d' | '8w'>('7d');

  const [overview, setOverview] = useState<OverviewResponse | null>(null);
  const [allUsers, setAllUsers] = useState<AdminUserRow[]>([]);
  const [alerts, setAlerts] = useState<SecurityAlertRow[]>([]);
  const [openAlertCount, setOpenAlertCount] = useState(0);
  const [alertSeverityFilter, setAlertSeverityFilter] = useState<'all' | 'high' | 'medium' | 'low'>('all');
  const [alertStatusFilter, setAlertStatusFilter] = useState<'all' | 'open' | 'reviewed' | 'dismissed'>('all');
  const [alertBusyId, setAlertBusyId] = useState<string | null>(null);
  const [suspendTarget, setSuspendTarget] = useState<{ id: string; email: string; name: string; currentlySuspended: boolean } | null>(null);
  const [suspendReasonInput, setSuspendReasonInput] = useState('');
  const [suspendSaving, setSuspendSaving] = useState(false);
  const [actionToast, setActionToast] = useState<string | null>(null);
  const [loading, setLoading] = useState(true);
  const [refreshing, setRefreshing] = useState(false);
  const [error, setError] = useState<string | null>(null);

  const [txSearch, setTxSearch] = useState('');
  const [txStatusFilter, setTxStatusFilter] = useState<'ALL' | 'Completed' | 'Pending' | 'Cancelled'>('ALL');
  const [userSearch, setUserSearch] = useState('');
  const [userTierFilter, setUserTierFilter] = useState<'ALL' | 'Free' | 'Premium' | 'Annual'>('ALL');

  const fetchAlerts = useCallback(async () => {
    try {
      const params = new URLSearchParams({ limit: '50' });
      if (alertSeverityFilter !== 'all') params.append('severity', alertSeverityFilter);
      if (alertStatusFilter !== 'all') params.append('status', alertStatusFilter);
      const res = await authFetch(`/api/admin/alerts?${params.toString()}`);
      if (res.ok) {
        const json = await res.json();
        setAlerts(json.alerts || []);
        setOpenAlertCount(Number(json.openAlertCount ?? 0));
      }
    } catch {
      // non-fatal; handled by overview banner if API unreachable
    }
  }, [alertSeverityFilter, alertStatusFilter]);

  const fetchAdminData = useCallback(
    async (isManualRefresh = false) => {
      if (isManualRefresh) {
        setRefreshing(true);
      }
      setError(null);

      try {
        const [overviewRes, usersRes, alertsRes] = await Promise.all([
          authFetch('/api/admin/overview'),
          authFetch('/api/admin/users'),
          authFetch(
            `/api/admin/alerts?limit=50${alertSeverityFilter !== 'all' ? `&severity=${alertSeverityFilter}` : ''}${alertStatusFilter !== 'all' ? `&status=${alertStatusFilter}` : ''}`
          ),
        ]);

        if (overviewRes.status === 403 || usersRes.status === 403) {
          navigate('/dashboard', { replace: true });
          return;
        }

        if (overviewRes.status === 401) {
          navigate('/login', { replace: true });
          return;
        }

        if (!overviewRes.ok) {
          const errBody = await overviewRes.json().catch(() => ({}));
          throw new Error(errBody?.message || 'Failed to load platform analytics.');
        }

        const overviewJson: OverviewResponse = await overviewRes.json();
        setOverview(overviewJson);
        setOpenAlertCount(Number(overviewJson.kpis?.openAlertsCount ?? 0));

        if (usersRes.ok) {
          const usersJson = await usersRes.json();
          setAllUsers(usersJson.users || overviewJson.users || []);
        } else {
          setAllUsers(overviewJson.users || []);
        }

        if (alertsRes.ok) {
          const alertsJson = await alertsRes.json();
          setAlerts(alertsJson.alerts || []);
          setOpenAlertCount(Number(alertsJson.openAlertCount ?? overviewJson.kpis?.openAlertsCount ?? 0));
        }
      } catch (err) {
        const message = err instanceof Error ? err.message : 'Unable to fetch admin dashboard data.';
        setError(message);
      } finally {
        setLoading(false);
        setRefreshing(false);
      }
    },
    [navigate, alertSeverityFilter, alertStatusFilter]
  );

  const handleUpdateAlertStatus = async (alertId: string, status: 'reviewed' | 'dismissed') => {
    setAlertBusyId(alertId);
    try {
      const res = await authFetch(`/api/admin/alerts/${alertId}`, {
        method: 'PATCH',
        body: JSON.stringify({ status }),
      });
      const json = await res.json().catch(() => ({}));
      if (res.ok) {
        setAlerts((prev) =>
          prev.map((a) => (a._id === alertId ? { ...a, status } : a))
        );
        if (typeof json.openAlertCount === 'number') {
          setOpenAlertCount(json.openAlertCount);
        }
        setActionToast(`Alert marked as ${status}.`);
        await fetchAlerts();
      } else {
        setError(json.message || 'Failed to update alert');
      }
    } finally {
      setAlertBusyId(null);
    }
  };

  const handleConfirmSuspendToggle = async (e: React.FormEvent) => {
    e.preventDefault();
    if (!suspendTarget) return;
    setSuspendSaving(true);
    try {
      const nextSuspended = !suspendTarget.currentlySuspended;
      const res = await authFetch(`/api/admin/users/${suspendTarget.id}/suspend`, {
        method: 'PATCH',
        body: JSON.stringify({
          isSuspended: nextSuspended,
          reason: suspendReasonInput.trim(),
        }),
      });
      const json = await res.json().catch(() => ({}));
      if (!res.ok) {
        setError(json.message || 'Failed to update suspension status');
      } else {
        setActionToast(json.message || 'User status updated.');
        setSuspendTarget(null);
        setSuspendReasonInput('');
        await fetchAdminData(true);
      }
    } finally {
      setSuspendSaving(false);
    }
  };

  useEffect(() => {
    let active = true;
    const loadInitial = async () => {
      if (!active) return;
      await fetchAdminData(false);
    };
    loadInitial();
    return () => {
      active = false;
    };
  }, [fetchAdminData]);

  const filteredTransactions = useMemo(() => {
    const list = overview?.recentTransactions || [];
    const q = txSearch.trim().toLowerCase();
    return list.filter((tx) => {
      if (txStatusFilter !== 'ALL' && tx.status !== txStatusFilter) return false;
      if (!q) return true;
      return (
        tx.storeName.toLowerCase().includes(q) ||
        tx.userName.toLowerCase().includes(q) ||
        tx.email.toLowerCase().includes(q) ||
        tx.plan.toLowerCase().includes(q) ||
        tx.invoiceId.toLowerCase().includes(q)
      );
    });
  }, [overview?.recentTransactions, txSearch, txStatusFilter]);

  const filteredUsers = useMemo(() => {
    const source = allUsers.length > 0 ? allUsers : overview?.users || [];
    const q = userSearch.trim().toLowerCase();
    return source.filter((u) => {
      if (userTierFilter !== 'ALL' && u.subscriptionTier !== userTierFilter) return false;
      if (!q) return true;
      return (
        u.name.toLowerCase().includes(q) ||
        u.email.toLowerCase().includes(q) ||
        u.storeName.toLowerCase().includes(q) ||
        u.city.toLowerCase().includes(q)
      );
    });
  }, [allUsers, overview?.users, userSearch, userTierFilter]);

  const navItems: Array<{ id: AdminTab; label: string; icon: typeof LayoutDashboard; badge?: number }> = [
    { id: 'dashboard', label: 'Dashboard', icon: LayoutDashboard },
    { id: 'alerts', label: 'Security Alerts', icon: ShieldAlert, badge: openAlertCount },
    { id: 'users', label: 'Users', icon: Users },
    { id: 'transactions', label: 'Transactions', icon: Receipt },
    { id: 'reports', label: 'Revenue & Reports', icon: BarChart3 },
  ];

  const chartData = chartRange === '7d' ? overview?.weeklyRecap || [] : overview?.eightWeekRecap || [];
  const kpis = overview?.kpis;

  const sidebarContent = (
    <div className="flex flex-col h-full bg-[#1A3A2A] text-white">
      {/* Brand Header */}
      <div className="p-6 flex items-center justify-between border-b border-white/10">
        <div className="flex items-center gap-3">
          <div className="w-10 h-10 rounded-xl bg-white/10 border border-white/15 flex items-center justify-center">
            <Logo className="w-6 h-6 text-emerald-300" />
          </div>
          <div>
            <h1 className="font-bold text-lg tracking-tight leading-none text-white">Threadly</h1>
            <span className="inline-flex items-center gap-1 text-[10px] font-semibold uppercase tracking-widest text-emerald-300 mt-1">
              <ShieldCheck className="w-3 h-3" />
              Super Admin
            </span>
          </div>
        </div>
        <button
          type="button"
          onClick={() => setMobileMenuOpen(false)}
          className="lg:hidden p-1.5 rounded-lg text-white/70 hover:bg-white/10 hover:text-white"
        >
          <X className="w-5 h-5" />
        </button>
      </div>

      {/* Nav Links */}
      <nav className="flex-1 px-4 py-5 space-y-1.5 overflow-y-auto">
        {navItems.map((item) => {
          const Icon = item.icon;
          const active = activeTab === item.id;
          return (
            <button
              key={item.id}
              type="button"
              onClick={() => {
                setActiveTab(item.id);
                setMobileMenuOpen(false);
              }}
              className={clsx(
                'w-full flex items-center gap-3 px-3.5 py-2.5 rounded-xl text-sm font-medium transition-all cursor-pointer text-left',
                active
                  ? 'bg-white text-[#1A3A2A] font-bold shadow-sm'
                  : 'text-emerald-100/80 hover:bg-white/10 hover:text-white'
              )}
            >
              <Icon className="w-4 h-4 shrink-0" />
              <span className="flex-1">{item.label}</span>
              {typeof item.badge === 'number' && item.badge > 0 && (
                <span
                  className={clsx(
                    'px-1.5 py-0.5 rounded-full text-[10px] font-bold',
                    active ? 'bg-rose-600 text-white' : 'bg-rose-500 text-white'
                  )}
                >
                  {item.badge}
                </span>
              )}
            </button>
          );
        })}
      </nav>

      {/* Bottom Action */}
      <div className="p-4 border-t border-white/10 space-y-3">
        <div className="rounded-xl bg-white/10 p-3 text-xs space-y-1">
          <p className="font-semibold text-white truncate">{user?.name || 'Platform Admin'}</p>
          <p className="text-emerald-200/80 truncate">{user?.email}</p>
        </div>

        <Link
          to="/dashboard"
          className="w-full flex items-center justify-center gap-2 px-3.5 py-2.5 rounded-xl bg-[#1E3F2E] hover:bg-emerald-900 border border-white/15 text-xs font-bold text-white transition-colors"
        >
          <ArrowLeft className="w-4 h-4" />
          Back to Store App
        </Link>
      </div>
    </div>
  );

  return (
    <div className="flex min-h-screen w-full bg-[#F6F8F7] dark:bg-slate-950 text-gray-900 dark:text-slate-100">
      {/* Desktop Sidebar */}
      <aside className="hidden lg:block w-[260px] shrink-0 sticky top-0 h-screen border-r border-[#162B1F]">
        {sidebarContent}
      </aside>

      {/* Mobile Sidebar Drawer */}
      {mobileMenuOpen && (
        <div className="fixed inset-0 z-50 lg:hidden flex">
          <div className="fixed inset-0 bg-black/50" onClick={() => setMobileMenuOpen(false)} />
          <div className="relative w-[260px] max-w-[85vw] h-full z-10">{sidebarContent}</div>
        </div>
      )}

      {/* Main Content Area */}
      <div className="flex-1 flex flex-col min-w-0">
        {/* Top Bar */}
        <header className="sticky top-0 z-20 h-16 bg-white/95 dark:bg-slate-900/95 backdrop-blur-md border-b border-gray-200 dark:border-slate-800 px-4 sm:px-8 flex items-center justify-between gap-4">
          <div className="flex items-center gap-3">
            <button
              type="button"
              onClick={() => setMobileMenuOpen(true)}
              className="lg:hidden p-2 rounded-lg text-gray-600 dark:text-slate-300 hover:bg-gray-100 dark:hover:bg-slate-800"
              aria-label="Open admin navigation"
            >
              <Menu className="w-5 h-5" />
            </button>
            <div>
              <h2 className="text-base sm:text-lg font-bold text-gray-900 dark:text-white tracking-tight">
                {navItems.find((n) => n.id === activeTab)?.label || 'Super Admin'}
              </h2>
              <p className="text-[11px] text-gray-500 dark:text-slate-400 hidden sm:block">
                Live platform metrics from MongoDB • usethreadly.com
              </p>
            </div>
          </div>

          <div className="flex items-center gap-2.5">
            {openAlertCount > 0 && activeTab !== 'alerts' && (
              <button
                type="button"
                onClick={() => setActiveTab('alerts')}
                className="inline-flex items-center gap-1.5 px-3 py-1.5 rounded-xl bg-amber-50 dark:bg-amber-950/60 border border-amber-300 dark:border-amber-700 text-amber-800 dark:text-amber-300 text-xs font-bold hover:bg-amber-100 transition-colors cursor-pointer"
              >
                <ShieldAlert className="w-3.5 h-3.5 text-amber-600" />
                {openAlertCount} Open Alert{openAlertCount === 1 ? '' : 's'}
              </button>
            )}
            <button
              type="button"
              onClick={() => fetchAdminData(true)}
              disabled={refreshing || loading}
              className="inline-flex items-center gap-1.5 px-3 py-1.5 rounded-xl border border-gray-200 dark:border-slate-700 bg-white dark:bg-slate-800 hover:bg-gray-50 dark:hover:bg-slate-700 text-xs font-semibold text-gray-700 dark:text-slate-200 transition-colors cursor-pointer disabled:opacity-60"
            >
              <RefreshCw className={clsx('w-3.5 h-3.5', refreshing && 'animate-spin')} />
              Refresh
            </button>
            <Link
              to="/dashboard"
              className="hidden sm:inline-flex items-center gap-1.5 px-3.5 py-1.5 rounded-xl bg-[#1A3A2A] hover:bg-[#1E3F2E] text-white text-xs font-semibold transition-colors"
            >
              <Store className="w-3.5 h-3.5" />
              Store App
            </Link>
          </div>
        </header>

        <main className="flex-1 p-4 sm:p-8 max-w-7xl w-full mx-auto space-y-6">
          {actionToast && (
            <div className="rounded-xl border border-emerald-200 dark:border-emerald-800 bg-emerald-50 dark:bg-emerald-950/40 px-4 py-3 text-xs font-semibold text-emerald-800 dark:text-emerald-200 flex items-center justify-between">
              <span>{actionToast}</span>
              <button type="button" onClick={() => setActionToast(null)} className="text-emerald-600 hover:text-emerald-900 cursor-pointer">
                <X className="w-4 h-4" />
              </button>
            </div>
          )}
          {loading ? (
            <div className="py-24 flex flex-col items-center justify-center text-gray-500 dark:text-slate-400">
              <Loader2 className="w-8 h-8 animate-spin text-[#1A3A2A] dark:text-emerald-400 mb-3" />
              <p className="text-sm font-medium">Loading live SaaS metrics...</p>
            </div>
          ) : error ? (
            <div className="rounded-2xl border border-rose-200 dark:border-rose-800 bg-rose-50 dark:bg-rose-950/30 p-6 text-center space-y-3">
              <p className="text-sm font-semibold text-rose-700 dark:text-rose-300">{error}</p>
              <button
                type="button"
                onClick={() => fetchAdminData(true)}
                className="px-4 py-2 rounded-xl bg-[#1A3A2A] text-white text-xs font-semibold cursor-pointer"
              >
                Retry
              </button>
            </div>
          ) : (
            <>
              {/* Top 4 KPI Summary Cards (Always visible on Dashboard & Reports) */}
              {(activeTab === 'dashboard' || activeTab === 'reports') && kpis && (
                <div className="grid grid-cols-1 sm:grid-cols-2 xl:grid-cols-4 gap-4 sm:gap-5">
                  {/* KPI 1: Total Registered Users */}
                  <div className="bg-white dark:bg-slate-900 rounded-2xl border border-gray-200/80 dark:border-slate-800 p-5 shadow-xs relative overflow-hidden">
                    <div className="absolute top-0 inset-x-0 h-1 bg-[#1A3A2A]" />
                    <div className="flex items-center justify-between mb-3">
                      <span className="text-xs font-bold uppercase tracking-wider text-gray-500 dark:text-slate-400 flex items-center gap-1.5">
                        <Users className="w-4 h-4 text-[#1A3A2A] dark:text-emerald-400" />
                        Total Registered Users
                      </span>
                      <TrendBadge value={kpis.userGrowthPercent} />
                    </div>
                    <p className="text-3xl font-extrabold text-gray-900 dark:text-white tracking-tight">
                      {kpis.totalUsers.toLocaleString()}
                    </p>
                    <p className="text-xs text-gray-500 dark:text-slate-400 mt-2">
                      +{kpis.usersLast7d} new store{kpis.usersLast7d === 1 ? '' : 's'} in last 7 days
                    </p>
                  </div>

                  {/* KPI 2: Active Users */}
                  <div className="bg-white dark:bg-slate-900 rounded-2xl border border-gray-200/80 dark:border-slate-800 p-5 shadow-xs relative overflow-hidden">
                    <div className="absolute top-0 inset-x-0 h-1 bg-emerald-600" />
                    <div className="flex items-center justify-between mb-3">
                      <span className="text-xs font-bold uppercase tracking-wider text-gray-500 dark:text-slate-400 flex items-center gap-1.5">
                        <Activity className="w-4 h-4 text-emerald-600 dark:text-emerald-400" />
                        Active Users (7d)
                      </span>
                      <TrendBadge value={kpis.activeGrowthPercent} />
                    </div>
                    <p className="text-3xl font-extrabold text-gray-900 dark:text-white tracking-tight">
                      {kpis.activeUsers7d.toLocaleString()}
                    </p>
                    <p className="text-xs text-gray-500 dark:text-slate-400 mt-2">
                      {kpis.activeUsers30d.toLocaleString()} active in last 30 days
                    </p>
                  </div>

                  {/* KPI 3: Premium Users */}
                  <div className="bg-white dark:bg-slate-900 rounded-2xl border border-gray-200/80 dark:border-slate-800 p-5 shadow-xs relative overflow-hidden">
                    <div className="absolute top-0 inset-x-0 h-1 bg-amber-500" />
                    <div className="flex items-center justify-between mb-3">
                      <span className="text-xs font-bold uppercase tracking-wider text-gray-500 dark:text-slate-400 flex items-center gap-1.5">
                        <Crown className="w-4 h-4 text-amber-500" />
                        Premium Users
                      </span>
                      <TrendBadge value={kpis.premiumGrowthPercent} />
                    </div>
                    <p className="text-3xl font-extrabold text-gray-900 dark:text-white tracking-tight">
                      {kpis.premiumUsers.toLocaleString()}
                    </p>
                    <p className="text-xs text-gray-500 dark:text-slate-400 mt-2">
                      {kpis.premiumMonthlyCount} Monthly • {kpis.annualCount} Annual ({kpis.premiumConversionRate}% conv.)
                    </p>
                  </div>

                  {/* KPI 4: Total Revenue */}
                  <div className="bg-gradient-to-br from-[#1A3A2A] to-[#1E3F2E] text-white rounded-2xl border border-[#162B1F] p-5 shadow-sm relative overflow-hidden">
                    <div className="flex items-center justify-between mb-3">
                      <span className="text-xs font-bold uppercase tracking-wider text-emerald-200 flex items-center gap-1.5">
                        <DollarSign className="w-4 h-4 text-emerald-300" />
                        Total Revenue
                      </span>
                      <span className="inline-flex items-center gap-1 px-2 py-0.5 rounded-full text-[11px] font-bold bg-white/15 text-emerald-200">
                        <ArrowUpRight className="w-3 h-3" />
                        {kpis.revenueGrowthPercent >= 0 ? `+${kpis.revenueGrowthPercent}%` : `${kpis.revenueGrowthPercent}%`}
                      </span>
                    </div>
                    <p className="text-3xl font-extrabold tracking-tight text-white">
                      ${kpis.totalRevenueUsd.toLocaleString('en-US', { minimumFractionDigits: 2, maximumFractionDigits: 2 })}
                    </p>
                    <p className="text-xs text-emerald-100/80 mt-2">
                      Est. MRR ${kpis.estimatedMrrUsd.toFixed(2)}
                      {kpis.totalRevenuePkr > 0 ? ` • +Rs. ${kpis.totalRevenuePkr.toLocaleString()}` : ''}
                    </p>
                  </div>
                </div>
              )}

              {/* Dashboard Main Grid: Weekly Recap Chart + Plan Breakdown */}
              {(activeTab === 'dashboard' || activeTab === 'reports') && (
                <div className="grid grid-cols-1 lg:grid-cols-3 gap-6">
                  <div className="lg:col-span-2 bg-white dark:bg-slate-900 rounded-2xl border border-gray-200/80 dark:border-slate-800 p-5 sm:p-6 shadow-xs">
                    <div className="flex flex-col sm:flex-row sm:items-center justify-between gap-3 mb-5">
                      <div>
                        <h3 className="text-base font-bold text-gray-900 dark:text-white">Weekly Recap</h3>
                        <p className="text-xs text-gray-500 dark:text-slate-400">
                          {chartRange === '7d'
                            ? 'Daily completed subscription revenue & activity (last 7 days)'
                            : 'Weekly completed subscription revenue (last 8 weeks)'}
                        </p>
                      </div>
                      <div className="inline-flex rounded-xl bg-gray-100 dark:bg-slate-800 p-1 text-xs font-semibold">
                        <button
                          type="button"
                          onClick={() => setChartRange('7d')}
                          className={clsx(
                            'px-3 py-1 rounded-lg transition-colors cursor-pointer',
                            chartRange === '7d'
                              ? 'bg-[#1A3A2A] text-white'
                              : 'text-gray-600 dark:text-slate-300 hover:text-gray-900'
                          )}
                        >
                          7 Days
                        </button>
                        <button
                          type="button"
                          onClick={() => setChartRange('8w')}
                          className={clsx(
                            'px-3 py-1 rounded-lg transition-colors cursor-pointer',
                            chartRange === '8w'
                              ? 'bg-[#1A3A2A] text-white'
                              : 'text-gray-600 dark:text-slate-300 hover:text-gray-900'
                          )}
                        >
                          8 Weeks
                        </button>
                      </div>
                    </div>

                    <div className="h-64 w-full">
                      <ResponsiveContainer width="100%" height="100%">
                        {activeTab === 'reports' ? (
                          <AreaChart data={chartData} margin={{ top: 8, right: 12, left: -12, bottom: 0 }}>
                            <defs>
                              <linearGradient id="adminRevGrad" x1="0" y1="0" x2="0" y2="1">
                                <stop offset="5%" stopColor="#1A3A2A" stopOpacity={0.35} />
                                <stop offset="95%" stopColor="#1A3A2A" stopOpacity={0.02} />
                              </linearGradient>
                            </defs>
                            <CartesianGrid strokeDasharray="3 3" stroke="#e5e7eb" vertical={false} />
                            <XAxis dataKey="label" tick={{ fontSize: 12, fill: '#6b7280' }} axisLine={false} tickLine={false} />
                            <YAxis
                              tick={{ fontSize: 12, fill: '#6b7280' }}
                              axisLine={false}
                              tickLine={false}
                              tickFormatter={(v) => `$${v}`}
                            />
                            <Tooltip
                              formatter={(value) => [`$${Number(value ?? 0).toFixed(2)}`, 'Revenue']}
                              contentStyle={{
                                borderRadius: '12px',
                                border: '1px solid #e5e7eb',
                                fontSize: '12px',
                              }}
                            />
                            <Area
                              type="monotone"
                              dataKey="revenue"
                              stroke="#1A3A2A"
                              strokeWidth={2.5}
                              fill="url(#adminRevGrad)"
                            />
                          </AreaChart>
                        ) : (
                          <BarChart data={chartData} margin={{ top: 8, right: 12, left: -12, bottom: 0 }}>
                            <CartesianGrid strokeDasharray="3 3" stroke="#e5e7eb" vertical={false} />
                            <XAxis dataKey="label" tick={{ fontSize: 12, fill: '#6b7280' }} axisLine={false} tickLine={false} />
                            <YAxis
                              tick={{ fontSize: 12, fill: '#6b7280' }}
                              axisLine={false}
                              tickLine={false}
                              tickFormatter={(v) => `$${v}`}
                            />
                            <Tooltip
                              formatter={(value, name) => [
                                name === 'revenue' ? `$${Number(value ?? 0).toFixed(2)}` : Number(value ?? 0),
                                name === 'revenue' ? 'Revenue (USD)' : 'New Signups',
                              ]}
                              contentStyle={{
                                borderRadius: '12px',
                                border: '1px solid #e5e7eb',
                                fontSize: '12px',
                              }}
                            />
                            <Bar dataKey="revenue" fill="#1A3A2A" radius={[8, 8, 0, 0]} maxBarSize={42} />
                          </BarChart>
                        )}
                      </ResponsiveContainer>
                    </div>
                  </div>

                  {/* Plan Distribution & Quick Reports Export */}
                  <div className="bg-white dark:bg-slate-900 rounded-2xl border border-gray-200/80 dark:border-slate-800 p-5 sm:p-6 shadow-xs flex flex-col justify-between gap-5">
                    <div className="space-y-4">
                      <div>
                        <h3 className="text-base font-bold text-gray-900 dark:text-white">Subscription Mix</h3>
                        <p className="text-xs text-gray-500 dark:text-slate-400">
                          Active tier distribution across all registered stores
                        </p>
                      </div>

                      <div className="space-y-3">
                        {(overview?.planBreakdown || []).map((plan) => {
                          const total = Math.max(1, kpis?.totalUsers || 1);
                          const pct = Math.round((plan.count / total) * 100);
                          return (
                            <div key={plan.name} className="space-y-1.5">
                              <div className="flex items-center justify-between text-xs font-semibold">
                                <span className="text-gray-700 dark:text-slate-200">{plan.name}</span>
                                <span className="text-gray-900 dark:text-white">
                                  {plan.count} ({pct}%)
                                </span>
                              </div>
                              <div className="h-2 rounded-full bg-gray-100 dark:bg-slate-800 overflow-hidden">
                                <div
                                  className="h-full rounded-full bg-[#1A3A2A] dark:bg-emerald-500 transition-all"
                                  style={{ width: `${pct}%` }}
                                />
                              </div>
                            </div>
                          );
                        })}
                      </div>
                    </div>

                    <div className="pt-4 border-t border-gray-100 dark:border-slate-800 space-y-2">
                      <button
                        type="button"
                        onClick={() =>
                          downloadCsv(
                            'threadly-transactions.csv',
                            ['Invoice ID', 'Store Name', 'Owner Name', 'Email', 'Plan', 'Status', 'Currency', 'Amount', 'Date'],
                            (overview?.recentTransactions || []).map((tx) => [
                              tx.invoiceId,
                              tx.storeName,
                              tx.userName,
                              tx.email,
                              tx.plan,
                              tx.status,
                              tx.currency,
                              tx.amount,
                              tx.date,
                            ])
                          )
                        }
                        className="w-full inline-flex items-center justify-center gap-2 px-3.5 py-2.5 rounded-xl bg-[#F6F8F7] dark:bg-slate-800 hover:bg-gray-200/70 dark:hover:bg-slate-700 text-gray-800 dark:text-slate-100 text-xs font-bold border border-gray-200 dark:border-slate-700 transition-colors cursor-pointer"
                      >
                        <Download className="w-3.5 h-3.5 text-[#1A3A2A] dark:text-emerald-400" />
                        Export Transactions CSV
                      </button>

                      <button
                        type="button"
                        onClick={() =>
                          downloadCsv(
                            'threadly-users.csv',
                            ['Owner Name', 'Store Name', 'Email', 'Plan Tier', 'Products', 'Sales', 'City', 'Joined Date'],
                            filteredUsers.map((u) => [
                              u.name,
                              u.storeName,
                              u.email,
                              u.subscriptionTier,
                              u.productCount,
                              u.salesCount,
                              u.city,
                              u.createdAt,
                            ])
                          )
                        }
                        className="w-full inline-flex items-center justify-center gap-2 px-3.5 py-2.5 rounded-xl bg-[#1A3A2A] hover:bg-[#1E3F2E] text-white text-xs font-bold transition-colors cursor-pointer"
                      >
                        <FileSpreadsheet className="w-3.5 h-3.5" />
                        Export Users CSV
                      </button>
                    </div>
                  </div>
                </div>
              )}

              {/* Latest Transactions Table (Dashboard + Transactions Tab) */}
              {(activeTab === 'dashboard' || activeTab === 'transactions') && (
                <section className="bg-white dark:bg-slate-900 rounded-2xl border border-gray-200/80 dark:border-slate-800 shadow-xs overflow-hidden">
                  <div className="p-5 sm:p-6 border-b border-gray-100 dark:border-slate-800 flex flex-col md:flex-row md:items-center justify-between gap-4">
                    <div>
                      <h3 className="text-base font-bold text-gray-900 dark:text-white">Latest Transactions</h3>
                      <p className="text-xs text-gray-500 dark:text-slate-400">
                        Real subscription &amp; Kelviq billing records ({filteredTransactions.length} shown)
                      </p>
                    </div>

                    <div className="flex flex-col sm:flex-row items-stretch sm:items-center gap-2.5">
                      <div className="relative">
                        <Search className="w-4 h-4 text-gray-400 absolute left-3 top-1/2 -translate-y-1/2" />
                        <input
                          type="text"
                          value={txSearch}
                          onChange={(e) => setTxSearch(e.target.value)}
                          placeholder="Search store, email, plan..."
                          className="w-full sm:w-60 pl-9 pr-3 py-2 rounded-xl border border-gray-200 dark:border-slate-700 bg-[#F6F8F7] dark:bg-slate-800 text-xs focus:outline-none focus:ring-2 focus:ring-[#1A3A2A]/20"
                        />
                      </div>

                      <select
                        value={txStatusFilter}
                        onChange={(e) =>
                          setTxStatusFilter(e.target.value as 'ALL' | 'Completed' | 'Pending' | 'Cancelled')
                        }
                        className="px-3 py-2 rounded-xl border border-gray-200 dark:border-slate-700 bg-[#F6F8F7] dark:bg-slate-800 text-xs font-semibold"
                      >
                        <option value="ALL">All Statuses</option>
                        <option value="Completed">Completed</option>
                        <option value="Pending">Pending</option>
                        <option value="Cancelled">Cancelled</option>
                      </select>
                    </div>
                  </div>

                  <div className="overflow-x-auto">
                    <table className="w-full text-left border-collapse">
                      <thead>
                        <tr className="bg-[#F6F8F7] dark:bg-slate-800/70 text-[11px] font-bold uppercase tracking-wider text-gray-500 dark:text-slate-400 border-b border-gray-100 dark:border-slate-800">
                          <th className="py-3 px-5">User / Store</th>
                          <th className="py-3 px-4">Email</th>
                          <th className="py-3 px-4">Plan</th>
                          <th className="py-3 px-4">Status</th>
                          <th className="py-3 px-4">Date</th>
                          <th className="py-3 px-5 text-right">Amount</th>
                        </tr>
                      </thead>
                      <tbody className="divide-y divide-gray-100 dark:divide-slate-800 text-xs">
                        {filteredTransactions.length === 0 ? (
                          <tr>
                            <td colSpan={6} className="py-10 text-center text-gray-500 dark:text-slate-400">
                              No subscription transactions match your filter yet.
                            </td>
                          </tr>
                        ) : (
                          (activeTab === 'dashboard' ? filteredTransactions.slice(0, 8) : filteredTransactions).map((tx) => (
                            <tr
                              key={`${tx.id}-${tx.date}`}
                              className="hover:bg-gray-50/80 dark:hover:bg-slate-800/40 transition-colors"
                            >
                              <td className="py-3.5 px-5">
                                <p className="font-bold text-gray-900 dark:text-white">{tx.storeName}</p>
                                <p className="text-[11px] text-gray-500 dark:text-slate-400">
                                  {tx.userName} • {tx.invoiceId}
                                </p>
                              </td>
                              <td className="py-3.5 px-4 text-gray-600 dark:text-slate-300">{tx.email}</td>
                              <td className="py-3.5 px-4">
                                <span className="font-semibold text-gray-800 dark:text-slate-200">{tx.plan}</span>
                                <span className="block text-[10px] text-gray-400">{tx.paymentMethod}</span>
                              </td>
                              <td className="py-3.5 px-4">
                                <StatusBadge status={tx.status} />
                              </td>
                              <td className="py-3.5 px-4 text-gray-600 dark:text-slate-300 whitespace-nowrap">
                                {formatDate(tx.date)}
                              </td>
                              <td className="py-3.5 px-5 text-right font-bold text-gray-900 dark:text-white whitespace-nowrap">
                                {formatMoney(tx.amount, tx.currency)}
                              </td>
                            </tr>
                          ))
                        )}
                      </tbody>
                    </table>
                  </div>
                </section>
              )}

              {/* Suspicious Activity & Alerts Section (Dashboard + Alerts Tab) */}
              {(activeTab === 'dashboard' || activeTab === 'alerts') && (
                <section className="bg-white dark:bg-slate-900 rounded-2xl border border-gray-200/80 dark:border-slate-800 shadow-xs overflow-hidden">
                  <div className="p-5 sm:p-6 border-b border-gray-100 dark:border-slate-800 flex flex-col md:flex-row md:items-center justify-between gap-4">
                    <div className="flex items-center gap-3">
                      <div className="p-2.5 rounded-xl bg-amber-50 dark:bg-amber-950/50 text-amber-600 dark:text-amber-400">
                        <ShieldAlert className="w-5 h-5" />
                      </div>
                      <div>
                        <div className="flex items-center gap-2">
                          <h3 className="text-base font-bold text-gray-900 dark:text-white">Suspicious Activity &amp; Alerts</h3>
                          <span className="px-2 py-0.5 rounded-full text-[11px] font-bold bg-rose-50 text-rose-700 border border-rose-200 dark:bg-rose-950/50 dark:text-rose-300 dark:border-rose-800">
                            {openAlertCount} Open
                          </span>
                        </div>
                        <p className="text-xs text-gray-500 dark:text-slate-400">
                          Automated anomaly detection across pricing, bulk spam, failed logins, and high-value transactions
                        </p>
                      </div>
                    </div>

                    <div className="flex flex-wrap items-center gap-2">
                      <select
                        aria-label="Filter alerts by severity"
                        value={alertSeverityFilter}
                        onChange={(e) => setAlertSeverityFilter(e.target.value as 'all' | 'high' | 'medium' | 'low')}
                        className="px-3 py-2 rounded-xl border border-gray-200 dark:border-slate-700 bg-[#F6F8F7] dark:bg-slate-800 text-xs font-semibold"
                      >
                        <option value="all">All Severities</option>
                        <option value="high">High Severity</option>
                        <option value="medium">Medium Severity</option>
                        <option value="low">Low Severity</option>
                      </select>

                      <select
                        aria-label="Filter alerts by status"
                        value={alertStatusFilter}
                        onChange={(e) => setAlertStatusFilter(e.target.value as 'all' | 'open' | 'reviewed' | 'dismissed')}
                        className="px-3 py-2 rounded-xl border border-gray-200 dark:border-slate-700 bg-[#F6F8F7] dark:bg-slate-800 text-xs font-semibold"
                      >
                        <option value="all">All Statuses</option>
                        <option value="open">Open</option>
                        <option value="reviewed">Reviewed</option>
                        <option value="dismissed">Dismissed</option>
                      </select>
                    </div>
                  </div>

                  <div className="divide-y divide-gray-100 dark:divide-slate-800">
                    {alerts.length === 0 ? (
                      <div className="py-10 text-center text-xs text-gray-500 dark:text-slate-400">
                        No suspicious activity alerts match your current filters.
                      </div>
                    ) : (
                      (activeTab === 'dashboard' ? alerts.slice(0, 6) : alerts).map((alert) => {
                        const userObj = alert.user;
                        const isTargetSuspended = Boolean(userObj?.isSuspended);
                        const isTargetAdmin = userObj?.role === 'admin';
                        const detailsText =
                          typeof alert.details === 'string'
                            ? alert.details
                            : Object.entries(alert.details || {})
                                .map(([k, v]) => `${k}: ${Array.isArray(v) ? v.join(', ') : String(v)}`)
                                .join(' • ');

                        return (
                          <div
                            key={alert._id}
                            className="p-4 sm:px-6 flex flex-col lg:flex-row lg:items-center justify-between gap-4 hover:bg-gray-50/70 dark:hover:bg-slate-800/40 transition-colors"
                          >
                            <div className="space-y-1.5 min-w-0">
                              <div className="flex flex-wrap items-center gap-2">
                                <span
                                  className={clsx(
                                    'px-2 py-0.5 rounded-full text-[10px] font-bold uppercase border',
                                    alert.severity === 'high' && 'bg-rose-50 text-rose-700 border-rose-200 dark:bg-rose-950/60 dark:text-rose-300 dark:border-rose-800',
                                    alert.severity === 'medium' && 'bg-amber-50 text-amber-800 border-amber-200 dark:bg-amber-950/60 dark:text-amber-300 dark:border-amber-800',
                                    alert.severity === 'low' && 'bg-slate-100 text-slate-700 border-slate-200 dark:bg-slate-800 dark:text-slate-300 dark:border-slate-700'
                                  )}
                                >
                                  {alert.severity}
                                </span>
                                <span className="px-2 py-0.5 rounded-md bg-gray-100 dark:bg-slate-800 text-[10px] font-mono font-semibold text-gray-700 dark:text-slate-300">
                                  {alert.type}
                                </span>
                                <span
                                  className={clsx(
                                    'px-2 py-0.5 rounded-full text-[10px] font-semibold capitalize border',
                                    alert.status === 'open' && 'bg-amber-50 text-amber-800 border-amber-200',
                                    alert.status === 'reviewed' && 'bg-emerald-50 text-emerald-700 border-emerald-200',
                                    alert.status === 'dismissed' && 'bg-gray-100 text-gray-600 border-gray-200'
                                  )}
                                >
                                  {alert.status}
                                </span>
                                <span className="text-[11px] text-gray-400">
                                  {new Date(alert.createdAt).toLocaleString()}
                                </span>
                              </div>

                              <p className="text-sm font-bold text-gray-900 dark:text-white flex items-center gap-1.5">
                                <AlertTriangle className="w-4 h-4 text-amber-500 shrink-0" />
                                {alert.title}
                              </p>
                              <p className="text-xs text-gray-600 dark:text-slate-300">
                                Store: <span className="font-semibold">{alert.business?.businessName || 'Not Configured'}</span>
                                {' • '}
                                User: <span className="font-semibold">{userObj?.email || 'Unknown user'}</span>
                                {isTargetSuspended && (
                                  <span className="ml-2 px-1.5 py-0.5 rounded bg-rose-100 text-rose-700 text-[10px] font-bold">
                                    SUSPENDED
                                  </span>
                                )}
                              </p>
                              {detailsText && (
                                <p className="text-[11px] text-gray-500 dark:text-slate-400 break-words">
                                  {detailsText}
                                </p>
                              )}
                            </div>

                            <div className="flex flex-wrap items-center gap-2 shrink-0">
                              {alert.status !== 'reviewed' && (
                                <button
                                  type="button"
                                  disabled={alertBusyId === alert._id}
                                  onClick={() => handleUpdateAlertStatus(alert._id, 'reviewed')}
                                  className="inline-flex items-center gap-1 px-2.5 py-1.5 rounded-lg border border-emerald-200 bg-emerald-50 hover:bg-emerald-100 text-emerald-700 text-xs font-semibold transition-colors cursor-pointer disabled:opacity-50"
                                >
                                  <CheckCircle2 className="w-3.5 h-3.5" />
                                  Mark Reviewed
                                </button>
                              )}
                              {alert.status !== 'dismissed' && (
                                <button
                                  type="button"
                                  disabled={alertBusyId === alert._id}
                                  onClick={() => handleUpdateAlertStatus(alert._id, 'dismissed')}
                                  className="inline-flex items-center gap-1 px-2.5 py-1.5 rounded-lg border border-gray-200 dark:border-slate-700 bg-gray-50 dark:bg-slate-800 hover:bg-gray-100 text-gray-700 dark:text-slate-200 text-xs font-semibold transition-colors cursor-pointer disabled:opacity-50"
                                >
                                  <XCircle className="w-3.5 h-3.5" />
                                  Dismiss
                                </button>
                              )}
                              {userObj?._id && !isTargetAdmin && (
                                <button
                                  type="button"
                                  onClick={() => {
                                    setSuspendTarget({
                                      id: userObj._id,
                                      email: userObj.email,
                                      name: userObj.name,
                                      currentlySuspended: isTargetSuspended,
                                    });
                                    setSuspendReasonInput(
                                      isTargetSuspended ? '' : `${alert.title} (${alert.type})`
                                    );
                                  }}
                                  className={clsx(
                                    'inline-flex items-center gap-1 px-2.5 py-1.5 rounded-lg text-xs font-semibold transition-colors cursor-pointer',
                                    isTargetSuspended
                                      ? 'bg-emerald-600 hover:bg-emerald-700 text-white'
                                      : 'bg-rose-600 hover:bg-rose-700 text-white'
                                  )}
                                >
                                  <Ban className="w-3.5 h-3.5" />
                                  {isTargetSuspended ? 'Unsuspend User' : 'Suspend User'}
                                </button>
                              )}
                            </div>
                          </div>
                        );
                      })
                    )}
                  </div>
                </section>
              )}

              {/* Registered Users Table (Dashboard + Users Tab) */}
              {(activeTab === 'dashboard' || activeTab === 'users') && (
                <section className="bg-white dark:bg-slate-900 rounded-2xl border border-gray-200/80 dark:border-slate-800 shadow-xs overflow-hidden">
                  <div className="p-5 sm:p-6 border-b border-gray-100 dark:border-slate-800 flex flex-col md:flex-row md:items-center justify-between gap-4">
                    <div>
                      <h3 className="text-base font-bold text-gray-900 dark:text-white">Registered Users</h3>
                      <p className="text-xs text-gray-500 dark:text-slate-400">
                        Store owners, current plan tiers, and catalog sizes ({filteredUsers.length} accounts)
                      </p>
                    </div>

                    <div className="flex flex-col sm:flex-row items-stretch sm:items-center gap-2.5">
                      <div className="relative">
                        <Search className="w-4 h-4 text-gray-400 absolute left-3 top-1/2 -translate-y-1/2" />
                        <input
                          type="text"
                          value={userSearch}
                          onChange={(e) => setUserSearch(e.target.value)}
                          placeholder="Search owner, store, email..."
                          className="w-full sm:w-60 pl-9 pr-3 py-2 rounded-xl border border-gray-200 dark:border-slate-700 bg-[#F6F8F7] dark:bg-slate-800 text-xs focus:outline-none focus:ring-2 focus:ring-[#1A3A2A]/20"
                        />
                      </div>

                      <select
                        value={userTierFilter}
                        onChange={(e) =>
                          setUserTierFilter(e.target.value as 'ALL' | 'Free' | 'Premium' | 'Annual')
                        }
                        className="px-3 py-2 rounded-xl border border-gray-200 dark:border-slate-700 bg-[#F6F8F7] dark:bg-slate-800 text-xs font-semibold"
                      >
                        <option value="ALL">All Plans</option>
                        <option value="Free">Free</option>
                        <option value="Premium">Premium</option>
                        <option value="Annual">Annual</option>
                      </select>
                    </div>
                  </div>

                  <div className="overflow-x-auto">
                    <table className="w-full text-left border-collapse">
                      <thead>
                        <tr className="bg-[#F6F8F7] dark:bg-slate-800/70 text-[11px] font-bold uppercase tracking-wider text-gray-500 dark:text-slate-400 border-b border-gray-100 dark:border-slate-800">
                          <th className="py-3 px-5">Store &amp; Owner</th>
                          <th className="py-3 px-4">Email</th>
                          <th className="py-3 px-4">Plan Tier</th>
                          <th className="py-3 px-4">Status</th>
                          <th className="py-3 px-4 text-right">Products</th>
                          <th className="py-3 px-4">Last Active</th>
                          <th className="py-3 px-4">Join Date</th>
                          <th className="py-3 px-5 text-right">Actions</th>
                        </tr>
                      </thead>
                      <tbody className="divide-y divide-gray-100 dark:divide-slate-800 text-xs">
                        {filteredUsers.length === 0 ? (
                          <tr>
                            <td colSpan={8} className="py-10 text-center text-gray-500 dark:text-slate-400">
                              No registered users match your search.
                            </td>
                          </tr>
                        ) : (
                          (activeTab === 'dashboard' ? filteredUsers.slice(0, 10) : filteredUsers).map((u) => (
                            <tr
                              key={u._id}
                              className="hover:bg-gray-50/80 dark:hover:bg-slate-800/40 transition-colors"
                            >
                              <td className="py-3.5 px-5">
                                <div className="flex items-center gap-2">
                                  <p className="font-bold text-gray-900 dark:text-white">{u.storeName}</p>
                                  {u.role === 'admin' && (
                                    <span className="px-1.5 py-0.5 rounded bg-[#1A3A2A] text-white text-[10px] font-bold">
                                      Admin
                                    </span>
                                  )}
                                </div>
                                <p className="text-[11px] text-gray-500 dark:text-slate-400">
                                  {u.name} {u.city && u.city !== '—' ? `• ${u.city}` : ''}
                                </p>
                              </td>
                              <td className="py-3.5 px-4 text-gray-600 dark:text-slate-300">{u.email}</td>
                              <td className="py-3.5 px-4">
                                <TierBadge tier={u.subscriptionTier} />
                              </td>
                              <td className="py-3.5 px-4">
                                <div className="flex flex-wrap items-center gap-1.5">
                                  <span
                                    className={clsx(
                                      'inline-flex items-center px-2 py-0.5 rounded-full text-[11px] font-semibold border',
                                      u.isSuspended
                                        ? 'bg-rose-50 text-rose-700 border-rose-200 dark:bg-rose-950/50 dark:text-rose-300 dark:border-rose-800'
                                        : 'bg-emerald-50 text-emerald-700 border-emerald-200 dark:bg-emerald-950/50 dark:text-emerald-300 dark:border-emerald-800'
                                    )}
                                  >
                                    {u.isSuspended ? 'Suspended' : 'Active'}
                                  </span>
                                  {((u.alertCount ?? 0) > 0 || (u.warningCount ?? 0) > 0) && (
                                    <span
                                      title="Total security alerts logged for this account"
                                      className="inline-flex items-center gap-0.5 px-2 py-0.5 rounded-full text-[10px] font-bold bg-amber-50 text-amber-800 border border-amber-200"
                                    >
                                      <AlertTriangle className="w-2.5 h-2.5" />
                                      {u.alertCount ?? u.warningCount}
                                    </span>
                                  )}
                                </div>
                              </td>
                              <td className="py-3.5 px-4 text-right font-semibold text-gray-900 dark:text-white">
                                {u.productCount.toLocaleString()}
                              </td>
                              <td className="py-3.5 px-4 text-gray-500 dark:text-slate-400 whitespace-nowrap">
                                {formatDate(u.lastActiveAt)}
                              </td>
                              <td className="py-3.5 px-4 text-gray-600 dark:text-slate-300 whitespace-nowrap">
                                {formatDate(u.createdAt)}
                              </td>
                              <td className="py-3.5 px-5 text-right whitespace-nowrap">
                                {u.role === 'admin' || u.isAdmin ? (
                                  <span className="text-[11px] text-gray-400 font-medium">Protected</span>
                                ) : (
                                  <button
                                    type="button"
                                    onClick={() => {
                                      setSuspendTarget({
                                        id: u._id,
                                        email: u.email,
                                        name: u.name,
                                        currentlySuspended: Boolean(u.isSuspended),
                                      });
                                      setSuspendReasonInput('');
                                    }}
                                    className={clsx(
                                      'inline-flex items-center gap-1 px-2.5 py-1 rounded-lg text-[11px] font-semibold transition-colors cursor-pointer',
                                      u.isSuspended
                                        ? 'bg-emerald-50 hover:bg-emerald-100 text-emerald-700 border border-emerald-200'
                                        : 'bg-rose-50 hover:bg-rose-100 text-rose-700 border border-rose-200'
                                    )}
                                  >
                                    <Ban className="w-3 h-3" />
                                    {u.isSuspended ? 'Unsuspend' : 'Suspend'}
                                  </button>
                                )}
                              </td>
                            </tr>
                          ))
                        )}
                      </tbody>
                    </table>
                  </div>
                </section>
              )}
            </>
          )}

          {/* Suspend / Unsuspend Confirmation Modal */}
          {suspendTarget && (
            <div className="fixed inset-0 z-50 bg-black/50 flex items-center justify-center p-4">
              <div className="bg-white dark:bg-slate-900 rounded-2xl border border-gray-200 dark:border-slate-800 max-w-md w-full p-6 shadow-xl space-y-4">
                <div className="flex items-start justify-between gap-3">
                  <div>
                    <h3 className="text-base font-bold text-gray-900 dark:text-white">
                      {suspendTarget.currentlySuspended ? 'Unsuspend Account' : 'Suspend Account'}
                    </h3>
                    <p className="text-xs text-gray-500 dark:text-slate-400 mt-0.5">
                      {suspendTarget.name} ({suspendTarget.email})
                    </p>
                  </div>
                  <button
                    type="button"
                    onClick={() => setSuspendTarget(null)}
                    className="p-1 rounded-lg text-gray-400 hover:text-gray-600 cursor-pointer"
                  >
                    <X className="w-4 h-4" />
                  </button>
                </div>

                <form onSubmit={handleConfirmSuspendToggle} className="space-y-4">
                  {!suspendTarget.currentlySuspended ? (
                    <div>
                      <label className="block text-xs font-semibold text-gray-700 dark:text-slate-200 mb-1.5">
                        Suspension Reason
                      </label>
                      <textarea
                        rows={3}
                        value={suspendReasonInput}
                        onChange={(e) => setSuspendReasonInput(e.target.value)}
                        placeholder="e.g. Suspicious pricing spike or repeated unauthorized login attempts..."
                        className="w-full px-3 py-2 rounded-xl border border-gray-200 dark:border-slate-700 bg-gray-50 dark:bg-slate-800 text-xs focus:outline-none focus:ring-2 focus:ring-rose-500/20"
                      />
                    </div>
                  ) : (
                    <p className="text-xs text-gray-600 dark:text-slate-300">
                      Reinstating this account will immediately restore store login and API access for{' '}
                      <span className="font-semibold">{suspendTarget.email}</span>.
                    </p>
                  )}

                  <div className="flex items-center justify-end gap-2 pt-2">
                    <button
                      type="button"
                      onClick={() => setSuspendTarget(null)}
                      className="px-3.5 py-2 rounded-xl border border-gray-200 dark:border-slate-700 text-xs font-semibold text-gray-700 dark:text-slate-200 hover:bg-gray-50 cursor-pointer"
                    >
                      Cancel
                    </button>
                    <button
                      type="submit"
                      disabled={suspendSaving}
                      className={clsx(
                        'px-4 py-2 rounded-xl text-xs font-bold text-white transition-colors cursor-pointer disabled:opacity-50',
                        suspendTarget.currentlySuspended
                          ? 'bg-emerald-600 hover:bg-emerald-700'
                          : 'bg-rose-600 hover:bg-rose-700'
                      )}
                    >
                      {suspendSaving
                        ? 'Saving...'
                        : suspendTarget.currentlySuspended
                        ? 'Confirm Unsuspend'
                        : 'Confirm Suspend'}
                    </button>
                  </div>
                </form>
              </div>
            </div>
          )}
        </main>
      </div>
    </div>
  );
}
