import React, { useState } from 'react';
import {
  BarChart3,
  Boxes,
  FolderKanban,
  LayoutDashboard,
  LogOut,
  Menu,
  Package,
  ReceiptText,
  Settings,
  ShoppingCart,
  Users,
  X,
} from 'lucide-react';
import { ROLE_LABELS, ROLE_NAV_ACCESS } from '../data/mockSeed';
import { AppView, AuthUser, StoreSettings } from '../types/pos';

interface LayoutShellProps {
  user: AuthUser;
  settings: StoreSettings;
  activeView: AppView;
  onNavigate: (view: AppView) => void;
  onLogout: () => void;
  children: React.ReactNode;
}

interface NavItem {
  id: AppView;
  label: string;
  icon: React.ComponentType<{ className?: string }>;
}

const NAV_ITEMS: NavItem[] = [
  { id: 'dashboard', label: 'Dashboard', icon: LayoutDashboard },
  { id: 'pos', label: 'Point of Sale', icon: ShoppingCart },
  { id: 'products', label: 'Products', icon: Package },
  { id: 'categories', label: 'Categories', icon: FolderKanban },
  { id: 'inventory', label: 'Inventory', icon: Boxes },
  { id: 'transactions', label: 'Transactions', icon: ReceiptText },
  { id: 'reports', label: 'Reports', icon: BarChart3 },
  { id: 'users', label: 'Users', icon: Users },
  { id: 'settings', label: 'Settings', icon: Settings },
];

const VIEW_TITLES: Record<AppView, string> = {
  dashboard: 'Dashboard',
  pos: 'Point of Sale',
  pos_success: 'Transaction Complete',
  products: 'Products',
  product_detail: 'Product Details',
  product_form: 'Product Editor',
  categories: 'Categories',
  inventory: 'Inventory',
  transactions: 'Transactions',
  transaction_detail: 'Transaction Receipt',
  reports: 'Sales Reports',
  users: 'User Management',
  settings: 'Store Settings',
};

