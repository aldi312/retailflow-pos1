enum UserRole {
  ownerAdmin('owner_admin', 'Owner / Admin'),
  cashier('cashier', 'Cashier'),
  inventoryStaff('inventory_staff', 'Inventory Staff');

  const UserRole(this.apiValue, this.displayName);

  final String apiValue;
  final String displayName;

  static UserRole fromApiValue(String? value) {
    switch (value?.toLowerCase()) {
      case 'owner':
      case 'admin':
      case 'owner_admin':
        return UserRole.ownerAdmin;
      case 'cashier':
        return UserRole.cashier;
      case 'inventory':
      case 'inventory_staff':
        return UserRole.inventoryStaff;
      default:
        return UserRole.cashier;
    }
  }
}
