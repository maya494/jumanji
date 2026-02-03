import 'dart:developer';

import 'package:flutter_sixvalley_ecommerce/data/model/api_response.dart';
import 'package:flutter_sixvalley_ecommerce/data/model/error_response.dart';
import 'package:flutter_sixvalley_ecommerce/localization/language_constrants.dart';
import 'package:flutter_sixvalley_ecommerce/main.dart';
import 'package:flutter_sixvalley_ecommerce/features/auth/controllers/auth_controller.dart';
import 'package:flutter_sixvalley_ecommerce/common/basewidget/show_custom_snakbar_widget.dart';
import 'package:provider/provider.dart';

class ApiChecker {
  static void checkApi(
      ApiResponseModel apiResponse, {
        bool firebaseResponse = false,
        bool showSnackBar = true,
      }) {
    showSnackBar = false;
    dynamic errorResponse;

    if (apiResponse.error == null) {
      errorResponse = null;
    } else if (apiResponse.error is String) {
      errorResponse = apiResponse.error;
    } else if (apiResponse.error is Map<String, dynamic>) {
      errorResponse = ErrorResponse.fromJson(apiResponse.error);
    } else {
      errorResponse = apiResponse.error.toString();
    }

    if (apiResponse.error == "Failed to load data - status code: 401") {
      Provider.of<AuthController>(Get.context!, listen: false).clearSharedData();
    }
    else if (apiResponse.response?.statusCode == 500) {
      if (showSnackBar) {
        showCustomSnackBarWidget(
          getTranslated('internal_server_error', Get.context!),
          Get.context!,
          snackBarType: SnackBarType.error,
        );
      }
    }
    else if (apiResponse.response?.statusCode == 503) {
      if (showSnackBar) {
        showCustomSnackBarWidget(
          apiResponse.response?.data['message'],
          Get.context!,
          snackBarType: SnackBarType.error,
        );
      }
    }
    else {
      log("==ff=>${apiResponse.error}");
      String? errorMessage = apiResponse.error.toString();

      if (!showSnackBar) return;

      showCustomSnackBarWidget(
        firebaseResponse && errorResponse is String
            ? errorResponse.replaceAll('_', ' ')
            : errorMessage ?? getTranslated('something_went_wrong', Get.context!),
        Get.context!,
        snackBarType: SnackBarType.error,
      );
    }
  }



  static ErrorResponse getError(ApiResponseModel apiResponse){
    ErrorResponse error;

    try{
      error = ErrorResponse.fromJson(apiResponse.response?.data);
    }catch(e){
      if(apiResponse.error is String){
        error = ErrorResponse(errors: [Errors(code: '', message: apiResponse.error.toString())]);

      }else{
        error = ErrorResponse.fromJson(apiResponse.error);
      }
    }
    return error;
  }
}