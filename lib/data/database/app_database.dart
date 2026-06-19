// Öğrenci No: 202313171033
import 'dart:io';
import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;

import 'tables/tables.dart';
import '../seed/seed_data.dart';

part 'app_database.g.dart';

@DriftDatabase(tables: [
  PersonalityTraits,
  NamePool,
  TagPool,
  RarityTiers,
  GeneratedCharacters,
  PlayerCareers,
  CurrencyWallets,
  CareerHistories,
  PlayerIdols,
  ChemistryRelations,
  Groups,
  GroupMembers,
  Songs,
  CardPacks,
  PackPoolItems,
  Coaches,
  Events,
  EventAffectedIdols,
  Rivals,
  RivalMilestones,
  MonthlyStats,
])
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(_openConnection());

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration {
    return MigrationStrategy(
      onCreate: (Migrator m) async {
        await m.createAll();

        await batch((batch) {
          batch.insertAll(namePool, startingNames);
          batch.insertAll(tagPool, startingTags);
          batch.insertAll(rarityTiers, startingRarities);
          batch.insertAll(personalityTraits, startingPersonalities);
          batch.insertAll(rivals, startingRivals);
          batch.insertAll(rivalMilestones, startingMilestones);
          batch.insertAll(cardPacks, startingPacks);
        });
      },
    );
  }
}

LazyDatabase _openConnection() {
  return LazyDatabase(() async {
    final dbFolder = await getApplicationDocumentsDirectory();
    // Şema değişti (cohortMonth eklendi) → temiz başlasın diye dosya adı v4.
    final file = File(p.join(dbFolder.path, 'girlband_sim_db_v12.sqlite'));
    return NativeDatabase.createInBackground(file);
  });
}
