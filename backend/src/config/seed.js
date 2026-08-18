const { Buku, Mahasiswa, Reminder } = require('../models');
const bcrypt = require('bcryptjs');
const { Op } = require('sequelize');

const sampleBooks = [
  {
    id: '1',
    title: 'Laskar Pelangi',
    author: 'Andrea Hirata',
    genre: 'Fiksi',
    coverColor: '1A237E',
    coverUrl: 'https://upload.wikimedia.org/wikipedia/id/8/8e/Laskar_pelangi_sampul.jpg',
    year: 2005,
    synopsis: 'Kisah inspiratif tentang sepuluh anak Belitung yang berjuang untuk mendapatkan pendidikan meski dalam keterbatasan. Novel ini menggambarkan semangat, persahabatan, dan mimpi-mimpi besar yang tak pernah padam.',
    isAvailable: true,
    rating: 4.8,
    totalPages: 529,
    publisher: 'Bentang Pustaka',
    lokasi_rak: 'Rak Fiksi 01',
  },
  {
    id: '2',
    title: 'Bumi Manusia',
    author: 'Pramoedya Ananta Toer',
    genre: 'Sejarah',
    coverColor: '7B1FA2',
    coverUrl: 'https://covers.openlibrary.org/b/id/6643692-L.jpg',
    year: 1980,
    synopsis: 'Roman pertama dari Tetralogi Buru yang mengisahkan Minke, seorang pemuda Indonesia di era kolonial Belanda, dan perjuangannya melawan penindasan melalui jurnalisme dan pemikiran.',
    isAvailable: false,
    rating: 4.9,
    totalPages: 535,
    publisher: 'Hasta Mitra',
    lokasi_rak: 'Rak Sejarah 03',
  },
  {
    id: '3',
    title: 'Sapiens',
    author: 'Yuval Noah Harari',
    genre: 'Sains',
    coverColor: '1A2B5E',
    coverUrl: 'https://covers.openlibrary.org/b/isbn/9780062316097-L.jpg',
    year: 2011,
    synopsis: 'Sebuah narasi singkat tentang sejarah umat manusia dari zaman batu hingga era modern, mengeksplorasi bagaimana Homo Sapiens menjadi spesies paling dominan di bumi.',
    isAvailable: true,
    rating: 4.7,
    totalPages: 443,
    publisher: 'Harper',
    lokasi_rak: 'Rak Sains 02',
  },
  {
    id: '4',
    title: 'Atomic Habits',
    author: 'James Clear',
    genre: 'Self-Help',
    coverColor: '283593',
    coverUrl: 'https://covers.openlibrary.org/b/isbn/9780735211292-L.jpg',
    year: 2018,
    synopsis: 'Panduan praktis dan terbukti untuk membangun kebiasaan baik dan menghilangkan kebiasaan buruk. Buku ini menjelaskan bagaimana perubahan kecil yang konsisten dapat menghasilkan hasil yang luar biasa.',
    isAvailable: true,
    rating: 4.6,
    totalPages: 320,
    publisher: 'Avery',
    lokasi_rak: 'Rak Self-Help 01',
  },
  {
    id: '5',
    title: 'Negeri 5 Menara',
    author: 'Ahmad Fuadi',
    genre: 'Fiksi',
    coverColor: '4A148C',
    coverUrl: 'https://covers.openlibrary.org/b/id/14303993-L.jpg',
    year: 2009,
    synopsis: 'Kisah enam sahabat dari sebuah pesantren di Jawa Barat yang bermimpi meraih dunia. Dengan semangat "man jadda wajada", mereka berjuang mewujudkan mimpi-mimpi besar mereka.',
    isAvailable: true,
    rating: 4.5,
    totalPages: 423,
    publisher: 'Gramedia',
    lokasi_rak: 'Rak Fiksi 02',
  },
  {
    id: '6',
    title: 'The Alchemist',
    author: 'Paulo Coelho',
    genre: 'Fiksi',
    coverColor: '1A2B5E',
    coverUrl: 'https://covers.openlibrary.org/b/isbn/9780062315007-L.jpg',
    year: 1988,
    synopsis: 'Novel filosofis tentang seorang gembala muda Spanyol yang berkelana ke Mesir setelah bermimpi tentang harta karun. Sebuah perjalanan spiritual yang mengajarkan tentang makna hidup dan mengikuti "Legenda Pribadi" kita.',
    isAvailable: false,
    rating: 4.7,
    totalPages: 197,
    publisher: 'HarperOne',
    lokasi_rak: 'Rak Sastra Dunia 04',
  },
  {
    id: '7',
    title: 'Dune',
    author: 'Frank Herbert',
    genre: 'Sci-Fi',
    coverColor: '1565C0',
    coverUrl: 'https://covers.openlibrary.org/b/isbn/9780441172719-L.jpg',
    year: 1965,
    synopsis: 'Epik fiksi ilmiah tentang planet gurun Arrakis, satu-satunya sumber rempah paling berharga di alam semesta. Mengikuti petualangan Paul Atreides dalam labirin politik, agama, dan ekologi.',
    isAvailable: true,
    rating: 4.8,
    totalPages: 896,
    publisher: 'Chilton Books',
    lokasi_rak: 'Rak Fiksi Ilmiah 02',
  },
  {
    id: '8',
    title: 'Filosofi Teras',
    author: 'Henry Manampiring',
    genre: 'Filsafat',
    coverColor: '6A1B9A',
    coverUrl: 'https://upload.wikimedia.org/wikipedia/id/f/ff/Filsafat-teras-5c6141eec112fe4c8123aeb2.jpg',
    year: 2018,
    synopsis: 'Pengenalan filsafat Stoa dalam bahasa Indonesia yang ringan dan aplikatif. Mengajarkan cara hidup tenang dan bahagia di tengah dunia yang penuh stres dan ketidakpastian.',
    isAvailable: true,
    rating: 4.6,
    totalPages: 256,
    publisher: 'Kompas',
    lokasi_rak: 'Rak Filsafat 01',
  },
];

