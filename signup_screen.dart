import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../shared.dart';
import 'login_screen.dart';
import 'home_screen.dart';

// SCREEN 1: Sign Up
class SignUpScreen extends StatefulWidget {
  const SignUpScreen({super.key});

  @override
  State<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends State<SignUpScreen> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _first = TextEditingController();
  final _last = TextEditingController();
  final _password = TextEditingController();

  bool _loading = false;

  @override
  void dispose() {
    _email.dispose();
    _first.dispose();
    _last.dispose();
    _password.dispose();
    super.dispose();
  }

  void _showError(String msg) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg)),
    );
  }

  Future<void> _signUp() async {
    if (!_formKey.currentState!.validate() || _loading) return;

    setState(() {
      _loading = true;
    });

    try {
      final first = _first.text.trim();
      final last = _last.text.trim();
      final email = _email.text.trim();
      final password = _password.text;

      final response = await Supabase.instance.client.auth.signUp(
        email: email,
        password: password,
        data: {
          'first_name': first,
          'last_name': last,
        },
      );

      if (!mounted) return;

      // If email confirmation is disabled, user gets a session.
      if (response.session != null) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (_) => HomeScreen(userName: first),
          ),
        );
      } else {
        // Email confirmation may be required.
        _showError(
          'Account created! Please check your email and confirm your account.',
        );

        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (_) => const LoginScreen(),
          ),
        );
      }
    } on AuthException catch (e) {
      _showError(e.message);
    } catch (e) {
      _showError('Something went wrong: $e');
    } finally {
      if (mounted) {
        setState(() {
          _loading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: GlassBackground(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(
              horizontal: 28,
              vertical: 24,
            ),
            child: GlassCard(
              padding: const EdgeInsets.fromLTRB(22, 28, 22, 24),
              radius: 28,
              child: Form(
                key: _formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.graphic_eq_rounded,
                      size: 44,
                      color: kIndigo,
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Create account',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        color: kIndigo,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Sign up to listen to text in voice',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 12,
                        color: kMuted,
                      ),
                    ),
                    const SizedBox(height: 22),
                    GlassField(
                      hint: 'Enter your email',
                      controller: _email,
                      keyboard: TextInputType.emailAddress,
                      validator: emailValidator,
                    ),
                    const SizedBox(height: 14),
                    GlassField(
                      hint: 'Your first name',
                      controller: _first,
                      validator: (v) =>
                          requiredValidator(v, 'First name is required'),
                    ),
                    const SizedBox(height: 14),
                    GlassField(
                      hint: 'Last Name',
                      controller: _last,
                      validator: (v) =>
                          requiredValidator(v, 'Last name is required'),
                    ),
                    const SizedBox(height: 14),
                    GlassField(
                      hint: 'Password',
                      controller: _password,
                      isPassword: true,
                      validator: passwordValidator,
                    ),
                    const SizedBox(height: 24),
                    _loading
                        ? const SizedBox(
                      height: 50,
                      child: Center(
                        child: CircularProgressIndicator(),
                      ),
                    )
                        : GlassButton(
                      label: 'Sign Up',
                      onPressed: _signUp,
                      filled: true,
                    ),
                    const SizedBox(height: 14),
                    Wrap(
                      alignment: WrapAlignment.center,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        const Text(
                          'Already have an account? ',
                          style: TextStyle(
                            fontSize: 12,
                            color: kMuted,
                          ),
                        ),
                        GestureDetector(
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => const LoginScreen(),
                            ),
                          ),
                          child: const Text(
                            'Login',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              color: kIndigo,
                            ),
                          ),
                        ),
                      ],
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