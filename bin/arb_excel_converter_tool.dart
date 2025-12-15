// convert.dart file contents (full script provided earlier):
import 'dart:convert';
import 'dart:io';
import 'package:excel/excel.dart';
import 'package:path/path.dart' as p;
import 'package:args/args.dart';

final parser = ArgParser()
  ..addOption(
    'input',
    abbr: 'i',
    mandatory: true,
    help: 'Path to the input ARB file (e.g., app_en.arb)',
  )
  ..addOption(
    'output',
    abbr: 'o',
    defaultsTo: 'localization_export.xlsx',
    help: 'Name/Path for the output Excel file (e.g., translations.xlsx)',
  );

void main(List<String> arguments) async {
  try {
    final results = parser.parse(arguments);

    final String inputPath = results['input'] as String;
    final String outputPath = results['output'] as String;

    final arbFile = File(inputPath);
    if (!await arbFile.exists()) {
      print('Error: ARB file not found at: $inputPath');
      exit(1);
    }

    final String arbContent = await arbFile.readAsString();
    final Map<String, dynamic> arbData = json.decode(arbContent);

    final excel = Excel.createExcel();
    final sheet = excel['Localizations'];

    sheet.insertRowIterables(['Key', 'Value', 'Description'], 0);
    int rowIndex = 1;

    for (final key in arbData.keys) {
      if (key.startsWith('@@') || key.startsWith('@')) continue;

      final value = arbData[key];
      final metadataKey = '@$key';
      final description = arbData[metadataKey]?['description'] ?? '';

      sheet.insertRowIterables([key, value, description], rowIndex);
      rowIndex++;
    }

    final outputBytes = excel.save(fileName: p.basename(outputPath));
    if (outputBytes == null) {
      throw Exception('Failed to encode Excel file.');
    }

    final outputFile = File(outputPath);
    await outputFile.writeAsBytes(outputBytes);

    print('✅ SUCCESS: ARB file converted to Excel!');
    print('   Input: $inputPath');
    print('   Output: ${outputFile.absolute.path}');

  } on FormatException catch (e) {
    print('Error: ${e.message}');
    print('Usage: dart convert.dart ${parser.usage}');
    exit(1);
  } catch (e) {
    print('An unexpected error occurred: $e');
    exit(1);
  }
}