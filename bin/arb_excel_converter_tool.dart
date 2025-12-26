import 'dart:convert';
import 'dart:io';

import 'package:args/args.dart';
import 'package:excel/excel.dart';

void main(List<String> arguments) async {
  final parser = ArgParser(usageLineLength: 100);

  // 1. Define Export Command
  final exportParser = parser.addCommand('export');
  exportParser.addFlag('help',
      abbr: 'h', negatable: false, help: 'Show export usage.');
  _addExportFlags(exportParser);

  // 2. Define Import Command
  final importParser = parser.addCommand('import');
  importParser.addFlag('help',
      abbr: 'h', negatable: false, help: 'Show import usage.');
  _addImportFlags(importParser);

  // 3. Global Help Flag (for "arb_tool -h")
  parser.addFlag('help',
      abbr: 'h', negatable: false, help: 'Show this help menu.');

  try {
    final results = parser.parse(arguments);

    // Case A: Global help requested OR no command provided
    if (results['help'] == true || results.command == null) {
      _printUsage(parser, results.command?.name);
      return;
    }

    final cmd = results.command!;

    // Case B: Help requested within a subcommand (e.g., "arb_tool export -h")
    // We check if the flag was actually parsed for the specific subcommand
    if (cmd.options.contains('help') && cmd['help'] == true) {
      _printUsage(parser, cmd.name);
      return;
    }

    // Case C: Run the actual logic
    if (cmd.name == 'export') {
      await handleExport(cmd);
    } else if (cmd.name == 'import') {
      await handleImport(cmd);
    }
  } on ArgParserException catch (e) {
    // This catches unknown flags or formatting errors specifically from ArgParser
    print('❌ Error: ${e.message}');
    print('💡 Try "arb_tool --help" for more information.');
    exit(1);
  } catch (e) {
    // This catches unexpected logic errors
    print('❌ Unexpected Error: $e');
    exit(1);
  }
}

/// --- FLAG DEFINITIONS ---
/// We keep these simple and handle defaults in the logic to avoid library conflicts.

void _addExportFlags(ArgParser p) {
  p.addOption('input', abbr: 'i', help: 'Input ARB file path');
  p.addOption('output', abbr: 'o', help: 'Output Excel file path');
}

void _addImportFlags(ArgParser p) {
  p.addOption('input',
      abbr: 'i',
      help: 'Input Excel file path',
      defaultsTo: 'localization_export.xlsx');
  p.addOption('output',
      abbr: 'o',
      help: 'Output ARB file path',
      defaultsTo: 'lib/l10n/app_en.arb');
}

/// --- EXPORT LOGIC ---
Future<void> handleExport(ArgResults args) async {
  // Manual default handling
  final inputPath = args['input'] ?? 'lib/l10n/app_en.arb';
  final outputPath = args['output'] ?? 'localization_export.xlsx';

  final arbFile = File(inputPath);
  if (!await arbFile.exists()) {
    print('❌ Error: ARB file not found at: $inputPath');
    return;
  }

  print('⏳ Exporting $inputPath to Excel...');

  try {
    final content = await arbFile.readAsString(encoding: utf8);
    final Map<String, dynamic> data = json.decode(content);

    final excel = Excel.createExcel();
    excel.delete('Sheet1');

    final sheet = excel['Localizations'];

    // Header Row
    sheet.insertRowIterables([
      TextCellValue('Key'),
      TextCellValue('Value'),
      TextCellValue('Description'),
    ], 0);

    int rowIndex = 1;

    data.forEach((key, value) {
      if (key.startsWith('@')) return;
      final desc =
          (data['@$key'] is Map) ? (data['@$key']['description'] ?? '') : '';

      sheet.insertRowIterables([
        TextCellValue(key),
        TextCellValue(value.toString()),
        TextCellValue(desc),
      ], rowIndex++);
    });

    final bytes = excel.save();
    if (bytes != null) {
      await File(outputPath).writeAsBytes(bytes);
      print('✅ Export Successful: $outputPath');
    }
  } catch (e) {
    print('❌ Export failed: $e');
  }
}

