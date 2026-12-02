import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../app/app_services.dart';
import '../../data/services/platform_services.dart';
import '../../domain/models/catalog.dart';
import '../../domain/models/household.dart';
import '../../shared/error_messages.dart';
import '../../shared/formatting.dart';
import '../../shared/widgets/common_widgets.dart';
import '../../shared/widgets/image_widgets.dart';
import '../../state/household_controller.dart';
import 'chip_list_field.dart';

/// Person anlegen oder bearbeiten: Name (Pflicht), Foto, Ernährungsformen,
/// Einschränkungen, Tags und aktiv/inaktiv. Löschen mit Bestätigung.
class PersonEditorScreen extends StatefulWidget {
  /// `null` legt eine neue Person an.
  const PersonEditorScreen({super.key, this.person});

  final Person? person;

  @override
  State<PersonEditorScreen> createState() => _PersonEditorScreenState();
}

class _PersonEditorScreenState extends State<PersonEditorScreen> {
  final GlobalKey<ChipListFieldState> _restrictionsKey =
      GlobalKey<ChipListFieldState>();
  final GlobalKey<ChipListFieldState> _tagsKey =
      GlobalKey<ChipListFieldState>();
  late final Person _base;
  late final TextEditingController _name;
  late Set<String> _diets;
  late List<String> _restrictions;
  late List<String> _tags;
  late bool _active;
  Uint8List? _newImage;
  bool _removeImage = false;
  bool _saving = false;
  bool _nameMissing = false;
  Object? _error;

  bool get _isNew => widget.person == null;

