import 'dart:convert';
import 'dart:io';

/// Syncs Microsoft Calculator's `src/CalcManager` into `src/calc_manager`,
/// applies local cross-platform & engine patches, and updates version metadata.
///
/// Usage:
///   dart tool/sync_calc_manager.dart [--source ../ms_calculator]
///   dart tool/sync_calc_manager.dart --check [--source ../ms_calculator]
///   dart tool/sync_calc_manager.dart --regen-patch [--source ../ms_calculator]
void main(List<String> args) async {
  var sourcePath = '../ms_calculator';
  var checkOnly = false;
  var regenPatch = false;

  for (var i = 0; i < args.length; i++) {
    switch (args[i]) {
      case '--source':
      case '-s':
        if (i + 1 >= args.length) {
          stderr.writeln('Error: --source requires a path argument.');
          exit(2);
        }
        sourcePath = args[++i];
      case '--check':
        checkOnly = true;
      case '--regen-patch':
        regenPatch = true;
      case '--help':
      case '-h':
        _printUsage();
        return;
      default:
        stderr.writeln('Unknown argument: ${args[i]}');
        _printUsage();
        exit(2);
    }
  }

  final repoRoot = Directory.current;
  final sourceDir = Directory(sourcePath).absolute;
  final sourceCalcManager = Directory('${sourceDir.path}/src/CalcManager');
  final targetCalcManager = Directory('${repoRoot.path}/src/calc_manager');
  final patchFile = File('${repoRoot.path}/tool/patches/calc_manager.patch');
  final versionFile = File('${repoRoot.path}/ms_calculator_version.json');
  final dartVersionFile = File('${repoRoot.path}/lib/src/engine_version.dart');

  if (!sourceCalcManager.existsSync()) {
    stderr.writeln(
      'Error: CalcManager directory not found at ${sourceCalcManager.path}',
    );
    exit(1);
  }

  if (regenPatch) {
    _regeneratePatch(sourceCalcManager, targetCalcManager, patchFile);
    return;
  }

  final metadata = _readGitMetadata(sourceDir);

  if (checkOnly) {
    _checkVersion(versionFile, metadata);
    return;
  }

  stdout.writeln('Syncing CalcManager from ${sourceDir.path}...');
  stdout.writeln(
    '  HEAD: ${metadata['shortCommit']} (${metadata['commitDate']})',
  );
  stdout.writeln(
    '  CalcManager last commit: ${metadata['calcManagerLastCommitShort']} '
    '(${metadata['calcManagerLastCommitDate']})',
  );

  // 1. Clean and copy upstream CalcManager files
  if (targetCalcManager.existsSync()) {
    targetCalcManager.deleteSync(recursive: true);
  }
  targetCalcManager.createSync(recursive: true);

  const excludedFiles = {
    'CalcManager.vcxproj',
    'CalcManager.vcxproj.filters',
    'ratpak.natvis',
  };

  _copyDirectory(sourceCalcManager, targetCalcManager, excludedFiles);

  for (final legalFile in const ['LICENSE', 'NOTICE.txt']) {
    final src = File('${sourceDir.path}/$legalFile');
    if (src.existsSync()) {
      src.copySync('${targetCalcManager.path}/$legalFile');
    }
  }

  // 2. Apply local patches
  if (patchFile.existsSync() && patchFile.readAsStringSync().trim().isNotEmpty) {
    stdout.writeln('Applying patches from ${patchFile.path}...');
    final applyResult = Process.runSync(
      'git',
      [
        'apply',
        '--ignore-space-change',
        '--ignore-whitespace',
        '--directory=src/calc_manager',
        patchFile.path,
      ],
      workingDirectory: repoRoot.path,
    );
    if (applyResult.exitCode != 0) {
      stderr.writeln('Error applying patch:');
      stderr.writeln(applyResult.stderr);
      stderr.writeln(
        'Resolve conflicts manually in src/calc_manager, then run '
        '`dart run tool/sync_calc_manager.dart --regen-patch`.',
      );
      exit(1);
    }
  }

  // 3. Preserve existing patch descriptions if present
  List<String> patchDescriptions = const [
    'Cross-platform pch.h: guard Windows-only <intsafe.h> and <winerror.h> with _WIN32 && _MSC_VER, use winerror_cross_platform.h on other platforms',
    'Cross-platform UnitConverter: use standard C++ <future> / std::future instead of MSVC-only <ppltasks.h> / concurrency::task',
    'Expose GetCurrentNumWidth(), GetCurrentRadix(), GetCarryBit(), and SetCarryBit() on CCalcEngine and CalculatorManager',
    'Fix GCC/Clang warnings: CalcEngine::GetString(int) dangling temp & safe find(), std::move in calc.cpp, explicit AngleType::Radians in trans.cpp',
  ];
  if (versionFile.existsSync()) {
    try {
      final existing =
          jsonDecode(versionFile.readAsStringSync()) as Map<String, dynamic>;
      if (existing['patches'] is List) {
        patchDescriptions = List<String>.from(existing['patches'] as List);
      }
    } catch (_) {}
  }

  // 4. Write ms_calculator_version.json
  final versionData = <String, dynamic>{
    'repository': metadata['repository'],
    'branch': metadata['branch'],
    'commit': metadata['commit'],
    'shortCommit': metadata['shortCommit'],
    'commitDate': metadata['commitDate'],
    'commitSubject': metadata['commitSubject'],
    'calcManagerLastCommit': metadata['calcManagerLastCommit'],
    'calcManagerLastCommitShort': metadata['calcManagerLastCommitShort'],
    'calcManagerLastCommitDate': metadata['calcManagerLastCommitDate'],
    'calcManagerLastCommitSubject': metadata['calcManagerLastCommitSubject'],
    'sourceSubdir': 'src/CalcManager',
    'targetSubdir': 'src/calc_manager',
    'syncedAt': DateTime.now().toIso8601String(),
    'patchFile': 'tool/patches/calc_manager.patch',
    'patches': patchDescriptions,
  };
  const encoder = JsonEncoder.withIndent('  ');
  versionFile.writeAsStringSync('${encoder.convert(versionData)}\n');

  // 5. Write lib/src/engine_version.dart
  dartVersionFile.writeAsStringSync('''
// GENERATED FILE — DO NOT EDIT.
// Run: dart tool/sync_calc_manager.dart

/// Upstream Microsoft Calculator engine version metadata.
abstract final class MsCalculatorVersion {
  static const String repository = '${_escapeDart(metadata['repository']!)}';
  static const String branch = '${_escapeDart(metadata['branch']!)}';
  static const String commit = '${_escapeDart(metadata['commit']!)}';
  static const String shortCommit = '${_escapeDart(metadata['shortCommit']!)}';
  static const String commitDate = '${_escapeDart(metadata['commitDate']!)}';
  static const String calcManagerLastCommit =
      '${_escapeDart(metadata['calcManagerLastCommit']!)}';
  static const String calcManagerLastCommitShort =
      '${_escapeDart(metadata['calcManagerLastCommitShort']!)}';
  static const String calcManagerLastCommitDate =
      '${_escapeDart(metadata['calcManagerLastCommitDate']!)}';
}
''');

  stdout.writeln('Sync complete!');
  stdout.writeln('Updated: ms_calculator_version.json & lib/src/engine_version.dart');
}

