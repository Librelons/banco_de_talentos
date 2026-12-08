import 'package:supabase_flutter/supabase_flutter.dart';

// Cole aqui os dados do seu projeto: Supabase > Project Settings > API
const supabaseUrl = 'https://tepdfhtrbecnfdyuerik.supabase.co';
const supabaseAnonKey = 'sb_publishable_ZMejiP4MOCTPg3H61LMNYA_8yXLj7et';

const categories = [
  'Diarista', 'Pedreiro', 'Eletricista', 'Encanador', 'Pintor',
  'Costureira', 'Cuidador(a)', 'Jardineiro', 'Marceneiro', 'Outro',
];

SupabaseClient get supa => Supabase.instance.client;

String _digits(String phone) {
  final d = phone.replaceAll(RegExp(r'\D'), '');
  return d.startsWith('55') ? d : '55$d';
}

String toE164BR(String phone) => '+${_digits(phone)}';
String waNumber(String phone) => _digits(phone);
