import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/notification_service.dart';
import '../services/geofence_service.dart';
import '../services/api_service.dart';

/// Controller terpadu untuk mengelola seluruh logika Smart Reminder:
/// 1. Reminder Pengembalian Buku (H-3, H-1, Hari-H, Terlambat)
/// 2. Reminder Peminjaman (Disetujui, Siap diambil, Masa pinjam hampir habis)
/// 3. Reminder Berbasis Lokasi (ENTER 100m, EXIT area perpustakaan)
class ReminderController {
  ReminderController._();
  static final ReminderController instance = ReminderController._();
  factory ReminderController() => instance;

  final NotificationService _notifService = NotificationService.instance;
  final GeofenceService _geofenceService = GeofenceService();

  // ─── 1. Reminder Pengembalian Buku ──────────────────────────────────────────
  /// Memeriksa daftar peminjaman aktif dan memicu notifikasi sesuai batas jatuh tempo
  Future<void> evaluateReturnReminders(List<dynamic> borrowings) async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final prefs = await SharedPreferences.getInstance();

    for (final item in borrowings) {
      final status = (item['status'] ?? '').toString().toLowerCase();
      if (status == 'dikembalikan') continue;

      final book = item['buku'] ?? {};
      final bookTitle = (book['title'] ?? book['judul'] ?? 'Buku Perpustakaan').toString();
      final id = (item['id_peminjaman'] ?? item['id'] ?? '0').hashCode;

      final dueDateRaw = item['tgl_jatuh_tempo'];
      if (dueDateRaw == null) continue;

      DateTime dueDate;
      try {
        dueDate = DateTime.parse(dueDateRaw.toString());
      } catch (_) {
        continue;
      }

      final dueDay = DateTime(dueDate.year, dueDate.month, dueDate.day);
      final daysLeft = dueDay.difference(today).inDays;

      // Key deduplikasi harian: 'return_notif_<id>_<date>'
      final dateKey = '${today.year}-${today.month}-${today.day}';
      final notifKey = 'notif_sent_${id}_$dateKey';

      if (prefs.getBool(notifKey) == true) {
        continue; // Sudah dikirim hari ini
      }

      // Evaluasi kondisi H-3, H-1, Hari-H, atau Terlambat
      if (daysLeft == 3 || daysLeft == 1 || daysLeft == 0 || daysLeft < 0) {
        await _notifService.showReturnReminderNotification(
          id: id,
          bookTitle: bookTitle,
          returnStatus: status,
          daysLeft: daysLeft,
        );
        await prefs.setBool(notifKey, true);
      }
    }
  }

  // ─── 2. Reminder Peminjaman Buku ───────────────────────────────────────────
  /// Memicu notifikasi saat status peminjaman berubah (Disetujui, Siap diambil, dll.)
  Future<void> triggerBorrowingStatusNotification({
    required int id,
    required String bookTitle,
    required String type, // 'approved', 'ready_pickup', 'almost_due'
  }) async {
    await _notifService.showBorrowingNotification(
      id: id,
      bookTitle: bookTitle,
      type: type,
    );
  }

  // ─── 3. Reminder Berbasis Lokasi (Geofencing) ──────────────────────────────
  /// Mengaktifkan pemantauan geofence perpustakaan
  Future<void> startLocationGeofenceReminder() async {
    await _geofenceService.startGeofencing();
  }

  /// Menghentikan pemantauan geofence
  void stopLocationGeofenceReminder() {
    _geofenceService.stopGeofencing();
  }

  /// Memicu manual simulasi notifikasi lokasi masuk radius perpustakaan
  Future<void> triggerSimulatedGeofenceEnter() async {
    await _notifService.showGeofenceNotification(
      title: 'Smart Reminder Perpustakaan',
      body: 'Kamu berada di dekat perpustakaan! Jangan lupa cek jadwal pengembalian atau peminjaman bukumu.',
    );
  }

  // ─── 4. Sinkronisasi Data dari Backend ──────────────────────────────────────
  /// Memuat data peminjaman dari backend dan menjalankan evaluasi reminder
  Future<void> syncAndEvaluateRemindersFromApi() async {
    try {
      final response = await ApiService.get('/peminjaman');
      if (response.statusCode == 200) {
        final List<dynamic> data = jsonDecode(response.body);
        await evaluateReturnReminders(data);
      }
    } catch (e) {
      debugPrint('Error syncing reminders from API: $e');
    }
  }
}