void _printUsage() {
  stdout.writeln('''
Usage: dart tool/sync_calc_manager.dart [options]

Options:
  -s, --source <path>  Path to local ms_calculator git checkout (default: ../ms_calculator)
      --check          Check whether ms_calculator has newer commits without modifying files
      --regen-patch    Regenerate tool/patches/calc_manager.patch from current src/calc_manager
  -h, --help           Show this help message
''');
}

String _runGit(Directory workingDir, List<String> args) {
  final result = Process.runSync('git', args, workingDirectory: workingDir.path);
  if (result.exitCode != 0) {
    stderr.writeln('git ${args.join(' ')} failed: ${result.stderr}');
    exit(1);
  }
  return (result.stdout as String).trim();
}

Map<String, String> _readGitMetadata(Directory sourceDir) {
  final headLine = _runGit(sourceDir, ['log', '-1', '--format=%H|%h|%cI|%s']);
  final headParts = headLine.split('|');

  final cmLine = _runGit(sourceDir, [
    'log',
    '-1',
    '--format=%H|%h|%cI|%s',
    '--',
    'src/CalcManager',
  ]);
  final cmParts = cmLine.split('|');

  var remoteUrl = 'https://github.com/microsoft/calculator';
  try {
    remoteUrl = _runGit(sourceDir, ['remote', 'get-url', 'origin'])
        .replaceFirst(RegExp(r'\.git$'), '');
  } catch (_) {}

  var branch = 'main';
  try {
    branch = _runGit(sourceDir, ['rev-parse', '--abbrev-ref', 'HEAD']);
  } catch (_) {}

  return {
    'repository': remoteUrl,
    'branch': branch,
    'commit': headParts[0],
    'shortCommit': headParts[1],
    'commitDate': headParts[2],
    'commitSubject': headParts.sublist(3).join('|'),
    'calcManagerLastCommit': cmParts[0],
    'calcManagerLastCommitShort': cmParts[1],
    'calcManagerLastCommitDate': cmParts[2],
    'calcManagerLastCommitSubject': cmParts.sublist(3).join('|'),
  };
}

