/// A type-safe Result type for error handling.
///
/// Replaces throwing exceptions for expected errors, making
/// error handling explicit and composable.
///
/// Usage:
/// ```dart
/// Future<Result<User>> getUser(int id) async {
///   try {
///     final user = await api.fetchUser(id);
///     return Result.success(user);
///   } catch (e) {
///     return Result.failure('Failed to fetch user: $e');
///   }
/// }
///
/// final result = await getUser(1);
/// result.when(
///   success: (user) => showUser(user),
///   failure: (message) => showError(message),
/// );
/// ```
sealed class Result<T> {
  const Result._();

  /// Creates a successful result wrapping [data].
  const factory Result.success(T data) = Success<T>;

  /// Creates a failure result with an error [message] and optional [exception].
  const factory Result.failure(
    String message, {
    Object? exception,
    StackTrace? stackTrace,
  }) = Failure<T>;

  /// Pattern matches on the result type.
  R when<R>({
    required R Function(T data) success,
    required R Function(String message, Object? exception) failure,
  });

  /// Returns the data if success, otherwise returns [defaultValue].
  T getOrElse(T defaultValue) {
    return when(
      success: (data) => data,
      failure: (_, __) => defaultValue,
    );
  }

  /// Returns the data if success, otherwise returns null.
  T? getOrNull() {
    return when(
      success: (data) => data,
      failure: (_, __) => null,
    );
  }

  /// Returns true if this result is a success.
  bool get isSuccess => this is Success<T>;

  /// Returns true if this result is a failure.
  bool get isFailure => this is Failure<T>;

  /// Maps the success value using [transform].
  Result<R> map<R>(R Function(T data) transform) {
    return when(
      success: (data) => Result.success(transform(data)),
      failure: (message, exception) =>
          Result.failure(message, exception: exception),
    );
  }

  /// Flat maps the success value using [transform].
  Future<Result<R>> flatMap<R>(
    Future<Result<R>> Function(T data) transform,
  ) async {
    return when(
      success: (data) => transform(data),
      failure: (message, exception) async =>
          Result.failure(message, exception: exception),
    );
  }
}

/// Represents a successful operation with [data].
final class Success<T> extends Result<T> {
  const Success(this.data) : super._();

  /// The successful result data.
  final T data;

  @override
  R when<R>({
    required R Function(T data) success,
    required R Function(String message, Object? exception) failure,
  }) {
    return success(data);
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) || other is Success<T> && data == other.data;

  @override
  int get hashCode => data.hashCode;

  @override
  String toString() => 'Success($data)';
}

/// Represents a failed operation with an error [message].
final class Failure<T> extends Result<T> {
  const Failure(
    this.message, {
    this.exception,
    this.stackTrace,
  }) : super._();

  /// Human-readable error message.
  final String message;

  /// The underlying exception, if any.
  final Object? exception;

  /// The stack trace, if available.
  final StackTrace? stackTrace;

  @override
  R when<R>({
    required R Function(T data) success,
    required R Function(String message, Object? exception) failure,
  }) {
    return failure(message, exception);
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) || other is Failure<T> && message == other.message;

  @override
  int get hashCode => message.hashCode;

  @override
  String toString() => 'Failure($message)';
}
