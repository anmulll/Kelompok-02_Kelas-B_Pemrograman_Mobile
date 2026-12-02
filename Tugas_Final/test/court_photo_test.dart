import 'package:courtmate/features/admin/screens/add_court_screen.dart';
import 'package:courtmate/widgets/court_photo_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  // 1x1 transparent PNG in base64
  const sampleDataUri =
      'data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNkYAAAAAYAAjCB0C8AAAAASUVORK5CYII=';

  test('CourtPhotoView.decodeDataUri decodes valid base64 data URI', () {
    final bytes = CourtPhotoView.decodeDataUri(sampleDataUri);
    expect(bytes, isNotNull);
    expect(bytes!.isNotEmpty, isTrue);
    expect(CourtPhotoView.decodeDataUri('invalid-uri'), isNull);
  });

  testWidgets('CourtPhotoView renders Image.memory for data URI', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 200,
            height: 120,
            child: CourtPhotoView(
              imageUrl: sampleDataUri,
              sportTypes: ['Futsal'],
            ),
          ),
        ),
      ),
    );

    expect(find.byType(Image), findsOneWidget);
  });

  testWidgets('AddCourtScreen opens photo picker sheet and selects preset', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: AddCourtScreen()));

    expect(find.text('Tambah Foto Lapangan'), findsOneWidget);
    await tester.tap(find.text('Tambah Foto Lapangan'));
    await tester.pumpAndSettle();

    expect(find.text('Pilih Foto Lapangan'), findsOneWidget);
    expect(find.text('Galeri'), findsOneWidget);
    expect(find.text('Kamera'), findsOneWidget);
    expect(find.text('FOTO PRESET BAWAAN'), findsOneWidget);

    await tester.tap(find.text('Badminton').last);
    await tester.pumpAndSettle();

    expect(find.text('Foto utama lapangan siap diunggah'), findsOneWidget);
    expect(find.text('Ganti'), findsOneWidget);
    expect(find.text('Hapus'), findsOneWidget);

    await tester.tap(find.text('Hapus'));
    await tester.pumpAndSettle();

    expect(find.text('Tambah Foto Lapangan'), findsOneWidget);
  });
}
