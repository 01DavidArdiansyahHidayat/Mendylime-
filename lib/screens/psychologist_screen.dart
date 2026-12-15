import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import '../data/app_store.dart';
import '../models/models.dart';
import '../services/professional_chat_service.dart';
import '../theme/app_colors.dart';
import '../widgets/common.dart';
import 'login_screen.dart';

/// Dashboard psikolog dan inbox konsultasi dengan sinkronisasi Firestore.
class PsychologistScreen extends StatefulWidget {
  const PsychologistScreen({super.key});

  @override
  State<PsychologistScreen> createState() => _PsychologistScreenState();
}

class _PsychologistScreenState extends State<PsychologistScreen> {
  final TextEditingController _search = TextEditingController();
  bool _onlyNeedReply = false;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _inboxSubscription;

  @override
  void initState() {
    super.initState();
    final user = appStore.currentUser;
    if (user != null && Firebase.apps.isNotEmpty) {
      _inboxSubscription = ProfessionalChatService.instance.watchInbox(user.id).listen((snapshot) {
        for (final doc in snapshot.docs) { appStore.mergeCloudStudentContact(doc.data()); }
      }, onError: (error) => debugPrint('Inbox cloud gagal dimuat: $error'));
    }
  }

  @override
  void dispose() {
    _inboxSubscription?.cancel();
    _search.dispose();
    super.dispose();
  }

