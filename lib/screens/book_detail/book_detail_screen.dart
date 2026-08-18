import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import 'dart:convert';
import '../../models/book_model.dart';
import '../../models/book_detail_arguments.dart';
import '../../core/services/api_service.dart';
import '../../core/services/notification_service.dart';

// ─────────────────────────────────────────────────────────────────────────────
// Midnight Navy Design Tokens
// ─────────────────────────────────────────────────────────────────────────────
const Color _bgNavyDark   = Color(0xFF0A1128); // Pure background canvas
const Color _cardNavy     = Color(0xFF132042); // Card container
const Color _cardNavyElev = Color(0xFF182852); // Elevated card / modal
const Color _primaryBlue  = Color(0xFF3B66F5); // Accent blue
const Color _textWhite    = Color(0xFFFFFFFF); // Primary title / value
const Color _textSub      = Color(0xFFCBD5E1); // Subtitle / author
const Color _textMuted    = Color(0xFF8C9DB5); // Muted captions / labels
const Color _borderNavy   = Color(0xFF223565); // Subtle card border
const Color _greenOk      = Color(0xFF10B981);
const Color _redBadge     = Color(0xFFEF4444);
const Color _amberBadge   = Color(0xFFF59E0B);

class BookDetailScreen extends StatefulWidget {
  final BookModel? book;
  final BookDetailOrigin origin;
  final Map<String, dynamic>? borrowingData;

  const BookDetailScreen({
    super.key,
    this.book,
    this.origin = BookDetailOrigin.home,
    this.borrowingData,
  });

  @override
  State<BookDetailScreen> createState() => _BookDetailScreenState();
}

