import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Service to manage in-app purchases
/// Handles "Remove Ads" product purchase and restoration
class PurchaseService extends ChangeNotifier {
  static const String _purchaseKey = 'remove_ads_purchased';
  // TODO: Verify this product ID matches the one created in Google Play Console
  // Create product in: Google Play Console → Monetize → Products → In-app products
  static const String removeAdsProductId = 'remove_ads_lifetime';

  final InAppPurchase _iap = InAppPurchase.instance;
  StreamSubscription<List<PurchaseDetails>>? _subscription;

  bool _isAvailable = false;
  bool _isPurchased = false;
  bool _isLoading = false;
  List<ProductDetails> _products = [];

  // ✅ FIX: Callback for when purchase is completed
  Function(bool purchased)? onPurchaseCompleted;

  // Getters
  bool get isAvailable => _isAvailable;
  bool get isPurchased => _isPurchased;
  bool get isLoading => _isLoading;
  List<ProductDetails> get products => _products;

  ProductDetails? get removeAdsProduct {
    try {
      return _products.firstWhere((p) => p.id == removeAdsProductId);
    } catch (e) {
      return null;
    }
  }

  /// Initialize in-app purchase
  Future<void> initialize() async {
    // Check if IAP is available
    _isAvailable = await _iap.isAvailable();

    if (!_isAvailable) {
      debugPrint('⚠️ In-app purchases not available on this device');
      return;
    }

    // Load purchase status from preferences
    final prefs = await SharedPreferences.getInstance();
    _isPurchased = prefs.getBool(_purchaseKey) ?? false;

    // Listen to purchase updates
    _subscription = _iap.purchaseStream.listen(
      _onPurchaseUpdate,
      onDone: () => _subscription?.cancel(),
      onError: (error) => debugPrint('Purchase stream error: $error'),
    );

    // Load products
    await _loadProducts();

    // Restore purchases on first launch
    if (!_isPurchased) {
      await restorePurchases();
    }

    debugPrint('✅ PurchaseService initialized (purchased: $_isPurchased)');
    notifyListeners();
  }

  /// Load available products
  Future<void> _loadProducts() async {
    if (!_isAvailable) return;

    const Set<String> productIds = {removeAdsProductId};

    try {
      final ProductDetailsResponse response = await _iap.queryProductDetails(
        productIds,
      );

      if (response.error != null) {
        debugPrint('Error loading products: ${response.error}');
        return;
      }

      _products = response.productDetails;
      debugPrint('✅ Loaded ${_products.length} products');
      notifyListeners();
    } catch (e) {
      debugPrint('Error loading products: $e');
    }
  }

  /// Handle purchase updates
  void _onPurchaseUpdate(List<PurchaseDetails> purchases) {
    for (final purchase in purchases) {
      if (purchase.status == PurchaseStatus.purchased ||
          purchase.status == PurchaseStatus.restored) {
        _verifyAndFinishPurchase(purchase);
      } else if (purchase.status == PurchaseStatus.error) {
        debugPrint('Purchase error: ${purchase.error}');
        _iap.completePurchase(purchase);
      } else if (purchase.status == PurchaseStatus.pending) {
        debugPrint('Purchase pending...');
      }
    }
  }

  /// Verify and finish purchase
  Future<void> _verifyAndFinishPurchase(PurchaseDetails purchase) async {
    // In production, verify purchase with your backend server
    // For now, we'll just mark it as purchased

    if (purchase.productID == removeAdsProductId) {
      await _setPurchased(true);
      debugPrint('✅ Remove ads purchase verified');
    }

    // Complete the purchase
    await _iap.completePurchase(purchase);
  }

  /// Purchase "Remove Ads" product
  Future<bool> purchaseRemoveAds() async {
    if (!_isAvailable || removeAdsProduct == null) {
      debugPrint('⚠️ Product not available');
      return false;
    }

    _isLoading = true;
    notifyListeners();

    try {
      final PurchaseParam purchaseParam = PurchaseParam(
        productDetails: removeAdsProduct!,
      );

      final bool success = await _iap.buyNonConsumable(
        purchaseParam: purchaseParam,
      );

      _isLoading = false;
      notifyListeners();

      return success;
    } catch (e) {
      debugPrint('Purchase error: $e');
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  /// Restore previous purchases
  Future<void> restorePurchases() async {
    if (!_isAvailable) return;

    _isLoading = true;
    notifyListeners();

    try {
      await _iap.restorePurchases();
      debugPrint('✅ Purchases restored');
    } catch (e) {
      debugPrint('Restore error: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Set purchased status
  Future<void> _setPurchased(bool purchased) async {
    _isPurchased = purchased;

    // Save to preferences
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_purchaseKey, purchased);

    notifyListeners();

    // ✅ FIX: Callback çağır
    if (onPurchaseCompleted != null) {
      onPurchaseCompleted!(purchased);
    }
  }

  /// ✅ FIX: Reset purchase status when user signs out
  /// This ensures that when a different user logs in, they don't inherit
  /// the previous user's purchase status (device-based storage issue)
  Future<void> resetPurchaseStatus() async {
    _isPurchased = false;

    // Remove from SharedPreferences
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_purchaseKey);

    notifyListeners();
    debugPrint('🧹 Purchase status reset (user signed out)');
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}
