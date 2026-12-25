import 'package:flutter/material.dart';
import 'package:printing/printing.dart';
import '../engines/pcb_converter_engine.dart';
import '../models/part_models.dart';
import '../models/pcb_project_models.dart';
import '../services/catalog_sync_service.dart';
import '../services/pdf_export_service.dart';

class StudioScreen extends StatefulWidget {
  const StudioScreen({super.key});

  @override
  State<StudioScreen> createState() => _StudioScreenState();
}

class _StudioScreenState extends State<StudioScreen> {
  final PartCatalog _catalog = PartCatalog();
  final CatalogSyncService _syncService = CatalogSyncService();
  final PcbConverterEngine _converter = PcbConverterEngine();
  final PdfExportService _pdfService = PdfExportService();

  final PcbProject _project = PcbProject(name: 'Aljaadi_PCB');
  final TextEditingController _searchController = TextEditingController();
  final TextEditingController _syncUrlController = TextEditingController(
    text: 'https://raw.githubusercontent.com/example/pcb-parts/main/parts.json',
  );

  int _tabIndex = 0; // 0: مخطط + تجربة ، 1: لوحة PCB
  String? _selectedRef;
  String _statusMsg = 'جاهز للعمل (أوفلاين + أونلاين)';

  final List<Color> _palette = const [
    Colors.black,
    Colors.blue,
    Colors.red,
    Colors.amber,
    Colors.deepOrange,
    Colors.green,
    Colors.white,
  ];

  @override
  void initState() {
    super.initState();
    _initCatalog();
  }

  Future<void> _initCatalog() async {
    await _syncService.loadCachedCatalog(_catalog);
    if (mounted) setState(() {});
  }

  Future<void> _syncCatalog() async {
    try {
      final count = await _syncService.syncFromUrl(
        _syncUrlController.text.trim(),
        _catalog,
      );
      setState(() => _statusMsg = 'تم تحديث الكتالوج ($count قطعة)');
    } catch (e) {
      setState(() => _statusMsg = 'تعذر التحديث الآن، الكتالوج المحلي يعمل');
    }
  }

  void _addPartToSchematic(PartSpec spec) {
    final index = _project.parts.where((p) => p.partId == spec.id).length + 1;
    final refDes = '${spec.symbol}$index';
    final dx = 80.0 + (_project.parts.length % 4) * 110.0;
    final dy = 90.0 + (_project.parts.length ~/ 4) * 110.0;

    setState(() {
      _project.parts.add(
        PlacedPart(
          instanceId: '${refDes}_${DateTime.now().millisecondsSinceEpoch}',
          partId: spec.id,
          refDes: refDes,
          value: spec.name,
          schematicPos: Offset(dx, dy),
          pcbPosMm: Offset.zero,
        ),
      );
      _selectedRef = refDes;
      _statusMsg = 'تمت إضافة $refDes (${spec.name})';
    });
  }

  void _connectSelectedToNext() {
    if (_project.parts.length < 2) return;
    final a = _project.parts[_project.parts.length - 2];
    final b = _project.parts.last;
    setState(() {
      _project.wires.add(
        NetWire(
          id: 'w_${_project.wires.length + 1}',
          fromRef: a.refDes,
          fromPin: 1,
          toRef: b.refDes,
          toPin: 1,
        ),
      );
      _statusMsg = 'تم توصيل ${a.refDes} بـ ${b.refDes}';
    });
  }

  void _convertToPcbOneClick() {
    _converter.convertSchematicToPcb(_project);
    setState(() {
      _tabIndex = 1;
      _statusMsg = 'تم التحويل إلى PCB بنقرة واحدة';
    });
  }

  Future<void> _exportPdf() async {
    final bytes = await _pdfService.exportProjectPdf(_project);
    await Printing.layoutPdf(onLayout: (_) async => bytes);
  }

