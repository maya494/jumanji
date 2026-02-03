import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter_sixvalley_ecommerce/common/basewidget/show_custom_snakbar_widget.dart';
import 'package:flutter_sixvalley_ecommerce/data/model/api_response.dart';
import 'package:flutter_sixvalley_ecommerce/features/cart/domain/models/cart_model.dart';
import 'package:flutter_sixvalley_ecommerce/features/cart/domain/services/cart_service_interface.dart';
import 'package:flutter_sixvalley_ecommerce/features/product/domain/models/product_model.dart';
import 'package:flutter_sixvalley_ecommerce/features/product_details/controllers/product_details_controller.dart';
import 'package:flutter_sixvalley_ecommerce/features/shipping/controllers/shipping_controller.dart';
import 'package:flutter_sixvalley_ecommerce/helper/api_checker.dart';
import 'package:flutter_sixvalley_ecommerce/main.dart';
import 'package:provider/provider.dart';

class CartController extends ChangeNotifier {
  final CartServiceInterface? cartServiceInterface;
  CartController({required this.cartServiceInterface});

  List<CartModel> _cartList = [];
  List<CartModel> get cartList => _cartList;

  List<bool> isSelectedList = [];

  double amount = 0.0;
  bool isSelectAll = true;

  bool _cartLoading = false;
  bool get cartLoading => _cartLoading;

  bool _getData = true;
  bool get getData => _getData;

  bool _addToCartLoading = false;
  bool get addToCartLoading => _addToCartLoading;

  CartModel? cart;

  String? _updateQuantityErrorText;
  String? get addOrderStatusErrorText => _updateQuantityErrorText;

  void setCartData() => _getData = true;
  void getCartDataLoaded() => _getData = false;

  /// ✅ helper: refresh chosen shipping after cart updates (prevents checkout 500)
  Future<void> _refreshChosenShippingMethod({BuildContext? context}) async {
    try {
      await Provider.of<ShippingController>(context ?? Get.context!, listen: false)
          .getChosenShippingMethod(context ?? Get.context!);
    } catch (_) {
      // ignore - don't crash cart flow
    }
  }

  Future<ApiResponseModel> getCartData(
      BuildContext context, {
        bool reload = true,
        String? couponCode,
        bool refreshShipping = true,
      }) async {
    if (reload) {
      _cartLoading = true;
      notifyListeners();
    }

    final ApiResponseModel apiResponse =
    await cartServiceInterface!.getCartList(couponCode: couponCode);

    if (apiResponse.response != null && apiResponse.response!.statusCode == 200) {
      _cartList = [];
      apiResponse.response!.data.forEach((c) => _cartList.add(CartModel.fromJson(c)));
      _cartLoading = false;

      // ✅ After cart loads, make sure chosen shipping is fetched/updated
      if (refreshShipping) {
        await _refreshChosenShippingMethod(context: context);
      }
    } else {
      _cartLoading = false;
      ApiChecker.checkApi(apiResponse);
    }

    notifyListeners();
    return apiResponse;
  }

  void setIsCartLoading() {
    _cartLoading = true;
    notifyListeners();
  }

  bool updatingIncrement = false;
  bool updatingDecrement = false;

  Future<ApiResponseModel> updateCartProductQuantity(
      int? key,
      int quantity,
      BuildContext context,
      bool increment,
      int index,
      ) async {
    if (increment) {
      cartList[index].increment = true;
    } else {
      cartList[index].decrement = true;
    }
    notifyListeners();

    final ApiResponseModel apiResponse =
    await cartServiceInterface!.updateQuantity(key, quantity);

    if (apiResponse.response != null && apiResponse.response!.statusCode == 200) {
      cartList[index].increment = false;
      cartList[index].decrement = false;

      final String message = apiResponse.response!.data['message'].toString();
      showCustomSnackBarWidget(message, Get.context!, snackBarType: SnackBarType.success);

      // ✅ refresh cart + shipping method
      await getCartData(context, reload: true, refreshShipping: true);
    } else {
      cartList[index].increment = false;
      cartList[index].decrement = false;
      ApiChecker.checkApi(apiResponse);
    }

    notifyListeners();
    return apiResponse;
  }

