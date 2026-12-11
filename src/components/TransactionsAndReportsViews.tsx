import React, { useMemo, useState } from 'react';
import { ArrowLeft, Download, Printer } from 'lucide-react';
import {
  PaymentStatus,
  ReportPeriod,
  StoreSettings,
  TransactionRecord,
} from '../types/pos';
import {
  formatCurrency,
  formatDateTime,
  PAYMENT_METHOD_LABELS,
  PAYMENT_STATUS_LABELS,
} from '../utils/format';

interface TransactionsViewProps {
  transactions: TransactionRecord[];
  settings: StoreSettings;
  selectedTransactionId: string | null;
  onSelectTransaction: (id: string) => void;
  onBackToList: () => void;
}

export const TransactionsView: React.FC<TransactionsViewProps> = ({
  transactions,
  settings,
  selectedTransactionId,
  onSelectTransaction,
  onBackToList,
}) => {
  const [statusFilter, setStatusFilter] = useState<'all' | PaymentStatus>('all');
  const [dateFilter, setDateFilter] = useState('');

  const selected = transactions.find((t) => t.id === selectedTransactionId);

  const filtered = useMemo(() => {
    return transactions.filter((t) => {
      const statusMatch =
        statusFilter === 'all' || t.paymentStatus === statusFilter;
      const dateMatch =
        dateFilter === '' || t.createdAt.slice(0, 10) === dateFilter;
      return statusMatch && dateMatch;
    });
  }, [transactions, statusFilter, dateFilter]);

  if (selected) {
    return (
      <div className="max-w-2xl mx-auto p-4 lg:p-6 space-y-4">
        <div className="no-print flex items-center justify-between gap-2">
          <button
            type="button"
            onClick={onBackToList}
            className="px-3 py-2 rounded-md bg-white border border-slate-200 text-sm font-medium text-slate-700 inline-flex items-center gap-2"
          >
            <ArrowLeft className="w-4 h-4" />
            Back to Transactions
          </button>
          <button
            type="button"
            onClick={() => window.print()}
            className="px-4 py-2 rounded-md bg-[#0F2942] text-white text-sm font-semibold inline-flex items-center gap-2"
          >
            <Printer className="w-4 h-4" />
            Print Receipt
          </button>
        </div>

        <div className="bg-white border border-slate-200 rounded-lg p-6 space-y-4">
          <div className="text-center space-y-0.5">
            <div className="text-base font-bold text-slate-900">
              {settings.storeName}
            </div>
            <div className="text-xs text-slate-500">{settings.address}</div>
            <div className="text-xs text-slate-500">{settings.phone}</div>
          </div>

          <div className="border-t border-b border-slate-200 py-2.5 text-xs text-slate-600 space-y-0.5 font-mono">
            <div>Receipt: {selected.receiptNumber}</div>
            <div>Date: {formatDateTime(selected.createdAt)}</div>
            <div>Cashier: {selected.cashierName}</div>
            <div>Status: {PAYMENT_STATUS_LABELS[selected.paymentStatus]}</div>
          </div>

          <div className="space-y-2 text-sm">
            {selected.items.map((item) => (
              <div
                key={item.productId}
                className="flex justify-between gap-4"
              >
                <span>
                  {item.quantity} &times; {item.productName}
                </span>
                <span className="font-mono tabular-nums">
                  {formatCurrency(item.lineTotal, settings)}
                </span>
              </div>
            ))}
          </div>

          <div className="border-t border-slate-200 pt-3 space-y-1.5 text-sm">
            <div className="flex justify-between text-slate-600">
              <span>Subtotal</span>
              <span className="font-mono tabular-nums">
                {formatCurrency(selected.subtotal, settings)}
              </span>
            </div>
            {selected.discountAmount > 0 && (
              <div className="flex justify-between text-emerald-700">
                <span>Discount</span>
                <span className="font-mono tabular-nums">
                  -{formatCurrency(selected.discountAmount, settings)}
                </span>
              </div>
            )}
            <div className="flex justify-between text-slate-600">
              <span>{settings.taxLabel}</span>
              <span className="font-mono tabular-nums">
                {formatCurrency(selected.taxAmount, settings)}
              </span>
            </div>
            <div className="flex justify-between text-base font-bold text-slate-900 pt-1 border-t border-slate-200">
              <span>Grand Total</span>
              <span className="font-mono tabular-nums">
                {formatCurrency(selected.grandTotal, settings)}
              </span>
            </div>
            <div className="flex justify-between text-xs text-slate-500 pt-1">
              <span>
                Paid ({PAYMENT_METHOD_LABELS[selected.paymentMethod]})
              </span>
              <span className="font-mono tabular-nums">
                {formatCurrency(selected.amountTendered, settings)}
              </span>
            </div>
          </div>

          {settings.receiptFooter && (
            <div className="text-center text-xs text-slate-500 pt-2 border-t border-slate-100">
              {settings.receiptFooter}
            </div>
          )}
        </div>
      </div>
    );
  }

  return (
    <div className="max-w-[1200px] mx-auto p-4 lg:p-6 space-y-4">
      <div className="flex flex-wrap items-center gap-3">
        <input
          type="date"
          value={dateFilter}
          onChange={(e) => setDateFilter(e.target.value)}
          className="px-3 py-2 text-sm bg-white border border-slate-200 rounded-md"
        />
        {dateFilter && (
          <button
            type="button"
            onClick={() => setDateFilter('')}
            className="text-xs font-medium text-slate-600 hover:text-slate-900"
          >
            Clear Date
          </button>
        )}
        <select
          value={statusFilter}
          onChange={(e) =>
            setStatusFilter(e.target.value as 'all' | PaymentStatus)
          }
          className="px-3 py-2 text-sm bg-white border border-slate-200 rounded-md"
        >
          <option value="all">All Statuses</option>
          <option value="paid">Paid</option>
          <option value="pending">Pending</option>
          <option value="refunded">Refunded</option>
          <option value="voided">Voided</option>
        </select>
      </div>

      {filtered.length === 0 ? (
        <div className="bg-white border border-slate-200 rounded-lg p-10 text-center text-sm text-slate-500">
          No transactions match your current filters.
        </div>
      ) : (
        <div className="bg-white border border-slate-200 rounded-lg overflow-hidden">
          <div className="overflow-x-auto">
            <table className="w-full text-left border-collapse">
              <thead>
                <tr className="bg-slate-50 border-b border-slate-200 text-xs font-semibold text-slate-600">
                  <th className="py-3 px-4">Receipt</th>
                  <th className="py-3 px-4">Date &amp; Time</th>
                  <th className="py-3 px-4">Cashier</th>
                  <th className="py-3 px-4">Method</th>
                  <th className="py-3 px-4">Status</th>
                  <th className="py-3 px-4 text-right">Total</th>
                </tr>
              </thead>
              <tbody className="divide-y divide-slate-100 text-sm">
                {filtered.map((txn) => (
                  <tr
                    key={txn.id}
                    onClick={() => onSelectTransaction(txn.id)}
                    className="hover:bg-slate-50 cursor-pointer transition-colors"
                  >
                    <td className="py-3 px-4 font-mono font-semibold text-slate-900">
                      {txn.receiptNumber}
                    </td>
                    <td className="py-3 px-4 text-slate-600">
                      {formatDateTime(txn.createdAt)}
                    </td>
                    <td className="py-3 px-4 text-slate-700">
                      {txn.cashierName}
                    </td>
                    <td className="py-3 px-4 text-slate-600">
                      {PAYMENT_METHOD_LABELS[txn.paymentMethod]}
                    </td>
                    <td className="py-3 px-4 text-xs font-semibold">
                      <span
                        className={
                          txn.paymentStatus === 'paid'
                            ? 'text-emerald-700'
                            : txn.paymentStatus === 'refunded'
                              ? 'text-blue-700'
                              : 'text-red-700'
                        }
                      >
                        {PAYMENT_STATUS_LABELS[txn.paymentStatus]}
                      </span>
                    </td>
                    <td className="py-3 px-4 text-right font-mono tabular-nums font-semibold text-slate-900">
                      {formatCurrency(txn.grandTotal, settings)}
                    </td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
        </div>
      )}
    </div>
  );
};

interface ReportsViewProps {
  settings: StoreSettings;
}

const REPORT_DATA: Record<
  ReportPeriod,
  {
    revenue: number;
    transactions: number;
    aov: number;
    series: { label: string; value: number }[];
  }
> = {
  daily: {
    revenue: 486.4,
    transactions: 18,
    aov: 27.02,
    series: [
      { label: '09:00', value: 45 },
      { label: '11:00', value: 92 },
      { label: '13:00', value: 135 },
      { label: '15:00', value: 88 },
      { label: '17:00', value: 126.4 },
    ],
  },
  weekly: {
    revenue: 2410.75,
    transactions: 84,
    aov: 28.7,
    series: [
      { label: 'Mon', value: 210 },
      { label: 'Tue', value: 285 },
      { label: 'Wed', value: 260 },
      { label: 'Thu', value: 340 },
      { label: 'Fri', value: 460 },
      { label: 'Sat', value: 515 },
      { label: 'Sun', value: 340.75 },
    ],
  },
  monthly: {
    revenue: 9840.2,
    transactions: 348,
    aov: 28.28,
    series: [
      { label: 'Wk 1', value: 2150 },
      { label: 'Wk 2', value: 2490 },
      { label: 'Wk 3', value: 2380 },
      { label: 'Wk 4', value: 2820.2 },
    ],
  },
};

const BEST_SELLERS = [
  {
    sku: 'BEV-001',
    name: 'Artisan Arabica Coffee Beans (250g)',
    units: 74,
    revenue: 1073.0,
  },
  {
    sku: 'APP-001',
    name: 'Essential Cotton Crewneck Tee (Navy, M)',
    units: 38,
    revenue: 759.62,
  },
  {
    sku: 'PAN-001',
    name: 'Extra Virgin Olive Oil 500ml',
    units: 29,
    revenue: 490.1,
  },
  {
    sku: 'BAK-001',
    name: 'Butter Croissant',
    units: 112,
    revenue: 392.0,
  },
];

export const ReportsView: React.FC<ReportsViewProps> = ({ settings }) => {
  const [period, setPeriod] = useState<ReportPeriod>('weekly');
  const data = REPORT_DATA[period];
  const maxVal = Math.max(...data.series.map((s) => s.value), 1);

  const exportCsv = () => {
    const rows = [
      ['Period', 'Label', 'Revenue'],
      ...data.series.map((s) => [period, s.label, String(s.value)]),
    ];
    const csv = rows.map((r) => r.join(',')).join('\n');
    const blob = new Blob([csv], { type: 'text/csv;charset=utf-8;' });
    const url = URL.createObjectURL(blob);
    const link = document.createElement('a');
    link.href = url;
    link.download = `retailflow_${period}_report.csv`;
    link.click();
    URL.revokeObjectURL(url);
  };

  return (
    <div className="max-w-[1200px] mx-auto p-4 lg:p-6 space-y-6">
      <div className="flex flex-wrap items-center justify-between gap-3">
        <div className="flex items-center gap-1 p-1 bg-slate-200/70 rounded-md">
          {(['daily', 'weekly', 'monthly'] as ReportPeriod[]).map((p) => (
            <button
              key={p}
              type="button"
              onClick={() => setPeriod(p)}
              className={`px-4 py-1.5 rounded text-xs font-semibold capitalize transition-colors ${
                period === p
                  ? 'bg-white text-slate-900'
                  : 'text-slate-600 hover:text-slate-900'
              }`}
            >
              {p}
            </button>
          ))}
        </div>

        <button
          type="button"
          onClick={exportCsv}
          className="px-4 py-2 rounded-md bg-white border border-slate-200 text-xs font-semibold text-slate-700 hover:bg-slate-50 inline-flex items-center gap-2"
        >
          <Download className="w-4 h-4" />
          Download CSV
        </button>
      </div>

      <div className="grid grid-cols-1 sm:grid-cols-3 gap-4">
        <div className="bg-white border border-slate-200 rounded-lg p-5">
          <div className="text-xs font-medium text-slate-500 capitalize">
            {period} Revenue
          </div>
          <div className="mt-2 text-2xl font-bold text-slate-900 font-mono tabular-nums">
            {formatCurrency(data.revenue, settings)}
          </div>
        </div>
        <div className="bg-white border border-slate-200 rounded-lg p-5">
          <div className="text-xs font-medium text-slate-500">
            Total Transactions
          </div>
          <div className="mt-2 text-2xl font-bold text-slate-900 font-mono tabular-nums">
            {data.transactions}
          </div>
        </div>
        <div className="bg-white border border-slate-200 rounded-lg p-5">
          <div className="text-xs font-medium text-slate-500">
            Average Order Value
          </div>
          <div className="mt-2 text-2xl font-bold text-slate-900 font-mono tabular-nums">
            {formatCurrency(data.aov, settings)}
          </div>
        </div>
      </div>

      <div className="bg-white border border-slate-200 rounded-lg p-5">
        <h2 className="text-base font-semibold text-slate-900 mb-4 capitalize">
          {period} Revenue Breakdown
        </h2>
        <div className="h-56 flex items-end gap-4 pt-4 border-b border-slate-200 pb-2">
          {data.series.map((point) => {
            const pct = Math.round((point.value / maxVal) * 100);
            return (
              <div
                key={point.label}
                className="flex-1 flex flex-col items-center justify-end h-full gap-2"
              >
                <span className="text-[11px] font-mono tabular-nums text-slate-500">
                  {formatCurrency(point.value, settings)}
                </span>
                <div className="w-full max-w-[44px] flex-1 flex items-end">
                  <div
                    className="w-full bg-[#1D4ED8] rounded-t"
                    style={{ height: `${pct}%` }}
                  />
                </div>
              </div>
            );
          })}
        </div>
        <div className="flex gap-4 pt-2">
          {data.series.map((point) => (
            <div
              key={point.label}
              className="flex-1 text-center text-xs font-medium text-slate-500"
            >
              {point.label}
            </div>
          ))}
        </div>
      </div>

      <div className="bg-white border border-slate-200 rounded-lg overflow-hidden">
        <div className="px-5 py-4 border-b border-slate-200">
          <h2 className="text-base font-semibold text-slate-900">
            Best-Selling Products
          </h2>
        </div>
        <table className="w-full text-left border-collapse">
          <thead>
            <tr className="bg-slate-50 border-b border-slate-200 text-xs font-semibold text-slate-600">
              <th className="py-3 px-4">Product</th>
              <th className="py-3 px-4">SKU</th>
              <th className="py-3 px-4 text-right">Units Sold</th>
              <th className="py-3 px-4 text-right">Revenue</th>
            </tr>
          </thead>
          <tbody className="divide-y divide-slate-100 text-sm">
            {BEST_SELLERS.map((item) => (
              <tr key={item.sku}>
                <td className="py-3 px-4 font-medium text-slate-900">
                  {item.name}
                </td>
                <td className="py-3 px-4 font-mono text-xs text-slate-500">
                  {item.sku}
                </td>
                <td className="py-3 px-4 text-right font-mono tabular-nums">
                  {item.units}
                </td>
                <td className="py-3 px-4 text-right font-mono tabular-nums font-semibold text-slate-900">
                  {formatCurrency(item.revenue, settings)}
                </td>
              </tr>
            ))}
          </tbody>
        </table>
      </div>
    </div>
  );
};
