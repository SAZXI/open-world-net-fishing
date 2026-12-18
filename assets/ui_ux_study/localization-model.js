(function (root, factory) {
  const api = factory();
  if (typeof module === "object" && module.exports) module.exports = api;
  else root.LocalizationModel = api;
})(globalThis, function () {
  const messages = {
    en: {
      direction: "ltr", title: "Fish market", prompt: "Choose a quantity",
      action: "Review sale", empty: "No fish selected.",
      one: "1 fish selected.", other: "{count} fish selected.",
      total: "Sale value: {value} coins",
    },
    de: {
      direction: "ltr", title: "Fischmarkt", prompt: "Menge auswählen",
      action: "Verkauf prüfen", empty: "Keine Fische ausgewählt.",
      one: "1 Fisch ausgewählt.", other: "{count} Fische ausgewählt.",
      total: "Verkaufswert: {value} Münzen",
    },
    ar: {
      direction: "rtl", title: "سوق الأسماك", prompt: "اختر الكمية",
      action: "راجع عملية البيع", empty: "لم يتم اختيار أي سمكة.",
      one: "تم اختيار سمكة واحدة.", two: "تم اختيار سمكتين.",
      few: "تم اختيار {count} أسماك.", many: "تم اختيار {count} سمكة.",
      other: "تم اختيار {count} سمكة.", total: "قيمة البيع: {value} قطعة نقدية",
    },
  };
  function formatPreview(locale, count) {
    if (!Object.hasOwn(messages, locale)) throw new RangeError("Unsupported locale");
    if (!Number.isInteger(count) || count < 0 || count > 10000) throw new RangeError("Invalid quantity");
    const m = messages[locale];
    const category = new Intl.PluralRules(locale).select(count);
    const number = new Intl.NumberFormat(locale);
    const selection = count === 0 ? m.empty :
      (m[category] || m.other).replace("{count}", number.format(count));
    return {
      direction: m.direction, category, title: m.title, prompt: m.prompt, action: m.action,
      selection, total: m.total.replace("{value}", number.format(count * 1234)),
    };
  }
  function formatMeasurement(locale, value, precision) {
    if (!Object.hasOwn(messages, locale) || !Number.isFinite(value) || value < 0 || value > 10000 ||
        !Number.isInteger(precision) || precision < 0 || precision > 2)
      throw new RangeError("Use a value from 0 to 10,000 and 0–2 decimal places.");
    const digits = { minimumFractionDigits: precision, maximumFractionDigits: precision };
    const formatter = new Intl.NumberFormat(locale, {
      style: "unit", unit: "kilogram", unitDisplay: "long", ...digits,
    });
    return {
      value: formatter.format(value),
      category: new Intl.PluralRules(locale, digits).select(value),
      defaultCategory: new Intl.PluralRules(locale).select(value),
      direction: messages[locale].direction,
    };
  }
  return { formatPreview, formatMeasurement };
});
