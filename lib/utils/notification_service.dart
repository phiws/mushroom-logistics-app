import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;
import '../models.dart';

class NotificationService {
  static final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  static bool _initialized = false;

  static Future<void> init() async {
    if (_initialized || kIsWeb) return;
    tz.initializeTimeZones();
    try {
      tz.setLocalLocation(tz.getLocation('Asia/Jakarta'));
    } catch (_) {}

    const androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');
    const iosSettings = DarwinInitializationSettings();
    const initSettings =
        InitializationSettings(android: androidSettings, iOS: iosSettings);

    await _plugin.initialize(initSettings);
    await _plugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.requestNotificationsPermission();

    _initialized = true;
  }

  static Future<void> syncLoanReminders(
      List<Loan> loans, List<Item> items, bool isLogistik) async {
    if (kIsWeb) return;
    await init();
    await _plugin.cancelAll();

    final now = DateTime.now();
    for (final loan in loans) {
      if (loan.status != 'Dipinjam' || loan.tglKembaliRencana == null) continue;

      final item = items.where((i) => i.id == loan.itemId).firstOrNull;
      final namaAlat = item?.namaBarang ?? 'Alat Logistik';
      final due = loan.tglKembaliRencana!;

      // Jadwal H-2 Pukul 08:00
      final hMinus2 = DateTime(due.year, due.month, due.day - 2, 8, 0);
      if (hMinus2.isAfter(now)) {
        await _schedule(
          id: loan.id * 10 + 1,
          title: 'Pengingat H-2 Pengembalian Alat',
          body:
              '$namaAlat (${loan.namaPeminjam}) wajib kembali dalam 2 hari (${due.day}/${due.month}).',
          scheduledDate: hMinus2,
        );
      }

      // Jadwal Hari-H Pukul 08:00
      final hariH = DateTime(due.year, due.month, due.day, 8, 0);
      if (hariH.isAfter(now)) {
        await _schedule(
          id: loan.id * 10 + 2,
          title: isLogistik
              ? 'DEADLINE HARI INI: Standby Sekretariat!'
              : 'DEADLINE PENGEMBALIAN HARI INI!',
          body: isLogistik
              ? 'Peminjaman $namaAlat oleh ${loan.namaPeminjam} jatuh tempo hari ini. Harap bersiap standby di sekretariat!'
              : 'Pengembalian $namaAlat jatuh tempo hari ini. Segera kembalikan ke sekretariat.',
          scheduledDate: hariH,
        );
      }
    }
  }

  static Future<void> _schedule({
    required int id,
    required String title,
    required String body,
    required DateTime scheduledDate,
  }) async {
    try {
      await _plugin.zonedSchedule(
        id,
        title,
        body,
        tz.TZDateTime.from(scheduledDate, tz.local),
        const NotificationDetails(
          android: AndroidNotificationDetails(
            'loan_deadline_channel',
            'Pengingat Tenggat Peminjaman',
            channelDescription: 'Notifikasi H-2 dan Hari-H pengembalian alat',
            importance: Importance.max,
            priority: Priority.high,
          ),
          iOS: DarwinNotificationDetails(),
        ),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
      );
    } catch (e) {
      debugPrint('Gagal menjadwalkan notifikasi: $e');
    }
  }
}