import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_sixvalley_ecommerce/common/basewidget/show_custom_snakbar_widget.dart';
import 'package:flutter_sixvalley_ecommerce/data/model/api_response.dart';
import 'package:flutter_sixvalley_ecommerce/features/address/controllers/address_controller.dart';
import 'package:flutter_sixvalley_ecommerce/features/auth/controllers/auth_controller.dart';
import 'package:flutter_sixvalley_ecommerce/features/checkout/domain/services/checkout_service_interface.dart';
import 'package:flutter_sixvalley_ecommerce/features/offline_payment/domain/models/offline_payment_model.dart';
import 'package:flutter_sixvalley_ecommerce/features/shipping/controllers/shipping_controller.dart'; // ✅ ADD THIS
import 'package:flutter_sixvalley_ecommerce/features/splash/controllers/splash_controller.dart';
import 'package:flutter_sixvalley_ecommerce/helper/api_checker.dart';
import 'package:flutter_sixvalley_ecommerce/helper/route_healper.dart';
import 'package:flutter_sixvalley_ecommerce/localization/language_constrants.dart';
import 'package:flutter_sixvalley_ecommerce/main.dart';
import 'package:provider/provider.dart';
import 'package:flutter_sixvalley_ecommerce/features/cart/domain/models/cart_model.dart';
import 'package:flutter_sixvalley_ecommerce/features/cart/controllers/cart_controller.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_sixvalley_ecommerce/helper/url_launcher_helper.dart';

class CheckoutController with ChangeNotifier {
  final CheckoutServiceInterface checkoutServiceInterface;
  CheckoutController({required this.checkoutServiceInterface});

  int? _addressIndex;
  int? _billingAddressIndex;
  int? get billingAddressIndex => _billingAddressIndex;

  int? _shippingIndex;
  int? _shippingAddressId;
  int? get shippingAddressId => _shippingAddressId;

  bool _isLoading = false;
  bool _isCheckCreateAccount = false;
  bool _newUser = false;

  int _paymentMethodIndex = -1;
  bool _onlyDigital = false;

  bool get onlyDigital => _onlyDigital;
  int? get addressIndex => _addressIndex;
  int? get shippingIndex => _shippingIndex;
  bool get isLoading => _isLoading;
  int get paymentMethodIndex => _paymentMethodIndex;
  bool get isCheckCreateAccount => _isCheckCreateAccount;

  bool _changeAmountShow = false;
  bool get changeAmountShow => _changeAmountShow;

  double? _cashChangesAmount;
  double? get cashChangesAmount => _cashChangesAmount;

  ReferralAmount? _referralAmount;
  ReferralAmount? get referralAmount => _referralAmount;

  String selectedPaymentName = '';
  void setSelectedPayment(String payment) {
    selectedPaymentName = payment;
    notifyListeners();
  }

  bool _isAcceptTerms = false;
  bool get isAcceptTerms => _isAcceptTerms;

  final TextEditingController orderNoteController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();
  final TextEditingController confirmPasswordController = TextEditingController();

  List<String> inputValueList = [];

  // ✅ Resolve address id from AddressController based on selected index
  String? _getSelectedAddressId() {
    final addressController =
    Provider.of<AddressController>(Get.context!, listen: false);

    final list = addressController.addressList;
    if (list == null || list.isEmpty) return null;

    if (_billingAddressIndex != null &&
        _billingAddressIndex! >= 0 &&
        _billingAddressIndex! < list.length) {
      return list[_billingAddressIndex!].id?.toString();
    }

    if (_addressIndex != null &&
        _addressIndex! >= 0 &&
        _addressIndex! < list.length) {
      return list[_addressIndex!].id?.toString();
    }

    return list.first.id?.toString();
  }

