import 'package:material_ui/material_ui.dart';

/// Firestore collection names used across services.
abstract final class AppCollections {
  static const String users = 'users';
  static const String products = 'products';
  static const String orders = 'orders';
  static const String services = 'services';
}

/// Role strings stored in Firestore `users/{uid}.role`.
abstract final class AppRoles {
  static const String customer = 'customer';
  static const String dealer = 'dealer';
  static const String customerLabel = 'Customer';
  static const String dealerLabel = 'Dealer';
}

/// Order lifecycle status values stored in `orders/{orderId}.status`.
abstract final class AppOrderStatus {
  static const String placed = 'Placed';
  static const String confirmed = 'Confirmed';
  static const String shipped = 'Shipped';
  static const String delivered = 'Delivered';
  static const String cancelled = 'Cancelled';
}

/// Service request status values stored in `services/{id}.status`.
abstract final class AppServiceStatus {
  static const String pending = 'Pending';
  static const String inProgress = 'In Progress';
  static const String completed = 'Completed';
}

/// Supported payment method identifiers stored in `orders/{orderId}.paymentMethod`.
abstract final class AppPaymentMethods {
  static const String cod = 'COD';
  static const String razorpay = 'Razorpay';
}

/// Supported catalog product categories.
abstract final class AppCategories {
  static const String allLabel = 'All';
  static const String purifiers = 'Purifiers';
  static const String dispensers = 'Dispensers';
  static const String pumps = 'Pumps';
  static const String filters = 'Filters';
  static const String spares = 'Spares';

  static const List<String> all = [
    purifiers,
    dispensers,
    pumps,
    filters,
    spares,
  ];
}

/// Supported maintenance and installation issue types.
abstract final class AppIssueTypes {
  static const String installation = 'Installation';
  static const String repair = 'Repair';
  static const String filterChange = 'Filter Change';
  static const String annualMaintenance = 'Annual Maintenance';

  static const List<String> all = [
    installation,
    repair,
    filterChange,
    annualMaintenance,
  ];
}

/// Numeric business rules and currency defaults.
abstract final class AppDefaults {
  static const int dealerMinOrderQty = 10;
  static const int customerMinOrderQty = 1;
  static const int minPasswordLength = 6;
  static const int phoneLength = 10;
  static const int pincodeLength = 6;
  static const int maxServiceBookingDaysAhead = 90;
  static const String currencySymbol = '₹';
  static const String currencyLocale = 'en_IN';
}

/// Centralized palette constants referenced by [AppTheme] and [AppStatusColors].
abstract final class AppPalette {
  static const Color waterSeed = Color(0xFF00838F);
  static const Color lightScaffoldBackground = Color(0xFFF3FAFC);

  static const Color lightPendingBg = Color(0xFFFFF3E0);
  static const Color lightPendingFg = Color(0xFFE65100);
  static const Color lightConfirmedBg = Color(0xFFE0F2FE);
  static const Color lightConfirmedFg = Color(0xFF0369A1);
  static const Color lightInProgressBg = Color(0xFFDBEAFE);
  static const Color lightInProgressFg = Color(0xFF1D4ED8);
  static const Color lightCompletedBg = Color(0xFFDCFCE7);
  static const Color lightCompletedFg = Color(0xFF15803D);
  static const Color lightCancelledBg = Color(0xFFFEE2E2);
  static const Color lightCancelledFg = Color(0xFFB91C1C);

  static const Color darkPendingBg = Color(0xFF4A2500);
  static const Color darkPendingFg = Color(0xFFFFB74D);
  static const Color darkConfirmedBg = Color(0xFF082F49);
  static const Color darkConfirmedFg = Color(0xFF7DD3FC);
  static const Color darkInProgressBg = Color(0xFF1E3A8A);
  static const Color darkInProgressFg = Color(0xFF93C5FD);
  static const Color darkCompletedBg = Color(0xFF14532D);
  static const Color darkCompletedFg = Color(0xFF86EFAC);
  static const Color darkCancelledBg = Color(0xFF7F1D1D);
  static const Color darkCancelledFg = Color(0xFFFCA5A5);

  static const Color lightboxBackground = Colors.black;
  static const Color lightboxForeground = Colors.white;
}

/// User-facing strings shared across screens and services.
abstract final class AppStrings {
  static const String appName = 'PureFlow Water';
  static const String customerShopTitle = 'PureFlow Shop';
  static const String wholesaleCatalogTitle = 'Wholesale Catalog';
  static const String dealerPortalTitle = 'Dealer Portal';
  static const String myOrdersTitle = 'My Orders';
  static const String myServicesTitle = 'My Services';
  static const String bookServiceTitle = 'Book Service';
  static const String myCartTitle = 'My Cart';
  static const String checkoutTitle = 'Checkout';

  static const String outOfStock = 'Out of Stock';
  static const String wholesaleBadge = 'Wholesale';
  static const String wholesalePriceLabel = 'Wholesale Price';
  static const String addToCart = 'Add to Cart';
  static const String placeOrder = 'Place Order';
  static const String placingOrder = 'Placing Order...';
  static const String noProductsFound = 'No products found';
  static const String noOrdersYet = 'No orders yet';
  static const String noServicesYet = 'No service requests yet';
  static const String emptyCartTitle = 'Your cart is empty';

  static const String codTitle = 'Cash on Delivery';
  static const String codSubtitle =
      'Pay in cash or UPI at the time of delivery';
  static const String razorpayTitle = 'Razorpay Online Payment';
  static const String comingSoon = 'Coming soon';
}
