import React, { useState } from 'react';
import { Edit2, Plus } from 'lucide-react';
import { ROLE_LABELS } from '../data/mockSeed';
import { StaffUser, StoreSettings, UserRole } from '../types/pos';

interface UsersViewProps {
  users: StaffUser[];
  onSaveUser: (data: Omit<StaffUser, 'id'>, existingId?: string) => void;
}

export const UsersView: React.FC<UsersViewProps> = ({ users, onSaveUser }) => {
  const [editing, setEditing] = useState<StaffUser | null>(null);
  const [showModal, setShowModal] = useState(false);
  const [fullName, setFullName] = useState('');
  const [email, setEmail] = useState('');
  const [role, setRole] = useState<UserRole>('cashier');
  const [status, setStatus] = useState<'active' | 'inactive'>('active');

  const openModal = (user?: StaffUser) => {
    setEditing(user ?? null);
    setFullName(user?.fullName ?? '');
    setEmail(user?.email ?? '');
    setRole(user?.role ?? 'cashier');
    setStatus(user?.status ?? 'active');
    setShowModal(true);
  };

  const handleSubmit = (e: React.FormEvent) => {
    e.preventDefault();
    if (!fullName.trim() || !email.trim()) return;
    onSaveUser(
      {
        fullName: fullName.trim(),
        email: email.trim(),
        role,
        status,
      },
      editing?.id,
    );
    setShowModal(false);
  };

  return (
    <div className="max-w-4xl mx-auto p-4 lg:p-6 space-y-4">
      <div className="flex flex-wrap items-center justify-between gap-3">
        <p className="text-sm text-slate-600">
          Role presentation management (backend DRF enforces real API permissions).
        </p>
        <button
          type="button"
          onClick={() => openModal()}
          className="px-4 py-2 rounded-md bg-[#0F2942] text-white text-sm font-semibold hover:bg-[#1E4976] inline-flex items-center gap-2 whitespace-nowrap"
        >
          <Plus className="w-4 h-4" />
          Add User
        </button>
      </div>

      <div className="bg-white border border-slate-200 rounded-lg divide-y divide-slate-100">
        {users.map((u) => (
          <div
            key={u.id}
            className="p-4 flex items-center justify-between gap-4"
          >
            <div className="min-w-0">
              <div className="text-sm font-semibold text-slate-900">
                {u.fullName}
              </div>
              <div className="text-xs text-slate-500 mt-0.5">
                {u.email} · {ROLE_LABELS[u.role]} ·{' '}
                <span
                  className={
                    u.status === 'active'
                      ? 'text-emerald-700 font-medium'
                      : 'text-slate-500'
                  }
                >
                  {u.status === 'active' ? 'Active' : 'Inactive'}
                </span>
              </div>
            </div>
            <button
              type="button"
              onClick={() => openModal(u)}
              className="p-2 text-slate-500 hover:text-slate-900"
              aria-label="Edit user"
            >
              <Edit2 className="w-4 h-4" />
            </button>
          </div>
        ))}
      </div>

      {showModal && (
        <div className="fixed inset-0 z-50 flex items-center justify-center bg-slate-900/40 p-4">
          <form
            onSubmit={handleSubmit}
            className="bg-white border border-slate-200 rounded-lg max-w-md w-full p-6 space-y-4"
          >
            <h3 className="text-base font-semibold text-slate-900">
              {editing ? 'Edit Staff User' : 'Add Staff User'}
            </h3>
            <div>
              <label className="block text-xs font-semibold text-slate-700 mb-1">
                Full Name
              </label>
              <input
                type="text"
                required
                value={fullName}
                onChange={(e) => setFullName(e.target.value)}
                className="w-full px-3 py-2 text-sm border border-slate-200 rounded-md"
              />
            </div>
            <div>
              <label className="block text-xs font-semibold text-slate-700 mb-1">
                Email Address
              </label>
              <input
                type="email"
                required
                value={email}
                onChange={(e) => setEmail(e.target.value)}
                className="w-full px-3 py-2 text-sm border border-slate-200 rounded-md"
              />
            </div>
            <div className="grid grid-cols-2 gap-3">
              <div>
                <label className="block text-xs font-semibold text-slate-700 mb-1">
                  Role
                </label>
                <select
                  value={role}
                  onChange={(e) => setRole(e.target.value as UserRole)}
                  className="w-full px-3 py-2 text-sm bg-white border border-slate-200 rounded-md"
                >
                  <option value="owner_admin">Owner / Admin</option>
                  <option value="cashier">Cashier</option>
                  <option value="inventory_staff">Inventory Staff</option>
                </select>
              </div>
              <div>
                <label className="block text-xs font-semibold text-slate-700 mb-1">
                  Status
                </label>
                <select
                  value={status}
                  onChange={(e) =>
                    setStatus(e.target.value as 'active' | 'inactive')
                  }
                  className="w-full px-3 py-2 text-sm bg-white border border-slate-200 rounded-md"
                >
                  <option value="active">Active</option>
                  <option value="inactive">Inactive</option>
                </select>
              </div>
            </div>
            <div className="flex justify-end gap-2 pt-2">
              <button
                type="button"
                onClick={() => setShowModal(false)}
                className="px-4 py-2 rounded-md border border-slate-200 text-sm font-medium text-slate-700"
              >
                Cancel
              </button>
              <button
                type="submit"
                className="px-4 py-2 rounded-md bg-[#0F2942] text-white text-sm font-semibold"
              >
                {editing ? 'Save Changes' : 'Create User'}
              </button>
            </div>
          </form>
        </div>
      )}
    </div>
  );
};