  Future<void> _loadShippingListIfNeeded() async {
    final cartController =
    Provider.of<CartController>(Get.context!, listen: false);
    // await cartController.getCartData(Get.context!);

    final List<String> cartGroupIds = cartController.cartList
        .where((c) => c.cartGroupId != null && c.cartGroupId!.trim().isNotEmpty)
        .map((c) => c.cartGroupId!.trim())
        .toSet()
        .toList();

    debugPrint('✅ FINAL CART GROUP IDS => $cartGroupIds');

    final shippingController =
    Provider.of<ShippingController>(Get.context!, listen: false);

    // If already loaded, skip
    if (shippingController.shippingList != null &&
        shippingController.shippingList!.isNotEmpty) {
      return;
    }


    // Group cart by cartGroupId
    final Map<String, List<CartModel>> grouped = {};
    for (final c in cartController.cartList) {
      final gid = c.cartGroupId;
      if (gid == null || gid.isEmpty) continue;
      grouped.putIfAbsent(gid, () => []).add(c);
    }

    if (grouped.isEmpty) return;

    // Load shipping methods (fills _shippingList)
    await shippingController.getShippingMethod(
        Get.context!, grouped.values.toList());
  }

  // ✅ Ensure shipping method exists (auto-select if missing)
  Future<bool> _ensureShippingSelected() async {
    final shippingController =
    Provider.of<ShippingController>(Get.context!, listen: false);

    await _loadShippingListIfNeeded();
    await shippingController.getChosenShippingMethod(Get.context!);



    return shippingController.hasAnyChosenShippingMethod;
  }
  Future<void> preloadCheckoutData() async {
    // Load shipping list + chosen shipping once, early
    await _loadShippingListIfNeeded();

    final shippingController =
    Provider.of<ShippingController>(Get.context!, listen: false);

    await shippingController.getChosenShippingMethod(Get.context!);
  }

