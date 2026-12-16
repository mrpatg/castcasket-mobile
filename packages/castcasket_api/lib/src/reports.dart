import 'json.dart';

/// What a mistake report is about.
enum ReportKind { person, movie, tv }

/// What is wrong.
enum ReportProblem {
  status('Someone is wrongly shown alive or dead'),
  dates('Dates are wrong'),
  photo('Wrong photo'),
  links('Broken or wrong links'),
  other('Something else');

  const ReportProblem(this.label);
  final String label;
}

/// Reply to `POST /reports`.
class ReportResult {
  const ReportResult({this.id = 0, this.count = 1});
  factory ReportResult.fromJson(Json j) =>
      ReportResult(id: asInt(j['id']) ?? 0, count: asInt(j['count']) ?? 1);
  final int id;

  /// Times this open problem has been reported, this one included.
  final int count;
}
