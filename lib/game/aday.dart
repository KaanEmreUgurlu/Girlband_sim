part of '../main.dart';

// Aday modu: gruba girmeye çalışan tek bir kişinin hikâyesi.

final soloSaveProvider = Provider<SoloState?>(
    (ref) => SoloStore(ref.watch(sharedPrefsProvider)).load());

Future<void> openSolo(BuildContext context, WidgetRef ref, {int? slot}) async {
  GameAudio.I.music(Music.bina);
  ref.read(sharedPrefsProvider).setString(_lastModeKey, 'idol');
  await Navigator.of(context)
      .push(MaterialPageRoute(builder: (_) => SoloScreen(slot: slot)));
  GameAudio.I.music(Music.menu);
  ref.invalidate(soloSaveProvider);
}

enum _SoloView {
  hub,
  auditions,
  board,
  quit,
  people,
  shop,
  feed,
  music,
  work,
  crew,
  story,
  house,
  memories
}

/// Kısa duyuru: seçim sonucu, seçme sonucu, hafta özeti.
class _Note {
  final String title, text;
  final String? effects;
  final Mood mood;
  final List<Color> ramp;
  final Widget? extra;
  const _Note(this.title, this.text,
      {this.extra, this.effects, this.mood = Mood.normal, this.ramp = Px.pink});
}

class _Jury {
  final Agency agency;
  final double performance;
  final List<JuryQuestion> questions;
  int index = 0, points = 0;
  _Jury(this.agency, this.performance, this.questions);
}

class SoloScreen extends ConsumerStatefulWidget {
  final int? slot; // null: son oynanan
  const SoloScreen({super.key, this.slot});
  @override
  ConsumerState<SoloScreen> createState() => _SoloScreenState();
}

class _SoloScreenState extends ConsumerState<SoloScreen> {
  late final SoloStore _store =
      SoloStore(ref.read(sharedPrefsProvider), widget.slot);
  bool _juryWarned = false;
  SoloGame? _game;
  _SoloView _view = _SoloView.hub;
  _Note? _note;
  _Note? _next; // nottan sonra gösterilecek not
  int _phoneTab = 0;
  _Jury? _jury;
  String? _last; // son etkinliğin özeti
  bool _onStage = false;
  int _musicTab = 0; // kayıttan dönünce albüm sekmesi açılır
  final _scroll = ScrollController();

  @override
  void initState() {
    super.initState();
    final s = _store.load();
    if (s != null) _game = SoloGame(s);
  }

  @override
  void dispose() {
    LookStore.I.clear(this);
    _scroll.dispose();
    super.dispose();
  }

