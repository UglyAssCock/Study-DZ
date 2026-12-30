import 'package:flutter/material.dart';

import '../core/app.dart';
import '../ui/theme.dart';
import '../ui/widgets.dart';

/// Switch and time of the daily reminder.
class ReminderRow extends StatelessWidget {
  const ReminderRow({super.key});

  static String _two(int n) => n.toString().padLeft(2, '0');

  @override
  Widget build(BuildContext context) {
    final app = App.of(context), look = Look.of(context), r = app.reminders;
    final time = '${_two(r.hour)}:${_two(r.minute)}';
    return Pop(
      onTap: () => _toggle(context, !r.active),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      child: Row(children: [
        Icon(r.active ? Icons.notifications_active_rounded : Icons.notifications_off_rounded, size: 28, color: r.active ? look.onWash(Brand.ember) : look.soft),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(app.tr('ذكّرني بالمراجعة', 'Me rappeler de réviser', 'Remind me to study'), style: const TextStyle(fontSize: 16, height: 1.35, fontWeight: FontWeight.w800)),
            Text(
              r.active ? app.tr('كل يوم، وتنبيه مسائي إذا كانت سلسلتك في خطر', 'Chaque jour, et le soir si ta série est en danger', 'Every day, and in the evening if your streak is at risk') : app.tr('متوقف', 'Désactivé', 'Off'),
              style: TextStyle(fontSize: 13.5, height: 1.4, fontWeight: FontWeight.w500, color: look.soft),
            ),
          ]),
        ),
        if (r.active)
          TextButton(
            onPressed: () => _pick(context),
            child: Text(time, textDirection: TextDirection.ltr, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
          ),
        ExcludeSemantics(child: IgnorePointer(child: Switch(value: r.active, onChanged: (_) {}))),
      ]),
    );
  }

  Future<void> _toggle(BuildContext context, bool on) async {
    final app = App.read(context), r = app.reminders;
    if (!on) return r.disable();
    final ok = await r.enable(r.hour, r.minute);
    if (!ok && context.mounted) {
      toast(
        context,
        app.tr('إشعارات التطبيق غير مسموحة في هاتفك', 'Les notifications de l\'application sont bloquées', 'Notifications are not allowed on your phone'),
        action: app.tr('السماح بها', 'Autoriser', 'Allow'),
        onAction: r.openSettings,
      );
    }
  }

  Future<void> _pick(BuildContext context) async {
    final r = App.read(context).reminders;
    final t = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: r.hour, minute: r.minute),
      builder: (c, child) => MediaQuery(data: MediaQuery.of(c).copyWith(alwaysUse24HourFormat: true), child: child!),
    );
    if (t != null) await r.enable(t.hour, t.minute);
  }
}
