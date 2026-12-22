import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart' hide Text;
import 'package:google_sign_in/google_sign_in.dart';

import 'core.dart';

/// Login / Sign up. Stays on screen while the user is not verified.
class AuthFlow extends StatefulWidget {
  const AuthFlow({super.key});

  @override
  State<AuthFlow> createState() => _AuthFlowState();
}

class _AuthFlowState extends State<AuthFlow> {
  bool signup = false;

  @override
  Widget build(BuildContext context) {
    return AuthScreen(
      key: ValueKey(signup),
      signup: signup,
      onSwitch: () => setState(() => signup = !signup),
    );
  }
}

class AuthScreen extends StatefulWidget {
  final bool signup;
  final VoidCallback onSwitch;

  const AuthScreen({super.key, required this.signup, required this.onSwitch});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  bool obscure = true, obscure2 = true, busy = false;
  final nameC = TextEditingController();
  final emailC = TextEditingController();
  final passC = TextEditingController();
  final pass2C = TextEditingController();

  @override
  void dispose() {
    nameC.dispose();
    emailC.dispose();
    passC.dispose();
    pass2C.dispose();
    super.dispose();
  }

  Future<void> submit() async {
    final email = emailC.text.trim();
    final pass = passC.text;
    final auth = FirebaseAuth.instance;

    if (email.isEmpty || pass.isEmpty) {
      showMsg(context, 'Please fill all fields.');
      return;
    }
    if (widget.signup) {
      if (nameC.text.trim().isEmpty) {
        showMsg(context, 'Please enter a username.');
        return;
      }
      if (pass != pass2C.text) {
        showMsg(context, 'Passwords do not match.');
        return;
      }
      if (pass.length < 8) {
        showMsg(context, 'Password must be at least 8 characters.');
        return;
      }
    }

    setState(() => busy = true);
    try {
      if (widget.signup) {
        final cred = await auth.createUserWithEmailAndPassword(
          email: email,
          password: pass,
        );
        await cred.user?.updateDisplayName(nameC.text.trim());
        await cred.user?.sendEmailVerification();
        await auth.signOut();
        if (!mounted) return;
        showMsg(context,
            'Account created. Check your email and verify it, then log in.');
        widget.onSwitch();
      } else {
        final cred = await auth.signInWithEmailAndPassword(
          email: email,
          password: pass,
        );
        if (cred.user?.emailVerified != true) {
          await cred.user?.sendEmailVerification();
          await auth.signOut();
          if (!mounted) return;
          showMsg(context,
              'Please verify your email first. We sent you a new verification link.');
        }
        // A verified user is picked up by the auth gate in main.dart.
      }
    } catch (e) {
      if (mounted) showMsg(context, authMessage(e));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> signInWithGoogle() async {
    if (busy) return;
    setState(() => busy = true);
    try {
      final google = GoogleSignIn(
        serverClientId:
            '751205429812-qd5aj4ap9pga6brp0fl1jm8gr8mm6dem.apps.googleusercontent.com',
        scopes: ['email'],
      );
      await google.signOut();
      final account = await google.signIn();
      if (account == null) return; // the user closed the account picker
      final tokens = await account.authentication;
      final credential = GoogleAuthProvider.credential(
        accessToken: tokens.accessToken,
        idToken: tokens.idToken,
      );
      await FirebaseAuth.instance.signInWithCredential(credential);
      // The auth gate in main.dart takes over once the user is signed in.
    } on FirebaseAuthException catch (e) {
      final cancelled = e.code == 'canceled' ||
          e.code == 'web-context-canceled' ||
          e.code == 'popup-closed-by-user';
      if (!cancelled && mounted) showMsg(context, authMessage(e));
    } catch (e) {
      if (mounted) showMsg(context, authMessage(e));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final sign = widget.signup;
    final width = MediaQuery.of(context).size.width;

    return Scaffold(
      backgroundColor: const Color(0xFF0A0A0A),
      body: Stack(
        children: [
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: Image.asset(
              'assets/images/login_bg.jpg',
              width: width,
              fit: BoxFit.fitWidth,
              alignment: Alignment.topCenter,
            ),
          ),
          SafeArea(
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(24, width * 0.66, 24, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    sign ? 'Create new account' : 'Welcome Back!',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 26,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    sign
                        ? 'Start your fitness journey'
                        : 'Log in to continue your fitness journey',
                    style: const TextStyle(color: Colors.white70, fontSize: 13),
                  ),
                  const SizedBox(height: 22),
                  if (sign) ...[
                    DarkField(
                      hint: 'username',
                      icon: Icons.account_circle_outlined,
                      controller: nameC,
                    ),
                    const SizedBox(height: 14),
                  ],
                  DarkField(
                    hint: 'Email',
                    icon: Icons.email_outlined,
                    controller: emailC,
                    keyboard: TextInputType.emailAddress,
                  ),
                  const SizedBox(height: 14),
                  DarkField(
                    hint: 'Password',
                    icon: obscure ? Icons.visibility_off : Icons.visibility,
                    controller: passC,
                    obscure: obscure,
                    onIconTap: () => setState(() => obscure = !obscure),
                  ),
                  if (sign) ...[
                    const SizedBox(height: 14),
                    DarkField(
                      hint: 'Confirm password',
                      icon: obscure2 ? Icons.visibility_off : Icons.visibility,
                      controller: pass2C,
                      obscure: obscure2,
                      onIconTap: () => setState(() => obscure2 = !obscure2),
                    ),
                  ],
                  if (!sign)
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute(
                              builder: (_) => const ForgotPasswordScreen()),
                        ),
                        child: const Text(
                          'Forgot password?',
                          style: TextStyle(color: gold),
                        ),
                      ),
                    )
                  else
                    const SizedBox(height: 14),
                  GoldButton(
                    label: sign ? 'Sign Up' : 'Log In',
                    onPressed: submit,
                    busy: busy,
                  ),
                  if (!sign) ...[
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: _SocialButton(
                            icon: Icons.g_mobiledata,
                            label: 'Sign in with Google',
                            onTap: signInWithGoogle,
                          ),
                        ),
                        const Padding(
                          padding: EdgeInsets.symmetric(horizontal: 10),
                          child: Text('OR',
                              style: TextStyle(color: Colors.white)),
                        ),
                        Expanded(
                          child: _SocialButton(
                            icon: Icons.apple,
                            label: 'Sign in with Apple',
                            onTap: () =>
                                showMsg(context, 'Apple sign-in coming soon.'),
                          ),
                        ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 18),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        sign
                            ? 'Already have an account?  '
                            : "Don't have an account yet?  ",
                        style: const TextStyle(color: Colors.white, fontSize: 13),
                      ),
                      GestureDetector(
                        onTap: widget.onSwitch,
                        child: Text(
                          sign ? 'Log In' : 'Create Account',
                          style: const TextStyle(
                            color: gold,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'By continuing, I have read and agree to the Terms and Privacy Policy',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.white54, fontSize: 10),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SocialButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _SocialButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 42,
      child: OutlinedButton(
        style: OutlinedButton.styleFrom(
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 6),
          side: const BorderSide(color: Colors.white38),
          shape: const StadiumBorder(),
        ),
        onPressed: onTap,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 22),
            const SizedBox(width: 4),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 11),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class DarkField extends StatelessWidget {
  final String hint;
  final IconData icon;
  final bool obscure;
  final VoidCallback? onIconTap;
  final TextEditingController? controller;
  final TextInputType? keyboard;

  const DarkField({
    super.key,
    required this.hint,
    required this.icon,
    this.obscure = false,
    this.onIconTap,
    this.controller,
    this.keyboard,
  });

  @override
  Widget build(BuildContext context) {
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: Colors.white30),
    );
    return TextField(
      controller: controller,
      keyboardType: keyboard,
      obscureText: obscure,
      autocorrect: false,
      enableSuggestions: !obscure,
      style: const TextStyle(color: Colors.white, fontSize: 16),
      cursorColor: gold,
      decoration: InputDecoration(
        hintText: tr(hint),
        hintStyle: const TextStyle(color: Colors.white60),
        filled: true,
        fillColor: const Color(0xFF111111),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
        suffixIcon: IconButton(
          onPressed: onIconTap,
          icon: Icon(icon, color: Colors.white),
        ),
        border: border,
        enabledBorder: border,
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: gold, width: 1.5),
        ),
      ),
    );
  }
}

