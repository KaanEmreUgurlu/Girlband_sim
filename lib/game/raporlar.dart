part of '../main.dart';

// ── Başarımlar & Ödüller ekranı ──
class AchievementsAwardsScreen extends ConsumerWidget {
  const AchievementsAwardsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final unlocked = (ref.watch(achievementsProvider).value ?? [])
        .map((a) => a.achKey)
        .toSet();
    final awards = ref.watch(awardsProvider).value ?? [];
    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppColors.bordo,
        flexibleSpace: const DecoratedBox(
            decoration: BoxDecoration(gradient: AppColors.headerGradient)),
        title: const Text('🏅 Başarımlar & Ödüller'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          Text(
              'Başarımlar (${unlocked.length}/${AchievementManager.defs.length})',
              style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                  color: AppColors.onBgStrong)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: AchievementManager.defs.map((d) {
              final on = unlocked.contains(d.$1);
              return Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: on
                      ? AppColors.primary.withAlpha(28)
                      : AppColors.surfaceHigh,
                  borderRadius: BorderRadius.circular(AppColors.radius),
                  border: Border.all(
                      color: on ? AppColors.primary : AppColors.border),
                ),
                child: Text(
                  on ? d.$2 : '🔒 ${d.$2}',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: on ? AppColors.primary : AppColors.textSecondary,
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 20),
          Text('Kazanılan Ödüller (${awards.length})',
              style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                  color: AppColors.onBgStrong)),
          const SizedBox(height: 8),
          if (awards.isEmpty)
            const Padding(
              padding: EdgeInsets.all(8),
              child: Text(
                  'Henüz ödül yok. Ay/yıl sonlarında ödüller burada görünecek.'),
            )
          else
            ...awards.map((a) => Card(
                  margin: const EdgeInsets.only(bottom: 6),
                  child: ListTile(
                    leading: const Icon(Icons.emoji_events,
                        color: AppColors.gold, size: 30),
                    title: Text(a.title,
                        style: const TextStyle(fontWeight: FontWeight.bold)),
                    subtitle: Text(monthYearLabel(a.monthOccurred)),
                  ),
                )),
        ],
      ),
    );
  }
}

// ── Ay sonu gelir/gider tablosu popup'ı ──
class _MonthlyReportDialog extends StatelessWidget {
  final TrainingReport report;
  const _MonthlyReportDialog({required this.report});

  @override
  Widget build(BuildContext context) {
    final incomeLabel =
        report.isStreamIncome ? 'Stream Geliri' : 'Yayın Geliri';
    final totalIncome = report.broadcastIncome + report.sponsorIncome;
    final totalExpense = report.idolSalaryPaid + report.totalSalaryPaid;
    final net = totalIncome - totalExpense;

    Widget row(String label, int amount, {bool isExpense = false}) {
      final color = amount == 0
          ? AppColors.textSecondary
          : (isExpense ? AppColors.danger : AppColors.success);
      final sign = amount == 0 ? '' : (isExpense ? '-' : '+');
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label, style: const TextStyle(fontSize: 13)),
            Text('$sign${fmtCount(amount)}₺',
                style: TextStyle(
                    fontSize: 13, fontWeight: FontWeight.w800, color: color)),
          ],
        ),
      );
    }

    return AlertDialog(
      title: const Text('🗓️ Ay Sonu Bilanço'),
      content: SizedBox(
        width: 360,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('GELİRLER',
                style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: AppColors.success)),
            row(incomeLabel, report.broadcastIncome),
            row('Sponsor Geliri', report.sponsorIncome),
            const SizedBox(height: 8),
            const Text('GİDERLER',
                style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: AppColors.danger)),
            row('İdol Maaşları', report.idolSalaryPaid, isExpense: true),
            row('Koç Maaşları', report.totalSalaryPaid, isExpense: true),
            if (report.idolSalaryDebt > 0)
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Text(
                    '⚠️ Ödenemeyen maaş borcu: ${report.idolSalaryDebt}₺',
                    style:
                        const TextStyle(fontSize: 12, color: AppColors.danger)),
              ),
            if (report.quitCoaches.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Text('Ayrılan koç: ${report.quitCoaches.join(", ")}',
                    style: const TextStyle(
                        fontSize: 12, color: AppColors.textSecondary)),
              ),
            const Divider(height: 18),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Bu Ay Net',
                    style: TextStyle(fontWeight: FontWeight.bold)),
                Text('${net >= 0 ? "+" : ""}${fmtCount(net)}₺',
                    style: TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 15,
                        color:
                            net >= 0 ? AppColors.success : AppColors.danger)),
              ],
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Kasa',
                    style: TextStyle(fontWeight: FontWeight.bold)),
                Text('${fmtCount(report.endingBalance)}₺',
                    style: const TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 15,
                        color: AppColors.primary)),
              ],
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () {
            Navigator.pop(context);
            Navigator.of(context).push(MaterialPageRoute(
                builder: (_) => const FinanceHistoryScreen()));
          },
          child: const Text('Tüm Hareketler'),
        ),
        TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Tamam')),
      ],
    );
  }
}

