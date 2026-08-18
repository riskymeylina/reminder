import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:google_fonts/google_fonts.dart';

/// Notification Service terpusat untuk menampilkan notifikasi aplikasi:
/// - In-App Floating Heads-Up Banner (tampil melayang di dalam layar aplikasi)
/// - Geofencing saat masuk/keluar area perpustakaan (Radius 100m)
/// - Pengingat pengembalian buku (H-3, H-1, Hari-H, Terlambat)
/// - Pengingat peminjaman & pengembalian buku
class NotificationService {
  NotificationService._();
  static final NotificationService instance = NotificationService._();
  factory NotificationService() => instance;

  /// Global Navigator Key untuk menampilkan in-app floating banner
  static final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

  final FlutterLocalNotificationsPlugin _notificationsPlugin =
      FlutterLocalNotificationsPlugin();

  bool _isInitialized = false;
  bool get isInitialized => _isInitialized;

  OverlayEntry? _currentOverlay;
  Timer? _overlayDismissTimer;

  // ─── Notification Channel Tokens ──────────────────────────────────────────
  static const String channelId = 'smart_reminder_high_channel';
  static const String channelName = 'Smart Reminder Perpustakaan';
  static const String channelDescription =
      'Notifikasi penting untuk pengingat perpustakaan, geofencing lokasi, dan peminjaman buku.';

  /// Inisialisasi konfigurasi notifikasi lokal
  Future<void> initialize() async {
    if (_isInitialized || kIsWeb) return;

    // Konfigurasi Android
    const androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');

    // Konfigurasi iOS / Darwin
    const iosSettings = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    );

