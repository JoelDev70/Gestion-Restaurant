import 'package:intl/intl.dart';

final _money = NumberFormat.currency(locale: 'fr_FR', symbol: '€', decimalDigits: 2);
final _dateTime = DateFormat('dd/MM/yyyy HH:mm', 'fr_FR');
final _time = DateFormat('HH:mm', 'fr_FR');
final _day = DateFormat('EEE d MMM', 'fr_FR');
final _dayLong = DateFormat('EEEE d MMMM yyyy', 'fr_FR');

String formatMoney(double value) => _money.format(value);

String formatDateTime(DateTime value) => _dateTime.format(value.toLocal());

String formatTime(DateTime value) => _time.format(value.toLocal());

String formatDay(DateTime value) => _day.format(value.toLocal());

String formatDayLong(DateTime value) => _dayLong.format(value.toLocal());
