import 'package:flutter_sixvalley_ecommerce/interface/repo_interface.dart';
import 'package:flutter_sixvalley_ecommerce/data/model/api_response.dart';

abstract class CheckoutRepositoryInterface implements RepositoryInterface{

  Future<dynamic> cashOnDeliveryPlaceOrder({
    String? addressID,
    String? couponCode,
    String? couponDiscountAmount,
    String? billingAddressId,
    String? orderNote,
    bool? isCheckCreateAccount,
    String? password,
    double? cashChangeAmount,
    String? currentCurrencyCode,
    int? shippingMethodId,
    List<String>? cartGroupIds,
  });

  Future<dynamic> offlinePaymentPlaceOrder(String? addressID, String? couponCode, String? couponDiscountAmount, String? billingAddressId, String? orderNote, List <String?> typeKey, List<String> typeValue, int? id, String name, String? paymentNote, bool? isCheckCreateAccount, String? password);

  Future<dynamic> walletPaymentPlaceOrder(String? addressID, String? couponCode,String? couponDiscountAmount, String? billingAddressId, String? orderNote, bool? isCheckCreateAccount, String? password);

  Future<dynamic> digitalPaymentPlaceOrder(String? orderNote, String? customerId, String? addressId, String? billingAddressId, String? couponCode, String? couponDiscount, String? paymentMethod, bool? isCheckCreateAccount, String? password);

  Future<dynamic> offlinePaymentList();

  Future<dynamic> getReferralAmount(String? amount);
  Future<ApiResponseModel> whishInitiatePayment({
    required String addressID,
    required String billingAddressId,
    required int shippingMethodId,
    required List<String> cartGroupIds,

    String? orderNote,
    String? couponCode,
    String? couponDiscountAmount,

    bool isCheckCreateAccount,
    String? password,
    String? currentCurrencyCode,
  });




}