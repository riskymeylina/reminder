import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'notification_service.dart';

// ─── Library Geofence Configuration ──────────────────────────────────────────
/// Titik koordinat pusat perpustakaan (Dapat dengan mudah diubah/disesuaikan)
const double kDefaultLibraryLatitude = -7.748199247645015;
const double kDefaultLibraryLongitude = 110.3552770854176;
const LatLng kLibraryCenter = LatLng(kDefaultLibraryLatitude, kDefaultLibraryLongitude);

/// Radius Geofence perpustakaan: 100 Meter
const double kGeofenceRadius = 100.0;

/// Status Geofence
enum GeofenceStatus {
  initial,
  enter,
  dwell,
  exit,
}

// ─── Data Model ───────────────────────────────────────────────────────────────
class GeofenceAlert {
  final String idPeminjaman;
  final String judul;
  final bool isOverdue;
  final int daysLeft;
  final String title;
  final String message;

  const GeofenceAlert({
    required this.idPeminjaman,
    required this.judul,
    required this.isOverdue,
    required this.daysLeft,
    required this.title,
    required this.message,
  });

  factory GeofenceAlert.fromJson(Map<String, dynamic> j) => GeofenceAlert(
        idPeminjaman: j['id_peminjaman'] ?? '',
        judul: j['judul'] ?? '',
        isOverdue: j['isOverdue'] ?? false,
        daysLeft: j['daysLeft'] ?? 0,
        title: j['title'] ?? '',
        message: j['message'] ?? '',
      );
}

/// Model data state geofence untuk UI reaktif (Peta & Dashboard)
class GeofenceState {
  final bool isInsideZone;
  final double distanceMeters;
  final Position? position;
  final GeofenceStatus status;
  final List<GeofenceAlert> alerts;
  final bool isLoading;
  final bool permissionDenied;
  final String statusMessage;

  const GeofenceState({
    this.isInsideZone = false,
    this.distanceMeters = double.infinity,
    this.position,
    this.status = GeofenceStatus.initial,
    this.alerts = const [],
    this.isLoading = true,
    this.permissionDenied = false,
    this.statusMessage = 'Mendeteksi lokasi…',
  });

  GeofenceState copyWith({
    bool? isInsideZone,
    double? distanceMeters,
    Position? position,
    GeofenceStatus? status,
    List<GeofenceAlert>? alerts,
    bool? isLoading,
    bool? permissionDenied,
    String? statusMessage,
  }) {
    return GeofenceState(
      isInsideZone: isInsideZone ?? this.isInsideZone,
      distanceMeters: distanceMeters ?? this.distanceMeters,
      position: position ?? this.position,
      status: status ?? this.status,
      alerts: alerts ?? this.alerts,
      isLoading: isLoading ?? this.isLoading,
      permissionDenied: permissionDenied ?? this.permissionDenied,
      statusMessage: statusMessage ?? this.statusMessage,
    );
  }
}

/// Geofence Service modular untuk memantau pergerakan lokasi pengguna di area perpustakaan:
/// - Menggunakan GPS stream kontinu (mendukung background)
/// - Menghitung jarak terhadap titik perpustakaan (Radius 100m)
/// - Mencegah spam notifikasi saat pengguna masih di area yang sama (Cooldown anti-spam)
/// - Memanggil notifikasi lokal otomatis saat status ENTER
class GeofenceService extends ChangeNotifier {
  static final GeofenceService _instance = GeofenceService._internal();
  factory GeofenceService() => _instance;
  GeofenceService._internal();

  // ── State & Stream ────────────────────────────────────────────────────────
  GeofenceState _state = const GeofenceState();
  GeofenceState get state => _state;

  StreamSubscription<Position>? _positionSubscription;
  bool _isListening = false;
  bool get isListening => _isListening;

  // ── Koordinat Target ──────────────────────────────────────────────────────
  double _targetLatitude = kDefaultLibraryLatitude;
  double _targetLongitude = kDefaultLibraryLongitude;
  double _targetRadius = kGeofenceRadius;

  double get targetLatitude => _targetLatitude;
  double get targetLongitude => _targetLongitude;
  double get targetRadius => _targetRadius;

  // ── Anti-Spam Cooldown ────────────────────────────────────────────────────
  DateTime? _lastNotificationTime;
  static const int _notificationCooldownMinutes = 30;
  static const String _kLastInsideKey = 'geofence_last_inside_state';

  /// Inisialisasi dan mulai pemantauan Geofence
  Future<void> init() async {
    await startGeofencing();
  }

  /// Memeriksa kembali izin dan memulai ulang pelacakan lokasi
  Future<void> checkAndRetryTracking() async {
    final permission = await Geolocator.requestPermission();
    if (permission == LocationPermission.whileInUse ||
        permission == LocationPermission.always) {
      await startGeofencing();
    } else if (permission == LocationPermission.deniedForever) {
      await Geolocator.openAppSettings();
    }
  }

