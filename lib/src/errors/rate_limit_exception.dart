import 'oushodh_exception.dart';

/// 429 `rate_limited`, `quota_exceeded`, `daily_page_limit`,
/// `daily_search_limit`, `sweep_paused` or `daily_limit`.
///
/// [retryAfter] is the `Retry-After` header in seconds. Only `rate_limited` is
/// retried. For `quota_exceeded` it counts the seconds to the start of next
/// month, and for the daily codes the seconds to midnight in Asia/Dhaka.
class RateLimitException extends OushodhException {
  RateLimitException(super.message, {super.status, super.code, this.retryAfter});

  final int? retryAfter;
}
