import 'package:lane_store_demo/data/instruments.dart';
import 'package:lane_store_demo/domain/holding.dart';

/// What the user of the demo owns. This never changes, only its order does.
const sampleHoldings = [
  Holding(apple, quantity: 12, price: 21430),
  Holding(microsoft, quantity: 5, price: 43810),
  Holding(nvidia, quantity: 20, price: 13175),
  Holding(cocaCola, quantity: 30, price: 6240),
  Holding(disney, quantity: 15, price: 10290),
  Holding(nike, quantity: 25, price: 7535),
  Holding(starbucks, quantity: 40, price: 9460),
  Holding(tesla, quantity: 4, price: 24980),
];
