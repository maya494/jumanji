import 'package:flutter/material.dart';
import 'package:flutter_sixvalley_ecommerce/common/basewidget/discount_tag_widget.dart';
import 'package:flutter_sixvalley_ecommerce/features/compare/controllers/compare_controller.dart';
import 'package:flutter_sixvalley_ecommerce/features/product_details/controllers/product_details_controller.dart';
import 'package:flutter_sixvalley_ecommerce/features/product_details/domain/models/product_details_model.dart';
import 'package:flutter_sixvalley_ecommerce/features/product_details/enums/preview_type.dart';
import 'package:flutter_sixvalley_ecommerce/features/product_details/screens/product_image_screen.dart';
import 'package:flutter_sixvalley_ecommerce/features/product_details/widgets/audio_preview.dart';
import 'package:flutter_sixvalley_ecommerce/features/product_details/widgets/download_preview_file.dart';
import 'package:flutter_sixvalley_ecommerce/features/product_details/widgets/image_preview.dart';
import 'package:flutter_sixvalley_ecommerce/features/product_details/widgets/pdf_preview_flutter.dart';
import 'package:flutter_sixvalley_ecommerce/features/product_details/widgets/video_preview.dart';
import 'package:flutter_sixvalley_ecommerce/features/splash/controllers/splash_controller.dart';
import 'package:flutter_sixvalley_ecommerce/localization/language_constrants.dart';
import 'package:flutter_sixvalley_ecommerce/features/auth/controllers/auth_controller.dart';
import 'package:flutter_sixvalley_ecommerce/localization/controllers/localization_controller.dart';
import 'package:flutter_sixvalley_ecommerce/theme/controllers/theme_controller.dart';
import 'package:flutter_sixvalley_ecommerce/utill/custom_themes.dart';
import 'package:flutter_sixvalley_ecommerce/utill/dimensions.dart';
import 'package:flutter_sixvalley_ecommerce/utill/images.dart';
import 'package:flutter_sixvalley_ecommerce/common/basewidget/custom_image_widget.dart';
import 'package:flutter_sixvalley_ecommerce/common/basewidget/not_logged_in_bottom_sheet_widget.dart';
import 'package:flutter_sixvalley_ecommerce/features/product_details/widgets/favourite_button_widget.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

class ProductImageWidget extends StatelessWidget {
  final ProductDetailsModel? productModel;
  final bool fromFlashDeals;

  ProductImageWidget({
    super.key,
    required this.productModel,
    required this.fromFlashDeals,
  });

  final PageController _controller = PageController();

