import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:table_calendar/table_calendar.dart';
import '../../models/reminder_model.dart';

import 'dart:convert';
import '../../core/services/api_service.dart';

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
const _orangeTag  = Color(0xFFFFF3E0);
const _orangeText = Color(0xFFE65100);

class ReminderScreen extends StatefulWidget {
  const ReminderScreen({super.key});

  @override
  State<ReminderScreen> createState() => _ReminderScreenState();
}

class _ReminderScreenState extends State<ReminderScreen> {
  CalendarFormat _calendarFormat = CalendarFormat.month;
  DateTime _focusedDay = DateTime.now();
  DateTime? _selectedDay;

  List<ReminderModel> _reminders = [];
  bool _isLoading = false;
  final _titleController = TextEditingController();
  final _notesController = TextEditingController();
  ReminderCategory _selectedCategory = ReminderCategory.pengembalian;
  String _activeTab = 'Kalender'; // 'Kalender' or 'Cerdas'
  bool _initializedArgs = false;

  @override
  void initState() {
    super.initState();
    _selectedDay = _focusedDay;
    _fetchReminders();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initializedArgs) {
      final args = ModalRoute.of(context)?.settings.arguments;
      if (args == 'Cerdas') {
        _activeTab = 'Cerdas';
      } else if (args == 'Kalender') {
        _activeTab = 'Kalender';
      }
      _initializedArgs = true;
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _fetchReminders() async {
    setState(() => _isLoading = true);
    try {
      final response = await ApiService.get('/reminders');
      if (response.statusCode == 200) {
        final List<dynamic> data = jsonDecode(response.body);
        setState(() {
          _reminders = data.map((json) => ReminderModel.fromJson(json)).toList();
        });
      }
    } catch (e) {
      debugPrint('Error loading reminders: $e');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  List<ReminderModel> _getRemindersForDay(DateTime day) {
    return _reminders.where((reminder) {
      return isSameDay(reminder.dateTime, day);
    }).toList();
  }

  void _addReminder() {
    _titleController.clear();
    _notesController.clear();
    _selectedCategory = ReminderCategory.lainnya;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Container(
              padding: EdgeInsets.fromLTRB(
                24, 20, 24,
                MediaQuery.of(context).viewInsets.bottom + 24,
              ),
              decoration: const BoxDecoration(
                color: _white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 44,
                        height: 5,
                        decoration: BoxDecoration(
                          color: _cardGrey,
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    Text(
                      'Tambah Pengingat Baru',
                      style: GoogleFonts.poppins(
                        fontSize: 16.5,
                        fontWeight: FontWeight.w700,
                        color: _textDark,
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: _titleController,
                      style: GoogleFonts.poppins(fontSize: 13.5, color: _textDark),
                      decoration: InputDecoration(
                        labelText: 'Judul Pengingat',
                        labelStyle: GoogleFonts.poppins(color: _textMid, fontSize: 13),
                        hintText: 'Misal: Mengerjakan tugas kuliah',
                        hintStyle: GoogleFonts.poppins(color: _textLight, fontSize: 13),
                        filled: true,
                        fillColor: _bgGrey,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: _notesController,
                      style: GoogleFonts.poppins(fontSize: 13.5, color: _textDark),
                      maxLines: 2,
                      decoration: InputDecoration(
                        labelText: 'Catatan detail (Opsional)',
                        labelStyle: GoogleFonts.poppins(color: _textMid, fontSize: 13),
                        hintText: 'Tambahkan detail...',
                        hintStyle: GoogleFonts.poppins(color: _textLight, fontSize: 13),
                        filled: true,
                        fillColor: _bgGrey,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    Text(
                      'Kategori',
                      style: GoogleFonts.poppins(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: _textDark,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: ReminderCategory.values.map((category) {
                        final isSel = _selectedCategory == category;
                        return ChoiceChip(
                          label: Text(
                            category == ReminderCategory.pengembalian
                                ? 'Pengembalian'
                                : category == ReminderCategory.pickup
                                    ? 'Pengambilan'
                                    : category == ReminderCategory.info
                                        ? 'Informasi'
                                        : 'Lainnya',
                            style: GoogleFonts.poppins(
                              color: isSel ? _white : _textMid,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          selected: isSel,
                          selectedColor: _navy,
                          backgroundColor: _cardGrey,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                            side: BorderSide.none,
                          ),
                          onSelected: (selected) {
                            if (selected) {
                              setModalState(() {
                                _selectedCategory = category;
                              });
                            }
                          },
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 26),
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _navy,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        onPressed: () async {
                          if (_titleController.text.trim().isEmpty) return;
                          
                          String catStr;
                          switch (_selectedCategory) {
                            case ReminderCategory.pengembalian:
                              catStr = 'pengembalian';
                              break;
                            case ReminderCategory.pickup:
                              catStr = 'pickup';
                              break;
                            case ReminderCategory.info:
                              catStr = 'info';
                              break;
                            case ReminderCategory.lainnya:
                              catStr = 'lainnya';
                              break;
                          }

                          try {
                            final response = await ApiService.post('/reminders', {
                              'title': _titleController.text,
                              'dateTime': (_selectedDay ?? DateTime.now()).toIso8601String(),
                              'category': catStr,
                              'notes': _notesController.text.isNotEmpty ? _notesController.text : null,
                            });

                            if (response.statusCode == 201) {
                              _fetchReminders();
                              _titleController.clear();
                              _notesController.clear();
                              if (mounted) {
                                Navigator.pop(context);
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    backgroundColor: _greenOk,
                                    content: Text('✅ Reminder berhasil ditambahkan'),
                                  ),
                                );
                              }
                            }
                          } catch (e) {
                            debugPrint('Error adding reminder: $e');
                          }
                        },
                        child: Text(
                          'Simpan Pengingat',
                          style: GoogleFonts.poppins(
                            color: _white,
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _toggleReminderActive(ReminderModel reminder) async {
    try {
      final response = await ApiService.put('/reminders/${reminder.id}', {
        'isActive': !reminder.isActive,
      });
      if (response.statusCode == 200) {
        _fetchReminders();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              backgroundColor: _greenOk,
              content: Text(!reminder.isActive ? '🔄 Pengingat diaktifkan kembali' : '✅ Pengingat diselesaikan'),
            ),
          );
        }
      }
    } catch (e) {
      debugPrint('Error toggling reminder status: $e');
    }
  }

  void _editReminder(ReminderModel reminder) {
    _titleController.text = reminder.title;
    _notesController.text = reminder.notes ?? '';
    _selectedCategory = reminder.category;
    _selectedDay = reminder.dateTime;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Container(
              padding: EdgeInsets.fromLTRB(
                24, 20, 24,
                MediaQuery.of(context).viewInsets.bottom + 24,
              ),
              decoration: const BoxDecoration(
                color: _white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 44,
                        height: 5,
                        decoration: BoxDecoration(
                          color: _cardGrey,
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    Text(
                      'Edit Pengingat',
                      style: GoogleFonts.poppins(
                        fontSize: 16.5,
                        fontWeight: FontWeight.w700,
                        color: _textDark,
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: _titleController,
                      style: GoogleFonts.poppins(fontSize: 13.5, color: _textDark),
                      decoration: InputDecoration(
                        labelText: 'Judul Pengingat',
                        labelStyle: GoogleFonts.poppins(color: _textMid, fontSize: 13),
                        filled: true,
                        fillColor: _bgGrey,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: _notesController,
                      style: GoogleFonts.poppins(fontSize: 13.5, color: _textDark),
                      maxLines: 2,
                      decoration: InputDecoration(
                        labelText: 'Catatan detail (Opsional)',
                        labelStyle: GoogleFonts.poppins(color: _textMid, fontSize: 13),
                        filled: true,
                        fillColor: _bgGrey,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    Text(
                      'Kategori',
                      style: GoogleFonts.poppins(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: _textDark,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: ReminderCategory.values.map((category) {
                        final isSel = _selectedCategory == category;
                        return ChoiceChip(
                          label: Text(
                            category == ReminderCategory.pengembalian
                                ? 'Pengembalian'
                                : category == ReminderCategory.pickup
                                    ? 'Pengambilan'
                                    : category == ReminderCategory.info
                                        ? 'Informasi'
                                        : 'Lainnya',
                            style: GoogleFonts.poppins(
                              color: isSel ? _white : _textMid,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          selected: isSel,
                          selectedColor: _navy,
                          backgroundColor: _cardGrey,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                            side: BorderSide.none,
                          ),
                          onSelected: (selected) {
                            if (selected) {
                              setModalState(() {
                                _selectedCategory = category;
                              });
                            }
                          },
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 26),
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _navy,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        onPressed: () async {
                          if (_titleController.text.trim().isEmpty) return;
                          
                          String catStr;
                          switch (_selectedCategory) {
                            case ReminderCategory.pengembalian:
                              catStr = 'pengembalian';
                              break;
                            case ReminderCategory.pickup:
                              catStr = 'pickup';
                              break;
                            case ReminderCategory.info:
                              catStr = 'info';
                              break;
                            case ReminderCategory.lainnya:
                              catStr = 'lainnya';
                              break;
                          }

                          try {
                            final response = await ApiService.put('/reminders/${reminder.id}', {
                              'title': _titleController.text,
                              'dateTime': (_selectedDay ?? reminder.dateTime).toIso8601String(),
                              'category': catStr,
                              'notes': _notesController.text.isNotEmpty ? _notesController.text : null,
                            });

                            if (response.statusCode == 200) {
                              _fetchReminders();
                              _titleController.clear();
                              _notesController.clear();
                              if (mounted) {
                                Navigator.pop(context);
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    backgroundColor: _greenOk,
                                    content: Text('✅ Pengingat berhasil diperbarui'),
                                  ),
                                );
                              }
                            }
                          } catch (e) {
                            debugPrint('Error updating reminder: $e');
                          }
                        },
                        child: Text(
                          'Simpan Perubahan',
                          style: GoogleFonts.poppins(
                            color: _white,
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Future<bool> _checkCanDelete(ReminderModel r) async {
    if (r.category == ReminderCategory.pengembalian && r.bookId != null) {
      try {
        final response = await ApiService.get('/peminjaman');
        if (response.statusCode == 200) {
          final List<dynamic> borrowings = jsonDecode(response.body);
          final hasActiveBorrow = borrowings.any((b) =>
              b['id_buku'].toString() == r.bookId &&
              b['status'].toString().toLowerCase() != 'dikembalikan');

          if (hasActiveBorrow) {
            if (mounted) {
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
                            color: Color(0xFFFFECEB),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.warning_amber_rounded,
                            color: _redBadge,
                            size: 32,
                          ),
                        ),
                        const SizedBox(height: 18),
                        Text(
                          'Gagal Menghapus',
                          style: GoogleFonts.poppins(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: _textDark,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'Anda belum mengembalikan buku "${r.bookTitle ?? r.title}". Silakan lakukan pengembalian buku terlebih dahulu untuk menghapus pengingat ini.',
                          textAlign: TextAlign.center,
                          style: GoogleFonts.poppins(
                            fontSize: 13,
                            color: _textMid,
                            height: 1.5,
                          ),
                        ),
                        const SizedBox(height: 24),
                        SizedBox(
                          width: double.infinity,
                          height: 44,
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: _navy,
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(22),
                              ),
                            ),
                            onPressed: () => Navigator.pop(ctx),
                            child: Text(
                              'Mengerti',
                              style: GoogleFonts.poppins(
                                color: _white,
                                fontWeight: FontWeight.w700,
                                fontSize: 13,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }
            return false;
          }
        }
      } catch (e) {
        debugPrint('Error checking borrowing status: $e');
      }
    }
    return true;
  }

  void _deleteReminder(String id) async {
    ReminderModel? r;
    for (var rem in _reminders) {
      if (rem.id == id) {
        r = rem;
        break;
      }
    }
    if (r != null) {
      bool canDelete = await _checkCanDelete(r);
      if (!canDelete) return;
    }

    try {
      final response = await ApiService.delete('/reminders/$id');
      if (response.statusCode == 200) {
        _fetchReminders();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              backgroundColor: _navy,
              content: Text('Pengingat telah dihapus'),
            ),
          );
        }
      }
    } catch (e) {
      debugPrint('Error deleting reminder: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final dailyReminders = _getRemindersForDay(_selectedDay ?? _focusedDay);

    return Scaffold(
      backgroundColor: _bgGrey,
      floatingActionButton: _activeTab == 'Kalender'
          ? FloatingActionButton(
              onPressed: _addReminder,
              backgroundColor: _navy,
              elevation: 6,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              child: const Icon(Icons.add_rounded, size: 28, color: _white),
            )
          : null,
      body: Column(
        children: [
          _buildCurvedHeader(context),
          _buildTabSelector(),
          Expanded(
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              child: _activeTab == 'Kalender'
                  ? Column(
                      children: [
                        // TableCalendar Card Layout
                        Container(
                          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                          decoration: BoxDecoration(
                            color: _white,
                            borderRadius: BorderRadius.circular(24),
                            boxShadow: [
                              BoxShadow(
                                color: _navy.withValues(alpha: 0.05),
                                blurRadius: 12,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: TableCalendar(
                            firstDay: DateTime.utc(2023, 1, 1),
                            lastDay: DateTime.utc(2030, 12, 31),
                            focusedDay: _focusedDay,
                            calendarFormat: _calendarFormat,
                            selectedDayPredicate: (day) => isSameDay(_selectedDay, day),
                            onDaySelected: (selectedDay, focusedDay) {
                              setState(() {
                                _selectedDay = selectedDay;
                                _focusedDay = focusedDay;
                              });
                            },
                            onFormatChanged: (format) {
                              setState(() {
                                _calendarFormat = format;
                              });
                            },
                            eventLoader: _getRemindersForDay,
                            calendarStyle: CalendarStyle(
                              todayDecoration: BoxDecoration(
                                color: _navyLight.withValues(alpha: 0.15),
                                shape: BoxShape.circle,
                                border: Border.all(color: _navyLight, width: 1.5),
                              ),
                              todayTextStyle: GoogleFonts.poppins(
                                color: _navyLight,
                                fontWeight: FontWeight.w700,
                                fontSize: 13,
                              ),
                              selectedDecoration: const BoxDecoration(
                                color: _navy,
                                shape: BoxShape.circle,
                              ),
                              selectedTextStyle: GoogleFonts.poppins(
                                color: _white,
                                fontWeight: FontWeight.w700,
                                fontSize: 13,
                              ),
                              defaultTextStyle: GoogleFonts.poppins(
                                fontSize: 12.5,
                                color: _textDark,
                                fontWeight: FontWeight.w500,
                              ),
                              weekendTextStyle: GoogleFonts.poppins(
                                fontSize: 12.5,
                                color: _redBadge,
                                fontWeight: FontWeight.w500,
                              ),
                              markersAlignment: Alignment.bottomCenter,
                              markerSize: 6,
                              markerDecoration: const BoxDecoration(
                                color: Color(0xFFFFD166),
                                shape: BoxShape.circle,
                              ),
                            ),
                            headerStyle: HeaderStyle(
                              formatButtonVisible: false,
                              titleCentered: true,
                              titleTextStyle: GoogleFonts.poppins(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w700,
                                color: _textDark,
                              ),
                              leftChevronIcon: const Icon(Icons.chevron_left_rounded, color: _textMid),
                              rightChevronIcon: const Icon(Icons.chevron_right_rounded, color: _textMid),
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        // Selected Day Header
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          child: Row(
                            children: [
                              const Icon(Icons.alarm_on_rounded, color: _navy, size: 20),
                              const SizedBox(width: 8),
                              Text(
                                'Jadwal Hari Ini',
                                style: GoogleFonts.poppins(
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w700,
                                  color: _textDark,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                        // Reminders List
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: _isLoading
                              ? const Center(
                                  child: Padding(
                                    padding: EdgeInsets.symmetric(vertical: 24),
                                    child: CircularProgressIndicator(color: _navy),
                                  ),
                                )
                              : dailyReminders.isEmpty
                                  ? _buildEmptyState()
                                  : ListView.builder(
                                      shrinkWrap: true,
                                      physics: const NeverScrollableScrollPhysics(),
                                      itemCount: dailyReminders.length,
                                      itemBuilder: (context, index) {
                                        final reminder = dailyReminders[index];
                                        final bool isManual = reminder.bookId == null;
                                        if (isManual) {
                                          return Dismissible(
                                            key: Key(reminder.id),
                                            direction: DismissDirection.endToStart,
                                            confirmDismiss: (_) => _checkCanDelete(reminder),
                                            background: Container(
                                              alignment: Alignment.centerRight,
                                              padding: const EdgeInsets.only(right: 20),
                                              decoration: BoxDecoration(
                                                color: _redBadge,
                                                borderRadius: BorderRadius.circular(18),
                                              ),
                                              child: const Icon(Icons.delete_outline_rounded, color: _white, size: 26),
                                            ),
                                            onDismissed: (_) => _deleteReminder(reminder.id),
                                            child: _buildReminderCard(reminder, isReadOnly: false),
                                          );
                                        } else {
                                          return _buildReminderCard(reminder, isReadOnly: true);
                                        }
                                      },
                                    ),
                        ),
                        const SizedBox(height: 32),
                      ],
                    )
                  : _buildCerdasView(),
            ),
          ),
        ],
      ),
    );
  }

  // ─── Floating Curved Header ──────────────────────────────────────────────
  Widget _buildCurvedHeader(BuildContext context) {
    final top = MediaQuery.of(context).padding.top;
    final now = DateTime.now();
    final todayDate = DateTime(now.year, now.month, now.day);
    final activeCount = _reminders.where((r) {
      if (!r.isActive) return false;
      final targetDate = DateTime(r.dateTime.year, r.dateTime.month, r.dateTime.day);
      final diff = targetDate.difference(todayDate).inDays;
      return diff <= 3;
    }).length;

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
            child: Text(
              'Pengingat',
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

  Widget _buildTabSelector() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: _cardGrey,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Expanded(
              child: GestureDetector(
                onTap: () => setState(() => _activeTab = 'Kalender'),
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  decoration: BoxDecoration(
                    color: _activeTab == 'Kalender' ? _navy : Colors.transparent,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Center(
                    child: Text(
                      'Kalender & Jadwal',
                      style: GoogleFonts.poppins(
                        color: _activeTab == 'Kalender' ? _white : _textMid,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Expanded(
              child: GestureDetector(
                onTap: () => setState(() => _activeTab = 'Cerdas'),
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  decoration: BoxDecoration(
                    color: _activeTab == 'Cerdas' ? _navy : Colors.transparent,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Center(
                    child: Text(
                      'Pengingat Cerdas',
                      style: GoogleFonts.poppins(
                        color: _activeTab == 'Cerdas' ? _white : _textMid,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCerdasView() {
    if (_isLoading) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: 40),
          child: CircularProgressIndicator(color: _navy),
        ),
      );
    }
    final now = DateTime.now();
    final todayDate = DateTime(now.year, now.month, now.day);

    // Filter active reminders
    final active = _reminders.where((r) => r.isActive).toList();

    // 1. Priorities (overdue or due <= 3 days) - ONLY automatic!
    final priorities = active.where((r) {
      if (r.bookId == null) return false;
      final targetDate = DateTime(r.dateTime.year, r.dateTime.month, r.dateTime.day);
      final diff = targetDate.difference(todayDate).inDays;
      return diff <= 3;
    }).toList();

    // Sort priorities so overdue comes first
    priorities.sort((a, b) => a.dateTime.compareTo(b.dateTime));

    // 2. Automatic reminders (peminjaman buku)
    final autoReminders = active.where((r) => r.category == ReminderCategory.pengembalian && r.bookId != null).toList();

    // 3. Manual reminders (created by user) - NOT SHOWN in Cerdas View

    // 4. Generate recommendations based on active borrowings
    final recommendations = <String>[];
    for (var r in autoReminders) {
      final targetDate = DateTime(r.dateTime.year, r.dateTime.month, r.dateTime.day);
      final diff = targetDate.difference(todayDate).inDays;
      if (diff < 0) {
        recommendations.add('⚠️ PENTING: Buku "${r.bookTitle ?? r.title}" terlambat dikembalikan selama ${diff.abs()} hari! Segera kembalikan ke meja petugas.');
      } else if (diff == 0) {
        recommendations.add('⏰ HARI INI: Batas akhir pengembalian buku "${r.bookTitle ?? r.title}". Harap kembalikan hari ini.');
      } else if (diff <= 3) {
        recommendations.add('⏳ JATUH TEMPO DEKAT: Buku "${r.bookTitle ?? r.title}" harus dikembalikan dalam $diff hari.');
      }
    }

    // Default wishlist recommendation
    recommendations.add('💡 TIPS: Buku "Laut Bercerita" di Favorit Anda saat ini tersedia! Pinjam sekarang melalui menu Peminjaman.');

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Section Recommendations
          if (recommendations.isNotEmpty) ...[
            const SizedBox(height: 8),
            _sectionHeader(Icons.notifications_active_rounded, 'Status Tenggat Pengembalian'),
            const SizedBox(height: 8),
            ...recommendations.map((rec) => Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: rec.startsWith('⚠️') 
                        ? const Color(0xFFFFECEB) 
                        : (rec.startsWith('⏰') ? const Color(0xFFFFF3E0) : const Color(0xFFE3F2FD)),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: rec.startsWith('⚠️') 
                          ? _redBadge.withValues(alpha: 0.3) 
                          : (rec.startsWith('⏰') ? _orangeText.withValues(alpha: 0.3) : _blueText.withValues(alpha: 0.3)),
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        rec.startsWith('⚠️') 
                            ? Icons.warning_amber_rounded 
                            : (rec.startsWith('⏰') ? Icons.access_time_rounded : Icons.info_outline_rounded),
                        color: rec.startsWith('⚠️') ? _redBadge : (rec.startsWith('⏰') ? _orangeText : _blueText),
                        size: 18,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          rec.replaceAll(RegExp(r'^[^\s]+\s'), ''), // remove emoji prefix
                          style: GoogleFonts.poppins(
                            fontSize: 11.5,
                            color: _textDark,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                )),
            const SizedBox(height: 16),
          ],

          // Section Priorities
          if (priorities.isNotEmpty) ...[
            _sectionHeader(Icons.priority_high_rounded, 'Prioritas Utama'),
            const SizedBox(height: 8),
            ...priorities.map((r) => _buildReminderCard(r, isReadOnly: true)),
            const SizedBox(height: 16),
          ],

          // Section Automatic
          _sectionHeader(Icons.schedule_rounded, 'Pengingat Peminjaman Buku'),
          const SizedBox(height: 8),
          if (autoReminders.isEmpty)
            _emptySection('Belum ada pengingat peminjaman aktif')
          else
            ...autoReminders.map((r) => _buildReminderCard(r, isReadOnly: true)),
          const SizedBox(height: 32),
        ],
      ),
    );
  }

  Widget _sectionHeader(IconData icon, String title) {
    return Row(
      children: [
        Icon(icon, color: _navy, size: 18),
        const SizedBox(width: 8),
        Text(
          title,
          style: GoogleFonts.poppins(
            fontSize: 13.5,
            fontWeight: FontWeight.w700,
            color: _textDark,
          ),
        ),
      ],
    );
  }

  Widget _emptySection(String text) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _white,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: GoogleFonts.poppins(fontSize: 11.5, color: _textLight, fontWeight: FontWeight.w500),
      ),
    );
  }

  Widget _buildReminderCard(ReminderModel reminder, {bool isReadOnly = false}) {
    Color tagBg = _blueTag;
    Color tagText = _blueText;
    IconData icon = Icons.info_outline_rounded;

    if (reminder.category == ReminderCategory.pengembalian) {
      tagBg = _redBadge.withValues(alpha: 0.10);
      tagText = _redBadge;
      icon = Icons.assignment_return_rounded;
    } else if (reminder.category == ReminderCategory.pickup) {
      tagBg = _greenOk.withValues(alpha: 0.10);
      tagText = _greenOk;
      icon = Icons.shopping_bag_rounded;
    } else if (reminder.category == ReminderCategory.info) {
      tagBg = _orangeTag;
      tagText = _orangeText;
      icon = Icons.bookmark_added_rounded;
    }

    final bool isManual = reminder.bookId == null;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.fromLTRB(10, 14, 14, 14),
      decoration: BoxDecoration(
        color: _white,
        borderRadius: BorderRadius.circular(18),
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
          // Checkbox/Status Action on the left for Manual Reminders
          if (isManual && !isReadOnly) ...[
            IconButton(
              icon: Icon(
                reminder.isActive 
                    ? Icons.check_box_outline_blank_rounded 
                    : Icons.check_box_rounded,
                color: reminder.isActive ? _textLight : _greenOk,
              ),
              onPressed: () => _toggleReminderActive(reminder),
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(),
            ),
            const SizedBox(width: 6),
          ] else ...[
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              child: Icon(
                Icons.radio_button_checked_rounded,
                color: reminder.isActive ? _navy.withValues(alpha: 0.3) : _greenOk,
                size: 16,
              ),
            ),
            const SizedBox(width: 4),
          ],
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
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  reminder.title,
                  style: GoogleFonts.poppins(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: reminder.isActive ? _textDark : _textLight,
                    decoration: reminder.isActive ? null : TextDecoration.lineThrough,
                  ),
                ),
                if (reminder.notes != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    reminder.notes!,
                    style: GoogleFonts.poppins(
                      fontSize: 11,
                      color: _textMid,
                      height: 1.4,
                      decoration: reminder.isActive ? null : TextDecoration.lineThrough,
                    ),
                  ),
                ],
                const SizedBox(height: 10),
                Row(
                  children: [
                    const Icon(Icons.access_time_rounded, size: 13, color: _textLight),
                    const SizedBox(width: 4),
                    Text(
                      'Waktu: ${reminder.dateTime.hour.toString().padLeft(2, '0')}:${reminder.dateTime.minute.toString().padLeft(2, '0')}',
                      style: GoogleFonts.poppins(
                        fontSize: 11,
                        color: _textLight,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          if (!isReadOnly) ...[
            const SizedBox(width: 8),
            // Action Buttons: Edit and Delete
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (isManual && reminder.isActive) ...[
                  IconButton(
                    onPressed: () => _editReminder(reminder),
                    icon: const Icon(Icons.edit_outlined, color: _textLight, size: 20),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                  ),
                  const SizedBox(width: 8),
                ],
                IconButton(
                  onPressed: () => _deleteReminder(reminder.id),
                  icon: const Icon(Icons.delete_outline_rounded, color: _textLight, size: 20),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                ),
              ],
            ),
          ],
        ],
      ),
    ).animate().fadeIn(duration: 300.ms).slideY(begin: 0.08);
  }

  Widget _buildEmptyState() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 16),
      decoration: BoxDecoration(
        color: _white,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.event_note_rounded, size: 40, color: _textLight),
          const SizedBox(height: 8),
          Text(
            'Tidak ada pengingat hari ini',
            style: GoogleFonts.poppins(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: _textMid,
            ),
          ),
        ],
      ),
    );
  }
}
