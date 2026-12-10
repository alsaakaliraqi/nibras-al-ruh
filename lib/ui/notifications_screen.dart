import 'package:audioplayers/audioplayers.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/strings.dart';
import '../services/prayer_notifications.dart';
import 'theme.dart';

/// شاشة تنبيهات الأذان المستقلة: تنفتح من زر الجرس أو من الإعدادات
class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});
  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  final _notif = PrayerNotifications.instance;
  final Map<String, bool> _enabled = {};
  String? _message;
  String _sound = 'alawi';
  bool _taqib = false;
  int _taqibDelay = 15;
  String? _playing;
  final _player = AudioPlayer();

  static const _soundLabel = {
    'alawi': 'soundAlawi',
    'mousawi': 'soundMousawi',
    'razawi': 'soundRazawi',
    'makki': 'soundMakki',
    'default': 'soundDefault',
  };

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }

  Future<void> _preview(String id) async {
    if (_playing == id) {
      await _player.stop();
      setState(() => _playing = null);
      return;
    }
    await _player.stop();
    await _player.play(AssetSource('audio/adhan_$id.m4a'));
    setState(() => _playing = id);
    _player.onPlayerComplete.first.then((_) {
      if (mounted && _playing == id) setState(() => _playing = null);
    });
  }

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    for (final p in PrayerNotifications.prayers) {
      _enabled[p] = await _notif.isEnabled(p);
    }
    _sound = await _notif.sound();
    _taqib = await _notif.taqibEnabled();
    _taqibDelay = await _notif.taqibDelay();
    if (mounted) setState(() {});
  }

  Future<void> _toggle(String prayer, bool on, S s) async {
    setState(() => _message = null);
    if (on && !await _notif.requestPermission()) {
      setState(() => _message = s.t('notifDenied'));
      return;
    }
    await _notif.setEnabled(prayer, on, s.lang);
    setState(() => _enabled[prayer] = on);
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    return Scaffold(
      appBar: AppBar(
        // زر رجوع صريح (يتبع اتجاه اللغة)
        leading: IconButton(
          tooltip: MaterialLocalizations.of(context).backButtonTooltip,
          icon: Icon(s.rtl ? Icons.arrow_forward : Icons.arrow_back,
              color: NibrasColors.goldLight),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        backgroundColor: NibrasColors.emerald,
        foregroundColor: NibrasColors.goldLight,
        centerTitle: true,
        title: Text(s.t('notifications'),
            style: const TextStyle(fontWeight: FontWeight.w800)),
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [NibrasColors.emerald, NibrasColors.emeraldDark],
          ),
        ),
        child: CustomPaint(
          painter: const GeometricPatternPainter(),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              DepthCard(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Column(children: [
                  for (final p in PrayerNotifications.prayers)
                    SwitchListTile(
                      secondary: const Icon(Icons.notifications_active,
                          color: NibrasColors.emerald),
                      title: Text(s.t(p),
                          style: const TextStyle(fontWeight: FontWeight.w700)),
                      value: _enabled[p] ?? false,
                      activeThumbColor: NibrasColors.gold,
                      onChanged: (v) => _toggle(p, v, s),
                    ),
                ]),
              ),
              if (_message != null)
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: Text(_message!,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                          color: NibrasColors.goldLight, fontWeight: FontWeight.w700)),
                ),
              const SizedBox(height: 14),
              // ───── تذكير التعقيب (مطفأ افتراضياً) ─────
              DepthCard(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Column(children: [
                  SwitchListTile(
                    secondary: const Icon(Icons.volunteer_activism,
                        color: NibrasColors.emerald),
                    title: Text(s.t('taqibReminder'),
                        style: const TextStyle(fontWeight: FontWeight.w800)),
                    subtitle: Text(s.t('taqibReminderSub')),
                    value: _taqib,
                    activeThumbColor: NibrasColors.gold,
                    onChanged: (v) async {
                      setState(() => _message = null);
                      if (v && !await _notif.requestPermission()) {
                        setState(() => _message = s.t('notifDenied'));
                        return;
                      }
                      await _notif.setTaqib(v, s.lang);
                      setState(() => _taqib = v);
                    },
                  ),
                  if (_taqib)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
                      child: Wrap(spacing: 8, runSpacing: 6, children: [
                        for (final m in PrayerNotifications.taqibDelays)
                          ChoiceChip(
                            label: Text(s.t('taqibDelay', n: '$m')),
                            selected: _taqibDelay == m,
                            selectedColor: NibrasColors.goldLight,
                            onSelected: (_) async {
                              await _notif.setTaqibDelay(m, s.lang);
                              setState(() => _taqibDelay = m);
                            },
                          ),
                      ]),
                    ),
                ]),
              ),
              const SizedBox(height: 14),
              // ───── صوت الأذان ─────
              DepthCard(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Column(children: [
                  ListTile(
                    leading: const Icon(Icons.record_voice_over, color: NibrasColors.emerald),
                    title: Text(s.t('adhanSound'),
                        style: const TextStyle(fontWeight: FontWeight.w800)),
                  ),
                  const Divider(height: 1),
                  for (final id in PrayerNotifications.sounds)
                    ListTile(
                      onTap: () async {
                        await _notif.setSound(id, s.lang);
                        setState(() => _sound = id);
                      },
                      leading: Icon(
                          _sound == id ? Icons.radio_button_checked : Icons.radio_button_off,
                          color: _sound == id ? NibrasColors.gold : Colors.black38),
                      title: Text(s.t(_soundLabel[id]!),
                          style: const TextStyle(fontWeight: FontWeight.w600)),
                      trailing: id == 'default'
                          ? null
                          : IconButton(
                              icon: Icon(
                                  _playing == id
                                      ? Icons.stop_circle
                                      : Icons.play_circle_fill,
                                  color: NibrasColors.emerald,
                                  size: 32),
                              onPressed: () => _preview(id),
                            ),
                    ),
                ]),
              ),
              const SizedBox(height: 10),
              Text(s.t('alertNote'),
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Color(0xAAFFFFFF), fontSize: 12)),
              const SizedBox(height: 12),
              Text(s.t('notifNeedLoc'),
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Color(0xAAFFFFFF), fontSize: 12)),
            ],
          ),
        ),
      ),
    );
  }
}
