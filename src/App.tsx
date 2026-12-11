import { useState } from 'react';
import { AuthViews } from './components/AuthViews';
import { CategoriesView, ProductsView } from './components/CatalogViews';
import { DashboardView } from './components/DashboardView';
import { InventoryView } from './components/InventoryView';
import { LayoutShell } from './components/LayoutShell';
import { PosView } from './components/PosView';
import {
  ReportsView,
  TransactionsView,
} from './components/TransactionsAndReportsViews';
import { SettingsView, UsersView } from './components/AdminViews';
import {
  DEMO_ACCOUNTS,
  INITIAL_CATEGORIES,
  INITIAL_MOVEMENTS,
  INITIAL_PRODUCTS,
  INITIAL_SETTINGS,
  INITIAL_TRANSACTIONS,
  INITIAL_USERS,
  ROLE_NAV_ACCESS,
} from './data/mockSeed';
import {
  AppView,
  AuthUser,
  CartItem,
  Category,
  PaymentMethod,
  Product,
  StaffUser,
  StockMovement,
  StoreSettings,
  TransactionRecord,
} from './types/pos';

export default function App() {
  const [user, setUser] = useState<AuthUser | null>(DEMO_ACCOUNTS[0]);
  const [activeView, setActiveView] = useState<AppView>('dashboard');
  const [categories, setCategories] = useState<Category[]>(INITIAL_CATEGORIES);
  const [products, setProducts] = useState<Product[]>(INITIAL_PRODUCTS);
  const [movements, setMovements] =
    useState<StockMovement[]>(INITIAL_MOVEMENTS);
  const [transactions, setTransactions] =
    useState<TransactionRecord[]>(INITIAL_TRANSACTIONS);
  const [staffUsers, setStaffUsers] = useState<StaffUser[]>(INITIAL_USERS);
  const [settings, setSettings] = useState<StoreSettings>(INITIAL_SETTINGS);

  const [selectedProductId, setSelectedProductId] = useState<string | null>(
    null,
  );
  const [productMode, setProductMode] = useState<'list' | 'detail' | 'form'>(
    'list',
  );
  const [selectedTransactionId, setSelectedTransactionId] = useState<
    string | null
  >(null);

  if (!user) {
    return (
      <AuthViews
        onLogin={(loggedIn) => {
          setUser(loggedIn);
          if (loggedIn.role === 'cashier') {
            setActiveView('pos');
          } else if (loggedIn.role === 'inventory_staff') {
            setActiveView('inventory');
          } else {
            setActiveView('dashboard');
          }
        }}
      />
    );
  }

  const handleNavigate = (view: AppView) => {
    const allowed = ROLE_NAV_ACCESS[user.role];
    if (view === 'product_form' || view === 'product_detail') {
      if (!allowed.includes('products')) return;
    } else if (!allowed.includes(view) && view !== 'transaction_detail') {
      return;
    }

    if (view === 'products') {
      setProductMode('list');
      setSelectedProductId(null);
    } else if (view === 'product_form') {
      setProductMode('form');
      setSelectedProductId(null);
      setActiveView('products');
      return;
    } else if (view === 'transactions') {
      setSelectedTransactionId(null);
    }
    setActiveView(view);
  };

  const handleSaveProduct = (
    data: Omit<Product, 'id'>,
    existingId?: string,
  ) => {
    if (existingId) {
      setProducts((prev) =>
        prev.map((p) => (p.id === existingId ? { ...data, id: existingId } : p)),
      );
    } else {
      setProducts((prev) => [
        { ...data, id: `prod-${Date.now()}` },
        ...prev,
      ]);
    }
    setProductMode('list');
    setSelectedProductId(null);
  };

  const handleDeleteProduct = (id: string) => {
    setProducts((prev) => prev.filter((p) => p.id !== id));
    setProductMode('list');
    setSelectedProductId(null);
  };

  const handleSaveCategory = (
    data: Omit<Category, 'id'>,
    existingId?: string,
  ) => {
    if (existingId) {
      setCategories((prev) =>
        prev.map((c) => (c.id === existingId ? { ...data, id: existingId } : c)),
      );
    } else {
      setCategories((prev) => [
        ...prev,
        { ...data, id: `cat-${Date.now()}` },
      ]);
    }
  };

  const handleDeleteCategory = (id: string) => {
    setCategories((prev) => prev.filter((c) => c.id !== id));
  };

  const handleAdjustStock = ({
    productId,
    type,
    quantity,
    reason,
  }: {
    productId: string;
    type: 'stock_in' | 'stock_out';
    quantity: number;
    reason: string;
  }): string | null => {
    const target = products.find((p) => p.id === productId);
    if (!target) return 'Product not found.';
    const delta = type === 'stock_in' ? quantity : -quantity;
    if (target.stockQuantity + delta < 0) {
      return 'Cannot deduct more stock than currently available.';
    }

    const resultingStock = target.stockQuantity + delta;
    setProducts((prev) =>
      prev.map((p) =>
        p.id === productId ? { ...p, stockQuantity: resultingStock } : p,
      ),
    );
    setMovements((prev) => [
      {
        id: `mov-${Date.now()}`,
        productId: target.id,
        productName: target.name,
        sku: target.sku,
        type,
        quantityDelta: delta,
        resultingStock,
        reason,
        performedBy: user.fullName,
        createdAt: new Date().toISOString(),
      },
      ...prev,
    ]);
    return null;
  };

  const handleSubmitPosTransaction = ({
    items,
    discountAmount,
    paymentMethod,
    amountTendered,
  }: {
    items: CartItem[];
    discountAmount: number;
    paymentMethod: PaymentMethod;
    amountTendered: number;
  }): TransactionRecord => {
    const subtotal = items.reduce(
      (sum, i) => sum + i.product.sellingPrice * i.quantity,
      0,
    );
    const clampedDiscount = Math.min(discountAmount, subtotal);
    const taxable = Math.max(0, subtotal - clampedDiscount);
    const taxAmount = taxable * (settings.taxRatePercent / 100);
    const grandTotal = taxable + taxAmount;
    const tendered = paymentMethod === 'cash' ? amountTendered : grandTotal;
    const now = new Date();

    const record: TransactionRecord = {
      id: `txn-${now.getTime()}`,
      receiptNumber: `DEMO-${String(now.getTime()).slice(-5)}`,
      cashierName: user.fullName,
      items: items.map((i) => ({
        productId: i.product.id,
        productName: i.product.name,
        sku: i.product.sku,
        unitPrice: i.product.sellingPrice,
        quantity: i.quantity,
        lineTotal: i.product.sellingPrice * i.quantity,
      })),
      subtotal,
      discountAmount: clampedDiscount,
      taxAmount,
      grandTotal,
      paymentMethod,
      paymentStatus: 'paid',
      amountTendered: tendered,
      changeDue: Math.max(0, tendered - grandTotal),
      createdAt: now.toISOString(),
      isDemoRecord: true,
    };

    // Synchronize demo stock & movement history
    setProducts((prev) =>
      prev.map((p) => {
        const line = items.find((i) => i.product.id === p.id);
        if (!line) return p;
        return {
          ...p,
          stockQuantity: Math.max(0, p.stockQuantity - line.quantity),
        };
      }),
    );

    const newMovements: StockMovement[] = items.map((i) => ({
      id: `mov-${now.getTime()}-${i.product.id}`,
      productId: i.product.id,
      productName: i.product.name,
      sku: i.product.sku,
      type: 'stock_out',
      quantityDelta: -i.quantity,
      resultingStock: Math.max(0, i.product.stockQuantity - i.quantity),
      reason: `POS Sale ${record.receiptNumber}`,
      performedBy: user.fullName,
      createdAt: now.toISOString(),
    }));

    setMovements((prev) => [...newMovements, ...prev]);
    setTransactions((prev) => [record, ...prev]);
    return record;
  };

  const handleSaveUser = (
    data: Omit<StaffUser, 'id'>,
    existingId?: string,
  ) => {
    if (existingId) {
      setStaffUsers((prev) =>
        prev.map((u) => (u.id === existingId ? { ...data, id: existingId } : u)),
      );
    } else {
      setStaffUsers((prev) => [
        ...prev,
        { ...data, id: `usr-${Date.now()}` },
      ]);
    }
  };

  return (
    <LayoutShell
      user={user}
      settings={settings}
      activeView={activeView}
      onNavigate={handleNavigate}
      onLogout={() => setUser(null)}
    >
      {activeView === 'dashboard' && (
        <DashboardView
          role={user.role}
          products={products}
          transactions={transactions}
          settings={settings}
          onNavigate={handleNavigate}
          onSelectTransaction={(id) => {
            setSelectedTransactionId(id);
            setActiveView('transaction_detail');
          }}
        />
      )}

      {activeView === 'pos' && (
        <PosView
          products={products}
          categories={categories}
          settings={settings}
          cashierName={user.fullName}
          onSubmitTransaction={handleSubmitPosTransaction}
          onGoTransactions={() => handleNavigate('transactions')}
        />
      )}

      {activeView === 'products' && (
        <ProductsView
          products={products}
          categories={categories}
          settings={settings}
          mode={productMode}
          selectedProductId={selectedProductId}
          onSelectProduct={(id) => {
            setSelectedProductId(id);
            setProductMode('detail');
          }}
          onOpenCreate={() => {
            setSelectedProductId(null);
            setProductMode('form');
          }}
          onOpenEdit={(id) => {
            setSelectedProductId(id);
            setProductMode('form');
          }}
          onBackToList={() => {
            setProductMode('list');
            setSelectedProductId(null);
          }}
          onSaveProduct={handleSaveProduct}
          onDeleteProduct={handleDeleteProduct}
        />
      )}

      {activeView === 'categories' && (
        <CategoriesView
          categories={categories}
          products={products}
          onSaveCategory={handleSaveCategory}
          onDeleteCategory={handleDeleteCategory}
        />
      )}

      {activeView === 'inventory' && (
        <InventoryView
          products={products}
          categories={categories}
          movements={movements}
          onAdjustStock={handleAdjustStock}
        />
      )}

      {(activeView === 'transactions' ||
        activeView === 'transaction_detail') && (
        <TransactionsView
          transactions={transactions}
          settings={settings}
          selectedTransactionId={selectedTransactionId}
          onSelectTransaction={(id) => {
            setSelectedTransactionId(id);
            setActiveView('transaction_detail');
          }}
          onBackToList={() => {
            setSelectedTransactionId(null);
            setActiveView('transactions');
          }}
        />
      )}

      {activeView === 'reports' && <ReportsView settings={settings} />}

      {activeView === 'users' && (
        <UsersView users={staffUsers} onSaveUser={handleSaveUser} />
      )}

      {activeView === 'settings' && (
        <SettingsView settings={settings} onSaveSettings={setSettings} />
      )}
    </LayoutShell>
  );
}
