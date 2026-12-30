import '../core/store.dart';
import 'ads_config.dart';

/// Decides when an ad is allowed. It knows nothing about Google's library, so it can be tested.
class AdPolicy {
  AdPolicy(this._store, {DateTime Function()? now}) : now = now ?? DateTime.now {
    final m = _store.section('ads');
    _last = DateTime.tryParse('${m['last']}');
    _freeUntil = DateTime.tryParse('${m['freeUntil']}');
    _store.register('ads', () => {'last': _last?.toIso8601String(), 'freeUntil': _freeUntil?.toIso8601String()});
  }

  final Store _store;
  final DateTime Function() now;
  DateTime? _last, _freeUntil;

  /// What is left of the ad-free session. More than the longest session means that somebody has turned
  /// back the clock of the phone.
  Duration get adFreeLeft {
    final left = _freeUntil?.difference(now()) ?? Duration.zero;
    return left.isNegative || left.inMinutes > AdsConfig.adFreeMaxMinutes ? Duration.zero : left;
  }

  bool get adFree => adFreeLeft > Duration.zero;

  /// One more ad would not go over the longest session.
  bool get canAddFreeTime => adFreeLeft <= const Duration(minutes: AdsConfig.adFreeMaxMinutes - AdsConfig.adFreeMinutes);

  /// Starts an ad-free session, or makes the current one longer.
  void startAdFree() {
    if (!canAddFreeTime) return;
    _freeUntil = now().add(adFreeLeft + const Duration(minutes: AdsConfig.adFreeMinutes));
    _store.save();
  }

  bool get banners => AdsConfig.banners && !adFree;

  /// A full-screen ad may appear now.
  bool get fullScreen {
    if (adFree) return false;
    final since = _last == null ? null : now().difference(_last!);
    return since == null || since.isNegative || since.inSeconds >= AdsConfig.secondsBetween;
  }

  /// A full-screen ad has just appeared or has just been closed, also one the student chose to watch.
  void shown() {
    _last = now();
    _store.save();
  }
}
