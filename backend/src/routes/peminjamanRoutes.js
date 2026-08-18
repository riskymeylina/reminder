const express = require('express');
const router = express.Router();
const { Peminjaman, Buku, Reminder, Mahasiswa, Notification } = require('../models');
const auth = require('../middlewares/auth');

const mapBukuToBook = (buku) => {
  if (!buku) return null;
  return {
    id: buku.id_buku,
    title: buku.judul,
    author: buku.penulis,
    genre: buku.kategori,
    coverColor: buku.coverColor,
    coverUrl: buku.coverUrl,
    year: buku.year,
    synopsis: buku.synopsis,
    isAvailable: buku.isAvailable,
    rating: buku.rating,
    totalPages: buku.totalPages,
    publisher: buku.publisher,
    stok: buku.stok,
    lokasi_rak: buku.lokasi_rak || 'Rak A-1',
    shelfLocation: buku.lokasi_rak || 'Rak A-1',
  };
};

// GET /api/peminjaman — get active borrowings for the logged-in student
router.get('/', auth, async (req, res) => {
  try {
    const borrowings = await Peminjaman.findAll({
      where: { id_mahasiswa: req.user.id },
      include: [{ model: Buku, as: 'buku' }],
      order: [['tgl_jatuh_tempo', 'ASC']],
    });
    const mapped = borrowings.map(b => {
      const plain = b.get({ plain: true });
      if (plain.buku) {
        plain.buku = mapBukuToBook(plain.buku);
      }
      return plain;
    });
    res.json(mapped);
  } catch (error) {
    res.status(500).json({ message: 'Gagal mengambil data peminjaman.', error: error.message });
  }
});

// POST /api/peminjaman — create a new borrowing
router.post('/', auth, async (req, res) => {
  try {
    const { id_buku, tgl_pinjam, tgl_jatuh_tempo } = req.body;
    if (!id_buku || !tgl_pinjam || !tgl_jatuh_tempo) {
      return res.status(400).json({ message: 'id_buku, tgl_pinjam, dan tgl_jatuh_tempo wajib diisi.' });
    }

    const book = await Buku.findByPk(id_buku);
    if (!book) {
      return res.status(404).json({ message: 'Buku tidak ditemukan.' });
    }

    if (!book.isAvailable) {
      return res.status(400).json({ message: 'Buku sedang tidak tersedia untuk dipinjam.' });
    }

    const peminjaman = await Peminjaman.create({
      id_mahasiswa: req.user.id,
      id_buku,
      tgl_pinjam,
      tgl_jatuh_tempo,
      status: 'dipinjam',
    });

    // Update book status and stock
    const newStock = Math.max(0, (book.stok || 1) - 1);
    await book.update({
      isAvailable: false,
      stok: newStock,
    });

    // Update student borrowing stats
    try {
      const student = await Mahasiswa.findByPk(req.user.id);
      if (student) {
        await student.update({
          activeBorrowings: (student.activeBorrowings || 0) + 1,
          totalBorrowed: (student.totalBorrowed || 0) + 1,
        });
      }
    } catch (err) {
      console.error('Error updating student stats:', err);
    }

    // Automatically create a Reminder for the borrowing
    try {
      const dueDate = new Date(tgl_jatuh_tempo);
      const formattedDate = dueDate.toLocaleDateString('id-ID', {
        day: 'numeric',
        month: 'long',
        year: 'numeric'
      });
      await Reminder.create({
        userId: req.user.id,
        title: `Kembalikan Buku: ${book.judul}`,
        dateTime: dueDate,
        category: 'pengembalian',
        isActive: true,
        bookId: id_buku.toString(),
        bookTitle: book.judul,
        notes: `Batas pengembalian buku: ${formattedDate}. Silakan kembalikan tepat waktu untuk menghindari denda.`,
      });

      // Create in-app Notification for the loan
      await Notification.create({
        userId: req.user.id,
        title: `Peminjaman Berhasil`,
        message: `Kamu berhasil meminjam buku "${book.judul}". Batas pengembalian: ${formattedDate}.`,
        type: 'peminjaman',
        isRead: false,
      });
    } catch (err) {
      console.error('Error automatically creating reminder or notification:', err);
    }

    res.status(201).json(peminjaman);
  } catch (error) {
    res.status(500).json({ message: 'Gagal membuat peminjaman.', error: error.message });
  }
});

// PUT /api/peminjaman/:id/return — mark as returned
router.put('/:id/return', auth, async (req, res) => {
  try {
    const p = await Peminjaman.findOne({
      where: { id_peminjaman: req.params.id, id_mahasiswa: req.user.id },
    });
    if (!p) return res.status(404).json({ message: 'Peminjaman tidak ditemukan.' });

    const now = new Date();
    const isLate = now > new Date(p.tgl_jatuh_tempo);
    await p.update({ status: isLate ? 'terlambat' : 'dikembalikan', tgl_kembali: now });

    // Update book status and stock
    let bookTitle = 'Buku';
    try {
      const book = await Buku.findByPk(p.id_buku);
      if (book) {
        bookTitle = book.judul;
        await book.update({
          isAvailable: true,
          stok: (book.stok || 0) + 1,
        });
      }
    } catch (err) {
      console.error('Error updating book availability on return:', err);
    }

    // Update student borrowing stats
    try {
      const student = await Mahasiswa.findByPk(req.user.id);
      if (student) {
        await student.update({
          activeBorrowings: Math.max(0, (student.activeBorrowings || 1) - 1),
        });
      }
    } catch (err) {
      console.error('Error updating student stats on return:', err);
    }

    // Automatically deactivate corresponding active reminder
    try {
      await Reminder.update(
        { isActive: false },
        {
          where: {
            userId: req.user.id,
            bookId: p.id_buku.toString(),
            category: 'pengembalian',
            isActive: true,
          }
        }
      );

      // Create in-app Notification for the return
      await Notification.create({
        userId: req.user.id,
        title: `Pengembalian Berhasil`,
        message: `Buku "${bookTitle}" telah berhasil dikembalikan ke perpustakaan. Terima kasih!`,
        type: 'peminjaman',
        isRead: false,
      });
    } catch (err) {
      console.error('Error automatically updating reminder or notification:', err);
    }

    res.json(p);
  } catch (error) {
    res.status(500).json({ message: 'Gagal memperbarui status peminjaman.', error: error.message });
  }
});

module.exports = router;
