import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/constants.dart';
import '../../core/theme/lucide.dart';
import '../../core/theme/theme.dart';
import '../../core/utils/post_search.dart';
import '../../core/utils/validators.dart' as v;
import '../../core/widgets/ui.dart';
import '../../data/models/models.dart';
import '../../shared/providers/providers.dart';
import '../../shared/widgets/post_card.dart';

class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({super.key, this.query = '', this.sector, this.type, this.openFilters = false});
  final String query;
  final String? sector;
  final PostType? type;
  final bool openFilters;

  @override
  ConsumerState<SearchScreen> createState() => _SearchState();
}

class _SearchState extends ConsumerState<SearchScreen> {
  late final _input = TextEditingController(text: widget.query);
  late PostFilter _filter =
      PostFilter(query: widget.query, sector: widget.sector, type: widget.type);

  @override
  void initState() {
    super.initState();
    if (widget.openFilters) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _openFilters());
    }
  }

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  void _remember(String q) {
    final local = ref.read(databaseProvider);
    final list = local.db.recentSearches;
    if (q.trim().isEmpty) return;
    list
      ..remove(q.trim())
      ..insert(0, q.trim());
    if (list.length > 6) list.removeLast();
    local.commit();
  }

  Future<void> _openFilters() async {
    final result = await showCtSheet<PostFilter>(context, (_) => _FilterSheet(_filter));
    if (result != null && mounted) setState(() => _filter = result);
  }

  @override
  Widget build(BuildContext context) {
    final data = ref.watch(dataProvider);
    final results = data
        .feed()
        .where((p) => _filter.matches(p, authorName: data.authorName(p)))
        .toList();
    final active = _filter.activeCount;

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: TextField(
          controller: _input,
          autofocus: widget.query.isEmpty &&
              widget.sector == null &&
              widget.type == null &&
              !widget.openFilters,
          textInputAction: TextInputAction.search,
          onChanged: (q) => setState(() => _filter = _filter.withQuery(q)),
          onSubmitted: _remember,
          decoration: InputDecoration(
            hintText: 'Mots-clés',
            isDense: true,
            prefixIcon: const Icon(Lx.search, size: 19),
            suffixIcon: _input.text.isEmpty
                ? null
                : IconButton(
                    tooltip: 'Effacer',
                    icon: const Icon(Lx.x, size: 18),
                    onPressed: () => setState(() {
                      _input.clear();
                      _filter = _filter.withQuery('');
                    }),
                  ),
          ),
        ),
        actions: [
          CtIconButton(Lx.slidersHorizontal, label: 'Filtres', badge: active, onTap: _openFilters),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        top: false,
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: Row(children: [
              Expanded(
                child: Text('${results.length} résultat${results.length > 1 ? 's' : ''}',
                    style: context.t.titleMedium),
              ),
              if (active > 0 || _filter.query.isNotEmpty)
                TextButton(
                  onPressed: () => setState(() {
                    _input.clear();
                    _filter = const PostFilter();
                  }),
                  child: const Text('Réinitialiser'),
                ),
            ]),
          ),
          Expanded(
            child: results.isEmpty
                ? const EmptyState(
                    icon: Lx.searchX,
                    title: 'Aucun résultat',
                    message: 'Retirez un filtre ou essayez d’autres mots-clés.')
                : ListView.separated(
                    keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                    itemCount: results.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 14),
                    itemBuilder: (_, i) => PostCard(results[i], key: ValueKey(results[i].id)),
                  ),
          ),
        ]),
      ),
    );
  }
}

