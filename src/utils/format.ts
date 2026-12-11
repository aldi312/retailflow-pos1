import { PaymentMethod, PaymentStatus, StoreSettings } from '../types/pos';

export function formatCurrency(amount: number, settings: StoreSettings): string {
  const zeroDecimal =
    settings.currencyCode.toUpperCase() === 'JPY' ||
    settings.currencyCode.toUpperCase() === 'IDR';
  const digits = zeroDecimal ? 0 : 2;
  const formatted = amount.toLocaleString('en-US', {
    minimumFractionDigits: digits,
    maximumFractionDigits: digits,
  });
  return `${settings.currencySymbol}${formatted}`;
}

export function formatDateTime(iso: string): string {
  const date = new Date(iso);
  return date.toLocaleString('en-US', {
    month: 'short',
    day: 'numeric',
    year: 'numeric',
    hour: '2-digit',
    minute: '2-digit',
  });
}

export const PAYMENT_METHOD_LABELS: Record<PaymentMethod, string> = {
  cash: 'Cash',
  card: 'Card',
  transfer: 'Bank Transfer',
  ewallet: 'E-Wallet',
};

export const PAYMENT_STATUS_LABELS: Record<PaymentStatus, string> = {
  paid: 'Paid',
  pending: 'Pending',
  refunded: 'Refunded',
  voided: 'Voided',
};
