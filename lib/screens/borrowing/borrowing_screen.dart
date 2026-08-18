import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import 'dart:convert';
import '../../core/services/api_service.dart';
import '../../core/routes/app_routes.dart';
import '../../models/book_model.dart';
import '../../models/book_detail_arguments.dart';
import '../../widgets/common/search_filter_bar.dart';

// ─── Colour palette (navy theme) ─────────────────────────────────────────────
const _navy = Color(0xFF1A2B5E);
const _white = Color(0xFFFFFFFF);
const _bgGrey = Color(0xFFF4F6FB);
const _cardGrey = Color(0xFFECF0F8);
const _textDark = Color(0xFF0E1B40);
const _textMid = Color(0xFF4A5679);
const _textLight = Color(0xFF9BA4BE);
const _redBadge = Color(0xFFE53935);
const _blueTag = Color(0xFFE3F2FD);
const _blueText = Color(0xFF1E88E5);
const _amberBadge = Color(0xFFF59E0B);

class BorrowingScreen extends StatefulWidget {
  final VoidCallback? onBackToHome;
  const BorrowingScreen({super.key, this.onBackToHome});

  @override
  State<BorrowingScreen> createState() => _BorrowingScreenState();
}

class _BorrowingScreenState extends State<BorrowingScreen> {
  String _selectedTab = 'Semua Pinjaman';
  String _selectedSort = 'Jatuh Tempo Terdekat';
  String _searchQuery = '';
  final _searchController = TextEditingController();
  List<dynamic> _borrowings = [];
  bool _isLoading = false;

  final List<String> _tabs = ['Semua Pinjaman', 'Aktif', 'Akan Jatuh Tempo', 'Terlambat'];
  final List<String> _sortOptions = ['Jatuh Tempo Terdekat', 'Jatuh Tempo Terjauh', 'Abjad A-Z', 'Abjad Z-A'];

  DateTime _parseDate(dynamic val) {
    if (val == null) return DateTime.now();
    try {
      return DateTime.parse(val.toString());
    } catch (_) {
      return DateTime.now();
    }
  }

