import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../app/app_services.dart';
import '../../core/week.dart';
import '../../domain/models/household.dart';
import '../../domain/models/meal_plan.dart';
import '../../domain/models/recipe.dart';
import '../../domain/models/shopping.dart';
import '../../domain/planning/leftovers.dart';
import '../../domain/planning/recipe_availability.dart';
import '../../domain/planning/week_suggester.dart';
import '../../domain/recipes/recipe_search.dart';
import '../../domain/units/quantity.dart';
import '../../shared/error_messages.dart';
import '../../shared/formatting.dart';
import '../../shared/theme/app_colors.dart';
import '../../shared/theme/app_theme.dart';
import '../../shared/widgets/common_widgets.dart';
import '../../shared/widgets/panel_card.dart';
import '../../state/catalog_controller.dart';
import '../../state/household_controller.dart';
import '../../state/plan_controller.dart';
import '../../state/recipe_controller.dart';
import '../../state/shopping_controller.dart';
import 'meal_quantity_sheet.dart';
import 'plan_formatting.dart';
import 'plan_widgets.dart';

/// Öffnet den Wochenvorschlag für die im Plan gezeigte Woche. Nach dem
/// Übernehmen erscheint eine SnackBar mit "Rückgängig".
Future<void> openWeekSuggestion(BuildContext context) async {
  final plan = context.read<PlanController>();
  final messenger = ScaffoldMessenger.of(context);
  final l10n = context.l10n;
  final added = await Navigator.of(context).push<List<String>>(
    MaterialPageRoute<List<String>>(
      builder: (_) => const WeekSuggestionScreen(),
    ),
  );
  if (added == null || added.isEmpty) return;
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        persist: false,
        duration: const Duration(seconds: 8),
        content: Text(l10n.planSuggestDone(added.length)),
        action: SnackBarAction(
          label: l10n.actionUndo,
          onPressed: () async {
            try {
              for (final id in added) {
                await plan.removeEntry(id);
              }
            } on Object {
              // Rückgängig ist ein Komfort.
            }
          },
        ),
      ),
    );
}

/// Ein Vorschlag mit der Menge und den Personen, mit denen er geplant würde.
class _Proposal {
  _Proposal(this.suggestion, {required this.quantity, required this.personIds});

  final MealSuggestion suggestion;
  double quantity;
  List<String> personIds;
}

/// Vorschläge für die freien Mahlzeiten der gezeigten Woche (ab heute).
class WeekSuggestionScreen extends StatefulWidget {
  const WeekSuggestionScreen({super.key});

  @override
  State<WeekSuggestionScreen> createState() => _WeekSuggestionScreenState();
}

class _WeekSuggestionScreenState extends State<WeekSuggestionScreen> {
  static const WeekSuggester _suggester = WeekSuggester();

