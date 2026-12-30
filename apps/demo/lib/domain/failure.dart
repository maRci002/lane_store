/// An expected problem of the data layer, such as being offline.
///
/// The view models turn it into state. Any other error is a bug, so nobody
/// catches it. The wording belongs to the UI, so a failure has no text.
enum Failure implements Exception {
  /// The device has no connection.
  offline,

  /// The server did not answer in time.
  timeout,

  /// The server answered with something else than expected.
  unexpected,
}
