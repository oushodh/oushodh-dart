import 'oushodh_exception.dart';

/// 403 `plan_expired`.
class PlanException extends OushodhException {
  PlanException(super.message, {super.status, super.code});
}
