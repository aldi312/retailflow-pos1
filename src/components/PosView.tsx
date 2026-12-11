import React, { useMemo, useState } from 'react';
import {
  CheckCircle2,
  Minus,
  Plus,
  Printer,
  Search,
  ShoppingCart,
  Trash2,
} from 'lucide-react';
import {
  CartItem,
  Category,
  PaymentMethod,
  Product,
  StoreSettings,
  TransactionRecord,
} from '../types/pos';
import {
  formatCurrency,
  formatDateTime,
  PAYMENT_METHOD_LABELS,
} from '../utils/format';

interface PosViewProps {
  products: Product[];
  categories: Category[];
  settings: StoreSettings;
  cashierName: string;
  onSubmitTransaction: (params: {
    items: CartItem[];
    discountAmount: number;
    paymentMethod: PaymentMethod;
    amountTendered: number;
  }) => TransactionRecord;
  onGoTransactions: () => void;
}

export const PosView: React.FC<PosViewProps> = ({
  products,
  categories,
  settings,
  onSubmitTransaction,
  onGoTransactions,
}) => {
  const [search, setSearch] = useState('');
  const [selectedCategoryId, setSelectedCategoryId] = useState<string>('all');
  const [cart, setCart] = useState<CartItem[]>([]);
  const [discountType, setDiscountType] = useState<'fixed' | 'percent'>('fixed');
  const [discountValue, setDiscountValue] = useState<number>(0);
  const [paymentMethod, setPaymentMethod] = useState<PaymentMethod>('cash');
  const [showDiscountModal, setShowDiscountModal] = useState(false);
  const [discountInput, setDiscountInput] = useState('0');
  const [showCheckoutModal, setShowCheckoutModal] = useState(false);
  const [tenderedInput, setTenderedInput] = useState('');
  const [mobileCartOpen, setMobileCartOpen] = useState(false);
  const [isSubmitting, setIsSubmitting] = useState(false);
  const [errorMsg, setErrorMsg] = useState<string | null>(null);
  const [completedTxn, setCompletedTxn] = useState<TransactionRecord | null>(
    null,
  );

  const filteredProducts = useMemo(() => {
    const q = search.trim().toLowerCase();
    return products.filter((p) => {
      if (p.status !== 'active') return false;
      const catMatch =
        selectedCategoryId === 'all' || p.categoryId === selectedCategoryId;
      const queryMatch =
        q === '' ||
        p.name.toLowerCase().includes(q) ||
        p.sku.toLowerCase().includes(q) ||
        p.barcode.toLowerCase().includes(q);
      return catMatch && queryMatch;
    });
  }, [products, search, selectedCategoryId]);

  const totalUnits = cart.reduce((sum, item) => sum + item.quantity, 0);
  const subtotal = cart.reduce(
    (sum, item) => sum + item.product.sellingPrice * item.quantity,
    0,
  );
  const discountAmount = useMemo(() => {
    if (discountValue <= 0 || subtotal <= 0) return 0;
    if (discountType === 'percent') {
      return subtotal * (Math.min(discountValue, 100) / 100);
    }
    return Math.min(discountValue, subtotal);
  }, [discountType, discountValue, subtotal]);

  const taxable = Math.max(0, subtotal - discountAmount);
  const taxAmount = taxable * (settings.taxRatePercent / 100);
  const grandTotal = taxable + taxAmount;

  const addToCart = (product: Product) => {
    setErrorMsg(null);
    if (product.stockQuantity <= 0) {
      setErrorMsg(`"${product.name}" is out of stock.`);
      return;
    }
    setCart((prev) => {
      const existing = prev.find((i) => i.product.id === product.id);
      if (existing) {
        if (existing.quantity >= product.stockQuantity) {
          setErrorMsg(
            `Maximum available stock (${product.stockQuantity}) reached for "${product.name}".`,
          );
          return prev;
        }
        return prev.map((i) =>
          i.product.id === product.id ? { ...i, quantity: i.quantity + 1 } : i,
        );
      }
      return [...prev, { product, quantity: 1 }];
    });
  };

  const updateQty = (productId: string, nextQty: number) => {
    setErrorMsg(null);
    if (nextQty <= 0) {
      setCart((prev) => prev.filter((i) => i.product.id !== productId));
      return;
    }
    setCart((prev) =>
      prev.map((i) => {
        if (i.product.id !== productId) return i;
        return {
          ...i,
          quantity: Math.min(nextQty, i.product.stockQuantity),
        };
      }),
    );
  };

  const openCheckout = () => {
    setErrorMsg(null);
    setTenderedInput(grandTotal.toFixed(2));
    setMobileCartOpen(false);
    setShowCheckoutModal(true);
  };

  const handleConfirmSale = (e: React.FormEvent) => {
    e.preventDefault();
    if (isSubmitting || cart.length === 0) return;

    const tendered =
      paymentMethod === 'cash'
        ? parseFloat(tenderedInput) || 0
        : grandTotal;

    if (paymentMethod === 'cash' && tendered + 0.001 < grandTotal) {
      setErrorMsg('Cash tendered must cover the total amount.');
      return;
    }

    setIsSubmitting(true);
    try {
      const record = onSubmitTransaction({
        items: cart,
        discountAmount,
        paymentMethod,
        amountTendered: tendered,
      });
      setCompletedTxn(record);
      setCart([]);
      setDiscountValue(0);
      setShowCheckoutModal(false);
    } finally {
      setIsSubmitting(false);
    }
  };

  if (completedTxn) {
    return (
      <div className="max-w-2xl mx-auto p-4 lg:p-6 space-y-5">
        <div className="no-print bg-white border border-slate-200 rounded-lg p-6 text-center space-y-4">
          <div className="w-12 h-12 rounded-full bg-emerald-50 text-emerald-700 flex items-center justify-center mx-auto">
            <CheckCircle2 className="w-6 h-6" />
          </div>
          <div>
            <h2 className="text-xl font-bold text-slate-900">
              Transaction Completed
            </h2>
            <p className="text-sm text-slate-500 mt-1">
              Receipt <span className="font-mono">{completedTxn.receiptNumber}</span>{' '}
              recorded in demo session.
            </p>
          </div>
          <div className="flex flex-wrap justify-center gap-2 pt-1">
            <button
              type="button"
              onClick={() => setCompletedTxn(null)}
              className="px-4 py-2 rounded-md bg-[#0F2942] text-white text-sm font-semibold hover:bg-[#1E4976]"
            >
              New Sale
            </button>
            <button
              type="button"
              onClick={() => window.print()}
              className="px-4 py-2 rounded-md bg-white border border-slate-200 text-sm font-medium text-slate-700 hover:bg-slate-50 inline-flex items-center gap-2"
            >
              <Printer className="w-4 h-4" />
              Print Receipt
            </button>
            <button
              type="button"
              onClick={onGoTransactions}
              className="px-4 py-2 rounded-md bg-white border border-slate-200 text-sm font-medium text-slate-700 hover:bg-slate-50"
            >
              Transaction History
            </button>
          </div>
        </div>

        {/* Printable Receipt Card */}
        <div className="bg-white border border-slate-200 rounded-lg p-6 space-y-4">
          <div className="text-center space-y-0.5">
            <div className="text-base font-bold text-slate-900">
              {settings.storeName}
            </div>
            <div className="text-xs text-slate-500">{settings.address}</div>
            <div className="text-xs text-slate-500">{settings.phone}</div>
            {settings.receiptHeader && (
              <div className="text-xs text-slate-600 pt-1">
                {settings.receiptHeader}
              </div>
            )}
          </div>

          <div className="border-t border-b border-slate-200 py-2.5 text-xs text-slate-600 space-y-0.5 font-mono">
            <div>Receipt: {completedTxn.receiptNumber}</div>
            <div>Date: {formatDateTime(completedTxn.createdAt)}</div>
            <div>Cashier: {completedTxn.cashierName}</div>
            <div>Demo Record · Simulated Checkout</div>
          </div>

          <div className="space-y-2 text-sm">
            {completedTxn.items.map((item) => (
              <div
                key={item.productId}
                className="flex items-start justify-between gap-4"
              >
                <span className="text-slate-800">
                  {item.quantity} &times; {item.productName}
                </span>
                <span className="font-mono tabular-nums text-slate-900 shrink-0">
                  {formatCurrency(item.lineTotal, settings)}
                </span>
              </div>
            ))}
          </div>

          <div className="border-t border-slate-200 pt-3 space-y-1.5 text-sm">
            <div className="flex justify-between text-slate-600">
              <span>Subtotal</span>
              <span className="font-mono tabular-nums">
                {formatCurrency(completedTxn.subtotal, settings)}
              </span>
            </div>
            {completedTxn.discountAmount > 0 && (
              <div className="flex justify-between text-emerald-700">
                <span>Discount</span>
                <span className="font-mono tabular-nums">
                  -{formatCurrency(completedTxn.discountAmount, settings)}
                </span>
              </div>
            )}
            <div className="flex justify-between text-slate-600">
              <span>{settings.taxLabel}</span>
              <span className="font-mono tabular-nums">
                {formatCurrency(completedTxn.taxAmount, settings)}
              </span>
            </div>
            <div className="flex justify-between text-base font-bold text-slate-900 pt-1 border-t border-slate-200">
              <span>Grand Total</span>
              <span className="font-mono tabular-nums">
                {formatCurrency(completedTxn.grandTotal, settings)}
              </span>
            </div>
            <div className="flex justify-between text-xs text-slate-500 pt-1">
              <span>
                Paid ({PAYMENT_METHOD_LABELS[completedTxn.paymentMethod]})
              </span>
              <span className="font-mono tabular-nums">
                {formatCurrency(completedTxn.amountTendered, settings)}
              </span>
            </div>
            {completedTxn.changeDue > 0 && (
              <div className="flex justify-between text-xs font-medium text-emerald-700">
                <span>Change Due</span>
                <span className="font-mono tabular-nums">
                  {formatCurrency(completedTxn.changeDue, settings)}
                </span>
              </div>
            )}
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

  const cartPanelContent = (
    <div className="bg-white border border-slate-200 rounded-lg flex flex-col h-full">
      <div className="px-4 py-3 border-b border-slate-200 flex items-center justify-between">
        <h2 className="text-sm font-semibold text-slate-900">
          Current Cart ({totalUnits})
        </h2>
        {cart.length > 0 && (
          <button
            type="button"
            onClick={() => {
              setCart([]);
              setDiscountValue(0);
            }}
            className="text-xs font-medium text-slate-500 hover:text-red-700"
          >
            Clear
          </button>
        )}
      </div>

      <div className="flex-1 overflow-y-auto p-3 divide-y divide-slate-100">
        {cart.length === 0 ? (
          <div className="h-full flex flex-col items-center justify-center text-center py-12 px-4">
            <ShoppingCart className="w-8 h-8 text-slate-300 mb-2" />
            <div className="text-sm font-medium text-slate-700">
              Cart is empty
            </div>
            <div className="text-xs text-slate-500 mt-0.5">
              Select products from the catalog to build an order.
            </div>
          </div>
        ) : (
          cart.map((item) => (
            <div
              key={item.product.id}
              className="py-2.5 flex items-center justify-between gap-2"
            >
              <div className="min-w-0 flex-1">
                <div className="text-sm font-medium text-slate-900 truncate">
                  {item.product.name}
                </div>
                <div className="text-xs text-slate-500 font-mono tabular-nums">
                  {formatCurrency(item.product.sellingPrice, settings)} each
                </div>
              </div>

              <div className="flex items-center gap-1 shrink-0">
                <button
                  type="button"
                  onClick={() =>
                    updateQty(item.product.id, item.quantity - 1)
                  }
                  className="p-1 rounded border border-slate-200 text-slate-600 hover:bg-slate-50"
                  aria-label="Decrease quantity"
                >
                  <Minus className="w-3.5 h-3.5" />
                </button>
                <span className="w-7 text-center text-xs font-semibold font-mono tabular-nums">
                  {item.quantity}
                </span>
                <button
                  type="button"
                  disabled={item.quantity >= item.product.stockQuantity}
                  onClick={() =>
                    updateQty(item.product.id, item.quantity + 1)
                  }
                  className="p-1 rounded border border-slate-200 text-slate-600 hover:bg-slate-50 disabled:opacity-40"
                  aria-label="Increase quantity"
                >
                  <Plus className="w-3.5 h-3.5" />
                </button>
              </div>

              <div className="w-16 text-right text-sm font-semibold text-slate-900 font-mono tabular-nums shrink-0">
                {formatCurrency(
                  item.product.sellingPrice * item.quantity,
                  settings,
                )}
              </div>

              <button
                type="button"
                onClick={() => updateQty(item.product.id, 0)}
                className="p-1 text-slate-400 hover:text-red-700"
                aria-label="Remove item"
              >
                <Trash2 className="w-4 h-4" />
              </button>
            </div>
          ))
        )}
      </div>

      <div className="p-4 border-t border-slate-200 space-y-2.5 bg-slate-50/60">
        <div className="flex justify-between text-sm text-slate-600">
          <span>Subtotal</span>
          <span className="font-mono tabular-nums">
            {formatCurrency(subtotal, settings)}
          </span>
        </div>

        <div className="flex justify-between text-sm">
          <button
            type="button"
            disabled={cart.length === 0}
            onClick={() => {
              setDiscountInput(discountValue > 0 ? String(discountValue) : '');
              setShowDiscountModal(true);
            }}
            className="text-blue-700 font-medium hover:underline disabled:opacity-50"
          >
            {discountAmount > 0 ? 'Edit Discount' : 'Add Discount'}
          </button>
          <span className="font-mono tabular-nums text-emerald-700">
            -{formatCurrency(discountAmount, settings)}
          </span>
        </div>

        <div className="flex justify-between text-sm text-slate-600">
          <span>
            Est. {settings.taxLabel} ({settings.taxRatePercent}%)
          </span>
          <span className="font-mono tabular-nums">
            {formatCurrency(taxAmount, settings)}
          </span>
        </div>

        <div className="flex justify-between items-baseline pt-2 border-t border-slate-200">
          <span className="text-sm font-semibold text-slate-900">
            Estimated Total
          </span>
          <span className="text-xl font-bold text-slate-900 font-mono tabular-nums">
            {formatCurrency(grandTotal, settings)}
          </span>
        </div>

        <div>
          <label className="block text-xs font-medium text-slate-600 mb-1">
            Payment Method
          </label>
          <select
            value={paymentMethod}
            onChange={(e) => setPaymentMethod(e.target.value as PaymentMethod)}
            className="w-full px-3 py-2 text-sm bg-white border border-slate-200 rounded-md focus:outline-none focus:border-[#0F2942]"
          >
            <option value="cash">Cash</option>
            <option value="card">Card</option>
            <option value="transfer">Bank Transfer</option>
            <option value="ewallet">E-Wallet</option>
          </select>
        </div>

        <button
          type="button"
          disabled={cart.length === 0 || isSubmitting}
          onClick={openCheckout}
          className="w-full py-2.5 px-4 rounded-md bg-[#0F2942] text-white text-sm font-semibold hover:bg-[#1E4976] disabled:opacity-50 transition-colors"
        >
          Checkout · {formatCurrency(grandTotal, settings)}
        </button>
      </div>
    </div>
  );

  return (
    <div className="max-w-[1400px] mx-auto p-4 lg:p-6">
      {errorMsg && (
        <div className="mb-4 p-3 rounded-md bg-red-50 border border-red-200 text-xs font-medium text-red-700 flex justify-between items-center">
          <span>{errorMsg}</span>
          <button
            type="button"
            onClick={() => setErrorMsg(null)}
            className="text-red-800 underline ml-3"
          >
            Dismiss
          </button>
        </div>
      )}

      <div className="flex flex-col lg:flex-row gap-6 items-start">
        {/* Product Browser */}
        <div className="flex-1 w-full space-y-4">
          <div className="relative">
            <Search className="w-4 h-4 text-slate-400 absolute left-3 top-3" />
            <input
              type="text"
              value={search}
              onChange={(e) => setSearch(e.target.value)}
              placeholder="Scan barcode or search product name / SKU..."
              className="w-full pl-9 pr-3 py-2.5 text-sm bg-white border border-slate-200 rounded-md focus:outline-none focus:border-[#0F2942]"
            />
          </div>

          <div className="flex items-center gap-1.5 overflow-x-auto pb-1">
            <button
              type="button"
              onClick={() => setSelectedCategoryId('all')}
              className={`px-3 py-1.5 rounded-md text-xs font-medium transition-colors whitespace-nowrap shrink-0 ${
                selectedCategoryId === 'all'
                  ? 'bg-[#0F2942] text-white'
                  : 'bg-white border border-slate-200 text-slate-600 hover:text-slate-900'
              }`}
            >
              All Products
            </button>
            {categories.map((cat) => (
              <button
                key={cat.id}
                type="button"
                onClick={() => setSelectedCategoryId(cat.id)}
                className={`px-3 py-1.5 rounded-md text-xs font-medium transition-colors whitespace-nowrap shrink-0 ${
                  selectedCategoryId === cat.id
                    ? 'bg-[#0F2942] text-white'
                    : 'bg-white border border-slate-200 text-slate-600 hover:text-slate-900'
                }`}
              >
                {cat.name}
              </button>
            ))}
          </div>

          {filteredProducts.length === 0 ? (
            <div className="bg-white border border-slate-200 rounded-lg p-10 text-center text-sm text-slate-500">
              No active products match your search or category filter.
            </div>
          ) : (
            <div className="grid grid-cols-2 sm:grid-cols-3 xl:grid-cols-4 gap-3">
              {filteredProducts.map((product) => {
                const outOfStock = product.stockQuantity <= 0;
                const lowStock =
                  !outOfStock &&
                  product.stockQuantity <= product.lowStockThreshold;
                return (
                  <button
                    key={product.id}
                    type="button"
                    disabled={outOfStock}
                    onClick={() => addToCart(product)}
                    className={`text-left bg-white border border-slate-200 rounded-lg p-3.5 flex flex-col justify-between min-h-[120px] transition-colors ${
                      outOfStock
                        ? 'opacity-50 cursor-not-allowed'
                        : 'hover:border-[#0F2942]'
                    }`}
                  >
                    <div>
                      <div className="flex items-center justify-between gap-2 text-xs">
                        <span className="font-mono text-slate-500">
                          {product.sku}
                        </span>
                        <span
                          className={`font-mono tabular-nums font-medium ${
                            outOfStock
                              ? 'text-red-700'
                              : lowStock
                                ? 'text-amber-700'
                                : 'text-slate-500'
                          }`}
                        >
                          {outOfStock ? 'Out' : `${product.stockQuantity} left`}
                        </span>
                      </div>
                      <div className="mt-1.5 text-sm font-semibold text-slate-900 line-clamp-2">
                        {product.name}
                      </div>
                    </div>

                    <div className="mt-3 flex items-center justify-between">
                      <span className="text-sm font-bold text-slate-900 font-mono tabular-nums">
                        {formatCurrency(product.sellingPrice, settings)}
                      </span>
                      {!outOfStock && (
                        <span className="text-xs font-medium text-[#0F2942]">
                          + Add
                        </span>
                      )}
                    </div>
                  </button>
                );
              })}
            </div>
          )}
        </div>

        {/* Desktop Split Cart */}
        <div className="hidden lg:block w-[370px] shrink-0 sticky top-4 h-[calc(100vh-140px)]">
          {cartPanelContent}
        </div>
      </div>

      {/* Mobile Sticky Cart Summary */}
      <div className="lg:hidden fixed bottom-14 inset-x-0 bg-white border-t border-slate-200 px-4 py-2.5 flex items-center justify-between z-20">
        <div>
          <div className="text-xs text-slate-500">{totalUnits} items in cart</div>
          <div className="text-base font-bold text-slate-900 font-mono tabular-nums">
            {formatCurrency(grandTotal, settings)}
          </div>
        </div>
        <button
          type="button"
          onClick={() => setMobileCartOpen(true)}
          className="px-4 py-2 rounded-md bg-[#0F2942] text-white text-xs font-semibold"
        >
          View Cart
        </button>
      </div>

      {/* Mobile Cart Drawer */}
      {mobileCartOpen && (
        <div className="lg:hidden fixed inset-0 z-50 bg-slate-900/40 flex items-end">
          <div className="w-full h-[85vh] bg-white rounded-t-xl p-3 flex flex-col">
            <div className="flex justify-end pb-2">
              <button
                type="button"
                onClick={() => setMobileCartOpen(false)}
                className="text-xs font-medium text-slate-600 px-2 py-1"
              >
                Close
              </button>
            </div>
            <div className="flex-1 min-h-0">{cartPanelContent}</div>
          </div>
        </div>
      )}

      {/* Discount Modal */}
      {showDiscountModal && (
        <div className="fixed inset-0 z-50 flex items-center justify-center bg-slate-900/40 p-4">
          <div className="bg-white border border-slate-200 rounded-lg max-w-sm w-full p-5 space-y-4">
            <h3 className="text-base font-semibold text-slate-900">
              Apply Cart Discount
            </h3>
            <div className="grid grid-cols-2 gap-1 p-1 bg-slate-100 rounded-md">
              <button
                type="button"
                onClick={() => setDiscountType('fixed')}
                className={`py-1.5 text-xs font-medium rounded ${
                  discountType === 'fixed'
                    ? 'bg-white text-slate-900'
                    : 'text-slate-600'
                }`}
              >
                Fixed Amount
              </button>
              <button
                type="button"
                onClick={() => setDiscountType('percent')}
                className={`py-1.5 text-xs font-medium rounded ${
                  discountType === 'percent'
                    ? 'bg-white text-slate-900'
                    : 'text-slate-600'
                }`}
              >
                Percentage (%)
              </button>
            </div>
            <input
              type="number"
              min="0"
              step="0.01"
              value={discountInput}
              onChange={(e) => setDiscountInput(e.target.value)}
              className="w-full px-3 py-2 text-sm border border-slate-200 rounded-md font-mono"
            />
            <div className="flex justify-end gap-2">
              <button
                type="button"
                onClick={() => {
                  setDiscountValue(0);
                  setShowDiscountModal(false);
                }}
                className="px-3 py-2 text-xs font-medium text-slate-600"
              >
                Remove
              </button>
              <button
                type="button"
                onClick={() => {
                  setDiscountValue(Math.max(0, parseFloat(discountInput) || 0));
                  setShowDiscountModal(false);
                }}
                className="px-4 py-2 rounded-md bg-[#0F2942] text-white text-xs font-semibold"
              >
                Apply
              </button>
            </div>
          </div>
        </div>
      )}

      {/* Checkout Confirmation Modal */}
      {showCheckoutModal && (
        <div className="fixed inset-0 z-50 flex items-center justify-center bg-slate-900/40 p-4">
          <form
            onSubmit={handleConfirmSale}
            className="bg-white border border-slate-200 rounded-lg max-w-md w-full p-6 space-y-4"
          >
            <h3 className="text-base font-semibold text-slate-900">
              Confirm Checkout
            </h3>
            <div className="text-xs text-slate-500">
              {totalUnits} items · {PAYMENT_METHOD_LABELS[paymentMethod]}
            </div>
            <div className="bg-slate-50 border border-slate-200 rounded-md p-4 flex items-center justify-between">
              <span className="text-sm font-medium text-slate-700">
                Amount Due (Est.)
              </span>
              <span className="text-xl font-bold text-slate-900 font-mono tabular-nums">
                {formatCurrency(grandTotal, settings)}
              </span>
            </div>

            {paymentMethod === 'cash' && (
              <div className="space-y-2">
                <label className="block text-xs font-semibold text-slate-700">
                  Cash Tendered
                </label>
                <input
                  type="number"
                  step="0.01"
                  value={tenderedInput}
                  onChange={(e) => setTenderedInput(e.target.value)}
                  className="w-full px-3 py-2 text-sm border border-slate-200 rounded-md font-mono"
                />
                <div className="flex justify-between text-xs text-slate-600">
                  <span>Estimated Change</span>
                  <span className="font-mono font-semibold text-emerald-700">
                    {formatCurrency(
                      Math.max(0, (parseFloat(tenderedInput) || 0) - grandTotal),
                      settings,
                    )}
                  </span>
                </div>
              </div>
            )}

            <p className="text-xs text-slate-500">
              In production mode, totals and stock deductions are verified
              atomically by the Django REST Framework backend.
            </p>

            <div className="flex justify-end gap-2 pt-2">
              <button
                type="button"
                onClick={() => setShowCheckoutModal(false)}
                className="px-4 py-2 rounded-md border border-slate-200 text-sm font-medium text-slate-700"
              >
                Cancel
              </button>
              <button
                type="submit"
                disabled={isSubmitting}
                className="px-4 py-2 rounded-md bg-[#0F2942] text-white text-sm font-semibold hover:bg-[#1E4976] disabled:opacity-50"
              >
                {isSubmitting ? 'Processing...' : 'Complete Sale'}
              </button>
            </div>
          </form>
        </div>
      )}
    </div>
  );
};
