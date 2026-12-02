import 'dart:async';
import '../../../core/common/salary_updates.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../data/repository/salary_repository.dart';
import 'salary_states.dart';

class SalaryCubit extends Cubit<SalaryStates> {
  final SalaryRepository repository;
  late final StreamSubscription<void> _updates;
  int _request = 0;
  DateTime selectedPeriod = DateTime(DateTime.now().year, DateTime.now().month);

  Future<void> selectPeriod(int month, int year) async {
    if (month < 1 || month > 12 || year < 1900 || year > 9999) return;
    selectedPeriod = DateTime(year, month);
    await getMySalarySummary();
  }

  SalaryCubit(this.repository) : super(SalaryInitial()) {
    _updates = SalaryUpdates.changes.listen((_) => getMySalarySummary());
  }

  @override
  Future<void> close() async {
    await _updates.cancel();
    return super.close();
  }

  static SalaryCubit get(context) => BlocProvider.of(context);

  Future<void> getMySalarySummary() async {
    final request = ++_request;
    emit(SalaryLoading());

    final result = await repository.getMySalarySummary(
      month: selectedPeriod.month,
      year: selectedPeriod.year,
    );

    if (isClosed || request != _request) return;
    result.fold(
      (failure) {
        print('🔍 SalaryCubit - Failure: ${failure.message}');
        emit(SalaryError(failure.message));
      },
      (salarySummary) {
        print(
          '🔍 SalaryCubit - Success: ${salarySummary.data.netMonthlySalary}',
        );
        emit(SalarySuccess(salarySummary));
      },
    );
  }
}
