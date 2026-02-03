import 'dart:async';
import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:flutter/material.dart';
import 'package:flutter_sixvalley_ecommerce/data/local/cache_response.dart';
import 'package:flutter_sixvalley_ecommerce/data/model/api_response.dart';
import 'package:flutter_sixvalley_ecommerce/features/deal/domain/models/flash_deal_model.dart';
import 'package:flutter_sixvalley_ecommerce/features/deal/domain/services/flash_deal_service_interface.dart';
import 'package:flutter_sixvalley_ecommerce/features/product/domain/models/product_model.dart';
import 'package:flutter_sixvalley_ecommerce/helper/api_checker.dart';
import 'package:flutter_sixvalley_ecommerce/main.dart';
import 'package:flutter_sixvalley_ecommerce/utill/app_constants.dart';
import 'package:intl/intl.dart';

class FlashDealController extends ChangeNotifier {
  final FlashDealServiceInterface flashDealServiceInterface;
  FlashDealController({required this.flashDealServiceInterface});

  FlashDealModel? _flashDeal;
  final List<Product> _flashDealList = [];
  Duration? _duration;
  Timer? _timer;
  FlashDealModel? get flashDeal => _flashDeal;
  List<Product> get flashDealList => _flashDealList;
  Duration? get duration => _duration;
  int? _currentIndex;
  int? get currentIndex => _currentIndex;

  Future<void> getFlashDealList(bool reload, bool notify) async {


    var localData =  await database.getCacheResponseById(AppConstants.flashDealUri);
    CacheResponseData? localData2;

    if(localData != null) {

      final decoded = jsonDecode(localData.response);

      if (decoded is List && decoded.isNotEmpty) {
        final first = decoded.first;
        if (first is Map<String, dynamic>) {
          _flashDeal = FlashDealModel.fromJson(first);
        } else {
          _flashDeal = null;
        }
      } else if (decoded is Map<String, dynamic>) {
        _flashDeal = FlashDealModel.fromJson(decoded);
      } else {
        _flashDeal = null;
      }


      if (_flashDeal != null && _flashDeal!.id != null) {

        DateTime endTime = DateFormat("yyyy-MM-dd").parse(_flashDeal!.endDate!).add(const Duration(days: 2));
        _duration = endTime.difference(DateTime.now());
        _timer?.cancel();
        _timer = null;
        _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
          _duration = _duration! - const Duration(seconds: 1);
          notifyListeners();
        });

        localData2 =  await database.getCacheResponseById(AppConstants.flashDealProductUri);

        if(localData2 != null) {
          _flashDealList.clear();
          final products = jsonDecode(localData2.response);

          _flashDealList.clear();

          if (products is List) {
            for (final flashDeal in products) {
              _flashDealList.add(Product.fromJson(flashDeal));
            }
          }
          _currentIndex = 0;
        }
      }
      notifyListeners();
    }



    if (_flashDealList.isEmpty || reload) {

      ApiResponseModel apiResponse = await flashDealServiceInterface.getFlashDeal();
      if (apiResponse.response != null && apiResponse.response!.statusCode == 200) {
        final data = apiResponse.response!.data;

        if (data is List && data.isNotEmpty) {
          final first = data.first;
          if (first is Map<String, dynamic>) {
            _flashDeal = FlashDealModel.fromJson(first);
          } else {
            _flashDeal = null;
          }
        } else if (data is Map<String, dynamic>) {
          _flashDeal = FlashDealModel.fromJson(data);
        } else {
          _flashDeal = null;
        }




        if(localData != null) {
          await database.updateCacheResponse(AppConstants.flashDealUri, CacheResponseCompanion(
            endPoint: const Value(AppConstants.flashDealUri),
            header: Value(jsonEncode(apiResponse.response!.headers.map)),
            response: Value(jsonEncode(apiResponse.response!.data)),
          ));
        } else {
          await database.insertCacheResponse(
            CacheResponseCompanion(
              endPoint: const Value(AppConstants.flashDealUri),
              header: Value(jsonEncode(apiResponse.response!.headers.map)),
              response: Value(jsonEncode(apiResponse.response!.data)),
            ),
          );
        }

        if (_flashDeal != null && _flashDeal!.id != null) {
          if (_flashDeal?.endDate != null && _flashDeal!.endDate!.isNotEmpty) {
            DateTime endTime = DateFormat("yyyy-MM-dd")
                .parse(_flashDeal!.endDate!)
                .add(const Duration(days: 2));

            _duration = endTime.difference(DateTime.now());
          } else {
            _duration = null;
          }

          _timer?.cancel();
          _timer = null;
          _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
            if (_duration != null) {
              _duration = _duration! - const Duration(seconds: 1);
            }
            notifyListeners();

          });

          ApiResponseModel megaDealResponse = await flashDealServiceInterface.get(_flashDeal!.id.toString());



          if (megaDealResponse.response != null && megaDealResponse.response!.statusCode == 200) {
            _flashDealList.clear();
            final productData = megaDealResponse.response!.data;

            _flashDealList.clear();

            if (productData is List) {
              for (final item in productData) {
                if (item is Map<String, dynamic>) {
                  _flashDealList.add(Product.fromJson(item));
                }
              }

            }

            _currentIndex = _flashDealList.isNotEmpty ? 0 : null;


            if(localData2 != null) {
              await database.updateCacheResponse(AppConstants.flashDealProductUri, CacheResponseCompanion(
                endPoint: const Value(AppConstants.flashDealProductUri),
                header: Value(jsonEncode(megaDealResponse.response!.headers.map)),
                response: Value(jsonEncode(megaDealResponse.response!.data)),
              ));
            } else {
              await database.insertCacheResponse(
                CacheResponseCompanion(
                  endPoint: const Value(AppConstants.flashDealProductUri),
                  header: Value(jsonEncode(megaDealResponse.response!.headers.map)),
                  response: Value(jsonEncode(megaDealResponse.response!.data)),
                ),
              );
            }
            notifyListeners();
          } else {
            ApiChecker.checkApi( megaDealResponse);
          }
        } else {
          notifyListeners();
        }
      } else {
        ApiChecker.checkApi( apiResponse);
      }
    }
  }
  void setCurrentIndex(int index) {
    _currentIndex = index;
    notifyListeners();
  }
}
