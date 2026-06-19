// Öğrenci No: 202313171033
import 'package:drift/drift.dart';
import '../database/app_database.dart'; 

List<NamePoolCompanion> get startingNames => [
  const NamePoolCompanion(name: Value('Elif')),
  const NamePoolCompanion(name: Value('Zeynep')),
  const NamePoolCompanion(name: Value('Defne')),
  const NamePoolCompanion(name: Value('Asya')),
  const NamePoolCompanion(name: Value('Aylin')),
  const NamePoolCompanion(name: Value('Cemre')),
  const NamePoolCompanion(name: Value('Duru')),
  const NamePoolCompanion(name: Value('Ece')),
];

List<TagPoolCompanion> get startingTags => [
  const TagPoolCompanion(category: Value('voice_type'), value: Value('soprano')),
  const TagPoolCompanion(category: Value('voice_type'), value: Value('alto')),
  const TagPoolCompanion(category: Value('voice_type'), value: Value('rap_vocal')),
  const TagPoolCompanion(category: Value('special_trait'), value: Value('hayran_favorisi')),
  const TagPoolCompanion(category: Value('special_trait'), value: Value('skandal_yatkin')),
  const TagPoolCompanion(category: Value('special_trait'), value: Value('viral_potansiyel')),
];

List<RarityTiersCompanion> get startingRarities => [
  const RarityTiersCompanion(rarityName: Value('common'), statMin: Value(30), statMax: Value(55), poolWeight: Value(60.0)),
  const RarityTiersCompanion(rarityName: Value('rare'), statMin: Value(50), statMax: Value(70), poolWeight: Value(29.0)),
  const RarityTiersCompanion(rarityName: Value('epic'), statMin: Value(70), statMax: Value(85), poolWeight: Value(10.0)),
  const RarityTiersCompanion(rarityName: Value('legendary'), statMin: Value(85), statMax: Value(99), poolWeight: Value(1.0)),
];

// Arketipler artık birer Big5 profili üretir (character_generator'da haritalanır).
List<PersonalityTraitsCompanion> get startingPersonalities => [
  const PersonalityTraitsCompanion(traitName: Value('Lider Ruhlu'), chemistryModifier: Value(5), moodDecayRate: Value(0.8), scandalChanceModifier: Value(0.7)),
  const PersonalityTraitsCompanion(traitName: Value('Asi'), chemistryModifier: Value(-3), moodDecayRate: Value(1.3), scandalChanceModifier: Value(1.8)),
  const PersonalityTraitsCompanion(traitName: Value('İçine Dönük'), chemistryModifier: Value(2), moodDecayRate: Value(1.1), scandalChanceModifier: Value(0.5)),
  const PersonalityTraitsCompanion(traitName: Value('Diva'), chemistryModifier: Value(-5), moodDecayRate: Value(1.0), scandalChanceModifier: Value(1.4)),
  const PersonalityTraitsCompanion(traitName: Value('Sıcakkanlı'), chemistryModifier: Value(7), moodDecayRate: Value(0.9), scandalChanceModifier: Value(0.6)),
  const PersonalityTraitsCompanion(traitName: Value('Mükemmeliyetçi'), chemistryModifier: Value(1), moodDecayRate: Value(1.0), scandalChanceModifier: Value(0.8)),
  const PersonalityTraitsCompanion(traitName: Value('Serbest Ruhlu'), chemistryModifier: Value(2), moodDecayRate: Value(1.1), scandalChanceModifier: Value(1.2)),
];

List<RivalsCompanion> get startingRivals => [
  const RivalsCompanion(rivalName: Value('Manifesto'), memberCount: Value(4)),
];

List<RivalMilestonesCompanion> get startingMilestones => [
  const RivalMilestonesCompanion(rivalId: Value(1), month: Value(1),  popularityValue: Value(1800000)),
  const RivalMilestonesCompanion(rivalId: Value(1), month: Value(36), popularityValue: Value(2800000)),
];

List<CardPacksCompanion> get startingPacks => [
  const CardPacksCompanion(packName: Value('Başlangıç Paketi'), packType: Value('basic'), unlockMonth: Value(1), cost: Value(0)),
];