import 'package:flutter/material.dart';
import 'package:flutter_sixvalley_ecommerce/common/basewidget/custom_button_widget.dart';
import 'package:flutter_sixvalley_ecommerce/common/basewidget/custom_textfield_widget.dart';
import 'package:flutter_sixvalley_ecommerce/common/basewidget/show_custom_snakbar_widget.dart';
import 'package:flutter_sixvalley_ecommerce/features/auth/controllers/auth_controller.dart';
import 'package:flutter_sixvalley_ecommerce/features/auth/domain/models/user_log_data.dart';
import 'package:flutter_sixvalley_ecommerce/features/auth/enums/from_page.dart';
import 'package:flutter_sixvalley_ecommerce/features/splash/controllers/splash_controller.dart';
import 'package:flutter_sixvalley_ecommerce/helper/route_healper.dart';
import 'package:flutter_sixvalley_ecommerce/localization/controllers/localization_controller.dart';
import 'package:flutter_sixvalley_ecommerce/localization/language_constrants.dart';
import 'package:flutter_sixvalley_ecommerce/utill/dimensions.dart';
import 'package:flutter_sixvalley_ecommerce/utill/images.dart';
import 'package:provider/provider.dart';

class LoginScreen extends StatefulWidget {
  final bool fromLogout;
  final bool showBackButton;
  final String? fromPage;
  final VoidCallback? onLoginSuccess;

  const LoginScreen({
    super.key,
    this.fromLogout = false,
    this.fromPage,
    this.onLoginSuccess,
    this.showBackButton = true,
  });

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final FocusNode _emailFocus = FocusNode();
  final FocusNode _passwordFocus = FocusNode();

  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();

  final GlobalKey<FormState> _formKeyLogin = GlobalKey<FormState>();

  @override
  void initState() {
    super.initState();

    final authController =
    Provider.of<AuthController>(context, listen: false);

    authController.setIsLoading = false;

    // ✅ THIS LINE IS REQUIRED
    authController.clearLoginError();

    final UserLogData? userData = authController.getUserData();
    if (userData != null) {
      _emailController.text = userData.email ?? '';
      _passwordController.text = userData.password ?? '';
    }
  }


  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final splashController =
    Provider.of<SplashController>(context, listen: false);

    if (splashController.configModel == null) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    final localizationProvider =
    Provider.of<LocalizationController>(context, listen: false);

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (!didPop) {
          if (widget.fromLogout) {
            RouterHelper.getDashboardRoute(
              action: RouteAction.pushNamedAndRemoveUntil,
            );
          } else {
            Navigator.pop(context);
          }
        }
      },
      child: Scaffold(
        body: SafeArea(
          child: Center(
            child: CustomScrollView(
              slivers: [
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.all(Dimensions.paddingSizeLarge),
                    child: Consumer<AuthController>(
                      builder: (context, authProvider, _) {
                        return Form(
                          key: _formKeyLogin,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const SizedBox(height: 40),

                              Center(
                                child: Image.asset(
                                  Images.logoWithNameImage,
                                  width: 140,
                                  height: 50,
                                ),
                              ),

                              const SizedBox(height: 35),

                              /// EMAIL ONLY
                              CustomTextFieldWidget(
                                focusNode: _emailFocus,
                                nextFocus: _passwordFocus,
                                controller: _emailController,
                                labelText:
                                getTranslated('email', context) ?? 'Email',
                                required: true,
                                inputType: TextInputType.emailAddress,
                              ),

                              const SizedBox(
                                  height: Dimensions.paddingSizeLarge),

                              CustomTextFieldWidget(
                                labelText:
                                getTranslated('password', context) ??
                                    'Password',
                                isPassword: true,
                                controller: _passwordController,
                                focusNode: _passwordFocus,
                                inputAction: TextInputAction.done,
                              ),

                              const SizedBox(height: 20),

                              Row(
                                mainAxisAlignment:
                                MainAxisAlignment.spaceBetween,
                                children: [
                                  InkWell(
                                    onTap: authProvider.toggleRememberMe,
                                    child: Row(
                                      children: [
                                        Checkbox(
                                          value: authProvider
                                              .isActiveRememberMe,
                                          onChanged: (_) =>
                                              authProvider.toggleRememberMe(),
                                        ),
                                        Text(
                                          getTranslated('remember', context) ??
                                              'Remember',
                                        ),
                                      ],
                                    ),
                                  ),
                                  InkWell(
                                    onTap: () => RouterHelper
                                        .getForgetPasswordScreenRoute(),
                                    child: Text(
                                      localizationProvider.isLtr
                                          ? "${getTranslated('forget_password', context) ?? 'Forgot Password'}?"
                                          : "${getTranslated('forget_password', context) ?? 'Forgot Password'}؟",
                                    ),
                                  ),
                                ],
                              ),

                              if (authProvider.loginErrorMessage != null &&
                                  authProvider.loginErrorMessage!.isNotEmpty)
                                Padding(
                                  padding: const EdgeInsets.only(top: 8.0),
                                  child: Text(
                                    authProvider.loginErrorMessage!,
                                    style: TextStyle(
                                      color: Theme.of(context).colorScheme.error,
                                    ),
                                  ),
                                ),


                              const SizedBox(height: 20),

                              authProvider.isLoading
                                  ? const Center(
                                  child: CircularProgressIndicator())
                                  : CustomButton(
                                buttonText:
                                getTranslated('sign_in', context) ??
                                    'Sign In',
                                onTap: () async {
                                  final email =
                                  _emailController.text.trim();
                                  final password =
                                  _passwordController.text.trim();

                                  if (email.isEmpty) {
                                    showCustomSnackBarWidget(
                                      'Please enter your email',
                                      context,
                                      snackBarType:
                                      SnackBarType.warning,
                                    );
                                    return;
                                  }

                                  if (password.length < 6) {
                                    showCustomSnackBarWidget(
                                      'Password must be at least 6 characters',
                                      context,
                                      snackBarType:
                                      SnackBarType.warning,
                                    );
                                    return;
                                  }

                                  await authProvider
                                      .login(
                                    email,
                                    password,
                                    'email',
                                    FromPage.login,
                                    toNavigateScreen:
                                    widget.fromPage,
                                    onLoginSuccess:
                                    widget.onLoginSuccess,
                                  )
                                      .then((status) {
                                    if (status.isSuccess) {
                                      authProvider.navigateToHome(
                                        widget.fromPage,
                                        widget.onLoginSuccess,
                                      );
                                    }
                                  });
                                },
                              ),
                              const SizedBox(height: 24),

                              Center(
                                child: InkWell(
                                  onTap: () {
                                    RouterHelper.getAuthScreenRoute(
                                      action: RouteAction.push,
                                      fromPage: widget.fromPage,
                                      onLoginSuccess: widget.onLoginSuccess,
                                    );
                                  },
                                  child: RichText(
                                    text: TextSpan(
                                      children: [
                                        TextSpan(
                                          text: "Don’t have an account? ",
                                          style: TextStyle(
                                            color: Theme.of(context).hintColor,
                                            fontSize: Dimensions.fontSizeDefault,
                                          ),
                                        ),
                                        TextSpan(
                                          text: "Sign Up",
                                          style: TextStyle(
                                            color: Theme.of(context).primaryColor,
                                            fontSize: Dimensions.fontSizeDefault,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),

                            ],
                          ),
                        );
                      },
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
