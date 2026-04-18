// lib/screens/paywall_screen.dart
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:provider/provider.dart';

import '../config/app_config.dart';
import '../config/theme.dart';
import '../services/purchase_service.dart';

class PaywallScreen extends StatefulWidget {
  const PaywallScreen({super.key});

  @override
  State<PaywallScreen> createState() => _PaywallScreenState();
}

class _PaywallScreenState extends State<PaywallScreen> {
  String _selected = AppConfig.proYearlyId; // default to "best value"
  bool _processing = false;

  @override
  Widget build(BuildContext context) {
    final purchases = context.watch<PurchaseService>();

    return Scaffold(
      backgroundColor: AppColors.bgDark,
      body: SafeArea(
        child: Column(
          children: [
            // Top bar with close
            Padding(
              padding: const EdgeInsets.all(8),
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.close, color: Colors.white),
                    onPressed: () => Navigator.pop(context),
                  ),
                  const Spacer(),
                  TextButton(
                    onPressed: () => purchases.restore(),
                    child: const Text(
                      'Restore',
                      style: TextStyle(color: Colors.white70),
                    ),
                  ),
                ],
              ),
            ),

            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                children: [
                  const SizedBox(height: 16),
                  Container(
                    width: 64,
                    height: 64,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [AppColors.primary, Color(0xFF6D8FFF)],
                      ),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Icon(Icons.workspace_premium,
                        color: Colors.white, size: 36),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    'Upgrade to TaskMate Pro',
                    style: GoogleFonts.spaceGrotesk(
                      fontSize: 28,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                      height: 1.2,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Get unlimited everything and stop worrying about deadlines.',
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.7),
                      fontSize: 15,
                    ),
                  ),
                  const SizedBox(height: 28),

                  // Feature list
                  ..._features.map((f) => _featureRow(f.$1, f.$2, f.$3)),

                  const SizedBox(height: 28),

                  // Tier cards
                  _tierCard(
                    id: AppConfig.proMonthlyId,
                    title: 'Monthly',
                    price: _priceFor(purchases, AppConfig.proMonthlyId, '\$3.99'),
                    period: 'per month',
                  ),
                  const SizedBox(height: 12),
                  _tierCard(
                    id: AppConfig.proYearlyId,
                    title: 'Yearly',
                    price: _priceFor(purchases, AppConfig.proYearlyId, '\$24.99'),
                    period: 'per year',
                    badge: 'SAVE 48%',
                  ),
                  const SizedBox(height: 12),
                  _tierCard(
                    id: AppConfig.proLifetimeId,
                    title: 'Lifetime',
                    price:
                        _priceFor(purchases, AppConfig.proLifetimeId, '\$49.99'),
                    period: 'one-time',
                    badge: 'BEST VALUE',
                  ),

                  const SizedBox(height: 24),
                ],
              ),
            ),

            // CTA
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
              child: Column(
                children: [
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: _processing ? null : _purchase,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.accent,
                        foregroundColor: Colors.black,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: _processing
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.black,
                              ),
                            )
                          : const Text(
                              'Continue',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Cancel anytime in your store account.\nPayment will be charged to your Google Play / App Store account.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 11,
                      color: Colors.white.withOpacity(0.5),
                      height: 1.4,
                    ),
                  ),
                  if (kDebugMode) ...[
                    const SizedBox(height: 8),
                    TextButton(
                      onPressed: () async {
                        await purchases.debugSetPro(!purchases.isPro);
                        if (mounted) Navigator.pop(context);
                      },
                      child: Text(
                        '[debug] toggle pro=${purchases.isPro}',
                        style: const TextStyle(color: Colors.white38),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _featureRow(IconData icon, String title, String subtitle) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: AppColors.primary.withOpacity(0.18),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: AppColors.accent, size: 18),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.w600)),
                const SizedBox(height: 2),
                Text(subtitle,
                    style: TextStyle(
                        color: Colors.white.withOpacity(0.6),
                        fontSize: 13,
                        height: 1.4)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _tierCard({
    required String id,
    required String title,
    required String price,
    required String period,
    String? badge,
  }) {
    final selected = _selected == id;
    return GestureDetector(
      onTap: () => setState(() => _selected = id),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: selected
              ? AppColors.primary.withOpacity(0.18)
              : Colors.white.withOpacity(0.05),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? AppColors.accent : Colors.white.withOpacity(0.1),
            width: selected ? 2 : 1,
          ),
        ),
        child: Row(
          children: [
            Icon(
              selected ? Icons.radio_button_checked : Icons.radio_button_unchecked,
              color: selected ? AppColors.accent : Colors.white54,
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(title,
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.w700)),
                      if (badge != null) ...[
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: AppColors.accent,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(badge,
                              style: const TextStyle(
                                  color: Colors.black,
                                  fontSize: 9,
                                  fontWeight: FontWeight.w800)),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(period,
                      style: TextStyle(
                          color: Colors.white.withOpacity(0.6), fontSize: 12)),
                ],
              ),
            ),
            Text(price,
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w700)),
          ],
        ),
      ),
    );
  }

  String _priceFor(PurchaseService p, String id, String fallback) {
    final match = p.products.where((x) => x.id == id).toList();
    if (match.isEmpty) return fallback;
    return match.first.price;
  }

  Future<void> _purchase() async {
    final purchases = context.read<PurchaseService>();
    final product =
        purchases.products.where((p) => p.id == _selected).toList();
    if (product.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
              'Store products not available. Make sure IAP products are configured.'),
        ),
      );
      return;
    }
    setState(() => _processing = true);
    try {
      await purchases.buy(product.first);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Purchase failed: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _processing = false);
    }
  }

  static const List<(IconData, String, String)> _features = [
    (
      Icons.all_inclusive,
      'Unlimited tasks',
      'Free tier caps at ${AppConfig.freeTaskLimit}. Pro removes the limit entirely.'
    ),
    (
      Icons.auto_awesome,
      'Unlimited AI assistant',
      'Ask, draft, summarize as much as you want — no daily quota.'
    ),
    (
      Icons.email_outlined,
      'Smart email replies',
      'Generate tone-tuned drafts so you reply faster without losing your voice.'
    ),
    (
      Icons.notifications_active,
      'Multiple smart reminders',
      'Get nudged 1 day, 1 hour, and 30 minutes before — never miss a deadline again.'
    ),
    (
      Icons.cloud_sync,
      'Cloud sync (coming soon)',
      'Your tasks on every device, automatically.'
    ),
  ];
}