  void _update(VoidCallback f) {
    setState(f);
    final s = _game?.s;
    if (s != null) {
      unawaited(s.ending == null ? _store.save(s) : _store.finish(s));
    }
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  void _act(SoloAction a) {
    final why = _game!.blocked(a);
    if (why != null) {
      GameFeedback.blocked();
      setState(() => _last = why);
      return;
    }
    // Liste yerinde kalsın: art arda seçim yapılır.
    setState(() => _last = '${a.label}: ${_game!.act(a)}');
    unawaited(_store.save(_game!.s));
  }

  void _endWeek() => _update(() {
        final notes = _game!.endWeek();
        _last = _game!.career
            ? notes.join(' ')
            : ['${_game!.s.week}. hafta başladı.', ...notes].join(' ');
        if (_last!.isEmpty) _last = null;
        if (_game!.event?.sudden ?? false) GameAudio.play(Sfx.haber);
      });

  // Yetenek verilirse onun oyunu, verilmezse ritim oyunu açılır.
  Future<double?> _perform(
      [Skill? skill, String title = 'Sahne senin!', bool flow = false]) async {
    if (_onStage) return null;
    _onStage = true;
    final p = await Navigator.of(context).push<double>(MaterialPageRoute(
        builder: (_) => skill == null && !flow
            ? RhythmScreen(portraits: _crew(_game!), solo: true)
            : SkillGameScreen(
                skill: skill ?? Skill.dans,
                title: title,
                flow: flow,
                portraits: _crew(_game!))));
    _onStage = false;
    return p == null ? null : _game!.hurtShow(p);
  }

  Future<double?> _duelStage(String foe, int? face, double power) async {
    if (_onStage) return null;
    _onStage = true;
    final p = await Navigator.of(context).push<double>(MaterialPageRoute(
        builder: (_) => DuelScreen(
            me: _game!.s.portrait, foe: face, foeName: foe, power: power)));
    _onStage = false;
    return p == null ? null : _game!.hurtShow(p);
  }

  // Sahnede kimler var: takım, grup ya da tek başına.
  static List<int?> _crew(SoloGame g) {
    final s = g.s;
    if (g.career && s.path != SoloPath.solo) {
      final m = s.mates;
      return [
        for (final p in m.take(2)) p.portrait,
        s.portrait,
        for (final p in m.skip(2)) p.portrait
      ];
    }
    if (s.evaluationDue) {
      final team =
          s.peers.where((p) => p.name == s.who || p.name == s.who2).toList();
      return [
        if (team.isNotEmpty) team.first.portrait,
        s.portrait,
        if (team.length > 1) team.last.portrait
      ];
    }
    if (s.pending.contains('duello')) {
      return [s.portrait, s.peers.firstWhere((p) => p.name == s.who).portrait];
    }
    return [s.portrait];
  }

  Future<void> _play(List<CutScene> scenes) => Navigator.of(context)
      .push(MaterialPageRoute<void>(builder: (_) => SoloCutscene(scenes)));

  Future<void> _begin(SoloGame x) async {
    unawaited(_store.save(x.s));
    await _play(introScenes(x.s));
    if (!mounted) return;
    _update(() {
      _game = x;
      _note = null;
      _last = null;
      _view = _SoloView.hub;
    });
  }

  Future<void> _move(int i) async {
    if (!_game!.moveTo(i)) return;
    unawaited(_store.save(_game!.s));
    await _play(movingScenes(_game!.s));
    if (mounted) {
      setState(() => _last = 'Yeni evin: ${kHomes[i].name}. Hayırlı olsun!');
    }
  }

  Future<void> _moveHouse() async {
    _game!.moveToHouse();
    unawaited(_store.save(_game!.s));
    await _play(movingScenes(_game!.s));
    if (mounted) _open(_SoloView.house);
  }

  Future<void> _duel() async {
    final foe = _game!.s.who!;
    final face = _game!.s.peers.firstWhere((x) => x.name == foe).portrait;
    final p = await _duelStage(foe, face, _game!.duelPower(foe));
    if (p == null || !mounted) return;
    final r = _game!.duel(p);
    await _afterEval(
        r, r.passed ? 'Düelloyu kazandın!' : '$foe düelloyu kazandı');
  }

  // Hastayken sahneye çıkmak yerine dinlen.
  void _rest(String kind) => _update(() {
        _game!.restStage(kind);
        _last = null;
        _note = _Note(
            'Dinlendin',
            kind == 'sahne'
                ? 'Şarkı sensiz duyuruldu. Sesin ve bedenin teşekkür etti.'
                : 'Konser iptal edildi. İmajın biraz zedelendi.',
            mood: Mood.sad);
      });

  // Ek bölüm kaptıysan sahnede onun oyununu oynarsın.
  Future<void> _stage() async {
    final x = _game!.extraPart;
    final p = x == null
        ? await _perform()
        : await _perform(
            x.skill, '${x.label} bu gece senin', x == SongPart.merkez);
    if (p == null || !mounted) return;
    _update(() {
      final g = _game!, s = g.s;
      final r = g.release(p);
      GameAudio.play(r.position <= 25 ? Sfx.alkis : Sfx.red);
      _last = null;
      final boom = s.last['ek_sonuc'] ?? 0;
      final part = SongPart.values[s.last['ek_bolum'] ?? 0].label.toLowerCase();
      final gain = fmtMoney(s.last['ek_kazanc'] ?? 0);
      final foe = s.last['ezeli_sira'];
      final song = _Note(
          r.position == 1 ? '1 NUMARA!' : '${r.position}. sıra',
          r.position == 1
              ? '"${r.title}" bu sabah bütün listelerin zirvesinde. Telefonun susmuyor.'
              : r.position <= 10
                  ? '"${r.title}" ilk 10\'da! Sokakta biri nakaratı mırıldanıyordu.'
                  : r.position <= 25
                      ? '"${r.title}" sessizce yükseliyor. Yorumlar sıcak.'
                      : '"${r.title}" beklediğiniz kadar tutmadı. Kuliste kimse konuşmadı.',
          effects:
              'Takipçi +${fmtMoney(s.last['son_kazanc'] ?? 0)} · Payın %${r.share}${s.last['son_skandal'] == 1 ? ' · Sözler tartışma yarattı, imaj −7' : ''}${foe == null ? '' : '\nAynı gece ${s.rival} $foe. sıraya girdi: ${r.position < foe ? 'onu geçtin!' : 'bu kez o önde.'}'}',
          extra: r.lines.isEmpty ? null : _LyricSheet(r.lines, s.name),
          mood: r.position <= 25 ? Mood.happy : Mood.sad,
          ramp: r.position <= 10 ? Px.gold : Px.pink);
      _next = null;
      _note = song;
      if (boom == 1 || boom == 2) {
        // Önce gecenin olayı, sonra liste sonucu.
        if (boom == 1) GameAudio.play(Sfx.kutla);
        _next = song;
        _note = boom == 1
            ? _Note('PATLADIN!',
                'Kimse senden $part beklemiyordu. Müzik durduğunda salon bir saniye sustu, sonra yıkıldı. Sabah bütün ekranlarda o on beş saniye vardı.',
                effects:
                    'Takipçi +$gain · Karizma +3 · İmaj +5 · Artık $part için de adın geçiyor',
                mood: Mood.happy,
                ramp: Px.gold)
            : _Note('Fazla geldi',
                '${part[0].toUpperCase()}${part.substring(1)} senindi ama adımların bir vuruş geride kaldı. Kesitler çoktan dolaşıyor.',
                effects: 'Takipçi −$gain · İmaj −5',
                mood: Mood.sad,
                ramp: Px.red);
      }
    });
  }

  Future<void> _record() async {
    final p = await _perform(_game!.takeSkill, 'Kayıt başladı');
    if (p == null || !mounted) return;
    _update(() {
      final g = _game!, title = g.s.draft?.title ?? '';
      final v = g.record(p);
      _last = null;
      _note = _Note(
          v >= 70
              ? 'Tek seferde!'
              : v >= 40
                  ? 'Kayıt tamam'
                  : 'Kırk ikinci deneme',
          v >= 70
              ? 'Yapımcı kulaklığını çıkardı ve bir süre konuşmadı. "$title" hazır.'
              : v >= 40
                  ? 'Birkaç nefes, birkaç tekrar. "$title" hazır.'
                  : 'Işıklar sabaha kadar yandı. "$title" bitti ama herkes daha iyisini biliyor.',
          effects: 'Kayıt kalitesi $v/100. Sahne gecesinin sonucunu etkiler.',
          mood: v >= 40 ? Mood.happy : Mood.tired,
          ramp: v >= 70 ? Px.gold : Px.pink);
    });
  }

  // ── Turne ──

  Future<void> _route(TourRoute r) async {
    final g = _game!;
    if (g.s.tour != null) return;
    g.startTour(r);
    unawaited(_store.save(g.s));
    await _play(tourScenes(g.s, r));
    if (mounted) _update(() => _last = null);
  }

  void _road(int i) {
    final e = roadOf(_game!.s.tour?.road);
    final c = e?.choices[i];
    if (c != null && c.fx.money < 0 && _game!.s.money < -c.fx.money) {
      GameFeedback.blocked();
      return;
    }
    _update(() {
      final title = _game!.fill(e!.title);
      final r = _game!.roadChoice(i)!;
      _note = _Note(title, r.text,
          effects: r.effects, mood: Mood.happy, ramp: Px.blue);
    });
  }

  Future<void> _night(SingMode m) async {
    // Yalnızca son gece oynanır; ötekiler tek kararla geçer.
    var p = -1.0;
    if (_game!.lastNight) {
      final x = await _perform(null, 'Turnenin son gecesi',
          (_game!.s.last['turne_sayisi'] ?? 0).isOdd);
      if (x == null || !mounted) return;
      p = x;
    }
    _update(() {
      final g = _game!, r = g.playNight(m, p);
      GameAudio.play(r.full ? Sfx.alkis : Sfx.red);
      _note = _Note(
          r.lost
              ? 'Ses yok'
              : r.full
                  ? '${r.city} ayakta!'
                  : '${r.city} yarı dolu',
          r.text,
          effects: '+${fmtMoney(r.money)}₺ · Takipçi +${fmtMoney(r.fans)}',
          mood: r.lost
              ? Mood.sad
              : r.full
                  ? Mood.happy
                  : Mood.tired,
          ramp: r.lost
              ? Px.red
              : r.full
                  ? Px.gold
                  : Px.blue);
      if (g.tourOver) {
        final e = g.endTour();
        _next = _Note(e.title, e.text,
            effects: e.effects,
            mood: e.good ? Mood.happy : Mood.tired,
            ramp: e.good ? Px.gold : Px.lilac);
      }
    });
  }

  // ── Klip ──

  Future<void> _clip(
      ClipPlace place, ClipConcept c, ClipBudget b, bool bold) async {
    final p = await _perform(c.skill, 'Kamera, kayıt!', c == ClipConcept.isyan);
    if (p == null || !mounted) return;
    _update(() {
      final g = _game!, r = g.shootClip(place, c, b, bold, p);
      GameAudio.play(r.good ? Sfx.kutla : Sfx.onay);
      _note = _Note(r.good ? 'Klip yayında!' : 'Klip çıktı', r.text,
          effects: r.effects,
          extra: _ClipSet(place, g.s),
          mood: r.good ? Mood.happy : Mood.tired,
          ramp: r.good ? Px.gold : Px.blue);
    });
  }

  // Görünüş değişince bütün portreler ve küçük karakterler boyanır.
  void _dress() {
    final g = _game;
    if (g == null) return;
    final onStage = const {'sahne'}.contains(g.s.lastPlace) ||
        g.s.pending.any((p) => const {'sahne', 'konser', 'odul'}.contains(p));
    unawaited(LookStore.I.set(
        g.s.portrait, onStage && g.career ? g.stageLook : g.look,
        owner: this));
  }

  Future<void> _retire() async {
    final s = _game!.s;
    // Tek jüri koltuğu var; süren jüri sessizce silinmez.
    if (_store.jury() != null && !_juryWarned) {
      return setState(() => _juryWarned = true);
    }
    await _store.saveJury(JuryGame.retire(s).s);
    if (!mounted) return;
    ref.invalidate(jurySaveProvider);
    await Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(builder: (_) => const JuryScreen()));
  }

  // ── Ezeli rakip ──

