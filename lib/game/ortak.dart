part of '../main.dart';

// ════════════════════════════════════════════════════════════════════════════
//  Ortak yardımcılar
// ════════════════════════════════════════════════════════════════════════════
String fmtCount(int n) {
  if (n >= 1000000) return '${(n / 1000000).toStringAsFixed(1)}M';
  if (n >= 1000) return '${(n / 1000).toStringAsFixed(1)}K';
  return '$n';
}

// Stajyer ret gerekçeleri
const List<String> _refusalReasons = [
  'Ailevi sebeplerle şu an katılamam',
  'Bu projeye tam inanmıyorum',
  'Okulumu bitirmek istiyorum',
  'Başka bir ajansla görüşüyorum',
  'Henüz hazır hissetmiyorum',
  'Ailem izin vermiyor',
  'Sağlık sorunlarım var',
];
String _refusalReason() =>
    _refusalReasons[Random().nextInt(_refusalReasons.length)];

// Seçme notu rozeti (S/A/B/C/D/F)
Widget _gradeChip(({String letter, Color color}) grade) {
  return Container(
    width: 24,
    height: 24,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: grade.color,
      borderRadius: BorderRadius.circular(AppColors.radius),
      border: Border.all(color: AppColors.ink, width: 1.5),
    ),
    child: Text(grade.letter,
        style: const TextStyle(
            color: Colors.white, fontWeight: FontWeight.w900, fontSize: 13)),
  );
}

// Şöhret rozeti (kampta + üyelerde). Yüksek şöhret turuncu/kırmızı.
Widget _fameBadge(int fame) {
  final Color c = fame >= 70
      ? AppColors.gold
      : fame >= 40
          ? AppColors.gold
          : AppColors.textTertiary;
  return Container(
    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
    decoration: BoxDecoration(
      color: c.withAlpha(28),
      borderRadius: BorderRadius.circular(AppColors.radius),
      border: Border.all(color: c.withAlpha(110)),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Text('🔥', style: TextStyle(fontSize: 11)),
        const SizedBox(width: 2),
        Text('$fame',
            style:
                TextStyle(fontSize: 12, color: c, fontWeight: FontWeight.bold)),
      ],
    ),
  );
}

// Big5 mini-bar göstergesi
class _Big5Bars extends StatelessWidget {
  final GeneratedCharacter c;
  const _Big5Bars(this.c);

  @override
  Widget build(BuildContext context) {
    final rows = <({String label, int val, Color color})>[
      (label: 'Açıklık', val: c.openness, color: AppColors.primary),
      (
        label: 'Özdisiplin',
        val: c.conscientiousness,
        color: AppColors.accentBlue
      ),
      (label: 'Dışadönüklük', val: c.extraversion, color: AppColors.gold),
      (label: 'Uyumluluk', val: c.agreeableness, color: AppColors.success),
      (
        label: 'Duygusal Dengesizlik',
        val: c.neuroticism,
        color: AppColors.danger
      ),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: rows.map((r) {
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 3),
          child: Row(
            children: [
              SizedBox(
                width: 120,
                child: Text(r.label, style: const TextStyle(fontSize: 12)),
              ),
              Expanded(
                child: GameBar(value: r.val / 100.0, color: r.color, height: 8),
              ),
              const SizedBox(width: 6),
              SizedBox(
                width: 26,
                child: Text('${r.val}',
                    textAlign: TextAlign.right,
                    style: const TextStyle(
                        fontSize: 12, fontWeight: FontWeight.bold)),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }
}
