import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import '../../core/routes/app_routes.dart';
import '../../models/user_model.dart';
import '../../models/reminder_model.dart';
import '../../models/book_model.dart';
import '../../models/book_detail_arguments.dart';
import '../borrowing/borrowing_screen.dart';
import '../return/return_screen.dart';
import '../wishlist/wishlist_screen.dart';

import 'dart:convert';
import '../../core/services/api_service.dart';
import '../../core/services/permission_service.dart';
import '../../core/services/geofence_service.dart';
import '../../core/controllers/reminder_controller.dart';

// ─────────────────────────────────────────────────────────────────────────────
// Navy / White / Grey colour palette
// ─────────────────────────────────────────────────────────────────────────────
const _navy      = Color(0xFF1A2B5E);
const _navyLight = Color(0xFF2E4080);
const _white     = Color(0xFFFFFFFF);
const _bgGrey    = Color(0xFFF4F6FB);
const _cardGrey  = Color(0xFFECF0F8);
const _textDark  = Color(0xFF0E1B40);
const _textMid   = Color(0xFF4A5679);
const _textLight = Color(0xFF9BA4BE);
const _accent    = Color(0xFF4C6FFF);
const _redBadge  = Color(0xFFE53935);

// ─────────────────────────────────────────────────────────────────────────────
// Dashboard Screen
// ─────────────────────────────────────────────────────────────────────────────
class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  int _currentIndex = 0;
  UserModel _user = UserModel.currentUser;

  @override
  void initState() {
    super.initState();
    _loadUserProfile();
    _initPermissionsAndServices();
  }

  Future<void> _initPermissionsAndServices() async {
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      // 1. Jalankan alur perizinan (Notifikasi -> Lokasi Foreground -> Lokasi Background)
      await PermissionService.instance.requestAllAppPermissions(context);
      
      // 2. Aktifkan geofence otomatis jika izin telah diberikan
      await GeofenceService().startGeofencing();

      // 3. Evaluasi reminder pengembalian/peminjaman dari backend
      await ReminderController.instance.syncAndEvaluateRemindersFromApi();
    });
  }

  Future<void> _loadUserProfile() async {
    try {
      final response = await ApiService.get('/auth/profile');
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        setState(() {
          _user = UserModel.fromJson(data);
        });
      }
    } catch (e) {
      debugPrint('Error loading user profile: $e');
    }
  }

  void _onNavTap(int index) {
    ScaffoldMessenger.of(context).clearSnackBars();
    setState(() => _currentIndex = index);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bgGrey,
      bottomNavigationBar: _NavyBottomNav(
        currentIndex: _currentIndex,
        onTap: _onNavTap,
      ),
      body: _buildCurrentPage(),
    );
  }

  Widget _buildCurrentPage() {
    switch (_currentIndex) {
      case 0:
        return _HomeTab(
          user: _user,
          onRefreshReminders: () {
            setState(() {});
          },
        );
      case 1:
        return BorrowingScreen(onBackToHome: () => _onNavTap(0));
      case 2:
        return WishlistScreen(onBackToHome: () => _onNavTap(0));
      case 3:
        return ReturnScreen(onBackToHome: () => _onNavTap(0));
      case 4:
        return _ProfileTab(user: _user);
      default:
        return _HomeTab(
          user: _user,
          onRefreshReminders: () {
            setState(() {});
          },
        );
    }
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Home Tab  (StatefulWidget — inline book search)
// ─────────────────────────────────────────────────────────────────────────────
class _HomeTab extends StatefulWidget {
  final UserModel user;
  final VoidCallback onRefreshReminders;
  const _HomeTab({
    required this.user,
    required this.onRefreshReminders,
  });

  @override
  State<_HomeTab> createState() => _HomeTabState();
}

class _HomeTabState extends State<_HomeTab> {
  final _searchCtrl = TextEditingController();
  String _searchQuery = '';
  List<dynamic> _allBooks = [];
  bool _booksLoading = false;

  String get _greeting {
    final h = DateTime.now().hour;
    if (h < 12) return 'Selamat Pagi,';
    if (h < 17) return 'Selamat Siang,';
    return 'Selamat Malam,';
  }

  @override
  void initState() {
    super.initState();
    _fetchBooks();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _fetchBooks() async {
    setState(() => _booksLoading = true);
    try {
      final response = await ApiService.get('/books');
      if (response.statusCode == 200) {
        final List<dynamic> data = jsonDecode(response.body);
        if (mounted) setState(() => _allBooks = data);
      }
    } catch (e) {
      debugPrint('Error loading books: $e');
    } finally {
      if (mounted) setState(() => _booksLoading = false);
    }
  }

  List<dynamic> get _filteredBooks {
    if (_searchQuery.isEmpty) return _allBooks;
    final q = _searchQuery.toLowerCase();
    return _allBooks.where((b) {
      final title  = (b['judul']   ?? b['title']  ?? '').toString().toLowerCase();
      final author = (b['penulis'] ?? b['author'] ?? '').toString().toLowerCase();
      return title.contains(q) || author.contains(q);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    return CustomScrollView(
      physics: const BouncingScrollPhysics(),
      slivers: [
        SliverToBoxAdapter(child: _buildTopBar(context)),
        SliverToBoxAdapter(child: _buildHeroBanner(context)),
        SliverToBoxAdapter(child: _buildQuickActions(context)),
        SliverToBoxAdapter(child: _buildReminderSection(context)),
        SliverToBoxAdapter(child: _buildBookSearchHeader(context)),
        SliverToBoxAdapter(child: _buildBookSearchBar(context)),
        _buildBookResults(context),
        const SliverToBoxAdapter(child: SizedBox(height: 32)),
      ],
    );
  }


  Widget _buildTopBar(BuildContext context) {
    final top = MediaQuery.of(context).padding.top;
    return Container(
      color: _bgGrey,
      padding: EdgeInsets.fromLTRB(20, top + 14, 20, 10),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              RichText(
                text: TextSpan(
                  children: [
                    TextSpan(
                      text: 'Smart ',
                      style: GoogleFonts.poppins(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: _textDark,
                      ),
                    ),
                    TextSpan(
                      text: 'Reminder',
                      style: GoogleFonts.poppins(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: _navy,
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                'Perpustakaan',
                style: GoogleFonts.poppins(
                  fontSize: 11,
                  color: _textLight,
                  fontWeight: FontWeight.w400,
                ),
              ),
            ],
          ).animate().fadeIn(duration: 400.ms).slideX(begin: -0.1),
          GestureDetector(
            onTap: () => Navigator.pushNamed(context, AppRoutes.notifications),
            child: Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: _white,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: _navy.withValues(alpha: 0.12),
                    blurRadius: 10,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: const Icon(Icons.notifications_outlined,
                  color: _textDark, size: 22),
            ),
          ).animate(delay: 100.ms).fadeIn(duration: 400.ms),
        ],
      ),
    );
  }

  Widget _buildHeroBanner(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      height: 140,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF0F1C3F),
            Color(0xFF1A2B5E),
          ],
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF1A2B5E).withValues(alpha: 0.15),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Stack(
        children: [
          // Background decorative circle
          Positioned(
            top: -20,
            left: -20,
            child: Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: _white.withValues(alpha: 0.04),
              ),
            ),
          ),
          // Blended illustration image on the right side
          Positioned(
            right: 0,
            bottom: 0,
            top: 0,
            width: 145,
            child: ClipRRect(
              borderRadius: const BorderRadius.horizontal(
                  right: Radius.circular(20)),
              child: ShaderMask(
                shaderCallback: (rect) {
                  return const LinearGradient(
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                    colors: [Colors.transparent, Colors.white],
                    stops: [0.0, 0.4],
                  ).createShader(rect);
                },
                blendMode: BlendMode.dstIn,
                child: Image.asset(
                  'assets/ilustrasi.png',
                  fit: BoxFit.cover,
                  alignment: Alignment.centerLeft,
                  errorBuilder: (context, error, stackTrace) {
                    return Container(
                      color: _white.withValues(alpha: 0.05),
                      child: const Icon(Icons.image_not_supported_rounded,
                          color: Colors.white30, size: 30),
                    );
                  },
                ),
              ),
            ),
          ),
          // Text content on the left side
          Positioned(
            left: 20,
            top: 16,
            right: 140,
            bottom: 16,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  _greeting,
                  style: GoogleFonts.poppins(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    color: _white.withValues(alpha: 0.6),
                    letterSpacing: 1.1,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${widget.user.name}! 👋',
                  style: GoogleFonts.poppins(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: _white,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Temukan buku referensi terbaikmu dan kelola jadwal peminjaman secara praktis.',
                  style: GoogleFonts.poppins(
                    fontSize: 10.5,
                    color: _white.withValues(alpha: 0.8),
                    height: 1.35,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    ).animate().fadeIn(duration: 400.ms).slideY(begin: 0.05);
  }

  Widget _buildQuickActions(BuildContext context) {
    final actions = [
      _QA(
        icon: Icons.event_note_rounded,
        label: 'Jadwal &\nLokasi',
        route: AppRoutes.location,
        gradientColors: [_navy, _navyLight],
      ),
      _QA(
        icon: Icons.alarm_on_rounded,
        label: 'Pengingat\nCerdas',
        route: AppRoutes.reminder,
        gradientColors: [_navyLight, _navy],
      ),
    ];
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      child: Row(
        children: actions.asMap().entries.map((e) {
          final i = e.key;
          final a = e.value;
          return Expanded(
            child: GestureDetector(
              onTap: () async {
                await Navigator.pushNamed(
                  context,
                  a.route,
                  arguments: a.route == AppRoutes.reminder ? 'Cerdas' : null,
                );
                if (a.route == AppRoutes.reminder) {
                  widget.onRefreshReminders();
                }
              },
              child: Container(
                margin: EdgeInsets.only(
                  left: i == 0 ? 0 : 8,
                  right: i == actions.length - 1 ? 0 : 8,
                ),
                padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 14),
                decoration: BoxDecoration(
                  color: _white,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: a.gradientColors[0].withValues(alpha: 0.18),
                      blurRadius: 16,
                      offset: const Offset(0, 6),
                    ),
                    BoxShadow(
                      color: _navy.withValues(alpha: 0.05),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: a.gradientColors,
                        ),
                        borderRadius: BorderRadius.circular(13),
                        boxShadow: [
                          BoxShadow(
                            color: a.gradientColors[0].withValues(alpha: 0.35),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Icon(a.icon, color: _white, size: 20),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        a.label,
                        style: GoogleFonts.poppins(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: _textMid,
                          height: 1.35,
                        ),
                      ),
                    ),
                    const Icon(Icons.chevron_right_rounded, color: _textLight, size: 16),
                  ],
                ),
              ),
            ).animate(delay: (i * 80).ms).fadeIn(duration: 350.ms).scale(
                  begin: const Offset(0.92, 0.92),
                  duration: 350.ms,
                  curve: Curves.easeOut,
                ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildReminderSection(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 0),
      child: _ReminderCarousel(
        key: UniqueKey(),
        onTap: () async {
          await Navigator.pushNamed(
            context,
            AppRoutes.reminder,
            arguments: 'Cerdas',
          );
          widget.onRefreshReminders();
        },
      ).animate(delay: 200.ms).fadeIn(duration: 450.ms).slideY(begin: 0.08),
    );
  }

  // ── Inline Book Search ────────────────────────────────────────────────────
  Widget _buildBookSearchHeader(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 24, 16, 0),
      child: Row(
        children: [
          Container(
            width: 32, height: 32,
            decoration: BoxDecoration(
              color: _navy,
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(Icons.menu_book_rounded, color: _white, size: 16),
          ),
          const SizedBox(width: 10),
          Text(
            'Cari Buku',
            style: GoogleFonts.poppins(
              fontSize: 14.5,
              fontWeight: FontWeight.w700,
              color: _textDark,
            ),
          ),
          const Spacer(),
          if (_allBooks.isNotEmpty)
            Text(
              '${_filteredBooks.length} buku',
              style: GoogleFonts.poppins(fontSize: 11, color: _textLight),
            ),
        ],
      ).animate(delay: 280.ms).fadeIn(duration: 400.ms),
    );
  }

  Widget _buildBookSearchBar(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
      child: Container(
        decoration: BoxDecoration(
          color: _white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: _navy.withValues(alpha: 0.08),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: TextField(
          controller: _searchCtrl,
          onChanged: (v) => setState(() => _searchQuery = v),
          style: GoogleFonts.poppins(fontSize: 13, color: _textDark),
          decoration: InputDecoration(
            hintText: 'Judul atau nama penulis...',
            hintStyle: GoogleFonts.poppins(fontSize: 13, color: _textLight),
            prefixIcon: const Icon(Icons.search_rounded, color: _navy, size: 20),
            suffixIcon: _searchQuery.isNotEmpty
                ? GestureDetector(
                    onTap: () {
                      _searchCtrl.clear();
                      setState(() => _searchQuery = '');
                    },
                    child: const Icon(Icons.close_rounded, color: _textLight, size: 18),
                  )
                : null,
            border: InputBorder.none,
            enabledBorder: InputBorder.none,
            focusedBorder: InputBorder.none,
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          ),
        ),
      ).animate(delay: 320.ms).fadeIn(duration: 400.ms),
    );
  }

  Widget _buildBookResults(BuildContext context) {
    if (_booksLoading) {
      return SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 24),
          child: Center(
            child: SizedBox(
              width: 24, height: 24,
              child: CircularProgressIndicator(strokeWidth: 2, color: _navy),
            ),
          ),
        ),
      );
    }
    final books = _filteredBooks;
    if (books.isEmpty) {
      return SliverToBoxAdapter(
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          padding: const EdgeInsets.symmetric(vertical: 28),
          decoration: BoxDecoration(
            color: _white,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            children: [
              const Icon(Icons.search_off_rounded, size: 36, color: _textLight),
              const SizedBox(height: 8),
              Text(
                _searchQuery.isEmpty ? 'Tidak ada buku tersedia' : 'Buku tidak ditemukan',
                style: GoogleFonts.poppins(fontSize: 12.5, color: _textMid),
              ),
            ],
          ),
        ),
      );
    }
    return SliverPadding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      sliver: SliverGrid(
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          childAspectRatio: 0.70,
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
        ),
        delegate: SliverChildBuilderDelegate(
          (context, index) {
            final b = books[index];
            final title  = (b['judul']   ?? b['title']   ?? 'Tanpa Judul').toString();
            final author = (b['penulis'] ?? b['author']  ?? '').toString();
            final genre  = (b['genre']   ?? b['kategori'] ?? '').toString();
            final cover  = (b['coverUrl'] ?? b['cover']  ?? '').toString();
            return GestureDetector(
              onTap: () async {
                final bookModel = BookModel.fromJson(
                  Map<String, dynamic>.from(b as Map),
                );
                final result = await Navigator.pushNamed(
                  context,
                  AppRoutes.bookDetail,
                  arguments: BookDetailArguments(
                    book: bookModel,
                    origin: BookDetailOrigin.home,
                  ),
                );
                if (result == true) {
                  _fetchBooks();
                }
              },
              child: Container(
                decoration: BoxDecoration(
                  color: _white,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: _navy.withValues(alpha: 0.07),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ClipRRect(
                      borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
                      child: AspectRatio(
                        aspectRatio: 1.05,
                        child: cover.isNotEmpty
                            ? Image.network(
                                cover,
                                fit: BoxFit.cover,
                                errorBuilder: (_, __, ___) => _bookCoverPlaceholder(title),
                                loadingBuilder: (_, child, loadingProgress) {
                                  if (loadingProgress == null) return child;
                                  return _bookCoverPlaceholder(title);
                                },
                              )
                            : _bookCoverPlaceholder(title),
                      ),
                    ),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(title,
                              maxLines: 2, overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.poppins(
                                fontSize: 11, fontWeight: FontWeight.w700,
                                color: _textDark, height: 1.3)),
                            const SizedBox(height: 3),
                            Text(author,
                              maxLines: 1, overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.poppins(fontSize: 9.5, color: _textMid)),
                            const Spacer(),
                            if (genre.isNotEmpty)
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                                decoration: BoxDecoration(
                                  color: _navy.withValues(alpha: 0.08),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(genre,
                                  style: GoogleFonts.poppins(
                                    fontSize: 8.5, fontWeight: FontWeight.w600,
                                    color: _navy)),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ).animate(delay: (index * 40).ms).fadeIn(duration: 300.ms).scale(
                    begin: const Offset(0.92, 0.92),
                    duration: 300.ms, curve: Curves.easeOut),
            );
          },
          childCount: books.length,
        ),
      ),
    );
  }

  Widget _bookCoverPlaceholder(String title) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [_navy, _navyLight],
        ),
      ),
      child: Center(
        child: Text(
          title.isNotEmpty ? title[0].toUpperCase() : '?',
          style: GoogleFonts.poppins(
            fontSize: 28, fontWeight: FontWeight.w800, color: _white),
        ),
      ),
    );
  }
}