async function seedDatabase() {
  try {
    // 1. Seed or Update Books
    const bookCount = await Buku.count();
    if (bookCount === 0) {
      const mappedBooks = sampleBooks.map(book => ({
        id_buku: book.id,
        judul: book.title,
        penulis: book.author,
        kategori: book.genre,
        coverColor: book.coverColor,
        coverUrl: book.coverUrl,
        year: book.year,
        synopsis: book.synopsis,
        isAvailable: book.isAvailable,
        rating: book.rating,
        totalPages: book.totalPages,
        publisher: book.publisher,
        stok: 5,
        lokasi_rak: book.lokasi_rak || ('Rak A-' + book.id),
      }));
      
      await Buku.bulkCreate(mappedBooks);
      console.log('Sample books successfully seeded into the database.');
    } else {
      // Update existing books with reliable CDN cover URLs and shelf locations
      for (const book of sampleBooks) {
        await Buku.update(
          {
            coverUrl: book.coverUrl,
            lokasi_rak: book.lokasi_rak || ('Rak A-' + book.id),
          },
          { where: { id_buku: book.id } }
        );
      }
      console.log('Book cover URLs and shelf locations updated with high-availability CDN.');
    }

    // 2. Ensure default demo student account exists
    const mahasiswaCount = await Mahasiswa.count();
    if (mahasiswaCount === 0) {
      const hashedPassword = await bcrypt.hash('password123', 10);
      await Mahasiswa.create({
        id_mahasiswa: 'user_001',
        NIM: '225410101',
        nama: 'Andi Pratama',
        email: 'andi.pratama@email.com',
        password: hashedPassword,
        avatarInitials: 'AP',
        memberSince: 'Januari 2024',
        activeBorrowings: 0,
        totalBorrowed: 12,
        wishlistCount: 4,
        prodi: 'Informatika',
        telepon: '081234567890',
        alamat: 'Sleman, Yogyakarta',
      });
      console.log('Default demo student created (NPM: 225410101 / Password: password123)');
    } else {
      // Ensure all existing students without NIM have a valid NIM
      const studentsWithoutNIM = await Mahasiswa.findAll({
        where: {
          [Op.or]: [
            { NIM: null },
            { NIM: '' }
          ]
        }
      });
      for (let i = 0; i < studentsWithoutNIM.length; i++) {
        await studentsWithoutNIM[i].update({
          NIM: `225410${101 + i}`
        });
      }
    }

    // 3. Auto-cleanup bad reminders with 'undefined' title/bookTitle
    try {
      const badReminders = await Reminder.findAll({
        where: {
          [Op.or]: [
            { title: { [Op.like]: '%undefined%' } },
            { bookTitle: { [Op.like]: '%undefined%' } },
            { bookTitle: null }
          ],
          category: 'pengembalian',
          bookId: { [Op.ne]: null }
        }
      });

      if (badReminders.length > 0) {
        for (const r of badReminders) {
          if (r.bookId) {
            const b = await Buku.findByPk(r.bookId);
            if (b) {
              await r.update({
                title: `Kembalikan Buku: ${b.judul}`,
                bookTitle: b.judul
              });
            }
          }
        }
      }
    } catch (err) {
      console.error('Failed to auto-cleanup invalid reminders:', err.message);
    }
  } catch (error) {
    console.error('Failed to seed database:', error.message);
  }
}

module.exports = seedDatabase;
