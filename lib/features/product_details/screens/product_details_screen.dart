import 'package:flutter/material.dart';
import 'package:flutter_sixvalley_ecommerce/features/deal/controllers/flash_deal_controller.dart';
import 'package:flutter_sixvalley_ecommerce/features/product/controllers/product_controller.dart';
import 'package:flutter_sixvalley_ecommerce/features/product/controllers/seller_product_controller.dart';
import 'package:flutter_sixvalley_ecommerce/features/product_details/controllers/product_details_controller.dart';
import 'package:flutter_sixvalley_ecommerce/features/product_details/widgets/bottom_cart_widget.dart';
import 'package:flutter_sixvalley_ecommerce/features/product_details/widgets/product_image_widget.dart';
import 'package:flutter_sixvalley_ecommerce/features/product_details/widgets/product_specification_widget.dart';
import 'package:flutter_sixvalley_ecommerce/features/product_details/widgets/product_title_widget.dart';
import 'package:flutter_sixvalley_ecommerce/features/product_details/widgets/promise_widget.dart';
import 'package:flutter_sixvalley_ecommerce/features/product_details/widgets/related_product_widget.dart';
import 'package:flutter_sixvalley_ecommerce/features/product_details/widgets/review_and_specification_widget.dart';
import 'package:flutter_sixvalley_ecommerce/features/product_details/widgets/shop_info_widget.dart';
import 'package:flutter_sixvalley_ecommerce/features/product_details/widgets/youtube_video_widget.dart';
import 'package:flutter_sixvalley_ecommerce/features/review/controllers/review_controller.dart';
import 'package:flutter_sixvalley_ecommerce/common/basewidget/custom_app_bar_widget.dart';
import 'package:flutter_sixvalley_ecommerce/features/home/shimmers/product_details_shimmer.dart';
import 'package:flutter_sixvalley_ecommerce/features/review/widgets/review_section.dart';
import 'package:flutter_sixvalley_ecommerce/features/shop/controllers/shop_controller.dart';
import 'package:flutter_sixvalley_ecommerce/features/shop/widgets/shop_more_product_view_list.dart';
import 'package:flutter_sixvalley_ecommerce/features/splash/controllers/splash_controller.dart';
import 'package:flutter_sixvalley_ecommerce/helper/product_helper.dart';
import 'package:flutter_sixvalley_ecommerce/helper/route_healper.dart';
import 'package:flutter_sixvalley_ecommerce/localization/language_constrants.dart';
import 'package:flutter_sixvalley_ecommerce/utill/custom_themes.dart';
import 'package:flutter_sixvalley_ecommerce/utill/dimensions.dart';
import 'package:flutter_sixvalley_ecommerce/common/basewidget/title_row_widget.dart';
import 'package:provider/provider.dart';

class ProductDetails extends StatefulWidget {
  final int? productId;
  final String? slug;
  final bool isFromWishList;
  final bool isNotification;
  final bool fromFlashDeals;

  const ProductDetails({
    super.key,
    required this.productId,
    required this.slug,
    this.isFromWishList = false,
    this.isNotification = false,
    this.fromFlashDeals = false,
  });

  @override
  State<ProductDetails> createState() => _ProductDetailsState();
}

class _ProductDetailsState extends State<ProductDetails> {
  List<TextSpan> _publishingHouse = [];
  List<TextSpan> _authors = [];

  Future<void> _loadData(BuildContext context) async {
    final productId = widget.productId?.toString();
    final slug = widget.slug;

    if (productId == null || slug == null) return;

    final detailsCtrl =
    Provider.of<ProductDetailsController>(context, listen: false);

    await detailsCtrl.getProductDetails(context, productId, slug);

    // Clear old states first (safe)
    Provider.of<ReviewController>(context, listen: false).removePrevReview();
    detailsCtrl.removePrevLink();
    Provider.of<ProductController>(context, listen: false)
        .removePrevRelatedProduct();
    Provider.of<ShopController>(context, listen: false)
        .emptyProductDetailsSeller();

    // Fetch dependent data (safe)
    Provider.of<ReviewController>(context, listen: false)
        .getReviewList(widget.productId, widget.slug, context);
    Provider.of<ProductController>(context, listen: false)
        .initRelatedProductList(productId, context);
    detailsCtrl.getCount(productId, context);
    detailsCtrl.getSharableLink(slug, context);
    detailsCtrl.setImageSliderSelectedIndex(0, isUpdate: false);
  }

