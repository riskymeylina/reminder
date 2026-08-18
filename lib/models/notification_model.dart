enum NotificationType { reminder, peminjaman }

class NotificationModel {
  final String id;
  final String title;
  final String message;
  final DateTime timestamp;
  final NotificationType type;
  bool isRead;
  final String? iconData;

  NotificationModel({
    required this.id,
    required this.title,
    required this.message,
    required this.timestamp,
    required this.type,
    this.isRead = false,
    this.iconData,
  });

  factory NotificationModel.fromJson(Map<String, dynamic> json) {
    NotificationType typeVal;
    final t = (json['type'] ?? '').toString().toLowerCase();
    if (t == 'reminder') {
      typeVal = NotificationType.reminder;
    } else {
      typeVal = NotificationType.peminjaman;
    }

    return NotificationModel(
      id: json['id'] ?? '',
      title: json['title'] ?? '',
      message: json['message'] ?? '',
      timestamp: DateTime.parse(json['createdAt'] ?? DateTime.now().toIso8601String()),
      type: typeVal,
      isRead: json['isRead'] ?? false,
      iconData: json['iconData'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'message': message,
      'createdAt': timestamp.toIso8601String(),
      'type': type == NotificationType.reminder ? 'reminder' : 'peminjaman',
      'isRead': isRead,
      'iconData': iconData,
    };
  }

  String get typeLabel {
    switch (type) {
      case NotificationType.reminder:
        return 'Pengingat';
      case NotificationType.peminjaman:
        return 'Peminjaman';
    }
  }
}

// Mock Data Khusus Peminjaman & Pengingat Perpustakaan (Tanpa Ikon AI)
class NotificationData {
  static List<NotificationModel> sampleNotifications = [
    NotificationModel(
      id: 'n1',
      title: 'Jatuh Tempo Besok',
      message: 'Buku "Laskar Pelangi" harus dikembalikan besok sebelum pkl 17.00 WIB.',
      timestamp: DateTime.now().subtract(const Duration(minutes: 30)),
      type: NotificationType.reminder,
      isRead: false,
    ),
    NotificationModel(
      id: 'n2',
      title: 'Peminjaman Berhasil',
      message: 'Anda berhasil meminjam buku "Atomic Habits". Batas pengembalian 7 hari ke depan.',
      timestamp: DateTime.now().subtract(const Duration(hours: 1)),
      type: NotificationType.peminjaman,
      isRead: false,
    ),
    NotificationModel(
      id: 'n3',
      title: 'Buku Siap Diambil di Sirkulasi',
      message: '"Bumi Manusia" yang Anda minta telah disiapkan petugas. Silakan ambil di meja sirkulasi.',
      timestamp: DateTime.now().subtract(const Duration(hours: 3)),
      type: NotificationType.peminjaman,
      isRead: false,
    ),
    NotificationModel(
      id: 'n4',
      title: 'Pengembalian Berhasil',
      message: 'Buku "Sapiens" telah berhasil dikembalikan ke perpustakaan. Terima kasih telah membaca!',
      timestamp: DateTime.now().subtract(const Duration(days: 1)),
      type: NotificationType.peminjaman,
      isRead: true,
    ),
    NotificationModel(
      id: 'n5',
      title: 'Pengingat H-3 Pengembalian',
      message: 'Buku "Filosofi Teras" akan jatuh tempo dalam 3 hari lagi. Siapkan bukumu ya!',
      timestamp: DateTime.now().subtract(const Duration(days: 2)),
      type: NotificationType.reminder,
      isRead: true,
    ),
  ];
}
