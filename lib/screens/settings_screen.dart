import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_foreground_task/flutter_foreground_task.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:crypto_app/trading_bot_service.dart';
import 'package:crypto_app/strategy_storage_service.dart';
import 'package:crypto_app/services/binance_futures_service.dart';
import 'package:crypto_app/services/language_service.dart';
import 'package:crypto_app/services/ad_service.dart';
import 'package:crypto_app/services/purchase_service.dart';
import 'package:crypto_app/services/auth_service.dart';
import 'package:crypto_app/screens/api_key_manager_screen.dart';
import 'package:crypto_app/active_strategies_screen.dart';
import 'package:crypto_app/screens/binance_futures_settings_screen.dart';
import 'package:crypto_app/widgets/background_status_card.dart';
import 'package:crypto_app/background_task_handler.dart';
import 'package:crypto_app/utils/responsive.dart';
import 'package:crypto_app/widgets/backtest_history_bottom_sheet.dart';
import 'package:crypto_app/services/tutorial_service.dart';
import 'package:crypto_app/services/error_log_service.dart';
import 'package:crypto_app/screens/error_logs_screen.dart';
import 'package:crypto_app/screens/strategy_guide_screen.dart';
import 'package:crypto_app/services/risk_agreement_service.dart';
import 'package:crypto_app/main.dart' as main_app;
import 'package:crypto_app/utils/permission_helper.dart';
import 'package:crypto_app/services/api_service_factory.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Settings Screen - Application Settings
///
/// Ayarlar ekranı:
/// - Gemini API Key yönetimi
/// - Backtest ayarları (sermaye, pozisyon boyutu, slippage)
/// - Binance Futures API yapılandırması
/// - Arkaplan servisi kontrolleri
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  @override
  Widget build(BuildContext context) {
    return Consumer6<
      TradingBotService,
      StrategyStorageService,
      AdService,
      PurchaseService,
      AuthService,
      ErrorLogService
    >(
      builder:
          (
            context,
            botService,
            strategyService,
            adService,
            purchaseService,
            authService,
            errorLogService,
            child,
          ) {
            // ✅ FIX: Banner height hesapla (yüklenme kontrolü ile)
            final double adHeight =
                (!adService.adsRemoved &&
                    adService.settingsBanner != null &&
                    adService.isSettingsBannerLoaded)
                ? 60.0
                : 0.0;

            return SingleChildScrollView(
              padding: EdgeInsets.only(
                left: ResponsiveSpacing.horizontalPadding(context),
                right: ResponsiveSpacing.horizontalPadding(context),
                top: ResponsiveSpacing.verticalPadding(context),
                bottom:
                    ResponsiveSpacing.verticalPadding(context) +
                    adHeight, // ✅ FIX: Banner için bottom padding
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // 0. Account Section (New)
                  _buildAccountSection(context, authService),

                  SizedBox(height: ResponsiveSpacing.sectionSpacing(context)),

                  // 1. API Key Section
                  _buildApiKeySection(context),

                  SizedBox(height: ResponsiveSpacing.sectionSpacing(context)),

                  // 2. Backtest History Section
                  _buildBacktestHistorySection(context),

                  SizedBox(height: ResponsiveSpacing.sectionSpacing(context)),

                  // 2.5. Error Logs Section
                  // _buildErrorLogsSection(context),
                  SizedBox(height: ResponsiveSpacing.sectionSpacing(context)),

                  // 2.5. Tutorial Reset Section
                  _buildTutorialResetSection(context),

                  SizedBox(height: ResponsiveSpacing.sectionSpacing(context)),

                  // 2.6. Language Settings Section
                  _buildLanguageSection(context),

                  SizedBox(height: ResponsiveSpacing.sectionSpacing(context)),

                  // 2.7. Guide Section
                  _buildGuideSection(context),

                  SizedBox(height: ResponsiveSpacing.sectionSpacing(context)),

                  // 3. Backtest Settings Section
                  _buildBacktestSettingsSection(botService),

                  SizedBox(height: ResponsiveSpacing.sectionSpacing(context)),

                  // 4. Binance Futures API Section
                  _buildBinanceApiSection(context),

                  SizedBox(height: ResponsiveSpacing.sectionSpacing(context)),

                  // 4.5. Test Mode Section
                  _buildTestModeSection(context),

                  SizedBox(height: ResponsiveSpacing.sectionSpacing(context)),

                  // 5. Background Tasks Section
                  _buildBackgroundTasksSection(
                    context,
                    botService,
                    strategyService,
                  ),

                  SizedBox(height: ResponsiveSpacing.sectionSpacing(context)),

                  // 6. Remove Ads Section
                  _buildRemoveAdsSection(context, purchaseService, adService),

                  // Banner ad at bottom (if ads not removed and loaded)
                  if (!adService.adsRemoved &&
                      adService.settingsBanner != null &&
                      adService.isSettingsBannerLoaded) ...[
                    SizedBox(height: ResponsiveSpacing.sectionSpacing(context)),
                    Container(
                      height: 60,
                      alignment: Alignment.center,
                      child: AdWidget(ad: adService.settingsBanner!),
                    ),
                  ],
                ],
              ),
            );
          },
    );
  }

  // ============================================
  // ACCOUNT SECTION
  // ============================================

  Widget _buildAccountSection(BuildContext context, AuthService authService) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            Row(
              children: [
                CircleAvatar(
                  backgroundImage: authService.user?.photoURL != null
                      ? NetworkImage(authService.user!.photoURL!)
                      : null,
                  backgroundColor: Colors.blue,
                  child: authService.user?.photoURL == null
                      ? const Icon(Icons.person, color: Colors.white)
                      : null,
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        authService.user?.displayName ?? 'Misafir Kullanıcı',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        authService.user?.email ?? 'Giriş yapılmadı',
                        style: const TextStyle(
                          fontSize: 12,
                          color: Colors.white60,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            if (authService.user == null)
              ElevatedButton.icon(
                onPressed: authService.isLoading
                    ? null
                    : () async {
                        await authService.signInWithGoogle();
                      },
                icon: authService.isLoading
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.login),
                label: const Text('Google ile Giriş Yap'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: Colors.black,
                  minimumSize: const Size.fromHeight(44),
                ),
              )
            else
              OutlinedButton.icon(
                onPressed: authService.isLoading
                    ? null
                    : () async {
                        await authService.signOut();
                      },
                icon: const Icon(Icons.logout),
                label: const Text('Çıkış Yap'),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(44),
                ),
              ),
          ],
        ),
      ),
    );
  }

  // ============================================
  // API KEY SECTION
  // ============================================

  Widget _buildApiKeySection(BuildContext context) {
    return Card(
      child: ListTile(
        leading: const Icon(Icons.vpn_key, color: Colors.orange),
        title: const Text('Gemini API Key'),
        subtitle: const Text('Manage your API key for AI features'),
        trailing: const Icon(Icons.arrow_forward_ios),
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => const ApiKeyManagerScreen(),
            ),
          );
        },
      ),
    );
  }

  // ============================================
  // BACKTEST HISTORY SECTION
  // ============================================

  Widget _buildBacktestHistorySection(BuildContext context) {
    return Card(
      child: ListTile(
        leading: const Icon(Icons.history, color: Colors.purple),
        title: const Text('Backtest Geçmişi'),
        subtitle: const Text('İşlem analizi ve performans raporları'),
        trailing: const Icon(Icons.arrow_forward_ios),
        onTap: () {
          BacktestHistoryBottomSheet.show(context);
        },
      ),
    );
  }

  // ============================================
  // ERROR LOGS SECTION
  // ============================================
  /*
  Widget _buildErrorLogsSection(BuildContext context) {
    return Consumer<ErrorLogService>(
      builder: (context, errorLogService, child) {
        final unreadCount = errorLogService.unreadCount;
        final todayErrorCount = errorLogService.todayErrorCount;

        return Card(
          child: ListTile(
            leading: Stack(
              children: [
                const Icon(Icons.bug_report, color: Colors.red),
                if (unreadCount > 0)
                  Positioned(
                    right: 0,
                    top: 0,
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: const BoxDecoration(
                        color: Colors.red,
                        shape: BoxShape.circle,
                      ),
                      constraints: const BoxConstraints(
                        minWidth: 16,
                        minHeight: 16,
                      ),
                      child: Text(
                        unreadCount > 99 ? '99+' : unreadCount.toString(),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
              ],
            ),
            title: const Text('Hata Logları'),
            subtitle: Text(
              todayErrorCount > 0
                  ? '$todayErrorCount hata bugün (${unreadCount} okunmamış)'
                  : 'Sistem logları ve hata kayıtları',
            ),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (todayErrorCount > 0)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.red.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: Colors.red.withOpacity(0.3),
                      ),
                    ),
                    child: Text(
                      '$todayErrorCount',
                      style: const TextStyle(
                        color: Colors.red,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                const SizedBox(width: 8),
                const Icon(Icons.arrow_forward_ios),
              ],
            ),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const ErrorLogsScreen(),
                ),
              ).then((_) {
                // Ekrandan döndüğünde okunmamış sayısını güncelle
                errorLogService.markAsRead();
              });
            },
          ),
        );
      },
    );
  }
*/
  // ============================================
  // TUTORIAL RESET SECTION
  // ============================================

  Widget _buildTutorialResetSection(BuildContext context) {
    return Card(
      child: ListTile(
        leading: const Icon(Icons.school, color: Colors.orange),
        title: const Text('Tutorial\'ı Tekrar Göster'),
        subtitle: const Text('Uygulama özelliklerini tekrar öğren'),
        trailing: const Icon(Icons.refresh),
        onTap: () async {
          // Onay dialogu göster
          final confirmed = await showDialog<bool>(
            context: context,
            builder: (context) => AlertDialog(
              title: const Row(
                children: [
                  Icon(Icons.info_outline, color: Colors.orange),
                  SizedBox(width: 12),
                  Expanded(child: Text('Tutorial\'ı Sıfırla')),
                ],
              ),
              content: const Text(
                'Tutorial durumu sıfırlanacak ve bir sonraki uygulama başlatışında '
                'tutorial tekrar gösterilecek.\n\n'
                'Devam etmek istiyor musunuz?',
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(false),
                  child: const Text('İptal'),
                ),
                ElevatedButton(
                  onPressed: () => Navigator.of(context).pop(true),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.orange,
                    foregroundColor: Colors.white,
                  ),
                  child: const Text('Sıfırla'),
                ),
              ],
            ),
          );

          if (confirmed == true && context.mounted) {
            await TutorialService.resetTutorial();

            if (context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text(
                    '✅ Tutorial sıfırlandı! Uygulamayı yeniden başlattığınızda tutorial gösterilecek.',
                  ),
                  duration: Duration(seconds: 3),
                  backgroundColor: Colors.green,
                ),
              );
            }
          }
        },
      ),
    );
  }

  // ============================================
  // LANGUAGE SETTINGS SECTION
  // ============================================

  Widget _buildLanguageSection(BuildContext context) {
    return Consumer<LanguageService>(
      builder: (context, languageService, child) {
        return Card(
          child: ListTile(
            leading: const Icon(Icons.language, color: Colors.blue),
            title: const Text('Dil / Language'),
            subtitle: Text(languageService.currentLanguageName),
            trailing: const Icon(Icons.arrow_forward_ios),
            onTap: () => _showLanguageDialog(context, languageService),
          ),
        );
      },
    );
  }

  Future<void> _showLanguageDialog(
    BuildContext context,
    LanguageService languageService,
  ) async {
    final selected = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.language, color: Colors.blue),
            SizedBox(width: 12),
            Expanded(child: Text('Dil Seçimi / Language Selection')),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: Radio<String>(
                value: 'tr',
                groupValue: languageService.currentLocale.languageCode,
                onChanged: (value) => Navigator.of(context).pop(value),
              ),
              title: const Text('Türkçe'),
              subtitle: const Text('Turkish'),
              onTap: () => Navigator.of(context).pop('tr'),
            ),
            ListTile(
              leading: Radio<String>(
                value: 'en',
                groupValue: languageService.currentLocale.languageCode,
                onChanged: (value) => Navigator.of(context).pop(value),
              ),
              title: const Text('English'),
              subtitle: const Text('İngilizce'),
              onTap: () => Navigator.of(context).pop('en'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('İptal / Cancel'),
          ),
        ],
      ),
    );

    if (selected != null && context.mounted) {
      await languageService.setLanguage(selected);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              selected == 'tr'
                  ? '✅ Dil Türkçe olarak ayarlandı'
                  : '✅ Language set to English',
            ),
            duration: const Duration(seconds: 2),
            backgroundColor: Colors.green,
          ),
        );
      }
    }
  }

  // ============================================
  // GUIDE SECTION
  // ============================================

  Widget _buildGuideSection(BuildContext context) {
    return Card(
      child: ListTile(
        leading: const Icon(Icons.menu_book, color: Colors.blue),
        title: const Text('📚 Uygulama Rehberi'),
        subtitle: const Text(
          'DSL stratejileri, built-in stratejiler ve kullanım kılavuzu',
        ),
        trailing: const Icon(Icons.arrow_forward_ios),
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => const StrategyGuideScreen(),
            ),
          );
        },
      ),
    );
  }

  // ============================================
  // REMOVE ADS SECTION
  // ============================================

  Widget _buildRemoveAdsSection(
    BuildContext context,
    PurchaseService purchaseService,
    AdService adService,
  ) {
    // If already purchased, show different UI
    if (purchaseService.isPurchased) {
      return Card(
        color: Colors.green.withValues(alpha: 0.2),
        child: ListTile(
          leading: const Icon(
            Icons.check_circle,
            color: Colors.green,
            size: 32,
          ),
          title: const Text(
            'Reklamlar Kaldırıldı',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          subtitle: const Text('Tüm reklamlar kalıcı olarak kaldırıldı'),
          trailing: const Icon(Icons.check, color: Colors.green),
        ),
      );
    }

    // Not purchased - show purchase option
    return Card(
      color: Colors.green.withValues(alpha: 0.1),
      child: ListTile(
        leading: const Icon(
          Icons.block_outlined,
          color: Colors.green,
          size: 32,
        ),
        title: const Text(
          'Reklamları Kaldır',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Text(
          purchaseService.removeAdsProduct != null
              ? 'Tek seferlik ödeme - ${purchaseService.removeAdsProduct!.price}'
              : 'Tüm reklamları kalıcı olarak kaldır',
        ),
        trailing: purchaseService.isLoading
            ? const SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : const Icon(Icons.arrow_forward_ios, color: Colors.green),
        onTap: purchaseService.isLoading
            ? null
            : () => _showPurchaseDialog(context, purchaseService, adService),
      ),
    );
  }

  Future<void> _showPurchaseDialog(
    BuildContext context,
    PurchaseService purchaseService,
    AdService adService,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.block_outlined, color: Colors.green),
            SizedBox(width: 12),
            Expanded(child: Text('Reklamları Kaldır')),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              purchaseService.removeAdsProduct != null
                  ? 'Fiyat: ${purchaseService.removeAdsProduct!.price}'
                  : 'Yükleniyor...',
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.green,
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Bu satın alma ile:',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            const Text('✅ Tüm banner reklamları kaldırılır'),
            const Text('✅ Tüm interstitial reklamlar kaldırılır'),
            const Text('✅ Tek seferlik ödeme, ömür boyu geçerli'),
            const Text('✅ Geliştirmeyi desteklersiniz'),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.blue.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Text(
                'Not: Satın alma işlemi Google Play Store üzerinden güvenli bir şekilde gerçekleştirilir.',
                style: TextStyle(fontSize: 12),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('İptal'),
          ),
          ElevatedButton(
            onPressed: purchaseService.removeAdsProduct == null
                ? null
                : () => Navigator.of(context).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.green,
              foregroundColor: Colors.white,
            ),
            child: const Text('Satın Al'),
          ),
        ],
      ),
    );

    if (confirmed == true && context.mounted) {
      // Start purchase
      final success = await purchaseService.purchaseRemoveAds();

      if (success && context.mounted) {
        // Wait for purchase to complete
        await Future.delayed(const Duration(seconds: 1));

        if (purchaseService.isPurchased) {
          // Remove ads
          await adService.setAdsRemoved(true);

          if (context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('✅ Reklamlar kaldırıldı! Teşekkür ederiz!'),
                backgroundColor: Colors.green,
                duration: Duration(seconds: 3),
              ),
            );
          }
        }
      }
    }
  }

  // ============================================
  // BACKTEST SETTINGS SECTION
  // ============================================

  Widget _buildBacktestSettingsSection(TradingBotService botService) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            const Row(
              children: [
                Icon(Icons.settings, color: Colors.blue),
                SizedBox(width: 8),
                Text(
                  'Backtest Ayarları',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const SizedBox(height: 8),
            const Text(
              'Bu ayarlar backtest simülasyonunu etkiler',
              style: TextStyle(fontSize: 12, color: Colors.white60),
            ),
            const Divider(height: 32),

            // Başlangıç Sermayesi Slider
            Text(
              'Başlangıç Sermayesi: \$${botService.initialCapital.toStringAsFixed(0)}',
              style: const TextStyle(fontSize: 14),
            ),
            Slider(
              value: botService.initialCapital,
              min: 1000,
              max: 100000,
              divisions: 99,
              label: '\$${botService.initialCapital.toStringAsFixed(0)}',
              onChanged: (value) {
                botService.setInitialCapital(value);
              },
            ),
            const SizedBox(height: 16),

            // Pozisyon Boyutu Slider
            Text(
              'Pozisyon Boyutu: ${botService.positionSizePercent.toStringAsFixed(0)}% Sermaye',
              style: const TextStyle(fontSize: 14),
            ),
            Slider(
              value: botService.positionSizePercent,
              min: 10,
              max: 100,
              divisions: 9,
              label: '${botService.positionSizePercent.toStringAsFixed(0)}%',
              onChanged: (value) {
                botService.setPositionSizePercent(value);
              },
            ),
            const Text(
              '100% = Tüm sermaye bir pozisyonda (kaldıraçsız)',
              style: TextStyle(fontSize: 11, color: Colors.white54),
            ),
            const SizedBox(height: 16),

            // Slippage Slider
            Text(
              'Slippage: ${botService.slippagePercent.toStringAsFixed(2)}%',
              style: const TextStyle(fontSize: 14),
            ),
            Slider(
              value: botService.slippagePercent,
              min: 0.0,
              max: 1.0,
              divisions: 20,
              label: '${botService.slippagePercent.toStringAsFixed(2)}%',
              onChanged: (value) {
                botService.setSlippagePercent(value);
              },
            ),
          ],
        ),
      ),
    );
  }

  // ============================================
  // BINANCE API SECTION
  // ============================================

  Widget _buildBinanceApiSection(BuildContext context) {
    return Consumer<BinanceFuturesService>(
      builder: (context, binanceService, child) {
        return Card(
          color: Colors.blue.withValues(alpha: 0.1),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header with status badge
                Row(
                  children: [
                    const Icon(
                      Icons.currency_bitcoin,
                      color: Colors.orange,
                      size: 32,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Binance Futures API',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(
                            binanceService.isTestnet
                                ? 'Testnet Modu'
                                : 'Mainnet Modu',
                            style: const TextStyle(
                              fontSize: 12,
                              color: Colors.white60,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: binanceService.isConfigured
                            ? Colors.green.withValues(alpha: 0.2)
                            : Colors.orange.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        binanceService.isConfigured
                            ? 'Yapılandırıldı'
                            : 'Yapılandırılmadı',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: binanceService.isConfigured
                              ? Colors.green
                              : Colors.orange,
                        ),
                      ),
                    ),
                  ],
                ),

                // Account info and Global Trading switch (if configured)
                if (binanceService.isConfigured) ...[
                  const Divider(height: 24),
                  Row(
                    children: [
                      // Account Info
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.05),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Hesap Bilgileri',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: Colors.white54,
                                ),
                              ),
                              const SizedBox(height: 4),
                              if (binanceService.accountInfo != null)
                                Text(
                                  'USDT: ${binanceService.accountInfo!['totalWalletBalance'] ?? '0'}',
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.bold,
                                  ),
                                )
                              else
                                const Text(
                                  'Yükleniyor...',
                                  style: TextStyle(
                                    fontSize: 14,
                                    color: Colors.white54,
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),

                      // Global Trading Switch
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.05),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Global Trading',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: Colors.white54,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Switch(
                                value: binanceService.isTradingEnabled,
                                onChanged: binanceService.isConfigured
                                    ? (value) async {
                                        // Açılmaya çalışıldığında risk sözleşmesi kontrolü
                                        if (value) {
                                          final hasAccepted = await main_app
                                              .riskAgreementService
                                              .hasAcceptedRisk();
                                          if (!hasAccepted) {
                                            // Risk sözleşmesi kabul edilmemiş, dialog göster
                                            final accepted =
                                                await _showRiskAgreementDialog(
                                                  context,
                                                );
                                            if (accepted != true) {
                                              // Kullanıcı kabul etmedi, toggle'ı değiştirme
                                              return;
                                            }
                                          }
                                        }

                                        // Risk kontrolü geçildiyse veya kapatılıyorsa devam et
                                        await binanceService.setTradingEnabled(
                                          value,
                                        );
                                        if (context.mounted) {
                                          ScaffoldMessenger.of(
                                            context,
                                          ).showSnackBar(
                                            SnackBar(
                                              content: Text(
                                                value
                                                    ? '✅ Global trading aktif edildi'
                                                    : '⏸️ Global trading durduruldu',
                                              ),
                                              backgroundColor: value
                                                  ? Colors.green
                                                  : Colors.orange,
                                            ),
                                          );
                                        }
                                      }
                                    : null,
                                activeTrackColor: Colors.green,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ],

                const Divider(height: 24),

                // API Settings Button
                ElevatedButton.icon(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) =>
                            const BinanceFuturesSettingsScreen(),
                      ),
                    );
                  },
                  icon: const Icon(Icons.settings),
                  label: Text(
                    binanceService.isConfigured
                        ? 'API Ayarlarını Düzenle'
                        : 'API Ayarlarını Yap',
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.blue,
                    minimumSize: const Size.fromHeight(44),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // ============================================
  // TEST MODE SECTION
  // ============================================

  Widget _buildTestModeSection(BuildContext context) {
    return FutureBuilder<bool>(
      future: ApiServiceFactory.isTestMode(),
      builder: (context, snapshot) {
        final isTestMode = snapshot.data ?? false;

        return Card(
          color: Colors.orange.withValues(alpha: 0.1),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.science, color: Colors.orange),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Text(
                        'Test Modu (Yapay API)',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    Switch(
                      value: isTestMode,
                      onChanged: (value) async {
                        await ApiServiceFactory.setTestMode(value);
                        if (context.mounted) {
                          setState(() {});
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                value
                                    ? '🧪 Test modu aktif - Yapay API kullanılıyor'
                                    : '✅ Gerçek API kullanılıyor',
                              ),
                              backgroundColor: value
                                  ? Colors.orange
                                  : Colors.green,
                              duration: const Duration(seconds: 2),
                            ),
                          );
                        }
                      },
                      activeTrackColor: Colors.orange,
                      activeColor: Colors.orangeAccent,
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.orange.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Test modu açıkken:',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        '• Yapay mum verileri üretilir',
                        style: TextStyle(color: Colors.white70, fontSize: 12),
                      ),
                      const Text(
                        '• Hızlı sinyal testi yapılabilir',
                        style: TextStyle(color: Colors.white70, fontSize: 12),
                      ),
                      const Text(
                        '• Farklı piyasa senaryoları simüle edilir',
                        style: TextStyle(color: Colors.white70, fontSize: 12),
                      ),
                      const SizedBox(height: 8),
                      if (isTestMode)
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: Colors.orange.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: const Row(
                            children: [
                              Icon(
                                Icons.warning,
                                color: Colors.orange,
                                size: 16,
                              ),
                              SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'Test modu aktif! Gerçek piyasa verileri kullanılmıyor.',
                                  style: TextStyle(
                                    color: Colors.orange,
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // ============================================
  // BACKGROUND TASKS SECTION
  // ============================================

  Widget _buildBackgroundTasksSection(
    BuildContext context,
    TradingBotService botService,
    StrategyStorageService strategyService,
  ) {
    return FutureBuilder<bool>(
      future: (Platform.isAndroid || Platform.isIOS)
          ? FlutterForegroundTask.isRunningService
          : Future.value(false),
      builder: (context, snapshot) {
        final isRunning = snapshot.data ?? false;

        return Card(
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header with status
                Row(
                  children: [
                    Icon(
                      isRunning ? Icons.check_circle : Icons.cancel,
                      color: isRunning ? Colors.green : Colors.grey,
                      size: 28,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            isRunning
                                ? 'Arkaplan Servisi Aktif'
                                : 'Arkaplan Servisi Kapalı',
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(
                            isRunning
                                ? 'Sinyaller arka planda takip ediliyor'
                                : 'Servisi başlatmak için butona basın',
                            style: const TextStyle(
                              fontSize: 12,
                              color: Colors.white60,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 16),

                // Service control button
                ElevatedButton.icon(
                  onPressed: () async {
                    if (isRunning) {
                      await _stopForegroundTask();
                    } else {
                      await _startForegroundTask();
                    }
                    setState(() {});
                  },
                  icon: Icon(isRunning ? Icons.stop : Icons.play_arrow),
                  label: Text(isRunning ? 'Servisi Durdur' : 'Servisi Başlat'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: isRunning ? Colors.red : Colors.green,
                    minimumSize: const Size(double.infinity, 48),
                  ),
                ),

                const SizedBox(height: 12),

                // Manage active strategies button
                OutlinedButton.icon(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const ActiveStrategiesScreen(),
                      ),
                    );
                  },
                  icon: const Icon(Icons.edit),
                  label: const Text('Aktif Stratejileri Yönet'),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(double.infinity, 48),
                  ),
                ),

                // Real-time status card (if running)
                if (isRunning) ...[
                  const SizedBox(height: 16),
                  const BackgroundStatusCard(),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  // ============================================
  // FOREGROUND TASK METHODS
  // ============================================

  Future<void> _startForegroundTask() async {
    // Platform kontrolü - foreground task sadece Android ve iOS'ta çalışır
    if (!Platform.isAndroid && !Platform.isIOS) {
      return;
    }

    // Check and request permissions first
    final hasPermissions = await PermissionHelper.checkAndRequestPermissions(
      context,
      showDialogs: true,
    );

    if (!hasPermissions) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('❌ İzinler verilmeden arkaplan servisi başlatılamaz'),
            backgroundColor: Colors.red,
            duration: Duration(seconds: 3),
          ),
        );
      }
      return;
    }

    // Initialize notification services with permissions
    await main_app.notificationService.init();
    await main_app.advancedNotificationService.init();

    // Start foreground service
    await FlutterForegroundTask.startService(
      notificationTitle: 'Trading Bot Aktif',
      notificationText: 'Sinyaller arka planda takip ediliyor...',
      callback: startCallback,
    );

    if (mounted) {
      setState(() {});
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('✅ Arkaplan servisi başlatıldı'),
          backgroundColor: Colors.green,
          duration: Duration(seconds: 2),
        ),
      );
    }
  }

  Future<void> _stopForegroundTask() async {
    // Platform kontrolü - foreground task sadece Android ve iOS'ta çalışır
    if (!Platform.isAndroid && !Platform.isIOS) {
      return;
    }

    await FlutterForegroundTask.stopService();
    setState(() {});
  }

  /// Risk sözleşmesi dialog'unu göster
  Future<bool?> _showRiskAgreementDialog(BuildContext context) async {
    return showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        final navigator = Navigator.of(dialogContext);
        return AlertDialog(
          title: const Row(
            children: [
              Icon(Icons.warning_amber_rounded, color: Colors.orange, size: 32),
              SizedBox(width: 12),
              Expanded(
                child: Text(
                  '⚠️ Risk Uyarısı',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Kripto Para Ticaretinde Riskler',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                const Text(
                  'Trading özelliğini aktif etmek için risk sözleşmesini kabul etmelisiniz:',
                  style: TextStyle(fontSize: 14),
                ),
                const SizedBox(height: 12),
                _buildRiskItem(
                  '💰 Finansal Risk: Tüm paranızı kaybedebilirsiniz.',
                ),
                _buildRiskItem(
                  '📉 Piyasa Volatilitesi: Fiyatlar çok hızlı değişebilir.',
                ),
                _buildRiskItem(
                  '🔐 Güvenlik Riski: API anahtarlarınızın güvenliğinden siz sorumlusunuz.',
                ),
                _buildRiskItem(
                  '⚡ Teknik Hata: Sistem hataları, bağlantı sorunları oluşabilir.',
                ),
                _buildRiskItem(
                  '📊 Leverage Riski: Kaldıraç kullanımı kayıpları artırabilir.',
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.red.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: Colors.red.withValues(alpha: 0.3),
                    ),
                  ),
                  child: const Text(
                    '⚠️ UYARI: Bu uygulamanın kullanımından doğabilecek tüm zararlardan kullanıcı sorumludur. '
                    'Uygulama geliştiricileri ve dağıtıcıları hiçbir sorumluluk kabul etmemektedir.',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: Colors.red,
                    ),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                navigator.pop(false); // Reddet
              },
              child: const Text('Reddet'),
            ),
            ElevatedButton.icon(
              onPressed: () async {
                // Kullanıcı kabul etti
                await main_app.riskAgreementService.acceptRiskAgreement();
                if (context.mounted) {
                  navigator.pop(true); // Kabul et
                }
              },
              icon: const Icon(Icons.check_circle),
              label: const Text('Kabul Ediyorum'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.green,
                foregroundColor: Colors.white,
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildRiskItem(String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.arrow_right, size: 18, color: Colors.orange),
          const SizedBox(width: 8),
          Expanded(child: Text(text, style: const TextStyle(fontSize: 13))),
        ],
      ),
    );
  }
}
