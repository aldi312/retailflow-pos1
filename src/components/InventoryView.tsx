import React, { useMemo, useState } from 'react';
import { ArrowDownLeft, ArrowUpRight, Search } from 'lucide-react';
import { Category, Product, StockMovement } from '../types/pos';
import { formatDateTime } from '../utils/format';

interface InventoryViewProps {
  products: Product[];
  categories: Category[];
  movements: StockMovement[];
  onAdjustStock: (params: {
    productId: string;
    type: 'stock_in' | 'stock_out';
    quantity: number;
    reason: string;
  }) => string | null;
}

export const InventoryView: React.FC<InventoryViewProps> = ({
  products,
  categories,
  movements,
  onAdjustStock,
}) => {
  const [tab, setTab] = useState<'stock' | 'movements'>('stock');
  const [search, setSearch] = useState('');
  const [lowStockOnly, setLowStockOnly] = useState(false);
  const [adjustTarget, setAdjustTarget] = useState<Product | null>(null);
  const [adjustType, setAdjustType] = useState<'stock_in' | 'stock_out'>(
    'stock_in',
  );
  const [qtyInput, setQtyInput] = useState('10');
  const [reasonInput, setReasonInput] = useState('');
  const [errorMsg, setErrorMsg] = useState<string | null>(null);

  const categoryName = (id: string) =>
    categories.find((c) => c.id === id)?.name ?? 'General';

  const filtered = useMemo(() => {
    const q = search.trim().toLowerCase();
    return products.filter((p) => {
      const lowMatch = !lowStockOnly || p.stockQuantity <= p.lowStockThreshold;
      const qMatch =
        q === '' ||
        p.name.toLowerCase().includes(q) ||
        p.sku.toLowerCase().includes(q);
      return lowMatch && qMatch;
    });
  }, [products, search, lowStockOnly]);

  const openAdjustModal = (
    product: Product,
    type: 'stock_in' | 'stock_out',
  ) => {
    setAdjustTarget(product);
    setAdjustType(type);
    setQtyInput('10');
    setReasonInput('');
    setErrorMsg(null);
  };

  const handleAdjustSubmit = (e: React.FormEvent) => {
    e.preventDefault();
    if (!adjustTarget) return;
    const qty = parseInt(qtyInput, 10) || 0;
    if (qty <= 0) {
      setErrorMsg('Quantity must be greater than zero.');
      return;
    }
    if (!reasonInput.trim()) {
      setErrorMsg('Please enter an adjustment reason.');
      return;
    }
    const err = onAdjustStock({
      productId: adjustTarget.id,
      type: adjustType,
      quantity: qty,
      reason: reasonInput.trim(),
    });
    if (err) {
      setErrorMsg(err);
      return;
    }
    setAdjustTarget(null);
  };

  return (
    <div className="max-w-[1200px] mx-auto p-4 lg:p-6 space-y-4">
      <div className="flex items-center gap-1 p-1 bg-slate-200/70 rounded-md w-fit">
        <button
          type="button"
          onClick={() => setTab('stock')}
          className={`px-4 py-1.5 rounded text-xs font-semibold transition-colors ${
            tab === 'stock'
              ? 'bg-white text-slate-900'
              : 'text-slate-600 hover:text-slate-900'
          }`}
        >
          Current Stock
        </button>
        <button
          type="button"
          onClick={() => setTab('movements')}
          className={`px-4 py-1.5 rounded text-xs font-semibold transition-colors ${
            tab === 'movements'
              ? 'bg-white text-slate-900'
              : 'text-slate-600 hover:text-slate-900'
          }`}
        >
          Movement History ({movements.length})
        </button>
      </div>

      {tab === 'stock' ? (
        <>
          <div className="flex flex-col sm:flex-row gap-3 items-stretch sm:items-center">
            <div className="relative flex-1">
              <Search className="w-4 h-4 text-slate-400 absolute left-3 top-3" />
              <input
                type="text"
                value={search}
                onChange={(e) => setSearch(e.target.value)}
                placeholder="Search SKU or product name..."
                className="w-full pl-9 pr-3 py-2.5 text-sm bg-white border border-slate-200 rounded-md focus:outline-none focus:border-[#0F2942]"
              />
            </div>
            <button
              type="button"
              onClick={() => setLowStockOnly((v) => !v)}
              className={`px-4 py-2.5 rounded-md text-xs font-semibold border transition-colors whitespace-nowrap ${
                lowStockOnly
                  ? 'bg-amber-50 border-amber-300 text-amber-800'
                  : 'bg-white border-slate-200 text-slate-700 hover:bg-slate-50'
              }`}
            >
              Low-Stock Only
            </button>
          </div>

          <div className="bg-white border border-slate-200 rounded-lg divide-y divide-slate-100">
            {filtered.length === 0 ? (
              <div className="p-10 text-center text-sm text-slate-500">
                No matching inventory items.
              </div>
            ) : (
              filtered.map((item) => {
                const out = item.stockQuantity <= 0;
                const low = !out && item.stockQuantity <= item.lowStockThreshold;
                return (
                  <div
                    key={item.id}
                    className="p-4 flex flex-col sm:flex-row sm:items-center justify-between gap-3"
                  >
                    <div className="min-w-0">
                      <div className="text-sm font-semibold text-slate-900">
                        {item.name}
                      </div>
                      <div className="text-xs text-slate-500 mt-0.5">
                        <span className="font-mono">{item.sku}</span> ·{' '}
                        {categoryName(item.categoryId)} · Alert &le;{' '}
                        {item.lowStockThreshold}
                      </div>
                    </div>

                    <div className="flex flex-wrap items-center gap-3 shrink-0">
                      <span
                        className={`text-sm font-mono tabular-nums font-semibold ${
                          out
                            ? 'text-red-700'
                            : low
                              ? 'text-amber-700'
                              : 'text-emerald-700'
                        }`}
                      >
                        {out
                          ? 'Out of Stock (0)'
                          : low
                            ? `Low Stock (${item.stockQuantity})`
                            : `${item.stockQuantity} units`}
                      </span>
                      <div className="flex items-center gap-1.5">
                        <button
                          type="button"
                          onClick={() => openAdjustModal(item, 'stock_in')}
                          className="px-3 py-1.5 rounded-md bg-white border border-slate-200 text-xs font-medium text-slate-700 hover:bg-slate-50"
                        >
                          + Stock In
                        </button>
                        <button
                          type="button"
                          onClick={() => openAdjustModal(item, 'stock_out')}
                          className="px-3 py-1.5 rounded-md bg-white border border-slate-200 text-xs font-medium text-slate-700 hover:bg-slate-50"
                        >
                          - Stock Out
                        </button>
                      </div>
                    </div>
                  </div>
                );
              })
            )}
          </div>
        </>
      ) : (
        <div className="bg-white border border-slate-200 rounded-lg divide-y divide-slate-100">
          {movements.map((m) => {
            const positive = m.quantityDelta >= 0;
            return (
              <div
                key={m.id}
                className="p-4 flex items-center justify-between gap-4"
              >
                <div className="flex items-start gap-3 min-w-0">
                  {positive ? (
                    <ArrowDownLeft className="w-4 h-4 text-emerald-700 mt-0.5 shrink-0" />
                  ) : (
                    <ArrowUpRight className="w-4 h-4 text-amber-700 mt-0.5 shrink-0" />
                  )}
                  <div className="min-w-0">
                    <div className="text-sm font-semibold text-slate-900 truncate">
                      {m.productName}
                    </div>
                    <div className="text-xs text-slate-500">
                      {m.reason} · By {m.performedBy} ·{' '}
                      {formatDateTime(m.createdAt)}
                    </div>
                  </div>
                </div>
                <div className="text-right shrink-0">
                  <div
                    className={`text-sm font-bold font-mono tabular-nums ${
                      positive ? 'text-emerald-700' : 'text-amber-700'
                    }`}
                  >
                    {positive ? `+${m.quantityDelta}` : m.quantityDelta}
                  </div>
                  <div className="text-xs text-slate-500 font-mono tabular-nums">
                    Bal: {m.resultingStock}
                  </div>
                </div>
              </div>
            );
          })}
        </div>
      )}

      {adjustTarget && (
        <div className="fixed inset-0 z-50 flex items-center justify-center bg-slate-900/40 p-4">
          <form
            onSubmit={handleAdjustSubmit}
            className="bg-white border border-slate-200 rounded-lg max-w-md w-full p-6 space-y-4"
          >
            <div>
              <h3 className="text-base font-semibold text-slate-900">
                Adjust Stock · {adjustTarget.sku}
              </h3>
              <p className="text-xs text-slate-500 mt-0.5">
                {adjustTarget.name} (Current: {adjustTarget.stockQuantity} units)
              </p>
            </div>

            {errorMsg && (
              <div className="p-2.5 rounded bg-red-50 border border-red-200 text-xs font-medium text-red-700">
                {errorMsg}
              </div>
            )}

            <div className="grid grid-cols-2 gap-1 p-1 bg-slate-100 rounded-md">
              <button
                type="button"
                onClick={() => setAdjustType('stock_in')}
                className={`py-1.5 text-xs font-semibold rounded ${
                  adjustType === 'stock_in'
                    ? 'bg-white text-slate-900'
                    : 'text-slate-600'
                }`}
              >
                Stock In (+)
              </button>
              <button
                type="button"
                onClick={() => setAdjustType('stock_out')}
                className={`py-1.5 text-xs font-semibold rounded ${
                  adjustType === 'stock_out'
                    ? 'bg-white text-slate-900'
                    : 'text-slate-600'
                }`}
              >
                Stock Out (-)
              </button>
            </div>

            <div>
              <label className="block text-xs font-semibold text-slate-700 mb-1">
                Quantity
              </label>
              <input
                type="number"
                min="1"
                required
                value={qtyInput}
                onChange={(e) => setQtyInput(e.target.value)}
                className="w-full px-3 py-2 text-sm border border-slate-200 rounded-md font-mono"
              />
            </div>

            <div>
              <label className="block text-xs font-semibold text-slate-700 mb-1">
                Reason
              </label>
              <input
                type="text"
                required
                placeholder="e.g., Supplier restock, Damaged write-off"
                value={reasonInput}
                onChange={(e) => setReasonInput(e.target.value)}
                className="w-full px-3 py-2 text-sm border border-slate-200 rounded-md"
              />
            </div>

            <div className="flex justify-end gap-2">
              <button
                type="button"
                onClick={() => setAdjustTarget(null)}
                className="px-4 py-2 rounded-md border border-slate-200 text-sm font-medium text-slate-700"
              >
                Cancel
              </button>
              <button
                type="submit"
                className="px-4 py-2 rounded-md bg-[#0F2942] text-white text-sm font-semibold"
              >
                Apply Adjustment
              </button>
            </div>
          </form>
        </div>
      )}
    </div>
  );
};
