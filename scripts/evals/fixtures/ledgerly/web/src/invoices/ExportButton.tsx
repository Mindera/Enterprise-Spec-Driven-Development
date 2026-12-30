import { useTranslation } from "react-i18next";

type Props = { count: number; onExport: () => void; asMenuItem?: boolean };

// The export action of the invoice list: a toolbar button, or an item of More actions below 900 px.
export function ExportButton({ count, onExport, asMenuItem = false }: Props) {
  const { t } = useTranslation("invoices");
  const label = t("export.action", { count });
  return asMenuItem ? (
    <li role="menuitem" onClick={onExport}>{label}</li>
  ) : (
    <button type="button" onClick={onExport}>{label}</button>
  );
}
