import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'wincalc_localizations_af.dart';
import 'wincalc_localizations_am.dart';
import 'wincalc_localizations_ar.dart';
import 'wincalc_localizations_az.dart';
import 'wincalc_localizations_bg.dart';
import 'wincalc_localizations_ca.dart';
import 'wincalc_localizations_cs.dart';
import 'wincalc_localizations_da.dart';
import 'wincalc_localizations_de.dart';
import 'wincalc_localizations_el.dart';
import 'wincalc_localizations_en.dart';
import 'wincalc_localizations_es.dart';
import 'wincalc_localizations_et.dart';
import 'wincalc_localizations_eu.dart';
import 'wincalc_localizations_fa.dart';
import 'wincalc_localizations_fi.dart';
import 'wincalc_localizations_fil.dart';
import 'wincalc_localizations_fr.dart';
import 'wincalc_localizations_gl.dart';
import 'wincalc_localizations_he.dart';
import 'wincalc_localizations_hi.dart';
import 'wincalc_localizations_hr.dart';
import 'wincalc_localizations_hu.dart';
import 'wincalc_localizations_id.dart';
import 'wincalc_localizations_is.dart';
import 'wincalc_localizations_it.dart';
import 'wincalc_localizations_ja.dart';
import 'wincalc_localizations_kk.dart';
import 'wincalc_localizations_km.dart';
import 'wincalc_localizations_kn.dart';
import 'wincalc_localizations_ko.dart';
import 'wincalc_localizations_lo.dart';
import 'wincalc_localizations_lt.dart';
import 'wincalc_localizations_lv.dart';
import 'wincalc_localizations_mk.dart';
import 'wincalc_localizations_ml.dart';
import 'wincalc_localizations_ms.dart';
import 'wincalc_localizations_nb.dart';
import 'wincalc_localizations_nl.dart';
import 'wincalc_localizations_pl.dart';
import 'wincalc_localizations_pt.dart';
import 'wincalc_localizations_ro.dart';
import 'wincalc_localizations_ru.dart';
import 'wincalc_localizations_sk.dart';
import 'wincalc_localizations_sl.dart';
import 'wincalc_localizations_sq.dart';
import 'wincalc_localizations_sr.dart';
import 'wincalc_localizations_sv.dart';
import 'wincalc_localizations_ta.dart';
import 'wincalc_localizations_te.dart';
import 'wincalc_localizations_th.dart';
import 'wincalc_localizations_tr.dart';
import 'wincalc_localizations_uk.dart';
import 'wincalc_localizations_vi.dart';
import 'wincalc_localizations_zh.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of WincalcLocalizations
/// returned by `WincalcLocalizations.of(context)`.
///
/// Applications need to include `WincalcLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'generated/wincalc_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: WincalcLocalizations.localizationsDelegates,
///   supportedLocales: WincalcLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the WincalcLocalizations.supportedLocales
/// property.
abstract class WincalcLocalizations {
  WincalcLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static WincalcLocalizations of(BuildContext context) {
    return Localizations.of<WincalcLocalizations>(
      context,
      WincalcLocalizations,
    )!;
  }