// Kategori → (ikon, etiket)
({IconData icon, String label}) _txnMeta(String category) {
  switch (category) {
    case 'song':
      return (icon: Icons.music_note, label: 'Şarkı');
    case 'album':
      return (icon: Icons.album, label: 'Albüm');
    case 'concert':
      return (icon: Icons.mic_external_on, label: 'Konser');
    case 'tour':
      return (icon: Icons.directions_bus, label: 'Tur');
    case 'pr':
      return (icon: Icons.campaign, label: 'PR');
    case 'vacation':
      return (icon: Icons.beach_access, label: 'Tatil');
    case 'care':
      return (icon: Icons.favorite, label: 'Üye İlgisi');
    case 'salary_idol':
      return (icon: Icons.groups, label: 'İdol Maaşı');
    case 'salary_coach':
      return (icon: Icons.school, label: 'Koç Maaşı');
    case 'broadcast':
    case 'stream':
      return (icon: Icons.podcasts, label: 'Yayın');
    case 'sponsor':
      return (icon: Icons.handshake, label: 'Sponsor');
    default:
      return (icon: Icons.bolt, label: 'Olay');
  }
}

// Onboarding rehber bölümleri (Nasıl Oynanır + ilk kez otomatik popup)
const List<({String icon, String title, String body})> kHowToSections = [
  (
    icon: '🎯',
    title: 'Amaç',
    body:
        'Bir kız grubu kur ve büyüt. Ana hedef: bir kariyerde tüm çekirdek başarımları açmak (epik stream serisi bonus). Yol boyunca rakip grup Manifesto\'yu geçmeye çalış.'
  ),
  (
    icon: '🎤',
    title: '1) Seçmeler',
    body:
        'Sahne\'de adaylara bak ve $kRecruitTarget stajyer seç. Bazı adaylar teklifini reddedebilir. Not (S/A/B/C…) potansiyeli kabaca gösterir. $kRecruitTarget kişiye ulaşınca eleme aşaması otomatik başlar.'
  ),
  (
    icon: '✂️',
    title: '2) Eleme',
    body:
        'Elindeki $kRecruitTarget stajyeri eleyerek $kElimTarget kişiye indir. Eğitimle gelişen en iyileri tut, en zayıfları ele. Ayda en fazla $kElimPerMonth eleme yapabilirsin.'
  ),
  (
    icon: '👯',
    title: '3) Grup Kur & Debüt',
    body:
        'Kadro $kElimTarget kişiye inince Sahne\'de grup kurma açılır: bu $kElimTarget kişiden $kGroupSize\'sını el ile seç, gruba bir isim ver ve debüt yap. Seçmediklerin şirkette stajyer olarak kalır. Artık şarkı, konser ve sosyal medya açılır.'
  ),
  (
    icon: '🎵',
    title: '4) Şarkı & Albüm',
    body:
        'Ayda 1 single çıkar (başlık + tür + söz seç). Listede yükselmek için kaliteli üret. Birikmiş single\'ları albümde topla — hit albüm ödül getirir.'
  ),
  (
    icon: '🎤',
    title: '5) Konser & Tur',
    body:
        'Yeterli takipçiye ulaşınca konser/tur ver. Konserde isteğe bağlı ritim oyunu hasılatı en fazla %15 artırır; geçmenin cezası yoktur. Boyut seç (Kulüp/Salon/Arena). İtibarın düşük, skandalın yüksekse konser ZARAR edebilir!'
  ),
  (
    icon: '📺',
    title: '6) Para & Sponsor',
    body:
        'Reklam anlaşması (ayda $kAdDealsPerMonth hak) ve sponsorluklarla gelir kazan. DİKKAT: büyüdükçe "prestij vergisi" ile tüm masraflar artar — hesap yap, batma.'
  ),
  (
    icon: '⚔️',
    title: '7) Olaylar & Kararlar',
    body:
        'Skandallar, üye hikâyeleri, Rodez husumeti, transfer teklifleri… Kararları Ofis\'te yanıtla. Bekleyen bir karar varken haftaya GEÇEMEZSİN.'
  ),
  (
    icon: '🗓️',
    title: '8) Haftalık Program',
    body:
        'Debütten sonra her üyeyi bir odaya gönder. Prova geliştirir, Stüdyo sıradaki şarkıyı güçlendirir, Yatakhane dinlendirir, Kafe fan kazandırır, TV ün getirir ama kıskançlık çıkarabilir. Program sen değiştirene kadar sürer.'
  ),
  (
    icon: '🔥',
    title: '9) Rakipler & Hikâyeler',
    body:
        'Dört rakip grup kendi şarkılarını çıkarır, listede yer kapar ve sadakati düşük üyelerine teklif götürür. Üyelerinin birkaç hafta süren hikâyeleri de olur; sonunda kalıcı bir özellik kazanırlar.'
  ),
  (
    icon: '⏭️',
    title: '10) Zamanı İlerlet',
    body:
        '"Haftayı bitir" düğmesiyle zamanı ilerlet. 4 hafta = 1 ay. Ay sonunda gelir/gider bilançosu çıkar. Cüzdana tıklayıp Mali Geçmiş\'i görebilirsin.'
  ),
  (
    icon: '🌟',
    title: 'İdol Kariyeri',
    body:
        'Hazırlık 12 hafta, kamp 8 hafta sürer; her ajansın tek seçme günü vardır. ' 'Kariyer düğmesinden açılır; menajer kariyerinden ayrı, üç kayıt yeri vardır. Gruba girmeye çalışan tek bir kişiyi oynarsın: haftada ${SoloState.weekSlots} hakkını derslere, işe, arkadaşlarına veya dinlenmeye ayır, hazır olunca bir ajansın seçmesine gir. Her jüri farklı bir şey arar. Kabul edilirsen 48 saatlik görevlerde, üçerli takımlarla yarışırsın; az farkla kalırsan son şans düellosuna çıkarsın. Debütten sonra altı yıllık kariyerin başlar. Şarkının temasını, tarzını, sözlerini ve adını sen seçersin; sonra kayda girer ve sahneye çıkarsın. Gruptaki yerin sabittir; dört beş şarkıda bir biri onu isteyebilir. Sen de ek bölüm isteyebilirsin: parlarsan olay olur, batarsan da. Müzik\'teki "Albüme kayıt" ile çıkmamış şarkılar biriktir; en az dört şarkı ve iki yeni kayıtla albüm çıkar. İki şarkın olunca şirket düzenli olarak üç konser seçeneği getirir, birini seçersin. Gruptayken albüm tarzını ve kampanyayı önerirsin ama son söz menajerindir; soloda her karar senindir. Yılda bir turneye çıkarsın: rotayı seç, yolda olanlara karar ver ve sesini son geceye sakla; yorgun ses sahnede gidebilir. Ezeli rakibin başka bir grupta yıldız olur, seninle aynı gece şarkı çıkarır ve sana meydan okur. Skoru İlişkiler\'de görürsün. Takipçin arttıkça yıldız seviyen, kazancın ve giderlerin büyür. Telefon\'da mesajlara ve yorumlara cevap ver; cevapların seni asi, sadık ya da hırslı yapar, cevapsız kalan kırılır. İlişkiler\'de yalnızca beş yakının düzenli ilgi ister, en çok da sevgilin. Başka menajerler ve gruplar seni transfer etmek isteyebilir. İşler\'de marka, koç ve aylık hesabın var. Bazı haberler hiç beklemediğin anda gelir; ağır olayları yeni aday ekranından kapatabilirsin. Zaman artık yarım ay yarım ay ilerler. Yola çıkmadan "Hikâyeni kur" ile geçmişini, çocukluk arkadaşını, eski dans kursundan tanıdığını ya da kardeşini kendin ekleyebilirsin; seçtiklerin seninle birlikte yarışır ve kendi olaylarını getirir. Zorluğu da orada seçersin. Sevgilinle ayrılabilir, barışabilirsin; her ilişki iyi gelmez, işaretlere dikkat et. Evim\'deki Gardırop\'ta saçını, kıyafetini ve sahne kostümünü değiştir; sezonun tarzını giymek kazancını artırır. İki şarkıda bir klip çekersin. Yaş alır, okula döner, evlenebilirsin. 6.000 takipçide hayran kulübün kurulur; adını ve rengini sen seçersin. Debüt edince grup evine taşınırsınız: Evim\'de bir odaya girip dönemde bir kez küçük bir an yaşarsın; istersen kendi evine çıkabilirsin. Yakınlarından biri bir şey saklıyorsa İlişkiler\'de ipuçları birikir. En az iki ipucuyla yüzleşebilirsin: doğru tahmin sizi yakınlaştırır, yanlış tahmin kırar, beklersen sır kendiliğinden patlar. Büyük anların fotoğrafı kariyer albümüne eklenir, kariyerin bitince de paylaşabileceğin bir özet kartı çıkar. Aynı anda üç aday oynayabilirsin; menüdeki "Kayıtlar ve Kartlar"dan geçiş yap. Kariyerin bitince jüri koltuğuna geçip yeni adayları sen yetiştirebilirsin. 13 farklı son ve rol var; debüt eden karakterin sonraki menajer kariyerlerinin seçmelerine katılır. Yorgun yorgun çalışırsan hastalanabilirsin; dinlenmek ya da acıya rağmen sahneye çıkmak senin kararın. Takipçin arttıkça giderlerin de büyür; Evim\'deki Yatırım sekmesinden gelir kapısı açabilirsin. Dans düellosunda ışığına yetiş ve çıkan oka kaydır.'
  ),
];