class _QA {
  final IconData icon;
  final String label, route;
  final List<Color> gradientColors;
  const _QA({
    required this.icon,
    required this.label,
    required this.route,
    this.gradientColors = const [Color(0xFF1A2B5E), Color(0xFF2E4080)],
  });
}


// ─────────────────────────────────────────────────────────────────────────────
// Summary Item
// ─────────────────────────────────────────────────────────────────────────────
class _SummaryItem extends StatelessWidget {
  final String value, label;
  final IconData icon;
  final Color color;
  const _SummaryItem({required this.value, required this.label, required this.icon, required this.color});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Icon(icon, color: color, size: 22),
        const SizedBox(height: 6),
        Text(value, style: GoogleFonts.poppins(fontSize: 20, fontWeight: FontWeight.w800, color: _textDark)),
        Text(label, style: GoogleFonts.poppins(fontSize: 10, color: _textLight, fontWeight: FontWeight.w500)),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Reminder Carousel
// ─────────────────────────────────────────────────────────────────────────────
class _ReminderCarousel extends StatefulWidget {
  final VoidCallback onTap;
  const _ReminderCarousel({super.key, required this.onTap});

  @override
  State<_ReminderCarousel> createState() => _ReminderCarouselState();
}

class _ReminderCarouselState extends State<_ReminderCarousel> {
  int _page = 0;
  final _ctrl = PageController();
  List<ReminderModel>? _reminders = [];
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _fetchReminders();
  }

