import 'package:flutter/material.dart';
import 'package:flutter_sixvalley_ecommerce/features/address/controllers/address_controller.dart';
import 'package:flutter_sixvalley_ecommerce/features/address/widgets/address_shimmer.dart';
import 'package:flutter_sixvalley_ecommerce/features/checkout/controllers/checkout_controller.dart';
import 'package:flutter_sixvalley_ecommerce/helper/route_healper.dart';
import 'package:flutter_sixvalley_ecommerce/localization/language_constrants.dart';
import 'package:flutter_sixvalley_ecommerce/utill/dimensions.dart';
import 'package:flutter_sixvalley_ecommerce/utill/images.dart';
import 'package:flutter_sixvalley_ecommerce/common/basewidget/custom_app_bar_widget.dart';
import 'package:flutter_sixvalley_ecommerce/common/basewidget/no_internet_screen_widget.dart';
import 'package:flutter_sixvalley_ecommerce/features/address/widgets/address_type_widget.dart';
import 'package:provider/provider.dart';

import 'package:flutter_sixvalley_ecommerce/features/shipping/controllers/shipping_controller.dart';


class SavedShippingAddressListScreen extends StatefulWidget {
  final bool fromGuest;
  const SavedShippingAddressListScreen({super.key, this.fromGuest = false});

  @override
  State<SavedShippingAddressListScreen> createState() =>
      _SavedShippingAddressListScreenState();
}

class _SavedShippingAddressListScreenState
    extends State<SavedShippingAddressListScreen> {

  @override
  void initState() {
    super.initState();
    Provider.of<AddressController>(context, listen: false).getAddressList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      floatingActionButton: FloatingActionButton(
        onPressed: () =>
            RouterHelper.getAddNewAddressRoute(isBilling: false),
        backgroundColor: Theme.of(context).textTheme.bodyMedium?.color,
        child: Icon(Icons.add, color: Theme.of(context).highlightColor),
      ),

      appBar: CustomAppBar(
        title: getTranslated('SHIPPING_ADDRESS_LIST', context),
      ),

      body: SafeArea(
        child: Consumer<AddressController>(
          builder: (context, addressController, child) {

            if (addressController.addressList == null) {
              return const AddressShimmerWidget();
            }

            // ✅ FILTER SHIPPING ADDRESSES ONLY
            final addressList = addressController.addressList!;

            if (addressList.isEmpty) {
              return Center(
                child: Container(
                  margin: const EdgeInsets.only(
                      bottom: Dimensions.paddingSizeLarge),
                  child: const NoInternetOrDataScreenWidget(
                    isNoInternet: false,
                    message: 'no_address_found',
                    icon: Images.noAddress,
                  ),
                ),
              );
            }

            return ListView.builder(
              padding: const EdgeInsets.symmetric(
                horizontal: Dimensions.paddingSizeDefault,
                vertical: Dimensions.paddingSizeSmall,
              ),
              itemCount: addressList.length,
              itemBuilder: (context, index) {

                final checkoutController =
                Provider.of<CheckoutController>(context);

                final isSelected =
                    checkoutController.shippingAddressId == addressList[index].id;

                return InkWell(
                  onTap: () async {
                    final checkoutController =
                    Provider.of<CheckoutController>(context, listen: false);
                    final shippingController =
                    Provider.of<ShippingController>(context, listen: false);

                    // ✅ set SHIPPING address (by ID, not index)
                    checkoutController.setShippingAddressById(
                      addressList[index].id!,
                    );

                    // ✅ FORCE shipping method selection
                    await shippingController.getChosenShippingMethod(context);
                    if (!shippingController.hasAnyChosenShippingMethod) {
                      await shippingController.autoSelectShippingMethods(context);
                    }

                    Navigator.pop(context);
                  },

                  child: Container(
                    margin:
                    const EdgeInsets.only(top: Dimensions.paddingSizeSmall),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(10),
                      color: Theme.of(context).cardColor,
                      border: isSelected
                          ? Border.all(
                        width: 2,
                        color: Theme.of(context).primaryColor,
                      )
                          : null,
                    ),
                    child: AddressTypeWidget(
                      address: addressList[index],
                    ),
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}

