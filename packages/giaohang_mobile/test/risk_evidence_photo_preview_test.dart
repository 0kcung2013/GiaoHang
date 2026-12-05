import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:giaohang_mobile/features/risk_reports/data/risk_report_repository.dart';
import 'package:giaohang_mobile/features/risk_reports/widgets/risk_evidence_step.dart';

final _validPng = Uint8List.fromList([
  0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A,
  0x00, 0x00, 0x00, 0x0D, 0x49, 0x48, 0x44, 0x52,
  0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01,
  0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4,
  0x89, 0x00, 0x00, 0x00, 0x0A, 0x49, 0x44, 0x41,
  0x54, 0x78, 0x9C, 0x63, 0x00, 0x01, 0x00, 0x00,
  0x05, 0x00, 0x01, 0x0D, 0x0A, 0x2D, 0xB4, 0x00,
  0x00, 0x00, 0x00, 0x49, 0x45, 0x4E, 0x44, 0xAE,
  0x42, 0x60, 0x82,
]);

void main() {
  testWidgets(
    'shows photo thumbnails, opens fullscreen preview, switches photos, and removes photo',
    (tester) async {
      final descriptionController = TextEditingController();
      addTearDown(descriptionController.dispose);

      var photos = [
        RiskPhotoInput(fileName: 'photo-1.png', bytes: _validPng),
        RiskPhotoInput(fileName: 'photo-2.png', bytes: _validPng),
      ];

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: StatefulBuilder(
              builder: (context, setState) => SingleChildScrollView(
                child: RiskEvidenceStep(
                  descriptionController: descriptionController,
                  photos: photos,
                  latitude: null,
                  longitude: null,
                  locationAddress: null,
                  locationRequired: false,
                  descriptionError: null,
                  photoError: null,
                  locationError: null,
                  onDescriptionChanged: (_) {},
                  onPickPhotos: () {},
                  onCaptureLocation: () {},
                  compact: true,
                  showLocation: false,
                  onRemovePhoto: (index) => setState(() {
                    photos = [
                      for (var i = 0; i < photos.length; i++)
                        if (i != index) photos[i],
                    ];
                  }),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Shows real image thumbnails instead of text-only InputChips.
      expect(find.byType(InputChip), findsNothing);
      expect(find.byType(Image), findsNWidgets(2));
      expect(find.text('2/5 ảnh'), findsOneWidget);

      // Tapping a thumbnail opens the fullscreen preview with zoom & navigation.
      await tester.tap(find.byKey(const ValueKey('risk-evidence-photo-0')));
      await tester.pumpAndSettle();
      expect(find.text('Ảnh 1/2'), findsOneWidget);
      expect(find.byType(InteractiveViewer), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('risk-photo-viewer-next')));
      await tester.pumpAndSettle();
      expect(find.text('Ảnh 2/2'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('risk-photo-viewer-close')));
      await tester.pumpAndSettle();
      expect(find.text('Ảnh 2/2'), findsNothing);

      // Removing a photo updates the thumbnail list cleanly.
      await tester.tap(
        find.byKey(const ValueKey('risk-evidence-remove-photo-0')),
      );
      await tester.pumpAndSettle();
      expect(find.byType(Image), findsOneWidget);
      expect(find.text('1/5 ảnh'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
