import 'dart:io';

import 'package:excel/excel.dart' as excel;
import 'package:exim_raw/services/excel_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Excel parser tashlab ketilgan qatorlarni qaytaradi', () async {
    final dir = Directory.systemTemp.createTempSync('exim_order_xlsx_');
    final file = File('${dir.path}${Platform.pathSeparator}order.xlsx');
    try {
      final book = excel.Excel.createExcel();
      final sheet = book['Заказ Eclair-order'];
      sheet.appendRow([
        excel.TextCellValue('№'),
        excel.TextCellValue('Продукция / Products'),
        excel.TextCellValue(''),
        excel.TextCellValue('Штрих код'),
        excel.TextCellValue('К-во шт.в ящ.'),
        excel.TextCellValue('Всего штук'),
      ]);
      sheet.appendRow([
        excel.TextCellValue('1'),
        excel.TextCellValue('Product A'),
        excel.TextCellValue(''),
        excel.TextCellValue('4780023323602'),
        excel.TextCellValue('12'),
        excel.TextCellValue('24'),
      ]);
      sheet.appendRow([
        excel.TextCellValue('2'),
        excel.TextCellValue('Product B'),
        excel.TextCellValue(''),
        excel.TextCellValue('123'),
        excel.TextCellValue('1'),
        excel.TextCellValue('1'),
      ]);
      sheet.appendRow([
        excel.TextCellValue('3'),
        excel.TextCellValue('Product A dup'),
        excel.TextCellValue(''),
        excel.TextCellValue('4780023323602'),
        excel.TextCellValue('12'),
        excel.TextCellValue('24'),
      ]);
      sheet.appendRow([
        excel.TextCellValue(''),
        excel.TextCellValue('Окрашивание волос'),
      ]);
      final bytes = book.encode();
      expect(bytes, isNotNull);
      file.writeAsBytesSync(bytes!);

      final result = await ExcelService.readOrderLinesDetailed(file);
      expect(result.lines.length, 1);
      expect(result.lines.single.barcode, '4780023323602');
      expect(result.lines.single.name, 'Product A');
      expect(result.lines.single.quantity, 24);
      expect(result.skippedRows, [3, 4]);
    } finally {
      if (dir.existsSync()) dir.deleteSync(recursive: true);
    }
  });

  test('CSV parser tashlab ketilgan qatorlarni qaytaradi', () async {
    final dir = Directory.systemTemp.createTempSync('exim_order_csv_');
    final file = File('${dir.path}${Platform.pathSeparator}order.csv');
    try {
      file.writeAsStringSync([
        '№,Продукция / Products,,Штрих код,К-во шт.в ящ.,Всего штук',
        '1,Product A,,4780023323602,12,24',
        '2,Product B,,123,1,1',
        '3,Product A dup,,4780023323602,12,24',
        ',Окрашивание волос',
      ].join('\r\n'));

      final result = await ExcelService.readOrderLinesDetailed(file);
      expect(result.lines.length, 1);
      expect(result.lines.single.barcode, '4780023323602');
      expect(result.lines.single.name, 'Product A');
      expect(result.lines.single.quantity, 24);
      expect(result.skippedRows, [3, 4]);
    } finally {
      if (dir.existsSync()) dir.deleteSync(recursive: true);
    }
  });
}