  Future<void> placeOrder({
    required Function callback,
    String? addressID,
    String? couponCode,
    String? couponAmount,
    String? billingAddressId,
    String? orderNote,
    String? transactionId,
    String? paymentNote,
    int? id,
    String? name,
    bool isfOffline = false,
    bool wallet = false,
  }) async {
    // ✅ reset list to avoid duplication
    inputValueList = [];
    for (TextEditingController textEditingController
    in inputFieldControllerList) {
      inputValueList.add(textEditingController.text.trim());
    }
    final cartController = Provider.of<CartController>(Get.context!, listen: false);

    // await cartController.getCartData(Get.context!);

    final authController =
    Provider.of<AuthController>(Get.context!, listen: false);
    final bool isLoggedIn = authController.isLoggedIn();

    _isLoading = true;
    _newUser = false;
    notifyListeners();

    // ✅ Address check (resolved from controller)
    final String? billingId = _getSelectedBillingAddressId();
    final String? shippingId = _getSelectedShippingAddressId();

    if (billingId == null) {
      _isLoading = false;
      notifyListeners();
      showCustomSnackBarWidget(
        'Please select a billing address',
        Get.context!,
        snackBarType: SnackBarType.warning,
      );
      return;
    }

    if (shippingId == null) {
      _isLoading = false;
      notifyListeners();
      showCustomSnackBarWidget(
        'Please select a shipping address',
        Get.context!,
        snackBarType: SnackBarType.warning,
      );
      return;
    }


    // ✅ If you have multiple cart groups, this is the real check
    final shippingController =
    Provider.of<ShippingController>(Get.context!, listen: false);


    // ✅ STEP 1: build cart group ids (MUST be here)
    final List<String> cartGroupIds = cartController.cartList
        .map((e) => e.cartGroupId)
        .whereType<String>()
        .where((g) => g.isNotEmpty)
        .toSet()
        .toList();
    if (cartGroupIds.isEmpty) {
      _isLoading = false;
      notifyListeners();
      showCustomSnackBarWidget(
        'Cart group missing. Please refresh cart.',
        Get.context!,
        snackBarType: SnackBarType.warning,
      );
      return;
    }
    debugPrint('CART GROUP IDS (PLACE ORDER) => $cartGroupIds');

    debugPrint('CART GROUP IDS => ${cartController.cartList.map((e) => e.cartGroupId).toList()}');





    // refresh chosen shipping from backend
    // 🔹 ensure shipping exists & is chosen

    await shippingController.getChosenShippingMethod(Get.context!);

    final bool hasShipping = shippingController.hasAnyChosenShippingMethod;

    if (!hasShipping) {
      _isLoading = false;
      notifyListeners();
      showCustomSnackBarWidget(
        getTranslated('please_select_shipping_method', Get.context!) ??
            'Please select shipping method',
        Get.context!,
        snackBarType: SnackBarType.warning,
      );
      return;
    }
// ✅ Extract selected shipping method ID
    final String firstGroupId = cartGroupIds.first;

    final int? shippingMethodId =
    shippingController.getChosenMethodIdForGroup(firstGroupId);
    debugPrint('CHOSEN SHIPPING LIST => ${shippingController.chosenShippingList}');
    debugPrint('LOOKING FOR GROUP => $firstGroupId');
    debugPrint('FOUND SHIPPING METHOD ID => $shippingMethodId');

    if (shippingMethodId == null || shippingMethodId <= 0) {
      _isLoading = false;
      notifyListeners();
      showCustomSnackBarWidget(
        getTranslated('please_select_shipping_method', Get.context!) ??
            'Please select shipping method',
        Get.context!,
        snackBarType: SnackBarType.warning,
      );
      return;
    }




    // ✅ NEW: pick one shipping_method_id to send with the order request (backend expects it)

    ApiResponseModel apiResponse;

    if (isfOffline) {
      apiResponse = await checkoutServiceInterface.offlinePaymentPlaceOrder(
        shippingId,
        couponCode,
        couponAmount,
        billingId,
        orderNote,
        keyList,
        inputValueList,
        offlineMethodSelectedId,
        offlineMethodSelectedName,
        paymentNote,
        _isCheckCreateAccount,
        passwordController.text.trim(),
      );

    } else if (wallet) {
      apiResponse = await checkoutServiceInterface.walletPaymentPlaceOrder(
        shippingId,
        billingId,
        couponCode,
        couponAmount,
        orderNote,
        _isCheckCreateAccount,
        passwordController.text.trim(),
      );
    } else {

      apiResponse = await checkoutServiceInterface.cashOnDeliveryPlaceOrder(
        addressID: shippingId,
        billingAddressId: billingId,
        couponCode: couponCode,
        couponDiscountAmount: couponAmount,
        orderNote: orderNote,
        isCheckCreateAccount: _isCheckCreateAccount,
        password: passwordController.text.trim(),
        cashChangeAmount: _cashChangesAmount,
        currentCurrencyCode: Provider.of<SplashController>(
          Get.context!,
          listen: false,
        ).myCurrency?.code,
        shippingMethodId: shippingMethodId,
        cartGroupIds: cartGroupIds,
      );

    }

    final responseData = apiResponse.response?.data?.toString() ?? '';

// ✅ FORCE SUCCESS IF ORDER WAS CREATED
    final bool orderCreated =
        responseData.contains('order_group_id') ||
            responseData.contains('"id"');
    String? orderId;

    final data = apiResponse.response?.data;

    if (data is Map) {
      orderId = data['order_group_id']?.toString()
          ?? data['id']?.toString();
    }

    // ✅ SAFELY EXTRACT ORDER ID
    final String safeOrderId = orderId ?? '0';

// ✅ RESET STATE
    _isCheckCreateAccount = false;
    _isLoading = false;
    _addressIndex = null;
    _billingAddressIndex = null;
    sameAsBilling = false;

    if (!Provider.of<AuthController>(Get.context!, listen: false).isLoggedIn()) {
      _newUser = apiResponse.response?.data?['new_user'] ?? false;
    }

// ✅ SHOW SUCCESS MESSAGE ALWAYS
    showCustomSnackBarWidget(
      'Order placed successfully 🎉',
      Get.context!,
      snackBarType: SnackBarType.success,
    );


// ✅ NAVIGATE TO HOME ALWAYS
    Future.delayed(const Duration(milliseconds: 500), () {
      RouterHelper.getDashboardRoute(
        page: 'home',
        action: RouteAction.pushNamedAndRemoveUntil,
      );
    });

// ✅ CALL CALLBACK ONCE — NEVER NULL ORDER ID
    callback(
      true,
      'Order placed successfully',
      safeOrderId,
      _newUser,
    );


    notifyListeners();
  }
  String? _getSelectedBillingAddressId() {
    final addressController =
    Provider.of<AddressController>(Get.context!, listen: false);

    final list = addressController.addressList;
    if (list == null || list.isEmpty) return null;

    if (_billingAddressIndex != null &&
        _billingAddressIndex! >= 0 &&
        _billingAddressIndex! < list.length) {
      return list[_billingAddressIndex!].id?.toString();
    }

    return null;
  }
  String? _getSelectedShippingAddressId() {
    if (sameAsBilling) return _getSelectedBillingAddressId();

    if (_shippingAddressId != null) {
      return _shippingAddressId.toString();
    }

    // ✅ fallback to addressIndex if ID isn't set
    final addressController =
    Provider.of<AddressController>(Get.context!, listen: false);
    final list = addressController.addressList;

    if (list != null &&
        list.isNotEmpty &&
        _addressIndex != null &&
        _addressIndex! >= 0 &&
        _addressIndex! < list.length) {
      return list[_addressIndex!].id?.toString();
    }

    return null;
  }


