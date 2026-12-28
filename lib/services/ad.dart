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
  static const double _imageHeight = 112;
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
        margin: EdgeInsets.symmetric(vertical: 10),
        width: double.infinity,
        height: _adHeight,
        child: Card(
          elevation: 0,
          color: colorScheme.surfaceContainerLow,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(color: colorScheme.outlineVariant),
          ),
          clipBehavior: Clip.antiAlias,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // عنوان و لوگوی تبلیغ
                Row(
                  children: [
                    if (_adData.logo?.isNotEmpty == true) ...[
                      ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: Image.network(
                          _adData.logo!,
                          width: _logoSize,
                          height: _logoSize,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) {
                            return SizedBox(
                              width: _logoSize,
                              height: _logoSize,
                              child: Icon(
                                Icons.campaign_outlined,
                                color: colorScheme.primary,
                              ),
                            );
                          },
                        ),
                      ),
                      const SizedBox(width: 10),
                    ],
                    Expanded(
                      child: Text(
                        _adData.title ?? '',
                        style: theme.textTheme.titleMedium,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: colorScheme.surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text('تبلیغ', style: theme.textTheme.labelSmall),
                    ),
                  ],
                ),
      
                // توضیحات
                if (_adData.description?.isNotEmpty == true) ...[
                  const SizedBox(height: 8),
                  Text(
                    _adData.description!,
                    style: theme.textTheme.bodyMedium,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
      
                // تصویر تبلیغ
                if (_adData.bannerImageUrl?.isNotEmpty == true) ...[
                  const SizedBox(height: 10),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Image.network(
                      _adData.bannerImageUrl!,
                      width: double.infinity,
                      height: _imageHeight,
                      fit: BoxFit.cover,
                      loadingBuilder: (context, child, progress) {
                        if (progress == null) return child;
      
                        return SizedBox(
                          width: double.infinity,
                          height: _imageHeight,
                          child: Center(
                            child: CircularProgressIndicator(
                              value: progress.expectedTotalBytes != null
                                  ? progress.cumulativeBytesLoaded /
                                        progress.expectedTotalBytes!
                                  : null,
                            ),
                          ),
                        );
                      },
                      errorBuilder: (_, __, ___) {
                        return const SizedBox(height: _imageHeight);
                      },
                    ),
                  ),
                ],
      
                const Spacer(),
      
                // دکمه اقدام
                Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: TextButton(
                    onPressed: _onAdClick,
                    child: Text(
                      _adData.callToActionText?.isNotEmpty == true
                          ? _adData.callToActionText!
                          : 'مشاهده',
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
