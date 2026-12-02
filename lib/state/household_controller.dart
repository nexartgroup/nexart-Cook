import 'package:flutter/foundation.dart';

import '../core/ids.dart';
import '../data/images/image_store.dart';
import '../data/repositories/repositories.dart';
import '../domain/models/household.dart';

/// Haushalt und Personen (Ernährungsvorlieben, Einschränkungen, aktiv/inaktiv).
class HouseholdController extends ChangeNotifier {
  HouseholdController({
    required HouseholdRepository repository,
    required ImageStore images,
    this.onPersonRemoved,
  }) : _repository = repository,
       _images = images;

  final HouseholdRepository _repository;
  final ImageStore _images;

  /// Wird nach dem Löschen einer Person aufgerufen (Wochenplan neu laden).
  final Future<void> Function()? onPersonRemoved;

  Household? _household;
  List<Person> _persons = const <Person>[];
  bool _loaded = false;

  bool get loaded => _loaded;
  Household get household =>
      _household ?? const Household(id: 'household', name: '');
  List<Person> get persons => _persons;
  List<Person> get activePersons =>
      _persons.where((p) => p.active).toList(growable: false);

  Person? personById(String id) {
    for (final p in _persons) {
      if (p.id == id) return p;
    }
    return null;
  }

  /// Lädt den Bestand; legt beim ersten Start den Haushalt an.
  Future<void> load({required String defaultHouseholdName}) async {
    var household = await _repository.loadHousehold();
    if (household == null) {
      household = Household(id: generateId(), name: defaultHouseholdName);
      await _repository.saveHousehold(household);
    }
    _household = household;
    _persons = await _repository.loadPersons();
    _loaded = true;
    notifyListeners();
  }

  /// Nach einer Wiederherstellung: Bestand neu lesen.
  Future<void> reload({required String defaultHouseholdName}) =>
      load(defaultHouseholdName: defaultHouseholdName);

  Future<void> renameHousehold(String name) async {
    final updated = household.copyWith(name: name.trim());
    await _repository.saveHousehold(updated);
    _household = updated;
    notifyListeners();
  }

  /// Legt eine Person an (ID leer) oder aktualisiert sie. Ein neues Bild wird
  /// aufbereitet und als Datei gespeichert; das alte Bild wird entfernt.
  Future<Person> savePerson(
    Person person, {
    Uint8List? newImage,
    bool removeImage = false,
  }) async {
    var toSave = person.copyWith(name: person.name.trim());
    final oldImage = (await _repository.loadPersons())
        .where((p) => p.id == person.id)
        .map((p) => p.imageId)
        .firstOrNull;
    if (newImage != null) {
      final id = await _images.saveImage(newImage, maxSide: 512, quality: 85);
      toSave = toSave.copyWith(imageId: id);
    } else if (removeImage) {
      toSave = toSave.copyWith(clearImage: true);
    }
    await _repository.savePerson(toSave);
    if (oldImage != null && oldImage != toSave.imageId) {
      await _images.delete(oldImage);
    }
    _persons = await _repository.loadPersons();
    notifyListeners();
    return toSave;
  }

  /// Neue Person mit sinnvollen Standardwerten.
  Person newPerson({String name = ''}) => Person(
    id: generateId(),
    householdId: household.id,
    name: name,
    sortOrder: _persons.isEmpty
        ? 0
        : _persons.map((p) => p.sortOrder).reduce((a, b) => a > b ? a : b) + 1,
  );

  Future<void> setActive(String personId, {required bool active}) async {
    final person = personById(personId);
    if (person == null) return;
    await savePerson(person.copyWith(active: active));
  }

  Future<void> deletePerson(String personId) async {
    final person = personById(personId);
    await _repository.deletePerson(personId);
    final imageId = person?.imageId;
    if (imageId != null) await _images.delete(imageId);
    _persons = await _repository.loadPersons();
    notifyListeners();
    await onPersonRemoved?.call();
  }
}
