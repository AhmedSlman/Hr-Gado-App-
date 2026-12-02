import '../models/response/personal_reports_model.dart';
import '../../../../../core/error/result_extensions.dart';
import '../models/response/report_model.dart';
import '../models/response/salary_model.dart';

abstract class SalaryRepository {
  Future<Result<SalarySummaryResponse>> getMySalarySummary({
    int? month,
    int? year,
  });
  Future<Result<ReportResponse>> getReportDetails(int reportId);
  Future<Result<PersonalReportsResponse>> getPersonalReports(
    ReportFilters filters,
  );
}