/// Firebase sends a reset link by email (not a 4-digit code), so this screen
/// sends the link and then shows a "check your email" confirmation.
class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final emailC = TextEditingController();
  bool busy = false, sent = false;

  @override
  void dispose() {
    emailC.dispose();
    super.dispose();
  }

  Future<void> send() async {
    final email = emailC.text.trim();
    if (email.isEmpty) {
      showMsg(context, 'Please enter your email.');
      return;
    }
    setState(() => busy = true);
    try {
      await FirebaseAuth.instance.sendPasswordResetEmail(email: email);
      if (mounted) setState(() => sent = true);
    } catch (e) {
      if (mounted) showMsg(context, authMessage(e));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 36),
          child: Column(
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.arrow_back, color: Colors.white),
                ),
              ),
              SizedBox(
                height: 190,
                child: Image.asset(
                  sent
                      ? 'assets/images/auth_shield.jpg'
                      : 'assets/images/auth_mail.jpg',
                  fit: BoxFit.cover,
                  alignment: const Alignment(0, -0.82),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                sent ? 'Check your email' : 'Forgot Password',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 26,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 14),
              Text(
                sent
                    ? 'If this email is registered, we sent a link to reset your password. Open it, choose a new password, then log in.'
                    : 'Enter your email to receive a password reset link',
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white70, height: 1.4),
              ),
              const SizedBox(height: 36),
              if (!sent)
                DarkField(
                  hint: 'Email',
                  icon: Icons.email_outlined,
                  controller: emailC,
                  keyboard: TextInputType.emailAddress,
                ),
              const Spacer(),
              GoldButton(
                label: sent ? 'Back to Log In' : 'Send Link',
                busy: busy,
                onPressed: sent ? () => Navigator.of(context).pop() : send,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