  @override
  Widget build(BuildContext context) {
    final splashController = Provider.of<SplashController>(context, listen: false);
    final bool isDarkTheme = Provider.of<ThemeController>(context).darkTheme;

    final ProductDetailsModel? product = productModel;


    // If product is null -> nothing to show
    if (product == null) return const SizedBox();

    // Safe images list
    final List<String> images = product.images ?? [];
    final bool hasImages = images.isNotEmpty;

    return Consumer<ProductDetailsController>(
      builder: (context, productController, _) {
        final int sliderIndex = productController.imageSliderIndex ?? 0;
        final int safeSliderIndex =
        (sliderIndex >= 0 && sliderIndex < images.length) ? sliderIndex : 0;

        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            InkWell(
              onTap: () {
                // If no images -> do nothing
                if (!hasImages) return;

                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (BuildContext context) {
                      return ProductImageScreen(
                        title: getTranslated('product_image', context),
                        imageList: images,
                      );
                    },
                  ),
                );
              },
              child: hasImages
                  ? Padding(
                padding: const EdgeInsets.only(
                  left: Dimensions.homePagePadding,
                  top: Dimensions.homePagePadding,
                  right: Dimensions.homePagePadding,
                  bottom: Dimensions.paddingSizeEight,
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(Dimensions.paddingSizeSmall),
                  child: Container(
                    decoration: BoxDecoration(
                      color: Theme.of(context).cardColor,
                      border: Border.all(
                        color: Provider.of<ThemeController>(context, listen: false).darkTheme
                            ? Theme.of(context).hintColor.withValues(alpha: .25)
                            : Theme.of(context).primaryColor.withValues(alpha: .25),
                      ),
                      borderRadius: BorderRadius.circular(Dimensions.paddingSizeSmall),
                    ),
                    child: Stack(
                      children: [
                        SizedBox(
                          height: MediaQuery.of(context).size.width * 0.9,
                          child: PageView.builder(
                            controller: _controller,
                            itemCount: images.length,
                            itemBuilder: (context, index) {
                              final imgPath = productImageUrl(images[index]);
                              return ClipRRect(
                                borderRadius: BorderRadius.circular(Dimensions.paddingSizeSmall),
                                child: CustomImageWidget(
                                  height: 100,
                                  width: MediaQuery.of(context).size.width,
                                  image: imgPath,
                                ),
                              );
                            },
                            onPageChanged: (index) => productController.setImageSliderSelectedIndex(index),
                          ),
                        ),

                        // Indicators
                        if (images.length > 1)
                          Positioned(
                            left: 0,
                            right: 0,
                            bottom: 10,
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const SizedBox(),
                                const Spacer(),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: _indicators(context, images.length),
                                ),
                                const Spacer(),
                                Padding(
                                  padding: const EdgeInsets.only(
                                    right: Dimensions.paddingSizeDefault,
                                    bottom: Dimensions.paddingSizeDefault,
                                  ),
                                  child: Text('${safeSliderIndex + 1}/${images.length}'),
                                ),
                              ],
                            ),
                          ),

                        Positioned(
                          top: 16,
                          right: 16,
                          child: Column(
                            children: [
                              FavouriteButtonWidget(
                                backgroundColor: isDarkTheme ? Theme.of(context).cardColor : Theme.of(context).primaryColor,
                                productId: product.id,
                                fromProductDetails: true,
                              ),

                              if (splashController.configModel?.activeTheme != "default")
                                const SizedBox(height: Dimensions.paddingSizeSmall),

                              if (splashController.configModel?.activeTheme != "default")
                                InkWell(
                                  onTap: () {
                                    if (Provider.of<AuthController>(context, listen: false).isLoggedIn()) {
                                      if (product.id != null) {
                                        Provider.of<CompareController>(context, listen: false).addCompareList(product.id!);
                                      }
                                    } else {
                                      showModalBottomSheet(
                                        backgroundColor: const Color(0x00FFFFFF),
                                        context: context,
                                        builder: (_) => const NotLoggedInBottomSheetWidget(),
                                      );
                                    }
                                  },
                                  child: Consumer<CompareController>(
                                    builder: (context, compare, _) {
                                      final bool inCompare = compare.compIds.contains(product.id);
                                      return Card(
                                        elevation: 2,
                                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(50)),
                                        child: Container(
                                          width: 40,
                                          height: 40,
                                          decoration: BoxDecoration(
                                            color: inCompare ? Theme.of(context).primaryColor : Theme.of(context).cardColor,
                                            shape: BoxShape.circle,
                                          ),
                                          child: Padding(
                                            padding: const EdgeInsets.all(Dimensions.paddingSizeSmall),
                                            child: Image.asset(
                                              Images.compare,
                                              color: inCompare ? Theme.of(context).cardColor : Theme.of(context).primaryColor,
                                            ),
                                          ),
                                        ),
                                      );
                                    },
                                  ),
                                ),

                              const SizedBox(height: Dimensions.paddingSizeSmall),

                              InkWell(
                                onTap: () {
                                  final link = productController.sharableLink;
                                  if (link != null && link.trim().isNotEmpty) {
                                    SharePlus.instance.share(
                                      ShareParams(text: link),
                                    );
                                  }
                                },
                                child: Container(
                                  width: 40,
                                  height: 40,
                                  decoration: BoxDecoration(
                                    color: Theme.of(context).cardColor,
                                    shape: BoxShape.circle,
                                    boxShadow: [
                                      BoxShadow(
                                        color: Theme.of(context).textTheme.bodyLarge!.color!.withValues(alpha: 0.10),
                                        spreadRadius: 0,
                                        blurRadius: 15,
                                        offset: const Offset(0, 3),
                                      )
                                    ],
                                  ),
                                  child: Padding(
                                    padding: const EdgeInsets.all(Dimensions.paddingSizeSmall),
                                    child: Image.asset(Images.share, color: Theme.of(context).primaryColor),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),

                        // Preview for digital products (safe)
                        if (product.productType == 'digital' &&
                            (product.previewFileFullUrl?.path ?? '').trim().isNotEmpty)
                          Positioned(
                            right: 10,
                            bottom: 10,
                            child: InkWell(
                              onTap: () => _showPreview(
                                product.previewFileFullUrl?.path ?? '',
                                product.name ?? '',
                                product.previewFileFullUrl?.key ?? '',
                                context,
                              ),
                              child: Container(
                                padding: const EdgeInsets.all(Dimensions.paddingSizeExtraSmall),
                                height: 35,
                                width: 81,
                                decoration: BoxDecoration(
                                  color: Theme.of(context).cardColor,
                                  borderRadius: BorderRadius.circular(Dimensions.paddingSizeExtraSmall),
                                  boxShadow: const [
                                    BoxShadow(color: Color(0x0D1B7FED), offset: Offset(0, 6), blurRadius: 12, spreadRadius: -3),
                                    BoxShadow(color: Color(0x0D1B7FED), offset: Offset(0, -6), blurRadius: 12, spreadRadius: -3),
                                  ],
                                ),
                                child: Row(
                                  children: [
                                    Image.asset(Images.previewEyeIcon, width: 15),
                                    const SizedBox(width: Dimensions.paddingSizeExtraSmall),
                                    Text(
                                      '${getTranslated('preview', context)}',
                                      style: titilliumRegular.copyWith(fontSize: Dimensions.fontSizeDefault),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),

                        if (fromFlashDeals)
                          Positioned(
                            top: 16,
                            left: 16,
                            child: Image.asset(Images.flashDeal, scale: 2),
                          ),

                        if (((product.discount ?? 0) > 0) || (product.clearanceSale != null))
                          DiscountTagDetailsWidget(
                            productModel: product,
                            positionedTop: 0,
                            topLeftBorderRadius: Dimensions.radiusDefault,
                            bottomRightBorderRadius: Dimensions.radiusDefault,
                          ),
                      ],
                    ),
                  ),
                ),
              )
                  : const SizedBox(),
            ),

            // Thumbnails (safe)
            if (hasImages)
              Padding(
                padding: EdgeInsets.only(
                  left: Provider.of<LocalizationController>(context, listen: false).isLtr ? Dimensions.homePagePadding : 0,
                  right: Provider.of<LocalizationController>(context, listen: false).isLtr ? 0 : Dimensions.homePagePadding,
                  bottom: Dimensions.paddingSizeLarge,
                ),
                child: SizedBox(
                  height: 60,
                  child: RepaintBoundary(
                    child: ListView.builder(
                      scrollDirection: Axis.horizontal,
                      addAutomaticKeepAlives: false,
                      addRepaintBoundaries: false,
                      itemCount: images.length,
                      itemBuilder: (context, index) {
                        final imgPath = productImageUrl(images[index]);


                        return InkWell(
                          onTap: () {
                            productController.setImageSliderSelectedIndex(index);
                            _controller.animateToPage(
                              index,
                              duration: const Duration(milliseconds: 150),
                              curve: Curves.ease,
                            );
                          },
                          child: Padding(
                            padding: const EdgeInsets.only(right: Dimensions.paddingSizeSmall),
                            child: Center(
                              child: Container(
                                decoration: BoxDecoration(
                                  border: Border.all(
                                    width: index == safeSliderIndex ? 2 : 0,
                                    color: index == safeSliderIndex ? Theme.of(context).primaryColor : const Color(0x00FFFFFF),
                                  ),
                                  color: Theme.of(context).cardColor,
                                  borderRadius: BorderRadius.circular(Dimensions.paddingSizeExtraSmall),
                                ),
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(Dimensions.paddingSizeExtraSmall),
                                  child: CustomImageWidget(height: 50, width: 50, image: imgPath),
                                ),
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }

  List<Widget> _indicators(BuildContext context, int length) {
    final sliderIndex = Provider.of<ProductDetailsController>(context).imageSliderIndex ?? 0;
    final safeIndex = (sliderIndex >= 0 && sliderIndex < length) ? sliderIndex : 0;

    return List.generate(length, (index) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeExtraExtraSmall),
        child: Container(
          width: index == safeIndex ? 20 : 6,
          height: 6,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            color: index == safeIndex ? Theme.of(context).primaryColor : Theme.of(context).hintColor,
          ),
        ),
      );
    });
  }

  String productImageUrl(String? fileName) {
    if (fileName == null || fileName.isEmpty) {
      return '';
    }
    return 'https://jumanjipetspot.com/storage/app/public/product/$fileName';
  }


  void _showPreview(String url, String productName, String fileName, BuildContext context) {
    PreviewType type = Provider.of<ProductDetailsController>(context, listen: false).getFileType(url);

    showDialog(
      context: context,
      builder: (BuildContext context) {
        return Dialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Dimensions.radiusDefault)),
          insetPadding: const EdgeInsets.all(Dimensions.paddingSizeSmall),
          child: (type == PreviewType.pdf)
              ? PdfPreview(url: url, fileName: productName)
              : (type == PreviewType.image)
              ? ImagePreview(url: url, fileName: productName)
              : (type == PreviewType.video)
              ? VideoPreview(url: url, fileName: productName)
              : (type == PreviewType.audio)
              ? AudioPreview(url: url, fileName: productName)
              : (type == PreviewType.others)
              ? DownloadPreview(url: url, fileName: fileName)
              : const SizedBox(),
        );
      },
    );
  }
}