  Future<void> _fetchReminders() async {
    if (!mounted) return;
    setState(() => _isLoading = true);
    try {
      final response = await ApiService.get('/reminders');
      if (response.statusCode == 200) {
        final List<dynamic> data = jsonDecode(response.body);
        final parsed = data.map((json) => ReminderModel.fromJson(json)).toList();
        
        // Filter active reminders that are overdue or due within 3 days
        final now = DateTime.now();
        final todayDate = DateTime(now.year, now.month, now.day);
        final activeReminders = parsed.where((r) {
          if (!r.isActive) return false;
          final targetDate = DateTime(r.dateTime.year, r.dateTime.month, r.dateTime.day);
          final diff = targetDate.difference(todayDate).inDays;
          return diff <= 3;
        }).toList();

        if (mounted) {
          setState(() {
            _reminders = activeReminders;
          });
        }
      }
    } catch (e) {
      debugPrint('Error fetching reminders for dashboard: $e');
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final remindersCount = _reminders?.length ?? 0;

    return Container(
      decoration: BoxDecoration(
        color: _white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [BoxShadow(color: _navy.withValues(alpha: 0.07), blurRadius: 14, offset: const Offset(0, 4))],
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
            child: Row(
              children: [
                Container(
                  width: 36, height: 36,
                  decoration: BoxDecoration(color: _cardGrey, borderRadius: BorderRadius.circular(10)),
                  child: const Icon(Icons.notifications_active_rounded, color: _navy, size: 18),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Pengingat Hari Ini', style: GoogleFonts.poppins(fontSize: 13, fontWeight: FontWeight.w700, color: _navy)),
                      RichText(text: TextSpan(children: [
                        TextSpan(text: 'Kamu memiliki ', style: GoogleFonts.poppins(fontSize: 11, color: _textMid)),
                        TextSpan(
                          text: '$remindersCount pengingat aktif', 
                          style: GoogleFonts.poppins(fontSize: 11, fontWeight: FontWeight.w700, color: _textDark),
                        ),
                      ])),
                    ],
                  ),
                ),
                GestureDetector(
                  onTap: widget.onTap,
                  child: Row(children: [
                    Text('Lihat Semua', style: GoogleFonts.poppins(fontSize: 11, color: _navy, fontWeight: FontWeight.w600)),
                    const Icon(Icons.chevron_right_rounded, color: _navy, size: 15),
                  ]),
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: _cardGrey),
          
          if (_isLoading)
            const SizedBox(
              height: 100,
              child: Center(
                child: SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(strokeWidth: 2, color: _navy),
                ),
              ),
            )
          else if (_reminders == null || _reminders!.isEmpty)
            Container(
              height: 100,
              padding: const EdgeInsets.symmetric(horizontal: 20),
              alignment: Alignment.center,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.check_circle_outline_rounded, color: Color(0xFF27AE60), size: 24),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Semua Aman!', 
                          style: GoogleFonts.poppins(fontSize: 12.5, fontWeight: FontWeight.w700, color: _textDark),
                        ),
                        Text(
                          'Tidak ada pengingat pengembalian buku hari ini.', 
                          style: GoogleFonts.poppins(fontSize: 11, color: _textMid),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            )
          else ...[
            SizedBox(
              height: 88,
              child: PageView.builder(
                controller: _ctrl,
                itemCount: remindersCount,
                onPageChanged: (i) => setState(() => _page = i),
                itemBuilder: (ctx, idx) {
                  final r = _reminders![idx];
                  
                  // Calculate days difference
                  final now = DateTime.now();
                  final todayDate = DateTime(now.year, now.month, now.day);
                  final targetDate = DateTime(r.dateTime.year, r.dateTime.month, r.dateTime.day);
                  final diff = targetDate.difference(todayDate).inDays;
                  
                  final bool isOverdue = diff < 0;
                  String subText = '';
                  if (diff == 0) {
                    subText = 'Batas pengembalian hari ini';
                  } else if (diff == 1) {
                    subText = 'Batas pengembalian besok';
                  } else if (diff > 1) {
                    subText = 'Kembali dalam $diff hari';
                  } else {
                    subText = 'Terlambat ${diff.abs()} hari';
                  }

                  final dateStr = DateFormat('dd MMMM yyyy', 'id_ID').format(r.dateTime);

                  // Dynamic icon based on category
                  IconData iconData = Icons.notifications_none_rounded;
                  if (r.category == ReminderCategory.pengembalian) {
                    iconData = Icons.menu_book_rounded;
                  } else if (r.category == ReminderCategory.pickup) {
                    iconData = Icons.shopping_bag_outlined;
                  } else if (r.category == ReminderCategory.info) {
                    iconData = Icons.info_outline_rounded;
                  }

                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    child: Row(
                      children: [
                        Container(
                          width: 42, height: 58,
                          decoration: BoxDecoration(
                            color: isOverdue ? _redBadge : _navy, 
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Center(child: Icon(iconData, color: _white, size: 18)),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                r.title, 
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.poppins(fontSize: 12.5, fontWeight: FontWeight.w700, color: _textDark),
                              ),
                              Text(
                                subText, 
                                style: GoogleFonts.poppins(
                                  fontSize: 11, 
                                  fontWeight: (isOverdue || diff == 0) ? FontWeight.w700 : FontWeight.w500,
                                  color: isOverdue ? _redBadge : (diff == 0 ? const Color(0xFFE65100) : _textMid),
                                ),
                              ),
                              Text(dateStr, style: GoogleFonts.poppins(fontSize: 10.5, color: _textLight)),
                            ],
                          ),
                        ),
                        if (isOverdue)
                          GestureDetector(
                            onTap: widget.onTap,
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                              decoration: BoxDecoration(color: _redBadge, borderRadius: BorderRadius.circular(20)),
                              child: Text('Terlambat', style: GoogleFonts.poppins(color: _white, fontSize: 9.5, fontWeight: FontWeight.w700)),
                            ),
                          ),
                      ],
                    ),
                  );
                },
              ),
            ),
            if (remindersCount > 1)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(remindersCount, (i) {
                    return AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      margin: const EdgeInsets.symmetric(horizontal: 3),
                      width: _page == i ? 16 : 6,
                      height: 6,
                      decoration: BoxDecoration(
                        color: _page == i ? _navy : _cardGrey,
                        borderRadius: BorderRadius.circular(3),
                      ),
                    );
                  }),
                ),
              ),
          ],
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Profile Tab
// ─────────────────────────────────────────────────────────────────────────────
class _ProfileTab extends StatefulWidget {
  final UserModel user;
  const _ProfileTab({required this.user});

