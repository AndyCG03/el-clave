import 'package:flutter/material.dart';

import '../models/place.dart';

class PlaceFilters {
  final Set<ActivityTag> activities;
  final Set<String> amenities;
  final Set<String> noiseLevels;
  final bool? isPrivate;
  final String? categoryId;

  const PlaceFilters({
    this.activities = const {},
    this.amenities = const {},
    this.noiseLevels = const {},
    this.isPrivate,
    this.categoryId,
  });

  bool get isEmpty =>
      activities.isEmpty &&
      amenities.isEmpty &&
      noiseLevels.isEmpty &&
      isPrivate == null &&
      categoryId == null;
}

class FiltersScreen extends StatefulWidget {
  final PlaceFilters initial;
  final Future<List<Map<String, dynamic>>>? categoriesFuture;

  const FiltersScreen({
    super.key,
    this.initial = const PlaceFilters(),
    this.categoriesFuture,
  });

  @override
  State<FiltersScreen> createState() => _FiltersScreenState();
}

class _FiltersScreenState extends State<FiltersScreen> {
  late Set<ActivityTag> _activities;
  late Set<String> _amenities;
  late Set<String> _noise;
  bool? _private;
  String? _categoryId;

  @override
  void initState() {
    super.initState();
    _activities = {...widget.initial.activities};
    _amenities = {...widget.initial.amenities};
    _noise = {...widget.initial.noiseLevels};
    _private = widget.initial.isPrivate;
    _categoryId = widget.initial.categoryId;
  }

  void _clear() {
    setState(() {
      _activities.clear();
      _amenities.clear();
      _noise.clear();
      _private = null;
      _categoryId = null;
    });
  }

  Widget _chip(String label, bool selected, VoidCallback onTap) {
    return SizedBox(
      height: 42,
      child: FilterChip(
        label: Text(label),
        selected: selected,
        showCheckmark: false,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
        onSelected: (_) => onTap(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.close_rounded),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text('Filtros'),
        actions: [
          TextButton(onPressed: _clear, child: const Text('Limpiar filtros')),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
        children: [
          _Section(
            title: 'Actividades (cualquiera)',
            children: ActivityTag.values.map((tag) {
              return _chip(
                tag.label,
                _activities.contains(tag),
                () => setState(() {
                  _activities.contains(tag)
                      ? _activities.remove(tag)
                      : _activities.add(tag);
                }),
              );
            }).toList(),
          ),
          _Section(
            title: 'Amenities (cualquiera)',
            children: _amenityLabels.entries.map((entry) {
              return _chip(
                entry.value,
                _amenities.contains(entry.key),
                () => setState(() {
                  _amenities.contains(entry.key)
                      ? _amenities.remove(entry.key)
                      : _amenities.add(entry.key);
                }),
              );
            }).toList(),
          ),
          _Section(
            title: 'Ambiente (cualquiera)',
            children: _noiseLabels.entries.map((entry) {
              return _chip(
                entry.value,
                _noise.contains(entry.key),
                () => setState(() {
                  _noise.contains(entry.key)
                      ? _noise.remove(entry.key)
                      : _noise.add(entry.key);
                }),
              );
            }).toList(),
          ),
          _Section(
            title: 'Privacidad',
            children: [
              _chip('Privado', _private == true, () => setState(() => _private = _private == true ? null : true)),
              _chip('Público', _private == false, () => setState(() => _private = _private == false ? null : false)),
            ],
          ),
          if (widget.categoriesFuture != null)
            FutureBuilder<List<Map<String, dynamic>>>(
              future: widget.categoriesFuture,
              builder: (context, snapshot) {
                final categories = snapshot.data ?? const <Map<String, dynamic>>[];
                return _Section(
                  title: 'Categoría',
                  children: categories.map((category) {
                    final id = '${category['id']}';
                    return _chip(
                      '${category['name_es']}',
                      _categoryId == id,
                      () => setState(() => _categoryId = _categoryId == id ? null : id),
                    );
                  }).toList(),
                );
              },
            ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
          child: FilledButton(
            onPressed: () => Navigator.pop(
              context,
              PlaceFilters(
                activities: {..._activities},
                amenities: {..._amenities},
                noiseLevels: {..._noise},
                isPrivate: _private,
                categoryId: _categoryId,
              ),
            ),
            child: const Text('Aplicar filtros'),
          ),
        ),
      ),
    );
  }
}

const _amenityLabels = <String, String>{
  'wifi': 'Wi‑Fi',
  'power': 'Electricidad',
  'ac': 'Aire acondicionado',
  'seating': 'Asientos',
  'restroom': 'Baño',
  'printer': 'Impresora',
  'projector': 'Proyector',
};

const _noiseLabels = <String, String>{
  'silent': 'Silencioso',
  'low': 'Tranquilo',
  'moderate': 'Moderado',
  'music': 'Con música',
};

class _Section extends StatelessWidget {
  final String title;
  final List<Widget> children;

  const _Section({required this.title, required this.children});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 12),
          Wrap(spacing: 8, runSpacing: 8, children: children),
        ],
      ),
    );
  }
}
