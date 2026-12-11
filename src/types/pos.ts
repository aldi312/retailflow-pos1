export type UserRole = 'owner_admin' | 'cashier' | 'inventory_staff';

export type AppView =
  | 'dashboard'
  | 'pos'
  | 'pos_success'
  | 'products'
  | 'product_detail'
  | 'product_form'
  | 'categories'
  | 'inventory'
  | 'transactions'
  | 'transaction_detail'
  | 'reports'
  | 'users'
  | 'settings';

export interface AuthUser {
  id: string;
  fullName: string;
  email: string;
  role: UserRole;
  storeName: string;
}

export interface Category {
  id: string;
  name: string;
  description: string;
}

export interface Product {
  id: string;
  name: string;
  sku: string;
  barcode: string;
  categoryId: string;
  sellingPrice: number;
  costPrice: number;
  stockQuantity: number;
  lowStockThreshold: number;
  status: 'active' | 'inactive';
  description: string;
}

export interface StockMovement {
  id: string;
  productId: string;
  productName: string;
  sku: string;
  type: 'stock_in' | 'stock_out';
  quantityDelta: number;
  resultingStock: number;
  reason: string;
  performedBy: string;
  createdAt: string;
}

export type PaymentMethod = 'cash' | 'card' | 'transfer' | 'ewallet';
export type PaymentStatus = 'paid' | 'pending' | 'refunded' | 'voided';

export interface CartItem {
  product: Product;
  quantity: number;
}

export interface TransactionLineItem {
  productId: string;
  productName: string;
  sku: string;
  unitPrice: number;
  quantity: number;
  lineTotal: number;
}

export interface TransactionRecord {
  id: string;
  receiptNumber: string;
  cashierName: string;
  items: TransactionLineItem[];
  subtotal: number;
  discountAmount: number;
  taxAmount: number;
  grandTotal: number;
  paymentMethod: PaymentMethod;
  paymentStatus: PaymentStatus;
  amountTendered: number;
  changeDue: number;
  createdAt: string;
  isDemoRecord: boolean;
}

export interface StaffUser {
  id: string;
  fullName: string;
  email: string;
  role: UserRole;
  status: 'active' | 'inactive';
}

export interface StoreSettings {
  storeName: string;
  address: string;
  phone: string;
  email: string;
  currencyCode: string;
  currencySymbol: string;
  taxLabel: string;
  taxRatePercent: number;
  receiptHeader: string;
  receiptFooter: string;
}

export type ReportPeriod = 'daily' | 'weekly' | 'monthly';