  static const LocalizationsDelegate<WincalcLocalizations> delegate =
      _WincalcLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('af'),
    Locale('am'),
    Locale('ar'),
    Locale('az'),
    Locale('bg'),
    Locale('ca'),
    Locale('cs'),
    Locale('da'),
    Locale('de'),
    Locale('el'),
    Locale('en'),
    Locale('en', 'GB'),
    Locale('es'),
    Locale('es', 'MX'),
    Locale('et'),
    Locale('eu'),
    Locale('fa'),
    Locale('fi'),
    Locale('fil'),
    Locale('fr'),
    Locale('fr', 'CA'),
    Locale('gl'),
    Locale('he'),
    Locale('hi'),
    Locale('hr'),
    Locale('hu'),
    Locale('id'),
    Locale('is'),
    Locale('it'),
    Locale('ja'),
    Locale('kk'),
    Locale('km'),
    Locale('kn'),
    Locale('ko'),
    Locale('lo'),
    Locale('lt'),
    Locale('lv'),
    Locale('mk'),
    Locale('ml'),
    Locale('ms'),
    Locale('nb'),
    Locale('nl'),
    Locale('pl'),
    Locale('pt'),
    Locale('pt', 'BR'),
    Locale('pt', 'PT'),
    Locale('ro'),
    Locale('ru'),
    Locale('sk'),
    Locale('sl'),
    Locale('sq'),
    Locale('sr'),
    Locale('sv'),
    Locale('ta'),
    Locale('te'),
    Locale('th'),
    Locale('tr'),
    Locale('uk'),
    Locale('vi'),
    Locale('zh'),
    Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hant'),
  ];

  /// Localized string for categoryNameAngle
  ///
  /// In en, this message translates to:
  /// **'Angle'**
  String get categoryNameAngle;

  /// Localized string for categoryNameAngleAccessKey
  ///
  /// In en, this message translates to:
  /// **'AN'**
  String get categoryNameAngleAccessKey;

  /// Localized string for categoryNameArea
  ///
  /// In en, this message translates to:
  /// **'Area'**
  String get categoryNameArea;

  /// Localized string for categoryNameAreaAccessKey
  ///
  /// In en, this message translates to:
  /// **'AR'**
  String get categoryNameAreaAccessKey;

  /// Localized string for categoryNameCurrency
  ///
  /// In en, this message translates to:
  /// **'Currency'**
  String get categoryNameCurrency;

  /// Localized string for categoryNameCurrencyAccessKey
  ///
  /// In en, this message translates to:
  /// **'C'**
  String get categoryNameCurrencyAccessKey;

  /// Localized string for categoryNameData
  ///
  /// In en, this message translates to:
  /// **'Data'**
  String get categoryNameData;

  /// Localized string for categoryNameDataAccessKey
  ///
  /// In en, this message translates to:
  /// **'D'**
  String get categoryNameDataAccessKey;

  /// Localized string for categoryNameEnergy
  ///
  /// In en, this message translates to:
  /// **'Energy'**
  String get categoryNameEnergy;

  /// Localized string for categoryNameEnergyAccessKey
  ///
  /// In en, this message translates to:
  /// **'E'**
  String get categoryNameEnergyAccessKey;

  /// Localized string for categoryNameLength
  ///
  /// In en, this message translates to:
  /// **'Length'**
  String get categoryNameLength;

  /// Localized string for categoryNameLengthAccessKey
  ///
  /// In en, this message translates to:
  /// **'L'**
  String get categoryNameLengthAccessKey;

  /// Localized string for categoryNamePower
  ///
  /// In en, this message translates to:
  /// **'Power'**
  String get categoryNamePower;

  /// Localized string for categoryNamePowerAccessKey
  ///
  /// In en, this message translates to:
  /// **'PO'**
  String get categoryNamePowerAccessKey;

  /// Localized string for categoryNamePressure
  ///
  /// In en, this message translates to:
  /// **'Pressure'**
  String get categoryNamePressure;

  /// Localized string for categoryNamePressureAccessKey
  ///
  /// In en, this message translates to:
  /// **'PR'**
  String get categoryNamePressureAccessKey;

  /// Localized string for categoryNameSpeed
  ///
  /// In en, this message translates to:
  /// **'Speed'**
  String get categoryNameSpeed;

  /// Localized string for categoryNameSpeedAccessKey
  ///
  /// In en, this message translates to:
  /// **'S'**
  String get categoryNameSpeedAccessKey;

  /// Localized string for categoryNameTemperature
  ///
  /// In en, this message translates to:
  /// **'Temperature'**
  String get categoryNameTemperature;

  /// Localized string for categoryNameTemperatureAccessKey
  ///
  /// In en, this message translates to:
  /// **'TE'**
  String get categoryNameTemperatureAccessKey;

  /// Localized string for categoryNameTime
  ///
  /// In en, this message translates to:
  /// **'Time'**
  String get categoryNameTime;

  /// Localized string for categoryNameTimeAccessKey
  ///
  /// In en, this message translates to:
  /// **'TI'**
  String get categoryNameTimeAccessKey;

  /// Localized string for categoryNameVolume
  ///
  /// In en, this message translates to:
  /// **'Volume'**
  String get categoryNameVolume;

  /// Localized string for categoryNameVolumeAccessKey
  ///
  /// In en, this message translates to:
  /// **'V'**
  String get categoryNameVolumeAccessKey;

  /// Localized string for categoryNameWeight
  ///
  /// In en, this message translates to:
  /// **'Weight and mass'**
  String get categoryNameWeight;

  /// Localized string for categoryNameWeightAccessKey
  ///
  /// In en, this message translates to:
  /// **'W'**
  String get categoryNameWeightAccessKey;

  /// Localized string for unitAbbreviationAcre
  ///
  /// In en, this message translates to:
  /// **'ac'**
  String get unitAbbreviationAcre;

  /// Localized string for unitAbbreviationAngstrom
  ///
  /// In en, this message translates to:
  /// **'A'**
  String get unitAbbreviationAngstrom;

  /// Localized string for unitAbbreviationAtmosphere
  ///
  /// In en, this message translates to:
  /// **'atm'**
  String get unitAbbreviationAtmosphere;

  /// Localized string for unitAbbreviationBTUPerMinute
  ///
  /// In en, this message translates to:
  /// **'BTU/min'**
  String get unitAbbreviationBTUPerMinute;

  /// Localized string for unitAbbreviationBanana
  ///
  /// In en, this message translates to:
  /// **'bananas'**
  String get unitAbbreviationBanana;

  /// Localized string for unitAbbreviationBar
  ///
  /// In en, this message translates to:
  /// **'ba'**
  String get unitAbbreviationBar;

  /// Localized string for unitAbbreviationBathtub
  ///
  /// In en, this message translates to:
  /// **'bathtubs'**
  String get unitAbbreviationBathtub;

  /// Localized string for unitAbbreviationBattery
  ///
  /// In en, this message translates to:
  /// **'batteries'**
  String get unitAbbreviationBattery;

  /// Localized string for unitAbbreviationBit
  ///
  /// In en, this message translates to:
  /// **'b'**
  String get unitAbbreviationBit;

  /// Localized string for unitAbbreviationBritishThermalUnit
  ///
  /// In en, this message translates to:
  /// **'BTU'**
  String get unitAbbreviationBritishThermalUnit;

  /// Localized string for unitAbbreviationByte
  ///
  /// In en, this message translates to:
  /// **'B'**
  String get unitAbbreviationByte;

  /// Localized string for unitAbbreviationCD
  ///
  /// In en, this message translates to:
  /// **'CDs'**
  String get unitAbbreviationCD;

  /// Localized string for unitAbbreviationCalorie
  ///
  /// In en, this message translates to:
  /// **'cal'**
  String get unitAbbreviationCalorie;

  /// Localized string for unitAbbreviationCarat
  ///
  /// In en, this message translates to:
  /// **'CD'**
  String get unitAbbreviationCarat;

  /// Localized string for unitAbbreviationCastle
  ///
  /// In en, this message translates to:
  /// **'castles'**
  String get unitAbbreviationCastle;

  /// Localized string for unitAbbreviationCentigram
  ///
  /// In en, this message translates to:
  /// **'cg'**
  String get unitAbbreviationCentigram;

  /// Localized string for unitAbbreviationCentimeter
  ///
  /// In en, this message translates to:
  /// **'cm'**
  String get unitAbbreviationCentimeter;

  /// Localized string for unitAbbreviationCentimetersPerSecond
  ///
  /// In en, this message translates to:
  /// **'cm/s'**
  String get unitAbbreviationCentimetersPerSecond;

  /// Localized string for unitAbbreviationCoffeeCup
  ///
  /// In en, this message translates to:
  /// **'coffee cups'**
  String get unitAbbreviationCoffeeCup;

  /// Localized string for unitAbbreviationCubicCentimeter
  ///
  /// In en, this message translates to:
  /// **'cm³'**
  String get unitAbbreviationCubicCentimeter;

  /// Localized string for unitAbbreviationCubicFoot
  ///
  /// In en, this message translates to:
  /// **'ft³'**
  String get unitAbbreviationCubicFoot;

  /// Localized string for unitAbbreviationCubicInch
  ///
  /// In en, this message translates to:
  /// **'in³'**
  String get unitAbbreviationCubicInch;

  /// Localized string for unitAbbreviationCubicMeter
  ///
  /// In en, this message translates to:
  /// **'m³'**
  String get unitAbbreviationCubicMeter;

  /// Localized string for unitAbbreviationCubicYard
  ///
  /// In en, this message translates to:
  /// **'yd³'**
  String get unitAbbreviationCubicYard;

  /// Localized string for unitAbbreviationCupUS
  ///
  /// In en, this message translates to:
  /// **'cup (US)'**
  String get unitAbbreviationCupUS;

  /// Localized string for unitAbbreviationDVD
  ///
  /// In en, this message translates to:
  /// **'DVDs'**
  String get unitAbbreviationDVD;

  /// Localized string for unitAbbreviationDay
  ///
  /// In en, this message translates to:
  /// **'d'**
  String get unitAbbreviationDay;

  /// Localized string for unitAbbreviationDecagram
  ///
  /// In en, this message translates to:
  /// **'dag'**
  String get unitAbbreviationDecagram;

  /// Localized string for unitAbbreviationDecigram
  ///
  /// In en, this message translates to:
  /// **'dg'**
  String get unitAbbreviationDecigram;

  /// Localized string for unitAbbreviationDegree
  ///
  /// In en, this message translates to:
  /// **'deg'**
  String get unitAbbreviationDegree;

  /// Localized string for unitAbbreviationDegreesCelsius
  ///
  /// In en, this message translates to:
  /// **'°C'**
  String get unitAbbreviationDegreesCelsius;

  /// Localized string for unitAbbreviationDegreesFahrenheit
  ///
  /// In en, this message translates to:
  /// **'°F'**
  String get unitAbbreviationDegreesFahrenheit;

  /// Localized string for unitAbbreviationElectronVolt
  ///
  /// In en, this message translates to:
  /// **'eV'**
  String get unitAbbreviationElectronVolt;

  /// Localized string for unitAbbreviationElephant
  ///
  /// In en, this message translates to:
  /// **'elephants'**
  String get unitAbbreviationElephant;

  /// Localized string for unitAbbreviationExabits
  ///
  /// In en, this message translates to:
  /// **'E'**
  String get unitAbbreviationExabits;

  /// Localized string for unitAbbreviationExabytes
  ///
  /// In en, this message translates to:
  /// **'EB'**
  String get unitAbbreviationExabytes;

  /// Localized string for unitAbbreviationExbibits
  ///
  /// In en, this message translates to:
  /// **'Ei'**
  String get unitAbbreviationExbibits;

  /// Localized string for unitAbbreviationExbibytes
  ///
  /// In en, this message translates to:
  /// **'EiB'**
  String get unitAbbreviationExbibytes;

  /// Localized string for unitAbbreviationFeetPerSecond
  ///
  /// In en, this message translates to:
  /// **'ft/s'**
  String get unitAbbreviationFeetPerSecond;

  /// Localized string for unitAbbreviationFloppyDisk
  ///
  /// In en, this message translates to:
  /// **'floppy disks'**
  String get unitAbbreviationFloppyDisk;

  /// Localized string for unitAbbreviationFluidOunceUK
  ///
  /// In en, this message translates to:
  /// **'fl oz (UK)'**
  String get unitAbbreviationFluidOunceUK;

  /// Localized string for unitAbbreviationFluidOunceUS
  ///
  /// In en, this message translates to:
  /// **'fl oz (US)'**
  String get unitAbbreviationFluidOunceUS;

  /// Localized string for unitAbbreviationFoot
  ///
  /// In en, this message translates to:
  /// **'ft'**
  String get unitAbbreviationFoot;

  /// Localized string for unitAbbreviationFootPound
  ///
  /// In en, this message translates to:
  /// **'ft•lb'**
  String get unitAbbreviationFootPound;

  /// Localized string for unitAbbreviationFootPoundPerMinute
  ///
  /// In en, this message translates to:
  /// **'ft•lb/min'**
  String get unitAbbreviationFootPoundPerMinute;

  /// Localized string for unitAbbreviationGallonUK
  ///
  /// In en, this message translates to:
  /// **'gal (UK)'**
  String get unitAbbreviationGallonUK;

  /// Localized string for unitAbbreviationGallonUS
  ///
  /// In en, this message translates to:
  /// **'gal (US)'**
  String get unitAbbreviationGallonUS;

  /// Localized string for unitAbbreviationGibibits
  ///
  /// In en, this message translates to:
  /// **'Gi'**
  String get unitAbbreviationGibibits;

  /// Localized string for unitAbbreviationGibibytes
  ///
  /// In en, this message translates to:
  /// **'GiB'**
  String get unitAbbreviationGibibytes;

  /// Localized string for unitAbbreviationGigabit
  ///
  /// In en, this message translates to:
  /// **'Gb'**
  String get unitAbbreviationGigabit;

  /// Localized string for unitAbbreviationGigabyte
  ///
  /// In en, this message translates to:
  /// **'GB'**
  String get unitAbbreviationGigabyte;

  /// Localized string for unitAbbreviationGradian
  ///
  /// In en, this message translates to:
  /// **'grad'**
  String get unitAbbreviationGradian;

  /// Localized string for unitAbbreviationGram
  ///
  /// In en, this message translates to:
  /// **'g'**
  String get unitAbbreviationGram;

  /// Localized string for unitAbbreviationHand
  ///
  /// In en, this message translates to:
  /// **'hands'**
  String get unitAbbreviationHand;

  /// Localized string for unitAbbreviationHectare
  ///
  /// In en, this message translates to:
  /// **'ha'**
  String get unitAbbreviationHectare;

  /// Localized string for unitAbbreviationHectogram
  ///
  /// In en, this message translates to:
  /// **'hg'**
  String get unitAbbreviationHectogram;

  /// Localized string for unitAbbreviationHorse
  ///
  /// In en, this message translates to:
  /// **'horses'**
  String get unitAbbreviationHorse;

  /// Localized string for unitAbbreviationHorsepower
  ///
  /// In en, this message translates to:
  /// **'hp (US)'**
  String get unitAbbreviationHorsepower;

  /// Localized string for unitAbbreviationHour
  ///
  /// In en, this message translates to:
  /// **'hr'**
  String get unitAbbreviationHour;

  /// Localized string for unitAbbreviationInch
  ///
  /// In en, this message translates to:
  /// **'in'**
  String get unitAbbreviationInch;

  /// Localized string for unitAbbreviationJet
  ///
  /// In en, this message translates to:
  /// **'jets'**
  String get unitAbbreviationJet;

  /// Localized string for unitAbbreviationJoule
  ///
  /// In en, this message translates to:
  /// **'J'**
  String get unitAbbreviationJoule;

  /// Localized string for unitAbbreviationJumboJet
  ///
  /// In en, this message translates to:
  /// **'jumbo jets'**
  String get unitAbbreviationJumboJet;

  /// Localized string for unitAbbreviationKelvin
  ///
  /// In en, this message translates to:
  /// **'K'**
  String get unitAbbreviationKelvin;

  /// Localized string for unitAbbreviationKibibits
  ///
  /// In en, this message translates to:
  /// **'Ki'**
  String get unitAbbreviationKibibits;

  /// Localized string for unitAbbreviationKibibytes
  ///
  /// In en, this message translates to:
  /// **'KiB'**
  String get unitAbbreviationKibibytes;

  /// Localized string for unitAbbreviationKiloPascal
  ///
  /// In en, this message translates to:
  /// **'kPa'**
  String get unitAbbreviationKiloPascal;

  /// Localized string for unitAbbreviationKilobit
  ///
  /// In en, this message translates to:
  /// **'Kb'**
  String get unitAbbreviationKilobit;

  /// Localized string for unitAbbreviationKilobyte
  ///
  /// In en, this message translates to:
  /// **'KB'**
  String get unitAbbreviationKilobyte;

  /// Localized string for unitAbbreviationKilocalorie
  ///
  /// In en, this message translates to:
  /// **'kcal'**
  String get unitAbbreviationKilocalorie;

  /// Localized string for unitAbbreviationKilogram
  ///
  /// In en, this message translates to:
  /// **'kg'**
  String get unitAbbreviationKilogram;

  /// Localized string for unitAbbreviationKilojoule
  ///
  /// In en, this message translates to:
  /// **'kJ'**
  String get unitAbbreviationKilojoule;

  /// Localized string for unitAbbreviationKilometer
  ///
  /// In en, this message translates to:
  /// **'km'**
  String get unitAbbreviationKilometer;

  /// Localized string for unitAbbreviationKilometersPerHour
  ///
  /// In en, this message translates to:
  /// **'km/h'**
  String get unitAbbreviationKilometersPerHour;

  /// Localized string for unitAbbreviationKilowatt
  ///
  /// In en, this message translates to:
  /// **'kW'**
  String get unitAbbreviationKilowatt;

  /// Localized string for unitAbbreviationKilowatthour
  ///
  /// In en, this message translates to:
  /// **'kWh'**
  String get unitAbbreviationKilowatthour;

  /// Localized string for unitAbbreviationKnot
  ///
  /// In en, this message translates to:
  /// **'kn'**
  String get unitAbbreviationKnot;

  /// Localized string for unitAbbreviationLightBulb
  ///
  /// In en, this message translates to:
  /// **'light bulbs'**
  String get unitAbbreviationLightBulb;

  /// Localized string for unitAbbreviationLiter
  ///
  /// In en, this message translates to:
  /// **'L'**
  String get unitAbbreviationLiter;

  /// Localized string for unitAbbreviationLongTon
  ///
  /// In en, this message translates to:
  /// **'ton (UK)'**
  String get unitAbbreviationLongTon;

  /// Localized string for unitAbbreviationMach
  ///
  /// In en, this message translates to:
  /// **'M'**
  String get unitAbbreviationMach;

  /// Localized string for unitAbbreviationMebibits
  ///
  /// In en, this message translates to:
  /// **'Mi'**
  String get unitAbbreviationMebibits;

  /// Localized string for unitAbbreviationMebibytes
  ///
  /// In en, this message translates to:
  /// **'MiB'**
  String get unitAbbreviationMebibytes;

  /// Localized string for unitAbbreviationMegabit
  ///
  /// In en, this message translates to:
  /// **'Mb'**
  String get unitAbbreviationMegabit;

  /// Localized string for unitAbbreviationMegabyte
  ///
  /// In en, this message translates to:
  /// **'MB'**
  String get unitAbbreviationMegabyte;

  /// Localized string for unitAbbreviationMeter
  ///
  /// In en, this message translates to:
  /// **'m'**
  String get unitAbbreviationMeter;

  /// Localized string for unitAbbreviationMetersPerSecond
  ///
  /// In en, this message translates to:
  /// **'m/s'**
  String get unitAbbreviationMetersPerSecond;

  /// Localized string for unitAbbreviationMicron
  ///
  /// In en, this message translates to:
  /// **'µm'**
  String get unitAbbreviationMicron;

  /// Localized string for unitAbbreviationMicrosecond
  ///
  /// In en, this message translates to:
  /// **'µs'**
  String get unitAbbreviationMicrosecond;

  /// Localized string for unitAbbreviationMile
  ///
  /// In en, this message translates to:
  /// **'mi'**
  String get unitAbbreviationMile;

  /// Localized string for unitAbbreviationMilesPerHour
  ///
  /// In en, this message translates to:
  /// **'mph'**
  String get unitAbbreviationMilesPerHour;

  /// Localized string for unitAbbreviationMilligram
  ///
  /// In en, this message translates to:
  /// **'mg'**
  String get unitAbbreviationMilligram;

  /// Localized string for unitAbbreviationMilliliter
  ///
  /// In en, this message translates to:
  /// **'mL'**
  String get unitAbbreviationMilliliter;

  /// Localized string for unitAbbreviationMillimeter
  ///
  /// In en, this message translates to:
  /// **'mm'**
  String get unitAbbreviationMillimeter;

  /// Localized string for unitAbbreviationMillimeterOfMercury
  ///
  /// In en, this message translates to:
  /// **'mmHg'**
  String get unitAbbreviationMillimeterOfMercury;

  /// Localized string for unitAbbreviationMillisecond
  ///
  /// In en, this message translates to:
  /// **'ms'**
  String get unitAbbreviationMillisecond;

  /// Localized string for unitAbbreviationMinute
  ///
  /// In en, this message translates to:
  /// **'min'**
  String get unitAbbreviationMinute;

  /// Localized string for unitAbbreviationNanometer
  ///
  /// In en, this message translates to:
  /// **'nm'**
  String get unitAbbreviationNanometer;

  /// Localized string for unitAbbreviationNauticalMile
  ///
  /// In en, this message translates to:
  /// **'nmi'**
  String get unitAbbreviationNauticalMile;

  /// Localized string for unitAbbreviationNibble
  ///
  /// In en, this message translates to:
  /// **'nybl'**
  String get unitAbbreviationNibble;

  /// Localized string for unitAbbreviationOunce
  ///
  /// In en, this message translates to:
  /// **'oz'**
  String get unitAbbreviationOunce;

  /// Localized string for unitAbbreviationPSI
  ///
  /// In en, this message translates to:
  /// **'psi'**
  String get unitAbbreviationPSI;

  /// Localized string for unitAbbreviationPaper
  ///
  /// In en, this message translates to:
  /// **'sheets of paper'**
  String get unitAbbreviationPaper;

  /// Localized string for unitAbbreviationPaperclip
  ///
  /// In en, this message translates to:
  /// **'paperclips'**
  String get unitAbbreviationPaperclip;

  /// Localized string for unitAbbreviationPascal
  ///
  /// In en, this message translates to:
  /// **'Pa'**
  String get unitAbbreviationPascal;

  /// Localized string for unitAbbreviationPebibits
  ///
  /// In en, this message translates to:
  /// **'Pi'**
  String get unitAbbreviationPebibits;

  /// Localized string for unitAbbreviationPebibytes
  ///
  /// In en, this message translates to:
  /// **'PiB'**
  String get unitAbbreviationPebibytes;

  /// Localized string for unitAbbreviationPetabit
  ///
  /// In en, this message translates to:
  /// **'Pb'**
  String get unitAbbreviationPetabit;

  /// Localized string for unitAbbreviationPetabyte
  ///
  /// In en, this message translates to:
  /// **'PB'**
  String get unitAbbreviationPetabyte;

  /// Localized string for unitAbbreviationPintUK
  ///
  /// In en, this message translates to:
  /// **'pt (UK)'**
  String get unitAbbreviationPintUK;

  /// Localized string for unitAbbreviationPintUS
  ///
  /// In en, this message translates to:
  /// **'pt (US)'**
  String get unitAbbreviationPintUS;

  /// Localized string for unitAbbreviationPound
  ///
  /// In en, this message translates to:
  /// **'lb'**
  String get unitAbbreviationPound;

  /// Localized string for unitAbbreviationPyeong
  ///
  /// In en, this message translates to:
  /// **'Pyeong'**
  String get unitAbbreviationPyeong;

  /// Localized string for unitAbbreviationQuartUK
  ///
  /// In en, this message translates to:
  /// **'qt (UK)'**
  String get unitAbbreviationQuartUK;

  /// Localized string for unitAbbreviationQuartUS
  ///
  /// In en, this message translates to:
  /// **'qt (US)'**
  String get unitAbbreviationQuartUS;

  /// Localized string for unitAbbreviationRadian
  ///
  /// In en, this message translates to:
  /// **'rad'**
  String get unitAbbreviationRadian;

  /// Localized string for unitAbbreviationSecond
  ///
  /// In en, this message translates to:
  /// **'s'**
  String get unitAbbreviationSecond;

  /// Localized string for unitAbbreviationShortTon
  ///
  /// In en, this message translates to:
  /// **'ton (US)'**
  String get unitAbbreviationShortTon;

  /// Localized string for unitAbbreviationSliceOfCake
  ///
  /// In en, this message translates to:
  /// **'slices of cake'**
  String get unitAbbreviationSliceOfCake;

  /// Localized string for unitAbbreviationSnowflake
  ///
  /// In en, this message translates to:
  /// **'snowflakes'**
  String get unitAbbreviationSnowflake;

  /// Localized string for unitAbbreviationSoccerBall
  ///
  /// In en, this message translates to:
  /// **'soccer balls'**
  String get unitAbbreviationSoccerBall;

  /// Localized string for unitAbbreviationSoccerField
  ///
  /// In en, this message translates to:
  /// **'soccer fields'**
  String get unitAbbreviationSoccerField;

  /// Localized string for unitAbbreviationSquareCentimeter
  ///
  /// In en, this message translates to:
  /// **'cm²'**
  String get unitAbbreviationSquareCentimeter;

  /// Localized string for unitAbbreviationSquareFoot
  ///
  /// In en, this message translates to:
  /// **'ft²'**
  String get unitAbbreviationSquareFoot;

  /// Localized string for unitAbbreviationSquareInch
  ///
  /// In en, this message translates to:
  /// **'in²'**
  String get unitAbbreviationSquareInch;

  /// Localized string for unitAbbreviationSquareKilometer
  ///
  /// In en, this message translates to:
  /// **'km²'**
  String get unitAbbreviationSquareKilometer;

  /// Localized string for unitAbbreviationSquareMeter
  ///
  /// In en, this message translates to:
  /// **'m²'**
  String get unitAbbreviationSquareMeter;

  /// Localized string for unitAbbreviationSquareMile
  ///
  /// In en, this message translates to:
  /// **'mi²'**
  String get unitAbbreviationSquareMile;

  /// Localized string for unitAbbreviationSquareMillimeter
  ///
  /// In en, this message translates to:
  /// **'mm²'**
  String get unitAbbreviationSquareMillimeter;

  /// Localized string for unitAbbreviationSquareYard
  ///
  /// In en, this message translates to:
  /// **'yd²'**
  String get unitAbbreviationSquareYard;

  /// Localized string for unitAbbreviationStone
  ///
  /// In en, this message translates to:
  /// **'st'**
  String get unitAbbreviationStone;

  /// Localized string for unitAbbreviationSwimmingPool
  ///
  /// In en, this message translates to:
  /// **'swimming pools'**
  String get unitAbbreviationSwimmingPool;

  /// Localized string for unitAbbreviationTablespoonUK
  ///
  /// In en, this message translates to:
  /// **'tbsp. (UK)'**
  String get unitAbbreviationTablespoonUK;

  /// Localized string for unitAbbreviationTablespoonUS
  ///
  /// In en, this message translates to:
  /// **'tbsp. (US)'**
  String get unitAbbreviationTablespoonUS;

  /// Localized string for unitAbbreviationTeaspoonUK
  ///
  /// In en, this message translates to:
  /// **'tsp. (UK)'**
  String get unitAbbreviationTeaspoonUK;

  /// Localized string for unitAbbreviationTeaspoonUS
  ///
  /// In en, this message translates to:
  /// **'tsp. (US)'**
  String get unitAbbreviationTeaspoonUS;

  /// Localized string for unitAbbreviationTebibits
  ///
  /// In en, this message translates to:
  /// **'Ti'**
  String get unitAbbreviationTebibits;

  /// Localized string for unitAbbreviationTebibytes
  ///
  /// In en, this message translates to:
  /// **'TiB'**
  String get unitAbbreviationTebibytes;

  /// Localized string for unitAbbreviationTerabit
  ///
  /// In en, this message translates to:
  /// **'Tb'**
  String get unitAbbreviationTerabit;

  /// Localized string for unitAbbreviationTerabyte
  ///
  /// In en, this message translates to:
  /// **'TB'**
  String get unitAbbreviationTerabyte;

  /// Localized string for unitAbbreviationTonne
  ///
  /// In en, this message translates to:
  /// **'t'**
  String get unitAbbreviationTonne;

  /// Localized string for unitAbbreviationTrainEngine
  ///
  /// In en, this message translates to:
  /// **'train engines'**
  String get unitAbbreviationTrainEngine;

  /// Localized string for unitAbbreviationTurtle
  ///
  /// In en, this message translates to:
  /// **'turtles'**
  String get unitAbbreviationTurtle;

  /// Localized string for unitAbbreviationWatt
  ///
  /// In en, this message translates to:
  /// **'W'**
  String get unitAbbreviationWatt;

  /// Localized string for unitAbbreviationWeek
  ///
  /// In en, this message translates to:
  /// **'wk'**
  String get unitAbbreviationWeek;

  /// Localized string for unitAbbreviationWhale
  ///
  /// In en, this message translates to:
  /// **'whales'**
  String get unitAbbreviationWhale;

  /// Localized string for unitAbbreviationYard
  ///
  /// In en, this message translates to:
  /// **'yd'**
  String get unitAbbreviationYard;

  /// Localized string for unitAbbreviationYear
  ///
  /// In en, this message translates to:
  /// **'yr'**
  String get unitAbbreviationYear;

  /// Localized string for unitAbbreviationYobibits
  ///
  /// In en, this message translates to:
  /// **'Yi'**
  String get unitAbbreviationYobibits;

  /// Localized string for unitAbbreviationYobibytes
  ///
  /// In en, this message translates to:
  /// **'YiB'**
  String get unitAbbreviationYobibytes;

  /// Localized string for unitAbbreviationYottabit
  ///
  /// In en, this message translates to:
  /// **'Y'**
  String get unitAbbreviationYottabit;

  /// Localized string for unitAbbreviationYottabyte
  ///
  /// In en, this message translates to:
  /// **'YB'**
  String get unitAbbreviationYottabyte;

  /// Localized string for unitAbbreviationZebibits
  ///
  /// In en, this message translates to:
  /// **'Zi'**
  String get unitAbbreviationZebibits;

  /// Localized string for unitAbbreviationZebibytes
  ///
  /// In en, this message translates to:
  /// **'ZiB'**
  String get unitAbbreviationZebibytes;

  /// Localized string for unitAbbreviationZetabits
  ///
  /// In en, this message translates to:
  /// **'Z'**
  String get unitAbbreviationZetabits;

  /// Localized string for unitAbbreviationZetabytes
  ///
  /// In en, this message translates to:
  /// **'ZB'**
  String get unitAbbreviationZetabytes;

  /// Localized string for unitNameAcre
  ///
  /// In en, this message translates to:
  /// **'Acres'**
  String get unitNameAcre;

  /// Localized string for unitNameAngstrom
  ///
  /// In en, this message translates to:
  /// **'Angstroms'**
  String get unitNameAngstrom;

  /// Localized string for unitNameAtmosphere
  ///
  /// In en, this message translates to:
  /// **'Atmospheres'**
  String get unitNameAtmosphere;

  /// Localized string for unitNameBTUPerMinute
  ///
  /// In en, this message translates to:
  /// **'BTUs/minute'**
  String get unitNameBTUPerMinute;

  /// Localized string for unitNameBanana
  ///
  /// In en, this message translates to:
  /// **'bananas'**
  String get unitNameBanana;

  /// Localized string for unitNameBar
  ///
  /// In en, this message translates to:
  /// **'Bars'**
  String get unitNameBar;

  /// Localized string for unitNameBathtub
  ///
  /// In en, this message translates to:
  /// **'bathtubs'**
  String get unitNameBathtub;

  /// Localized string for unitNameBattery
  ///
  /// In en, this message translates to:
  /// **'batteries'**
  String get unitNameBattery;

  /// Localized string for unitNameBit
  ///
  /// In en, this message translates to:
  /// **'Bits'**
  String get unitNameBit;

  /// Localized string for unitNameBritishThermalUnit
  ///
  /// In en, this message translates to:
  /// **'British thermal units'**
  String get unitNameBritishThermalUnit;

  /// Localized string for unitNameByte
  ///
  /// In en, this message translates to:
  /// **'Bytes'**
  String get unitNameByte;

  /// Localized string for unitNameCD
  ///
  /// In en, this message translates to:
  /// **'CDs'**
  String get unitNameCD;

  /// Localized string for unitNameCalorie
  ///
  /// In en, this message translates to:
  /// **'Thermal calories'**
  String get unitNameCalorie;

  /// Localized string for unitNameCarat
  ///
  /// In en, this message translates to:
  /// **'Carats'**
  String get unitNameCarat;

  /// Localized string for unitNameCastle
  ///
  /// In en, this message translates to:
  /// **'castles'**
  String get unitNameCastle;

  /// Localized string for unitNameCentigram
  ///
  /// In en, this message translates to:
  /// **'Centigrams'**
  String get unitNameCentigram;

  /// Localized string for unitNameCentimeter
  ///
  /// In en, this message translates to:
  /// **'Centimeters'**
  String get unitNameCentimeter;

  /// Localized string for unitNameCentimetersPerSecond
  ///
  /// In en, this message translates to:
  /// **'Centimeters per second'**
  String get unitNameCentimetersPerSecond;

  /// Localized string for unitNameCoffeeCup
  ///
  /// In en, this message translates to:
  /// **'coffee cups'**
  String get unitNameCoffeeCup;

  /// Localized string for unitNameCubicCentimeter
  ///
  /// In en, this message translates to:
  /// **'Cubic centimeters'**
  String get unitNameCubicCentimeter;

  /// Localized string for unitNameCubicFoot
  ///
  /// In en, this message translates to:
  /// **'Cubic feet'**
  String get unitNameCubicFoot;

  /// Localized string for unitNameCubicInch
  ///
  /// In en, this message translates to:
  /// **'Cubic inches'**
  String get unitNameCubicInch;

  /// Localized string for unitNameCubicMeter
  ///
  /// In en, this message translates to:
  /// **'Cubic meters'**
  String get unitNameCubicMeter;

  /// Localized string for unitNameCubicYard
  ///
  /// In en, this message translates to:
  /// **'Cubic yards'**
  String get unitNameCubicYard;

  /// Localized string for unitNameCupUS
  ///
  /// In en, this message translates to:
  /// **'Cups (US)'**
  String get unitNameCupUS;

  /// Localized string for unitNameDVD
  ///
  /// In en, this message translates to:
  /// **'DVDs'**
  String get unitNameDVD;

  /// Localized string for unitNameDay
  ///
  /// In en, this message translates to:
  /// **'Days'**
  String get unitNameDay;

  /// Localized string for unitNameDecagram
  ///
  /// In en, this message translates to:
  /// **'Dekagrams'**
  String get unitNameDecagram;

  /// Localized string for unitNameDecigram
  ///
  /// In en, this message translates to:
  /// **'Decigrams'**
  String get unitNameDecigram;

  /// Localized string for unitNameDegree
  ///
  /// In en, this message translates to:
  /// **'Degrees'**
  String get unitNameDegree;

  /// Localized string for unitNameDegreesCelsius
  ///
  /// In en, this message translates to:
  /// **'Celsius'**
  String get unitNameDegreesCelsius;

  /// Localized string for unitNameDegreesFahrenheit
  ///
  /// In en, this message translates to:
  /// **'Fahrenheit'**
  String get unitNameDegreesFahrenheit;

  /// Localized string for unitNameElectronVolt
  ///
  /// In en, this message translates to:
  /// **'Electron volts'**
  String get unitNameElectronVolt;

  /// Localized string for unitNameElephant
  ///
  /// In en, this message translates to:
  /// **'elephants'**
  String get unitNameElephant;

  /// Localized string for unitNameExabits
  ///
  /// In en, this message translates to:
  /// **'Exabits'**
  String get unitNameExabits;

  /// Localized string for unitNameExabytes
  ///
  /// In en, this message translates to:
  /// **'Exabytes'**
  String get unitNameExabytes;

  /// Localized string for unitNameExbibits
  ///
  /// In en, this message translates to:
  /// **'Exbibits'**
  String get unitNameExbibits;

  /// Localized string for unitNameExbibytes
  ///
  /// In en, this message translates to:
  /// **'Exbibytes'**
  String get unitNameExbibytes;

  /// Localized string for unitNameFeetPerSecond
  ///
  /// In en, this message translates to:
  /// **'Feet per second'**
  String get unitNameFeetPerSecond;

  /// Localized string for unitNameFloppyDisk
  ///
  /// In en, this message translates to:
  /// **'floppy disks'**
  String get unitNameFloppyDisk;

  /// Localized string for unitNameFluidOunceUK
  ///
  /// In en, this message translates to:
  /// **'Fluid ounces (UK)'**
  String get unitNameFluidOunceUK;

  /// Localized string for unitNameFluidOunceUS
  ///
  /// In en, this message translates to:
  /// **'Fluid ounces (US)'**
  String get unitNameFluidOunceUS;

  /// Localized string for unitNameFoot
  ///
  /// In en, this message translates to:
  /// **'Feet'**
  String get unitNameFoot;

  /// Localized string for unitNameFootPound
  ///
  /// In en, this message translates to:
  /// **'Foot-pounds'**
  String get unitNameFootPound;

  /// Localized string for unitNameFootPoundPerMinute
  ///
  /// In en, this message translates to:
  /// **'Foot-pounds/minute'**
  String get unitNameFootPoundPerMinute;

  /// Localized string for unitNameGallonUK
  ///
  /// In en, this message translates to:
  /// **'Gallons (UK)'**
  String get unitNameGallonUK;

  /// Localized string for unitNameGallonUS
  ///
  /// In en, this message translates to:
  /// **'Gallons (US)'**
  String get unitNameGallonUS;

  /// Localized string for unitNameGibibits
  ///
  /// In en, this message translates to:
  /// **'Gibibits'**
  String get unitNameGibibits;

  /// Localized string for unitNameGibibytes
  ///
  /// In en, this message translates to:
  /// **'Gibibytes'**
  String get unitNameGibibytes;

  /// Localized string for unitNameGigabit
  ///
  /// In en, this message translates to:
  /// **'Gigabits'**
  String get unitNameGigabit;

  /// Localized string for unitNameGigabyte
  ///
  /// In en, this message translates to:
  /// **'Gigabytes'**
  String get unitNameGigabyte;

  /// Localized string for unitNameGradian
  ///
  /// In en, this message translates to:
  /// **'Gradians'**
  String get unitNameGradian;

  /// Localized string for unitNameGram
  ///
  /// In en, this message translates to:
  /// **'Grams'**
  String get unitNameGram;

  /// Localized string for unitNameHand
  ///
  /// In en, this message translates to:
  /// **'hands'**
  String get unitNameHand;

  /// Localized string for unitNameHectare
  ///
  /// In en, this message translates to:
  /// **'Hectares'**
  String get unitNameHectare;

  /// Localized string for unitNameHectogram
  ///
  /// In en, this message translates to:
  /// **'Hectograms'**
  String get unitNameHectogram;

  /// Localized string for unitNameHorse
  ///
  /// In en, this message translates to:
  /// **'horses'**
  String get unitNameHorse;

  /// Localized string for unitNameHorsepower
  ///
  /// In en, this message translates to:
  /// **'Horsepower (US)'**
  String get unitNameHorsepower;

  /// Localized string for unitNameHour
  ///
  /// In en, this message translates to:
  /// **'Hours'**
  String get unitNameHour;

  /// Localized string for unitNameInch
  ///
  /// In en, this message translates to:
  /// **'Inches'**
  String get unitNameInch;

  /// Localized string for unitNameJet
  ///
  /// In en, this message translates to:
  /// **'jets'**
  String get unitNameJet;

  /// Localized string for unitNameJoule
  ///
  /// In en, this message translates to:
  /// **'Joules'**
  String get unitNameJoule;

  /// Localized string for unitNameJumboJet
  ///
  /// In en, this message translates to:
  /// **'jumbo jets'**
  String get unitNameJumboJet;

  /// Localized string for unitNameKelvin
  ///
  /// In en, this message translates to:
  /// **'Kelvin'**
  String get unitNameKelvin;

  /// Localized string for unitNameKibibits
  ///
  /// In en, this message translates to:
  /// **'Kibibits'**
  String get unitNameKibibits;

  /// Localized string for unitNameKibibytes
  ///
  /// In en, this message translates to:
  /// **'Kibibytes'**
  String get unitNameKibibytes;

  /// Localized string for unitNameKiloPascal
  ///
  /// In en, this message translates to:
  /// **'Kilopascals'**
  String get unitNameKiloPascal;

  /// Localized string for unitNameKilobit
  ///
  /// In en, this message translates to:
  /// **'Kilobits'**
  String get unitNameKilobit;

  /// Localized string for unitNameKilobyte
  ///
  /// In en, this message translates to:
  /// **'Kilobytes'**
  String get unitNameKilobyte;

  /// Localized string for unitNameKilocalorie
  ///
  /// In en, this message translates to:
  /// **'Food calories'**
  String get unitNameKilocalorie;

  /// Localized string for unitNameKilogram
  ///
  /// In en, this message translates to:
  /// **'Kilograms'**
  String get unitNameKilogram;

  /// Localized string for unitNameKilojoule
  ///
  /// In en, this message translates to:
  /// **'Kilojoules'**
  String get unitNameKilojoule;

  /// Localized string for unitNameKilometer
  ///
  /// In en, this message translates to:
  /// **'Kilometers'**
  String get unitNameKilometer;

  /// Localized string for unitNameKilometersPerHour
  ///
  /// In en, this message translates to:
  /// **'Kilometers per hour'**
  String get unitNameKilometersPerHour;

  /// Localized string for unitNameKilowatt
  ///
  /// In en, this message translates to:
  /// **'Kilowatts'**
  String get unitNameKilowatt;

  /// Localized string for unitNameKilowatthour
  ///
  /// In en, this message translates to:
  /// **'Kilowatt-hours'**
  String get unitNameKilowatthour;

  /// Localized string for unitNameKnot
  ///
  /// In en, this message translates to:
  /// **'Knots'**
  String get unitNameKnot;

  /// Localized string for unitNameLightBulb
  ///
  /// In en, this message translates to:
  /// **'light bulbs'**
  String get unitNameLightBulb;

  /// Localized string for unitNameLiter
  ///
  /// In en, this message translates to:
  /// **'Liters'**
  String get unitNameLiter;

  /// Localized string for unitNameLongTon
  ///
  /// In en, this message translates to:
  /// **'Long tons (UK)'**
  String get unitNameLongTon;

  /// Localized string for unitNameMach
  ///
  /// In en, this message translates to:
  /// **'Mach'**
  String get unitNameMach;

  /// Localized string for unitNameMebibits
  ///
  /// In en, this message translates to:
  /// **'Mebibits'**
  String get unitNameMebibits;

  /// Localized string for unitNameMebibytes
  ///
  /// In en, this message translates to:
  /// **'Mebibytes'**
  String get unitNameMebibytes;

  /// Localized string for unitNameMegabit
  ///
  /// In en, this message translates to:
  /// **'Megabits'**
  String get unitNameMegabit;

  /// Localized string for unitNameMegabyte
  ///
  /// In en, this message translates to:
  /// **'Megabytes'**
  String get unitNameMegabyte;

  /// Localized string for unitNameMeter
  ///
  /// In en, this message translates to:
  /// **'Meters'**
  String get unitNameMeter;

  /// Localized string for unitNameMetersPerSecond
  ///
  /// In en, this message translates to:
  /// **'Meters per second'**
  String get unitNameMetersPerSecond;

  /// Localized string for unitNameMicron
  ///
  /// In en, this message translates to:
  /// **'Microns'**
  String get unitNameMicron;

  /// Localized string for unitNameMicrosecond
  ///
  /// In en, this message translates to:
  /// **'Microseconds'**
  String get unitNameMicrosecond;

  /// Localized string for unitNameMile
  ///
  /// In en, this message translates to:
  /// **'Miles'**
  String get unitNameMile;

  /// Localized string for unitNameMilesPerHour
  ///
  /// In en, this message translates to:
  /// **'Miles per hour'**
  String get unitNameMilesPerHour;

  /// Localized string for unitNameMilligram
  ///
  /// In en, this message translates to:
  /// **'Milligrams'**
  String get unitNameMilligram;

  /// Localized string for unitNameMilliliter
  ///
  /// In en, this message translates to:
  /// **'Milliliters'**
  String get unitNameMilliliter;

  /// Localized string for unitNameMillimeter
  ///
  /// In en, this message translates to:
  /// **'Millimeters'**
  String get unitNameMillimeter;

  /// Localized string for unitNameMillimeterOfMercury
  ///
  /// In en, this message translates to:
  /// **'Millimeters of mercury '**
  String get unitNameMillimeterOfMercury;

  /// Localized string for unitNameMillisecond
  ///
  /// In en, this message translates to:
  /// **'Milliseconds'**
  String get unitNameMillisecond;

  /// Localized string for unitNameMinute
  ///
  /// In en, this message translates to:
  /// **'Minutes'**
  String get unitNameMinute;

  /// Localized string for unitNameNanometer
  ///
  /// In en, this message translates to:
  /// **'Nanometers'**
  String get unitNameNanometer;

  /// Localized string for unitNameNauticalMile
  ///
  /// In en, this message translates to:
  /// **'Nautical miles'**
  String get unitNameNauticalMile;

  /// Localized string for unitNameNibble
  ///
  /// In en, this message translates to:
  /// **'Nibble'**
  String get unitNameNibble;

  /// Localized string for unitNameOunce
  ///
  /// In en, this message translates to:
  /// **'Ounces'**
  String get unitNameOunce;

  /// Localized string for unitNamePSI
  ///
  /// In en, this message translates to:
  /// **'Pounds per square inch'**
  String get unitNamePSI;

  /// Localized string for unitNamePaper
  ///
  /// In en, this message translates to:
  /// **'sheets of paper'**
  String get unitNamePaper;

  /// Localized string for unitNamePaperclip
  ///
  /// In en, this message translates to:
  /// **'paperclips'**
  String get unitNamePaperclip;

  /// Localized string for unitNamePascal
  ///
  /// In en, this message translates to:
  /// **'Pascals'**
  String get unitNamePascal;

  /// Localized string for unitNamePebibits
  ///
  /// In en, this message translates to:
  /// **'Pebibits'**
  String get unitNamePebibits;

  /// Localized string for unitNamePebibytes
  ///
  /// In en, this message translates to:
  /// **'Pebibytes'**
  String get unitNamePebibytes;

  /// Localized string for unitNamePetabit
  ///
  /// In en, this message translates to:
  /// **'Petabits'**
  String get unitNamePetabit;

  /// Localized string for unitNamePetabyte
  ///
  /// In en, this message translates to:
  /// **'Petabytes'**
  String get unitNamePetabyte;

  /// Localized string for unitNamePintUK
  ///
  /// In en, this message translates to:
  /// **'Pints (UK)'**
  String get unitNamePintUK;

  /// Localized string for unitNamePintUS
  ///
  /// In en, this message translates to:
  /// **'Pints (US)'**
  String get unitNamePintUS;

  /// Localized string for unitNamePound
  ///
  /// In en, this message translates to:
  /// **'Pounds'**
  String get unitNamePound;

  /// Localized string for unitNamePyeong
  ///
  /// In en, this message translates to:
  /// **'Pyeong'**
  String get unitNamePyeong;

  /// Localized string for unitNameQuartUK
  ///
  /// In en, this message translates to:
  /// **'Quarts (UK)'**
  String get unitNameQuartUK;

  /// Localized string for unitNameQuartUS
  ///
  /// In en, this message translates to:
  /// **'Quarts (US)'**
  String get unitNameQuartUS;

  /// Localized string for unitNameRadian
  ///
  /// In en, this message translates to:
  /// **'Radians'**
  String get unitNameRadian;

  /// Localized string for unitNameSecond
  ///
  /// In en, this message translates to:
  /// **'Seconds'**
  String get unitNameSecond;

  /// Localized string for unitNameShortTon
  ///
  /// In en, this message translates to:
  /// **'Short tons (US)'**
  String get unitNameShortTon;

  /// Localized string for unitNameSliceOfCake
  ///
  /// In en, this message translates to:
  /// **'slices of cake'**
  String get unitNameSliceOfCake;

  /// Localized string for unitNameSnowflake
  ///
  /// In en, this message translates to:
  /// **'snowflakes'**
  String get unitNameSnowflake;

  /// Localized string for unitNameSoccerBall
  ///
  /// In en, this message translates to:
  /// **'soccer balls'**
  String get unitNameSoccerBall;

  /// Localized string for unitNameSoccerField
  ///
  /// In en, this message translates to:
  /// **'soccer fields'**
  String get unitNameSoccerField;

  /// Localized string for unitNameSquareCentimeter
  ///
  /// In en, this message translates to:
  /// **'Square centimeters'**
  String get unitNameSquareCentimeter;

  /// Localized string for unitNameSquareFoot
  ///
  /// In en, this message translates to:
  /// **'Square feet'**
  String get unitNameSquareFoot;

  /// Localized string for unitNameSquareInch
  ///
  /// In en, this message translates to:
  /// **'Square inches'**
  String get unitNameSquareInch;

  /// Localized string for unitNameSquareKilometer
  ///
  /// In en, this message translates to:
  /// **'Square kilometers'**
  String get unitNameSquareKilometer;

  /// Localized string for unitNameSquareMeter
  ///
  /// In en, this message translates to:
  /// **'Square meters'**
  String get unitNameSquareMeter;

  /// Localized string for unitNameSquareMile
  ///
  /// In en, this message translates to:
  /// **'Square miles'**
  String get unitNameSquareMile;

  /// Localized string for unitNameSquareMillimeter
  ///
  /// In en, this message translates to:
  /// **'Square millimeters'**
  String get unitNameSquareMillimeter;

  /// Localized string for unitNameSquareYard
  ///
  /// In en, this message translates to:
  /// **'Square yards'**
  String get unitNameSquareYard;

  /// Localized string for unitNameStone
  ///
  /// In en, this message translates to:
  /// **'Stone'**
  String get unitNameStone;

  /// Localized string for unitNameSwimmingPool
  ///
  /// In en, this message translates to:
  /// **'swimming pools'**
  String get unitNameSwimmingPool;

  /// Localized string for unitNameTablespoonUK
  ///
  /// In en, this message translates to:
  /// **'Tablespoons (UK)'**
  String get unitNameTablespoonUK;

  /// Localized string for unitNameTablespoonUS
  ///
  /// In en, this message translates to:
  /// **'Tablespoons (US)'**
  String get unitNameTablespoonUS;

  /// Localized string for unitNameTeaspoonUK
  ///
  /// In en, this message translates to:
  /// **'Teaspoons (UK)'**
  String get unitNameTeaspoonUK;

  /// Localized string for unitNameTeaspoonUS
  ///
  /// In en, this message translates to:
  /// **'Teaspoons (US)'**
  String get unitNameTeaspoonUS;

  /// Localized string for unitNameTebibits
  ///
  /// In en, this message translates to:
  /// **'Tebibits'**
  String get unitNameTebibits;

  /// Localized string for unitNameTebibytes
  ///
  /// In en, this message translates to:
  /// **'Tebibytes'**
  String get unitNameTebibytes;

  /// Localized string for unitNameTerabit
  ///
  /// In en, this message translates to:
  /// **'Terabits'**
  String get unitNameTerabit;

  /// Localized string for unitNameTerabyte
  ///
  /// In en, this message translates to:
  /// **'Terabytes'**
  String get unitNameTerabyte;

  /// Localized string for unitNameTonne
  ///
  /// In en, this message translates to:
  /// **'Metric tonnes'**
  String get unitNameTonne;

  /// Localized string for unitNameTrainEngine
  ///
  /// In en, this message translates to:
  /// **'train engines'**
  String get unitNameTrainEngine;

  /// Localized string for unitNameTurtle
  ///
  /// In en, this message translates to:
  /// **'turtles'**
  String get unitNameTurtle;

  /// Localized string for unitNameWatt
  ///
  /// In en, this message translates to:
  /// **'Watts'**
  String get unitNameWatt;

  /// Localized string for unitNameWeek
  ///
  /// In en, this message translates to:
  /// **'Weeks'**
  String get unitNameWeek;

  /// Localized string for unitNameWhale
  ///
  /// In en, this message translates to:
  /// **'whales'**
  String get unitNameWhale;

  /// Localized string for unitNameYard
  ///
  /// In en, this message translates to:
  /// **'Yards'**
  String get unitNameYard;

  /// Localized string for unitNameYear
  ///
  /// In en, this message translates to:
  /// **'Years'**
  String get unitNameYear;

  /// Localized string for unitNameYobibits
  ///
  /// In en, this message translates to:
  /// **'Yobibits'**
  String get unitNameYobibits;

  /// Localized string for unitNameYobibytes
  ///
  /// In en, this message translates to:
  /// **'Yobibytes'**
  String get unitNameYobibytes;

  /// Localized string for unitNameYottabit
  ///
  /// In en, this message translates to:
  /// **'Yottabits'**
  String get unitNameYottabit;

  /// Localized string for unitNameYottabyte
  ///
  /// In en, this message translates to:
  /// **'Yottabytes'**
  String get unitNameYottabyte;

  /// Localized string for unitNameZebibits
  ///
  /// In en, this message translates to:
  /// **'Zebibits'**
  String get unitNameZebibits;

  /// Localized string for unitNameZebibytes
  ///
  /// In en, this message translates to:
  /// **'Zebibytes'**
  String get unitNameZebibytes;

  /// Localized string for unitNameZetabits
  ///
  /// In en, this message translates to:
  /// **'Zetabits'**
  String get unitNameZetabits;

  /// Localized string for unitNameZetabytes
  ///
  /// In en, this message translates to:
  /// **'Zetabytes'**
  String get unitNameZetabytes;
}

