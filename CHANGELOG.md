# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/), and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## 1.0.2 - 2025-12-16

* **Fix**: Resolved "Unsupported operation: Cannot remove from an unmodifiable list" crash during Excel sheet creation.
* **Stability**: Improved Excel saving logic for better compatibility across different OS environments.

## 1.0.1 - 2025-12-16

* **Feature**: Added a default input path (`lib/l10n/app_en.arb`) for easier use.
* **Feature**: Added a `--help` (-h) flag for in-terminal instructions.
* **Fix**: Removed the "mandatory input" requirement that caused crashes.
* **Improvement**: Added descriptive error messages for missing files.
* **Docs**: Updated README with usage examples and an arguments table.

## 1.0.0 - 2025-12-15

### Added

* Initial public release of the ARB to Excel Converter Tool.
* Added core functionality to read `.arb` files and extract keys, values, and descriptions.
* Implemented command-line arguments for specifying input (`-i`) and output (`-o`) files.
* Created `arb_export` executable to simplify running the tool globally.