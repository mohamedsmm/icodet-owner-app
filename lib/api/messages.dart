/// Arabic wording the API layer can use without a BuildContext.
///
/// Kept word for word identical to AppL10n.errNetwork and AppL10n.errGeneric so
/// a screen that renders an [ApiResult.failureMessage] reads the same sentence
/// as one that words it itself.
class ApiMessages {
  const ApiMessages._();

  static const network = 'لا يوجد اتصال بالإنترنت';
  static const generic = 'حدث خطأ. حاول مرة أخرى';
}
