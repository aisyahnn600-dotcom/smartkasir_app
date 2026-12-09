import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/transaksi.dart';

class ThermalReceiptHelper {
  static final NumberFormat _currency = NumberFormat.currency(
    locale: 'id_ID',
    symbol: 'Rp ',
    decimalDigits: 0,
  );

  static Widget buildProductImage(
    String gambarUrl, {
    double? height,
    double? width,
    BoxFit fit = BoxFit.cover,
  }) {
    final fallbackBox = Container(
      height: height,
      width: width,
      color: Colors.grey.shade200,
      alignment: Alignment.center,
      child: const Icon(
        Icons.inventory_2_outlined,
        size: 36,
        color: Colors.grey,
      ),
    );

    if (gambarUrl.trim().isEmpty) return fallbackBox;

    if (gambarUrl.startsWith('data:image')) {
      try {
        final commaIndex = gambarUrl.indexOf(',');
        final payload = commaIndex != -1
            ? gambarUrl.substring(commaIndex + 1)
            : gambarUrl;
        return Image.memory(
          base64Decode(payload),
          height: height,
          width: width,
          fit: fit,
          errorBuilder: (_, _, _) => fallbackBox,
        );
      } catch (_) {
        return fallbackBox;
      }
    }

    return Image.network(
      gambarUrl,
      height: height,
      width: width,
      fit: fit,
      errorBuilder: (_, _, _) => fallbackBox,
    );
  }

  static Future<Map<String, String>> loadProfilToko() async {
    final prefs = await SharedPreferences.getInstance();
    return {
      'nama_toko': prefs.getString('nama_toko') ?? 'SmartKasir Poliban',
      'alamat_toko':
          prefs.getString('alamat_toko') ??
          'Jl. Brigjend H. Hasan Basry, Banjarmasin',
      'no_wa': prefs.getString('no_wa') ?? '081234567890',
      'footer_struk':
          prefs.getString('footer_struk') ??
          'Terima Kasih Atas Kunjungan Anda!',
    };
  }

  static String _center32(String text) {
    final clean = text.trim();
    if (clean.length >= 32) return clean.substring(0, 32);
    final left = (32 - clean.length) ~/ 2;
    return '${' ' * left}$clean${' ' * (32 - left - clean.length)}';
  }

  static String _leftRight32(String left, String right) {
    final maxLeft = 32 - right.length - 1;
    final safeLeft = left.length > maxLeft
        ? left.substring(0, maxLeft)
        : left;
    final spaces = 32 - safeLeft.length - right.length;
    return '$safeLeft${' ' * (spaces > 0 ? spaces : 1)}$right';
  }

  static String generateThermalText58mm({
    required Transaksi transaksi,
    required List<DetailTransaksi> details,
    required Map<String, String> profilToko,
  }) {
    final output = StringBuffer();
    final namaToko = profilToko['nama_toko'] ?? 'SmartKasir Poliban';
    final alamatToko =
        profilToko['alamat_toko'] ?? 'Jl. Brigjend H. Hasan Basry';
    final noWa = profilToko['no_wa'] ?? '081234567890';
    final footer = profilToko['footer_struk'] ?? 'Terima Kasih!';

    String tanggal = transaksi.tanggalTransaksi;
    try {
      tanggal = DateFormat(
        'dd/MM/yyyy HH:mm',
      ).format(DateTime.parse(transaksi.tanggalTransaksi));
    } catch (_) {}

    output.writeln('================================');
    output.writeln(_center32(namaToko.toUpperCase()));
    output.writeln(_center32(alamatToko));
    output.writeln(_center32('WA: $noWa'));
    output.writeln('================================');
    output.writeln(_leftRight32('No Faktur:', transaksi.nomorFaktur));
    output.writeln(_leftRight32('Tanggal:', tanggal));
    output.writeln(_leftRight32('Kasir:', transaksi.namaKaryawan ?? 'Kasir'));
    output.writeln(
      _leftRight32(
        'Pelanggan:',
        transaksi.namaPelanggan ?? 'Pelanggan Umum',
      ),
    );
    output.writeln(_leftRight32('Metode:', transaksi.metodePembayaran));
    output.writeln('--------------------------------');

    for (final item in details) {
      output.writeln(
        item.namaProduk.length > 32
            ? item.namaProduk.substring(0, 32)
            : item.namaProduk,
      );
      final qtyHarga =
          '  ${item.jumlahQty} x ${_currency.format(item.hargaSatuan)}';
      output.writeln(
        _leftRight32(qtyHarga, _currency.format(item.subtotal)),
      );
    }

    output.writeln('--------------------------------');
    output.writeln(_leftRight32('Total Item:', '${transaksi.totalItem} Pcs'));
    output.writeln(
      _leftRight32('TOTAL TAGIHAN:', _currency.format(transaksi.totalBelanja)),
    );
    output.writeln(
      _leftRight32('TUNAI/BAYAR:', _currency.format(transaksi.nominalBayar)),
    );
    output.writeln(
      _leftRight32(
        'KEMBALIAN:',
        _currency.format(transaksi.nominalKembali),
      ),
    );
    output.writeln('================================');
    output.writeln(_center32(footer));
    output.writeln(_center32('*** LUNAS & SAH ***'));
    return output.toString();
  }

