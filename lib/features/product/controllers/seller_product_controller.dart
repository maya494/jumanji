import 'package:flutter/material.dart';
import 'package:flutter_sixvalley_ecommerce/data/model/api_response.dart';
import 'package:flutter_sixvalley_ecommerce/features/product/domain/models/product_model.dart';
import 'package:flutter_sixvalley_ecommerce/features/product/domain/services/seller_product_service_interface.dart';
import 'package:flutter_sixvalley_ecommerce/helper/api_checker.dart';
import 'package:flutter_sixvalley_ecommerce/features/shop/domain/models/shop_again_from_recent_store_model.dart';
import 'package:flutter_sixvalley_ecommerce/common/enums/data_source_enum.dart';
import 'package:flutter_sixvalley_ecommerce/helper/data_sync_helper.dart';

class SellerProductController extends ChangeNotifier {
  final SellerProductServiceInterface sellerProductServiceInterface;
  SellerProductController({required this.sellerProductServiceInterface});

  ProductModel? sellerProduct;
  ProductModel? sellerMoreProduct;
  ProductModel? bestSellingProduct;
  ProductModel? sellerWiseFeaturedProduct;
  ProductModel? sellerWiseRecommendedProduct;

  bool _isFilterApply = false;
  bool get isFilterApply => _isFilterApply;

  // --------------------------------------------------
  // Seller product list
  // --------------------------------------------------
  Future<ApiResponseModel> getSellerProductList(
      String sellerId,
      int offset,
      String productId, {
        bool reload = true,
        String search = '',
        String? categoryIds = '[]',
        String? brandIds = '[]',
        String? authorIds = '[]',
        String? publishingIds = '[]',
        String? productType = 'all',
      }) async {
    final apiResponse = await sellerProductServiceInterface.getSellerProductList(
      sellerId,
      offset.toString(),
      productId,
      categoryIds: categoryIds,
      brandIds: brandIds,
      search: search,
      authorIds: authorIds,
      publishingIds: publishingIds,
      productType: productType,
    );

    if (apiResponse.response != null &&
        apiResponse.response!.statusCode == 200) {
      final newModel = ProductModel.fromJson(apiResponse.response!.data);

      if (offset == 1 || sellerProduct == null || reload) {
        sellerProduct = newModel;
      } else {
        sellerProduct = ProductModel(
          products: [
            ...(sellerProduct!.products ?? <Product>[]),
            ...(newModel.products ?? <Product>[]),
          ],
          offset: newModel.offset,
          totalSize: newModel.totalSize,
        );
      }
    } else {
      ApiChecker.checkApi(apiResponse);
    }

    notifyListeners();
    return apiResponse;
  }

  // --------------------------------------------------
  // More from the shop
  // --------------------------------------------------
  Future<ApiResponseModel> getSellerMoreProductList(
      String sellerId,
      int offset,
      String productId,
      ) async {
    final apiResponse = await sellerProductServiceInterface.getSellerProductList(
      sellerId,
      offset.toString(),
      productId,
    );

    if (apiResponse.response != null &&
        apiResponse.response!.statusCode == 200) {
      final newModel = ProductModel.fromJson(apiResponse.response!.data);

      if (offset == 1 || sellerMoreProduct == null) {
        sellerMoreProduct = newModel;
      } else {
        sellerMoreProduct = ProductModel(
          products: [
            ...(sellerMoreProduct!.products ?? <Product>[]),
            ...(newModel.products ?? <Product>[]),
          ],
          offset: newModel.offset,
          totalSize: newModel.totalSize,
        );
      }
    } else {
      ApiChecker.checkApi(apiResponse);
    }

    notifyListeners();
    return apiResponse;
  }

