import 'package:equatable/equatable.dart';
import 'package:lane_store_demo/domain/instrument.dart';

/// What the user owns of an instrument.
final class Holding extends Equatable {
  const Holding(this.instrument, {required this.quantity, required this.price});

  final Instrument instrument;
  final int quantity;

  /// The price of one share in cents.
  final int price;

  /// What all the shares are worth, in cents.
  int get value => quantity * price;

  @override
  List<Object?> get props => [instrument, quantity, price];
}