  Future<void> _logout() async {
    final ok = await konfirmasi(context, 'Keluar dari akun psikolog?');
    if (!ok || !mounted) return;
    appStore.logout();
    if (mounted) {
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const LoginScreen()),
        (route) => false,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = appStore.currentUser;
    if (user == null || !user.isPsychologist || !user.isApproved) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => const LoginScreen()),
          (route) => false,
        );
      });
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 18,
        title: Semantics(
          label: 'Logo Mendylime',
          child: Image.asset(
            'assets/images/logo.png',
            height: 38,
            width: 145,
            fit: BoxFit.contain,
            alignment: Alignment.centerLeft,
            errorBuilder: (context, error, stackTrace) {
              return const Text(
                'Mendylime',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textDark,
                ),
              );
            },
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Keluar',
            icon: const Icon(Icons.logout_rounded),
            onPressed: _logout,
          ),
          const SizedBox(width: 6),
        ],
      ),
      body: ListenableBuilder(
        listenable: appStore,
        builder: (context, _) {
          final all = appStore.mahasiswaDenganChatUntukPsikolog(user.id);
          final q = _search.text.trim().toLowerCase();
          final pendingCount = all.fold<int>(0, (total, student) {
            final count = appStore.pesanBelumDibalas(user.id, student.id);
            return total + (count > 0 ? count : 0);
          });

          final filtered = all.where((student) {
            final matchesSearch = student.nama.toLowerCase().contains(q) ||
                student.email.toLowerCase().contains(q);
            final needsReply =
                appStore.pesanBelumDibalas(user.id, student.id) > 0;
            return matchesSearch && (!_onlyNeedReply || needsReply);
          }).toList();

          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 980),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 10, 20, 30),
                children: [
                  _PsychologistWelcomeCard(user: user),
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      Expanded(
                        child: _PsychologistStatCard(
                          title: 'Percakapan',
                          value: '${all.length}',
                          icon: Icons.forum_outlined,
                          accent: AppColors.blue,
                          background: const Color(0xFFEAF2FF),
                        ),
                      ),
                      const SizedBox(width: 11),
                      Expanded(
                        child: _PsychologistStatCard(
                          title: 'Perlu dibalas',
                          value: '$pendingCount',
                          icon: Icons.mark_chat_unread_outlined,
                          accent: const Color(0xFFD58B22),
                          background: const Color(0xFFFFF4E5),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 23),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Inbox mahasiswa',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                                color: AppColors.textDark,
                              ),
                            ),
                            SizedBox(height: 3),
                            Text(
                              'Pilih percakapan untuk melihat pesan',
                              style: TextStyle(
                                fontSize: 11,
                                color: AppColors.textGrey,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.tint,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          '${filtered.length} percakapan',
                          style: const TextStyle(
                            color: AppColors.blueDark,
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _search,
                    onChanged: (_) => setState(() {}),
                    textInputAction: TextInputAction.search,
                    decoration: InputDecoration(
                      hintText: 'Cari nama atau email mahasiswa...',
                      hintStyle: const TextStyle(fontSize: 12),
                      prefixIcon: const Icon(Icons.search_rounded),
                      suffixIcon: _search.text.isEmpty
                          ? null
                          : IconButton(
                              tooltip: 'Hapus pencarian',
                              icon: const Icon(Icons.close_rounded),
                              onPressed: () {
                                _search.clear();
                                setState(() {});
                              },
                            ),
                      filled: true,
                      fillColor: AppColors.white,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: const BorderSide(color: AppColors.border),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: const BorderSide(color: AppColors.border),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    children: [
                      FilterChip(
                        label: const Text('Semua'),
                        selected: !_onlyNeedReply,
                        onSelected: (_) => setState(() => _onlyNeedReply = false),
                        selectedColor: AppColors.tint,
                        checkmarkColor: AppColors.blue,
                        labelStyle: TextStyle(
                          color: !_onlyNeedReply
                              ? AppColors.blueDark
                              : AppColors.textGrey,
                          fontWeight: FontWeight.w700,
                          fontSize: 11,
                        ),
                      ),
                      FilterChip(
                        label: const Text('Perlu dibalas'),
                        selected: _onlyNeedReply,
                        onSelected: (_) => setState(() => _onlyNeedReply = true),
                        selectedColor: const Color(0xFFFFF0D9),
                        checkmarkColor: const Color(0xFF9A6110),
                        labelStyle: TextStyle(
                          color: _onlyNeedReply
                              ? const Color(0xFF9A6110)
                              : AppColors.textGrey,
                          fontWeight: FontWeight.w700,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 7),
                  if (filtered.isEmpty)
                    AppCard(
                      padding: const EdgeInsets.all(18),
                      child: EmptyState(
                        icon: Icons.mark_chat_unread_outlined,
                        judul: _onlyNeedReply
                            ? 'Tidak ada pesan tertunda'
                            : (q.isEmpty
                                ? 'Belum ada percakapan'
                                : 'Mahasiswa tidak ditemukan'),
                        sub: _onlyNeedReply
                            ? 'Semua pesan yang masuk sudah mendapatkan balasan.'
                            : (q.isEmpty
                                ? 'Percakapan mahasiswa akan muncul di sini ketika mereka mengirim pesan.'
                                : 'Coba gunakan kata kunci nama atau email yang lain.'),
                      ),
                    )
                  else
                    ...filtered.map((student) {
                      final messages = appStore.chatProfesionalMahasiswa(
                        student.id,
                        user.id,
                      );
                      final last = messages.isEmpty ? null : messages.last;
                      final pending = appStore.pesanBelumDibalas(
                        user.id,
                        student.id,
                      );
                      return _PsychologistInboxTile(
                        student: student,
                        lastMessage: last,
                        pendingCount: pending > 0 ? pending : 0,
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => _PsychologistConversationScreen(
                              mahasiswa: student,
                            ),
                          ),
                        ),
                      );
                    }),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.all(13),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEAF2FF),
                      borderRadius: BorderRadius.circular(15),
                    ),
                    child: const Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(Icons.info_outline, color: AppColors.blue, size: 18),
                        SizedBox(width: 9),
                        Expanded(
                          child: Text(
                            'Percakapan menggunakan sinkronisasi Firestore. Kedua akun harus masuk dengan email terverifikasi dan memiliki akses ke percakapan yang sama.',
                            style: TextStyle(
                              color: AppColors.textGrey,
                              fontSize: 11,
                              height: 1.45,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _PsychologistWelcomeCard extends StatelessWidget {
  final AppUser user;
  const _PsychologistWelcomeCard({required this.user});

  @override
  Widget build(BuildContext context) {
    final initial = user.nama.trim().isEmpty
        ? 'P'
        : user.nama.trim()[0].toUpperCase();
    final expertise = user.bidangKeahlian.trim().isEmpty
        ? 'Psikolog'
        : user.bidangKeahlian.trim();

    return ClipRRect(
      borderRadius: BorderRadius.circular(25),
      child: Stack(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [AppColors.blueDark, AppColors.blue, Color(0xFF4B8BE8)],
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      radius: 25,
                      backgroundColor: Colors.white.withAlpha(35),
                      child: Text(
                        initial,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 19,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'RUANG PSIKOLOG',
                            style: TextStyle(
                              color: Colors.white70,
                              letterSpacing: 1.1,
                              fontSize: 9,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            user.nama,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 19,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          Text(
                            expertise,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: Colors.white.withAlpha(220),
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
                      decoration: BoxDecoration(
                        color: Colors.white.withAlpha(30),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: Colors.white.withAlpha(55)),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.verified_rounded, color: Colors.white, size: 13),
                          SizedBox(width: 4),
                          Text('Aktif', style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w700)),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 19),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(13),
                  decoration: BoxDecoration(
                    color: Colors.white.withAlpha(23),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Colors.white.withAlpha(35)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.verified_user_outlined, color: Colors.white, size: 20),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Profil profesional terverifikasi',
                              style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w800),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              user.email,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(color: Colors.white.withAlpha(210), fontSize: 10),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Positioned(
            right: -39,
            top: -48,
            child: IgnorePointer(
              child: Container(
                width: 140,
                height: 140,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withAlpha(20),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PsychologistStatCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final Color accent;
  final Color background;

  const _PsychologistStatCard({
    required this.title,
    required this.value,
    required this.icon,
    required this.accent,
    required this.background,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(19),
        border: Border.all(color: AppColors.border),
        boxShadow: const [
          BoxShadow(color: Color(0x080F2C55), blurRadius: 12, offset: Offset(0, 4)),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(color: background, borderRadius: BorderRadius.circular(13)),
            child: Icon(icon, color: accent, size: 21),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(value, style: TextStyle(color: accent, fontSize: 21, fontWeight: FontWeight.w800)),
                Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: AppColors.textGrey, fontSize: 10, fontWeight: FontWeight.w600)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PsychologistInboxTile extends StatelessWidget {
  final AppUser student;
  final ChatMessage? lastMessage;
  final int pendingCount;
  final VoidCallback onTap;

  const _PsychologistInboxTile({
    required this.student,
    required this.lastMessage,
    required this.pendingCount,
    required this.onTap,
  });

  String _timeLabel(DateTime time) {
    final now = DateTime.now();
    if (time.year == now.year && time.month == now.month && time.day == now.day) {
      return '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
    }
    return '${time.day.toString().padLeft(2, '0')}/${time.month.toString().padLeft(2, '0')}/${time.year}';
  }

  @override
  Widget build(BuildContext context) {
    final initial = student.nama.trim().isEmpty ? '?' : student.nama.trim()[0].toUpperCase();
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(19),
        border: Border.all(color: pendingCount > 0 ? const Color(0xFFFFDCA9) : AppColors.border),
        boxShadow: const [BoxShadow(color: Color(0x070F2C55), blurRadius: 10, offset: Offset(0, 3))],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(19),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    CircleAvatar(
                      radius: 25,
                      backgroundColor: AppColors.tintSoft,
                      child: Text(initial, style: const TextStyle(color: AppColors.blueDark, fontWeight: FontWeight.w800, fontSize: 17)),
                    ),
                    if (pendingCount > 0)
                      Positioned(
                        right: -2,
                        top: -2,
                        child: Container(width: 11, height: 11, decoration: BoxDecoration(color: AppColors.orange, shape: BoxShape.circle, border: Border.all(color: Colors.white, width: 2))),
                      ),
                  ],
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(student.nama, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: AppColors.textDark, fontSize: 13, fontWeight: FontWeight.w800)),
                      const SizedBox(height: 3),
                      Text(lastMessage?.teks ?? 'Mulai percakapan', maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: pendingCount > 0 ? AppColors.textDark : AppColors.textGrey, fontSize: 11, fontWeight: pendingCount > 0 ? FontWeight.w600 : FontWeight.w400)),
                      if (lastMessage != null) ...[
                        const SizedBox(height: 4),
                        Text(_timeLabel(lastMessage!.waktu), style: const TextStyle(color: AppColors.textGrey, fontSize: 9)),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                if (pendingCount > 0)
                  Container(
                    constraints: const BoxConstraints(minWidth: 25),
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                    decoration: BoxDecoration(color: const Color(0xFFFFF0D9), borderRadius: BorderRadius.circular(20)),
                    child: Text('$pendingCount', textAlign: TextAlign.center, style: const TextStyle(color: Color(0xFF9A6110), fontSize: 10, fontWeight: FontWeight.w800)),
                  )
                else
                  const Icon(Icons.chevron_right_rounded, color: AppColors.textGrey),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PsychologistConversationScreen extends StatefulWidget {
  final AppUser mahasiswa;

  const _PsychologistConversationScreen({required this.mahasiswa});

  @override
  State<_PsychologistConversationScreen> createState() =>
      _PsychologistConversationScreenState();
}

class _PsychologistConversationScreenState
    extends State<_PsychologistConversationScreen> {
  final TextEditingController _controller = TextEditingController();
  final ScrollController _scroll = ScrollController();
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _messageSubscription;

  @override
  void initState() {
    super.initState();
    final psychologist = appStore.currentUser;
    if (psychologist != null && Firebase.apps.isNotEmpty) {
      _messageSubscription = ProfessionalChatService.instance
          .watchMessages(widget.mahasiswa.id, psychologist.id).listen((snapshot) {
        final remote = snapshot.docs.map((doc) => <String, dynamic>{...doc.data(), 'id': doc.id}).toList();
        appStore.mergeCloudProfessionalMessages(widget.mahasiswa.id, psychologist.id, remote);
      }, onError: (error) => debugPrint('Pesan cloud gagal dimuat: $error'));
    }
  }

  @override
  void dispose() {
    _messageSubscription?.cancel();
    _controller.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _kirim() async {
    final text = _controller.text.trim();
    final psychologist = appStore.currentUser;
    if (text.isEmpty || psychologist == null) return;

    appStore.addChatProfesional(
      mahasiswaId: widget.mahasiswa.id,
      psikologId: psychologist.id,
      pengirim: 'psikolog',
      teks: text,
    );
    if (Firebase.apps.isNotEmpty) {
      try {
        await ProfessionalChatService.instance.send(
          studentUid: widget.mahasiswa.id, psychologistUid: psychologist.id,
          senderUid: psychologist.id, senderRole: 'psikolog', text: text,
          studentName: widget.mahasiswa.nama, studentEmail: widget.mahasiswa.email,
          psychologistName: psychologist.nama,
        );
      } catch (e) {
        if (mounted) tampilkanPesan(context, 'Balasan tersimpan lokal, tetapi sinkronisasi gagal: $e');
      }
    }
    _controller.clear();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(
          _scroll.position.maxScrollExtent,
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
        );
      }
    });
  }

  String _time(DateTime time) =>
      '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    final psychologist = appStore.currentUser;
    if (psychologist == null) {
      return const Scaffold(
        body: Center(child: Text('Sesi berakhir. Silakan masuk kembali.')),
      );
    }

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: Row(
          children: [
            CircleAvatar(
              radius: 19,
              backgroundColor: AppColors.tintSoft,
              child: Text(
                widget.mahasiswa.nama.isEmpty ? '?' : widget.mahasiswa.nama[0].toUpperCase(),
                style: const TextStyle(color: AppColors.blueDark, fontWeight: FontWeight.w800),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(widget.mahasiswa.nama, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800)),
                  const Text('Percakapan profesional', style: TextStyle(fontSize: 10, color: AppColors.textGrey)),
                ],
              ),
            ),
          ],
        ),
      ),
      body: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
            color: const Color(0xFFEAF2FF),
            child: const Row(
              children: [
                Icon(Icons.lock_outline_rounded, size: 14, color: AppColors.blue),
                SizedBox(width: 7),
                Expanded(child: Text('Jaga kerahasiaan percakapan dan tanggapi dengan empati.', style: TextStyle(color: AppColors.textGrey, fontSize: 10))),
              ],
            ),
          ),
          Expanded(
            child: ListenableBuilder(
              listenable: appStore,
              builder: (context, _) {
                final messages = appStore.chatProfesionalMahasiswa(
                  widget.mahasiswa.id,
                  psychologist.id,
                );

                if (messages.isEmpty) {
                  return const Center(
                    child: EmptyState(
                      icon: Icons.chat_bubble_outline_rounded,
                      judul: 'Belum ada pesan',
                      sub: 'Percakapan dengan mahasiswa ini akan muncul di sini.',
                    ),
                  );
                }

                return ListView.builder(
                  controller: _scroll,
                  padding: const EdgeInsets.fromLTRB(15, 18, 15, 18),
                  itemCount: messages.length,
                  itemBuilder: (context, index) {
                    final message = messages[index];
                    final mine = message.pengirim == 'psikolog';
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Row(
                        mainAxisAlignment: mine ? MainAxisAlignment.end : MainAxisAlignment.start,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          if (!mine) ...[
                            CircleAvatar(
                              radius: 14,
                              backgroundColor: AppColors.tintSoft,
                              child: const Icon(Icons.person_outline, size: 15, color: AppColors.blue),
                            ),
                            const SizedBox(width: 7),
                          ],
                          Flexible(
                            child: Column(
                              crossAxisAlignment: mine ? CrossAxisAlignment.end : CrossAxisAlignment.start,
                              children: [
                                Container(
                                  constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * .76),
                                  padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 11),
                                  decoration: BoxDecoration(
                                    color: mine ? AppColors.tintStrong : AppColors.white,
                                    borderRadius: BorderRadius.only(
                                      topLeft: const Radius.circular(18),
                                      topRight: const Radius.circular(18),
                                      bottomLeft: Radius.circular(mine ? 18 : 5),
                                      bottomRight: Radius.circular(mine ? 5 : 18),
                                    ),
                                    border: mine ? null : Border.all(color: AppColors.border),
                                  ),
                                  child: Text(message.teks, style: const TextStyle(color: AppColors.textDark, height: 1.4, fontSize: 12)),
                                ),
                                const SizedBox(height: 4),
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(_time(message.waktu), style: const TextStyle(fontSize: 9, color: AppColors.textGrey)),
                                    if (mine) const Padding(padding: EdgeInsets.only(left: 4), child: Icon(Icons.done_all_rounded, size: 13, color: AppColors.blue)),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                );
              },
            ),
          ),
          SafeArea(
            top: false,
            child: Container(
              padding: const EdgeInsets.fromLTRB(13, 9, 10, 10),
              decoration: BoxDecoration(
                color: AppColors.white,
                border: Border(top: BorderSide(color: AppColors.border.withAlpha(180))),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _controller,
                      minLines: 1,
                      maxLines: 4,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => _kirim(),
                      decoration: InputDecoration(
                        hintText: 'Tulis balasan...',
                        hintStyle: const TextStyle(fontSize: 12),
                        filled: true,
                        fillColor: AppColors.background,
                        contentPadding: const EdgeInsets.symmetric(horizontal: 17, vertical: 12),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(25), borderSide: BorderSide.none),
                        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(25), borderSide: BorderSide.none),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    tooltip: 'Kirim pesan',
                    style: IconButton.styleFrom(backgroundColor: AppColors.blue, foregroundColor: Colors.white),
                    onPressed: _kirim,
                    icon: const Icon(Icons.send_rounded, size: 19),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