  @override
  Widget build(BuildContext context) {
    final results = _catalog.search(_searchController.text);

    return Scaffold(
      appBar: AppBar(
        title: Text(_project.name),
        actions: [
          IconButton(
            icon: const Icon(Icons.sync),
            tooltip: 'مزامنة القطع',
            onPressed: _openSyncDialog,
          ),
          IconButton(
            icon: const Icon(Icons.palette),
            tooltip: 'ألوان الطبقات',
            onPressed: _openColorsDialog,
          ),
          IconButton(
            icon: const Icon(Icons.picture_as_pdf),
            tooltip: 'تصدير PDF 1:1',
            onPressed: _exportPdf,
          ),
        ],
      ),
      body: Column(
        children: [
          Container(
            width: double.infinity,
            color: Colors.black12,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            child: Row(
              children: [
                Expanded(child: Text(_statusMsg, style: const TextStyle(fontSize: 12))),
                SegmentedButton<int>(
                  segments: const [
                    ButtonSegment(value: 0, label: Text('مخطط')),
                    ButtonSegment(value: 1, label: Text('PCB')),
                  ],
                  selected: {_tabIndex},
                  onSelectionChanged: (s) => setState(() => _tabIndex = s.first),
                ),
              ],
            ),
          ),
          Expanded(
            child: InteractiveViewer(
              minScale: 0.4,
              maxScale: 5.0,
              constrained: false,
              boundaryMargin: const EdgeInsets.all(400),
              child: SizedBox(
                width: 900,
                height: 700,
                child: _tabIndex == 0 ? _buildSchematicCanvas() : _buildPcbCanvas(),
              ),
            ),
          ),
          _buildBottomBar(results),
        ],
      ),
    );
  }