  @override
  State<_ProfileTab> createState() => _ProfileTabState();
}

class _ProfileTabState extends State<_ProfileTab> {
  bool _isUploadingPhoto = false;
  final ImagePicker _picker = ImagePicker();

  // Opens only the photo picker – does NOT open full edit profile
  Future<void> _pickAndUploadPhoto() async {
    try {
      final XFile? image = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 300,
        maxHeight: 300,
        imageQuality: 80,
      );
      if (image == null) return;
      setState(() => _isUploadingPhoto = true);
      final bytes = await image.readAsBytes();
      final base64Str = base64Encode(bytes);
      final response = await ApiService.put('/auth/profile', {'fotoUrl': base64Str});
      if (mounted) {
        if (response.statusCode == 200) {
          final dashboard = context.findAncestorStateOfType<_DashboardScreenState>();
          dashboard?._loadUserProfile();
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(backgroundColor: _navy, content: Text('✅ Foto profil diperbarui!')),
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('❌ Gagal memperbarui foto.')),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('❌ Error: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isUploadingPhoto = false);
    }
  }

  // Opens the full edit profile screen
  void _navigateToEditProfile() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => EditProfileScreen(
          user: widget.user,
          onProfileUpdated: () {
            final dashboard = context.findAncestorStateOfType<_DashboardScreenState>();
            dashboard?._loadUserProfile();
          },
        ),
      ),
    );
  }

  void _showAboutDialog() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          'Tentang Aplikasi',
          style: GoogleFonts.poppins(fontSize: 16, fontWeight: FontWeight.w700, color: _textDark),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'SmartReminder Perpustakaan',
              style: GoogleFonts.poppins(fontSize: 13, fontWeight: FontWeight.w600, color: _navy),
            ),
            const SizedBox(height: 8),
            Text(
              'Aplikasi pengelolaan pinjaman buku dan pengingat jadwal jatuh tempo digital yang terintegrasi secara pintar.',
              style: GoogleFonts.poppins(fontSize: 12, color: _textMid, height: 1.4),
            ),
            const SizedBox(height: 12),
            Text(
              'Versi 1.0.0',
              style: GoogleFonts.poppins(fontSize: 10.5, color: _textLight),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('Tutup', style: GoogleFonts.poppins(color: _navy)),
          ),
        ],
      ),
    );
  }

  Widget _buildAvatarWidget(String base64Str, String initials) {
    if (base64Str.isNotEmpty) {
      try {
        final decoded = base64Decode(base64Str);
        return Image.memory(decoded, fit: BoxFit.cover);
      } catch (_) {}
    }
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [_navy, _navyLight],
        ),
      ),
      child: Center(
        child: Text(
          initials.isNotEmpty ? initials : '?',
          style: GoogleFonts.poppins(
            color: _white,
            fontSize: 30,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final String displayName  = widget.user.name.isNotEmpty  ? widget.user.name  : 'Pengguna';
    final String displayNim   = widget.user.nim.isNotEmpty   ? widget.user.nim   : '-';
    final String displayProdi = widget.user.prodi.isNotEmpty ? widget.user.prodi : 'Belum diatur';

    // Cream background + navy accent
    const Color creamBg     = Color(0xFFF5F0EB);
    const Color creamDarkBg = Color(0xFFEDE6DC);

    return Container(
      color: creamBg,
      child: Stack(
        children: [
          // ── Header Background ──────────────────────────────────────────
          Positioned(
            top: 0, left: 0, right: 0,
            height: 220,
            child: Stack(
              children: [
                Positioned.fill(
                  child: Image.asset(
                    'assets/profile_header_bg.jpg',
                    fit: BoxFit.cover,
                  ),
                ),
                Positioned.fill(
                  child: Container(
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.transparent,
                          Colors.transparent,
                          Color(0x80F5F0EB),
                          Color(0xFFF5F0EB),
                        ],
                        stops: [0.0, 0.5, 0.85, 1.0],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          
          // ── Main Content ───────────────────────────────────────────────
          SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            child: Column(
              children: [
                // ── Hero header – centered avatar / name / NIM / prodi ────────
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.fromLTRB(24, 64, 24, 28),
                  color: Colors.transparent, // Let background show through
                  child: Column(
                    children: [
                  // Avatar
                  GestureDetector(
                    onTap: _isUploadingPhoto ? null : _pickAndUploadPhoto,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        Container(
                          width: 108,
                          height: 108,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: creamDarkBg,
                            border: Border.all(color: _white, width: 4),
                            boxShadow: [
                              BoxShadow(
                                color: _navy.withValues(alpha: 0.15),
                                blurRadius: 18,
                                offset: const Offset(0, 6),
                              ),
                            ],
                          ),
                          child: ClipOval(
                            child: _isUploadingPhoto
                                ? Center(
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2.5,
                                      valueColor: AlwaysStoppedAnimation<Color>(_navy),
                                    ),
                                  )
                                : _buildAvatarWidget(widget.user.fotoUrl, widget.user.avatarInitials),
                          ),
                        ),
                        // Camera badge
                        Positioned(
                          right: 4,
                          bottom: 4,
                          child: Container(
                            padding: const EdgeInsets.all(6),
                            decoration: BoxDecoration(
                              color: _navy,
                              shape: BoxShape.circle,
                              border: Border.all(color: _white, width: 2),
                            ),
                            child: const Icon(Icons.camera_alt_rounded, color: _white, size: 13),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  // Name
                  Text(
                    displayName,
                    style: GoogleFonts.poppins(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: _textDark,
                    ),
                  ),
                  const SizedBox(height: 4),
                  // NIM
                  Text(
                    'NIM $displayNim',
                    style: GoogleFonts.poppins(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: _textMid,
                    ),
                  ),
                  const SizedBox(height: 8),
                  // Prodi badge
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                    decoration: BoxDecoration(
                      color: _navy.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.school_rounded, size: 12, color: _navy),
                        const SizedBox(width: 5),
                        Text(
                          displayProdi,
                          style: GoogleFonts.poppins(
                            fontSize: 11,
                            color: _navy,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // ── Menu card ─────────────────────────────────────────────────
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 0),
              child: Container(
                decoration: BoxDecoration(
                  color: _white,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: _navy.withValues(alpha: 0.07),
                      blurRadius: 20,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    _item(Icons.person_outline_rounded,     'Informasi Akun',     'Lihat dan kelola informasi pribadi', _navigateToEditProfile),
                    _item(Icons.history_rounded,            'Riwayat Peminjaman', 'Lihat buku yang pernah dipinjam', () {
                      Navigator.pushNamed(context, AppRoutes.history);
                    }),
                    _item(Icons.favorite_outline_rounded,   'Wishlist Buku',      'Daftar buku yang kamu sukai', () {
                      final dashboard = context.findAncestorStateOfType<_DashboardScreenState>();
                      dashboard?._onNavTap(2);
                    }),
                    _item(Icons.notifications_none_rounded, 'Notifikasi',         'Pengaturan notifikasi akun', () {
                      Navigator.pushNamed(context, AppRoutes.notifications);
                    }),
                    _item(Icons.info_outline_rounded,       'Tentang Aplikasi',   'Informasi tentang aplikasi', () => _showAboutDialog(), isLast: true),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 24),

            // ── Keluar button (centered, beige pill button) ────────────────
            Center(
              child: GestureDetector(
                onTap: () async {
                  await ApiService.clearToken();
                  if (mounted) {
                    Navigator.pushReplacementNamed(context, AppRoutes.login);
                  }
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 36, vertical: 12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEDE6DC), // Beige background
                    borderRadius: BorderRadius.circular(30),
                    boxShadow: [
                      BoxShadow(
                        color: _navy.withValues(alpha: 0.04),
                        blurRadius: 8,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.logout_rounded, color: _navy, size: 17),
                      const SizedBox(width: 8),
                      Text(
                        'Keluar',
                        style: GoogleFonts.poppins(
                          color: _navy,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            const SizedBox(height: 36),
          ],
        ),
      ),
    ],
  ),
).animate().fadeIn(duration: 350.ms);
  }

  Widget _item(IconData icon, String title, String subtitle, VoidCallback onTap, {bool isLast = false}) {
    return Column(
      children: [
        ListTile(
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
          leading: Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: const Color(0xFFF2ECE4),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: _navy, size: 20),
          ),
          title: Text(
            title,
            style: GoogleFonts.poppins(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: _textDark,
            ),
          ),
          subtitle: Text(
            subtitle,
            style: GoogleFonts.poppins(
              fontSize: 11,
              fontWeight: FontWeight.w400,
              color: _textMid,
            ),
          ),
          trailing: const Icon(Icons.chevron_right_rounded, color: _navy, size: 20),
          onTap: onTap,
        ),
        if (!isLast)
          const Divider(height: 1, indent: 72, endIndent: 16, color: Color(0xFFEBE3DB)),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Edit Profile Screen
// ─────────────────────────────────────────────────────────────────────────────
class EditProfileScreen extends StatefulWidget {
  final UserModel user;
  final VoidCallback onProfileUpdated;

  const EditProfileScreen({
    super.key,
    required this.user,
    required this.onProfileUpdated,
  });

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nameController;
  late TextEditingController _nimController;
  late TextEditingController _phoneController;
  late TextEditingController _emailController;
  late TextEditingController _addressController;
  late TextEditingController _passwordController;
  String _selectedProdi = 'Pilih Program Studi';
  String _base64Image = '';
  bool _isSaving = false;

  final ImagePicker _picker = ImagePicker();

  final List<String> _prodiOptions = [
    'Pilih Program Studi',
    'Informatika',
    'Sistem Informasi',
    'Teknik Komputer',
    'Sains Data',
    'Manajemen',
    'Akuntansi'
  ];

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.user.name);
    _nimController = TextEditingController(text: widget.user.nim);
    _phoneController = TextEditingController(text: widget.user.telepon);
    _emailController = TextEditingController(text: widget.user.email);
    _addressController = TextEditingController(text: widget.user.alamat);
    _passwordController = TextEditingController();
    _selectedProdi = widget.user.prodi.isNotEmpty && _prodiOptions.contains(widget.user.prodi)
        ? widget.user.prodi
        : 'Pilih Program Studi';
    _base64Image = widget.user.fotoUrl;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _nimController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _addressController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    try {
      final XFile? image = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 250,
        maxHeight: 250,
        imageQuality: 75,
      );
      if (image != null) {
        final bytes = await image.readAsBytes();
        setState(() {
          _base64Image = base64Encode(bytes);
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('❌ Gagal mengambil gambar: $e')),
        );
      }
    }
  }

  Future<void> _saveChanges() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSaving = true);

    try {
      final response = await ApiService.put('/auth/profile', {
        'name': _nameController.text.trim(),
        'nim': _nimController.text.trim(),
        'prodi': _selectedProdi == 'Pilih Program Studi' ? '' : _selectedProdi,
        'telepon': _phoneController.text.trim(),
        'email': _emailController.text.trim(),
        'alamat': _addressController.text.trim(),
        'fotoUrl': _base64Image,
        if (_passwordController.text.isNotEmpty) 'password': _passwordController.text.trim(),
      });

      if (response.statusCode == 200) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              backgroundColor: _navy,
              content: Text('✅ Profil berhasil diperbarui!'),
            ),
          );
          widget.onProfileUpdated();
          Navigator.pop(context);
        }
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('❌ Gagal menyimpan profil.')),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('❌ Terjadi kesalahan jaringan.')),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Widget _buildAvatarWidget() {
    if (_base64Image.isNotEmpty) {
      try {
        final decoded = base64Decode(_base64Image);
        return Image.memory(decoded, fit: BoxFit.cover);
      } catch (_) {}
    }
    return Container(
      color: _cardGrey,
      child: Center(
        child: Text(
          widget.user.avatarInitials,
          style: GoogleFonts.poppins(
            color: _navy,
            fontSize: 32,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F0EB), // Warm cream background
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: Padding(
          padding: const EdgeInsets.only(left: 12),
          child: Center(
            child: Container(
              width: 36,
              height: 36,
              decoration: const BoxDecoration(
                color: _white,
                shape: BoxShape.circle,
              ),
              child: IconButton(
                padding: EdgeInsets.zero,
                icon: const Icon(Icons.arrow_back_ios_new_rounded, color: _navy, size: 16),
                onPressed: () => Navigator.pop(context),
              ),
            ),
          ),
        ),
        title: Text(
          'Edit Profil',
          style: GoogleFonts.poppins(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: _white,
          ),
        ),
        centerTitle: true,
      ),
      body: Stack(
        children: [
          // ── Header Background ──────────────────────────────────────────
          Positioned(
            top: 0, left: 0, right: 0,
            height: 220,
            child: Stack(
              children: [
                Positioned.fill(
                  child: Image.asset(
                    'assets/profile_header_bg.jpg',
                    fit: BoxFit.cover,
                  ),
                ),
                Positioned.fill(
                  child: Container(
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.transparent,
                          Colors.transparent,
                          Color(0x80F5F0EB),
                          Color(0xFFF5F0EB),
                        ],
                        stops: [0.0, 0.5, 0.85, 1.0],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          
          // ── Main Content ───────────────────────────────────────────────
          SafeArea(
            child: _isSaving
                ? const Center(child: CircularProgressIndicator(valueColor: AlwaysStoppedAnimation<Color>(_navy)))
                : SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                    // Picture Picker Circle
                    Center(
                      child: GestureDetector(
                        onTap: _pickImage,
                        child: Stack(
                          children: [
                            Container(
                              width: 104,
                              height: 104,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: _white,
                                border: Border.all(color: _white, width: 3),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.05),
                                    blurRadius: 10,
                                    offset: const Offset(0, 4),
                                  ),
                                ],
                              ),
                              child: ClipOval(
                                child: _buildAvatarWidget(),
                              ),
                            ),
                            Positioned(
                              right: 2,
                              bottom: 2,
                              child: Container(
                                padding: const EdgeInsets.all(6),
                                decoration: const BoxDecoration(
                                  color: _navy,
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.camera_alt_rounded,
                                  color: _white,
                                  size: 14,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 32),
                    // Inputs
                    _buildFieldRow(
                      Icons.person_outline_rounded,
                      _inputField('Nama Lengkap', _nameController, (v) {
                        if (v == null || v.trim().isEmpty) return 'Nama tidak boleh kosong';
                        return null;
                      }),
                    ),
                    _buildFieldRow(
                      Icons.school_outlined,
                      _inputField('Nomor Induk Mahasiswa (NIM)', _nimController, (v) {
                        if (v == null || v.trim().isEmpty) return 'NIM tidak boleh kosong';
                        return null;
                      }),
                    ),
                    // Prodi Dropdown
                    _buildFieldRow(
                      Icons.book_outlined,
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Program Studi',
                            style: GoogleFonts.poppins(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: _navy,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF7F5F0),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: const Color(0xFFEDE6DC), width: 1.2),
                            ),
                            child: DropdownButtonHideUnderline(
                              child: DropdownButton<String>(
                                value: _prodiOptions.contains(_selectedProdi) ? _selectedProdi : 'Pilih Program Studi',
                                icon: const Icon(Icons.keyboard_arrow_down_rounded, color: _navy),
                                isExpanded: true,
                                style: GoogleFonts.poppins(color: _textDark, fontSize: 13, fontWeight: FontWeight.w500),
                                items: _prodiOptions.map((String val) {
                                  return DropdownMenuItem<String>(
                                    value: val,
                                    child: Text(val),
                                  );
                                }).toList(),
                                onChanged: (newVal) {
                                  if (newVal != null) {
                                    setState(() => _selectedProdi = newVal);
                                  }
                                },
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    _buildFieldRow(
                      Icons.phone_outlined,
                      _inputField('Nomor HP', _phoneController, null, keyboardType: TextInputType.phone),
                    ),
                    _buildFieldRow(
                      Icons.mail_outline_rounded,
                      _inputField('Email', _emailController, (v) {
                        if (v == null || v.trim().isEmpty) return 'Email tidak boleh kosong';
                        return null;
                      }, keyboardType: TextInputType.emailAddress),
                    ),
                    _buildFieldRow(
                      Icons.location_on_outlined,
                      _inputField('Alamat', _addressController, null),
                    ),
                    _buildFieldRow(
                      Icons.lock_outline_rounded,
                      _inputField('Password Baru (opsional)', _passwordController, null, obscureText: true),
                    ),
                    const SizedBox(height: 24),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _navy,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
                      ),
                      onPressed: _saveChanges,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.save_outlined, color: _white, size: 18),
                          const SizedBox(width: 8),
                          Text(
                            'Simpan Perubahan',
                            style: GoogleFonts.poppins(
                              color: _white,
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFieldRow(IconData icon, Widget field) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: const Color(0xFFF2ECE4),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: _navy, size: 18),
          ),
          const SizedBox(width: 14),
          Expanded(child: field),
        ],
      ),
    );
  }

  Widget _inputField(
    String label,
    TextEditingController controller,
    String? Function(String?)? validator, {
    TextInputType keyboardType = TextInputType.text,
    bool obscureText = false,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GoogleFonts.poppins(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: _navy,
          ),
        ),
        const SizedBox(height: 6),
        TextFormField(
          controller: controller,
          validator: validator,
          keyboardType: keyboardType,
          obscureText: obscureText,
          style: GoogleFonts.poppins(color: _textDark, fontSize: 13, fontWeight: FontWeight.w500),
          decoration: InputDecoration(
            filled: true,
            fillColor: const Color(0xFFF7F5F0),
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Color(0xFFEDE6DC), width: 1.2),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: _navy, width: 1.2),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Colors.redAccent, width: 1.2),
            ),
            focusedErrorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Colors.redAccent, width: 1.2),
            ),
          ),
        ),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Premium Modern Navigation Bar
// ─────────────────────────────────────────────────────────────────────────────
class _NavyBottomNav extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;
  const _NavyBottomNav({required this.currentIndex, required this.onTap});

  static const _items = [
    _NavItemData(
      activeIcon: Icons.home_rounded,
      inactiveIcon: Icons.home_outlined,
      label: 'Beranda',
    ),
    _NavItemData(
      activeIcon: Icons.auto_stories_rounded,
      inactiveIcon: Icons.auto_stories_outlined,
      label: 'Pinjaman',
    ),
    _NavItemData(
      activeIcon: Icons.favorite_rounded,
      inactiveIcon: Icons.favorite_outline_rounded,
      label: 'Favorit',
    ),
    _NavItemData(
      activeIcon: Icons.assignment_returned_rounded,
      inactiveIcon: Icons.assignment_returned_outlined,
      label: 'Kembali',
    ),
    _NavItemData(
      activeIcon: Icons.person_rounded,
      inactiveIcon: Icons.person_outline_rounded,
      label: 'Profil',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final bottomPadding = MediaQuery.of(context).padding.bottom;

    return Container(
      margin: EdgeInsets.fromLTRB(16, 0, 16, bottomPadding > 0 ? bottomPadding : 12),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF0F1D40),
            Color(0xFF182956),
          ],
        ),
        borderRadius: BorderRadius.circular(26),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.10),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0A122A).withValues(alpha: 0.40),
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
          BoxShadow(
            color: const Color(0xFF4C6FFF).withValues(alpha: 0.15),
            blurRadius: 16,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: List.generate(_items.length, (index) {
            final item = _items[index];
            final isSelected = currentIndex == index;

            return Expanded(
              child: GestureDetector(
                onTap: () => onTap(index),
                behavior: HitTestBehavior.opaque,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 280),
                  curve: Curves.easeOutCubic,
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? const Color(0xFF4C6FFF).withValues(alpha: 0.18)
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(16),
                    border: isSelected
                        ? Border.all(
                            color: const Color(0xFF4C6FFF).withValues(alpha: 0.30),
                            width: 1,
                          )
                        : null,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Active indicator glowing pip
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 250),
                        width: isSelected ? 16 : 0,
                        height: 3,
                        margin: const EdgeInsets.only(bottom: 4),
                        decoration: BoxDecoration(
                          color: const Color(0xFF4C6FFF),
                          borderRadius: BorderRadius.circular(3),
                          boxShadow: isSelected
                              ? [
                                  BoxShadow(
                                    color: const Color(0xFF4C6FFF).withValues(alpha: 0.8),
                                    blurRadius: 6,
                                  ),
                                ]
                              : null,
                        ),
                      ),
                      // Icon with animated scale
                      AnimatedScale(
                        scale: isSelected ? 1.12 : 1.0,
                        duration: const Duration(milliseconds: 250),
                        curve: Curves.easeOutBack,
                        child: Icon(
                          isSelected ? item.activeIcon : item.inactiveIcon,
                          color: isSelected
                              ? Colors.white
                              : const Color(0xFF8E9BB5),
                          size: 22,
                        ),
                      ),
                      const SizedBox(height: 3),
                      // Label text
                      AnimatedDefaultTextStyle(
                        duration: const Duration(milliseconds: 200),
                        style: GoogleFonts.poppins(
                          fontSize: 9.5,
                          fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                          color: isSelected
                              ? Colors.white
                              : const Color(0xFF8E9BB5),
                          letterSpacing: isSelected ? 0.2 : 0.0,
                        ),
                        child: Text(
                          item.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }),
        ),
      ),
    );
  }
}

class _NavItemData {
  final IconData activeIcon;
  final IconData inactiveIcon;
  final String label;

  const _NavItemData({
    required this.activeIcon,
    required this.inactiveIcon,
    required this.label,
  });
}