/// --- IMPORT LOGIC ---
Future<void> handleImport(ArgResults args) async {
  // 1. Give it a default value so it doesn't return null
  final inputPath = args['input'] ?? 'localization_export.xlsx';
  final outputPath = args['output'] ?? 'lib/l10n/app_en.arb';

  // 2. We no longer need the "if (inputPath == null)" check!

  final excelFile = File(inputPath);
  if (!await excelFile.exists()) {
    print('❌ Error: Excel file not found at: $inputPath');
    print('💡 Hint: Run "arb_tool export" first to create this file.');
    return;
  }

  print('⏳ Importing $inputPath to ARB...');

  try {
    final bytes = await excelFile.readAsBytes();
    final excel = Excel.decodeBytes(bytes);

    final sheetName = excel.tables.keys.first;
    final sheet = excel.tables[sheetName]!;
    final Map<String, dynamic> arbResult = {};

    for (int i = 1; i < sheet.maxRows; i++) {
      final row = sheet.rows[i];
      if (row.isEmpty || row[0] == null) continue;

      final keyCell = row[0]?.value;
      if (keyCell == null) continue;

      final key = keyCell.toString().trim();
      if (key.isEmpty) continue;

      final val = row.length > 1 ? (row[1]?.value?.toString() ?? '') : '';
      final desc = row.length > 2 ? (row[2]?.value?.toString() ?? '') : '';

      arbResult[key] = val;
      if (desc.isNotEmpty) {
        arbResult['@$key'] = {'description': desc};
      }
    }

    const encoder = JsonEncoder.withIndent('  ');
    await File(outputPath).writeAsString(encoder.convert(arbResult));
    print('✅ Import Successful: $outputPath');
  } catch (e) {
    print('❌ Import failed: $e');
  }
}

void _printUsage(ArgParser parser, [String? commandName]) {
  const String version = '1.1.0';
  print('\n✨ ARB Excel Converter Tool v$version');
  print('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');

  if (commandName == null) {
    // --- GLOBAL HELP ---
    print('📂 Usage: arb_tool <command> [arguments]');

    print('\n🚀 AVAILABLE COMMANDS:');
    print('  export      📤 Convert .arb files to Excel spreadsheets');
    print('  import      📥 Convert .xlsx spreadsheets back to .arb');

    print('\n⚙️  GLOBAL FLAGS:');
    print(parser.usage);

    print('\n📖 USAGE EXAMPLES:');
    print('  # Quick Start (Uses default lib/l10n/app_en.arb)');
    print('  arb_tool export');
    print('  arb_tool import');

    print('\n  # Working with Specific Languages');
    print('  arb_tool export -i lib/l10n/app_es.arb -o spanish_review.xlsx');
    print('  arb_tool import -i translations_fr.xlsx -o lib/l10n/app_fr.arb');

    print('\n  # Custom Folders');
    print('  arb_tool export -o ./exports/marketing_strings.xlsx');

    print('\n━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');
    print(
        '💡 TIP: Run "arb_tool <command> --help" for detailed flag descriptions.');
  } else {
    // --- SUB-COMMAND HELP ---
    final isExport = commandName == 'export';

    print('📦 Command: ${commandName.toUpperCase()}');
    print(
        'Description: ${isExport ? "Extract strings from ARB to Excel." : "Merge Excel rows back into ARB."}');

    print('\n🔧 AVAILABLE OPTIONS:');
    // Using a bit of padding to make the flags look clean
    print(parser.commands[commandName]!.usage);

    print('\n📝 DETAILED EXAMPLES:');
    if (isExport) {
      print('  arb_tool export');
      print('  arb_tool export -i lib/l10n/intl_en.arb -o workspace.xlsx');
    } else {
      print('  arb_tool import');
      print('  arb_tool import -i translated_data.xlsx -o lib/l10n/app_de.arb');
    }
  }
  print('');
}
