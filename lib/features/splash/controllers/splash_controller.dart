import 'dart:async';
import 'dart:convert';
import 'package:drift/drift.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter_sixvalley_ecommerce/common/basewidget/show_custom_snakbar_widget.dart';
import 'package:flutter_sixvalley_ecommerce/data/local/cache_response.dart';
import 'package:flutter_sixvalley_ecommerce/data/model/api_response.dart';
import 'package:flutter_sixvalley_ecommerce/features/splash/domain/models/business_pages_model.dart';
import 'package:flutter_sixvalley_ecommerce/helper/route_healper.dart';
import 'package:flutter_sixvalley_ecommerce/features/splash/domain/models/config_model.dart';
import 'package:flutter_sixvalley_ecommerce/features/splash/domain/services/splash_service_interface.dart';
import 'package:flutter_sixvalley_ecommerce/helper/api_checker.dart';
import 'package:flutter_sixvalley_ecommerce/main.dart';
import 'package:flutter_sixvalley_ecommerce/utill/app_constants.dart';

class SplashController extends ChangeNotifier {
  final SplashServiceInterface? splashServiceInterface;
  SplashController({required this.splashServiceInterface});

  ConfigModel? _configModel;
  BaseUrls? _baseUrls;
  CurrencyList? _myCurrency;
  CurrencyList? _usdCurrency;
  CurrencyList? _defaultCurrency;
  int? _currencyIndex;
  bool _hasConnection = true;
  bool _fromSetting = false;
  bool _firstTimeConnectionCheck = true;
  bool _onOff = true;
  bool get onOff => _onOff;
  bool isConfigCall = false;

  ConfigModel? get configModel => _configModel;
  BaseUrls? get baseUrls => _baseUrls;
  CurrencyList? get myCurrency => _myCurrency;
  CurrencyList? get usdCurrency => _usdCurrency;
  CurrencyList? get defaultCurrency => _defaultCurrency;
  int? get currencyIndex => _currencyIndex;
  bool get hasConnection => _hasConnection;
  bool get fromSetting => _fromSetting;
  bool get firstTimeConnectionCheck => _firstTimeConnectionCheck;
  BuildContext? _buildContext;

  List<BusinessPageModel>? _defaultBusinessPages;
  List<BusinessPageModel>? get defaultBusinessPages => _defaultBusinessPages;

  List<BusinessPageModel>? _businessPages;
  List<BusinessPageModel>? get businessPages => _businessPages;

  Future<bool> initConfig(
    BuildContext context,
      Function(ConfigModel? configModel)? onLocalDataReceived,
      Function(ConfigModel? configModel)? onApiDataReceived,
      ) async {
    // final ThemeController themeController = Provider.of<ThemeController>(context, listen: false);

   var configLocalData =  await database.getCacheResponseById(AppConstants.configUri);

   // bool localMaintainanceMode = false;

   isConfigCall = false;

   if(configLocalData != null) {
     _configModel = ConfigModel.fromJson(jsonDecode(configLocalData.response));

     // localMaintainanceMode = (_configModel?.maintenanceModeData?.maintenanceStatus == 1 && _configModel?.maintenanceModeData?.selectedMaintenanceSystem?.customerApp == 1);

     String? currencyCode = splashServiceInterface!.getCurrency();

     for(CurrencyList currencyList in _configModel!.currencyList!) {
       if(currencyList.id == _configModel!.systemDefaultCurrency) {
         if(currencyCode == null || currencyCode.isEmpty) {
           currencyCode = currencyList.code;
         }
         _defaultCurrency = currencyList;
       }
       if(currencyList.code == 'USD') {
         _usdCurrency = currencyList;
       }
     }
     getCurrencyData(currencyCode);

     if(onLocalDataReceived != null) {
       onLocalDataReceived(configModel);
     }

   }

    _hasConnection = true;
   ApiResponseModel apiResponse = await splashServiceInterface!.getConfig();

   bool isSuccess = false;

   if (apiResponse.response != null && apiResponse.response!.statusCode == 200) {
     try {
       final data = apiResponse.response!.data;

       _configModel = ConfigModel.fromJson(data);
       _baseUrls = _configModel?.baseUrls;

       isConfigCall = true;
       _hasConnection = true;

       if (onApiDataReceived != null) {
         onApiDataReceived(_configModel);
       }

       // ---- Currency setup (safe) ----
       String? currencyCode = splashServiceInterface!.getCurrency();

       for (CurrencyList currency in _configModel?.currencyList ?? []) {
         if (currency.id == _configModel?.systemDefaultCurrency) {
           currencyCode ??= currency.code;
           _defaultCurrency = currency;
         }
         if (currency.code == 'USD') {
           _usdCurrency = currency;
         }
       }

       if (currencyCode != null) {
         getCurrencyData(currencyCode);
       }

       // ---- Cache (safe) ----
       if (configLocalData != null) {
         await database.updateCacheResponse(
           AppConstants.configUri,
           CacheResponseCompanion(
             endPoint: const Value(AppConstants.configUri),
             header: Value(jsonEncode(apiResponse.response!.headers.map)),
             response: Value(jsonEncode(data)),
           ),
         );
       } else {
         await database.insertCacheResponse(
           CacheResponseCompanion(
             endPoint: const Value(AppConstants.configUri),
             header: Value(jsonEncode(apiResponse.response!.headers.map)),
             response: Value(jsonEncode(data)),
           ),
         );
       }


       isSuccess = true;
     } catch (e, st) {
       debugPrint('❌ CONFIG PARSE ERROR: $e');
       debugPrint('$st');

       // 🚑 ESCAPE ROUTE — NEVER FREEZE
       isSuccess = true;
     }
   } else {
     ApiChecker.checkApi(apiResponse);
     _hasConnection = false;
   }

   notifyListeners();
   return isSuccess;

  }


