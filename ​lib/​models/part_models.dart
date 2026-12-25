class PartSpec {
  final String id;
  final String symbol;
  final String name;
  final String category;
  final String footprint;
  final int pinCount;
  final double widthMm;
  final double heightMm;
  final List<String> aliases;

  const PartSpec({
    required this.id,
    required this.symbol,
    required this.name,
    required this.category,
    required this.footprint,
    required this.pinCount,
    required this.widthMm,
    required this.heightMm,
    this.aliases = const [],
  });

  factory PartSpec.fromJson(Map<String, dynamic> json) {
    return PartSpec(
      id: json['id'] as String,
      symbol: json['symbol'] as String,
      name: json['name'] as String,
      category: json['category'] as String? ?? 'General',
      footprint: json['footprint'] as String? ?? 'THT-2',
      pinCount: (json['pinCount'] as num?)?.toInt() ?? 2,
      widthMm: (json['widthMm'] as num?)?.toDouble() ?? 10.0,
      heightMm: (json['heightMm'] as num?)?.toDouble() ?? 5.0,
      aliases: (json['aliases'] as List<dynamic>? ?? [])
          .map((e) => e.toString())
          .toList(),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'symbol': symbol,
        'name': name,
        'category': category,
        'footprint': footprint,
        'pinCount': pinCount,
        'widthMm': widthMm,
        'heightMm': heightMm,
        'aliases': aliases,
      };
}

class PartCatalog {
  final List<PartSpec> _items = [
    const PartSpec(
      id: 'res_tht',
      symbol: 'R',
      name: 'Resistor 1/4W',
      category: 'Passives',
      footprint: 'AXIAL-0.4',
      pinCount: 2,
      widthMm: 10.16,
      heightMm: 2.54,
      aliases: ['مقاومة', 'ohm', 'resistor'],
    ),
    const PartSpec(
      id: 'cap_elec',
      symbol: 'C',
      name: 'Electrolytic Capacitor',
      category: 'Passives',
      footprint: 'RADIAL-5MM',
      pinCount: 2,
      widthMm: 5.08,
      heightMm: 5.08,
      aliases: ['مكثف', 'uf', 'cap'],
    ),
    const PartSpec(
      id: 'led_5mm',
      symbol: 'D',
      name: 'LED 5mm',
      category: 'Opto',
      footprint: 'LED-5MM',
      pinCount: 2,
      widthMm: 5.08,
      heightMm: 5.08,
      aliases: ['ليد', 'diode', 'led'],
    ),
    const PartSpec(
      id: 'ic_555',
      symbol: 'U',
      name: 'NE555 Timer',
      category: 'ICs',
      footprint: 'DIP-8',
      pinCount: 8,
      widthMm: 10.16,
      heightMm: 7.62,
      aliases: ['555', 'timer', 'مؤقت'],
    ),
  ];

  List<PartSpec> get all => List.unmodifiable(_items);

  List<PartSpec> search(String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return all;
    return _items.where((p) {
      return p.name.toLowerCase().contains(q) ||
          p.symbol.toLowerCase().contains(q) ||
          p.footprint.toLowerCase().contains(q) ||
          p.category.toLowerCase().contains(q) ||
          p.aliases.any((a) => a.toLowerCase().contains(q));
    }).toList();
  }

  void mergeRemoteParts(List<dynamic> remoteJsonList) {
    final byId = {for (final p in _items) p.id: p};
    for (final raw in remoteJsonList) {
      if (raw is Map<String, dynamic> && raw['id'] != null) {
        final spec = PartSpec.fromJson(raw);
        byId[spec.id] = spec;
      }
    }
    _items
      ..clear()
      ..addAll(byId.values);
  }
}