    const initSettings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
    );

    await _notificationsPlugin.initialize(
      initSettings,
      onDidReceiveNotificationResponse: (NotificationResponse response) {
        debugPrint('Notification clicked with payload: ${response.payload}');
      },
    );

    // Buat Notification Channel khusus Android dengan Importance Tinggi (Heads-up)
    final androidNotificationChannel = AndroidNotificationChannel(
      channelId,
      channelName,
      description: channelDescription,
      importance: Importance.max,
      playSound: true,
      enableVibration: true,
      showBadge: true,
    );

    await _notificationsPlugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(androidNotificationChannel);

    _isInitialized = true;
    debugPrint('NotificationService initialized successfully.');
  }

  /// Menampilkan notifikasi lokal secara instan (Heads-Up Banner di dalam UI aplikasi)
  Future<void> showNotification({
    required int id,
    required String title,
    required String body,
    String? payload,
  }) async {
    // 1. Tampilkan Visual In-App Floating Heads-up Banner di layar aplikasi
    _showInAppFloatingBanner(title: title, body: body, payload: payload);

    // 2. Jika bukan Web, picu juga notifikasi sistem bar di Android/iOS
    if (!kIsWeb) {
      if (!_isInitialized) {
        await initialize();
      }

      final androidDetails = AndroidNotificationDetails(
        channelId,
        channelName,
        channelDescription: channelDescription,
        importance: Importance.max,
        priority: Priority.high,
        ticker: 'SmartReminder',
        playSound: true,
        enableVibration: true,
        icon: '@mipmap/ic_launcher',
        styleInformation: BigTextStyleInformation(
          body,
          contentTitle: title,
        ),
      );

      const iosDetails = DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
      );

      final notificationDetails = NotificationDetails(
        android: androidDetails,
        iOS: iosDetails,
      );

      await _notificationsPlugin.show(
        id,
        title,
        body,
        notificationDetails,
        payload: payload,
      );
    }
  }

  /// Menampilkan Floating Heads-up Card di bagian atas layar aplikasi
  void _showInAppFloatingBanner({
    required String title,
    required String body,
    String? payload,
  }) {
    final overlayState = navigatorKey.currentState?.overlay;
    if (overlayState == null) return;

    // Hapus overlay sebelumnya jika masih aktif
    _overlayDismissTimer?.cancel();
    _currentOverlay?.remove();
    _currentOverlay = null;

    late OverlayEntry entry;

    entry = OverlayEntry(
      builder: (context) {
        final topPadding = MediaQuery.of(context).padding.top;
        return Positioned(
          top: topPadding + 10,
          left: 16,
          right: 16,
          child: _InAppNotificationCard(
            title: title,
            body: body,
            onDismiss: () {
              _overlayDismissTimer?.cancel();
              entry.remove();
              if (_currentOverlay == entry) _currentOverlay = null;
            },
          ),
        );
      },
    );

    _currentOverlay = entry;
    overlayState.insert(entry);

    // Auto dismiss setelah 5 detik
    _overlayDismissTimer = Timer(const Duration(milliseconds: 5000), () {
      if (_currentOverlay == entry) {
        entry.remove();
        _currentOverlay = null;
      }
    });
  }

  /// Menampilkan notifikasi otomatis Geofence Perpustakaan (Radius 100m)
  Future<void> showGeofenceNotification({
    String? title,
    String? body,
    String? payload,
  }) async {
    await showNotification(
      id: 9999, // ID khusus geofence
      title: title ?? 'Smart Reminder Perpustakaan',
      body: body ??
          'Kamu berada di area perpustakaan! Jangan lupa cek jadwal pengembalian atau peminjaman bukumu.',
      payload: payload ?? 'geofence_library',
    );
  }

  /// Menampilkan notifikasi pengingat pengembalian buku
  Future<void> showReturnReminderNotification({
    required int id,
    required String bookTitle,
    required String returnStatus,
    int? daysLeft,
  }) async {
    String title = 'Pengingat Pengembalian Buku';
    String message = 'Buku "$bookTitle" harus segera dikembalikan.';

    if (daysLeft != null) {
      if (daysLeft == 0) {
        title = 'Jatuh Tempo Hari Ini';
        message = 'Hari ini adalah batas akhir pengembalian "$bookTitle". Harap segera kembalikan ke perpustakaan.';
      } else if (daysLeft == 1) {
        title = 'Pengingat H-1 Pengembalian';
        message = 'Besok adalah batas pengembalian buku "$bookTitle". Siapkan bukumu ya!';
      } else if (daysLeft == 3) {
        title = 'Pengingat H-3 Pengembalian';
        message = 'Buku "$bookTitle" akan jatuh tempo dalam 3 hari lagi.';
      } else if (daysLeft < 0) {
        final lateDays = daysLeft.abs();
        title = 'Peringatan: Keterlambatan Pengembalian';
        message = 'Buku "$bookTitle" terlambat $lateDays hari. Segera kembalikan untuk menghentikan akumulasi denda.';
      }
    }

    await showNotification(
      id: id,
      title: title,
      body: message,
      payload: 'return_$id',
    );
  }

  /// Menampilkan notifikasi pengingat peminjaman buku
  Future<void> showBorrowingNotification({
    required int id,
    required String bookTitle,
    required String type, // 'approved', 'ready_pickup', 'almost_due'
  }) async {
    String title = 'Informasi Peminjaman';
    String message = 'Peminjaman buku "$bookTitle" telah diperbarui.';

    switch (type) {
      case 'ready_pickup':
        title = 'Buku Siap Diambil';
        message = 'Buku "$bookTitle" telah disiapkan oleh petugas. Segera ambil di meja sirkulasi.';
        break;
      case 'approved':
        title = 'Peminjaman Berhasil Disetujui';
        message = 'Permintaan peminjaman buku "$bookTitle" telah disetujui.';
        break;
      case 'almost_due':
        title = 'Masa Peminjaman Hampir Habis';
        message = 'Masa peminjaman buku "$bookTitle" akan segera berakhir.';
        break;
    }

    await showNotification(
      id: id,
      title: title,
      body: message,
      payload: 'borrowing_$id',
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// In-App Floating Heads-up Notification Card Widget
// ─────────────────────────────────────────────────────────────────────────────
class _InAppNotificationCard extends StatefulWidget {
  final String title;
  final String body;
  final VoidCallback onDismiss;

  const _InAppNotificationCard({
    required this.title,
    required this.body,
    required this.onDismiss,
  });

  @override
  State<_InAppNotificationCard> createState() => _InAppNotificationCardState();
}

class _InAppNotificationCardState extends State<_InAppNotificationCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _animController;
  late Animation<double> _scaleAnimation;
  late Animation<Offset> _slideAnimation;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 380),
    );

    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, -0.4),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _animController,
      curve: Curves.easeOutBack,
    ));

    _scaleAnimation = Tween<double>(begin: 0.92, end: 1.0).animate(
      CurvedAnimation(parent: _animController, curve: Curves.easeOutBack),
    );

    _animController.forward();
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  void _dismissWithAnim() async {
    await _animController.reverse();
    widget.onDismiss();
  }

  @override
  Widget build(BuildContext context) {
    return SlideTransition(
      position: _slideAnimation,
      child: ScaleTransition(
        scale: _scaleAnimation,
        child: Material(
          color: Colors.transparent,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              color: const Color(0xFF0F1A34), // Dark Midnight Navy
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: const Color(0xFF3B66F5).withValues(alpha: 0.4), width: 1.5),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.45),
                  blurRadius: 24,
                  offset: const Offset(0, 10),
                  spreadRadius: 2,
                ),
                BoxShadow(
                  color: const Color(0xFF3B66F5).withValues(alpha: 0.25),
                  blurRadius: 18,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Glowing Bell Icon
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: const Color(0xFF3B66F5).withValues(alpha: 0.2),
                    shape: BoxShape.circle,
                    border: Border.all(color: const Color(0xFF60A5FA).withValues(alpha: 0.5)),
                  ),
                  child: const Icon(
                    Icons.notifications_active_rounded,
                    color: Color(0xFF60A5FA),
                    size: 20,
                  ),
                ),
                const SizedBox(width: 14),

                // Title and message
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        widget.title,
                        style: GoogleFonts.poppins(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                          letterSpacing: 0.2,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        widget.body,
                        style: GoogleFonts.poppins(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w400,
                          color: const Color(0xFFCBD5E1),
                          height: 1.35,
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(width: 8),

                // Dismiss 'X' Button
                InkWell(
                  onTap: _dismissWithAnim,
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.08),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.close_rounded,
                      color: Colors.white70,
                      size: 16,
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
}
