import 'package:flutter/material.dart';
import 'package:flutter_sixvalley_ecommerce/common/basewidget/show_custom_snakbar_widget.dart';
import 'package:flutter_sixvalley_ecommerce/data/model/api_response.dart';
import 'package:flutter_sixvalley_ecommerce/features/address/domain/models/address_model.dart';
import 'package:flutter_sixvalley_ecommerce/features/address/domain/models/label_model.dart';
import 'package:flutter_sixvalley_ecommerce/features/address/domain/models/restricted_zip_model.dart';
import 'package:flutter_sixvalley_ecommerce/features/address/domain/services/address_service_interface.dart';
import 'package:flutter_sixvalley_ecommerce/helper/api_checker.dart';
import 'package:flutter_sixvalley_ecommerce/main.dart';

class AddressController with ChangeNotifier {
  final AddressServiceInterface addressServiceInterface;
  AddressController({required this.addressServiceInterface});

  List<String> _restrictedCountryList = [];
  List<String> get restrictedCountryList => _restrictedCountryList;

  List<RestrictedZipModel> _restrictedZipList = [];
  List<RestrictedZipModel> get restrictedZipList => _restrictedZipList;

  final List<String> _zipNameList = [];
  List<String> get zipNameList => _zipNameList;

  final TextEditingController _searchZipController = TextEditingController();
  TextEditingController get searchZipController => _searchZipController;

  final TextEditingController _searchCountryController = TextEditingController();
  TextEditingController get searchCountryController => _searchCountryController;

  List<AddressModel>? _addressList;
  List<AddressModel>? get addressList => _addressList;

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  // -----------------------------
  // Restricted Countries
  // -----------------------------
  Future<void> getRestrictedDeliveryCountryList() async {
    ApiResponseModel apiResponse =
    await addressServiceInterface.getDeliveryRestrictedCountryList();

    if (apiResponse.response != null &&
        apiResponse.response!.statusCode == 200 &&
        apiResponse.response!.data is List) {
      _restrictedCountryList = List<String>.from(apiResponse.response!.data);
    } else {
      _restrictedCountryList = [];
      ApiChecker.checkApi(apiResponse);
    }

    notifyListeners();
  }

  Future<void> getDeliveryRestrictedCountryBySearch(String searchName) async {
    _restrictedCountryList = [];
    notifyListeners();

    ApiResponseModel response =
    await addressServiceInterface.getDeliveryRestrictedCountryBySearch(searchName);

    if (response.response != null &&
        response.response!.statusCode == 200 &&
        response.response!.data is List) {
      _restrictedCountryList = List<String>.from(response.response!.data);
    } else {
      _restrictedCountryList = [];
      ApiChecker.checkApi(response);
    }

    notifyListeners();
  }

  // -----------------------------
  // Restricted Zips
  // -----------------------------
  Future<void> getRestrictedDeliveryZipList() async {
    ApiResponseModel apiResponse =
    await addressServiceInterface.getDeliveryRestrictedZipList();

    if (apiResponse.response != null &&
        apiResponse.response!.statusCode == 200 &&
        apiResponse.response!.data is List) {
      _restrictedZipList = (apiResponse.response!.data as List)
          .map((e) => RestrictedZipModel.fromJson(e))
          .toList();
    } else {
      _restrictedZipList = [];
      ApiChecker.checkApi(apiResponse);
    }

    notifyListeners();
  }

  Future<void> getDeliveryRestrictedZipBySearch(String searchName) async {
    _restrictedZipList = [];
    notifyListeners();

    ApiResponseModel response =
    await addressServiceInterface.getDeliveryRestrictedZipBySearch(searchName);

    if (response.response != null &&
        response.response!.statusCode == 200 &&
        response.response!.data is List) {
      _restrictedZipList = (response.response!.data as List)
          .map((e) => RestrictedZipModel.fromJson(e))
          .toList();
    } else {
      _restrictedZipList = [];
      ApiChecker.checkApi(response);
    }

    notifyListeners();
  }

