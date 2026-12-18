(function (root, factory) {
  const api = factory();
  if (typeof module === "object" && module.exports) module.exports = api;
  else root.BidiStudy = api;
})(globalThis, function () {
  const locales = {
    en: { dir: "ltr", title: "Catch receipt", previous: "Previous", next: "Next", fish: "Fish", price: "Price", coins: "coins" },
    ar: { dir: "rtl", title: "إيصال الصيد", previous: "السابق", next: "التالي", fish: "السمكة", price: "السعر", coins: "قطعة نقدية" },
  };
  const receipts = [
    { name: "Reef Snapper", sku: "RF-12", price: 1234 },
    { name: "سمك التونة", sku: "TN-07", price: 2500 },
    { name: "Bluefin (A-3)", sku: "BF-03", price: 890 },
  ];
  function view(locale, index, nameOverride = "") {
    if (!Object.hasOwn(locales, locale) || !Number.isInteger(index) || index < 0 || index >= receipts.length) {
      throw new RangeError("Invalid receipt");
    }
    const t = locales[locale], receipt = receipts[index];
    return { ...t, name: nameOverride.trim() || receipt.name, sku: receipt.sku,
      amount: new Intl.NumberFormat(locale).format(receipt.price), index,
      hasPrevious: index > 0, hasNext: index < receipts.length - 1 };
  }
  function step(index, direction) {
    if (!Number.isInteger(index) || index < 0 || index >= receipts.length || ![-1, 1].includes(direction)) {
      throw new RangeError("Invalid navigation");
    }
    return Math.max(0, Math.min(receipts.length - 1, index + direction));
  }
  return { view, step };
});
