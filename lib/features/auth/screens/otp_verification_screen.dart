import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_sixvalley_ecommerce/common/basewidget/custom_asset_image_widget.dart';
import 'package:flutter_sixvalley_ecommerce/features/auth/domain/models/signup_model.dart';
import 'package:flutter_sixvalley_ecommerce/features/auth/domain/models/user_log_data.dart';
import 'package:flutter_sixvalley_ecommerce/features/auth/enums/from_page.dart';
import 'package:flutter_sixvalley_ecommerce/features/order_details/controllers/order_details_controller.dart';
import 'package:flutter_sixvalley_ecommerce/features/splash/domain/models/config_model.dart';
import 'package:flutter_sixvalley_ecommerce/helper/color_helper.dart';
import 'package:flutter_sixvalley_ecommerce/helper/email_checker_helper.dart';
import 'package:flutter_sixvalley_ecommerce/helper/number_checker_helper.dart';
import 'package:flutter_sixvalley_ecommerce/helper/route_healper.dart';
import 'package:flutter_sixvalley_ecommerce/localization/language_constrants.dart';
import 'package:flutter_sixvalley_ecommerce/features/auth/controllers/auth_controller.dart';
import 'package:flutter_sixvalley_ecommerce/features/splash/controllers/splash_controller.dart';
import 'package:flutter_sixvalley_ecommerce/utill/custom_themes.dart';
import 'package:flutter_sixvalley_ecommerce/utill/dimensions.dart';
import 'package:flutter_sixvalley_ecommerce/utill/images.dart';
import 'package:flutter_sixvalley_ecommerce/common/basewidget/custom_app_bar_widget.dart';
import 'package:flutter_sixvalley_ecommerce/common/basewidget/custom_button_widget.dart';
import 'package:flutter_sixvalley_ecommerce/common/basewidget/show_custom_snakbar_widget.dart';
import 'package:pin_code_fields/pin_code_fields.dart';
import 'package:provider/provider.dart';

class VerificationScreen extends StatefulWidget {
  final String? userInput;
  final FromPage fromPage;
  final bool fromDigitalProduct;
  final int? orderId;
  final String? session;
  final String? toNavigateScreen;
  final VoidCallback? onLoginSuccess;

  const VerificationScreen(
      this.userInput,
      this.fromPage, {
        super.key,
        this.session,
        this.fromDigitalProduct = false,
        this.orderId,
        this.toNavigateScreen,
        this.onLoginSuccess,
      });

  @override
  State<VerificationScreen> createState() => _VerificationScreenState();
}

class _VerificationScreenState extends State<VerificationScreen> {
  Timer? _timer;
  int _seconds = 0;
  late bool isPhone;
  bool _otpSent = false;

  @override
  void initState() {
    super.initState();

    if (widget.userInput == null || widget.userInput!.isEmpty) return;

    isPhone = EmailCheckerHelper.isNotValid(widget.userInput!);

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final splash = Provider.of<SplashController>(context, listen: false);
      final auth = Provider.of<AuthController>(context, listen: false);

      final config = splash.configModel;
      if (config == null) return;

      if (!_otpSent) {
        await auth.sendVerificationCode(
          config,
          SignUpModel(
            phone: widget.userInput,
            email: widget.userInput,
          ),
          type: isPhone ? 'phone' : 'email',
          fromPage: FromPage.verification,
        );
        _otpSent = true;
      }

      _startTimer(config);
    });
  }

  void _startTimer(ConfigModel config) {
    _timer?.cancel();

    _seconds = (isPhone && config.customerVerification?.firebase == 1)
        ? 30
        : config.otpResendTime ?? 60;

    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) return;
      if (_seconds <= 0) {
        timer.cancel();
      } else {
        setState(() => _seconds--);
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.userInput == null || widget.userInput!.isEmpty) {
      return const Scaffold(
        body: Center(child: Text('Invalid verification request')),
      );
    }

    final size = MediaQuery.of(context).size;
    final config = Provider.of<SplashController>(context, listen: false).configModel;

    if (config == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final bool isFirebaseOTP =
        config.customerVerification?.status == 1 &&
            config.customerVerification?.firebase == 1;

    final minutesStr = (_seconds ~/ 60).toString().padLeft(2, '0');

    return Scaffold(
      appBar: CustomAppBar(
        title: getTranslated('otp_verification', context),
        isBackButtonExist: true,
      ),
      body: Consumer<AuthController>(
        builder: (context, authProvider, _) {
          return SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            child: Column(
              children: [
                SizedBox(height: size.height * 0.14),

                CustomAssetImageWidget(
                  isPhone ? Images.phoneOtpSvg : Images.mailOtpSvg,
                  height: 100,
                  width: 100,
                ),

                const SizedBox(height: Dimensions.paddingSizeExtraOverLarge),

                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeLarge),
                  child: Text(
                    "${getTranslated('we\'ve_sent_verification_code', context)} ${widget.userInput}",
                    textAlign: TextAlign.center,
                    style: titilliumRegular,
                  ),
                ),

                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: Dimensions.paddingSizeDefault,
                    vertical: 35,
                  ),
                  child: PinCodeTextField(
                    length: 6,
                    appContext: context,
                    keyboardType: TextInputType.number,
                    animationType: AnimationType.fade,
                    onChanged: authProvider.updateVerificationCode,
                    pinTheme: PinTheme(
                      shape: PinCodeFieldShape.box,
                      fieldHeight: 45,
                      fieldWidth: 45,
                      borderRadius: BorderRadius.circular(10),
                      activeFillColor: Theme.of(context).cardColor,
                      selectedFillColor: Colors.white,
                      inactiveFillColor: Theme.of(context).cardColor,
                      activeColor: Theme.of(context).primaryColor,
                      selectedColor: Theme.of(context).primaryColor,
                      inactiveColor: Theme.of(context).hintColor,
                    ),
                    enableActiveFill: true,
                  ),
                ),

                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeLarge),
                  child: CustomButton(
                    buttonText: getTranslated('verify', context),
                    onTap: authProvider.verificationCode.length < 6
                        ? null
                        : () async {
                      if (widget.fromPage == FromPage.login) {
                        if (isPhone && isFirebaseOTP) {
                          await authProvider.firebaseOtpLogin(
                            phoneNumber: widget.userInput!,
                            session: widget.session ?? '',
                            otp: authProvider.verificationCode,
                          );
                        }
                      }
                    },
                  ),
                ),

                const SizedBox(height: Dimensions.paddingSizeDefault),

                if (_seconds <= 0)
                  InkWell(
                    onTap: () async {
                      _startTimer(config);
                      await authProvider.sendVerificationCode(
                        config,
                        SignUpModel(
                          phone: widget.userInput,
                          email: widget.userInput,
                        ),
                        type: isPhone ? 'phone' : 'email',
                        fromPage: FromPage.verification,
                        isResend: true,
                      );
                    },
                    child: Text(
                      getTranslated('resend_code', context)!,
                      style: robotoBold.copyWith(color: Theme.of(context).primaryColor),
                    ),
                  )
                else
                  Text(
                    "${getTranslated('resend_code', context)} $minutesStr:${(_seconds % 60).toString().padLeft(2, '0')}",
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}
