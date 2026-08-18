import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/constants/app_colors.dart';
import '../../core/routes/app_routes.dart';
import '../../models/book_model.dart';
import '../../widgets/common/search_filter_bar.dart';

// ─── Colour palette (navy theme consistency) ─────────────────────────────────
const _navy       = Color(0xFF1A2B5E);
const _navyLight  = Color(0xFF2E4080);
const _white      = Color(0xFFFFFFFF);
const _bgGrey     = Color(0xFFF4F6FB);
const _textDark   = Color(0xFF0E1B40);
const _textMid    = Color(0xFF4A5679);
const _textLight  = Color(0xFF9BA4BE);
const _redBadge   = Color(0xFFE53935);
const _greenOk    = Color(0xFF27AE60);



class WishlistScreen extends StatefulWidget {
  final VoidCallback? onBackToHome;
  const WishlistScreen({super.key, this.onBackToHome});

  @override
  State<WishlistScreen> createState() => _WishlistScreenState();
}

class _WishlistScreenState extends State<WishlistScreen> {
  String _searchQuery = '';
  final _searchController = TextEditingController();

  // Ambil beberapa buku sampel sebagai default favorit
  final List<BookModel> _wishlistItems = [
    const BookModel(
      id: '1',
      title: 'Laskar Pelangi',
      author: 'Andrea Hirata',
      genre: 'Fiksi',
      coverColor: '1A237E',
      coverUrl: 'https://upload.wikimedia.org/wikipedia/id/8/8e/Laskar_pelangi_sampul.jpg',
      year: 2005,
      synopsis: 'Kisah inspiratif tentang sepuluh anak Belitung yang berjuang untuk mendapatkan pendidikan.',
      isAvailable: true,
      rating: 4.8,
      totalPages: 529,
      publisher: 'Bentang Pustaka',
    ),
    const BookModel(
      id: '3',
      title: 'Sapiens',
      author: 'Yuval Noah Harari',
      genre: 'Sains',
      coverColor: '1A2B5E',
      coverUrl: 'https://covers.openlibrary.org/b/isbn/9780062316097-L.jpg',
      year: 2011,
      synopsis: 'Sejarah singkat umat manusia dari masa lalu hingga sekarang.',
      isAvailable: true,
      rating: 4.7,
      totalPages: 443,
      publisher: 'Harper',
    ),
    const BookModel(
      id: '4',
      title: 'Atomic Habits',
      author: 'James Clear',
      genre: 'Self-Help',
      coverColor: '283593',
      coverUrl: 'https://covers.openlibrary.org/b/isbn/9780735211292-L.jpg',
      year: 2018,
      synopsis: 'Perubahan kecil yang memberikan hasil luar biasa.',
      isAvailable: true,
      rating: 4.6,
      totalPages: 320,
      publisher: 'Avery',
    ),
    const BookModel(
      id: '8',
      title: 'Filosofi Teras',
      author: 'Henry Manampiring',
      genre: 'Filsafat',
      coverColor: '6A1B9A',
      coverUrl: 'https://upload.wikimedia.org/wikipedia/id/f/ff/Filsafat-teras-5c6141eec112fe4c8123aeb2.jpg',
      year: 2018,
      synopsis: 'Pengenalan filsafat Stoa dalam bahasa Indonesia yang ringan dan aplikatif.',
      isAvailable: true,
      rating: 4.6,
      totalPages: 256,
      publisher: 'Kompas',
    ),
  ];

