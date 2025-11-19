import 'package:flutter/foundation.dart';
import 'package:purchases_flutter/purchases_flutter.dart';
import 'package:echoread/services/revenuecat_service.dart';
import 'package:echoread/models/user.dart';
import 'package:echoread/providers/app_provider.dart';

class BillingProvider with ChangeNotifier {
  bool _isReady = false;
  bool _isPremium = false;
  Offerings? _offerings;
  String? _lastError;

  bool get isReady => _isReady;
  bool get isPremium => _isPremium;
  Offerings? get offerings => _offerings;
  String? get lastError => _lastError;

  Future<void> init(AppProvider appProvider) async {
    try {
      await RevenueCatService.configure();
      final info = await RevenueCatService.getCustomerInfo();
      _isPremium = RevenueCatService.isPremium(info);
      _offerings = await RevenueCatService.getOfferings();
      _isReady = true;
      notifyListeners();

      // Sync to local user record for consistent gating across the app
      final current = appProvider.currentUser;
      if (current != null) {
        final updated = _isPremium
            ? current.copyWith(
                subscriptionStatus: SubscriptionStatus.yearly,
                // We can’t know exact plan here; prefer yearly for full access semantics
                trialEndDate: null,
              )
            : current;
        if (updated != current) appProvider.updateUser(updated);
      }

      // Listen to subsequent changes
      Purchases.addCustomerInfoUpdateListener((customerInfo) {
        final premium = RevenueCatService.isPremium(customerInfo);
        if (_isPremium != premium) {
          _isPremium = premium;
          // Update user cache
          final u = appProvider.currentUser;
          if (u != null) {
            final newUser = premium
                ? u.copyWith(subscriptionStatus: SubscriptionStatus.yearly, trialEndDate: null)
                : u.copyWith(subscriptionStatus: SubscriptionStatus.free);
            appProvider.updateUser(newUser);
          }
          notifyListeners();
        }
      });
    } catch (e) {
      _lastError = e.toString();
      _isReady = true; // prevent blocking UI
      notifyListeners();
    }
  }

  Future<RcPurchaseResult> purchaseMonthly(AppProvider app) async {
    final res = await RevenueCatService.purchaseMonthly();
    await _postPurchaseSync(app, res);
    return res;
  }

  Future<RcPurchaseResult> purchaseYearly(AppProvider app) async {
    final res = await RevenueCatService.purchaseAnnual();
    await _postPurchaseSync(app, res);
    return res;
  }

  Future<void> restore(AppProvider app) async {
    await RevenueCatService.restorePurchases();
    final info = await RevenueCatService.getCustomerInfo();
    final premium = RevenueCatService.isPremium(info);
    _isPremium = premium;
    final u = app.currentUser;
    if (u != null) {
      app.updateUser(premium ? u.copyWith(subscriptionStatus: SubscriptionStatus.yearly, trialEndDate: null) : u.copyWith(subscriptionStatus: SubscriptionStatus.free));
    }
    notifyListeners();
  }

  Future<void> _postPurchaseSync(AppProvider app, RcPurchaseResult res) async {
    if (!res.success) return;
    final info = await RevenueCatService.getCustomerInfo();
    final premium = RevenueCatService.isPremium(info);
    _isPremium = premium;
    final u = app.currentUser;
    if (u != null && premium) {
      app.updateUser(u.copyWith(subscriptionStatus: SubscriptionStatus.yearly, trialEndDate: null));
    }
    notifyListeners();
  }
}
