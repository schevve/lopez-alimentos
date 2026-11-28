import 'package:cesta_flow/core/constants/colors/app_colors.dart';
import 'package:cesta_flow/core/constants/data/brazil_locations.dart';
import 'package:cesta_flow/core/constants/util/customer_form_validators.dart';
import 'package:cesta_flow/core/constants/util/format_cep.dart';
import 'package:cesta_flow/core/constants/util/format_cpf.dart';
import 'package:cesta_flow/core/constants/util/form_field_hints.dart';
import 'package:cesta_flow/core/constants/util/format_date.dart';
import 'package:cesta_flow/core/constants/util/format_phone.dart';
import 'package:cesta_flow/core/constants/util/format_rg.dart';
import 'package:cesta_flow/core/data/local/model/customer_model.dart';
import 'package:cesta_flow/features/shared/app_dropdown_form_field.dart';
import 'package:cesta_flow/features/shared/app_text_form_field.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class CustomerForm extends StatefulWidget {
  final Customer? customer;

  /// Valores iniciais de localização ao cadastrar um novo cliente.
  final String? defaultState;
  final String? defaultCity;

  final Future<void> Function(Map<String, dynamic> data) onSubmit;

  final Future<bool> Function()? canManageSalesOverride;

  final String buttonText;
  final String title;

  const CustomerForm({
    super.key,
    this.customer,
    this.defaultState,
    this.defaultCity,
    this.canManageSalesOverride,
    required this.onSubmit,
    required this.buttonText,
    required this.title,
  });

  @override
  State<CustomerForm> createState() => _CustomerFormState();
}

class _CustomerFormState extends State<CustomerForm> {
  final _formKey = GlobalKey<FormState>();
  final _formData = <String, dynamic>{};
  bool _isSubmitting = false;
  late final Future<bool>? _canManageSalesOverride;
  BrazilLocations? _locations;
  bool _locationsLoading = true;
  String? _selectedStateUf;
  String? _selectedCity;

  @override
  void initState() {
    super.initState();
    _canManageSalesOverride = widget.customer == null
        ? null
        : widget.canManageSalesOverride?.call();
    _loadLocations();
  }

  @override
  void didUpdateWidget(covariant CustomerForm oldWidget) {
    super.didUpdateWidget(oldWidget);
    final locations = _locations;
    if (locations == null || widget.customer != null) return;
    if (widget.defaultState == oldWidget.defaultState &&
        widget.defaultCity == oldWidget.defaultCity) {
      return;
    }
    setState(() => _resolveLocationSelection(locations));
  }

  void _resolveLocationSelection(BrazilLocations locations) {
    final customer = widget.customer;
    if (customer != null) {
      _selectedStateUf = locations.resolveStateUf(customer.state);
      if (_selectedStateUf != null) {
        final rawCity = customer.city.trim();
        _selectedCity =
            locations.resolveCityName(_selectedStateUf!, rawCity) ??
            (rawCity.isEmpty ? null : rawCity);
      } else {
        _selectedCity = null;
      }
      return;
    }

    _selectedStateUf = locations.resolveStateUf(widget.defaultState);
    if (_selectedStateUf == null) {
      _selectedCity = null;
      return;
    }
    final rawCity = widget.defaultCity?.trim();
    _selectedCity = locations.resolveCityName(_selectedStateUf!, rawCity);
    if (_selectedCity == null &&
        rawCity != null &&
        rawCity.isNotEmpty) {
      _selectedCity = rawCity;
    }
  }

  void _loadLocations() {
    BrazilLocations.load().then((locations) {
      if (!mounted) return;
      setState(() {
        _locations = locations;
        _locationsLoading = false;
        _resolveLocationSelection(locations);
      });
    });
  }

  List<String> _citiesForSelectedState() {
    final locations = _locations;
    final uf = _selectedStateUf;
    if (locations == null || uf == null) return const [];

    final cities = List<String>.from(locations.citiesFor(uf));
    final legacyCity = widget.customer?.city ?? widget.defaultCity;
    if (_selectedCity != null && !cities.contains(_selectedCity)) {
      cities.insert(0, _selectedCity!);
    } else if (_selectedCity == null &&
        legacyCity != null &&
        legacyCity.isNotEmpty &&
        !cities.contains(legacyCity)) {
      cities.insert(0, legacyCity);
    }
    return cities;
  }

