import 'package:cesta_flow/core/constants/colors/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Campo de texto padrão do app.
///
/// Todo formulário deve usar este widget no lugar de [TextFormField] para que
/// a aparência dos campos (borda, preenchimento, rótulo, cores, estado
/// somente leitura...) possa ser alterada em um único lugar:
/// [AppTextFormField.baseDecoration].
///
/// Com o campo vazio e sem foco, [labelText] fica dentro do campo (ou
/// [hintText], quando informado). Ao selecionar o campo, ou quando ele já tem
/// texto, o rótulo sobe para acima da borda, saindo de trás do campo.
///
/// Exemplo de campo editável:
/// ```dart
/// AppTextFormField(
///   labelText: 'Próxima visita',
///   controller: _nextVisitController,
///   inputFormatters: [FormatDate()],
/// )
/// ```
///
/// Exemplo de campo somente leitura (exibição de dados):
/// ```dart
/// AppTextFormField(
///   labelText: 'Cliente',
///   initialValue: customerLabel,
///   readOnly: true,
/// )
/// ```
class AppTextFormField extends StatefulWidget {
  /// Raio das bordas dos campos do app.
  static const BorderRadius _borderRadius = BorderRadius.all(
    Radius.circular(20),
  );

  /// Altura reservada acima do campo enquanto o rótulo entra.
  static const double _labelSlot = 26;

  /// Decoração compartilhada por todos os campos do app.
  ///
  /// Alterar aqui reflete em todos os formulários que usam
  /// [AppTextFormField]. As bordas de erro são montadas em tempo de execução
  /// com a cor de erro do tema (`Theme.of(context).colorScheme.error`).
  static const InputDecoration baseDecoration = InputDecoration(
    filled: true,
    fillColor: Color(0xFFE4F1E8),
    floatingLabelBehavior: FloatingLabelBehavior.never,
    contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 18),
    border: OutlineInputBorder(borderRadius: _borderRadius),
    enabledBorder: OutlineInputBorder(
      borderRadius: _borderRadius,
      borderSide: BorderSide(color: Color(0xFFE4F1E8)),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: _borderRadius,
      borderSide: BorderSide(color: AppColors.primary, width: 2),
    ),
    disabledBorder: OutlineInputBorder(
      borderRadius: _borderRadius,
      borderSide: BorderSide(color: Color(0xFF9EBBA8)),
    ),
  );

  final String labelText;
  final String? hintText;

  /// Valor inicial do campo. Não pode ser usado junto com [controller].
  final String? initialValue;

  final TextEditingController? controller;
  final FocusNode? focusNode;
  final TextInputType? keyboardType;
  final List<TextInputFormatter>? inputFormatters;
  final FormFieldValidator<String>? validator;
  final FormFieldSetter<String>? onSaved;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onFieldSubmitted;

  /// Quando `true`, o texto é exibido mas não pode ser editado.
  final bool readOnly;
  final bool enabled;
  final bool obscureText;
  final bool autofocus;
  final int? maxLines;
  final int? minLines;
  final int? maxLength;
  final Widget? prefixIcon;
  final Widget? suffixIcon;
  final TextCapitalization textCapitalization;
  final TextInputAction? textInputAction;
  final TextAlign textAlign;
  final AutovalidateMode? autovalidateMode;

  /// Decoração personalizada apenas para este campo.
  ///
  /// Quando informada, substitui [baseDecoration] (estilo global do app).
  /// [labelText], [hintText], [prefixIcon] e [suffixIcon] continuam sendo
  /// aplicados por cima, e as bordas de erro seguem a cor de erro do tema.
  final InputDecoration? decoration;

  const AppTextFormField({
    super.key,
    required this.labelText,
    this.hintText,
    this.initialValue,
    this.controller,
    this.focusNode,
    this.keyboardType,
    this.inputFormatters,
    this.validator,
    this.onSaved,
    this.onChanged,
    this.onFieldSubmitted,
    this.readOnly = false,
    this.enabled = true,
    this.obscureText = false,
    this.autofocus = false,
    this.maxLines = 1,
    this.minLines,
    this.maxLength,
    this.prefixIcon,
    this.suffixIcon,
    this.textCapitalization = TextCapitalization.none,
    this.textInputAction,
    this.textAlign = TextAlign.start,
    this.autovalidateMode,
    this.decoration,
  }) : assert(
         initialValue == null || controller == null,
         'Informe apenas um: initialValue ou controller.',
       );

  @override
  State<AppTextFormField> createState() => _AppTextFormFieldState();
}

