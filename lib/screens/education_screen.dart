import 'package:flutter/material.dart';
import '../data/app_store.dart';
import '../data/content.dart';
import '../models/models.dart';
import '../theme/app_colors.dart';
import '../widgets/common.dart';

/// Edukasi kesehatan mental (FR-11, UC-09) dengan filter kategori.
class EducationScreen extends StatefulWidget {
  const EducationScreen({super.key});

  @override
  State<EducationScreen> createState() => _EducationScreenState();
}

class _EducationScreenState extends State<EducationScreen> {
  String _kategori = 'Semua';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Edukasi')),
      body: ListenableBuilder(
        listenable: appStore,
        builder: (context, _) {
          final semua = appStore.allArticles;
          final list = _kategori == 'Semua'
              ? semua
              : semua.where((a) => a.kategori == _kategori).toList();

          return Column(
            children: [
              SizedBox(
                height: 56,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                  itemCount: kategoriArtikel.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 8),
                  itemBuilder: (_, i) {
                    final k = kategoriArtikel[i];
                    return ChoiceChip(
                      label: Text(k),
                      selected: _kategori == k,
                      onSelected: (_) => setState(() => _kategori = k),
                    );
                  },
                ),
              ),
              Expanded(
                child: list.isEmpty
                    ? const Padding(
                        padding: EdgeInsets.all(20),
                        child: EmptyState(
                          icon: Icons.menu_book_outlined,
                          judul: 'Belum ada artikel',
                          sub: 'Artikel untuk kategori ini akan muncul di sini.',
                        ),
                      )
                    : ListView(
                        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                        children: [
                          for (final a in list) _ArtikelCard(article: a),
                        ],
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _ArtikelCard extends StatelessWidget {
  final Article article;

  const _ArtikelCard({required this.article});

  @override
  Widget build(BuildContext context) {
    final menit = (article.isi.split(RegExp(r'\s+')).length / 200).ceil().clamp(1, 99).toInt();
    return AppCard(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => ArticleDetailScreen(article: article)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _Pill(text: article.kategori),
              const Spacer(),
              Text('$menit menit baca', style: const TextStyle(color: AppColors.textGrey, fontSize: 12)),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            article.judul,
            style: const TextStyle(color: AppColors.textDark, fontWeight: FontWeight.w800, fontSize: 16),
          ),
          const SizedBox(height: 6),
          Text(
            article.ringkasan,
            style: const TextStyle(color: AppColors.textGrey, height: 1.4),
          ),
        ],
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  final String text;

  const _Pill({required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.tintSoft,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        text,
        style: const TextStyle(color: AppColors.textDark, fontSize: 12, fontWeight: FontWeight.w700),
      ),
    );
  }
}

class ArticleDetailScreen extends StatelessWidget {
  final Article article;

  const ArticleDetailScreen({super.key, required this.article});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Artikel')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(22, 8, 22, 28),
        children: [
          _Pill(text: article.kategori),
          const SizedBox(height: 12),
          Text(
            article.judul,
            style: const TextStyle(color: AppColors.textDark, fontSize: 24, fontWeight: FontWeight.w800, height: 1.25),
          ),
          const SizedBox(height: 8),
          Text(
            article.ringkasan,
            style: const TextStyle(color: AppColors.textGrey, fontSize: 15, height: 1.45),
          ),
          const SizedBox(height: 20),
          Text(
            article.isi,
            style: const TextStyle(color: AppColors.textDark, fontSize: 16, height: 1.7),
          ),
          const SizedBox(height: 24),
          const NoticeBox(
            text: 'Artikel ini bersifat edukatif dan bukan pengganti konsultasi dengan profesional.',
          ),
        ],
      ),
    );
  }
}