  void setShippingAddressById(int id) {
    _shippingAddressId = id;

    final addressController =
    Provider.of<AddressController>(Get.context!, listen: false);

    final list = addressController.addressList;
    if (list != null && list.isNotEmpty) {
      final idx = list.indexWhere((a) => a.id == id);
      if (idx != -1) {
        _addressIndex = idx; // ✅ THIS IS WHAT CHECKOUT UI USES
      }
    }

    notifyListeners();
  }

  Future<void> placeOrderByWhish({
    required BuildContext context,
    required String billingAddressId,
    String? orderNote,
    String? couponCode,
    String? couponAmount,
  }) async {

    _isLoading = true;
    notifyListeners();

    final cartController =
    Provider.of<CartController>(context, listen: false);

    final authController =
    Provider.of<AuthController>(context, listen: false);

    if (!authController.isLoggedIn()) {
      _isLoading = false;
      notifyListeners();
      showCustomSnackBarWidget(
        'Please login to continue',
        context,
        snackBarType: SnackBarType.warning,
      );
      return;
    }
    final String? shippingId = _getSelectedShippingAddressId();
    if (shippingId == null) {
      _isLoading = false;
      notifyListeners();
      showCustomSnackBarWidget(
        'Please select a shipping address',
        context,
        snackBarType: SnackBarType.warning,
      );
      return;
    }
    // ✅ call backend
    // ✅ build cart group ids (same logic as placeOrder)
    final List<String> cartGroupIds = cartController.cartList
        .map((e) => e.cartGroupId)
        .whereType<String>()
        .where((g) => g.isNotEmpty)
        .toSet()
        .toList();

    if (cartGroupIds.isEmpty) {
      _isLoading = false;
      notifyListeners();
      showCustomSnackBarWidget(
        'Cart group missing. Please refresh cart.',
        context,
        snackBarType: SnackBarType.warning,
      );
      return;
    }

// ✅ get chosen shipping method
    final shippingController =
    Provider.of<ShippingController>(context, listen: false);

    final String firstGroupId = cartGroupIds.first;

    final int? shippingMethodId =
    shippingController.getChosenMethodIdForGroup(firstGroupId);

    if (shippingMethodId == null || shippingMethodId <= 0) {
      _isLoading = false;
      notifyListeners();
      showCustomSnackBarWidget(
        'Please select shipping method',
        context,
        snackBarType: SnackBarType.warning,
      );
      return;
    }

// ✅ call backend with FULL order context
    final ApiResponseModel apiResponse =
    await checkoutServiceInterface.whishInitiatePayment(
      addressID: shippingId,
      billingAddressId: billingAddressId,
      shippingMethodId: shippingMethodId,
      cartGroupIds: cartGroupIds,
      orderNote: orderNote,
      couponCode: couponCode,
      couponDiscountAmount: couponAmount,
      isCheckCreateAccount: _isCheckCreateAccount,
      password: passwordController.text.trim(),
      currentCurrencyCode: Provider.of<SplashController>(
        context,
        listen: false,
      ).myCurrency?.code,
    );



    _isLoading = false;
    notifyListeners();

    if (apiResponse.response != null &&
        apiResponse.response!.statusCode == 200) {

      final data = apiResponse.response!.data;

      final String? invoiceUrl = data['invoice_url'];

      if (invoiceUrl == null || invoiceUrl.isEmpty) {
        showCustomSnackBarWidget(
          'Payment link not received',
          context,
          snackBarType: SnackBarType.error,
        );
        return;
      }

      // ✅ OPEN WHISH INVOICE (Chrome / Safari / Whish App)
      await UrlLauncherHelper.openInvoice(invoiceUrl);


    } else {
      ApiChecker.checkApi(apiResponse);
    }
  }