  String _formatDate(DateTime d) {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun',
      'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des'
    ];
    return '${d.day} ${months[d.month - 1]} ${d.year}';
  }

  @override
  void initState() {
    super.initState();
    _fetchBorrowings();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _fetchBorrowings() async {
    setState(() => _isLoading = true);
    try {
      final response = await ApiService.get('/peminjaman');
      if (response.statusCode == 200) {
        final List<dynamic> data = jsonDecode(response.body);
        if (mounted) {
          setState(() {
            _borrowings = data;
          });
        }
      }
    } catch (e) {
      debugPrint('Error loading borrowings: $e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  List<dynamic> get _filteredBorrowings {
    // Only show active borrowings (not yet returned)
    var list = _borrowings.where((item) {
      final status = (item['status'] ?? '').toString().toLowerCase();
      return status != 'dikembalikan';
    }).toList();

    // 1. Search Query Filter
    if (_searchQuery.isNotEmpty) {
      final q = _searchQuery.toLowerCase();
      list = list.where((item) {
        final b = item['buku'] ?? {};
        final title = (b['title'] ?? b['judul'] ?? '').toString().toLowerCase();
        final author = (b['author'] ?? b['penulis'] ?? '').toString().toLowerCase();
        final genre = (b['genre'] ?? b['kategori'] ?? '').toString().toLowerCase();
        return title.contains(q) || author.contains(q) || genre.contains(q);
      }).toList();
    }

    // 2. Tab Filter
    final now = DateTime.now();
    if (_selectedTab == 'Aktif') {
      list = list.where((item) {
        final due = _parseDate(item['tgl_jatuh_tempo']);
        return !now.isAfter(due);
      }).toList();
    } else if (_selectedTab == 'Akan Jatuh Tempo') {
      list = list.where((item) {
        final due = _parseDate(item['tgl_jatuh_tempo']);
        final diff = due.difference(now).inDays;
        return diff >= 0 && diff <= 3;
      }).toList();
    } else if (_selectedTab == 'Terlambat') {
      list = list.where((item) {
        final status = (item['status'] ?? '').toString().toLowerCase();
        final due = _parseDate(item['tgl_jatuh_tempo']);
        return status == 'terlambat' || now.isAfter(due);
      }).toList();
    }

    // 3. Sorting Filter
    if (_selectedSort == 'Jatuh Tempo Terdekat') {
      list.sort((a, b) {
        final da = _parseDate(a['tgl_jatuh_tempo']);
        final db = _parseDate(b['tgl_jatuh_tempo']);
        return da.compareTo(db);
      });
    } else if (_selectedSort == 'Jatuh Tempo Terjauh') {
      list.sort((a, b) {
        final da = _parseDate(a['tgl_jatuh_tempo']);
        final db = _parseDate(b['tgl_jatuh_tempo']);
        return db.compareTo(da);
      });
    } else if (_selectedSort == 'Abjad A-Z') {
      list.sort((a, b) {
        final ta = ((a['buku'] ?? {})['title'] ?? (a['buku'] ?? {})['judul'] ?? '').toString();
        final tb = ((b['buku'] ?? {})['title'] ?? (b['buku'] ?? {})['judul'] ?? '').toString();
        return ta.compareTo(tb);
      });
    } else if (_selectedSort == 'Abjad Z-A') {
      list.sort((a, b) {
        final ta = ((a['buku'] ?? {})['title'] ?? (a['buku'] ?? {})['judul'] ?? '').toString();
        final tb = ((b['buku'] ?? {})['title'] ?? (b['buku'] ?? {})['judul'] ?? '').toString();
        return tb.compareTo(ta);
      });
    }

    return list;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bgGrey,
      body: _isLoading && _borrowings.isEmpty
          ? const Center(
              child: CircularProgressIndicator(
                valueColor: AlwaysStoppedAnimation<Color>(_navy),
              ),
            )
          : RefreshIndicator(
              onRefresh: _fetchBorrowings,
              color: _navy,
              child: CustomScrollView(
                physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
                slivers: [
                  SliverToBoxAdapter(child: _buildCurvedHeader(context)),
                  SliverToBoxAdapter(child: _buildSearchAndFilterBar()),
                  SliverToBoxAdapter(child: _buildHeroBanner()),
                  SliverToBoxAdapter(child: _buildSummaryStats()),
                  SliverToBoxAdapter(child: _buildTabsRow()),
                  SliverToBoxAdapter(child: _buildResultsHeader()),
                  _buildBorrowingsList(),
                  const SliverToBoxAdapter(child: SizedBox(height: 32)),
                ],
              ),
            ),
    );
  }

  // ─── Header ──────────────────────────────────────────────────────────────
  Widget _buildCurvedHeader(BuildContext context) {
    final top = MediaQuery.of(context).padding.top;
    final canPop = Navigator.canPop(context);
    final showBack = canPop || widget.onBackToHome != null;

    return Container(
      margin: EdgeInsets.fromLTRB(16, top + 10, 16, 8),
      decoration: BoxDecoration(
        color: _navy,
        borderRadius: BorderRadius.circular(20),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          if (showBack) ...[
            IconButton(
              onPressed: () {
                if (widget.onBackToHome != null) {
                  widget.onBackToHome!();
                } else if (canPop) {
                  Navigator.pop(context);
                }
              },
              icon: const Icon(Icons.arrow_back_ios_rounded, color: _white, size: 20),
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(),
            ),
            const SizedBox(width: 12),
          ],
          Expanded(
            child: Text(
              'Daftar Peminjaman',
              style: GoogleFonts.poppins(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: _white,
              ),
            ),
          ),
        ],
      ).animate().fadeIn(duration: 450.ms).slideY(begin: -0.05),
    );
  }

  // ─── Search and Filter Bar ───────────────────────────────────────────────
  Widget _buildSearchAndFilterBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: SearchFilterBar(
        controller: _searchController,
        hintText: 'Cari buku yang sedang dipinjam...',
        onSearchChanged: (v) => setState(() => _searchQuery = v),
        sortOptions: _sortOptions,
        selectedSort: _selectedSort,
        onSortChanged: (value) => setState(() => _selectedSort = value),
      ),
    );
  }

  // ─── Hero Banner ─────────────────────────────────────────────────────────
  Widget _buildHeroBanner() {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      height: 125,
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
            color: _navy.withValues(alpha: 0.15),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned(
            right: 0,
            bottom: 0,
            top: 0,
            width: 140,
            child: ClipRRect(
              borderRadius: const BorderRadius.horizontal(right: Radius.circular(20)),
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
                  errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                ),
              ),
            ),
          ),
          Positioned(
            left: 20,
            top: 16,
            right: 130,
            bottom: 16,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  'STATUS PINJAMAN AKTIF',
                  style: GoogleFonts.poppins(
                    fontSize: 9.5,
                    fontWeight: FontWeight.w600,
                    color: _white.withValues(alpha: 0.65),
                    letterSpacing: 1.1,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  'Kelola Peminjaman',
                  style: GoogleFonts.poppins(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: _white,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Peminjaman buku baru dilakukan melalui Katalog Beranda.',
                  style: GoogleFonts.poppins(
                    fontSize: 10,
                    color: _white.withValues(alpha: 0.8),
                    height: 1.3,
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

  // ─── Summary Stats Bar ───────────────────────────────────────────────────
  Widget _buildSummaryStats() {
    final activeList = _borrowings.where((item) => (item['status'] ?? '').toString().toLowerCase() != 'dikembalikan').toList();
    final now = DateTime.now();
    final nearDue = activeList.where((item) {
      final due = _parseDate(item['tgl_jatuh_tempo']);
      final diff = due.difference(now).inDays;
      return diff >= 0 && diff <= 3;
    }).length;
    final overdue = activeList.where((item) {
      final status = (item['status'] ?? '').toString().toLowerCase();
      final due = _parseDate(item['tgl_jatuh_tempo']);
      return status == 'terlambat' || now.isAfter(due);
    }).length;

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: _white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: _navy.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _statItem('Sedang Dipinjam', '${activeList.length}', _navy, Icons.book_outlined),
          Container(width: 1, height: 28, color: const Color(0xFFE5E9F2)),
          _statItem('Jatuh Tempo Segera', '$nearDue', _amberBadge, Icons.access_time_filled_rounded),
          Container(width: 1, height: 28, color: const Color(0xFFE5E9F2)),
          _statItem('Terlambat', '$overdue', _redBadge, Icons.warning_amber_rounded),
        ],
      ),
    );
  }

  Widget _statItem(String label, String value, Color color, IconData icon) {
    return Column(
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: color),
            const SizedBox(width: 4),
            Text(
              value,
              style: GoogleFonts.poppins(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: color,
              ),
            ),
          ],
        ),
        Text(
          label,
          style: GoogleFonts.poppins(
            fontSize: 9.5,
            fontWeight: FontWeight.w500,
            color: _textMid,
          ),
        ),
      ],
    );
  }

  // ─── Tabs selector ───────────────────────────────────────────────────────
  Widget _buildTabsRow() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
      child: Row(
        children: _tabs.map((tab) {
          final isSelected = _selectedTab == tab;
          return GestureDetector(
            onTap: () => setState(() => _selectedTab = tab),
            child: Container(
              margin: const EdgeInsets.only(right: 8),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: isSelected ? _navy : _white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: isSelected ? _navy : _cardGrey),
              ),
              child: Text(
                tab,
                style: GoogleFonts.poppins(
                  color: isSelected ? _white : _textMid,
                  fontSize: 11.5,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  // ─── Results Header ──────────────────────────────────────────────────────
  Widget _buildResultsHeader() {
    final count = _filteredBorrowings.length;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            'Daftar Buku Dipinjam ($count)',
            style: GoogleFonts.poppins(
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
              color: _textDark,
            ),
          ),
          Text(
            'Pilih untuk lihat detail',
            style: GoogleFonts.poppins(
              fontSize: 11,
              color: _textLight,
            ),
          ),
        ],
      ),
    );
  }

  // ─── Books List ──────────────────────────────────────────────────────────
  Widget _buildBorrowingsList() {
    final filtered = _filteredBorrowings;

    if (filtered.isEmpty) {
      return SliverFillRemaining(
        hasScrollBody: false,
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 70,
                  height: 70,
                  decoration: BoxDecoration(
                    color: _navy.withValues(alpha: 0.08),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.bookmark_border_rounded, size: 36, color: _navy),
                ),
                const SizedBox(height: 16),
                Text(
                  _searchQuery.isNotEmpty
                      ? 'Pencarian tidak ditemukan'
                      : 'Tidak ada buku yang sedang dipinjam',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.poppins(
                    color: _textDark,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  _searchQuery.isNotEmpty
                      ? 'Coba gunakan kata kunci pencarian yang lain.'
                      : 'Temukan buku yang Anda butuhkan di Katalog Beranda dan lakukan peminjaman.',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.poppins(
                    color: _textMid,
                    fontSize: 12,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return SliverPadding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      sliver: SliverList(
        delegate: SliverChildBuilderDelegate(
          (context, index) {
            final item = filtered[index];
            final b = item['buku'] ?? {};
            final title = (b['title'] ?? b['judul'] ?? 'Judul Tidak Tersedia').toString();
            final author = (b['author'] ?? b['penulis'] ?? 'Penulis Tidak Tersedia').toString();
            final tag = (b['genre'] ?? b['kategori'] ?? 'Buku').toString();
            final coverUrl = (b['coverUrl'] ?? '').toString();

            final due = _parseDate(item['tgl_jatuh_tempo']);
            final borrowDate = _parseDate(item['tgl_pinjam']);
            final now = DateTime.now();

            final statusStr = (item['status'] ?? '').toString().toLowerCase();
            final bool isOverdue = statusStr == 'terlambat' || now.isAfter(due);
            final int daysRemaining = due.difference(now).inDays;

            String statusLabel;
            Color statusBgColor;
            Color statusTextColor;
            IconData statusIcon;

            if (isOverdue) {
              final lateDays = now.difference(due).inDays <= 0 ? 1 : now.difference(due).inDays;
              statusLabel = 'Terlambat $lateDays hari';
              statusBgColor = _redBadge.withValues(alpha: 0.12);
              statusTextColor = _redBadge;
              statusIcon = Icons.error_outline_rounded;
            } else if (daysRemaining <= 3) {
              statusLabel = daysRemaining <= 0 ? 'Jatuh tempo hari ini' : 'Sisa $daysRemaining hari';
              statusBgColor = _amberBadge.withValues(alpha: 0.15);
              statusTextColor = const Color(0xFFD97706);
              statusIcon = Icons.access_time_filled_rounded;
            } else {
              statusLabel = 'Sisa $daysRemaining hari';
              statusBgColor = _blueTag;
              statusTextColor = _blueText;
              statusIcon = Icons.check_circle_outline_rounded;
            }

            final bookModel = BookModel.fromJson(Map<String, dynamic>.from(b as Map));

            return GestureDetector(
              onTap: () async {
                final result = await Navigator.pushNamed(
                  context,
                  AppRoutes.bookDetail,
                  arguments: BookDetailArguments(
                    book: bookModel,
                    origin: BookDetailOrigin.borrowing,
                    borrowingData: item as Map<String, dynamic>,
                  ),
                );
                if (result == true) {
                  _fetchBorrowings();
                }
              },
              child: Container(
                margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                  color: _white,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: isOverdue ? _redBadge.withValues(alpha: 0.25) : const Color(0xFFEEF2F9),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: _navy.withValues(alpha: 0.05),
                      blurRadius: 10,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Cover image section
                      Container(
                        width: 62,
                        height: 84,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: coverUrl.isNotEmpty
                              ? Image.network(
                                  coverUrl,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, __, ___) => _bookCoverPlaceholder(title),
                                )
                              : _bookCoverPlaceholder(title),
                        ),
                      ),
                      const SizedBox(width: 14),

                      // Book details
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              title,
                              style: GoogleFonts.poppins(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w700,
                                color: _textDark,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            Text(
                              author,
                              style: GoogleFonts.poppins(
                                fontSize: 11,
                                color: _textMid,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
                              decoration: BoxDecoration(
                                color: _navy.withValues(alpha: 0.08),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                tag,
                                style: GoogleFonts.poppins(
                                  color: _navy,
                                  fontSize: 9.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'Dipinjam: ${_formatDate(borrowDate)}',
                              style: GoogleFonts.poppins(
                                fontSize: 10,
                                color: _textLight,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            Text(
                              'Batas Kembali: ${_formatDate(due)}',
                              style: GoogleFonts.poppins(
                                fontSize: 10,
                                color: isOverdue ? _redBadge : _textDark,
                                fontWeight: isOverdue ? FontWeight.w700 : FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),

                      // Right column: Status badge & Detail arrow
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: statusBgColor,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(statusIcon, size: 11, color: statusTextColor),
                                const SizedBox(width: 4),
                                Text(
                                  statusLabel,
                                  style: GoogleFonts.poppins(
                                    fontSize: 9.5,
                                    fontWeight: FontWeight.w700,
                                    color: statusTextColor,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 28),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                'Detail',
                                style: GoogleFonts.poppins(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w600,
                                  color: _navy,
                                ),
                              ),
                              const SizedBox(width: 2),
                              const Icon(Icons.arrow_forward_ios_rounded, size: 11, color: _navy),
                            ],
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ).animate(delay: (index * 40).ms).fadeIn(duration: 350.ms).slideY(begin: 0.06);
          },
          childCount: filtered.length,
        ),
      ),
    );
  }

  Widget _bookCoverPlaceholder(String title) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [_navy, Color(0xFF2E4080)],
        ),
      ),
      child: Center(
        child: Text(
          title.isNotEmpty ? title[0].toUpperCase() : '?',
          style: GoogleFonts.poppins(
            fontSize: 22,
            fontWeight: FontWeight.w800,
            color: _white,
          ),
        ),
      ),
    );
  }
}
