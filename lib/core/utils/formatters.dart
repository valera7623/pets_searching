import 'package:intl/intl.dart';

String formatAnnouncementDate(DateTime date) {
  final local = date.toLocal();
  try {
    return DateFormat('d MMMM', 'ru').format(local);
  } on Object {
    return DateFormat('dd.MM.yyyy').format(local);
  }
}
