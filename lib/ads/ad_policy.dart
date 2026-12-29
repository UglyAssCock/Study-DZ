import '../core/dates.dart';
import '../core/store.dart';
import 'ads_config.dart';

/// Decides when a full-screen ad is allowed. It knows nothing about Google's SDK, so it can be tested.
class AdPolicy {
  AdPolicy(this._store, {DateTime Function()? now, bool existingUser = false}) : _now = now ?? DateTime.now {
    final m = _store.section('ads');
    // Students who already used an earlier version are not on their first day.
    _since = DateTime.tryParse('${m['since']}') ?? (existingUser ? _now().subtract(const Duration(days: 2)) : _now());
    _day = '${m['day']}';
    _today = m['today'] as int? ?? 0;
    _last = DateTime.tryParse('${m['last']}');
    _lastAppOpen = DateTime.tryParse('${m['appOpen']}');
    _freeUntil = DateTime.tryParse('${m['freeUntil']}');
    _store.register('ads', () => {
          'since': _since.toIso8601String(),
          'day': _day,
          'today': _today,
          'last': _last?.toIso8601String(),
          'appOpen': _lastAppOpen?.toIso8601String(),
          'freeUntil': _freeUntil?.toIso8601String(),
        });
  }

  final Store _store;
  final DateTime Function() _now;
  late DateTime _since;
  late String _day;
  late int _today;
  DateTime? _last, _lastAppOpen, _freeUntil;
  int _documents = 0;

  /// Primary and middle school students are treated as children. Null until the level is known, and
  /// then no ad is requested at all.
  bool? child;

  Duration get adFreeLeft {
    final left = _freeUntil?.difference(_now()) ?? Duration.zero;
    return left.isNegative ? Duration.zero : left;
  }

  bool get adFree => adFreeLeft > Duration.zero;

  /// One more ad would not go over the longest session.
  bool get canAddFreeTime => adFreeLeft <= const Duration(minutes: AdsConfig.adFreeMaxMinutes - AdsConfig.adFreeMinutes);

  /// Starts an ad-free session, or makes the current one longer.
  void startAdFree() {
    if (!canAddFreeTime) return;
    _freeUntil = _now().add(adFreeLeft + const Duration(minutes: AdsConfig.adFreeMinutes));
    _store.save();
  }

  bool get banners => AdsConfig.banners && child != null && !adFree;

  /// Counts a closed document and answers whether a full-screen ad may follow it.
  bool documentClosed() {
    _documents++;
    return _documents >= AdsConfig.documentsBetweenFullScreen && _allowed;
  }

  /// The app came back after [away] in the background.
  bool returned(Duration away) {
    if (child != false || AdsConfig.hoursBetweenAppOpen == 0 || !_allowed) return false;
    if (away.inMinutes < AdsConfig.minutesAwayBeforeAppOpen) return false;
    return _lastAppOpen == null || _now().difference(_lastAppOpen!).inHours >= AdsConfig.hoursBetweenAppOpen;
  }

  bool get _allowed {
    if (child == null || adFree) return false;
    if (_now().difference(_since).inHours < AdsConfig.quietFirstHours) return false;
    if (_last != null && _now().difference(_last!).inMinutes < AdsConfig.minutesBetweenFullScreen) return false;
    return _shownToday < (child! ? AdsConfig.fullScreenPerDayChildren : AdsConfig.fullScreenPerDay);
  }

  /// Somebody who has just chosen to watch an ad does not get a full-screen one right after it.
  void rewardWatched() {
    _last = _now();
    _documents = 0;
    _store.save();
  }

  int get _shownToday => _day == dayKey(_now()) ? _today : 0;

  void shown({bool appOpen = false}) {
    _today = _shownToday + 1;
    _day = dayKey(_now());
    _last = _now();
    if (appOpen) _lastAppOpen = _now();
    _documents = 0;
    _store.save();
  }
}
