import 'package:purchases_flutter/purchases_flutter.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show PlatformException;
import 'package:echoread/config/app_config.dart';

/// Thin wrapper around purchases_flutter with safe defaults and
/// app-specific helpers to pick monthly/yearly packages.
class RevenueCatService {
  static bool _isConfigured = false;
  static bool get isAvailable => _isConfigured;

  static Future<void> configure() async {
    if (_isConfigured) return;

    final androidKey = AppConfig.revenuecatAndroidKey;
    final iosKey = AppConfig.revenuecatiOSKey;

    final isIOS = !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;
    final isAndroid = !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

    // Don't throw if keys are missing; keep app usable (e.g., on web preview).
    if ((isAndroid && androidKey.isEmpty) || (isIOS && iosKey.isEmpty) || kIsWeb) {
      if (kDebugMode) {
        print('[RevenueCat] Public SDK key missing for this platform. Billing disabled.');
      }
      return;
    }

    final key = isIOS ? iosKey : androidKey;
    if (kDebugMode) {
      await Purchases.setLogLevel(LogLevel.debug);
    }

    await Purchases.configure(PurchasesConfiguration(key)
      ..appUserID = null);
    _isConfigured = true;
  }

  static Future<CustomerInfo?> getCustomerInfo() async {
    if (!_isConfigured) return null;
    try {
      return await Purchases.getCustomerInfo();
    } catch (e) {
      if (kDebugMode) print('[RevenueCat] getCustomerInfo error: $e');
      return null;
    }
  }

  static Future<Offerings?> getOfferings() async {
    if (!_isConfigured) return null;
    try {
      final offerings = await Purchases.getOfferings();
      return offerings;
    } catch (e) {
      if (kDebugMode) print('[RevenueCat] getOfferings error: $e');
      return null;
    }
  }

  static Package? _findMonthly(Offerings offerings) {
    final current = offerings.current;
    if (current == null) return null;
    try {
      return current.monthly ?? current.availablePackages.firstWhere((p) => p.packageType == PackageType.monthly);
    } catch (_) {
      return null;
    }
  }

  static Package? _findAnnual(Offerings offerings) {
    final current = offerings.current;
    if (current == null) return null;
    try {
      return current.annual ?? current.availablePackages.firstWhere((p) => p.packageType == PackageType.annual);
    } catch (_) {
      return null;
    }
  }

  static Future<RcPurchaseResult> purchaseMonthly() async {
    final offerings = await getOfferings();
    if (offerings == null) {
      return RcPurchaseResult(false, cancelled: false, message: 'Offerings tidak tersedia.');
    }
    final pkg = _findMonthly(offerings);
    if (pkg == null) {
      return RcPurchaseResult(false, cancelled: false, message: 'Paket bulanan tidak ditemukan.');
    }
    return _purchasePackage(pkg);
  }

  static Future<RcPurchaseResult> purchaseAnnual() async {
    final offerings = await getOfferings();
    if (offerings == null) {
      return RcPurchaseResult(false, cancelled: false, message: 'Offerings tidak tersedia.');
    }
    final pkg = _findAnnual(offerings);
    if (pkg == null) {
      return RcPurchaseResult(false, cancelled: false, message: 'Paket tahunan tidak ditemukan.');
    }
    return _purchasePackage(pkg);
  }

  static Future<RcPurchaseResult> _purchasePackage(Package pkg) async {
    if (!_isConfigured) {
      return RcPurchaseResult(false, cancelled: false, message: 'RevenueCat belum dikonfigurasi.');
    }
    try {
      final dynamic res = await Purchases.purchasePackage(pkg);
      // purchases_flutter >= 9 returns PurchaseResult (equatable) with .customerInfo;
      // older versions return CustomerInfo directly.
      late CustomerInfo info;
      if (res is CustomerInfo) {
        info = res;
      } else {
        info = (res as dynamic).customerInfo as CustomerInfo;
      }
      final active = info.entitlements.active.containsKey(AppConfig.revenuecatEntitlementId);
      return RcPurchaseResult(active, cancelled: false, message: active ? 'Berhasil berlangganan' : 'Langganan belum aktif.');
    } on PurchasesErrorCode catch (code) {
      // This catch won’t trigger directly; SDK throws PurchasesError with code.
      if (kDebugMode) print('[RevenueCat] PurchasesErrorCode: $code');
      return RcPurchaseResult(false, cancelled: code == PurchasesErrorCode.purchaseCancelledError, message: code.name);
    } on PlatformException catch (e) {
      final code = PurchasesErrorHelper.getErrorCode(e);
      final isCancelled = code == PurchasesErrorCode.purchaseCancelledError;
      if (kDebugMode) print('[RevenueCat] purchase error: $code, $e');
      return RcPurchaseResult(false, cancelled: isCancelled, message: e.message ?? code.name);
    } catch (e) {
      if (kDebugMode) print('[RevenueCat] purchase error: $e');
      return RcPurchaseResult(false, cancelled: false, message: e.toString());
    }
  }

  static Future<void> restorePurchases() async {
    if (!_isConfigured) return;
    try {
      await Purchases.restorePurchases();
    } catch (e) {
      if (kDebugMode) print('[RevenueCat] restorePurchases error: $e');
    }
  }

  static bool isPremium(CustomerInfo? info) {
    if (info == null) return false;
    return info.entitlements.active.containsKey(AppConfig.revenuecatEntitlementId);
  }
}

class RcPurchaseResult {
  final bool success;
  final bool cancelled;
  final String message;
  RcPurchaseResult(this.success, {required this.cancelled, required this.message});
}
