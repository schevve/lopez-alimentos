import 'package:shared_preferences/shared_preferences.dart';

/// Estado e cidade usados no último cadastro de cliente (preferência local).
class CustomerFormLocationDefaults {
  static const _stateKey = 'customer_form_last_state';
  static const _cityKey = 'customer_form_last_city';

  Future<({String? state, String? city})> read() async {
    final prefs = await SharedPreferences.getInstance();
    final state = prefs.getString(_stateKey);
    final city = prefs.getString(_cityKey);
    return (
      state: state != null && state.isNotEmpty ? state : null,
      city: city != null && city.isNotEmpty ? city : null,
    );
  }

  Future<void> save({required String state, required String city}) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_stateKey, state.trim());
    await prefs.setString(_cityKey, city.trim());
  }
}