  @override
  void initState() {
    super.initState();
    Provider.of<ProductDetailsController>(context, listen: false)
        .selectReviewSection(false, isUpdate: false);

    // Important: defer context usage to next frame (avoids initState context issues)
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadData(context);
    });
  }

  @override
  Widget build(BuildContext context) {
    final scrollController = ScrollController();

    return Scaffold(
      appBar: CustomAppBar(
        title: getTranslated('product_details', context),
        onBackPressed: () => Navigator.of(context).maybePop(),
      ),
      body: RefreshIndicator(
        onRefresh: () => _loadData(context),
        child: Consumer<ProductDetailsController>(
          builder: (context, details, _) {
            final product = details.productDetailsModel;

            // Stronger guard (prevents many null-field crashes)
            if (details.isDetails || product == null || product.id == null) {
              return const ProductDetailsShimmer();
            }

            _publishingHouse = product.publishingHouse
                ?.map((e) =>
                TextSpan(text: '$e ', style: titilliumSemiBold))
                .toList() ??
                [];

            _authors = product.authors
                ?.map((e) =>
                TextSpan(text: '$e ', style: titilliumSemiBold))
                .toList() ??
                [];

            final safeAverageReviewStr =
            (product.averageReview ?? '0').toString();

            return SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              child: Column(
                children: [
                  if (widget.fromFlashDeals)
                    Consumer<FlashDealController>(
                      builder: (_, flashDeal, __) {
                        if (flashDeal.duration == null) {
                          return const SizedBox();
                        }
                        return const SizedBox(height: 8);
                      },
                    ),

                  ProductImageWidget(
                    productModel: product,
                    fromFlashDeals: widget.fromFlashDeals,
                  ),

                  // Guard: Some SixValley widgets use product.name! internally
                  if ((product.name ?? '').trim().isNotEmpty)
                    ProductTitleWidget(
                      productModel: product,
                      averageRatting: safeAverageReviewStr,
                    ),

                  ReviewAndSpecificationSectionWidget(
                    averageReview: double.tryParse(
                      details.productDetailsModel?.averageReview?.toString() ??
                          '0',
                    ),
                  ),

                  if (details.isReviewSelected)
                    ReviewSection(details: details)
                  else ...[
                    // SAFE: avoid product.details! and handle empty/whitespace
                    if (product.details != null &&
                        product.details!.trim().isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.all(
                            Dimensions.paddingSizeDefault),
                        child: ProductSpecificationWidget(
                          productSpecification: ProductHelper.removeIframe(
                            product.details ?? '',
                          ),
                        ),
                      ),

                    // SAFE: ensure non-empty url, and pass non-null string
                    if ((product.videoUrl ?? '').trim().isNotEmpty &&
                        details.isValidYouTubeUrl(product.videoUrl ?? ''))
                      YoutubeVideoWidget(url: product.videoUrl ?? ''),

                    if (product.addedBy == 'seller' && product.userId != null)
                      ShopInfoWidget(sellerId: product.userId.toString()),

                    const PromiseWidget(),
                  ],

                  _ProductDetailsProductListWidget(
                    scrollController: scrollController,
                  ),
                ],
              ),
            );
          },
        ),
      ),
      bottomNavigationBar: Consumer<ProductDetailsController>(
        builder: (context, details, child) {
          final product = details.productDetailsModel;
          if (details.isDetails || product == null || product.id == null) {
            return const SizedBox();
          }
          return BottomCartWidget(product: product);
        },
      ),
    );
  }
}

class _ProductDetailsProductListWidget extends StatelessWidget {
  final ScrollController scrollController;

  const _ProductDetailsProductListWidget({required this.scrollController});

  @override
  Widget build(BuildContext context) {
    return Consumer<ProductDetailsController>(
      builder: (_, details, __) {
        final product = details.productDetailsModel;
        if (product == null || product.id == null) return const SizedBox();

        return Column(
          children: [
            Consumer<ProductController>(
              builder: (_, pc, __) =>
              (pc.relatedProductList?.isNotEmpty ?? false)
                  ? TitleRowWidget(
                title: getTranslated('related_products', context),
              )
                  : const SizedBox(),
            ),

            const RelatedProductWidget(),

            if (product.addedBy == 'seller')
              Consumer<SellerProductController>(
                builder: (_, spc, __) =>
                (spc.sellerMoreProduct?.products?.isNotEmpty ?? false)
                    ? TitleRowWidget(
                  title:
                  getTranslated('more_from_the_shop', context),
                )
                    : const SizedBox(),
              ),

            // SAFE: guard userId and also require > 0
            if (product.addedBy == 'seller' &&
                product.userId != null &&
                product.userId! > 0)
              ShopMoreProductViewList(
                scrollController: scrollController,
                sellerId: product.userId!,
              ),
          ],
        );
      },
    );
  }
}