// "Nasıl Oynanır?" rehberi (menü + ilk kariyerde otomatik açılır)
class HowToPlayScreen extends StatelessWidget {
  const HowToPlayScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppColors.bordo,
        flexibleSpace: const DecoratedBox(
            decoration: BoxDecoration(gradient: AppColors.headerGradient)),
        title: const Text('📖 Nasıl Oynanır?'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(14),
        children: [
          ...kHowToSections.map((s) => Card(
                margin: const EdgeInsets.only(bottom: 10),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(s.icon, style: const TextStyle(fontSize: 26)),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(s.title,
                                style: const TextStyle(
                                    fontWeight: FontWeight.bold, fontSize: 15)),
                            const SizedBox(height: 3),
                            Text(s.body,
                                style:
                                    const TextStyle(fontSize: 13, height: 1.3)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              )),
          const SizedBox(height: 6),
          Center(
            child: Text('İyi şanslar, menajer! 🌟',
                style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: AppColors.primary.withAlpha(200))),
          ),
        ],
      ),
    );
  }
}

class FinanceHistoryScreen extends ConsumerWidget {
  const FinanceHistoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final txns = ref.watch(transactionsProvider).value ?? [];
    // absMonth'a göre grupla (sıra korunur — provider desc döndürür)
    final groups = <int, List<Transaction>>{};
    for (final t in txns) {
      groups.putIfAbsent(t.absMonth, () => []).add(t);
    }
    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppColors.bordo,
        flexibleSpace: const DecoratedBox(
            decoration: BoxDecoration(gradient: AppColors.headerGradient)),
        title: const Text('💰 Mali Geçmiş'),
      ),
      body: txns.isEmpty
          ? const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                    'Henüz mali hareket yok.\nŞarkı, konser, maaş gibi işlemler burada birikecek.',
                    textAlign: TextAlign.center),
              ),
            )
          : ListView(
              padding: const EdgeInsets.all(12),
              children: groups.entries.map((entry) {
                final items = entry.value;
                final net = items.fold<int>(0, (s, t) => s + t.amount);
                final first = items.first;
                return Card(
                  margin: const EdgeInsets.only(bottom: 10),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                                '${first.year}. Yıl • ${first.displayMonth}. Ay',
                                style: const TextStyle(
                                    fontWeight: FontWeight.bold, fontSize: 15)),
                            Text('${net >= 0 ? "+" : ""}${fmtCount(net)}₺',
                                style: TextStyle(
                                    fontWeight: FontWeight.w900,
                                    color: net >= 0
                                        ? AppColors.success
                                        : AppColors.danger)),
                          ],
                        ),
                        const Divider(height: 14),
                        ...items.map((t) {
                          final meta = _txnMeta(t.category);
                          final income = t.amount >= 0;
                          return Padding(
                            padding: const EdgeInsets.symmetric(vertical: 3),
                            child: Row(
                              children: [
                                Icon(meta.icon,
                                    size: 16, color: AppColors.textSecondary),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(t.label,
                                      style: const TextStyle(fontSize: 13)),
                                ),
                                Text(
                                    '${income ? "+" : ""}${fmtCount(t.amount)}₺',
                                    style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w700,
                                        color: income
                                            ? AppColors.success
                                            : AppColors.danger)),
                              ],
                            ),
                          );
                        }),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
    );
  }
}

