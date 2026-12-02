import 'package:flutter_bloc/flutter_bloc.dart';
import '../data/repository/vacation_repository.dart';
import 'vacation_states.dart';
import '../data/models/request/vacation_submit_request.dart';

class VacationCubit extends Cubit<VacationStates> {
  final VacationRepository repository;
  VacationCubit(this.repository) : super(VacationInitial());
  static VacationCubit get(context) => BlocProvider.of(context);

  Future<void> submit(VacationSubmitRequest request) async {
    emit(VacationSubmitting());
    try {
      final result = await repository.submit(request);
      if (isClosed) return;
      var success = false;
      result.fold((failure) => emit(VacationSubmitError(failure.message)), (
        resp,
      ) {
        success = resp.key == 'success';
        if (success) {
          emit(VacationSubmitSuccess(resp.msg));
        } else {
          emit(VacationSubmitError(resp.msg));
        }
      });
      if (success && !isClosed) await loadVacations();
    } catch (_) {
      if (!isClosed)
        emit(
          VacationSubmitError(
            'تعذر إرسال الطلب أو قراءة المرفقات، حاول مرة أخرى',
          ),
        );
    }
  }

  Future<void> submitAdvance(AdvanceSubmitRequest request) async {
    emit(VacationSubmitting());
    final result = await repository.submitAdvance(request);
    if (isClosed) return;
    result.fold(
      (failure) => emit(VacationSubmitError(failure.message, isAdvance: true)),
      (resp) => emit(VacationSubmitSuccess(resp.msg, isAdvance: true)),
    );
  }

  Future<void> loadVacations() async {
    emit(VacationLoading());
    final result = await repository.fetchVacations();
    result.fold(
      (failure) => emit(VacationLoadError(failure.message)),
      (resp) => emit(VacationLoadSuccess(resp)),
    );
  }

  Future<void> loadAdvances() async {
    emit(AdvanceLoading());
    final result = await repository.fetchAdvances();
    result.fold(
      (failure) => emit(AdvanceLoadError(failure.message)),
      (resp) => emit(AdvanceLoadSuccess(resp)),
    );
  }
}