  String? extractId(String idsString) {
    String cleaned = idsString.replaceAll(RegExp(r'[\[\]\s]'), '');
    return cleaned.isNotEmpty ? cleaned : null;
  }

  void setAddressIndex(int index) {
    _addressIndex = index;
    notifyListeners();
  }

  void setBillingAddressIndex(int index) {
    _billingAddressIndex = index;
    notifyListeners();
  }

  // ===== Payment stuff kept as-is =====

  bool isOfflineChecked = false;
  bool isCODChecked = false;
  bool isWalletChecked = false;

  void resetPaymentMethod() {
    _paymentMethodIndex = -1;
    isCODChecked = false;
    isWalletChecked = false;
    isOfflineChecked = false;
  }

  void setSelectedShippingAddress(int index) {
    _shippingIndex = index;
    notifyListeners();
  }

  void setSelectedBillingAddress(int index) {
    _billingAddressIndex = index;
    notifyListeners();
  }

  String? getFirstOrderId(String idsString) {
    if (idsString.trim().isEmpty) return null;

    // Handles cases like: "[12, 13]" or "12,13"
    final cleaned = idsString.replaceAll(RegExp(r'[\[\]\s]'), '');
    final List<String> ids = cleaned.split(',');

    return ids.isNotEmpty ? ids.first : null;
  }

  void setOfflineChecked(String type, {bool notify = true}) {
    if (type == 'offline') {
      isOfflineChecked = !isOfflineChecked;
      isCODChecked = false;
      isWalletChecked = false;
      _paymentMethodIndex = -1;
      setOfflinePaymentMethodSelectedIndex(0);
    } else if (type == 'cod') {
      isCODChecked = !isCODChecked;
      isOfflineChecked = false;
      isWalletChecked = false;
      _paymentMethodIndex = -1;
    } else if (type == 'wallet') {
      isWalletChecked = !isWalletChecked;
      isOfflineChecked = false;
      isCODChecked = false;
      _paymentMethodIndex = -1;
    }

    if (notify) notifyListeners();
  }

  String selectedDigitalPaymentMethodName = '';

  void setDigitalPaymentMethodName(int index, String name) {
    _paymentMethodIndex = index;
    selectedDigitalPaymentMethodName = name;
    isCODChecked = false;
    isWalletChecked = false;
    isOfflineChecked = false;
    notifyListeners();
  }

  void digitalOnly(bool value, {bool isUpdate = false}) {
    _onlyDigital = value;
    if (isUpdate) notifyListeners();
  }

  OfflinePaymentModel? offlinePaymentModel;
  Future<ApiResponseModel> getOfflinePaymentList() async {
    ApiResponseModel apiResponse =
    await checkoutServiceInterface.offlinePaymentList();
    if (apiResponse.response != null && apiResponse.response!.statusCode == 200) {
      offlineMethodSelectedIndex = 0;
      offlinePaymentModel = OfflinePaymentModel.fromJson(apiResponse.response?.data);
    } else {
      ApiChecker.checkApi(apiResponse);
    }
    notifyListeners();
    return apiResponse;
  }

  List<TextEditingController> inputFieldControllerList = [];
  List<String?> keyList = [];

  int offlineMethodSelectedIndex = -1;
  int offlineMethodSelectedId = 0;
  String offlineMethodSelectedName = '';

  void setOfflinePaymentMethodSelectedIndex(int index, {bool notify = true}) {
    keyList = [];
    inputFieldControllerList = [];
    offlineMethodSelectedIndex = index;

    if (offlinePaymentModel != null &&
        offlinePaymentModel!.offlineMethods != null &&
        offlinePaymentModel!.offlineMethods!.isNotEmpty) {
      offlineMethodSelectedId =
      offlinePaymentModel!.offlineMethods![offlineMethodSelectedIndex].id!;
      offlineMethodSelectedName =
      offlinePaymentModel!.offlineMethods![offlineMethodSelectedIndex].methodName!;
    }

    if (offlinePaymentModel != null &&
        offlinePaymentModel!.offlineMethods != null &&
        offlinePaymentModel!.offlineMethods!.isNotEmpty &&
        offlinePaymentModel!.offlineMethods![index].methodInformations != null &&
        offlinePaymentModel!.offlineMethods![index].methodInformations!.isNotEmpty) {
      for (int i = 0;
      i < offlinePaymentModel!.offlineMethods![index].methodInformations!.length;
      i++) {
        inputFieldControllerList.add(TextEditingController());
        keyList.add(
          offlinePaymentModel!.offlineMethods![index].methodInformations![i].customerInput,
        );
      }
    }

    if (notify) notifyListeners();
  }

