import React, { useMemo, useState } from 'react';
import { ArrowLeft, Edit2, Image as ImageIcon, Plus, Search, Trash2 } from 'lucide-react';
import { Category, Product, StoreSettings } from '../types/pos';
import { formatCurrency } from '../utils/format';

interface ProductsViewProps {
  products: Product[];
  categories: Category[];
  settings: StoreSettings;
  mode: 'list' | 'detail' | 'form';
  selectedProductId: string | null;
  onSelectProduct: (id: string) => void;
  onOpenCreate: () => void;
  onOpenEdit: (id: string) => void;
  onBackToList: () => void;
  onSaveProduct: (product: Omit<Product, 'id'>, existingId?: string) => void;
  onDeleteProduct: (id: string) => void;
}

export const ProductsView: React.FC<ProductsViewProps> = ({
  products,
  categories,
  settings,
  mode,
  selectedProductId,
  onSelectProduct,
  onOpenCreate,
  onOpenEdit,
  onBackToList,
  onSaveProduct,
  onDeleteProduct,
}) => {
  const [search, setSearch] = useState('');
  const [categoryFilter, setCategoryFilter] = useState('all');
  const [deleteTarget, setDeleteTarget] = useState<Product | null>(null);

  const selectedProduct = products.find((p) => p.id === selectedProductId);

  const categoryName = (id: string) =>
    categories.find((c) => c.id === id)?.name ?? 'Uncategorized';

  const filtered = useMemo(() => {
    const q = search.trim().toLowerCase();
    return products.filter((p) => {
      const catMatch = categoryFilter === 'all' || p.categoryId === categoryFilter;
      const qMatch =
        q === '' ||
        p.name.toLowerCase().includes(q) ||
        p.sku.toLowerCase().includes(q) ||
        p.barcode.toLowerCase().includes(q);
      return catMatch && qMatch;
    });
  }, [products, search, categoryFilter]);

  if (mode === 'form') {
    return (
      <ProductForm
        existing={selectedProduct}
        categories={categories}
        onCancel={onBackToList}
        onSave={(data) => onSaveProduct(data, selectedProduct?.id)}
      />
    );
  }

  if (mode === 'detail' && selectedProduct) {
    return (
      <div className="max-w-4xl mx-auto p-4 lg:p-6 space-y-5">
        <div className="flex flex-wrap items-center justify-between gap-3">
          <button
            type="button"
            onClick={onBackToList}
            className="px-3 py-2 rounded-md bg-white border border-slate-200 text-sm font-medium text-slate-700 hover:bg-slate-50 inline-flex items-center gap-2"
          >
            <ArrowLeft className="w-4 h-4" />
            Back to Products
          </button>
          <div className="flex items-center gap-2">
            <button
              type="button"
              onClick={() => onOpenEdit(selectedProduct.id)}
              className="px-3.5 py-2 rounded-md bg-white border border-slate-200 text-sm font-medium text-slate-700 hover:bg-slate-50 inline-flex items-center gap-2"
            >
              <Edit2 className="w-4 h-4" />
              Edit
            </button>
            <button
              type="button"
              onClick={() => setDeleteTarget(selectedProduct)}
              className="px-3.5 py-2 rounded-md bg-white border border-red-200 text-sm font-medium text-red-700 hover:bg-red-50 inline-flex items-center gap-2"
            >
              <Trash2 className="w-4 h-4" />
              Delete
            </button>
          </div>
        </div>

        <div className="bg-white border border-slate-200 rounded-lg p-6 space-y-6">
          <div className="flex items-start gap-4">
            <div className="w-16 h-16 rounded-lg bg-slate-100 border border-slate-200 flex items-center justify-center text-slate-400 shrink-0">
              <ImageIcon className="w-7 h-7" />
            </div>
            <div>
              <h2 className="text-xl font-bold text-slate-900">
                {selectedProduct.name}
              </h2>
              <div className="mt-1 text-xs text-slate-500">
                {categoryName(selectedProduct.categoryId)} ·{' '}
                {selectedProduct.status === 'active' ? 'Active' : 'Inactive'} ·{' '}
                {selectedProduct.stockQuantity <= 0
                  ? 'Out of Stock'
                  : selectedProduct.stockQuantity <=
                      selectedProduct.lowStockThreshold
                    ? 'Low Stock'
                    : 'In Stock'}
              </div>
            </div>
          </div>

          <div className="grid grid-cols-2 sm:grid-cols-3 gap-6 border-t border-slate-200 pt-5">
            <div>
              <div className="text-xs text-slate-500">SKU</div>
              <div className="mt-1 text-sm font-semibold text-slate-900 font-mono">
                {selectedProduct.sku}
              </div>
            </div>
            <div>
              <div className="text-xs text-slate-500">Barcode</div>
              <div className="mt-1 text-sm font-semibold text-slate-900 font-mono">
                {selectedProduct.barcode || '—'}
              </div>
            </div>
            <div>
              <div className="text-xs text-slate-500">Selling Price</div>
              <div className="mt-1 text-sm font-semibold text-slate-900 font-mono tabular-nums">
                {formatCurrency(selectedProduct.sellingPrice, settings)}
              </div>
            </div>
            <div>
              <div className="text-xs text-slate-500">Cost Price</div>
              <div className="mt-1 text-sm font-semibold text-slate-900 font-mono tabular-nums">
                {formatCurrency(selectedProduct.costPrice, settings)}
              </div>
            </div>
            <div>
              <div className="text-xs text-slate-500">Stock Quantity</div>
              <div className="mt-1 text-sm font-semibold text-slate-900 font-mono tabular-nums">
                {selectedProduct.stockQuantity} units
              </div>
            </div>
            <div>
              <div className="text-xs text-slate-500">Low-Stock Alert</div>
              <div className="mt-1 text-sm font-semibold text-slate-900 font-mono tabular-nums">
                {selectedProduct.lowStockThreshold} units
              </div>
            </div>
          </div>

          {selectedProduct.description && (
            <div className="border-t border-slate-200 pt-4">
              <div className="text-xs font-semibold text-slate-700">
                Description
              </div>
              <p className="mt-1 text-sm text-slate-600">
                {selectedProduct.description}
              </p>
            </div>
          )}
        </div>

        {deleteTarget && (
          <div className="fixed inset-0 z-50 flex items-center justify-center bg-slate-900/40 p-4">
            <div className="bg-white border border-slate-200 rounded-lg max-w-sm w-full p-6">
              <h3 className="text-base font-semibold text-slate-900">
                Delete Product
              </h3>
              <p className="mt-2 text-sm text-slate-600">
                Remove &ldquo;{deleteTarget.name}&rdquo; from your demo catalog?
              </p>
              <div className="mt-5 flex justify-end gap-2">
                <button
                  type="button"
                  onClick={() => setDeleteTarget(null)}
                  className="px-4 py-2 rounded-md border border-slate-200 text-sm font-medium text-slate-700"
                >
                  Cancel
                </button>
                <button
                  type="button"
                  onClick={() => {
                    onDeleteProduct(deleteTarget.id);
                    setDeleteTarget(null);
                  }}
                  className="px-4 py-2 rounded-md bg-red-700 text-white text-sm font-medium"
                >
                  Delete
                </button>
              </div>
            </div>
          </div>
        )}
      </div>
    );
  }

  return (
    <div className="max-w-[1200px] mx-auto p-4 lg:p-6 space-y-4">
      <div className="flex flex-col sm:flex-row gap-3">
        <div className="relative flex-1">
          <Search className="w-4 h-4 text-slate-400 absolute left-3 top-3" />
          <input
            type="text"
            value={search}
            onChange={(e) => setSearch(e.target.value)}
            placeholder="Search by product name, SKU, or barcode..."
            className="w-full pl-9 pr-3 py-2.5 text-sm bg-white border border-slate-200 rounded-md focus:outline-none focus:border-[#0F2942]"
          />
        </div>
        <select
          value={categoryFilter}
          onChange={(e) => setCategoryFilter(e.target.value)}
          className="px-3 py-2.5 text-sm bg-white border border-slate-200 rounded-md focus:outline-none focus:border-[#0F2942]"
        >
          <option value="all">All Categories</option>
          {categories.map((c) => (
            <option key={c.id} value={c.id}>
              {c.name}
            </option>
          ))}
        </select>
        <button
          type="button"
          onClick={onOpenCreate}
          className="px-4 py-2.5 rounded-md bg-[#0F2942] text-white text-sm font-semibold hover:bg-[#1E4976] inline-flex items-center justify-center gap-2 whitespace-nowrap shrink-0"
        >
          <Plus className="w-4 h-4" />
          Add Product
        </button>
      </div>

      {filtered.length === 0 ? (
        <div className="bg-white border border-slate-200 rounded-lg p-12 text-center space-y-3">
          <div className="text-sm font-semibold text-slate-900">
            No products found
          </div>
          <p className="text-xs text-slate-500">
            Add a product or clear your search and category filter.
          </p>
        </div>
      ) : (
        <>
          {/* Mobile Cards */}
          <div className="md:hidden space-y-2.5">
            {filtered.map((p) => (
              <button
                key={p.id}
                type="button"
                onClick={() => onSelectProduct(p.id)}
                className="w-full text-left bg-white border border-slate-200 rounded-lg p-4 space-y-1.5"
              >
                <div className="flex justify-between gap-2">
                  <span className="text-sm font-semibold text-slate-900">
                    {p.name}
                  </span>
                  <span className="text-sm font-bold text-slate-900 font-mono tabular-nums shrink-0">
                    {formatCurrency(p.sellingPrice, settings)}
                  </span>
                </div>
                <div className="text-xs text-slate-500">
                  <span className="font-mono">{p.sku}</span> ·{' '}
                  {categoryName(p.categoryId)} ·{' '}
                  <span
                    className={
                      p.stockQuantity <= 0
                        ? 'text-red-700 font-medium'
                        : p.stockQuantity <= p.lowStockThreshold
                          ? 'text-amber-700 font-medium'
                          : ''
                    }
                  >
                    {p.stockQuantity} in stock
                  </span>
                </div>
              </button>
            ))}
          </div>

          {/* Desktop Table */}
          <div className="hidden md:block bg-white border border-slate-200 rounded-lg overflow-hidden">
            <table className="w-full text-left border-collapse">
              <thead>
                <tr className="bg-slate-50 border-b border-slate-200 text-xs font-semibold text-slate-600">
                  <th className="py-3 px-4">Product</th>
                  <th className="py-3 px-4">SKU / Barcode</th>
                  <th className="py-3 px-4">Category</th>
                  <th className="py-3 px-4 text-right">Price</th>
                  <th className="py-3 px-4 text-right">Stock</th>
                  <th className="py-3 px-4">Status</th>
                </tr>
              </thead>
              <tbody className="divide-y divide-slate-100 text-sm">
                {filtered.map((p) => (
                  <tr
                    key={p.id}
                    onClick={() => onSelectProduct(p.id)}
                    className="hover:bg-slate-50 cursor-pointer transition-colors"
                  >
                    <td className="py-3 px-4 font-medium text-slate-900">
                      {p.name}
                    </td>
                    <td className="py-3 px-4 font-mono text-xs text-slate-600">
                      {p.sku} {p.barcode ? `· ${p.barcode}` : ''}
                    </td>
                    <td className="py-3 px-4 text-slate-600">
                      {categoryName(p.categoryId)}
                    </td>
                    <td className="py-3 px-4 text-right font-mono tabular-nums font-semibold text-slate-900">
                      {formatCurrency(p.sellingPrice, settings)}
                    </td>
                    <td
                      className={`py-3 px-4 text-right font-mono tabular-nums font-medium ${
                        p.stockQuantity <= 0
                          ? 'text-red-700'
                          : p.stockQuantity <= p.lowStockThreshold
                            ? 'text-amber-700'
                            : 'text-slate-700'
                      }`}
                    >
                      {p.stockQuantity}
                    </td>
                    <td className="py-3 px-4 text-xs font-medium">
                      <span
                        className={
                          p.status === 'active'
                            ? 'text-emerald-700'
                            : 'text-slate-500'
                        }
                      >
                        {p.status === 'active' ? 'Active' : 'Inactive'}
                      </span>
                    </td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
        </>
      )}
    </div>
  );
};

interface ProductFormProps {
  existing?: Product;
  categories: Category[];
  onCancel: () => void;
  onSave: (data: Omit<Product, 'id'>) => void;
}

const ProductForm: React.FC<ProductFormProps> = ({
  existing,
  categories,
  onCancel,
  onSave,
}) => {
  const [name, setName] = useState(existing?.name ?? '');
  const [sku, setSku] = useState(existing?.sku ?? '');
  const [barcode, setBarcode] = useState(existing?.barcode ?? '');
  const [categoryId, setCategoryId] = useState(
    existing?.categoryId ?? categories[0]?.id ?? '',
  );
  const [sellingPrice, setSellingPrice] = useState(
    existing ? String(existing.sellingPrice) : '0.00',
  );
  const [costPrice, setCostPrice] = useState(
    existing ? String(existing.costPrice) : '0.00',
  );
  const [stockQuantity, setStockQuantity] = useState(
    existing ? String(existing.stockQuantity) : '0',
  );
  const [lowStockThreshold, setLowStockThreshold] = useState(
    existing ? String(existing.lowStockThreshold) : '10',
  );
  const [status, setStatus] = useState<'active' | 'inactive'>(
    existing?.status ?? 'active',
  );
  const [description, setDescription] = useState(existing?.description ?? '');

  const handleSubmit = (e: React.FormEvent) => {
    e.preventDefault();
    if (!name.trim() || !sku.trim()) return;
    onSave({
      name: name.trim(),
      sku: sku.trim(),
      barcode: barcode.trim(),
      categoryId,
      sellingPrice: Math.max(0, parseFloat(sellingPrice) || 0),
      costPrice: Math.max(0, parseFloat(costPrice) || 0),
      stockQuantity: Math.max(0, parseInt(stockQuantity, 10) || 0),
      lowStockThreshold: Math.max(0, parseInt(lowStockThreshold, 10) || 0),
      status,
      description: description.trim(),
    });
  };

  return (
    <div className="max-w-3xl mx-auto p-4 lg:p-6 space-y-4">
      <div className="flex items-center gap-3">
        <button
          type="button"
          onClick={onCancel}
          className="px-3 py-2 rounded-md bg-white border border-slate-200 text-sm font-medium text-slate-700"
        >
          Back
        </button>
        <h2 className="text-lg font-bold text-slate-900">
          {existing ? 'Edit Product' : 'Add Product'}
        </h2>
      </div>

      <form
        onSubmit={handleSubmit}
        className="bg-white border border-slate-200 rounded-lg p-6 space-y-4"
      >
        <div className="h-24 rounded-md bg-slate-50 border border-dashed border-slate-300 flex flex-col items-center justify-center text-slate-500 text-xs">
          <ImageIcon className="w-5 h-5 mb-1 text-slate-400" />
          Product Image Placeholder (Upload via DRF Media API)
        </div>

        <div>
          <label className="block text-xs font-semibold text-slate-700 mb-1">
            Product Name
          </label>
          <input
            type="text"
            required
            value={name}
            onChange={(e) => setName(e.target.value)}
            className="w-full px-3 py-2 text-sm border border-slate-200 rounded-md"
          />
        </div>

        <div className="grid grid-cols-1 sm:grid-cols-2 gap-4">
          <div>
            <label className="block text-xs font-semibold text-slate-700 mb-1">
              SKU
            </label>
            <input
              type="text"
              required
              value={sku}
              onChange={(e) => setSku(e.target.value)}
              className="w-full px-3 py-2 text-sm border border-slate-200 rounded-md font-mono"
            />
          </div>
          <div>
            <label className="block text-xs font-semibold text-slate-700 mb-1">
              Barcode
            </label>
            <input
              type="text"
              value={barcode}
              onChange={(e) => setBarcode(e.target.value)}
              className="w-full px-3 py-2 text-sm border border-slate-200 rounded-md font-mono"
            />
          </div>
        </div>

        <div className="grid grid-cols-1 sm:grid-cols-2 gap-4">
          <div>
            <label className="block text-xs font-semibold text-slate-700 mb-1">
              Category
            </label>
            <select
              value={categoryId}
              onChange={(e) => setCategoryId(e.target.value)}
              className="w-full px-3 py-2 text-sm bg-white border border-slate-200 rounded-md"
            >
              {categories.map((c) => (
                <option key={c.id} value={c.id}>
                  {c.name}
                </option>
              ))}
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

        <div className="grid grid-cols-1 sm:grid-cols-2 gap-4">
          <div>
            <label className="block text-xs font-semibold text-slate-700 mb-1">
              Selling Price
            </label>
            <input
              type="number"
              min="0"
              step="0.01"
              required
              value={sellingPrice}
              onChange={(e) => setSellingPrice(e.target.value)}
              className="w-full px-3 py-2 text-sm border border-slate-200 rounded-md font-mono"
            />
          </div>
          <div>
            <label className="block text-xs font-semibold text-slate-700 mb-1">
              Cost Price
            </label>
            <input
              type="number"
              min="0"
              step="0.01"
              required
              value={costPrice}
              onChange={(e) => setCostPrice(e.target.value)}
              className="w-full px-3 py-2 text-sm border border-slate-200 rounded-md font-mono"
            />
          </div>
        </div>

        <div className="grid grid-cols-1 sm:grid-cols-2 gap-4">
          <div>
            <label className="block text-xs font-semibold text-slate-700 mb-1">
              Stock Quantity
            </label>
            <input
              type="number"
              min="0"
              required
              value={stockQuantity}
              onChange={(e) => setStockQuantity(e.target.value)}
              className="w-full px-3 py-2 text-sm border border-slate-200 rounded-md font-mono"
            />
          </div>
          <div>
            <label className="block text-xs font-semibold text-slate-700 mb-1">
              Low-Stock Threshold
            </label>
            <input
              type="number"
              min="0"
              required
              value={lowStockThreshold}
              onChange={(e) => setLowStockThreshold(e.target.value)}
              className="w-full px-3 py-2 text-sm border border-slate-200 rounded-md font-mono"
            />
          </div>
        </div>

        <div>
          <label className="block text-xs font-semibold text-slate-700 mb-1">
            Description
          </label>
          <textarea
            rows={3}
            value={description}
            onChange={(e) => setDescription(e.target.value)}
            className="w-full px-3 py-2 text-sm border border-slate-200 rounded-md"
          />
        </div>

        <div className="flex justify-end gap-2 pt-2">
          <button
            type="button"
            onClick={onCancel}
            className="px-4 py-2 rounded-md border border-slate-200 text-sm font-medium text-slate-700"
          >
            Cancel
          </button>
          <button
            type="submit"
            className="px-4 py-2 rounded-md bg-[#0F2942] text-white text-sm font-semibold hover:bg-[#1E4976]"
          >
            {existing ? 'Save Changes' : 'Create Product'}
          </button>
        </div>
      </form>
    </div>
  );
};

interface CategoriesViewProps {
  categories: Category[];
  products: Product[];
  onSaveCategory: (data: Omit<Category, 'id'>, existingId?: string) => void;
  onDeleteCategory: (id: string) => void;
}

export const CategoriesView: React.FC<CategoriesViewProps> = ({
  categories,
  products,
  onSaveCategory,
  onDeleteCategory,
}) => {
  const [search, setSearch] = useState('');
  const [editing, setEditing] = useState<Category | null>(null);
  const [showForm, setShowForm] = useState(false);
  const [nameInput, setNameInput] = useState('');
  const [descInput, setDescInput] = useState('');
  const [deleteTarget, setDeleteTarget] = useState<Category | null>(null);

  const filtered = categories.filter((c) => {
    const q = search.trim().toLowerCase();
    return (
      q === '' ||
      c.name.toLowerCase().includes(q) ||
      c.description.toLowerCase().includes(q)
    );
  });

  const openModal = (cat?: Category) => {
    setEditing(cat ?? null);
    setNameInput(cat?.name ?? '');
    setDescInput(cat?.description ?? '');
    setShowForm(true);
  };

  const handleSave = (e: React.FormEvent) => {
    e.preventDefault();
    if (!nameInput.trim()) return;
    onSaveCategory(
      { name: nameInput.trim(), description: descInput.trim() },
      editing?.id,
    );
    setShowForm(false);
  };

  return (
    <div className="max-w-4xl mx-auto p-4 lg:p-6 space-y-4">
      <div className="flex flex-col sm:flex-row gap-3">
        <div className="relative flex-1">
          <Search className="w-4 h-4 text-slate-400 absolute left-3 top-3" />
          <input
            type="text"
            value={search}
            onChange={(e) => setSearch(e.target.value)}
            placeholder="Search categories..."
            className="w-full pl-9 pr-3 py-2.5 text-sm bg-white border border-slate-200 rounded-md focus:outline-none focus:border-[#0F2942]"
          />
        </div>
        <button
          type="button"
          onClick={() => openModal()}
          className="px-4 py-2.5 rounded-md bg-[#0F2942] text-white text-sm font-semibold hover:bg-[#1E4976] inline-flex items-center justify-center gap-2 whitespace-nowrap shrink-0"
        >
          <Plus className="w-4 h-4" />
          Add Category
        </button>
      </div>

      <div className="bg-white border border-slate-200 rounded-lg divide-y divide-slate-100">
        {filtered.length === 0 ? (
          <div className="p-10 text-center text-sm text-slate-500">
            No categories found.
          </div>
        ) : (
          filtered.map((cat) => {
            const count = products.filter((p) => p.categoryId === cat.id).length;
            return (
              <div
                key={cat.id}
                className="p-4 flex items-center justify-between gap-4"
              >
                <div className="min-w-0">
                  <div className="flex items-center gap-2">
                    <span className="text-sm font-semibold text-slate-900">
                      {cat.name}
                    </span>
                    <span className="text-xs text-slate-500">
                      · {count} products
                    </span>
                  </div>
                  {cat.description && (
                    <p className="text-xs text-slate-500 mt-0.5">
                      {cat.description}
                    </p>
                  )}
                </div>
                <div className="flex items-center gap-1 shrink-0">
                  <button
                    type="button"
                    onClick={() => openModal(cat)}
                    className="p-2 text-slate-500 hover:text-slate-900"
                    aria-label="Edit category"
                  >
                    <Edit2 className="w-4 h-4" />
                  </button>
                  <button
                    type="button"
                    onClick={() => setDeleteTarget(cat)}
                    className="p-2 text-slate-400 hover:text-red-700"
                    aria-label="Delete category"
                  >
                    <Trash2 className="w-4 h-4" />
                  </button>
                </div>
              </div>
            );
          })
        )}
      </div>

      {showForm && (
        <div className="fixed inset-0 z-50 flex items-center justify-center bg-slate-900/40 p-4">
          <form
            onSubmit={handleSave}
            className="bg-white border border-slate-200 rounded-lg max-w-md w-full p-6 space-y-4"
          >
            <h3 className="text-base font-semibold text-slate-900">
              {editing ? 'Edit Category' : 'Add Category'}
            </h3>
            <div>
              <label className="block text-xs font-semibold text-slate-700 mb-1">
                Category Name
              </label>
              <input
                type="text"
                required
                value={nameInput}
                onChange={(e) => setNameInput(e.target.value)}
                className="w-full px-3 py-2 text-sm border border-slate-200 rounded-md"
              />
            </div>
            <div>
              <label className="block text-xs font-semibold text-slate-700 mb-1">
                Description
              </label>
              <textarea
                rows={3}
                value={descInput}
                onChange={(e) => setDescInput(e.target.value)}
                className="w-full px-3 py-2 text-sm border border-slate-200 rounded-md"
              />
            </div>
            <div className="flex justify-end gap-2">
              <button
                type="button"
                onClick={() => setShowForm(false)}
                className="px-4 py-2 rounded-md border border-slate-200 text-sm font-medium text-slate-700"
              >
                Cancel
              </button>
              <button
                type="submit"
                className="px-4 py-2 rounded-md bg-[#0F2942] text-white text-sm font-semibold"
              >
                {editing ? 'Save Changes' : 'Create'}
              </button>
            </div>
          </form>
        </div>
      )}

      {deleteTarget && (
        <div className="fixed inset-0 z-50 flex items-center justify-center bg-slate-900/40 p-4">
          <div className="bg-white border border-slate-200 rounded-lg max-w-sm w-full p-6">
            <h3 className="text-base font-semibold text-slate-900">
              Delete Category
            </h3>
            <p className="mt-2 text-sm text-slate-600">
              Delete &ldquo;{deleteTarget.name}&rdquo;? Products in this category
              may need reassignment.
            </p>
            <div className="mt-5 flex justify-end gap-2">
              <button
                type="button"
                onClick={() => setDeleteTarget(null)}
                className="px-4 py-2 rounded-md border border-slate-200 text-sm font-medium text-slate-700"
              >
                Cancel
              </button>
              <button
                type="button"
                onClick={() => {
                  onDeleteCategory(deleteTarget.id);
                  setDeleteTarget(null);
                }}
                className="px-4 py-2 rounded-md bg-red-700 text-white text-sm font-medium"
              >
                Delete
              </button>
            </div>
          </div>
        </div>
      )}
    </div>
  );
};
