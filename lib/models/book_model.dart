class BookModel {
  final String id;
  final String title;
  final String author;
  final String genre;
  final String coverColor; // hex color for placeholder
  final String coverUrl;   // remote image URL
  final int year;
  final String synopsis;
  final bool isAvailable;
  final double rating;
  final int totalPages;
  final String publisher;
  final String shelfLocation;
  final int stock;

  const BookModel({
    required this.id,
    required this.title,
    required this.author,
    required this.genre,
    required this.coverColor,
    this.coverUrl = '',
    required this.year,
    required this.synopsis,
    required this.isAvailable,
    required this.rating,
    required this.totalPages,
    required this.publisher,
    this.shelfLocation = 'Rak A-1',
    this.stock = 1,
  });

  BookModel copyWith({
    String? id,
    String? title,
    String? author,
    String? genre,
    String? coverColor,
    String? coverUrl,
    int? year,
    String? synopsis,
    bool? isAvailable,
    double? rating,
    int? totalPages,
    String? publisher,
    String? shelfLocation,
    int? stock,
  }) {
    return BookModel(
      id: id ?? this.id,
      title: title ?? this.title,
      author: author ?? this.author,
      genre: genre ?? this.genre,
      coverColor: coverColor ?? this.coverColor,
      coverUrl: coverUrl ?? this.coverUrl,
      year: year ?? this.year,
      synopsis: synopsis ?? this.synopsis,
      isAvailable: isAvailable ?? this.isAvailable,
      rating: rating ?? this.rating,
      totalPages: totalPages ?? this.totalPages,
      publisher: publisher ?? this.publisher,
      shelfLocation: shelfLocation ?? this.shelfLocation,
      stock: stock ?? this.stock,
    );
  }

  factory BookModel.fromJson(Map<String, dynamic> json) {
    return BookModel(
      id: (json['id'] ?? json['id_buku'] ?? '').toString(),
      title: (json['title'] ?? json['judul'] ?? '').toString(),
      author: (json['author'] ?? json['penulis'] ?? '').toString(),
      genre: (json['genre'] ?? json['kategori'] ?? '').toString(),
      coverColor: (json['coverColor'] ?? '1A2B5E').toString(),
      coverUrl: (json['coverUrl'] ?? '').toString(),
      year: (json['year'] as num?)?.toInt() ?? 2000,
      synopsis: (json['synopsis'] ?? '').toString(),
      isAvailable: json['isAvailable'] == true || json['isAvailable'] == 1,
      rating: (json['rating'] ?? 4.5).toDouble(),
      totalPages: (json['totalPages'] as num?)?.toInt() ?? 0,
      publisher: (json['publisher'] ?? '').toString(),
      shelfLocation: (json['shelfLocation'] ?? json['lokasi_rak'] ?? 'Rak A-1').toString(),
      stock: (json['stock'] ?? json['stok'] as num?)?.toInt() ?? 1,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'author': author,
      'genre': genre,
      'coverColor': coverColor,
      'coverUrl': coverUrl,
      'year': year,
      'synopsis': synopsis,
      'isAvailable': isAvailable,
      'rating': rating,
      'totalPages': totalPages,
      'publisher': publisher,
      'shelfLocation': shelfLocation,
      'stock': stock,
    };
  }
}

