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
const _greenOk = Color(0xFF27AE60);
const _blueTag = Color(0xFFE3F2FD);
const _blueText = Color(0xFF1E88E5);

class ReturnScreen extends StatefulWidget {
  final VoidCallback? onBackToHome;
  const ReturnScreen({super.key, this.onBackToHome});

  @override
  State<ReturnScreen> createState() => _ReturnScreenState();
}

class _ReturnScreenState extends State<ReturnScreen> {
  String _selectedTab = 'Semua Pinjaman';
  String _selectedSort = 'Tenggat Terdekat';
  String _searchQuery = '';
  final _searchController = TextEditingController();
  List<dynamic> _borrowings = [];
  bool _isLoading = false;

  final List<String> _tabs = ['Semua Pinjaman', 'Terlambat', 'Akan Jatuh Tempo', 'Selesai Dikembalikan'];
  final List<String> _sortOptions = ['Tenggat Terdekat', 'Tenggat Terjauh', 'Abjad A-Z', 'Abjad Z-A'];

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
      debugPrint('Error loading borrowings in return screen: $e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  List<dynamic> get _filteredBorrowings {
    var list = _borrowings.toList();

    // 1. Search Query Filter
    if (_searchQuery.isNotEmpty) {
      final q = _searchQuery.toLowerCase();
      list = list.where((item) {
        final b = item['buku'] ?? {};
        final title = (b['title'] ?? b['judul'] ?? '').toString().toLowerCase();
        final author = (b['author'] ?? b['penulis'] ?? '').toString().toLowerCase();
        return title.contains(q) || author.contains(q);
      }).toList();
    }

    // 2. Tab Filter
    final now = DateTime.now();
    if (_selectedTab == 'Terlambat') {
      list = list.where((item) {
        final status = (item['status'] ?? '').toString().toLowerCase();
        final due = _parseDate(item['tgl_jatuh_tempo']);
        return (status == 'terlambat' || now.isAfter(due)) && status != 'dikembalikan';
      }).toList();
    } else if (_selectedTab == 'Akan Jatuh Tempo') {
      list = list.where((item) {
        final status = (item['status'] ?? '').toString().toLowerCase();
        if (status == 'dikembalikan') return false;
        final due = _parseDate(item['tgl_jatuh_tempo']);
        final diff = due.difference(now).inDays;
        return diff >= 0 && diff <= 3;
      }).toList();
    } else if (_selectedTab == 'Selesai Dikembalikan') {
      list = list.where((item) {
        final status = (item['status'] ?? '').toString().toLowerCase();
        return status == 'dikembalikan';
      }).toList();
    } else {
      // Semua Pinjaman (tampilkan yang aktif / belum dikembalikan)
      list = list.where((item) {
        final status = (item['status'] ?? '').toString().toLowerCase();
        return status != 'dikembalikan';
      }).toList();
    }

    // 3. Sorting Filter
    if (_selectedSort == 'Tenggat Terdekat') {
      list.sort((a, b) {
        final da = _parseDate(a['tgl_jatuh_tempo']);
        final db = _parseDate(b['tgl_jatuh_tempo']);
        return da.compareTo(db);
      });
    } else if (_selectedSort == 'Tenggat Terjauh') {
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
                  SliverToBoxAdapter(child: _buildTabsRow()),
                  SliverToBoxAdapter(child: _buildResultsHeader()),
                  _buildReturnList(),
                  const SliverToBoxAdapter(child: SizedBox(height: 32)),
                ],
              ),
            ),
    );
  }

  // ─── Floating Curved Header ──────────────────────────────────────────────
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
              'Pengembalian Buku',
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

  Widget _buildSearchAndFilterBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: SearchFilterBar(
        controller: _searchController,
        hintText: 'Cari buku yang akan dikembalikan...',
        onSearchChanged: (v) => setState(() => _searchQuery = v),
        sortOptions: _sortOptions,
        selectedSort: _selectedSort,
        onSortChanged: (value) => setState(() => _selectedSort = value),
      ),
    );
  }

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
                  'LAYANAN PENGEMBALIAN',
                  style: GoogleFonts.poppins(
                    fontSize: 9.5,
                    fontWeight: FontWeight.w600,
                    color: _white.withValues(alpha: 0.65),
                    letterSpacing: 1.1,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  'Kembalikan Tepat Waktu',
                  style: GoogleFonts.poppins(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: _white,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Pilih buku pada daftar untuk mengembalikan melalui halaman Detail Buku.',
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

  Widget _buildResultsHeader() {
    final count = _filteredBorrowings.length;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            'Daftar Buku ($count)',
            style: GoogleFonts.poppins(
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
              color: _textDark,
            ),
          ),
          Text(
            'Klik untuk buka Detail Buku',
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
  Widget _buildReturnList() {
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
                  child: const Icon(Icons.assignment_turned_in_rounded, size: 36, color: _navy),
                ),
                const SizedBox(height: 16),
                Text(
                  _searchQuery.isNotEmpty
                      ? 'Pencarian tidak ditemukan'
                      : (_selectedTab == 'Selesai Dikembalikan'
                          ? 'Belum ada riwayat pengembalian'
                          : 'Tidak ada buku yang perlu dikembalikan'),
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
                      ? 'Coba gunakan kata kunci yang berbeda.'
                      : 'Semua buku pinjaman Anda dalam keadaan aman atau sudah dikembalikan.',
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
            final bool isReturned = statusStr == 'dikembalikan';
            final bool isOverdue = (statusStr == 'terlambat' || now.isAfter(due)) && !isReturned;

            int fine = 0;
            if (isOverdue) {
              final lateDays = now.difference(due).inDays <= 0 ? 1 : now.difference(due).inDays;
              fine = lateDays * 2000;
            }

            final String overdueText = isReturned
                ? 'Selesai Dikembalikan'
                : (isOverdue ? 'Terlambat ${now.difference(due).inDays <= 0 ? 1 : now.difference(due).inDays} hari' : 'Aktif Dipinjam');

            final Color statusColor = isReturned
                ? _greenOk
                : (isOverdue ? _redBadge : _navy);

            final bookModel = BookModel.fromJson(Map<String, dynamic>.from(b as Map));

            return GestureDetector(
              onTap: () async {
                final result = await Navigator.pushNamed(
                  context,
                  AppRoutes.bookDetail,
                  arguments: BookDetailArguments(
                    book: bookModel,
                    origin: BookDetailOrigin.returnBook,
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
                                color: _blueTag,
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                tag,
                                style: GoogleFonts.poppins(
                                  color: _blueText,
                                  fontSize: 9.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'Pinjam: ${_formatDate(borrowDate)}',
                              style: GoogleFonts.poppins(
                                fontSize: 10,
                                color: _textLight,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            Text(
                              'Batas Jatuh Tempo: ${_formatDate(due)}',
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

                      // Right column: Status and Button to open Detail
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: statusColor.withValues(alpha: 0.10),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  isReturned
                                      ? Icons.check_circle_outline_rounded
                                      : (isOverdue ? Icons.error_outline_rounded : Icons.access_time_rounded),
                                  size: 11,
                                  color: statusColor,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  overdueText,
                                  style: GoogleFonts.poppins(
                                    fontSize: 9.5,
                                    fontWeight: FontWeight.w700,
                                    color: statusColor,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 8),
                          if (fine > 0)
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: _redBadge.withValues(alpha: 0.08),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                'Denda: Rp ${fine.toString().replaceAllMapped(RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (Match m) => '${m[1]}.')}',
                                style: GoogleFonts.poppins(
                                  fontSize: 9,
                                  fontWeight: FontWeight.w700,
                                  color: _redBadge,
                                ),
                              ),
                            )
                          else
                            const SizedBox(height: 14),
                          const SizedBox(height: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                            decoration: BoxDecoration(
                              color: isReturned ? const Color(0xFFE0E5F2) : _navy,
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  isReturned ? 'Lihat Detail' : 'Kembalikan',
                                  style: GoogleFonts.poppins(
                                    color: isReturned ? _textMid : _white,
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(width: 3),
                                Icon(
                                  Icons.chevron_right_rounded,
                                  size: 14,
                                  color: isReturned ? _textMid : _white,
                                ),
                              ],
                            ),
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
