import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/app_error.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/common.dart';
import '../data/auth_repository.dart';

class AuthView extends StatefulWidget {
  const AuthView({super.key});
  @override
  State<AuthView> createState() => _AuthViewState();
}

class _AuthViewState extends State<AuthView> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _welcome = true, _signup = false, _busy = false, _hide = true;
  String? _error, _message;

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy || !_form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _error = null;
      _message = null;
    });
    try {
      final auth = Get.find<AuthRepository>();
      if (_signup) {
        final signedIn = await auth.signup(
          email: _email.text,
          password: _password.text,
          name: _name.text,
          phone: _phone.text,
        );
        if (!signedIn && mounted) {
          setState(() {
            _signup = false;
            _password.clear();
            _message =
                'Check your email, confirm your account, then return here and sign in.';
          });
        }
      } else {
        await auth.login(_email.text, _password.text);
      }
    } catch (e) {
      if (mounted) setState(() => _error = errorMessage(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_welcome) {
      return WelcomeView(
        onLogin: () => setState(() {
          _welcome = false;
          _signup = false;
        }),
        onRegister: () => setState(() {
          _welcome = false;
          _signup = true;
        }),
      );
    }
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          onPressed: _busy
              ? null
              : () => setState(() {
                  _welcome = true;
                  _error = null;
                  _message = null;
                  _password.clear();
                }),
          icon: const Icon(Icons.arrow_back_rounded),
        ),
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            child: PageWidth(
              maxWidth: 510,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 26),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(child: const BrandMark()),
                    const SizedBox(height: 30),
                    Center(
                      child: Text(
                        _signup ? 'Create your account' : 'Shop Owner Login',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 25,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    const SizedBox(height: 7),
                    Center(
                      child: Text(
                        _signup
                            ? 'Register your shop account on Vegham'
                            : 'Access your Vegham shop portal',
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: AppColors.muted),
                      ),
                    ),
                    const SizedBox(height: 21),
                    Form(
                      key: _form,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (_signup) ...[
                            TextFormField(
                              controller: _name,
                              enabled: !_busy,
                              validator: Validators.requiredText,
                              textCapitalization: TextCapitalization.words,
                              decoration: const InputDecoration(
                                labelText: 'Owner name',
                                prefixIcon: Icon(Icons.person_outline),
                              ),
                            ),
                            const SizedBox(height: 12),
                            TextFormField(
                              controller: _phone,
                              enabled: !_busy,
                              validator: Validators.mobile,
                              keyboardType: TextInputType.phone,
                              inputFormatters: [
                                FilteringTextInputFormatter.digitsOnly,
                                LengthLimitingTextInputFormatter(10),
                              ],
                              decoration: const InputDecoration(
                                labelText: 'Mobile number',
                                prefixIcon: Icon(Icons.phone_outlined),
                              ),
                            ),
                            const SizedBox(height: 12),
                          ],
                          TextFormField(
                            controller: _email,
                            enabled: !_busy,
                            validator: Validators.email,
                            keyboardType: TextInputType.emailAddress,
                            autofillHints: const [AutofillHints.email],
                            inputFormatters: [
                              FilteringTextInputFormatter.deny(RegExp(r'\s')),
                            ],
                            decoration: const InputDecoration(
                              labelText: 'Email address',
                              prefixIcon: Icon(Icons.mail_outline),
                            ),
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: _password,
                            enabled: !_busy,
                            validator: _signup
                                ? Validators.password
                                : Validators.requiredText,
                            obscureText: _hide,
                            autofillHints: [
                              _signup
                                  ? AutofillHints.newPassword
                                  : AutofillHints.password,
                            ],
                            decoration: InputDecoration(
                              labelText: 'Password',
                              prefixIcon: const Icon(Icons.lock_outline),
                              suffixIcon: IconButton(
                                tooltip: _hide
                                    ? 'Show password'
                                    : 'Hide password',
                                onPressed: () => setState(() => _hide = !_hide),
                                icon: Icon(
                                  _hide
                                      ? Icons.visibility_outlined
                                      : Icons.visibility_off_outlined,
                                ),
                              ),
                            ),
                            onFieldSubmitted: (_) => _submit(),
                          ),
                          if (_error != null) ...[
                            const SizedBox(height: 16),
                            Notice(_error!),
                          ],
                          if (_message != null) ...[
                            const SizedBox(height: 16),
                            Notice(_message!, error: false),
                          ],
                          const SizedBox(height: 20),
                          BusyButton(
                            label: _signup ? 'Create account' : 'Login',
                            busy: _busy,
                            onPressed: _submit,
                            icon: Icons.arrow_forward_rounded,
                          ),
                          const SizedBox(height: 10),
                          TextButton(
                            onPressed: _busy
                                ? null
                                : () => setState(() {
                                    _signup = !_signup;
                                    _error = null;
                                    _message = null;
                                    _form.currentState?.reset();
                                  }),
                            child: Text(
                              _signup
                                  ? 'Already registered? Sign in'
                                  : 'New to Vegham? Create an account',
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class WelcomeView extends StatelessWidget {
  const WelcomeView({
    super.key,
    required this.onLogin,
    required this.onRegister,
  });
  final VoidCallback onLogin, onRegister;

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: Colors.white,
    body: SafeArea(
      child: LayoutBuilder(
        builder: (context, constraints) => SingleChildScrollView(
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ClipPath(
                  clipper: _WelcomeWave(),
                  child: Container(
                    height: 218,
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        colors: [AppColors.dark, Color(0xFF08772B)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                    ),
                    child: const Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.delivery_dining_rounded,
                          size: 69,
                          color: Colors.white,
                        ),
                        Text(
                          'Vegham',
                          style: TextStyle(
                            fontSize: 39,
                            fontWeight: FontWeight.w900,
                            color: Colors.white,
                            letterSpacing: -1.4,
                          ),
                        ),
                        Text(
                          'Delivery',
                          style: TextStyle(
                            fontSize: 21,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                        SizedBox(height: 22),
                      ],
                    ),
                  ),
                ),
                PageWidth(
                  maxWidth: 500,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const SizedBox(height: 22),
                      const SizedBox(height: 190, child: _StoreIllustration()),
                      const SizedBox(height: 12),
                      const Text(
                        'Join Vegham Delivery',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -.5,
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Register your shop, list products and reach more customers in your area.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 15,
                          color: AppColors.muted,
                          height: 1.5,
                        ),
                      ),
                      const SizedBox(height: 24),
                      BusyButton(
                        label: 'Shop Owner Login',
                        onPressed: onLogin,
                        icon: Icons.login,
                      ),
                      const SizedBox(height: 10),
                      FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.pale,
                          foregroundColor: AppColors.dark,
                        ),
                        onPressed: onRegister,
                        icon: const Icon(Icons.storefront_outlined),
                        label: const Text('Register Your Shop'),
                      ),
                      const SizedBox(height: 26),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

class _WelcomeWave extends CustomClipper<Path> {
  @override
  Path getClip(Size size) => Path()
    ..lineTo(size.width, 0)
    ..lineTo(size.width, size.height - 26)
    ..cubicTo(
      size.width * .57,
      size.height + 37,
      size.width * .27,
      size.height - 60,
      0,
      size.height - 12,
    )
    ..close();
  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}

class _StoreIllustration extends StatelessWidget {
  const _StoreIllustration();
  @override
  Widget build(BuildContext context) => Center(
    child: SizedBox(
      width: 290,
      height: 185,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Positioned(
            left: 22,
            bottom: 23,
            child: Container(
              width: 160,
              height: 111,
              decoration: BoxDecoration(
                color: AppColors.pale,
                borderRadius: BorderRadius.circular(80),
              ),
            ),
          ),
          Positioned(
            right: 14,
            top: 5,
            child: Icon(
              Icons.location_on_rounded,
              color: AppColors.accent.withValues(alpha: .9),
              size: 58,
            ),
          ),
          Positioned(
            left: 51,
            bottom: 29,
            child: Container(
              width: 156,
              height: 120,
              decoration: BoxDecoration(
                color: const Color(0xFFECF7F0),
                border: Border.all(color: AppColors.dark, width: 3),
                borderRadius: BorderRadius.circular(9),
              ),
              child: Align(
                alignment: Alignment.bottomCenter,
                child: Padding(
                  padding: const EdgeInsets.all(13),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Container(
                        width: 68,
                        height: 52,
                        decoration: BoxDecoration(
                          color: const Color(0xFF59BDD0),
                          border: Border.all(color: Colors.white, width: 4),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Container(
                          height: 76,
                          color: const Color(0xFF31889B),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            left: 43,
            top: 24,
            child: Container(
              width: 171,
              height: 37,
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(borderRadius: BorderRadius.circular(8)),
              child: Row(
                children: List.generate(
                  7,
                  (i) => Expanded(
                    child: Container(
                      color: i.isEven
                          ? AppColors.primary
                          : const Color(0xFFDDF3AD),
                    ),
                  ),
                ),
              ),
            ),
          ),
          const Positioned(
            left: 26,
            bottom: 11,
            child: Icon(
              Icons.inventory_2_rounded,
              color: Color(0xFFBD8344),
              size: 53,
            ),
          ),
          const Positioned(
            right: 5,
            bottom: 7,
            child: Icon(
              Icons.delivery_dining_rounded,
              color: AppColors.dark,
              size: 94,
            ),
          ),
        ],
      ),
    ),
  );
}
