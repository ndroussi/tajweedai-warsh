import 'package:halaqa/core/constants.dart';
import 'package:halaqa/features/quran/data/models/notes_model.dart';
import 'package:halaqa/features/quran/data/models/tasmee_error_model.dart';
import 'package:hive_flutter/hive_flutter.dart';

/// Centralized Hive initialization and CRUD helper for local boxes.
class HiveHelper {
  HiveHelper._();

  static Future<void> init() async {
    await Hive.initFlutter();
    if (!Hive.isAdapterRegistered(kNotesHiveId)) {
      Hive.registerAdapter(NotesModelAdapter());
    }
    if (!Hive.isAdapterRegistered(kErrorsHiveId)) {
      Hive.registerAdapter(TasmeeErrorModelAdapter());
    }
    if (!Hive.isBoxOpen(kNotesBoxName)) {
      await Hive.openBox<NotesModel>(kNotesBoxName);
    }
    if (!Hive.isBoxOpen(kErrorsBoxName)) {
      await Hive.openBox<TasmeeErrorModel>(kErrorsBoxName);
    }
  }

  static Box<NotesModel> get notesBox => Hive.box<NotesModel>(kNotesBoxName);

  static Box<TasmeeErrorModel> get errorsBox =>
      Hive.box<TasmeeErrorModel>(kErrorsBoxName);

  static Future<void> addNote(NotesModel note) async {
    await notesBox.put(note.id, note);
  }

  static List<NotesModel> getAllNotes() {
    return notesBox.values.toList(growable: false);
  }

  static List<NotesModel> getNotesForAyah(int surah, int verse) {
    return notesBox.values
        .where((n) => n.surah == surah && n.verse == verse)
        .toList(growable: false);
  }

  static Future<void> updateNote(NotesModel note) async {
    await notesBox.put(note.id, note);
  }

  static Future<void> deleteNote(String id) async {
    await notesBox.delete(id);
  }

  static Future<void> clearNotes() async {
    await notesBox.clear();
  }

  static Future<void> addError(TasmeeErrorModel error) async {
    await errorsBox.put(error.id, error);
  }

  static Future<void> addAllErrors(List<TasmeeErrorModel> errors) async {
    final entries = <String, TasmeeErrorModel>{for (final e in errors) e.id: e};
    await errorsBox.putAll(entries);
  }

  static List<TasmeeErrorModel> getAllErrors() {
    return errorsBox.values.toList(growable: false);
  }

  static Future<void> deleteError(String id) async {
    await errorsBox.delete(id);
  }

  static Future<void> clearErrors() async {
    await errorsBox.clear();
  }
}
