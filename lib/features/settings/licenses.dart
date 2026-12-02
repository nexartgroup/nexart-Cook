import 'package:flutter/foundation.dart';

import 'plex_license.dart';

bool _registered = false;

/// Meldet die Lizenzhinweise der mitgelieferten Texterkennung (Tesseract,
/// Leptonica, libjpeg, libpng, Sprachmodelle), der Schriften (IBM Plex) und der
/// Open-Food-Facts-Daten bei der Lizenzseite an. Die
/// Pub-Pakete (auch zxing_lib) trägt Flutter selbst ein. Mehrfache Aufrufe sind
/// harmlos. Die Hinweise zur Texterkennung verweisen auf die Upstream-Projekte;
/// der Lizenztext der Schriften (SIL Open Font License) steht vollständig in
/// `plex_license.dart`.
void ensureBundledLicensesRegistered() {
  if (_registered) return;
  _registered = true;
  LicenseRegistry.addLicense(_bundledLicenses);
}

Stream<LicenseEntry> _bundledLicenses() async* {
  const apache =
      'Licensed under the Apache License, Version 2.0. '
      'You may obtain a copy of the License at '
      'http://www.apache.org/licenses/LICENSE-2.0';

  yield LicenseEntryWithLineBreaks(
    <String>['Tesseract4Android'],
    'Tesseract4Android (adaptech-cz, cz.adaptech.tesseract4android): '
    'Java/JNI wrapper around Tesseract OCR and Leptonica, used for the '
    'offline text recognition of photos.\n\n$apache\n\n'
    'Upstream project and full license text: '
    'https://github.com/adaptech-cz/Tesseract4Android\n\n'
    'The library file (AAR) was taken unchanged from the Flutter package '
    'flutter_tesseract_ocr 0.4.31 (BSD-3-Clause, Copyright 2019 Ahmet tok).',
  );
  yield LicenseEntryWithLineBreaks(
    <String>['Tesseract OCR'],
    'Tesseract OCR engine (Google and community), bundled in Tesseract4Android.\n\n'
    '$apache\n\n'
    'Upstream project and full license text: '
    'https://github.com/tesseract-ocr/tesseract',
  );
  yield const LicenseEntryWithLineBreaks(
    <String>['Leptonica'],
    'Leptonica image processing library by Dan Bloomberg, bundled in '
    'Tesseract4Android. Distributed under the BSD 2-clause license.\n\n'
    'The full license text is part of the upstream project: '
    'https://github.com/DanBloomberg/leptonica',
  );
  yield const LicenseEntryWithLineBreaks(
    <String>['libjpeg'],
    'libjpeg (Independent JPEG Group family), bundled in Tesseract4Android. '
    'The exact libjpeg variant inside the library could not be determined. '
    'It is distributed under the IJG license (BSD-style).\n\n'
    'This software is based in part on the work of the Independent JPEG Group.\n\n'
    'The full license text is part of the upstream project (https://www.ijg.org).',
  );
  yield const LicenseEntryWithLineBreaks(
    <String>['libpng'],
    'libpng 1.6.48 (PNG reference library), bundled in Tesseract4Android. '
    'Distributed under the libpng license.\n\n'
    'The full license text is part of the upstream project: http://www.libpng.org',
  );
  yield LicenseEntryWithLineBreaks(
    <String>['tessdata_fast (deu, eng)'],
    'Language models "deu" and "eng" from tessdata_fast, used by the offline '
    'text recognition.\n\n$apache\n\n'
    'Upstream project and full license text: '
    'https://github.com/tesseract-ocr/tessdata_fast',
  );
  yield const LicenseEntryWithLineBreaks(
    <String>['Open Food Facts'],
    'Product data (name, brand, quantity, ingredients) and product photos come '
    'from Open Food Facts (https://world.openfoodfacts.org), a database made '
    'by volunteers. The database is available under the Open Database License '
    '(ODbL) 1.0, the individual contents under the Database Contents License '
    '(DbCL) 1.0 and the product images under CC BY-SA 3.0. The app searches '
    'and looks products up only when you ask for it, stores the result only as '
    'part of what you save, and names the source of a photo next to it.\n\n'
    'Licenses: https://opendatacommons.org/licenses/odbl/1-0/, '
    'https://opendatacommons.org/licenses/dbcl/1-0/ and '
    'https://creativecommons.org/licenses/by-sa/3.0/',
  );
  yield const LicenseEntryWithLineBreaks(
    <String>['Wikimedia Commons'],
    'Photos found with the online photo search can come from Wikimedia Commons '
    '(https://commons.wikimedia.org). Each photo has its own free license and '
    'author; the app stores both with the recipe and shows them next to the '
    'photo.',
  );
  yield LicenseEntryWithLineBreaks(
    <String>['IBM Plex Sans, IBM Plex Mono'],
    'Fonts IBM Plex Sans (Regular, SemiBold) and IBM Plex Mono (Regular), '
    'used unchanged for the typography of the app. Source: '
    'https://github.com/IBM/plex\n\n$plexLicenseText',
  );
}
