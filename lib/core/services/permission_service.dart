import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_fonts/google_fonts.dart';

/// Service untuk menangani seluruh alur izin (permission flow) aplikasi:
/// 1. Notifikasi (Android 13+ POST_NOTIFICATIONS)
/// 2. Lokasi saat aplikasi digunakan (ACCESS_FINE_LOCATION)
/// 3. Lokasi background (ACCESS_BACKGROUND_LOCATION)
class PermissionService {
  PermissionService._();
  static final PermissionService instance = PermissionService._();
  factory PermissionService() => instance;

  /// Cek apakah izin notifikasi sudah diberikan
  Future<bool> isNotificationPermissionGranted() async {
    if (kIsWeb) return true;
    if (Platform.isAndroid) {
      final plugin = FlutterLocalNotificationsPlugin();
      final androidImpl = plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      return await androidImpl?.areNotificationsEnabled() ?? false;
    }
    return true;
  }

  /// Langkah 1: Minta izin notifikasi (Android 13+)
  Future<bool> requestNotificationPermission() async {
    if (kIsWeb) return true;
    try {
      final plugin = FlutterLocalNotificationsPlugin();
      if (Platform.isAndroid) {
        final androidImpl = plugin.resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();
        final granted = await androidImpl?.requestNotificationsPermission();
        return granted ?? false;
      } else if (Platform.isIOS) {
        final iosImpl = plugin.resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin>();
        final granted = await iosImpl?.requestPermissions(
          alert: true,
          badge: true,
          sound: true,
        );
        return granted ?? false;
      }
      return true;
    } catch (e) {
      debugPrint('Error requesting notification permission: $e');
      return false;
    }
  }

  /// Langkah 2: Minta izin lokasi saat aplikasi digunakan (Foreground)
  Future<LocationPermission> requestLocationPermission() async {
    if (kIsWeb) {
      return await Geolocator.requestPermission();
    }
    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    return permission;
  }

  /// Langkah 3: Minta izin lokasi latar belakang (Background)
  Future<bool> requestBackgroundLocationPermission() async {
    if (kIsWeb) return true;
    
    // Background location hanya relevan di Android/iOS fisik
    final permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.always) {
      return true;
    }

    if (permission == LocationPermission.whileInUse) {
      // Minta izin always jika sistem mendukung
      final updated = await Geolocator.requestPermission();
      return updated == LocationPermission.always;
    }

    return false;
  }

  /// Menjalankan seluruh alur perizinan secara berurutan saat aplikasi pertama kali dijalankan
  Future<void> requestAllAppPermissions(BuildContext context) async {
    if (kIsWeb) {
      await Geolocator.requestPermission();
      return;
    }

    // ── Langkah 1: Minta Izin Notifikasi ────────────────────────────────────
    final notifGranted = await requestNotificationPermission();
    if (!notifGranted && context.mounted) {
      debugPrint('Notifikasi belum diizinkan oleh pengguna.');
    }

    // ── Langkah 2: Minta Izin Lokasi Foreground ─────────────────────────────
    LocationPermission locPermission = await requestLocationPermission();
    
    if (locPermission == LocationPermission.denied && context.mounted) {
      final retry = await showPermissionRationaleDialog(
        context,
        title: 'Izin Lokasi Diperlukan',
        message:
            'Aplikasi memerlukan izin lokasi untuk mendeteksi saat Anda berada di sekitar perpustakaan agar pengingat otomatis dapat berjalan.',
        isPermanent: false,
      );
      if (retry == true) {
        locPermission = await requestLocationPermission();
      }
    }

    if (locPermission == LocationPermission.deniedForever && context.mounted) {
      await showPermissionRationaleDialog(
        context,
        title: 'Izin Lokasi Diblokir Permanen',
        message:
            'Izin lokasi telah diblokir permanen di pengaturan sistem. Buka Pengaturan Aplikasi untuk mengaktifkan izin lokasi.',
        isPermanent: true,
      );
      return;
    }

    // ── Langkah 3: Minta Izin Lokasi Background jika lokasi sudah aktif ─────
    if (locPermission == LocationPermission.whileInUse ||
        locPermission == LocationPermission.always) {
      await requestBackgroundLocationPermission();
    }
  }

  /// Dialog penjelasan (Rationale) jika izin ditolak oleh pengguna
  Future<bool?> showPermissionRationaleDialog(
    BuildContext context, {
    required String title,
    required String message,
    required bool isPermanent,
  }) async {
    const navy = Color(0xFF1A2B5E);
    const textDark = Color(0xFF0E1B40);

    return showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: isPermanent
                    ? Colors.redAccent.withValues(alpha: 0.12)
                    : const Color(0xFF4C6FFF).withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                isPermanent ? Icons.settings_rounded : Icons.location_on_rounded,
                color: isPermanent ? Colors.redAccent : const Color(0xFF4C6FFF),
                size: 22,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                title,
                style: GoogleFonts.poppins(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: textDark,
                ),
              ),
            ),
          ],
        ),
        content: Text(
          message,
          style: GoogleFonts.poppins(
            fontSize: 12.5,
            color: const Color(0xFF4A5679),
            height: 1.4,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(
              'Nanti Saja',
              style: GoogleFonts.poppins(
                color: const Color(0xFF9BA4BE),
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: navy,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            ),
            onPressed: () async {
              Navigator.pop(ctx, true);
              if (isPermanent) {
                await Geolocator.openAppSettings();
              }
            },
            child: Text(
              isPermanent ? 'Buka Pengaturan' : 'Izinkan',
              style: GoogleFonts.poppins(
                color: Colors.white,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