// Genel aksiyon sonucu pop-up'ı (snackbar yerine — görsellik için)
void showActionResult(BuildContext context, String message,
    {bool success = true, String? title}) {
  showDialog(
    context: context,
    builder: (dctx) => AlertDialog(
      title: Text(title ?? (success ? '✅ Başarılı' : '⚠️ Olmadı')),
      content: Text(message, style: const TextStyle(fontSize: 14)),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(dctx), child: const Text('Tamam')),
      ],
    ),
  );
}

// Sosyal medya buzz pop-up'ı (snackbar yerine — görsellik için)
void showBuzzDialog(BuildContext context, String text) {
  showDialog(
    context: context,
    builder: (dctx) => AlertDialog(
      title: const Row(
        children: [
          Text('🐦', style: TextStyle(fontSize: 22)),
          SizedBox(width: 8),
          Text('Sosyal Medyada'),
        ],
      ),
      content: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.accentBlue.withAlpha(18),
          borderRadius: BorderRadius.circular(AppColors.radius),
          border: Border.all(color: AppColors.accentBlue.withAlpha(60)),
        ),
        child: Text(text, style: const TextStyle(fontSize: 14)),
      ),
      actions: [
        TextButton(
          onPressed: () {
            Navigator.pop(dctx);
            Navigator.of(dctx).push(
                MaterialPageRoute(builder: (_) => const RoomScreen(Room.kafe)));
          },
          child: const Text('Akışı Gör'),
        ),
        TextButton(
            onPressed: () => Navigator.pop(dctx), child: const Text('Kapat')),
      ],
    ),
  );
}