  Future<void> _submitForm() async {
    if (_isSubmitting) return;

    if (!_formKey.currentState!.validate()) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Corrija os campos destacados.')),
      );
      return;
    }

    _formData.remove('is_admin_unblocked');
    _formKey.currentState!.save();

    setState(() => _isSubmitting = true);
    try {
      await widget.onSubmit(_formData);
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final customer = widget.customer;

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(16, 16, 16, 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Form(
            key: _formKey,
            autovalidateMode: AutovalidateMode.onUserInteraction,
            child: Column(
              spacing: 16,
              children: [
                AppTextFormField(
                  labelText: 'Nome completo*',
                  hintText: 'Ex.: Maria da Silva',
                  initialValue: customer?.name ?? '',
                  onSaved: (value) => _formData['nome'] = value,
                  validator: (value) =>
                      validateRequired(value, 'Informe o nome completo.'),
                ),
                AppTextFormField(
                  labelText: 'Data de Nascimento *',
                  hintText: kFormDateHint,
                  initialValue: formatDateFromDateTime(customer?.dateOfBirth),
                  keyboardType: TextInputType.datetime,
                  inputFormatters: [FormatDateInput()],
                  onSaved: (value) => _formData['data_nascimento'] = value,
                  validator: validateBirthDate,
                ),
                AppTextFormField(
                  labelText: 'Email (opcional)',
                  hintText: 'nome@exemplo.com',
                  initialValue: customer?.email ?? '',
                  keyboardType: TextInputType.emailAddress,
                  onSaved: (value) => _formData['email'] = value,
                  validator: validateEmail,
                ),
                AppTextFormField(
                  labelText: 'Telefone *',
                  hintText: kFormPhoneHint,
                  initialValue: customer?.phone ?? '',
                  keyboardType: TextInputType.phone,
                  inputFormatters: [FormatPhoneNumber()],
                  onSaved: (value) => _formData['telefone'] = value,
                  validator: validatePhone,
                ),
                AppTextFormField(
                  labelText: 'CEP (opcional)',
                  hintText: kFormCepHint,
                  initialValue: customer?.cep ?? '',
                  keyboardType: TextInputType.number,
                  inputFormatters: [CepInputFormatter()],
                  onSaved: (value) => _formData['cep'] = value,
                  validator: validateCep,
                ),
                AppDropdownFormField<String>(
                  fieldKey: const Key('estado_dropdown'),
                  labelText: 'Estado *',
                  hintText: _locationsLoading
                      ? 'Carregando...'
                      : 'Digite para buscar',
                  value: _selectedStateUf,
                  enabled: !_locationsLoading && !_isSubmitting,
                  options: _locations == null
                      ? const []
                      : _locations!.states
                            .map(
                              (state) => AppDropdownOption(
                                value: state.uf,
                                label: state.name,
                              ),
                            )
                            .toList(),
                  onChanged: (uf) {
                    setState(() {
                      _selectedStateUf = uf;
                      _selectedCity = null;
                    });
                  },
                  onSaved: (value) => _formData['estado'] = value,
                  validator: (value) =>
                      validateRequired(value, 'Selecione o estado.'),
                ),
                AppDropdownFormField<String>(
                  fieldKey: const Key('cidade_dropdown'),
                  labelText: 'Cidade *',
                  hintText: _locationsLoading
                      ? 'Carregando...'
                      : _selectedStateUf == null
                      ? 'Selecione o estado primeiro'
                      : 'Digite para buscar',
                  value: _selectedStateUf == null ? null : _selectedCity,
                  enabled:
                      !_locationsLoading &&
                      !_isSubmitting &&
                      _selectedStateUf != null,
                  options: _citiesForSelectedState()
                      .map(
                        (city) => AppDropdownOption(value: city, label: city),
                      )
                      .toList(),
                  onChanged: (city) {
                    setState(() => _selectedCity = city);
                  },
                  onSaved: (value) => _formData['cidade'] = value,
                  validator: (value) =>
                      validateRequired(value, 'Selecione a cidade.'),
                ),
                AppTextFormField(
                  labelText: 'Rua *',
                  hintText: 'Nome da rua ou avenida',
                  initialValue: customer?.address ?? '',
                  keyboardType: TextInputType.text,
                  onSaved: (value) => _formData['rua'] = value,
                  validator: (value) =>
                      validateRequired(value, 'Informe a rua.'),
                ),
                AppTextFormField(
                  labelText: 'Número *',
                  hintText: 'Ex.: 123 ou S/N',
                  initialValue: customer?.addressNumber ?? '',
                  keyboardType: TextInputType.number,
                  onSaved: (value) => _formData['numero'] = value,
                  validator: (value) =>
                      validateRequired(value, 'Informe o número.'),
                ),
                AppTextFormField(
                  labelText: 'CPF *',
                  hintText: kFormCpfHint,
                  initialValue: customer?.documentCPF ?? '',
                  keyboardType: TextInputType.number,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(11),
                    CpfInputFormatter(),
                  ],
                  onSaved: (value) => _formData['cpf'] = value,
                  validator: validateCpf,
                ),
                AppTextFormField(
                  labelText: 'RG (opcional)',
                  hintText: kFormRgHint,
                  initialValue: formatRg(customer?.documentRG ?? ''),
                  keyboardType: TextInputType.number,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(kRgMaxDigits),
                    RgInputFormatter(),
                  ],
                  onSaved: (value) => _formData['rg'] = value,
                  validator: validateRg,
                ),
                if (customer != null && _canManageSalesOverride != null)
                  FutureBuilder<bool>(
                    future: _canManageSalesOverride,
                    builder: (context, snapshot) {
                      if (snapshot.data != true) return const SizedBox.shrink();
                      return FormField<bool>(
                        initialValue: customer.isAdminUnblocked,
                        onSaved: (value) {
                          if (value != customer.isAdminUnblocked) {
                            _formData['is_admin_unblocked'] = value;
                          }
                        },
                        builder: (field) => SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('Liberar vendas para este cliente'),
                          subtitle: const Text(
                            'Liberação do bloqueio por score',
                          ),
                          value: field.value!,
                          onChanged: _isSubmitting ? null : field.didChange,
                        ),
                      );
                    },
                  ),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: _isSubmitting ? null : _submitForm,
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.secondary,
                      padding: const EdgeInsets.symmetric(
                        vertical: 16,
                        horizontal: 32,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(30),
                      ),
                    ),
                    icon: _isSubmitting
                        ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(
                            Icons.person_add_alt_1_outlined,
                            color: AppColors.white,
                            size: 26,
                          ),
                    label: Text(
                      _isSubmitting ? 'Salvando...' : widget.buttonText,
                      style: TextStyle(
                        color: AppColors.white,
                        fontSize: 24,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 2,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
