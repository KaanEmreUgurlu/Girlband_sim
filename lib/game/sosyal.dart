part of '../main.dart';

// ── Sosyal medya buzz kartı (twitter-vari) ──
class _BuzzCard extends StatelessWidget {
  final SocialPost buzz;
  final int? currentAbsWeek;
  const _BuzzCard({required this.buzz, this.currentAbsWeek});

  @override
  Widget build(BuildContext context) {
    final (Color tint, String tag, bool verified) = switch (buzz.postType) {
      'fan' => (AppColors.primary, 'Hayran', false),
      'member' => (AppColors.secondary, 'Üye', true),
      'rival' => (AppColors.gold, 'Rakip Fanı', false),
      _ => (AppColors.danger, 'Hater', false),
    };
    return Card(
      margin: const EdgeInsets.only(bottom: 6),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CircleAvatar(
              radius: 18,
              backgroundColor: tint.withAlpha(38),
              child:
                  Text(buzz.avatarEmoji, style: const TextStyle(fontSize: 16)),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(buzz.displayName,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                fontWeight: FontWeight.bold, fontSize: 14)),
                      ),
                      if (verified)
                        const Padding(
                          padding: EdgeInsets.only(left: 3),
                          child: Icon(Icons.verified,
                              size: 14, color: AppColors.accentBlue),
                        ),
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 6, vertical: 1),
                        decoration: BoxDecoration(
                          color: tint.withAlpha(28),
                          borderRadius: BorderRadius.circular(AppColors.radius),
                        ),
                        child: Text(tag,
                            style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                color: tint)),
                      ),
                    ],
                  ),
                  Text(
                      currentAbsWeek == null
                          ? buzz.handle
                          : '${buzz.handle} · ${relativeWeekLabel(currentAbsWeek! - buzz.absWeek)}',
                      style: const TextStyle(
                          fontSize: 11, color: AppColors.textSecondary)),
                  const SizedBox(height: 4),
                  Text(buzz.content, style: const TextStyle(fontSize: 13)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