// ── Ödül kazanma popup'ı (kupa + yazı) ──
// ── Ödül töreni ekranı (Yılın Grubu için dramatik açılış) ──
class AwardCeremonyScreen extends StatefulWidget {
  final String groupName;
  const AwardCeremonyScreen({super.key, required this.groupName});
  @override
  State<AwardCeremonyScreen> createState() => _AwardCeremonyScreenState();
}

class _AwardCeremonyScreenState extends State<AwardCeremonyScreen> {
  bool _revealed = false;

  @override
  void dispose() {
    GameAudio.I.music(Music.bina);
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    GameAudio.I.music(Music.odul);
    Future.delayed(const Duration(milliseconds: 1400), () {
      if (!mounted) return;
      setState(() => _revealed = true);
      playConfetti(context, big: true);
    });
  }

  @override
  Widget build(BuildContext context) {
    final u = pixelUnit(context);
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ListView(
            shrinkWrap: true,
            padding: EdgeInsets.all(8 * u),
            children: [
              const PixelText('YILIN GRUBU ÖDÜLLERİ',
                  align: TextAlign.center, color: Colors.white),
              SizedBox(height: 6 * u),
              Center(
                child: SizedBox(
                  width: 228 * u,
                  height: _roomH * u,
                  child: Stack(alignment: Alignment.center, children: [
                    const _Frame('assets/pixel/oda_sahne.png',
                        w: 228, h: _roomH, rows: 4),
                    PixelIcon(_revealed ? PixelGlyph.trophy : PixelGlyph.mail,
                        scale: 4, color: _revealed ? Px.gold[3] : Colors.white),
                  ]),
                ),
              ),
              SizedBox(height: 8 * u),
              PixelText(_revealed ? 'Ve kazanan...' : 'Zarf açılıyor...',
                  align: TextAlign.center, color: Px.pink[4]),
              if (_revealed) ...[
                SizedBox(height: 4 * u),
                PixelText(widget.groupName,
                    scale: 3,
                    align: TextAlign.center,
                    color: Px.gold[4],
                    shadow: Px.gold[0]),
                SizedBox(height: 4 * u),
                const PixelText('Erişim +300K · Takipçi +50K · İtibar +10',
                    align: TextAlign.center, color: Colors.white),
                SizedBox(height: 10 * u),
                PixelButton(
                    label: 'Muhteşem!',
                    glyph: PixelGlyph.star,
                    onTap: () => Navigator.pop(context)),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

// ── Ödül kazanma popup'ı (kupa + yazı) ──
class _AwardDialog extends StatelessWidget {
  final String title;
  const _AwardDialog({required this.title});

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      child: Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppColors.radius),
          gradient: const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF3B0D1F), Color(0xFF160314)],
          ),
          border: Border.all(color: AppColors.gold, width: 2),
          boxShadow: [
            BoxShadow(color: AppColors.gold.withAlpha(60), blurRadius: 0),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('🏆', style: TextStyle(fontSize: 72)),
            const SizedBox(height: 12),
            const Text('ÖDÜL KAZANDIN!',
                style: TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 16,
                    letterSpacing: 1.5,
                    color: AppColors.gold)),
            const SizedBox(height: 16),
            Text(title,
                textAlign: TextAlign.center,
                style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 22,
                    color: Colors.white)),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.gold,
                    foregroundColor: Colors.black87,
                    elevation: 5,
                    shadowColor: AppColors.gold.withAlpha(120),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: const PixelBorder()),
                onPressed: () => Navigator.pop(context),
                child: const Text('Harika!',
                    style:
                        TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Gazete küpürü popup'ı (ay sonu manşeti) ──
// ── FLAŞ HABER: üye ayrılığı son dakika popup'ı ──────────────────────────────
class _FlashNewsDialog extends StatelessWidget {
  final List<String> names;
  const _FlashNewsDialog({required this.names});

  @override
  Widget build(BuildContext context) {
    final who = names.join(' ve ');
    return Dialog(
      backgroundColor: Colors.transparent,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 360),
        decoration: BoxDecoration(
          color: const Color(0xFF16101E),
          borderRadius: BorderRadius.circular(AppColors.radius),
          border: Border.all(color: AppColors.danger, width: 2),
          boxShadow: [
            BoxShadow(
                color: AppColors.danger.withAlpha(90),
                blurRadius: 0,
                offset: const Offset(0, 8)),
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Kırmızı son dakika bandı
            Container(
              width: double.infinity,
              color: AppColors.danger,
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.bolt, color: Colors.white, size: 18),
                  SizedBox(width: 6),
                  Text('FLAŞ HABER',
                      style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w900,
                          fontSize: 15,
                          letterSpacing: 3)),
                  SizedBox(width: 6),
                  Icon(Icons.bolt, color: Colors.white, size: 18),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 14),
              child: Column(
                children: [
                  const Text('💔', style: TextStyle(fontSize: 44)),
                  const SizedBox(height: 10),
                  Text('$who GRUPTAN AYRILDI!'.toUpperCase(),
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 19,
                          fontWeight: FontWeight.w900,
                          height: 1.2)),
                  const SizedBox(height: 8),
                  const Text(
                      'Sosyal medya çalkalanıyor — hayranlar tepkilerini art arda paylaşıyor. Takipçi ve erişim düştü.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.white70, fontSize: 13)),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white70,
                        backgroundColor: Colors.transparent,
                        side: const BorderSide(color: Colors.white30),
                      ),
                      onPressed: () => Navigator.pop(context),
                      child: const Text('Kapat'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.danger,
                          foregroundColor: Colors.white),
                      icon: const Icon(Icons.forum, size: 18),
                      label: const Text('Yorumları Gör'),
                      onPressed: () {
                        Navigator.pop(context);
                        Navigator.of(context).push(MaterialPageRoute(
                            builder: (_) => const RoomScreen(Room.kafe)));
                      },
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Sahne Haber: flaş gelişmeleri neon bir yayın ekranında gösterir.
class NewspaperDialog extends StatelessWidget {
  final String headline;
  const NewspaperDialog({super.key, required this.headline});

  @override
  Widget build(BuildContext context) {
    final u = pixelUnit(context);
    return Dialog(
      backgroundColor: Colors.transparent,
      shape: const RoundedRectangleBorder(),
      elevation: 0,
      insetPadding: EdgeInsets.all(8 * u),
      child: SingleChildScrollView(
        child: PixelPanel(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                color: Px.red[2],
                padding: EdgeInsets.symmetric(vertical: 3 * u),
                child: const PixelText('SAHNE HABER',
                    scale: 2, align: TextAlign.center, color: Colors.white),
              ),
              Image.asset('assets/pixel/haber.png',
                  fit: BoxFit.fitWidth,
                  filterQuality: FilterQuality.none,
                  excludeFromSemantics: true),
              SizedBox(height: 5 * u),
              PixelText(headline, scale: 2, align: TextAlign.center),
              SizedBox(height: 4 * u),
              const PixelText('Magazin dünyası bunu konuşuyor.',
                  align: TextAlign.center, color: Px.textSoft),
              SizedBox(height: 6 * u),
              PixelButton(label: 'Kapat', onTap: () => Navigator.pop(context)),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Akış kartı ──
class _FeedCard extends StatelessWidget {
  final Event ev;
  const _FeedCard({required this.ev});

  @override
  Widget build(BuildContext context) {
    final meta = kEventCategoryMeta[ev.category];
    final isNews = ev.category == 'news';
    return Card(
      margin: const EdgeInsets.only(bottom: 6),
      color: isNews
          ? Color.alphaBlend(
              AppColors.secondary.withAlpha(28), AppColors.surface)
          : AppColors.surface,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(meta?.emoji ?? '•', style: const TextStyle(fontSize: 15)),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(ev.title,
                      style: const TextStyle(
                          fontWeight: FontWeight.bold, fontSize: 14)),
                ),
                Text(monthYearLabel(ev.monthOccurred),
                    style: const TextStyle(
                        fontSize: 11, color: AppColors.textTertiary)),
              ],
            ),
            if (ev.description != null && ev.description!.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(ev.description!,
                  style: const TextStyle(
                      fontSize: 12, color: AppColors.textPrimary)),
            ],
            if (ev.resolutionChoice != null) ...[
              const SizedBox(height: 6),
              Text('Kararın: ${ev.resolutionChoice}',
                  style: const TextStyle(
                      fontSize: 12,
                      fontStyle: FontStyle.italic,
                      color: AppColors.accentBlue)),
            ],
            if (ev.resolutionOutcome != null &&
                ev.resolutionOutcome!.isNotEmpty &&
                ev.category != 'news') ...[
              const SizedBox(height: 4),
              Text(ev.resolutionOutcome!,
                  style: const TextStyle(
                      fontSize: 11, color: AppColors.textTertiary)),
            ],
          ],
        ),
      ),
    );
  }
}