class _FilterSheet extends ConsumerStatefulWidget {
  const _FilterSheet(this.initial);
  final PostFilter initial;
  @override
  ConsumerState<_FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends ConsumerState<_FilterSheet> {
  final _form = GlobalKey<FormState>();
  late String _query = widget.initial.query;
  late PostType? _type = widget.initial.type;
  late String? _sector = widget.initial.sector,
      _city = widget.initial.city,
      _contract = widget.initial.contract,
      _experience = widget.initial.experience;
  late int? _age = widget.initial.maxAgeDays;
  late final _keywords = TextEditingController(text: _query);
  late final _location = TextEditingController(text: widget.initial.location);
  late final _min = TextEditingController(text: widget.initial.salaryMin?.toString() ?? '');
  late final _max = TextEditingController(text: widget.initial.salaryMax?.toString() ?? '');

  static const _ages = {'24 heures': 1, '7 jours': 7, '30 jours': 30};

  @override
  void dispose() {
    _keywords.dispose();
    _location.dispose();
    _min.dispose();
    _max.dispose();
    super.dispose();
  }

  PostFilter get _value => PostFilter(
        query: _query,
        type: _type,
        sector: _sector,
        city: _city,
        location: _location.text.trim(),
        contract: _contract,
        experience: _experience,
        salaryMin: v.parseAmount(_min.text),
        salaryMax: v.parseAmount(_max.text),
        maxAgeDays: _age,
      );

  Widget _label(String s) => Padding(
      padding: const EdgeInsets.only(top: 18, bottom: 8),
      child: Text(s, style: context.t.titleSmall));

  @override
  Widget build(BuildContext context) {
    final data = ref.watch(dataProvider);
    final filter = _value;
    final count =
        data.feed().where((p) => filter.matches(p, authorName: data.authorName(p))).length;

    return SizedBox(
      height: MediaQuery.sizeOf(context).height * .82,
      child: Column(children: [
        Text('Recherche avancée', style: context.t.headlineSmall),
        Expanded(
          child: Form(
            key: _form,
            onChanged: () => setState(() {}),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                _label('Mots-clés'),
                TextField(
                    controller: _keywords,
                    onChanged: (s) => setState(() => _query = s),
                    decoration: const InputDecoration(hintText: 'Métier, compétence…')),
                _label('Type de publication'),
                ChoiceWrap(
                  options: const ['Offres', 'Demandes'],
                  value: _type == null ? null : (_type == PostType.offer ? 'Offres' : 'Demandes'),
                  onChanged: (s) => setState(() => _type = s == null
                      ? null
                      : (s == 'Offres' ? PostType.offer : PostType.request)),
                ),
                const SizedBox(height: 18),
                CtDropdown(
                    label: 'Secteur d’activité',
                    options: ref.watch(dataProvider).db.sectors,
                    value: _sector,
                    optional: true,
                    onChanged: (x) => setState(() => _sector = x)),
                const SizedBox(height: 12),
                CtDropdown(
                    label: 'Ville',
                    options: ref.watch(dataProvider).db.cities,
                    value: _city,
                    optional: true,
                    onChanged: (x) => setState(() => _city = x)),
                const SizedBox(height: 12),
                TextFormField(
                    controller: _location,
                    decoration: const InputDecoration(labelText: 'Localisation (quartier, zone)')),
                _label('Type de contrat'),
                ChoiceWrap(
                    options: ref.watch(dataProvider).db.contracts,
                    value: _contract,
                    onChanged: (x) => setState(() => _contract = x)),
                _label('Niveau d’expérience'),
                ChoiceWrap(
                    options: experienceLevels,
                    value: _experience,
                    onChanged: (x) => setState(() => _experience = x)),
                _label('Salaire mensuel (FCFA)'),
                Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Expanded(
                    child: TextFormField(
                        controller: _min,
                        keyboardType: TextInputType.number,
                        validator: v.amount,
                        decoration: const InputDecoration(labelText: 'Minimum')),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextFormField(
                        controller: _max,
                        keyboardType: TextInputType.number,
                        validator: (s) {
                          final low = v.parseAmount(_min.text), high = v.parseAmount(s ?? '');
                          if (low != null && high != null && high < low) return 'Inférieur au minimum.';
                          return v.amount(s);
                        },
                        decoration: const InputDecoration(labelText: 'Maximum')),
                  ),
                ]),
                _label('Date de publication'),
                ChoiceWrap(
                  options: _ages.keys.toList(),
                  value: _ages.entries.where((e) => e.value == _age).firstOrNull?.key,
                  onChanged: (s) => setState(() => _age = _ages[s]),
                ),
              ]),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
          child: Row(children: [
            CtButton('Réinitialiser',
                kind: ButtonKind.secondary,
                onPressed: () => Navigator.pop(context, const PostFilter())),
            const SizedBox(width: 10),
            Expanded(
              child: CtButton('Appliquer ($count)', expand: true, onPressed: () {
                if (_form.currentState!.validate()) Navigator.pop(context, _value);
              }),
            ),
          ]),
        ),
      ]),
    );
  }
}