  final Set<String> _slots = <String>{MealSlot.dinner};
  late final Set<String> _persons;
  late int _seed;
  late Map<String, RecipeAvailability> _availability;
  late List<PantryItem> _expiring;
  final Set<String> _rejected = <String>{};
  final Set<String> _left = <String>{};
  List<_Proposal> _proposals = <_Proposal>[];
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final household = context.read<HouseholdController>();
    _persons = <String>{for (final p in household.activePersons) p.id};
    _seed = context.read<AppServices>().clock.now().millisecondsSinceEpoch;
    final plan = context.read<PlanController>();
    final recipes = context.read<RecipeController>();
    final pantry = context.read<ShoppingController>().pantry;
    final slotOrder = context.read<CatalogController>().slotOrder;
    _availability = const AvailabilityPlanner().assessAll(
      recipes: recipes.recipes,
      pantry: pantry,
      entries: plan.entries,
      recipeMap: recipes.recipeMap,
      slotOrder: slotOrder,
      today: plan.today,
    );
    _expiring = const LeftoverPlanner().atRisk(
      pantry: pantry,
      entries: plan.entries,
      recipes: recipes.recipeMap,
      slotOrder: slotOrder,
      today: plan.today,
    );
    _rebuildProposals();
  }

  List<Person> get _chosenPersons => <Person>[
    for (final p in context.read<HouseholdController>().persons)
      if (_persons.contains(p.id)) p,
  ];

  /// Freie Mahlzeiten ab heute, chronologisch.
  List<MealWish> _wishes() {
    final plan = context.read<PlanController>();
    final slots = context.read<CatalogController>().slots;
    return <MealWish>[
      for (final day in plan.daysOfWeek)
        if (!day.isBefore(plan.today))
          for (final slot in slots)
            if (_slots.contains(slot.id) &&
                plan.entriesFor(day, slot.id).isEmpty)
              MealWish(day, slot.id),
    ];
  }

  /// Rezepte, die zu allen gewählten Personen passen.
  List<String> _candidateIds() {
    final recipes = context.read<RecipeController>().recipes;
    return RecipeSearchIndex(
      recipes,
    ).search('', filter: RecipeFilter(profiles: _chosenPersons));
  }

  List<MealSuggestion> _suggest(
    List<MealWish> wishes, {
    List<MealSuggestion> fixed = const <MealSuggestion>[],
  }) {
    final recipes = context.read<RecipeController>();
    return _suggester.suggest(
      wishes: wishes,
      recipes: <Recipe>[
        for (final id in _candidateIds())
          if (recipes.byId(id) != null) recipes.byId(id)!,
      ],
      planned: context.read<PlanController>().entries,
      availability: _availability,
      seed: _seed,
      fixed: fixed,
      rejected: _rejected,
      expiring: _expiring,
    );
  }

  _Proposal _propose(MealSuggestion s) {
    final persons = <String>[for (final p in _chosenPersons) p.id];
    return _Proposal(
      s,
      quantity: context.read<PlanController>().suggestQuantity(
        s.recipe,
        persons.length,
      ),
      personIds: persons,
    );
  }

  void _rebuildProposals() {
    final wishes = <MealWish>[
      for (final w in _wishes())
        if (!_left.contains(w.key)) w,
    ];
    _proposals = <_Proposal>[for (final s in _suggest(wishes)) _propose(s)];
  }

  void _toggleSlot(String id) => setState(() {
    if (!_slots.remove(id)) _slots.add(id);
    _left.clear();
    _rebuildProposals();
  });

  void _togglePerson(Person person) => setState(() {
    if (!_persons.remove(person.id)) _persons.add(person.id);
    _rebuildProposals();
  });

  void _shuffle() => setState(() {
    _seed++;
    _rejected.clear();
    _left.clear();
    _rebuildProposals();
  });

  void _other(_Proposal proposal) {
    final wish = proposal.suggestion.wish;
    _rejected.add('${wish.key}|${proposal.suggestion.recipe.id}');
    final next = _suggest(
      <MealWish>[wish],
      fixed: <MealSuggestion>[
        for (final p in _proposals)
          if (!identical(p, proposal)) p.suggestion,
      ],
    );
    if (next.isEmpty) {
      _rejected.remove('${wish.key}|${proposal.suggestion.recipe.id}');
      showSnack(context, context.l10n.planSuggestNoOther);
      return;
    }
    setState(() {
      _proposals[_proposals.indexOf(proposal)] = _propose(next.single);
    });
  }

  void _leaveOut(_Proposal proposal) => setState(() {
    _left.add(proposal.suggestion.wish.key);
    _proposals.remove(proposal);
  });

  Future<void> _changeQuantity(_Proposal proposal) async {
    final choice = await showMealQuantitySheet(
      context,
      recipe: proposal.suggestion.recipe,
    );
    if (choice == null || !mounted) return;
    setState(() {
      proposal.quantity = choice.quantity;
      proposal.personIds = choice.personIds;
    });
  }

  /// Vorschlagskarten mit einer Überschrift je Tag.
  List<Widget> _proposalList(CatalogController catalog, PlanFormat format) {
    final result = <Widget>[];
    DateTime? day;
    for (final p in _proposals) {
      final wish = p.suggestion.wish;
      if (day == null || !isSameDay(day, wish.date)) {
        day = wish.date;
        result.add(
          SectionTitle(
            format.dayLong(wish.date),
            padding: const EdgeInsets.fromLTRB(4, 16, 4, 8),
          ),
        );
      }
      result.add(
        _ProposalCard(
          key: ValueKey<String>('suggestion-${wish.key}'),
          proposal: p,
          slotName: catalog
              .slotById(wish.slotId)
              .names
              .resolve(format.languageCode),
          onQuantity: () => _changeQuantity(p),
          onOther: () => _other(p),
          onRemove: () => _leaveOut(p),
        ),
      );
    }
    return result;
  }

  Future<void> _apply() async {
    final plan = context.read<PlanController>();
    setState(() => _saving = true);
    final added = <String>[];
    try {
      for (final p in _proposals) {
        final entry = await plan.addEntry(
          date: p.suggestion.wish.date,
          slotId: p.suggestion.wish.slotId,
          recipeId: p.suggestion.recipe.id,
          quantity: p.quantity,
          personIds: p.personIds,
        );
        added.add(entry.id);
      }
    } on Object catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      showSnack(context, errorMessage(context, e));
      if (added.isEmpty) return;
    }
    if (mounted) Navigator.pop(context, added);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final plan = context.watch<PlanController>();
    final catalog = context.read<CatalogController>();
    final persons = context.watch<HouseholdController>().persons;
    final format = PlanFormat.of(context);
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
      height: 1.35,
    );
    final pastWeek = plan.weekEnd.isBefore(plan.today);
    final String? empty = _proposals.isNotEmpty
        ? null
        : pastWeek
        ? l10n.planSuggestPastWeek
        : _slots.isEmpty
        ? l10n.planSuggestNoSlotChosen
        : _wishes().isEmpty
        ? l10n.planSuggestNoFreeSlot
        : l10n.planSuggestNoRecipe;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.planSuggestTitle)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          children: <Widget>[
            Text(format.weekLabel(plan.weekStart), style: context.metaStyle),
            const SizedBox(height: 6),
            Text(l10n.planSuggestIntro, style: muted),
            const SizedBox(height: 12),
            Text(l10n.planSuggestMeals, style: theme.textTheme.labelLarge),
            const SizedBox(height: 4),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: <Widget>[
                for (final slot in catalog.slots)
                  FilterChip(
                    key: ValueKey<String>('suggest-slot-${slot.id}'),
                    label: Text(slot.names.resolve(format.languageCode)),
                    selected: _slots.contains(slot.id),
                    onSelected: (_) => _toggleSlot(slot.id),
                  ),
              ],
            ),
            if (persons.isNotEmpty) ...<Widget>[
              const SizedBox(height: 8),
              Text(l10n.planSuggestPersons, style: theme.textTheme.labelLarge),
              const SizedBox(height: 4),
              PersonChips(
                persons: persons,
                selected: _persons,
                onToggle: _togglePerson,
              ),
            ],
            if (_slots.contains(MealSlot.breakfast)) ...<Widget>[
              const SizedBox(height: 8),
              Text(l10n.planSuggestBreakfastHint, style: muted),
            ],
            if (_expiring.isNotEmpty && empty == null) ...<Widget>[
              const SizedBox(height: 12),
              NoticeBox(
                key: const ValueKey<String>('suggest-leftovers'),
                message: l10n.planSuggestLeftovers(
                  <String>{for (final i in _expiring) i.name}.join(', '),
                ),
                icon: Icons.schedule,
              ),
            ],
            const SizedBox(height: 8),
            if (empty != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: NoticeBox(
                  key: const ValueKey<String>('suggest-empty'),
                  message: empty,
                  icon: Icons.event_busy_outlined,
                ),
              ),
            ..._proposalList(catalog, format),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: Row(
            children: <Widget>[
              IconButton.outlined(
                key: const ValueKey<String>('suggest-shuffle'),
                tooltip: l10n.planSuggestShuffle,
                onPressed: _saving || pastWeek ? null : _shuffle,
                icon: const Icon(Icons.shuffle),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton.icon(
                  key: const ValueKey<String>('suggest-apply'),
                  onPressed: _saving || _proposals.isEmpty ? null : _apply,
                  icon: const Icon(Icons.event_available_outlined),
                  label: Text(l10n.planSuggestApply(_proposals.length)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProposalCard extends StatelessWidget {
  const _ProposalCard({
    super.key,
    required this.proposal,
    required this.slotName,
    required this.onQuantity,
    required this.onOther,
    required this.onRemove,
  });

  final _Proposal proposal;
  final String slotName;
  final VoidCallback onQuantity;
  final VoidCallback onOther;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final nex = context.nex;
    final recipe = proposal.suggestion.recipe;
    final quantity = context.quantityText(
      Quantity(proposal.quantity, recipe.yieldQuantity.unitId),
    );
    (String, Color) reason(SuggestionReason r) => switch (r) {
      SuggestionReason.leftovers => (
        l10n.planReasonLeftovers(proposal.suggestion.leftovers.join(', ')),
        nex.warn,
      ),
      SuggestionReason.pantryFull => (l10n.planReasonPantryFull, nex.ok),
      SuggestionReason.pantryPartial => (
        l10n.planReasonPantryPartial,
        nex.warn,
      ),
      SuggestionReason.favorite => (l10n.planReasonFavorite, nex.dsn),
      SuggestionReason.quick => (l10n.planReasonQuick, nex.ki),
      SuggestionReason.longAgo => (l10n.planReasonLongAgo, nex.gen),
    };
    return PanelCard(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.fromLTRB(14, 10, 6, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(slotName.toUpperCase(), style: context.metaStyle),
                    const SizedBox(height: 2),
                    Text(recipe.name, style: theme.textTheme.titleMedium),
                  ],
                ),
              ),
              IconButton(
                key: ValueKey<String>(
                  'suggest-other-${proposal.suggestion.wish.key}',
                ),
                tooltip: l10n.planSuggestOther,
                onPressed: onOther,
                icon: const Icon(Icons.autorenew),
              ),
              IconButton(
                key: ValueKey<String>(
                  'suggest-remove-${proposal.suggestion.wish.key}',
                ),
                tooltip: l10n.planSuggestRemove,
                onPressed: onRemove,
                icon: const Icon(Icons.close),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: <Widget>[
              Semantics(
                button: true,
                label: l10n.planSuggestChangeQuantity(quantity),
                excludeSemantics: true,
                onTap: onQuantity,
                child: ActionChip(
                  key: ValueKey<String>(
                    'suggest-quantity-${proposal.suggestion.wish.key}',
                  ),
                  avatar: const Icon(Icons.edit_outlined, size: 16),
                  label: Text(quantity),
                  onPressed: onQuantity,
                ),
              ),
              for (final r in proposal.suggestion.reasons)
                TagChip(reason(r).$1, color: reason(r).$2),
            ],
          ),
        ],
      ),
    );
  }
}