  Widget _buildSchematicCanvas() {
    return Stack(
      children: [
        CustomPaint(
          size: const Size(900, 700),
          painter: _SchematicPainter(_project),
        ),
        for (final part in _project.parts)
          Positioned(
            left: part.schematicPos.dx,
            top: part.schematicPos.dy,
            child: GestureDetector(
              onTap: () => setState(() => _selectedRef = part.refDes),
              onPanUpdate: (d) {
                setState(() {
                  part.schematicPos += d.delta;
                });
              },
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                decoration: BoxDecoration(
                  color: _selectedRef == part.refDes ? Colors.blue.shade50 : Colors.white,
                  border: Border.all(
                    color: _selectedRef == part.refDes ? Colors.blue : Colors.black87,
                    width: 2,
                  ),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(part.refDes, style: const TextStyle(fontWeight: FontWeight.bold)),
                    Text(part.value, style: const TextStyle(fontSize: 10)),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildPcbCanvas() {
    return Container(
      color: _project.colors.boardMask,
      child: CustomPaint(
        size: const Size(900, 700),
        painter: _PcbPainter(_project),
      ),
    );
  }

  Widget _buildBottomBar(List<PartSpec> results) {
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: const BoxDecoration(color: Colors.white, boxShadow: [BoxShadow(blurRadius: 4)]),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _searchController,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    hintText: 'ابحث بالاسم أو الرمز (R, C, 555...)',
                    isDense: true,
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
              const SizedBox(width: 6),
              ElevatedButton.icon(
                onPressed: _connectSelectedToNext,
                icon: const Icon(Icons.cable, size: 18),
                label: const Text('وصل'),
              ),
              const SizedBox(width: 6),
              FilledButton.icon(
                onPressed: _convertToPcbOneClick,
                icon: const Icon(Icons.developer_board, size: 18),
                label: const Text('تحويل PCB'),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              ChoiceChip(
                label: const Text('طبقة سفلية فقط'),
                selected: _project.layerMode == BoardLayerMode.singleBottom,
                onSelected: (_) => setState(() {
                  _project.layerMode = BoardLayerMode.singleBottom;
                }),
              ),
              const SizedBox(width: 8),
              ChoiceChip(
                label: const Text('طبقتان'),
                selected: _project.layerMode == BoardLayerMode.twoLayers,
                onSelected: (_) => setState(() {
                  _project.layerMode = BoardLayerMode.twoLayers;
                }),
              ),
              const Spacer(),
              TextButton.icon(
                onPressed: () => setState(() {
                  _project.simulationRunning = !_project.simulationRunning;
                  _statusMsg = _project.simulationRunning
                      ? 'وضع التجربة: شغال'
                      : 'وضع التجربة: متوقف';
                }),
                icon: Icon(_project.simulationRunning ? Icons.stop : Icons.play_arrow),
                label: Text(_project.simulationRunning ? 'إيقاف' : 'تجربة'),
              ),
            ],
          ),
          SizedBox(
            height: 46,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: results.length,
              separatorBuilder: (_, __) => const SizedBox(width: 6),
              itemBuilder: (_, i) {
                final item = results[i];
                return ActionChip(
                  label: Text('${item.symbol}: ${item.name}'),
                  onPressed: () => _addPartToSchematic(item),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  void _openSyncDialog() {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('تحديث كتالوج القطع (JSON)'),
        content: TextField(controller: _syncUrlController),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('إلغاء')),
          FilledButton(
            onPressed: () {
              Navigator.pop(context);
              _syncCatalog();
            },
            child: const Text('مزامنة'),
          ),
        ],
      ),
    );
  }

  void _openColorsDialog() {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('اختر لون الطبقة السفلية'),
        content: Wrap(
          spacing: 8,
          children: _palette.map((c) {
            return GestureDetector(
              onTap: () {
                setState(() => _project.colors.bottomCopper = c);
                Navigator.pop(context);
              },
              child: CircleAvatar(backgroundColor: c, radius: 18),
            );
          }).toList(),
        ),
      ),
    );
  }
}

class _SchematicPainter extends CustomPainter {
  final PcbProject project;
  _SchematicPainter(this.project);

  @override
  void paint(Canvas canvas, Size size) {
    final map = {for (final p in project.parts) p.refDes: p};
    final paint = Paint()
      ..color = project.simulationRunning ? Colors.green : Colors.blueGrey
      ..strokeWidth = 2.5;

    for (final w in project.wires) {
      final a = map[w.fromRef];
      final b = map[w.toRef];
      if (a != null && b != null) {
        canvas.drawLine(a.schematicPos + const Offset(30, 20), b.schematicPos + const Offset(30, 20), paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

class _PcbPainter extends CustomPainter {
  final PcbProject project;
  _PcbPainter(this.project);

  @override
  void paint(Canvas canvas, Size size) {
    const scale = 6.0; // معاينة بصرية، والتصدير PDF يبقى 1:1 بالمليمتر

    for (final trk in project.tracks) {
      if (trk.isTopLayer && project.layerMode == BoardLayerMode.singleBottom) continue;
      final paint = Paint()
        ..color = trk.isTopLayer ? project.colors.topCopper : project.colors.bottomCopper
        ..strokeWidth = trk.widthMm * scale
        ..style = PaintingStyle.stroke;

      final path = Path();
      for (var i = 0; i < trk.pointsMm.length; i++) {
        final pt = trk.pointsMm[i] * scale;
        if (i == 0) {
          path.moveTo(pt.dx, pt.dy);
        } else {
          path.lineTo(pt.dx, pt.dy);
        }
      }
      canvas.drawPath(path, paint);
    }

    final textPainter = TextPainter(textDirection: TextDirection.ltr);
    for (final part in project.parts) {
      final pos = part.pcbPosMm * scale;
      canvas.drawCircle(pos, 10, Paint()..color = project.colors.bottomCopper);
      textPainter.text = TextSpan(
        text: part.refDes,
        style: TextStyle(color: project.colors.silkscreen, fontSize: 13, fontWeight: FontWeight.bold),
      );
      textPainter.layout();
      textPainter.paint(canvas, pos + const Offset(12, -8));
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}
