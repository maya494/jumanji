import 'package:flutter/material.dart';
import 'package:flutter_sixvalley_ecommerce/features/product_details/controllers/product_details_controller.dart';
import 'package:flutter_sixvalley_ecommerce/common/basewidget/custom_app_bar_widget.dart';
import 'package:photo_view/photo_view.dart';
import 'package:photo_view/photo_view_gallery.dart';
import 'package:provider/provider.dart';

class ProductImageScreen extends StatefulWidget {
  final String? title;
  final List<String> imageList; // ✅ DB filenames

  const ProductImageScreen({
    super.key,
    required this.title,
    required this.imageList,
  });

  @override
  State<ProductImageScreen> createState() => ProductImageScreenState();
}

class ProductImageScreenState extends State<ProductImageScreen> {
  late int pageIndex;
  late PageController _pageController;

  @override
  void initState() {
    super.initState();

    pageIndex =
        Provider.of<ProductDetailsController>(context, listen: false)
            .imageSliderIndex ??
            0;

    if (pageIndex < 0 || pageIndex >= widget.imageList.length) {
      pageIndex = 0;
    }

    _pageController = PageController(initialPage: pageIndex);
  }

  String _imageUrl(String fileName) {
    return 'https://jumanjipetspot.com/storage/app/public/product/$fileName';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [

          CustomAppBar(title: widget.title),

          Expanded(
            child: Stack(
              children: [

                PhotoViewGallery.builder(
                  scrollPhysics: const BouncingScrollPhysics(),
                  itemCount: widget.imageList.length,
                  pageController: _pageController,

                  builder: (BuildContext context, int index) {
                    final imageName = widget.imageList[index];

                    return PhotoViewGalleryPageOptions(
                      imageProvider: NetworkImage(_imageUrl(imageName)),
                      initialScale: PhotoViewComputedScale.contained,
                      heroAttributes:
                      PhotoViewHeroAttributes(tag: imageName),
                    );
                  },

                  backgroundDecoration: BoxDecoration(
                    color: Theme.of(context).highlightColor,
                  ),

                  loadingBuilder: (context, event) => Center(
                    child: SizedBox(
                      width: 24,
                      height: 24,
                      child: CircularProgressIndicator(
                        value: event == null
                            ? null
                            : event.cumulativeBytesLoaded /
                            (event.expectedTotalBytes ?? 1),
                        valueColor: AlwaysStoppedAnimation<Color>(
                          Theme.of(context).primaryColor,
                        ),
                      ),
                    ),
                  ),

                  onPageChanged: (int index) {
                    setState(() => pageIndex = index);
                  },
                ),

                // ◀ LEFT ARROW
                if (pageIndex > 0)
                  Positioned(
                    left: 10,
                    top: 0,
                    bottom: 0,
                    child: _navButton(
                      icon: Icons.chevron_left_outlined,
                      onTap: () {
                        _pageController.animateToPage(
                          pageIndex - 1,
                          duration: const Duration(milliseconds: 300),
                          curve: Curves.easeInOut,
                        );
                      },
                    ),
                  ),

                // ▶ RIGHT ARROW
                if (pageIndex < widget.imageList.length - 1)
                  Positioned(
                    right: 10,
                    top: 0,
                    bottom: 0,
                    child: _navButton(
                      icon: Icons.chevron_right_outlined,
                      onTap: () {
                        _pageController.animateToPage(
                          pageIndex + 1,
                          duration: const Duration(milliseconds: 300),
                          curve: Curves.easeInOut,
                        );
                      },
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _navButton({
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return Center(
      child: InkWell(
        onTap: onTap,
        child: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: Theme.of(context).primaryColor,
            shape: BoxShape.circle,
          ),
          child: Icon(
            icon,
            size: 32,
            color: Theme.of(context).cardColor,
          ),
        ),
      ),
    );
  }
}
