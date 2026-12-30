import 'package:lane_store_demo/domain/instrument.dart';

const apple = Instrument('AAPL', 'Apple');
const amazon = Instrument('AMZN', 'Amazon');
const disney = Instrument('DIS', 'Disney');
const alphabet = Instrument('GOOGL', 'Alphabet');
const cocaCola = Instrument('KO', 'Coca-Cola');
const mcDonalds = Instrument('MCD', "McDonald's");
const microsoft = Instrument('MSFT', 'Microsoft');
const nike = Instrument('NKE', 'Nike');
const nvidia = Instrument('NVDA', 'NVIDIA');
const pepsiCo = Instrument('PEP', 'PepsiCo');
const starbucks = Instrument('SBUX', 'Starbucks');
const tesla = Instrument('TSLA', 'Tesla');

/// Where the price of every instrument starts, in cents.
///
/// The companies are real, the prices are made up.
const previousCloses = [
  (apple, 21430),
  (amazon, 18675),
  (disney, 10290),
  (alphabet, 17240),
  (cocaCola, 6240),
  (mcDonalds, 28855),
  (microsoft, 43810),
  (nike, 7535),
  (nvidia, 13175),
  (pepsiCo, 14920),
  (starbucks, 9460),
  (tesla, 24980),
];
