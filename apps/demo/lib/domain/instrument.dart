import 'package:equatable/equatable.dart';

/// Something that can be traded, such as a share.
final class Instrument extends Equatable {
  const Instrument(this.symbol, this.name);

  /// The short name on the exchange, such as AAPL. It identifies the instrument.
  final String symbol;

  final String name;

  @override
  List<Object?> get props => [symbol, name];
}
