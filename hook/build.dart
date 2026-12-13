import 'package:code_assets/code_assets.dart';
import 'package:hooks/hooks.dart';
import 'package:native_toolchain_c/native_toolchain_c.dart';

const String calcManagerPath = 'src/CalcManager';

void main(List<String> args) async {
  await build(args, (input, output) async {
    if (input.config.buildCodeAssets) {
      final targetOS = input.config.code.targetOS;
      final compilerFlags = <String>[];
      final linkerFlags = <String>[];
      if (targetOS == OS.linux) {
        // Suppress clang warning: -Z-reserved-lib-stdc++ is a linker flag
        // but native_toolchain_c passes it during compilation too
        compilerFlags.add('-Wno-unused-command-line-argument');
      }
      if (targetOS == OS.android) {
        // 16KB page size alignment for Android 15 compatibility
        linkerFlags.add('-Wl,-z,max-page-size=16384');
      }
      if (targetOS == OS.windows) {
        compilerFlags.add('/EHsc');
      }

      // Step 1: Build Ratpack as a static library (self-contained math library)
      final ratpackBuilder = CBuilder.library(
        name: 'ratpack',
        linkModePreference: LinkModePreference.static,
        language: Language.cpp,
        std: 'c++17',
        forcedIncludes: ['$calcManagerPath/pch.h'],
        flags: compilerFlags,
        sources: [
          '$calcManagerPath/Ratpack/basex.cpp',
          '$calcManagerPath/Ratpack/conv.cpp',
          '$calcManagerPath/Ratpack/exp.cpp',
          '$calcManagerPath/Ratpack/fact.cpp',
          '$calcManagerPath/Ratpack/itrans.cpp',
          '$calcManagerPath/Ratpack/itransh.cpp',
          '$calcManagerPath/Ratpack/logic.cpp',
          '$calcManagerPath/Ratpack/num.cpp',
          '$calcManagerPath/Ratpack/rat.cpp',
          '$calcManagerPath/Ratpack/support.cpp',
          '$calcManagerPath/Ratpack/trans.cpp',
          '$calcManagerPath/Ratpack/transh.cpp',
        ],
        includes: [
          calcManagerPath,
          '$calcManagerPath/Ratpack',
        ],
      );
      await ratpackBuilder.run(input: input, output: output);

      // Step 2: Build CEngine as a static library (calculator engine, depends on Ratpack)
      final cengineBuilder = CBuilder.library(
        name: 'cengine',
        linkModePreference: LinkModePreference.static,
        language: Language.cpp,
        std: 'c++17',
        forcedIncludes: ['$calcManagerPath/pch.h'],
        flags: compilerFlags,
        sources: [
          '$calcManagerPath/CEngine/calc.cpp',
          '$calcManagerPath/CEngine/CalcInput.cpp',
          '$calcManagerPath/CEngine/CalcUtils.cpp',
          '$calcManagerPath/CEngine/History.cpp',
          '$calcManagerPath/CEngine/Number.cpp',
          '$calcManagerPath/CEngine/Rational.cpp',
          '$calcManagerPath/CEngine/RationalMath.cpp',
          '$calcManagerPath/CEngine/scicomm.cpp',
          '$calcManagerPath/CEngine/scidisp.cpp',
          '$calcManagerPath/CEngine/scifunc.cpp',
          '$calcManagerPath/CEngine/scioper.cpp',
          '$calcManagerPath/CEngine/sciset.cpp',
        ],
        includes: [
          calcManagerPath,
          '$calcManagerPath/Header Files',
          '$calcManagerPath/Ratpack',
        ],
        libraries: ['ratpack'],
      );
      await cengineBuilder.run(input: input, output: output);

      // Step 3: Build CalcManager + wrapper as the final dynamic library
      final calcManagerBuilder = CBuilder.library(
        name: 'calc_manager_wrapper',
        assetName: 'wincalc_engine.dart',
        language: Language.cpp,
        std: 'c++17',
        forcedIncludes: ['$calcManagerPath/pch.h'],
        defines: {
          'CALC_MANAGER_EXPORTS': null, // Enable DLL exports on Windows
        },
        flags: [...compilerFlags, ...linkerFlags],
        sources: [
          '$calcManagerPath/CalculatorHistory.cpp',
          '$calcManagerPath/CalculatorManager.cpp',
          '$calcManagerPath/ExpressionCommand.cpp',
          '$calcManagerPath/NumberFormattingUtils.cpp',
          '$calcManagerPath/pch.cpp',
          '$calcManagerPath/UnitConverter.cpp',
          // Wrapper sources
          'src/calc_manager_wrapper/calc_manager_wrapper.cpp',
        ],
        includes: [
          calcManagerPath,
          '$calcManagerPath/Header Files',
          '$calcManagerPath/Ratpack',
        ],
        // Dependent library (cengine) must precede its dependency (ratpack)
        // for single-pass static archive linkers on Linux/Android.
        libraries: ['cengine', 'ratpack'],
      );
      await calcManagerBuilder.run(input: input, output: output);
    }
  });
}