  /// Mulai memantau lokasi secara kontinu (Foreground & Background)
  Future<void> startGeofencing() async {
    if (_isListening) return;

    // Periksa status permission
    final permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      _state = _state.copyWith(
        isLoading: false,
        permissionDenied: true,
        statusMessage: 'Izin lokasi belum diberikan.',
      );
      notifyListeners();
      return;
    }

    _state = _state.copyWith(isLoading: true, permissionDenied: false);
    notifyListeners();

    // Dapatkan posisi awal secara cepat
    try {
      final initialPos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 10),
        ),
      );
      _processNewPosition(initialPos);
    } catch (e) {
      debugPrint('Warning getting initial position: $e');
    }

    // Konfigurasi stream lokasi Android/iOS
    final locationSettings = LocationSettings(
      accuracy: LocationAccuracy.high,
      distanceFilter: 5, // Pembaruan tiap pergeseran 5 meter
    );

    _positionSubscription?.cancel();
    _positionSubscription = Geolocator.getPositionStream(
      locationSettings: locationSettings,
    ).listen(
      (Position position) {
        _processNewPosition(position);
      },
      onError: (error) {
        debugPrint('Geofence position stream error: $error');
        _state = _state.copyWith(
          isLoading: false,
          statusMessage: 'Gagal membaca sinyal GPS.',
        );
        notifyListeners();
      },
    );

    _isListening = true;
  }

  /// Hentikan pemantauan Geofence
  void stopGeofencing() {
    _positionSubscription?.cancel();
    _positionSubscription = null;
    _isListening = false;
    notifyListeners();
  }

  /// Mengubah titik koordinat perpustakaan secara dinamis jika diperlukan
  void updateLibraryLocation({
    required double latitude,
    required double longitude,
    double radius = 100.0,
  }) {
    _targetLatitude = latitude;
    _targetLongitude = longitude;
    _targetRadius = radius;
    if (_state.position != null) {
      _processNewPosition(_state.position!);
    }
  }

  /// Proses perhitungan jarak dan evaluasi status Geofence (ENTER / DWELL / EXIT)
  void _processNewPosition(Position pos) async {
    final distance = Geolocator.distanceBetween(
      pos.latitude,
      pos.longitude,
      _targetLatitude,
      _targetLongitude,
    );

    final bool isInside = distance <= _targetRadius;
    final bool wasInside = _state.isInsideZone;

    GeofenceStatus currentStatus = _state.status;

    if (!wasInside && isInside) {
      // ── Event: Pengguna baru saja MASUK radius 100 meter (ENTER) ───────────
      currentStatus = GeofenceStatus.enter;
      _triggerEnterNotification();
    } else if (wasInside && isInside) {
      // ── Event: Pengguna masih berada di dalam radius (DWELL) ───────────────
      currentStatus = GeofenceStatus.dwell;
    } else if (wasInside && !isInside) {
      // ── Event: Pengguna KELUAR dari radius 100 meter (EXIT) ────────────────
      currentStatus = GeofenceStatus.exit;
      debugPrint('User exited library geofence area.');
    }

    String statusText;
    if (isInside) {
      statusText = 'Kamu berada di dalam area perpustakaan (${distance.toStringAsFixed(0)} m)';
    } else {
      statusText = '${distance.toStringAsFixed(0)} m dari perpustakaan';
    }

    _state = _state.copyWith(
      isInsideZone: isInside,
      distanceMeters: distance,
      position: pos,
      status: currentStatus,
      isLoading: false,
      permissionDenied: false,
      statusMessage: statusText,
    );

    // Simpan status terakhir ke SharedPreferences
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_kLastInsideKey, isInside);
    } catch (_) {}

    notifyListeners();
  }

  /// Menjalankan notifikasi lokal otomatis saat status ENTER dengan proteksi Anti-Spam
  Future<void> _triggerEnterNotification() async {
    final now = DateTime.now();

    // Cek cooldown anti-spam agar tidak muncul berulang saat sinyal GPS sedikit bergeser
    if (_lastNotificationTime != null) {
      final diff = now.difference(_lastNotificationTime!).inMinutes;
      if (diff < _notificationCooldownMinutes) {
        debugPrint('Geofence notification ignored: within cooldown ($diff min < $_notificationCooldownMinutes min)');
        return;
      }
    }

    _lastNotificationTime = now;

    // Tampilkan notifikasi pop-up heads-up langsung
    await NotificationService.instance.showGeofenceNotification(
      title: 'Smart Reminder Perpustakaan',
      body: 'Kamu berada di dekat perpustakaan! Jangan lupa cek jadwal pengembalian atau peminjaman bukumu.',
    );

    debugPrint('Geofence ENTER notification triggered successfully!');
  }

  @override
  void dispose() {
    stopGeofencing();
    super.dispose();
  }
}