  Future<void> _face(Skill? k) async {
    var p = -1.0;
    if (k != null) {
      final x = k == Skill.dans
          ? await _duelStage(_game!.s.rival, _game!.s.rivalPortrait,
              _game!.foeDancePower)
          : await _perform(k, '${_game!.s.rival} ile kapışma');
      if (x == null || !mounted) return;
      p = x;
    }
    _update(() {
      final r = _game!.faceOff(k, p);
      GameAudio.play(r.good ? Sfx.kutla : Sfx.red);
      _note = _Note(r.title, r.text,
          effects: r.effects,
          mood: r.good ? Mood.happy : Mood.sad,
          ramp: r.good ? Px.gold : Px.red);
    });
  }

  Future<void> _show(Gig gig) async {
    final g = _game!;
    if (!g.s.pending.contains('konser') && g.showBlocked() != null) return;
    // Bir konser Sahne Akışı, bir konser ritim.
    final flow = (_game!.s.last['konser_sayisi'] ?? 0).isEven;
    final p = await _perform(null, gig.title, flow);
    if (p == null || !mounted) return;
    _update(() {
      final r = _game!.playGig(gig, p);
      GameAudio.play(r.full ? Sfx.alkis : Sfx.red);
      _view = _SoloView.hub;
      _last = null;
      _note = _Note(
          r.full ? 'Kapalı gişe!' : 'Boş koltuklar', '${gig.title}. ${r.text}',
          effects:
              '${fmtMoney(r.seats)} kişi · +${fmtMoney(r.money)}₺ · Takipçi +${fmtMoney(r.fans)}',
          mood: r.full ? Mood.happy : Mood.sad,
          ramp: r.full ? Px.gold : Px.blue);
    });
  }

  // Albüm için kayıt: sözler hazır, sıra mikrofonda.
  Future<void> _vault(SongDraft d, String vote) async {
    if (_game!.vaultBlocked() != null) return;
    final skill = _game!.skillOfDraft(d);
    final p = await _perform(
        skill, 'Albüm kaydı', skill == Skill.dans && _game!.s.turn.isOdd);
    if (p == null || !mounted) return;
    _update(() {
      final g = _game!, x = g.recordVault(d, p);
      _musicTab = 2;
      _last = null;
      _note = _Note('Arşive kaldırıldı',
          '"${x.title}" bir diske kaydedildi, üstüne de "Kimseye çalma" yazıldı. Albüm çıkınca ilk kez duyulacak.',
          effects: [if (vote.isNotEmpty) vote, 'Kayıt: ${g.vaultGrade(x)}']
              .join(' · '),
          extra: _LyricSheet(x.lines, g.s.name),
          mood: Mood.happy,
          ramp: Px.gold);
    });
  }

  Future<void> _offer(int i) async {
    final g = _game!, before = g.s.phase, team = g.s.group;
    final r = g.answerOffer(i);
    final debut = before == SoloPhase.stajyer && g.career;
    if (debut) unawaited(_store.debuted(g.s));
    unawaited(_store.save(g.s));
    if (debut || g.career && g.s.group != team) {
      await _play(debutScenes(g.s));
      if (!mounted) return;
    }
    GameAudio.play(r.good ? Sfx.onay : Sfx.red);
    _update(() {
      _last = null;
      _note = _Note(r.title, r.text,
          effects: r.effects,
          mood: r.good ? Mood.happy : Mood.sad,
          ramp: r.good ? Px.gold : Px.blue);
    });
  }

  Future<void> _rideTo(Ride r) async {
    final fresh = _game!.takeRide(r);
    unawaited(_store.save(_game!.s));
    if (fresh) {
      GameAudio.play(Sfx.kutla);
      await _play(rideScenes(_game!.s, r));
    }
    if (mounted) {
      setState(() => _last = '${r.label}: Artık yolda seni böyle görecekler.');
    }
  }

  void _album(AlbumRecord a, String note) => _update(() {
        GameAudio.play(Sfx.kutla);
        final s = _game!.s;
        _view = _SoloView.hub;
        _last = null;
        _note = _Note(
            a.medal.isEmpty ? 'Albüm raflarda' : '${a.medal} plak!',
            a.score >= 75
                ? 'Eleştirmenler ilk kez aynı cümlede anlaştı: "Dinleyin."'
                : a.score >= 50
                    ? 'Albüm güzel karşılandı. Birkaç şarkı şimdiden ezberlendi.'
                    : 'Yorumlar karışık. "Aceleye gelmiş" cümlesi üç kez geçti.',
            effects: note,
            extra: _AlbumCard(
                a, _crew(_game!).whereType<int>().toList(), s.portrait),
            mood: a.score >= 50 ? Mood.happy : Mood.sad,
            ramp: Px.gold);
      });

  Future<void> _awards() async {
    final won = _game!.awardNight();
    unawaited(_store.save(_game!.s));
    await _play(awardScenes(_game!.s, won));
    if (!mounted) return;
    GameAudio.play(won.isEmpty ? Sfx.onay : Sfx.kutla);
    _update(() => _note = won.isEmpty
        ? const _Note('Bu yıl olmadı',
            'Alkışladın, gülümsedin ve eve yürüyerek döndün. Gelecek yıl için bir cümle yazdın.')
        : _Note('Ödül gecesi', won.join(', '),
            effects: 'Ödül rafın artık daha dolu.',
            mood: Mood.happy,
            ramp: Px.gold));
  }

