// Reads the raw workbook directly, applies the cleaning rules and returns one row
// per invoice, line type and status. Nothing here uses the SQL output.
let
    FilePath = Excel.CurrentWorkbook(){[Name = "RawFilePath"]}[Content]{0}[Column1],
    Rules = Excel.CurrentWorkbook(){[Name = "NonProductCodes"]}[Content],
    ReasonByCode = Record.FromList(List.Transform(Rules[Reason], Text.From), List.Transform(Rules[Code], Text.From)),

    Source = Excel.Workbook(File.Contents(FilePath), true, true),
    ReadSheet = (name as text, sheetNo as number) =>
        Table.AddColumn(
            Table.SelectColumns(
                Source{[Item = name, Kind = "Sheet"]}[Data],
                {"Invoice", "StockCode", "Quantity", "InvoiceDate", "Price", "Customer ID", "Country"}),
            "Sheet", each sheetNo),
    AllLines = Table.Combine({ReadSheet("Year 2009-2010", 1), ReadSheet("Year 2010-2011", 2)}),

    AddStatus = Table.AddColumn(AllLines, "Status", each
        let code = Text.Upper(Text.Trim(Text.From([StockCode], "en-GB"))) in
            if [Sheet] = 1 and [InvoiceDate] >= #datetime(2010, 12, 1, 0, 0, 0) then "Repeated in both sheets"
            else if Record.HasFields(ReasonByCode, code) then Record.Field(ReasonByCode, code)
            else if Text.StartsWith(code, "GIFT") then "Gift voucher"
            else if [Price] = 0 then "Zero price"
            else if Text.From([Invoice], "en-GB") = "556444" then "Known typing error"
            else "Kept", type text),
    AddAmount = Table.AddColumn(AddStatus, "Amount", each [Quantity] * Number.Round([Price], 4), type number),
    AddInvoice = Table.AddColumn(AddAmount, "Invoice No", each Text.From([Invoice], "en-GB"), type text),
    AddType = Table.AddColumn(AddInvoice, "Line Type", each if Text.StartsWith([Invoice No], "C") then "Cancellation" else "Sale", type text),
    AddCustomer = Table.AddColumn(AddType, "Customer", each if [Customer ID] = null then 0 else [Customer ID], Int64.Type),

    Grouped = Table.Group(AddCustomer, {"Invoice No", "Line Type", "Status", "Customer", "Country"}, {
        {"Invoice Date", each Date.From(List.Min([InvoiceDate])), type date},
        {"Lines", each Table.RowCount(_), Int64.Type},
        {"Amount", each List.Sum([Amount]), type number}}),
    AddYear = Table.AddColumn(Grouped, "Business Year", each
        if [Invoice Date] < #date(2010, 12, 1) then "Year 1"
        else if [Invoice Date] < #date(2011, 12, 1) then "Year 2"
        else "After Year 2", type text),
    // December = 1, so months sort in business-year order
    AddMonth = Table.AddColumn(AddYear, "Month", each
        let n = Number.Mod(Date.Month([Invoice Date]), 12) + 1 in
            Text.PadStart(Text.From(n), 2, "0") & " " & Date.ToText([Invoice Date], "MMM", "en-GB"), type text)
in
    AddMonth