void _checkVersion(File versionFile, Map<String, String> upstream) {
  if (!versionFile.existsSync()) {
    stdout.writeln('ms_calculator_version.json not found. Sync required.');
    exit(1);
  }
  final current =
      jsonDecode(versionFile.readAsStringSync()) as Map<String, dynamic>;
  final curCommit = current['commit'] as String? ?? '';
  final curCmCommit = current['calcManagerLastCommit'] as String? ?? '';

  stdout.writeln('Current synced commit:      $curCommit');
  stdout.writeln('Upstream HEAD commit:       ${upstream['commit']}');
  stdout.writeln('Current CalcManager commit: $curCmCommit');
  stdout.writeln(
    'Upstream CalcManager commit: ${upstream['calcManagerLastCommit']}',
  );

  if (curCmCommit != upstream['calcManagerLastCommit']) {
    stdout.writeln('\nStatus: CalcManager has upstream updates available!');
    exit(1);
  } else if (curCommit != upstream['commit']) {
    stdout.writeln(
      '\nStatus: Upstream repo moved, but src/CalcManager is up to date.',
    );
  } else {
    stdout.writeln('\nStatus: Up to date.');
  }
}

void _copyDirectory(
  Directory source,
  Directory destination,
  Set<String> excludedRootFiles, [
  bool isRoot = true,
]) {
  for (final entity in source.listSync(followLinks: false)) {
    final name = entity.uri.pathSegments.lastWhere((s) => s.isNotEmpty);
    if (isRoot && excludedRootFiles.contains(name)) {
      continue;
    }
    if (entity is File) {
      entity.copySync('${destination.path}/$name');
    } else if (entity is Directory) {
      final subDir = Directory('${destination.path}/$name')
        ..createSync(recursive: true);
      _copyDirectory(entity, subDir, excludedRootFiles, false);
    }
  }
}

void _regeneratePatch(
  Directory sourceCalcManager,
  Directory targetCalcManager,
  File patchFile,
) {
  final tmpDir = Directory.systemTemp.createTempSync('calc_manager_patch_');
  try {
    final cleanUpstream = Directory('${tmpDir.path}/upstream')..createSync();
    final cleanTarget = Directory('${tmpDir.path}/patched')..createSync();

    const excluded = {
      'CalcManager.vcxproj',
      'CalcManager.vcxproj.filters',
      'ratpak.natvis',
      'LICENSE',
      'NOTICE.txt',
    };
    _copyDirectory(sourceCalcManager, cleanUpstream, excluded);
    _copyDirectory(targetCalcManager, cleanTarget, excluded);

    final result = Process.runSync(
      'git',
      ['diff', '--no-index', '--', 'upstream', 'patched'],
      workingDirectory: tmpDir.path,
    );
    // git diff --no-index exits 1 when differences exist, 0 when identical
    if (result.exitCode != 0 && result.exitCode != 1) {
      stderr.writeln('git diff failed: ${result.stderr}');
      exit(1);
    }

    final raw = result.stdout as String;
    final normalized = raw
        .replaceAll('a/upstream/', 'a/')
        .replaceAll('b/patched/', 'b/')
        .replaceAll('--- a/upstream/', '--- a/')
        .replaceAll('+++ b/patched/', '+++ b/');

    patchFile.parent.createSync(recursive: true);
    patchFile.writeAsStringSync(normalized);
    stdout.writeln('Regenerated patch: ${patchFile.path}');
  } finally {
    tmpDir.deleteSync(recursive: true);
  }
}

String _escapeDart(String value) =>
    value.replaceAll(r'\', r'\\').replaceAll("'", r"\'");