  Future<ApiResponseModel> addToCartAPI(
      CartModelBody cart,
      BuildContext context,
      List<ChoiceOptions> choices,
      List<int>? variationIndexes, {
        int buyNow = 0,
        int? shippingMethodExist,
        int? shippingMethodId,
      }) async {
    _addToCartLoading = true;
    notifyListeners();

    final ApiResponseModel apiResponse = await cartServiceInterface!.addToCartListData(
      cart,
      choices,
      variationIndexes,
      buyNow,
      shippingMethodExist,
      shippingMethodId,
    );

    _addToCartLoading = false;

    if (apiResponse.response != null && apiResponse.response!.statusCode == 200) {
      Navigator.of(Get.context!).pop();

      showCustomSnackBarWidget(
        apiResponse.response!.data['message'],
        Get.context!,
        snackBarType: SnackBarType.success,
      );

      // ✅ refresh cart + shipping method
      await getCartData(context, reload: true, refreshShipping: true);
    } else {
      ApiChecker.checkApi(apiResponse);
    }

    notifyListeners();
    return apiResponse;
  }

  Future<ApiResponseModel> restockRequest(
      CartModelBody cart,
      BuildContext context,
      List<ChoiceOptions> choices,
      List<int>? variationIndexes, {
        int buyNow = 0,
        int? shippingMethodExist,
        int? shippingMethodId,
        String? variationType,
      }) async {
    _addToCartLoading = true;
    notifyListeners();

    final ApiResponseModel apiResponse = await cartServiceInterface!.restockRequest(
      cart,
      choices,
      variationIndexes,
      buyNow,
      shippingMethodExist,
      shippingMethodId,
    );

    _addToCartLoading = false;

    if (apiResponse.response != null && apiResponse.response!.statusCode == 200) {
      Navigator.of(Get.context!).pop();

      if (context.mounted) {
        Provider.of<ProductDetailsController>(context, listen: false)
            .updateProductRestock(variantKey: variationType);
      }

      await FirebaseMessaging.instance.subscribeToTopic(apiResponse.response!.data['topic']);

      showCustomSnackBarWidget(
        apiResponse.response!.data['message'],
        Get.context!,
        snackBarType: apiResponse.response!.data['status'] == 0
            ? SnackBarType.error
            : SnackBarType.success,
      );
    } else {
      ApiChecker.checkApi(apiResponse);
    }

    notifyListeners();
    return apiResponse;
  }

  Future<void> removeFromCartAPI(int? key, int index, {BuildContext? context}) async {
    cartList[index].decrement = true;
    notifyListeners();

    final ApiResponseModel apiResponse = await cartServiceInterface!.delete(key!);

    if (apiResponse.response != null && apiResponse.response!.statusCode == 200) {
      cartList[index].decrement = false;

      // ✅ refresh cart + shipping method
      await getCartData(context ?? Get.context!, reload: true, refreshShipping: true);
    } else {
      cartList[index].decrement = false;
      ApiChecker.checkApi(apiResponse);
    }

    notifyListeners();
  }

  Future<void> addRemoveCartSelectedItem(List<int> ids, bool action, {BuildContext? context}) async {
    notifyListeners();

    final Map<String, dynamic> data = {'ids': ids, 'action': action ? 'checked' : 'unchecked'};
    final ApiResponseModel apiResponse = await cartServiceInterface!.addRemoveCartSelectedItem(data);

    if (apiResponse.response != null && apiResponse.response!.statusCode == 200) {
      // ✅ Always refresh shipping after selection changes (shipping cost/method depends on selected items)
      await Future.wait([
        _refreshChosenShippingMethod(context: context),
        getCartData(context ?? Get.context!, reload: false, refreshShipping: false),
      ]);
    } else {
      ApiChecker.checkApi(apiResponse);
    }

    notifyListeners();
  }

  void resetCartList({bool isUpdate = true}) {
    _cartList = [];
    if (isUpdate) {
      notifyListeners();
    }
  }

  Future<void> mergeGuestCart() async {
    final ApiResponseModel apiResponse = await cartServiceInterface!.mergeGuestCart();
    if (apiResponse.response != null && apiResponse.response!.statusCode == 200) {
      // optional: refresh cart+shipping after merge
      await getCartData(Get.context!, reload: true, refreshShipping: true);
    } else {
      ApiChecker.checkApi(apiResponse);
    }
    notifyListeners();
  }
}
