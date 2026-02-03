import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:flutter_sixvalley_ecommerce/common/enums/data_source_enum.dart';
import 'package:flutter_sixvalley_ecommerce/data/local/cache_response.dart';
import 'package:flutter_sixvalley_ecommerce/data/model/api_response.dart';
import 'package:flutter_sixvalley_ecommerce/helper/api_checker.dart';

class DataSyncHelper {
  /// Generic method to fetch data from local and remote sources
  static Future<void> fetchAndSyncData({
    required Future<ApiResponseModel<CacheResponseData>> Function() fetchFromLocal,
    required Future<ApiResponseModel<Response>> Function() fetchFromClient,
    required Function(dynamic, DataSourceEnum source) onResponse,
  }) async {

    // 1️⃣ Try local cache FIRST (SAFE)
    final localResponse = await fetchFromLocal();

    if (localResponse.isSuccess) {
      final cached = localResponse.response?.response;

      if (cached != null && cached.trim().isNotEmpty) {
        try {
          final decoded = jsonDecode(cached);
          onResponse(decoded, DataSourceEnum.local);
        } catch (e) {
          // Corrupted or invalid cache → ignore safely
          print('⚠️ Cache decode failed: $e');
        }
      }
    }

    // 2️⃣ Always try client API
    final clientResponse = await fetchFromClient();

    if (clientResponse.isSuccess) {
      onResponse(clientResponse.response?.data, DataSourceEnum.client);
    } else {
      ApiChecker.checkApi(clientResponse);
    }
  }

}
