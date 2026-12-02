import 'dart:typed_data';
import 'package:excel/excel.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import '../models.dart';
import 'formatters.dart';

class ExportUtils {
  static Future<void> exportExcel({
    required String fileName,
    required List<String> headers,
    required List<List<dynamic>> rows,
  }) async {
    final excel = Excel.createExcel();
    final sheet = excel['Sheet1'];
    sheet.appendRow(headers.map((h) => TextCellValue(h)).toList());
    for (final row in rows) {
      sheet.appendRow(row
          .map((c) => c is int ? IntCellValue(c) : TextCellValue(c.toString()))
          .toList());
    }
    final bytes = excel.encode();
    if (bytes == null) return;
    // Kompatibel penuh di Android (Share Sheet) & Web (Auto Download)
    await Printing.sharePdf(bytes: Uint8List.fromList(bytes), filename: fileName);
  }

  static Future<void> exportKatalogExcel(List<Item> items) => exportExcel(
        fileName: 'Laporan_Katalog.xlsx',
        headers: ['Kode', 'Nama', 'Kategori', 'Jumlah', 'Satuan', 'Kondisi', 'Status', 'Lokasi'],
        rows: items
            .map((i) => [
                  i.kodeBarang, i.namaBarang, i.kategori, i.jumlah, i.satuan,
                  i.kondisi, i.stokTersedia <= 0 ? 'Dipinjam / Kosong' : 'Tersedia', i.lokasi
                ])
            .toList(),
      );

  static Future<void> exportLoansExcel(List<Loan> loans, List<Item> items) => exportExcel(
        fileName: 'Laporan_Peminjaman.xlsx',
        headers: ['Alat', 'Peminjam', 'Waktu Pinjam', 'Batas Kembali', 'Kegiatan', 'Jaminan', 'Minus Awal'],
        rows: loans.map((l) {
          final it = items.where((i) => i.id == l.itemId).firstOrNull;
          return [
            it != null ? '${it.kodeBarang} - ${it.namaBarang}' : 'ID ${l.itemId}',
            l.namaPeminjam,
            formatDateTime(l.tglPinjam),
            l.tglKembaliRencana != null ? formatDateTime(l.tglKembaliRencana) : '-',
            l.kegiatan,
            l.jaminanSekret,
            l.minusAwal
          ];
        }).toList(),
      );

  static Future<void> exportMaintenanceExcel(List<MaintenanceLog> logs, List<Item> items) => exportExcel(
        fileName: 'Laporan_Maintenance.xlsx',
        headers: ['Waktu', 'Nama Alat', 'Tindakan', 'Biaya', 'Petugas'],
        rows: logs.map((m) {
          final it = items.where((i) => i.id == m.itemId).firstOrNull;
          return [
            formatDateTime(m.tglMaintenance),
            it != null ? '${it.kodeBarang} - ${it.namaBarang}' : 'ID ${m.itemId}',
            m.kegiatanMaintenance,
            m.biaya,
            m.petugas
          ];
        }).toList(),
      );

  static Future<void> _exportPdf({
    required String title,
    required List<String> headers,
    required List<List<String>> rows,
  }) async {
    final doc = pw.Document();
    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        build: (ctx) => [
          pw.Header(level: 0, child: pw.Text(title, style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold))),
          pw.SizedBox(height: 8),
          pw.TableHelper.fromTextArray(
            headers: headers,
            data: rows,
            headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold, color: PdfColors.white, fontSize: 9),
            headerDecoration: const pw.BoxDecoration(color: PdfColor.fromInt(0xFF991B1B)),
            cellStyle: const pw.TextStyle(fontSize: 8),
            cellPadding: const pw.EdgeInsets.all(4),
            border: pw.TableBorder.all(color: PdfColors.grey300),
          ),
        ],
      ),
    );
    await Printing.layoutPdf(onLayout: (f) => doc.save());
  }

  static Future<void> exportKatalogPdf(List<Item> items) => _exportPdf(
        title: 'Laporan Logistik - KATALOG ALAT',
        headers: ['Kode', 'Nama', 'Kategori', 'Jumlah', 'Status', 'Kondisi'],
        rows: items
            .map((i) => [
                  i.kodeBarang, i.namaBarang, i.kategori, '${i.jumlah} ${i.satuan}',
                  i.stokTersedia <= 0 ? 'Dipinjam / Kosong' : 'Tersedia', i.kondisi
                ])
            .toList(),
      );

  static Future<void> exportLoansPdf(List<Loan> loans, List<Item> items) => _exportPdf(
        title: 'Laporan Logistik - PEMINJAMAN ALAT',
        headers: ['Alat', 'Peminjam', 'Waktu Pinjam', 'Batas Kembali', 'Kegiatan', 'Jaminan'],
        rows: loans.map((l) {
          final it = items.where((i) => i.id == l.itemId).firstOrNull;
          return [
            it != null ? '${it.kodeBarang} - ${it.namaBarang}' : 'ID ${l.itemId}',
            l.namaPeminjam,
            formatDateTime(l.tglPinjam),
            l.tglKembaliRencana != null ? formatDateTime(l.tglKembaliRencana) : '-',
            l.kegiatan,
            l.jaminanSekret
          ];
        }).toList(),
      );

  static Future<void> exportMaintenancePdf(List<MaintenanceLog> logs, List<Item> items) => _exportPdf(
        title: 'Laporan Logistik - RIWAYAT PERBAIKAN',
        headers: ['Waktu', 'Nama Alat', 'Tindakan', 'Biaya', 'Petugas'],
        rows: logs.map((m) {
          final it = items.where((i) => i.id == m.itemId).firstOrNull;
          return [
            formatDateTime(m.tglMaintenance),
            it != null ? '${it.kodeBarang} - ${it.namaBarang}' : 'ID ${m.itemId}',
            m.kegiatanMaintenance,
            formatRupiah(m.biaya),
            m.petugas
          ];
        }).toList(),
      );
}