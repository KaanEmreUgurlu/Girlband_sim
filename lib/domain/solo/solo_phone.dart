part of 'solo_game.dart';

// Telefon mesajları ve seçimlerinle şekillenen kişilik.

enum Persona {
  asi('Asi', 'Takipçi kazancın artar ama menajerin sana az güvenir.'),
  sadik('Sadık', 'Menajerin güvenir, grubun seni kolay affeder.'),
  hirsli(
      'Hırslı', 'Parça istemekte iyisin, teklif çok gelir; grup biraz üşür.');

  const Persona(this.label, this.hint);
  final String label, hint;
}

extension SoloPhone on SoloGame {
  static const int patience = 2; // kaç hafta cevap beklenir

  // ── Kişilik ──

  int traitOf(Persona p) => s.traits[p.name] ?? 0;

  /// Öne çıkan kişilik; henüz belli değilse null.
  Persona? get persona {
    final l = [...Persona.values]
      ..sort((a, b) => traitOf(b).compareTo(traitOf(a)));
    return traitOf(l[0]) >= 8 && traitOf(l[0]) - traitOf(l[1]) >= 3
        ? l[0]
        : null;
  }

  void _trait(Persona? p, [int n = 2]) {
    if (p == null) return;
    s.traits[p.name] = min(60, traitOf(p) + n);
    // İnsan değişir: öbür yanların yavaşça söner.
    for (final o in Persona.values) {
      if (o != p && traitOf(o) > 0 && _rng.nextInt(3) == 0) {
        s.traits[o.name] = traitOf(o) - 1;
      }
    }
  }

  // Kişiliğin grupta bıraktığı iz.
  void _personaDrift() {
    if (!_band || s.turn % 3 != 0) return;
    if (persona == Persona.sadik) _eventRel('all', 1);
    if (persona == Persona.hirsli) _eventRel('all', -1);
  }

  // ── Mesajlar ──

  int get unreadChats => s.chats.where((c) => c.reply == -1).length;

  /// Mesajın kişi anahtarı; grup sohbeti 'all'.
  String chatKey(Post c) => switch (messageOf(c.kind)?.from) {
        null => '',
        'uye' || 'unlu' => keyOf(s, c.name),
        'sevgili' => keyOf(s, c.name),
        'grup' => 'all',
        final f => f,
      };

  ({String name, int? face})? _sender(String from) {
    switch (from) {
      case 'anne':
        return s.flags.contains('anne_yok')
            ? null
            : (name: 'Annen', face: motherPortrait);
      case 'friend':
        return (name: s.friend, face: s.friendPortrait);
      case 'rival':
        return (name: s.rival, face: s.rivalPortrait);
      case 'menajer':
        return career ? (name: 'Menajer', face: null) : null;
      case 'grup':
        return _band ? (name: s.group, face: null) : null;
      case 'uye':
        if (!_band) return null;
        final m = s.mates[_rng.nextInt(s.mates.length)];
        return (name: m.name, face: m.portrait);
      case 'sevgili':
        final p = s.partner;
        return p == null ? null : (name: p, face: faceOf(s, p));
      default:
        final l = s.circle.where((n) => n != s.partner).toList();
        if (l.isEmpty) return null;
        final n = l[_rng.nextInt(l.length)];
        return (name: n, face: contactOf(n)?.portrait);
    }
  }

  void _phone() {
    // Cevapsız kalanlar kırılır.
    for (final c in s.chats) {
      if (c.reply == -1 && s.week - c.turn >= patience) {
        c.reply = -2;
        _eventRel(chatKey(c), chatKey(c) == 'all' ? -2 : -5);
      }
    }
    if (s.chats.where((c) => c.reply == -1).length >= 3) return;
    // Devamı beklenen mesaj önce gelir.
    final next = kMessages
        .where((m) =>
            s.last['devam:${m.key}'] != null &&
            s.last['devam:${m.key}']! <= s.week)
        .firstOrNull;
    if (next != null) {
      s.last.remove('devam:${next.key}');
      if (_ring(next)) return;
    }
    if (_rng.nextDouble() > .55) return;
    final pool = kMessages
        .where((m) =>
            !m.follow &&
            s.week - (s.last['msj:${m.key}'] ?? -99) >= 40 &&
            (m.when?.call(s) ?? true))
        .toList()
      ..shuffle(_rng);
    // Hiç görülmeyenler önce.
    pool.sort((a, b) => (s.last.containsKey('msj:${a.key}') ? 1 : 0)
        .compareTo(s.last.containsKey('msj:${b.key}') ? 1 : 0));
    for (final m in pool) {
      if (_ring(m)) return;
    }
  }

  bool _ring(Message m) {
    final who = _sender(m.from);
    if (who == null) return false;
    s.last['msj:${m.key}'] = s.week;
    s.chats = [
      Post(m.key, who.name, fill(m.text), s.week, 0, portrait: who.face),
      ...s.chats
    ].take(40).toList();
    return true;
  }

  /// Mesaja cevap verir; hak harcamaz. Etkilerin özetini döndürür.
  String? replyChat(Post c, int i) {
    final m = messageOf(c.kind);
    if (m == null || c.reply != -1 || i < 0 || i >= m.replies.length) {
      return null;
    }
    final r = m.replies[i];
    c
      ..reply = i
      ..answer = fill(r.answer);
    if (r.next != null) s.last['devam:${r.next}'] = s.week + 1;
    _trait(r.trait);
    final key = chatKey(c);
    if (key != 'all') _met(key);
    return _applyFx(r.fx, post: c.name, postKey: key);
  }
}
