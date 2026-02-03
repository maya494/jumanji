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




class SavedBillingAddressListScreen extends StatefulWidget {
  final bool fromGuest;
  const SavedBillingAddressListScreen({super.key, this.fromGuest = false});
  @override
  State<SavedBillingAddressListScreen> createState() => _SavedBillingAddressListScreenState();
}

class _SavedBillingAddressListScreenState extends State<SavedBillingAddressListScreen> {
  @override
  void initState() {
    Provider.of<AddressController>(context, listen: false).getAddressList();
    super.initState();
  }
  @override
  Widget build(BuildContext context) {

    return Scaffold(
      floatingActionButton: FloatingActionButton(
        onPressed: () => RouterHelper.getAddNewAddressRoute(isBilling: true),
        backgroundColor: Theme.of(context).textTheme.bodyMedium?.color,
        child: Icon(Icons.add, color: Theme.of(context).highlightColor)),

      appBar: CustomAppBar(title: getTranslated('BILLING_ADDRESS_LIST', context),),

      body: SafeArea(
        child: Consumer<AddressController>(
          builder: (context, locationProvider, child) {

            // 🔹 LOADING
            if (locationProvider.addressList == null) {
              return const AddressShimmerWidget();
            }

            // 🔹 EMPTY
            if (locationProvider.addressList!.isEmpty) {
              return Center(
                child: Container(
                  margin: const EdgeInsets.only(bottom: Dimensions.paddingSizeLarge),
                  child: const NoInternetOrDataScreenWidget(
                    isNoInternet: false,
                    message: 'no_address_found',
                    icon: Images.noAddress,
                  ),
                ),
              );
            }

            // 🔹 LIST
            return ListView.builder(
              padding: const EdgeInsets.symmetric(
                horizontal: Dimensions.paddingSizeDefault,
                vertical: Dimensions.paddingSizeSmall,
              ),
              itemCount: locationProvider.addressList!.length,
              itemBuilder: (context, index) {
                final isSelected =
                    Provider.of<CheckoutController>(context).billingAddressIndex == index;

                return InkWell(
                  onTap: () {
                    Provider.of<CheckoutController>(context, listen: false)
                        .setBillingAddressIndex(index);
                    Navigator.pop(context);
                  },
                  child: Container(
                    margin: const EdgeInsets.only(top: Dimensions.paddingSizeSmall),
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
