import 'dart:convert';
import 'dart:io';
import 'package:excel/excel.dart';
import 'package:args/args.dart';

void main(List<String> arguments) async {
  final parser = ArgParser()
    ..addOption(
      'input',
      abbr: 'i',
      defaultsTo: 'lib/l10n/app_en.arb',
      help: 'Path to the input ARB file.',
    )
    ..addOption(
      'output',
      abbr: 'o',
      defaultsTo: 'localization_export.xlsx',
      help: 'Name/Path for the output Excel file.',
    )
    ..addFlag(
      'help',
      abbr: 'h',
      negatable: false,
      help: 'Show usage information.',
    );

  try {
    final results = parser.parse(arguments);

    // 1. Check if user asked for help
    if (results['help']) {
      print('\n🚀 ARB to Excel Converter Tool');
      print('Usage: arb_export [arguments]\n');
      print(parser.usage);
      return;
    }

    final String inputPath = results['input'] as String;
    final String outputPath = results['output'] as String;

    // 2. Validate input file existence
    final arbFile = File(inputPath);
    if (!await arbFile.exists()) {
      print('\n❌ Error: ARB file not found at: $inputPath');
      print(
          'Make sure you are running this from your project root or specify the path using:');
      print('arb_export --input your/path/here.arb\n');
      exit(1);
    }

    print('⏳ Converting: $inputPath...');

    final String arbContent = await arbFile.readAsString();
    final Map<String, dynamic> arbData = json.decode(arbContent);

    final excel = Excel.createExcel();

    // FIX: Instead of renaming the default sheet (which causes the 'unmodifiable list' error),
    // we access our desired sheet directly.
    final sheetName = 'Localizations';
    final sheet = excel[sheetName];

    // 3. Add Header Row
    sheet.insertRowIterables(['Key', 'Value', 'Description'], 0);
    int rowIndex = 1;

    // 4. Parse ARB data
    for (final key in arbData.keys) {
      // Skip metadata keys themselves (they start with @)
      if (key.startsWith('@@') || key.startsWith('@')) continue;

      final value = arbData[key];
      final metadataKey = '@$key';

      // Extract description from metadata if it exists
      String description = '';
      if (arbData.containsKey(metadataKey) && arbData[metadataKey] is Map) {
        description = arbData[metadataKey]['description'] ?? '';
      }

      sheet.insertRowIterables([key, value.toString(), description], rowIndex);
      rowIndex++;
    }

    // 5. Save the file
    // Note: If you use the latest 'excel' package, you might need to remove 'fileName'
    // and just use excel.save() as it returns the bytes.
    final outputBytes = excel.save();

    if (outputBytes == null) {
      throw Exception('Failed to encode Excel file.');
    }

    final outputFile = File(outputPath);
    await outputFile.writeAsBytes(outputBytes);

    print('\n✅ SUCCESS: File converted!');
    print('📂 Output: ${outputFile.absolute.path}\n');
  } on FormatException catch (e) {
    print('\n❌ Argument Error: ${e.message}');
    print('Usage: arb_export [arguments]\n${parser.usage}');
    exit(1);
  } catch (e) {
    print('\n❌ An unexpected error occurred: $e');
    exit(1);
  }
}