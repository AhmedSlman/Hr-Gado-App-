import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart';
import 'package:hr_app/core/common/leave_attachment.dart';
import 'package:hr_app/core/common/salary_updates.dart';
import 'package:hr_app/features/account/data/models/response/vacation_details_model.dart';
import 'package:hr_app/features/salary/data/data_source/remote/remote_data_source.dart';
import 'package:hr_app/features/salary/logic/salary_cubit.dart';
import 'package:hr_app/features/vacation/presentation/widgets/leave_file_picker.dart';
import 'package:hr_app/features/vacation/data/models/request/vacation_submit_request.dart';
import 'package:hr_app/features/vacation/data/models/response/vacation_list_response.dart';
import 'salary_v2_test.dart' show FakeApi, FakeRepository, managerData;

PlatformFile upload(String name, {int size = 10}) =>
    PlatformFile(name: name, size: size, bytes: Uint8List.fromList([1, 2, 3]));

void main() {
  test(
    'salary summary forwards both calendar filters and retains manager strings',
    () async {
      final api = FakeApi()..response = {'data': managerData()};
      final remote = SalaryRemoteDataSourceImpl(api);
      await remote.getMySalarySummary(month: 11, year: 2026);
      expect(api.path, '/employee/v2/my-salary-summary');
      expect(api.query, {'month': 11, 'year': 2026});
      await remote.getMySalarySummary();
      expect(api.query, isEmpty);
    },
  );

  test('selected salary period survives refresh notifications', () async {
    final repository = FakeRepository();
    final cubit = SalaryCubit(repository);
    await cubit.selectPeriod(11, 2025);
    await cubit.getMySalarySummary();
    SalaryUpdates.notify();
    await Future<void>.delayed(Duration.zero);
    expect(cubit.selectedPeriod, DateTime(2025, 11));
    expect(repository.salaryPeriods, everyElement({'month': 11, 'year': 2025}));
    await cubit.close();
  });

  test(
    'upload limits allow five, reject six, oversized and unsupported files',
    () {
      expect(
        LeaveUpload.validate(List.generate(5, (_) => upload('file.pdf'))),
        isNull,
      );
      expect(
        LeaveUpload.validate(List.generate(6, (_) => upload('file.pdf'))),
        isNotNull,
      );
      expect(
        LeaveUpload.validate([upload('image.PNG', size: LeaveUpload.maxBytes)]),
        isNull,
      );
      expect(
        LeaveUpload.validate([
          upload('file.pdf', size: LeaveUpload.maxBytes + 1),
        ]),
        contains('10'),
      );
      expect(LeaveUpload.validate([upload('file.exe')]), isNotNull);
    },
  );

  test(
    'multipart preserves repeated attachments[] with filenames and MIME types',
    () async {
      for (final count in [0, 1, 5]) {
        final request = VacationSubmitRequest(
          type: 'normal',
          fromDate: '2026-12-10',
          toDate: '2026-12-12',
          attachments: List.generate(count, (i) => upload('$i.pdf')),
        );
        final form = FormData.fromMap(await request.toFormMap());
        expect(form.files.length, count);
        for (final entry in form.files) {
          expect(entry.key, 'attachments[]');
          expect(entry.value.filename, endsWith('.pdf'));
          expect(entry.value.contentType.toString(), 'application/pdf');
        }
      }
    },
  );

  test(
    'employee and manager leave models parse attachments with legacy fallback',
    () {
      final json = {
        'attachments': [
          {
            'id': 7,
            'name': 'document.pdf',
            'mime_type': 'application/pdf',
            'url': 'https://example.com/file',
          },
        ],
      };
      expect(VacationLeaveItem.fromJson(json).attachments.single.id, 7);
      expect(
        VacationDetailsModel.fromJson(json).attachments.single.name,
        'document.pdf',
      );
      expect(VacationLeaveItem.fromJson({}).attachments, isEmpty);
      expect(VacationDetailsModel.fromJson({}).attachments, isEmpty);
    },
  );

  testWidgets(
    'selected files show names and can be removed before submission',
    (tester) async {
      var files = [upload('medical.pdf'), upload('photo.png')];
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: StatefulBuilder(
              builder: (context, setState) => LeaveFilePicker(
                files: files,
                onChanged: (value) => setState(() => files = value),
              ),
            ),
          ),
        ),
      );
      expect(find.text('medical.pdf'), findsOneWidget);
      expect(find.text('photo.png'), findsOneWidget);
      await tester.tap(find.byTooltip('حذف المرفق').first);
      await tester.pump();
      expect(files.single.name, 'photo.png');
      expect(find.text('medical.pdf'), findsNothing);
    },
  );
}