  // --------------------------------------------------
  // Best selling products
  // --------------------------------------------------
  Future<void> getSellerWiseBestSellingProductList(
      String sellerId, int offset) async {
    final apiResponse = await sellerProductServiceInterface
        .getSellerWiseBestSellingProductList(sellerId, offset.toString());

    if (apiResponse.response != null &&
        apiResponse.response!.statusCode == 200) {
      final newModel = ProductModel.fromJson(apiResponse.response!.data);

      if (offset == 1 || bestSellingProduct == null) {
        bestSellingProduct = newModel;
      } else {
        bestSellingProduct = ProductModel(
          products: [
            ...(bestSellingProduct!.products ?? <Product>[]),
            ...(newModel.products ?? <Product>[]),
          ],
          offset: newModel.offset,
          totalSize: newModel.totalSize,
        );
      }
    } else {
      ApiChecker.checkApi(apiResponse);
    }

    notifyListeners();
  }

  // --------------------------------------------------
  // Featured products
  // --------------------------------------------------
  Future<void> getSellerWiseFeaturedProductList(
      String sellerId, int offset) async {
    final apiResponse = await sellerProductServiceInterface
        .getSellerWiseFeaturedProductList(sellerId, offset.toString());

    if (apiResponse.response != null &&
        apiResponse.response!.statusCode == 200) {
      final newModel = ProductModel.fromJson(apiResponse.response!.data);

      if (offset == 1 || sellerWiseFeaturedProduct == null) {
        sellerWiseFeaturedProduct = newModel;
      } else {
        sellerWiseFeaturedProduct = ProductModel(
          products: [
            ...(sellerWiseFeaturedProduct!.products ?? <Product>[]),
            ...(newModel.products ?? <Product>[]),
          ],
          offset: newModel.offset,
          totalSize: newModel.totalSize,
        );
      }
    } else {
      ApiChecker.checkApi(apiResponse);
    }

    notifyListeners();
  }

  // --------------------------------------------------
  // Recommended products
  // --------------------------------------------------
  Future<void> getSellerWiseRecommendedProductList(
      String sellerId, int offset) async {
    final apiResponse = await sellerProductServiceInterface
        .getSellerWiseRecomendedProductList(sellerId, offset.toString());

    if (apiResponse.response != null &&
        apiResponse.response!.statusCode == 200) {
      final newModel = ProductModel.fromJson(apiResponse.response!.data);

      if (offset == 1 || sellerWiseRecommendedProduct == null) {
        sellerWiseRecommendedProduct = newModel;
      } else {
        sellerWiseRecommendedProduct = ProductModel(
          products: [
            ...(sellerWiseRecommendedProduct!.products ?? <Product>[]),
            ...(newModel.products ?? <Product>[]),
          ],
          offset: newModel.offset,
          totalSize: newModel.totalSize,
        );
      }
    } else {
      ApiChecker.checkApi(apiResponse);
    }

    notifyListeners();
  }

  // --------------------------------------------------
  // Shop again from recent store
  // --------------------------------------------------
  List<ShopAgainFromRecentStoreModel> shopAgainFromRecentStoreList = [];

  Future<void> getShopAgainFromRecentStore() async {
    DataSyncHelper.fetchAndSyncData(
      fetchFromLocal: () => sellerProductServiceInterface
          .getShopAgainFromRecentStore(source: DataSourceEnum.local),
      fetchFromClient: () => sellerProductServiceInterface
          .getShopAgainFromRecentStore(source: DataSourceEnum.client),
      onResponse: (data, source) {
        shopAgainFromRecentStoreList =
            data.map((e) => ShopAgainFromRecentStoreModel.fromJson(e)).toList();
        notifyListeners();
      },
    );
  }

  // --------------------------------------------------
  // Utils
  // --------------------------------------------------
  void clearSellerProducts() {
    sellerProduct = null;
    sellerMoreProduct = null;
    bestSellingProduct = null;
    sellerWiseFeaturedProduct = null;
    sellerWiseRecommendedProduct = null;
    _isFilterApply = false;
    notifyListeners();
  }

  void setFilterApply(bool value, {bool isUpdate = true}) {
    _isFilterApply = value;
    if (isUpdate) notifyListeners();
  }
}