  void _confirmDelete(BookModel book, int index) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          'Hapus dari Favorit?',
          style: GoogleFonts.poppins(fontSize: 15, fontWeight: FontWeight.w700, color: _textDark),
        ),
        content: Text(
          'Apakah Anda yakin ingin menghapus buku\n"${book.title}" dari Favorit?',
          style: GoogleFonts.poppins(fontSize: 13, color: _textMid),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('Batal', style: GoogleFonts.poppins(color: _textLight, fontWeight: FontWeight.w600)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: _redBadge,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            onPressed: () {
              Navigator.pop(ctx);
              _removeItem(index);
            },
            child: Text(
              'Hapus',
              style: GoogleFonts.poppins(color: _white, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }

  void _removeItem(int index) {
    if (index < 0 || index >= _wishlistItems.length) return;
    final book = _wishlistItems[index];
    setState(() {
      _wishlistItems.removeAt(index);
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('"${book.title}" dihapus dari Favorit'),
        action: SnackBarAction(
          label: 'Batal',
          textColor: Colors.pinkAccent,
          onPressed: () {
            ScaffoldMessenger.of(context).hideCurrentSnackBar();
            if (index >= 0 && index <= _wishlistItems.length) {
              setState(() {
                _wishlistItems.insert(index, book);
              });
            }
          },
        ),
      ),
    );
  }
  String _selectedSort = 'Abjad A-Z';
  final List<String> _sortOptions = ['Abjad A-Z', 'Abjad Z-A', 'Rating', 'Tahun'];

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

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
            onPressed: () {
              if (widget.onBackToHome != null) {
                widget.onBackToHome!();
              } else if (Navigator.canPop(context)) {
                Navigator.pop(context);
              }
            },
            icon: const Icon(Icons.arrow_back_ios_rounded, color: Colors.white, size: 20),
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'Favorit',
              style: GoogleFonts.poppins(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bgGrey,
      body: Column(
        children: [
          _buildCurvedHeader(context),
          _buildSearchAndFilterBar(),
          const SizedBox(height: 12),
          Expanded(
            child: _wishlistItems.isEmpty ? _buildEmptyState() : _buildWishlistList(),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchAndFilterBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: SearchFilterBar(
        controller: _searchController,
        hintText: 'Cari judul, penulis, atau kategori...',
        onSearchChanged: (v) => setState(() => _searchQuery = v),
        sortOptions: _sortOptions,
        selectedSort: _selectedSort,
        onSortChanged: (value) => setState(() => _selectedSort = value),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.favorite_border_rounded,
              size: 80,
              color: AppColors.textLight.withValues(alpha: 0.5),
            ).animate().scale(duration: 500.ms, curve: Curves.elasticOut),
            const SizedBox(height: 16),
            const Text(
              'Wishlist Kosong',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Jelajahi perpustakaan dan tambahkan buku favoritmu ke sini untuk dibaca nanti.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: () => Navigator.pushNamed(context, AppRoutes.search),
              child: const Text('Cari Buku'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildWishlistList() {
    var filtered = _wishlistItems
        .where((b) =>
            b.title.toString().toLowerCase().contains(_searchQuery.toString().toLowerCase()) ||
            b.author.toString().toLowerCase().contains(_searchQuery.toString().toLowerCase()) ||
            b.genre.toString().toLowerCase().contains(_searchQuery.toString().toLowerCase()))
        .toList();

    if (_selectedSort == 'Abjad A-Z') {
      filtered.sort((a, b) => a.title.compareTo(b.title));
    } else if (_selectedSort == 'Abjad Z-A') {
      filtered.sort((a, b) => b.title.compareTo(a.title));
    } else if (_selectedSort == 'Rating') {
      filtered.sort((a, b) => b.rating.compareTo(a.rating));
    } else if (_selectedSort == 'Tahun') {
      filtered.sort((a, b) => b.year.compareTo(a.year));
    }

    if (filtered.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.search_off_rounded, size: 48, color: _textLight),
            const SizedBox(height: 12),
            Text(
              'Buku tidak ditemukan',
              style: GoogleFonts.poppins(color: _textMid, fontSize: 13),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      physics: const BouncingScrollPhysics(),
      itemCount: filtered.length,
      itemBuilder: (context, index) {
        final book = filtered[index];
        return GestureDetector(
          onTap: () => Navigator.pushNamed(
            context,
            AppRoutes.bookDetail,
            arguments: book,
          ),
          child: Container(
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
                      child: book.coverUrl.isNotEmpty
                          ? Image.network(
                              book.coverUrl,
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) => _bookCoverPlaceholder(book.title),
                            )
                          : _bookCoverPlaceholder(book.title),
                    ),
                  ),
                  const SizedBox(width: 14),
                  // Book details
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          book.title,
                          style: GoogleFonts.poppins(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            color: _textDark,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        Text(
                          book.author,
                          style: GoogleFonts.poppins(
                            fontSize: 11,
                            color: _textMid,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 12,
                          runSpacing: 4,
                          children: [
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.bookmark_outline_rounded, size: 12, color: _textLight),
                                const SizedBox(width: 4),
                                Text(book.genre, style: GoogleFonts.poppins(fontSize: 10, color: _textMid)),
                              ],
                            ),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.check_circle_outline_rounded,
                                  size: 12,
                                  color: book.isAvailable ? _greenOk : _redBadge,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  book.isAvailable ? 'Tersedia' : 'Dipinjam',
                                  style: GoogleFonts.poppins(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w600,
                                    color: book.isAvailable ? _greenOk : _redBadge,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Text(
                              'Ditambahkan ke Favorit',
                              style: GoogleFonts.poppins(
                                fontSize: 9.5,
                                color: _textLight,
                              ),
                            ),
                            const Spacer(),
                            GestureDetector(
                              onTap: () {
                                _removeItem(index);
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text('"${book.title}" dihapus dari favorit.'),
                                    duration: const Duration(seconds: 2),
                                    action: SnackBarAction(
                                      label: 'Urungkan',
                                      textColor: Colors.amber,
                                      onPressed: () {
                                        setState(() {
                                          _wishlistItems.add(book);
                                        });
                                      },
                                    ),
                                  ),
                                );
                              },
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                decoration: BoxDecoration(
                                  color: _redBadge.withValues(alpha: 0.08),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(Icons.delete_outline_rounded, size: 13, color: _redBadge),
                                    const SizedBox(width: 4),
                                    Text(
                                      'Hapus',
                                      style: GoogleFonts.poppins(
                                        fontSize: 10,
                                        fontWeight: FontWeight.w600,
                                        color: _redBadge,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ).animate(delay: (index * 40).ms).fadeIn(duration: 350.ms).slideY(begin: 0.06);
      },
    );
  }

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

  void _showBorrowConfirmation(String title) {
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        backgroundColor: Colors.white,
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: const BoxDecoration(
                  color: _navy,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.menu_book_rounded,
                  color: _white,
                  size: 30,
                ),
              ),
              const SizedBox(height: 18),
              Text(
                'Konfirmasi Peminjaman',
                style: GoogleFonts.poppins(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: _textDark,
                ),
              ),
              const SizedBox(height: 12),
              RichText(
                textAlign: TextAlign.center,
                text: TextSpan(
                  style: GoogleFonts.poppins(
                    fontSize: 13,
                    color: _textMid,
                    height: 1.5,
                  ),
                  children: [
                    const TextSpan(text: 'Apakah Anda yakin ingin meminjam buku\n'),
                    TextSpan(
                      text: '"$title"',
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        color: _navy,
                      ),
                    ),
                    const TextSpan(text: '?'),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: SizedBox(
                      height: 44,
                      child: OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(color: Color(0xFFE0E5F2), width: 1.2),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(22),
                          ),
                        ),
                        onPressed: () => Navigator.pop(ctx),
                        child: Text(
                          'Batal',
                          style: GoogleFonts.poppins(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: _textLight,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: SizedBox(
                      height: 44,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _navy,
                          foregroundColor: _white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(22),
                          ),
                        ),
                        onPressed: () {
                          Navigator.pop(ctx);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              backgroundColor: _greenOk,
                              content: Text(
                                'Peminjaman "$title" berhasil diajukan!',
                                style: GoogleFonts.poppins(color: _white, fontWeight: FontWeight.w600),
                              ),
                            ),
                          );
                        },
                        child: Text(
                          'Ya, Pinjam',
                          style: GoogleFonts.poppins(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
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
}