class _WincalcLocalizationsDelegate
    extends LocalizationsDelegate<WincalcLocalizations> {
  const _WincalcLocalizationsDelegate();

  @override
  Future<WincalcLocalizations> load(Locale locale) {
    return SynchronousFuture<WincalcLocalizations>(
      lookupWincalcLocalizations(locale),
    );
  }

  @override
  bool isSupported(Locale locale) => <String>[
    'af',
    'am',
    'ar',
    'az',
    'bg',
    'ca',
    'cs',
    'da',
    'de',
    'el',
    'en',
    'es',
    'et',
    'eu',
    'fa',
    'fi',
    'fil',
    'fr',
    'gl',
    'he',
    'hi',
    'hr',
    'hu',
    'id',
    'is',
    'it',
    'ja',
    'kk',
    'km',
    'kn',
    'ko',
    'lo',
    'lt',
    'lv',
    'mk',
    'ml',
    'ms',
    'nb',
    'nl',
    'pl',
    'pt',
    'ro',
    'ru',
    'sk',
    'sl',
    'sq',
    'sr',
    'sv',
    'ta',
    'te',
    'th',
    'tr',
    'uk',
    'vi',
    'zh',
  ].contains(locale.languageCode);

  @override
  bool shouldReload(_WincalcLocalizationsDelegate old) => false;
}

