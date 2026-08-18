class UserModel {
  final String id;
  final String name;
  final String email;
  final String avatarInitials;
  final String memberSince;
  final int activeBorrowings;
  final int totalBorrowed;
  final int wishlistCount;
  final String nim;
  final String prodi;
  final String telepon;
  final String alamat;
  final String fotoUrl;

  const UserModel({
    required this.id,
    required this.name,
    required this.email,
    required this.avatarInitials,
    required this.memberSince,
    required this.activeBorrowings,
    required this.totalBorrowed,
    required this.wishlistCount,
    this.nim = '',
    this.prodi = '',
    this.telepon = '',
    this.alamat = '',
    this.fotoUrl = '',
  });

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: (json['id'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      email: (json['email'] ?? '').toString(),
      avatarInitials: (json['avatarInitials'] ?? '').toString(),
      memberSince: (json['memberSince'] ?? '').toString(),
      activeBorrowings: int.tryParse(json['activeBorrowings']?.toString() ?? '0') ?? 0,
      totalBorrowed: int.tryParse(json['totalBorrowed']?.toString() ?? '0') ?? 0,
      wishlistCount: int.tryParse(json['wishlistCount']?.toString() ?? '0') ?? 0,
      nim: (json['nim'] ?? json['npm'] ?? json['NIM'] ?? '').toString(),
      prodi: (json['prodi'] ?? '').toString(),
      telepon: (json['telepon'] ?? '').toString(),
      alamat: (json['alamat'] ?? '').toString(),
      fotoUrl: (json['fotoUrl'] ?? '').toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'email': email,
      'avatarInitials': avatarInitials,
      'memberSince': memberSince,
      'activeBorrowings': activeBorrowings,
      'totalBorrowed': totalBorrowed,
      'wishlistCount': wishlistCount,
      'nim': nim,
      'prodi': prodi,
      'telepon': telepon,
      'alamat': alamat,
      'fotoUrl': fotoUrl,
    };
  }

  static const UserModel currentUser = UserModel(
    id: 'user_001',
    name: 'Andi Pratama',
    email: 'andi.pratama@email.com',
    avatarInitials: 'AP',
    memberSince: 'Januari 2024',
    activeBorrowings: 3,
    totalBorrowed: 24,
    wishlistCount: 7,
    nim: '225410101',
    prodi: '',
    telepon: '081234567890',
    alamat: 'Sleman, Yogyakarta',
    fotoUrl: '',
  );
}