// Mock data
class BookData {
  static const List<BookModel> sampleBooks = [
    BookModel(
      id: '1',
      title: 'Laskar Pelangi',
      author: 'Andrea Hirata',
      genre: 'Fiksi',
      coverColor: '1A237E',
      coverUrl: 'https://upload.wikimedia.org/wikipedia/id/8/8e/Laskar_pelangi_sampul.jpg',
      year: 2005,
      synopsis:
          'Kisah inspiratif tentang sepuluh anak Belitung yang berjuang untuk mendapatkan pendidikan meski dalam keterbatasan. Novel ini menggambarkan semangat, persahabatan, dan mimpi-mimpi besar yang tak pernah padam.',
      isAvailable: true,
      rating: 4.8,
      totalPages: 529,
      publisher: 'Bentang Pustaka',
      shelfLocation: 'Rak Fiksi 01',
      stock: 3,
    ),
    BookModel(
      id: '2',
      title: 'Bumi Manusia',
      author: 'Pramoedya Ananta Toer',
      genre: 'Sejarah',
      coverColor: '7B1FA2',
      coverUrl: 'https://covers.openlibrary.org/b/id/6643692-L.jpg',
      year: 1980,
      synopsis:
          'Roman pertama dari Tetralogi Buru yang mengisahkan Minke, seorang pemuda Indonesia di era kolonial Belanda, dan perjuangannya melawan penindasan melalui jurnalisme dan pemikiran.',
      isAvailable: false,
      rating: 4.9,
      totalPages: 535,
      publisher: 'Hasta Mitra',
      shelfLocation: 'Rak Sejarah 03',
      stock: 0,
    ),
    BookModel(
      id: '3',
      title: 'Sapiens',
      author: 'Yuval Noah Harari',
      genre: 'Sains',
      coverColor: 'E91E8C',
      coverUrl: 'https://covers.openlibrary.org/b/isbn/9780062316097-L.jpg',
      year: 2011,
      synopsis:
          'Sebuah narasi singkat tentang sejarah umat manusia dari zaman batu hingga era modern, mengeksplorasi bagaimana Homo Sapiens menjadi spesies paling dominan di bumi.',
      isAvailable: true,
      rating: 4.7,
      totalPages: 443,
      publisher: 'Harper',
      shelfLocation: 'Rak Sains 02',
      stock: 2,
    ),
    BookModel(
      id: '4',
      title: 'Atomic Habits',
      author: 'James Clear',
      genre: 'Self-Help',
      coverColor: '283593',
      coverUrl: 'https://covers.openlibrary.org/b/isbn/9780735211292-L.jpg',
      year: 2018,
      synopsis:
          'Panduan praktis dan terbukti untuk membangun kebiasaan baik dan menghilangkan kebiasaan buruk. Buku ini menjelaskan bagaimana perubahan kecil yang konsisten dapat menghasilkan hasil yang luar biasa.',
      isAvailable: true,
      rating: 4.6,
      totalPages: 320,
      publisher: 'Avery',
      shelfLocation: 'Rak Pengembangan Diri 01',
      stock: 4,
    ),
    BookModel(
      id: '5',
      title: 'Negeri 5 Menara',
      author: 'Ahmad Fuadi',
      genre: 'Fiksi',
      coverColor: '4A148C',
      coverUrl: 'https://covers.openlibrary.org/b/id/14303993-L.jpg',
      year: 2009,
      synopsis:
          'Kisah enam sahabat dari sebuah pesantren di Jawa Barat yang bermimpi meraih dunia. Dengan semangat "man jadda wajada", mereka berjuang mewujudkan mimpi-mimpi besar mereka.',
      isAvailable: true,
      rating: 4.5,
      totalPages: 423,
      publisher: 'Gramedia',
      shelfLocation: 'Rak Fiksi 02',
      stock: 2,
    ),
    BookModel(
      id: '6',
      title: 'The Alchemist',
      author: 'Paulo Coelho',
      genre: 'Fiksi',
      coverColor: '880E4F',
      coverUrl: 'https://covers.openlibrary.org/b/isbn/9780062315007-L.jpg',
      year: 1988,
      synopsis:
          'Novel filosofis tentang seorang gembala muda Spanyol yang berkelana ke Mesir setelah bermimpi tentang harta karun. Sebuah perjalanan spiritual yang mengajarkan tentang makna hidup dan mengikuti "Legenda Pribadi" kita.',
      isAvailable: false,
      rating: 4.7,
      totalPages: 197,
      publisher: 'HarperOne',
      shelfLocation: 'Rak Sastra Dunia 04',
      stock: 0,
    ),
    BookModel(
      id: '7',
      title: 'Dune',
      author: 'Frank Herbert',
      genre: 'Sci-Fi',
      coverColor: '1565C0',
      coverUrl: 'https://covers.openlibrary.org/b/isbn/9780441172719-L.jpg',
      year: 1965,
      synopsis:
          'Epik fiksi ilmiah tentang planet gurun Arrakis, satu-satunya sumber rempah paling berharga di alam semesta. Mengikuti petualangan Paul Atreides dalam labirin politik, agama, dan ekologi.',
      isAvailable: true,
      rating: 4.8,
      totalPages: 896,
      publisher: 'Chilton Books',
      shelfLocation: 'Rak Fiksi Ilmiah 02',
      stock: 1,
    ),
    BookModel(
      id: '8',
      title: 'Filosofi Teras',
      author: 'Henry Manampiring',
      genre: 'Filsafat',
      coverColor: '6A1B9A',
      coverUrl: 'https://upload.wikimedia.org/wikipedia/id/f/ff/Filsafat-teras-5c6141eec112fe4c8123aeb2.jpg',
      year: 2018,
      synopsis:
          'Pengenalan filsafat Stoa dalam bahasa Indonesia yang ringan dan aplikatif. Mengajarkan cara hidup tenang dan bahagia di tengah dunia yang penuh stres dan ketidakpastian.',
      isAvailable: true,
      rating: 4.6,
      totalPages: 256,
      publisher: 'Kompas',
      shelfLocation: 'Rak Filsafat 01',
      stock: 5,
    ),
  ];
}
