import 'dart:async';

import 'package:flutter/material.dart';
import 'package:tapsell_mediation_legacy/tapsell_mediation_legacy.dart';
import 'package:tapsell_mediation/tapsell.dart';

class AdBox extends StatefulWidget {
  const AdBox({super.key});

  @override
  State<AdBox> createState() => _AdBoxState();
}

class _AdBoxState extends State<AdBox> {
  static const String _zoneId = '6b32b9dec3e91a3aecf0a39e';

  // ابعاد کارت تبلیغ
  static const double _adHeight = 280;
  // static const double _imageHeight = 112;
  static const double _logoSize = 44;

  // زمان انتظار برای آماده‌شدن اطلاعات تبلیغ
  static const int _maxWaitAttempts = 40;
  static const Duration _waitInterval = Duration(milliseconds: 250);

  String? _adId;

  final NativeAdDispatch _adData = NativeAdDispatch();

  bool _isReady = false;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();

    TapsellLegacyAdapter.initialize();
    Tapsell.setUserConsent(true);

    unawaited(_loadAd());
  }

  Future<void> _loadAd() async {
    if (_isLoading || _adId != null) return;

    _isLoading = true;

    try {
      debugPrint('Tapsell: Initializing ad request...');

      // فرصت برای ثبت آداپتر Legacy
      await Future.delayed(const Duration(seconds: 1));

      if (!mounted) return;

      debugPrint('Tapsell: Requesting native ad...');

      final adId = await Tapsell.requestNativeAd(_zoneId);

      if (!mounted) {
        if (adId != null && adId.isNotEmpty) {
          await _destroyAd(adId);
        }
        return;
      }

      if (adId == null || adId.isEmpty) {
        debugPrint('Tapsell: No ad received.');
        return;
      }

      _adId = adId;

      debugPrint('Tapsell: Ad received. ID: $adId');
      debugPrint('Tapsell: Showing native ad...');

      Tapsell.showNativeAd(
        adId,
        _adData,
        onAdImpression: () {
          debugPrint('Tapsell: Ad impression.');
          _checkAdData();
        },
        onAdClicked: () {
          debugPrint('Tapsell: Ad clicked.');
        },
        onAdFailed: (String message) {
          debugPrint('Tapsell: Show failed: $message');

          if (!mounted) return;

          setState(() {
            _isReady = false;
          });
        },
      );

      // منتظر می‌مانیم تا اطلاعات NativeAdDispatch تکمیل شود.
      await _waitForAdData();
    } catch (error, stackTrace) {
      debugPrint('Tapsell: Request failed: $error');
      debugPrint('$stackTrace');
    } finally {
      _isLoading = false;
    }
  }

  Future<void> _waitForAdData() async {
    for (int i = 0; i < _maxWaitAttempts; i++) {
      if (!mounted) return;

      if (_checkAdData()) {
        return;
      }

      await Future.delayed(_waitInterval);
    }

    debugPrint('Tapsell: Ad data was not ready after waiting.');
    debugPrint('Title: ${_adData.title}');
    debugPrint('Description: ${_adData.description}');
    debugPrint('Logo: ${_adData.logo}');
    debugPrint('Image: ${_adData.bannerImageUrl}');
    debugPrint('CTA: ${_adData.callToActionText}');
  }

  bool _checkAdData() {
    if (!mounted) return false;

    final isValid = _adData.isValid();

    if (isValid && !_isReady) {
      debugPrint('Tapsell: Ad data is ready.');

      setState(() {
        _isReady = true;
      });
    }

    return isValid;
  }

  void _onAdClick() {
    final adId = _adId;

    if (adId == null || !_isReady) return;

    try {
      Tapsell.clickNativeAd(adId);
    } catch (error) {
      debugPrint('Tapsell: Click failed: $error');
    }
  }

  Future<void> _destroyAd(String adId) async {
    try {
      await Tapsell.destroyNativeAd(adId);
      debugPrint('Tapsell: Ad destroyed.');
    } catch (error) {
      debugPrint('Tapsell: Destroy failed: $error');
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_isReady) {
      return const SizedBox.shrink();
    }

    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    return GestureDetector(
      onTap: _onAdClick,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 10),
        width: double.infinity,
        height: _adHeight,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: colorScheme.outlineVariant.withValues(alpha: .6),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: .18),
              blurRadius: 18,
              offset: const Offset(0, 7),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(18),
          child: Stack(
            fit: StackFit.expand,
            children: [
              // تصویر تمام‌صفحه تبلیغ
              if (_adData.bannerImageUrl?.isNotEmpty == true)
                Positioned.fill(
                  child: Image.network(
                    _adData.bannerImageUrl!,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) {
                      return Container(
                        color: colorScheme.surfaceContainerHighest,
                      );
                    },
                  ),
                )
              else
                Positioned.fill(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          colorScheme.primary,
                          colorScheme.tertiary,
                          colorScheme.surface,
                        ],
                      ),
                    ),
                  ),
                ),

              // سایه تدریجی از بالا به پایین
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      stops: const [0, .3, .58, 1],
                      colors: [
                        Colors.black.withValues(alpha: .78),
                        Colors.black.withValues(alpha: .12),
                        Colors.black.withValues(alpha: .28),
                        Colors.black.withValues(alpha: .88),
                      ],
                    ),
                  ),
                ),
              ),

              // محتوای روی تصویر
              Padding(
                padding: const EdgeInsets.all(15),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // عنوان، لوگو و برچسب تبلیغ
                    Row(
                      children: [
                        Container(
                          width: _logoSize,
                          height: _logoSize,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: .16),
                            borderRadius: BorderRadius.circular(11),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: .25),
                            ),
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: _adData.logo?.isNotEmpty == true
                              ? Image.network(
                                  _adData.logo!,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, __, ___) {
                                    return const Icon(
                                      Icons.campaign_rounded,
                                      color: Colors.white,
                                    );
                                  },
                                )
                              : const Icon(
                                  Icons.campaign_rounded,
                                  color: Colors.white,
                                ),
                        ),

                        const SizedBox(width: 11),

                        Expanded(
                          child: Text(
                            _adData.title ?? '',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.titleMedium?.copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.w600,
                              shadows: const [
                                Shadow(color: Colors.black54, blurRadius: 8),
                              ],
                            ),
                          ),
                        ),

                        const SizedBox(width: 8),

                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: .18),
                            borderRadius: BorderRadius.circular(7),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: .3),
                            ),
                          ),
                          child: const Text(
                            'تبلیغ',
                            style: TextStyle(color: Colors.white, fontSize: 11),
                          ),
                        ),
                      ],
                    ),

                    const Spacer(),

                    // توضیحات تبلیغ
                    if (_adData.description?.isNotEmpty == true) ...[
                      Text(
                        _adData.description!,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: Colors.white.withValues(alpha: .9),
                          height: 1.5,
                          shadows: const [
                            Shadow(color: Colors.black87, blurRadius: 8),
                          ],
                        ),
                      ),
                      const SizedBox(height: 15),
                    ],

                    // دکمه‌ها
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: _onAdClick,
                            icon: const Icon(
                              Icons.open_in_new_rounded,
                              size: 18,
                            ),
                            label: Text(
                              _adData.callToActionText?.isNotEmpty == true
                                  ? _adData.callToActionText!
                                  : 'مشاهده',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: colorScheme.primary,
                              foregroundColor: colorScheme.onPrimary,
                              elevation: 0,
                              padding: const EdgeInsets.symmetric(
                                vertical: 13,
                                horizontal: 8,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                          ),
                        ),

                        const SizedBox(width: 9),

                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () {},
                            icon: const Icon(
                              Icons.hide_source_rounded,
                              size: 18,
                            ),
                            label: const Text(
                              'حذف تبلیغات',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: Colors.white,
                              backgroundColor: Colors.white.withValues(
                                alpha: .12,
                              ),
                              side: BorderSide(
                                color: Colors.white.withValues(alpha: .45),
                              ),
                              padding: const EdgeInsets.symmetric(
                                vertical: 13,
                                horizontal: 8,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    final adId = _adId;
    _adId = null;

    if (adId != null) {
      unawaited(_destroyAd(adId));
    }

    super.dispose();
  }
}
