import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../models/notification_model.dart';
import 'dart:convert';
import '../../core/services/api_service.dart';
import '../../core/services/permission_service.dart';

// ─── Colour palette (navy theme consistency) ─────────────────────────────────
const _navy       = Color(0xFF1A2B5E);
const _white      = Color(0xFFFFFFFF);
const _bgGrey     = Color(0xFFF4F6FB);
const _cardGrey   = Color(0xFFECF0F8);
const _textDark   = Color(0xFF0E1B40);
const _textMid    = Color(0xFF4A5679);
const _textLight  = Color(0xFF9BA4BE);
const _redBadge   = Color(0xFFE53935);
const _greenOk    = Color(0xFF10B981);
const _blueTag    = Color(0xFFE3F2FD);
const _blueText   = Color(0xFF1E88E5);

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  List<NotificationModel> _notifications = [];
  bool _isLoading = false;
  String _selectedTab = 'Semua';
  final List<String> _tabs = ['Semua', 'Peminjaman', 'Pengingat'];
  bool _isPermissionGranted = true;

  @override
  void initState() {
    super.initState();
    _fetchNotifications();
    _checkNotificationPermission();
  }

  Future<void> _checkNotificationPermission() async {
    final granted = await PermissionService.instance.isNotificationPermissionGranted();
    if (mounted) {
      setState(() => _isPermissionGranted = granted);
    }
  }

  Future<void> _requestNotificationPermission() async {
    final granted = await PermissionService.instance.requestNotificationPermission();
    if (mounted) {
      setState(() => _isPermissionGranted = granted);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            granted ? 'Izin notifikasi berhasil diaktifkan!' : 'Izin notifikasi belum diberikan.',
            style: GoogleFonts.poppins(color: Colors.white, fontWeight: FontWeight.w500),
          ),
          backgroundColor: granted ? _greenOk : _redBadge,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      );
    }
  }

  Future<void> _fetchNotifications() async {
    setState(() => _isLoading = true);
    try {
      final response = await ApiService.get('/notifications');
      if (response.statusCode == 200) {
        final List<dynamic> data = jsonDecode(response.body);
        setState(() {
          _notifications = data.map((json) => NotificationModel.fromJson(json)).toList();
        });
      } else {
        setState(() {
          _notifications = List.from(NotificationData.sampleNotifications);
        });
      }
    } catch (e) {
      debugPrint('Error loading notifications: $e');
      setState(() {
        _notifications = List.from(NotificationData.sampleNotifications);
      });
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  List<NotificationModel> get _filteredList {
    if (_selectedTab == 'Semua') return _notifications;
    return _notifications.where((n) => n.typeLabel == _selectedTab).toList();
  }

  void _markAsRead(int index) async {
    final item = _filteredList[index];
    if (item.isRead) return;

    try {
      final response = await ApiService.put('/notifications/${item.id}/read', {});
      if (response.statusCode == 200) {
        setState(() {
          item.isRead = true;
        });
      }
    } catch (e) {
      debugPrint('Error marking notification as read: $e');
      setState(() {
        item.isRead = true;
      });
    }
  }

  void _deleteNotification(int index) {
    final item = _filteredList[index];
    setState(() {
      _notifications.removeWhere((n) => n.id == item.id);
    });
  }

  @override
  Widget build(BuildContext context) {
    final list = _filteredList;

    return Scaffold(
      backgroundColor: _bgGrey,
      body: Column(
        children: [
          // Header tanpa subtitle
          _buildCurvedHeader(context),

          // Banner Perizinan & Uji Coba Notifikasi Pop-up
          _buildPermissionAndTestBanner(),

          // Filter Tab
          _buildTabsRow(),
          const SizedBox(height: 8),

          // Daftar Notifikasi
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator(color: _navy))
                : (list.isEmpty
                    ? _buildEmptyState()
                    : ListView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                        physics: const BouncingScrollPhysics(),
                        itemCount: list.length,
                        itemBuilder: (context, index) {
                          final item = list[index];
                          return Dismissible(
                            key: Key(item.id),
                            direction: DismissDirection.endToStart,
                            background: Container(
                              alignment: Alignment.centerRight,
                              padding: const EdgeInsets.only(right: 20),
                              decoration: BoxDecoration(
                                color: _redBadge,
                                borderRadius: BorderRadius.circular(18),
                              ),
                              child: const Icon(Icons.delete_outline_rounded, color: _white, size: 26),
                            ),
                            onDismissed: (_) => _deleteNotification(index),
                            child: _buildNotificationCard(index, item),
                          );
                        },
                      )),
          ),
        ],
      ),
    );
  }

  // ─── Floating Curved Header (Tanpa Teks Subtitle) ─────────────────────────
  Widget _buildCurvedHeader(BuildContext context) {
    final top = MediaQuery.of(context).padding.top;
    return Container(
      margin: EdgeInsets.fromLTRB(16, top + 10, 16, 8),
      decoration: BoxDecoration(
        color: _navy,
        borderRadius: BorderRadius.circular(20),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        children: [
          IconButton(
            onPressed: () => Navigator.pop(context),
            icon: const Icon(Icons.arrow_back_ios_rounded, color: _white, size: 20),
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(),
          ),
          const SizedBox(width: 12),
          Text(
            'Notifikasi',
            style: GoogleFonts.poppins(
              fontSize: 17,
              fontWeight: FontWeight.w700,
              color: _white,
            ),
          ),
        ],
      ).animate().fadeIn(duration: 450.ms).slideY(begin: -0.05),
    );
  }

  // ─── Banner Izin & Tes Notifikasi Pop-up (Tombol Switch Geser ON/OFF) ────
  Widget _buildPermissionAndTestBanner() {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 4, 16, 8),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: _white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: [
          BoxShadow(
            color: _navy.withValues(alpha: 0.04),
            blurRadius: 12,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: (_isPermissionGranted ? _navy : _textLight).withValues(alpha: 0.10),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  _isPermissionGranted ? Icons.notifications_active_rounded : Icons.notifications_off_rounded,
                  color: _isPermissionGranted ? _navy : _textMid,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Izin Notifikasi Pop-up',
                      style: GoogleFonts.poppins(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: _textDark,
                      ),
                    ),
                    Text(
                      _isPermissionGranted
                          ? 'Notifikasi aktif untuk pengingat & pinjaman'
                          : 'Notifikasi sedang dinonaktifkan',
                      style: GoogleFonts.poppins(
                        fontSize: 11,
                        color: _textMid,
                      ),
                    ),
                  ],
                ),
              ),
              // Tombol Switch Geser (ON / OFF)
              Transform.scale(
                scale: 0.88,
                child: Switch.adaptive(
                  value: _isPermissionGranted,
                  activeThumbColor: _white,
                  activeTrackColor: _navy,
                  inactiveThumbColor: _white,
                  inactiveTrackColor: const Color(0xFFCBD5E1),
                  onChanged: (val) async {
                    if (val) {
                      await _requestNotificationPermission();
                    } else {
                      setState(() => _isPermissionGranted = false);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            'Notifikasi pop-up dinonaktifkan',
                            style: GoogleFonts.poppins(color: Colors.white, fontWeight: FontWeight.w500),
                          ),
                          backgroundColor: _textMid,
                          behavior: SnackBarBehavior.floating,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          duration: const Duration(seconds: 1),
                        ),
                      );
                    }
                  },
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ─── Tabs selector ───────────────────────────────────────────────────────
  Widget _buildTabsRow() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
      child: Row(
        children: _tabs.map((tab) {
          final isSelected = _selectedTab == tab;
          return GestureDetector(
            onTap: () => setState(() => _selectedTab = tab),
            child: Container(
              margin: const EdgeInsets.only(right: 8),
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
              decoration: BoxDecoration(
                color: isSelected ? _navy : _white,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: isSelected ? _navy : _cardGrey),
              ),
              child: Text(
                tab,
                style: GoogleFonts.poppins(
                  color: isSelected ? _white : _textMid,
                  fontSize: 12,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildNotificationCard(int index, NotificationModel item) {
    Color tagBg = const Color(0xFFE0F2FE);
    Color tagText = const Color(0xFF0284C7);
    IconData icon = Icons.info_outline_rounded;

    if (item.type == NotificationType.reminder) {
      tagBg = _redBadge.withValues(alpha: 0.10);
      tagText = _redBadge;
      icon = Icons.alarm_rounded;
    } else {
      tagBg = _blueTag;
      tagText = _blueText;
      icon = Icons.menu_book_rounded;
    }

    return GestureDetector(
      onTap: () => _markAsRead(index),
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: item.isRead ? _white : _navy.withValues(alpha: 0.03),
          borderRadius: BorderRadius.circular(18),
          border: item.isRead
              ? null
              : Border.all(color: _navy.withValues(alpha: 0.15), width: 1.5),
          boxShadow: [
            BoxShadow(
              color: _navy.withValues(alpha: 0.04),
              blurRadius: 10,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: tagBg,
                shape: BoxShape.circle,
              ),
              child: Icon(
                icon,
                color: tagText,
                size: 20,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: tagBg,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          item.typeLabel,
                          style: GoogleFonts.poppins(
                            color: tagText,
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      Text(
                        _formatTimestamp(item.timestamp),
                        style: GoogleFonts.poppins(
                          color: _textLight,
                          fontSize: 10.5,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    item.title,
                    style: GoogleFonts.poppins(
                      fontWeight: item.isRead ? FontWeight.w600 : FontWeight.w700,
                      fontSize: 13.5,
                      color: _textDark,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    item.message,
                    style: GoogleFonts.poppins(
                      color: _textMid,
                      fontSize: 12,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _formatTimestamp(DateTime time) {
    final now = DateTime.now();
    final diff = now.difference(time);

    if (diff.inMinutes < 60) {
      return '${diff.inMinutes} mnt lalu';
    } else if (diff.inHours < 24) {
      return '${diff.inHours} jam lalu';
    } else if (diff.inDays < 7) {
      return '${diff.inDays} hari lalu';
    } else {
      return '${time.day}/${time.month}/${time.year}';
    }
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.notifications_off_outlined,
            size: 64,
            color: _textLight.withValues(alpha: 0.5),
          ),
          const SizedBox(height: 16),
          Text(
            'Tidak ada notifikasi',
            style: GoogleFonts.poppins(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: _textMid,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Semua pemberitahuan dan pengingat akan muncul di sini',
            style: GoogleFonts.poppins(
              fontSize: 12,
              color: _textLight,
            ),
          ),
        ],
      ),
    );
  }
}
