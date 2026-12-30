import { render, screen } from "@testing-library/react";
import { expect, test } from "vitest";
import { ExportButton } from "./ExportButton";

test("the button shows how many invoices the filters match", () => {
  render(<ExportButton count={1284} onExport={() => {}} />);
  expect(screen.getByRole("button").textContent).toBe("Export CSV (1,284)");
});