  @override
  void initState() {
    super.initState();
    _base = widget.person ?? context.read<HouseholdController>().newPerson();
    _name = TextEditingController(text: _base.name);
    _diets = <String>{..._base.dietIds};
    _restrictions = <String>[..._base.restrictions];
    _tags = <String>[..._base.tags];
    _active = _base.active;
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  bool get _dirty =>
      _name.text.trim() != _base.name ||
      !setEquals(_diets, _base.dietIds.toSet()) ||
      !listEquals(_restrictions, _base.restrictions) ||
      !listEquals(_tags, _base.tags) ||
      _active != _base.active ||
      _newImage != null ||
      _removeImage;

  bool get _hasImage =>
      _newImage != null || (_base.imageId != null && !_removeImage);

  Future<void> _pickImage(ImageSourceKind source) async {
    try {
      final file = await context.read<AppServices>().files.pickImage(source);
      if (file == null || !mounted) return;
      setState(() {
        _newImage = file.bytes;
        _removeImage = false;
      });
    } on Object catch (e) {
      if (mounted) showSnack(context, errorMessage(context, e));
    }
  }

  void _clearImage() => setState(() {
    _newImage = null;
    _removeImage = _base.imageId != null;
  });

  Future<void> _save() async {
    // Noch nicht bestätigte Texte in den Chip-Feldern nicht verlieren.
    _restrictionsKey.currentState?.commitPending();
    _tagsKey.currentState?.commitPending();
    final name = _name.text.trim();
    if (name.isEmpty) {
      setState(() => _nameMissing = true);
      return;
    }
    final household = context.read<HouseholdController>();
    final person = _base.copyWith(
      name: name,
      dietIds: <String>[
        for (final diet in DietCatalog.all)
          if (_diets.contains(diet.id)) diet.id,
      ],
      restrictions: _restrictions,
      tags: _tags,
      active: _active,
    );
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await household.savePerson(
        person,
        newImage: _newImage,
        removeImage: _removeImage && _newImage == null,
      );
      if (mounted) Navigator.pop(context, true);
    } on Object catch (e) {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = e;
        });
      }
    }
  }

  Future<void> _delete() async {
    final l10n = context.l10n;
    final household = context.read<HouseholdController>();
    final messenger = ScaffoldMessenger.of(context);
    final name = _base.name;
    final confirmed = await confirmDialog(
      context,
      title: l10n.householdDeleteTitle(name),
      message: l10n.householdDeleteMessage(name),
      confirmLabel: l10n.actionDelete,
      destructive: true,
    );
    if (!confirmed || !mounted) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await household.deletePerson(_base.id);
    } on Object catch (e) {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = e;
        });
      }
      return;
    }
    if (!mounted) return;
    Navigator.pop(context, true);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(l10n.householdDeletedSnack(name))));
  }

  Future<void> _confirmDiscard() async {
    final l10n = context.l10n;
    final discard = await confirmDialog(
      context,
      title: l10n.commonUnsavedChangesTitle,
      message: l10n.commonUnsavedChangesMessage,
      confirmLabel: l10n.commonDiscardChanges,
      cancelLabel: l10n.commonKeepEditing,
      destructive: true,
    );
    if (discard && mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final draft = _base.copyWith(name: _name.text, clearImage: _removeImage);
    return PopScope(
      canPop: !_dirty || _saving,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) _confirmDiscard();
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            _isNew ? l10n.householdAddPerson : l10n.householdEditPerson,
          ),
          actions: <Widget>[
            IconButton(
              key: const ValueKey<String>('person-save-action'),
              tooltip: l10n.actionSave,
              icon: const Icon(Icons.check),
              onPressed: _saving ? null : _save,
            ),
          ],
        ),
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
            children: <Widget>[
              _PhotoSection(
                person: draft,
                newImage: _newImage,
                hasImage: _hasImage,
                onCamera: () => _pickImage(ImageSourceKind.camera),
                onGallery: () => _pickImage(ImageSourceKind.gallery),
                onRemove: _clearImage,
              ),
              const SizedBox(height: 20),
              TextField(
                key: const ValueKey<String>('person-name'),
                controller: _name,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.next,
                maxLength: 60,
                buildCounter:
                    (
                      context, {
                      required currentLength,
                      required isFocused,
                      maxLength,
                    }) => null,
                decoration: InputDecoration(
                  labelText: l10n.householdPersonName,
                  errorText: _nameMissing
                      ? l10n.householdPersonNameRequired
                      : null,
                ),
                onChanged: (_) => setState(() {
                  _nameMissing = false;
                }),
              ),
              const SizedBox(height: 8),
              SwitchListTile(
                key: const ValueKey<String>('person-active'),
                contentPadding: EdgeInsets.zero,
                title: Text(l10n.householdActiveTitle),
                subtitle: Text(l10n.householdActiveHelp),
                value: _active,
                onChanged: (value) => setState(() => _active = value),
              ),
              const SizedBox(height: 12),
              Semantics(
                header: true,
                child: Text(
                  l10n.householdDietsTitle,
                  style: theme.textTheme.titleSmall,
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(top: 2, bottom: 8),
                child: Text(
                  l10n.householdDietsHelp,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: <Widget>[
                  for (final diet in DietCatalog.all)
                    FilterChip(
                      key: ValueKey<String>('diet-${diet.id}'),
                      label: Text(context.dietName(diet.id)),
                      selected: _diets.contains(diet.id),
                      showCheckmark: true,
                      onSelected: (selected) => setState(() {
                        if (selected) {
                          _diets.add(diet.id);
                        } else {
                          _diets.remove(diet.id);
                        }
                      }),
                    ),
                ],
              ),
              const SizedBox(height: 24),
              ChipListField(
                key: _restrictionsKey,
                fieldKey: const ValueKey<String>('person-restrictions-field'),
                title: l10n.householdRestrictionsTitle,
                help: l10n.householdRestrictionsHelp,
                hint: l10n.householdRestrictionsHint,
                addTooltip: l10n.householdRestrictionAdd,
                icon: Icons.block,
                values: _restrictions,
                onChanged: (values) => setState(() => _restrictions = values),
              ),
              const SizedBox(height: 24),
              ChipListField(
                key: _tagsKey,
                fieldKey: const ValueKey<String>('person-tags-field'),
                title: l10n.householdTagsTitle,
                hint: l10n.householdTagsHint,
                addTooltip: l10n.householdTagAdd,
                values: _tags,
                onChanged: (values) => setState(() => _tags = values),
              ),
              if (_error != null) ...<Widget>[
                const SizedBox(height: 16),
                NoticeBox(
                  message: errorMessage(context, _error!),
                  icon: Icons.error_outline,
                  tone: NoticeTone.error,
                ),
              ],
              const SizedBox(height: 24),
              FilledButton.icon(
                key: const ValueKey<String>('person-save'),
                onPressed: _saving ? null : _save,
                icon: const Icon(Icons.check),
                label: Text(l10n.actionSave),
              ),
              if (!_isNew) ...<Widget>[
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  key: const ValueKey<String>('person-delete'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: theme.colorScheme.error,
                    side: BorderSide(color: theme.colorScheme.error),
                  ),
                  onPressed: _saving ? null : _delete,
                  icon: const Icon(Icons.delete_outline),
                  label: Text(l10n.householdDeletePerson),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _PhotoSection extends StatelessWidget {
  const _PhotoSection({
    required this.person,
    required this.newImage,
    required this.hasImage,
    required this.onCamera,
    required this.onGallery,
    required this.onRemove,
  });

  final Person person;
  final Uint8List? newImage;
  final bool hasImage;
  final VoidCallback onCamera;
  final VoidCallback onGallery;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final picked = newImage;
    return Column(
      children: <Widget>[
        Semantics(
          label: l10n.householdPhotoTitle,
          image: true,
          child: picked != null
              ? ExcludeSemantics(
                  child: CircleAvatar(
                    key: const ValueKey<String>('person-photo-preview'),
                    radius: 44,
                    backgroundColor: scheme.secondaryContainer,
                    backgroundImage: ResizeImage(
                      MemoryImage(picked),
                      width: 240,
                    ),
                    onBackgroundImageError: (error, stack) {},
                  ),
                )
              : PersonAvatar(person: person, radius: 44),
        ),
        const SizedBox(height: 12),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 8,
          runSpacing: 8,
          children: <Widget>[
            OutlinedButton.icon(
              key: const ValueKey<String>('person-photo-camera'),
              onPressed: onCamera,
              icon: const Icon(Icons.photo_camera_outlined),
              label: Text(l10n.householdPhotoCamera),
            ),
            OutlinedButton.icon(
              key: const ValueKey<String>('person-photo-gallery'),
              onPressed: onGallery,
              icon: const Icon(Icons.photo_library_outlined),
              label: Text(l10n.householdPhotoGallery),
            ),
            if (hasImage)
              TextButton.icon(
                key: const ValueKey<String>('person-photo-remove'),
                onPressed: onRemove,
                icon: const Icon(Icons.hide_image_outlined),
                label: Text(l10n.householdPhotoRemove),
              ),
          ],
        ),
      ],
    );
  }
}