  Future<void> _audition(Agency a) async {
    if (_game!.auditionBlocked(a) != null) return;
    final p = await _perform(_game!.topSkill(a), '${a.name} seçmesi');
    if (p == null || !mounted) return;
    setState(() => _jury = _Jury(a, p, _game!.questions()));
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  void _answer(Trait t) {
    final j = _jury!;
    j.points += _game!.answerPoints(j.agency, t);
    if (++j.index < j.questions.length) {
      setState(() {});
      return;
    }
    _update(() {
      final r = _game!.audition(j.agency, j.performance, j.points);
      _jury = null;
      _view = _SoloView.hub;
      _last = null;
      GameAudio.play(r.passed ? Sfx.alkis : Sfx.red);
      _note = r.passed
          ? _Note('Kabul edildin!', r.feedback,
              mood: Mood.happy,
              ramp: Px.gold,
              effects:
                  '10 adaydan 5 kişi debüt edecek. ${_game!.weeksToEval} hafta sonra ilk değerlendirme.')
          : _Note('Bu sefer olmadı', r.feedback,
              mood: Mood.sad,
              ramp: Px.blue,
              effects:
                  'Deneyim kazandın. ${_game!.timed ? 'Bu sezon ${j.agency.name} kapısı kapandı.' : '${j.agency.name} için 4 hafta beklemelisin.'}');
    });
  }

  Future<void> _evaluate() async {
    if (!_game!.s.evaluationDue) return;
    final p =
        await _perform(_game!.s.mission, '${_game!.s.mission.label} görevi');
    if (p == null || !mounted) return;
    await _afterEval(_game!.evaluate(p));
  }

  Future<void> _afterEval(EvalResult r, [String? duel]) async {
    final s = _game!.s;
    GameAudio.play(r.passed ? Sfx.alkis : Sfx.red);
    if (r.debut) {
      unawaited(_store.debuted(s));
      unawaited(_store.save(s));
      await _play(debutScenes(s));
      if (!mounted) return;
    }
    _update(() {
      _last = null;
      final night = [
        if (r.bigYes) 'Takımın gecenin en iyisi seçildi: Büyük Evet!',
        if (r.bigNo) 'Takımın gecenin en zayıfı seçildi: Büyük Hayır.',
        if (r.mvp) 'Gecenin yıldızı sensin: MVP +1.',
        if (r.out.isNotEmpty) 'Ayrılanlar: ${r.out.join(', ')}.',
      ].join(' ');
      if (r.debut) {
        _note = _Note('DEBÜT!', _game!.endingTextOf(s.role!),
            effects:
                'Rolün: ${s.role!.label}. Kariyerin şimdi başlıyor. İmza parası +4.000₺',
            mood: Mood.happy,
            ramp: Px.gold);
      } else if (r.duel) {
        _note = _Note('${r.rank}. sıra: tehlike',
            'Işıklar kırmızıya döndü. Son bir şansın var: ${s.who} ile düello.',
            effects: night, mood: Mood.sad, ramp: Px.red);
      } else if (r.passed) {
        _note = _Note(duel ?? '${r.rank}. sıradasın!',
            'Antrenör adını okudu ve listeye bir yıldız çizdi. Yola devam!',
            effects: night, mood: Mood.happy, ramp: Px.gold);
      } else {
        _note = _Note(duel ?? '${r.rank}. sıra yetmedi',
            'Ajansın kapısından valizinle çıktın. Öğrendiklerin seninle kaldı; başka kapılar var.',
            effects: '$night Ajans yol parası verdi: +1.000₺',
            mood: Mood.sad,
            ramp: Px.blue);
      }
    });
  }

  Future<void> _choose(int i) async {
    final e = _game!.event!;
    // Seçim, sevgiliyi ayırabilir; başlık önce doldurulur.
    final title = _game!.fill(e.title);
    double? duel;
    if (e.choices[i].duel) {
      final s = _game!.s;
      duel = await _duelStage(
          s.rival, s.rivalPortrait, _game!.duelPower(s.rival));
      if (duel == null || !mounted) return;
    }
    final r = _game!.choose(i, duel: duel);
    if (r == null) return;
    if (e.key == 'anne_kayip') {
      unawaited(_store.save(_game!.s));
      await _play(memoryScenes(_game!.s));
      if (!mounted) return;
    }
    _update(() {
      if (_game!.s.ending == null) {
        _note = _Note(title, r.text,
            effects: r.effects,
            mood: e.key == 'anne_kayip' ? Mood.sad : Mood.normal);
      }
    });
  }

  void _open(_SoloView v) {
    setState(() {
      _view = v;
      _musicTab = 0;
      _last = null;
    });
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  void _back() {
    if (_view != _SoloView.hub && _jury == null) {
      setState(() => _view = _SoloView.hub);
    } else {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final u = pixelUnit(context);
    _dress();
    final g = _game;
    final s = g?.s;
    final List<Widget> body;
    var bottom = false;
    if (g == null || s == null) {
      body = [_SoloCreate(endings: _store.endings(), onStart: _begin)];
    } else if (s.ending != null) {
      body = _endingView(u, g);
    } else if (_note != null) {
      body = [_noteView(u, _note!, s)];
    } else if (g.event != null) {
      body = [_eventView(u, g)];
    } else if (_jury != null) {
      body = [_juryView(u, g, _jury!)];
    } else if (s.pending.isNotEmpty) {
      final was = s.pending.first;
      final lines = s.draft?.lines;
      body = [
        _BigMoment(g,
            key: ValueKey('${s.pending.first}${s.turn}'),
            onStage: _stage,
            onRest: _rest,
            onDuel: _duel,
            onAwards: _awards,
            onRecord: _record,
            onOffer: _offer,
            onShow: _show,
            onRoute: _route,
            onRoad: _road,
            onNight: _night,
            onFace: _face,
            onClip: _clip,
            onRefresh: () => _update(() {}),
            onSkipTour: () => _update(g.skipTour),
            onCancel: () => _update(g.dropExtra),
            onDone: (title, text, effects, good) => _update(() {
                  _last = null;
                  if (s.ending == null) {
                    _note = _Note(title, text,
                        effects: effects,
                        extra: (was == 'parca' || was == 'ek') && lines != null
                            ? _LyricSheet(lines, s.name)
                            : null,
                        mood: good ? Mood.happy : Mood.sad,
                        ramp: good ? Px.pink : Px.blue);
                  }
                }))
      ];
    } else if (s.evaluationDue) {
      body = [_evalView(u, g)];
    } else {
      body = switch (_view) {
        _SoloView.auditions => _auditionsView(u, g),
        _SoloView.board => _boardView(u, g),
        _SoloView.quit => [_quitView(u, g)],
        _SoloView.people => [
            _PeopleView(g,
                last: _last,
                onMeet: (b, gift) {
                  setState(() => _last = g.meet(b, gift: gift));
                  unawaited(_store.save(s));
                },
                onCollab: (b) {
                  setState(() => _last = g.collab(b));
                  unawaited(_store.save(s));
                },
                onClose: (k) {
                  setState(() => _last = g.bringClose(k));
                  unawaited(_store.save(s));
                },
                onGroup: () {
                  setState(() => _last = g.act(SoloAction.grup));
                  unawaited(_store.save(s));
                },
                onCrew: () => _open(_SoloView.crew),
                onStory: () => _open(_SoloView.story),
                onAlbum: () => _open(_SoloView.memories),
                onSecret: (title, text, effects, good) {
                  GameAudio.play(good ? Sfx.kutla : Sfx.red);
                  _update(() => _note = _Note(title, text,
                      effects: effects,
                      mood: good ? Mood.happy : Mood.sad,
                      ramp: good ? Px.gold : Px.blue));
                },
                onFans: () {
                  final why = g.fanMeetBlocked();
                  if (why != null) {
                    GameFeedback.blocked();
                    return setState(() => _last = why);
                  }
                  _update(() {
                    g.startFanMeet();
                    _view = _SoloView.hub;
                  });
                },
                onSaid: (m) => _update(() => _last = m))
          ],
        _SoloView.shop => [
            _ShopView(g, onMove: _move, onHouse: _moveHouse, onRide: _rideTo,
                onChanged: (msg) {
              setState(() => _last = msg.isEmpty ? null : msg);
              unawaited(_store.save(s));
            })
          ],
        _SoloView.crew => [_CrewView(g)],
        _SoloView.memories => [_MemoryView(s.album, s.portrait)],
        _SoloView.house => [
            _HouseView(g,
                onShop: () => _open(_SoloView.shop),
                onMoment: (r, text, effects) => _update(() => _note = _Note(
                    r.label, text,
                    effects: effects, mood: Mood.happy, ramp: Px.pink)))
          ],
        _SoloView.story => [
            _StoryView(g, onChanged: () => unawaited(_store.save(s)))
          ],
        _SoloView.feed => [
            // Akış ajansa girince açılır.
            if (g.s.phase != SoloPhase.hazirlik)
              _SoloTabs([
                g.unreadChats > 0 ? 'Mesajlar ${g.unreadChats}' : 'Mesajlar',
                g.unread > 0 ? 'Akış ${g.unread}' : 'Akış'
              ], _phoneTab, (i) => setState(() => _phoneTab = i)),
            if (_phoneTab == 0 || g.s.phase == SoloPhase.hazirlik)
              _ChatView(g, onChanged: () {
                setState(() {});
                unawaited(_store.save(s));
              })
            else
              _FeedView(g, onChanged: () {
                setState(() {});
                unawaited(_store.save(s));
              })
          ],
        _SoloView.music => [
            _MusicView(g,
                tab: _musicTab, onAlbum: _album, onShow: _show, onVault: _vault)
          ],
        _SoloView.work => [
            _WorkView(g,
                onChanged: () {
                  setState(() {});
                  unawaited(_store.save(s));
                },
                onQuit: () => setState(() => _view = _SoloView.quit))
          ],
        _SoloView.hub => _hubView(u, g),
      };
      bottom = _view == _SoloView.hub;
    }
    return PopScope(
      canPop: _view == _SoloView.hub || _jury != null,
      onPopInvokedWithResult: (did, _) {
        if (!did) _back();
      },
      child: Scaffold(
        body: SafeArea(
          child: Column(children: [
            Padding(
              padding: EdgeInsets.fromLTRB(4 * u, 3 * u, 4 * u, 2 * u),
              child: PixelPanel(
                ramp: Px.gold,
                padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 1),
                child: Row(children: [
                  _BarButton(
                      glyph: PixelGlyph.back, label: 'Geri', onTap: _back),
                  SizedBox(width: 4 * u),
                  Expanded(
                      child: PixelText(
                          s == null
                              ? 'İdol Kariyeri'
                              : '${s.name} · ${g!.dateLabel}',
                          maxLines: 1)),
                  if (s != null) ...[
                    PixelIcon(PixelGlyph.coin, color: Px.gold[1]),
                    SizedBox(width: 3 * u),
                    PixelText('${fmtMoney(s.money)}₺'),
                    SizedBox(width: 3 * u),
                  ],
                ]),
              ),
            ),
            // Grup evi ekranında ev zaten bütünüyle görünür.
            if (s != null && !(_view == _SoloView.house && _note == null))
              _SoloScene(g!,
                  place: s.tour?.road != null && _note == null
                      ? 'yol'
                      : _jury != null ||
                              s.evaluationDue ||
                              s.pending.any((p) =>
                                  p == 'sahne' ||
                                  p == 'klip' ||
                                  p == 'duello' ||
                                  p == 'odul' ||
                                  p == 'kapisma' ||
                                  p == 'turne' && s.tour != null ||
                                  p == 'konser')
                          ? 'sahne'
                          : s.pending.any((p) => const {
                                    'parca',
                                    'ek',
                                    'yazim',
                                    'kayit',
                                    'konsept'
                                  }.contains(p))
                              ? 'studyo'
                              : s.pending.contains('sozlesme') ||
                                      s.pending.contains('transfer')
                                  ? 'ofis'
                                  : s.pending.isNotEmpty &&
                                          const {'teklif', 'yeni_kisi'}
                                              .contains(s.pending.first)
                                      ? 'kafe'
                                      : _view == _SoloView.shop
                                          ? 'ev'
                                          : s.lastPlace),
            Expanded(
              child: SingleChildScrollView(
                controller: _scroll,
                padding: EdgeInsets.all(4 * u),
                child: Center(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: 260 * u),
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: body),
                  ),
                ),
              ),
            ),
            if (bottom)
              Padding(
                padding: EdgeInsets.fromLTRB(4 * u, 0, 4 * u, 3 * u),
                child: Column(children: [
                  Row(children: [
                    Expanded(
                      child: PixelButton(
                          label: g!.unreadChats > 0
                              ? 'Telefon ${g.unreadChats}'
                              : 'Telefon',
                          glyph: PixelGlyph.phone,
                          ramp: g.unreadChats > 0 ? Px.pink : Px.lilac,
                          maxLines: 1,
                          stacked: true,
                          onTap: () => _open(_SoloView.feed)),
                    ),
                    SizedBox(width: 3 * u),
                    Expanded(
                      child: PixelButton(
                          stacked: true,
                          label: 'İlişkiler',
                          glyph: g.secret == null
                              ? PixelGlyph.heart
                              : PixelGlyph.eye,
                          ramp: g.secret != null &&
                                  g.confrontBlocked(g.secret!) == null
                              ? Px.pink
                              : Px.lilac,
                          maxLines: 1,
                          onTap: () => _open(_SoloView.people)),
                    ),
                    SizedBox(width: 3 * u),
                    Expanded(
                      child: PixelButton(
                          stacked: true,
                          label: 'Evim',
                          glyph: PixelGlyph.home,
                          ramp: Px.lilac,
                          maxLines: 1,
                          onTap: () => _open(
                              g.inHouse ? _SoloView.house : _SoloView.shop)),
                    ),
                  ]),
                  SizedBox(height: 3 * u),
                  Row(children: [
                    Expanded(
                      child: PixelButton(
                          label: g.career
                              ? 'Müzik'
                              : g.trainee
                                  ? 'Sıralama'
                                  : 'Seçmeler',
                          glyph: g.career ? PixelGlyph.disc : PixelGlyph.star,
                          ramp: Px.gold,
                          stacked: g.career,
                          maxLines: 1,
                          onTap: () => _open(g.career
                              ? _SoloView.music
                              : g.trainee
                                  ? _SoloView.board
                                  : _SoloView.auditions)),
                    ),
                    SizedBox(width: 3 * u),
                    if (g.career) ...[
                      Expanded(
                        child: PixelButton(
                            label: 'İşler',
                            glyph: PixelGlyph.wallet,
                            ramp: Px.gold,
                            stacked: true,
                            maxLines: 1,
                            onTap: () => _open(_SoloView.work)),
                      ),
                      SizedBox(width: 3 * u),
                    ],
                    Expanded(
                      child: PixelButton(
                          stacked: g.career,
                          label: g.career ? 'İlerle' : 'Haftayı bitir',
                          glyph: PixelGlyph.forward,
                          maxLines: 1,
                          onTap: _endWeek),
                    ),
                  ]),
                ]),
              ),
          ]),
        ),
      ),
    );
  }

  // ── Ana görünüm ──

  List<Widget> _hubView(double u, SoloGame g) {
    final s = g.s;
    final String goal;
    if (g.backlashLeft > 0) {
      goal =
          '${s.group} linç ediliyor: ${g.backlashLeft} dönem daha takipçi kaybedersiniz. Şarkılar da zor yükselir.';
    } else if (g.career) {
      goal = switch (s.turn % 8) {
        < 2 => 'Yeni şarkı zamanı. Gündemdeki tema: ${g.trend.label}.',
        < 5 =>
          'Yeni şarkıya hazırlan: ${5 - s.turn % 8} adım sonra sahnedesin. Payın %${s.share}.',
        _ => 'Şarkı yayında. Hayranlarınla, grubunla ve kendinle ilgilen.',
      };
    } else if (g.trainee) {
      goal =
          '${agencyOf(s.agency!).name} stajyeri. ${g.weeksToEval} hafta sonra değerlendirme: ilk ${g.nextCut} kalacak.';
    } else {
      final ready = [
        for (final a in kAgencies)
          if (g.chanceLabel(a) == 'Hazırsın' || g.chanceLabel(a) == 'Olabilir')
            a.name
      ];
      goal = g.timed
          ? '${g.seasonNo}. sezon, ${g.seasonWeek}/${SoloSeason.prepWeeks}. hafta. ${switch (g.stageNow) {
              'yarisma' => 'Bu hafta yarışma var: Seçmeler ekranından çık.',
              'gosteri' => 'Bu hafta kurs gösterisi var: Seçmeler ekranından çık.',
              _ => 'Seçmeler 7, 9, 11 ve 12. haftada.',
            }}'
          : ready.isEmpty
              ? 'Çalış, para kazan, güçlen. Sonra bir ajansın seçmesine gir.'
              : 'Şansın olan seçme: ${ready.join(', ')}.';
    }
    return [
      _SoloStatus(s),
      SizedBox(height: 4 * u),
      Semantics(
        liveRegion: true,
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 4 * u),
          child: PixelText(_last ?? goal, color: Colors.white),
        ),
      ),
      SizedBox(height: 4 * u),
      if (g.extraBlocked() == null) ...[
        PixelButton(
            key: const ValueKey('ek_bolum'),
            label:
                'Bu şarkıda ek bölüm iste\nYerin: ${SoloBand.positionName(g.myPart)}',
            glyph: PixelGlyph.mic,
            ramp: Px.gold,
            maxLines: 3,
            onTap: () => _update(g.askExtra)),
        SizedBox(height: 3 * u),
      ],
      for (var i = 0; i < g.actions.length; i += 2) ...[
        IntrinsicHeight(
          child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Expanded(child: _actionButton(g, g.actions[i])),
            SizedBox(width: 4 * u),
            Expanded(child: _actionButton(g, g.actions[i + 1])),
          ]),
        ),
        SizedBox(height: 3 * u),
      ],
    ];
  }

  Widget _actionButton(SoloGame g, SoloAction a) {
    final cost = [
      if (g.energyCost(a) > 0) '−${g.energyCost(a)} enerji',
      if (a == SoloAction.dinlen) '+38 enerji',
      if (g.cost(a) > 0) '−${g.cost(a)}₺',
      if (a == SoloAction.is_) '+750₺',
      if (a == SoloAction.reklam) '+${fmtMoney(g.adPay)}₺',
    ].join(' ');
    return PixelButton(
      label: '${a.label}\n$cost',
      ramp: g.blocked(a) != null
          ? Px.grey
          : switch (a) {
              SoloAction.vokal || SoloAction.dans || SoloAction.rap => Px.pink,
              SoloAction.dinlen ||
              SoloAction.arkadas ||
              SoloAction.grup =>
                Px.blue,
              _ => Px.lilac,
            },
      maxLines: 3,
      onTap: () => _act(a),
    );
  }

  // ── Olay, not, jüri ──

  Widget _noteView(double u, _Note n, SoloState s) => PixelPanel(
        ramp: n.ramp,
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            PixelPortrait(id: s.portrait, size: 52 * u, mood: n.mood),
            SizedBox(width: 6 * u),
            Expanded(child: PixelText(n.title, scale: 2)),
          ]),
          SizedBox(height: 5 * u),
          PixelText(n.text),
          if (n.extra case final x?) ...[SizedBox(height: 5 * u), x],
          if (n.effects?.isNotEmpty ?? false) ...[
            SizedBox(height: 4 * u),
            PixelText(n.effects!, color: Px.textSoft),
          ],
          SizedBox(height: 7 * u),
          PixelButton(
              label: 'Devam',
              onTap: () => _update(() {
                    _note = _next;
                    _next = null;
                  })),
        ]),
      );

  Widget _eventView(double u, SoloGame g) {
    final e = g.event!;
    // Metinde adı geçen kişi konuşur
    final all = e.title + e.text;
    final face = all.contains('{rival}') && !all.contains('{friend}')
        ? g.s.rivalPortrait
        : all.contains('{friend}')
            ? g.s.friendPortrait
            : all.contains('{mate}')
                ? (g.s.mates
                        .where((p) => p.name == g.s.who)
                        .firstOrNull
                        ?.portrait ??
                    g.s.portrait)
                : g.s.portrait;
    final star = all.contains('{kisi}')
        ? g.s.kisi
        : all.contains('{ex}')
            ? g.s.ex
            : all.contains('{partner}')
                ? g.s.partner
                : all.contains('{star}') && !all.contains('{friend}')
                    ? g.s.star
                    : null;
    final loss = e.key == 'anne_kayip';
    return PixelPanel(
      ramp: loss
          ? Px.grey
          : e.sudden
              ? Px.red
              : Px.lilac,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        if (e.sudden && !loss) ...[
          Container(
            color: Px.red[1],
            padding: EdgeInsets.all(2 * u),
            child: const PixelText('SON DAKİKA',
                align: TextAlign.center, color: Colors.white),
          ),
          SizedBox(height: 4 * u),
        ],
        Row(children: [
          PixelPortrait(
              id: faceOf(g.s, star) ?? face,
              size: 52 * u,
              mood: loss ? Mood.sad : Mood.normal),
          SizedBox(width: 6 * u),
          Expanded(child: PixelText(g.fill(e.title), scale: 2)),
        ]),
        SizedBox(height: 5 * u),
        PixelText(g.fill(e.text)),
        SizedBox(height: 7 * u),
        for (final (i, c) in e.choices.indexed) ...[
          PixelButton(
              label: g.fill(c.label) +
                  (c.fx.money < 0 ? ' (${fmtMoney(-c.fx.money)}₺)' : '') +
                  (c.duel
                      ? ' [düello]'
                      : c.chance < 1
                          ? ' [riskli]'
                          : ''),
              ramp: i == 0 ? Px.pink : Px.blue,
              maxLines: 3,
              onTap: g.canChoose(c) ? () => _choose(i) : null),
          SizedBox(height: 3 * u),
        ],
      ]),
    );
  }

  Widget _juryView(double u, SoloGame g, _Jury j) {
    final q = j.questions[j.index];
    return PixelPanel(
      ramp: Px.gold,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        PixelText('${j.agency.name} jürisi · ${j.index + 1}/3',
            color: Px.textSoft),
        SizedBox(height: 3 * u),
        PixelText(q.text, scale: 2),
        SizedBox(height: 4 * u),
        PixelText('Aradıkları: ${j.agency.looksFor}', color: Px.textSoft),
        SizedBox(height: 7 * u),
        for (final (text, trait) in q.answers) ...[
          PixelButton(
              label: text,
              ramp: Px.lilac,
              maxLines: 4,
              onTap: () => _answer(trait)),
          SizedBox(height: 3 * u),
        ],
      ]),
    );
  }

  Widget _evalView(double u, SoloGame g) => PixelPanel(
        ramp: Px.gold,
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          PixelText('${g.evalNo}. Değerlendirme', scale: 2),
          SizedBox(height: 4 * u),
          PixelText(
              '48 saatlik ${g.s.mission.label.toLowerCase()} görevi. Takımın: ${[
            g.s.name,
            if (g.s.who != null) g.s.who!,
            if (g.s.who2 != null) g.s.who2!
          ].join(', ')}.'),
          SizedBox(height: 3 * u),
          PixelText(g.evalNo == SoloGame.cuts.length
              ? 'Son sahne. İlk ${SoloGame.cuts.last} kişi grubun kadrosu olacak.'
              : 'Bütün adaylar sırada bekliyor. İlk ${SoloGame.cuts[g.evalNo - 1]} kişi kalacak.'),
          SizedBox(height: 7 * u),
          PixelButton(
              label: 'Sahneye çık', glyph: PixelGlyph.mic, onTap: _evaluate),
        ]),
      );

  // ── Seçmeler ve sıralama ──

  Future<void> _playStage() async {
    if (_game!.stageBlocked() != null) return;
    final p = await _perform(_game!.s.best, 'Sahne senin!');
    if (p == null || !mounted) return;
    _update(() {
      _view = _SoloView.hub;
      _last = _game!.stage(p);
      GameAudio.play(Sfx.alkis);
    });
  }

  List<Widget> _auditionsView(double u, SoloGame g) => [
        if (g.stageNow case final kind?) ...[
          PixelPanel(
            ramp: Px.gold,
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  PixelText(
                      kind == 'yarisma' ? 'Yarışma haftası' : 'Kurs gösterisi',
                      scale: 2),
                  const PixelText(
                      'Sahne deneyimi yalnızca burada kazanılır ve seçmede puan getirir.'),
                  SizedBox(height: 4 * u),
                  if (g.stageBlocked() case final why?)
                    PixelText(why, color: Px.red[1])
                  else
                    PixelButton(
                        key: const ValueKey('sahne_etkinlik'),
                        label: 'Sahneye çık (1 hak, −20 enerji)',
                        glyph: PixelGlyph.mic,
                        onTap: _playStage),
                ]),
          ),
          SizedBox(height: 4 * u),
        ],
        for (final a in kAgencies) ...[
          PixelPanel(
            ramp: Px.lilac,
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(children: [
                    Expanded(child: PixelText(a.name, scale: 2, maxLines: 1)),
                    PixelText(g.chanceLabel(a),
                        color: switch (g.chanceLabel(a)) {
                          'Hazırsın' || 'Olabilir' => Px.pink[1],
                          _ => Px.textSoft
                        }),
                  ]),
                  SizedBox(height: 3 * u),
                  PixelText(a.looksFor),
                  SizedBox(height: 4 * u),
                  if (g.auditionBlocked(a) case final why?)
                    PixelText(why, color: Px.red[1])
                  else
                    PixelButton(
                        label: 'Seçmeye gir (2 hak, −25 enerji)',
                        glyph: PixelGlyph.mic,
                        onTap: () => _audition(a)),
                ]),
          ),
          SizedBox(height: 4 * u),
        ],
        PixelButton(
            label: 'Hayalimden vazgeçiyorum',
            ramp: Px.grey,
            onTap: () => setState(() => _view = _SoloView.quit)),
      ];

  Widget _quitView(double u, SoloGame g) => PixelPanel(
        ramp: Px.red,
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          const PixelText('Emin misin?', scale: 2),
          SizedBox(height: 4 * u),
          PixelText(g.career
              ? 'Sahneleri bırakıyorsun. Kariyerin bugünkü hâliyle tarihe geçecek.'
              : '${g.s.name} için yolculuk burada biter.'),
          SizedBox(height: 7 * u),
          PixelButton(
              label: 'Hayır, devam ediyorum',
              onTap: () => setState(() => _view = _SoloView.hub)),
          SizedBox(height: 3 * u),
          PixelButton(
              label: 'Evet, bitir', ramp: Px.red, onTap: () => _update(g.quit)),
        ]),
      );

  List<Widget> _boardView(double u, SoloGame g) {
    final cut = g.nextCut;
    return [
      PixelPanel(
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          const PixelText('Antrenörün tahtası', scale: 2),
          const PixelText(
              'Bugünkü tahmin. Değerlendirme günü her şey değişebilir.',
              color: Px.textSoft),
          SizedBox(height: 4 * u),
          for (final (i, p) in g.standing().indexed) ...[
            if (i == cut)
              Padding(
                padding: EdgeInsets.symmetric(vertical: 2 * u),
                child: PixelText('— eleme çizgisi —',
                    align: TextAlign.center, color: Px.red[1]),
              ),
            Container(
              color: p.me ? Px.pink[4] : null,
              padding: EdgeInsets.symmetric(horizontal: 2 * u, vertical: u),
              child: Row(children: [
                SizedBox(width: 18 * u, child: PixelText('${i + 1}.')),
                PixelPortrait(id: p.portrait, size: 24 * u),
                SizedBox(width: 5 * u),
                Expanded(
                    child: PixelText(p.me ? '${p.name} (sen)' : p.name,
                        maxLines: 1)),
                if (p.name == g.s.friend && !p.me)
                  PixelIcon(PixelGlyph.heart, color: Px.pink[2]),
                if (p.name == g.s.rival && !p.me)
                  PixelIcon(PixelGlyph.fire, color: Px.red[2]),
                SizedBox(width: 4 * u),
                PixelText('${p.score.round()}'),
              ]),
            ),
          ],
        ]),
      ),
    ];
  }

  // ── Son ──

  List<Widget> _endingView(double u, SoloGame g) {
    final s = g.s, e = s.ending!;
    return [
      PixelPanel(
        ramp: s.role != null ? Px.gold : Px.lilac,
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Center(
              child: PixelPortrait(
                  id: s.portrait,
                  size: 72 * u,
                  mood: e == Ending.veda ? Mood.normal : Mood.happy)),
          const PixelText('SON', align: TextAlign.center, color: Px.textSoft),
          PixelText(e.label, scale: 2, align: TextAlign.center),
          SizedBox(height: 5 * u),
          PixelText(g.endingText()),
          SizedBox(height: 5 * u),
          PixelText(
              s.role == null
                  ? '${s.week} hafta · ${s.auditions} seçme · ${fmtMoney(s.fans)} takipçi'
                  : '${s.turn ~/ 24 + 1} yıl · ${s.songs.length} şarkı · ${s.awards.length} ödül · ${fmtMoney(s.fans)} takipçi',
              color: Px.textSoft),
          for (final x in ([...s.songs]
                ..sort((a, b) => a.position.compareTo(b.position)))
              .take(3))
            PixelText('"${x.title}" ${x.position}. sıra', color: Px.textSoft),
          if (s.role != null)
            PixelText(
                '${s.name} yeni menajer kariyerlerinin seçmelerinde karşına çıkacak.',
                color: Px.textSoft),
          SizedBox(height: 7 * u),
          if (s.role != null) ...[
            PixelButton(
                key: const ValueKey('juriye_gec'),
                label: _juryWarned
                    ? 'Şimdiki jürin (${_store.jury()?.name}) biter. Yine de geç'
                    : 'Jüri koltuğuna geç\nYeni adayları sen seç',
                glyph: PixelGlyph.mic,
                ramp: Px.gold,
                maxLines: 3,
                onTap: _retire),
            SizedBox(height: 3 * u),
          ],
          PixelButton(
              label: 'Yeni aday',
              glyph: PixelGlyph.star,
              onTap: () => setState(() {
                    _game = null;
                    _note = null;
                    _last = null;
                    _view = _SoloView.hub;
                  })),
          SizedBox(height: 3 * u),
          PixelButton(
              label: 'Ana menü',
              ramp: Px.lilac,
              onTap: () => Navigator.of(context).pop()),
        ]),
      ),
      SizedBox(height: 4 * u),
      _CardView(CareerCard.of(s)),
      SizedBox(height: 4 * u),
      _MemoryView(s.album, s.portrait),
      SizedBox(height: 4 * u),
      _EndingShelf({..._store.endings(), e}),
    ];
  }
}