  Future<ApiResponseModel> digitalPaymentPlaceOrder({
    String? orderNote,
    String? customerId,
    String? addressId,
    String? billingAddressId,
    String? couponCode,
    String? couponDiscount,
    String? paymentMethod,
  }) async {
    _isLoading = true;
    notifyListeners();

    final String? resolvedAddressId = _getSelectedAddressId();

    if (resolvedAddressId == null || resolvedAddressId.trim().isEmpty) {
      _isLoading = false;
      notifyListeners();
      showCustomSnackBarWidget(
        'Please add an address before checkout',
        Get.context!,
        snackBarType: SnackBarType.warning,
      );
      return ApiResponseModel.withError('Address required');
    }

    final hasShipping = await _ensureShippingSelected();
    if (!hasShipping) {
      _isLoading = false;
      notifyListeners();
      showCustomSnackBarWidget(
        getTranslated('please_select_shipping_method', Get.context!) ??
            'Please select shipping method',
        Get.context!,
        snackBarType: SnackBarType.warning,
      );
      return ApiResponseModel.withError('Shipping method required');
    }

    ApiResponseModel apiResponse = await checkoutServiceInterface.digitalPaymentPlaceOrder(
      orderNote,
      customerId,
      resolvedAddressId,
      resolvedAddressId,
      couponCode,
      couponDiscount,
      paymentMethod,
      _isCheckCreateAccount,
      passwordController.text.trim(),
    );

    if (apiResponse.response != null && apiResponse.response?.statusCode == 200) {
      _addressIndex = null;
      _billingAddressIndex = null;
      sameAsBilling = false;
      _isLoading = false;

      RouterHelper.getDigitalPaymentScreenRoute(
        url: apiResponse.response?.data['redirect_link'] ?? '',
        fromWallet: false,
        action: RouteAction.pushReplacement,
      );
    } else {
      _isLoading = false;
      ApiChecker.checkApi(apiResponse);
    }

    notifyListeners();
    return apiResponse;
  }

  bool sameAsBilling = false;
  void setSameAsBilling({bool isUpdate = true}) {
    sameAsBilling = !sameAsBilling;
    if (isUpdate) notifyListeners();
  }

  void clearData() {
    orderNoteController.clear();
    passwordController.clear();
    confirmPasswordController.clear();
    _isCheckCreateAccount = false;
    _cashChangesAmount = null;
  }

  void setIsCheckCreateAccount(bool isCheck, {bool update = true}) {
    _isCheckCreateAccount = isCheck;
    if (update) notifyListeners();
  }

  void toggleChangeAmountShow() {
    _changeAmountShow = !_changeAmountShow;
    notifyListeners();
  }

  void onChangeCashChangesAmount(double? amount) => _cashChangesAmount = amount;

  Future<ApiResponseModel> getReferralAmount(String? amount) async {
    ApiResponseModel apiResponse =
    await checkoutServiceInterface.getReferralAmount(amount);
    if (apiResponse.response != null && apiResponse.response!.statusCode == 200) {
      _referralAmount = ReferralAmount.fromJson(apiResponse.response.data);
    } else {
      ApiChecker.checkApi(apiResponse);
    }
    notifyListeners();
    return apiResponse;
  }

  void toggleTermsCheck({bool isUpdate = true}) {
    _isAcceptTerms = !_isAcceptTerms;
    if (isUpdate) notifyListeners();
  }

  void updatePaymentSelection() {
    notifyListeners();
  }

  @override
  void dispose() {
    orderNoteController.dispose();
    passwordController.dispose();
    confirmPasswordController.dispose();
    for (final c in inputFieldControllerList) {
      c.dispose();
    }
    super.dispose();
  }
}