class _BookDetailScreenState extends State<BookDetailScreen> {
  bool _synopsisExpanded = false;
  bool _isWishlisted = false;
  late BookModel _book;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    if (widget.book != null) {
      _book = widget.book!;
    } else if (widget.borrowingData != null && widget.borrowingData!['buku'] != null) {
      final b = widget.borrowingData!['buku'];
      _book = BookModel.fromJson(Map<String, dynamic>.from(b as Map));
    } else {
      _book = BookData.sampleBooks.first;
    }
  }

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
      'Januari', 'Februari', 'Maret', 'April', 'Mei', 'Juni',
      'Juli', 'Agustus', 'September', 'Oktober', 'November', 'Desember'
    ];
    return '${d.day} ${months[d.month - 1]} ${d.year}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bgNavyDark,
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // ── Unified Top Navigation Bar (No clipping cutoff) ───────────
              _buildTopNavBar(context),
              const SizedBox(height: 16),

              // 1. Proportional Book Cover & Header Card
              _buildBookHeaderCard(),
              const SizedBox(height: 16),

              // 2. Metric Stat Bar (Rating, Halaman, Tahun, Kategori)
              _buildMetricStatsBar(),
              const SizedBox(height: 16),

              // 3. Active Borrowing Info (if context is borrowing / return)
              if (widget.origin != BookDetailOrigin.home && widget.borrowingData != null) ...[
                _buildBorrowingDetailsCard(),
                const SizedBox(height: 16),
              ],

              // 4. Synopsis Card
              _buildSynopsisCard(),
              const SizedBox(height: 16),

              // 5. Library Location & Publisher
              _buildLocationAndPublisherCard(),
              const SizedBox(height: 20),

              // 6. Integrated Action Button (Clean flow, no hard cutting box)
              _buildContextActionButton(),
              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
    );
  }

  // ─── Top Navigation Bar (Back & Wishlist) ─────────────────────────────────
  Widget _buildTopNavBar(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.08),
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
          ),
          child: IconButton(
            icon: const Icon(Icons.arrow_back_ios_new_rounded, color: _textWhite, size: 16),
            onPressed: () => Navigator.pop(context),
            padding: EdgeInsets.zero,
          ),
        ),
        Text(
          'Detail Buku',
          style: GoogleFonts.poppins(
            color: _textWhite,
            fontSize: 16.5,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.2,
          ),
        ),
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.08),
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
          ),
          child: IconButton(
            icon: Icon(
              _isWishlisted ? Icons.favorite_rounded : Icons.favorite_border_rounded,
              color: _isWishlisted ? const Color(0xFFFF4D6D) : _textWhite,
              size: 19,
            ),
            onPressed: () {
              setState(() => _isWishlisted = !_isWishlisted);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    _isWishlisted
                        ? 'Buku ditambahkan ke Favorit'
                        : 'Buku dihapus dari Favorit',
                    style: GoogleFonts.poppins(color: Colors.white, fontWeight: FontWeight.w500),
                  ),
                  backgroundColor: _cardNavyElev,
                  behavior: SnackBarBehavior.floating,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  duration: const Duration(seconds: 1),
                ),
              );
            },
            padding: EdgeInsets.zero,
          ),
        ),
      ],
    );
  }

  // ─── 1. Book Header Card (Cover, Title, Author, Status) ────────────────────
  Widget _buildBookHeaderCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 22, horizontal: 16),
      decoration: BoxDecoration(
        color: _cardNavy,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: _borderNavy),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.20),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        children: [
          // Elevated 3D Book Cover
          Hero(
            tag: 'book_cover_${_book.id}',
            child: Container(
              width: 124,
              height: 180,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.45),
                    blurRadius: 20,
                    offset: const Offset(0, 10),
                    spreadRadius: 2,
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: _book.coverUrl.isNotEmpty
                    ? Image.network(
                        _book.coverUrl,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => _buildFallbackCover(),
                        loadingBuilder: (_, child, loadingProgress) {
                          if (loadingProgress == null) return child;
                          return _buildFallbackCover();
                        },
                      )
                    : _buildFallbackCover(),
              ),
            ),
          ).animate().scale(duration: 400.ms, curve: Curves.easeOutBack),
          const SizedBox(height: 16),

          // Title
          Text(
            _book.title,
            textAlign: TextAlign.center,
            style: GoogleFonts.poppins(
              color: _textWhite,
              fontSize: 19,
              fontWeight: FontWeight.w700,
              height: 1.3,
            ),
          ).animate().fadeIn(duration: 350.ms),
          const SizedBox(height: 4),

          // Author
          Text(
            _book.author,
            textAlign: TextAlign.center,
            style: GoogleFonts.poppins(
              color: _textSub,
              fontSize: 13,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 12),

          // Status Badge
          _buildAvailabilityStatusBadge(),
        ],
      ),
    );
  }

  Widget _buildFallbackCover() {
    return Container(
      decoration: BoxDecoration(
        color: _cardNavyElev,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.auto_stories_rounded, color: Colors.white70, size: 36),
            const SizedBox(height: 6),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              child: Text(
                _book.title,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.poppins(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ─── Status Badge ─────────────────────────────────────────────────────────
  Widget _buildAvailabilityStatusBadge() {
    String text;
    Color color;
    IconData icon;

    if (widget.origin == BookDetailOrigin.borrowing) {
      text = 'Sedang Anda Pinjam';
      color = const Color(0xFF60A5FA); // Soft Sky Blue
      icon = Icons.menu_book_rounded;
    } else if (widget.origin == BookDetailOrigin.returnBook) {
      final statusStr = (widget.borrowingData?['status'] ?? '').toString().toLowerCase();
      if (statusStr == 'dikembalikan') {
        text = 'Sudah Dikembalikan';
        color = _greenOk;
        icon = Icons.check_circle_rounded;
      } else if (statusStr == 'terlambat') {
        text = 'Terlambat Dikembalikan';
        color = _redBadge;
        icon = Icons.warning_amber_rounded;
      } else {
        text = 'Menunggu Pengembalian';
        color = _amberBadge;
        icon = Icons.schedule_rounded;
      }
    } else {
      if (_book.isAvailable) {
        text = _book.stock > 1 ? 'Tersedia (${_book.stock} Eks)' : 'Tersedia untuk Dipinjam';
        color = _greenOk;
        icon = Icons.check_circle_rounded;
      } else {
        text = 'Stok Kosong / Sedang Dipinjam';
        color = _redBadge;
        icon = Icons.cancel_rounded;
      }
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.40)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 14),
          const SizedBox(width: 6),
          Text(
            text,
            style: GoogleFonts.poppins(
              color: color,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  // ─── 2. Metric Stat Bar ───────────────────────────────────────────────────
  Widget _buildMetricStatsBar() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
      decoration: BoxDecoration(
        color: _cardNavy,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _borderNavy),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.15),
            blurRadius: 12,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          _buildMetricColumn(
            icon: Icons.star_rounded,
            iconColor: const Color(0xFFFBBF24),
            label: 'Rating',
            value: _book.rating.toStringAsFixed(1),
          ),
          _buildDivider(),
          _buildMetricColumn(
            icon: Icons.auto_stories_outlined,
            iconColor: const Color(0xFF60A5FA),
            label: 'Halaman',
            value: '${_book.totalPages}',
          ),
          _buildDivider(),
          _buildMetricColumn(
            icon: Icons.calendar_today_outlined,
            iconColor: const Color(0xFFA78BFA),
            label: 'Tahun',
            value: '${_book.year}',
          ),
          _buildDivider(),
          _buildMetricColumn(
            icon: Icons.category_outlined,
            iconColor: const Color(0xFF2DD4BF),
            label: 'Kategori',
            value: _book.genre,
          ),
        ],
      ),
    );
  }

  Widget _buildMetricColumn({
    required IconData icon,
    required Color iconColor,
    required String label,
    required String value,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, color: iconColor, size: 20),
        const SizedBox(height: 4),
        Text(
          value,
          style: GoogleFonts.poppins(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: _textWhite,
          ),
        ),
        Text(
          label,
          style: GoogleFonts.poppins(
            fontSize: 10.5,
            fontWeight: FontWeight.w500,
            color: _textMuted,
          ),
        ),
      ],
    );
  }

  Widget _buildDivider() {
    return Container(
      width: 1,
      height: 32,
      color: _borderNavy,
    );
  }

  // ─── 3. Active Borrowing Info Card ────────────────────────────────────────
  Widget _buildBorrowingDetailsCard() {
    final data = widget.borrowingData!;
    final borrowDate = _parseDate(data['tgl_pinjam']);
    final dueDate = _parseDate(data['tgl_jatuh_tempo']);
    final now = DateTime.now();
    final statusStr = (data['status'] ?? '').toString().toLowerCase();

    final bool isReturned = statusStr == 'dikembalikan';
    final bool isOverdue = statusStr == 'terlambat' || (statusStr == 'dipinjam' && now.isAfter(dueDate));

    int lateDays = 0;
    int fine = 0;
    if (isOverdue) {
      lateDays = now.difference(dueDate).inDays;
      if (lateDays <= 0) lateDays = 1;
      fine = lateDays * 2000;
    }

    final int daysLeft = dueDate.difference(now).inDays;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: _cardNavy,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isOverdue ? _redBadge.withValues(alpha: 0.4) : _borderNavy,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.15),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: (isOverdue ? _redBadge : _primaryBlue).withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  isOverdue ? Icons.warning_amber_rounded : Icons.assignment_outlined,
                  color: isOverdue ? _redBadge : _primaryBlue,
                  size: 16,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                'Informasi Peminjaman',
                style: GoogleFonts.poppins(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: _textWhite,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          _buildInfoRow('Tanggal Peminjaman', _formatDate(borrowDate)),
          const SizedBox(height: 8),
          _buildInfoRow('Batas Jatuh Tempo', _formatDate(dueDate), isHighlight: isOverdue),

          if (!isReturned) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: isOverdue
                    ? _redBadge.withValues(alpha: 0.15)
                    : (daysLeft <= 3 ? _amberBadge.withValues(alpha: 0.15) : _primaryBlue.withValues(alpha: 0.15)),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: isOverdue
                      ? _redBadge.withValues(alpha: 0.3)
                      : (daysLeft <= 3 ? _amberBadge.withValues(alpha: 0.3) : _primaryBlue.withValues(alpha: 0.3)),
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    isOverdue
                        ? Icons.error_outline_rounded
                        : (daysLeft <= 3 ? Icons.access_time_filled_rounded : Icons.info_outline_rounded),
                    color: isOverdue ? _redBadge : (daysLeft <= 3 ? const Color(0xFFFBBF24) : const Color(0xFF93C5FD)),
                    size: 16,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      isOverdue
                          ? 'Terlambat $lateDays hari (Denda: Rp ${fine.toString().replaceAllMapped(RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (Match m) => '${m[1]}.')})'
                          : (daysLeft <= 0
                              ? 'Jatuh tempo hari ini! Harap segera kembalikan.'
                              : 'Sisa waktu pinjam: $daysLeft hari lagi.'),
                      style: GoogleFonts.poppins(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: isOverdue ? _redBadge : (daysLeft <= 3 ? const Color(0xFFFBBF24) : _textWhite),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildInfoRow(String label, String value, {bool isHighlight = false}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: GoogleFonts.poppins(fontSize: 12, color: _textMuted),
        ),
        Text(
          value,
          style: GoogleFonts.poppins(
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            color: isHighlight ? _redBadge : _textWhite,
          ),
        ),
      ],
    );
  }

  // ─── 4. Synopsis Card ─────────────────────────────────────────────────────
  Widget _buildSynopsisCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: _cardNavy,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _borderNavy),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.15),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: _primaryBlue.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(Icons.menu_book_rounded, color: Color(0xFF60A5FA), size: 16),
              ),
              const SizedBox(width: 8),
              Text(
                'Sinopsis Buku',
                style: GoogleFonts.poppins(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: _textWhite,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            _book.synopsis.isNotEmpty ? _book.synopsis : 'Belum ada sinopsis untuk buku ini.',
            maxLines: _synopsisExpanded ? null : 3,
            overflow: _synopsisExpanded ? TextOverflow.visible : TextOverflow.ellipsis,
            style: GoogleFonts.poppins(
              fontSize: 12.5,
              color: _textSub,
              height: 1.6,
            ),
          ),
          if (_book.synopsis.length > 120) ...[
            const SizedBox(height: 6),
            GestureDetector(
              onTap: () => setState(() => _synopsisExpanded = !_synopsisExpanded),
              child: Text(
                _synopsisExpanded ? 'Tampilkan Lebih Sedikit ▲' : 'Baca Selengkapnya ▼',
                style: GoogleFonts.poppins(
                  fontSize: 12,
                  color: const Color(0xFF60A5FA),
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  // ─── 5. Location & Publisher Card ──────────────────────────────────────────
  Widget _buildLocationAndPublisherCard() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: _cardNavy,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _borderNavy),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.15),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: const Color(0xFF9333EA).withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.shelves, color: Color(0xFFC084FC), size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Lokasi Rak Buku',
                      style: GoogleFonts.poppins(fontSize: 11, color: _textMuted, fontWeight: FontWeight.w500),
                    ),
                    Text(
                      _book.shelfLocation.isNotEmpty ? _book.shelfLocation : 'Rak Utama',
                      style: GoogleFonts.poppins(fontSize: 13.5, fontWeight: FontWeight.w700, color: _textWhite),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 10),
            child: Divider(color: _borderNavy, height: 1),
          ),
          Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: const Color(0xFF0284C7).withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.apartment_rounded, color: Color(0xFF38BDF8), size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Penerbit',
                      style: GoogleFonts.poppins(fontSize: 11, color: _textMuted, fontWeight: FontWeight.w500),
                    ),
                    Text(
                      _book.publisher.isNotEmpty ? _book.publisher : 'Penerbit Resmi',
                      style: GoogleFonts.poppins(fontSize: 13.5, fontWeight: FontWeight.w700, color: _textWhite),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ─── 6. Action Button Section (Integrated smoothly into page flow) ─────────
  Widget _buildContextActionButton() {
    switch (widget.origin) {
      case BookDetailOrigin.home:
        return _buildHomeActionSection();
      case BookDetailOrigin.borrowing:
        return _buildBorrowingActionSection();
      case BookDetailOrigin.returnBook:
        return _buildReturnActionSection();
    }
  }

  // Context: Home (Pinjam Sekarang / Sedang Dipinjam)
  Widget _buildHomeActionSection() {
    final bool canBorrow = _book.isAvailable;

    return Container(
      width: double.infinity,
      height: 52,
      decoration: BoxDecoration(
        color: canBorrow ? _primaryBlue : const Color(0xFF162448),
        borderRadius: BorderRadius.circular(16),
        border: canBorrow ? null : Border.all(color: const Color(0xFF283A6B), width: 1.2),
        boxShadow: canBorrow
            ? [
                BoxShadow(
                  color: _primaryBlue.withValues(alpha: 0.35),
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                ),
              ]
            : [],
      ),
      child: ElevatedButton(
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.transparent,
          foregroundColor: canBorrow ? Colors.white : const Color(0xFF94A3B8),
          elevation: 0,
          shadowColor: Colors.transparent,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        ),
        onPressed: _isSubmitting
            ? null
            : (canBorrow ? () => _showBorrowConfirmationDialog() : null),
        child: _isSubmitting
            ? const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5),
              )
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    canBorrow ? Icons.library_add_rounded : Icons.lock_clock_rounded,
                    color: canBorrow ? Colors.white : const Color(0xFF94A3B8),
                    size: 19,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    canBorrow ? 'Pinjam Buku Sekarang' : 'Buku Sedang Dipinjam',
                    style: GoogleFonts.poppins(
                      color: canBorrow ? Colors.white : const Color(0xFF94A3B8),
                      fontSize: 14.5,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.2,
                    ),
                  ),
                ],
              ),
      ),
    );
  }

  // Context: Peminjaman (Informasi Aktif)
  Widget _buildBorrowingActionSection() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: _primaryBlue.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _primaryBlue.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          const Icon(Icons.info_rounded, color: Color(0xFF60A5FA), size: 22),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'Buku ini sedang Anda pinjam. Untuk mengembalikan, gunakan menu Pengembalian.',
              style: GoogleFonts.poppins(
                fontSize: 12,
                color: _textWhite,
                fontWeight: FontWeight.w500,
                height: 1.35,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Context: Pengembalian (Kembalikan Buku)
  Widget _buildReturnActionSection() {
    final statusStr = (widget.borrowingData?['status'] ?? '').toString().toLowerCase();
    final bool isReturned = statusStr == 'dikembalikan';

    return Container(
      width: double.infinity,
      height: 52,
      decoration: BoxDecoration(
        color: isReturned ? const Color(0xFF162448) : _primaryBlue,
        borderRadius: BorderRadius.circular(16),
        border: isReturned ? Border.all(color: const Color(0xFF283A6B), width: 1.2) : null,
        boxShadow: isReturned
            ? []
            : [
                BoxShadow(
                  color: _primaryBlue.withValues(alpha: 0.35),
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                ),
              ],
      ),
      child: ElevatedButton(
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.transparent,
          foregroundColor: isReturned ? const Color(0xFF94A3B8) : Colors.white,
          elevation: 0,
          shadowColor: Colors.transparent,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        ),
        onPressed: (_isSubmitting || isReturned) ? null : () => _showReturnConfirmationDialog(),
        child: _isSubmitting
            ? const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5),
              )
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    isReturned ? Icons.check_circle_rounded : Icons.assignment_return_rounded,
                    color: isReturned ? const Color(0xFF94A3B8) : Colors.white,
                    size: 19,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    isReturned ? 'Buku Telah Dikembalikan' : 'Kembalikan Buku',
                    style: GoogleFonts.poppins(
                      color: isReturned ? const Color(0xFF94A3B8) : Colors.white,
                      fontSize: 14.5,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.2,
                    ),
                  ),
                ],
              ),
      ),
    );
  }

  // ─── Dialogs & API Actions ────────────────────────────────────────────────
  void _showBorrowConfirmationDialog() {
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        backgroundColor: _cardNavyElev,
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 54,
                height: 54,
                decoration: const BoxDecoration(
                  color: _primaryBlue,
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.library_add_rounded, color: Colors.white, size: 26),
              ),
              const SizedBox(height: 16),
              Text(
                'Konfirmasi Peminjaman',
                style: GoogleFonts.poppins(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: _textWhite,
                ),
              ),
              const SizedBox(height: 8),
              RichText(
                textAlign: TextAlign.center,
                text: TextSpan(
                  style: GoogleFonts.poppins(fontSize: 13, color: _textSub, height: 1.5),
                  children: [
                    const TextSpan(text: 'Anda akan meminjam buku\n'),
                    TextSpan(
                      text: '"${_book.title}"',
                      style: const TextStyle(fontWeight: FontWeight.w700, color: Color(0xFF93C5FD)),
                    ),
                    const TextSpan(text: ' untuk durasi 7 hari kerja.'),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: _borderNavy),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                      onPressed: () => Navigator.pop(ctx),
                      child: Text('Batal', style: GoogleFonts.poppins(color: _textSub, fontWeight: FontWeight.w600)),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _primaryBlue,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        elevation: 0,
                      ),
                      onPressed: () {
                        Navigator.pop(ctx);
                        _executeBorrowBook();
                      },
                      child: Text('Ya, Pinjam', style: GoogleFonts.poppins(color: Colors.white, fontWeight: FontWeight.w700)),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _executeBorrowBook() async {
    setState(() => _isSubmitting = true);
    try {
      final now = DateTime.now();
      final dueDate = now.add(const Duration(days: 7));

      final response = await ApiService.post('/peminjaman', {
        'id_buku': _book.id,
        'tgl_pinjam': now.toIso8601String(),
        'tgl_jatuh_tempo': dueDate.toIso8601String(),
      });

      if (response.statusCode == 201) {
        if (mounted) {
          // Trigger local notification pop-up
          final dueDateStr = _formatDate(dueDate);
          NotificationService.instance.showNotification(
            id: DateTime.now().millisecondsSinceEpoch ~/ 1000,
            title: 'Peminjaman Berhasil',
            body: 'Kamu berhasil meminjam "${_book.title}". Batas pengembalian: $dueDateStr. Jangan sampai terlambat ya!',
            payload: 'borrow_success_${_book.id}',
          );

          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Buku "${_book.title}" berhasil dipinjam!',
                style: GoogleFonts.poppins(color: Colors.white, fontWeight: FontWeight.w600),
              ),
              backgroundColor: _greenOk,
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
          );

          setState(() {
            _book = _book.copyWith(isAvailable: false);
          });

          Navigator.pop(context, true);
        }
      } else {
        final error = jsonDecode(response.body);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                error['message'] ?? 'Gagal meminjam buku.',
                style: GoogleFonts.poppins(color: Colors.white),
              ),
              backgroundColor: _redBadge,
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
          );
        }
      }
    } catch (e) {
      debugPrint('Error executing borrow: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Terjadi kesalahan koneksi saat meminjam buku.',
              style: GoogleFonts.poppins(color: Colors.white),
            ),
            backgroundColor: _redBadge,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  void _showReturnConfirmationDialog() {
    final borrowId = widget.borrowingData?['id_peminjaman']?.toString() ?? '';
    if (borrowId.isEmpty) return;

    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        backgroundColor: _cardNavyElev,
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 54,
                height: 54,
                decoration: const BoxDecoration(
                  color: _primaryBlue,
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.assignment_return_rounded, color: Colors.white, size: 26),
              ),
              const SizedBox(height: 16),
              Text(
                'Konfirmasi Pengembalian',
                style: GoogleFonts.poppins(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: _textWhite,
                ),
              ),
              const SizedBox(height: 8),
              RichText(
                textAlign: TextAlign.center,
                text: TextSpan(
                  style: GoogleFonts.poppins(fontSize: 13, color: _textSub, height: 1.5),
                  children: [
                    const TextSpan(text: 'Apakah Anda yakin ingin mengembalikan buku\n'),
                    TextSpan(
                      text: '"${_book.title}"',
                      style: const TextStyle(fontWeight: FontWeight.w700, color: Color(0xFF93C5FD)),
                    ),
                    const TextSpan(text: '?'),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: _borderNavy),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                      onPressed: () => Navigator.pop(ctx),
                      child: Text('Batal', style: GoogleFonts.poppins(color: _textSub, fontWeight: FontWeight.w600)),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _primaryBlue,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        elevation: 0,
                      ),
                      onPressed: () {
                        Navigator.pop(ctx);
                        _executeReturnBook(borrowId);
                      },
                      child: Text('Ya, Kembalikan', style: GoogleFonts.poppins(color: Colors.white, fontWeight: FontWeight.w700)),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _executeReturnBook(String borrowId) async {
    setState(() => _isSubmitting = true);
    try {
      final response = await ApiService.put('/peminjaman/$borrowId/return', {});

      if (response.statusCode == 200) {
        if (mounted) {
          // Trigger local notification pop-up
          NotificationService.instance.showNotification(
            id: DateTime.now().millisecondsSinceEpoch ~/ 1000,
            title: 'Pengembalian Berhasil',
            body: 'Buku "${_book.title}" telah berhasil dikembalikan ke perpustakaan. Terima kasih telah meminjam!',
            payload: 'return_success_${_book.id}',
          );

          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Buku "${_book.title}" berhasil dikembalikan!',
                style: GoogleFonts.poppins(color: Colors.white, fontWeight: FontWeight.w600),
              ),
              backgroundColor: _greenOk,
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
          );

          Navigator.pop(context, true);
        }
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Gagal memperbarui status pengembalian.',
                style: GoogleFonts.poppins(color: Colors.white),
              ),
              backgroundColor: _redBadge,
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
          );
        }
      }
    } catch (e) {
      debugPrint('Error executing return: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Terjadi kesalahan koneksi saat pengembalian.',
              style: GoogleFonts.poppins(color: Colors.white),
            ),
            backgroundColor: _redBadge,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }
}