class _EndingShelf extends StatelessWidget {
  final Set<Ending> found;
  const _EndingShelf(this.found);
  @override
  Widget build(BuildContext context) {
    final u = pixelUnit(context);
    return PixelPanel(
      ramp: Px.blue,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        PixelText('Sonlar: ${found.length}/${Ending.values.length}'),
        SizedBox(height: 3 * u),
        for (final e in Ending.values)
          Padding(
            padding: EdgeInsets.only(bottom: 2 * u),
            child: Row(children: [
              PixelIcon(PixelGlyph.star,
                  color: found.contains(e) ? Px.gold[2] : Px.paperDark),
              SizedBox(width: 5 * u),
              Expanded(
                  child: PixelText(found.contains(e) ? e.label : '???',
                      color: found.contains(e) ? Px.ink : Px.textSoft)),
            ]),
          ),
      ]),
    );
  }
}

/// Durum: yüz, enerji/moral, yetenekler ve haftanın kalan hakları.
class _SoloStatus extends StatelessWidget {
  final SoloState s;
  const _SoloStatus(this.s);

  @override
  Widget build(BuildContext context) {
    final u = pixelUnit(context);
    Widget bar(String name, int v, List<Color> ramp) => Semantics(
          label: '$name $v',
          excludeSemantics: true,
          child: Padding(
            padding: EdgeInsets.only(bottom: 2 * u),
            child: Row(children: [
              Expanded(flex: 5, child: PixelText(name, maxLines: 1)),
              Expanded(
                flex: 6,
                child: Container(
                  height: 7 * u,
                  color: Px.ink,
                  padding: EdgeInsets.all(u),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: FractionallySizedBox(
                        widthFactor: v / 100,
                        heightFactor: 1,
                        child: ColoredBox(color: ramp[2])),
                  ),
                ),
              ),
              Expanded(
                  flex: 3,
                  child: PixelText('$v', align: TextAlign.right, maxLines: 1)),
            ]),
          ),
        );
    return PixelPanel(
      padding: const EdgeInsets.all(4),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          PixelPortrait(
              id: s.portrait,
              size: 46 * u,
              mood: moodOf(s.mood, 100 - s.energy)),
          SizedBox(width: 5 * u),
          Expanded(
            child: Column(children: [
              bar('Enerji', s.energy, Px.blue),
              bar('Moral', s.mood, Px.pink),
              bar('Sağlık', s.health, Px.red),
              bar('Karizma', s.charm, Px.gold),
            ]),
          ),
        ]),
        if (s.ailment case final a?) ...[
          SizedBox(height: 2 * u),
          PixelText(
              '${Ailment.values.byName(a).label}: ${Ailment.values.byName(a).hint}. Dinlen.',
              color: Px.red[1]),
        ],
        SizedBox(height: 3 * u),
        for (final k in Skill.values)
          bar(k == s.strength ? '${k.label} (güçlü)' : k.label, s.skills[k]!,
              Px.lilac),
        Row(children: [
          Expanded(
              child: PixelText(s.phase == SoloPhase.kariyer
                  ? 'Takipçi ${fmtMoney(s.fans)}${s.love == 0 ? '' : '\n${s.partner}: ${const [
                      '',
                      'flört',
                      'sevgili',
                      'nişanlı',
                      'eşin'
                    ][s.love]}'}\nŞöhret ${SoloGame(s).star}/5: ${SoloGame(s).starName}\nİmaj ${s.image}${s.path == SoloPath.solo ? '' : ' · Uyum ${harmonyOf(s)}'}'
                  : 'Takipçi ${fmtMoney(s.fans)}')),
          Semantics(
            label: 'Bu hafta ${s.slots} hak kaldı',
            child: Row(children: [
              const PixelText('Hak '),
              for (var i = 0; i < SoloState.weekSlots; i++)
                PixelIcon(PixelGlyph.star,
                    color: i < s.slots ? Px.gold[2] : Px.paperDark),
            ]),
          ),
        ]),
      ]),
    );
  }
}

