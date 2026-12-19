import 'dart:async';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'auth_screen.dart';

class WelcomeFlow extends StatefulWidget {
  const WelcomeFlow({super.key});

  @override
  State<WelcomeFlow> createState() => _WelcomeFlowState();
}

class _WelcomeFlowState extends State<WelcomeFlow> {
  final _pages = PageController();
  int _page = -1;
  bool? _onboardingDone;

  @override
  void initState() {
    super.initState();
    _loadPreference();
    Timer(const Duration(milliseconds: 1100), () {
      if (mounted && _page == -1) setState(() => _page = 0);
    });
  }

  Future<void> _loadPreference() async {
    final preferences = await SharedPreferences.getInstance();
    if (mounted) {
      setState(() => _onboardingDone =
          preferences.getBool('onboarding_complete') ?? false);
    }
  }

  Future<void> _finish() async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setBool('onboarding_complete', true);
    if (mounted) setState(() => _onboardingDone = true);
  }

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_onboardingDone == null) {
      return const Scaffold(
        backgroundColor: Color(0xFF0B1D4A),
        body: Center(child: CircularProgressIndicator(color: Colors.white)),
      );
    }
    if (_onboardingDone! && _page >= 0) return const AuthScreen();
    if (_page == -1) return const _SplashScreen();
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Column(
              children: [
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: _finish,
                    child: const Text('Skip'),
                  ),
                ),
                Expanded(
                  child: PageView(
                    controller: _pages,
                    onPageChanged: (page) => setState(() => _page = page),
                    children: const [
                      _OnboardingPage(
                        number: '1 / 3',
                        icon: Icons.groups_2_outlined,
                        title: 'Your Career Our Priority',
                        description:
                            'Discover jobs, internships and opportunities.',
                      ),
                      _OnboardingPage(
                        number: '2 / 3',
                        icon: Icons.laptop_mac_outlined,
                        title: 'Build Your CV',
                        description: 'Create a professional CV in minutes.',
                      ),
                      _OnboardingPage(
                        number: '3 / 3',
                        icon: Icons.emoji_events_outlined,
                        title: 'Grow Your Future',
                        description:
                            'Get opportunities and achieve your goals.',
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 8, 24, 28),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: List.generate(
                          3,
                          (index) => AnimatedContainer(
                            duration: const Duration(milliseconds: 180),
                            margin: const EdgeInsets.symmetric(horizontal: 4),
                            height: 7,
                            width: _page == index ? 24 : 7,
                            decoration: BoxDecoration(
                              color: _page == index
                                  ? const Color(0xFF2563EB)
                                  : const Color(0xFFE2E8F0),
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 18),
                      SizedBox(
                        width: double.infinity,
                        height: 52,
                        child: FilledButton(
                          onPressed: () {
                            if (_page >= 2) {
                              _finish();
                            } else {
                              _pages.nextPage(
                                duration: const Duration(milliseconds: 260),
                                curve: Curves.easeOut,
                              );
                            }
                          },
                          child: Text(_page == 2 ? 'Get Started' : 'Next'),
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
    );
  }
}

class _SplashScreen extends StatelessWidget {
  const _SplashScreen();

  @override
  Widget build(BuildContext context) => Scaffold(
        body: Container(
          width: double.infinity,
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF0B1D4A), Color(0xFF1D4ED8)],
            ),
          ),
          child: Stack(
            children: [
              const Positioned(
                left: -40,
                right: -40,
                bottom: -8,
                child: Icon(Icons.location_city,
                    size: 210, color: Color(0x332563EB)),
              ),
              Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      height: 88,
                      width: 88,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: .12),
                        borderRadius: BorderRadius.circular(26),
                        border: Border.all(
                            color: Colors.white.withValues(alpha: .28)),
                      ),
                      child: const Icon(Icons.work_outline,
                          size: 48, color: Colors.white),
                    ),
                    const SizedBox(height: 20),
                    const Text(
                      'OpportunityHub',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 31,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -.6,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text('Find • Apply • Grow',
                        style: TextStyle(color: Colors.white, fontSize: 16)),
                    const SizedBox(height: 8),
                    Text(
                      'Youth Career & Employment Platform',
                      style: TextStyle(
                          color: Colors.white.withValues(alpha: .76),
                          fontSize: 13),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
}

class _OnboardingPage extends StatelessWidget {
  const _OnboardingPage({
    required this.number,
    required this.icon,
    required this.title,
    required this.description,
  });

  final String number;
  final IconData icon;
  final String title;
  final String description;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 28),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(number,
                style: const TextStyle(
                    color: Color(0xFF2563EB), fontWeight: FontWeight.w700)),
            const SizedBox(height: 24),
            Container(
              height: 220,
              width: 260,
              decoration: BoxDecoration(
                color: const Color(0xFFF5F7FB),
                borderRadius: BorderRadius.circular(34),
              ),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  const Positioned(
                    bottom: 20,
                    child: Icon(Icons.auto_awesome,
                        size: 150, color: Color(0x332563EB)),
                  ),
                  Icon(icon, size: 96, color: const Color(0xFF2563EB)),
                ],
              ),
            ),
            const SizedBox(height: 28),
            Text(title,
                textAlign: TextAlign.center,
                style: const TextStyle(
                    color: Color(0xFF0F172A),
                    fontSize: 25,
                    fontWeight: FontWeight.w800)),
            const SizedBox(height: 10),
            Text(description,
                textAlign: TextAlign.center,
                style: const TextStyle(
                    color: Color(0xFF64748B), fontSize: 15, height: 1.5)),
          ],
        ),
      );
}
