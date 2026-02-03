import 'package:flutter/material.dart';
import 'package:flutter_sixvalley_ecommerce/common/basewidget/show_custom_snakbar_widget.dart';
import 'package:flutter_sixvalley_ecommerce/data/model/api_response.dart';
import 'package:flutter_sixvalley_ecommerce/features/cart/controllers/cart_controller.dart';
import 'package:flutter_sixvalley_ecommerce/features/cart/domain/models/cart_model.dart';
import 'package:flutter_sixvalley_ecommerce/features/checkout/domain/models/selected_shipping_type.dart';
import 'package:flutter_sixvalley_ecommerce/features/shipping/domain/models/chosen_shipping_method.dart';
import 'package:flutter_sixvalley_ecommerce/features/shipping/domain/models/shipping_method_model.dart';
import 'package:flutter_sixvalley_ecommerce/features/shipping/domain/models/shipping_model.dart';
import 'package:flutter_sixvalley_ecommerce/features/shipping/domain/services/shipping_service_interface.dart';
import 'package:flutter_sixvalley_ecommerce/helper/api_checker.dart';
import 'package:flutter_sixvalley_ecommerce/localization/language_constrants.dart';
import 'package:flutter_sixvalley_ecommerce/main.dart';
import 'package:provider/provider.dart';

class ShippingController extends ChangeNotifier {
  final ShippingServiceInterface shippingServiceInterface;
  ShippingController({required this.shippingServiceInterface});

  // chosen methods returned by backend (per cart_group_id)
  List<ChosenShippingMethodModel> _chosenShippingList = [];
  List<ChosenShippingMethodModel> get chosenShippingList => _chosenShippingList;

  // shipping methods available per seller/cart group
  List<ShippingModel>? _shippingList;
  List<ShippingModel>? get shippingList => _shippingList;

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  // (unused in your snippet, kept for compatibility)
  final List<int> _chosenShippingMethodIndex = [];
  List<int> get chosenShippingMethodIndex => _chosenShippingMethodIndex;

  // ======== IMPORTANT HELPERS ========

  /// ✅ Returns the chosen shipping method id for a given cartGroupId (if exists)
  int? getChosenMethodIdForGroup(String? cartGroupId) {
    if (cartGroupId == null) return null;

    final String target = cartGroupId.trim();

    for (final cs in _chosenShippingList) {
      final String? saved = cs.cartGroupId?.trim();

      if (saved != null && saved == target) {
        return cs.shippingMethodId;
      }
    }
    return null;
  }


  /// ✅ True if backend already has at least one chosen shipping method
  bool get hasAnyChosenShippingMethod => _chosenShippingList.isNotEmpty;

  /// ✅ Auto-select FIRST available shipping method for every group that has none.
  /// This is the key fix to stop /order/place 500 when shipping_method_id is missing.
  Future<void> autoSelectShippingMethods(BuildContext context) async {
    if (_shippingList == null || _shippingList!.isEmpty) return;

    // Refresh chosen shipping from backend
    await getChosenShippingMethod(context);

    for (final group in _shippingList!) {
      final String? groupId = group.groupId; // ✅ CORRECT FIELD

      if (groupId == null || groupId.isEmpty) continue;

      final int? chosenId = getChosenMethodIdForGroup(groupId);

      if ((chosenId == null || chosenId == -1) &&
          group.shippingMethodList != null &&
          group.shippingMethodList!.isNotEmpty) {

        final int firstId = group.shippingMethodList!.first.id ?? -1;
        if (firstId != -1) {
          // ✅ Persist shipping method in backend
          await shippingServiceInterface.addShippingMethod(firstId, groupId);
        }
      }
    }

    // Reload chosen shipping
    await getChosenShippingMethod(context);
    notifyListeners();
  }


  // ======== API LOADERS ========

  Future<void> getShippingMethod(BuildContext context, List<List<CartModel>> cartProdList) async {
    _isLoading = true;
    notifyListeners();

    Provider.of<CartController>(context, listen: false).getCartDataLoaded();

    final List<int?> sellerIdList = [];
    final List<String?> sellerTypeList = [];
    final List<String?> groupList = [];

    _shippingList = [];

    for (final groupItems in cartProdList) {
      if (groupItems.isEmpty) continue;
      sellerIdList.add(groupItems[0].sellerId);
      sellerTypeList.add(groupItems[0].sellerIs);
      groupList.add(groupItems[0].cartGroupId);
      _shippingList!.add(ShippingModel(-1, groupItems[0].cartGroupId, []));
    }

    // load chosen methods first
    await getChosenShippingMethod(context);

    for (int i = 0; i < sellerIdList.length; i++) {
      final ApiResponseModel apiResponse =
      await shippingServiceInterface.getShippingMethod(sellerIdList[i], sellerTypeList[i]);

      if (apiResponse.response != null && apiResponse.response!.statusCode == 200) {
        final List<ShippingMethodModel> methods = [];
        apiResponse.response!.data.forEach((m) => methods.add(ShippingMethodModel.fromJson(m)));

        _shippingList![i].shippingMethodList = [];
        _shippingList![i].shippingMethodList!.addAll(methods);

        // try to match chosen id -> set shippingIndex
        final int? chosenId = getChosenMethodIdForGroup(groupList[i]);

        int index = -1;
        if (chosenId != null && chosenId != -1) {
          for (int j = 0; j < (_shippingList![i].shippingMethodList?.length ?? 0); j++) {
            if (_shippingList![i].shippingMethodList![j].id == chosenId) {
              index = j;
              break;
            }
          }
        }
        _shippingList![i].shippingIndex = index;
      } else {
        ApiChecker.checkApi(apiResponse);
      }
    }

    _isLoading = false;
    notifyListeners();

    // ✅ optional: immediately auto-pick to prevent checkout 500
    await autoSelectShippingMethods(context);
  }