/// Yeni aday: isim, yüz, güçlü yön ve zayıflık.
class _SoloCreate extends StatefulWidget {
  final Set<Ending> endings;
  final void Function(SoloGame) onStart;
  const _SoloCreate({required this.endings, required this.onStart});
  @override
  State<_SoloCreate> createState() => _SoloCreateState();
}

class _SoloCreateState extends State<_SoloCreate> {
  final _name = TextEditingController(text: 'Deniz');
  int _face = 1 + math.Random().nextInt(portraitCount);
  Skill _skill = Skill.vokal;
  Weakness _weak = Weakness.sahne;
  bool _heavy = true;
  Level _level = Level.normal;
  String _course = 'dans';
  SoloGame? _draft; // hikâye adımı
  Look? _look; // null: yüzün kendi görünüşü

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  SoloGame _make() {
    FocusScope.of(context).unfocus();
    final g = SoloGame.start(
        name: _name.text,
        portrait: _face,
        strength: _skill,
        weakness: _weak,
        course: _course);
    g.s
      ..level = _level
      ..look = _look?.v
      ..owned = {(_look ?? Look.ofFace(_face)).outfit};
    if (!_heavy) g.s.flags.add('hafif');
    g.s.flags.add('takvim');
    return g;
  }

  void _turn(int d) => setState(() {
        _look = null;
        _face = (_face - 1 + d + portraitCount) % portraitCount + 1;
      });