export const LayoutShell: React.FC<LayoutShellProps> = ({
  user,
  settings,
  activeView,
  onNavigate,
  onLogout,
  children,
}) => {
  const [mobileMenuOpen, setMobileMenuOpen] = useState(false);
  const [confirmLogout, setConfirmLogout] = useState(false);

  const allowedIds = ROLE_NAV_ACCESS[user.role];
  const visibleNav = NAV_ITEMS.filter((item) => allowedIds.includes(item.id));
  const mobileBottomItems = visibleNav.slice(0, 4);

  const isSelected = (itemId: AppView) => {
    if (itemId === 'products') {
      return (
        activeView === 'products' ||
        activeView === 'product_detail' ||
        activeView === 'product_form'
      );
    }
    if (itemId === 'pos') {
      return activeView === 'pos' || activeView === 'pos_success';
    }
    if (itemId === 'transactions') {
      return activeView === 'transactions' || activeView === 'transaction_detail';
    }
    return activeView === itemId;
  };

  const handleNav = (view: AppView) => {
    setMobileMenuOpen(false);
    onNavigate(view);
  };

  return (
    <div className="min-h-screen flex flex-col bg-slate-50 text-slate-900">
      {/* Prototype / Demo Notice */}
      <div className="no-print bg-amber-50 border-b border-amber-200 px-4 py-1.5 text-center text-xs font-medium text-amber-800">
        Prototype Demo Mode · Sample retail data active · Flutter Web source code exported in{' '}
        <span className="font-mono">retailflow_pos/</span>
      </div>

      <div className="flex-1 flex min-h-0">
        {/* Desktop Sidebar */}
        <aside className="no-print hidden lg:flex lg:w-64 lg:flex-col bg-white border-r border-slate-200 shrink-0">
          <div className="h-16 px-5 flex items-center gap-3 border-b border-slate-200">
            <div className="w-8 h-8 rounded-md bg-[#0F2942] text-white flex items-center justify-center font-bold text-sm shrink-0">
              RF
            </div>
            <div className="min-w-0">
              <div className="text-sm font-bold text-slate-900 truncate">
                RetailFlow POS
              </div>
              <div className="text-xs text-slate-500 truncate">
                {settings.storeName}
              </div>
            </div>
          </div>

          <nav className="flex-1 p-3 space-y-1 overflow-y-auto">
            {visibleNav.map((item) => {
              const Icon = item.icon;
              const active = isSelected(item.id);
              return (
                <button
                  key={item.id}
                  type="button"
                  onClick={() => handleNav(item.id)}
                  className={`w-full flex items-center gap-3 px-3 py-2.5 rounded-md text-sm font-medium transition-colors whitespace-nowrap ${
                    active
                      ? 'bg-[#0F2942]/8 text-[#0F2942]'
                      : 'text-slate-600 hover:bg-slate-100 hover:text-slate-900'
                  }`}
                >
                  <Icon className="w-4 h-4 shrink-0" />
                  <span>{item.label}</span>
                </button>
              );
            })}
          </nav>

          <div className="p-3 border-t border-slate-200">
            <button
              type="button"
              onClick={() => setConfirmLogout(true)}
              className="w-full flex items-center gap-3 px-3 py-2.5 rounded-md text-sm font-medium text-red-700 hover:bg-red-50 transition-colors whitespace-nowrap"
            >
              <LogOut className="w-4 h-4 shrink-0" />
              <span>Sign Out</span>
            </button>
          </div>
        </aside>

        {/* Mobile Drawer */}
        {mobileMenuOpen && (
          <div className="no-print fixed inset-0 z-50 lg:hidden flex">
            <div
              className="fixed inset-0 bg-slate-900/40"
              onClick={() => setMobileMenuOpen(false)}
            />
            <div className="relative w-72 max-w-[85vw] bg-white h-full border-r border-slate-200 flex flex-col">
              <div className="h-14 px-4 flex items-center justify-between border-b border-slate-200">
                <span className="font-bold text-slate-900">RetailFlow POS</span>
                <button
                  type="button"
                  onClick={() => setMobileMenuOpen(false)}
                  className="p-2 text-slate-500 hover:text-slate-900"
                  aria-label="Close navigation"
                >
                  <X className="w-5 h-5" />
                </button>
              </div>
              <nav className="flex-1 p-3 space-y-1 overflow-y-auto">
                {visibleNav.map((item) => {
                  const Icon = item.icon;
                  const active = isSelected(item.id);
                  return (
                    <button
                      key={item.id}
                      type="button"
                      onClick={() => handleNav(item.id)}
                      className={`w-full flex items-center gap-3 px-3 py-2.5 rounded-md text-sm font-medium whitespace-nowrap ${
                        active
                          ? 'bg-[#0F2942]/8 text-[#0F2942]'
                          : 'text-slate-600 hover:bg-slate-100'
                      }`}
                    >
                      <Icon className="w-4 h-4 shrink-0" />
                      <span>{item.label}</span>
                    </button>
                  );
                })}
              </nav>
              <div className="p-3 border-t border-slate-200">
                <button
                  type="button"
                  onClick={() => {
                    setMobileMenuOpen(false);
                    setConfirmLogout(true);
                  }}
                  className="w-full flex items-center gap-3 px-3 py-2.5 rounded-md text-sm font-medium text-red-700 hover:bg-red-50"
                >
                  <LogOut className="w-4 h-4 shrink-0" />
                  <span>Sign Out</span>
                </button>
              </div>
            </div>
          </div>
        )}

        {/* Main Viewport */}
        <div className="flex-1 flex flex-col min-w-0">
          <header className="no-print h-16 bg-white border-b border-slate-200 px-4 lg:px-6 flex items-center justify-between gap-4 shrink-0">
            <div className="flex items-center gap-3 min-w-0">
              <button
                type="button"
                onClick={() => setMobileMenuOpen(true)}
                className="lg:hidden p-2 -ml-2 rounded-md text-slate-600 hover:bg-slate-100"
                aria-label="Open menu"
              >
                <Menu className="w-5 h-5" />
              </button>
              <div className="min-w-0">
                <div className="flex items-center gap-2 text-sm text-slate-500">
                  <span className="hidden sm:inline truncate">
                    {settings.storeName}
                  </span>
                  <span className="hidden sm:inline" aria-hidden="true">
                    /
                  </span>
                  <h1 className="text-base font-semibold text-slate-900 truncate">
                    {VIEW_TITLES[activeView]}
                  </h1>
                </div>
              </div>
            </div>

            <div className="flex items-center gap-4 shrink-0">
              <div className="hidden sm:block text-right">
                <div className="text-sm font-medium text-slate-900 leading-tight">
                  {user.fullName}
                </div>
                <div className="text-xs text-slate-500 leading-tight">
                  {ROLE_LABELS[user.role]}
                </div>
              </div>
              {allowedIds.includes('pos') && activeView !== 'pos' && (
                <button
                  type="button"
                  onClick={() => handleNav('pos')}
                  className="px-4 py-2 rounded-md bg-[#0F2942] text-white text-xs font-semibold hover:bg-[#1E4976] transition-colors whitespace-nowrap shrink-0"
                >
                  Open POS
                </button>
              )}
            </div>
          </header>

          <main className="flex-1 min-h-0 overflow-y-auto pb-20 lg:pb-6">
            {children}
          </main>

          {/* Compact Mobile Bottom Navigation */}
          <nav className="no-print lg:hidden fixed bottom-0 inset-x-0 bg-white border-t border-slate-200 grid grid-cols-4 h-14 z-30">
            {mobileBottomItems.map((item) => {
              const Icon = item.icon;
              const active = isSelected(item.id);
              return (
                <button
                  key={item.id}
                  type="button"
                  onClick={() => handleNav(item.id)}
                  className={`flex flex-col items-center justify-center gap-0.5 text-[11px] font-medium ${
                    active ? 'text-[#0F2942]' : 'text-slate-500'
                  }`}
                >
                  <Icon className="w-4 h-4" />
                  <span className="truncate max-w-[76px]">{item.label}</span>
                </button>
              );
            })}
          </nav>
        </div>
      </div>

      {/* Sign Out Confirmation Modal */}
      {confirmLogout && (
        <div className="fixed inset-0 z-50 flex items-center justify-center bg-slate-900/40 p-4">
          <div className="bg-white border border-slate-200 rounded-lg max-w-sm w-full p-6">
            <h2 className="text-base font-semibold text-slate-900">Sign Out</h2>
            <p className="mt-2 text-sm text-slate-600">
              Are you sure you want to end your current RetailFlow POS session?
            </p>
            <div className="mt-5 flex justify-end gap-2">
              <button
                type="button"
                onClick={() => setConfirmLogout(false)}
                className="px-4 py-2 rounded-md border border-slate-200 text-sm font-medium text-slate-700 hover:bg-slate-50"
              >
                Cancel
              </button>
              <button
                type="button"
                onClick={() => {
                  setConfirmLogout(false);
                  onLogout();
                }}
                className="px-4 py-2 rounded-md bg-red-700 text-white text-sm font-medium hover:bg-red-800"
              >
                Sign Out
              </button>
            </div>
          </div>
        </div>
      )}
    </div>
  );
};