  void setFirstTimeConnectionCheck(bool isChecked) {
    _firstTimeConnectionCheck = isChecked;
  }

  void getCurrencyData(String? currencyCode) {
    if (_configModel?.currencyList == null || _configModel!.currencyList!.isEmpty) return;
    if (currencyCode == null || currencyCode.isEmpty) return;

    for (final currency in _configModel!.currencyList!) {
      if (currencyCode == currency.code) {
        _myCurrency = currency;
        _currencyIndex = _configModel!.currencyList!.indexOf(currency);
        break;
      }
    }
  }


  Future<void> getBusinessPagesList(String type) async {
    try {
      ApiResponseModel apiResponse = await splashServiceInterface!.getBusinessPages(type);

      if (apiResponse.response != null && apiResponse.response!.statusCode == 200) {
        final body = apiResponse.response!.data;

        if (body is List) {
          if (type == 'default') {
            _defaultBusinessPages = body.map((e) => BusinessPageModel.fromJson(e)).toList();
          } else {
            _businessPages = body.map((e) => BusinessPageModel.fromJson(e)).toList();
          }
        } else {
          // backend returned something unexpected
          if (type == 'default') _defaultBusinessPages = [];
          else _businessPages = [];
        }

      } else {
        // ✅ if 404/500: just use empty list (no crash)
        if (type == 'default') _defaultBusinessPages = [];
        else _businessPages = [];
      }
    } catch (_) {
      if (type == 'default') _defaultBusinessPages = [];
      else _businessPages = [];
    }

    notifyListeners();
  }




  void setCurrency(int index) {
    splashServiceInterface!.setCurrency(_configModel!.currencyList![index].code!);
    getCurrencyData(_configModel!.currencyList![index].code);
    notifyListeners();
  }

  void initSharedPrefData() {
    splashServiceInterface!.initSharedData();
  }

  void setFromSetting(bool isSetting) {
    _fromSetting = isSetting;
  }

  bool? showIntro() {
    return splashServiceInterface!.showIntro();
  }

  void disableIntro() {
    splashServiceInterface!.disableIntro();
  }

  void changeAnnouncementOnOff(bool on){
    _onOff = !_onOff;
    notifyListeners();
  }


  void _startTimer (DateTime startTime) {
    Timer.periodic(const Duration(seconds: 30), (Timer timer) {

      DateTime now = DateTime.now();

      if (now.isAfter(startTime) || now.isAtSameMomentAs(startTime)) {
        timer.cancel();
        RouterHelper.getMaintenanceRoute(action: RouteAction.pushReplacement);
      }

    });
  }

  void setMaintenanceContext(BuildContext context) {
    _buildContext = context;
  }

  void removeMaintenanceContext() {
    _buildContext = null;
  }
  //
  bool isMaintenanceModeScreen() {
    if (_buildContext == null || configModel?.maintenanceModeData?.maintenanceStatus == 1) {
      return false;
    }
    return ModalRoute.of(_buildContext!)?.settings.name == 'MaintenanceScreen';
  }


}
