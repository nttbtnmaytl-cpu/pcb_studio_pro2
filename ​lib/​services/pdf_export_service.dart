import 'dart:typed_data';
import 'package:flutter/material.dart' as m;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import '../models/pcb_project_models.dart';

class PdfExportService {
  static const double mmToPt = PdfPageFormat.mm;

  Future<Uint8List> exportProjectPdf(PcbProject project) async {
    final doc = pw.Document();

    final bottomColor = _toPdfColor(project.colors.bottomCopper);
    final topColor = _toPdfColor(project.colors.topCopper);
    final silkColor = _toPdfColor(project.colors.silkscreen);

    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        build: (context) => _buildBoardPage(
          project: project,
          title: 'Bottom Copper (1:1)',
          drawTracks: (canvas, ox, oy) {
            for (final trk in project.tracks.where((t) => !t.isTopLayer)) {
              _drawPolyline(canvas, ox, oy, trk.pointsMm, bottomColor, trk.widthMm);
            }
            for (final part in project.parts) {
              _drawPads(canvas, ox, oy, part, bottomColor);
            }
          },
        ),
      ),
    );

    if (project.layerMode == BoardLayerMode.twoLayers) {
      doc.addPage(
        pw.Page(
          pageFormat: PdfPageFormat.a4,
          build: (context) => _buildBoardPage(
            project: project,
            title: 'Top Copper (1:1)',
            drawTracks: (canvas, ox, oy) {
              for (final trk in project.tracks.where((t) => t.isTopLayer)) {
                _drawPolyline(canvas, ox, oy, trk.pointsMm, topColor, trk.widthMm);
              }
              for (final part in project.parts) {
                _drawPads(canvas, ox, oy, part, topColor);
              }
            },
          ),
        ),
      );
    }

    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        build: (context) => _buildBoardPage(
          project: project,
          title: 'Silkscreen / Labels (1:1)',
          drawTracks: (canvas, ox, oy) {
            for (final part in project.parts) {
              final x = ox + part.pcbPosMm.dx * mmToPt;
              final y = oy + part.pcbPosMm.dy * mmToPt;
              canvas
                ..setStrokeColor(silkColor)
                ..setLineWidth(0.5)
                ..drawRect(x - 4 * mmToPt, y - 3 * mmToPt, 8 * mmToPt, 6 * mmToPt)
                ..strokePath();

              final label = part.mirrorText
                  ? '${part.refDes} (${part.value}) [M]'
                  : '${part.refDes} (${part.value})';
              pw.PdfText.drawText(
                canvas,
                pw.PdfText.defaultFont(doc.document),
                8,
                label,
                x - 4 * mmToPt,
                y + 4 * mmToPt,
                color: silkColor,
              );
            }
          },
        ),
      ),
    );

    return doc.save();
  }

  pw.Widget _buildBoardPage({
    required PcbProject project,
    required String title,
    required void Function(PdfGraphics canvas, double ox, double oy) drawTracks,
  }) {
    final boardW = project.boardWidthMm * mmToPt;
    final boardH = project.boardHeightMm * mmToPt;

    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(
          '${project.name} - $title',
          style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold),
        ),
        pw.SizedBox(height: 4 * mmToPt),
        pw.Text(
          'Calibration Box: 10mm x 10mm',
          style: const pw.TextStyle(fontSize: 8),
        ),
        pw.SizedBox(height: 2 * mmToPt),
        pw.Container(
          width: 10 * mmToPt,
          height: 10 * mmToPt,
          decoration: pw.BoxDecoration(border: pw.Border.all(width: 0.8)),
        ),
        pw.SizedBox(height: 8 * mmToPt),
        pw.SizedBox(
          width: boardW,
          height: boardH,
          child: pw.CustomPaint(
            painter: (canvas, size) {
              canvas
                ..setStrokeColor(PdfColors.black)
                ..setLineWidth(1.0)
                ..drawRect(0, 0, boardW, boardH)
                ..strokePath();
              drawTracks(canvas, 0, boardH);
            },
          ),
        ),
      ],
    );
  }

  void _drawPolyline(
    PdfGraphics canvas,
    double ox,
    double oy,
    List<m.Offset> pts,
    PdfColor color,
    double widthMm,
  ) {
    if (pts.length < 2) return;
    canvas
      ..setStrokeColor(color)
      ..setLineWidth(widthMm * mmToPt)
      ..moveTo(ox + pts.first.dx * mmToPt, oy - pts.first.dy * mmToPt);
    for (var i = 1; i < pts.length; i++) {
      canvas.lineTo(ox + pts[i].dx * mmToPt, oy - pts[i].dy * mmToPt);
    }
    canvas.strokePath();
  }

  void _drawPads(
    PdfGraphics canvas,
    double ox,
    double oy,
    PlacedPart part,
    PdfColor color,
  ) {
    final cx = ox + part.pcbPosMm.dx * mmToPt;
    final cy = oy - part.pcbPosMm.dy * mmToPt;
    canvas
      ..setFillColor(color)
      ..drawEllipse(cx - 2.54 * mmToPt, cy, 1.1 * mmToPt, 1.1 * mmToPt)
      ..drawEllipse(cx + 2.54 * mmToPt, cy, 1.1 * mmToPt, 1.1 * mmToPt)
      ..fillPath();
  }

  PdfColor _toPdfColor(m.Color c) => PdfColor.fromInt(c.value);
}
