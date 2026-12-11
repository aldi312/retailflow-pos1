import React from 'react';
import {
  AppView,
  Product,
  StoreSettings,
  TransactionRecord,
  UserRole,
} from '../types/pos';
import {
  formatCurrency,
  formatDateTime,
  PAYMENT_METHOD_LABELS,
  PAYMENT_STATUS_LABELS,
} from '../utils/format';

interface DashboardViewProps {
  role: UserRole;
  products: Product[];
  transactions: TransactionRecord[];
  settings: StoreSettings;
  onNavigate: (view: AppView) => void;
  onSelectTransaction: (id: string) => void;
}

const WEEKLY_SERIES = [
  { label: 'Mon', amount: 185 },
  { label: 'Tue', amount: 240 },
  { label: 'Wed', amount: 198 },
  { label: 'Thu', amount: 312 },
  { label: 'Fri', amount: 420 },
  { label: 'Sat', amount: 510 },
  { label: 'Sun', amount: 345 },
];

export const DashboardView: React.FC<DashboardViewProps> = ({
  role,
  products,
  transactions,
  settings,
  onNavigate,
  onSelectTransaction,
}) => {
  const paidTxns = transactions.filter((t) => t.paymentStatus === 'paid');
  const totalSales = paidTxns.reduce((sum, t) => sum + t.grandTotal, 1284.5);
  const lowStockCount = products.filter(
    (p) => p.stockQuantity <= p.lowStockThreshold,
  ).length;
  const maxTrend = Math.max(...WEEKLY_SERIES.map((d) => d.amount), 1);

  return (
    <div className="max-w-[1200px] mx-auto p-4 lg:p-6 space-y-6">
      {/* Role Quick Actions */}
      <div className="flex flex-wrap gap-2">
        {(role === 'owner_admin' || role === 'cashier') && (
          <button
            type="button"
            onClick={() => onNavigate('pos')}
            className="px-4 py-2 rounded-md bg-[#0F2942] text-white text-sm font-semibold hover:bg-[#1E4976] transition-colors whitespace-nowrap"
          >
            Open POS Checkout
          </button>
        )}
        {(role === 'owner_admin' || role === 'inventory_staff') && (
          <>
            <button
              type="button"
              onClick={() => onNavigate('product_form')}
              className="px-4 py-2 rounded-md bg-white border border-slate-200 text-sm font-medium text-slate-700 hover:bg-slate-50 transition-colors whitespace-nowrap"
            >
              Add Product
            </button>
            <button
              type="button"
              onClick={() => onNavigate('inventory')}
              className="px-4 py-2 rounded-md bg-white border border-slate-200 text-sm font-medium text-slate-700 hover:bg-slate-50 transition-colors whitespace-nowrap"
            >
              Adjust Stock
            </button>
          </>
        )}
        {role === 'owner_admin' && (
          <button
            type="button"
            onClick={() => onNavigate('reports')}
            className="px-4 py-2 rounded-md bg-white border border-slate-200 text-sm font-medium text-slate-700 hover:bg-slate-50 transition-colors whitespace-nowrap"
          >
            View Sales Reports
          </button>
        )}
      </div>

      {/* KPI Metrics Grid */}
      <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-4 gap-4">
        <div className="bg-white border border-slate-200 rounded-lg p-5">
          <div className="text-xs font-medium text-slate-500">Total Sales</div>
          <div className="mt-2 text-2xl font-bold text-slate-900 font-mono tabular-nums">
            {formatCurrency(totalSales, settings)}
          </div>
          <div className="mt-1 text-xs text-slate-500">
            Current store overview
          </div>
        </div>

        <div className="bg-white border border-slate-200 rounded-lg p-5">
          <div className="text-xs font-medium text-slate-500">Transactions</div>
          <div className="mt-2 text-2xl font-bold text-slate-900 font-mono tabular-nums">
            {42 + paidTxns.length}
          </div>
          <div className="mt-1 text-xs text-slate-500">Completed orders</div>
        </div>

        <div className="bg-white border border-slate-200 rounded-lg p-5">
          <div className="text-xs font-medium text-slate-500">
            Total Products
          </div>
          <div className="mt-2 text-2xl font-bold text-slate-900 font-mono tabular-nums">
            {products.length}
          </div>
          <div className="mt-1 text-xs text-slate-500">Active catalog SKUs</div>
        </div>

        <button
          type="button"
          onClick={() =>
            role === 'owner_admin' || role === 'inventory_staff'
              ? onNavigate('inventory')
              : undefined
          }
          className="text-left bg-white border border-slate-200 rounded-lg p-5 hover:border-slate-300 transition-colors"
        >
          <div className="text-xs font-medium text-slate-500">
            Low-Stock Products
          </div>
          <div
            className={`mt-2 text-2xl font-bold font-mono tabular-nums ${
              lowStockCount > 0 ? 'text-amber-700' : 'text-emerald-700'
            }`}
          >
            {lowStockCount}
          </div>
          <div className="mt-1 text-xs text-slate-500">
            Needs restocking attention
          </div>
        </button>
      </div>

      {/* Chart + Recent Transactions */}
      <div className="grid grid-cols-1 lg:grid-cols-12 gap-6">
        <div className="lg:col-span-7 bg-white border border-slate-200 rounded-lg p-5">
          <div className="mb-4">
            <h2 className="text-base font-semibold text-slate-900">
              Weekly Sales Trend
            </h2>
            <p className="text-xs text-slate-500">
              Daily gross revenue overview (demo dataset)
            </p>
          </div>

          <div className="h-56 flex items-end gap-3 pt-4 border-b border-slate-200 pb-2">
            {WEEKLY_SERIES.map((point) => {
              const heightPct = Math.round((point.amount / maxTrend) * 100);
              return (
                <div
                  key={point.label}
                  className="flex-1 flex flex-col items-center justify-end h-full gap-2"
                >
                  <span className="text-[11px] font-mono tabular-nums text-slate-500">
                    {formatCurrency(point.amount, settings)}
                  </span>
                  <div className="w-full max-w-[40px] flex-1 flex items-end">
                    <div
                      className="w-full bg-[#0F2942] rounded-t transition-all duration-200"
                      style={{ height: `${heightPct}%` }}
                    />
                  </div>
                </div>
              );
            })}
          </div>
          <div className="flex gap-3 pt-2">
            {WEEKLY_SERIES.map((point) => (
              <div
                key={point.label}
                className="flex-1 text-center text-xs font-medium text-slate-500"
              >
                {point.label}
              </div>
            ))}
          </div>
        </div>

        <div className="lg:col-span-5 bg-white border border-slate-200 rounded-lg p-5">
          <div className="flex items-center justify-between mb-4">
            <h2 className="text-base font-semibold text-slate-900">
              Recent Transactions
            </h2>
            {(role === 'owner_admin' || role === 'cashier') && (
              <button
                type="button"
                onClick={() => onNavigate('transactions')}
                className="text-xs font-semibold text-[#0F2942] hover:underline"
              >
                View All
              </button>
            )}
          </div>

          <div className="divide-y divide-slate-100">
            {transactions.slice(0, 5).map((txn) => (
              <button
                key={txn.id}
                type="button"
                onClick={() =>
                  role === 'owner_admin' || role === 'cashier'
                    ? onSelectTransaction(txn.id)
                    : undefined
                }
                className="w-full py-3 flex items-center justify-between text-left hover:bg-slate-50 -mx-2 px-2 rounded transition-colors"
              >
                <div className="min-w-0">
                  <div className="text-sm font-semibold text-slate-900 font-mono">
                    {txn.receiptNumber}
                  </div>
                  <div className="text-xs text-slate-500 truncate">
                    {PAYMENT_METHOD_LABELS[txn.paymentMethod]} ·{' '}
                    {formatDateTime(txn.createdAt)}
                  </div>
                </div>
                <div className="text-right shrink-0 ml-3">
                  <div className="text-sm font-semibold text-slate-900 font-mono tabular-nums">
                    {formatCurrency(txn.grandTotal, settings)}
                  </div>
                  <div
                    className={`text-xs font-medium ${
                      txn.paymentStatus === 'paid'
                        ? 'text-emerald-700'
                        : 'text-slate-600'
                    }`}
                  >
                    {PAYMENT_STATUS_LABELS[txn.paymentStatus]}
                  </div>
                </div>
              </button>
            ))}
          </div>
        </div>
      </div>
    </div>
  );
};
