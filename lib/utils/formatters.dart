import 'package:intl/intl.dart';

final _dateFmt = DateFormat('dd:MM:yyyy HH:mm', 'id_ID');

String formatDateTime(DateTime? d) {
  if (d == null) return '-';
  return _dateFmt.format(d.toLocal());
}

String formatRupiah(int amount) {
  if (amount <= 0) return 'Rp 0 (Seadanya)';
  return 'Rp ${NumberFormat.decimalPattern('id_ID').format(amount)}';
}