  @override
  Widget build(BuildContext context) {
    final u = pixelUnit(context);
    if (_draft case final g?) {
      return _StoryView(g,
          starting: true, onChanged: () {}, onStart: () => widget.onStart(g));
    }
    Widget pick(String label, bool on, VoidCallback tap) => Semantics(
          selected: on,
          child: PixelButton(
              label: label,
              ramp: on ? Px.pink : Px.lilac,
              maxLines: 3,
              onTap: tap),
        );
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      PixelPanel(
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          const PixelText('Bu kez sahnede sen varsın', scale: 2),
          SizedBox(height: 3 * u),
          const PixelText(
              '19 yaşındasın. Küçük bir odadan başla, çalış, seçmelere gir ve grubun kadrosuna kal.'),
          SizedBox(height: 5 * u),
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            Tooltip(
                message: 'Önceki yüz',
                child: PixelButton(
                    label: '<',
                    expand: false,
                    ramp: Px.lilac,
                    onTap: () => _turn(-1))),
            SizedBox(width: 6 * u),
            _look == null
                ? PixelPortrait(id: _face, size: 72 * u, mood: Mood.happy)
                : _LookPreview(_face, _look!, 72 * u),
            SizedBox(width: 6 * u),
            Tooltip(
                message: 'Sonraki yüz',
                child: PixelButton(
                    label: '>',
                    expand: false,
                    ramp: Px.lilac,
                    onTap: () => _turn(1))),
          ]),
          SizedBox(height: 4 * u),
          const PixelText('Adın'),
          SizedBox(height: 2 * u),
          _PixelField(_name),
          PixelButton(
              key: const ValueKey('gorunus'),
              label: _look == null
                  ? 'Görünüşünü değiştir'
                  : 'Yüzün kendi hâline dön',
              ramp: Px.blue,
              onTap: () => setState(
                  () => _look = _look == null ? Look.ofFace(_face) : null)),
          SizedBox(height: 3 * u),
          if (_look != null)
            _LookPicker(_face, _look!, (l) => setState(() => _look = l)),
          const PixelText('Güçlü yönün'),
          SizedBox(height: 3 * u),
          Row(children: [
            for (final k in Skill.values) ...[
              if (k.index > 0) SizedBox(width: 3 * u),
              Expanded(
                  child: pick(
                      k.label, _skill == k, () => setState(() => _skill = k))),
            ],
          ]),
          SizedBox(height: 5 * u),
          const PixelText('Zayıflığın'),
          SizedBox(height: 3 * u),
          for (final w in Weakness.values) ...[
            pick('${w.label}: ${w.hint}', _weak == w,
                () => setState(() => _weak = w)),
            SizedBox(height: 3 * u),
          ],
          const PixelText('Gideceğin kurs'),
          SizedBox(height: 3 * u),
          for (final c in kCourses.entries) ...[
            pick(c.value, _course == c.key,
                () => setState(() => _course = c.key)),
            SizedBox(height: 3 * u),
          ],
          PixelSwitchRow(
              glyph: PixelGlyph.broken,
              title: 'Ağır olaylar',
              subtitle:
                  'Kapatırsan kayıp ve sağlıksız ilişki hikâyeleri hiç gelmez.',
              value: _heavy,
              onChanged: (v) => setState(() => _heavy = v)),
          SizedBox(height: 6 * u),
          const PixelText('Zorluk'),
          SizedBox(height: 3 * u),
          for (final l in Level.values) ...[
            pick('${l.label}: ${l.hint}', _level == l,
                () => setState(() => _level = l)),
            SizedBox(height: 3 * u),
          ],
          SizedBox(height: 3 * u),
          PixelButton(
              label: 'Hikâyeni kur',
              glyph: PixelGlyph.heart,
              onTap: () {
                setState(() => _draft = _make());
                Scrollable.maybeOf(context)?.position.jumpTo(0);
              }),
          SizedBox(height: 3 * u),
          PixelButton(
              label: 'Yola çık',
              glyph: PixelGlyph.play,
              ramp: Px.gold,
              onTap: () => widget.onStart(_make())),
        ]),
      ),
      if (widget.endings.isNotEmpty) ...[
        SizedBox(height: 4 * u),
        _EndingShelf(widget.endings),
      ],
    ]);
  }
}