  // -----------------------------
  // Address List
  // -----------------------------
  Future<List<AddressModel>?> getAddressList({
    bool fromRemove = false,
    bool isShipping = false,
    bool isBilling = false,
    bool all = false,
  }) async {
    _isLoading = true;
    notifyListeners();

    _addressList = await addressServiceInterface.getList(
      isShipping: isShipping,
      isBilling: isBilling,
      fromRemove: fromRemove,
      all: all,
    );

    _isLoading = false;
    notifyListeners();

    return _addressList;
  }

  // -----------------------------
  // CRUD
  // -----------------------------
  Future<void> deleteAddress(int id) async {
    ApiResponseModel apiResponse = await addressServiceInterface.delete(id);

    if (apiResponse.response != null && apiResponse.response!.statusCode == 200) {
      final msg = apiResponse.response!.data is Map
          ? (apiResponse.response!.data['message']?.toString() ?? '')
          : '';
      if (msg.isNotEmpty) {
        showCustomSnackBarWidget(msg, Get.context!, snackBarType: SnackBarType.success);
      }
      await getAddressList(fromRemove: true);
    } else {
      ApiChecker.checkApi(apiResponse);
    }

    notifyListeners();
  }

  Future<ApiResponseModel> addAddress(AddressModel addressModel) async {
    _isLoading = true;
    notifyListeners();

    ApiResponseModel apiResponse = await addressServiceInterface.add(addressModel);

    _isLoading = false;

    if (apiResponse.response != null && apiResponse.response!.statusCode == 200) {
      final msg = apiResponse.response!.data is Map
          ? (apiResponse.response!.data['message']?.toString() ??
          apiResponse.response!.data["message"]?.toString() ??
          '')
          : '';
      if (msg.isNotEmpty) {
        showCustomSnackBarWidget(msg, Get.context!, snackBarType: SnackBarType.success);
      }
      await getAddressList();
    } else {
      ApiChecker.checkApi(apiResponse);
    }

    notifyListeners();
    return apiResponse;
  }

  Future<void> updateAddress(
      BuildContext context, {
        required AddressModel addressModel,
        int? addressId,
      }) async {
    if (addressId == null) return;

    _isLoading = true;
    notifyListeners();

    ApiResponseModel apiResponse =
    await addressServiceInterface.update(addressModel.toJson(), addressId);

    _isLoading = false;

    if (apiResponse.response != null && apiResponse.response!.statusCode == 200) {
      Navigator.pop(Get.context!);
      await getAddressList();

      final msg = apiResponse.response!.data is Map
          ? (apiResponse.response!.data['message']?.toString() ??
          apiResponse.response!.data["message"]?.toString() ??
          '')
          : '';
      if (msg.isNotEmpty) {
        showCustomSnackBarWidget(msg, Get.context!, snackBarType: SnackBarType.success);
      }
    } else {
      ApiChecker.checkApi(apiResponse);
    }

    notifyListeners();
  }

  // -----------------------------
  // UI Helpers
  // -----------------------------
  void setZip(String zip) {
    _searchZipController.text = zip;
    notifyListeners();
  }

  void setCountry(String country) {
    _searchCountryController.text = country;
    notifyListeners();
  }

  // -----------------------------
  // Address Type
  // -----------------------------
  List<LabelAsModel> addressTypeList = [];
  int _selectAddressIndex = 0;
  int get selectAddressIndex => _selectAddressIndex;

  void updateAddressIndex(int index, bool notify) {
    _selectAddressIndex = index;
    if (notify) {
      notifyListeners();
    }
  }

  Future<List<LabelAsModel>> getAddressType() async {
    if (addressTypeList.isEmpty) {
      addressTypeList = addressServiceInterface.getAddressType();
    }
    return addressTypeList;
  }

  void resetAddressList({bool isUpdate = true}) {
    _addressList = [];
    if (isUpdate) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _searchZipController.dispose();
    _searchCountryController.dispose();
    super.dispose();
  }
}
