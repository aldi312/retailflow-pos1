import React, { useState } from 'react';
import { Eye, EyeOff, Lock, Mail } from 'lucide-react';
import { DEMO_ACCOUNTS, ROLE_LABELS } from '../data/mockSeed';
import { AuthUser } from '../types/pos';

interface AuthViewsProps {
  onLogin: (user: AuthUser) => void;
}

export const AuthViews: React.FC<AuthViewsProps> = ({ onLogin }) => {
  const [mode, setMode] = useState<'login' | 'forgot'>('login');
  const [email, setEmail] = useState('owner@retailflow.demo');
  const [password, setPassword] = useState('demo1234');
  const [showPassword, setShowPassword] = useState(false);
  const [error, setError] = useState<string | null>(null);
  const [resetSent, setResetSent] = useState(false);

  const handleLoginSubmit = (e: React.FormEvent) => {
    e.preventDefault();
    setError(null);
    const matched = DEMO_ACCOUNTS.find(
      (u) => u.email.toLowerCase() === email.trim().toLowerCase(),
    );
    if (!matched || password.length < 6) {
      setError(
        'Invalid demo credentials. Select one of the Demo Role accounts below.',
      );
      return;
    }
    onLogin(matched);
  };

  const handleForgotSubmit = (e: React.FormEvent) => {
    e.preventDefault();
    if (!email.trim().includes('@')) {
      setError('Enter a valid email address.');
      return;
    }
    setError(null);
    setResetSent(true);
  };

  return (
    <div className="min-h-screen flex flex-col bg-slate-50">
      <div className="bg-amber-50 border-b border-amber-200 px-4 py-1.5 text-center text-xs font-medium text-amber-800">
        Prototype Demo Mode · Interactive UI Preview (Flutter Web source code in{' '}
        <span className="font-mono">retailflow_pos/</span>)
      </div>

      <div className="flex-1 flex items-center justify-center p-6">
        <div className="w-full max-w-md space-y-5">
          <div className="flex items-center justify-center gap-3">
            <div className="w-10 h-10 rounded-lg bg-[#0F2942] text-white flex items-center justify-center font-bold text-base">
              RF
            </div>
            <div>
              <div className="text-xl font-bold text-slate-900">
                RetailFlow POS
              </div>
              <div className="text-xs text-slate-500">
                Point of Sale &amp; Inventory Management
              </div>
            </div>
          </div>

          <div className="bg-white border border-slate-200 rounded-lg p-6">
            {mode === 'login' ? (
              <form onSubmit={handleLoginSubmit} className="space-y-4">
                <div>
                  <h1 className="text-lg font-semibold text-slate-900">
                    Sign in to your store
                  </h1>
                  <p className="text-sm text-slate-500 mt-0.5">
                    Enter your staff credentials to continue.
                  </p>
                </div>

                {error && (
                  <div className="p-3 rounded-md bg-red-50 border border-red-200 text-xs font-medium text-red-700">
                    {error}
                  </div>
                )}

                <div>
                  <label className="block text-xs font-semibold text-slate-700 mb-1.5">
                    Email Address
                  </label>
                  <div className="relative">
                    <Mail className="w-4 h-4 text-slate-400 absolute left-3 top-3" />
                    <input
                      type="email"
                      value={email}
                      onChange={(e) => setEmail(e.target.value)}
                      required
                      className="w-full pl-9 pr-3 py-2.5 text-sm border border-slate-200 rounded-md focus:outline-none focus:border-[#0F2942]"
                      placeholder="name@store.com"
                    />
                  </div>
                </div>

                <div>
                  <label className="block text-xs font-semibold text-slate-700 mb-1.5">
                    Password
                  </label>
                  <div className="relative">
                    <Lock className="w-4 h-4 text-slate-400 absolute left-3 top-3" />
                    <input
                      type={showPassword ? 'text' : 'password'}
                      value={password}
                      onChange={(e) => setPassword(e.target.value)}
                      required
                      className="w-full pl-9 pr-10 py-2.5 text-sm border border-slate-200 rounded-md focus:outline-none focus:border-[#0F2942]"
                    />
                    <button
                      type="button"
                      onClick={() => setShowPassword((v) => !v)}
                      className="absolute right-2.5 top-2.5 text-slate-400 hover:text-slate-700"
                      aria-label="Toggle password visibility"
                    >
                      {showPassword ? (
                        <EyeOff className="w-4 h-4" />
                      ) : (
                        <Eye className="w-4 h-4" />
                      )}
                    </button>
                  </div>
                </div>

                <div className="flex justify-end">
                  <button
                    type="button"
                    onClick={() => {
                      setError(null);
                      setResetSent(false);
                      setMode('forgot');
                    }}
                    className="text-xs font-medium text-[#0F2942] hover:underline"
                  >
                    Forgot password?
                  </button>
                </div>

                <button
                  type="submit"
                  className="w-full py-2.5 px-4 rounded-md bg-[#0F2942] text-white text-sm font-semibold hover:bg-[#1E4976] transition-colors"
                >
                  Sign In
                </button>
              </form>
            ) : resetSent ? (
              <div className="space-y-4 text-center py-2">
                <h2 className="text-lg font-semibold text-slate-900">
                  Reset instructions sent
                </h2>
                <p className="text-sm text-slate-600">
                  If an account exists for <span className="font-medium">{email}</span>,
                  reset instructions have been prepared.
                </p>
                <button
                  type="button"
                  onClick={() => setMode('login')}
                  className="w-full py-2.5 px-4 rounded-md bg-[#0F2942] text-white text-sm font-semibold hover:bg-[#1E4976]"
                >
                  Back to Sign In
                </button>
              </div>
            ) : (
              <form onSubmit={handleForgotSubmit} className="space-y-4">
                <div>
                  <h1 className="text-lg font-semibold text-slate-900">
                    Reset Password
                  </h1>
                  <p className="text-sm text-slate-500 mt-0.5">
                    Enter your account email to receive reset instructions.
                  </p>
                </div>
                {error && (
                  <div className="p-3 rounded-md bg-red-50 border border-red-200 text-xs font-medium text-red-700">
                    {error}
                  </div>
                )}
                <div>
                  <label className="block text-xs font-semibold text-slate-700 mb-1.5">
                    Email Address
                  </label>
                  <input
                    type="email"
                    value={email}
                    onChange={(e) => setEmail(e.target.value)}
                    required
                    className="w-full px-3 py-2.5 text-sm border border-slate-200 rounded-md focus:outline-none focus:border-[#0F2942]"
                  />
                </div>
                <button
                  type="submit"
                  className="w-full py-2.5 px-4 rounded-md bg-[#0F2942] text-white text-sm font-semibold hover:bg-[#1E4976]"
                >
                  Send Reset Link
                </button>
                <button
                  type="button"
                  onClick={() => setMode('login')}
                  className="w-full py-2 text-xs font-medium text-slate-600 hover:text-slate-900"
                >
                  Back to Sign In
                </button>
              </form>
            )}
          </div>

          {mode === 'login' && (
            <div className="bg-slate-100 border border-slate-200 rounded-lg p-4">
              <div className="text-xs font-semibold text-slate-900">
                Demo Role Quick Fill
              </div>
              <p className="text-xs text-slate-500 mt-0.5 mb-3">
                Test role-based navigation as Owner, Cashier, or Inventory Staff:
              </p>
              <div className="flex flex-wrap gap-2">
                {DEMO_ACCOUNTS.map((acc) => (
                  <button
                    key={acc.id}
                    type="button"
                    onClick={() => {
                      setEmail(acc.email);
                      setPassword('demo1234');
                      setError(null);
                    }}
                    className="px-3 py-1.5 rounded-md bg-white border border-slate-200 text-xs font-medium text-slate-700 hover:border-[#0F2942] hover:text-[#0F2942] transition-colors whitespace-nowrap"
                  >
                    {ROLE_LABELS[acc.role]}
                  </button>
                ))}
              </div>
            </div>
          )}
        </div>
      </div>
    </div>
  );
};
