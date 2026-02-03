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

/// 🔹 Address selection mode
enum AddressUsage { shipping, billing }

class SavedAddressListScreen extends StatefulWidget {
  final bool fromGuest;
  final AddressUsage usage;

  const SavedAddressListScreen({
    super.key,
    required this.usage,
    this.fromGuest = false,
  });

  @override
  State<SavedAddressListScreen> createState() =>
      _SavedAddressListScreenState();
}

class _SavedAddressListScreenState extends State<SavedAddressListScreen> {

  @override
  void initState() {
    super.initState();
    Provider.of<AddressController>(context, listen: false).getAddressList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // ➕ Add address (same list for both)
      floatingActionButton: FloatingActionButton(
        onPressed: () => RouterHelper.getAddNewAddressRoute(
          isBilling: widget.usage == AddressUsage.billing,
        ),
        backgroundColor: Theme.of(context).textTheme.bodyMedium?.color,
        child: Icon(Icons.add, color: Theme.of(context).highlightColor),
      ),

      appBar: CustomAppBar(
        title: widget.fromGuest
            ? getTranslated('ADDRESS_LIST', context)
            : widget.usage == AddressUsage.shipping
            ? getTranslated('SHIPPING_ADDRESS_LIST', context)
            : getTranslated('BILLING_ADDRESS_LIST', context),
      ),

      body: SafeArea(
        child: Consumer<AddressController>(
          builder: (context, locationProvider, _) {

            // 🔹 Loading
            if (locationProvider.addressList == null) {
              return const AddressShimmerWidget();
            }

            // 🔹 Empty
            if (locationProvider.addressList!.isEmpty) {
              return const NoInternetOrDataScreenWidget(
                isNoInternet: false,
                message: 'no_address_found',
                icon: Images.noAddress,
              );
            }

            final checkout =
            Provider.of<CheckoutController>(context);

            return ListView.builder(
              padding: const EdgeInsets.symmetric(
                horizontal: Dimensions.paddingSizeDefault,
                vertical: Dimensions.paddingSizeSmall,
              ),
              itemCount: locationProvider.addressList!.length,
              itemBuilder: (context, index) {

                /// ✅ Selected state (index-based, controller-compatible)
                final bool isSelected =
                widget.usage == AddressUsage.shipping
                    ? checkout.addressIndex == index
                    : checkout.billingAddressIndex == index;

                return InkWell(
                  onTap: () {
                    final checkoutController =
                    Provider.of<CheckoutController>(
                      context,
                      listen: false,
                    );

                    // ✅ Use EXISTING controller methods
                    if (widget.usage == AddressUsage.shipping) {
                      checkoutController.setAddressIndex(index);
                    } else {
                      checkoutController.setBillingAddressIndex(index);
                    }

                    Navigator.pop(context);
                  },

                  child: Container(
                    margin: const EdgeInsets.only(
                      top: Dimensions.paddingSizeSmall,
                    ),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(10),
                      color: Theme.of(context).highlightColor,
                      border: isSelected
                          ? Border.all(
                        width: 2,
                        color: Theme.of(context).primaryColor,
                      )
                          : null,
                    ),
                    child: AddressTypeWidget(
                      address: locationProvider.addressList![index],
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