class _AppTextFormFieldState extends State<AppTextFormField>
    with SingleTickerProviderStateMixin {
  late final AnimationController _labelController;
  late final CurvedAnimation _labelAnimation;
  FocusNode? _ownedFocusNode;
  late String _text;
  bool _focused = false;

  FocusNode get _focusNode => widget.focusNode ?? _ownedFocusNode!;

  bool get _showLabel => _focused || _text.trim().isNotEmpty;

  @override
  void initState() {
    super.initState();
    _labelController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 280),
    );
    _labelAnimation = CurvedAnimation(
      parent: _labelController,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    );
    _text = widget.controller?.text ?? widget.initialValue ?? '';
    if (widget.focusNode == null) {
      _ownedFocusNode = FocusNode();
    }
    _focused = _focusNode.hasFocus;
    _focusNode.addListener(_handleFocus);
    widget.controller?.addListener(_handleController);
    if (_showLabel) {
      _labelController.value = 1;
    }
  }

  @override
  void didUpdateWidget(covariant AppTextFormField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.focusNode != widget.focusNode) {
      (oldWidget.focusNode ?? _ownedFocusNode)?.removeListener(_handleFocus);
      if (widget.focusNode == null) {
        _ownedFocusNode ??= FocusNode();
      } else {
        _ownedFocusNode?.dispose();
        _ownedFocusNode = null;
      }
      _focused = _focusNode.hasFocus;
      _focusNode.addListener(_handleFocus);
    }
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller?.removeListener(_handleController);
      widget.controller?.addListener(_handleController);
      if (widget.controller != null) {
        _text = widget.controller!.text;
      }
    }
    _syncLabelAnimation();
  }

  @override
  void dispose() {
    _focusNode.removeListener(_handleFocus);
    widget.controller?.removeListener(_handleController);
    _ownedFocusNode?.dispose();
    _labelAnimation.dispose();
    _labelController.dispose();
    super.dispose();
  }

  void _handleFocus() {
    final focused = _focusNode.hasFocus;
    if (focused == _focused) return;
    setState(() => _focused = focused);
    _syncLabelAnimation();
  }

  void _handleController() {
    final text = widget.controller?.text ?? _text;
    if (text == _text) return;
    setState(() => _text = text);
    _syncLabelAnimation();
  }

  void _handleChanged(String value) {
    if (widget.controller == null && value != _text) {
      setState(() => _text = value);
      _syncLabelAnimation();
    }
    widget.onChanged?.call(value);
  }

  void _syncLabelAnimation() {
    if (_showLabel) {
      _labelController.forward();
    } else {
      _labelController.reverse();
    }
  }

  @override
  Widget build(BuildContext context) {
    final errorColor = Theme.of(context).colorScheme.error;
    // `decoration` substitui [baseDecoration] apenas neste campo; hint e
    // ícones são sempre aplicados por cima. O rótulo interno só permanece
    // enquanto o campo está vazio e sem foco; no foco ele sobe para fora.
    final resolvedDecoration = (widget.decoration ?? AppTextFormField.baseDecoration)
        .copyWith(
          labelText: _showLabel ? null : widget.labelText,
          hintText: widget.hintText,
          prefixIcon: widget.prefixIcon,
          suffixIcon: widget.suffixIcon,
          errorBorder: OutlineInputBorder(
            borderRadius: AppTextFormField._borderRadius,
            borderSide: BorderSide(color: errorColor),
          ),
          focusedErrorBorder: OutlineInputBorder(
            borderRadius: AppTextFormField._borderRadius,
            borderSide: BorderSide(color: errorColor, width: 2),
          ),
        );

    final labelStyle = Theme.of(context).textTheme.labelLarge?.copyWith(
      fontSize: 15,
      fontWeight: FontWeight.w600,
      height: 1.1,
      color: !widget.enabled
          ? AppColors.text.withValues(alpha: 0.45)
          : _focused
          ? AppColors.primary
          : AppColors.greenText,
    );

    final field = TextFormField(
      controller: widget.controller,
      initialValue: widget.controller == null ? widget.initialValue : null,
      focusNode: _focusNode,
      keyboardType: widget.keyboardType,
      inputFormatters: widget.inputFormatters,
      validator: widget.validator,
      onSaved: widget.onSaved,
      onChanged: _handleChanged,
      onFieldSubmitted: widget.onFieldSubmitted,
      readOnly: widget.readOnly,
      enabled: widget.enabled,
      obscureText: widget.obscureText,
      autofocus: widget.autofocus,
      maxLines: widget.obscureText ? 1 : widget.maxLines,
      minLines: widget.minLines,
      maxLength: widget.maxLength,
      textCapitalization: widget.textCapitalization,
      textInputAction: widget.textInputAction,
      textAlign: widget.textAlign,
      autovalidateMode: widget.autovalidateMode,
      decoration: resolvedDecoration,
    );

    return AnimatedBuilder(
      animation: _labelAnimation,
      builder: (context, child) {
        final t = _labelAnimation.value;
        final slot = AppTextFormField._labelSlot;
        return Stack(
          clipBehavior: Clip.hardEdge,
          children: [
            Padding(
              padding: EdgeInsets.only(left: 16, right: 16, top: (1 - t) * slot),
              child: IgnorePointer(
                child: ExcludeSemantics(
                  excluding: t < 0.5,
                  child: Text(
                    widget.labelText,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: labelStyle,
                  ),
                ),
              ),
            ),
            Padding(
              padding: EdgeInsets.only(top: t * slot),
              child: child,
            ),
          ],
        );
      },
      child: field,
    );
  }
}