  Future<void> getAdminShippingMethodList(BuildContext context) async {
    _isLoading = true;
    notifyListeners();

    Provider.of<CartController>(context, listen: false).getCartDataLoaded();
    _shippingList = [];

    await getChosenShippingMethod(context);

    final ApiResponseModel apiResponse = await shippingServiceInterface.getShippingMethod(1, 'admin');

    if (apiResponse.response != null && apiResponse.response!.statusCode == 200) {
      _shippingList!.add(ShippingModel(-1, '', []));

      final List<ShippingMethodModel> shippingMethodList = [];
      apiResponse.response!.data.forEach((m) => shippingMethodList.add(ShippingMethodModel.fromJson(m)));

      _shippingList![0].shippingMethodList = [];
      _shippingList![0].shippingMethodList!.addAll(shippingMethodList);

      int index = -1;
      if (_chosenShippingList.isNotEmpty && _chosenShippingList[0].shippingMethodId != null) {
        final int chosenId = _chosenShippingList[0].shippingMethodId!;
        for (int j = 0; j < (_shippingList![0].shippingMethodList?.length ?? 0); j++) {
          if (_shippingList![0].shippingMethodList![j].id == chosenId) {
            index = j;
            break;
          }
        }
      }
      _shippingList![0].shippingIndex = index;
    } else {
      ApiChecker.checkApi(apiResponse);
    }

    _isLoading = false;
    notifyListeners();

    // ✅ optional auto pick
    await autoSelectShippingMethods(context);
  }

  Future<void> getChosenShippingMethod(BuildContext context) async {
    final ApiResponseModel apiResponse = await shippingServiceInterface.getChosenShippingMethod();

    if (apiResponse.response != null && apiResponse.response!.statusCode == 200) {
      _chosenShippingList = [];
      apiResponse.response!.data.forEach(
            (s) => _chosenShippingList.add(ChosenShippingMethodModel.fromJson(s)),
      );
    } else {
      ApiChecker.checkApi(apiResponse);
    }

    notifyListeners();
  }
  bool get allGroupsHaveShipping {
    if (_shippingList == null || _shippingList!.isEmpty) return false;

    for (final group in _shippingList!) {
      final gid = group.groupId;
      if (gid == null) return false;

      final found = _chosenShippingList.any(
              (c) =>
          c.cartGroupId?.trim() == gid?.trim() &&
              (c.shippingMethodId ?? -1) > 0
      );

      if (!found) return false;
    }
    return true;
  }

  // ======== UI SELECTION + SAVE ========

  void setSelectedShippingMethod(int? index, int sellerIndex) {
    if (_shippingList == null) return;
    if (sellerIndex < 0 || sellerIndex >= _shippingList!.length) return;
    _shippingList![sellerIndex].shippingIndex = index;
    notifyListeners();
  }

  void initShippingMethodIndexList(int length) {
    _shippingList = [];
    for (int i = 0; i < length; i++) {
      _shippingList!.add(ShippingModel(0, '', null));
    }
    notifyListeners();
  }

  /// ✅ Call this when user selects a shipping method, or when auto-select is done.
  /// It writes selection to backend so /order/place includes shipping_method_id
  Future<void> addShippingMethod(BuildContext context, int? id, String? cartGroupId) async {
    if (id == null || id == -1) {
      showCustomSnackBarWidget(
        getTranslated('please_select_shipping_method', context) ?? 'Please select shipping method',
        Get.context!,
        snackBarType: SnackBarType.warning,
      );
      return;
    }

    _isLoading = true;
    notifyListeners();

    final ApiResponseModel apiResponse = await shippingServiceInterface.addShippingMethod(id, cartGroupId);

    if (apiResponse.response != null && apiResponse.response!.statusCode == 200) {
      await Provider.of<CartController>(Get.context!, listen: false).getCartData(Get.context!);

      // refresh chosen list after save
      await getChosenShippingMethod(Get.context!);

      // close dialog/sheet if any
      if (context.mounted) {
        Navigator.pop(Get.context!);
      }

      showCustomSnackBarWidget(
        getTranslated('shipping_method_added_successfully', Get.context!),
        Get.context!,
        snackBarType: SnackBarType.success,
      );
    } else {
      if (context.mounted) {
        Navigator.pop(Get.context!);
      }
      ApiChecker.checkApi(apiResponse);
    }

    _isLoading = false;
    notifyListeners();
  }

  // (kept from your snippet)
  String? _selectedShippingType;
  String? get selectedShippingType => _selectedShippingType;

  final List<SelectedShippingType> _selectedShippingTypeList = [];
  List<SelectedShippingType> get selectedShippingTypeList => _selectedShippingTypeList;
}
