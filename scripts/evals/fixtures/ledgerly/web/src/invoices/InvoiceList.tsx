import { ExportButton } from "./ExportButton";
import { useInvoices } from "./useInvoices";
import { useNarrowScreen } from "../layout/useNarrowScreen";

// The invoice list: filters, the toolbar with its actions, and the rows.
export function InvoiceList() {
  const { rows, total, startExport } = useInvoices();
  const narrow = useNarrowScreen(900);
  return (
    <section>
      <header>
        {narrow ? (
          <ul role="menu" aria-label="More actions">
            <ExportButton count={total} onExport={startExport} asMenuItem />
          </ul>
        ) : (
          <ExportButton count={total} onExport={startExport} />
        )}
      </header>
      <table>
        <tbody>{rows.map((r) => <tr key={r.id}><td>{r.number}</td><td>{r.customer}</td></tr>)}</tbody>
      </table>
    </section>
  );
}
