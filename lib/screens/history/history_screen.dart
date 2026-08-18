import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../widgets/common/search_filter_bar.dart';

// ─── Colour palette (navy theme consistency) ─────────────────────────────────
const _navy       = Color(0xFF1A2B5E);
const _navyLight  = Color(0xFF2E4080);
const _white      = Color(0xFFFFFFFF);
const _bgGrey     = Color(0xFFF4F6FB);
const _cardGrey   = Color(0xFFECF0F8);
const _textDark   = Color(0xFF0E1B40);
const _textMid    = Color(0xFF4A5679);
const _textLight  = Color(0xFF9BA4BE);
const _redBadge   = Color(0xFFE53935);
const _greenOk    = Color(0xFF27AE60);
const _blueTag    = Color(0xFFE3F2FD);
const _blueText   = Color(0xFF1E88E5);

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  String _selectedTab = 'Semua';
  String _selectedSort = 'Terbaru';
  String _searchQuery = '';
  final _searchController = TextEditingController();

  final List<String> _tabs = ['Semua', 'Dikembalikan', 'Terlambat'];
  final List<String> _sortOptions = ['Terbaru', 'Terlama', 'Abjad A-Z', 'Abjad Z-A'];

  final List<Map<String, dynamic>> _historyData = [
    {
      'title': 'Bumi Manusia',
      'author': 'Pramoedya Ananta Toer',
      'tag': 'Sejarah',
      'coverUrl': 'https://covers.openlibrary.org/b/id/6643692-L.jpg',
      'borrowDate': DateTime(2026, 1, 12),
      'returnDate': DateTime(2026, 1, 26),
      'status': 'Dikembalikan',
      'overdueDays': 0,
      'isOverdue': false,
      'fine': 0,
    },
    {
      'title': 'Sapiens',
      'author': 'Yuval Noah Harari',
      'tag': 'Sains',
      'coverUrl': 'https://covers.openlibrary.org/b/isbn/9780062316097-L.jpg',
      'borrowDate': DateTime(2025, 12, 25),
      'returnDate': DateTime(2026, 1, 10),
      'status': 'Terlambat',
      'overdueDays': 2,
      'isOverdue': true,
      'fine': 4000,
    },
    {
      'title': 'Atomic Habits',
      'author': 'James Clear',
      'tag': 'Self-Help',
      'coverUrl': 'https://covers.openlibrary.org/b/isbn/9780735211292-L.jpg',
      'borrowDate': DateTime(2025, 12, 1),
      'returnDate': DateTime(2025, 12, 15),
      'status': 'Dikembalikan',
      'overdueDays': 0,
      'isOverdue': false,
      'fine': 0,
    },
    {
      'title': 'Laskar Pelangi',
      'author': 'Andrea Hirata',
      'tag': 'Fiksi',
      'coverUrl': 'https://upload.wikimedia.org/wikipedia/id/8/8e/Laskar_pelangi_sampul.jpg',
      'borrowDate': DateTime(2025, 11, 10),
      'returnDate': DateTime(2025, 11, 24),
      'status': 'Dikembalikan',
      'overdueDays': 0,
      'isOverdue': false,
      'fine': 0,
    },
  ];

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bgGrey,
      body: CustomScrollView(
        physics: const BouncingScrollPhysics(),
        slivers: [
          SliverToBoxAdapter(child: _buildCurvedHeader(context)),
          SliverToBoxAdapter(child: _buildSearchAndFilterBar()),
          SliverToBoxAdapter(child: _buildTabsRow()),
          SliverToBoxAdapter(child: _buildResultsHeader()),
          _buildHistoryList(),
          const SliverToBoxAdapter(child: SizedBox(height: 32)),
        ],
      ),
    );
  }

  // ─── Floating Curved Header ──────────────────────────────────────────────
  Widget _buildCurvedHeader(BuildContext context) {
    final top = MediaQuery.of(context).padding.top;
    return Container(
      margin: EdgeInsets.fromLTRB(16, top + 10, 16, 8),
      decoration: BoxDecoration(
        color: _navy,
        borderRadius: BorderRadius.circular(20),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          IconButton(
            onPressed: () => Navigator.pop(context),
            icon: const Icon(Icons.arrow_back_ios_rounded, color: _white, size: 20),
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Riwayat Peminjaman',
                  style: GoogleFonts.poppins(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: _white,
                  ),
                ),
              ],
            ),
          ),
        ],
      ).animate().fadeIn(duration: 450.ms).slideY(begin: -0.05),
    );
  }

  // ─── Search and Filter Bar ───────────────────────────────────────────────
  Widget _buildSearchAndFilterBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
      child: SearchFilterBar(
        controller: _searchController,
        hintText: 'Cari riwayat pinjam...',
        onSearchChanged: (v) => setState(() => _searchQuery = v),
        sortOptions: _sortOptions,
        selectedSort: _selectedSort,
        onSortChanged: (value) => setState(() => _selectedSort = value),
      ),
    );
  }

  // ─── Tabs selector ───────────────────────────────────────────────────────
  Widget _buildTabsRow() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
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

  // ─── Results Header ──────────────────────────────────────────────────────
  Widget _buildResultsHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 8),
      child: Text(
        'Riwayat Aktivitas',
        style: GoogleFonts.poppins(
          fontSize: 13.5,
          fontWeight: FontWeight.w700,
          color: _textDark,
        ),
      ),
    );
  }

  // ─── History List ────────────────────────────────────────────────────────
  Widget _buildHistoryList() {
    final filtered = _historyData
        .where((item) =>
            (_selectedTab == 'Semua' || item['status'] == _selectedTab) &&
            (item['title'].toString().toLowerCase().contains(_searchQuery.toLowerCase()) ||
                item['author'].toString().toLowerCase().contains(_searchQuery.toLowerCase())))
        .toList();

    // Apply Sorting
    if (_selectedSort == 'Terbaru') {
      filtered.sort((a, b) => (b['borrowDate'] as DateTime).compareTo(a['borrowDate'] as DateTime));
    } else if (_selectedSort == 'Terlama') {
      filtered.sort((a, b) => (a['borrowDate'] as DateTime).compareTo(b['borrowDate'] as DateTime));
    } else if (_selectedSort == 'Abjad A-Z') {
      filtered.sort((a, b) => (a['title'] as String).toLowerCase().compareTo((b['title'] as String).toLowerCase()));
    } else if (_selectedSort == 'Abjad Z-A') {
      filtered.sort((a, b) => (b['title'] as String).toLowerCase().compareTo((a['title'] as String).toLowerCase()));
    }

    if (filtered.isEmpty) {
      return SliverFillRemaining(
        hasScrollBody: false,
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.history_toggle_off_rounded, size: 48, color: _textLight),
              const SizedBox(height: 12),
              Text(
                'Tidak ada riwayat ditemukan',
                style: GoogleFonts.poppins(color: _textMid, fontSize: 13),
              ),
            ],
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
            final title = item['title'] as String;
            final author = item['author'] as String;
            final tag = item['tag'] as String;
            final borrowDate = item['borrowDate'] as DateTime;
            final returnDate = item['returnDate'] as DateTime;
            final status = item['status'] as String;
            final isOverdue = item['isOverdue'] as bool;
            final fine = item['fine'] as int;
            final statusColor = isOverdue ? _redBadge : _greenOk;

            return Container(
              margin: const EdgeInsets.only(bottom: 12),
              decoration: BoxDecoration(
                color: _white,
                borderRadius: BorderRadius.circular(18),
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
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Cover image
                        Container(
                          width: 50,
                          height: 68,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(6),
                            child: (item['coverUrl'] != null && (item['coverUrl'] as String).isNotEmpty)
                                ? Image.network(
                                    item['coverUrl'] as String,
                                    fit: BoxFit.cover,
                                    errorBuilder: (_, __, ___) => _bookCoverPlaceholder(title),
                                  )
                                : _bookCoverPlaceholder(title),
                          ),
                        ),
                        const SizedBox(width: 12),
                        // Title, Author, Tag & Status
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
                              const SizedBox(height: 2),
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
                              Wrap(
                                spacing: 6,
                                runSpacing: 6,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                    decoration: BoxDecoration(
                                      color: _blueTag,
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: Text(
                                      tag,
                                      style: GoogleFonts.poppins(
                                        color: _blueText,
                                        fontSize: 9,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                    decoration: BoxDecoration(
                                      color: statusColor.withValues(alpha: 0.10),
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(isOverdue ? Icons.error_outline : Icons.check_circle_outline, size: 10, color: statusColor),
                                        const SizedBox(width: 4),
                                        Text(
                                          status,
                                          style: GoogleFonts.poppins(
                                            fontSize: 9,
                                            fontWeight: FontWeight.w700,
                                            color: statusColor,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    const Divider(height: 1, color: _cardGrey),
                    const SizedBox(height: 10),
                    // Dates & Fine Row
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Tanggal Pinjam', style: GoogleFonts.poppins(fontSize: 8.5, color: _textLight)),
                              const SizedBox(height: 2),
                              Text(_fmt(borrowDate), style: GoogleFonts.poppins(fontSize: 10.5, fontWeight: FontWeight.w700, color: _textDark)),
                            ],
                          ),
                        ),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Tanggal Kembali', style: GoogleFonts.poppins(fontSize: 8.5, color: _textLight)),
                              const SizedBox(height: 2),
                              Text(_fmt(returnDate), style: GoogleFonts.poppins(fontSize: 10.5, fontWeight: FontWeight.w700, color: _textDark)),
                            ],
                          ),
                        ),
                        if (fine > 0)
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('Denda Terbayar', style: GoogleFonts.poppins(fontSize: 8.5, color: _textLight)),
                                const SizedBox(height: 2),
                                Text(
                                  'Rp $fine',
                                  style: GoogleFonts.poppins(fontSize: 10.5, fontWeight: FontWeight.w700, color: _redBadge),
                                ),
                              ],
                            ),
                          )
                        else
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('Status', style: GoogleFonts.poppins(fontSize: 8.5, color: _textLight)),
                                const SizedBox(height: 2),
                                Text(
                                  'Selesai',
                                  style: GoogleFonts.poppins(fontSize: 10.5, fontWeight: FontWeight.w700, color: _greenOk),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ).animate(delay: (index * 90).ms).fadeIn(duration: 400.ms).slideY(begin: 0.08);
          },
          childCount: filtered.length,
        ),
      ),
    );
  }

  String _fmt(DateTime d) =>
      '${d.day} ${_months[d.month - 1]} ${d.year}';

  static const _months = [
    'Mei','Jun','Jul','Agu','Sep','Okt','Nov','Des','Jan','Feb','Mar','Apr'
  ];

  Widget _bookCoverPlaceholder(String title) {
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
