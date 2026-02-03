import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_sixvalley_ecommerce/common/enums/data_source_enum.dart';
import 'package:flutter_sixvalley_ecommerce/data/model/api_response.dart';
import 'package:flutter_sixvalley_ecommerce/features/brand/domain/models/brand_model.dart';
import 'package:flutter_sixvalley_ecommerce/features/brand/domain/repositories/brand_repository.dart';
import 'package:flutter_sixvalley_ecommerce/helper/data_sync_helper.dart';


class BrandController extends ChangeNotifier {
  final BrandRepository? brandRepo;
  BrandController({required this.brandRepo});


  Brand? _brandModel;
  Brand? _sellerWiseBrandModel;
  Brand? get brandModel => _brandModel;
  Brand? get sellerWiseBrandModel => _sellerWiseBrandModel;

  List<BrandModel> _brandList = [];
  List<BrandModel> get brandList => _brandList;

  List<BrandModel>? _brandListSorted;
  List<BrandModel>? get brandListSorted => _brandListSorted;

  Future<void> getBrandList({required int offset, bool isUpdate = true}) async {

    if(offset == 1) {
      _brandModel = null;
      _brandListSorted = null;

      if(isUpdate) {
        notifyListeners();
      }
    }

    if(offset == 1) {
      await DataSyncHelper.fetchAndSyncData(
        fetchFromLocal: ()=> brandRepo!.getBrandList(offset: offset, source: DataSourceEnum.local),
        fetchFromClient: ()=> brandRepo!.getBrandList(offset: offset, source: DataSourceEnum.client),
        onResponse: (data, source) {

          if (data is List) {
            _brandModel = Brand(
              brands: data.map((e) => BrandModel.fromJson(e)).toList(),
              offset: offset,
            );

            onUpdateFiltererBrandList(isSeller: false);
            sortBrandList(0);

          } else if (data is Map<String, dynamic>) {
            _brandModel = Brand.fromJson(data);

            onUpdateFiltererBrandList(isSeller: false);
            sortBrandList(0);
          }
          else {
            // Safety: unexpected API response
            _brandModel = null;

            if (kDebugMode) {
              debugPrint('BrandController unexpected response: $data');
            }
          }

          notifyListeners();
        },


      );
    }else {

      final ApiResponseModel apiResponse = await brandRepo!.getBrandList(offset: offset, source: DataSourceEnum.client);

      if (apiResponse.response?.statusCode == 200) {
        final data = apiResponse.response?.data;

        if (data is List) {
          // Backend returned a raw list of brands
          _brandModel?.brands?.addAll(
            data.map((e) => BrandModel.fromJson(e)).toList(),
          );

          onUpdateFiltererBrandList(isSeller: false);

        } else if (data is Map<String, dynamic>) {
          // Backend returned paginated object
          final Brand parsedBrand = Brand.fromJson(data);

          _brandModel?.offset = parsedBrand.offset;
          _brandModel?.limit = parsedBrand.limit;
          _brandModel?.brands?.addAll(parsedBrand.brands ?? []);

          onUpdateFiltererBrandList(isSeller: false);

        } else {
          if (kDebugMode) {
            debugPrint('Brand pagination unexpected response: $data');
          }
        }


        notifyListeners();
      }


    }
  }

  Future<void> getSellerWiseBrandList(int sellerId) async {
    ApiResponseModel apiResponse = await brandRepo!.getSellerWiseBrandList(sellerId);

    if(apiResponse.response?.statusCode == 200) {
      final data = apiResponse.response?.data;

      if (data is List) {
        _sellerWiseBrandModel = Brand(
          brands: data.map((e) => BrandModel.fromJson(e)).toList(),
        );
      } else if (data is Map<String, dynamic>) {
        _sellerWiseBrandModel = Brand.fromJson(data);
      }

      onUpdateFiltererBrandList(isSeller: true);

    }

    notifyListeners();
  }

  final List<int> _selectedBrandIds = [];
  List<int> get selectedBrandIds => _selectedBrandIds;

  void onUpdateFiltererBrandList({required bool isSeller}) {
    _brandList.clear();
    _brandList.addAll(isSeller ? _sellerWiseBrandModel?.brands ?? [] : _brandModel?.brands ?? [] );

    _brandListSorted?.clear();
    _brandListSorted = [];
    _brandListSorted?.addAll(isSeller ? _sellerWiseBrandModel?.brands ?? [] : _brandModel?.brands ?? [] );
  }



  void checkedToggleBrand(int index){
    _brandList[index].checked = !_brandList[index].checked!;

    if(_brandList[index].checked ?? false) {
      if(!_selectedBrandIds.contains(index)) {
        _selectedBrandIds.add(index);
      }
    }else {
      _selectedBrandIds.remove(index);
    }
    notifyListeners();
  }

  bool isTopBrand = true;
  bool isAZ = false;
  bool isZA = false;


  void sortBrandList(int value) {

    final brands = brandModel?.brands;
    if (brands == null) return;

    _brandListSorted = List<BrandModel>.from(brands);

    if (value == 0) {
      _brandListSorted!.sort((a, b) =>
          (b.brandProductsCount ?? 0).compareTo(a.brandProductsCount ?? 0));
      isTopBrand = true;
      isAZ = false;
      isZA = false;
    } else if (value == 1) {
      _brandListSorted!.sort(
            (a, b) => a.name!.toLowerCase().compareTo(b.name!.toLowerCase()),
      );
      isTopBrand = false;
      isAZ = true;
      isZA = false;
    } else if (value == 2) {
      _brandListSorted!.sort(
            (a, b) => b.name!.toLowerCase().compareTo(a.name!.toLowerCase()),
      );
      isTopBrand = false;
      isAZ = false;
      isZA = true;
    }

    notifyListeners();
  }


  void uncheckSellerBrandList() {
    if(_brandList.isNotEmpty) {
      _brandList.map((brand) {brand.checked = false;}).toList();
    }
  }


}