  static String generateCsvReport(List<Transaksi> listTransaksi) {
    final output = StringBuffer();
    output.writeln(
      'Nomor Faktur,Tanggal Transaksi,Kasir,Pelanggan,Metode Pembayaran,'
      'Total Item,Total Belanja (Rp),Nominal Bayar (Rp),Kembalian (Rp)',
    );
    for (final trx in listTransaksi) {
      final kasir = (trx.namaKaryawan ?? 'Ahmad Kasir').replaceAll(',', ' ');
      final pelanggan =
          (trx.namaPelanggan ?? 'Pelanggan Umum').replaceAll(',', ' ');
      output.writeln(
        '${trx.nomorFaktur},${trx.tanggalTransaksi},$kasir,$pelanggan,'
        '${trx.metodePembayaran},${trx.totalItem},'
        '${trx.totalBelanja.toInt()},${trx.nominalBayar.toInt()},'
        '${trx.nominalKembali.toInt()}',
      );
    }
    return output.toString();
  }

  static Future<void> showThermalPreviewDialog(
    BuildContext context, {
    required Transaksi transaksi,
    required List<DetailTransaksi> details,
  }) async {
    final profilToko = await loadProfilToko();
    final receipt = generateThermalText58mm(
      transaksi: transaksi,
      details: details,
      profilToko: profilToko,
    );
    if (!context.mounted) return;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: const Color(0xFFF8FAFC),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Row(
          children: [
            Icon(Icons.print_outlined, color: Color(0xFF1E3A8A)),
            SizedBox(width: 8),
            Expanded(
              child: Text(
                'Struk Thermal 58mm (ESC/POS)',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1E3A8A),
                ),
              ),
            ),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.grey.shade300),
                ),
                child: SelectableText(
                  receipt,
                  style: const TextStyle(
                    fontFamily: 'Courier',
                    fontSize: 11.5,
                    height: 1.35,
                    color: Color(0xFF0F172A),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'Format monospaced 32-kolom standar printer Thermal 58mm.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 11, color: Colors.grey),
              ),
            ],
          ),
        ),
        actions: [
          TextButton.icon(
            icon: const Icon(Icons.copy, size: 16),
            label: const Text('Salin'),
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: receipt));
              if (!dialogContext.mounted) return;
              ScaffoldMessenger.of(dialogContext).showSnackBar(
                const SnackBar(
                  content: Text('Teks struk berhasil disalin!'),
                  backgroundColor: Color(0xFF1E3A8A),
                ),
              );
            },
          ),
          TextButton.icon(
            icon: const Icon(
              Icons.chat_outlined,
              size: 16,
              color: Colors.green,
            ),
            label: const Text(
              'Kirim WA',
              style: TextStyle(
                color: Colors.green,
                fontWeight: FontWeight.bold,
              ),
            ),
            onPressed: () async {
              final encoded = Uri.encodeComponent('```\n$receipt\n```');
              await launchUrl(
                Uri.parse('https://wa.me/?text=$encoded'),
                mode: LaunchMode.externalApplication,
              );
            },
          ),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF1E3A8A),
              foregroundColor: Colors.white,
            ),
            icon: const Icon(Icons.bluetooth_connected, size: 16),
            label: const Text('Cetak 58mm'),
            onPressed: () {
              Navigator.pop(dialogContext);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    'Mengirim struk ${transaksi.nomorFaktur} ke printer 58mm...',
                  ),
                  backgroundColor: Colors.green.shade700,
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  static Future<void> showCsvExportDialog(
    BuildContext context, {
    required List<Transaksi> listTransaksi,
  }) async {
    final csvData = generateCsvReport(listTransaksi);
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Row(
          children: [
            Icon(Icons.table_view, color: Color(0xFF1E3A8A)),
            SizedBox(width: 8),
            Expanded(
              child: Text(
                'Ekspor Rekap Penjualan (CSV)',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1E3A8A),
                ),
              ),
            ),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Total ${listTransaksi.length} faktur siap diekspor:',
                style: const TextStyle(fontSize: 12),
              ),
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFF0F172A),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: SelectableText(
                  csvData,
                  style: const TextStyle(
                    fontFamily: 'Courier',
                    fontSize: 10.5,
                    color: Color(0xFF38BDF8),
                  ),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Tutup'),
          ),
          TextButton.icon(
            icon: const Icon(Icons.share, size: 16, color: Colors.green),
            label: const Text(
              'Kirim WA Owner',
              style: TextStyle(
                color: Colors.green,
                fontWeight: FontWeight.bold,
              ),
            ),
            onPressed: () async {
              final encoded = Uri.encodeComponent(
                'Rekap Penjualan CSV SmartKasir:\n\n$csvData',
              );
              await launchUrl(
                Uri.parse('https://wa.me/?text=$encoded'),
                mode: LaunchMode.externalApplication,
              );
            },
          ),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF1E3A8A),
              foregroundColor: Colors.white,
            ),
            icon: const Icon(Icons.copy, size: 16),
            label: const Text('Salin CSV'),
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: csvData));
              if (!dialogContext.mounted) return;
              Navigator.pop(dialogContext);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text(
                    'Data CSV berhasil disalin! Tempelkan ke Excel atau Sheets.',
                  ),
                  backgroundColor: Color(0xFF1E3A8A),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}