WincalcLocalizations lookupWincalcLocalizations(Locale locale) {
  // Lookup logic when language+script codes are specified.
  switch (locale.languageCode) {
    case 'zh':
      {
        switch (locale.scriptCode) {
          case 'Hant':
            return WincalcLocalizationsZhHant();
        }
        break;
      }
  }

  // Lookup logic when language+country codes are specified.
  switch (locale.languageCode) {
    case 'en':
      {
        switch (locale.countryCode) {
          case 'GB':
            return WincalcLocalizationsEnGb();
        }
        break;
      }
    case 'es':
      {
        switch (locale.countryCode) {
          case 'MX':
            return WincalcLocalizationsEsMx();
        }
        break;
      }
    case 'fr':
      {
        switch (locale.countryCode) {
          case 'CA':
            return WincalcLocalizationsFrCa();
        }
        break;
      }
    case 'pt':
      {
        switch (locale.countryCode) {
          case 'BR':
            return WincalcLocalizationsPtBr();
          case 'PT':
            return WincalcLocalizationsPtPt();
        }
        break;
      }
  }

  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'af':
      return WincalcLocalizationsAf();
    case 'am':
      return WincalcLocalizationsAm();
    case 'ar':
      return WincalcLocalizationsAr();
    case 'az':
      return WincalcLocalizationsAz();
    case 'bg':
      return WincalcLocalizationsBg();
    case 'ca':
      return WincalcLocalizationsCa();
    case 'cs':
      return WincalcLocalizationsCs();
    case 'da':
      return WincalcLocalizationsDa();
    case 'de':
      return WincalcLocalizationsDe();
    case 'el':
      return WincalcLocalizationsEl();
    case 'en':
      return WincalcLocalizationsEn();
    case 'es':
      return WincalcLocalizationsEs();
    case 'et':
      return WincalcLocalizationsEt();
    case 'eu':
      return WincalcLocalizationsEu();
    case 'fa':
      return WincalcLocalizationsFa();
    case 'fi':
      return WincalcLocalizationsFi();
    case 'fil':
      return WincalcLocalizationsFil();
    case 'fr':
      return WincalcLocalizationsFr();
    case 'gl':
      return WincalcLocalizationsGl();
    case 'he':
      return WincalcLocalizationsHe();
    case 'hi':
      return WincalcLocalizationsHi();
    case 'hr':
      return WincalcLocalizationsHr();
    case 'hu':
      return WincalcLocalizationsHu();
    case 'id':
      return WincalcLocalizationsId();
    case 'is':
      return WincalcLocalizationsIs();
    case 'it':
      return WincalcLocalizationsIt();
    case 'ja':
      return WincalcLocalizationsJa();
    case 'kk':
      return WincalcLocalizationsKk();
    case 'km':
      return WincalcLocalizationsKm();
    case 'kn':
      return WincalcLocalizationsKn();
    case 'ko':
      return WincalcLocalizationsKo();
    case 'lo':
      return WincalcLocalizationsLo();
    case 'lt':
      return WincalcLocalizationsLt();
    case 'lv':
      return WincalcLocalizationsLv();
    case 'mk':
      return WincalcLocalizationsMk();
    case 'ml':
      return WincalcLocalizationsMl();
    case 'ms':
      return WincalcLocalizationsMs();
    case 'nb':
      return WincalcLocalizationsNb();
    case 'nl':
      return WincalcLocalizationsNl();
    case 'pl':
      return WincalcLocalizationsPl();
    case 'pt':
      return WincalcLocalizationsPt();
    case 'ro':
      return WincalcLocalizationsRo();
    case 'ru':
      return WincalcLocalizationsRu();
    case 'sk':
      return WincalcLocalizationsSk();
    case 'sl':
      return WincalcLocalizationsSl();
    case 'sq':
      return WincalcLocalizationsSq();
    case 'sr':
      return WincalcLocalizationsSr();
    case 'sv':
      return WincalcLocalizationsSv();
    case 'ta':
      return WincalcLocalizationsTa();
    case 'te':
      return WincalcLocalizationsTe();
    case 'th':
      return WincalcLocalizationsTh();
    case 'tr':
      return WincalcLocalizationsTr();
    case 'uk':
      return WincalcLocalizationsUk();
    case 'vi':
      return WincalcLocalizationsVi();
    case 'zh':
      return WincalcLocalizationsZh();
  }

  throw FlutterError(
    'WincalcLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
