import 'dart:developer';

import 'package:flutter_sixvalley_ecommerce/data/datasource/remote/dio/dio_client.dart';
import 'package:flutter_sixvalley_ecommerce/data/datasource/remote/exception/api_error_handler.dart';
import 'package:flutter_sixvalley_ecommerce/data/model/api_response.dart';
import 'package:flutter_sixvalley_ecommerce/features/auth/controllers/auth_controller.dart';
import 'package:flutter_sixvalley_ecommerce/features/shipping/domain/repositories/shipping_repository_interface.dart';
import 'package:flutter_sixvalley_ecommerce/main.dart';
import 'package:flutter_sixvalley_ecommerce/utill/app_constants.dart';
import 'package:provider/provider.dart';
import 'package:dio/dio.dart';

class ShippingRepository implements ShippingRepositoryInterface {
  final DioClient dioClient;
  ShippingRepository({required this.dioClient});

  // ================================
  // GET AVAILABLE SHIPPING METHODS
  // ================================
  @override
  Future<ApiResponseModel> getShippingMethod(int? sellerId, String? type) async {
    try {
      final response = await dioClient.get(
        '${AppConstants.getShippingMethod}/$sellerId/$type',
      );
      return ApiResponseModel.withSuccess(response);
    } catch (e) {
      return ApiResponseModel.withError(ApiErrorHandler.getMessage(e));
    }
  }

  // ================================
  // ADD / SAVE SHIPPING METHOD
  // ================================
  @override
  Future<ApiResponseModel> addShippingMethod(int? id, String? cartGroupId) async {
    try {
      final auth =
      Provider.of<AuthController>(Get.context!, listen: false);
      final bool isLoggedIn = auth.isLoggedIn();

      final Map<String, dynamic> body = {
        'id': id,
        'cart_group_id': cartGroupId,
      };

      // ✅ ONLY guest users send guest_id
      if (!isLoggedIn) {
        body['guest_id'] = auth.getGuestToken();
      }

      log('ADD SHIPPING BODY => $body');

      final response = await dioClient.post(
        AppConstants.chooseShippingMethod,
        data: body,
        options: Options(
          // 🔑 prevent Dio interceptor from re-adding guest_id
          extra: {'skipGuest': isLoggedIn},
        ),
      );

      return ApiResponseModel.withSuccess(response);
    } catch (e) {
      return ApiResponseModel.withError(ApiErrorHandler.getMessage(e));
    }
  }

  // ================================
  // GET CHOSEN SHIPPING METHOD
  // ================================
  @override
  Future<ApiResponseModel> getChosenShippingMethod() async {
    try {
      final auth =
      Provider.of<AuthController>(Get.context!, listen: false);
      final bool isLoggedIn = auth.isLoggedIn();

      final response = await dioClient.get(
        AppConstants.chosenShippingMethod,
        options: Options(
          // 🔑 VERY IMPORTANT
          // Logged-in users MUST NOT send guest_id
          extra: {'skipGuest': isLoggedIn},
        ),
      );

      return ApiResponseModel.withSuccess(response);
    } catch (e) {
      return ApiResponseModel.withError(ApiErrorHandler.getMessage(e));
    }
  }

  // ================================
  // UNUSED CRUD METHODS (kept to satisfy interface)
  // ================================
  @override
  Future add(value) {
    throw UnimplementedError();
  }

  @override
  Future delete(int id) {
    throw UnimplementedError();
  }

  @override
  Future update(Map<String, dynamic> body, int id) {
    throw UnimplementedError();
  }

  @override
  Future getList({int? offset}) {
    throw UnimplementedError();
  }

  @override
  Future get(String id) {
    throw UnimplementedError();
  }
}