interface SettingsViewProps {
  settings: StoreSettings;
  onSaveSettings: (next: StoreSettings) => void;
}

export const SettingsView: React.FC<SettingsViewProps> = ({
  settings,
  onSaveSettings,
}) => {
  const [form, setForm] = useState<StoreSettings>(settings);
  const [savedNotice, setSavedNotice] = useState(false);

  const handleSubmit = (e: React.FormEvent) => {
    e.preventDefault();
    onSaveSettings(form);
    setSavedNotice(true);
    setTimeout(() => setSavedNotice(false), 2500);
  };

  return (
    <form
      onSubmit={handleSubmit}
      className="max-w-3xl mx-auto p-4 lg:p-6 space-y-5"
    >
      {savedNotice && (
        <div className="p-3 rounded-md bg-emerald-50 border border-emerald-200 text-xs font-semibold text-emerald-800">
          Store settings saved. Currency and tax previews updated across POS.
        </div>
      )}

      <div className="bg-white border border-slate-200 rounded-lg p-6 space-y-4">
        <h2 className="text-base font-semibold text-slate-900">
          Store Profile
        </h2>
        <div>
          <label className="block text-xs font-semibold text-slate-700 mb-1">
            Store Name
          </label>
          <input
            type="text"
            required
            value={form.storeName}
            onChange={(e) => setForm({ ...form, storeName: e.target.value })}
            className="w-full px-3 py-2 text-sm border border-slate-200 rounded-md"
          />
        </div>
        <div>
          <label className="block text-xs font-semibold text-slate-700 mb-1">
            Store Address
          </label>
          <input
            type="text"
            value={form.address}
            onChange={(e) => setForm({ ...form, address: e.target.value })}
            className="w-full px-3 py-2 text-sm border border-slate-200 rounded-md"
          />
        </div>
        <div className="grid grid-cols-1 sm:grid-cols-2 gap-4">
          <div>
            <label className="block text-xs font-semibold text-slate-700 mb-1">
              Contact Phone
            </label>
            <input
              type="text"
              value={form.phone}
              onChange={(e) => setForm({ ...form, phone: e.target.value })}
              className="w-full px-3 py-2 text-sm border border-slate-200 rounded-md"
            />
          </div>
          <div>
            <label className="block text-xs font-semibold text-slate-700 mb-1">
              Contact Email
            </label>
            <input
              type="email"
              value={form.email}
              onChange={(e) => setForm({ ...form, email: e.target.value })}
              className="w-full px-3 py-2 text-sm border border-slate-200 rounded-md"
            />
          </div>
        </div>
      </div>

      <div className="bg-white border border-slate-200 rounded-lg p-6 space-y-4">
        <h2 className="text-base font-semibold text-slate-900">
          Currency &amp; Tax Configuration
        </h2>
        <div className="grid grid-cols-1 sm:grid-cols-2 gap-4">
          <div>
            <label className="block text-xs font-semibold text-slate-700 mb-1">
              Currency Code (e.g., USD, EUR, IDR)
            </label>
            <input
              type="text"
              required
              value={form.currencyCode}
              onChange={(e) =>
                setForm({
                  ...form,
                  currencyCode: e.target.value.toUpperCase(),
                })
              }
              className="w-full px-3 py-2 text-sm border border-slate-200 rounded-md font-mono"
            />
          </div>
          <div>
            <label className="block text-xs font-semibold text-slate-700 mb-1">
              Currency Symbol (e.g., $, €, Rp)
            </label>
            <input
              type="text"
              required
              value={form.currencySymbol}
              onChange={(e) =>
                setForm({ ...form, currencySymbol: e.target.value })
              }
              className="w-full px-3 py-2 text-sm border border-slate-200 rounded-md font-mono"
            />
          </div>
        </div>
        <div className="grid grid-cols-1 sm:grid-cols-2 gap-4">
          <div>
            <label className="block text-xs font-semibold text-slate-700 mb-1">
              Tax Label
            </label>
            <input
              type="text"
              required
              value={form.taxLabel}
              onChange={(e) => setForm({ ...form, taxLabel: e.target.value })}
              className="w-full px-3 py-2 text-sm border border-slate-200 rounded-md"
            />
          </div>
          <div>
            <label className="block text-xs font-semibold text-slate-700 mb-1">
              Tax Rate (%)
            </label>
            <input
              type="number"
              min="0"
              step="0.1"
              required
              value={form.taxRatePercent}
              onChange={(e) =>
                setForm({
                  ...form,
                  taxRatePercent: Math.max(0, parseFloat(e.target.value) || 0),
                })
              }
              className="w-full px-3 py-2 text-sm border border-slate-200 rounded-md font-mono"
            />
          </div>
        </div>
      </div>

      <div className="bg-white border border-slate-200 rounded-lg p-6 space-y-4">
        <h2 className="text-base font-semibold text-slate-900">
          Receipt Settings
        </h2>
        <div>
          <label className="block text-xs font-semibold text-slate-700 mb-1">
            Receipt Header Note
          </label>
          <input
            type="text"
            value={form.receiptHeader}
            onChange={(e) =>
              setForm({ ...form, receiptHeader: e.target.value })
            }
            className="w-full px-3 py-2 text-sm border border-slate-200 rounded-md"
          />
        </div>
        <div>
          <label className="block text-xs font-semibold text-slate-700 mb-1">
            Receipt Footer / Return Policy
          </label>
          <textarea
            rows={2}
            value={form.receiptFooter}
            onChange={(e) =>
              setForm({ ...form, receiptFooter: e.target.value })
            }
            className="w-full px-3 py-2 text-sm border border-slate-200 rounded-md"
          />
        </div>
      </div>

      <div className="flex justify-end">
        <button
          type="submit"
          className="px-5 py-2.5 rounded-md bg-[#0F2942] text-white text-sm font-semibold hover:bg-[#1E4976]"
        >
          Save Settings
        </button>
      </div>
    </form>
  );
};
